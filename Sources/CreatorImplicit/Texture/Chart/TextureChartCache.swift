import CreatorGeometry
import CreatorKernel
import Foundation

/// Texture charts kept so editing a number downstream of a Texture node measures nothing again (7d-1, T14, R4). Keyed by the solid
/// object, the face, the tolerance, the bake's box and the wanted spacing; a lookup takes a chart of that key whose band is at least
/// the one asked for. The least recently used go first once the charts hold more than `capacity` bytes. An entry holds its solid, so
/// its identity can't be reused while the entry exists.
public actor TextureChartCache {
    public static let shared = TextureChartCache()

    private struct Key: Hashable {
        var solid: ObjectIdentifier
        var face: Int
        var tolerance: Double
        var bounds: BoundingBox
        var spacing: Double
    }

    /// A key and the band a chart was (or is being) made for.
    private struct Slot: Hashable {
        var key: Key
        var band: Double
    }

    private struct Count: Hashable {
        var solid: ObjectIdentifier
        var face: Int
    }

    private struct Entry {
        var solid: Solid
        var chart: TextureChart
        var used: Int
    }

    /// A measurement under way, and how many callers wait for it (`leaving` of them have been cancelled).
    private struct Flight {
        var id: UUID
        var task: Task<TextureChart, any Error>
        var waiters: Int
        var leaving = 0
    }

    /// The cache the Texture node uses (a test gives a run its own, with a smaller `maximumSamples`).
    @TaskLocal public static var current = TextureChartCache.shared

    public let capacity: Int
    /// The cap on the samples a chart stores, passed to every bake this cache makes.
    public let maximumSamples: Int
    private var inFlight: [Slot: Flight] = [:]
    private var entries: [Slot: Entry] = [:]
    private var perFace: [Count: Int] = [:]
    private var clock = 0
    /// How many charts have been measured (a hit doesn't count). For a private cache in its own test only.
    public private(set) var bakeCount = 0

    public init(capacity: Int = 256 * 1024 * 1024, maximumSamples: Int = TextureChart.maximumSamples) {
        self.capacity = capacity
        self.maximumSamples = maximumSamples
    }

    public var entryCount: Int { entries.count }
    public var totalBytes: Int { entries.values.reduce(0) { $0 + $1.chart.estimatedBytes } }

    /// How many charts of `face` on `solid` have been measured, evictions included: safe to read on the shared cache.
    public func bakes(of solid: Solid, face: FaceID) -> Int { perFace[Count(solid: ObjectIdentifier(solid), face: face.rawValue)] ?? 0 }

    /// The chart of `face` on the solid `blocks` were baked from, for a band of at least `bandDepth`, from the cache or made now. A chart
    /// of a wider band than asked for is returned as it is.
    /// - Throws: `KernelError.invalidInput` for blocks that were not baked from a solid, and anything the kernel throws.
    public func chart(for blocks: DistanceBlocks, face: FaceID, bandDepth: Double, kernel: any Kernel) async throws -> TextureChart {
        guard let source = blocks.source else { throw KernelError.invalidInput("These distances were not baked from a solid.") }
        let key = Key(solid: ObjectIdentifier(source.solid), face: face.rawValue, tolerance: source.tolerance, bounds: blocks.bounds,
                      spacing: min(blocks.spacing, TextureChart.finestSpacing))
        try Task.checkCancellation()
        clock += 1
        if let slot = entries.keys.filter({ $0.key == key && $0.band >= bandDepth }).min(by: { $0.band < $1.band }),
           var hit = entries[slot] {
            hit.used = clock
            entries[slot] = hit
            return hit.chart
        }
        // Callers asking for a key being measured for a band that serves them share the measurement. It runs in a task of its own, so
        // one caller's cancellation doesn't end it for the others; only when every caller has left is it cancelled and forgotten.
        let slot: Slot
        let id: UUID
        if let running = inFlight.keys.filter({ $0.key == key && $0.band >= bandDepth }).min(by: { $0.band < $1.band }),
           let flight = inFlight[running] {
            slot = running
            id = flight.id
            inFlight[slot]?.waiters += 1
        } else {
            slot = Slot(key: key, band: bandDepth)
            id = UUID()
            let cap = maximumSamples
            let task = Task { [self] in
                do {
                    let chart = try await TextureChartBaker.bake(blocks: blocks, face: face, bandDepth: bandDepth, kernel: kernel,
                                                              maximumSamples: cap)
                    store(chart, slot, id, solid: source.solid)
                    return chart
                } catch {
                    finish(slot, id)
                    throw error
                }
            }
            inFlight[slot] = Flight(id: id, task: task, waiters: 1)
        }
        guard let task = inFlight[slot]?.task else { throw CancellationError() }
        let chart = try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            Task { await self.leave(slot, id) }
        }
        try Task.checkCancellation()
        return chart
    }

    /// A cancelled caller leaves its flight; the last to leave cancels the measurement.
    private func leave(_ slot: Slot, _ id: UUID) {
        guard var flight = inFlight[slot], flight.id == id else { return }
        flight.leaving += 1
        inFlight[slot] = flight
        if flight.leaving >= flight.waiters {
            flight.task.cancel()
            inFlight[slot] = nil
        }
    }

    private func finish(_ slot: Slot, _ id: UUID) {
        if inFlight[slot]?.id == id { inFlight[slot] = nil }
    }

    private func store(_ chart: TextureChart, _ slot: Slot, _ id: UUID, solid: Solid) {
        bakeCount += 1
        perFace[Count(solid: slot.key.solid, face: slot.key.face), default: 0] += 1
        clock += 1
        entries[slot] = Entry(solid: solid, chart: chart, used: clock)
        finish(slot, id)
        evict()
    }

    /// Drops the least recently used entries until the rest fit, keeping the newest.
    private func evict() {
        var bytes = totalBytes
        for (slot, entry) in entries.sorted(by: { $0.value.used < $1.value.used }) where bytes > capacity && entries.count > 1 {
            entries[slot] = nil
            bytes -= entry.chart.estimatedBytes
        }
    }
}
