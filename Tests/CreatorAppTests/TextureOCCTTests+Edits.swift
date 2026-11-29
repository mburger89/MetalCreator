#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorOCCT

/// Edits upstream of a Texture and to its own numbers: what is baked again and what is not.
extension TextureOCCTTests {
    // MARK: Edits

    @Test func changingTheCylinderRebakesTheChartAndKeepsThePick() async throws {
        var handle = try await KnurledHandle.make(kernel: kernel)
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
        let before = try await evaluate(handle.builder, handle.texture, with: evaluator)
        let old = try implicit(before, handle.texture)
        let oldLayer = try #require(layers(old).first)
        let circle = try #require(handle.builder.graph.nodes.values.first { $0.typeID == CircleNode.typeID })
        handle.builder.graph.nodes[circle.id]?.inputValues["diameter"] = .number(22)
        let after = try await evaluate(handle.builder, handle.texture, with: evaluator)
        #expect(error(after, handle.texture) == nil, "\(String(describing: after.results[handle.texture]?.state))")
        let solid = try implicit(after, handle.texture)
        let layer = try #require(layers(solid).first)
        #expect(layer.chart !== oldLayer.chart)
        let newPart = try #require(solid.textureBase?.source?.solid)
        let side = try #require(newPart.topology.faces.first { $0.kind == .cylinder })
        #expect(await TextureChartCache.shared.bakes(of: newPart, face: side.id) == 1)
        let circumference = 2 * Double.pi * 11 * cos(30 * Double.pi / 180)
        let count = circumference.rounded()
        #expect(facts(after, handle.texture) == [PayloadFact("Wrap", TextureWording.pitchNote(circumference / count))])
    }

    @Test func editingThePitchOrDepthBakesNothing() async throws {
        var handle = try await KnurledHandle.make(kernel: kernel)
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
        let before = try await evaluate(handle.builder, handle.texture, with: evaluator)
        let first = try implicit(before, handle.texture)
        let firstLayer = try #require(layers(first).first)
        let base = try #require(first.textureBase)
        let part = try #require(base.source?.solid)
        let side = try #require(part.topology.faces.first { $0.kind == .cylinder })
        let bakes = await TextureChartCache.shared.bakes(of: part, face: side.id)
        #expect(bakes == 1)
        handle.builder.graph.nodes[handle.texture]?.inputValues["size"] = .number(1.2)
        handle.builder.graph.nodes[handle.texture]?.inputValues["depth"] = .number(-0.3)
        let after = try await evaluate(handle.builder, handle.texture, with: evaluator)
        #expect(error(after, handle.texture) == nil, "\(String(describing: after.results[handle.texture]?.state))")
        let solid = try implicit(after, handle.texture)
        let layer = try #require(layers(solid).first)
        #expect(layer.chart === firstLayer.chart)
        #expect(solid.textureBase === base)
        #expect(layer.pattern != firstLayer.pattern)
        #expect(await TextureChartCache.shared.bakes(of: part, face: side.id) == bakes)
    }
}
#endif
