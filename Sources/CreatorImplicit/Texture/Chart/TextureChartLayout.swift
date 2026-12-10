import CreatorGeometry

/// Where a texture chart's samples are (7d-1, ruling R4): a grid of blocks of 8 × 8 × 8 samples over a box, of which only the blocks
/// near the face are stored. The grid is the stored blocks' box with one ring of unstored blocks round it, so a point outside the
/// grid reads what an unstored block reads, 0. Blocks are numbered x fastest, then y, then z, as `DistanceBlocks` numbers them.
public struct TextureChartLayout: Hashable, Sendable {
    /// World position of sample (0, 0, 0).
    public let origin: Vector3
    public let spacing: Double
    /// Blocks along x, y and z.
    public let blockCounts: [Int]
    /// The stored blocks' numbers, ascending. The outermost ring of the grid is never stored.
    public let stored: [Int]

    public init(origin: Vector3, spacing: Double, blockCounts: [Int], stored: [Int]) {
        self.origin = origin
        self.spacing = spacing
        self.blockCounts = blockCounts
        self.stored = stored
    }

    private static let size = DistanceBlocks.blockSize
    private static let blockSamples = size * size * size

    // MARK: Reach

    /// How far from the face a block still has a sample stored: β + 0.5 (where the mask reaches 0) plus a cell's longest diagonal, so
    /// every cell with a corner where the mask is above 0 has all eight corners stored.
    public static func storedReach(bandDepth: Double, spacing: Double) -> Double { bandDepth + 0.5 + 3.0.squareRoot() * spacing }

    /// From a block's centre to its farthest sample.
    public static func halfDiagonal(spacing: Double) -> Double { 3.0.squareRoot() * 3.5 * spacing }

    // MARK: Making a layout

    /// The blocks of a grid over `box` whose centre the solid may be within `reach + halfDiagonal + bakeSlack` of (`|solidDistance(c)|`),
    /// so the baker need only sample those. The grid has no stored blocks yet and no ring: `keeping` makes the layout of the blocks
    /// the baker finds it needs.
    public static func candidates(over box: BoundingBox, spacing: Double, reach: Double, bakeSlack: Double,
                                  solidDistance: (Vector3) -> Double) -> (grid: TextureChartLayout, blocks: [Int]) {
        let counts = [box.size.x, box.size.y, box.size.z].map { max(1, Int((($0 / spacing + 1) / Double(size)).rounded(.up))) }
        let grid = TextureChartLayout(origin: box.min, spacing: spacing, blockCounts: counts, stored: [])
        let limit = reach + halfDiagonal(spacing: spacing) + bakeSlack
        var blocks: [Int] = []
        for block in 0..<counts.reduce(1, *) where abs(solidDistance(grid.centre(of: block))) <= limit { blocks.append(block) }
        return (grid, blocks)
    }

    private func coordinates(of block: Int) -> (x: Int, y: Int, z: Int) {
        (block % blockCounts[0], block / blockCounts[0] % blockCounts[1], block / (blockCounts[0] * blockCounts[1]))
    }

    private func centre(of block: Int) -> Vector3 {
        let (x, y, z) = coordinates(of: block)
        let side = Double(Self.size)
        return origin + Vector3(Double(x) * side + 3.5, Double(y) * side + 3.5, Double(z) * side + 3.5) * spacing
    }

    /// The centre of each block (the middle of its 8 × 8 × 8 samples).
    public func centres(of blocks: [Int]) -> [Vector3] { blocks.map(centre(of:)) }

    /// The layout keeping `blocks` (numbers in this layout), trimmed to their box plus one unstored ring, renumbered.
    public func keeping(_ blocks: [Int]) -> TextureChartLayout {
        let kept = Set(blocks).sorted()
        guard !kept.isEmpty else { return TextureChartLayout(origin: origin, spacing: spacing, blockCounts: [1, 1, 1], stored: []) }
        let all = kept.map(coordinates(of:))
        let low = (x: all.map(\.x).min() ?? 0, y: all.map(\.y).min() ?? 0, z: all.map(\.z).min() ?? 0)
        let high = (x: all.map(\.x).max() ?? 0, y: all.map(\.y).max() ?? 0, z: all.map(\.z).max() ?? 0)
        let counts = [high.x - low.x + 3, high.y - low.y + 3, high.z - low.z + 3]
        let shift = Double(Self.size) * spacing
        let renumbered = all.map { ($0.z - low.z + 1) * counts[1] * counts[0] + ($0.y - low.y + 1) * counts[0] + $0.x - low.x + 1 }
        return TextureChartLayout(origin: origin + Vector3(Double(low.x - 1), Double(low.y - 1), Double(low.z - 1)) * shift,
                                  spacing: spacing, blockCounts: counts, stored: renumbered.sorted())
    }

    // MARK: Samples

    /// Stored samples: 512 to a block.
    public var sampleCount: Int { stored.count * Self.blockSamples }

    /// Samples along each axis, stored or not.
    var counts: [Int] { blockCounts.map { $0 * Self.size } }

    /// The position of every stored sample: block by block in `stored` order, x fastest within a block.
    public var storedPoints: [Vector3] {
        var points: [Vector3] = []
        points.reserveCapacity(sampleCount)
        for block in stored {
            let (bx, by, bz) = coordinates(of: block)
            let first = (bx * Self.size, by * Self.size, bz * Self.size)
            for z in 0..<Self.size {
                for y in 0..<Self.size {
                    for x in 0..<Self.size {
                        points.append(origin + Vector3(Double(first.0 + x), Double(first.1 + y), Double(first.2 + z)) * spacing)
                    }
                }
            }
        }
        return points
    }

    /// For each block, its place among the stored ones or -1: the `table` of the `DistanceBlocks` made over this layout.
    var table: [Int32] {
        var table = [Int32](repeating: -1, count: blockCounts.reduce(1, *))
        for (slot, block) in stored.enumerated() { table[block] = Int32(slot) }
        return table
    }

    /// Reads the places of samples among the stored ones.
    struct Lookup {
        let counts: [Int]
        let blockCounts: [Int]
        let table: [Int32]

        /// The place of sample (i, j, k) among the stored ones (in `storedPoints` order), or -1 when its block is not stored or it is
        /// off the grid.
        func index(_ i: Int, _ j: Int, _ k: Int) -> Int {
            guard i >= 0, j >= 0, k >= 0, i < counts[0], j < counts[1], k < counts[2] else { return -1 }
            let slot = Int(table[((k >> 3) * blockCounts[1] + (j >> 3)) * blockCounts[0] + (i >> 3)])
            guard slot >= 0 else { return -1 }
            let local = ((k & 7) * TextureChartLayout.size + (j & 7)) * TextureChartLayout.size + (i & 7)
            return slot * TextureChartLayout.blockSamples + local
        }

        /// The places of a cell's eight corners by its lowest corner (bit 0 of a corner is x, bit 1 y, bit 2 z).
        func corners(_ i: Int, _ j: Int, _ k: Int) -> SIMD8<Int32> {
            var corners = SIMD8<Int32>()
            for corner in 0..<8 { corners[corner] = Int32(index(i + (corner & 1), j + ((corner >> 1) & 1), k + (corner >> 2))) }
            return corners
        }
    }

    var lookup: Lookup { Lookup(counts: counts, blockCounts: blockCounts, table: table) }

    /// Calls `body` for every cell whose lowest corner is stored, with its eight corners' places among the stored samples (-1 for an
    /// unstored one).
    func forEachCell(_ lookup: Lookup, _ body: (SIMD8<Int32>) -> Void) {
        for block in stored {
            let (bx, by, bz) = coordinates(of: block)
            for z in 0..<Self.size {
                for y in 0..<Self.size {
                    for x in 0..<Self.size {
                        body(lookup.corners(bx * Self.size + x, by * Self.size + y, bz * Self.size + z))
                    }
                }
            }
        }
    }
}
