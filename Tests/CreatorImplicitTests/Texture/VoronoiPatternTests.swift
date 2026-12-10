import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

/// The Voronoi pattern (7d-2, Task 3): V6's seeds and distance, V3's relief, V5's closure and the bounds.
struct VoronoiPatternTests {
    private let degrees = Double.pi / 180
    private let handleTurn = 2 * Double.pi * 10

    private func pattern(size: Double = 2, seed: Int = 7, wall: Double = 0.4, flank: Double = 45, cells: Bool = false,
                         scaleU: Double = 1, scaleV: Double = 1, cellsU: Int? = nil, cellsV: Int? = nil) -> VoronoiPattern {
        VoronoiPattern(size: size, seed: seed, wall: wall, flank: flank * degrees, cells: cells, scaleU: scaleU, scaleV: scaleV,
                       cellsU: cellsU, cellsV: cellsV)
    }

    @Test func eachSeedIsInsideItsOwnCell() {
        let voronoi = pattern()
        let random = SeededRandom(seed: 3, stream: 1)
        let s = voronoi.size
        for index in 0..<2000 {
            let i = Int(101 * random.unit(at: 2 * index)) - 50
            let j = Int(101 * random.unit(at: 2 * index + 1)) - 50
            let seed = voronoi.seedPoint(column: i, row: j)
            #expect(seed.u >= Double(i) * s + 0.1 * s - 1e-12 && seed.u <= Double(i + 1) * s - 0.1 * s + 1e-12)
            #expect(seed.v >= Double(j) * s + 0.1 * s - 1e-12 && seed.v <= Double(j + 1) * s - 0.1 * s + 1e-12)
        }
    }

    @Test func theSeedsComeFromTheirOwnPurpose() {
        let voronoi = pattern()
        let (i, j) = (3, -4)
        let packed = (UInt64(truncatingIfNeeded: i) & 0x1FFFFF) << 21 | (UInt64(truncatingIfNeeded: j) & 0x1FFFFF)
        let draw = SeededRandom(seed: 7, purpose: .textureVoronoi).value(at: Int(packed))
        let jx = Double((draw >> 40) & 0xFFFFFF) / 16_777_216
        let jy = Double((draw >> 16) & 0xFFFFFF) / 16_777_216
        let expected = ((Double(i) + 0.5 + 0.8 * (jx - 0.5)) * 2, (Double(j) + 0.5 + 0.8 * (jy - 0.5)) * 2)
        let seed = voronoi.seedPoint(column: i, row: j)
        #expect(seed.u == expected.0 && seed.v == expected.1)
        #expect(voronoi.streamStart == SeededRandom(seed: 7, purpose: .textureVoronoi).streamStart)
    }

    @Test func theDistanceIsTheTrueDistanceToTheEdgesBelowTheCap() {
        let voronoi = pattern()
        let random = SeededRandom(seed: 9, stream: 3)
        let s = voronoi.size
        for index in 0..<2000 {
            let (u, v) = (40 * random.unit(at: 2 * index) - 20, 40 * random.unit(at: 2 * index + 1) - 20)
            let (ci, cj) = (Int((u / s).rounded(.down)), Int((v / s).rounded(.down)))
            var seeds: [(u: Double, v: Double)] = []
            for di in -4...4 { for dj in -4...4 { seeds.append(voronoi.seedPoint(column: ci + di, row: cj + dj)) } }
            func squared(_ a: (u: Double, v: Double)) -> Double { (a.u - u) * (a.u - u) + (a.v - v) * (a.v - v) }
            let nearest = seeds.min { squared($0) < squared($1) } ?? seeds[0]
            var best = Double.infinity
            for other in seeds where other.u != nearest.u || other.v != nearest.v {
                let (dx, dy) = (other.u - nearest.u, other.v - nearest.v)
                let length = (dx * dx + dy * dy).squareRoot()
                let d = ((nearest.u + other.u) / 2 - u) * dx / length + ((nearest.v + other.v) / 2 - v) * dy / length
                best = min(best, d)
            }
            #expect(abs(voronoi.wallDistance(u: u, v: v) - min(best, 0.4 * s)) < 1e-12)
        }
    }

    @Test func theDistanceIsOneLipschitz() {
        let voronoi = pattern()
        let random = SeededRandom(seed: 5, stream: 2)
        for index in 0..<20_000 {
            let r = (0..<4).map { random.unit(at: 4 * index + $0) }
            let a = (u: 40 * r[0] - 20, v: 40 * r[1] - 20)
            let b = (u: a.u + 0.8 * r[2] - 0.4, v: a.v + 0.8 * r[3] - 0.4)
            let (du, dv) = (a.u - b.u, a.v - b.v)
            let gap = (du * du + dv * dv).squareRoot()
            let change = abs(voronoi.wallDistance(u: a.u, v: a.v) - voronoi.wallDistance(u: b.u, v: b.v))
            #expect(change <= gap * (1 + 1e-12) + 1e-12)
        }
    }

    @Test func aDifferentSeedMovesTheCells() {
        let (a, b, c) = (pattern(seed: 7), pattern(seed: 8), pattern(seed: 7))
        let random = SeededRandom(seed: 4, stream: 1)
        var differing = 0
        for index in 0..<100 {
            let (u, v) = (20 * random.unit(at: 2 * index), 20 * random.unit(at: 2 * index + 1))
            if a.wallDistance(u: u, v: v) != b.wallDistance(u: u, v: v) { differing += 1 }
            #expect(a.wallDistance(u: u, v: v) == c.wallDistance(u: u, v: v))
        }
        #expect(differing > 0)
    }

    @Test func aVoronoiClosesRoundACylinderWithWholeCells() {
        let result = TextureClosure.voronoi(size: 2, seed: 7, wall: 0.4, flank: 45 * degrees, cells: false, turns: (handleTurn, nil))
        #expect(result.pattern.cellsU == 31 && result.pattern.cellsV == nil)
        #expect(result.changes == [.size(handleTurn / 31)])
        #expect(abs(handleTurn / 31 - 62.8319 / 31) < 1e-4)
        let random = SeededRandom(seed: 7, stream: 1)
        for index in 0..<200 {
            let (u, v) = (handleTurn * random.unit(at: 2 * index), 20 * random.unit(at: 2 * index + 1))
            let here = result.pattern.wallDistance(u: u, v: v)
            #expect(abs(here - result.pattern.wallDistance(u: u + handleTurn, v: v)) < 1e-9)
        }
    }

    @Test func aSingleCellRoundTheFaceStillCloses() {
        let random = SeededRandom(seed: 2, stream: 1)
        for (size, cellsU) in [(6.2832, 1), (3.1416, 2)] {
            let voronoi = pattern(size: size, cellsU: cellsU)
            for index in 0..<200 {
                let (u, v) = (6.2832 * random.unit(at: 2 * index), 10 * random.unit(at: 2 * index + 1))
                #expect(abs(voronoi.wallDistance(u: u, v: v) - voronoi.wallDistance(u: u + 6.2832, v: v)) < 1e-9)
            }
        }
    }

    @Test func theWallLimitIsEightTenthsOfTheSize() {
        #expect(VoronoiPattern.wallLimit == 0.8)
        let voronoi = pattern(size: 2, wall: 0.8 * 2)
        let random = SeededRandom(seed: 6, stream: 1)
        for index in 0..<500 {
            let (u, v) = (40 * random.unit(at: 2 * index) - 20, 40 * random.unit(at: 2 * index + 1) - 20)
            #expect(abs(voronoi.relief(u: u, v: v, depth: 0.5) - 0.5) < 1e-12)
        }
    }

    @Test func aTorusClosesBothWays() {
        let (cu, cv) = (2 * Double.pi * 10, 2 * Double.pi * 5)
        let result = TextureClosure.voronoi(size: 2, seed: 7, wall: 0.4, flank: 45 * degrees, cells: false, turns: (cu, cv))
        let random = SeededRandom(seed: 8, stream: 1)
        for index in 0..<200 {
            let (u, v) = (cu * random.unit(at: 2 * index), cv * random.unit(at: 2 * index + 1))
            let here = result.pattern.wallDistance(u: u, v: v)
            #expect(abs(here - result.pattern.wallDistance(u: u + cu, v: v)) < 1e-9)
            #expect(abs(here - result.pattern.wallDistance(u: u, v: v + cv)) < 1e-9)
        }
    }

    @Test func ridgesAndCellsFollowTheWallRelief() {
        for cells in [false, true] {
            let voronoi = pattern(cells: cells)
            let (u, v) = (1.3, -2.1)
            let expected = WallRelief.relief(distance: voronoi.wallDistance(u: u, v: v), depth: 0.5, wall: 0.4, tanFlank: tan(45 * degrees),
                                             cells: cells)
            #expect(voronoi.relief(u: u, v: v, depth: 0.5) == expected)
        }
    }

    @Test func aZeroDepthHasNoFinestDetail() {
        let hex = HexPattern(size: 2, rotation: 0, wall: 0.4, flank: 45 * degrees, cells: false)
        let voronoi = pattern()
        #expect(TexturePattern.hex(hex).finestDetail(depthMagnitude: 0) == nil)
        #expect(TexturePattern.voronoi(voronoi).finestDetail(depthMagnitude: 0) == nil)
        #expect(abs((TexturePattern.voronoi(voronoi).finestDetail(depthMagnitude: 0.5) ?? 0) - 0.4) < 1e-12)
        #expect(abs((TexturePattern.voronoi(voronoi).finestDetail(depthMagnitude: 0.3) ?? 0) - 0.3) < 1e-12)
        #expect(abs(TexturePattern.voronoi(voronoi).reliefSlope(depthMagnitude: 0.5) - 1) < 1e-12)
        #expect(TexturePattern.voronoi(voronoi).spatialSlope(depthMagnitude: 0.5) == 0)
    }
}
