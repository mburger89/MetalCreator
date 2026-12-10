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

    /// One layer's term. Its six channels go where every baked distance goes; the header (flags, the slots of the first coordinate's
    /// cosine and sine, the second's, the mask and the boundary, then the number of families) goes to the integers, and the radii, the
    /// pitch, the angle's cosine and sine, the scales and the margin to the floats. The depth is read first, since a graded one adds
    /// to the floats itself.
    private mutating func term(_ layer: TextureLayer, at p: String) throws(ImplicitCompileError) -> String {
        switch layer.pattern {
        case .knurl(let knurl):
            usesTextures = true
            let depth = try grading(layer.depth, at: p)
            let chart = layer.chart
            let channels = [chart.first, chart.firstSine ?? chart.first, chart.second, chart.secondSine ?? chart.second,
                            chart.mask, chart.boundary,
            ]
            let slots = channels.map { register($0) }
            let header = integers.count
            let flags = (chart.firstSine == nil ? 0 : 1) | (chart.secondSine == nil ? 0 : 2)
            integers += [Int32(flags)] + slots.flatMap { [Int32($0.integers), Int32($0.parameters)] } + [Int32(knurl.families)]
            let floats = parameters.count
            let radii = chart.radii
            // The handedness (V10) is a multiply in place, never an added float: the offsets are literals in the source (F19).
            parameters += [radii.first ?? 1, radii.second ?? 1, knurl.pitch, cos(knurl.angle), sin(knurl.angle),
                           knurl.scaleU * chart.handedness, knurl.scaleV, layer.margin,
            ].map { Float($0) }
            return declare("textureKnurl(\(dialect.environment)\(header), \(floats), \(p), \(depth))")
        }
    }
}
