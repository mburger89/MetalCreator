import CreatorGeometry
import CreatorGraph
import CreatorKernel
import Testing
@testable import CreatorNodes

/// Box → To Implicit, and the box's extrude to read faces from.
struct TextureRig {
    var h = Harness()
    var box: Node
    var implicit: Node

    init(_ width: Double = 20, _ depth: Double = 10, _ height: Double = 4, tolerance: Double = 0.05) {
        box = h.box(width, depth, height)
        implicit = h.add(ToImplicitNode.self, ["tolerance": .number(tolerance)])
        h.wire(box, "solid", to: implicit, "solid")
    }

    /// A Texture over `body` with `settings`, wired in.
    mutating func texture(over body: Node, _ settings: [SocketName: ConstantValue] = [:]) -> Node {
        let node = h.add(TextureNode.self, ["knurl": .integer(0), "size": .number(1)].merging(settings) { _, given in given })
        h.wire(body, "implicit", to: node, "body")
        return node
    }

    /// The pick of the face of `node`'s solid that looks along `normal`.
    func pick(_ normal: Vector3 = .unitZ, of node: Node? = nil) async throws -> FacePick {
        let extrude = node ?? box
        let solid = try onlySolid(try await h.run([extrude]), extrude)
        let face = try #require(solid.topology.faces.first { ($0.normal ?? .zero).dot(normal) > 0.999 })
        return try #require(solid.topology.facePick(for: face.id))
    }
}
