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

    /// Voronoi (V6): the seeds of the 5 × 5 cells round the point's, each one SplitMix64 draw at the cell's packed index (hashed modulo
    /// `cu` and `cv` cells when the coordinate is periodic, 0 when open), and the distance to the nearest cell border capped at 0.4 · size.
    static let textureVoronoi = """
    inline float2 textureVoronoiSeed(int i, int j, int cu, int cv, float s, ulong start) {
        int wi = cu > 0 ? ((i % cu) + cu) % cu : i;
        int wj = cv > 0 ? ((j % cv) + cv) % cv : j;
        ulong packed = (ulong(wi & 0x1FFFFF) << 21) | ulong(wj & 0x1FFFFF);
        ulong draw = mix64(start + (packed + 1) * 0x9E3779B97F4A7C15UL);
        float jx = float(uint((draw >> 40) & 0xFFFFFFUL)) / 16777216.0;
        float jy = float(uint((draw >> 16) & 0xFFFFFFUL)) / 16777216.0;
        return float2((float(i) + 0.5 + 0.8 * (jx - 0.5)) * s, (float(j) + 0.5 + 0.8 * (jy - 0.5)) * s);
    }

    inline float textureVoronoiDistance(float2 q, float s, int cu, int cv, ulong start) {
        int ci = int(floor(q.x / s)), cj = int(floor(q.y / s));
        float2 seeds[25];
        int nearest = 0;
        float least = INFINITY;
        for (int a = 0; a < 5; a++) {
            for (int b = 0; b < 5; b++) {
                float2 seed = textureVoronoiSeed(ci + a - 2, cj + b - 2, cu, cv, s, start);
                seeds[a * 5 + b] = seed;
                float2 d = seed - q;
                float d2 = dot(d, d);
                if (d2 < least) { least = d2; nearest = a * 5 + b; }
            }
        }
        float2 n = seeds[nearest];
        float w = 0.4 * s;
        for (int k = 0; k < 25; k++) {
            if (k == nearest) { continue; }
            float2 edge = seeds[k] - n;
            w = min(w, dot((n + seeds[k]) * 0.5 - q, edge) / length(edge));
        }
        return w;
    }

    inline float textureVoronoi(const thread Env& e, int h, int f, float3 p, float depth) {
        ulong start = ulong(uint(e.tables[e.I[h + 14]])) | (ulong(uint(e.tables[e.I[h + 14] + 1])) << 32);
        float w = textureVoronoiDistance(textureUV(e, h, f, p), e.P[f + 5], e.I[h + 15], e.I[h + 16], start);
        return textureWeight(e, h, f, p) * textureWallRelief(w, depth, e.P[f + 6], e.P[f + 7], e.I[h + 13]);
    }
    """

    /// Image (V7): the picture read at the pattern's (x, y) turned by (c, sn) = (cos r, sin r), wrapped into one turn when the
    /// coordinate is periodic (a turn of 0 is open), with the window that falls over one pixel outside an untiled picture
    /// (`e.I[h + 16]`: 0 tiled, 1 untiled; the same number `imageValue` reads as its edge mode).
    static let textureImage = """
    inline float textureImage(const thread Env& e, int h, int f, float3 p, float depth) {
        float2 q = textureUV(e, h, f, p);
        float x0 = q.x - e.P[f + 9], y0 = q.y - e.P[f + 10];
        float tu = e.P[f + 11], tv = e.P[f + 12];
        if (e.I[h + 16] != 0) {
            if (tu > 0.0) { x0 = x0 - tu * floor(x0 / tu + 0.5); }
            if (tv > 0.0) { y0 = y0 - tv * floor(y0 / tv + 0.5); }
        }
        float x = x0 * e.P[f + 7] + y0 * e.P[f + 8];
        float y = y0 * e.P[f + 7] - x0 * e.P[f + 8];
        float pu = x / e.P[f + 5] + 0.5, pv = 0.5 - y / e.P[f + 6];
        float value = imageValue(e, h + 13, pu, pv);
        if (e.I[h + 16] != 0) {
            float w = float(e.I[h + 14]), ht = float(e.I[h + 15]);
            float outside = max(max(0.0, -pu * w), max(pu * w - w, max(-pv * ht, pv * ht - ht)));
            value = value * max(0.0, 1.0 - outside);
        }
        return textureWeight(e, h, f, p) * depth * value;
    }
    """

    /// Field (V8): the mask and fade times the depth times the field's value held to 0 to 1; `value` is the field at the point.
    static let textureField = """
    inline float textureField(const thread Env& e, int h, int f, float3 p, float depth, float value) {
        return textureWeight(e, h, f, p) * depth * clamp(value, 0.0, 1.0);
    }
    """
}
