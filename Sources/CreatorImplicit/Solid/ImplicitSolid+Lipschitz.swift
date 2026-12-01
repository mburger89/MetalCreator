extension ImplicitSolid {
    /// A constant L ≥ 1 with |f(a) − f(b)| ≤ L · |a − b| (implicit spec §2.1, §3.3). Primitives and moves are exact; a baked
    /// distance has the slope bound of its interpolation (`DistanceBlocks.lipschitz`). A smooth blend takes the largest of its children's plus the blend radius's slope times the continuity's `dipSlope` (the blend term
    /// changes by at most that per unit of k: a quarter for G1). An offset or a shell takes its child's times one plus the slope of its
    /// distance. An isosurface divides the field's slope by `maxSlope`. A texture takes its body's plus the sum of its layers'
    /// terms (`TextureLayer.lipschitz`, R8), because the masks of adjacent faces overlap near shared edges.
    public var lipschitz: Double {
        switch self {
        case .sphere, .box, .cylinder:
            return 1
        case .baked(let blocks, _):
            return blocks.lipschitz
        case .moved(let child, _):
            return child.lipschitz
        case .union(let children, let blend, let continuity), .intersect(let children, let blend, let continuity),
             .subtract(let children, let blend, let continuity):
            return max(1, children.map(\.lipschitz).max() ?? 1) + blend.slope * continuity.dipSlope
        case .offset(let child, let distance):
            return child.lipschitz * (1 + distance.slope)
        case .shell(let child, let thickness, _):
            return child.lipschitz * (1 + thickness.slope)
        case .isosurface(let grading, _, let maxSlope, _):
            return max(1, grading.slope / maxSlope)
        case .texture(let body, let layers):
            return body.lipschitz + layers.reduce(0) { $0 + $1.lipschitz }
        case .tpms(let lattice):
            return lattice.lipschitz
        case .struts(let lattice):
            return lattice.lipschitz
        case .voronoi(let lattice):
            return lattice.lipschitz
        }
    }

    /// How far from the surface the value is the true distance (infinite for an analytic solid). A baked distance is exact within
    /// its band, and an offset or a shell reads the child that far plus its own distance, so they shorten it. Shell and Offset warn
    /// when their distance reaches past it. A texture shortens it by the sum of its layers' largest depths, for the same overlap.
    public var exactReach: Double {
        switch self {
        case .sphere, .box, .cylinder, .isosurface, .tpms, .struts, .voronoi:
            return .infinity
        case .moved(let child, _):
            return child.exactReach
        case .union(let children, _, _), .intersect(let children, _, _), .subtract(let children, _, _):
            return children.map(\.exactReach).min() ?? .infinity
        case .offset(let child, let distance):
            return max(0, child.exactReach - distance.magnitude)
        case .shell(let child, let thickness, _):
            return max(0, child.exactReach - thickness.magnitude)
        case .baked(let blocks, _):
            return blocks.band
        case .texture(let body, let layers):
            return max(0, body.exactReach - layers.reduce(0) { $0 + $1.depth.magnitude })
        }
    }

    /// What a brick plan prunes with: a cell whose centre has `(|f| − slack) ÷ slope` above half its diagonal holds no surface. Everything
    /// but a texture has slack 0 and its own slope (`lipschitz`). A texture's value is its body's less terms that together cut at most the
    /// sum of the layers' depths (`TextureLayer`, R3), so a surface point `q` has `|body(q)| ≤ D`, and a cell centre `c` at most `h` from it
    /// has `|f(c)| ≤ body.lipschitz · h + 2D`: the body's slope and `2D` of slack bound it far tighter than the texture's own slope
    /// (`lipschitz`, R8), which counts the pattern's steepness, though the surface can't leave the body's band. The depth is padded by
    /// 5% for the Float rounding of the baked mask.
    var pruningBound: (slope: Double, slack: Double) {
        guard case .texture(let body, let layers) = self else { return (lipschitz, 0) }
        return (body.lipschitz, 2.1 * layers.reduce(0) { $0 + $1.depth.magnitude })
    }
}
