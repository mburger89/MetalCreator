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

    /// Between rungs a wide stroke keeps its width: 0.5 mm at zoom 4.5 (the reference is 4) is 2.25 points.
    @Test func aWideStrokeKeepsItsWidthBetweenRungs() async throws {
        let f = try await open(
            lines: [line(Vector2(-40, 10), Vector2(40, 10)), line(Vector2(-40, -10), Vector2(40, -10), .smooth)], zoom: 4.5)
        let image = try PixelImage(window: f.window.window)
        let rowY = 20 + (210 - 115) * 4.5
        let drawn = image.darkLength(column: 20 + 148 * 4.5, from: rowY - 8, to: rowY + 8)
        #expect(abs(drawn - 2.25) <= 0.75, "\(drawn) points at zoom 4.5")
    }
}
#endif
