#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorApp
import CreatorOCCT

/// Surface textures spec §7, rows texture-1, 1e, 1c and 1x, on the knurled handle (Ø20 × 40, `KnurledHandle`). Release, idle Mac,
/// `scripts/bench.sh TextureBench`; each prints `BENCH texture-…` lines and asserts no time:
/// - texture-1: the first preview pass after the chart has baked (a pitch edit on a warm evaluator, the chart and the GPU pipelines cached): 150 ms.
/// - texture-1e: a depth edit (a new depth between −0.3 and −0.4 each round) on a warm evaluator: no new bake (the chart is the same object) and no shader compile: 150 ms.
/// - texture-1c: the face chart baked cold, `TextureChartBaker.bake` alone: 3,000 ms, the spec's estimate. Plan R4 expected about 10 s, and
///   T18 says a miss is re-measured, not met by narrowing the band.
/// - texture-1x: the export of the handle to an STL at 0.05 mm, the whole pipeline: 60 s and a peak memory under 4 GB.
/// - texture-2 (7d-2): the export of a 60 × 40 × 10 mm plate with a Hex skin on its top face (size 4, wall 0.6, depth +0.5) to an STL at 0.1 mm: 30 s.
@MainActor
@Suite(.serialized, .enabled(if: Bench.isRequested, "set METALCREATOR_BENCH=1 (scripts/bench.sh)"))
struct TextureBench {
    static let previewBudget = 150.0
    static let editBudget = 150.0
    static let bakeBudget = 3_000.0
    static let exportBudget = 60_000.0
    static let exportBudget2 = 30_000.0
    static let memoryBudget = 4_000_000_000

    /// The Texture node's layer chart in `report`, or nil when it made none.
    static func chart(in report: EvaluationReport, of texture: NodeID) -> TextureChart? {
        guard case .implicit(let reference)? = report.results[texture]?.outputs?["implicit"]?.items.first,
              case .texture(_, let layers)? = reference.solid, layers.count == 1 else { return nil }
        return layers[0].chart
    }

    /// The engine's pipeline count, nil without a GPU engine.
    static func compiles() async -> Int? {
        #if canImport(Metal)
        return await MetalImplicitEngine.shared?.compileCount
        #else
        return nil
        #endif
    }

    @Test func texture1_firstPreviewPassAfterTheChartHasBaked() async throws {
        guard Bench.requireRelease() else { return }
        let kernel = OCCTKernel()
        let handle = try await KnurledHandle.make(kernel: kernel)
        let clock = ContinuousClock()
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel, implicitEngine: .automatic)
        var graph = handle.builder.graph
        // The first pass bakes the chart and compiles the pipelines (printed, not judged). The later passes edit the pitch, which re-runs the
        // Texture, Mesh and Output nodes over the cached chart. A new evaluator per round would rebuild the chamfered solid, and a chart is
        // keyed by its solid, so it would bake again (about 2.3 s: the third line below).
        var cold = BenchSamples("texture-1 first preview pass of the knurled handle, cold (chart bake, shaders)")
        var warm = BenchSamples("texture-1 first preview pass of the knurled handle, chart baked (a pitch edit)")
        let madeBefore = await ImplicitBench.meshesMade()
        for round in 0..<12 {
            graph.nodes[handle.texture]?.inputValues["size"] = .number(1 + 0.01 * Double(round))
            let start = clock.now
            let report = try await evaluator.evaluate(graph, demand: [handle.output])
            if round == 0 { cold.append(from: start, to: clock.now) } else if round >= 3 { warm.append(from: start, to: clock.now) }
            #expect(report.results[handle.output]?.state.isSuccess == true, "\(String(describing: report.results[handle.output]?.state))")
            if round > 0 { #expect(report.evaluatedNodes.count == 3, "the Texture, the Mesh and the Output; the rest is cached") }
        }
        print(cold.line())
        print(warm.line(budget: Self.previewBudget))
        await ImplicitBench.expectMeshedOnTheGPU(since: madeBefore, atLeast: 12, row: "texture-1")
        var fresh = BenchSamples("texture-1 the same pass on a new evaluator (the solid is rebuilt, so the chart bakes again; not judged)")
        let start = clock.now
        _ = try await Evaluator(registry: BuiltInNodes.registry, kernel: kernel, implicitEngine: .automatic)
            .evaluate(handle.builder.graph, demand: [handle.output])
        fresh.append(from: start, to: clock.now)
        print(fresh.line())
    }

    @Test func texture1e_editingTheDepthToTheFirstPreviewPass() async throws {
        guard Bench.requireRelease() else { return }
        let kernel = OCCTKernel()
        let handle = try await KnurledHandle.make(kernel: kernel)
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel, implicitEngine: .automatic)
        var graph = handle.builder.graph
        let first = try await evaluator.evaluate(graph, demand: [handle.output])
        let chart = try #require(Self.chart(in: first, of: handle.texture), "the handle has a chart")
        let madeBefore = await ImplicitBench.meshesMade()
        let compiled = await Self.compiles()
        let clock = ContinuousClock()
        var samples = BenchSamples("texture-1e depth edit of the knurled handle (no bake, no compile)")
        for round in 0..<25 {
            // A new depth each round, from -0.3 to -0.4: the evaluator caches a value it has seen, so alternating two measures nothing.
            graph.nodes[handle.texture]?.inputValues["depth"] = .number(-0.3 - 0.004 * Double(round))
            let start = clock.now
            let report = try await evaluator.evaluate(graph, demand: [handle.output])
            let end = clock.now
            #expect(report.results[handle.output]?.state.isSuccess == true)
            #expect(report.evaluatedNodes.count == 3, "the Texture, the Mesh and the Output")
            #expect(Self.chart(in: report, of: handle.texture) === chart, "a depth edit within ±2 mm does not re-bake")
            if round >= 3 { samples.append(from: start, to: end) }
        }
        #expect(await Self.compiles() == compiled, "a depth edit compiles no shader")
        print(samples.line(budget: Self.editBudget))
        await ImplicitBench.expectMeshedOnTheGPU(since: madeBefore, atLeast: 25, row: "texture-1e")
    }

    @Test func texture1c_theFaceChartBakedCold() async throws {
        guard Bench.requireRelease() else { return }
        let kernel = OCCTKernel()
        let handle = try await KnurledHandle.make(kernel: kernel)
        let side = try #require(handle.part.topology.faces.first { $0.kind == .cylinder })
        let baked = try await ImplicitBakeCache().baked(for: handle.part, tolerance: 0.01, kernel: kernel)
        let clock = ContinuousClock()
        var samples = BenchSamples("texture-1c the face chart of the knurled handle, baked cold")
        var count = 0
        for _ in 0..<3 {
            let start = clock.now
            let chart = try await TextureChartBaker.bake(blocks: baked.blocks, face: side.id, bandDepth: 2, kernel: kernel)
            samples.append(from: start, to: clock.now)
            count = chart.mask.storedBlockCount * DistanceBlocks.blockSize * DistanceBlocks.blockSize * DistanceBlocks.blockSize
            #expect(!chart.isCoarsened)
        }
        print(samples.line(budget: Self.bakeBudget))
        print("BENCH texture-1c samples: \(count)")
    }

    @Test func texture1x_streamedSTLExportAtFiveHundredths() async throws {
        guard Bench.requireRelease() else { return }
        let kernel = OCCTKernel()
        let handle = try await KnurledHandle.make(kernel: kernel)
        var builder = handle.builder
        builder.graph.nodes[handle.mesh]?.inputValues["export resolution"] = .number(0.05)
        let app = await makeApp(builder.graph, kernel: kernel)
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).stl")
        defer { try? FileManager.default.removeItem(at: url) }
        let clock = ContinuousClock()
        let start = clock.now
        try await app.export(.stl, to: url)
        var samples = BenchSamples("texture-1x export of the knurled handle at 0.05 mm (STL, whole pipeline)")
        samples.append(from: start, to: clock.now)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        #expect(size > 84, "the file has triangles")
        print(samples.line(budget: Self.exportBudget))
        let peak = ImplicitBenchFixtures.peakMemory
        print("BENCH texture-1x peak memory: \(peak / 1_000_000) MB; budget \(Self.memoryBudget / 1_000_000) MB: "
              + (peak <= Self.memoryBudget ? "met" : "missed") + "; STL \(size / 1_000_000) MB")
    }

    @Test func texture2_hexSkinExportAtATenth() async throws {
        guard Bench.requireRelease() else { return }
        let kernel = OCCTKernel()
        let plate = try await HexPlate.make(kernel: kernel)
        let app = await makeApp(plate.builder.graph, kernel: kernel)
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).stl")
        defer { try? FileManager.default.removeItem(at: url) }
        let clock = ContinuousClock()
        let start = clock.now
        try await app.export(.stl, to: url)
        var samples = BenchSamples("texture-2 export of the hex plate at 0.1 mm (STL, whole pipeline)")
        samples.append(from: start, to: clock.now)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        #expect(size > 84, "the file has triangles")
        print(samples.line(budget: Self.exportBudget2))
        let peak = ImplicitBenchFixtures.peakMemory
        // The chart's sample count: baked once more, outside the timing, from the part the fixture picked.
        var count = 0
        let tops = plate.part.topology.faces.filter { $0.kind == .plane && ($0.normal?.z ?? 0) > 0.5 }
        if let top = tops.max(by: { $0.centroid.z < $1.centroid.z }) {
            let baked = try await ImplicitBakeCache().baked(for: plate.part, tolerance: 0.01, kernel: kernel)
            let chart = try await TextureChartBaker.bake(blocks: baked.blocks, face: top.id, bandDepth: 2, kernel: kernel)
            count = chart.mask.storedBlockCount * DistanceBlocks.blockSize * DistanceBlocks.blockSize * DistanceBlocks.blockSize
        }
        print("BENCH texture-2 peak memory: \(peak / 1_000_000) MB; STL \(size / 1_000_000) MB; chart samples \(count)")
    }
}
#endif
