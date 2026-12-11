import Foundation

/// R6: the one change that makes a knurl close round a periodic face.
public enum TextureClosure {
    public enum Change: Hashable, Sendable {
        /// The pitch was adjusted (one coordinate closes).
        case pitch(Double)
        /// The pattern was scaled along u and v; `faceAngle` is the groove angle on the face, in radians.
        case scaled(u: Double, v: Double, faceAngle: Double)
        /// A lattice's size was adjusted so a whole number of cells goes round (V5), in millimetres.
        case size(Double)
        /// A lattice was scaled along u and v so both coordinates close (V5).
        case stretched(u: Double, v: Double)
        /// Hex's rotation snapped to a class, in radians.
        case hexRotation(Double)
        /// A picture's rotation snapped to a quarter turn, in radians.
        case pictureRotation(Double)
    }

    private static let tolerance = 1e-6
    private static let axisEpsilon = 1e-9

    /// R6 for a knurl of `families` at `pitch` and `angle` on a face whose coordinates turn by `turns`
    /// (millimetres per turn, nil when open).
    public static func knurl(
        families: Int, pitch: Double, angle: Double, turns: (first: Double?, second: Double?)
    ) -> (pattern: KnurlPattern, change: Change?) {
        let typed = KnurlPattern(families: families, pitch: pitch, angle: angle)
        let cosA = abs(cos(angle))
        let sinA = abs(sin(angle))
        let first = turns.first.flatMap { cosA > axisEpsilon ? $0 : nil }
        let second = turns.second.flatMap { sinA > axisEpsilon ? $0 : nil }

        switch (first, second) {
        case (nil, nil):
            return (typed, nil)
        case let (turn?, nil):
            return closed(typed, round: turn * cosA)
        case let (nil, turn?):
            return closed(typed, round: turn * sinA)
        case let (cu?, cv?):
            let nu = max(1, ((cu * cosA) / pitch).rounded())
            let nv = max(1, ((cv * sinA) / pitch).rounded())
            let sigmaU = nu * pitch / (cu * cosA)
            let sigmaV = nv * pitch / (cv * sinA)
            let pattern = KnurlPattern(
                families: families, pitch: pitch, angle: angle, scaleU: sigmaU, scaleV: sigmaV)
            guard abs(sigmaU - 1) >= tolerance || abs(sigmaV - 1) >= tolerance else { return (pattern, nil) }
            let faceAngle = atan2(sin(angle) * sigmaV, cos(angle) * sigmaU)
            return (pattern, .scaled(u: sigmaU, v: sigmaV, faceAngle: faceAngle))
        }
    }

    /// One coordinate closes: `length` is `C · |n·e|`.
    private static func closed(_ typed: KnurlPattern, round length: Double) -> (KnurlPattern, Change?) {
        let count = max(1, (length / typed.pitch).rounded())
        let pitch = length / count
        let pattern = KnurlPattern(families: typed.families, pitch: pitch, angle: typed.angle)
        return (pattern, abs(pitch - typed.pitch) < tolerance ? nil : .pitch(pitch))
    }
}
