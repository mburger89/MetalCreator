import CreatorGeometry
import CreatorKernel
import Foundation

extension ImplicitSolid: CustomStringConvertible {
    /// A one-line recipe like `Field.description` (implicit spec §2.1), such as
    /// `intersect(shell(implicit(Bracket), inward 2 mm), sphere(radius 40 mm))`. The inspector shows it; a socket's tooltip shows
    /// `description(limit: 80)`. Numbers are written in `Locale.messages`, millimetres with a "mm".
    public var description: String {
        switch self {
        case .sphere(let radius):
            return "sphere(radius \(Self.mm(radius)))"
        case .box(let half, let cornerRadius):
            let size = [half.x, half.y, half.z].map { ($0 * 2).millimetreText(locale: .messages) }.joined(separator: " × ")
            return "box(\(size) mm" + (cornerRadius > 0 ? ", corner radius \(Self.mm(cornerRadius)))" : ")")
        case .cylinder(let radius, let halfHeight):
            return "cylinder(radius \(Self.mm(radius)), height \(Self.mm(halfHeight * 2)))"
        case .moved(let child, _):
            return "place(\(child.description))"
        case .union(let children, let blend, let continuity):
            return Self.combination("union", children, blend, continuity)
        case .subtract(let children, let blend, let continuity):
            return Self.combination("subtract", children, blend, continuity)
        case .intersect(let children, let blend, let continuity):
            return Self.combination("intersect", children, blend, continuity)
        case .offset(let child, let distance):
            return "offset(\(child.description), \(Self.text(distance)))"
        case .shell(let child, let thickness, let side):
            return "shell(\(child.description), \(side.name.lowercased()) \(Self.text(thickness)))"
        case .baked(_, let label):
            return "implicit(\(label))"
        case .isosurface(let grading, let level, let maxSlope, _):
            return "isosurface(\(grading.field.description), level \(level.millimetreText(locale: .messages)), "
                + "max slope \(maxSlope.millimetreText(locale: .messages)))"
        case .texture(let body, let layers):
            let faces = layers.count == 1 ? "1 face" : "\(layers.count) faces"
            return "texture(\(body.description), \(layers.first.map { Self.patternName($0.pattern) } ?? "no pattern"), \(faces))"
        case .tpms(let lattice):
            return "\(lattice.type.name.lowercased())(cell \(Self.text(lattice.cells.size)), \(lattice.form.name.lowercased()), "
                + "t = \(Self.text(lattice.thickness))\(Self.stretchText(lattice.cells))\(Self.mappingText(lattice.mapping)))"
        case .struts(let lattice):
            let order = lattice.nodeContinuity == .g1 ? "" : ", \(lattice.nodeContinuity.label)"
            let joint = (lattice.blend > 0 ? ", blend \(Self.mm(lattice.blend))" : "") + order
            return "\(lattice.cell.name.lowercased())(cell \(Self.text(lattice.cells.size)), r = \(Self.text(lattice.radius))"
                + "\(joint)\(Self.stretchText(lattice.cells))\(Self.mappingText(lattice.mapping)))"
        case .voronoi(let lattice):
            return "voronoi \(lattice.form.name.lowercased())(\(lattice.seeds.realCount) seeds, "
                + "t = \(Self.text(lattice.thickness))\(Self.mappingText(lattice.mapping)))"
        }
    }

    /// The recipe cut to `limit` characters, ending in "…" when it was cut.
    public func description(limit: Int) -> String {
        let text = description
        guard text.count > limit else { return text }
        return String(text.prefix(max(limit - 1, 0))) + "…"
    }

    private static func combination(_ name: String, _ children: [ImplicitSolid], _ blend: Grading,
                                    _ continuity: BlendContinuity) -> String {
        let inner = children.map(\.description).joined(separator: ", ")
        if let value = blend.constantValue, value == 0 { return "\(name)(\(inner))" }
        let order = continuity == .g1 ? "" : ", \(continuity.label)"
        return "\(name)(\(inner), blend \(text(blend))\(order))"
    }

    /// A setting: a constant in millimetres, else the field's recipe.
    static func text(_ grading: Grading) -> String {
        grading.constantValue.map(mm) ?? grading.field.description
    }

    /// A size in millimetres, with a true minus sign.
    static func mm(_ value: Double) -> String {
        "\(value.millimetreText(locale: .messages).replacing("-", with: "−")) mm"
    }

    /// "knurl diamond", "knurl diagonal", "knurl straight", "hex ridges", "hex cells", "voronoi ridges", "voronoi cells", "image", "image tiled" or "field".
    static func patternName(_ pattern: TexturePattern) -> String {
        switch pattern {
        case .knurl(let knurl):
            if knurl.families >= 2 { return "knurl diamond" }
            return knurl.angle == 0 ? "knurl straight" : "knurl diagonal"
        case .hex(let hex):
            return hex.cells ? "hex cells" : "hex ridges"
        case .voronoi(let voronoi):
            return voronoi.cells ? "voronoi cells" : "voronoi ridges"
        case .image(let image):
            return image.tiled ? "image tiled" : "image"
        case .field:
            return "field"
        }
    }

    /// ", cylindrical" or ", spherical" for a mapped lattice, else nothing.
    static func mappingText(_ mapping: LatticeMapping) -> String {
        switch mapping {
        case .straight: ""
        case .cylindrical: ", cylindrical"
        case .spherical: ", spherical"
        case .face: ", face"
        }
    }

    /// ", stretch x : y : z" for cells that are not cubes, else nothing.
    static func stretchText(_ cells: LatticeCells) -> String {
        let stretch = cells.stretch
        guard abs(stretch.x - 1) > 1e-9 || abs(stretch.y - 1) > 1e-9 || abs(stretch.z - 1) > 1e-9 else { return "" }
        let parts = [stretch.x, stretch.y, stretch.z].map { $0.millimetreText(locale: .messages) }
        return ", stretch " + parts.joined(separator: " : ")
    }
}
