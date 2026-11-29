import CreatorGeometry
import CreatorStyle
import Foundation
import MetalUI
import MetalUITesting
import Testing

@testable import CreatorDrawing
@testable import CreatorDrawingEditor

/// Sheet lettering at an octave-band reference zoom under the canvas's shared scale (drawings zoom-text plan R1, R2, R5).
@MainActor
@Suite("Sheet text zoom")
struct SheetTextZoomTests {
    @Test func referenceIsTheNearestPowerOfTwo() {
        #expect(SheetTextZoom.reference(for: 1) == 1)
        #expect(SheetTextZoom.reference(for: 1.4) == 1)
        #expect(SheetTextZoom.reference(for: 1.42) == 2)
        #expect(SheetTextZoom.reference(for: 3) == 4)
        #expect(SheetTextZoom.reference(for: 0.3) == 0.25)
        #expect(SheetTextZoom.reference(for: 40) == 32)
        for zoom in [0.05, 0.1, 0.7, 1.5, 6, 40] {
            let ratio = zoom / SheetTextZoom.reference(for: zoom)
            #expect(ratio >= pow(2, -0.5) && ratio <= pow(2, 0.5), "zoom \(zoom): scale \(ratio)")
        }
    }

    @Test func uprightMeansAngleZeroModuloATurn() {
        func text(_ angle: Double) -> SheetText {
            SheetText(run: DrawingText.layout("A", height: 3.5), original: "A", origin: .zero, height: 3.5, angle: angle)
        }
        for angle in [0, -0.0, 2 * Double.pi, -2 * Double.pi] { #expect(SheetTextZoom.isUpright(text(angle)), "angle \(angle)") }
        for angle in [Double.pi / 2, .pi, 1e-3] { #expect(!SheetTextZoom.isUpright(text(angle)), "angle \(angle)") }
    }

    #if canImport(MetalUITestingSnapshot)
    /// The ink's left edge and lowest row (the baseline of "H1") in points, over a white sheet.
    private func inkEdges(of content: some ElementGroup, scaleFactor: Double = 2) async throws -> (left: Double, baseline: Double) {
        let window = try await DrawingWindow.open(size: Size(width: Pixels(700), height: Pixels(300))) { content }
        let image = try PixelImage(window: window.window)
        var left: Int?, bottom: Int?
        for y in 0..<image.height {
            for x in 0..<image.width where image.luminance(x, y) < 200 {
                left = min(left ?? x, x)
                bottom = max(bottom ?? y, y)
            }
        }
        return (Double(try #require(left)) / scaleFactor, Double(try #require(bottom) + 1) / scaleFactor)
    }

    /// A text laid out at the band's reference and drawn under the canvas's `zoom / reference` lands where one laid out at the true
    /// zoom does, upright or turned (DZ-a: a rotated text rides the same scale).
    @Test(arguments: [(0.3, 0.0), (1.7, 0.0), (12.0, 0.0), (22.0, 0.0), (1.7, Double.pi / 2), (12.0, Double.pi / 2)])
    func textUnderTheSharedScaleLandsWhereItDidBefore(zoom: Double, angle: Double) async throws {
        let text = SheetText(
            run: DrawingText.layout("H1", height: 3.5), original: "H1", origin: Vector2(20, 30), height: 3.5, angle: angle)
        let ink = ColorTheme.dracula.colors.drawingInk
        let reference = SheetTextZoom.reference(for: zoom)
        let scaled = try await inkEdges(of: Color.white.overlay(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                SheetTexts(texts: [text], zoom: reference, paperHeight: 40, ink: ink, warning: ink)
            }
            .scaleEffect(zoom / reference, anchor: .topLeading)
        })
        let direct = try await inkEdges(of: Color.white.overlay(alignment: .topLeading) {
            SheetTextView(text: text, zoom: zoom, paperHeight: 40, color: ink)
        })
        // Baselines sit within a point on both paths (MetalUI draws glyphs at the device-pixel ascent, DZ-e), and the two agree.
        #expect(abs(scaled.left - direct.left) <= 1, "left edge \(scaled.left) against \(direct.left) at zoom \(zoom), angle \(angle)")
        #expect(abs(scaled.baseline - direct.baseline) <= 1, "baseline \(scaled.baseline) against \(direct.baseline) at zoom \(zoom)")
        if angle == 0 {
            #expect(abs(scaled.baseline - 10 * zoom) <= 1, "scaled baseline \(scaled.baseline) against \(10 * zoom) at zoom \(zoom)")
        }
    }

    private func text(height: Double, angle: Double = 0) -> SheetText {
        SheetText(run: DrawingText.layout("H1", height: height), original: "H1", origin: Vector2(5, 30), height: height, angle: angle)
    }

    /// The cap is read at the top of the band (`reference * sqrt 2`), so it holds for every zoom in the band, and a turned text is
    /// treated like an upright one.
    @Test func aTextRidesTheScaleOnlyWhileItsBandsEmFitsMetalUIsRekeyCap() {
        #expect(SheetTextZoom.isScaled(text(height: 3.5), reference: 16), "em 3.5 mm: 390 px at 2x past zoom 26.3, band top 22.6")
        #expect(!SheetTextZoom.isScaled(text(height: 3.5), reference: 32))
        #expect(!SheetTextZoom.isScaled(text(height: 7), reference: 16))
        #expect(SheetTextZoom.isScaled(text(height: 7), reference: 8))
        #expect(SheetTextZoom.isScaled(text(height: 3.5, angle: .pi / 2), reference: 1), "rotated text is scaled too")
        let both = [text(height: 3.5), text(height: 7)]
        #expect(SheetTextZoom.scaled(both, reference: 16).count == 1)
        #expect(SheetTextZoom.overCap(both, reference: 16).count == 1)
    }

    /// A text past the cap is drawn at the true zoom in `SheetOverCapTexts`, so it renders exactly as `SheetTextView` does (sharp).
    @Test(arguments: [(3.5, 40.0), (7.0, 20.0)])
    func textPastTheCapRendersAtTheTrueZoom(height: Double, zoom: Double) async throws {
        let sheetText = text(height: height)
        let ink = ColorTheme.dracula.colors.drawingInk
        #expect(!SheetTextZoom.isScaled(sheetText, reference: SheetTextZoom.reference(for: zoom)))
        func render(_ content: some ElementGroup) async throws -> PixelImage {
            let window = try await DrawingWindow.open(size: Size(width: Pixels(900), height: Pixels(500)), scaleFactor: 2) { content }
            return try PixelImage(window: window.window)
        }
        let viaSheet = try await render(Color.white.overlay(alignment: .topLeading) {
            SheetOverCapTexts(groups: [.init(texts: [sheetText], ink: ink, warning: ink)], zoom: zoom, paperHeight: 40)
        })
        let direct = try await render(Color.white.overlay(alignment: .topLeading) {
            SheetTextView(text: sheetText, zoom: zoom, paperHeight: 40, color: ink)
        })
        #expect(viaSheet.width == direct.width && viaSheet.height == direct.height)
        var differing = 0, inked = 0
        for y in 0..<direct.height {
            for x in 0..<direct.width {
                if direct.luminance(x, y) < 200 { inked += 1 }
                if viaSheet.luminance(x, y) != direct.luminance(x, y) { differing += 1 }
            }
        }
        #expect(inked > 0)
        #expect(differing == 0, "\(differing) pixels differ at zoom \(zoom), height \(height)")
    }

    @Test func warningTextKeepsItsColourInBothGroups() async throws {
        let warning = HexColor(0xFF0000)
        let ink = HexColor(0x000000)
        func lost(_ angle: Double, at origin: Vector2) -> SheetText {
            SheetText(
                run: DrawingText.layout("HHHH", height: 6), original: "HHHH", origin: origin, height: 6, angle: angle, isLost: true)
        }
        let upright = lost(0, at: Vector2(10, 80)), turned = lost(.pi / 2, at: Vector2(70, 30))
        let window = try await DrawingWindow.open(scaleFactor: 2) {
            ZStack(alignment: .topLeading) {
                Color.white.frame(width: 400.px, height: 400.px)
                SheetTexts(texts: [upright, turned], zoom: 3, paperHeight: 100, ink: ink, warning: warning)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        let image = try PixelImage(window: window.window)
        func red(_ x0: Double, _ x1: Double, _ y0: Double, _ y1: Double) -> Int {
            var n = 0
            for x in stride(from: x0, through: x1, by: 0.5) {
                for y in stride(from: y0, through: y1, by: 0.5) {
                    let p = image.rgb(atPoint: x, y)
                    if p.r > 180 && p.g < 90 && p.b < 90 { n += 1 }
                }
            }
            return n
        }
        #expect(red(30, 100, 40, 66) > 0, "the upright lost text is in the warning colour")
        #expect(red(185, 215, 100, 210) > 0, "the rotated lost text is in the warning colour")
    }
    #endif
}
