#if canImport(MetalUITestingSnapshot)
import CreatorGeometry
import MetalUI
import MetalUITesting
import Testing

@testable import CreatorDrawing
@testable import CreatorDrawingEditor

/// Strokes between the MetalUI path ladder's rungs: the sheet canvas draws its layers under one `scaleEffect(zoom / reference)`
/// (gap DZ-b), and the floor of one point keeps a hairline in view.
extension SheetCanvasRenderTests {
    /// DZ-b: the canvas draws the layers under `scaleEffect(zoom / reference)` and puts `minimumScreenLineWidth(1)` over them, so
    /// a stroke zoomed out between rungs (0.3 is 1.2 times the reference 0.25; 0.36 is 0.72 times the reference 0.5) is still one point wide.
    @Test(arguments: [0.3, 0.36, 0.7, 1.3])
    func aStrokeStaysAtLeastOnePointWideWhenZoomedOut(zoom: Double) async throws {
        let f = try await open(
            lines: [line(Vector2(-40, 10), Vector2(40, 10)), line(Vector2(-40, -10), Vector2(40, -10), .smooth)], zoom: zoom)
        let image = try PixelImage(window: f.window.window)
        let x = 20 + 148 * zoom
        for y in [115.0, 95.0] {
            let rowY = 20 + (210 - y) * zoom
            // The ink's coverage along the column, in points: an anti-aliased hairline spreads over two pixels, so count shades.
            var coverage = 0.0
            for py in Int((rowY - 1.5) * 2)..<Int((rowY + 1.5) * 2) { coverage += Double(255 - image.luminance(Int(x * 2), py)) / 255 }
            coverage /= 2
            #expect(coverage >= 0.8 && coverage <= 1.4, "line at \(y) mm: \(coverage) points of ink at zoom \(zoom)")
        }
    }

    /// Between rungs a wide stroke keeps its width: 0.5 mm at zoom 5.6 (the reference is 4) is 2.8 points, not the 2.0 of the reference.
    @Test func aWideStrokeKeepsItsWidthBetweenRungs() async throws {
        let f = try await open(
            lines: [line(Vector2(-40, 10), Vector2(40, 10)), line(Vector2(-40, -10), Vector2(40, -10), .smooth)], zoom: 5.6)
        let image = try PixelImage(window: f.window.window)
        let rowY = 20 + (210 - 115) * 5.6
        let drawn = image.darkLength(column: 20 + 148 * 5.6, from: rowY - 8, to: rowY + 8)
        #expect(abs(drawn - 2.8) <= 0.4, "\(drawn) points at zoom 5.6")
    }

    /// The sheet's border lines stay on the paper's right and bottom edges, to within a point, below the reference (scale under 1,
    /// where the unscaled group is larger than the paper) and above it (0.36 is 0.72 times 0.5; 0.7 is 1.4 times 0.5).
    @Test(arguments: [0.36, 0.7])
    func theBorderStaysWhereItIsOnTheRightAndBottomEdges(zoom: Double) async throws {
        let f = try await open(lines: [line(Vector2(-40, 10), Vector2(40, 10))], zoom: zoom)
        let layers = try #require(f.harness.model.layers)
        let paper = try #require(f.harness.model.picture).size
        let border = try #require(layers.frame.strokes.compactMap { Optional($0.bounds) }.reduce(nil as Rect2D?) { $0?.union($1) ?? $1 })
        let image = try PixelImage(window: f.window.window)
        // Ink within a point and a half of where a border at `border.max.x` or `border.min.y` belongs.
        func inked(x0: Double, x1: Double, y0: Double, y1: Double) -> Bool {
            for px in Int(x0 * 2)..<Int(x1 * 2) {
                for py in Int(y0 * 2)..<Int(y1 * 2) where image.luminance(px, py) < 200 { return true }
            }
            return false
        }
        let right = 20 + border.max.x * zoom, rowY = 20 + (paper.y - 0.6 * paper.y) * zoom
        #expect(inked(x0: right - 1.5, x1: right + 1.5, y0: rowY - 0.5, y1: rowY + 0.5), "right border at \(right) at zoom \(zoom)")
        let bottom = 20 + (paper.y - border.min.y) * zoom, colX = 20 + 0.25 * paper.x * zoom
        #expect(inked(x0: colX - 0.5, x1: colX + 0.5, y0: bottom - 1.5, y1: bottom + 1.5), "bottom border at \(bottom) at zoom \(zoom)")
    }
}
#endif
