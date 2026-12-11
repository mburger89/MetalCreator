import CreatorGeometry

extension ImplicitSolid {
    /// The solids this one is made from, in order. No `default`: a new case must say what its operands are.
    public var children: [ImplicitSolid] {
        switch self {
        case .sphere, .box, .cylinder, .baked, .isosurface, .tpms, .struts, .voronoi:
            []
        case .moved(let child, _), .offset(let child, _), .shell(let child, _, _), .texture(let child, _):
            [child]
        case .subtract(let children, _, _), .union(let children, _, _), .intersect(let children, _, _):
            children
        }
    }

    /// The settings that vary over space, in order.
    var gradings: [Grading] {
        switch self {
        case .sphere, .box, .cylinder, .moved, .baked:
            []
        case .subtract(_, let blend, _), .union(_, let blend, _), .intersect(_, let blend, _):
            [blend]
        case .offset(_, let distance):
            [distance]
        case .shell(_, let thickness, _):
            [thickness]
        case .isosurface(let grading, _, _, _):
            [grading]
        case .tpms(let lattice):
            [lattice.cells.size, lattice.thickness]
        case .struts(let lattice):
            [lattice.cells.size, lattice.radius]
        case .voronoi(let lattice):
            [lattice.thickness]
        case .texture(_, let layers):
            layers.flatMap { layer in
                if case .field(let grading) = layer.pattern { [layer.depth, grading] } else { [layer.depth] }
            }
        }
    }

    /// How many nodes the tree has (itself and everything under it).
    public var nodeCount: Int { 1 + children.reduce(0) { $0 + $1.nodeCount } }

    /// A rough memory cost (implicit spec §2.1): 64 plus 32 per node, plus the bytes of every baked block table and every field
    /// the settings hold.
    public var estimatedBytes: Int { 64 + 32 * nodeCount + heldBytes }

    private var heldBytes: Int {
        var own = gradings.reduce(0) { $0 + $1.estimatedBytes }
        if case .baked(let blocks, _) = self { own += blocks.estimatedBytes }
        if case .voronoi(let lattice) = self { own += lattice.seeds.estimatedBytes }
        if case .texture(_, let layers) = self {
            own += layers.reduce(0) { $0 + $1.chart.estimatedBytes + $1.pictureBytes }
        }
        own += mappingBytes
        return own + children.reduce(0) { $0 + $1.heldBytes }
    }
}

extension ImplicitSolid {
    /// The memory a lattice's mapping holds: a Face mapping's chart (implicit spec §3.5).
    var mappingBytes: Int {
        let mapping: LatticeMapping
        switch self {
        case .tpms(let lattice): mapping = lattice.mapping
        case .struts(let lattice): mapping = lattice.mapping
        case .voronoi(let lattice): mapping = lattice.mapping
        default: return 0
        }
        if case .face(let map) = mapping { return map.chart.estimatedBytes }
        return 0
    }
}
