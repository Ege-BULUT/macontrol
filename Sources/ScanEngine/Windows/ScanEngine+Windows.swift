import Foundation
import MacontrolCore
import WinSDK

/// The scanner's three questions on Windows. NTFS has no clones, so only hard links share bytes.
extension ScanEngine {
    static func buildTree(
        _ root: URL, options: ScanOptions, cancellation: Cancellation, progress: @escaping (ScanProgress) -> Void
    ) throws -> ScanTree {
        let folder = try WindowsFile(root.path, followingLinks: true)
        guard folder.isFolder else { throw ScanError.notADirectory(root) }
        let device = folder.identity.device
        var tree = ScanTree(rootURL: root, rootIdentity: folder.identity)
        var state = ScanProgress(filesVisited: 0, bytesVisited: 0, currentPath: nil), last = ScanTree.root
        // A folder's list does not say how many names a file has, so a second name shows when its index comes again.
        var known: [UInt64: Int32] = [:]
        let walk = WindowsWalk([(try folder.path(), ScanTree.root)]) { entries, parent in
            last = parent
            var walkable: [Int] = []
            for entry in entries {
                var flags: NodeFlags = entry.isFolder && !entry.isLink ? .directory : []
                if entry.isLink { flags.insert(.symlink) }
                if entry.isOnlineOnly { flags.insert(.dataless) }
                if entry.attributes & 0x800 != 0 { flags.insert(.compressed) }
                if entry.attributes & 0x4 != 0 { flags.insert(.systemProtected) }
                let counts = !entry.isFolder && !entry.isLink && !entry.isOnlineOnly
                let allocated = counts ? entry.allocated : 0
                let first = allocated > 0 ? known[entry.index] : nil
                if let first {
                    flags.insert(.hardLinked)
                    tree.insertFlags(.hardLinked, at: Int(first))
                }
                let node = tree.addChild(
                    of: parent, name: entry.name, flags: flags, allocated: allocated, logical: counts ? entry.logical : 0,
                    identity: FileIdentity(device: device, inode: entry.index)
                )
                if allocated > 0, first == nil { known[entry.index] = Int32(node) }
                if entry.isWalkable { walkable.append(node) }
                state.bytesVisited += allocated
            }
            state.filesVisited += entries.count
            return walkable
        } flag: { node, flags in
            tree.insertFlags(flags, at: node)
        }
        try walk.run(options: options, cancellation: cancellation) {
            state.currentPath = tree.url(of: last).path
            progress(state)
        }
        tree.finalizeTotals()
        return tree
    }

    static func measure(_ url: URL, options: ScanOptions, cancellation: Cancellation) throws -> ItemMeasurement {
        let item = try WindowsFile(url.path), (allocated, newest) = try item.details()
        guard item.isFolder, !item.isLink else {
            // Offline or online only: nothing of it is on this disk.
            let isHere = item.attributes & 0x40_1000 == 0 && !item.isLink
            return ItemMeasurement(allocated: isHere ? allocated : 0, logical: item.size, fileCount: 1, newestModification: newest, isIncomplete: false)
        }
        var total = ItemMeasurement(allocated: 0, logical: 0, fileCount: 0, newestModification: newest, isIncomplete: false)
        var latest = newest.windowsTicks, known = Set<UInt64>()
        let walk = WindowsWalk([(url.path, 0)]) { entries, _ in
            for entry in entries {
                latest = max(latest, entry.newest)
                if entry.isFolder, !entry.isLink { continue }
                total.fileCount += 1
                guard !entry.isLink, entry.allocated == 0 || known.insert(entry.index).inserted else { continue }
                if !entry.isOnlineOnly { total.allocated += entry.allocated }
                total.logical += entry.logical
            }
            return entries.filter(\.isWalkable).map { _ in 0 }
        } flag: { _, _ in
            total.isIncomplete = true
        }
        try walk.run(options: options, cancellation: cancellation)
        total.newestModification = Date(windowsTicks: latest)
        return total
    }

    static func reclaimable(_ urls: [URL], options: ScanOptions, cancellation: Cancellation) throws -> ReclaimEstimate {
        var files: [FileIdentity: (allocated: UInt64, links: Int, seen: Int)] = [:]
        var estimate = ReclaimEstimate(freesNow: 0, sharedElsewhere: 0), folders: [(path: String, node: Int)] = [], devices: [Int32] = []
        func add(_ identity: FileIdentity, _ allocated: UInt64, _ links: Int) {
            files[identity, default: (allocated, links, 0)].seen += 1
        }
        let paths = Set(urls.map { $0.path.lowercased() })
        for url in urls {
            // An item inside another chosen folder goes with it.
            let isInside = url.enclosingFolders.contains { paths.contains($0.path.lowercased()) }
            guard !isInside, let item = try? WindowsFile(url.path), !item.isLink else { continue }
            if item.isFolder {
                folders.append((url.path, devices.count))
                devices.append(item.identity.device)
            } else if item.attributes & 0x40_1000 == 0, let allocated = try? item.details().allocated {
                add(item.identity, allocated, item.linkCount)
            }
        }
        let walk = WindowsWalk(folders, readsLinkCounts: true) { entries, root in
            for entry in entries where !entry.isFolder && !entry.isLink && !entry.isOnlineOnly && entry.allocated > 0 {
                add(FileIdentity(device: devices[root], inode: entry.index), entry.allocated, entry.linkCount)
            }
            return entries.filter(\.isWalkable).map { _ in root }
        } flag: { _, _ in
            estimate.isIncomplete = true
        }
        try walk.run(options: options, cancellation: cancellation)
        for file in files.values {
            if file.seen >= file.links { estimate.freesNow += file.allocated } else { estimate.sharedElsewhere += file.allocated }
        }
        return estimate
    }
}

extension VolumeSummary {
    public static func of(_ url: URL) throws -> VolumeSummary {
        var available = ULARGE_INTEGER(), capacity = ULARGE_INTEGER(), free = ULARGE_INTEGER()
        let folder = url.path.hasSuffix("/") ? url.path : url.path + "/"
        guard folder.windowsPath.withCString(encodedAs: UTF16.self, { GetDiskFreeSpaceExW($0, &available, &capacity, &free) }) else { throw WindowsError() }
        var label = [UInt16](repeating: 0, count: 261)
        let drive = String(url.path.prefix(2))
        _ = (drive + "\\").withCString(encodedAs: UTF16.self) { GetVolumeInformationW($0, &label, 261, nil, nil, nil, nil, 0) }
        let name = String(decoding: label.prefix { $0 != 0 }, as: UTF16.self)
        // Windows promises no space beyond what is free, so nothing is "purgeable".
        return VolumeSummary(
            name: name.isEmpty ? "Local Disk (\(drive))" : "\(name) (\(drive))", capacity: capacity.QuadPart, available: available.QuadPart,
            availableForImportantUsage: available.QuadPart
        )
    }
}
