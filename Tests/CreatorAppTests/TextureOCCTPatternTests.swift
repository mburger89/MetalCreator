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
    let kernel = OCCTKernel()

    /// The two pictures (F9): grey rising to the right, and rising upward (white in the top row).
    static let rightward = AppTestImages.greyPNG(16, 16) { column, _ in UInt8(column * 17) }
    static let upward = AppTestImages.greyPNG(16, 16) { _, row in UInt8((15 - row) * 17) }

    /// A rig on `make`'s part and the face `choose` picks, with `settings`, a picture (`picture`) embedded and a Linear Gradient wired
    /// into "field" (F13): every pattern has what it needs.
    func built(_ make: (inout GraphBuilder) -> Node, face choose: (FaceInfo) -> Bool, pattern: Int, picture: Data = rightward,
               _ settings: [SocketName: ConstantValue] = [:]) async throws -> (rig: Rig, images: ImageResolver) {
        let hash = ImageHash(of: picture)
        let images = ImageResolver(embedded: [hash: picture])
        let all = ["pattern": .integer(pattern)].merging(settings) { _, given in given }
        var rig = try await self.rig(make, face: choose, images: images, all)
        rig.builder.graph.nodes[rig.texture.id]?.inputValues[NodeSetting.image] = .image(.embedded(hash))
        let gradient = rig.builder.add(LinearGradientNode.self, ["length": .number(4)])
        rig.builder.wire(gradient, "field", to: rig.texture, "field")
        return (rig, images)
    }

    static func top(_ face: FaceInfo) -> Bool { face.kind == .plane && (face.normal?.z ?? 0) > 0.9 && face.centroid.z > 3.9 }
    static func bottom(_ face: FaceInfo) -> Bool { face.kind == .plane && (face.normal?.z ?? 0) < -0.9 && face.centroid.z < 0.1 }

    // MARK: Handedness (V10)

    @Test(arguments: ["box top", "box bottom", "rod side"])
    func aPictureReadsRightFromOutside(_ face: String) async throws {
        let rod = face == "rod side"
        let picked: (FaceInfo) -> Bool
        switch face {
        case "box top": picked = Self.top
        case "box bottom": picked = Self.bottom
        default: picked = { $0.kind == .cylinder }
        }
        let size = rod ? 6.0 : 10.0
        let settings: [SocketName: ConstantValue] = ["size": .number(size), "depth": .number(0.3), "margin": .number(1)]
        let part = rod ? TextureSolids.rod : TextureSolids.block
        func textured(_ picture: Data) async throws -> ImplicitSolid {
            let (rig, images) = try await built(part, face: picked, pattern: 3, picture: picture, settings)
            return try implicit(try await evaluate(rig.builder, rig.texture.id, images: images), rig.texture.id)
        }
        let right = try await textured(Self.rightward)
        let up = try await textured(Self.upward)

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
        let count = 2_000
        let step = 2 * Double.pi * 2.9 / Double(count)
        let slope = solid.lipschitz
        var last = solid.signedDistance(at: point(radius: 2.9, angle: 0, z: 0))
        for index in 1...count {
            let value = solid.signedDistance(at: point(radius: 2.9, angle: 2 * Double.pi * Double(index) / Double(count), z: 0))
            #expect(abs(value - last) <= slope * step * (1 + 1e-6) + 1e-9, "\(label): step \(index): \(abs(value - last))")
            last = value
        }
    }

    @Test func aHexSkinClosesRoundTheRod() async throws {
        let (rig, images) = try await built(TextureSolids.rod, face: { $0.kind == .cylinder }, pattern: 1,
                                            ["size": .number(1), "wall": .number(0.2), "rotation": .number(0)])
        let report = try await evaluate(rig.builder, rig.texture.id, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id) == [PayloadFact("Wrap", TextureWording.sizeNote(6 * Double.pi / (11 * 3.0.squareRoot())))])
        #expect(facts(report, rig.texture.id).first?.value.hasPrefix("The size is 0.989 mm") == true)
        expectNoStepRound(try implicit(report, rig.texture.id), "hex")
    }

    @Test func aTurnedHexOnTheRodSnapsWithANote() async throws {
        let (rig, images) = try await built(TextureSolids.rod, face: { $0.kind == .cylinder }, pattern: 1,
                                            ["size": .number(1), "wall": .number(0.2), "rotation": .number(25)])
        let report = try await evaluate(rig.builder, rig.texture.id, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id).map(\.value).contains("The rotation is 90° so the hexes close round the face."),
                "\(facts(report, rig.texture.id))")
    }

    @Test func aVoronoiSkinClosesRoundTheRod() async throws {
        let (rig, images) = try await built(TextureSolids.rod, face: { $0.kind == .cylinder }, pattern: 2,
                                            ["size": .number(1.5), "seed": .integer(4)])
        let report = try await evaluate(rig.builder, rig.texture.id, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id).contains { $0.value.hasPrefix("The size is ") }, "\(facts(report, rig.texture.id))")
        expectNoStepRound(try implicit(report, rig.texture.id), "voronoi")
    }

    // MARK: Field, meshes, edits

    @Test func aFieldSkinFollowsTheField() async throws {
        let (rig, images) = try await built(TextureSolids.plate, face: { $0.kind == .plane && ($0.normal?.z ?? 0) > 0.9 }, pattern: 4,
                                            ["depth": .number(-0.3)])
        var builder = rig.builder
        let old = try #require(builder.graph.links.first { $0.to == Endpoint(node: rig.texture.id, socket: "field") })
        builder.graph.links.removeAll { $0 == old }
        let plane = Plane(origin: Vector3(-10, 0, 0), normal: .unitX, xAxis: .unitY)
        let gradient = builder.add(LinearGradientNode.self, ["plane": .plane(plane), "length": .number(20)])
        builder.wire(gradient, "field", to: rig.texture, "field")
        let report = try await evaluate(builder, rig.texture.id, images: images)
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
        let (rig0, images) = try await built(TextureSolids.block, face: Self.top, pattern: pattern,
                                            ["size": .number(2), "depth": .number(-0.3)])
        var rig = rig0
        let mesh = rig.builder.add(MeshNode.self)
        rig.builder.wire(rig.texture, "implicit", to: mesh, "implicit")
        let report = try await evaluate(rig.builder, mesh.id, images: images)
        let item = report.results[mesh.id]?.outputs?["mesh"]?.items.first
        guard case .mesh(let payload)? = item, let triangles = payload as? TriangleMesh else {
            Issue.record("no mesh: \(String(describing: report.results[mesh.id]?.state))")
            return
        }
        #expect(MeshTopology(triangles).isClosedManifold, "pattern \(pattern)")
    }

    @Test func editingAPatternsNumbersBakesNothing() async throws {
        let (rig, images) = try await built(TextureSolids.block, face: Self.top, pattern: 1, ["size": .number(2), "depth": .number(-0.3)])
        var builder = rig.builder
        let evaluator = Evaluator(registry: BuiltInNodes.registry, kernel: kernel)  // one evaluator: its cache holds the part and its chart
        func chart() async throws -> TextureChart {
            let solid = try implicit(try await evaluate(builder, rig.texture.id, with: evaluator, images: images), rig.texture.id)
            return try #require(layers(solid).first).chart
        }
        let before = try await chart()
        let edits: [(SocketName, ConstantValue)] = [("size", .number(1.5)), ("wall", .number(0.4)), ("flank", .number(30)),
                                                    ("rotation", .number(30)), ("style", .integer(1)), ("seed", .integer(7)),
                                                    ("pattern", .integer(2)), ("pattern", .integer(3)), ("pattern", .integer(1)),
                                                    ]
        for (socket, value) in edits {
            builder.graph.nodes[rig.texture.id]?.inputValues[socket] = value
            let after = try await chart()
            #expect(after === before, "editing \(socket) baked again")
        }
    }

    // MARK: A picture too wide

    @Test func anUntiledPictureTooWideForTheRodIsRefused() async throws {
        let (rig, images) = try await built(TextureSolids.rod, face: { $0.kind == .cylinder }, pattern: 3, ["size": .number(20)])
        let refused = try await evaluate(rig.builder, rig.texture.id, images: images)
        #expect(error(refused, rig.texture.id) == "The picture doesn't fit round the face; make “size” smaller or tile it.")
        var builder = rig.builder
        builder.graph.nodes[rig.texture.id]?.inputValues["tile"] = .bool(true)
        builder.graph.nodes[rig.texture.id]?.inputValues["rotation"] = .number(0)
        let report = try await evaluate(builder, rig.texture.id, images: images)
        #expect(error(report, rig.texture.id) == nil, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(facts(report, rig.texture.id) == [PayloadFact("Wrap", TextureWording.sizeNote(6 * Double.pi))])
    }
}
#endif
