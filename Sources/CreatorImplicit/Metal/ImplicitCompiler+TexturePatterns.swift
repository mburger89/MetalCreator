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

    /// Image: the integers get `[where the picture starts in the images, its width, its height, edges (0 tiled, 1 untiled)]`, laid out
    /// for `imageValue`, and the floats `[width, height, cos r, sin r, offsetU, offsetV, turnU or 0, turnV or 0]`, after the margin and
    /// scales. A picture already in the tree keeps its place instead of being appended again (F20).
    mutating func image(_ pattern: ImagePattern, _ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        texturePieces.formUnion([.frame, .image])
        let depth = try grading(layer.depth, at: p)
        let (header, floats) = chartHeader(layer)
        let start: Int32
        if let stored = textureImages[pattern.image] {
            start = stored
        } else {
            start = Int32(images.count)
            images += pattern.image.pixels.map(Float.init)
            textureImages[pattern.image] = start
        }
        integers += [start, Int32(pattern.image.width), Int32(pattern.image.height), pattern.tiled ? 0 : 1]
        parameters += [layer.margin, pattern.scaleU * layer.chart.handedness, pattern.scaleV,
                       pattern.width, pattern.height, cos(pattern.rotation), sin(pattern.rotation), pattern.offsetU, pattern.offsetV,
                       pattern.turnU ?? 0, pattern.turnV ?? 0,
        ].map { Float($0) }
        return declare("textureImage(\(dialect.environment)\(header), \(floats), \(p), \(depth))")
    }

    /// Field (V8): the depth, then the field's statements, then the layer's header, which is the common 13 integers and 5 floats
    /// with nothing after them (the margin and two unit scales; a field reads no chart coordinates). The call gets the field's value,
    /// which the library holds to 0 to 1.
    mutating func field(_ grading: Grading, _ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        texturePieces.formUnion([.frame, .field])
        let depth = try self.grading(layer.depth, at: p)
        let value = try self.grading(grading, at: p)
        let (header, floats) = chartHeader(layer)
        parameters += [layer.margin, 1, 1].map { Float($0) }
        return declare("textureField(\(dialect.environment)\(header), \(floats), \(p), \(depth), \(value))")
    }
}
