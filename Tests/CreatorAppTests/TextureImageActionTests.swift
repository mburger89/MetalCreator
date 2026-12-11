import CreatorEditor
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorApp

/// A Texture's picture (7d-2 Task 8): the Image Field's buttons work on the Texture's own image setting, over `FakeKernel`.
@MainActor
struct TextureImageActionTests {
    let folder = AppTempFolder()
    let picture = AppTestImages.png(level: 100)

    /// A 4 mm box → To Implicit → Texture with pattern 3 (Image) → Mesh → Output.
    func open() async -> (AppModel, Node) {
        var builder = GraphBuilder()
        let (_, extrude) = builder.solid(distance: 4)
        let implicit = builder.add(ToImplicitNode.self)
        let texture = builder.add(TextureNode.self)
        builder.wire(extrude, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(texture, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        var graph = builder.graph
        graph.nodes[texture.id]?.inputValues["pattern"] = .integer(3)
        let app = await makeApp(graph)
        return (app, graph.nodes[texture.id] ?? texture)
    }

    @Test func choosingAPictureGivesTheTextureItsImage() async throws {
        let (app, texture) = await open()
        let file = try folder.write(picture, to: "bricks.png")
        await app.performImage(.chooseImage, on: texture.id, using: ScriptedPicker([file]))
        let hash = ImageHash(of: picture)
        #expect(app.document.graph.nodes[texture.id]?.inputValues[NodeSetting.image] == .image(.embedded(hash)))
        #expect(app.document.undoName == "Choose Image")
        await app.settle()
        // No face is picked here, so the node still errors, but with the check after the picture's (V13): the picture was accepted.
        #expect(app.document.results[texture.id]?.state == .error(TextureWording.noFaces))
    }

    @Test func theInspectorOffersThePictureButtons() async throws {
        let (app, texture) = await open()
        app.editor.selection = [texture.id]
        let rows = app.editor.inspectorPage.sections.flatMap(\.rows)
        #expect(rows.contains(.button(title: "Choose Image…", action: .chooseImage)))
    }
}
