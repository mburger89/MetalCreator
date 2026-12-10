import Foundation

/// The 7d-2 patterns' layers in Metal and HLSL: each follows `chartHeader` with the margin and the scales every pattern reads
/// (V9), then its own numbers.
extension ImplicitCompiler.Generator {
    /// Hex: the style goes to the integers (0 Ridges, 1 Cells) and `[size, cos r, sin r, wall/2, tan flank]` to the floats, after
    /// `[margin, scaleU · handedness, scaleV]`.
    mutating func hex(_ hex: HexPattern, _ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        texturePieces.formUnion([.frame, .walls, .hex])
        let depth = try grading(layer.depth, at: p)
        let (header, floats) = chartHeader(layer)
        integers.append(hex.cells ? 1 : 0)
        parameters += [layer.margin, hex.scaleU * layer.chart.handedness, hex.scaleV,
                       hex.size, cos(hex.rotation), sin(hex.rotation), hex.wall / 2, tan(hex.flank),
        ].map { Float($0) }
        return declare("textureHex(\(dialect.environment)\(header), \(floats), \(p), \(depth))")
    }
}
