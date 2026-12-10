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

    /// R8's per-layer term: `D̄ · (L_M + 1.5 · L_b ÷ margin) + L_D + max(σ) · L_uv`.
    public var lipschitz: Double {
        let reach = depth.magnitude
        return reach * (chart.maskSlope + 1.5 * chart.boundarySlope / margin) + depth.slope + patternSlope * chart.coordinateSlope
    }

    /// The pattern's smallest feature in millimetres.
    public var finestDetail: Double? {
        switch pattern {
        case .knurl(let knurl): knurl.finestDetail
        }
    }

    /// The largest `|∇w|` per millimetre of the chart's (u, v).
    private var patternSlope: Double {
        switch pattern {
        case .knurl(let knurl): knurl.slope
        }
    }
}
