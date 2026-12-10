import Foundation

/// A knurl: V grooves cut at a pitch, along one or two directions, in a face's (u, v) millimetres.
/// The pitch is already closed round a periodic face (`TextureClosure`, R6).
public struct KnurlPattern: Hashable, Sendable {
    /// 1 (Straight, Diagonal) or 2 (Diamond).
    public let families: Int
    /// Millimetres at right angles to the grooves, in (u′, v′).
    public let pitch: Double
    /// Radians from v; 0 for Straight.
    public let angle: Double
    public let scaleU: Double
    public let scaleV: Double

    public init(families: Int, pitch: Double, angle: Double, scaleU: Double = 1, scaleV: Double = 1) {
        self.families = families
        self.pitch = pitch
        self.angle = angle
        self.scaleU = scaleU
        self.scaleV = scaleV
    }

    /// The distance from the nearest groove centre, the smaller of the families'.
    public func grooveDistance(u: Double, v: Double) -> Double {
        let up = scaleU * u
        let vp = scaleV * v
        var best = family(angle: angle, u: up, v: vp)
        if families >= 2 {
            best = min(best, family(angle: -angle, u: up, v: vp))
        }
        return best
    }

    /// `sgn(depth) · max(0, |depth| − w)`; 0 at depth 0.
    public func relief(u: Double, v: Double, depth: Double) -> Double {
        if depth == 0 { return 0 }
        let cut = max(0, abs(depth) - grooveDistance(u: u, v: v))
        return depth < 0 ? -cut : cut
    }

    /// The smallest feature, in millimetres.
    public var finestDetail: Double { pitch / max(scaleU, scaleV) / 2 }

    /// The largest `|∇w|` per millimetre of (u, v).
    public var slope: Double { max(scaleU, scaleV) }

    private func family(angle: Double, u: Double, v: Double) -> Double {
        let q = u * cos(angle) - v * sin(angle)
        let x = q / pitch + 0.5
        return pitch * abs((x - x.rounded(.down)) - 0.5)
    }
}
