import Foundation

/// The Metal and HLSL for a surface texture (7d-1, §5.2): `body − t₁ − t₂ − …`, each term `textureKnurl` of one layer, the twin of
/// `CPUEvaluation.texture`. Both dialects come from this one walk.
extension ImplicitCompiler.Generator {
    /// The body, then one `v = previous − term` statement per layer, in layer order.
    mutating func texture(_ body: ImplicitSolid, _ layers: [TextureLayer], at p: String) throws(ImplicitCompileError) -> String {
        var result = try solid(body, at: p)
        for layer in layers {
            let term = try term(layer, at: p)
            result = declare("\(result) - \(term)")
        }
        return result
    }

    /// The header every layer shares: the six channels where every baked distance goes, then the 13 integers (the flags and the six
    /// slot pairs) and the two radii. `integers` and `floats` are where this layer's header starts; the pattern appends the rest.
    mutating func chartHeader(_ layer: TextureLayer) -> (integers: Int, floats: Int) {
        let chart = layer.chart
        let channels = [chart.first, chart.firstSine ?? chart.first, chart.second, chart.secondSine ?? chart.second,
                        chart.mask, chart.boundary,
        ]
        let slots = channels.map { register($0) }
        let header = integers.count
        let flags = (chart.firstSine == nil ? 0 : 1) | (chart.secondSine == nil ? 0 : 2)
        integers += [Int32(flags)] + slots.flatMap { [Int32($0.integers), Int32($0.parameters)] }
        let floats = parameters.count
        let radii = chart.radii
        parameters += [radii.first ?? 1, radii.second ?? 1].map { Float($0) }
        return (header, floats)
    }

    /// One layer's term. The depth is read first, since a graded one adds to the floats itself. The knurl's header is the chart's
    /// (`chartHeader`), the number of families, then the pitch, the angle's cosine and sine, the scales and the margin; a 7d-2 pattern's
    /// is the chart's, then the margin and the scales, then its own (`+TexturePatterns`).
    private mutating func term(_ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        switch layer.pattern {
        case .knurl(let knurl):
            usesTextures = true
            let depth = try grading(layer.depth, at: p)
            let (header, floats) = chartHeader(layer)
            integers.append(Int32(knurl.families))
            // The handedness (V10) is a multiply in place, never an added float: the offsets are literals in the source (F19).
            parameters += [knurl.pitch, cos(knurl.angle), sin(knurl.angle),
                           knurl.scaleU * layer.chart.handedness, knurl.scaleV, layer.margin,
            ].map { Float($0) }
            return declare("textureKnurl(\(dialect.environment)\(header), \(floats), \(p), \(depth))")
        case .hex(let hex):
            return try self.hex(hex, layer, at: p)
        case .voronoi(let voronoi):
            return try self.voronoi(voronoi, layer, at: p)
        case .image(let image):
            return try self.image(image, layer, at: p)
        case .field(let grading):
            return try self.field(grading, layer, at: p)
        }
    }
}
