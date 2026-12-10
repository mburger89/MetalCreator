import Foundation

/// Hex (7d-2, V4): regular hexagonal cells, `size` across the flats, the pointy side along u before `rotation`. `wallDistance` is the
/// exact distance to the nearest cell border; the wall relief (V3) cuts the walls (Ridges) or the cells.
public struct HexPattern: Hashable, Sendable {
    /// Millimetres across the flats, already closed round a periodic face (`TextureClosure.hex`).
    public let size: Double
    /// Radians, counter-clockwise seen from outside the part.
    public let rotation: Double
    public let wall: Double
    /// The side wall's angle from the surface, in radians.
    public let flank: Double
    public let cells: Bool
    public let scaleU: Double
    public let scaleV: Double

    public init(size: Double, rotation: Double, wall: Double, flank: Double, cells: Bool, scaleU: Double = 1, scaleV: Double = 1) {
        self.size = size
        self.rotation = rotation
        self.wall = wall
        self.flank = flank
        self.cells = cells
        self.scaleU = scaleU
        self.scaleV = scaleV
    }

    /// The distance to the nearest cell border at `(scaleU·u, scaleV·v)`. The centres are two interleaved rectangular lattices of
    /// period (√3·size, size); the nearer of the two nearest centres is the cell's, and its border is `size/2 − max(|y|, √3/2·|x| + |y|/2)`.
    public func wallDistance(u: Double, v: Double) -> Double {
        let (c, s) = (cos(rotation), sin(rotation))
        let (x, y) = (scaleU * u, scaleV * v)
        let (px, py) = (c * x + s * y, c * y - s * x)
        let (width, height) = (3.0.squareRoot() * size, size)
        let (a, b) = (px / width, py / height)
        let first = (px - (a + 0.5).rounded(.down) * width, py - (b + 0.5).rounded(.down) * height)
        let second = (px - (a.rounded(.down) + 0.5) * width, py - (b.rounded(.down) + 0.5) * height)
        let near = first.0 * first.0 + first.1 * first.1 <= second.0 * second.0 + second.1 * second.1 ? first : second
        let (ax, ay) = (abs(near.0), abs(near.1))
        return size / 2 - max(ay, 0.8660254037844386 * ax + 0.5 * ay)
    }

    /// V3's wall relief at the point.
    public func relief(u: Double, v: Double, depth: Double) -> Double {
        WallRelief.relief(distance: wallDistance(u: u, v: v), depth: depth, wall: wall, tanFlank: tan(flank), cells: cells)
    }
}
