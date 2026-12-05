import CreatorGeometry
import CreatorKernel

/// Measures a face for a surface texture (7d-1, T18): asks the kernel where the band of samples round the face stands against it and
/// assembles the chart. The spacing is the bake's, held to `TextureChart.finestSpacing`, and coarsened a step at a time while the band
/// would hold more than `TextureChart.maximumSamples`.
public enum TextureChartBaker {
    /// How many points go to the kernel at once.
    private static let chunk = 8_192
    /// A step of coarsening.
    private static let coarsening = 1.26
    private static let blockSamples = DistanceBlocks.blockSize * DistanceBlocks.blockSize * DistanceBlocks.blockSize

    /// β for a depth of `magnitude` mm (R4): at least 2 mm, and whole millimetres past that, so a depth within ±2 mm never re-bakes.
    public static func bandDepth(forDepth magnitude: Double) -> Double { max(2, magnitude.rounded(.up)) }

    /// The chart of `face` on `blocks.source`'s solid for a band of `bandDepth` (R4), over the bake's box.
    /// - Parameter maximumSamples: the cap on stored samples; only a test passes another.
    /// - Throws: `KernelError.invalidInput` for blocks that were not baked from a solid, `CancellationError`, and anything the kernel
    ///   throws.
    public static func bake(blocks: DistanceBlocks, face: FaceID, bandDepth: Double, kernel: any Kernel,
                            maximumSamples: Int = TextureChart.maximumSamples) async throws -> TextureChart {
        guard let source = blocks.source else { throw KernelError.invalidInput("These distances were not baked from a solid.") }
        let facts = try await kernel.faceParametrization(of: face, in: source.solid)
        let wanted = min(blocks.spacing, TextureChart.finestSpacing)
        let job = Job(blocks: blocks, source: source, face: face, bandDepth: bandDepth, facts: facts, wanted: wanted, cap: maximumSamples)
        return try await bake(job, spacing: wanted, kernel: kernel)
    }

    /// What one bake is for, whatever spacing it is tried at.
    private struct Job {
        var blocks: DistanceBlocks
        var source: BakeSource
        var face: FaceID
        var bandDepth: Double
        var facts: FaceParametrization
        var wanted: Double
        var cap: Int
    }

    /// One try at `spacing`, then, past the cap, another at 1.26 times it. A recursion and not a loop: the Swift 6.4 Windows compiler
    /// crashes in coroutine splitting on an async function that holds a loop's locals across an `await`.
    private static func bake(_ job: Job, spacing: Double, kernel: any Kernel) async throws -> TextureChart {
        try Task.checkCancellation()
        let (blocks, face, solid) = (job.blocks, job.face, job.source.solid)
        let reach = TextureChartLayout.storedReach(bandDepth: job.bandDepth, spacing: spacing)
        let found = TextureChartLayout.candidates(over: blocks.bounds, spacing: spacing, reach: reach, bakeSlack: blocks.spacing,
                                                  solidDistance: blocks.value(at:))
        let centres = found.grid.centres(of: found.blocks)
        let samples = try await project(centres[...], onto: face, of: solid, kernel: kernel, found: [])
        let kept = keptBlocks(found.blocks, samples: samples, limit: reach + TextureChartLayout.halfDiagonal(spacing: spacing))
        if kept.count * blockSamples > job.cap {
            return try await bake(job, spacing: spacing * coarsening, kernel: kernel)
        }
        let layout = found.grid.keeping(kept)
        let stored = try await project(layout.storedPoints[...], onto: face, of: solid, kernel: kernel, found: [])
        return TextureChartAssembler.assemble(layout: layout, facts: job.facts, samples: stored, bandDepth: job.bandDepth,
                                              wantedSpacing: job.wanted, solidDistance: blocks.value(at:))
    }

    /// The candidate blocks whose centre is within `limit` of the face.
    private static func keptBlocks(_ blocks: [Int], samples: [FaceTextureSample], limit: Double) -> [Int] {
        zip(blocks, samples).filter { $0.1.distance <= limit }.map(\.0)
    }

    /// The kernel's answer for `points`, a chunk at a time.
    private static func project(_ points: ArraySlice<Vector3>, onto face: FaceID, of solid: Solid, kernel: any Kernel,
                                found: consuming [FaceTextureSample]) async throws -> [FaceTextureSample] {
        guard !points.isEmpty else { return found }
        try Task.checkCancellation()
        let now = points.prefix(chunk)
        found.append(contentsOf: try await kernel.faceTextureSamples(of: Array(now), on: face, in: solid))
        return try await project(points.dropFirst(now.count), onto: face, of: solid, kernel: kernel, found: found)
    }
}
