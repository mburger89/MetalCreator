import CreatorGraph
import Foundation

/// Image (7d-2, V7): a picture cut into the face, white standing proud (`depth · value`). It is read at
/// `(x, y) = R(−rotation)·(σu·u − offsetU, σv·v − offsetV)` in millimetres, at `(x ÷ width + 0.5, 0.5 − y ÷ height)` in the picture,
/// row 0 at the top along +v. Tiled it repeats (`ImageEdges.tile`); untiled it holds its edge pixels (`.clamp`) under a window that
/// falls from 1 to 0 over one pixel outside the picture, so the cut has no step. An untiled picture on a periodic coordinate
/// wraps into one turn about its offset (`turnU`, `turnV`), and `fits` says whether its footprint, fade included, is shorter than it.
public struct ImagePattern: Hashable, Sendable {
    public let image: GreyImage
    /// Millimetres across the picture, already closed round a periodic face when tiled (`TextureClosure.image`).
    public let width: Double
    /// Radians, counter-clockwise seen from outside the part.
    public let rotation: Double
    public let offsetU: Double
    public let offsetV: Double
    public let tiled: Bool
    public let scaleU: Double
    public let scaleV: Double
    /// Untiled only: the millimetres per turn of a periodic coordinate the picture wraps into; nil when it is open.
    public let turnU: Double?
    public let turnV: Double?

    public init(image: GreyImage, width: Double, rotation: Double, offsetU: Double, offsetV: Double, tiled: Bool,
                scaleU: Double = 1, scaleV: Double = 1, turnU: Double? = nil, turnV: Double? = nil) {
        self.image = image
        self.width = width
        self.rotation = rotation
        self.offsetU = offsetU
        self.offsetV = offsetV
        self.tiled = tiled
        self.scaleU = scaleU
        self.scaleV = scaleV
        self.turnU = turnU
        self.turnV = turnV
    }

    /// `width · image.height / image.width`.
    public var height: Double { width * Double(image.height) / Double(image.width) }

    /// One pixel's size in millimetres.
    public var pixel: Double { width / Double(image.width) }

    /// V7: true when tiled, or when every turn the picture wraps into holds its footprint (the fade included).
    public var fits: Bool {
        if tiled { return true }
        let (c, s) = (abs(cos(rotation)), abs(sin(rotation)))
        let fade = pixel * (c + s)
        let reachU = (width * c + height * s) / 2 + fade
        let reachV = (width * s + height * c) / 2 + fade
        return (turnU.map { 2 * reachU < $0 } ?? true) && (turnV.map { 2 * reachV < $0 } ?? true)
    }

    /// V7's h in 0…1 at the pattern's coordinates `(u, v)` (the chart's, turned by its handedness).
    public func value(u: Double, v: Double) -> Double {
        var x0 = scaleU * u - offsetU
        var y0 = scaleV * v - offsetV
        if !tiled {
            if let turn = turnU { x0 -= turn * (x0 / turn + 0.5).rounded(.down) }
            if let turn = turnV { y0 -= turn * (y0 / turn + 0.5).rounded(.down) }
        }
        let (c, s) = (cos(rotation), sin(rotation))
        let (x, y) = (x0 * c + y0 * s, -x0 * s + y0 * c)
        let (pu, pv) = (x / width + 0.5, 0.5 - y / height)
        if tiled { return image.value(u: pu, v: pv, edges: .tile) }
        let (w, h) = (Double(image.width), Double(image.height))
        let outside = max(0, -pu * w, pu * w - w, -pv * h, pv * h - h)
        return image.value(u: pu, v: pv, edges: .clamp) * max(0, 1 - outside)
    }

    /// `depth · value`.
    public func relief(u: Double, v: Double, depth: Double) -> Double { depth * value(u: u, v: v) }
}
