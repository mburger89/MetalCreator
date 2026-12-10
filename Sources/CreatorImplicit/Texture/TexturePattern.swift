import Foundation

/// The pattern a texture cuts. 7d-2 adds hex, voronoi, image and field.
public enum TexturePattern: Hashable, Sendable {
    case knurl(KnurlPattern)
    case hex(HexPattern)
    case voronoi(VoronoiPattern)

    /// A bound on `|grad K|` per millimetre of (u, v), for a depth of at most `depthMagnitude`.
    public func reliefSlope(depthMagnitude: Double) -> Double {
        switch self {
        case .knurl(let knurl): knurl.slope
        case .hex(let hex): tan(hex.flank) * max(hex.scaleU, hex.scaleV)
        case .voronoi(let voronoi): tan(voronoi.flank) * max(voronoi.scaleU, voronoi.scaleV)
        }
    }

    /// A bound on `|grad K|` per millimetre of space that does not go through (u, v).
    public func spatialSlope(depthMagnitude: Double) -> Double {
        switch self {
        case .knurl, .hex, .voronoi: 0
        }
    }

    /// The smallest feature in millimetres, or nil when there is none.
    public func finestDetail(depthMagnitude: Double) -> Double? {
        switch self {
        case .knurl(let knurl): knurl.finestDetail
        case .hex(let hex):
            // The smaller of the wall and the flank's run; a zero depth has no relief, so no detail.
            depthMagnitude > 0 ? min(hex.wall, depthMagnitude / tan(hex.flank)) / max(hex.scaleU, hex.scaleV) : nil
        case .voronoi(let voronoi):
            depthMagnitude > 0 ? min(voronoi.wall, depthMagnitude / tan(voronoi.flank)) / max(voronoi.scaleU, voronoi.scaleV) : nil
        }
    }
}
