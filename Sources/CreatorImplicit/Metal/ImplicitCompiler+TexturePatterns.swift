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

    /// Voronoi: the integers get `[style, where the stream start is in the tables, cellsU or 0, cellsV or 0]` and the tables the start's
    /// low then high word (read as `fieldNoise` reads its starts); the floats `[size, wall/2, tan flank]`, after the margin and scales.
    mutating func voronoi(_ voronoi: VoronoiPattern, _ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        texturePieces.formUnion([.frame, .walls, .voronoi])
        let depth = try grading(layer.depth, at: p)
        let (header, floats) = chartHeader(layer)
        let start = voronoi.streamStart
        integers += [voronoi.cells ? 1 : 0, Int32(tables.count), Int32(voronoi.cellsU ?? 0), Int32(voronoi.cellsV ?? 0)]
        tables += [Int32(truncatingIfNeeded: start & 0xFFFF_FFFF), Int32(truncatingIfNeeded: start >> 32)]
        parameters += [layer.margin, voronoi.scaleU * layer.chart.handedness, voronoi.scaleV,
                       voronoi.size, voronoi.wall / 2, tan(voronoi.flank),
        ].map { Float($0) }
        return declare("textureVoronoi(\(dialect.environment)\(header), \(floats), \(p), \(depth))")
    }
}
