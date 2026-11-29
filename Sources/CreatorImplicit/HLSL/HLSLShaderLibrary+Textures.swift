/// `ImplicitShaderLibrary.textures`, ported (7d-1): the knurl of a surface texture, added to a shader only when its tree has one.
extension HLSLShaderLibrary {
    static let textures = """
    // The knurl of a surface texture (7d-1): a port of ImplicitShaderLibrary.textures. fract is x - floor(x).
    precise float textureKnurl(int h, int f, float3 p, float depth) {
        int flags = I(h);
        precise float u = bakedChannel(I(h + 1), I(h + 2), p);
        if ((flags & 1) != 0) { u = accAtan2(bakedChannel(I(h + 3), I(h + 4), p), u) * P(f); }
        precise float v = bakedChannel(I(h + 5), I(h + 6), p);
        if ((flags & 2) != 0) { v = accAtan2(bakedChannel(I(h + 7), I(h + 8), p), v) * P(f + 1); }
        precise float mask = bakedChannel(I(h + 9), I(h + 10), p);
        precise float boundary = bakedChannel(I(h + 11), I(h + 12), p);
        precise float pitch = P(f + 2);
        precise float us = P(f + 5) * u, vs = P(f + 6) * v;
        precise float q = us * P(f + 3) - vs * P(f + 4);
        precise float x = q / pitch + 0.5f;
        precise float w = pitch * abs((x - floor(x)) - 0.5f);
        if (I(h + 13) >= 2) {
            precise float q2 = us * P(f + 3) + vs * P(f + 4);
            precise float x2 = q2 / pitch + 0.5f;
            w = min(w, pitch * abs((x2 - floor(x2)) - 0.5f));
        }
        precise float cut = max(0.0f, abs(depth) - w);
        precise float relief = depth < 0.0f ? -cut : cut;
        precise float t = clamp(boundary / P(f + 7), 0.0f, 1.0f);
        precise float fade = t * t * (3.0f - 2.0f * t);
        return mask * fade * relief;
    }
    """
}
