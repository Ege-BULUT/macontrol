import Foundation
import MacontrolCore

/// The Disk Map: sunburst, treemap and Cosmos, with the window's layouts and its camera between folders.
extension TerminalUI {
    private var name: String { SidebarItem.diskMap.rawValue }

    func diskMap(_ given: Area, _ canvas: inout TerminalCanvas) {
        let map = model.diskMap
        if map.isScanning {
            return message("Scanning…", map.progress.map { "\($0.filesVisited.formatted()) items, \($0.bytesVisited.formattedBytes)" } ?? "", buttons: [("Stop", "x")], given, &canvas)
        }
        guard let tree = map.tree else {
            return message(map.scanError == nil ? "Nothing scanned yet" : "The scan stopped", map.scanError ?? "Scan to see what takes up space.", buttons: [("Scan Home", "h"), ("Scan startup disk", "d")], given, &canvas)
        }
        followMapSelection()
        var area = given
        _ = area.cut(area.height >= 24 ? 1 : 0)
        header(area.cut(area.height >= 20 ? 3 : 2), tree, &canvas)
        if let spotlight = map.spotlight {
            let lines = Array(TerminalCanvas.wrap(spotlight.note, to: area.width - 6).prefix(max(1, area.height / 6)))
            let box = area.cut(lines.count + 3)
            canvas.card(box, 0x17344f)
            canvas.put(spotlight.url.displayPath, x: box.x + 3, y: box.y + 1, width: box.width - 6, style: .bold, middle: true)
            for (index, line) in lines.enumerated() { canvas.put(line, x: box.x + 3, y: box.y + 2 + index, width: box.width - 6) }
        }
        if !map.pile.items.isEmpty { dock(area.cutBottom(3), &canvas) }
        if let words = map.stagingMessage {
            canvas.put(words, x: area.x + 1, y: area.bottom - 1, width: area.width - 2, style: .caution)
            _ = area.cutBottom(1)
        } else if !map.trashed.isEmpty, area.height > 14 {
            canvas.put("In \(Here.trash): \(DiskMapText.itemCount(map.trashed.count)), \(map.inTrashBytes.formattedBytes). Space returns when the \(Here.trash) is emptied.", x: area.x + 1, y: area.bottom - 1, width: area.width - 2, style: .dim)
            _ = area.cutBottom(1)
        }

        // The list first: what the cursor is on is marked on the map.
        lists[name] = rows(tree)
        let item = map.selection ?? mapItem(cursorRow?.id)
        if map.style == .cosmos {
            let line = area.height > 14 ? area.cutBottom(1) : nil
            let hovered = draw(tree, chosen: item, in: area, &canvas)
            if let line { info(hovered ?? item, tree, line, &canvas) }
        } else {
            let width = min(max(area.width * 36 / 100, 28), 46)
            let hovered = draw(tree, chosen: item, in: Area(x: area.x, y: area.y, width: area.width - width - 1, height: area.height), &canvas)
            inspector(hovered ?? item, tree, Area(x: area.right - width, y: area.y, width: width, height: area.height), &canvas)
        }
    }

    func showNextMapStyle() { model.diskMap.style = next(model.diskMap.style) }

    // MARK: Around the map

    /// The way from the scan root to here, and the three views.
    private func header(_ area: Area, _ tree: ScanTree, _ canvas: inout TerminalCanvas) {
        let map = model.diskMap
        var x = area.right
        for style in MapStyle.allCases.reversed() {
            let id = "style-\(style.rawValue)", isShown = style == map.style, width = style.title.count + 2
            x -= width
            canvas.fill(Area(x: x, y: area.y, width: width, height: 1), isShown ? Orbit.accent : isHot(id) ? Orbit.raised : Orbit.row)
            canvas.put(style.title, x: x + 1, y: area.y, style: TerminalStyle(foreground: isShown ? Orbit.ink : isHot(id) ? Orbit.text : Orbit.dim, isBold: isShown))
            addTarget(Area(x: x, y: area.y, width: width, height: 1), id, click: { [map] _ in map.style = style })
        }

        // Every folder with its scale under it. A long way keeps the root and the end.
        let path = tree.path(to: map.focus), start = map.layout?.picture?.start, room = x - area.x - 3
        let steps = path.enumerated().map { depth, node in (node: node, name: TerminalCanvas.fit(tree.name(of: node).printable, to: 22), scale: map.style == .cosmos ? start?.closer(by: depth).title ?? "" : "") }
        func width(_ step: (node: Int, name: String, scale: String)) -> Int { max(TerminalCanvas.width(of: step.name), step.scale.count) + 3 }
        var tail = steps.dropFirst()
        while tail.count > 1, width(steps[0]) + (tail.count < steps.count - 1 ? 4 : 0) + tail.reduce(0, { $0 + width($1) }) - 3 > room { tail = tail.dropFirst() }
        x = area.x + 1
        let limit = x + room
        func put(_ step: (node: Int, name: String, scale: String)) {
            let id = "folder-\(step.node)", isHere = step.node == map.focus
            let taken = canvas.put(step.name, x: x, y: area.y, width: limit - x, style: TerminalStyle(foreground: isHere || isHot(id) ? Orbit.text : Orbit.dim, isBold: isHere))
            canvas.put(step.scale, x: x, y: area.y + 1, width: limit - x, style: TerminalStyle(foreground: isHere ? Orbit.accent : 0x6d7482))
            if !isHere { addTarget(Area(x: x, y: area.y, width: max(taken, step.scale.count), height: 2), id, click: { [map] _ in map.drill(into: step.node) }) }
            x += width(step)
        }
        func separator(_ words: String) { canvas.put(words, x: x - 2, y: area.y, width: limit - x, style: TerminalStyle(foreground: 0x6d7482)) }
        put(steps[0])
        if tail.count < steps.count - 1 {
            separator("› …")
            x += 4
        }
        for step in tail where x < limit {
            separator("›")
            put(step)
        }
        if map.style != .cosmos { canvas.put("\(tree.allocatedSize(of: map.focus).formattedBytes) · \(DiskMapText.itemCount(tree.fileCount(of: map.focus)))", x: area.x + 1, y: area.y + 1, width: room, style: .dim) }
    }

    /// What waits for the Trash.
    private func dock(_ area: Area, _ canvas: inout TerminalCanvas) {
        let map = model.diskMap, y = area.y + 1
        canvas.card(area, Orbit.card)
        let button = button("Review…", "review", x: area.right - 11, y: y, isMain: true, on: &canvas) { map.beginReview() }
        let size = DiskMapText.size(map.pile.totalBytes, isLowerBound: map.pile.isIncomplete), end = area.right - button - 4
        canvas.put(size, endingAt: end, y: y, style: .bold)
        var x = area.x + 3
        x += canvas.put("Discard Pile", x: x, y: y, style: .bold) + 2
        let last = end - size.count - 2
        for (index, item) in map.pile.items.enumerated() {
            let words = TerminalCanvas.fit(item.name, to: 20) + " ×", width = TerminalCanvas.width(of: words) + 2, id = "unstage-\(item.node)"
            guard x + width + (index + 1 < map.pile.items.count ? 5 : 0) <= last else {
                canvas.put("+\(map.pile.items.count - index)", x: x, y: y, width: last - x, style: .dim)
                break
            }
            canvas.pill(words, x: x, y: y, color: isHot(id) ? 0x7a2f3c : Orbit.row)
            addTarget(Area(x: x, y: y, width: width, height: 1), id, click: { _ in map.unstage(item.node) })
            x += width + 1
        }
    }

    private func rows(_ tree: ScanTree) -> [TerminalRow] {
        let map = model.diskMap, total = Double(max(tree.allocatedSize(of: map.focus), 1))
        var colors: [Int: UInt32] = [:]
        if let layout = map.layout { for element in layout.elements[layout.topLevel] { if let node = element.node { colors[node] = Orbit.branch(element.branch) } } }
        return map.listRows.map { row in
            let size = row.bytes.formattedBytes, share = Double(row.bytes) / total
            switch row.kind {
            case .node(let node):
                let isWhole = tree.flags(of: node).isDisjoint(with: [.unreadable, .incomplete]), isFolder = tree.isExpandable(node)
                return TerminalRow(
                    id: String(row.id), mark: map.pile.contains(node) ? .trash : .none, text: tree.name(of: node) + (isFolder ? "/" : ""), detail: isWhole ? "" : "not fully scanned", trailing: size,
                    color: colors[node] ?? Orbit.branch(nil), share: share, opensOnClick: isFolder, url: tree.url(of: node),
                    space: { map.pile.contains(node) ? map.unstage(node) : map.stage(node) }, enter: { map.open(.node(node)) }
                )
            case .smallerItems(let members):
                return TerminalRow(id: String(row.id), text: DiskMapText.smallerItems(members.count), style: .dim, trailing: size, color: Orbit.branch(nil), share: share, opensOnClick: true, enter: { map.showsAllSmallerItems = true })
            case .more(let count):
                return TerminalRow(id: String(row.id), text: "\(count.formatted()) more", style: .dim, trailing: size, share: share, opensOnClick: true, enter: { map.showMoreRows() })
            case .folderEntries: return TerminalRow(text: "Folder entries", style: .dim, trailing: size, indent: 1)
            case .inTrash(let item): return TerminalRow(mark: .trash, text: item.name, style: .dim, detail: "In \(Here.trash)", trailing: size)
            }
        }
    }

    private func facts(_ item: MapItem, _ tree: ScanTree) -> (name: String, bytes: UInt64, count: String) {
        switch item {
        case .node(let node): (tree.name(of: node), tree.allocatedSize(of: node), tree.flags(of: node).contains(.directory) ? DiskMapText.itemCount(tree.fileCount(of: node)) : "File")
        case .smallerItems(_, let members): (DiskMapText.smallerItems(members.count), members.reduce(0) { $0 + tree.allocatedSize(of: $1) }, "")
        }
    }

    /// What the pointer or the cursor is on, then everything in this folder.
    private func inspector(_ item: MapItem?, _ tree: ScanTree, _ area: Area, _ canvas: inout TerminalCanvas) {
        let map = model.diskMap
        canvas.card(area, Orbit.card)
        var inner = area.inset(2, 1)
        if let item, area.height >= 14 {
            let facts = facts(item, tree), isTall = area.height >= 26, node: Int? = if case .node(let node) = item { node } else { nil }
            let color = map.layout.flatMap { layout in element(of: item, layout).map { Orbit.branch(layout.elements[$0].branch) } } ?? Orbit.branch(nil)
            let head = inner.cut(2), total = tree.allocatedSize(of: map.focus)
            canvas.put("●", x: head.x + 2, y: head.y, style: TerminalStyle(foreground: color))
            if !isTall { canvas.put(facts.bytes.formattedBytes, endingAt: head.right - 2, y: head.y) }
            canvas.put(facts.name, x: head.x + 4, y: head.y, width: head.width - (isTall ? 6 : 17), style: .bold, middle: true)
            if let node { canvas.put(tree.url(of: node).deletingLastPathComponent().displayPath, x: head.x + 4, y: head.y + 1, width: head.width - 6, style: .dim, middle: true) }
            if isTall {
                let number = inner.cut(5)
                canvas.size(facts.bytes.formattedBytes, x: number.x + 2, y: number.y + 1, width: number.width - 2)
                for (title, value) in [("Of \(tree.name(of: map.focus))", DiskMapText.percent(facts.bytes, of: total)), ("Contains", facts.count)] {
                    let line = inner.cut(1)
                    canvas.put(value, endingAt: line.right - 2, y: line.y)
                    canvas.put(title, x: line.x + 2, y: line.y, width: line.width - value.count - 5, style: .dim)
                }
                _ = inner.cut(1)
            }
            let buttons = inner.cut(2)
            if let node {
                let isStaged = map.pile.contains(node)
                let width = button(isStaged ? "Take off pile" : "Discard Pile", "stage", x: buttons.x + 1, y: buttons.y, isMain: true, on: &canvas) { isStaged ? map.unstage(node) : map.stage(node) }
                button("\(Here.fileManager)", "finder", x: buttons.x + 2 + width, y: buttons.y, on: &canvas) { tree.url(of: node).revealInFinder() }
            }
            for x in inner.x + 2..<inner.right - 2 { canvas.edge(x, buttons.y + 1, "─", Orbit.line) }
        }
        draw(lists[name] ?? [], pane: name, in: inner, ground: Orbit.card, on: &canvas)
    }

    /// Cosmos has no list, so one line says what it is.
    private func info(_ item: MapItem?, _ tree: ScanTree, _ area: Area, _ canvas: inout TerminalCanvas) {
        guard let item else { return }
        let facts = facts(item, tree), map = model.diskMap, picture = map.layout?.picture
        var x = area.x + 1
        x += canvas.put(facts.name, x: x, y: area.y, width: 40, style: .bold, middle: true) + 2
        x += canvas.put(facts.bytes.formattedBytes, x: x, y: area.y) + 3
        var isFolder = false
        if case .node(let node) = item { isFolder = tree.isExpandable(node) }
        let words = ["\(DiskMapText.percent(facts.bytes, of: tree.allocatedSize(of: map.focus))) of \(tree.name(of: map.focus))", facts.count, isFolder ? picture?.scale.closer(by: 1).title ?? "" : ""].filter { !$0.isEmpty }
        x += canvas.put(words.joined(separator: " · "), x: x, y: area.y, width: area.right - x, style: .dim) + 3
        let hint = isFolder ? "click goes in, wheel down comes out" : "right click: Discard Pile"
        if x + hint.count < area.right { canvas.put(hint, endingAt: area.right, y: area.y, style: TerminalStyle(foreground: 0x6d7482)) }
    }

    // MARK: The map

    /// Draws the map or the frame of its flight. Returns what the pointer is on.
    private func draw(_ tree: ScanTree, chosen: MapItem?, in area: Area, _ canvas: inout TerminalCanvas) -> MapItem? {
        setMapSize(columns: area.width, rows: area.height)
        let map = model.diskMap, now = MapClock.now
        func fits(_ layout: MapLayout) -> Bool { layout.key.width == area.width * 8 && layout.key.height == area.height * 16 && layout.key.style == map.style }
        guard let layout = map.layout, fits(layout) else { return nil }
        if case .between(let outer, let inner, let way)? = map.flight?.frame(at: now), fits(outer) {
            canvas.draw(frame(outer, inner, way), in: area)
            return nil
        }
        if let pixels = map.fall?.frame(at: now) {
            canvas.draw(pixels, in: area)
            addTarget(area, "map", click: { _ in map.skipFall() })
            return nil
        }

        addTarget(area, "map", click: { [weak self] in self?.click($0, area) }, secondClick: { [weak self] mouse in
            if let node = self?.element(at: mouse.x, mouse.y, area).flatMap({ layout.elements[$0].node }) { map.pile.contains(node) ? map.unstage(node) : map.stage(node) }
        }, wheel: { [weak self] mouse, step in
            guard let self, isNewWheelTurn(), !map.isMoving else { return }
            if step > 0 { return map.goUp() }
            // One step at a time, also from a ring further out.
            guard let node = element(at: mouse.x, mouse.y, area).flatMap({ layout.elements[$0].node }) else { return }
            if let next = tree.path(to: node).drop(while: { $0 != map.focus }).dropFirst().first { map.drill(into: next) }
        })
        // On a name, the thing it names.
        let hovered = pointer.flatMap { pointer in isHot("map") ? element(at: pointer.x, pointer.y, area) : layout.elements.indices.first { isHot("thing-\($0)") || isHot("toggle-\($0)") } }
        let chosen = chosen.flatMap { element(of: $0, layout) }
        switch map.style {
        case .cosmos: if let picture = layout.picture { cosmos(picture, layout, chosen: chosen, hovered: hovered, area, &canvas) }
        case .treemap: treemap(layout, tree, colors(layout, chosen: chosen, hovered: hovered), chosen: chosen, area, &canvas)
        case .sunburst:
            let colors = colors(layout, chosen: chosen, hovered: hovered)
            var pixels = [UInt32](repeating: Orbit.background, count: area.width * area.height * 2)
            rings(layout, .still(layout), colors).paint(on: &pixels, width: area.width, centerX: Double(area.width) / 2, centerY: Double(area.height))
            canvas.draw(pixels, in: area)
            let facts = facts(hovered.map { layout.elements[$0].item } ?? .node(map.focus), tree), width = Int(MapLayout.chartRadius(in: layout.size) / 8 * MapLayout.holeRadius * 2) - 1
            let middle = Area(x: area.x + (area.width - width) / 2, y: 0, width: width, height: 1), y = area.y + area.height / 2
            let size = facts.bytes.formattedBytes
            if width >= size.count {
                canvas.put(facts.name, centeredIn: middle, y: y - 1, style: hovered == nil ? .dim : .plain)
                canvas.put(size, centeredIn: middle, y: y, style: .bold)
                if map.canGoUp, hovered == nil { canvas.put("↑ up", centeredIn: middle, y: y + 1, style: .dim) }
            } else if width >= 6 {
                for (line, words) in size.split(whereSeparator: \.isWhitespace).enumerated() { canvas.put(String(words), centeredIn: middle, y: y + line, style: line == 0 ? .bold : .dim) }
            }
        }
        return hovered.map { layout.elements[$0].item }
    }

    private func element(at x: Int, _ y: Int, _ area: Area) -> Int? {
        model.diskMap.layout?.element(at: CGPoint(x: Double(x - area.x) * 8 + 4, y: Double(y - area.y) * 16 + 8))
    }

    private func element(of item: MapItem, _ layout: MapLayout) -> Int? {
        layout.elements.firstIndex { $0.item == item } ?? { if case .node(let node) = item { layout.elements.firstIndex { $0.holds(node) } } else { nil } }()
    }

    /// A folder opens. A file is chosen, in its own folder if it is further in.
    private func click(_ mouse: TerminalMouse, _ area: Area) {
        let map = model.diskMap
        guard !map.isMoving, let layout = map.layout else { return }
        if layout.isInCenter(CGPoint(x: Double(mouse.x - area.x) * 8 + 4, y: Double(mouse.y - area.y) * 16 + 8)) { return map.goUp() }
        if let index = element(at: mouse.x, mouse.y, area) { choose(layout.elements[index].item) }
    }

    private func choose(_ item: MapItem) {
        let map = model.diskMap
        guard let tree = map.tree else { return }
        if case .node(let node) = item, !tree.isExpandable(node) {
            if let parent = tree.parent(of: node) { map.drill(into: parent) }
            map.select(item)
        } else if case .smallerItems = item, map.style == .cosmos {
            map.select(item)
        } else {
            map.open(item)
        }
    }

    /// Each element's colour: what is pointed at stands out, and the rest steps back.
    private func colors(_ layout: MapLayout, chosen: Int? = nil, hovered: Int? = nil) -> [UInt32] {
        let map = model.diskMap, staged = Set(map.pile.items.map(\.node))
        let spotlight = map.spotlight.flatMap { element(of: .node($0.node), layout) }, top = hovered ?? spotlight ?? chosen
        let back = hovered != nil ? 0.4 : spotlight != nil ? 0.72 : 0.16
        var lit: Set<Int> = [], queue = [top].compactMap { $0 }
        while let index = queue.popLast() {
            lit.insert(index)
            queue += layout.elements[index].children
        }
        return layout.elements.enumerated().map { index, element in
            var color = Orbit.branch(element.branch, depth: element.depth)
            if layout.key.style == .treemap {
                // Folders are darker than what is in them, so their contents read as tiles on them.
                color = Pixel.mix(Orbit.branch(element.branch), Orbit.background, element.children.isEmpty ? 0.34 + 0.04 * Double(element.depth) : min(0.6 + 0.07 * Double(element.depth), 0.8))
            }
            if element.item.isSmallerItems { color = Pixel.mix(color, Orbit.background, 0.45) }
            if let node = element.node, staged.contains(node) { color = Pixel.mix(color, 0x6b7079, 0.8) }
            if index == top { color = Pixel.mix(color, 0xffffff, 0.28) } else if top != nil, !lit.contains(index) { color = Pixel.mix(color, Orbit.background, back) }
            return color
        }
    }

    private func rings(_ layout: MapLayout, _ camera: MapCamera, _ colors: [UInt32]) -> TerminalRings {
        let radius = MapLayout.chartRadius(in: layout.size) / 8
        return TerminalRings(layout.elements.indices.compactMap { index in
            guard case .wedge(let start, let end) = layout.elements[index].shape, let place = camera.wedge(start: start, end: end, depth: layout.elements[index].depth) else { return nil }
            return TerminalRings.Piece(start: place.start, end: place.end, inner: place.inner * radius, outer: place.outer * radius, color: colors[index])
        })
    }

    /// The pixels between two folders.
    private func frame(_ outer: MapLayout, _ inner: MapLayout, _ way: Double) -> [UInt32] {
        if let from = outer.picture, let to = inner.picture { return CosmosZoom(outer: from, inner: to, node: inner.key.focus).frame(at: way) }
        let camera = MapCamera.between(outer: outer, inner: inner, way: way), width = outer.key.width / 8, height = outer.key.height / 8
        var pixels = [UInt32](repeating: Orbit.background, count: width * height)
        for (layout, camera, opacity) in [(outer, camera.outer, camera.outerOpacity), (inner, camera.inner, camera.innerOpacity)] where opacity > 0 {
            if layout.key.style == .sunburst {
                rings(layout, camera, colors(layout)).paint(on: &pixels, width: width, centerX: Double(width) / 2, centerY: Double(height) / 2, opacity: opacity)
            } else {
                let nothing: UInt32 = 0xFF00_0000
                var tiles = [UInt32](repeating: nothing, count: pixels.count)
                paint(layout, camera, colors(layout), on: &tiles, width: width)
                for index in pixels.indices where tiles[index] != nothing { pixels[index] = Pixel.mix(pixels[index], tiles[index], opacity) }
            }
        }
        return pixels
    }

    /// A tile in pixels. Shared edges round to the same pixel, and at rest to whole lines, so names have a line of their
    /// own.
    private func edges(_ tile: CGRect, _ camera: MapCamera?) -> (left: Int, top: Int, right: Int, bottom: Int) {
        let tile = camera?.tile(tile) ?? tile
        func line(_ y: Double) -> Int { camera == nil ? Int((y / 16).rounded()) * 2 : Int((y / 8).rounded()) }
        return (Int((tile.minX / 8).rounded()), line(tile.minY), Int((tile.maxX / 8).rounded()), line(tile.maxY))
    }

    private func paint(_ layout: MapLayout, _ camera: MapCamera?, _ colors: [UInt32], on pixels: inout [UInt32], width: Int) {
        let height = pixels.count / width
        for (index, element) in layout.elements.enumerated() {
            guard case .tile(let tile) = element.shape else { continue }
            var (left, top, right, bottom) = edges(tile, camera)
            // The folder shows through between its tiles.
            if right - left > 2, right != width { right -= 1 }
            if bottom - top > 2, bottom != height { bottom -= 1 }
            (left, top, right, bottom) = (max(left, 0), max(top, 0), min(right, width), min(bottom, height))
            guard left < right else { continue }
            for y in top..<max(top, bottom) { for x in left..<right { pixels[y * width + x] = colors[index] } }
        }
    }

    private func treemap(_ layout: MapLayout, _ tree: ScanTree, _ colors: [UInt32], chosen: Int?, _ area: Area, _ canvas: inout TerminalCanvas) {
        var pixels = [UInt32](repeating: Orbit.background, count: area.width * area.height * 2)
        paint(layout, nil, colors, on: &pixels, width: area.width)
        canvas.draw(pixels, in: area)
        for (index, element) in layout.elements.enumerated() {
            guard case .tile(let tile) = element.shape else { continue }
            let (left, top, right, bottom) = edges(tile, nil), width = right - left - 3, lines = (bottom - top) / 2, isFolder = !element.children.isEmpty
            guard width >= 3, lines >= 1 else { continue }
            let style = TerminalStyle(foreground: Orbit.text(on: colors[index]), isBold: isFolder || index == chosen), x = area.x + left + 1, y = area.y + top / 2
            let label = DiskMapText.label(for: element, in: tree), isStaged = element.node.map(model.diskMap.pile.contains) ?? false
            let quiet = TerminalStyle(foreground: Pixel.mix(style.foreground, colors[index], 0.25))
            let hasSize = isFolder && width > label.size.count + 6
            // A few letters and dots say nothing.
            guard width >= min(6, label.name.count) else { continue }
            canvas.put((isStaged ? "✓ " : "") + label.name, x: x, y: y, width: width - (hasSize ? label.size.count + 1 : 0), style: style, middle: true)
            if hasSize { canvas.put(label.size, endingAt: x + width, y: y, style: quiet) } else if !isFolder, lines > 2, width >= label.size.count { canvas.put(label.size, x: x, y: y + 1, style: quiet) }
        }
    }

    private func cosmos(_ picture: CosmosPicture, _ layout: MapLayout, chosen: Int?, hovered: Int?, _ area: Area, _ canvas: inout TerminalCanvas) {
        let map = model.diskMap, piled = Set(map.pile.items.map(\.node)), staged = Set(layout.elements.indices.filter { layout.elements[$0].node.map(piled.contains) ?? false })
        let marks = CosmosMarks(hovered: hovered, chosen: chosen, staged: staged, spotlight: map.spotlight.flatMap { element(of: .node($0.node), layout) })
        var pixels = picture.colors
        if !marks.isEmpty { for (index, paint) in marks.overlay(on: picture).enumerated() where paint != 0 { pixels[index] = Pixel.mix(pixels[index], paint & 0xFFFFFF, Double(paint >> 24) / 255) } }
        canvas.draw(pixels, in: area)
        if picture.things.isEmpty { canvas.put("Empty folder", centeredIn: area, y: area.y + area.height / 2) }
        let metrics = CosmosLabel.Metrics(letter: 1, line: 1, width: { text, _ in Double(TerminalCanvas.width(of: text.printable)) }, fit: { text, _, width in TerminalCanvas.fit(text.printable, to: Int(width)) })
        for label in CosmosLabel.place(on: picture, in: CGSize(width: area.width, height: area.height), chosen: chosen, hovered: hovered, metrics: metrics) {
            let ink = label.isChosen ? Orbit.ink : Orbit.text
            func plate(_ x: Int, _ y: Int, _ color: UInt32, _ share: Double) {
                if area.contains(x, y) { canvas.set(x, y, TerminalCanvas.Cell(background: Pixel.mix(canvas.ground(x, y), color, share))) }
            }
            let frame = Area(x: area.x + Int(label.frame.minX), y: area.y + Int(label.frame.minY), width: Int(label.frame.width.rounded(.up)), height: Int(label.frame.height))
            if let tick = label.tick { for x in area.x + Int(tick)..<max(area.x + Int(tick), frame.x - 1) { canvas.edge(x, frame.y, "─", 0x8d95a3) } }
            for y in frame.y..<frame.bottom { for x in frame.x - 1...frame.right { plate(x, y, label.isChosen ? Orbit.accent : 0x05070d, label.isChosen ? 1 : label.plate) } }
            for row in label.rows {
                canvas.put(row.text, x: area.x + Int(row.frame.minX), y: area.y + Int(row.frame.minY), style: TerminalStyle(foreground: row.isName ? ink : Pixel.mix(ink, label.isChosen ? Orbit.accent : 0x05070d, 0.15), isBold: row.isName))
            }
            addTarget(Area(x: frame.x - 1, y: frame.y, width: frame.width + 2, height: frame.height), "thing-\(label.thing)", click: { [weak self] _ in
                if !map.isMoving { self?.choose(layout.elements[label.thing].item) }
            }, secondClick: { _ in
                if let node = layout.elements[label.thing].node { map.pile.contains(node) ? map.unstage(node) : map.stage(node) }
            })
            if let button = label.button, let node = layout.elements[label.thing].node {
                let x = area.x + Int(button.minX), y = area.y + Int(button.minY), isStaged = staged.contains(label.thing), id = "toggle-\(label.thing)"
                for column in x..<x + 3 { plate(column, y, 0xffffff, isHot(id) ? 0.5 : 0.25) }
                canvas.put(isStaged ? "−" : "+", x: x + 1, y: y, style: TerminalStyle(foreground: ink, isBold: true))
                addTarget(Area(x: x, y: y, width: 3, height: 1), id, click: { _ in
                    map.select(.node(node))
                    isStaged ? map.unstage(node) : map.stage(node)
                })
            }
        }
    }
}
