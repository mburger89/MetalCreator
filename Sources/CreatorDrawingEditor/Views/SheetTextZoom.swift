import CreatorDrawing
import CreatorStyle
import Foundation
import MetalUI

/// The zoom the sheet's layers are built at (drawings zoom-text plan R1, R2; DZ-b). A layer is built at `reference(for:)`, the
/// power of two nearest the current zoom, and the canvas draws every layer under one scale of `zoom / reference`, so a zoom step
/// inside one octave band re-evaluates no layer and MetalUI re-rasterises text and paths on its own 2^(1/8) ladder.
enum SheetTextZoom {
    /// `2^round(log2(zoom))`: the applied scale `zoom / reference` stays within [2^-0.5, 2^0.5].
    static func reference(for zoom: Double) -> Double {
        guard zoom > 0, zoom.isFinite else { return 1 }
        return pow(2, log2(zoom).rounded())
    }

    /// Whether the text's angle is a whole number of turns. Such text is drawn with no rotation at all.
    static func isUpright(_ text: SheetText) -> Bool {
        text.angle.remainder(dividingBy: 2 * .pi) == 0
    }

    /// MetalUI's `TextZoom.maximumEmPixels` (Sources/MetalUI/TextZoom.swift:20, internal): re-keying never rasterises a glyph
    /// beyond this em in device pixels, so a larger text is upscaled from its reference raster (gap DZ-d).
    static let maximumEmPixels = 256.0
    /// The largest backing scale factor a window has (R7).
    static let largestBackingScale = 2.0

    /// Whether the text rides the canvas's shared scale: its em at the top of the band (`reference * sqrt 2`, the largest zoom the
    /// band holds), in device pixels at the largest backing scale, is within MetalUI's re-key cap. Rotation does not matter since
    /// DZ-a. It reads the reference only, so a layer's `==` stays true across a band; a text that fails is drawn at the true zoom
    /// in the canvas's over-cap group, which keeps it sharp.
    @MainActor static func isScaled(_ text: SheetText, reference: Double) -> Bool {
        SheetTextView.em(height: text.height, zoom: reference * 2.0.squareRoot()) * largestBackingScale <= maximumEmPixels
    }

    /// The texts that ride the shared scale at `reference`.
    @MainActor static func scaled(_ texts: [SheetText], reference: Double) -> [SheetText] {
        texts.filter { isScaled($0, reference: reference) }
    }

    /// The texts past the cap at `reference`.
    @MainActor static func overCap(_ texts: [SheetText], reference: Double) -> [SheetText] {
        texts.filter { !isScaled($0, reference: reference) }
    }
}

extension SheetText {
    /// The same text with angle 0.
    var uprighted: SheetText {
        var copy = self
        copy.angle = 0
        return copy
    }
}
