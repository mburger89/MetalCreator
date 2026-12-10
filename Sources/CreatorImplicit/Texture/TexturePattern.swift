/// The pattern a texture cuts. 7d-2 adds hex, voronoi, image and field.
public enum TexturePattern: Hashable, Sendable {
    case knurl(KnurlPattern)

    /// A bound on `|grad K|` per millimetre of (u, v), for a depth of at most `depthMagnitude`.
    public func reliefSlope(depthMagnitude: Double) -> Double {
        switch self {
        case .knurl(let knurl): knurl.slope
        }
    }

    /// A bound on `|grad K|` per millimetre of space that does not go through (u, v).
    public func spatialSlope(depthMagnitude: Double) -> Double {
        switch self {
        case .knurl: 0
        }
    }

    /// The smallest feature in millimetres, or nil when there is none.
    public func finestDetail(depthMagnitude: Double) -> Double? {
        switch self {
        case .knurl(let knurl): knurl.finestDetail
        }
    }
}
