import CreatorGeometry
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
}
