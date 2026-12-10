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

    static let textureVoronoi = """
    precise float2 textureVoronoiSeed(int i, int j, int cu, int cv, float s, U64 start) {
        int wi = cu > 0 ? ((i % cu) + cu) % cu : i;
        int wj = cv > 0 ? ((j % cv) + cv) % cv : j;
        U64 packed = u64Or(u64Shl(u64(0u, asuint(wi) & 0x1FFFFFu), 21u), u64(0u, asuint(wj) & 0x1FFFFFu));
        U64 draw = mix64(u64Add(start, u64Mul(u64Add(packed, u64(0u, 1u)), u64(0x9E3779B9u, 0x7F4A7C15u))));
        precise float jx = float(draw.hi >> 8) / 16777216.0f;
        precise float jy = float(u64Shr(draw, 16u).lo & 0xFFFFFFu) / 16777216.0f;
        return float2((float(i) + 0.5f + 0.8f * (jx - 0.5f)) * s, (float(j) + 0.5f + 0.8f * (jy - 0.5f)) * s);
    }

    precise float textureVoronoiDistance(float2 q, float s, int cu, int cv, U64 start) {
        int ci = int(floor(q.x / s)), cj = int(floor(q.y / s));
        precise float2 seeds[25];
        int nearest = 0;
        precise float least = 3.402823466e+38f;
        for (int a = 0; a < 5; a++) {
            for (int b = 0; b < 5; b++) {
                precise float2 seed = textureVoronoiSeed(ci + a - 2, cj + b - 2, cu, cv, s, start);
                seeds[a * 5 + b] = seed;
                precise float2 d = seed - q;
                precise float d2 = dot(d, d);
                if (d2 < least) { least = d2; nearest = a * 5 + b; }
            }
        }
        precise float2 n = seeds[nearest];
        precise float w = 0.4f * s;
        for (int k = 0; k < 25; k++) {
            if (k == nearest) { continue; }
            precise float2 edge = seeds[k] - n;
            w = min(w, dot((n + seeds[k]) * 0.5f - q, edge) / length(edge));
        }
        return w;
    }

    precise float textureVoronoi(int h, int f, float3 p, float depth) {
        int at = I(h + 14);
        U64 start = u64(asuint(TABLES(at + 1)), asuint(TABLES(at)));
        precise float w = textureVoronoiDistance(textureUV(h, f, p), P(f + 5), I(h + 15), I(h + 16), start);
        return textureWeight(h, f, p) * textureWallRelief(w, depth, P(f + 6), P(f + 7), I(h + 13));
    }
    """

    static let textureImage = """
    precise float textureImage(int h, int f, float3 p, float depth) {
        precise float2 q = textureUV(h, f, p);
        precise float x0 = q.x - P(f + 9);
        precise float y0 = q.y - P(f + 10);
        precise float tu = P(f + 11);
        precise float tv = P(f + 12);
        if (I(h + 16) != 0) {
            if (tu > 0.0f) { x0 = x0 - tu * floor(x0 / tu + 0.5f); }
            if (tv > 0.0f) { y0 = y0 - tv * floor(y0 / tv + 0.5f); }
        }
        precise float x = x0 * P(f + 7) + y0 * P(f + 8);
        precise float y = y0 * P(f + 7) - x0 * P(f + 8);
        precise float pu = x / P(f + 5) + 0.5f;
        precise float pv = 0.5f - y / P(f + 6);
        precise float value = imageValue(h + 13, pu, pv);
        if (I(h + 16) != 0) {
            precise float w = float(I(h + 14));
            precise float ht = float(I(h + 15));
            precise float outside = max(max(0.0f, -pu * w), max(pu * w - w, max(-pv * ht, pv * ht - ht)));
            value = value * max(0.0f, 1.0f - outside);
        }
        return textureWeight(h, f, p) * depth * value;
    }
    """

    static let textureField = """
    precise float textureField(int h, int f, float3 p, float depth, float value) {
        return textureWeight(h, f, p) * depth * clamp(value, 0.0f, 1.0f);
    }
    """
}
