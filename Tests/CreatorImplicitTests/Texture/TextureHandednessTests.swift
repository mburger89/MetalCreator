import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

struct TextureHandednessTests {
    @Test func aRightHandedChartIsMeasuredSo() {
        for fixture in [SyntheticTexture.defaultPlate, SyntheticTexture.defaultPlateSide, SyntheticTexture.defaultCylinder,
                        SyntheticTexture.defaultCone,
        ] {
            #expect(fixture.chart.handedness == 1)
        }
    }

    @Test func aMirroredChartIsMeasuredAsMirrored() {
        #expect(SyntheticTexture.defaultMirroredPlate.chart.handedness == -1)
    }

    @Test func aMirroredFaceReadsItsPatternFromOutside() {
        let right = TextureFixtures.layer(SyntheticTexture.defaultPlate, families: 1, pitch: 1, angle: 30,
                                          depth: .constant(-0.4), margin: 1)
        let mirrored = TextureFixtures.layer(SyntheticTexture.defaultMirroredPlate, families: 1, pitch: 1, angle: 30,
                                             depth: .constant(-0.4), margin: 1)
        let random = SeededRandom(seed: 17, stream: 2)
        let evaluation = CPUEvaluation()
        let (a, b) = (ImplicitSolid.texture(SyntheticTexture.defaultPlate.body, [right]),
                      ImplicitSolid.texture(SyntheticTexture.defaultMirroredPlate.body, [mirrored]))
        for index in 0..<200 {
            let p = Vector3(12 * random.unit(at: 3 * index) - 6, 12 * random.unit(at: 3 * index + 1) - 6, 0.9)
            let (ra, rb) = (right.patternCoordinates(at: p), mirrored.patternCoordinates(at: p))
            #expect(abs(ra.u - rb.u) < 1e-9 && abs(ra.v - rb.v) < 1e-9)
            #expect(abs(evaluation.distance(a, at: p) - evaluation.distance(b, at: p)) < 1e-9)
        }
    }

    @Test func theKnurlsBoundsAndDetailAreUnchanged() {
        for (name, solid) in TextureFixtures.all {
            guard case .texture(_, let layers) = solid else { continue }
            for layer in layers {
                guard case .knurl(let knurl) = layer.pattern else { continue }
                let chart = layer.chart
                let old = layer.depth.magnitude * (chart.maskSlope + 1.5 * chart.boundarySlope / layer.margin) + layer.depth.slope
                    + max(knurl.scaleU, knurl.scaleV) * chart.coordinateSlope
                #expect(abs(layer.lipschitz - old) < 1e-12, "\(name)")
                #expect(abs((layer.finestDetail ?? -1) - knurl.pitch / max(knurl.scaleU, knurl.scaleV) / 2) < 1e-12, "\(name)")
            }
        }
    }
}
