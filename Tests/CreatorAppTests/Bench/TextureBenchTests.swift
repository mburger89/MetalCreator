#if canImport(CreatorOCCT)
import CreatorGraph
import CreatorImplicit
import CreatorNodes
import Testing
import CreatorOCCT
@testable import CreatorApp

/// The fixtures the texture benchmarks run on, checked small in the default run (the benchmarks themselves are skipped): each evaluates at
/// preview quality with no error and one textured layer.
@MainActor
struct TextureBenchTests {
    @Test func theBenchHandleBuildsAndEvaluates() async throws {
        let handle = try await SmallHandle.get()
        let report = try await SmallHandle.evaluator.evaluate(handle.builder.graph, demand: [handle.output], meshQuality: .preview)
        for id in [handle.texture, handle.mesh, handle.output] {
            #expect(report.results[id]?.state.isSuccess == true, "\(String(describing: report.results[id]?.state))")
        }
        #expect(TextureBench.chart(in: report, of: handle.texture) != nil, "one layer with a chart")
    }

    @Test func theSmallHexPlateBuildsAndEvaluates() async throws {
        let kernel = OCCTKernel()
        let plate = try await HexPlate.make(kernel: kernel, width: 16, depth: 12, height: 4)
        let report = try await Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
            .evaluate(plate.builder.graph, demand: [plate.output], meshQuality: .preview)
        for id in [plate.texture, plate.mesh, plate.output] {
            #expect(report.results[id]?.state.isSuccess == true, "\(String(describing: report.results[id]?.state))")
        }
        guard case .ok = try #require(report.results[plate.texture]).state else {
            Issue.record("the Texture node warned: \(String(describing: report.results[plate.texture]?.state))")
            return
        }
        guard case .implicit(let reference)? = report.results[plate.texture]?.outputs?["implicit"]?.items.first,
              case .texture(_, let layers)? = reference.solid, layers.count == 1 else {
            Issue.record("the Texture node made no single textured layer")
            return
        }
        guard case .hex = layers[0].pattern else {
            Issue.record("the pattern is \(String(describing: layers[0].pattern)), not Hex")
            return
        }
        #expect(TextureBench.chart(in: report, of: plate.texture) != nil, "one layer with a chart")
    }
}
#endif
