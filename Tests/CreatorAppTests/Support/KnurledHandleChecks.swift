// Test fixture file: the checks of the knurled handle's acceptance (surface textures spec §8), shared by the full handle and the small one.
#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorImplicit
import Foundation
import Testing

/// What a knurled handle should look like, and the measurements the acceptance tests take of its exported mesh.
struct KnurledHandleChecks {
    var radius: Double
    var length: Double
    var chamfer: Double
    var pitch: Double
    var angle: Double
    var depth: Double
    /// The export resolution, in millimetres.
    var resolution: Double
    /// The heights of the sections the depth is read from; all are inside the fully knurled region.
    var planes: [Double]
    /// Rays are this far apart along the arc, in millimetres.
    var arcStep = 0.01
    /// A ray is "in a groove" below this many millimetres under the surface.
    var grooveLevel: Double
    /// How far the least and greatest radius may be from `radius - |depth|` and `radius`.
    var depthTolerance: Double
    /// How far an end vertex may be from the untextured body's surface.
    var endTolerance: Double

    var circumference: Double { 2 * Double.pi * radius }

    /// Grooves in one family: the circumference along the groove normals, over the pitch, rounded (the texture closes round the face).
    var familyGrooves: Int { Int((circumference * cos(angle * Double.pi / 180) / pitch).rounded()) }

    /// The adjusted pitch the grooves close at.
    var adjustedPitch: Double { circumference * cos(angle * Double.pi / 180) / Double(familyGrooves) }

    /// The height at which the two families' groove centres alternate along the arc.
    var alternatingHeight: Double { adjustedPitch / (4 * sin(angle * Double.pi / 180)) }

    /// The outer loop of the mesh's section at `z`, as flat points.
    func outline(of mesh: TriangleMesh, at z: Double) -> [Vector2] {
        let positions = mesh.positions.map { Vector3(Double($0.x), Double($0.y), Double($0.z)) }
        let plane = Plane(origin: Vector3(0, 0, z), normal: .unitZ, xAxis: .unitX)
        let section = MeshSlicer.slice(positions: positions, triangles: mesh.triangles, plane: plane)
        let loops = section.regions.flatMap(\.boundary).map { $0.polyline.map { Vector2($0.x, $0.y) } }
        return loops.max { reach($0) < reach($1) } ?? []
    }

    private func reach(_ loop: [Vector2]) -> Double { loop.map { ($0.x * $0.x + $0.y * $0.y).squareRoot() }.max() ?? 0 }

    /// The loop's radius along `count` rays from the axis, every `2π / count` radians from -π (infinity where a ray meets nothing).
    func radii(of loop: [Vector2], rays count: Int) -> [Double] {
        var found = [Double](repeating: .infinity, count: count)
        let step = 2 * Double.pi / Double(count)
        for index in loop.indices {
            let from = loop[index], to = loop[(index + 1) % loop.count]
            let start = atan2(from.y, from.x)
            var sweep = atan2(to.y, to.x) - start
            if sweep > Double.pi { sweep -= 2 * Double.pi }
            if sweep < -Double.pi { sweep += 2 * Double.pi }
            let low = min(start, start + sweep), high = max(start, start + sweep)
            let first = Int(((low + Double.pi) / step).rounded(.up)), last = Int(((high + Double.pi) / step).rounded(.down))
            guard first <= last else { continue }
            for ray in first...last {
                let theta = Double(ray) * step - Double.pi
                let direction = Vector2(cos(theta), sin(theta))
                let edge = Vector2(to.x - from.x, to.y - from.y)
                let across = edge.x * direction.y - edge.y * direction.x
                guard abs(across) > 1e-12 else { continue }
                let along = -(from.x * direction.y - from.y * direction.x) / across
                guard along >= -1e-9, along <= 1 + 1e-9 else { continue }
                let hit = (from.x + along * edge.x) * direction.x + (from.y + along * edge.y) * direction.y
                found[((ray % count) + count) % count] = hit
            }
        }
        return found
    }

    /// The runs of rays under `level`, joined across the seam.
    func runs(_ radii: [Double], under level: Double) -> Int {
        let below = radii.map { $0 < level }
        return below.indices.filter { below[$0] && !below[($0 + below.count - 1) % below.count] }.count
    }

    /// Grooves counted on the section at the height where the families alternate: both families, so twice `familyGrooves`.
    func grooveRuns(of mesh: TriangleMesh) -> Int {
        let rays = Int((circumference / arcStep).rounded())
        return runs(radii(of: outline(of: mesh, at: alternatingHeight), rays: rays), under: radius - depth.magnitude + grooveLevel)
    }

    /// At the alternating height, how far under the surface the shallowest groove floor is and how far under it the lowest ridge peak is:
    /// `grooveLevel` must lie between the two, or a groove is missed or two are joined across a ridge.
    func grooveWindow(of mesh: TriangleMesh) -> (shallowestFloor: Double, lowestPeak: Double) {
        let rays = Int((circumference / arcStep).rounded())
        let found = radii(of: outline(of: mesh, at: alternatingHeight), rays: rays)
        let level = radius - depth.magnitude + grooveLevel
        var floors: [Double] = [], peaks: [Double] = []
        let start = found.indices.first { (found[$0] < level) != (found[($0 + found.count - 1) % found.count] < level) } ?? 0
        var run = [Double]()
        for offset in 0...found.count {
            let value = found[(start + offset) % found.count]
            if let first = run.first, (value < level) != (first < level) || offset == found.count {
                if first < level { floors.append(run.min() ?? 0) } else { peaks.append(run.max() ?? 0) }
                run = []
            }
            if offset < found.count { run.append(value) }
        }
        return (radius - (floors.max() ?? .nan), radius - (peaks.min() ?? .nan))
    }

    /// The least and greatest vertex radius over the sections at `planes`.
    func radiusRange(of mesh: TriangleMesh) -> (least: Double, greatest: Double) {
        var least = Double.infinity, greatest = -Double.infinity
        for z in planes {
            for point in outline(of: mesh, at: z) {
                let r = (point.x * point.x + point.y * point.y).squareRoot()
                least = min(least, r)
                greatest = max(greatest, r)
            }
        }
        return (least, greatest)
    }

    /// The worst distance of an end vertex (past the side's end and its margin) from the untextured body, and how many there were.
    func endError(of mesh: TriangleMesh, body: ImplicitSolid) -> (worst: Double, count: Int) {
        let sideEnd = length / 2 - chamfer
        var worst = 0.0, count = 0
        for position in mesh.positions where abs(Double(position.z)) >= sideEnd {
            worst = max(worst, abs(body.signedDistance(at: Vector3(Double(position.x), Double(position.y), Double(position.z)))))
            count += 1
        }
        return (worst, count)
    }

    /// All the spec's checks, as expectations.
    func verify(_ mesh: TriangleMesh, body: ImplicitSolid) async throws {
        let topology = MeshTopology(mesh)
        #expect(topology.isClosedManifold, "\(topology)")
        let voids = try await TrappedVolumeCheck.runConcurrently(mesh).voidCount
        #expect(voids == 0, "\(voids) trapped voids")
        let grooves = grooveRuns(of: mesh)
        let window = grooveWindow(of: mesh)
        if Bench.isRequested {
            print("BENCH knurled grooves \(grooves) (expected \(2 * familyGrooves)); the shallowest floor is "
                  + "\(window.shallowestFloor) mm and the lowest ridge peak \(window.lowestPeak) mm under the surface, "
                  + "the level \(depth.magnitude - grooveLevel)")
        }
        #expect(grooves == 2 * familyGrooves, "\(grooves) groove runs, \(familyGrooves) per family expected; \(window)")
        let range = radiusRange(of: mesh)
        if Bench.isRequested { print("BENCH knurled radius \(range.least) to \(range.greatest)") }
        #expect(abs(range.least - (radius - depth.magnitude)) <= depthTolerance, "least radius \(range.least)")
        #expect(abs(range.greatest - radius) <= depthTolerance, "greatest radius \(range.greatest)")
        let ends = endError(of: mesh, body: body)
        if Bench.isRequested { print("BENCH knurled ends \(ends.count) vertices, worst \(ends.worst)") }
        #expect(ends.count > 0)
        #expect(ends.worst <= endTolerance, "an end vertex is \(ends.worst) mm from the body")
    }
}
#endif
