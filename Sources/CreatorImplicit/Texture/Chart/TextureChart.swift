import CreatorGeometry
import Foundation

/// A face measured on a sparse band of samples (7d-1, surface textures): at every stored sample, where the nearest point of the face
/// is in (u, v) in millimetres, the distance from there to the face's border, and a mask (R3) that is 1 where a texture may show and
/// 0 where it must not, baked from how far the sample is from the face, whether the face is the solid's nearest surface there and how
/// far the map is from a singular cell. Evaluation is then three lookups, however curved the face.
///
/// A coordinate in which the face closes on itself is stored as a cosine and a sine, as `FaceChart` does. Unstored blocks read 0 in the
/// mask and the boundary channel, so a point outside the band has no texture. Made once per face and tolerance (`TextureChartCache`)
/// and equal by identity.
public final class TextureChart: Hashable, Sendable {
    /// The most the boundary channel reports: a face's margin is never wider.
    public static let boundaryCap = 20.0
    /// The most samples stored; the baker coarsens the spacing past it.
    public static let maximumSamples = 2_000_000
    /// The finest spacing a chart is baked at.
    public static let finestSpacing = 0.25

    public let spacing: Double
    /// The spacing asked for; `spacing` is larger when the sample cap forced a coarser chart.
    public let wantedSpacing: Double
    /// β (R4): the mask is full to here and zero from 0.5 mm farther.
    public let bandDepth: Double
    /// The first coordinate: millimetres from the face's middle along u, or (periodic) the cosine of its angle, with `firstSine`.
    public let first: DistanceBlocks
    public let firstSine: DistanceBlocks?
    public let second: DistanceBlocks
    public let secondSine: DistanceBlocks?
    /// M (R3), 0 where unstored.
    public let mask: DistanceBlocks
    /// b′ (R2): the distance to the border less `rimShrink`, held to `boundaryCap`, 0 where unstored.
    public let boundary: DistanceBlocks
    /// κ (R2).
    public let rimShrink: Double
    /// The length in millimetres of one turn of a periodic coordinate (the period times the scale).
    public let firstTurn: Double?
    public let secondTurn: Double?
    /// The measured slopes of the channels (R8): `L_M`, `L_b` and `L_uv`.
    public let maskSlope: Double
    public let boundarySlope: Double
    public let coordinateSlope: Double
    /// The least distance from the face of a stored sample with band · onFace above 0 and a singular factor below 1, or nil when there is
    /// none: the texture fades out that deep (T13, R12), so a fade shows only where the depth reaches it.
    public let singularDepth: Double?
    /// `FaceParametrization.largestStretch` (R5).
    public let largestStretch: Double
    /// +1 when (u, v) reads right-handed seen from outside the part, -1 when it is mirrored (V10). Every pattern reads `handedness · u`.
    public let handedness: Double

    public init(spacing: Double, wantedSpacing: Double, bandDepth: Double, first: DistanceBlocks, firstSine: DistanceBlocks?,
                second: DistanceBlocks, secondSine: DistanceBlocks?, mask: DistanceBlocks, boundary: DistanceBlocks, rimShrink: Double,
                turns: (first: Double?, second: Double?), slopes: (mask: Double, boundary: Double, coordinate: Double),
                singularDepth: Double?, largestStretch: Double, handedness: Double = 1) {
        self.spacing = spacing
        self.wantedSpacing = wantedSpacing
        self.bandDepth = bandDepth
        self.first = first
        self.firstSine = firstSine
        self.second = second
        self.secondSine = secondSine
        self.mask = mask
        self.boundary = boundary
        self.rimShrink = rimShrink
        firstTurn = turns.first
        secondTurn = turns.second
        maskSlope = slopes.mask
        boundarySlope = slopes.boundary
        coordinateSlope = slopes.coordinate
        self.singularDepth = singularDepth
        self.largestStretch = largestStretch
        self.handedness = handedness
    }

    /// True when the sample cap made the spacing coarser than the spacing a chart is baked at (a tolerance finer than the finest spacing
    /// asks for more than the chart ever gives, so reaching the cap from there is no loss).
    public var isCoarsened: Bool { spacing > max(wantedSpacing, TextureChart.finestSpacing) * 1.001 }

    /// Millimetres per radian of a periodic coordinate (its turn over 2π).
    public var radii: (first: Double?, second: Double?) {
        (firstTurn.map { $0 / (2 * Double.pi) }, secondTurn.map { $0 / (2 * Double.pi) })
    }

    /// The (u, v) of the nearest point of the face to `p` in millimetres, as `FaceMap` reads a face chart.
    public func coordinates(at p: Vector3) -> (u: Double, v: Double) {
        func value(_ cosine: DistanceBlocks, _ sine: DistanceBlocks?, _ radius: Double?) -> Double {
            guard let sine, let radius else { return cosine.channelValue(at: p) }
            return atan2(sine.channelValue(at: p), cosine.channelValue(at: p)) * radius
        }
        let radii = self.radii
        return (value(first, firstSine, radii.first), value(second, secondSine, radii.second))
    }

    /// The blocks, for the memory count and the GPU.
    public var allBlocks: [DistanceBlocks] { [first, firstSine, second, secondSine, mask, boundary].compactMap { $0 } }

    public var estimatedBytes: Int { allBlocks.reduce(0) { $0 + $1.estimatedBytes } + 256 }

    public static func == (lhs: TextureChart, rhs: TextureChart) -> Bool { lhs === rhs }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
