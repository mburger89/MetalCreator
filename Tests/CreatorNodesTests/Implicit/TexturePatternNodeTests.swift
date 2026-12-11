import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import Foundation
import Testing
@testable import CreatorNodes

/// The Texture node's Hex, Voronoi, Image and Field patterns (7d-2, V2, V13, V14) on the Fake kernel's box 20 × 10 × 4.
struct TexturePatternNodeTests {
    let picture = TestImages.grey(8, 8) { x, y in (x + y) * 255 / 14 }

    func layers(_ solid: ImplicitSolid) -> [TextureLayer] {
        if case .texture(let body, let layers) = solid { layers + self.layers(body) } else { [] }
    }

    /// A Texture of `pattern` on the top, with a picture and a field wired in (F13), and the resolver that holds the picture.
    func make(_ pattern: Int, _ settings: [SocketName: ConstantValue] = [:], picked: Bool = true, picture embedded: Bool = true)
        async throws -> (rig: TextureRig, node: Node, images: ImageResolver) {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, ["pattern": .integer(pattern)].merging(settings) { _, given in given })
        if picked { rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()])) }
        var images = ImageResolver()
        if embedded {
            let hash = ImageHash(of: picture)
            rig.h.set(node, NodeSetting.image, .image(.embedded(hash)))
            images = ImageResolver(embedded: [hash: picture])
        }
        let gradient = rig.h.add(LinearGradientNode.self, ["length": .number(4)])
        rig.h.wire(gradient, "field", to: node, "field")
        return (rig, node, images)
    }

    // MARK: Building

    @Test(arguments: [1, 2, 3, 4]) func eachPatternTexturesTheTop(_ pattern: Int) async throws {
        let (rig, node, images) = try await make(pattern)
        let report = try await rig.h.run([node], images: images)
        #expect(report.error(node) == nil, "\(String(describing: report.state(node)))")
        let solid = try #require(report.implicitSolid(node))
        let made = try #require(layers(solid).first)
        #expect(layers(solid).count == 1)
        switch (pattern, made.pattern) {
        case (1, .hex), (2, .voronoi), (3, .image), (4, .field): break
        default: Issue.record("pattern \(pattern) made \(made.pattern)")
        }
    }

    @Test func anImageWithNoPictureAsksForOne() async throws {
        let (rig, node, images) = try await make(3, picture: false)
        #expect(try await rig.h.run([node], images: images).error(node) == "Choose a picture for the texture.")
        var other = rig
        other.h.set(node, NodeSetting.image, .number(1))
        #expect(try await other.h.run([node], images: images).error(node) == TextureWording.noPicture)
    }

    @Test func aMissingLinkedPictureSaysSoInWords() async throws {
        var (rig, node, images) = try await make(3, picture: false)
        rig.h.set(node, NodeSetting.image, .image(.linked(relativePath: nil, absolutePath: "/no/such/folder/grain.png")))
        images = ImageResolver()
        let message = try #require(try await rig.h.run([node], images: images).error(node))
        #expect(message.hasPrefix("Image 'grain.png' wasn't found at "), "\(message)")
        #expect(message.hasSuffix("Relink it in the inspector."))
    }

    @Test func aFieldPatternWithNothingWiredAsksForAField() async throws {
        var rig = TextureRig()
        let node = rig.texture(over: rig.implicit, ["pattern": .integer(4)])
        rig.h.set(node, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        #expect(try await rig.h.run([node]).error(node) == "Wire a field into Field.")
    }

    // MARK: Numbers

    @Test(arguments: [0, 1, 2, 3]) func aSizeOfNothingIsRefusedForEveryPatternButField(_ pattern: Int) async throws {
        for size in [0.0, -1.0, Double.nan, Double.infinity] {
            let (rig, node, images) = try await make(pattern, ["size": .number(size)])
            let message = try await rig.h.run([node], images: images).error(node)
            #expect(message == "“size” must be between 0.2 and 100 mm.", "size \(size): \(String(describing: message))")
        }
    }

    @Test func aWallAsWideAsTheCellsIsRefused() async throws {
        func error(_ pattern: Int, size: Double, wall: Double) async throws -> String? {
            let (rig, node, images) = try await make(pattern, ["size": .number(size), "wall": .number(wall)])
            return try await rig.h.run([node], images: images).error(node)
        }
        #expect(try await error(1, size: 1, wall: 1) == "“wall” must be less than “size”.")
        #expect(try await error(2, size: 2, wall: 1.6) == "For Voronoi, “wall” must be less than 0.8 times “size”.")
        #expect(try await error(2, size: 2, wall: 2.5) == "For Voronoi, “wall” must be less than 0.8 times “size”.")
        #expect(try await error(2, size: 2, wall: 1.5) == nil)
    }

    @Test func aHexWallIsCheckedAgainstTheClosedSize() throws {
        let closed = TextureClosure.hex(size: 1, rotation: 0, wall: 0.98, flank: .pi / 4, cells: false, turns: (5.0, nil))
        #expect(abs(closed.pattern.size - 5 / (3 * 3.0.squareRoot())) < 1e-9)
        #expect(throws: NodeError.invalidValue(TextureWording.wallTooWideForClosedSize(closed.pattern.size))) {
            try TexturePatternSetup.checkWall(0.98, size: closed.pattern.size, .hex, closed: true)
        }
        #expect(TextureWording.wallTooWideForClosedSize(0.989)
            == "“wall” must be less than the size the pattern closes with round this face, 0.989 mm.")
        #expect(throws: Never.self) { try TexturePatternSetup.checkWall(0.98, size: 1, .hex) }
    }

    @Test func aVoronoiWallIsCheckedAgainstTheClosedSize() throws {
        #expect(throws: NodeError.invalidValue(TextureWording.voronoiWallTooWideForClosedSize(0.9))) {
            try TexturePatternSetup.checkWall(0.8, size: 0.9, .voronoi, closed: true)
        }
        #expect(TextureWording.voronoiWallTooWideForClosedSize(0.9)
            == "For Voronoi, “wall” must be less than 0.8 times the size the pattern closes with round this face, 0.900 mm.")
        #expect(throws: Never.self) { try TexturePatternSetup.checkWall(0.7, size: 0.9, .voronoi, closed: true) }
    }

    @Test func aFieldIgnoresItsHiddenSize() async throws {
        for size in [0.0, -1.0, 1000.0] {
            let (rig, node, images) = try await make(4, ["size": .number(size)])
            #expect(try await rig.h.run([node], images: images).error(node) == nil)
        }
        let (rig, node, images) = try await make(1, ["size": .number(0)])
        #expect(try await rig.h.run([node], images: images).error(node) == "“size” must be between 0.2 and 100 mm.")
    }

    @Test(arguments: [
        ("wall", 0.01, "“wall” must be between 0.05 and 10 mm."), ("wall", 11.0, "“wall” must be between 0.05 and 10 mm."),
        ("flank", 85.0, "“flank” must be between 10 and 80°."), ("flank", 5.0, "“flank” must be between 10 and 80°."),
    ])
    func wallAndFlankOutOfRangeAreRefusedInWords(_ socket: SocketName, _ value: Double, _ expected: String) async throws {
        for pattern in [1, 2] {
            let (rig, node, images) = try await make(pattern, [socket: .number(value)])
            #expect(try await rig.h.run([node], images: images).error(node) == expected)
        }
    }

    @Test(arguments: [("rotation", 1), ("rotation", 3), ("offsetU", 3), ("offsetV", 3)])
    func aNonFiniteRotationOrOffsetIsRefused(_ socket: SocketName, _ pattern: Int) async throws {
        for value in [Double.infinity, Double.nan] {
            let (rig, node, images) = try await make(pattern, [socket: .number(value)])
            #expect(try await rig.h.run([node], images: images).error(node) == "“\(socket)” must be a finite number.")
        }
    }

    @Test func theChecksRunInOrder() async throws {
        // Offset body + Image with no picture: the body is refused first.
        var first = TextureRig()
        let offset = first.h.add(ImplicitOffsetNode.self)
        first.h.wire(first.implicit, "implicit", to: offset, "implicit")
        let behind = first.texture(over: offset, ["pattern": .integer(3)])
        #expect(try await first.h.run([behind]).error(behind) == TextureWording.notFromToImplicit)
        // Image with no picture and no faces: the picture is asked for before the faces.
        let (rig, node, images) = try await make(3, picked: false, picture: false)
        #expect(try await rig.h.run([node], images: images).error(node) == TextureWording.noPicture)
        // A bad size comes before the missing picture.
        let (second, bad, none) = try await make(3, ["size": .number(0)], picked: false, picture: false)
        #expect(try await second.h.run([bad], images: none).error(bad) == "“size” must be between 0.2 and 100 mm.")
    }

    @Test(arguments: [0, 1, 2, 3, 4]) func aDepthOfZeroPassesTheBodyThroughForEveryPattern(_ pattern: Int) async throws {
        let (rig, node, images) = try await make(pattern, ["depth": .number(0)])
        let report = try await rig.h.run([node, rig.implicit], images: images)
        let body = try #require(report.implicitSolid(rig.implicit))
        #expect(report.implicitSolid(node) == body && report.error(node) == nil)
        let solid = try #require(body.textureBase?.source?.solid)
        let top = try #require(solid.topology.faces.first { $0.normal == .unitZ })
        #expect(await TextureChartCache.shared.bakes(of: solid, face: top.id) == 0)
    }

    @Test func switchingThePatternBakesNothing() async throws {
        var charts: [TextureChart] = []
        var (rig, node, images) = try await make(0)
        // One evaluator throughout, so To Implicit's solid is kept and the chart cache sees the same body each time.
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: FakeKernel())
        for pattern in 0...4 {
            rig.h.set(node, "pattern", .integer(pattern))
            let report = try await evaluator.evaluate(rig.h.graph, demand: [node.id], images: images)
            #expect(report.error(node) == nil, "pattern \(pattern): \(String(describing: report.state(node)))")
            let solid = try #require(report.implicitSolid(node))
            let layer = try #require(layers(solid).first)
            charts.append(layer.chart)
        }
        #expect(charts.allSatisfy { $0 === charts[0] })
        images = ImageResolver()
    }

    // MARK: Pictures that do not fit

    /// A chart of the box's top, made periodic round u with `turn` millimetres a turn.
    func roundChart(turn: Double) async throws -> TextureChart {
        let (rig, node, images) = try await make(1)
        let report = try await rig.h.run([node], images: images)
        let solid = try #require(report.implicitSolid(node))
        let flat = try #require(layers(solid).first).chart
        return TextureChart(spacing: flat.spacing, wantedSpacing: flat.wantedSpacing, bandDepth: flat.bandDepth, first: flat.first,
                            firstSine: flat.firstSine, second: flat.second, secondSine: flat.secondSine, mask: flat.mask,
                            boundary: flat.boundary, rimShrink: flat.rimShrink, turns: (turn, nil),
                            slopes: (flat.maskSlope, flat.boundarySlope, flat.coordinateSlope), singularDepth: flat.singularDepth,
                            largestStretch: flat.largestStretch, handedness: flat.handedness)
    }

    @Test func anUntiledPictureTooWideForTheFaceIsRefused() async throws {
        let image = try #require(GreyImage(width: 2, height: 2, pixels: [0, 1, 1, 0]))
        let request = TexturePatternRequest.image(image, size: 10, rotation: 0, offsetU: 0, offsetV: 0, tiled: false)
        let tight = try await roundChart(turn: 8)
        #expect(throws: NodeError.invalidValue("The picture doesn't fit round the face; make “size” smaller or tile it.")) {
            try TexturePatternSetup.build(request, on: tight)
        }
        let small = TexturePatternRequest.image(image, size: 2, rotation: 0, offsetU: 0, offsetV: 0, tiled: false)
        #expect(throws: Never.self) { try TexturePatternSetup.build(small, on: tight) }
        let tiled = TexturePatternRequest.image(image, size: 10, rotation: 0, offsetU: 0, offsetV: 0, tiled: true)
        #expect(throws: Never.self) { try TexturePatternSetup.build(tiled, on: tight) }
    }

    // MARK: Older documents

    /// A format-22 document whose Texture holds only 7d-1's inputs, as 7d-1 wrote them.
    func sevenDOneDocument(_ rig: TextureRig, texture: Node) throws -> Data {
        let data = try GraphFileIO.encode(GraphFile(graph: rig.h.graph))
        var root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        var graph = try #require(root["graph"] as? [String: Any])
        var nodes = try #require(graph["nodes"] as? [[String: Any]])
        let index = try #require(nodes.firstIndex { $0["typeID"] as? String == TextureNode.typeID })
        var values = try #require(nodes[index]["inputValues"] as? [String: Any])
        let facesKey = NodeSetting.textureFaces.rawValue
        let faces = try #require(values[facesKey])
        let written = """
        {"pattern": {"type": "integer", "value": 0}, "depth": {"type": "number", "value": -0.4},
         "size": {"type": "number", "value": 1}, "knurl": {"type": "integer", "value": 0}}
        """
        values = try #require(try JSONSerialization.jsonObject(with: Data(written.utf8)) as? [String: Any])
        values[facesKey] = faces
        nodes[index]["inputValues"] = values
        graph["nodes"] = nodes
        root["graph"] = graph
        return try JSONSerialization.data(withJSONObject: root)
    }

    @Test func aSevenDOneKnurlOpensUnchanged() async throws {
        var rig = TextureRig()
        let old = rig.texture(over: rig.implicit)
        rig.h.set(old, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let file = try GraphFileIO.decode(try sevenDOneDocument(rig, texture: old), registry: BuiltInNodes.registry)
        let opened = try #require(file.graph.nodes[old.id])
        #expect(file.formatVersion == 22 && opened.typeVersion == 1 && opened.inputValues["style"] == nil)
        let fresh = rig.texture(over: rig.implicit)
        rig.h.set(fresh, NodeSetting.textureFaces, .facePicks([try await rig.pick()]))
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: FakeKernel())
        let report = try await evaluator.evaluate(file.graph, demand: [old.id])
        let made = try #require(report.results[old.id]?.outputs?["implicit"]?.implicitSolids?.first)
        guard case .knurl? = layers(made).first?.pattern else {
            Issue.record("not a knurl: \(String(describing: report.results[old.id]?.state))")
            return
        }
        let expected = try #require(try await rig.h.run([fresh]).implicitSolid(fresh))
        for index in 0..<50 {
            let t = Double(index)
            let point = Vector3(-9 + t * 0.37, -4 + t * 0.11, 3.5 + t.truncatingRemainder(dividingBy: 7) * 0.1)
            #expect(abs(made.signedDistance(at: point) - expected.signedDistance(at: point)) < 1e-12)
        }
    }

    // MARK: The Mesh node

    @Test func theMeshNodeWarnsOfAHexsDetail() async throws {
        let (rig, node, images) = try await make(1, ["wall": .number(0.3), "depth": .number(-0.4), "flank": .number(45)])
        var mutable = rig
        let mesh = mutable.h.add(MeshNode.self, ["export resolution": .number(0.1)])
        mutable.h.wire(node, "implicit", to: mesh, "implicit")
        let message = try #require(try await mutable.h.run([mesh], images: images).warning(mesh))
        #expect(message.contains("The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it."), "\(message)")
    }

    @Test func aFieldPatternHasNoDetailWarning() async throws {
        let (rig, node, images) = try await make(4)
        var mutable = rig
        let mesh = mutable.h.add(MeshNode.self, ["export resolution": .number(0.5)])
        mutable.h.wire(node, "implicit", to: mesh, "implicit")
        let report = try await mutable.h.run([mesh], images: images)
        #expect(report.error(mesh) == nil)
        #expect(report.warning(mesh)?.contains("finest detail") != true, "\(String(describing: report.warning(mesh)))")
    }

    @Test func aTinyDetailIsNeverPrintedAsZero() {
        #expect(TextureWording.detail(0.004) == "The texture's finest detail is 0.0040 mm; export at 0.01 mm or finer to keep it.")
        #expect(TextureWording.detail(0.0099).contains("0.0099 mm"))
        #expect(TextureWording.detail(0.30) == "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it.")
    }
}
