import CreatorEditor
import CreatorGraph
import CreatorKernel
import CreatorNodes
import CreatorViewport

extension AppModel {
    /// "Pick Faces in View…" on a Texture (R13): the viewport shows the solid the node's body was baked from, starting from the faces its
    /// picks name now (selected). A click toggles a face; Done (Return) writes the picks and Cancel (Escape) writes nothing. Refused inside a
    /// group, as Loft's face picks are, and for a body that did not come straight from To Implicit.
    public func beginTextureFacePick(for id: NodeID) {
        guard controlNet == nil else { return }
        editor.commitPendingEntry()
        editor.closePalette()
        let graph = editor.graph
        guard let node = graph.nodes[id], node.typeID == TextureNode.typeID else {
            return refusePick("Only a Texture node textures picked faces.")
        }
        guard !editor.isInsideGroup else {
            return refusePick("A face can't be picked inside a group yet. Pick it from the top level.")
        }
        guard let link = graph.incomingLink(to: Endpoint(node: id, socket: "body")) else {
            return refusePick("Wire a body made from a solid with To Implicit into “\(node.name)” first, then pick its faces.")
        }
        let result = editor.result(of: link.from.node)
        guard result?.state.isSuccess == true, let solid = Self.sourceSolid(of: result?.outputs?[link.from.socket]) else {
            // A To Implicit or Texture with no good result yet may still turn out to be the source; anything else never will.
            let upstream = graph.nodes[link.from.node]
            let mayBeSource = upstream?.typeID == ToImplicitNode.typeID || upstream?.typeID == TextureNode.typeID
            guard mayBeSource, result?.state.isSuccess != true, let name = upstream?.name else {
                return refusePick(TextureWording.notFromToImplicit)
            }
            if case .error? = result?.state { return refusePick(TextureWording.bodyFailed(name)) }
            return refusePick(TextureWording.bodyNotReady(name))
        }
        let stored = node.inputValues[NodeSetting.textureFaces]?.facePicks ?? []
        var faces: [FaceID] = []
        for pick in stored {
            if let face = solid.topology.resolution(of: pick).faces.first?.id, !faces.contains(face) { faces.append(face) }
        }
        pick = PickSession(solid: solid, source: link.from, rule: nil, consumer: nil, picked: [], level: editor.levelPath,
                           texture: id, pickedFaces: faces)
    }

    /// A click while a texture's faces are picked: a face of the solid shown is added or removed. An edge or empty space does nothing.
    func toggleTextureFace(_ session: PickSession, _ target: PickTarget?) {
        guard case .face(let index, let face)? = target, viewport.items.indices.contains(index),
              viewport.items[index].solid === session.solid else { return }
        var session = session
        session.toggleFace(face)
        pick = session
    }

    /// Done: the faces' picks (or none, which clears the setting) as one step "Pick Texture Faces". Nothing is written when unchanged.
    func finishTextureFacePick(_ id: NodeID, _ session: PickSession) {
        let picks = session.pickedFaces.compactMap { session.solid.topology.facePick(for: $0) }
        let value: ConstantValue? = picks.isEmpty ? nil : .facePicks(picks)
        guard editor.graph.nodes[id]?.inputValues[NodeSetting.textureFaces] != value else {
            editor.selection = [id]
            return
        }
        do {
            try document.perform(.setInput(id, NodeSetting.textureFaces, value), at: editor.graphPath, name: UndoName.pickTextureFaces)
            editor.selection = [id]
        } catch {
            alert = .problem(AppProblem("The faces couldn't be saved", error.message))
        }
    }

    /// "Clear Faces": the node has nothing picked again, as one undo step.
    public func clearTextureFaces(of id: NodeID) {
        editor.commitPendingEntry()
        guard !editor.isInsideGroup else {
            return refuseClear("Picked faces inside a group can't be cleared yet. Clear them from the top level.")
        }
        guard editor.graph.nodes[id]?.inputValues[NodeSetting.textureFaces] != nil else { return }
        do {
            try document.perform(.setInput(id, NodeSetting.textureFaces, nil), at: editor.graphPath, name: UndoName.clearTextureFaces)
        } catch {
            alert = .problem(AppProblem("The faces weren't cleared", error.message))
        }
    }
}
