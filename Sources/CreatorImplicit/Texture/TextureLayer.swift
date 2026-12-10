import CreatorGeometry

/// One textured face of a `texture` solid (7d-1): the face's chart, the pattern cut into it, how deep, and how far from the face's
/// border it fades in. The value cut at a point is `M · S(b′) · K` (R3, R8): the chart's mask, the margin's smoothstep of the
/// chart's boundary channel and the pattern's relief.
public struct TextureLayer: Hashable, Sendable {
    public let chart: TextureChart
    public let pattern: TexturePattern
    public let depth: Grading
    public let margin: Double

    public init(chart: TextureChart, pattern: TexturePattern, depth: Grading, margin: Double) {
        precondition(margin > 0, "the margin divides the border distance, so it must be positive (the node limits it to 0.1 to 20)")
        self.chart = chart
        self.pattern = pattern
        self.depth = depth
        self.margin = margin
    }

    /// The pattern's (u, v) as every pattern reads them (V10): the chart's coordinates with u turned by its handedness, so a picture
    /// or a diagonal reads the same from outside a face whose parameters run left-handed.
    public func patternCoordinates(at p: Vector3) -> (u: Double, v: Double) {
        let (u, v) = chart.coordinates(at: p)
        return (chart.handedness * u, v)
    }

    /// V11's per-layer term: `D̄ · (L_M + 1.5 · L_b ÷ margin) + L_D + P · L_uv + F`, with D̄ the depth's magnitude.
    /// The product rule: `|∇(M · S · K)| ≤ D̄ · |∇M| + D̄ · |∇S| + |∇K|`, and for K, `|∇K| ≤ |∇D| + P · |∇(u, v)| + F`, where P is the
    /// pattern's `reliefSlope` and F its `spatialSlope`.
    public var lipschitz: Double {
        let reach = depth.magnitude
        return reach * (chart.maskSlope + 1.5 * chart.boundarySlope / margin) + depth.slope
            + pattern.reliefSlope(depthMagnitude: reach) * chart.coordinateSlope + pattern.spatialSlope(depthMagnitude: reach)
    }

    /// The pattern's smallest feature in millimetres.
    public var finestDetail: Double? { pattern.finestDetail(depthMagnitude: depth.magnitude) }
}

extension TextureLayer {
    /// The pixels an Image layer holds (V9: 2 bytes each in the node's picture, counted per layer as the field's `.image` is).
    var pictureBytes: Int {
        if case .image(let image) = pattern { image.image.byteCount } else { 0 }
    }
}
