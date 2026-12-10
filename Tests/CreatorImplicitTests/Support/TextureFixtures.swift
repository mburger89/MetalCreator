import CreatorGeometry
import CreatorGraph
import Foundation
@testable import CreatorImplicit

/// Texture solids over the `SyntheticTexture` charts, for the texture tests (7d-1).
enum TextureFixtures {
    static let degrees = Double.pi / 180

    /// A knurl closed round the chart's periodic coordinates (R6, F18).
    static func knurl(_ chart: TextureChart, families: Int = 2, pitch: Double = 1, angle: Double = 30) -> KnurlPattern {
        TextureClosure.knurl(families: families, pitch: pitch, angle: angle * degrees,
                             turns: (chart.firstTurn, chart.secondTurn)).pattern
    }

    static func layer(_ fixture: SyntheticTexture.Fixture, families: Int = 2, pitch: Double = 1, angle: Double = 30,
                      depth: Grading = .constant(-0.4), margin: Double = 1) -> TextureLayer {
        TextureLayer(chart: fixture.chart, pattern: .knurl(knurl(fixture.chart, families: families, pitch: pitch, angle: angle)),
                     depth: depth, margin: margin)
    }

    static func solid(_ fixture: SyntheticTexture.Fixture, families: Int = 2, pitch: Double = 1, angle: Double = 30,
                      depth: Grading = .constant(-0.4), margin: Double = 1) -> ImplicitSolid {
        .texture(fixture.body, [layer(fixture, families: families, pitch: pitch, angle: angle, depth: depth, margin: margin)])
    }

    /// −0.4 at x = −10 rising to +0.4 at x = 10.
    static var gradedDepth: Grading {
        let gradient = Field.linearGradient(plane: Plane(origin: Vector3(-10, 0, 0), normal: .unitX, xAxis: .unitY), length: 20)
        return Grading(field: .remap(gradient, fromLow: 0, fromHigh: 1, toLow: -0.4, toHigh: 0.4, clamped: true),
                       range: -0.4...0.4, slope: 0.8 / 20)
    }

    /// The solids of the pair test, by name, with a box that holds their chart.
    static func named(_ name: String) -> (solid: ImplicitSolid, box: BoundingBox)? {
        switch name {
        case "cylinder diamond":
            let f = SyntheticTexture.defaultCylinder
            return (solid(f), f.box)
        case "plate straight margin 0.1":
            let f = SyntheticTexture.defaultPlate
            return (solid(f, families: 1, angle: 0, margin: 0.1), f.box)
        case "torus diagonal":
            let f = SyntheticTexture.defaultTorus
            return (solid(f, families: 1), f.box)
        case "cone diamond":
            let f = SyntheticTexture.defaultCone
            return (solid(f), f.box)
        case "plate graded depth":
            let f = SyntheticTexture.defaultPlate
            return (solid(f, depth: gradedDepth), f.box)
        default:
            return patternNamed(name)
        }
    }

    static let names = ["cylinder diamond", "plate straight margin 0.1", "torus diagonal", "cone diamond", "plate graded depth"]
        + patternNames

    // MARK: The GPU fixtures (Task 7)

    /// The solids the GPU is held to the CPU on (`GPUFixtures.all`). Each periodic one is closed by `TextureClosure.knurl`.
    static var all: [(name: String, solid: ImplicitSolid)] {
        let plate = SyntheticTexture.defaultPlate
        let side = SyntheticTexture.defaultPlateSide
        let deeper = layer(side, families: 1, pitch: 1.5, angle: 20, depth: .constant(-0.25), margin: 0.5)
        return [
            ("knurl diamond, cylinder", solid(SyntheticTexture.defaultCylinder)),
            ("knurl straight, cylinder", solid(SyntheticTexture.defaultCylinder, families: 1, angle: 0)),
            ("knurl diagonal, torus", solid(SyntheticTexture.defaultTorus, families: 1)),
            ("knurl diamond, cone", solid(SyntheticTexture.defaultCone)),
            ("knurl straight, plate, graded depth", solid(plate, families: 1, angle: 0, depth: gradedDepth)),
            ("knurl diagonal, mirrored plate", solid(SyntheticTexture.defaultMirroredPlate, families: 1)),
            ("knurl diamond, two layers, plate", .texture(plate.body, [layer(plate), deeper])),
        ] + patternAll
    }

    /// 400 points on both sides of each periodic cut of the two cylinder fixtures and the torus (0.01 mm of surface either side of
    /// it), at depths −0.3, 0 and +0.3 mm from the face.
    static var wrapPoints: [(name: String, points: [Vector3])] {
        [("knurl diamond, cylinder", cylinderWrapPoints()), ("knurl straight, cylinder", cylinderWrapPoints()),
         ("knurl diagonal, torus", torusWrapPoints(cutting: true) + torusWrapPoints(cutting: false)),
        ] + patternWrapPoints
    }

    /// 400 points 0.01 mm of surface either side of the cylinder's cut, at depths −0.3, 0 and +0.3 mm from the face.
    static func cylinderWrapPoints() -> [Vector3] {
        let random = SeededRandom(seed: 31, stream: 8)
        let radius = 10.0
        return (0..<400).map { index in
            let angle = (index % 2 == 0 ? 1.0 : -1.0) * 0.01 / radius
            let r = radius + [-0.3, 0, 0.3][index % 3]
            return Vector3(r * cos(angle), r * sin(angle), 30 * random.unit(at: index) - 15)
        }
    }

    /// 400 points either side of one of the torus's two cuts.
    static func torusWrapPoints(cutting first: Bool) -> [Vector3] {
        let random = SeededRandom(seed: 31, stream: 8)
        let (major, minor) = (10.0, 5.0)
        return (0..<400).map { index in
            let sign = index % 2 == 0 ? 1.0 : -1.0
            let ring = minor + [-0.3, 0, 0.3][index % 3]
            let (theta, phi) = first ? (sign * 0.01 / major, 2 * Double.pi * random.unit(at: index))
                : (2 * Double.pi * random.unit(at: index), sign * 0.01 / minor)
            let across = major + ring * cos(phi)
            return Vector3(across * cos(theta), across * sin(theta), ring * sin(phi))
        }
    }

    /// 400 points on and near the cone's face: arc length 0.9 to 1.6 mm from the apex (inside the singular fade) and 2 to 3 mm from it.
    static var nearSingular: [(name: String, points: [Vector3])] {
        let random = SeededRandom(seed: 32, stream: 8)
        let (baseRadius, height) = (10.0, 15.0)
        let slant = (baseRadius * baseRadius + height * height).squareRoot()
        let (along, normal) = ((baseRadius / slant, height / slant), (height / slant, -baseRadius / slant))
        let points = (0..<400).map { index -> Vector3 in
            let arc = index % 2 == 0 ? 0.9 + 0.7 * random.unit(at: 3 * index) : 2 + random.unit(at: 3 * index)
            let angle = 2 * Double.pi * random.unit(at: 3 * index + 1)
            let off = 0.6 * random.unit(at: 3 * index + 2) - 0.3
            let r = arc * along.0 + off * normal.0
            return Vector3(r * cos(angle), r * sin(angle), arc * along.1 + off * normal.1)
        }
        return [("knurl diamond, cone", points)]
    }

    /// The names of `wrapPoints` and `nearSingular`, each with its set.
    static var agreementCases: [String] {
        wrapPoints.map { "wrap: " + $0.name } + nearSingular.map { "singular: " + $0.name }
    }

    static func agreementPoints(_ name: String) -> (solid: ImplicitSolid, points: [Vector3])? {
        let sets = wrapPoints.map { ("wrap: " + $0.name, $0) } + nearSingular.map { ("singular: " + $0.name, $0) }
        guard let found = sets.first(where: { $0.0 == name })?.1, let solid = all.first(where: { $0.name == found.name })?.solid
        else { return nil }
        return (solid, found.points)
    }
}
