import Testing
@testable import CreatorGeometry
@testable import CreatorKernel

/// `Kernel.faceTextureSamples` on the Fake (surface textures, R2): a 20 x 10 x 4 box centred on x and y, and its top face.
struct FakeFaceTextureTests {
    func box(_ kernel: FakeKernel) async throws -> (solid: Solid, top: FaceID, height: Double) {
        let solid = try await kernel.extrude(.rectangle(width: 20, height: 10, plane: .xy), distance: 4, mode: .oneSided,
                                             tag: NodeTag(node: NodeID(), item: 0))
        let top = try #require(solid.topology.faces.first { $0.normal?.z ?? 0 > 0.5 })
        return (solid, top.id, solid.bounds.max.z)
    }

    @Test func theFakeMeasuresTheTopFacesBorder() async throws {
        let kernel = FakeKernel()
        let part = try await box(kernel)
        let found = try await kernel.faceTextureSamples(of: [Vector3(2, 1, part.height + 0.5)], on: part.top, in: part.solid)
        let sample = try #require(found.first)
        #expect(abs(sample.distance - 0.5) < 1e-12 && abs(sample.depth - 0.5) < 1e-12)
        #expect(sample.boundary == 4, "the nearest border is y = 5, four from y = 1")
    }

    @Test func pastTheRimTheBoundaryIsZero() async throws {
        let kernel = FakeKernel()
        let part = try await box(kernel)
        let found = try await kernel.faceTextureSamples(of: [Vector3(12, 0, part.height)], on: part.top, in: part.solid)
        let sample = try #require(found.first)
        #expect(sample.boundary == 0 && abs(sample.distance - 2) < 1e-12)
    }

    @Test func theFakeStretchIsOne() async throws {
        let kernel = FakeKernel()
        let part = try await box(kernel)
        let facts = try await kernel.faceParametrization(of: part.top, in: part.solid)
        #expect(facts.largestStretch == 1)
        _ = try await kernel.faceTextureSamples(of: [.zero], on: part.top, in: part.solid)
        #expect(await kernel.operationLog.contains("faceTextureSamples"))
    }
}
