import CreatorGeometry
import CreatorGraph
import CreatorKernel
import Foundation
import Testing
@testable import CreatorImplicit

/// The `texture` case on the CPU (7d-1, Task 6): its value, bounds, structure and description, on the synthetic charts.
struct TextureSolidTests {
    private let evaluation = CPUEvaluation()

    private func value(_ solid: ImplicitSolid, _ p: Vector3) -> Double { evaluation.distance(solid, at: p) }

    @Test func theTextureCutsTheGroovesOnTheFace() throws {
        let fixture = SyntheticTexture.defaultCylinder
        let pattern = TextureFixtures.knurl(fixture.chart)
        let solid = TextureFixtures.solid(fixture)
        // The chart's coordinates are the angle from the face's middle (π) times the radius, and z. Diamond at 30° has a groove centre
        // of both families where u cos α − v sin α = k p and u cos α + v sin α = m p; at v = 0 (z = 0) that is u = k p ÷ cos α.
        let alpha = 30 * TextureFixtures.degrees
        let p = pattern.pitch
        for k in [0.0, 7, 19, 31] {
            let u = k * p / cos(alpha)
            #expect(abs(pattern.grooveDistance(u: u, v: 0)) < 1e-9)
            let theta = u / 10 + Double.pi
            let point = Vector3(9.8 * cos(theta), 9.8 * sin(theta), 0)
            let body = value(fixture.body, point)
            #expect(abs(body - -0.2) < 1e-9)
            // M = 1 and b′ ≥ margin at every corner (Z3): the groove is cut to its full depth.
            #expect(abs(value(solid, point) - (body + 0.4)) < 1e-3, "k = \(k)")
        }
    }

    @Test func theTextureLeavesTheEndsAlone() {
        let fixture = SyntheticTexture.defaultCylinder
        let solid = TextureFixtures.solid(fixture)
        let random = SeededRandom(seed: 11, stream: 1)
        for index in 0..<2000 {
            let angle = 2 * Double.pi * random.unit(at: 3 * index)
            let radius = 8.5 + 3 * random.unit(at: 3 * index + 1)
            let height = 19 + 3 * random.unit(at: 3 * index + 2)
            let z = index.isMultiple(of: 2) ? height : -height
            let point = Vector3(radius * cos(angle), radius * sin(angle), z)
            #expect(abs(value(solid, point) - value(fixture.body, point)) < 1e-12, "\(point)")
        }
    }

    @Test func fullAtTheMarginAndFadedAtTheBorder() {
        let fixture = SyntheticTexture.defaultPlate
        let kappa = fixture.chart.rimShrink
        let depth = -0.4
        /// A straight knurl whose groove falls on `x`, so the relief there is the full depth.
        func term(at x: Double) -> (term: Double, boundary: Double) {
            let point = Vector3(x, 0, 0.9)
            let layer = TextureLayer(chart: fixture.chart, pattern: .knurl(KnurlPattern(families: 1, pitch: abs(x), angle: 0)),
                                     depth: .constant(depth), margin: 1)
            let solid = ImplicitSolid.texture(fixture.body, [layer])
            return (value(fixture.body, point) - value(solid, point), fixture.chart.boundary.channelValue(at: point))
        }
        let full = term(at: 10 - kappa - 1)
        #expect(abs(full.boundary - 1) < 1e-6)
        #expect(abs(full.term - depth) < 1e-9)
        let half = term(at: 10 - kappa - 0.5)
        #expect(abs(half.boundary - 0.5) < 1e-6)
        // The stored b′ is a Float, so the smoothstep is taken at the value the chart holds.
        #expect(abs(half.term - depth * CPUEvaluation.smoothstep(half.boundary)) < 1e-9)
        #expect(abs(CPUEvaluation.smoothstep(0.5) - 0.5) < 1e-15)
        #expect(abs(half.term - depth * 0.5) < 1e-6)
        // S is a smoothstep, not a ramp: at a quarter of the margin it is 0.15625, where a linear ramp would give 0.25.
        let quarter = term(at: 10 - kappa - 0.25)
        #expect(abs(quarter.boundary - 0.25) < 1e-6)
        #expect(abs(quarter.term - depth * 0.15625) < 1e-6)
        let edge = term(at: 10 - kappa + 0.5)
        #expect(edge.term == 0)
    }

    @Test func adjacentPickedFacesMeetWithoutAStep() {
        let top = SyntheticTexture.defaultPlate, side = SyntheticTexture.defaultPlateSide
        let layers = [TextureFixtures.layer(top), TextureFixtures.layer(side)]
        let solid = ImplicitSolid.texture(top.body, layers)
        let random = SeededRandom(seed: 13, stream: 1)
        for index in 0..<2000 {
            // Within 0.05 mm of the shared edge x = 10, z = 1.
            let point = Vector3(10 + 0.1 * (random.unit(at: 3 * index) - 0.5), -8 + 16 * random.unit(at: 3 * index + 1),
                                1 + 0.1 * (random.unit(at: 3 * index + 2) - 0.5))
            #expect(abs(value(solid, point) - value(top.body, point)) < 1e-12, "\(point)")
        }
        // The pair test across the edge.
        let lipschitz = solid.lipschitz
        for index in 0..<2000 {
            let a = Vector3(9.7 + 0.6 * random.unit(at: 7000 + 3 * index), -8 + 16 * random.unit(at: 7001 + 3 * index),
                            0.7 + 0.6 * random.unit(at: 7002 + 3 * index))
            let b = a + Vector3(0.2 * random.unit(at: 9000 + 3 * index) - 0.1, 0.2 * random.unit(at: 9001 + 3 * index) - 0.1,
                                0.2 * random.unit(at: 9002 + 3 * index) - 0.1)
            let gap = (a - b).length
            #expect(abs(value(solid, a) - value(solid, b)) <= lipschitz * gap * (1 + 1e-9))
        }
    }

    @Test func aDepthFieldThroughZeroStaysLipschitz() {
        let fixture = SyntheticTexture.defaultPlate
        let solid = TextureFixtures.solid(fixture, depth: TextureFixtures.gradedDepth)
        let points = ImplicitSolidPropertyTests.points(in: BoundingBox(min: Vector3(-10, -10, 0), max: Vector3(10, 10, 1.4)),
                                                       count: 10_000, stream: 21)
        let values = points.map { value(solid, $0) }
        #expect(values.allSatisfy { $0.isFinite })
        let lipschitz = solid.lipschitz
        let nudged = points.map { $0 + Vector3(0.013, -0.02, 0.011) }
        let gap = Vector3(0.013, -0.02, 0.011).length
        for index in points.indices {
            #expect(abs(values[index] - value(solid, nudged[index])) <= lipschitz * gap * (1 + 1e-9))
        }
    }

    @Test func theLayerTermIsR8sFormula() {
        for fixture in [SyntheticTexture.defaultCylinder, SyntheticTexture.defaultPlate] {
            let layer = TextureFixtures.layer(fixture, depth: TextureFixtures.gradedDepth, margin: 0.7)
            let chart = fixture.chart
            let expected = 0.4 * (chart.maskSlope + 1.5 * chart.boundarySlope / 0.7) + 0.8 / 20 + 1 * chart.coordinateSlope
            #expect(abs(layer.lipschitz - expected) < 1e-12)
            #expect(ImplicitSolid.texture(fixture.body, [layer, layer]).lipschitz == fixture.body.lipschitz + 2 * layer.lipschitz)
        }
    }

    @Test func layersSumTheirBoundsAndReach() {
        let fixture = SyntheticTexture.defaultCylinder
        let raised = TextureFixtures.layer(fixture, depth: .constant(0.5))
        let solid = ImplicitSolid.texture(fixture.body, [raised, raised])
        #expect(solid.bounds == ImplicitSolid.grown(fixture.body.bounds, by: 1))
        let blocks = BlocksFixture.make(origin: Vector3(-12, -12, -12), spacing: 1, blocks: 2, band: 3) { $0.length - 5 }
        let baked = ImplicitSolid.baked(blocks, label: "band")
        #expect(abs(ImplicitSolid.texture(baked, [raised, raised]).exactReach - 2) < 1e-12)
    }

    @Test func boundsGrowByARaisedDepthOnly() {
        let fixture = SyntheticTexture.defaultCylinder
        #expect(TextureFixtures.solid(fixture, depth: .constant(-0.4)).bounds == fixture.body.bounds)
        #expect(TextureFixtures.solid(fixture, depth: .constant(0.5)).bounds == ImplicitSolid.grown(fixture.body.bounds, by: 0.5))
    }

    @Test func theTextureKeepsItsBodysSource() {
        let fixture = SyntheticTexture.defaultCylinder
        let blocks = BlocksFixture.make(origin: Vector3(-12, -12, -12), spacing: 1, blocks: 2) { $0.length - 5 }
            .timed(0.1, source: BakeSource(solid: GPUFixtures.stand, tolerance: 0.1))
        let baked = ImplicitSolid.baked(blocks, label: "stand")
        let textured = ImplicitSolid.texture(baked, [TextureFixtures.layer(fixture)])
        #expect(textured.sourceBlocks == [blocks])
        #expect(textured.textureBase == blocks)
        #expect(baked.textureBase == blocks)
        #expect(ImplicitSolid.offset(baked, distance: .constant(1)).textureBase == nil)
        #expect(ImplicitSolid.sphere(radius: 1).textureBase == nil)
        #expect(textured.children == [baked])
        #expect(textured.estimatedBytes >= baked.estimatedBytes + fixture.chart.estimatedBytes)
    }

    @Test func theFinestDetailIsTheTreesLeast() {
        let fixture = SyntheticTexture.defaultPlate
        let first = TextureFixtures.layer(fixture, families: 1, pitch: 1, angle: 0)
        let second = TextureFixtures.layer(fixture, families: 1, pitch: 0.6, angle: 0)
        let textured = ImplicitSolid.texture(fixture.body, [first, second])
        #expect(abs((first.finestDetail ?? 0) - 0.5) < 1e-12)
        #expect(abs((textured.finestDetail ?? 0) - 0.3) < 1e-12)
        #expect(abs((ImplicitSolid.union([textured, .sphere(radius: 3)], blend: .constant(0)).finestDetail ?? 0) - 0.3) < 1e-12)
        #expect(ImplicitSolid.sphere(radius: 3).finestDetail == nil)
    }

    @Test func theDescriptionNamesTheKnurlAndTheFaces() {
        let fixture = SyntheticTexture.defaultCylinder
        let body = ImplicitSolid.cylinder(radius: 10, halfHeight: 20)
        let diamond = ImplicitSolid.texture(body, [TextureFixtures.layer(fixture)])
        #expect(diamond.description == "texture(cylinder(radius 10 mm, height 40 mm), knurl diamond, 1 face)")
        let straight = ImplicitSolid.texture(body, [TextureFixtures.layer(fixture, families: 1, angle: 0)])
        #expect(straight.description == "texture(cylinder(radius 10 mm, height 40 mm), knurl straight, 1 face)")
        let diagonal = ImplicitSolid.texture(body, [
            TextureFixtures.layer(fixture, families: 1, angle: 30),
            TextureFixtures.layer(fixture, families: 1, angle: 30),
        ])
        #expect(diagonal.description == "texture(cylinder(radius 10 mm, height 40 mm), knurl diagonal, 2 faces)")
    }
}
