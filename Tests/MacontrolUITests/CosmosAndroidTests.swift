import Foundation
import MacontrolCore
import Testing
@testable import MacontrolUI

/// The Android app draws Cosmos with a Kotlin port of `CosmosPainter`. Both are tested against the same file of pixels, so
/// a change to one that the other did not get fails here or in `CosmosTest.kt`.
///
/// After a change on purpose: `MACONTROL_WRITE_COSMOS=1 swift test --filter CosmosAndroidTests`, then port the change.
nonisolated struct CosmosAndroidTests {
    private static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("android/app/src/test/resources")

    /// Twelve levels, so that every scale from the universe to a room has things of every kind.
    static func tree() -> (tree: ScanTree, way: [Int], lines: [String]) {
        var tree = ScanTree(rootURL: URL(fileURLWithPath: "/storage"), rootIdentity: FileIdentity(device: 1, inode: 1))
        var way = [ScanTree.root], lines: [String] = [], inode: UInt64 = 1
        func add(_ parent: Int, _ name: String, _ bytes: UInt64, isFolder: Bool) -> Int {
            inode += 1
            lines.append("\(parent)\t\(isFolder ? 1 : 0)\t\(bytes)\t\(name)")
            return tree.addChild(of: parent, name: name, flags: isFolder ? .directory : [], allocated: bytes, logical: bytes, identity: FileIdentity(device: 1, inode: inode))
        }
        let files = ["clip.mp4", "IMG_20260102.jpg", "backup.zip", "song.mp3", "msgstore.db", "ticket.pdf", "lib.so", "notes", "Çağrı kaydı.m4a", "map_tiles-2.pack"]
        let folders = ["DCIM", "Android", "Download", "WhatsApp Media", "Müzik", "very-long.name_of a folder"]
        func fill(_ parent: Int, level: Int, size: UInt64, isWay: Bool) {
            for index in 0..<(isWay ? 5 : 3) where level < 12 {
                let folder = add(parent, folders[(index + level) % 6] + (index > 2 ? "\(index)" : ""), 0, isFolder: true), share = size / UInt64(2 + index * 2)
                if index == 0, isWay {
                    way.append(folder)
                    fill(folder, level: level + 1, size: share, isWay: true)
                } else if isWay || level % 3 == 0 {
                    fill(folder, level: level + 1, size: share, isWay: false)
                } else {
                    _ = add(folder, files[(index + level) % 10], share, isFolder: false)
                }
            }
            for index in 0..<(level % 4 == 1 ? 16 : 4) { _ = add(parent, files[(index * 3 + level) % 10] + (index > 9 ? ".\(index)" : ""), size / UInt64(7 + index * index * 40), isFolder: false) }
        }
        fill(ScanTree.root, level: 0, size: 64_000_000_000, isWay: true)
        tree.finalizeTotals()
        return (tree, way, lines)
    }

    /// The removal scenes are Kotlin's too. A file of every frame would be megabytes, so it keeps the mean colour of every
    /// 8 by 8 pixels: a scene that differs shows, the last digit of a sine does not.
    @Test func theAndroidAppPlaysTheseScenes() throws {
        var means = Data()
        for level in 0..<12 {
            for (isFolder, count) in [(true, 1), (false, 1), (false, 6)] {
                var (tree, way, _) = Self.tree()
                func picture() -> CosmosPicture { CosmosPainter.picture(of: way[level], in: tree, width: 104, height: 92, letter: 4, line: 8) }
                let old = picture(), gone = Array(old.things.indices.filter { index in old.things[index].node.map { tree.isExpandable($0) == isFolder } ?? false }.prefix(count))
                for index in gone { tree.removeSubtree(at: old.things[index].node!) }
                guard let fall = CosmosFall(before: old, after: picture(), gone: gone, start: 0, seed: 7 + level * 5) else { continue }
                for step in 1...8 {
                    let pixels = try #require(fall.frame(at: fall.duration * Double(step) / 8.5))
                    for top in stride(from: 0, to: 88, by: 8) {
                        for left in stride(from: 0, to: 104, by: 8) {
                            for shift in [16, 8, 0] as [UInt32] {
                                var sum = 0
                                for y in top..<top + 8 { for x in left..<left + 8 { sum += Int(pixels[y * 104 + x] >> shift & 255) } }
                                means.append(UInt8(sum / 64))
                            }
                        }
                    }
                }
            }
        }
        let file = Self.folder.appendingPathComponent("cosmos-scenes.bin")
        if ProcessInfo.processInfo.environment["MACONTROL_WRITE_COSMOS"] != nil { try means.write(to: file) }
        let stored = try Data(contentsOf: file)
        #expect(stored.count == means.count && zip(stored, means).allSatisfy { abs(Int($0) - Int($1)) <= 1 }, "Port the change to android/, then write the scenes again")
    }

    @Test func theAndroidAppIsTestedAgainstThesePixels() throws {
        let (tree, way, lines) = Self.tree()
        #expect(way.count == 13)
        var pixels = Data()
        for node in way.prefix(12) {
            let picture = CosmosPainter.picture(of: node, in: tree, width: 104, height: 92, letter: 4, line: 8)
            for (color, owner) in zip(picture.colors, picture.owners) { pixels.append(contentsOf: [UInt8(color >> 16 & 255), UInt8(color >> 8 & 255), UInt8(color & 255), UInt8(owner + 1)]) }
        }
        let text = Data((way.prefix(12).map(String.init).joined(separator: " ") + "\n" + lines.joined(separator: "\n") + "\n").utf8)
        if ProcessInfo.processInfo.environment["MACONTROL_WRITE_COSMOS"] != nil {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try text.write(to: Self.folder.appendingPathComponent("cosmos-tree.txt"))
            try pixels.write(to: Self.folder.appendingPathComponent("cosmos-pixels.bin"))
        }
        #expect(try Data(contentsOf: Self.folder.appendingPathComponent("cosmos-tree.txt")) == text)
        #expect(try Data(contentsOf: Self.folder.appendingPathComponent("cosmos-pixels.bin")) == pixels, "Port the change to android/, then write the pixels again")
    }
}
