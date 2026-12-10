import CreatorGeometry
import CreatorGraph
import Foundation
import Testing
@testable import CreatorImplicit

/// The Field pattern (7d-2, Task 5): V8's height, the mask and the fade around it, V11's bound and V12's missing detail.
struct FieldPatternTests {
    private let evaluation = CPUEvaluation()

    @Test func theHeightIsTheFieldHeldToZeroToOne() {
        let plate = SyntheticTexture.defaultPlate
        let solid = TextureFixtures.fieldSolid(plate, grading: TextureFixtures.fieldRamp, depth: 0.4)
        for (x, held) in [(-6.0, 0.0), (0, 0.5), (6, 1)] {
            let p = Vector3(x, 0, 0.9)
            let body = evaluation.distance(plate.body, at: p)
            #expect(abs(evaluation.distance(solid, at: p) - (body - 0.4 * held)) < 1e-9, "x = \(x)")
        }
    }

    @Test func aFieldIsTheMaskTimesTheField() throws {
        let fixture = SyntheticTexture.defaultCylinder
        let solid = try #require(TextureFixtures.patternNamed("field gradient past one, cylinder")?.solid)
        guard case .texture(_, let layers) = solid, let layer = layers.first else {
            Issue.record("expected a texture layer")
            return
        }
        let points = Array(TextureFixtures.cylinderWrapPoints().prefix(200))
        for p in points {
            let mask = layer.chart.mask.channelValue(at: p)
            let fade = CPUEvaluation.smoothstep(layer.chart.boundary.channelValue(at: p) / layer.margin)
            let held = min(max(p.z / 10, 0), 1)
            let got = evaluation.distance(fixture.body, at: p) - evaluation.distance(solid, at: p)
            #expect(abs(got - mask * fade * 0.3 * held) < 1e-12)
        }
    }

    @Test func theFieldsSlopeIsInTheBound() throws {
        let plate = SyntheticTexture.defaultPlate
        let grading = TextureFixtures.fieldRamp
        let layer = TextureFixtures.fieldLayer(plate, grading: grading, depth: 0.4, margin: 1)
        let chart = layer.chart
        let terms = 0.4 * (chart.maskSlope + 1.5 * chart.boundarySlope / 1) + 0
        #expect(TexturePattern.field(grading).reliefSlope(depthMagnitude: 0.4) == 0)
        #expect(abs(TexturePattern.field(grading).spatialSlope(depthMagnitude: 0.4) - 0.4 * grading.slope) < 1e-12)
        #expect(abs(layer.lipschitz - (terms + 0.4 * grading.slope)) < 1e-12)
    }

    @Test func aFieldHasNoFinestDetail() {
        let plate = SyntheticTexture.defaultPlate
        let solid = TextureFixtures.fieldSolid(plate, grading: TextureFixtures.fieldRamp)
        #expect(TexturePattern.field(TextureFixtures.fieldRamp).finestDetail(depthMagnitude: 0.4) == nil)
        #expect(solid.finestDetail == nil)
    }

    @Test func theDescriptionAndGradingsNameTheField() {
        let plate = SyntheticTexture.defaultPlate
        let solid = TextureFixtures.fieldSolid(plate, grading: TextureFixtures.fieldRamp)
        #expect(solid.description == "texture(\(plate.body.description), field, 1 face)")
        let flat = TextureFixtures.fieldSolid(plate, grading: .constant(0.5))
        #expect(solid.estimatedBytes - flat.estimatedBytes
                == TextureFixtures.fieldRamp.estimatedBytes - Grading.constant(0.5).estimatedBytes)
    }
}
