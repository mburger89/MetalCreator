import CreatorEditor
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import CreatorViewport

extension AppModel {
    /// An inspector button (spec §6.4), from `EditorModel.inspectorRequest`.
    public func handle(_ request: InspectorRequest) {
        if Self.needsViewport(request.action) { leaveDrawingForViewport() }
        carryOut(request)
    }

    private func carryOut(_ request: InspectorRequest) {
        switch request.action {
        case .pickEdgesInView, .pickFacesInView:
            handleSurfaceEditPick(request)
        case .pickLoftStartFace, .pickLoftEndFace, .clearLoftStartFace, .clearLoftEndFace:
            handleLoftEnd(request)
        case .editSketch:
            // Only a double click on the graph canvas can ask while a sketch is open (the inspector shows the
            // sketch's lists then): it changes nothing, so the stroke, selection and camera stay (Errata (S5b)).
            guard sketch == nil else { return }
            // The sketch editor works on the top level's graph, as the rest of sketch mode does.
            guard !editor.isInsideGroup else {
                alert = .problem(AppProblem("The sketch can't be edited here",
                                            "Sketches inside a group can't be edited yet. Edit it before grouping, or from the top level."))
                return
            }
            beginSketch(for: request.node)
        case .chooseImage, .linkImage, .relinkImage, .embedImage:
            handleImage(request)
        case .chooseMeshFile, .relinkMeshFile, .embedMeshFile, .choosePCBFile, .relinkPCBFile, .chooseModelFile, .relinkModelFile,
             .embedModelFile:
            handleFileButton(request)
        case .editControlPoints:
            editControlPoints(of: request.node)
        case .pickTrimRegions, .clearTrimRegions, .pickTargetEdgesInView, .pickOtherEdgesInView, .pickTextureFaces,
             .clearTextureFaces:
            handleSurfaceEditPick(request)
        case .editGroup, .makeUnique, .ungroup:
            break  // The graph panel carries the group buttons out itself (`EditorModel.press`).
        }
    }

    /// The inspector actions that work in the 3D view: in Drawing they switch to Model first (drawings plan R21).
    static func needsViewport(_ action: InspectorAction) -> Bool {
        switch action {
        case .pickEdgesInView, .pickFacesInView, .pickLoftStartFace, .pickLoftEndFace, .editSketch, .editControlPoints,
             .pickTrimRegions, .pickTargetEdgesInView, .pickOtherEdgesInView, .pickTextureFaces:
            true
        case .clearLoftStartFace, .clearLoftEndFace, .clearTrimRegions, .chooseImage, .linkImage, .relinkImage, .embedImage,
             .chooseMeshFile, .relinkMeshFile, .embedMeshFile, .choosePCBFile, .relinkPCBFile, .chooseModelFile, .relinkModelFile,
             .embedModelFile, .editGroup, .makeUnique, .ungroup, .clearTextureFaces:
            false
        }
    }

    /// The pick buttons: edges and faces, Trim Surface's regions, Match Surface's target and Blend Surface's other edge.
    private func handleSurfaceEditPick(_ request: InspectorRequest) {
        switch request.action {
        case .pickEdgesInView: beginPick(for: request.node)
        case .pickFacesInView: beginFacePick(for: request.node)
        case .pickTrimRegions: beginTrimRegionPick(for: request.node)
        case .clearTrimRegions: clearTrimRegions(of: request.node)
        case .pickTargetEdgesInView: beginPick(for: request.node, socket: "target")
        case .pickOtherEdgesInView: beginPick(for: request.node, socket: "other edges")
        case .pickTextureFaces: beginTextureFacePick(for: request.node)
        case .clearTextureFaces: clearTextureFaces(of: request.node)
        default: break
        }
    }

    /// A file button of the Import Mesh, Import KiCad Board or Import Model inspector.
    private func handleFileButton(_ request: InspectorRequest) {
        switch request.action {
        case .chooseMeshFile, .relinkMeshFile, .embedMeshFile: handleMeshFile(request)
        case .choosePCBFile, .relinkPCBFile: handleBoardFile(request)
        case .chooseModelFile, .relinkModelFile, .embedModelFile: handleModelFile(request)
        case .pickEdgesInView, .pickFacesInView, .pickLoftStartFace, .pickLoftEndFace, .clearLoftStartFace, .clearLoftEndFace,
             .editSketch, .chooseImage, .linkImage, .relinkImage, .embedImage, .editGroup, .makeUnique, .ungroup,
             .editControlPoints, .pickTrimRegions, .clearTrimRegions, .pickTargetEdgesInView, .pickOtherEdgesInView,
             .pickTextureFaces, .clearTextureFaces: break
        }
    }

    /// "Pick edges in view…" (spec §5.3 rule 5) on an Edges by Tag rule, or on a feature (Fillet, Chamfer):
    /// - an Edges by Tag rule picks on the solid wired into it, starting from what it matches now;
    /// - a feature whose edges come from an Edges by Tag rule picks into that rule;
    /// - a feature whose edges come from another rule picks on that rule's solid, starting from its edges, and Done
    ///   wires a new Edges by Tag rule in its place.
    public func beginPick(for id: NodeID) {
        beginPick(for: id, socket: "edges")
    }

    /// The same for the edge socket named `socket` of a feature: Fillet's and Chamfer's `edges`, Match Surface's `edges` and `target`,
    /// Blend Surface's `edges` and `other edges`. An Edges by Tag rule picks on its own solid whatever the socket.
    public func beginPick(for id: NodeID, socket: SocketName) {
        guard controlNet == nil else { return }
        leaveDrawingForViewport()
        editor.commitPendingEntry()
        // The banner's Escape and Return are button shortcuts, which run before the palette's keys in `onInput`.
        editor.closePalette()
        let graph = editor.graph
        guard let node = graph.nodes[id] else { return }
        if node.typeID == EdgesByTagNode.typeID {
            guard let source = graph.incomingLink(to: Endpoint(node: id, socket: "solid"))?.from,
                  let solid = solid(at: source) else {
                return refusePick("Wire a solid with a result into “\(node.name)” first, then pick its edges.")
            }
            let current = SceneBuilder.edgeSets(editor.result(of: id)).first { $0.solid === solid }?.edges ?? []
            pick = PickSession(solid: solid, source: source, rule: id, consumer: nil, picked: current, level: editor.levelPath)
            return
        }
        let consumer = Endpoint(node: id, socket: socket)
        guard let link = graph.incomingLink(to: consumer), let upstream = graph.nodes[link.from.node] else {
            // Match and Blend Surface have two edge sockets, so their sentence says which one is unwired.
            let twoSockets = node.typeID == MatchSurfaceNode.typeID || node.typeID == BlendSurfaceNode.typeID
            let target = twoSockets ? "“\(socket)” of “\(node.name)”" : "“\(node.name)”"
            return refusePick("Wire an edge rule into \(target) first, so there are edges to pick on.")
        }
        if upstream.typeID == EdgesByTagNode.typeID { return beginPick(for: upstream.id) }
        guard let set = SceneBuilder.edgeSets(editor.result(of: upstream.id)).first, let source = producer(of: set.solid) else {
            return refusePick("“\(upstream.name)” has no edges to start from yet.")
        }
        pick = PickSession(solid: set.solid, source: source, rule: nil, consumer: consumer, picked: set.edges,
                           level: editor.levelPath)
    }

    /// Done: the picks go into the rule (or a new one), as one undo step, and the rule is selected. A pick whose level
    /// is no longer the one shown is dropped without writing.
    public func finishPick() {
        guard let session = pick else { return }
        pick = nil
        // The level changed and `refreshScene` hasn't cancelled the pick yet: its nodes belong to another graph.
        guard session.level == editor.levelPath else { return }
        if let trim = session.trimRegions {
            finishTrimRegionPick(trim, session)
            return
        }
        if let texture = session.texture {
            finishTextureFacePick(texture, session)
            return
        }
        // A face pick (for a lattice's region) never writes an Edges by Tag rule.
        guard !session.picksFace else { return }
        let picks = ConstantValue.edgePicks(session.solid.topology.picks(for: session.picked))
        do {
            if let rule = session.rule {
                try document.perform(.setInput(rule, NodeSetting.picks, relativeToLevel(picks)), at: editor.graphPath,
                                     name: UndoName.pickEdges)
                editor.selection = [rule]
            } else {
                editor.selection = [try addRule(picks, from: session.source, into: session.consumer, named: UndoName.pickEdges)]
            }
        } catch {
            alert = .problem(AppProblem("The picked edges couldn't be saved", error.message))
        }
    }

    /// Cancel: leaves the graph as it was.
    public func cancelPick() {
        pick = nil
    }

    /// A click in the viewport. While picking, a click on an edge of the picked solid adds or removes it; otherwise it selects
    /// the feature behind the part clicked (`selectFeature(at:)`).
    func viewportClicked(_ target: PickTarget?) {
        // The model dimension tool takes the click first (before the feature selection and the pick session).
        if modelDimension != nil {
            modelDimensionClicked(target)
            return
        }
        guard var session = pick else {
            // Not picking: in the part view a click selects the feature behind it (a sketch has its own tools).
            if sketch == nil { selectFeature(at: target) }
            return
        }
        guard session.level == editor.levelPath else {
            pick = nil
            return
        }
        if let lattice = session.lattice {
            finishFacePick(for: lattice, session, target)
            return
        }
        if let end = session.loftEnd {
            finishLoftFacePick(end, session, target)
            return
        }
        if session.trimRegions != nil {
            toggleTrimRegion(session, target)
            return
        }
        if session.texture != nil {
            toggleTextureFace(session, target)
            return
        }
        guard case .edge(let index, let edge)? = target, viewport.items.indices.contains(index),
              viewport.items[index].solid === session.solid else { return }
        session.toggle(edge)
        pick = session
    }

    /// "Select Edges of Face" (spec §6.3): while picking, adds the face's edges to the pick; otherwise makes a new
    /// Edges by Tag rule holding them, wired from the node that made the solid, and selects it.
    func selectEdgesOfFace(_ face: ViewportFaceRef, _ picks: [EdgePick], _ edges: [EdgeID]) {
        guard viewport.items.indices.contains(face.solidIndex) else { return }
        let solid = viewport.items[face.solidIndex].solid
        if var session = pick {
            guard !session.picksFace, solid === session.solid else { return }
            session.add(edges)
            pick = session
            return
        }
        guard let source = producer(of: solid) else {
            alert = .problem(AppProblem("No rule was made", "The node that made this solid can't be found."))
            return
        }
        do {
            editor.selection = [try addRule(.edgePicks(picks), from: source, into: nil, named: UndoName.selectEdgesOfFace)]
        } catch {
            alert = .problem(AppProblem("No rule was made", error.message))
        }
    }

    /// Adds an Edges by Tag rule holding `picks`, wired from `source` and, when given, into `consumer` (replacing
    /// its wire), as one undo step called `name`. It's placed between the two nodes, or beside `source`.
    func addRule(_ picks: ConstantValue, from source: Endpoint, into consumer: Endpoint?,
                 named name: String) throws(GraphError) -> NodeID {
        let graph = editor.graph
        let from = graph.nodes[source.node]?.position ?? .zero
        let position = consumer.flatMap { graph.nodes[$0.node]?.position }.map { (from + $0) * 0.5 + Vector2(0, 140) }
            ?? from + Vector2(240, 140)
        var rule = registry.makeNode(EdgesByTagNode.typeID, at: position)
        rule.inputValues[NodeSetting.picks] = relativeToLevel(picks)
        var commands: [GraphCommand] = [.addNode(rule), .connect(Link(from: source, to: Endpoint(node: rule.id, socket: "solid")))]
        if let consumer {
            commands.append(.connect(Link(from: Endpoint(node: rule.id, socket: "edges"), to: consumer)))
        }
        try document.perform(.batch(commands), at: editor.graphPath, name: name)
        return rule.id
    }

    /// A pick made in the viewport, as the graph panel's level names faces: the faces shown were made under the
    /// instance's identities, and a pick stored inside a group names them as its definition does
    /// (`GraphContent.relativeToLevel`), so every instance reads it as its own. On the top level it is unchanged.
    func relativeToLevel(_ picks: ConstantValue) -> ConstantValue {
        document.content.relativeToLevel(picks, levels: editor.levelPath, registry: document.registry)
    }

    /// The output socket that produced `solid`, by identity: a shown solid's recorded source, else any node
    /// whose current result carries it, preferring a node that isn't an Output (which only passes it through).
    func producer(of solid: Solid) -> Endpoint? {
        // `sources` come from the scene shown, which in Final preview carries the top level's endpoints (an Output
        // passes on what is wired into it): inside a group only a source that is a node of the level shown counts.
        if let source = sources[ObjectIdentifier(solid)], editor.graph.nodes[source.node] != nil { return source }
        let results = editor.levelResults
        let candidates = results.keys.sorted().flatMap { id -> [(Endpoint, Bool)] in
            // Group Output only passes its inputs on to the group node: it has no output to wire from.
            guard let result = results[id], result.state.isSuccess, let outputs = result.outputs,
                  editor.graph.nodes[id]?.typeID != GroupNodes.outputTypeID else { return [] }
            let isOutput = editor.graph.nodes[id]?.isOutput ?? false
            return outputs.keys.sorted().compactMap { socket in
                outputs[socket]?.items.contains { scalar in
                    if case .solid(let candidate) = scalar { candidate === solid } else { false }
                } == true ? (Endpoint(node: id, socket: socket), isOutput) : nil
            }
        }
        return candidates.first { !$0.1 }?.0 ?? candidates.first?.0
    }

    /// The first solid the output `endpoint` carries now.
    func solid(at endpoint: Endpoint) -> Solid? {
        guard let result = editor.result(of: endpoint.node), result.state.isSuccess else { return nil }
        for case .solid(let solid) in result.outputs?[endpoint.socket]?.items ?? [] { return solid }
        return nil
    }

    /// A failed node's kept output (`NodeFailure.recovery`), for a pick that must start although the node has failed.
    func recoveredSolid(at endpoint: Endpoint) -> Solid? {
        guard let result = editor.result(of: endpoint.node) else { return nil }
        for case .solid(let solid) in result.recovery?[endpoint.socket]?.items ?? [] { return solid }
        return nil
    }

    func refusePick(_ message: String) {
        alert = .problem(AppProblem("Nothing to pick on", message))
    }

    /// A "Clear …" that cannot run where it was asked: its own title, not the pick alert's.
    func refuseClear(_ message: String) {
        alert = .problem(AppProblem("Faces can't be cleared here", message))
    }
}
