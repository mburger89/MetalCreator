import CreatorGeometry
import CreatorGraph
import Foundation
import Testing
@testable import CreatorImplicit

/// The Image pattern (7d-2, Task 4): V7's placement, tiling, fade and wrapping, V5's closure, V11's bound and V12's detail.
struct ImagePatternTests {
    private let degrees = Double.pi / 180

    /// 4 × 4, black except pixel (column 3, row 0), which is white.
    private func corner() throws -> GreyImage {
        var pixels = [UInt16](repeating: 0, count: 16)
        pixels[3] = 65_535
        return try #require(GreyImage(width: 4, height: 4, pixels: pixels))
    }

    private func picture() throws -> GreyImage { try #require(GPUFixtures.picture) }

    private func white(_ side: Int = 4) throws -> GreyImage {
        try #require(GreyImage(width: side, height: side, pixels: [UInt16](repeating: 65_535, count: side * side)))
    }

    private func pattern(_ image: GreyImage, width: Double = 8, rotation: Double = 0, offsetU: Double = 0, offsetV: Double = 0,
                         tiled: Bool = false, turnU: Double? = nil, turnV: Double? = nil, scaleU: Double = 1,
                         scaleV: Double = 1) -> ImagePattern {
        ImagePattern(image: image, width: width, rotation: rotation, offsetU: offsetU, offsetV: offsetV, tiled: tiled,
                     scaleU: scaleU, scaleV: scaleV, turnU: turnU, turnV: turnV)
    }

    @Test func thePictureSitsTopRightWhereItsWhitePixelIs() throws {
        let image = pattern(try corner())
        #expect(image.value(u: 3, v: 3) == 1)
        #expect(image.value(u: -3, v: -3) == 0)
        #expect(image.value(u: 3, v: -3) == 0)
    }

    @Test func rotationTurnsThePictureCounterClockwise() throws {
        let image = pattern(try corner(), rotation: 90 * degrees)
        #expect(abs(image.value(u: -3, v: 3) - 1) < 1e-12)
    }

    @Test func offsetsMoveThePicture() throws {
        let image = pattern(try corner(), offsetU: 2, offsetV: -1)
        #expect(abs(image.value(u: 5, v: 2) - 1) < 1e-12)
    }

    @Test func outsideAnUntiledPictureFadesOverOnePixel() throws {
        let image = pattern(try white())
        let pixel = image.pixel
        #expect(abs(image.value(u: 4 + 0.5 * pixel, v: 0) - 0.5) < 1e-12)
        #expect(image.value(u: 4 + pixel, v: 0) == 0)
        #expect(image.value(u: 4 + 3 * pixel, v: 0) == 0)
        #expect(image.value(u: 0, v: 4 + pixel) == 0)
        #expect(image.value(u: 1, v: -1) == 1)
    }

    @Test func aTiledPictureRepeats() throws {
        let image = pattern(try picture(), width: 8, rotation: 0, tiled: true)
        let random = SeededRandom(seed: 5, stream: 1)
        for index in 0..<200 {
            let (u, v) = (40 * random.unit(at: 2 * index) - 20, 40 * random.unit(at: 2 * index + 1) - 20)
            #expect(abs(image.value(u: u + 8, v: v) - image.value(u: u, v: v)) < 1e-12)
            #expect(abs(image.value(u: u, v: v + image.height) - image.value(u: u, v: v)) < 1e-12)
        }
    }

    @Test func anUntiledPictureWrapsAcrossTheCut() throws {
        let image = pattern(try corner(), offsetU: 14.5, turnU: 30)
        let random = SeededRandom(seed: 6, stream: 1)
        for index in 0..<200 {
            let (u, v) = (60 * random.unit(at: 2 * index) - 30, 12 * random.unit(at: 2 * index + 1) - 6)
            #expect(abs(image.value(u: u, v: v) - image.value(u: u + 30, v: v)) < 1e-12)
        }
        // The picture straddles u = ±15: its far column shows on the other side of the cut.
        #expect(image.value(u: 14.5 + 3, v: 3) > 0.99 || image.value(u: 14.5 + 3 - 30, v: 3) > 0.99)
    }

    @Test func aPictureFitsOnlyWhenItsFootprintIsShorterThanTheTurn() throws {
        let image = try corner()
        #expect(pattern(image, turnU: 12.5).fits)
        #expect(!pattern(image, turnU: 11.5).fits)
        #expect(!pattern(image, rotation: 45 * degrees, turnU: 12.5).fits)
        #expect(pattern(image).fits)
        #expect(pattern(image, tiled: true).fits)
        #expect(pattern(image, turnV: 12.5).fits && !pattern(image, turnV: 11.5).fits)
    }

    @Test func aTiledPictureClosesRoundACylinder() throws {
        let typed = pattern(try corner(), width: 5, rotation: 10 * degrees, tiled: true)
        let result = TextureClosure.image(typed, turns: (2 * Double.pi * 10, nil))
        #expect(result.changes.count == 2)
        #expect(result.changes.first == .pictureRotation(0))
        guard case .size(let size)? = result.changes.last else {
            Issue.record("expected a size change")
            return
        }
        #expect(abs(size - 62.8319 / 13) < 1e-4)
        #expect(result.pattern.rotation == 0 && abs(result.pattern.width - size) < 1e-12 && result.pattern.tiled)
    }

    @Test func aQuarterTurnedPictureClosesWithItsPeriodsSwapped() throws {
        let typed = pattern(try corner(), width: 5, rotation: 90 * degrees, tiled: true)
        let result = TextureClosure.image(typed, turns: (2 * Double.pi * 10, nil))
        // Rotated a quarter, u runs along the picture's height (H/W = 1 for a square picture: the same size).
        #expect(result.changes.count == 1, "a quarter turn is already a multiple of 90°: only the size changes")
        guard case .size(let size)? = result.changes.first else {
            Issue.record("expected a size change, got \(result.changes)")
            return
        }
        #expect(abs(size - 62.8319 / 13) < 1e-4)
        let wide = try #require(GreyImage(width: 4, height: 2, pixels: [UInt16](repeating: 100, count: 8)))
        let half = TextureClosure.image(pattern(wide, width: 5, rotation: 90 * degrees, tiled: true), turns: (31.4159, nil))
        // periods (H/W, 1) = (0.5, 1): 31.4159 / (0.5 · 5) = 12.57 → 13 cells, width 31.4159 / (13 · 0.5).
        #expect(abs(half.pattern.width - 31.4159 / 6.5) < 1e-9)
    }

    @Test func anUntiledPictureIsLeftAloneAndGivenItsTurns() throws {
        let typed = pattern(try corner(), width: 8, rotation: 10 * degrees, offsetU: 3)
        let result = TextureClosure.image(typed, turns: (62.8, 31.4))
        #expect(result.changes.isEmpty)
        #expect(result.pattern.turnU == 62.8 && result.pattern.turnV == 31.4)
        #expect(result.pattern.width == 8 && result.pattern.rotation == typed.rotation && !result.pattern.tiled)
        let open = TextureClosure.image(typed, turns: (nil, nil))
        #expect(open.pattern == typed && open.changes.isEmpty)
    }

    @Test(arguments: [true, false])
    func theBoundHoldsOnThePicture(_ tiled: Bool) throws {
        let image = pattern(try picture(), width: 7, rotation: 30 * degrees, offsetU: 1, offsetV: -2, tiled: tiled)
        let depth = 0.5
        let slope = TexturePattern.image(image).reliefSlope(depthMagnitude: depth)
        let random = SeededRandom(seed: 17, stream: 2)
        for index in 0..<20_000 {
            let (u, v) = (14 * random.unit(at: 4 * index) - 7, 14 * random.unit(at: 4 * index + 1) - 7)
            let (du, dv) = (0.6 * random.unit(at: 4 * index + 2) - 0.3, 0.6 * random.unit(at: 4 * index + 3) - 0.3)
            let change = abs(image.relief(u: u + du, v: v + dv, depth: depth) - image.relief(u: u, v: v, depth: depth))
            #expect(change <= slope * (du * du + dv * dv).squareRoot() * (1 + 1e-12))
        }
    }

    @Test func theFinestDetailIsAPixel() throws {
        let image = try corner()
        #expect(abs((TexturePattern.image(pattern(image)).finestDetail(depthMagnitude: 0.5) ?? 0) - 2) < 1e-12)
        #expect(abs((TexturePattern.image(pattern(image, scaleU: 1.25)).finestDetail(depthMagnitude: 0.5) ?? 0) - 1.6) < 1e-12)
        #expect(TexturePattern.image(pattern(image)).spatialSlope(depthMagnitude: 0.5) == 0)
    }
}
