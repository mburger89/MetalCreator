/// The 7d-2 pattern pieces in Metal (`TextureLibraryPiece`), each added to a shader only when a layer of its tree calls it.
/// `h` is where a layer's header is in the integers and `f` where its floats are in the parameters: the header's 13 integers, the
/// two radii, the margin and the two scales, then the pattern's own.
extension ImplicitShaderLibrary {
    /// A copy of textureKnurl's reads: textureKnurl is left as 7d-1 wrote it so every knurl digest in MetalSourceDigests stays
    /// pinned; edit both together. `textureWeight` is `M · S(b′)`, and `textureUV` the chart's (u, v) times the scales.
    static let textureFrame = """
    // A copy of textureKnurl's reads: textureKnurl is left as 7d-1 wrote it so every knurl digest in MetalSourceDigests stays
    // pinned; edit both together.
    inline float textureWeight(const thread Env& e, int h, int f, float3 p) {
        float mask = bakedChannel(e, e.I[h + 9], e.I[h + 10], p);
        float boundary = bakedChannel(e, e.I[h + 11], e.I[h + 12], p);
        float t = clamp(boundary / e.P[f + 2], 0.0, 1.0);
        float fade = t * t * (3.0 - 2.0 * t);
        return mask * fade;
    }

    inline float2 textureUV(const thread Env& e, int h, int f, float3 p) {
        int flags = e.I[h];
        float u = bakedChannel(e, e.I[h + 1], e.I[h + 2], p);
        if ((flags & 1) != 0) { u = precise::atan2(bakedChannel(e, e.I[h + 3], e.I[h + 4], p), u) * e.P[f]; }
        float v = bakedChannel(e, e.I[h + 5], e.I[h + 6], p);
        if ((flags & 2) != 0) { v = precise::atan2(bakedChannel(e, e.I[h + 7], e.I[h + 8], p), v) * e.P[f + 1]; }
        return float2(e.P[f + 3] * u, e.P[f + 4] * v);
    }
    """

    /// V3's wall relief: Ridges `sgn(D) · min(|D|, max(0, |D| + t · (wall/2 − w)))`, Cells `sgn(D) · min(|D|, max(0, t · (w − wall/2)))`.
    static let textureWalls = """
    inline float textureWallRelief(float w, float depth, float halfWall, float tanFlank, int cells) {
        float m = abs(depth);
        float cut = cells != 0 ? tanFlank * (w - halfWall) : m + tanFlank * (halfWall - w);
        float held = min(m, max(0.0, cut));
        return depth < 0.0 ? -held : held;
    }
    """

    /// Hex (V4): the distance to the nearest cell border of the hexagons `s` across the flats, the pattern turned by (c, sn) = (cos r, sin r).
    static let textureHex = """
    inline float textureHexDistance(float2 q, float s, float c, float sn) {
        float px = c * q.x + sn * q.y;
        float py = c * q.y - sn * q.x;
        float width = 1.7320508075688772 * s;
        float a = px / width, b = py / s;
        float2 first = float2(px - floor(a + 0.5) * width, py - floor(b + 0.5) * s);
        float2 second = float2(px - (floor(a) + 0.5) * width, py - (floor(b) + 0.5) * s);
        float2 nearest = dot(first, first) <= dot(second, second) ? first : second;
        float ax = abs(nearest.x), ay = abs(nearest.y);
        return s * 0.5 - max(ay, 0.8660254037844386 * ax + 0.5 * ay);
    }

    inline float textureHex(const thread Env& e, int h, int f, float3 p, float depth) {
        float w = textureHexDistance(textureUV(e, h, f, p), e.P[f + 5], e.P[f + 6], e.P[f + 7]);
        return textureWeight(e, h, f, p) * textureWallRelief(w, depth, e.P[f + 8], e.P[f + 9], e.I[h + 13]);
    }
    """
}
