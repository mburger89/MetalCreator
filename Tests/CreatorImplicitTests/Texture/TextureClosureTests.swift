import Foundation
import Testing
@testable import CreatorImplicit

struct TextureClosureTests {
    private let thirty = 30.0 * .pi / 180
    private let handleTurn = 2 * Double.pi * 10

    @Test func aStraightKnurlClosesRoundACylinderWithWholeGrooves() {
        let result = TextureClosure.knurl(families: 1, pitch: 1, angle: 0, turns: (handleTurn, nil))
        let expected = handleTurn / 63
        guard case .pitch(let pitch)? = result.change else {
            Issue.record("expected a pitch change")
            return
        }
        #expect(abs(pitch - expected) < 1e-12)
        #expect(abs(result.pattern.pitch - expected) < 1e-12)
    }

    @Test func diagonalAndDiamondCloseWithWholeStartsAndKeepTheAngle() {
        for families in [1, 2] {
            let result = TextureClosure.knurl(families: families, pitch: 1, angle: thirty, turns: (handleTurn, nil))
            guard case .pitch(let pitch)? = result.change else {
                Issue.record("expected a pitch change")
                return
            }
            #expect(abs(pitch - 1.007667) < 1e-6)
            #expect(result.pattern.angle == thirty)
            #expect(result.pattern.families == families)
        }
    }

    @Test func theGroovesMeetThemselvesAcrossTheCut() {
        let pattern = TextureClosure.knurl(families: 2, pitch: 1, angle: thirty, turns: (handleTurn, nil)).pattern
        let eps = 0.0137
        for i in 0...40 {
            let v = -10 + 0.5 * Double(i)
            let left = pattern.relief(u: -handleTurn / 2 + eps, v: v, depth: -0.4)
            let right = pattern.relief(u: handleTurn / 2 + eps, v: v, depth: -0.4)
            #expect(abs(left - right) < 1e-9)
        }
    }

    @Test func aTorusIsScaledAlongEachCoordinateAndTheFaceAngleReported() {
        let cu = 2 * Double.pi * 20, cv = 2 * Double.pi * 6
        let result = TextureClosure.knurl(families: 1, pitch: 1, angle: thirty, turns: (cu, cv))
        let au = cu * cos(thirty), av = cv * sin(thirty)
        #expect(au.rounded() == 109 && av.rounded() == 19)
        let sigmaU = 109 / au, sigmaV = 19 / av
        guard case .scaled(let u, let v, let faceAngle)? = result.change else {
            Issue.record("expected a scaled change")
            return
        }
        #expect(abs(u - sigmaU) < 1e-12 && abs(v - sigmaV) < 1e-12)
        #expect(abs(faceAngle - atan(tan(thirty) * sigmaV / sigmaU)) < 1e-12)
        #expect(result.pattern.scaleU == u && result.pattern.scaleV == v && result.pattern.pitch == 1)
        // Closes both ways.
        for i in 0..<20 {
            let uu = 0.7 * Double(i), vv = 0.4 * Double(i)
            let base = result.pattern.relief(u: uu, v: vv, depth: -0.4)
            #expect(abs(result.pattern.relief(u: uu + cu, v: vv, depth: -0.4) - base) < 1e-9)
            #expect(abs(result.pattern.relief(u: uu, v: vv + cv, depth: -0.4) - base) < 1e-9)
        }
    }

    @Test func aStraightKnurlOnATorusOnlyAdjustsThePitch() {
        let cu = 2 * Double.pi * 20, cv = 2 * Double.pi * 6
        let result = TextureClosure.knurl(families: 1, pitch: 1, angle: 0, turns: (cu, cv))
        guard case .pitch(let pitch)? = result.change else {
            Issue.record("expected a pitch change")
            return
        }
        #expect(abs(pitch - cu / 126) < 1e-12)
        #expect(result.pattern.scaleU == 1 && result.pattern.scaleV == 1)
    }

    @Test func anOpenFaceChangesNothing() {
        let result = TextureClosure.knurl(families: 2, pitch: 1.5, angle: thirty, turns: (nil, nil))
        #expect(result.change == nil)
        #expect(result.pattern == KnurlPattern(families: 2, pitch: 1.5, angle: thirty))
    }

    @Test func aVPeriodicFaceClosesDiagonalsAlongV() {
        let result = TextureClosure.knurl(families: 1, pitch: 1, angle: thirty, turns: (nil, 30))
        #expect(result.change == nil)
        #expect(abs(result.pattern.pitch - 1) < 1e-6)
    }

    // MARK: Lattices (V5)

    @Test func aLatticeClosesRoundOneCoordinateWithWholePeriods() throws {
        let turn = 2 * Double.pi * 10
        let result = TextureClosure.lattice(size: 2, periods: (3.0.squareRoot(), 1), turns: (turn, nil))
        #expect(result.cellsU == 18 && result.cellsV == nil)
        let size = turn / (18 * 3.0.squareRoot())
        #expect(abs(result.size - size) < 1e-9)
        #expect(result.change == .size(result.size))
        #expect(result.scaleU == 1 && result.scaleV == 1)
    }

    @Test func aLatticeIsStretchedOnATorus() throws {
        let (cu, cv) = (2 * Double.pi * 10, 2 * Double.pi * 5)
        let result = TextureClosure.lattice(size: 2, periods: (1, 1), turns: (cu, cv))
        #expect(abs(result.scaleU - 31 * 2 / cu) < 1e-12 && abs(result.scaleV - 16 * 2 / cv) < 1e-12)
        #expect(result.size == 2 && result.cellsU == 31 && result.cellsV == 16)
        #expect(result.change == .stretched(u: result.scaleU, v: result.scaleV))
    }

    @Test func anOpenFaceChangesNoLattice() {
        let result = TextureClosure.lattice(size: 2, periods: (1, 1), turns: (nil, nil))
        #expect(result == LatticeClosure(size: 2, scaleU: 1, scaleV: 1, cellsU: nil, cellsV: nil, change: nil))
    }

    @Test func hexRotationSnapsToItsClass() {
        let degrees = Double.pi / 180
        for (input, expected, snapped) in [(0.0, 0.0, false), (60, 0, false), (25, 90, true), (30, 90, false), (50, 0, true),
                                           (-10, 0, true),
        ] {
            let result = TextureClosure.hexRotation(input * degrees)
            #expect(result.radians == expected * degrees && result.snapped == snapped, "\(input)°")
        }
    }

    @Test func aQuarterTurnSnapsToTheNearestRightAngle() {
        let degrees = Double.pi / 180
        #expect(TextureClosure.quarterTurn(10 * degrees) == (0, true))
        #expect(TextureClosure.quarterTurn(100 * degrees) == (Double.pi / 2, true))
        #expect(TextureClosure.quarterTurn(180 * degrees) == (Double.pi, false))
        #expect(TextureClosure.quarterTurn(-80 * degrees) == (-Double.pi / 2, true))
    }
}
