// Test fixture file: the hex skin of the texture-2 benchmark (surface textures spec §7, 7d-2 plan V16), on OpenCascade.
#if canImport(CreatorOCCT)
import CreatorGraph
import CreatorKernel
import CreatorNodes
import CreatorOCCT
import Testing

/// A 60 × 40 × 10 mm plate with a Hex skin on its top face (`make`'s defaults):
/// Rectangle → Extrude → To Implicit (0.01 mm) → Texture (Hex, Ridges, size 4, wall 0.6, flank 45°, depth +0.5, margin 1) → Mesh (export 0.1) → Output.
enum HexPlate {
    /// The graph, the nodes the checks read and the part the texture's pick was taken from; the same shape as `KnurledHandle.make`'s.
    static func make(kernel: any Kernel, width: Double = 60, depth: Double = 40, height: Double = 10) async throws -> KnurledHandle.Made {
        var builder = GraphBuilder()
        let rectangle = builder.add(RectangleNode.self, ["width": .number(width), "height": .number(depth)])
        let extrude = builder.add(ExtrudeNode.self, ["distance": .number(height)])
        let implicit = builder.add(ToImplicitNode.self, ["tolerance": .number(0.01)])
        let texture = builder.add(TextureNode.self, ["pattern": .integer(1), "style": .integer(0),
                                                     "size": .number(4), "wall": .number(0.6), "flank": .number(45),
                                                     "depth": .number(0.5), "margin": .number(1),
                                                     ])
        let mesh = builder.add(MeshNode.self, ["export resolution": .number(0.1)])
        let output = builder.add(OutputNode.self)
        builder.wire(rectangle, "profile", to: extrude, "profile")
        builder.wire(extrude, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        builder.wire(texture, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")

        let report = try await Evaluator(registry: BuiltInNodes.registry, kernel: kernel).evaluate(builder.graph, demand: [extrude.id])
        guard case .solid(let part)? = report.results[extrude.id]?.outputs?["solid"]?.items.first else {
            throw TextureFixtureError.noSolid(String(describing: report.results[extrude.id]?.state))
        }
        // The top face is the planar face facing +z that lies highest (the extrusion's far cap).
        let tops = part.topology.faces.filter { $0.kind == .plane && ($0.normal?.z ?? 0) > 0.5 }
        guard let top = tops.max(by: { $0.centroid.z < $1.centroid.z }), let pick = part.topology.facePick(for: top.id) else {
            throw TextureFixtureError.noSolid("the plate has no top face")
        }
        builder.graph.nodes[texture.id]?.inputValues[NodeSetting.textureFaces] = .facePicks([pick])
        return (builder, texture.id, mesh.id, output.id, part)
    }
}
#endif
