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

    /// A strongly curved face that is no elementary surface: the inside of a U channel of radius 1.5, lofted from arcs of radius 1.5 to 1.7 and back. Its medial axis
    /// runs along the channel, and the points come in the chart's block order (8 x 8 x 8 cells at 0.25 mm, x fastest), so a block of 32
    /// crosses the axis and the seeded Newton step could stay on the old side of it. The fast path never returns a longer distance than
    /// the exact one, and agrees with it wherever the exact foot is inside the face.
    @Test func aSeededProjectionNeverStaysOnTheFarSideOfAMedialAxis() async throws {
        func section(_ z: Double, _ radius: Double) -> Profile2D {
            Profile2D(plane: .through(Vector3(0, 0, z)), segments: [
                .arc(center: .zero, radius: radius, start: Angle(radians: .pi), end: Angle(radians: 2 * .pi)),
                .line(Vector2(radius, 0), Vector2(-radius, 0)),
            ])
        }
        let sections = [section(0, 1.5), section(10, 1.7), section(20, 1.5)]
        let channel = try await kernel.loft(sections, ruled: false, part: nil, start: nil, end: nil, tag: newTag())
        let face = try #require(channel.topology.faces.first { $0.kind != .plane })
        #expect(face.kind != .cylinder, "the face is no elementary surface: \(face.kind)")
        let shape = try await kernel.shape(of: channel)
        var points: [Vector3] = []
        let step = 0.25
        for blockZ in 0..<4 {
            for blockY in 0..<4 {
                for blockX in 0..<4 {
                    for cell in 0..<512 {
                        let (i, j, k) = (cell % 8, cell / 8 % 8, cell / 64)
                        points.append(Vector3(-4 + 0.013 + step * Double(blockX * 8 + i), -4 + 0.007 + step * Double(blockY * 8 + j),
                                              2 + 0.011 + step * Double(blockZ * 8 + k)))
                    }
                }
            }
        }
        let index = Int32(face.id.rawValue + 1)
        let (fast, exact) = try OCCTKernel.serialized { () throws -> ([Double], [Double]) in
            (try shape.faceTextureSamples(of: points[...], faceIndex: index),
             try shape.faceTextureSamples(of: points[...], faceIndex: index, reference: true))
        }
        var near = 0, crossed = 0
        for point in 0..<points.count where exact[5 * point + 3] <= 5 {
            near += 1
            #expect(fast[5 * point + 3] <= exact[5 * point + 3] + 1e-9, "point \(points[point]): fast distance is longer")
            if abs(fast[5 * point + 3] - exact[5 * point + 3]) > 1e-9 { crossed += 1 }
            guard exact[5 * point + 4] > 5e-3 else { continue }
            for number in 0..<5 {
                #expect(abs(fast[5 * point + number] - exact[5 * point + number]) < 1e-6,
                        "point \(points[point]) number \(number): fast \(fast[5 * point + number]) exact \(exact[5 * point + number])")
            }
        }
        #expect(near > 5000 && crossed == 0, "\(near) points within 5 mm, \(crossed) with a longer distance")
    }

    /// Microseconds per point of the fast path and the reference on the handle's side. Prints only (no time is asserted): it runs
    /// only when `METALCREATOR_BENCH=1`, like the app's benchmarks.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["METALCREATOR_BENCH"] == "1"))
    func benchTheFastPathOnTheCylinder() async throws {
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
            return (ContinuousClock.now - start) / .seconds(1) * 1e6 / Double(points.count)
        }
        let fast = try time(reference: false), exact = try time(reference: true)
        print("BENCH faceTextureSamples cylinder: fast \(fast) us/point, reference \(exact) us/point (wall, "
              + "\(ProcessInfo.processInfo.activeProcessorCount) cores), \(exact / fast)x")
    }
}
#endif
