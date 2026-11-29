// Test fixture file: the knurled handle of the 7d-1 acceptance (surface textures spec §7), on OpenCascade.
#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import CreatorOCCT
import Testing

/// A 20 mm round handle, 40 mm long, chamfered 1 mm at both ends and knurled along its side (`make`'s defaults; `SmallHandle` is a
/// 10 mm one, 10 mm long, chamfered 1 mm, which the quick tests share):
/// Circle → Extrude (symmetric, z from −20 to 20) → Edge Filter (the two circular edges) → Chamfer → To Implicit → Texture → Mesh → Output.
enum KnurledHandle {
    // swiftlint:disable:next large_tuple
    typealias Made = (builder: GraphBuilder, texture: NodeID, mesh: NodeID, output: NodeID, part: Solid)

    /// The graph, the nodes the checks read and the chamfered part the texture's pick was taken from.
    static func make(kernel: any Kernel, radius: Double = 10, length: Double = 40, chamfer distance: Double = 1,
                     evaluator: Evaluator? = nil) async throws -> Made {
        var builder = GraphBuilder()
        let circle = builder.add(CircleNode.self, ["diameter": .number(2 * radius)])
        let extrude = builder.add(ExtrudeNode.self, ["distance": .number(length), "mode": .integer(1)])
        // The circular edges are 2πr long and the seam is `length`, so their mean keeps the circles and leaves the seam out
        // (50 for the full handle: 62.8 against 40).
        let edges = builder.add(EdgeFilterNode.self, ["minLength": .number((2 * Double.pi * radius + length) / 2)])
        let chamfer = builder.add(ChamferNode.self, ["distance": .number(distance)])
        let implicit = builder.add(ToImplicitNode.self, ["tolerance": .number(0.01)])
        let texture = builder.add(TextureNode.self, ["knurl": .integer(2), "size": .number(1), "angle": .number(30),
                                                     "depth": .number(-0.4), "margin": .number(1),
                                                     ])
        let mesh = builder.add(MeshNode.self, ["export resolution": .number(0.05)])
        let output = builder.add(OutputNode.self)
        builder.wire(circle, "profile", to: extrude, "profile")
        builder.wire(extrude, "solid", to: edges, "solid")
        builder.wire(edges, "edges", to: chamfer, "edges")
        builder.wire(chamfer, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        builder.wire(texture, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")

        let evaluator = evaluator ?? Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
        let report = try await evaluator.evaluate(builder.graph, demand: [chamfer.id])
        guard case .solid(let part)? = report.results[chamfer.id]?.outputs?["solid"]?.items.first else {
            throw TextureFixtureError.noSolid(String(describing: report.results[chamfer.id]?.state))
        }
        let sides = part.topology.faces.filter { $0.kind == .cylinder }
        guard sides.count == 1, let side = sides.first, let pick = part.topology.facePick(for: side.id) else {
            throw TextureFixtureError.noSolid("the chamfered part has \(sides.count) cylinder faces")
        }
        builder.graph.nodes[texture.id]?.inputValues[NodeSetting.textureFaces] = .facePicks([pick])
        return (builder, texture.id, mesh.id, output.id, part)
    }
}

/// The handle the quick tests share, built once per process: Ø10 (radius 5), 10 mm long (z from −5 to 5), chamfered 1 mm (a narrower chamfer is a face too thin for a chart at 0.25 mm), so the
/// chart bakes once through `evaluator`, whose results and the shared chart cache every test reads. The full Ø20 × 40 handle is
/// for the acceptance test.
enum SmallHandle {
    static let kernel = OCCTKernel()
    static let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
    private static let made = Memo()

    /// The graph, nodes and part of the small handle; the graph is a copy each caller may change.
    static func get() async throws -> KnurledHandle.Made { try await made.get() }

    private actor Memo {
        private var task: Task<KnurledHandle.Made, any Error>?

        func get() async throws -> KnurledHandle.Made {
            if task == nil {
                task = Task { try await KnurledHandle.make(kernel: SmallHandle.kernel, radius: 5, length: 10, chamfer: 1,
                                                           evaluator: SmallHandle.evaluator) }
            }
            return try await task!.value // swiftlint:disable:this force_unwrapping
        }
    }
}

/// Why a texture fixture could not be built.
enum TextureFixtureError: Error {
    case noSolid(String)
}
#endif
