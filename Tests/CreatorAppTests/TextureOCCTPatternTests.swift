#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorOCCT

/// The 7d-2 patterns (Hex, Voronoi, Image, Field) on real OpenCascade solids through the real Evaluator: which way a picture reads on
/// the faces OCCT parameterises right- or left-handed (V10), a lattice closing round a rod, meshes, and what an edit bakes.
struct TextureOCCTPatternTests: TextureOCCTRigging {
    let kernel = PatternParts.kernel

    /// The two pictures (F9): grey rising to the right, and rising upward (white in the top row).
    static let rightward = AppTestImages.greyPNG(16, 16) { column, _ in UInt8(column * 17) }
    static let upward = AppTestImages.greyPNG(16, 16) { _, row in UInt8((15 - row) * 17) }

    /// A copy of the shared rig on `key`'s part with `settings`, a picture embedded and a Linear Gradient wired into "field" (F13): every
    /// pattern has what it needs. The resolver holds both pictures, so a test can swap one for the other.
    func built(_ key: PatternParts.Key, pattern: Int, _ settings: [SocketName: ConstantValue] = [:]) async throws
        -> (rig: Rig, images: ImageResolver) {
        let hash = ImageHash(of: Self.rightward)
        let images = ImageResolver(embedded: [hash: Self.rightward, ImageHash(of: Self.upward): Self.upward])
        var rig = try await PatternParts.get(key)
        let all = ["pattern": .integer(pattern)].merging(settings) { _, given in given }
        rig.builder.graph.nodes[rig.texture.id]?.inputValues.merge(all) { _, given in given }
        rig.builder.graph.nodes[rig.texture.id]?.inputValues[NodeSetting.image] = .image(.embedded(hash))
        let gradient = rig.builder.add(LinearGradientNode.self, ["length": .number(4)])
        rig.builder.wire(gradient, "field", to: rig.texture, "field")
        return (rig, images)
    }

    /// The suite's evaluator: its cache holds the parts and the charts the tests share.
    func evaluator() -> Evaluator { PatternParts.evaluator }

    // MARK: Handedness (V10)

    @Test(arguments: ["box top", "box bottom", "rod side"])
    func aPictureReadsRightFromOutside(_ face: String) async throws {
        let rod = face == "rod side"
        let size = rod ? 6.0 : 10.0
        let settings: [SocketName: ConstantValue] = ["size": .number(size), "depth": .number(0.3), "margin": .number(1)]
        let key: PatternParts.Key = rod ? .rod : (face == "box top" ? .blockTop : .blockBottom)
        let evaluator = evaluator()
        var (rig, images) = try await built(key, pattern: 3, settings)
        let right = try implicit(try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images), rig.texture.id)
        rig.builder.graph.nodes[rig.texture.id]?.inputValues[NodeSetting.image] = .image(.embedded(ImageHash(of: Self.upward)))
        let up = try implicit(try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images), rig.texture.id)

        // F1: the picture is centred at chart (0, 0), the face's middle.
        let (q, t1, t2, n): (Vector3, Vector3, Vector3, Vector3)
        switch face {
        case "box top": (q, t1, t2, n) = (Vector3(0, 0, 3.9), .unitX, .unitY, .unitZ)
        case "box bottom": (q, t1, t2, n) = (Vector3(0, 0, 0.1), .unitX, .unitY, -.unitZ)
        default: (q, t1, t2, n) = (Vector3(-2.9, 0, 0), Vector3(0, -1, 0), .unitZ, -.unitX)
        }
        let chart = try #require(layers(right).first).chart
        // V10 pinned: OCCT's bottom face and cylinder parameterise left-handed seen from outside, the top face right-handed.
        #expect(chart.handedness == (face == "box top" ? 1 : -1), "\(face): handedness \(chart.handedness)")
        let coordinates = chart.coordinates(at: q)
        #expect(abs(coordinates.u) < 1e-2 && abs(coordinates.v) < 1e-2, "\(face): the middle is at (\(coordinates.u), \(coordinates.v))")

        func direction(_ solid: ImplicitSolid) -> Vector3 {
            func delta(_ axis: Vector3) -> Double { solid.signedDistance(at: q + axis * 0.5) - solid.signedDistance(at: q - axis * 0.5) }
            return t1 * -delta(t1) + t2 * -delta(t2)
        }
        let (r, u) = (direction(right), direction(up))
        #expect(r.length > 0.01 && u.length > 0.01, "\(face): the picture is there: R \(r.length), U \(u.length)")
        #expect(r.cross(u).dot(n) > 0, "\(face): R \(r) × U \(u) · n = \(r.cross(u).dot(n))")
    }

    // MARK: Closing round the rod

    /// The value round the ring at radius 2.9 and z 0 moves by no more than the Lipschitz bound allows, seam included.
    func expectNoStepRound(_ solid: ImplicitSolid, _ label: String) {
        let count = 400
        let step = 2 * Double.pi * 2.9 / Double(count)
        let slope = solid.lipschitz
        var last = solid.signedDistance(at: point(radius: 2.9, angle: 0, z: 0))
        let first = last
        var varies = false
        defer { #expect(varies, "\(label): the value is the same all the way round, so no texture is there") }
        for index in 1...count {
            let value = solid.signedDistance(at: point(radius: 2.9, angle: 2 * Double.pi * Double(index) / Double(count), z: 0))
            #expect(abs(value - last) <= slope * step * (1 + 1e-6) + 1e-9, "\(label): step \(index): \(abs(value - last))")
            varies = varies || abs(value - first) > 1e-3
            last = value
        }
    }

    @Test func aHexSkinClosesRoundTheRod() async throws {
        let evaluator = evaluator()
        let (rig, images) = try await built(.rod, pattern: 1,
                                            ["size": .number(1), "wall": .number(0.2), "rotation": .number(0), "depth": .number(-0.3)])
        let report = try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id) == [PayloadFact("Wrap", TextureWording.sizeNote(6 * Double.pi / (11 * 3.0.squareRoot())))])
        expectNoStepRound(try implicit(report, rig.texture.id), "hex")
    }

    @Test func aTurnedHexOnTheRodSnapsWithANote() async throws {
        let evaluator = evaluator()
        let (rig, images) = try await built(.rod, pattern: 1,
                                            ["size": .number(1), "wall": .number(0.2), "rotation": .number(25), "depth": .number(-0.3)])
        let report = try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id).map(\.value).contains("The rotation is 90° so the hexes close round the face."),
                "\(facts(report, rig.texture.id))")
    }

    @Test func aVoronoiSkinClosesRoundTheRod() async throws {
        let evaluator = evaluator()
        let (rig, images) = try await built(.rod, pattern: 2,
                                            ["size": .number(1.5), "seed": .integer(4), "depth": .number(-0.3)])
        let report = try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id) == [PayloadFact("Wrap", TextureWording.sizeNote(6 * Double.pi / 13))])
        expectNoStepRound(try implicit(report, rig.texture.id), "voronoi")
    }

    // MARK: Field, meshes, edits

    @Test func aFieldSkinFollowsTheField() async throws {
        let evaluator = evaluator()
        let (rig, images) = try await built(.plate, pattern: 4, ["depth": .number(-0.3)])
        var builder = rig.builder
        let old = try #require(builder.graph.links.first { $0.to == Endpoint(node: rig.texture.id, socket: "field") })
        builder.graph.links.removeAll { $0 == old }
        let plane = Plane(origin: Vector3(-10, 0, 0), normal: .unitX, xAxis: .unitY)
        let gradient = builder.add(LinearGradientNode.self, ["plane": .plane(plane), "length": .number(20)])
        builder.wire(gradient, "field", to: rig.texture, "field")
        let report = try await evaluate(builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        let solid = try implicit(report, rig.texture.id)
        guard case .texture(let body, _) = solid else {
            Issue.record("not a texture: \(solid.description)")
            return
        }
        for step in 0...12 {
            let x = -6 + Double(step)
            let p = Vector3(x, 0, 0.9)
            let expected = body.signedDistance(at: p) + 0.3 * (x + 10) / 20
            #expect(abs(solid.signedDistance(at: p) - expected) < 1e-6, "x \(x): \(solid.signedDistance(at: p)) vs \(expected)")
        }
    }

    @Test(arguments: [1, 2, 3, 4]) func everyPatternMeshesClosedAndManifold(_ pattern: Int) async throws {
        let evaluator = evaluator()
        let (rig0, images) = try await built(.blockTop, pattern: pattern, ["size": .number(2), "depth": .number(-0.3)])
        var rig = rig0
        // The first preview pass, 1 mm cells: the coarsest that still resolves the 2 mm pattern and the 4 mm block.
        let mesh = rig.builder.add(MeshNode.self, ["preview resolution": .number(1)])
        rig.builder.wire(rig.texture, "implicit", to: mesh, "implicit")
        let report = try await evaluate(rig.builder, mesh.id, with: evaluator, images: images)
        let item = report.results[mesh.id]?.outputs?["mesh"]?.items.first
        guard case .mesh(let payload)? = item, let triangles = payload as? TriangleMesh else {
            Issue.record("no mesh: \(String(describing: report.results[mesh.id]?.state))")
            return
        }
        #expect(MeshTopology(triangles).isClosedManifold, "pattern \(pattern)")
        // The same pass over the plain part: the texture must have changed the surface the mesher saw, or "closed" proves nothing about it.
        let plain = rig.builder.add(MeshNode.self, ["preview resolution": .number(1)])
        rig.builder.wire(rig.implicit, "implicit", to: plain, "implicit")
        let plainReport = try await evaluate(rig.builder, plain.id, with: evaluator, images: images)
        guard case .mesh(let plainPayload)? = plainReport.results[plain.id]?.outputs?["mesh"]?.items.first,
              let plainMesh = plainPayload as? TriangleMesh else {
            Issue.record("no plain mesh: \(String(describing: plainReport.results[plain.id]?.state))")
            return
        }
        #expect(triangles.positions != plainMesh.positions || triangles.triangles != plainMesh.triangles,
                "pattern \(pattern): the textured mesh is the plain part's")
    }

    @Test func editingAPatternsNumbersBakesNothing() async throws {
        let (rig, images) = try await built(.blockTop, pattern: 1, ["size": .number(2), "depth": .number(-0.3)])
        var builder = rig.builder
        // A private evaluator and chart cache: the shared ones may drop the part or a chart under the other tests' load, which would read
        // as a bake. This test asks whether an edit bakes, so nothing but its own evaluations may touch them.
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
        try await TextureChartCache.$current.withValue(TextureChartCache()) {
            func chart() async throws -> TextureChart {
                let solid = try implicit(try await evaluate(builder, rig.texture.id, with: evaluator, images: images), rig.texture.id)
                return try #require(layers(solid).first).chart
            }
            let before = try await chart()
            let edits: [(SocketName, ConstantValue)] = [
                ("size", .number(1.5)), ("wall", .number(0.4)), ("flank", .number(30)), ("rotation", .number(30)),
                ("style", .integer(1)), ("seed", .integer(7)),
                ("pattern", .integer(2)), ("pattern", .integer(3)), ("pattern", .integer(1)),
            ]
            for (socket, value) in edits {
                builder.graph.nodes[rig.texture.id]?.inputValues[socket] = value
                let after = try await chart()
                #expect(after === before, "editing \(socket) baked again")
            }
        }
    }

    // MARK: A picture too wide

    @Test func anUntiledPictureTooWideForTheRodIsRefused() async throws {
        let evaluator = evaluator()
        let (rig, images) = try await built(.rod, pattern: 3,
                                            ["size": .number(20), "depth": .number(0.3)])
        let refused = try await evaluate(rig.builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(refused, rig.texture.id) == "The picture doesn't fit round the face; make “size” smaller or tile it.")
        var builder = rig.builder
        builder.graph.nodes[rig.texture.id]?.inputValues["tile"] = .bool(true)
        builder.graph.nodes[rig.texture.id]?.inputValues["rotation"] = .number(0)
        let report = try await evaluate(builder, rig.texture.id, with: evaluator, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id) == [PayloadFact("Wrap", TextureWording.sizeNote(6 * Double.pi))])
    }
}
#endif

#if canImport(CreatorOCCT)
/// The parts the pattern tests share, each built once per process (a To Implicit and a Texture over its picked face, in a graph each test
/// copies), so the part and each face's chart bake once through `evaluator`, whose caches every test reads (the 7d-1 `SmallHandle` way).
enum PatternParts {
    enum Key: String, Sendable { case rod, blockTop, blockBottom, plate }

    static let kernel = OCCTKernel()
    static let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)
    private static let memo = Memo()

    static func get(_ key: Key) async throws -> TextureOCCTRig { try await memo.get(key) }

    private actor Memo {
        private var tasks: [Key: Task<TextureOCCTRig, any Error>] = [:]

        func get(_ key: Key) async throws -> TextureOCCTRig {
            let task = tasks[key] ?? Task { try await PatternParts.make(key) }
            tasks[key] = task
            return try await task.value
        }
    }

    private static func make(_ key: Key) async throws -> TextureOCCTRig {
        var builder = GraphBuilder()
        let part: Node
        switch key {
        case .rod: part = TextureSolids.rod(&builder)
        case .blockTop, .blockBottom: part = TextureSolids.block(&builder)
        case .plate: part = TextureSolids.plate(&builder)
        }
        let implicit = builder.add(ToImplicitNode.self, ["tolerance": .number(0.02)])
        let texture = builder.add(TextureNode.self)
        builder.wire(part, "solid", to: implicit, "solid")
        builder.wire(implicit, "implicit", to: texture, "body")
        let report = try await evaluator.evaluate(builder.graph, demand: [part.id])
        let items = try #require(report.results[part.id]?.outputs?["solid"]?.items, "\(String(describing: report.results[part.id]?.state))")
        let solid = try #require(items.compactMap { item -> Solid? in if case .solid(let solid) = item { solid } else { nil } }.first)
        let face = try #require(solid.topology.faces.first { face in
            switch key {
            case .rod: face.kind == .cylinder
            case .blockTop: face.kind == .plane && (face.normal?.z ?? 0) > 0.9 && face.centroid.z > 3.9
            case .blockBottom: face.kind == .plane && (face.normal?.z ?? 0) < -0.9 && face.centroid.z < 0.1
            case .plate: face.kind == .plane && (face.normal?.z ?? 0) > 0.9
            }
        })
        let pick = try #require(solid.topology.facePick(for: face.id))
        builder.graph.nodes[texture.id]?.inputValues[NodeSetting.textureFaces] = .facePicks([pick])
        return TextureOCCTRig(builder: builder, part: part, implicit: implicit, texture: texture)
    }
}
#endif
