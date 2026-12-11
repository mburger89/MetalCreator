import CreatorGeometry
import CreatorGraph
import Foundation
import Testing
@testable import CreatorImplicit

/// The pattern cases of the `texture` solid on the CPU (7d-2): the value on the synthetic charts and the description.
struct TexturePatternSolidTests {
    private let evaluation = CPUEvaluation()

    @Test func aHexRidgeStandsOnThePlate() throws {
        let fixture = SyntheticTexture.defaultPlate
        let solid = try #require(TextureFixtures.patternNamed("hex ridges, plate")?.solid)
        // Rotation 20 degrees, size 3: a flat's midpoint is at (0, 1.5) in the pattern's frame.
        let r = 20 * TextureFixtures.degrees
        let wall = Vector3(-1.5 * sin(r), 1.5 * cos(r), 0.9)
        let centre = Vector3(0, 0, 0.9)
        let body = evaluation.distance(fixture.body, at: wall)
        #expect(abs(evaluation.distance(solid, at: wall) - (body - 0.5)) < 1e-9)
        #expect(abs(evaluation.distance(solid, at: centre) - evaluation.distance(fixture.body, at: centre)) < 1e-9)
    }

    @Test func theHexDescriptionNamesItsStyle() throws {
        let plate = SyntheticTexture.defaultPlate
        let ridges = TextureFixtures.hexSolid(plate, cells: false)
        let cells = TextureFixtures.hexSolid(plate, cells: true)
        #expect(ridges.description == "texture(\(plate.body.description), hex ridges, 1 face)")
        #expect(cells.description == "texture(\(plate.body.description), hex cells, 1 face)")
    }

    @Test func aVoronoiWallStandsOnThePlate() throws {
        let fixture = SyntheticTexture.defaultPlate
        let solid = try #require(TextureFixtures.patternNamed("voronoi ridges, plate")?.solid)
        guard case .texture(_, let layers) = solid, case .voronoi(let voronoi)? = layers.first?.pattern else {
            Issue.record("expected a voronoi layer")
            return
        }
        // Two Gabriel neighbours near the origin: no third seed is nearer their midpoint than half their distance (F15).
        let near = (-3...2).flatMap { i in (-3...2).map { j in (i: i, j: j) } }
        let all = (-6...6).flatMap { i in (-6...6).map { j in voronoi.seedPoint(column: i, row: j) } }
        var found: (u: Double, v: Double)?
        search: for a in near {
            for b in near where (b.i, b.j) > (a.i, a.j) {
                let (n, k) = (voronoi.seedPoint(column: a.i, row: a.j), voronoi.seedPoint(column: b.i, row: b.j))
                let m = ((n.u + k.u) / 2, (n.v + k.v) / 2)
                let half = ((n.u - k.u) * (n.u - k.u) + (n.v - k.v) * (n.v - k.v)).squareRoot() / 2
                let blocked = all.contains { s in
                    let d = ((s.u - m.0) * (s.u - m.0) + (s.v - m.1) * (s.v - m.1)).squareRoot()
                    return d < half - 1e-9
                }
                if !blocked, abs(m.0) < 4, abs(m.1) < 4 {
                    found = m
                    break search
                }
            }
        }
        let midpoint = try #require(found)
        let p = Vector3(midpoint.u, midpoint.v, 0.9)
        let body = evaluation.distance(fixture.body, at: p)
        #expect(abs(evaluation.distance(solid, at: p) - (body - 0.5)) < 1e-9)
    }

    @Test func theVoronoiDescriptionNamesItsStyle() throws {
        let plate = SyntheticTexture.defaultPlate
        let body = plate.body.description
        #expect(TextureFixtures.voronoiSolid(plate, cells: false).description == "texture(\(body), voronoi ridges, 1 face)")
        #expect(TextureFixtures.voronoiSolid(plate, cells: true).description == "texture(\(body), voronoi cells, 1 face)")
    }

    // MARK: Image (7d-2, Task 4)

    @Test func aPictureReadsTheSameWayOnAMirroredFace() throws {
        let corner = try #require(GreyImage(width: 4, height: 4, pixels: (0..<16).map { $0 == 3 ? 65_535 : 0 }))
        func solid(_ fixture: SyntheticTexture.Fixture) -> ImplicitSolid {
            let pattern = ImagePattern(image: corner, width: 8, rotation: 0, offsetU: 0, offsetV: 0, tiled: false)
            return .texture(fixture.body, [TextureLayer(chart: fixture.chart, pattern: .image(pattern), depth: .constant(0.4), margin: 1)])
        }
        let (plate, mirrored) = (solid(SyntheticTexture.defaultPlate), solid(SyntheticTexture.defaultMirroredPlate))
        let random = SeededRandom(seed: 12, stream: 3)
        for index in 0..<200 {
            let p = Vector3(10 * random.unit(at: 2 * index) - 5, 10 * random.unit(at: 2 * index + 1) - 5, 0.9)
            #expect(abs(evaluation.distance(plate, at: p) - evaluation.distance(mirrored, at: p)) < 1e-9)
        }
        let p = Vector3(3, 3, 0.9)
        for textured in [plate, mirrored] {
            let body = evaluation.distance(SyntheticTexture.defaultPlate.body, at: p)
            #expect(abs(evaluation.distance(textured, at: p) - (body - 0.4)) < 1e-9)
        }
    }

    @Test func theImageDescriptionSaysIfItIsTiled() throws {
        let plate = SyntheticTexture.defaultPlate
        let body = plate.body.description
        let untiled = try #require(TextureFixtures.imageSolid(plate, width: 8, tiled: false))
        let tiled = try #require(TextureFixtures.imageSolid(plate, width: 8, tiled: true))
        #expect(untiled.description == "texture(\(body), image, 1 face)")
        #expect(tiled.description == "texture(\(body), image tiled, 1 face)")
    }
}
