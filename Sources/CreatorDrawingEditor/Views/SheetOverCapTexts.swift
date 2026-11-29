import CreatorDrawing
import CreatorStyle
import MetalUI

/// The sheet's text past MetalUI's 256 px re-key cap (gap DZ-d), laid out at the true zoom and drawn outside the canvas's shared
/// scale, so it stays sharp where a scaled raster would be upscaled. Each group is the texts of one layer, in that layer's
/// colours and, while its view is projected, at the layer's 0.4. It paints over every layer, in the layers' own order (frame, each
/// view, the selection); `==` reads the true zoom, so a zoom step re-evaluates it, but only when a text is in it.
struct SheetOverCapTexts: Component, Equatable {
    struct Group: Equatable {
        var texts: [SheetText]
        var ink: HexColor
        var warning: HexColor
        var opacity = 1.0
    }

    let groups: [Group]
    let zoom: Double
    let paperHeight: Double

    var content: some ElementGroup {
        ZStack(alignment: .topLeading) {
            ForEach(groups.indices, id: \.self) { index in
                ZStack(alignment: .topLeading) {
                    SheetTexts(
                        texts: groups[index].texts, zoom: zoom, paperHeight: paperHeight, ink: groups[index].ink,
                        warning: groups[index].warning)
                }
                .opacity(Float(groups[index].opacity))
            }
        }
    }
}
