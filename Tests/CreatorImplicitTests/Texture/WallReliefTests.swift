import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

struct WallReliefTests {
    private func relief(_ w: Double, depth: Double = 0.5, tan: Double = 1, cells: Bool = false) -> Double {
        WallRelief.relief(distance: w, depth: depth, wall: 0.6, tanFlank: tan, cells: cells)
    }

    @Test func ridgesCarryTheDepthOnTheWalls() {
        for (w, expected) in [(0.0, 0.5), (0.3, 0.5), (0.55, 0.25), (0.8, 0.0), (2, 0)] {
            #expect(abs(relief(w) - expected) < 1e-12, "w \(w)")
        }
    }

    @Test func cellsAreTheRest() {
        for (w, expected) in [(0.0, 0.0), (0.55, 0.25), (1, 0.5)] {
            #expect(abs(relief(w, cells: true) - expected) < 1e-12, "w \(w)")
        }
        for index in 0..<200 {
            let w = 3 * Double(index) / 199
            #expect(abs(relief(w) + relief(w, cells: true) - 0.5) < 1e-12)
        }
    }

    @Test func equalsTheSpecsDivision() {
        let degrees = Double.pi / 180
        for depth in [-0.4, 0.3] {
            for flank in [10.0, 45, 80] {
                let tan = Foundation.tan(flank * degrees)
                let run = abs(depth) / tan
                for index in 0..<200 {
                    let w = 3 * Double(index) / 199
                    let h = min(max((0.3 + run - w) / run, 0), 1)
                    #expect(abs(WallRelief.relief(distance: w, depth: depth, wall: 0.6, tanFlank: tan, cells: false) - depth * h) < 1e-12)
                    let cells = WallRelief.relief(distance: w, depth: depth, wall: 0.6, tanFlank: tan, cells: true)
                    #expect(abs(cells - depth * (1 - h)) < 1e-12)
                }
            }
        }
    }

    @Test func reliefAtZeroDepthIsZeroForWalls() {
        for cells in [false, true] {
            for w in [0.0, 0.3, 1] {
                let zero = relief(w, depth: 0, cells: cells)
                #expect(zero == 0 && !zero.isNaN)
                #expect(relief(w, depth: 0.4, cells: cells) == -relief(w, depth: -0.4, cells: cells))
            }
        }
    }

    @Test func theWallReliefIsLipschitz() {
        let random = SeededRandom(seed: 5, stream: 3)
        for index in 0..<10_000 {
            let d1 = random.unit(at: 4 * index) - 0.5
            // Every third pair straddles zero on purpose.
            let d2 = index % 3 == 0 ? -d1 * random.unit(at: 4 * index + 1) : random.unit(at: 4 * index + 1) - 0.5
            let (w1, w2) = (3 * random.unit(at: 4 * index + 2), 3 * random.unit(at: 4 * index + 3))
            let tan = 0.2 + Double(index % 5)
            for cells in [false, true] {
                let a = WallRelief.relief(distance: w1, depth: d1, wall: 0.6, tanFlank: tan, cells: cells)
                let b = WallRelief.relief(distance: w2, depth: d2, wall: 0.6, tanFlank: tan, cells: cells)
                #expect(abs(a - b) <= (tan * abs(w1 - w2) + abs(d1 - d2)) * (1 + 1e-12) + 1e-15)
            }
        }
    }
}
