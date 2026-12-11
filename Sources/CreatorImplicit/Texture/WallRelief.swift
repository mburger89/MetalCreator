/// The relief of a wall pattern (Hex, Voronoi), written without a division (V3): `depth · h` with `h` the spec's
/// `clamp((wall/2 + run − w) ÷ run, 0, 1)` and `run = |depth| ÷ tan φ`.
public enum WallRelief {
    /// Ridges: `sgn(D) · min(|D|, max(0, |D| + t · (wall/2 − w)))`. Cells: `sgn(D) · min(|D|, max(0, t · (w − wall/2)))`. 0 at D = 0.
    /// `w` is the distance from the nearest wall's centre line, `t` the flank's tangent. 1-Lipschitz in D and t-Lipschitz in w.
    public static func relief(distance w: Double, depth: Double, wall: Double, tanFlank: Double, cells: Bool) -> Double {
        let magnitude = abs(depth)
        let cut = cells ? tanFlank * (w - wall / 2) : magnitude + tanFlank * (wall / 2 - w)
        let held = min(magnitude, max(0, cut))
        return depth < 0 ? -held : held
    }
}
