/// The `pattern` setting of the Texture node: which pattern is cut. The raw value is what the segmented control stores.
enum TexturePatternChoice: Int, CaseIterable {
    case knurl, hex, voronoi, image, field

    /// The names the segmented control shows, in raw-value order (the node's list, not a copy of it).
    static var options: [String] { TextureNode.patterns }
}
