import Foundation
import Testing
@testable import CreatorImplicit

struct KnurlPatternTests {
    private let thirty = 30.0 * .pi / 180

    @Test func straightGroovesRunAlongV() {
        let pattern = KnurlPattern(families: 1, pitch: 1, angle: 0)
        for v in stride(from: -5.0, through: 5, by: 0.5) {
            #expect(abs(pattern.grooveDistance(u: 0, v: v)) < 1e-12)
        }
        #expect(abs(pattern.grooveDistance(u: 0.5, v: 0) - 0.5) < 1e-12)
        #expect(abs(pattern.relief(u: 0.1, v: 0, depth: -0.4) - -0.3) < 1e-12)
    }

    @Test func pitchIsMeasuredAtRightAnglesToTheGrooves() {
        let pattern = KnurlPattern(families: 1, pitch: 1, angle: thirty)
        #expect(abs(pattern.grooveDistance(u: 0, v: 0)) < 1e-12)
        #expect(abs(pattern.grooveDistance(u: cos(thirty), v: -sin(thirty))) < 1e-12)
        #expect(abs(pattern.grooveDistance(u: 0.5 * cos(thirty), v: -0.5 * sin(thirty)) - 0.5) < 1e-12)
    }

    @Test func diamondTakesTheDeeperOfTheTwoCuts() {
        let pattern = KnurlPattern(families: 2, pitch: 1, angle: thirty)
        let single = KnurlPattern(families: 1, pitch: 1, angle: thirty)
        let mirrored = KnurlPattern(families: 1, pitch: 1, angle: -thirty)
        for i in 0..<200 {
            let u = 0.037 * Double(i), v = 0.021 * Double(i) - 1
            let w1 = single.grooveDistance(u: u, v: v), w2 = mirrored.grooveDistance(u: u, v: v)
            #expect(abs(pattern.grooveDistance(u: u, v: v) - min(w1, w2)) < 1e-12)
        }
        // At w₁ = 0.1 and w₂ = 0.3 with depth −0.4 the cuts are 0.3 and 0.1: the deeper one wins.
        #expect(abs(-max(0, 0.4 - 0.1) - -0.3) < 1e-12)
        for i in 0..<50 {
            let u = 0.13 * Double(i), v = 0.07 * Double(i)
            let expected = -max(max(0, 0.4 - single.grooveDistance(u: u, v: v)),
                                max(0, 0.4 - mirrored.grooveDistance(u: u, v: v)))
            #expect(abs(pattern.relief(u: u, v: v, depth: -0.4) - expected) < 1e-12)
        }
    }

    @Test func aNegativeAngleIsLeftHanded() {
        let right = KnurlPattern(families: 1, pitch: 1.3, angle: thirty)
        let left = KnurlPattern(families: 1, pitch: 1.3, angle: -thirty)
        for i in 0..<60 {
            let u = 0.31 * Double(i) - 4, v = 0.17 * Double(i) - 2
            #expect(abs(left.grooveDistance(u: u, v: v) - right.grooveDistance(u: -u, v: v)) < 1e-9)
        }
    }

    @Test func reliefAtZeroDepthIsZero() {
        let pattern = KnurlPattern(families: 2, pitch: 1, angle: thirty)
        for i in 0..<100 {
            let u = 0.23 * Double(i) - 5, v = 0.11 * Double(i) - 3
            let zero = pattern.relief(u: u, v: v, depth: 0)
            #expect(zero == 0 && !zero.isNaN)
            let pos = pattern.relief(u: u, v: v, depth: 0.4)
            let neg = pattern.relief(u: u, v: v, depth: -0.4)
            #expect(pos == -neg)
        }
    }

    @Test func theFinestDetailIsHalfThePitch() {
        let handle = TextureClosure.knurl(families: 2, pitch: 1, angle: thirty, turns: (2 * .pi * 10, nil))
        #expect(abs(handle.pattern.finestDetail - 1.007667 / 2) < 1e-6)
        #expect(handle.pattern.slope == 1)
        let scaled = KnurlPattern(families: 1, pitch: 2, angle: 0, scaleU: 2, scaleV: 1)
        #expect(scaled.finestDetail == 0.5 && scaled.slope == 2)
    }
}
