import CreatorGeometry
import CreatorKernel
import Foundation
@testable import CreatorImplicit

/// Texture charts made from a surface written as a formula, through the same layout and assembler the kernel's answers go through
/// (7d-1): what a kernel would say about a face's nearest point, distance and border, without one. Every chart is at s = 0.25 and
/// β = 2, over a body whose signed distance is analytic where the library has a primitive and baked from the formula otherwise.
enum SyntheticTexture {
    static let spacing = 0.25
    static let bandDepth = 2.0

    /// A chart, the body it was masked against and the formulas it was made from.
    struct Fixture: Sendable {
        var chart: TextureChart
        var body: ImplicitSolid
        var layout: TextureChartLayout
        /// What the face says about any point.
        var face: @Sendable (Vector3) -> FaceTextureSample
        /// A box that holds the chart's grid.
        var box: BoundingBox
    }

    /// The default fixtures, made once: a chart costs a second or two in a debug build.
    static let defaultPlate = plate()
    static let defaultMirroredPlate = plate(mirrored: true)
    static let defaultPlateSide = plateSide()
    static let defaultCylinder = cylinder()
    static let defaultTorus = torus()
    static let defaultCone = cone()

    private static func clamp(_ x: Double, _ low: Double, _ high: Double) -> Double { min(max(x, low), high) }

    private static func angle(_ x: Double, _ y: Double) -> Double {
        let angle = atan2(y, x)
        return angle < 0 ? angle + 2 * Double.pi : angle
    }

    /// The box [−half, half]² × [0, top].
    private static func plateBody(top: Double, half: Double) -> ImplicitSolid {
        .moved(.box(halfSize: Vector3(half, half, top / 2), cornerRadius: 0),
               RigidMove(origin: Vector3(0, 0, top / 2), xAxis: .unitX, yAxis: .unitY, zAxis: .unitZ))
    }

    /// The top face of the plate: u is x (−x when `mirrored`, so (u, v) reads left-handed from outside), v is y, the depth is the
    /// height above it, and the border is the square's.
    static func plate(top: Double = 1, half: Double = 10, mirrored: Bool = false) -> Fixture {
        let facts = FaceParametrization(kind: .plane, uMid: 0, vMid: 0, uScale: 1, vScale: 1)
        return make(box: BoundingBox(min: Vector3(-14, -14, -3), max: Vector3(14, 14, 5)), facts: facts,
                    body: plateBody(top: top, half: half)) { p in
            let (x, y) = (clamp(p.x, -half, half), clamp(p.y, -half, half))
            let clamped = abs(x) == half || abs(y) == half
            return FaceTextureSample(u: mirrored ? -x : x, v: y, depth: p.z - top, distance: (p - Vector3(x, y, top)).length,
                                     boundary: clamped ? 0 : min(half - abs(x), half - abs(y)))
        }
    }

    /// The +x side of the same plate: u is y, v is z.
    static func plateSide(top: Double = 1, half: Double = 10) -> Fixture {
        let facts = FaceParametrization(kind: .plane, uMid: 0, vMid: 0, uScale: 1, vScale: 1)
        return make(box: BoundingBox(min: Vector3(6, -14, -4), max: Vector3(14, 14, 5)), facts: facts,
                    body: plateBody(top: top, half: half)) { p in
            let (y, z) = (clamp(p.y, -half, half), clamp(p.z, 0, top))
            let clamped = abs(y) == half || z == 0 || z == top
            return FaceTextureSample(u: y, v: z, depth: p.x - half, distance: (p - Vector3(half, y, z)).length,
                                     boundary: clamped ? 0 : min(half - abs(y), z, top - z))
        }
    }

    /// The side of the cylinder `.cylinder(radius, halfHeight: halfLength + 1)`, z in [−halfLength, halfLength]: u is the angle in
    /// [0, 2π) with scale `radius`, v is z + halfLength.
    static func cylinder(radius: Double = 10, halfLength: Double = 19) -> Fixture {
        let facts = FaceParametrization(kind: .cylinder, uMid: Double.pi, vMid: halfLength, uScale: radius, vScale: 1,
                                        uPeriod: 2 * Double.pi)
        return make(box: BoundingBox(min: Vector3(-14, -14, -23), max: Vector3(14, 14, 23)), facts: facts,
                    body: .cylinder(radius: radius, halfHeight: halfLength + 1)) { p in
            let across = (p.x * p.x + p.y * p.y).squareRoot()
            let z = clamp(p.z, -halfLength, halfLength)
            return FaceTextureSample(u: angle(p.x, p.y), v: z + halfLength, depth: across - radius,
                                     distance: ((across - radius) * (across - radius) + (p.z - z) * (p.z - z)).squareRoot(),
                                     boundary: abs(p.z) < halfLength ? halfLength - abs(p.z) : 0)
        }
    }

    /// A torus about the Z axis: both coordinates are angles and there is no border.
    /// It is built at 0.5 mm, a coarser chart than the others: a torus at 0.25 mm is a million samples, slow in a debug build.
    static func torus(major: Double = 10, minor: Double = 5, spacing: Double = 0.5) -> Fixture {
        let facts = FaceParametrization(kind: .torus, uMid: Double.pi, vMid: Double.pi, uScale: major, vScale: minor,
                                        uPeriod: 2 * Double.pi, vPeriod: 2 * Double.pi)
        @Sendable func signed(_ p: Vector3) -> Double {
            let across = (p.x * p.x + p.y * p.y).squareRoot() - major
            return (across * across + p.z * p.z).squareRoot() - minor
        }
        let body = ImplicitSolid.baked(BlocksFixture.make(origin: Vector3(-20, -20, -20), spacing: 0.5, blocks: 10, signed),
                                       label: "torus")
        return make(box: BoundingBox(min: Vector3(-20, -20, -9), max: Vector3(20, 20, 9)), facts: facts, body: body,
                    spacing: spacing) { p in
            let across = (p.x * p.x + p.y * p.y).squareRoot() - major
            let depth = signed(p)
            return FaceTextureSample(u: angle(p.x, p.y), v: angle(across, p.z), depth: depth, distance: abs(depth), boundary: nil)
        }
    }

    /// The side of a cone with its apex at the origin, its axis along +Z and its base at z = `height`: u is the angle with the mean
    /// radius as its scale, v is the arc length from the apex. The border is the base circle.
    static func cone(baseRadius: Double = 10, height: Double = 15) -> Fixture {
        let slant = (baseRadius * baseRadius + height * height).squareRoot()
        let (along, normal) = ((baseRadius / slant, height / slant), (height / slant, -baseRadius / slant))
        @Sendable func segment(_ q: (Double, Double), from a: (Double, Double), to b: (Double, Double)) -> Double {
            let (ab, aq) = ((b.0 - a.0, b.1 - a.1), (q.0 - a.0, q.1 - a.1))
            let t = clamp((aq.0 * ab.0 + aq.1 * ab.1) / (ab.0 * ab.0 + ab.1 * ab.1), 0, 1)
            return ((aq.0 - t * ab.0) * (aq.0 - t * ab.0) + (aq.1 - t * ab.1) * (aq.1 - t * ab.1)).squareRoot()
        }
        @Sendable func signed(_ p: Vector3) -> Double {
            let q = ((p.x * p.x + p.y * p.y).squareRoot(), p.z)
            let distance = min(segment(q, from: (0, 0), to: (baseRadius, height)), segment(q, from: (baseRadius, height), to: (0, height)))
            return q.0 <= q.1 * baseRadius / height && q.1 <= height ? -distance : distance
        }
        let body = ImplicitSolid.baked(BlocksFixture.make(origin: Vector3(-14, -14, -6), spacing: 0.5, blocks: 7, signed),
                                       label: "cone")
        let facts = FaceParametrization(kind: .cone, uMid: Double.pi, vMid: 0, uScale: 5, vScale: 1, uPeriod: 2 * Double.pi,
                                        hasDegenerateEdge: true)
        return make(box: BoundingBox(min: Vector3(-14, -14, -3), max: Vector3(14, 14, 21)), facts: facts, body: body) { p in
            let q = ((p.x * p.x + p.y * p.y).squareRoot(), p.z)
            let a = clamp(q.0 * along.0 + q.1 * along.1, 0, slant)
            let off = (q.0 - a * along.0, q.1 - a * along.1)
            return FaceTextureSample(u: angle(p.x, p.y), v: a, depth: off.0 * normal.0 + off.1 * normal.1,
                                     distance: (off.0 * off.0 + off.1 * off.1).squareRoot(), boundary: a >= slant ? 0 : slant - a)
        }
    }

    /// A chart over `box`: the blocks near the solid by `candidates`, those with a sample within the stored reach of the face kept
    /// by `keeping`, the samples from `face`, assembled.
    private static func make(box: BoundingBox, facts: FaceParametrization, body: ImplicitSolid, spacing: Double = SyntheticTexture.spacing,
                             face: @escaping @Sendable (Vector3) -> FaceTextureSample) -> Fixture {
        let evaluation = CPUEvaluation()
        let solidDistance = { (p: Vector3) in evaluation.distance(body, at: p) }
        let reach = TextureChartLayout.storedReach(bandDepth: bandDepth, spacing: spacing)
        let found = TextureChartLayout.candidates(over: box, spacing: spacing, reach: reach, bakeSlack: spacing,
                                                  solidDistance: solidDistance)
        let kept = found.blocks.filter { block in
            found.grid.keeping([block]).storedPoints.contains { face($0).distance <= reach }
        }
        let layout = found.grid.keeping(kept)
        let chart = TextureChartAssembler.assemble(layout: layout, facts: facts, samples: layout.storedPoints.map(face),
                                                   bandDepth: bandDepth, wantedSpacing: spacing, solidDistance: solidDistance)
        return Fixture(chart: chart, body: body, layout: layout, face: face, box: box)
    }
}
