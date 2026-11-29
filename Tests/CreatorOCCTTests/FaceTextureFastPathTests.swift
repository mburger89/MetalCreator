#if canImport(CreatorOCCT)
import Foundation
import Testing
@testable import CreatorGeometry
@testable import CreatorKernel
@testable import CreatorOCCT

/// The surface-projection fast path of `occt_face_texture_samples` against its `BRepExtrema_DistShapeShape` reference (R-ruling P1).
struct FaceTextureFastPathTests {
    let kernel = OCCTKernel()

    /// A lattice of points through the solid's bounds, three millimetres beyond them, in scan order with a small fixed jitter
    /// (no point on a cylinder's axis, where the nearest point is not unique).
    func lattice(_ solid: Solid, steps: Int) -> [Vector3] {
        let low = solid.bounds.min - Vector3(3, 3, 3), high = solid.bounds.max + Vector3(3, 3, 3)
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        func jitter() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 11) / Double(1 << 53) * 0.37
        }
        var points: [Vector3] = []
        for i in 0..<steps {
            for j in 0..<steps {
                for k in 0..<steps {
                    let fraction = { (index: Int) in (Double(index) + 0.31 + jitter()) / Double(steps) }
                    points.append(Vector3(low.x + (high.x - low.x) * fraction(i), low.y + (high.y - low.y) * fraction(j),
                                          low.z + (high.z - low.z) * fraction(k)))
                }
            }
        }
        return points
    }

    func compare(_ solid: Solid, _ face: FaceInfo, steps: Int = 7) async throws {
        let shape = try await kernel.shape(of: solid)
        let points = lattice(solid, steps: steps)
        let index = Int32(face.id.rawValue + 1)
        let (fast, exact) = try OCCTKernel.serialized { () throws -> ([Double], [Double]) in
            (try shape.faceTextureSamples(of: points[...], faceIndex: index),
             try shape.faceTextureSamples(of: points[...], faceIndex: index, reference: true))
        }
        #expect(fast.count == exact.count && fast.count == points.count * 5)
        for point in 0..<points.count {
            // Within a millimetre-thousandth of the border BRepExtrema may snap to the edge (its tolerance), where the fast path
            // keeps the true interior point: u, v and the boundary then differ by that much, and only the distances must agree.
            let snapped = exact[5 * point + 4] == 0 && fast[5 * point + 4] < 5e-3
            for number in 0..<5 where !(snapped && [0, 1, 4].contains(number)) {
                let slot = 5 * point + number
                #expect(abs(fast[slot] - exact[slot]) < 1e-6,
                        "point \(points[point]) number \(number): fast \(fast[slot]) exact \(exact[slot])")
            }
        }
    }

    func handle() async throws -> Solid {
        let cylinder = try await kernel.extrude(.circle(radius: 10, center: .zero, plane: .xy), distance: 40, mode: .symmetric,
                                                tag: newTag())
        let rims = cylinder.topology.edges.filter { $0.kind == .circle }.map(\.id)
        return try await kernel.chamfer(cylinder, edges: rims, distance: 1, tag: newTag())
    }

    @Test func theHandlesCylinder() async throws {
        let solid = try await handle()
        try await compare(solid, try #require(solid.topology.faces.first { $0.kind == .cylinder }))
    }

    @Test func theHandlesChamferCone() async throws {
        let solid = try await handle()
        try await compare(solid, try #require(solid.topology.faces.first { $0.kind == .cone }))
    }

    @Test func aPlate() async throws {
        let plate = try await kernel.extrude(.rectangle(width: 20, height: 12, plane: .xy), distance: 3, mode: .oneSided, tag: newTag())
        for face in plate.topology.faces where face.kind == .plane {
            try await compare(plate, face, steps: 5)
        }
    }

    @Test func aTorus() async throws {
        let torus = try await kernel.revolve(.circle(radius: 6, center: Vector2(20, 0), plane: .xz), axis: .z,
                                             angle: Angle(radians: 2 * .pi), tag: newTag())
        try await compare(torus, try #require(torus.topology.faces.first))
    }

    @Test func aConeWithItsApex() async throws {
        let cone = try await kernel.revolve(Profile2D(plane: .xz, segments: [
            .line(Vector2(0, 0), Vector2(10, 0)), .line(Vector2(10, 0), Vector2(0, 15)), .line(Vector2(0, 15), Vector2(0, 0)),
        ]), axis: .z, angle: Angle(radians: 2 * .pi), tag: newTag())
        try await compare(cone, try #require(cone.topology.faces.first { $0.kind == .cone }))
    }

    @Test func aLoftedBSplineFace() async throws {
        let square = Profile2D.rectangle(width: 10, height: 10, plane: .xy)
        let turned = Profile2D.regularPolygon(sides: 4, radius: 21.21, plane: .through(Vector3(0, 0, 20)))
        let loft = try await kernel.loft([square, turned], ruled: false, part: nil, start: nil, end: nil, tag: newTag())
        let side = try #require(loft.topology.faces.first { $0.kind != .plane })
        try await compare(loft, side)
    }

    /// The fast path beats the reference by at least five times on the handle's side (it prints the microseconds per point of each).
    @Test func theFastPathIsFasterOnTheCylinder() async throws {
        let solid = try await handle()
        let face = try #require(solid.topology.faces.first { $0.kind == .cylinder })
        let shape = try await kernel.shape(of: solid)
        var points: [Vector3] = []
        for turn in 0..<200 {
            for step in 0..<100 {
                let angle = Double(turn) * 0.031, z = -18 + Double(step) * 0.36
                points.append(Vector3(10.1 * cos(angle), 10.1 * sin(angle), z))
            }
        }
        let index = Int32(face.id.rawValue + 1)
        func time(reference: Bool) throws -> Double {
            let start = ContinuousClock.now
            _ = try OCCTKernel.serialized { try shape.faceTextureSamples(of: points[...], faceIndex: index, reference: reference) }
            let seconds = (ContinuousClock.now - start) / .seconds(1)
            return seconds * 1e6 / Double(points.count)
        }
        let fast = try time(reference: false), exact = try time(reference: true)
        print("BENCH faceTextureSamples cylinder: fast \(fast) us/point, reference \(exact) us/point (wall, 12 threads), \(exact / fast)x")
        #expect(exact / fast >= 5)
    }
}
#endif
