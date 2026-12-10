#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorApp
@testable import CreatorOCCT

/// Surface textures spec §8's acceptance: the knurled handle exports as a closed manifold with no trapped void, 54 grooves in each family, grooves
/// 0.4 mm deep and its ends untouched. The grooves are counted on a section of the exported mesh (plan F7).
///
/// The full Ø20 × 40 handle at 0.05 mm is 4.5 million triangles (over 20 minutes in a debug build on a loaded Mac), so it is a release-only
/// check, run on request with the benchmarks (`scripts/bench.sh KnurledHandleAcceptanceTests`); the acceptance step (`METALCREATOR_ACCEPTANCE=1 swift test --filter KnurledHandleAcceptanceTests`, which CI runs
/// alone after the main suite on every platform, and a plain `swift test` skips) checks the same
/// properties on the small Ø10 × 10 handle at 0.1 mm (Errata, Task 12). The small handle's tolerances are the full one's, scaled with the resolution where they are limited by it: the least and greatest radius within 0.1 mm
/// (0.05 at 0.05) and an end vertex within 0.04 mm of the body (0.02 at 0.05).
@MainActor
struct KnurledHandleAcceptanceTests {
    /// Runs `handle`'s graph as an app on OpenCascade, exports it as STL and reads it back, with the untextured body it was cut from.
    /// STL, not 3MF: `STLReader` welds and reads millions of triangles quickly, where the 3MF test reader matches XML text by pattern.
    func exported(_ handle: KnurledHandle.Made, resolution: Double) async throws -> (mesh: TriangleMesh, body: ImplicitSolid) {
        var builder = handle.builder
        builder.graph.nodes[handle.mesh]?.inputValues["export resolution"] = .number(resolution)
        let app = await makeApp(builder.graph, kernel: OCCTKernel())
        for id in [handle.texture, handle.mesh, handle.output] {
            if case .error(let message)? = app.document.results[id]?.state { Issue.record("node failed: \(message)") }
        }
        let items = try #require(app.document.results[handle.texture]?.outputs?["implicit"]?.items)
        let solids = items.compactMap { item -> ImplicitSolid? in if case .implicit(let reference) = item { reference.solid } else { nil } }
        guard case .texture(let body, _)? = solids.first else {
            throw TextureFixtureError.noSolid("the Texture node made no texture")
        }
        let url = temporaryURL("knurled.stl")
        defer { try? FileManager.default.removeItem(at: url) }
        try await app.export(.stl, to: url)
        return (try STLReader.read(Data(contentsOf: url), isCancelled: { false }).mesh, body)
    }

    @Test(.enabled(if: Bench.isRequested, "set METALCREATOR_BENCH=1 (scripts/bench.sh)"), .timeLimit(.minutes(10)))
    func theKnurledHandleExportsAsTheSpecAsks() async throws {
        guard Bench.requireRelease() else { return }
        let start = ContinuousClock.now
        let handle = try await KnurledHandle.make(kernel: OCCTKernel())
        let (mesh, body) = try await exported(handle, resolution: 0.05)
        print("BENCH knurled handle: exported and read back in \(ContinuousClock.now - start), \(mesh.triangleCount) triangles")
        let checks = KnurledHandleChecks(radius: 10, length: 40, chamfer: 1, pitch: 1, angle: 30, depth: -0.4, resolution: 0.05,
                                         planes: (-17...17).map(Double.init), grooveLevel: 0.1, depthTolerance: 0.05, endTolerance: 0.02)
        #expect(checks.familyGrooves == 54)
        try await checks.verify(mesh, body: body)
        print("BENCH knurled handle: all checks done at \(ContinuousClock.now - start)")
    }

    @Test(.enabled(if: Bench.isAcceptanceRequested, "set METALCREATOR_ACCEPTANCE=1 (CI's acceptance step)"), .timeLimit(.minutes(10)))
    func theSmallKnurledHandleExportsAsTheSpecAsks() async throws {
        let handle = try await SmallHandle.get()
        let (mesh, body) = try await exported(handle, resolution: 0.1)
        // A groove is a run under 0.275 mm below the surface. The ridge between neighbouring grooves peaks 0.252 mm above the floor whatever the
        // resolution, and a floor is read up to a cell (0.1 mm) too shallow, so the level (above the floor) lies in (0.1, 0.152): 0.125.
        let checks = KnurledHandleChecks(radius: 5, length: 10, chamfer: 1, pitch: 1, angle: 30, depth: -0.4, resolution: 0.1,
                                         planes: (-2...2).map(Double.init), grooveLevel: 0.125, depthTolerance: 0.1, endTolerance: 0.04)
        #expect(checks.familyGrooves == 27)
        try await checks.verify(mesh, body: body)
    }
}
#endif
