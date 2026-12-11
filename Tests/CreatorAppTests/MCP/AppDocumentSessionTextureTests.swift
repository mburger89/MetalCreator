import CreatorGraph
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorApp

/// `set_file` on a Texture (7d-2 Task 8).
extension AppDocumentSessionTests {
    @Test func setFileGivesATextureItsPicture() async throws {
        var builder = GraphBuilder()
        let texture = builder.add(TextureNode.self)
        let (app, _, core) = await rig(builder.graph)
        let url = temporaryURL("mcp-texture.png")
        defer { try? FileManager.default.removeItem(at: url) }
        try AppTestImages.png().write(to: url)
        let result = try await call(core, "set_file", .object([
            "node": .string(texture.id.rawValue.uuidString), "path": .string(url.path), "embed": .bool(true),
        ]))
        #expect(!result.isError)
        guard case .image(let reference)? = app.document.graph.nodes[texture.id]?.inputValues[NodeSetting.image] else {
            Issue.record("no image setting")
            return
        }
        #expect(reference.isEmbedded)
    }

    @Test func setFileRefusesANodeThatHoldsNoFile() async throws {
        var builder = GraphBuilder()
        let output = builder.add(OutputNode.self)
        let (_, _, core) = await rig(builder.graph)
        let url = temporaryURL("mcp-nofile.png")
        defer { try? FileManager.default.removeItem(at: url) }
        try AppTestImages.png().write(to: url)
        let result = try await call(core, "set_file", .object(["node": .string(output.id.rawValue.uuidString), "path": .string(url.path)]))
        #expect(result.isError)
        #expect(String(describing: result.result).contains(
            "Only an Image Field, a Texture, an Import Mesh, an Import Model or an Import KiCad Board node holds a file."))
    }
}
