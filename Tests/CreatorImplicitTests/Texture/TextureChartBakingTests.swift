import CreatorGeometry
import CreatorKernel
import Foundation
import Testing
@testable import CreatorImplicit

/// Measuring a face for a texture with a kernel and keeping the chart (7d-1, T14, T18, R4), on the Fake's planar faces. Every test
/// makes its own cache: suites run in parallel, so no test reads the shared cache's global counts.
struct TextureChartBakingTests {
    let kernel = FakeKernel()

    /// A `width` x `depth` x `height` box on the Fake, its top face, and distances baked from it at `spacing` with a ring of `margin`.
    struct Part {
        var solid: Solid
        var top: FaceID
        var blocks: DistanceBlocks
    }

    func part(width: Double, depth: Double, height: Double, spacing: Double, margin: Double) async throws -> Part {
        let solid = try await kernel.extrude(.rectangle(width: width, height: depth, plane: .xy), distance: height, mode: .oneSided,
                                             tag: NodeTag(node: NodeID(), item: 0))
        let top = try #require(solid.topology.faces.first { $0.normal?.z ?? 0 > 0.5 })
        let low = solid.bounds.min - Vector3(margin, margin, margin)
        let high = solid.bounds.max + Vector3(margin, margin, margin)
        let size = DistanceBlocks.blockSize
        let counts = [high.x - low.x, high.y - low.y, high.z - low.z].map { Int(($0 / spacing / Double(size)).rounded(.up)) + 1 }
        let centre = (solid.bounds.min + solid.bounds.max) * 0.5
        let half = (solid.bounds.max - solid.bounds.min) * 0.5
        func distance(_ p: Vector3) -> Double {
            let q = Vector3(abs(p.x - centre.x) - half.x, abs(p.y - centre.y) - half.y, abs(p.z - centre.z) - half.z)
            let outside = Vector3(max(q.x, 0), max(q.y, 0), max(q.z, 0)).length
            return outside + min(max(q.x, max(q.y, q.z)), 0)
        }
        var pool: [Float] = []
        pool.reserveCapacity(counts.reduce(1, *) * size * size * size)
        for bz in 0..<counts[2] {
            for by in 0..<counts[1] {
                for bx in 0..<counts[0] {
                    for z in 0..<size {
                        for y in 0..<size {
                            for x in 0..<size {
                                let index = Vector3(Double(bx * size + x), Double(by * size + y), Double(bz * size + z))
                                pool.append(Float(distance(low + index * spacing)))
                            }
                        }
                    }
                }
            }
        }
        let blockCount = counts.reduce(1, *)
        let blocks = DistanceBlocks(origin: low, spacing: spacing, blockCounts: counts, table: (0..<blockCount).map(Int32.init),
                                    pool: pool, coarse: [Float](repeating: 0, count: blockCount), band: 1000)
            .timed(0.1, source: BakeSource(solid: solid, tolerance: 0.1))
        return Part(solid: solid, top: top.id, blocks: blocks)
    }

    @Test func aBoxTopIsChartedThroughTheKernel() async throws {
        let box = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let chart = try await TextureChartBaker.bake(blocks: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        #expect(chart.spacing == 0.25 && chart.wantedSpacing == 0.25 && !chart.isCoarsened && chart.bandDepth == 2)
        let middle = Vector3(0, 0, box.solid.bounds.max.z - 0.1)
        #expect(abs(chart.mask.channelValue(at: middle) - 1) < 1e-3, "\(chart.mask.channelValue(at: middle))")
        #expect(chart.mask.channelValue(at: Vector3(0, 0, box.solid.bounds.max.z - 4)) == 0, "a point outside the band has no texture")
        let c = chart.coordinates(at: middle)
        #expect(abs(c.u) < 0.3 && abs(c.v) < 0.3)
    }

    @Test func theChartIsBakedOncePerFaceAndBand() async throws {
        let cache = TextureChartCache()
        let box = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let first = try await cache.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        let second = try await cache.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        #expect(first === second)
        let (bakes, perFace, entries) = (await cache.bakeCount, await cache.bakes(of: box.solid, face: box.top), await cache.entryCount)
        #expect(bakes == 1 && perFace == 1 && entries == 1)

        let fresh = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let kernel = kernel
        let charts = try await withThrowingTaskGroup(of: TextureChart.self) { group in
            for _ in 0..<4 { group.addTask { try await cache.chart(for: fresh.blocks, face: fresh.top, bandDepth: 2, kernel: kernel) } }
            var found: [TextureChart] = []
            for try await chart in group { found.append(chart) }
            return found
        }
        #expect(charts.count == 4 && charts.allSatisfy { $0 === charts[0] })
        let (shared, total) = (await cache.bakes(of: fresh.solid, face: fresh.top), await cache.bakeCount)
        #expect(shared == 1 && total == 2, "callers asking together share a flight")
    }

    @Test func aWiderBandServesANarrowerOne() async throws {
        let box = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let wide = TextureChartCache()
        let three = try await wide.chart(for: box.blocks, face: box.top, bandDepth: 3, kernel: kernel)
        let two = try await wide.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        let wideBakes = await wide.bakeCount
        #expect(wideBakes == 1 && two === three)

        let narrow = TextureChartCache()
        let first = try await narrow.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        let second = try await narrow.chart(for: box.blocks, face: box.top, bandDepth: 3, kernel: kernel)
        let narrowBakes = await narrow.bakeCount
        #expect(narrowBakes == 2 && first !== second && second.bandDepth == 3)
    }

    @Test func depthsWithinTwoMillimetresShareOneBand() {
        for depth in [0, 0.3, 0.4, 1.9, 2] { #expect(TextureChartBaker.bandDepth(forDepth: depth) == 2, "\(depth)") }
        #expect(TextureChartBaker.bandDepth(forDepth: 2.1) == 3)
    }

    @Test func aBigFaceCoarsensTheChart() async throws {
        let box = try await part(width: 150, depth: 100, height: 10, spacing: 0.5, margin: 4)
        let chart = try await TextureChartBaker.bake(blocks: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        let count = chart.mask.storedBlockCount * 512
        #expect(count <= TextureChart.maximumSamples && chart.isCoarsened && chart.wantedSpacing == 0.25, "\(count)")
        let steps = (log(chart.spacing / 0.25) / log(1.26)).rounded()
        #expect(steps >= 1 && abs(chart.spacing - 0.25 * pow(1.26, steps)) < 1e-9, "spacing \(chart.spacing)")
        #expect(count > TextureChart.maximumSamples / 4, "the coarsest that fits, not a coarser one: \(count)")
    }

    @Test func aCancelledBakeStopsAndDoesNotPoisonTheCache() async throws {
        let cache = TextureChartCache()
        let box = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let kernel = kernel
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await cache.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        }
        await #expect(throws: CancellationError.self) { _ = try await task.value }
        let kept = await cache.entryCount
        #expect(kept == 0)
        let later = try await cache.chart(for: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        let bakes = await cache.bakeCount
        #expect(later.bandDepth == 2 && bakes == 1)
    }

    @Test func blocksWithoutASourceAreRefused() async throws {
        let plain = BlocksFixture.make(origin: .zero, spacing: 1, blocks: 1) { $0.x }
        await #expect(throws: KernelError.invalidInput("These distances were not baked from a solid.")) {
            _ = try await TextureChartCache().chart(for: plain, face: FaceID(0), bandDepth: 2, kernel: kernel)
        }
        await #expect(throws: KernelError.invalidInput("These distances were not baked from a solid.")) {
            _ = try await TextureChartBaker.bake(blocks: plain, face: FaceID(0), bandDepth: 2, kernel: kernel)
        }
    }

    @Test func theBakerCallsTheKernelInChunks() async throws {
        let box = try await part(width: 20, depth: 10, height: 4, spacing: 0.4, margin: 3)
        let chart = try await TextureChartBaker.bake(blocks: box.blocks, face: box.top, bandDepth: 2, kernel: kernel)
        #expect(chart.mask.storedBlockCount * 512 > 8_192)
        let calls = await kernel.operationLog.filter { $0 == "faceTextureSamples" }.count
        #expect(calls >= 2, "\(calls)")
    }
}
