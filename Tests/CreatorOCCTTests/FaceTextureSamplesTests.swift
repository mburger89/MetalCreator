#if canImport(CreatorOCCT)
import Foundation
import Testing
@testable import CreatorGeometry
@testable import CreatorKernel
@testable import CreatorOCCT

/// `Kernel.faceTextureSamples` and `FaceParametrization.largestStretch` on OpenCascade (surface textures, R2 and R5).
struct FaceTextureSamplesTests {
    /// The handle: a cylinder 20 mm across and 40 tall (z from -20 to 20), its two circular edges chamfered by 1 mm.
    func handle(_ kernel: OCCTKernel) async throws -> Solid {
        let cylinder = try await kernel.extrude(.circle(radius: 10, center: .zero, plane: .xy), distance: 40, mode: .symmetric,
                                                tag: newTag())
        let rims = cylinder.topology.edges.filter { $0.kind == .circle }.map(\.id)
        #expect(rims.count == 2)
        return try await kernel.chamfer(cylinder, edges: rims, distance: 1, tag: newTag())
    }

    func side(_ solid: Solid) throws -> FaceInfo {
        try #require(solid.topology.faces.first { $0.kind == .cylinder })
    }

    func revolved(_ kernel: OCCTKernel, _ profile: Profile2D) async throws -> Solid {
        try await kernel.revolve(profile, axis: .z, angle: Angle(radians: 2 * .pi), tag: newTag())
    }

    @Test func theCylinderSideMeasuresItsBoundaryAndNotItsSeam() async throws {
        let kernel = OCCTKernel()
        let solid = try await handle(kernel)
        let face = try side(solid).id
        let found = try await kernel.faceTextureSamples(of: [Vector3(10.5, 0, 0)], on: face, in: solid)
        let sample = try #require(found.first)
        #expect(abs(sample.distance - 0.5) < 1e-6 && abs(sample.depth - 0.5) < 1e-6)
        #expect(abs(try #require(sample.boundary) - 19) < 1e-3, "the side runs from z = -19 to 19")
        let around = try await kernel.faceTextureSamples(of: (0..<12).map { index in
            let angle = Double(index) * .pi / 6
            return Vector3(10 * cos(angle), 10 * sin(angle), 3)
        }, on: face, in: solid)
        for sample in around {
            #expect(abs(try #require(sample.boundary) - 16) < 1e-6, "the seam is no border, wherever the angle falls")
        }
    }

    @Test func pastTheChamferTheBoundaryIsZero() async throws {
        let kernel = OCCTKernel()
        let solid = try await handle(kernel)
        let found = try await kernel.faceTextureSamples(of: [Vector3(10, 0, 19.8)], on: try side(solid).id, in: solid)
        #expect(found.first?.boundary == 0)
    }

    @Test func aWholeTorusHasNoBoundary() async throws {
        let kernel = OCCTKernel()
        let solid = try await revolved(kernel, .circle(radius: 6, center: Vector2(20, 0), plane: .xz))
        let face = try #require(solid.topology.faces.first).id
        let found = try await kernel.faceTextureSamples(of: [Vector3(26.5, 0, 0), Vector3(0, 21, 5), Vector3(-14, 0, 1)], on: face,
                                                        in: solid)
        #expect(found.count == 3 && found.allSatisfy { $0.boundary == nil })
    }

    @Test func aConeIsStretchedAndAPlaneIsNot() async throws {
        let kernel = OCCTKernel()
        let frustum = try await revolved(kernel, Profile2D(plane: .xz, segments: [
            .line(Vector2(0, 0), Vector2(15, 0)), .line(Vector2(15, 0), Vector2(5, 20)),
            .line(Vector2(5, 20), Vector2(0, 20)), .line(Vector2(0, 20), Vector2(0, 0)),
        ]))
        let cone = try #require(frustum.topology.faces.first { $0.kind == .cone })
        let stretch = try await kernel.faceParametrization(of: cone.id, in: frustum).largestStretch
        #expect((1.8...2.1).contains(stretch), "stretch \(stretch)")
        let box = try await kernel.extrude(.rectangle(width: 20, height: 10, plane: .xy), distance: 4, mode: .oneSided, tag: newTag())
        let face = try #require(box.topology.faces.first { $0.kind == .plane })
        let flat = try await kernel.faceParametrization(of: face.id, in: box).largestStretch
        #expect(abs(flat - 1) < 1e-9)
    }

    @Test func theSamplesAgreeWithFaceCoordinates() async throws {
        let kernel = OCCTKernel()
        let solid = try await handle(kernel)
        let face = try side(solid).id
        let points = (0..<50).map { index -> Vector3 in
            let angle = Double(index) * 0.7, radius = 8 + Double(index % 7), z = -22 + Double(index) * 0.9
            return Vector3(radius * cos(angle), radius * sin(angle), z)
        }
        let samples = try await kernel.faceTextureSamples(of: points, on: face, in: solid)
        let coordinates = try await kernel.faceCoordinates(of: points, on: face, in: solid)
        for (sample, coordinate) in zip(samples, coordinates) {
            #expect(abs(sample.u - coordinate.u) < 1e-9 && abs(sample.v - coordinate.v) < 1e-9)
            #expect(abs(sample.depth - coordinate.depth) < 1e-9)
        }
    }
}
#endif
