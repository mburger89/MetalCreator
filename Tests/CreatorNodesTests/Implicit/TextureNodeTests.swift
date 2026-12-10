import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import Testing
@testable import CreatorNodes

/// The Texture node (7d-1, surface textures §5) on the Fake kernel's planar boxes, and the Mesh node's detail warning (T12).
struct TextureNodeTests {
    /// How many layers the chain of textures down from `solid` holds.
    func layerCount(_ solid: ImplicitSolid) -> Int {
        if case .texture(let body, let layers) = solid { layers.count + layerCount(body) } else { 0 }
    }

    func layers(_ solid: ImplicitSolid) -> [TextureLayer] {
        if case .texture(let body, let layers) = solid { layers + self.layers(body) } else { [] }
    }

    // MARK: Refusals

    @Test func noFacesAskForAPick() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        #expect(try await rig.h.run([node]).error(node) == "Pick the faces to texture: Pick Faces in View…")
    }

    @Test func anUnreadableFacesSettingIsRefused() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        rig.h.set(node, NodeSetting.textureFaces, .number(1))
        #expect(try await rig.h.run([node]).error(node) == TextureWording.unreadable)
    }

    @Test func anOffsetBodyIsRefusedInWords() async throws {
        var rig = TextureRig()
        let offset = rig.h.add(ImplicitOffsetNode.self)
        rig.h.wire(rig.implicit, "implicit", to: offset, "implicit")
        let node = rig.texture(over: offset)
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let expected = "Texture needs a body straight from To Implicit (or another Texture), so it knows the faces. "
            + "Put Offset, Shell and unions after Texture."
        #expect(try await rig.h.run([node]).error(node) == expected)
        #expect(TextureWording.notFromToImplicit == expected)
    }

    @Test func aMovedBodyIsRefusedInWords() async throws {
        var rig = TextureRig()
        let placed = rig.h.add(PlaceNode.self)
        let plane = rig.h.add(PlaneNode.self, ["offset": .number(30)])
        rig.h.wire(rig.implicit, "implicit", to: placed, "implicit")
        rig.h.wire(plane, "plane", to: placed, "placements")
        let node = rig.h.add(TextureNode.self, ["knurl": .integer(0)])
        rig.h.wire(placed, "implicits", to: node, "body")
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let expected = "The body was moved after it left its solid, so the picked face is no longer where the solid has it. "
            + "Texture the body before moving it."
        #expect(try await rig.h.run([node]).error(node) == expected)
    }

    @Test func aPickOnAnotherSolidIsRefused() async throws {
        var rig = TextureRig()
        let other = rig.h.box(30, 30, 30)
        let node = rig.texture(over: rig.implicit)
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick(of: other)]))
        let report = try await rig.h.run([node])
        #expect(report.error(node) == "The picked face isn't on the solid this body came from. Pick it again on that solid.")
    }

    @Test(arguments: [(1, "Hex"), (2, "Voronoi"), (3, "Image"), (4, "Field")])
    func aPatternNotYetBuiltIsRefusedInWords(_ index: Int, _ name: String) async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, ["pattern": .integer(index)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        #expect(try await rig.h.run([node]).error(node) == "The \(name) pattern isn't available yet; Knurl is the only one so far.")
    }

    @Test(arguments: [
        ("pattern", 5, "Choose Knurl, Hex", "for “pattern”."), ("pattern", -1, "Choose Knurl, Hex", "for “pattern”."),
        ("knurl", 3, "Choose Straight, Diagonal", "for “knurl”."), ("knurl", -1, "Choose Straight, Diagonal", "for “knurl”."),
    ])
    func anUnknownPatternOrKnurlFormIsRefusedInWords(_ socket: SocketName, _ value: Int, _ start: String, _ end: String) async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, [socket: .integer(value)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let report = try await rig.h.run([node])
        let message = try #require(report.error(node))
        #expect(message.hasPrefix(start) && message.hasSuffix(end), "\(message)")
        #expect(report.implicitSolid(node) == nil)
    }

    @Test(arguments: [
        ("size", 0.1, "“size” must be between 0.2 and 100 mm."), ("size", 101.0, "“size” must be between 0.2 and 100 mm."),
        ("margin", 0.05, "“margin” must be between 0.1 and 20 mm."), ("margin", 21.0, "“margin” must be between 0.1 and 20 mm."),
        ("angle", 61.0, "“angle” must be between -60 and 60°."), ("angle", -61.0, "“angle” must be between -60 and 60°."),
        ("depth", 6.0, "“depth” must be between -5 and 5 mm."), ("depth", -6.0, "“depth” must be between -5 and 5 mm."),
        ("size", Double.nan, "“size” must be between 0.2 and 100 mm."),
    ])
    func aNumberOutsideItsLimitsIsRefusedInWords(_ socket: SocketName, _ value: Double, _ expected: String) async throws {
        var rig = TextureRig()
        // The angle is checked only for a form that uses it.
        let node = rig.texture(over: rig.implicit, ["knurl": .integer(1), socket: .number(value)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        #expect(try await rig.h.run([node]).error(node) == expected)
    }

    // MARK: Building

    @Test func aDepthOfZeroPassesTheBodyThrough() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, ["depth": .number(0)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let report = try await rig.h.run([node, rig.implicit])
        let body = try #require(report.implicitSolid(rig.implicit))
        #expect(report.implicitSolid(node) == body && report.isOK(node))
        let solid = try #require(body.textureBase?.source?.solid)
        let top = try #require(solid.topology.faces.first { $0.normal == .unitZ })
        #expect(await TextureChartCache.shared.bakes(of: solid, face: top.id) == 0)
    }

    @Test func aFacePickedTwiceIsTexturedOnce() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        let pick = try await rig.pick()
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([pick, pick]))
        let solid = try #require(try await rig.h.run([node]).implicitSolid(node))
        #expect(layerCount(solid) == 1)
    }

    @Test func theTopOfABoxIsKnurled() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let report = try await rig.h.run([node, rig.implicit])
        let body = try #require(report.implicitSolid(rig.implicit))
        let solid = try #require(report.implicitSolid(node))
        guard case .texture(_, let made) = solid else {
            Issue.record("not a texture: \(solid.description)")
            return
        }
        #expect(made.count == 1 && report.isOK(node))
        #expect(report.results[node.id]?.facts.isEmpty == true, "no wrap note when the pitch needs no change")
        // The top is at z = 4; Straight grooves of pitch 1 run along Y with a groove centre on x = 0 (the middle), 0.4 deep.
        let point = Vector3(0, 0, 3.8)
        #expect(abs(solid.signedDistance(at: point) - (body.signedDistance(at: point) + 0.4)) < 1e-6)
    }

    /// The Fake's side faces carry no normal, so the second texture takes the bottom (a side face needs OCCT: Task 9).
    @Test func aChainedTextureKeepsTheSourceAndAddsAFace() async throws {
        var rig = TextureRig()
        let first = rig.texture(over: rig.implicit)
        rig.h.set(first, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let second = rig.texture(over: first)
        rig.h.set(second, NodeSetting.textureFaces, .facePicks([try await rig.pick(-.unitZ)]))
        let report = try await rig.h.run([first, second, rig.implicit])
        #expect(report.error(second) == nil, "\(String(describing: report.state(second)))")
        let (one, two) = (try #require(report.implicitSolid(first)), try #require(report.implicitSolid(second)))
        #expect(layerCount(one) == 1 && layerCount(two) == 2)
        let body = try #require(report.implicitSolid(rig.implicit))
        #expect(two.sourceBlocks == body.sourceBlocks && two.sourceBlocks.count == 1)
    }

    @Test func twoTexturesOnTheSameFaceShareTheChartAndBothShow() async throws {
        var rig = TextureRig()
        let pick = try await rig.pick()
        let first = rig.texture(over: rig.implicit, ["depth": .number(-0.4)])
        rig.h.set(first, NodeSetting.textureFaces, .facePicks([pick]))
        let second = rig.texture(over: first, ["depth": .number(-0.2), "size": .number(0.7)])
        rig.h.set(second, NodeSetting.textureFaces, .facePicks([pick]))
        let report = try await rig.h.run([first, second])
        let (one, two) = (try #require(report.implicitSolid(first)), try #require(report.implicitSolid(second)))
        let all = layers(two)
        #expect(all.count == 2 && all[0].chart === all[1].chart)
        #expect(layers(one).first?.chart === all[0].chart)
        // Both grooves have a centre on x = 0. The first's bottom is 0.4 under the top's middle, where the chart's mask is full, so
        // the second layer cuts its own 0.2 mm there and the two sit one on the other.
        let bottom = Vector3(0, 0, 3.6)
        #expect(abs(two.signedDistance(at: bottom) - one.signedDistance(at: bottom) - 0.2) < 1e-6)
    }

    @Test func aBigFaceCoarsensTheChartAndWarns() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        // The chart of the default rig, then the same run on a cache that allows one sample fewer than it stores: a face "too big".
        let whole = try await TextureChartCache.$current.withValue(TextureChartCache()) { try await rig.h.run([node]) }
        let textured = try #require(whole.implicitSolid(node))
        let stored = try #require(layers(textured).first).chart.mask.storedBlockCount * 512
        #expect(whole.warning(node) == nil, "\(String(describing: whole.warning(node)))")
        let report = try await TextureChartCache.$current.withValue(TextureChartCache(maximumSamples: stored - 1)) {
            try await rig.h.run([node])
        }
        let message = try #require(report.warning(node))
        #expect(message.contains("The face is big for the texture's chart, so its edges may be soft. "
            + "Texture a smaller face or raise the tolerance."), "\(message)")
    }

    @Test func aFineToleranceKeepsTheTextureInsideItsChartAndWarnsOfReach() async throws {
        var rig = TextureRig(tolerance: 0.001)
        let pick = try await rig.pick()
        let shallow = rig.texture(over: rig.implicit, ["depth": .number(-0.4)])
        rig.h.set(shallow, NodeSetting.textureFaces, .facePicks([pick]))
        let deep = rig.texture(over: rig.implicit, ["depth": .number(-2)])
        rig.h.set(deep, NodeSetting.textureFaces, .facePicks([pick]))
        let report = try await rig.h.run([shallow, deep, rig.implicit])
        let body = try #require(report.implicitSolid(rig.implicit))
        #expect(report.isOK(shallow), "\(String(describing: report.state(shallow)))")
        let textured = try #require(report.implicitSolid(shallow))
        let layer = try #require(layers(textured).first)
        let covered = layer.chart.mask.bounds
        #expect(covered.min.z < 4 - 0.4 && covered.max.z > 4 + 0.4 && covered.min.x < -10 && covered.max.x > 10)
        let sentence = try #require(ImplicitReach.warnings(for: body, reachedBy: 2).first)
        let message = try #require(report.warning(deep))
        #expect(message.contains(sentence), "\(message)")
    }

    // MARK: The Mesh node

    @Test func theMeshNodeWarnsWhenTheExportIsTooCoarse() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit)
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let coarse = rig.h.add(MeshNode.self, ["export resolution": .number(0.2)])
        rig.h.wire(node, "implicit", to: coarse, "implicit")
        let fine = rig.h.add(MeshNode.self, ["export resolution": .number(0.1)])
        rig.h.wire(node, "implicit", to: fine, "implicit")
        let report = try await rig.h.run([coarse, fine])
        let message = try #require(report.warning(coarse))
        #expect(message.contains("The texture's finest detail is 0.50 mm; export at 0.12 mm or finer to keep it."), "\(message)")
        #expect(report.isOK(fine), "\(String(describing: report.state(fine)))")
    }

    @Test func aTextureWiredStraightIntoAnOutputWarnsAtTheDefaultExport() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, ["size": .number(0.6)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let output = rig.h.add(OutputNode.self, output: true)
        rig.h.wire(node, "implicit", to: output, "mesh")
        let message = try #require(try await rig.h.run([output]).warning(output))
        // Pitch 0.6 has a finest detail of 0.30 mm; the default export is 0.1 mm.
        #expect(message.contains(TextureWording.detail(0.3)), "\(message)")
    }

    @Test func theDetailWordingRoundsTheResolutionDown() {
        #expect(TextureWording.detail(0.30)
            == "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it.")
        #expect(TextureWording.detail(0.01).hasSuffix("export at 0.01 mm or finer to keep it."))
    }

    // MARK: The inspector and the wording

    @Test func theInspectorShowsOnlyKnurlsRows() throws {
        func controls(_ settings: [SocketName: ConstantValue]) throws -> [InspectorControl] {
            var node = BuiltInNodes.registry.makeNode(TextureNode.typeID)
            node.inputValues.merge(settings) { _, given in given }
            return try #require(TextureNode.inspector(for: node).first).controls
        }
        let none = try controls([:])
        #expect(none.first == .note("Faces: none picked"))
        #expect(!none.contains(.segmented("pattern", options: TextureNode.patterns)) && !none.contains(.slider("pattern")))
        #expect(none.contains(.button(title: "Pick Faces in View…", action: .pickTextureFaces)))
        #expect(none.contains(.button(title: "Clear Faces", action: .clearTextureFaces)))
        #expect(none.contains(.slider("angle")), "the default is Diamond")
        #expect(try !controls(["knurl": .integer(0)]).contains(.slider("angle")))
        #expect(try controls(["knurl": .integer(1)]).contains(.slider("angle")))
        #expect(try controls(["knurl": .integer(2)]).contains(.slider("angle")))
        let pick = FacePick(tags: [TopoTag(NodeTag(node: NodeID(), item: 0), .unnamed(face: 0))])
        #expect(try controls([NodeSetting.textureFaces: .facePicks([pick])]).first == .note("Faces: 1 picked"))
        #expect(try controls([NodeSetting.textureFaces: .facePicks([pick, pick])]).first == .note("Faces: 2 picked"))
        let last = try #require(none.last)
        #expect(last == .note("For Knurl, size is the pitch. " + TextureWording.help))
    }

    @Test func theNotesReadAsTheSpecWritesThem() {
        #expect(TextureWording.pitchNote(1.047) == "The pitch is 1.047 mm so the pattern closes round the face.")
        let angle = 28.6 * Double.pi / 180
        #expect(TextureWording.scaledNote(u: 1.02, v: 0.99, angle: angle)
            == "The pattern is scaled 1.02 times along u and 0.99 times along v, at 28.6°, so it closes round the face.")
        #expect(TextureWording.stretch(1.6) == "The face stretches the texture up to 1.6 times; it will look uneven there.")
        #expect(TextureWording.singular == "The face is singular near its axis or a point; the texture fades out there.")
        #expect(TextureWording.sizeNote(4.012) == "The size is 4.012 mm so the pattern closes round the face.")
        #expect(TextureWording.stretchedNote(u: 1.02, v: 0.99)
            == "The pattern is scaled 1.02 times along u and 0.99 times along v so it closes round the face.")
        #expect(TextureWording.hexRotationNote(.pi / 2) == "The rotation is 90° so the hexes close round the face.")
        #expect(TextureWording.pictureRotationNote(.pi) == "The rotation is 180° so the picture closes round the face.")
        #expect(TextureWording.pictureRotationNote(-.pi / 2) == "The rotation is 270° so the picture closes round the face.")
        #expect(TextureWording.note(for: .pitch(1.047)) == TextureWording.pitchNote(1.047))
    }

    /// Checks the sockets' defaults in `TextureNode.inputs` (a node is seeded from those, not from `inputValues`).
    @Test func theNodeIsInTheLibraryAfterOffsetWithItsSocketDefaults() throws {
        let all = BuiltInNodes.all.map { $0.typeID }
        let texture = try #require(all.firstIndex(of: TextureNode.typeID))
        #expect(texture == (try #require(all.firstIndex(of: ImplicitOffsetNode.typeID))) + 1)
        #expect(TextureNode.category == .implicit && TextureNode.displayName == "Texture")
        let defaults = Dictionary(uniqueKeysWithValues: TextureNode.inputs.map { ($0.name, $0.defaultValue) })
        #expect(defaults["depth"] == .number(-0.4) && defaults["knurl"] == .integer(2) && defaults["pattern"] == .integer(0))
        #expect(defaults["size"] == .number(1) && defaults["angle"] == .number(30) && defaults["margin"] == .number(1))
    }
}
