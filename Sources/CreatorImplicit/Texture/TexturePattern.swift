/// The pattern a texture cuts. 7d-2 adds hex, voronoi, image and field.
public enum TexturePattern: Hashable, Sendable {
    case knurl(KnurlPattern)
}
