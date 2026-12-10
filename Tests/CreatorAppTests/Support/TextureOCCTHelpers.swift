// Test fixture file: the helpers of `TextureOCCTTests`.
#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorOCCT

/// Fixed pseudo-random numbers in 0..<1, the same on every run.
struct TextureOCCTDice {
    var state: UInt64 = 0x9E37_79B9_7F4A_7C15
    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 11) / Double(1 << 53)
    }
}

/// A part → To Implicit (`tolerance`) → Texture over the face of the part `choose` selects, with `settings`.
struct TextureOCCTRig {
    var builder = GraphBuilder()
    var part: Node
    var implicit: Node
    var texture: Node
}

/// What the OpenCascade texture suites share (F8): each adopts it and supplies its kernel.
protocol TextureOCCTRigging { var kernel: OCCTKernel { get } }

extension TextureOCCTRigging {
    typealias Dice = TextureOCCTDice
    typealias Rig = TextureOCCTRig

    func evaluate(_ builder: GraphBuilder, _ nodes: NodeID..., with evaluator: Evaluator? = nil,
                  images: ImageResolver = ImageResolver()) async throws -> EvaluationReport {
        let evaluator = evaluator ?? Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
        return try await evaluator.evaluate(builder.graph, demand: Set(nodes), images: images)
    }

    func implicit(_ report: EvaluationReport, _ id: NodeID) throws -> ImplicitSolid {
        let state = String(describing: report.results[id]?.state)
        let items = try #require(report.results[id]?.outputs?["implicit"]?.items, "no output: \(state)")
        let solids = items.compactMap { item -> ImplicitSolid? in if case .implicit(let reference) = item { reference.solid } else { nil } }
        return try #require(solids.first)
    }

    func part(_ report: EvaluationReport, _ id: NodeID) throws -> Solid {
        let items = try #require(report.results[id]?.outputs?["solid"]?.items, "\(String(describing: report.results[id]?.state))")
        return try #require(items.compactMap { item -> Solid? in if case .solid(let solid) = item { solid } else { nil } }.first)
    }

    func error(_ report: EvaluationReport, _ id: NodeID) -> String? {
        if case .error(let message)? = report.results[id]?.state { message } else { nil }
    }

    func warnings(_ report: EvaluationReport, _ id: NodeID) -> [String] {
        if case .warning(let message)? = report.results[id]?.state { message.split(separator: "\n").map(String.init) } else { [] }
    }

    func facts(_ report: EvaluationReport, _ id: NodeID) -> [PayloadFact] { report.results[id]?.facts ?? [] }

    /// The layers of the textures down from `solid`, outermost first.
    func layers(_ solid: ImplicitSolid) -> [TextureLayer] {
        if case .texture(let body, let own) = solid { own + layers(body) } else { [] }
    }

    func point(radius: Double, angle: Double, z: Double) -> Vector3 { Vector3(radius * cos(angle), radius * sin(angle), z) }

    func rig(_ make: (inout GraphBuilder) -> Node, tolerance: Double = 0.02, face choose: (FaceInfo) -> Bool,
             evaluator: Evaluator? = nil, images: ImageResolver = ImageResolver(),
             _ settings: [SocketName: ConstantValue] = [:]) async throws -> Rig {
        var builder = GraphBuilder()
        let part = make(&builder)
        let implicit = builder.add(ToImplicitNode.self, ["tolerance": .number(tolerance)])
        let texture = builder.add(TextureNode.self, settings)
        builder.wire(part, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        let solid = try self.part(try await evaluate(builder, part.id, with: evaluator, images: images), part.id)
        let found = solid.topology.faces.first(where: choose)
        let face = try #require(found)
        let pick = try #require(solid.topology.facePick(for: face.id))
        builder.graph.nodes[texture.id]?.inputValues[NodeSetting.textureFaces] = .facePicks([pick])
        return Rig(builder: builder, part: part, implicit: implicit, texture: texture)
    }
}
#endif
