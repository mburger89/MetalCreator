/// The `knurl` setting of the Texture node: which grooves are cut. The raw value is what the segmented control stores.
enum KnurlForm: Int, CaseIterable {
    /// Grooves along the face's v direction.
    case straight = 0
    /// Grooves at `angle` to v.
    case diagonal = 1
    /// Two families at ±`angle`, leaving raised points.
    case diamond = 2

    /// The names the segmented control shows, in raw-value order.
    static let options = ["Straight", "Diagonal", "Diamond"]

    /// Whether the form has an angle.
    var usesAngle: Bool { self != .straight }

    /// How many groove families the form cuts.
    var families: Int { self == .diamond ? 2 : 1 }
}
