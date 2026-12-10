import CreatorGeometry
import Foundation
@testable import CreatorImplicit

/// The 7d-2 pattern fixtures (F11): `TextureFixtures.all`, `names`, `named` and `wrapPoints` concatenate these lists, so a task
/// that adds a pattern edits only this file.
extension TextureFixtures {
    /// A hex closed round the chart's periodic coordinates (V5); angles in degrees.
    static func hexLayer(_ fixture: SyntheticTexture.Fixture, size: Double = 3, rotation: Double = 20, wall: Double = 0.4,
                         flank: Double = 45, cells: Bool = false, depth: Double = 0.5, margin: Double = 1) -> TextureLayer {
        let closed = TextureClosure.hex(size: size, rotation: rotation * degrees, wall: wall, flank: flank * degrees, cells: cells,
                                        turns: (fixture.chart.firstTurn, fixture.chart.secondTurn))
        return TextureLayer(chart: fixture.chart, pattern: .hex(closed.pattern), depth: .constant(depth), margin: margin)
    }

    static func hexSolid(_ fixture: SyntheticTexture.Fixture, size: Double = 3, rotation: Double = 20, wall: Double = 0.4,
                         flank: Double = 45, cells: Bool = false, depth: Double = 0.5, margin: Double = 1) -> ImplicitSolid {
        .texture(fixture.body, [hexLayer(fixture, size: size, rotation: rotation, wall: wall, flank: flank, cells: cells, depth: depth,
                                         margin: margin),
        ])
    }

    /// A Voronoi closed round the chart's periodic coordinates (V5, V6); angles in degrees.
    static func voronoiLayer(_ fixture: SyntheticTexture.Fixture, size: Double = 3, seed: Int = 7, wall: Double = 0.4,
                             flank: Double = 45, cells: Bool = false, depth: Double = 0.5, margin: Double = 1) -> TextureLayer {
        let closed = TextureClosure.voronoi(size: size, seed: seed, wall: wall, flank: flank * degrees, cells: cells,
                                            turns: (fixture.chart.firstTurn, fixture.chart.secondTurn))
        return TextureLayer(chart: fixture.chart, pattern: .voronoi(closed.pattern), depth: .constant(depth), margin: margin)
    }

    static func voronoiSolid(_ fixture: SyntheticTexture.Fixture, size: Double = 3, seed: Int = 7, wall: Double = 0.4,
                             flank: Double = 45, cells: Bool = false, depth: Double = 0.5, margin: Double = 1) -> ImplicitSolid {
        .texture(fixture.body, [voronoiLayer(fixture, size: size, seed: seed, wall: wall, flank: flank, cells: cells, depth: depth,
                                             margin: margin),
        ])
    }

    static var patternAll: [(name: String, solid: ImplicitSolid)] {
        patternNames.compactMap { name in patternNamed(name).map { (name, $0.solid) } }
    }

    static let patternNames = [
        "hex ridges, plate", "hex cells, cylinder", "hex ridges, torus", "hex ridges flank 80 margin 0.1, plate",
        "voronoi ridges, plate", "voronoi cells, cylinder", "voronoi ridges, torus", "voronoi ridges flank 80 margin 0.1, plate",
        "voronoi cells, two cells round, cylinder",
    ]

    static func patternNamed(_ name: String) -> (solid: ImplicitSolid, box: BoundingBox)? {
        switch name {
        case "hex ridges, plate":
            let f = SyntheticTexture.defaultPlate
            return (hexSolid(f, size: 3, rotation: 20, wall: 0.4, flank: 45, cells: false, depth: 0.5, margin: 1), f.box)
        case "hex cells, cylinder":
            let f = SyntheticTexture.defaultCylinder
            return (hexSolid(f, size: 2, rotation: 0, wall: 0.3, flank: 60, cells: true, depth: -0.4), f.box)
        case "hex ridges, torus":
            let f = SyntheticTexture.defaultTorus
            return (hexSolid(f, size: 2, rotation: 0, wall: 0.3, flank: 45, cells: false, depth: -0.3), f.box)
        case "hex ridges flank 80 margin 0.1, plate":
            let f = SyntheticTexture.defaultPlate
            return (hexSolid(f, size: 2, rotation: 0, wall: 0.2, flank: 80, cells: false, depth: -0.4, margin: 0.1), f.box)
        case "voronoi ridges, plate":
            let f = SyntheticTexture.defaultPlate
            return (voronoiSolid(f, size: 3, seed: 7, wall: 0.4, flank: 45, cells: false, depth: 0.5), f.box)
        case "voronoi cells, cylinder":
            let f = SyntheticTexture.defaultCylinder
            return (voronoiSolid(f, size: 2.5, seed: 1, wall: 0.3, flank: 45, cells: true, depth: -0.4), f.box)
        case "voronoi ridges, torus":
            let f = SyntheticTexture.defaultTorus
            return (voronoiSolid(f, size: 2, seed: 3, wall: 0.3, flank: 45, cells: false, depth: -0.3), f.box)
        case "voronoi ridges flank 80 margin 0.1, plate":
            let f = SyntheticTexture.defaultPlate
            return (voronoiSolid(f, size: 2, seed: 2, wall: 0.2, flank: 80, cells: false, depth: -0.4, margin: 0.1), f.box)
        case "voronoi cells, two cells round, cylinder":
            let f = SyntheticTexture.defaultCylinder
            return (voronoiSolid(f, size: 31.4, seed: 5, wall: 0.4, flank: 45, cells: true, depth: -0.4), f.box)
        default:
            return nil
        }
    }

    static var patternWrapPoints: [(name: String, points: [Vector3])] {
        [("hex cells, cylinder", cylinderWrapPoints()),
         ("hex ridges, torus", torusWrapPoints(cutting: true) + torusWrapPoints(cutting: false)),
         ("voronoi cells, cylinder", cylinderWrapPoints()),
         ("voronoi cells, two cells round, cylinder", cylinderWrapPoints()),
         ("voronoi ridges, torus", torusWrapPoints(cutting: true) + torusWrapPoints(cutting: false)),
        ]
    }
}
