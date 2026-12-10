import CreatorEditor
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Testing
@testable import CreatorApp

/// "Pick Faces in View…" and "Clear Faces" on a Texture (7d-1 Task 10, R13), over `FakeKernel`: a 4 mm box → To Implicit → Texture.
@MainActor
struct TextureFacePickTests {
    struct Setup {
        var app: AppModel
        var texture: Node
        var part: Node
    }

    func open(stored: [FaceID] = [], pick faces: ((Solid) -> [FaceID])? = nil) async throws -> Setup {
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
        let app = await makeApp(builder.graph)
        if let faces {
            let solid = try #require(solids(app, extrude).first)
            let picks = faces(solid).compactMap { solid.topology.facePick(for: $0) }
            try app.document.perform(.setInput(texture.id, NodeSetting.textureFaces, .facePicks(picks)), name: UndoName.pickTextureFaces)
            await app.settle()
        }
        return Setup(app: app, texture: texture, part: extrude)
    }

    /// `FakeKernel`'s boxes have no centroids, so the faces are told apart by their ids: the top is face 1, a side face 2.
    func top(_ solid: Solid) -> FaceID { FaceID(1) }
    func side(_ solid: Solid) -> FaceID { FaceID(2) }

    func press(_ setup: Setup, _ action: InspectorAction) async throws {
        setup.app.editor.press(action, on: setup.texture.id)
        setup.app.handle(try #require(setup.app.editor.inspectorRequest))
        await setup.app.settle()
    }

    func stored(_ setup: Setup) -> ConstantValue? { setup.app.editor.graph.nodes[setup.texture.id]?.inputValues[NodeSetting.textureFaces] }

    @Test func theInspectorsButtonBeginsAPickOnTheBakedSolid() async throws {
        let setup = try await open()
        try await press(setup, .pickTextureFaces)
        let session = try #require(setup.app.pick, "\(String(describing: setup.app.alert?.message))")
        #expect(session.solid === solids(setup.app, setup.part).first)
        #expect(session.prompt == .textureFaces)
        #expect(session.prompt.text(picked: 0) == "Click the faces to texture · 0 picked")
    }

    @Test func clicksAddAndRemoveFacesAndTintThem() async throws {
        let setup = try await open()
        try await press(setup, .pickTextureFaces)
        let solid = try #require(setup.app.pick?.solid)
        let (top, side) = (top(solid), side(solid))
        setup.app.viewportClicked(.face(solid: 0, top))
        setup.app.viewportClicked(.face(solid: 0, side))
        #expect(setup.app.pick?.selectedFaces == [top, side])
        setup.app.viewportClicked(.face(solid: 0, top))
        #expect(setup.app.pick?.selectedFaces == [side])
        await setup.app.settle()
        #expect(setup.app.viewport.items.first?.selectedFaces == [side])
    }

    @Test func doneWritesThePicksAsOneNamedStep() async throws {
        let setup = try await open()
        try await press(setup, .pickTextureFaces)
        let solid = try #require(setup.app.pick?.solid)
        let side = side(solid)
        setup.app.viewportClicked(.face(solid: 0, side))
        setup.app.finishPick()
        let expected = try #require(solid.topology.facePick(for: side))
        #expect(stored(setup) == .facePicks([expected]))
        #expect(setup.app.document.undoName == UndoName.pickTextureFaces)
        setup.app.document.undo()
        #expect(stored(setup) == nil)
    }

    @Test func escapeLeavesTheGraphAsItWas() async throws {
        let setup = try await open()
        let before = setup.app.document.content
        try await press(setup, .pickTextureFaces)
        let solid = try #require(setup.app.pick?.solid)
        setup.app.viewportClicked(.face(solid: 0, side(solid)))
        setup.app.cancelPick()
        #expect(setup.app.pick == nil)
        #expect(setup.app.document.content == before)
    }

    @Test func aPickBeginsFromTheStoredFaces() async throws {
        let setup = try await open { [top($0)] }
        try await press(setup, .pickTextureFaces)
        let solid = try #require(setup.app.pick?.solid)
        #expect(setup.app.pick?.selectedFaces == [top(solid)])
    }

    @Test func doneWithNothingPickedClearsTheSetting() async throws {
        let setup = try await open { [top($0)] }
        try await press(setup, .pickTextureFaces)
        let solid = try #require(setup.app.pick?.solid)
        setup.app.viewportClicked(.face(solid: 0, top(solid)))
        setup.app.finishPick()
        #expect(stored(setup) == nil)
        #expect(setup.app.document.undoName == UndoName.pickTextureFaces)
    }

    @Test func clearFacesIsOneStepAndNothingWhenEmpty() async throws {
        let setup = try await open { [top($0)] }
        try await press(setup, .clearTextureFaces)
        #expect(stored(setup) == nil)
        #expect(setup.app.document.undoName == UndoName.clearTextureFaces)
        setup.app.document.undo()
        #expect(stored(setup) != nil)
        setup.app.document.redo()
        let name = setup.app.document.undoName
        try await press(setup, .clearTextureFaces)
        #expect(setup.app.document.undoName == name)
        setup.app.document.undo()
        #expect(stored(setup) != nil, "one undo undid the single clear step")
    }

    @Test func insideAGroupIsRefused() async throws {
        let setup = try await open()
        let app = setup.app
        app.editor.selection = [setup.texture.id]
        app.editor.groupSelection()
        let group = try #require(app.editor.selection.first)
        #expect(app.editor.enterGroup(group))
        await app.settle()
        app.beginTextureFacePick(for: setup.texture.id)
        #expect(app.pick == nil)
        #expect(app.alert?.message == "A face can't be picked inside a group yet. Pick it from the top level.")
    }

    @Test func clearingInsideAGroupIsRefused() async throws {
        let setup = try await open { [top($0)] }
        let app = setup.app
        app.editor.selection = [setup.texture.id]
        app.editor.groupSelection()
        let group = try #require(app.editor.selection.first)
        #expect(app.editor.enterGroup(group))
        await app.settle()
        app.clearTextureFaces(of: setup.texture.id)
        #expect(app.alert?.title == "Faces can't be cleared here")
        #expect(app.alert?.message == "Picked faces inside a group can't be cleared yet. Clear them from the top level.")
        #expect(stored(setup) != nil)
    }

    /// Nodes not leading to an Output are not evaluated, so a body wired from one has no result yet: the deterministic "not ready".
    @Test func aBodyNotEvaluatedYetIsToldToWait() async throws {
        var builder = GraphBuilder()
        let (_, extrude) = builder.solid(distance: 4)
        let implicit = builder.add(ToImplicitNode.self)
        let texture = builder.add(TextureNode.self)
        builder.wire(extrude, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        let app = await makeApp(builder.graph)
        #expect(app.editor.result(of: implicit.id) == nil)
        app.beginTextureFacePick(for: texture.id)
        #expect(app.pick == nil)
        #expect(app.alert?.message == TextureWording.bodyNotReady(implicit.name))
    }

    @Test func aBodyWhoseToImplicitFailedNamesIt() async throws {
        var builder = GraphBuilder()
        let (_, extrude) = builder.solid(distance: 4)
        let implicit = builder.add(ToImplicitNode.self, ["tolerance": .number(-1)])
        let texture = builder.add(TextureNode.self)
        builder.wire(extrude, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(texture, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        let app = await makeApp(builder.graph)
        guard case .error? = app.editor.result(of: implicit.id)?.state else {
            Issue.record("To Implicit with a negative tolerance should have failed")
            return
        }
        app.beginTextureFacePick(for: texture.id)
        #expect(app.pick == nil)
        #expect(app.alert?.message == TextureWording.bodyFailed(implicit.name))
    }

    @Test func aBodyWhoseUpstreamTextureFailedNamesThatTexture() async throws {
        var builder = GraphBuilder()
        let (_, extrude) = builder.solid(distance: 4)
        let implicit = builder.add(ToImplicitNode.self)
        let first = builder.add(TextureNode.self)
        let second = builder.add(TextureNode.self)
        builder.wire(extrude, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: first, "body")
        builder.wire(first, "implicit", to: second, "body")
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(second, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        let app = await makeApp(builder.graph)
        guard case .error? = app.editor.result(of: first.id)?.state else {
            Issue.record("the first Texture, with no faces picked, should have failed")
            return
        }
        app.beginTextureFacePick(for: second.id)
        #expect(app.pick == nil)
        #expect(app.alert?.message == TextureWording.bodyFailed(first.name))
    }

    @Test func wordingNamesTheUpstreamNode() {
        #expect(TextureWording.bodyNotReady("To Implicit")
            == "The body isn't ready yet; wait for “To Implicit” to finish, then pick again.")
        #expect(TextureWording.bodyFailed("Texture") == "“Texture” has an error; fix it, then pick again.")
    }

    @Test func aBodyNotFromToImplicitHasNothingToPickOn() async throws {
        var builder = GraphBuilder()
        let sphere = builder.add(ImplicitSphereNode.self)
        let texture = builder.add(TextureNode.self)
        builder.wire(sphere, "implicit", to: texture, "body")
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(texture, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        let app = await makeApp(builder.graph)
        app.beginTextureFacePick(for: texture.id)
        #expect(app.pick == nil)
        #expect(app.alert?.message == TextureWording.notFromToImplicit)
    }

    @Test func theViewportIsNeededToPick() {
        #expect(AppModel.needsViewport(.pickTextureFaces))
        #expect(!AppModel.needsViewport(.clearTextureFaces))
    }
}
