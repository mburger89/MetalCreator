#if canImport(CreatorOCCT)
import CreatorGraph
import CreatorImplicit
import CreatorNodes
import Testing
@testable import CreatorApp

/// The knurled handle the texture benchmarks run on, checked small in the default run (the benchmarks themselves are skipped): it evaluates at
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
}
#endif
