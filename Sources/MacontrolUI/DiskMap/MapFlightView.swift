import MacontrolCore
import SwiftUI

/// The map on its way from one folder to another, drawn again for every frame.
struct MapFlightView: View {
    let flight: MapFlight
    let tree: ScanTree

    var body: some View {
        TimelineView(.animation) { timeline in
            if let frame = flight.frame(at: timeline.date.timeIntervalSinceReferenceDate) {
                MapFlightFrame(frame: frame, tree: tree)
            } else if let goal = flight.layouts[flight.trip.goal] {
                // Until the finished map takes over.
                MapFlightFrame(frame: .still(goal), tree: tree)
            }
        }
        .accessibilityHidden(true)
    }
}

struct MapFlightFrame: View {
    let frame: MapFlight.Frame
    let tree: ScanTree

    var body: some View {
        switch frame {
        case .still(let layout):
            if let picture = layout.picture { CosmosImage(pixels: picture.colors, width: picture.width, height: picture.height).cosmosFrame() }
            else { MapFillLayer(layout: layout, tree: tree).equatable() }
        case .between(let outer, let inner, let way):
            if let outerPicture = outer.picture, let innerPicture = inner.picture {
                let zoom = CosmosZoom(outer: outerPicture, inner: innerPicture, node: inner.key.focus)
                CosmosImage(pixels: zoom.frame(at: way), width: outerPicture.width, height: outerPicture.height).cosmosFrame()
            } else {
                let camera = MapCamera.between(outer: outer, inner: inner, way: way)
                ZStack {
                    MapFillLayer(layout: outer, tree: tree, camera: camera.outer).equatable().opacity(camera.outerOpacity)
                    MapFillLayer(layout: inner, tree: tree, camera: camera.inner).equatable().opacity(camera.innerOpacity)
                }
                .clipped()
            }
        }
    }
}
