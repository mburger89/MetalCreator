import CreatorDrawing
import CreatorGeometry
import CreatorStyle
import MetalUI

/// Everything of one view that draws over its linework (`SheetViewLayer`): its annotation strokes and every fill and text of the
/// view (label, notices, lettering), then the hovered line and the selection outline, in paper space. Its non-notice content draws
/// faded while the view is being projected; its notices stay at full strength. `==` compares the bucket's lineage and `revision`
/// in place of its arrays, so a pan, or a change to another view or to this view's linework, skips it; a dimension drag evaluates
/// only this layer of its view and the selection layer. `zoom` is the band's reference zoom, not the canvas's true one: the canvas
/// scales every layer, so `==` holds across a zoom step within a band. Text past MetalUI's re-key cap is left to the canvas.
struct SheetAnnotationLayer: Component, Equatable {
    let id: ViewID
    let bucket: SheetLayers.Bucket
    let frame: Rect2D
    let zoom: Double
    let paperHeight: Double
    let isPending: Bool
    let isSelected: Bool
    /// The one stroke of this view the pointer is near, redrawn in the highlight colour.
    let hovered: SheetStroke?
    let colors: DrawingColors
    let style: DrawingStyle

    nonisolated static func == (lhs: SheetAnnotationLayer, rhs: SheetAnnotationLayer) -> Bool {
        lhs.id == rhs.id && lhs.bucket.isSameVersion(as: rhs.bucket) && lhs.frame == rhs.frame && lhs.zoom == rhs.zoom
            && lhs.paperHeight == rhs.paperHeight && lhs.isPending == rhs.isPending && lhs.isSelected == rhs.isSelected
            && lhs.hovered == rhs.hovered && lhs.colors == rhs.colors && lhs.style == rhs.style
    }

    var content: some ElementGroup {
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                SheetStrokeGroups(
                    strokes: bucket.strokes, zoom: zoom, paperHeight: paperHeight, ink: colors.ink, style: style,
                    fills: bucket.fills, warning: colors.warning)
                SheetTexts(
                    scaling: bucket.texts.filter { !$0.isNotice }, reference: zoom, paperHeight: paperHeight, ink: colors.ink,
                    warning: colors.warning)
                if let hovered {
                    SheetStrokeGroups(
                        strokes: [hovered], zoom: zoom, paperHeight: paperHeight, ink: colors.highlight, style: style)
                }
                if isSelected {
                    let box = frame.insetBy(-1)
                    // Authored at 0.5 so that under the canvas's scale (0.71 to 1.41) the one-point floor, not the scale, sets the width.
                    Rectangle().strokeBorder(colors.highlight.color, lineWidth: Pixels(0.5))
                        .frame(width: (box.width * zoom).px, height: (box.height * zoom).px)
                        .offset(x: (box.min.x * zoom).px, y: ((paperHeight - box.max.y) * zoom).px)
                }
            }
            .opacity(isPending ? 0.4 : 1)
            // The view's problem and warnings stay at full strength over the faded lines.
            SheetTexts(
                scaling: bucket.texts.filter(\.isNotice), reference: zoom, paperHeight: paperHeight, ink: colors.ink,
                warning: colors.warning)
        }
    }
}
