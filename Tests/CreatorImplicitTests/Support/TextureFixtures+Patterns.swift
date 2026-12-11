import CreatorGeometry
import CreatorGraph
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

    /// A picture closed round the chart's periodic coordinates (V5, V7); angles in degrees.
    static func imageLayer(_ fixture: SyntheticTexture.Fixture, image: GreyImage, width: Double, rotation: Double = 0,
                           offsetU: Double = 0, offsetV: Double = 0, tiled: Bool = false, depth: Double = 0.4,
                           margin: Double = 1) -> TextureLayer {
        let typed = ImagePattern(image: image, width: width, rotation: rotation * degrees, offsetU: offsetU, offsetV: offsetV, tiled: tiled)
        let closed = TextureClosure.image(typed, turns: (fixture.chart.firstTurn, fixture.chart.secondTurn))
        return TextureLayer(chart: fixture.chart, pattern: .image(closed.pattern), depth: .constant(depth), margin: margin)
    }

    /// `GPUFixtures.picture` unless another is given; nil if the picture could not be made.
    static func imageSolid(_ fixture: SyntheticTexture.Fixture, image: GreyImage? = GPUFixtures.picture, width: Double,
                           rotation: Double = 0, offsetU: Double = 0, offsetV: Double = 0, tiled: Bool = false, depth: Double = 0.4,
                           margin: Double = 1) -> ImplicitSolid? {
        image.map { picture in
            .texture(fixture.body, [imageLayer(fixture, image: picture, width: width, rotation: rotation, offsetU: offsetU,
                                               offsetV: offsetV, tiled: tiled, depth: depth, margin: margin),
            ])
        }
    }

    /// A Field layer: the grading is held to 0 to 1 by the pattern, the depth multiplies it (V8).
    static func fieldLayer(_ fixture: SyntheticTexture.Fixture, grading: Grading, depth: Double = 0.4, margin: Double = 1) -> TextureLayer {
        TextureLayer(chart: fixture.chart, pattern: .field(grading), depth: .constant(depth), margin: margin)
    }

    static func fieldSolid(_ fixture: SyntheticTexture.Fixture, grading: Grading, depth: Double = 0.4,
                           margin: Double = 1) -> ImplicitSolid {
        .texture(fixture.body, [fieldLayer(fixture, grading: grading, depth: depth, margin: margin)])
    }

    /// −1 at x = −10 rising to 2 at x = 10 (0.5 at x = 0), over −1 to 2.
    static var fieldRamp: Grading {
        GPUFixtures.graded(.add(.constant(-1), .linearGradient(plane: Plane(origin: Vector3(-10, 0, 0), normal: .unitX, xAxis: .unitY),
                                                                length: 20.0 / 3)), range: -1...2)
    }

    static var patternAll: [(name: String, solid: ImplicitSolid)] {
        patternNames.compactMap { name in patternNamed(name).map { (name, $0.solid) } }
    }

    static let patternNames = [
        "hex ridges, plate", "hex cells, cylinder", "hex ridges, torus", "hex ridges flank 80 margin 0.1, plate",
        "voronoi ridges, plate", "voronoi cells, cylinder", "voronoi ridges, torus", "voronoi ridges flank 80 margin 0.1, plate",
        "voronoi cells, two cells round, cylinder",
        "image untiled, plate", "image tiled, cylinder", "image untiled across the cut, cylinder", "image untiled, mirrored plate",
        "image on two layers, plate", "mixed patterns, nested, plate",
        "field noise, plate", "field gradient past one, cylinder",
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
            return fieldNamed(name)
        }
    }

    /// The Field fixtures of `patternNamed`, then the Image ones.
    private static func fieldNamed(_ name: String) -> (solid: ImplicitSolid, box: BoundingBox)? {
        switch name {
        case "field noise, plate":
            let f = SyntheticTexture.defaultPlate
            let noise = GPUFixtures.graded(.noise(seed: 5, scale: 4, octaves: 2), range: 0...1)
            return (fieldSolid(f, grading: noise, depth: -0.4), f.box)
        case "field gradient past one, cylinder":
            let f = SyntheticTexture.defaultCylinder
            let ramp = GPUFixtures.graded(.linearGradient(plane: .xy, length: 10), range: -2...2)
            return (fieldSolid(f, grading: ramp, depth: 0.3), f.box)
        default:
            return imageNamed(name)
        }
    }

    /// The Image fixtures of `patternNamed` (split off to keep its complexity down).
    private static func imageNamed(_ name: String) -> (solid: ImplicitSolid, box: BoundingBox)? {
        switch name {
        case "image untiled, plate":
            let f = SyntheticTexture.defaultPlate
            return imageSolid(f, width: 12, rotation: 30, offsetU: 2, offsetV: -1, depth: 0.4).map { ($0, f.box) }
        case "image tiled, cylinder":
            let f = SyntheticTexture.defaultCylinder
            return imageSolid(f, width: 5, rotation: 10, tiled: true, depth: -0.3).map { ($0, f.box) }
        case "image untiled across the cut, cylinder":
            let f = SyntheticTexture.defaultCylinder
            return imageSolid(f, width: 8, offsetU: Double.pi * 10 - 1, depth: 0.3).map { ($0, f.box) }
        case "image untiled, mirrored plate":
            let f = SyntheticTexture.defaultMirroredPlate
            return imageSolid(f, width: 12, depth: 0.4).map { ($0, f.box) }
        case "image on two layers, plate":
            let (plate, side) = (SyntheticTexture.defaultPlate, SyntheticTexture.defaultPlateSide)
            return GPUFixtures.picture.map { picture in
                (.texture(plate.body, [imageLayer(plate, image: picture, width: 12, rotation: 30, offsetU: 2, offsetV: -1, depth: 0.4),
                                       imageLayer(side, image: picture, width: 6, depth: 0.4),
                ]), plate.box)
            }
        case "mixed patterns, nested, plate":
            return mixedPatterns().map { ($0, SyntheticTexture.defaultPlate.box) }
        default:
            return nil
        }
    }

    /// One tree holding a knurl, a hex, a Voronoi, a picture and a field layer, as nested Textures (a small plate), so every library piece
    /// is emitted together and compiled once for Metal and HLSL.
    private static func mixedPatterns() -> ImplicitSolid? {
        let plate = SyntheticTexture.defaultPlate
        guard let picture = GPUFixtures.picture else { return nil }
        let noise = GPUFixtures.graded(.noise(seed: 5, scale: 4, octaves: 2), range: 0...1)
        let inner = ImplicitSolid.texture(plate.body, [imageLayer(plate, image: picture, width: 12, rotation: 30, depth: 0.2)])
        let middle = ImplicitSolid.texture(inner, [hexLayer(plate, size: 3, wall: 0.4, depth: 0.2),
                                                   voronoiLayer(plate, size: 3, seed: 7, wall: 0.4, depth: -0.2),
        ])
        return .texture(middle, [layer(plate, depth: .constant(-0.2)), fieldLayer(plate, grading: noise, depth: 0.2)])
    }

    static var patternWrapPoints: [(name: String, points: [Vector3])] {
        [("hex cells, cylinder", cylinderWrapPoints()),
         ("hex ridges, torus", torusWrapPoints(cutting: true) + torusWrapPoints(cutting: false)),
         ("voronoi cells, cylinder", cylinderWrapPoints()),
         ("voronoi cells, two cells round, cylinder", cylinderWrapPoints()),
         ("voronoi ridges, torus", torusWrapPoints(cutting: true) + torusWrapPoints(cutting: false)),
         ("image tiled, cylinder", cylinderWrapPoints()),
         ("image untiled across the cut, cylinder", cylinderWrapPoints()),
         ("field gradient past one, cylinder", cylinderWrapPoints()),
        ]
    }
}
