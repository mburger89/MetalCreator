import CreatorGeometry

/// The texture case of the reference evaluation (7d-1, §5.2). Task 7's MSL and HLSL are its twins.
extension CPUEvaluation {
    /// `body − t₁ − t₂ − …`, in layer order.
    func texture(_ body: ImplicitSolid, _ layers: [TextureLayer], at p: Vector3) -> Double {
        var result = distance(body, at: p)
        for layer in layers { result -= term(layer, at: p) }
        return result
    }

    /// `M · S(b′) · K` for one layer at `p`.
    private func term(_ layer: TextureLayer, at p: Vector3) -> Double {
        let chart = layer.chart
        let mask = chart.mask.channelValue(at: p)
        guard mask > 0 else { return 0 }
        let fade = Self.smoothstep(chart.boundary.channelValue(at: p) / layer.margin)
        guard fade > 0 else { return 0 }
        let (u, v) = layer.patternCoordinates(at: p)
        let depth = value(layer.depth, at: p)
        // A field reads the point, not the chart's coordinates (V8): the mask and the fade still apply.
        if case .field(let grading) = layer.pattern { return mask * fade * depth * min(max(value(grading, at: p), 0), 1) }
        let relief = switch layer.pattern {
        case .knurl(let knurl): knurl.relief(u: u, v: v, depth: depth)
        case .hex(let hex): hex.relief(u: u, v: v, depth: depth)
        case .voronoi(let voronoi): voronoi.relief(u: u, v: v, depth: depth)
        case .image(let image): image.relief(u: u, v: v, depth: depth)
        case .field: 0.0
        }
        return mask * fade * relief
    }

    /// `t²(3 − 2t)` with `t` clamped to 0...1.
    static func smoothstep(_ x: Double) -> Double {
        let t = min(max(x, 0), 1)
        return t * t * (3 - 2 * t)
    }
}
