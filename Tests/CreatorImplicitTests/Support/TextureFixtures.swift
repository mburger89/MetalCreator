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
            return nil
        }
    }

    static let names = ["cylinder diamond", "plate straight margin 0.1", "torus diagonal", "cone diamond", "plate graded depth"]
}
