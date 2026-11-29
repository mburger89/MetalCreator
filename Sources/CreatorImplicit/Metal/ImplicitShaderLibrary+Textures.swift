/// The knurl of a surface texture in Metal (7d-1), added to a shader only when its tree has a texture, so every other source is what it
/// was. `CPUEvaluation.texture`'s twin.
extension ImplicitShaderLibrary {
    /// `M · S(b′) · K` for one layer. `h` is where the layer's header is in the integers (flags, the slots of the first coordinate's
    /// cosine and sine, the second's, the mask and the boundary, then the families) and `f` where its floats are in the parameters
    /// (the two radii, the pitch, cos and sin of the angle, the two scales and the margin). `fract` is `x - floor(x)`, as on the CPU.
    static let textures = """
    inline float textureKnurl(const thread Env& e, int h, int f, float3 p, float depth) {
        int flags = e.I[h];
        float u = bakedChannel(e, e.I[h + 1], e.I[h + 2], p);
        if ((flags & 1) != 0) { u = precise::atan2(bakedChannel(e, e.I[h + 3], e.I[h + 4], p), u) * e.P[f]; }
        float v = bakedChannel(e, e.I[h + 5], e.I[h + 6], p);
        if ((flags & 2) != 0) { v = precise::atan2(bakedChannel(e, e.I[h + 7], e.I[h + 8], p), v) * e.P[f + 1]; }
        float mask = bakedChannel(e, e.I[h + 9], e.I[h + 10], p);
        float boundary = bakedChannel(e, e.I[h + 11], e.I[h + 12], p);
        float pitch = e.P[f + 2];
        float us = e.P[f + 5] * u, vs = e.P[f + 6] * v;
        float q = us * e.P[f + 3] - vs * e.P[f + 4];
        float x = q / pitch + 0.5;
        float w = pitch * abs((x - floor(x)) - 0.5);
        if (e.I[h + 13] >= 2) {
            float q2 = us * e.P[f + 3] + vs * e.P[f + 4];
            float x2 = q2 / pitch + 0.5;
            w = min(w, pitch * abs((x2 - floor(x2)) - 0.5));
        }
        float cut = max(0.0, abs(depth) - w);
        float relief = depth < 0.0 ? -cut : cut;
        float t = clamp(boundary / e.P[f + 7], 0.0, 1.0);
        float fade = t * t * (3.0 - 2.0 * t);
        return mask * fade * relief;
    }
    """
}
