import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

/// The Hex pattern (7d-2, Task 2): V4's distance, V3's relief, V5's closure and the bounds.
struct HexPatternTests {
    private let degrees = Double.pi / 180
    private let root3 = 3.0.squareRoot()
    private let handleTurn = 2 * Double.pi * 10

    private func pattern(size: Double = 2, rotation: Double = 0, wall: Double = 0.4, flank: Double = 45, cells: Bool = false,
                         scaleU: Double = 1, scaleV: Double = 1) -> HexPattern {
        HexPattern(size: size, rotation: rotation * degrees, wall: wall, flank: flank * degrees, cells: cells,
                   scaleU: scaleU, scaleV: scaleV)
    }

    @Test func theDistanceIsZeroOnTheWallsAndHalfTheSizeAtACentre() {
        let hex = pattern()
        #expect(abs(hex.wallDistance(u: 0, v: 0) - 1) < 1e-12)
        #expect(abs(hex.wallDistance(u: 0, v: 1)) < 1e-12)
        #expect(abs(hex.wallDistance(u: 2 / root3, v: 0)) < 1e-12)
        #expect(abs(hex.wallDistance(u: root3, v: 1) - 1) < 1e-12)
        #expect(abs(hex.wallDistance(u: 0, v: 0.5) - 0.5) < 1e-12)
    }

    @Test func aVertexPointsAlongU() {
        let hex = pattern()
        for step in 0...10 {
            let t = 2 / root3 * Double(step) / 10
            #expect(abs(hex.wallDistance(u: t, v: 0) - (1 - root3 / 2 * t)) < 1e-12)
        }
        #expect(abs(hex.wallDistance(u: 0, v: 1)) < 1e-12)
        #expect(hex.wallDistance(u: 0, v: 0.9) > 0)
    }

    @Test func rotationTurnsThePatternCounterClockwise() {
        let hex = pattern(rotation: 90)
        #expect(abs(hex.wallDistance(u: 0, v: 2 / root3)) < 1e-9)
        #expect(abs(hex.wallDistance(u: 1, v: 0)) < 1e-9)
    }

    @Test func theDistanceIsOneLipschitz() {
        let hex = pattern(rotation: 17, scaleU: 1.1, scaleV: 0.9)
        let random = SeededRandom(seed: 5, stream: 2)
        var worst = 0.0
        for index in 0..<20_000 {
            let r = (0..<6).map { random.unit(at: 6 * index + $0) }
            let a = (u: 40 * r[0] - 20, v: 40 * r[1] - 20)
            let b = (u: a.u + 0.8 * r[2] - 0.4, v: a.v + 0.8 * r[3] - 0.4)
            let (du, dv) = (a.u - b.u, a.v - b.v)
            let gap = (du * du + dv * dv).squareRoot()
            let change = abs(hex.wallDistance(u: a.u, v: a.v) - hex.wallDistance(u: b.u, v: b.v))
            let allowed: Double = gap * 1.1 * (1 + 1e-12) + 1e-12
            #expect(change <= allowed)
            if gap > 1e-9 { worst = max(worst, change / gap) }
        }
        #expect(worst <= 1.1 * (1 + 1e-12))
    }

    @Test(arguments: [false, true])
    func ridgesAndCellsFollowTheWallRelief(_ cells: Bool) {
        let hex = pattern(wall: 0.4, cells: cells)
        let random = SeededRandom(seed: 6, stream: 1)
        for index in 0..<100 {
            let (u, v) = (10 * random.unit(at: 2 * index) - 5, 10 * random.unit(at: 2 * index + 1) - 5)
            let expected = WallRelief.relief(distance: hex.wallDistance(u: u, v: v), depth: 0.5, wall: 0.4, tanFlank: tan(45 * degrees),
                                             cells: cells)
            #expect(hex.relief(u: u, v: v, depth: 0.5) == expected)
        }
    }

    @Test func aHexClosesRoundACylinder() throws {
        let result = TextureClosure.hex(size: 2, rotation: 0, wall: 0.4, flank: 45 * degrees, cells: false, turns: (handleTurn, nil))
        let expected = handleTurn / (18 * root3)
        #expect(result.changes.count == 1)
        guard case .size(let size)? = result.changes.first else {
            Issue.record("expected a size change")
            return
        }
        #expect(abs(size - expected) < 1e-12)
        #expect(abs(size - 62.8319 / (18 * root3)) < 1e-4)
        let random = SeededRandom(seed: 7, stream: 1)
        for index in 0..<200 {
            let (u, v) = (handleTurn * random.unit(at: 2 * index), 20 * random.unit(at: 2 * index + 1))
            let here = result.pattern.relief(u: u, v: v, depth: 0.5)
            #expect(abs(here - result.pattern.relief(u: u + handleTurn, v: v, depth: 0.5)) < 1e-9)
        }
    }

    @Test func aTurnedHexSnapsBeforeClosing() {
        let result = TextureClosure.hex(size: 2, rotation: 25 * degrees, wall: 0.4, flank: 45 * degrees, cells: false,
                                        turns: (handleTurn, nil))
        #expect(result.changes.first == .hexRotation(.pi / 2))
        #expect(result.pattern.rotation == .pi / 2)
        let n = (handleTurn / 2).rounded()
        #expect(n == 31)
        #expect(abs(result.pattern.size - handleTurn / n) < 1e-12)
        // Closed: the u-period is the size.
        for v in [-3.0, 0, 1.3] {
            let a = result.pattern.relief(u: 1.7, v: v, depth: 0.5)
            #expect(abs(a - result.pattern.relief(u: 1.7 + handleTurn, v: v, depth: 0.5)) < 1e-9)
        }
    }

    @Test func aHexOnATorusIsStretchedNotResized() {
        let (cu, cv) = (2 * Double.pi * 10, 2 * Double.pi * 5)
        let result = TextureClosure.hex(size: 2, rotation: 0, wall: 0.4, flank: 45 * degrees, cells: false, turns: (cu, cv))
        #expect(result.pattern.size == 2)
        #expect(result.changes.contains { if case .stretched = $0 { true } else { false } })
        let random = SeededRandom(seed: 8, stream: 1)
        for index in 0..<200 {
            let (u, v) = (cu * random.unit(at: 2 * index), cv * random.unit(at: 2 * index + 1))
            let here = result.pattern.relief(u: u, v: v, depth: 0.5)
            #expect(abs(here - result.pattern.relief(u: u + cu, v: v, depth: 0.5)) < 1e-9)
            #expect(abs(here - result.pattern.relief(u: u, v: v + cv, depth: 0.5)) < 1e-9)
        }
    }

    @Test func theFinestDetailIsTheWallOrTheRun() {
        let hex = pattern(wall: 0.4, flank: 45)
        let scaled = pattern(wall: 0.4, flank: 45, scaleU: 1.25)
        #expect(abs((TexturePattern.hex(hex).finestDetail(depthMagnitude: 0.5) ?? 0) - 0.4) < 1e-12)
        #expect(abs((TexturePattern.hex(hex).finestDetail(depthMagnitude: 0.3) ?? 0) - 0.3) < 1e-12)
        #expect(abs((TexturePattern.hex(scaled).finestDetail(depthMagnitude: 0.5) ?? 0) - 0.4 / 1.25) < 1e-12)
        #expect(abs(TexturePattern.hex(hex).reliefSlope(depthMagnitude: 0.5) - 1) < 1e-12)
        #expect(TexturePattern.hex(hex).spatialSlope(depthMagnitude: 0.5) == 0)
    }

    /// The Task 1 review: `lattice` rounds a count, and a non-finite or non-positive input would trap there.
    @Test func aDegenerateSizeOrTurnChangesNothing() {
        for size in [0.0, -2, .nan, .infinity] {
            let result = TextureClosure.lattice(size: size, periods: (root3, 1), turns: (handleTurn, nil))
            #expect(result.change == nil)
            #expect(result.scaleU == 1 && result.scaleV == 1 && result.cellsU == nil && result.cellsV == nil)
        }
        for turn in [0.0, -5, .nan, .infinity] {
            let result = TextureClosure.lattice(size: 2, periods: (root3, 1), turns: (turn, nil))
            #expect(result.change == nil && result.cellsU == nil)
            let both = TextureClosure.lattice(size: 2, periods: (root3, 1), turns: (turn, handleTurn))
            #expect(both.change == nil && both.cellsU == nil && both.cellsV == nil)
        }
        let hex = TextureClosure.hex(size: 0, rotation: 0, wall: 0.4, flank: 0.7, cells: false, turns: (handleTurn, nil))
        #expect(hex.pattern.size == 0)
        #expect(!hex.changes.contains { if case .size = $0 { true } else { false } })
    }
}
