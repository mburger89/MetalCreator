import CreatorDrawing
import CreatorStyle
import MetalUI

/// One layer's text past MetalUI's 256 px re-key cap (gap DZ-d), laid out at the true zoom and drawn outside the canvas's shared
/// scale, so it stays sharp where a scaled raster would be upscaled. The canvas builds one per `Group` (the frame's, each shown
/// view's annotation and notice texts, the selection's), each `.equatable()` with a stable `id`, so a change to one view's text
/// rebuilds that group alone. Each paints over every layer, in the layers' own order. `==` reads the true zoom, so a zoom step
/// re-evaluates them, but only the groups that have a text.
struct SheetOverCapTexts: Component, Equatable {
    struct Group: Equatable, Identifiable {
        var id: String
        var texts: [SheetText]
        var ink: HexColor
        var warning: HexColor
        var opacity = 1.0
    }

    let group: Group
    let zoom: Double
    let paperHeight: Double

    var content: some ElementGroup {
        ZStack(alignment: .topLeading) {
            SheetTexts(
                texts: group.texts, zoom: zoom, paperHeight: paperHeight, ink: group.ink, warning: group.warning)
        }
        .opacity(Float(group.opacity))
    }
}
