#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorOCCT

/// The Texture node (7d-1, surface textures §5) on real OpenCascade solids through the real Evaluator: the knurled handle (the small one, Ø10 × 10 mm chamfered 1, shared: see
/// `SmallHandle`), a plate a millimetre thick, a lofted B-spline face, a cone and a torus. The Fake kernel has no normals on side faces, so these are where the
/// curved faces are tried. Charts are counted per solid and face (`TextureChartCache.bakes(of:face:)`), never by global counts.
struct TextureOCCTTests: TextureOCCTRigging {
    let kernel = OCCTKernel()

    // MARK: The handle

    @Test func theHandleIsKnurledAndClosesRoundTheCylinder() async throws {
        let handle = try await SmallHandle.get()
        let report = try await evaluate(handle.builder, handle.texture, with: SmallHandle.evaluator)
        #expect(report.results[handle.texture]?.state.isSuccess == true, "\(String(describing: report.results[handle.texture]?.state))")
        #expect(facts(report, handle.texture) == [PayloadFact("Wrap", "The pitch is 1.008 mm so the pattern closes round the face.")])
        #expect(warnings(report, handle.texture).isEmpty)
        let solid = try implicit(report, handle.texture)
        // Round the middle, a groove's centre line cuts to 0.4 mm deep and a raised point is left on the cylinder: scan a patch for both
        // (radius 5: a patch 1.5 mm each way, which holds a whole period of the pattern).
        var deepest = -Double.infinity, raised = Double.infinity
        for step in 0..<150 {
            for ring in 0..<150 {
                let angle = 0.06 + Double(step) * 0.002, z = -0.75 + Double(ring) * 0.01
                deepest = max(deepest, solid.signedDistance(at: point(radius: 4.6, angle: angle, z: z)))
                raised = min(raised, solid.signedDistance(at: point(radius: 5, angle: angle, z: z)))
            }
        }
        #expect(abs(deepest) < 2e-2, "a groove's floor at r 4.6 is on the surface: \(deepest)")
        #expect(abs(raised) < 2e-2, "a raised point at r 5 is on the surface: \(raised)")
        // And the grooves are there: a point on the cylinder is cut somewhere in the patch.
        let cut = (0..<400).map { solid.signedDistance(at: point(radius: 5, angle: 0.06 + Double($0) * 0.003, z: 0)) }.max() ?? 0
        #expect(cut > 0.2, "grooves reach \(cut)")
    }

    @Test func theChamferedEndsAreUntouched() async throws {
        let handle = try await SmallHandle.get()
        let report = try await evaluate(handle.builder, handle.texture, with: SmallHandle.evaluator)
        let solid = try implicit(report, handle.texture)
        guard case .texture(let body, _) = solid else {
            Issue.record("not a texture: \(solid.description)")
            return
        }
        var dice = Dice()
        var far = 0, near = 0
        while far < 2000 || near < 2000 {
            let radius = 2.5 + 3.5 * dice.next(), angle = 2 * Double.pi * dice.next(), sign = dice.next() < 0.5 ? -1.0 : 1.0
            if far < 2000 {
                let p = point(radius: radius, angle: angle, z: sign * (4.45 + 0.55 * dice.next()))
                #expect(abs(solid.signedDistance(at: p) - body.signedDistance(at: p)) < 1e-9, "\(p)")
                far += 1
            }
            if near < 2000 {
                let p = point(radius: radius, angle: angle, z: sign * (4 + 0.45 * dice.next()))
                #expect(abs(solid.signedDistance(at: p) - body.signedDistance(at: p)) <= 0.02, "\(p)")
                near += 1
            }
        }
    }

    @Test func twoChainedTexturesOnTwoFaces() async throws {
        var handle = try await SmallHandle.get()
        let cone = try #require(handle.part.topology.faces.first { $0.kind == .cone && $0.centroid.z > 0 })
        var second = handle.builder.add(TextureNode.self, ["knurl": .integer(0), "size": .number(0.5), "margin": .number(0.1),
                                                           ])
        second.inputValues[NodeSetting.textureFaces] = .facePicks([try #require(handle.part.topology.facePick(for: cone.id))])
        handle.builder.replace(second)
        // Cylinder → chamfer: the second Texture takes the first's output.
        handle.builder.graph.links.removeAll { $0.to.node == handle.mesh }
        handle.builder.wire(try #require(handle.builder.graph.nodes[handle.texture]), "implicit", to: second, "body")
        let report = try await evaluate(handle.builder, second.id, with: SmallHandle.evaluator)
        #expect(error(report, second.id) == nil, "\(String(describing: report.results[second.id]?.state))")
        let solid = try implicit(report, second.id)
        let all = layers(solid)
        #expect(all.count == 2)
        guard case .texture(let first, let own) = solid else {
            Issue.record("not a texture: \(solid.description)")
            return
        }
        // The outer Texture's one layer is the chamfer's: a cone's chart is not the cylinder's, and the body is the first Texture.
        #expect(own.count == 1 && layers(first).count == 1)
        #expect(own[0].chart !== layers(first)[0].chart)
        #expect(own[0].pattern != layers(first)[0].pattern)
    }

    /// The cylinder's side and its chamfer share an edge at z = 4, where their masks overlap and the layers are summed (R8).
    @Test func twoTexturedFacesAtAnEdgeStayBoundedAndEachShowsItsOwn() async throws {
        var handle = try await SmallHandle.get()
        let cone = try #require(handle.part.topology.faces.first { $0.kind == .cone && $0.centroid.z > 0 })
        var second = handle.builder.add(TextureNode.self, ["knurl": .integer(0), "size": .number(0.5), "depth": .number(-0.2),
                                                           "margin": .number(0.1),
                                                           ])
        second.inputValues[NodeSetting.textureFaces] = .facePicks([try #require(handle.part.topology.facePick(for: cone.id))])
        handle.builder.replace(second)
        handle.builder.wire(try #require(handle.builder.graph.nodes[handle.texture]), "implicit", to: second, "body")
        let report = try await evaluate(handle.builder, second.id, with: SmallHandle.evaluator)
        #expect(error(report, second.id) == nil, "\(String(describing: report.results[second.id]?.state))")
        let solid = try implicit(report, second.id)
        guard case .texture(let first, _) = solid, case .texture(let body, _) = first else {
            Issue.record("not two textures: \(solid.description)")
            return
        }
        let slope = solid.lipschitz
        #expect(slope.isFinite && slope > 0)
        // Along lines crossing the edge, the value is finite and moves no faster than the bound says.
        let step = 0.01
        for radius in [4.0, 4.8, 5.0, 5.3] {
            for angle in [0.1, 1.3, 2.9, 4.4] {
                var last: Double?
                for index in 0...160 {
                    let p = point(radius: radius, angle: angle, z: 3.2 + step * Double(index))
                    let value = solid.signedDistance(at: p)
                    #expect(value.isFinite)
                    if let last { #expect(abs(value - last) <= slope * step * (1 + 1e-6) + 1e-9, "r \(radius) at \(p.z)") }
                    last = value
                }
            }
        }
        // The cylinder shows its own cut away from the edge, and the chamfer its own, where the other layer's mask is zero.
        var cylinderCut = 0.0, chamferCut = 0.0
        for index in 0..<720 {
            let angle = Double(index) * 0.0087
            let side = point(radius: 5, angle: angle, z: 2)
            cylinderCut = max(cylinderCut, solid.signedDistance(at: side) - body.signedDistance(at: side))
            // A point on the chamfer's cone, 0.5 mm down its slant from the edge.
            let slant = point(radius: 4.65, angle: angle, z: 4.35)
            chamferCut = max(chamferCut, abs(solid.signedDistance(at: slant) - first.signedDistance(at: slant)))
        }
        #expect(cylinderCut > 0.3, "the cylinder's cut at the middle is \(cylinderCut)")
        #expect(chamferCut > 0.03, "the chamfer's cut is \(chamferCut)")
        // And the cylinder's layer does not reach up the chamfer's far end: past z = 4.9 only the chamfer's is left.
        let apart = point(radius: 4.1, angle: 0.5, z: 4.9)
        #expect(abs(first.signedDistance(at: apart) - body.signedDistance(at: apart)) < 1e-9)
    }

    // MARK: Refusals

    @Test func anUnbakedBodyIsRefused() async throws {
        var handle = try await SmallHandle.get()
        let post = handle.builder.add(ImplicitCylinderNode.self)
        handle.builder.graph.links.removeAll { $0.to.node == handle.texture && $0.to.socket == "body" }
        handle.builder.wire(post, "implicit", to: try #require(handle.builder.graph.nodes[handle.texture]), "body")
        let report = try await evaluate(handle.builder, handle.texture, with: SmallHandle.evaluator)
        #expect(error(report, handle.texture) == TextureWording.notFromToImplicit)
    }

    @Test func aMovedBodyIsRefused() async throws {
        var handle = try await SmallHandle.get()
        let feed = handle.builder.graph.links.first { $0.to.node == handle.texture && $0.to.socket == "body" }
        let implicitNode = try #require(feed?.from.node)
        let place = handle.builder.add(PlaceNode.self)
        let plane = handle.builder.add(PlaneNode.self, ["offset": .number(30)])
        handle.builder.wire(try #require(handle.builder.graph.nodes[implicitNode]), "implicit", to: place, "implicit")
        handle.builder.wire(plane, "plane", to: place, "placements")
        handle.builder.graph.links.removeAll { $0.to.node == handle.texture && $0.to.socket == "body" }
        handle.builder.wire(place, "implicits", to: try #require(handle.builder.graph.nodes[handle.texture]), "body")
        let report = try await evaluate(handle.builder, handle.texture, with: SmallHandle.evaluator)
        #expect(error(report, handle.texture) == TextureWording.moved)
    }

    // MARK: A wall, a NURBS face, a cone, a torus

    @Test func aOneMillimetreWallShowsNothingOnTheOtherSide() async throws {
        let rig = try await rig(TextureSolids.plate, face: { ($0.normal ?? .zero).dot(.unitZ) > 0.999 && $0.centroid.z > 0.5 },
                                ["knurl": .integer(0), "size": .number(1), "depth": .number(-0.4)])
        let report = try await evaluate(rig.builder, rig.texture.id, rig.implicit.id)
        #expect(report.results[rig.texture.id]?.state.isSuccess == true, "\(String(describing: report.results[rig.texture.id]?.state))")
        let solid = try implicit(report, rig.texture.id), body = try implicit(report, rig.implicit.id)
        var dice = Dice()
        for _ in 0..<400 {
            let p = Vector3(18 * dice.next() - 9, 18 * dice.next() - 9, 0.2 * dice.next() - 0.1)
            #expect(abs(solid.signedDistance(at: p) - body.signedDistance(at: p)) < 1e-9, "\(p)")
        }
        // The top is cut: some point at the top moves.
        var cut = 0.0
        for index in 0..<100 {
            let p = Vector3(0.01 * Double(index), 0, 1)
            cut = max(cut, abs(solid.signedDistance(at: p) - body.signedDistance(at: p)))
        }
        #expect(cut > 0.3, "the top's grooves reach \(cut)")
    }

    @Test func aStretchedNURBSFaceWarns() async throws {
        let rig = try await rig(TextureSolids.loftedFace, tolerance: 0.05, face: { $0.kind == .bspline },
                                ["knurl": .integer(0), "size": .number(1)])
        let part = try self.part(try await evaluate(rig.builder, rig.part.id), rig.part.id)
        #expect(part.topology.faces.contains { $0.kind == .bspline })
        let report = try await evaluate(rig.builder, rig.texture.id)
        #expect(report.results[rig.texture.id]?.state.isSuccess == true, "\(String(describing: report.results[rig.texture.id]?.state))")
        let prefix = "The face stretches the texture up to "
        let line = try #require(warnings(report, rig.texture.id).first { $0.hasPrefix(prefix) }, "\(warnings(report, rig.texture.id))")
        let figure = try #require(Double(line.dropFirst(prefix.count).prefix { $0.isNumber || $0 == "." }))
        #expect(figure > 1.25, "\(line)")
    }

    @Test(arguments: [(-0.4, false), (-2.0, true)])
    func aThinRodWarnsOfTheFadeOnlyWhereTheDepthReachesIt(_ depth: Double, _ warns: Bool) async throws {
        let rig = try await rig(TextureSolids.rod, tolerance: 0.02, face: { $0.kind == .cylinder },
                                ["knurl": .integer(0), "size": .number(1), "depth": .number(depth)])
        let report = try await evaluate(rig.builder, rig.texture.id)
        #expect(report.results[rig.texture.id]?.state.isSuccess == true, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(warnings(report, rig.texture.id).contains(TextureWording.singular) == warns, "\(warnings(report, rig.texture.id))")
    }

    @Test func aConesApexFadesTheTextureOut() async throws {
        let rig = try await rig(TextureSolids.cone, tolerance: 0.02, face: { $0.kind == .cone }, ["knurl": .integer(0), "size": .number(1)])
        let report = try await evaluate(rig.builder, rig.texture.id, rig.implicit.id)
        #expect(report.results[rig.texture.id]?.state.isSuccess == true, "\(String(describing: report.results[rig.texture.id]?.state))")
        #expect(warnings(report, rig.texture.id).contains(TextureWording.singular), "\(warnings(report, rig.texture.id))")
        let solid = try implicit(report, rig.texture.id), body = try implicit(report, rig.implicit.id)
        // Points on the face within 0.3 mm of the apex (0, 0, 15): the slant is 18.03 mm, 10 across and 15 up.
        var dice = Dice()
        for _ in 0..<200 {
            let slant = 0.3 * dice.next(), angle = 2 * Double.pi * dice.next()
            let p = point(radius: slant * 10 / 18.0278, angle: angle, z: 15 - slant * 15 / 18.0278)
            #expect(abs(solid.signedDistance(at: p) - body.signedDistance(at: p)) < 1e-9, "\(p)")
        }
        // Further down the cone the pattern is there.
        var cut = 0.0
        for index in 0..<600 {
            let p = point(radius: 5, angle: 0.01 * Double(index), z: 7.5)
            cut = max(cut, abs(solid.signedDistance(at: p) - body.signedDistance(at: p)))
        }
        #expect(cut > 0.3, "the cone is cut by \(cut)")
    }

    @Test func aTorusClosesBothWays() async throws {
        let rig = try await rig(TextureSolids.torus, tolerance: 0.02, face: { $0.kind == .torus },
                                ["knurl": .integer(1), "size": .number(1), "angle": .number(30)])
        let report = try await evaluate(rig.builder, rig.texture.id)
        #expect(report.results[rig.texture.id]?.state.isSuccess == true, "\(String(describing: report.results[rig.texture.id]?.state))")
        let note = try #require(facts(report, rig.texture.id).first?.value)
        #expect(note.hasPrefix("The pattern is scaled ") && note.hasSuffix("so it closes round the face."), "\(note)")
        let solid = try implicit(report, rig.texture.id)
        let slope = solid.lipschitz
        // Round the ring at a few sections, and round a section at a few angles, a step of a tenth of a millimetre never jumps.
        // So no cut is a step, wherever the face's seams are.
        func ring(_ angle: Double, _ phase: Double, _ minor: Double) -> Vector3 {
            let across = 10 + minor * cos(phase)
            return Vector3(across * cos(angle), across * sin(angle), minor * sin(phase))
        }
        for phase in [0.0, 1.1, 2.6, 4.0] {
            var last: Double?
            let steps = 2000
            for index in 0...steps {
                let angle = 2 * Double.pi * Double(index) / Double(steps)
                let value = solid.signedDistance(at: ring(angle, phase, 2.9))
                if let last { #expect(abs(value - last) <= slope * 2 * Double.pi * 13 / Double(steps) * (1 + 1e-6) + 1e-9) }
                last = value
            }
        }
        for angle in [0.0, 0.9, 3.3, 5.5] {
            var last: Double?
            let steps = 1000
            for index in 0...steps {
                let value = solid.signedDistance(at: ring(angle, 2 * Double.pi * Double(index) / Double(steps), 2.9))
                if let last { #expect(abs(value - last) <= slope * 2 * Double.pi * 3 / Double(steps) * (1 + 1e-6) + 1e-9) }
                last = value
            }
        }
        // At each cut, the two sides agree to 1e-6 a tenth of a micron apart.
        let gap = 1e-7 / 13
        for phase in [0.3, 1.9, 3.4, 5.1] {
            let across = abs(solid.signedDistance(at: ring(gap, phase, 2.9)) - solid.signedDistance(at: ring(-gap, phase, 2.9)))
            #expect(across < 1e-6, "round the ring at \(phase): \(across)")
        }
        for angle in [0.4, 2.2, 4.7] {
            let (up, down) = (ring(angle, 1e-7 / 2.9, 2.9), ring(angle, -1e-7 / 2.9, 2.9))
            let across = abs(solid.signedDistance(at: up) - solid.signedDistance(at: down))
            #expect(across < 1e-6, "round the section at \(angle): \(across)")
        }
    }
}
#endif
