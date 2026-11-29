import CreatorGeometry

/// What a texture chart's samples say about the map they interpolate (7d-1, rulings R8 and R12): which cells are singular, how far
/// each sample is from one, the border shrink κ (R2) and the slopes of the channels. Everything is read through the layout's table,
/// so a cell with an unstored corner is never measured, which is right because the mask is 0 throughout it (R4).
enum TextureChartAnalysis {
    /// The bucket the singular samples are kept in, in millimetres.
    static let bucket = 2.0

    // MARK: Singular cells (R12)

    /// For each stored sample, true when it is a corner of a singular cell. A cell is measured on (u, v) alone; it is singular when
    /// it stretches them by more than `FaceChart.stretchLimit`, has a corner that is not a number, or spreads an angle by
    /// `FaceChartAnalysis.widestSpread` or more.
    static func singularSamples(layout: TextureChartLayout, lookup: TextureChartLayout.Lookup, first: FaceChartAnalysis.Samples,
                                second: FaceChartAnalysis.Samples) -> [Bool] {
        var singular = [Bool](repeating: false, count: layout.sampleCount)
        let step = Float(layout.spacing)
        layout.forEachCell(lookup) { corners in
            guard corners.min() >= 0 else { return }
            let measured = FaceChartAnalysis.measure(first: cell(first, corners), second: cell(second, corners), depth: nil, step: step)
            guard let measured, measured.stretch <= FaceChart.stretchLimit else {
                for corner in 0..<8 { singular[Int(corners[corner])] = true }
                return
            }
        }
        return singular
    }

    private static func gather(_ values: [Float], _ corners: SIMD8<Int32>) -> FaceChartAnalysis.Corners {
        var gathered = FaceChartAnalysis.Corners()
        for corner in 0..<8 where corners[corner] >= 0 { gathered[corner] = values[Int(corners[corner])] }
        return gathered
    }

    private static func cell(_ samples: FaceChartAnalysis.Samples, _ corners: SIMD8<Int32>) -> FaceChartAnalysis.CellSamples {
        switch samples {
        case .linear(let values): .linear(gather(values, corners))
        case .angle(let cosine, let sine, let radius): .angle(cosine: gather(cosine, corners), sine: gather(sine, corners), radius: radius)
        }
    }

    /// The distance from a point to the nearest singular sample, found by keeping the samples in `bucket`-sized boxes.
    struct SingularField {
        private static let offset = 1 << 20

        private var buckets: [Int: [Vector3]] = [:]
        /// The buckets within two of one that holds a sample: a point elsewhere is more than the cap from every one.
        private var near: Set<Int> = []

        init(points: [Vector3]) {
            for point in points { buckets[Self.key(point), default: []].append(point) }
            for key in buckets.keys {
                let (x, y, z) = Self.coordinates(of: key)
                for dz in -2...2 {
                    for dy in -2...2 {
                        for dx in -2...2 { near.insert(Self.key(x + dx, y + dy, z + dz)) }
                    }
                }
            }
        }

        var isEmpty: Bool { buckets.isEmpty }

        /// A bucket's three coordinates in one number, 21 bits each.
        private static func key(_ x: Int, _ y: Int, _ z: Int) -> Int {
            ((x + offset) << 42) | ((y + offset) << 21) | (z + offset)
        }

        private static func coordinates(of key: Int) -> (Int, Int, Int) {
            let mask = (1 << 21) - 1
            return ((key >> 42) - offset, ((key >> 21) & mask) - offset, (key & mask) - offset)
        }

        private static func key(_ p: Vector3) -> Int {
            key(Int((p.x / bucket).rounded(.down)), Int((p.y / bucket).rounded(.down)), Int((p.z / bucket).rounded(.down)))
        }

        /// The true distance to the nearest singular sample, held to `cap` (at most two buckets, so 4 mm); `cap` when there is none.
        func distance(to p: Vector3, cap: Double) -> Double {
            guard near.contains(Self.key(p)) else { return cap }
            let home = Self.coordinates(of: Self.key(p))
            var best = Double.infinity
            for radius in 0...2 {
                for dz in -radius...radius {
                    for dy in -radius...radius {
                        for dx in -radius...radius where max(abs(dx), abs(dy), abs(dz)) == radius {
                            guard let held = buckets[Self.key(home.0 + dx, home.1 + dy, home.2 + dz)] else { continue }
                            for q in held {
                                let (ex, ey, ez) = (q.x - p.x, q.y - p.y, q.z - p.z)
                                best = min(best, ex * ex + ey * ey + ez * ez)
                            }
                        }
                    }
                }
                // Anything in a ring not yet read is at least `radius` buckets away.
                if best <= Double(radius) * bucket * Double(radius) * bucket { break }
            }
            return min(best.squareRoot(), cap)
        }
    }

    // MARK: The border shrink (R2)

    /// κ: the larger of `spacing` and the largest difference of the border distance between two corners of one cell, over the cells
    /// whose eight corners are stored and that have a corner with b = 0, and at most twice the cell's diagonal. The border distance is
    /// 1-Lipschitz along a surface, so across a cell it differs by at most the diagonal on a flat face, and by up to about twice that
    /// on the concave side of a curved border at a distance of at most half its radius of curvature from it. A larger difference is not
    /// a border cell but a jump of the nearest border point (near a cone's apex or a medial axis), so the cell is left out and κ is
    /// capped at the allowance. Cells at the surface still count, so a face's own rim cells set κ. `boundary` is the distance per
    /// stored sample, infinite for a face with no border.
    static func rimShrink(layout: TextureChartLayout, lookup: TextureChartLayout.Lookup, boundary: [Double]) -> Double {
        let reach = 2 * 3.0.squareRoot() * layout.spacing
        var shrink = layout.spacing
        layout.forEachCell(lookup) { corners in
            guard corners.min() >= 0 else { return }
            var (low, high) = (Double.infinity, -Double.infinity)
            for corner in 0..<8 {
                let b = boundary[Int(corners[corner])]
                low = min(low, b)
                high = max(high, b)
            }
            if low <= 0, high.isFinite, high - low <= reach { shrink = max(shrink, high - low) }
        }
        return min(shrink, reach)
    }

    // MARK: Slopes (R8)

    /// The largest corner gradient of a trilinear cell, in the values' units per millimetre: the squared gradient is largest at a
    /// corner, where it is the three differences along the edges that meet there. In `Double`, so the bound holds to rounding.
    private static func cornerSlope(_ values: FaceChartAnalysis.Corners, spacing: Double) -> Double {
        var worst = 0.0
        for corner in 0..<8 {
            let dx = Double(values[corner | 1]) - Double(values[corner & ~1])
            let dy = Double(values[corner | 2]) - Double(values[corner & ~2])
            let dz = Double(values[corner | 4]) - Double(values[corner & ~4])
            worst = max(worst, dx * dx + dy * dy + dz * dz)
        }
        return worst.squareRoot() / spacing
    }

    /// `L_M`, `L_b` and `L_uv`. The mask's is over every cell whose lowest corner is stored, with unstored corners reading 0; the
    /// others are over the live cells: those whose eight corners are stored and that have a corner where the mask is above 0.
    static func slopes(layout: TextureChartLayout, lookup: TextureChartLayout.Lookup, mask: [Float], boundary: [Float],
                       first: FaceChartAnalysis.Samples, second: FaceChartAnalysis.Samples)
        -> (mask: Double, boundary: Double, coordinate: Double) {
        var result = (mask: 0.0, boundary: 0.0, coordinate: 0.0)
        let step = Float(layout.spacing)
        layout.forEachCell(lookup) { corners in
            let masks = gather(mask, corners)
            // The mask is never negative, so a cell whose largest corner is 0 is flat and not live.
            guard masks.max() > 0 else { return }
            result.mask = max(result.mask, cornerSlope(masks, spacing: layout.spacing))
            guard corners.min() >= 0 else { return }
            result.boundary = max(result.boundary, cornerSlope(gather(boundary, corners), spacing: layout.spacing))
            let measured = FaceChartAnalysis.measure(first: cell(first, corners), second: cell(second, corners), depth: nil, step: step)
            if let measured { result.coordinate = max(result.coordinate, measured.stretch) }
        }
        return result
    }
}
