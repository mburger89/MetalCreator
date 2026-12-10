import CreatorGeometry
import CreatorKernel
import Foundation
import Testing
@testable import CreatorImplicit

/// The texture chart's layout, assembly and analysis (7d-1, rulings R2 to R4, R8 and R12), on surfaces written as formulas.
struct TextureChartTests {
    private let s = SyntheticTexture.spacing
    private let beta = SyntheticTexture.bandDepth

    private var fixtures: [(name: String, fixture: SyntheticTexture.Fixture)] {
        [("plate", SyntheticTexture.defaultPlate), ("plate side", SyntheticTexture.defaultPlateSide),
         ("cylinder", SyntheticTexture.defaultCylinder), ("torus", SyntheticTexture.defaultTorus), ("cone", SyntheticTexture.defaultCone),
        ]
    }

    /// A generator that gives the same points every run.
    private struct Points {
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15

        mutating func next() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 11) / Double(1 << 53)
        }

        mutating func point(in box: BoundingBox) -> Vector3 {
            Vector3(box.min.x + next() * box.size.x, box.min.y + next() * box.size.y, box.min.z + next() * box.size.z)
        }

        mutating func direction() -> Vector3 {
            let v = Vector3(next() - 0.5, next() - 0.5, next() - 0.5)
            return v.length < 1e-6 ? Vector3(1, 0, 0) : v * (1 / v.length)
        }
    }

    // MARK: Layout

    @Test func onlyTheBandIsStored() {
        let plate = SyntheticTexture.defaultPlate
        let reach = TextureChartLayout.storedReach(bandDepth: beta, spacing: s)
        #expect(abs(reach - (2.5 + 3.0.squareRoot() * 0.25)) < 1e-12 && reach < 2.94)
        let points = plate.layout.storedPoints
        #expect(points.count == plate.layout.sampleCount && !points.isEmpty)
        for (index, centre) in plate.layout.centres(of: plate.layout.stored).enumerated() {
            let block = points[index * 512..<(index + 1) * 512]
            #expect(block.contains { plate.face($0).distance <= reach }, "block \(index) holds a sample within reach")
            #expect(plate.face(centre).distance <= reach + TextureChartLayout.halfDiagonal(spacing: s) + 1e-9, "block \(index)")
        }
        #expect(abs(TextureChartLayout.halfDiagonal(spacing: s) - 3.0.squareRoot() * 3.5 * 0.25) < 1e-12)
    }

    @Test func theGridHasAnUnstoredRing() {
        for (name, fixture) in fixtures {
            let layout = fixture.layout
            let (nx, ny, nz) = (layout.blockCounts[0], layout.blockCounts[1], layout.blockCounts[2])
            for block in layout.stored {
                let (x, y, z) = (block % nx, block / nx % ny, block / (nx * ny))
                #expect(x > 0 && x < nx - 1 && y > 0 && y < ny - 1 && z > 0 && z < nz - 1, "\(name): block \(block) is on the outer ring")
            }
            #expect(layout.stored == layout.stored.sorted())
        }
    }

    @Test func keepingTrimsRenumbersAndAddsARing() {
        let box = BoundingBox(min: Vector3(0, 0, 0), max: Vector3(40, 40, 40))
        let found = TextureChartLayout.candidates(over: box, spacing: 1, reach: 0, bakeSlack: 0) { $0.z - 20 }
        #expect(found.grid.blockCounts == [6, 6, 6], "(40 + 1) / 8 rounded up")
        let layers = Set(found.blocks.map { $0 / 36 })
        #expect(!found.blocks.isEmpty && layers.count < 6, "only the blocks round z = 20")
        let kept = found.grid.keeping(found.blocks)
        #expect(kept.blockCounts == [8, 8, layers.count + 2], "the box of the blocks plus a ring")
        #expect(kept.stored.count == found.blocks.count && kept.sampleCount == found.blocks.count * 512)
        #expect(kept.origin.x == -8 && kept.origin.y == -8)
        #expect(found.grid.keeping([]).sampleCount == 0)
    }

    // MARK: The mask

    @Test func theMaskIsFullOnTheFaceAwayFromItsBorder() {
        let mask = SyntheticTexture.defaultPlate.chart.mask
        // Corners z ≥ 0.55 > 0.5, so the top is the nearest surface and g = 0; at 2.5 the corners are within 1.75 < β = 2.
        #expect(abs(mask.channelValue(at: Vector3(0, 0, 0.8)) - 1) < 1e-12)
        #expect(abs(mask.channelValue(at: Vector3(0, 0, 2.5)) - 1) < 1e-12)
    }

    @Test func theMaskIsZeroOnTheFarSideOfAOneMillimetreWall() {
        let chart = SyntheticTexture.defaultPlate.chart
        var points = Points()
        // Every corner has z ≤ 0.35, so dist ≥ 0.65 and |f| ≤ 0.35, so g ≥ 0.3 > s and onFace is 0.
        for _ in 0..<400 {
            let p = Vector3(points.next() * 18 - 9, points.next() * 18 - 9, points.next() * 0.2 - 0.1)
            #expect(chart.mask.channelValue(at: p) == 0, "\(p)")
        }
    }

    @Test func theMaskFadesOutPastTheBand() {
        let mask = SyntheticTexture.defaultPlate.chart.mask
        // Every corner of the cell is at least β + 0.5 from the face.
        #expect(mask.channelValue(at: Vector3(0, 0, 1 + 2.5 + 0.44)) == 0)
        #expect(abs(mask.channelValue(at: Vector3(0, 0, 1 + 1.5)) - 1) < 1e-12)
        let middle = mask.channelValue(at: Vector3(0, 0, 1 + 2.25))
        #expect(middle > 0.4 && middle < 0.6, "half way down the ramp: \(middle)")
    }

    @Test func everyCellWithAnUnstoredCornerHasNoMask() {
        for (name, fixture) in fixtures {
            let (layout, chart) = (fixture.layout, fixture.chart)
            let lookup = layout.lookup
            let points = layout.storedPoints
            var checked = 0
            for (index, value) in chart.mask.pool.enumerated() where value > 0 {
                // Every cell this sample is a corner of has all eight corners stored.
                let (i, j, k) = gridIndices(of: index, layout: layout)
                for cell in 0..<8 {
                    let corners = lookup.corners(i - (cell & 1), j - ((cell >> 1) & 1), k - (cell >> 2))
                    #expect(corners.min() >= 0, "\(name): a cell round \(points[index]) has an unstored corner")
                }
                checked += 1
            }
            #expect(checked > 100, "\(name) has a mask")
        }
    }

    private func gridIndices(of index: Int, layout: TextureChartLayout) -> (Int, Int, Int) {
        let block = layout.stored[index / 512]
        let (nx, ny) = (layout.blockCounts[0], layout.blockCounts[1])
        let local = index % 512
        return ((block % nx) * 8 + local % 8, (block / nx % ny) * 8 + local / 8 % 8, (block / (nx * ny)) * 8 + local / 64)
    }

    // MARK: The border

    @Test func nothingShowsPastTheBorder() {
        #expect(SyntheticTexture.defaultPlate.chart.boundary.channelValue(at: Vector3(10.3, 0, 0.5)) == 0)
        for (name, fixture) in fixtures where name != "torus" {
            var points = Points()
            var found = 0
            var tries = 0
            while found < 5000 && tries < 4_000_000 {
                tries += 1
                let p = points.point(in: fixture.box)
                let sample = fixture.face(p)
                // Within β of the face, so every corner is stored; the foot is on the rim or off the face.
                guard sample.distance <= beta, sample.boundary == 0 else { continue }
                found += 1
                #expect(fixture.chart.boundary.channelValue(at: p) == 0, "\(name) at \(p)")
            }
            #expect(found == 5000, "\(name): \(found) points found")
        }
    }

    @Test func theBoundaryChannelIsTheShrunkDistanceToTheBorder() {
        let chart = SyntheticTexture.defaultPlate.chart
        #expect(chart.rimShrink >= s && chart.rimShrink <= 2.0.squareRoot() * s + 1e-12, "κ is \(chart.rimShrink)")
        #expect(abs(chart.boundary.channelValue(at: Vector3(7, 0, 1)) - (3 - chart.rimShrink)) < 1e-9)
        #expect(abs(chart.boundary.channelValue(at: Vector3(0, 5, 1)) - (5 - chart.rimShrink)) < 1e-9)
        #expect(chart.boundary.channelValue(at: Vector3(11, 0, 1)) == 0)
        #expect(chart.boundary.channelValue(at: Vector3(0, 0, 1)) <= TextureChart.boundaryCap)
    }

    @Test func theTorusHasNoBoundaryAndNoSingular() {
        let chart = SyntheticTexture.defaultTorus.chart
        #expect(chart.boundary.pool.allSatisfy { $0 == Float(TextureChart.boundaryCap) })
        #expect(chart.singularDepth == nil && chart.firstTurn != nil && chart.secondTurn != nil)
        #expect(chart.boundary.channelValue(at: Vector3(10, 0, 2)) == TextureChart.boundaryCap)
    }

    // MARK: Coordinates

    @Test func aCylindersCoordinatesAreMillimetresRoundIt() throws {
        let chart = SyntheticTexture.defaultCylinder.chart
        let turn = 2 * Double.pi * 10
        #expect(chart.firstTurn == turn && chart.secondTurn == nil && chart.radii.first == 10)
        for (angle, z) in [(0.4, 3.0), (1.9, -7.5), (3.0, 12.0), (4.4, 0.25), (6.0, -15.0)] {
            let (u, v) = chart.coordinates(at: Vector3(10 * cos(angle), 10 * sin(angle), z))
            var gap = (u - (angle - Double.pi) * 10).truncatingRemainder(dividingBy: turn)
            if gap > turn / 2 { gap -= turn }
            if gap < -turn / 2 { gap += turn }
            #expect(abs(gap) < 1e-3 && abs(v - z) < 1e-3, "θ = \(angle), z = \(z): u \(u), v \(v)")
        }
    }

    // MARK: Singular cells

    @Test func theConeIsSingularAtItsApexAndFadesThere() {
        let chart = SyntheticTexture.defaultCone.chart
        #expect(chart.singularDepth != nil)
        let (sine, cosine) = (10 / 325.0.squareRoot(), 15 / 325.0.squareRoot())
        func onFace(_ a: Double, _ angle: Double) -> Vector3 { Vector3(a * sine * cos(angle), a * sine * sin(angle), a * cosine) }
        // The axis is 0.17 mm away at a = 0.3 and the singular samples are within about 0.35 mm of it, so every corner is within 0.85 mm
        // of one and the singular factor is 0.
        for a in [0.05, 0.1, 0.2, 0.3] {
            for angle in stride(from: 0.3, to: 6.2, by: 0.9) {
                #expect(chart.mask.channelValue(at: onFace(a, angle)) == 0, "a = \(a), angle \(angle)")
            }
        }
        // 5 mm from the axis every corner is more than 1.5 mm from a singular sample, and the border is 9 mm away.
        for angle in stride(from: 0.3, to: 6.2, by: 0.9) {
            #expect(abs(chart.mask.channelValue(at: onFace(9, angle)) - 1) < 1e-12, "angle \(angle)")
        }
    }

    @Test func theConesBorderShrinkIsNotTheSlant() {
        // Near the apex the nearest border point jumps to the base rim 18 mm away; such a cell is no border cell (K1).
        let fixture = SyntheticTexture.defaultCone
        let chart = fixture.chart
        let diagonal = 3.0.squareRoot() * s
        #expect(chart.rimShrink >= s && chart.rimShrink <= 2 * diagonal + 1e-12, "κ is \(chart.rimShrink)")
        let (sine, cosine) = (10 / 325.0.squareRoot(), 15 / 325.0.squareRoot())
        for angle in stride(from: 0.3, to: 6.2, by: 0.9) {
            let p = Vector3(9 * sine * cos(angle), 9 * sine * sin(angle), 9 * cosine)
            let boundary = chart.boundary.channelValue(at: p)
            #expect(boundary > 0, "b' at mid-slant, angle \(angle): \(boundary)")
            #expect(chart.mask.channelValue(at: p) * boundary > 0, "mask × b' at mid-slant, angle \(angle)")
        }
    }

    @Test func aThinRodFadesAtItsAxis() throws {
        // A rod of radius 3 with depth −2 reaches within 1.5 mm of its axis, where the singular factor is below 1.
        let rod = SyntheticTexture.cylinder(radius: 3)
        // The samples that fade are within about 1.5 mm of the axis, which is 3 mm from the face, so the fade is no nearer than about 1.2 mm.
        let depth = try #require(rod.chart.singularDepth)
        #expect(depth > 1 && depth < 2, "the least fading depth is \(depth)")
        #expect(rod.chart.mask.channelValue(at: Vector3(0, 0, 0)) == 0)
    }

    @Test func aCylinderAndAPlateHaveNoSingularSample() {
        #expect(SyntheticTexture.defaultCylinder.chart.singularDepth == nil && SyntheticTexture.defaultPlate.chart.singularDepth == nil)
    }

    // MARK: Slopes

    @Test func theMeasuredSlopesBoundTheChannels() {
        for (name, fixture) in fixtures {
            let chart = fixture.chart
            var points = Points()
            var tried = 0
            var live = 0
            while tried < 20_000 {
                let p = points.point(in: fixture.box)
                guard abs(fixture.face(p).depth) < 1 else { continue }
                tried += 1
                let q = p + points.direction() * (points.next() * 0.6)
                let gap = (q - p).length
                #expect(abs(chart.mask.channelValue(at: p) - chart.mask.channelValue(at: q)) <= chart.maskSlope * gap * (1 + 1e-9) + 1e-15,
                        "\(name) mask between \(p) and \(q)")
                // The boundary bound holds where the mask is above 0, so along the whole short segment.
                let along = (0...4).map { p + (q - p) * (Double($0) / 4) }
                guard along.allSatisfy({ chart.mask.channelValue(at: $0) > 0 }) else { continue }
                live += 1
                #expect(abs(chart.boundary.channelValue(at: p) - chart.boundary.channelValue(at: q))
                        <= chart.boundarySlope * gap * (1 + 1e-9) + 1e-15, "\(name) boundary between \(p) and \(q)")
            }
            #expect(live > 300 && chart.maskSlope > 0 && chart.coordinateSlope > 0, "\(name): \(live) live pairs")
        }
    }
}
