// Test fixture file: the knurled handle of the 7d-1 acceptance (surface textures spec §7), on OpenCascade.
#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Testing

/// A 20 mm round handle, 40 mm long, chamfered 1 mm at both ends and knurled along its side:
/// Circle → Extrude (symmetric, z from −20 to 20) → Edge Filter (the two circular edges) → Chamfer → To Implicit → Texture → Mesh → Output.
enum KnurledHandle {
    // swiftlint:disable:next large_tuple
    typealias Made = (builder: GraphBuilder, texture: NodeID, mesh: NodeID, output: NodeID, part: Solid)

    /// The graph, the nodes the checks read and the chamfered part the texture's pick was taken from.
    static func make(kernel: any Kernel) async throws -> Made {
        var builder = GraphBuilder()
        let circle = builder.add(CircleNode.self, ["diameter": .number(20)])
        let extrude = builder.add(ExtrudeNode.self, ["distance": .number(40), "mode": .integer(1)])
        // The circular edges are 62.8 mm long; the seam is 40 mm, so 50 keeps the circles and leaves the seam out.
        let edges = builder.add(EdgeFilterNode.self, ["minLength": .number(50)])
        let chamfer = builder.add(ChamferNode.self, ["distance": .number(1)])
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

        let report = try await Evaluator(registry: BuiltInNodes.registry, kernel: kernel).evaluate(builder.graph, demand: [chamfer.id])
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

/// Why a texture fixture could not be built.
enum TextureFixtureError: Error {
    case noSolid(String)
}
#endif
