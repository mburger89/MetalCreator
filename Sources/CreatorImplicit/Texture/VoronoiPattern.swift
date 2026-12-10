import CreatorGeometry
import Foundation

/// Voronoi (7d-2, V6): the cells of a jittered grid of pitch `size`, seeded by `seed`. The seeds are computed, never stored: each is
/// one SplitMix64 draw (`SeededRandom` with the `.textureVoronoi` purpose) at the cell's packed index, so the CPU and both shaders
/// agree. On a periodic coordinate a whole number of cells (`cellsU`, `cellsV`) goes round and the index is hashed modulo it, so the
/// seeds repeat exactly across the cut. `wallDistance` is the distance to the nearest cell border, capped at `wallCap · size`.
public struct VoronoiPattern: Hashable, Sendable {
    /// How far a seed may stray from its cell's centre, as a fraction of `size`.
    public static let jitter = 0.8
    /// The cap on the wall distance, times `size`: with it the 5 × 5 search is exact (V6).
    public static let wallCap = 0.4
    /// The node refuses a wall of this much times `size` or more, which would cover the face (F6).
    public static let wallLimit = 0.8

    /// Millimetres, already closed round a periodic face (`TextureClosure.voronoi`).
    public let size: Double
    public let seed: Int
    public let wall: Double
    /// The side wall's angle from the surface, in radians.
    public let flank: Double
    public let cells: Bool
    public let scaleU: Double
    public let scaleV: Double
    /// Whole cells round a periodic coordinate; nil when it is open.
    public let cellsU: Int?
    public let cellsV: Int?

    public init(size: Double, seed: Int, wall: Double, flank: Double, cells: Bool, scaleU: Double = 1, scaleV: Double = 1,
                cellsU: Int? = nil, cellsV: Int? = nil) {
        self.size = size
        self.seed = seed
        self.wall = wall
        self.flank = flank
        self.cells = cells
        self.scaleU = scaleU
        self.scaleV = scaleV
        self.cellsU = cellsU
        self.cellsV = cellsV
    }

    /// Where the seed stream starts (what a shader is given).
    public var streamStart: UInt64 { SeededRandom(seed: seed, purpose: .textureVoronoi).streamStart }

    private static func wrap(_ index: Int, _ count: Int?) -> Int {
        guard let count, count > 0 else { return index }
        return ((index % count) + count) % count
    }

    /// The seed of cell (`i`, `j`), unwrapped, in the pattern's (u′, v′) millimetres.
    public func seedPoint(column i: Int, row j: Int) -> (u: Double, v: Double) {
        let (wi, wj) = (Self.wrap(i, cellsU), Self.wrap(j, cellsV))
        let packed = (UInt64(truncatingIfNeeded: wi) & 0x1FFFFF) << 21 | (UInt64(truncatingIfNeeded: wj) & 0x1FFFFF)
        let draw = SeededRandom.mix(streamStart &+ (packed &+ 1) &* SeededRandom.step)
        let jx = Double((draw >> 40) & 0xFFFFFF) / 16_777_216
        let jy = Double((draw >> 16) & 0xFFFFFF) / 16_777_216
        return ((Double(i) + 0.5 + Self.jitter * (jx - 0.5)) * size, (Double(j) + 0.5 + Self.jitter * (jy - 0.5)) * size)
    }

    /// The distance to the nearest cell border at `(scaleU·u, scaleV·v)`, over the 5 × 5 cells round the point's cell, capped at
    /// `wallCap · size`. Below the cap it is the true distance to the Voronoi diagram's edges, so it is 1-Lipschitz.
    public func wallDistance(u: Double, v: Double) -> Double {
        let (x, y) = (scaleU * u, scaleV * v)
        let (ci, cj) = (Int((x / size).rounded(.down)), Int((y / size).rounded(.down)))
        var seeds: [(u: Double, v: Double)] = []
        seeds.reserveCapacity(25)
        for di in -2...2 {
            for dj in -2...2 { seeds.append(seedPoint(column: ci + di, row: cj + dj)) }
        }
        var nearest = 0
        var least = Double.infinity
        for (index, seed) in seeds.enumerated() {
            let d = (seed.u - x) * (seed.u - x) + (seed.v - y) * (seed.v - y)
            if d < least {
                least = d
                nearest = index
            }
        }
        let n = seeds[nearest]
        var w = Self.wallCap * size
        for (index, k) in seeds.enumerated() where index != nearest {
            let (dx, dy) = (k.u - n.u, k.v - n.v)
            let length = (dx * dx + dy * dy).squareRoot()
            w = min(w, (((n.u + k.u) / 2 - x) * dx + ((n.v + k.v) / 2 - y) * dy) / length)
        }
        return w
    }

    /// V3's wall relief at the point.
    public func relief(u: Double, v: Double, depth: Double) -> Double {
        WallRelief.relief(distance: wallDistance(u: u, v: v), depth: depth, wall: wall, tanFlank: tan(flank), cells: cells)
    }
}
