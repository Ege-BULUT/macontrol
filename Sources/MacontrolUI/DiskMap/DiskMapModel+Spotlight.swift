import Foundation
import MacontrolCore

/// One place on the map that everything else steps back for.
struct MapSpotlight: Equatable {
    let url: URL
    let node: Int
    let note: String
}

extension DiskMapModel {
    /// Opens the folder holding `url` and lights it up. False when the scanned tree does not hold it.
    func putSpotlight(on url: URL, note: String) -> Bool {
        guard let tree, let node = tree.node(at: url), node != ScanTree.root, !tree.isRemoved(node) else { return false }
        // The nearest folder the map can open: something inside a package lights the package up.
        var target = node
        while let parent = tree.parent(of: target), !canFocus(parent) { target = parent }
        guard let parent = tree.parent(of: target) else { return false }
        drill(into: parent)
        select(.node(target))
        spotlight = MapSpotlight(url: url, node: target, note: note)
        return true
    }

    /// Takes items an approved plan moved to the Trash off the map, as `apply` does for the Discard Pile (F-0052).
    func takeOff(_ urls: [URL]) {
        guard var tree else { return }
        let nodes = urls.compactMap(tree.node(at:)).filter { $0 != ScanTree.root && !tree.isRemoved($0) }
        guard !nodes.isEmpty else { return }
        for node in nodes {
            guard let parent = tree.parent(of: node), !tree.isRemoved(node) else { continue }
            let bytes = tree.allocatedSize(of: node)
            tree.removeSubtree(at: node)
            trashed.append(TrashedItem(node: node, parent: parent, name: tree.name(of: node), bytes: bytes))
        }
        for item in pile.items where tree.isRemoved(item.node) { pile.remove(item.node) }
        if let spotlight, tree.isRemoved(spotlight.node) { self.spotlight = nil }
        self.tree = tree
        treeDidChange()
        leaveRemovedNodes(in: tree)
    }
}
