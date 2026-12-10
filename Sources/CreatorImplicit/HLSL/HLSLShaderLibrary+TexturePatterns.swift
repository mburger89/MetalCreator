/// The 7d-2 pattern pieces in HLSL: ports of `ImplicitShaderLibrary+TexturePatterns`, one for one. Every float is `precise`, and
/// rotation's cosine and sine and the flank's tangent come in as numbers.
extension HLSLShaderLibrary {
    static let textureFrame = """
    // A copy of textureKnurl's reads: textureKnurl is left as 7d-1 wrote it so every knurl digest in MetalSourceDigests stays
    // pinned; edit both together.
    precise float textureWeight(int h, int f, float3 p) {
        precise float mask = bakedChannel(I(h + 9), I(h + 10), p);
        precise float boundary = bakedChannel(I(h + 11), I(h + 12), p);
        precise float t = clamp(boundary / P(f + 2), 0.0f, 1.0f);
        precise float fade = t * t * (3.0f - 2.0f * t);
        return mask * fade;
    }

    precise float2 textureUV(int h, int f, float3 p) {
        int flags = I(h);
        precise float u = bakedChannel(I(h + 1), I(h + 2), p);
        if ((flags & 1) != 0) { u = accAtan2(bakedChannel(I(h + 3), I(h + 4), p), u) * P(f); }
        precise float v = bakedChannel(I(h + 5), I(h + 6), p);
        if ((flags & 2) != 0) { v = accAtan2(bakedChannel(I(h + 7), I(h + 8), p), v) * P(f + 1); }
        return float2(P(f + 3) * u, P(f + 4) * v);
    }
    """

    static let textureWalls = """
    precise float textureWallRelief(float w, float depth, float halfWall, float tanFlank, int cells) {
        precise float m = abs(depth);
        precise float cut = cells != 0 ? tanFlank * (w - halfWall) : m + tanFlank * (halfWall - w);
        precise float held = min(m, max(0.0f, cut));
        return depth < 0.0f ? -held : held;
    }
    """

    static let textureHex = """
    precise float textureHexDistance(float2 q, float s, float c, float sn) {
        precise float px = c * q.x + sn * q.y;
        precise float py = c * q.y - sn * q.x;
        precise float width = 1.7320508075688772f * s;
        precise float a = px / width;
        precise float b = py / s;
        precise float2 first = float2(px - floor(a + 0.5f) * width, py - floor(b + 0.5f) * s);
        precise float2 second = float2(px - (floor(a) + 0.5f) * width, py - (floor(b) + 0.5f) * s);
        precise float2 nearest = dot(first, first) <= dot(second, second) ? first : second;
        precise float ax = abs(nearest.x);
        precise float ay = abs(nearest.y);
        return s * 0.5f - max(ay, 0.8660254037844386f * ax + 0.5f * ay);
    }

    precise float textureHex(int h, int f, float3 p, float depth) {
        precise float w = textureHexDistance(textureUV(h, f, p), P(f + 5), P(f + 6), P(f + 7));
        return textureWeight(h, f, p) * textureWallRelief(w, depth, P(f + 8), P(f + 9), I(h + 13));
    }
    """
}
