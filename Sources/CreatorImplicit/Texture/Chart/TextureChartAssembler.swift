import CreatorGeometry
import CreatorKernel
import Foundation

/// Turns what the kernel said about a layout's samples into a `TextureChart` (7d-1): the coordinates in their stored forms, the
/// singular cells, the baked mask (R3), the shrunk border distance (R2) and the measured slopes (R8). The kernel is not here, so the
/// same code makes a chart from an analytic surface in a test. Synchronous.
public enum TextureChartAssembler {
    /// - Parameters:
    ///   - layout: where the samples are.
    ///   - facts: how the face is parametrized.
    ///   - samples: the face's answer for each of `layout.storedPoints`, in the same order.
    ///   - bandDepth: β (R4).
    ///   - wantedSpacing: the spacing asked for, kept to tell whether the chart was coarsened.
    ///   - solidDistance: the To Implicit value at a point (T17); the baker passes the bake's `value(at:)`.
    public static func assemble(layout: TextureChartLayout, facts: FaceParametrization, samples: [FaceTextureSample],
                                bandDepth: Double, wantedSpacing: Double, solidDistance: (Vector3) -> Double) -> TextureChart {
        precondition(samples.count == layout.sampleCount, "a texture chart needs one sample per stored point")
        let first = FaceChartAssembler.encode(samples.map(\.u), middle: facts.uMid, period: facts.uPeriod, scale: facts.uScale)
        let second = FaceChartAssembler.encode(samples.map(\.v), middle: facts.vMid, period: facts.vPeriod, scale: facts.vScale)
        let firstSamples = first.samples(radius: FaceChartAssembler.turn(facts.uPeriod, facts.uScale))
        let secondSamples = second.samples(radius: FaceChartAssembler.turn(facts.vPeriod, facts.vScale))
        let lookup = layout.lookup
        let table = layout.table
        let points = layout.storedPoints

        // The singular distance comes first: the mask needs it.
        let flags = TextureChartAnalysis.singularSamples(layout: layout, lookup: lookup, first: firstSamples, second: secondSamples)
        let flagged = points.indices.filter { flags[$0] }
        let singular = TextureChartAnalysis.SingularField(points: flagged.map { points[$0] })
        let (mask, singularDepth) = maskValues(samples: samples, points: points, bandDepth: bandDepth, spacing: layout.spacing,
                                            singular: singular, solidDistance: solidDistance)

        let rawBoundary = samples.map { sample -> Double in
            guard let b = sample.boundary else { return .infinity }
            return b.isFinite ? max(0, b) : 0
        }
        let shrink = TextureChartAnalysis.rimShrink(layout: layout, lookup: lookup, boundary: rawBoundary)
        let cap = TextureChart.boundaryCap
        let boundary = rawBoundary.map { $0.isFinite ? Float(max(0, min($0, cap + shrink) - shrink)) : Float(cap) }
        let slopes = TextureChartAnalysis.slopes(layout: layout, lookup: lookup, mask: mask, boundary: boundary, first: firstSamples,
                                                 second: secondSamples)

        func channel(_ values: [Float], band: Double, lipschitz: Double) -> DistanceBlocks {
            DistanceBlocks(origin: layout.origin, spacing: layout.spacing, blockCounts: layout.blockCounts, table: table,
                           pool: values, coarse: [Float](repeating: 0, count: table.count), band: band, lipschitz: lipschitz)
        }
        // A coordinate is read with `channelValue`, so its band and lipschitz are unused.
        func coordinate(_ values: [Float]) -> DistanceBlocks {
            channel(values.map { $0.isFinite ? $0 : 0 }, band: cap, lipschitz: 1)
        }
        let turns = (first: facts.uPeriod.map { $0 * facts.uScale }, second: facts.vPeriod.map { $0 * facts.vScale })
        return TextureChart(spacing: layout.spacing, wantedSpacing: wantedSpacing, bandDepth: bandDepth, first: coordinate(first.primary),
                            firstSine: first.sine.map(coordinate), second: coordinate(second.primary),
                            secondSine: second.sine.map(coordinate), mask: channel(mask, band: bandDepth + 0.5, lipschitz: slopes.mask),
                            boundary: channel(boundary, band: cap, lipschitz: slopes.boundary), rimShrink: shrink, turns: turns,
                            slopes: slopes, singularDepth: singularDepth, largestStretch: facts.largestStretch,
                            handedness: handedness(layout: layout, lookup: lookup, first: firstSamples, second: secondSamples,
                                                   depth: samples.map(\.depth), mask: mask))
    }

    /// M = band · onFace · singular at every sample (R3), 0 for a sample that is not a number; and
    /// the least distance from the face of a sample where it is below 1 and band · onFace is above 0, which is where the texture fades
    /// out for a singular cell (T13); nil when there is none.
    private static func maskValues(samples: [FaceTextureSample], points: [Vector3], bandDepth: Double, spacing: Double,
                                   singular: TextureChartAnalysis.SingularField,
                                   solidDistance: (Vector3) -> Double) -> (mask: [Float], singularDepth: Double?) {
        func ramp(_ x: Double) -> Double { min(max(x, 0), 1) }
        var mask = [Float](repeating: 0, count: samples.count)
        var singularDepth: Double?
        for (index, sample) in samples.enumerated() {
            let dist = sample.distance
            guard sample.u.isFinite, sample.v.isFinite, sample.depth.isFinite, dist.isFinite else { continue }
            let band = ramp((bandDepth + LatticeMapping.fadeWidth - dist) / LatticeMapping.fadeWidth)
            guard band > 0 else { continue }
            let solid = solidDistance(points[index])
            guard solid.isFinite else { continue }
            let onFace = ramp((spacing - abs(dist - abs(solid))) / (0.75 * spacing))
            guard onFace > 0 else { continue }
            let reach = singular.distance(to: points[index], cap: FaceChart.singularCap)
            let away = ramp((reach - LatticeMapping.exclusion) / LatticeMapping.fadeWidth)
            if away < 1 { singularDepth = min(singularDepth ?? dist, dist) }
            mask[index] = Float(band * onFace * away)
        }
        return (mask, singularDepth)
    }

    /// V10: the sign of `(grad u x grad v) . grad depth` over the chart's live cells, by majority vote: +1 when (u, v) reads
    /// right-handed from outside, -1 when mirrored, +1 when nothing votes. Each cell votes by the sign of the determinant of its
    /// lowest corner's forward differences in the millimetre coordinates and the depth; a cell across a periodic cut is skipped.
    private static func handedness(layout: TextureChartLayout, lookup: TextureChartLayout.Lookup, first: FaceChartAnalysis.Samples,
                                   second: FaceChartAnalysis.Samples, depth: [Double], mask: [Float]) -> Double {
        func millimetres(_ samples: FaceChartAnalysis.Samples, _ index: Int) -> Double {
            switch samples {
            case .linear(let values): Double(values[index])
            case .angle(let cosine, let sine, let radius): Double(atan2(sine[index], cosine[index])) * radius
            }
        }
        func turn(_ samples: FaceChartAnalysis.Samples) -> Double {
            if case .angle(_, _, let radius) = samples { return 2 * Double.pi * radius }
            return .infinity
        }
        let (turnU, turnV) = (turn(first), turn(second))
        var vote = 0
        layout.forEachCell(lookup) { corners in
            guard corners.min() >= 0, mask[Int(corners[0])] > 0 else { return }
            let base = Int(corners[0])
            let origin = (millimetres(first, base), millimetres(second, base), depth[base])
            var rows: [(Double, Double, Double)] = []
            for corner in [1, 2, 4] {
                let index = Int(corners[corner])
                let step = (millimetres(first, index) - origin.0, millimetres(second, index) - origin.1, depth[index] - origin.2)
                guard step.0.isFinite, step.1.isFinite, step.2.isFinite, abs(step.0) <= turnU / 2, abs(step.1) <= turnV / 2 else { return }
                rows.append(step)
            }
            let (x, y, z) = (rows[0], rows[1], rows[2])
            let determinant = x.0 * (y.1 * z.2 - y.2 * z.1) - x.1 * (y.0 * z.2 - y.2 * z.0) + x.2 * (y.0 * z.1 - y.1 * z.0)
            if determinant > 0 { vote += 1 } else if determinant < 0 { vote -= 1 }
        }
        return vote < 0 ? -1 : 1
    }
}
