#include <metal_stdlib>
using namespace metal;

#if defined(SANGUINE_HW_RT) && SANGUINE_HW_RT
#include <metal_raytracing>
using namespace metal::raytracing;
#define SANG_ACCEL_PARAM , primitive_acceleration_structure accel
#define SANG_ACCEL_ARG   , accel
#else
#define SANG_ACCEL_PARAM
#define SANG_ACCEL_ARG
#endif

constant float PI_F = 3.141592653589793f;
constant float INV_PI_F = 0.3183098861837907f;
constant float FILM_IOR_F = 1.9f;
constant float HAZY_F = 0.0026f;
constant float LEAST_F = 0.02f;

struct GpuNode {
    float min_x, min_y, min_z;
    uint first;
    float max_x, max_y, max_z;
    uint count;
};

struct GpuTriGeo {
    float ax, ay, az;
    uint flags;
    float e1x, e1y, e1z;
    uint orig_id;
    float e2x, e2y, e2z;
    float pad;
};

struct GpuTriNorm {
    float n0x, n0y, n0z, sx;
    float n1x, n1y, n1z, sy;
    float n2x, n2y, n2z, sz;
};

struct GpuTriUv {
    float u0, v0, u1, v1;
    float u2, v2, pad0, pad1;
};

struct GpuTriLean {
    float l0x, l0y, l0z, l0w;
    float l1x, l1y, l1z, l1w;
    float l2x, l2y, l2z, l2w;
};

struct GpuTriTint {
    float t0x, t0y, t0z, p0;
    float t1x, t1y, t1z, p1;
    float t2x, t2y, t2z, p2;
};

struct GpuLook {
    float color_x, color_y, color_z, metal;
    float glow_x, glow_y, glow_z, alpha;
    float dense_x, dense_y, dense_z, clear;
    float bright_x, bright_y, bright_z, fade;
    float ior, kept, whole, far_dist;
    float film, bands, sheen, gloss;
    float pat_scale, pat_contrast, coat_v, rim_v;
    float base_x, base_y, base_z, inv_kept;
    float many_x, many_y, many_z, inv_caught;
    uint slide, wrap, pat_kind, flags;
    float mirror[16];
    float edge[16];
};

struct GpuWrapDesc {
    uint look_off, look_w, look_h, grade_base;
    uint bump_off, bump_w, bump_h, has_bump;
    uint surf_off, surf_w, surf_h, has_surf;
};

struct GpuSlideDesc {
    float corner_x, corner_y, corner_z, glows;
    float across_x, across_y, across_z, inv_across_sq;
    float down_x, down_y, down_z, inv_down_sq;
    uint rgb_off, width, height, pad;
};

struct GpuLamp {
    float corner_x, corner_y, corner_z, inv_across_sq;
    float across_x, across_y, across_z, inv_down_sq;
    float down_x, down_y, down_z, pad0;
    float light_x, light_y, light_z, pad1;
    float normal_x, normal_y, normal_z, pad2;
};

struct GpuGlow {
    float toward_x, toward_y, toward_z, edge;
    float light_x, light_y, light_z, pad;
};

struct GpuParams {
    float eye_x, eye_y, eye_z, lens;
    float fwd_x, fwd_y, fwd_z, far_dist;
    float right_x, right_y, right_z, tall;
    float up_x, up_y, up_z, aspect;
    float above_x, above_y, above_z, exposure;
    float below_x, below_y, below_z, floor_z;
    float back_x, back_y, back_z, fade;
    float mid_x, mid_y, mid_z, eps;
    float origin_x, origin_y, origin_z, dx_dz_bound;
    uint width, height, paths, bounces;
    uint seed_lo, seed_hi, lamp_count, glow_count;
    uint flags, chalk_idx, path_start, path_count;
    int sbox_x0, sbox_y0, sbox_x1, sbox_y1;
    float inv_lamp_count;
    uint adaptive, look_count, tri_count;
    uint node_count, wrap_count, slide_count, tex_len;
};

struct GpuTally {
    float light0_x, light0_y, light0_z, paint_sq;
    float light1_x, light1_y, light1_z, facing_sq;
    float grp0_x, grp0_y, grp0_z;
    uint grp_c0;
    float grp1_x, grp1_y, grp1_z;
    uint grp_c1;
    float gmean_x, gmean_y, gmean_z;
    uint grp_k;
    float sq_x, sq_y, sq_z, pad0;
    float paint_x, paint_y, paint_z, pad1;
    float facing_x, facing_y, facing_z, pad2;
    uint count, done_flag, hard_flag, hit_any;
    uint rng_lo, rng_hi, pattern_lo, pattern_hi;
};

struct GpuDot {
    float one_x, one_y, one_z, paint_varies;
    float two_x, two_y, two_z, facing_varies;
    float vary_x, vary_y, vary_z, is_sky;
    float paint_x, paint_y, paint_z, pad0;
    float facing_x, facing_y, facing_z, pad1;
};

// ---------------- Math & Random Helpers ----------------

inline float3 safe_normalize(float3 v) {
    float l2 = dot(v, v);
    return (l2 > 1e-30f) ? (v * rsqrt(l2)) : float3(0.0f);
}

inline float bright_f(float3 c) {
    return 0.2126f * c.x + 0.7152f * c.y + 0.0722f * c.z;
}

inline float srgb_to_linear_u8(uchar b) {
    float c = float(b) * (1.0f / 255.0f);
    return (c <= 0.04045f) ? (c * (1.0f / 12.92f)) : pow((c + 0.055f) * (1.0f / 1.055f), 2.4f);
}

inline float to_display_f(float c) {
    float v = max(c, 0.0f);
    return (v <= 0.0031308f) ? (v * 12.92f) : (1.055f * pow(v, 1.0f / 2.4f) - 0.055f);
}

inline float3 tone_map(float3 c) {
    float least = min(c.x, min(c.y, c.z));
    float off = (least < 0.08f) ? (least - 6.25f * least * least) : 0.04f;
    c -= float3(off);
    float top = max(c.x, max(c.y, c.z));
    const float start = 0.76f;
    if (top < start) return c;
    float d = 1.0f - start;
    float now = 1.0f - d * d / (top + d - start);
    float g = 1.0f - 1.0f / (0.15f * (top - now) + 1.0f);
    return mix(c * (now / top), float3(now), g);
}

inline void frame_of(float3 n, thread float3& tx, thread float3& ty) {
    float s = (n.z >= 0.0f) ? 1.0f : -1.0f;
    float a = -1.0f / (s + n.z);
    float b = n.x * n.y * a;
    tx = float3(1.0f + s * n.x * n.x * a, s * b, -s * n.x);
    ty = float3(b, s + n.y * n.y * a, -n.y);
}

// ---------------- SplitMix64 + Burley Sobol Dice ----------------

struct Dice {
    ulong s;
    ulong pixel;
    ulong path;
    ulong path_rev;
    ulong pairs;
};

inline ulong dice_seed(ulong a, ulong b) {
    ulong h = (a * 0x9E3779B97F4A7C15ULL) ^ (b * 0xD6E8FEB86659FD93ULL + 0x632BE59BD9B4E019ULL);
    h = (h ^ (h >> 30)) * 0xBF58476D1CE4E5B9ULL;
    h = (h ^ (h >> 27)) * 0x94D049BB133111EBULL;
    return h ^ (h >> 31);
}

inline ulong dice_whole(thread Dice& d) {
    d.s += 0x9E3779B97F4A7C15ULL;
    ulong z = d.s;
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}

inline float dice_roll(thread Dice& d) {
    // 24-bit uniform [0, 1) matching float mantissa without rounding to 1.0.
    return float(dice_whole(d) >> 40) * (1.0f / 16777216.0f);
}

inline ulong turned32(ulong x) {
    x = ((x & 0x55555555ULL) << 1) | ((x >> 1) & 0x55555555ULL);
    x = ((x & 0x33333333ULL) << 2) | ((x >> 2) & 0x33333333ULL);
    x = ((x & 0x0F0F0F0FULL) << 4) | ((x >> 4) & 0x0F0F0F0FULL);
    x = ((x & 0x00FF00FFULL) << 8) | ((x >> 8) & 0x00FF00FFULL);
    return ((x & 0xFFFFULL) << 16) | ((x >> 16) & 0xFFFFULL);
}

inline ulong shuffled32(ulong x, ulong by) {
    x = x ^ (x * 0x3D20ADEAULL);
    x = (x + by) * ((by >> 16) | 1ULL);
    x = x ^ (x * 0x05526C56ULL);
    x = x ^ (x * 0x53A22864ULL);
    return x & 0xFFFFFFFFULL;
}

inline float2 dice_pair_fast(thread Dice& d) {
    return float2(dice_roll(d), dice_roll(d));
}

inline float2 dice_pair(thread Dice& d) {
    Dice own;
    own.s = dice_seed(d.pixel, 2ULL * d.pairs + (d.path & 1ULL) + 1ULL);
    own.pixel = 0; own.path = 0; own.path_rev = 0; own.pairs = 0;
    d.pairs += 1;
    ulong order = dice_whole(own);
    ulong sides = dice_whole(own);
    ulong n = turned32(shuffled32(d.path_rev, order & 0xFFFFFFFFULL));
    ulong across = n;
    across = across ^ ((across >> 16) & 0x0000FFFFULL);
    across = across ^ ((across >> 8) & 0x00FF00FFULL);
    across = across ^ ((across >> 4) & 0x0F0F0F0FULL);
    across = across ^ ((across >> 2) & 0x33333333ULL);
    across = across ^ ((across >> 1) & 0x55555555ULL);
    const float inv32 = 1.0f / 4294967296.0f;
    float u = float(turned32(shuffled32(n, sides & 0xFFFFFFFFULL))) * inv32;
    float v = float(turned32(shuffled32(across, sides >> 32))) * inv32;
    return float2(min(u, 0.99999994f), min(v, 0.99999994f));
}

// ---------------- Perlin 3D Noise (Exact SplitMix64 Match) ----------------

inline ulong scramble64(ulong x) {
    ulong z = x + 0x9E3779B97F4A7C15ULL;
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}

inline float pull_grad(long x, long y, long z, ulong seed, float3 d) {
    ulong h = scramble64(seed ^ 0x243F6A8885A308D3ULL ^ ulong(x));
    h = scramble64(h ^ (ulong(y) * 0x9E3779B97F4A7C15ULL));
    h = scramble64(h ^ (ulong(z) * 0xBF58476D1CE4E5B9ULL));
    switch (uint(h & 15ULL)) {
        case 0: case 12: return d.x + d.y;
        case 1: case 13: return -d.x + d.y;
        case 2: return d.x - d.y;
        case 3: return -d.x - d.y;
        case 4: return d.x + d.z;
        case 5: return -d.x + d.z;
        case 6: return d.x - d.z;
        case 7: return -d.x - d.z;
        case 8: return d.y + d.z;
        case 9: case 14: return -d.y + d.z;
        case 10: return d.y - d.z;
        default: return -d.y - d.z;
    }
}

inline float ease5(float t) {
    return t * t * t * (t * (t * 6.0f - 15.0f) + 10.0f);
}

inline float noise3_f(float x, float y, float z, ulong seed) {
    float3 p = float3(x + 0.31415927f, y + 0.27182818f, z + 0.16180340f);
    float3 cell = floor(p);
    if (!(max(abs(cell.x), max(abs(cell.y), abs(cell.z))) < 1e15f)) return 0.5f;
    long ix = long(cell.x), iy = long(cell.y), iz = long(cell.z);
    float3 d = p - cell;
    float u = ease5(d.x), v = ease5(d.y), w = ease5(d.z);

    float a00 = pull_grad(ix, iy, iz, seed, d);
    float r00 = a00 + u * (pull_grad(ix + 1, iy, iz, seed, float3(d.x - 1.0f, d.y, d.z)) - a00);
    float a10 = pull_grad(ix, iy + 1, iz, seed, float3(d.x, d.y - 1.0f, d.z));
    float r10 = a10 + u * (pull_grad(ix + 1, iy + 1, iz, seed, float3(d.x - 1.0f, d.y - 1.0f, d.z)) - a10);
    float near_v = r00 + v * (r10 - r00);

    float a01 = pull_grad(ix, iy, iz + 1, seed, float3(d.x, d.y, d.z - 1.0f));
    float r01 = a01 + u * (pull_grad(ix + 1, iy, iz + 1, seed, float3(d.x - 1.0f, d.y, d.z - 1.0f)) - a01);
    float a11 = pull_grad(ix, iy + 1, iz + 1, seed, float3(d.x, d.y - 1.0f, d.z - 1.0f));
    float r11 = a11 + u * (pull_grad(ix + 1, iy + 1, iz + 1, seed, float3(d.x - 1.0f, d.y - 1.0f, d.z - 1.0f)) - a11);
    float far_v = r01 + v * (r11 - r01);

    return clamp(0.5f + 0.5f * (near_v + w * (far_v - near_v)), 0.0f, 1.0f);
}

// ---------------- Material / BSDF Helpers ----------------

inline float3 look_color(thread const GpuLook& l) { return float3(l.color_x, l.color_y, l.color_z); }
inline float3 look_glow(thread const GpuLook& l) { return float3(l.glow_x, l.glow_y, l.glow_z); }
inline float3 look_dense(thread const GpuLook& l) { return float3(l.dense_x, l.dense_y, l.dense_z); }
inline float3 look_bright(thread const GpuLook& l) { return float3(l.bright_x, l.bright_y, l.bright_z); }
inline float3 look_base(thread const GpuLook& l) { return float3(l.base_x, l.base_y, l.base_z); }
inline float3 look_many_mix(thread const GpuLook& l) { return float3(l.many_x, l.many_y, l.many_z); }
inline bool look_soaks(thread const GpuLook& l) { return (l.flags & 1u) != 0u; }
inline bool look_frosted(thread const GpuLook& l) { return (l.flags & 2u) != 0u; }

inline float many_one(float f, float rim, float whole) {
    float a = f + (rim - f) * (1.0f / 21.0f);
    return a * a * whole / (1.0f - a * (1.0f - whole));
}

inline void look_refresh(thread GpuLook& l) {
    float r = (l.ior - 1.0f) / (l.ior + 1.0f);
    float coat_v = r * r * l.gloss;
    float rim_v = l.gloss + (1.0f - l.gloss) * l.metal;
    float3 col = look_color(l);
    float3 base_v = mix(float3(coat_v), col, l.metal);
    float3 m_coat = float3(many_one(coat_v, l.gloss, l.whole));
    float3 m_col = float3(many_one(col.x, 1.0f, l.whole), many_one(col.y, 1.0f, l.whole), many_one(col.z, 1.0f, l.whole));
    float3 many_mix = mix(m_coat, m_col, l.metal);
    l.coat_v = coat_v;
    l.rim_v = rim_v;
    l.base_x = base_v.x; l.base_y = base_v.y; l.base_z = base_v.z;
    l.many_x = many_mix.x; l.many_y = many_mix.y; l.many_z = many_mix.z;
}

inline void recolor_chan(float c_in, float top, float far_d, thread float& dense_out, thread float& bright_out) {
    float c = clamp(c_in, 0.0f, 0.98f);
    bright_out = 1.0f - exp(c * (-5.09406f + c * (2.61188f - c * 4.31805f)));
    float s = 1.9f - c + 3.5f * (c - 0.8f) * (c - 0.8f);
    float reach = far_d * pow(max(c / max(top, 1e-6f), 0.02f), 1.6f);
    dense_out = 1.0f / (reach * s);
}

inline void look_recolored(thread GpuLook& l) {
    float top = max(l.color_x, max(l.color_y, l.color_z));
    recolor_chan(l.color_x, top, l.far_dist, l.dense_x, l.bright_x);
    recolor_chan(l.color_y, top, l.far_dist, l.dense_y, l.bright_y);
    recolor_chan(l.color_z, top, l.far_dist, l.dense_z, l.bright_z);
}

inline void look_tint(thread GpuLook& l, float3 by) {
    if (by.x == 1.0f && by.y == 1.0f && by.z == 1.0f) return;
    l.color_x *= by.x; l.color_y *= by.y; l.color_z *= by.z;
    look_refresh(l);
    if (look_soaks(l)) look_recolored(l);
}

inline float thrown_back_f(float c_in, float ratio) {
    float c = clamp(c_in, 0.0f, 1.0f);
    float k = 1.0f - ratio * ratio * (1.0f - c * c);
    if (k <= 0.0f) return 1.0f;
    float on = sqrt(k);
    float a = (ratio * c - on) / (ratio * c + on);
    float b = (c - ratio * on) / (c + ratio * on);
    return 0.5f * (a * a + b * b);
}

inline float film_wave(float a0, float b0, float a1, float b1, float path, float wave) {
    float turn = 2.0f * PI_F * path / wave;
    float clr = 0.07f * turn;
    float meet = 2.0f * cos(turn) * exp(-0.5f * clr * clr);
    float s0 = (a0 * a0 + b0 * b0 + a0 * b0 * meet) / (1.0f + a0 * a0 * b0 * b0 + a0 * b0 * meet);
    float s1 = (a1 * a1 + b1 * b1 + a1 * b1 * meet) / (1.0f + a1 * a1 * b1 * b1 + a1 * b1 * meet);
    return 0.5f * (s0 + s1);
}

inline float3 look_glint(thread const GpuLook& l, float c_in, float ratio) {
    float plain = thrown_back_f(c_in, ratio);
    if (plain >= 1.0f) return float3(1.0f);
    if (l.film <= 0.0f || l.sheen <= 0.0f) return float3(plain * l.gloss);
    float c = clamp(c_in, 0.0f, 1.0f);
    float out = (ratio > 1.0f) ? sqrt(max(1.0f - ratio * ratio * (1.0f - c * c), 0.0f)) : c;
    float coat = sqrt(max(1.0f - (1.0f - out * out) / (FILM_IOR_F * FILM_IOR_F), 0.0f));
    float glass = sqrt(max(1.0f - (1.0f - out * out) / (l.ior * l.ior), 0.0f));
    float a0 = (out - FILM_IOR_F * coat) / (out + FILM_IOR_F * coat);
    float b0 = (FILM_IOR_F * coat - l.ior * glass) / (FILM_IOR_F * coat + l.ior * glass);
    float a1 = (FILM_IOR_F * out - coat) / (FILM_IOR_F * out + coat);
    float b1 = (l.ior * coat - FILM_IOR_F * glass) / (l.ior * coat + FILM_IOR_F * glass);
    float path = 2.0f * FILM_IOR_F * l.film * coat;
    float3 irid = float3(
        film_wave(a0, b0, a1, b1, path, 610.0f),
        film_wave(a0, b0, a1, b1, path, 545.0f),
        film_wave(a0, b0, a1, b1, path, 460.0f)
    );
    return mix(float3(plain), irid, l.sheen) * l.gloss;
}

inline float3 look_stain(thread const GpuLook& l) {
    return float3(sqrt(max(l.color_x, 0.0f)), sqrt(max(l.color_y, 0.0f)), sqrt(max(l.color_z, 0.0f)));
}

inline float3 upright_f(float3 d, float3 side) {
    float c = dot(d, side);
    return (c < 1e-6f) ? safe_normalize(d + side * (1e-6f - 2.0f * min(c, 0.0f))) : d;
}

inline float spread_of(float3 h, float a2) {
    float k = h.z * h.z * (a2 - 1.0f) + 1.0f;
    return a2 / (PI_F * k * k);
}

inline float shade_one(float3 v, float a) {
    float a2 = a * a;
    return 2.0f * v.z / (v.z + sqrt(a2 + (1.0f - a2) * v.z * v.z));
}

inline float3 mirror_part(float3 f0, float rim, float c) {
    float m = 1.0f - clamp(c, 0.0f, 1.0f);
    float m2 = m * m;
    float k = m2 * m2 * m;
    return f0 + (float3(rim) - f0) * k;
}

inline float2 look_table_at(thread const GpuLook& l, float c) {
    float at = sqrt(clamp(c, 0.0f, 1.0f)) * 15.0f;
    uint i = min(uint(at), 14u);
    float f = at - float(i);
    return float2(l.mirror[i] + (l.mirror[i + 1] - l.mirror[i]) * f,
                  l.edge[i] + (l.edge[i + 1] - l.edge[i]) * f);
}

inline float look_thrown_scalar(thread const GpuLook& l, float f0, float rim, float c) {
    float2 tb = look_table_at(l, c);
    return f0 * tb.x + rim * tb.y;
}

inline float3 look_thrown(thread const GpuLook& l, float3 f0, float rim, float c) {
    float2 tb = look_table_at(l, c);
    return f0 * tb.x + float3(rim * tb.y);
}

struct ViewCache {
    float a2;
    float gv_over_4vz;
    float caught_v;
    float flat_v;
    float share;
    float share_gv_4vz;
    float diff_pdf;
};

inline ViewCache look_view_cache(thread const GpuLook& l, float3 v) {
    ViewCache vc;
    vc.a2 = l.alpha * l.alpha;
    float gv = (v.z > 0.0f) ? (2.0f * v.z / (v.z + sqrt(vc.a2 + (1.0f - vc.a2) * v.z * v.z))) : 0.0f;
    vc.gv_over_4vz = (v.z > 0.0f) ? (gv / (4.0f * v.z)) : 0.0f;
    float2 tb = look_table_at(l, v.z);
    vc.caught_v = (1.0f - (tb.x + tb.y)) * l.inv_caught;
    float through_v = (1.0f - (l.coat_v * tb.x + l.gloss * tb.y)) * l.inv_kept;
    vc.flat_v = (1.0f - l.metal) * through_v * INV_PI_F;
    float ed_r = l.rim_v * tb.y;
    float s = bright_f(look_base(l) * tb.x + float3(ed_r));
    float d = bright_f(look_color(l)) * (1.0f - l.metal) * (1.0f - s);
    if (s + d <= 0.0f) {
        vc.share = 1.0f;
    } else {
        float lo = (l.metal >= 1.0f) ? 1.0f : 0.1f;
        float hi = (d <= 0.0f) ? 1.0f : 0.95f;
        vc.share = clamp(s / (s + d), lo, hi);
    }
    vc.share_gv_4vz = vc.share * vc.gv_over_4vz;
    vc.diff_pdf = (1.0f - vc.share) * INV_PI_F;
    return vc;
}

inline float3 look_sends_cached(thread const GpuLook& l, thread const ViewCache& vc, float3 v, float3 iv, thread float& odds_out) {
    if (iv.z <= 0.0f || v.z <= 0.0f) { odds_out = 0.0f; return float3(0.0f); }
    float3 h = safe_normalize(v + iv);
    float d = spread_of(h, vc.a2);
    if (look_frosted(l)) {
        float odds = d * vc.gv_over_4vz;
        odds_out = odds;
        return look_glint(l, dot(v, h), 1.0f / l.ior) * odds;
    }
    float gi = 2.0f * iv.z / (iv.z + sqrt(vc.a2 + (1.0f - vc.a2) * iv.z * iv.z));
    float3 f = mirror_part(look_base(l), l.rim_v, dot(v, h));
    float one = d * vc.gv_over_4vz * gi;
    float2 tbi = look_table_at(l, iv.z);
    float caught = vc.caught_v * (1.0f - (tbi.x + tbi.y));
    float3 shiny = f * one + look_many_mix(l) * (caught * iv.z);
    if (look_soaks(l)) {
        odds_out = d * vc.share_gv_4vz;
        return shiny;
    }
    float flat_k = vc.flat_v * (1.0f - (l.coat_v * tbi.x + l.gloss * tbi.y)) * iv.z;
    odds_out = d * vc.share_gv_4vz + vc.diff_pdf * iv.z;
    return shiny + look_color(l) * flat_k;
}

inline float3 look_facet(thread const GpuLook& l, float3 v, float a, float b) {
    float3 w = safe_normalize(float3(l.alpha * v.x, l.alpha * v.y, v.z));
    float len2 = w.x * w.x + w.y * w.y;
    float3 t1 = (len2 > 0.0f) ? (float3(-w.y, w.x, 0.0f) * rsqrt(len2)) : float3(1.0f, 0.0f, 0.0f);
    float3 t2 = cross(w, t1);
    float r = sqrt(max(a, 0.0f));
    float phi = 2.0f * PI_F * b;
    float p1 = r * cos(phi);
    float s = 0.5f * (1.0f + w.z);
    float p2 = (1.0f - s) * sqrt(max(1.0f - p1 * p1, 0.0f)) + s * r * sin(phi);
    float3 n = t1 * p1 + t2 * p2 + w * sqrt(max(1.0f - p1 * p1 - p2 * p2, 0.0f));
    return safe_normalize(float3(l.alpha * n.x, l.alpha * n.y, max(n.z, 1e-9f)));
}

inline float3 spray_dir(float a, float b) {
    float r = sqrt(max(a, 0.0f));
    float phi = 2.0f * PI_F * b;
    return float3(r * cos(phi), r * sin(phi), sqrt(max(1.0f - a, 0.0f)));
}

inline float3 any_way_dir(float a, float b) {
    float z = 1.0f - 2.0f * a;
    float r = sqrt(max(1.0f - z * z, 0.0f));
    float phi = 2.0f * PI_F * b;
    return float3(r * cos(phi), r * sin(phi), z);
}

inline bool look_bounce_cached(thread const GpuLook& l, thread const ViewCache& vc, float3 v, bool fast_rng, thread Dice& dice, thread float3& out_dir) {
    float2 ab = fast_rng ? dice_pair_fast(dice) : dice_pair(dice);
    if (dice_roll(dice) < vc.share) {
        float3 h = look_facet(l, v, ab.x, ab.y);
        out_dir = h * (2.0f * dot(v, h)) - v;
        return true;
    }
    if (look_soaks(l)) return false;
    out_dir = spray_dir(ab.x, ab.y);
    return true;
}

inline float look_let_in(thread const GpuLook& l, float c) {
    return (1.0f - look_thrown_scalar(l, l.coat_v, l.gloss, c)) * (1.0f - l.metal);
}

// ---------------- Procedural Patterns (All 8, Exact CPU Parity) ----------------

inline float frac_f(float x) { return x - floor(x); }

inline void triplanar_basis(float3 p, float3 n, float3 side, float scale,
                            thread float& u, thread float& v, thread float3& tu, thread float3& tv) {
    float inv = 1.0f / max(scale, 1e-6f);
    float ax = abs(side.x), ay = abs(side.y), az = abs(side.z);
    float3 raw_u, raw_v;
    if (az >= ax && az >= ay) {
        u = p.x * inv; v = p.y * inv;
        raw_u = float3(1.0f, 0.0f, 0.0f); raw_v = float3(0.0f, 1.0f, 0.0f);
    } else if (ay >= ax) {
        u = p.x * inv; v = p.z * inv;
        raw_u = float3(1.0f, 0.0f, 0.0f); raw_v = float3(0.0f, 0.0f, 1.0f);
    } else {
        u = p.y * inv; v = p.z * inv;
        raw_u = float3(0.0f, 1.0f, 0.0f); raw_v = float3(0.0f, 0.0f, 1.0f);
    }
    float3 t = raw_u - n * dot(raw_u, n);
    if (dot(t, t) > 1e-8f) {
        tu = safe_normalize(t);
    } else {
        float3 f0, f1;
        frame_of(n, f0, f1);
        tu = f0;
    }
    tv = safe_normalize(cross(n, tu));
    if (dot(tv, raw_v) < 0.0f) tv = -tv;
}

inline void hex_border_dist(float u, float v, thread float& dist_out, thread float& dx_out, thread float& dy_out) {
    const float row_h = 0.8660254037844386f;
    int ix = int(floor(u));
    int iy = int(floor(v / row_h));
    float best_d2 = 1e18f;
    float best_dx = 0.0f, best_dy = 0.0f;
    for (int oy = -1; oy <= 1; ++oy) {
        int ry = iy + oy;
        float shift = ((ry & 1) != 0) ? 0.5f : 0.0f;
        float cy = float(ry) * row_h;
        for (int ox = -1; ox <= 1; ++ox) {
            float cx = float(ix + ox) + shift;
            float dx = u - cx;
            float dy = v - cy;
            float d2 = dx * dx + dy * dy;
            if (d2 < best_d2) { best_d2 = d2; best_dx = dx; best_dy = dy; }
        }
    }
    float ax = abs(best_dx), ay = abs(best_dy);
    float r = max(ax, 0.5f * ax + 0.8660254037844386f * ay);
    dist_out = max(0.5f - r, 0.0f);
    dx_out = best_dx;
    dy_out = best_dy;
}

inline void apply_pattern(thread GpuLook& look, float3 wp, thread float3& n, float3 side) {
    if (look.pat_kind == 0u || look.pat_contrast <= 1e-4f) return;
    float c = clamp(look.pat_contrast, 0.0f, 1.0f);
    float u, v;
    float3 tu, tv;
    triplanar_basis(wp, n, side, look.pat_scale, u, v, tu, tv);
    float col_mul = 1.0f;
    float col_lift = 0.0f;
    float alpha_mul = 1.0f;
    float bump_u = 0.0f;
    float bump_v = 0.0f;

    switch (look.pat_kind) {
        case 1u: {
            float wu = u * 1.4f, wv = v * 1.4f;
            int ix = int(floor(wu)), iy = int(floor(wv));
            float fu = frac_f(wu), fv = frac_f(wv);
            int m = ((ix + iy) % 4 + 4) % 4;
            bool warp = m < 2;
            float across = warp ? fu : fv;
            float along = warp ? fv : fu;
            float arch = sin(PI_F * across);
            float arch2 = arch * arch;
            float edge_taper = 0.88f + 0.12f * sin(PI_F * along);
            float crown = arch2 * edge_taper;
            float slope = PI_F * cos(PI_F * across) * 0.26f * c;
            if (warp) {
                col_mul = 1.0f + c * (0.75f * crown - 0.28f);
                col_lift = 0.068f * c * crown;
                alpha_mul = 1.0f - 0.48f * c * crown;
                bump_u = slope;
                bump_v = 0.34f * c;
            } else {
                col_mul = 1.0f + c * (0.20f * crown - 0.56f);
                col_lift = 0.004f * c * crown;
                alpha_mul = 1.0f + 0.55f * c * (1.0f - 0.5f * crown);
                bump_v = slope;
                bump_u = -0.34f * c;
            }
            break;
        }
        case 2u: {
            float s1 = noise3_f(u * 0.14f, v * 12.0f, (wp.x + wp.y + wp.z) * 0.04f, 11ULL) - 0.5f;
            float s2 = noise3_f(u * 0.36f, v * 28.0f, 1.7f, 23ULL) - 0.5f;
            float streak = 0.65f * s1 + 0.35f * s2;
            col_mul = 1.0f + c * 1.15f * streak;
            col_lift = 0.036f * c * max(streak, 0.0f);
            alpha_mul = 1.0f + c * 0.95f * streak;
            bump_v = c * 0.58f * streak;
            break;
        }
        case 3u: {
            float a = frac_f(u + v) - 0.5f;
            float b = frac_f(u - v) - 0.5f;
            float h = max(1.0f - 2.0f * (abs(a) + abs(b)), 0.0f);
            col_mul = 1.0f + c * (0.60f * h - 0.38f);
            col_lift = 0.016f * c * h;
            alpha_mul = 1.0f + c * (0.50f * (1.0f - h) - 0.20f);
            float sx = (a >= 0.0f) ? 1.0f : -1.0f;
            float sy = (b >= 0.0f) ? 1.0f : -1.0f;
            float k = (h > 0.05f) ? (0.40f * c) : 0.0f;
            bump_u = k * (sx + sy) * 0.707f;
            bump_v = k * (sx - sy) * 0.707f;
            break;
        }
        case 4u: {
            float fu = frac_f(u), fv = frac_f(v);
            bool bar = fu < 0.14f || fu > 0.86f || fv < 0.14f || fv > 0.86f;
            if (bar) {
                col_mul = 1.0f + 0.28f * c;
                col_lift = 0.018f * c;
                alpha_mul = 1.0f - 0.28f * c;
            } else {
                col_mul = max(1.0f - 0.94f * c, 0.02f);
                alpha_mul = 1.0f + 0.75f * c;
                if (fu < 0.21f || fu > 0.79f || fv < 0.21f || fv > 0.79f) {
                    bump_u = (fu - 0.5f) * 0.60f * c;
                    bump_v = (fv - 0.5f) * 0.60f * c;
                }
            }
            break;
        }
        case 5u: {
            float d, dx, dy;
            hex_border_dist(u, v, d, dx, dy);
            const float wall = 0.09f;
            if (d < wall) {
                col_mul = 1.0f + 0.26f * c;
                col_lift = 0.020f * c;
                alpha_mul = 1.0f - 0.24f * c;
            } else {
                float depth = clamp((d - wall) / 0.06f, 0.0f, 1.0f);
                col_mul = max(1.0f - 0.94f * c * depth, 0.02f);
                alpha_mul = 1.0f + 0.65f * c * depth;
                if (depth < 0.99f) {
                    float len = max(sqrt(dx * dx + dy * dy), 1e-6f);
                    bump_u = (dx / len) * 0.55f * c;
                    bump_v = (dy / len) * 0.55f * c;
                }
            }
            break;
        }
        case 6u: {
            float inv = 1.0f / max(look.pat_scale, 1e-6f);
            float3 q = wp * inv;
            float warp = 1.6f * noise3_f(q.x * 0.24f, q.y * 0.24f, q.z * 0.08f, 31ULL)
                       + 0.42f * noise3_f(q.x * 0.95f, q.y * 0.95f, q.z * 0.28f, 47ULL)
                       + 0.15f * noise3_f(q.x * 2.4f, q.y * 2.4f, q.z * 0.6f, 59ULL);
            float r = sqrt((q.x + 1.3f) * (q.x + 1.3f) + (q.y - 0.7f) * (q.y - 0.7f)) * 1.25f + warp;
            float ring = 0.5f + 0.5f * sin(2.0f * PI_F * r);
            float band = pow(max(ring, 0.0f), 1.75f);
            float fibers = noise3_f(u * 14.0f, v * 1.6f, q.z * 0.5f, 71ULL) - 0.5f;
            float pores = noise3_f(u * 34.0f, v * 4.2f, q.z * 1.1f, 83ULL) - 0.5f;
            col_mul = 1.0f + c * (0.24f - 0.64f * band + 0.42f * fibers + 0.18f * pores);
            col_lift = 0.024f * c * (1.0f - band);
            alpha_mul = 1.0f + c * (0.35f * band + 0.25f * fibers - 0.12f);
            bump_u = c * (0.14f * cos(2.0f * PI_F * r) + 0.24f * fibers);
            bump_v = c * 0.10f * pores;
            break;
        }
        case 7u: {
            float fu_t = u * 2.0f, fv_t = v * 2.0f;
            int ix = int(floor(fu_t)), iy = int(floor(fv_t));
            float fu = frac_f(fu_t), fv = frac_f(fv_t);
            bool warp = ((ix + iy) & 1) == 0;
            float across = warp ? fu : fv;
            float along = warp ? fv : fu;
            float arch = sin(PI_F * across);
            float crown = arch * arch * (0.85f + 0.15f * sin(PI_F * along));
            col_mul = 1.0f + c * (0.62f * crown - 0.36f + (warp ? 0.10f : -0.10f));
            col_lift = 0.018f * c * crown;
            alpha_mul = 1.0f + c * 0.35f * (1.0f - crown);
            float slope = 0.38f * c * cos(PI_F * across);
            if (warp) bump_u = slope; else bump_v = slope;
            break;
        }
        case 8u: {
            float inv = 1.0f / max(look.pat_scale, 1e-6f);
            float3 q = wp * inv;
            float n1 = noise3_f(q.x * 1.6f, q.y * 1.6f, q.z * 1.6f, 5ULL) - 0.5f;
            float n2 = noise3_f(q.x * 3.8f, q.y * 3.8f, q.z * 3.8f, 19ULL) - 0.5f;
            float n3 = noise3_f(q.x * 8.4f, q.y * 8.4f, q.z * 8.4f, 41ULL) - 0.5f;
            float g = 0.48f * n1 + 0.34f * n2 + 0.18f * n3;
            col_mul = 1.0f + c * 1.35f * g;
            col_lift = 0.044f * c * max(g, 0.0f);
            alpha_mul = 1.0f + c * 1.05f * g;
            bump_u = c * 0.65f * n2;
            bump_v = c * 0.65f * n3;
            break;
        }
        default: return;
    }

    look.color_x = clamp(look.color_x * col_mul + col_lift, 0.0f, 0.98f);
    look.color_y = clamp(look.color_y * col_mul + col_lift, 0.0f, 0.98f);
    look.color_z = clamp(look.color_z * col_mul + col_lift, 0.0f, 0.98f);
    look.alpha = clamp(look.alpha * alpha_mul, 0.0009f, 1.0f);
    look_refresh(look);
    if (look_soaks(look)) look_recolored(look);

    float3 next_n = safe_normalize(n + tu * bump_u + tv * bump_v);
    float nd = dot(next_n, side);
    if (nd < 0.05f) next_n = safe_normalize(next_n + side * (0.05f - nd));
    n = next_n;
}

// ---------------- Texture Sampling ----------------

inline float3 sample_spot_linear(device const uchar* tex, uint off, uint w, uint h, float x, float y) {
    float x0 = max(floor(x), 0.0f);
    float y0 = max(floor(y), 0.0f);
    float fx = clamp(x - x0, 0.0f, 1.0f);
    float fy = clamp(y - y0, 0.0f, 1.0f);
    uint i0 = min(uint(x0), w - 1u);
    uint j0 = min(uint(y0), h - 1u);
    uint i1 = min(i0 + 1u, w - 1u);
    uint j1 = min(j0 + 1u, h - 1u);
    float w00 = (1.0f - fx) * (1.0f - fy);
    float w10 = fx * (1.0f - fy);
    float w01 = (1.0f - fx) * fy;
    float w11 = fx * fy;
    uint a00 = off + (j0 * w + i0) * 3u;
    uint a10 = off + (j0 * w + i1) * 3u;
    uint a01 = off + (j1 * w + i0) * 3u;
    uint a11 = off + (j1 * w + i1) * 3u;
    return float3(
        srgb_to_linear_u8(tex[a00]) * w00 + srgb_to_linear_u8(tex[a10]) * w10 + srgb_to_linear_u8(tex[a01]) * w01 + srgb_to_linear_u8(tex[a11]) * w11,
        srgb_to_linear_u8(tex[a00 + 1u]) * w00 + srgb_to_linear_u8(tex[a10 + 1u]) * w10 + srgb_to_linear_u8(tex[a01 + 1u]) * w01 + srgb_to_linear_u8(tex[a11 + 1u]) * w11,
        srgb_to_linear_u8(tex[a00 + 2u]) * w00 + srgb_to_linear_u8(tex[a10 + 2u]) * w10 + srgb_to_linear_u8(tex[a01 + 2u]) * w01 + srgb_to_linear_u8(tex[a11 + 2u]) * w11
    );
}

inline float3 sample_plain(device const uchar* tex, uint off, uint w, uint h, float ux, float uy) {
    float x = frac_f(ux) * float(w) - 0.5f;
    float y = frac_f(uy) * float(h) - 0.5f;
    float x0 = max(floor(x), 0.0f);
    float y0 = max(floor(y), 0.0f);
    float fx = clamp(x - x0, 0.0f, 1.0f);
    float fy = clamp(y - y0, 0.0f, 1.0f);
    uint i0 = min(uint(x0), w - 1u);
    uint j0 = min(uint(y0), h - 1u);
    uint i1 = min(i0 + 1u, w - 1u);
    uint j1 = min(j0 + 1u, h - 1u);
    const float inv = 1.0f / 255.0f;
    float w00 = (1.0f - fx) * (1.0f - fy) * inv;
    float w10 = fx * (1.0f - fy) * inv;
    float w01 = (1.0f - fx) * fy * inv;
    float w11 = fx * fy * inv;
    uint a00 = off + (j0 * w + i0) * 3u;
    uint a10 = off + (j0 * w + i1) * 3u;
    uint a01 = off + (j1 * w + i0) * 3u;
    uint a11 = off + (j1 * w + i1) * 3u;
    return float3(
        float(tex[a00]) * w00 + float(tex[a10]) * w10 + float(tex[a01]) * w01 + float(tex[a11]) * w11,
        float(tex[a00 + 1u]) * w00 + float(tex[a10 + 1u]) * w10 + float(tex[a01 + 1u]) * w01 + float(tex[a11 + 1u]) * w11,
        float(tex[a00 + 2u]) * w00 + float(tex[a10 + 2u]) * w10 + float(tex[a01 + 2u]) * w01 + float(tex[a11 + 2u]) * w11
    );
}

// ---------------- BVH2 Ray Traversal ----------------

struct Hit {
    float t;
    float u;
    float v;
    uint tri;
};

inline float aabb_tnear(device const GpuNode& n, float3 o, float3 inv_d, float best_t) {
    float3 bmin = float3(n.min_x, n.min_y, n.min_z);
    float3 bmax = float3(n.max_x, n.max_y, n.max_z);
    float3 t0 = (bmin - o) * inv_d;
    float3 t1 = (bmax - o) * inv_d;
    float3 tmin_v = min(t0, t1);
    float3 tmax_v = max(t0, t1);
    float tmin = max(max(tmin_v.x, tmin_v.y), max(tmin_v.z, 0.0f));
    float tmax = min(min(tmax_v.x, tmax_v.y), min(tmax_v.z, best_t));
    return (tmin <= tmax) ? tmin : 1e30f;
}

inline float3 safe_inv_dir(float3 d) {
    return float3(
        abs(d.x) > 1e-30f ? (1.0f / d.x) : (d.x < 0.0f ? -1e30f : 1e30f),
        abs(d.y) > 1e-30f ? (1.0f / d.y) : (d.y < 0.0f ? -1e30f : 1e30f),
        abs(d.z) > 1e-30f ? (1.0f / d.z) : (d.z < 0.0f ? -1e30f : 1e30f)
    );
}

inline bool bvh_first(device const GpuNode* nodes, uint node_count,
                      device const GpuTriGeo* tris,
                      float3 o, float3 dir, float max_t, uint skip_tri,
                      thread Hit& out_hit) {
    if (node_count == 0u) return false;
    float3 inv_d = safe_inv_dir(dir);
    float best_t = max_t;
    bool found = false;
    if (aabb_tnear(nodes[0], o, inv_d, best_t) >= 1e29f) return false;

    uint stack[48];
    int sp = 0;
    uint cur = 0u;
    while (true) {
        GpuNode n = nodes[cur];
        if (n.count > 0u) {
            uint end = n.first + n.count;
            for (uint ti = n.first; ti < end; ++ti) {
                if (ti == skip_tri) continue;
                GpuTriGeo g = tris[ti];
                float3 v0 = float3(g.ax, g.ay, g.az);
                float3 e1 = float3(g.e1x, g.e1y, g.e1z);
                float3 e2 = float3(g.e2x, g.e2y, g.e2z);
                float3 h = cross(dir, e2);
                float a = dot(e1, h);
                if (abs(a) < 1e-12f) continue;
                float f = 1.0f / a;
                float3 s = o - v0;
                float u = f * dot(s, h);
                if (u < 0.0f || u > 1.0f) continue;
                float3 q = cross(s, e1);
                float v = f * dot(dir, q);
                if (v < 0.0f || u + v > 1.0f) continue;
                float t = f * dot(e2, q);
                if (t > 0.0f && t < best_t) {
                    best_t = t;
                    out_hit.t = t;
                    out_hit.u = u;
                    out_hit.v = v;
                    out_hit.tri = ti;
                    found = true;
                }
            }
            if (sp == 0) break;
            cur = stack[--sp];
        } else {
            uint l = n.first;
            uint r = n.first + 1u;
            float tl = aabb_tnear(nodes[l], o, inv_d, best_t);
            float tr = aabb_tnear(nodes[r], o, inv_d, best_t);
            bool hl = tl < 1e29f;
            bool hr = tr < 1e29f;
            if (hl && hr) {
                if (tl <= tr) {
                    if (sp < 48) stack[sp++] = r;
                    cur = l;
                } else {
                    if (sp < 48) stack[sp++] = l;
                    cur = r;
                }
            } else if (hl) {
                cur = l;
            } else if (hr) {
                cur = r;
            } else {
                if (sp == 0) break;
                cur = stack[--sp];
            }
        }
    }
    return found;
}

// Returns 0 = clear, 1 = opaque hit (early exit), 2 = non-opaque hit(s) only.
inline uint bvh_blocked_opaque(device const GpuNode* nodes, uint node_count,
                               device const GpuTriGeo* tris,
                               float3 o, float3 dir, float max_t, uint skip_tri) {
    if (node_count == 0u) return 0u;
    float3 inv_d = safe_inv_dir(dir);
    if (aabb_tnear(nodes[0], o, inv_d, max_t) >= 1e29f) return 0u;

    uint state = 0u;
    uint stack[48];
    int sp = 0;
    uint cur = 0u;
    while (true) {
        GpuNode n = nodes[cur];
        if (n.count > 0u) {
            uint end = n.first + n.count;
            for (uint ti = n.first; ti < end; ++ti) {
                if (ti == skip_tri) continue;
                GpuTriGeo g = tris[ti];
                float3 v0 = float3(g.ax, g.ay, g.az);
                float3 e1 = float3(g.e1x, g.e1y, g.e1z);
                float3 e2 = float3(g.e2x, g.e2y, g.e2z);
                float3 h = cross(dir, e2);
                float a = dot(e1, h);
                if (abs(a) < 1e-12f) continue;
                float f = 1.0f / a;
                float3 s = o - v0;
                float u = f * dot(s, h);
                if (u < 0.0f || u > 1.0f) continue;
                float3 q = cross(s, e1);
                float v = f * dot(dir, q);
                if (v < 0.0f || u + v > 1.0f) continue;
                float t = f * dot(e2, q);
                if (t > 0.0f && t < max_t) {
                    if ((g.flags & 1u) != 0u) return 1u;
                    state = 2u;
                }
            }
            if (sp == 0) break;
            cur = stack[--sp];
        } else {
            uint l = n.first;
            uint r = n.first + 1u;
            float tl = aabb_tnear(nodes[l], o, inv_d, max_t);
            float tr = aabb_tnear(nodes[r], o, inv_d, max_t);
            bool hl = tl < 1e29f;
            bool hr = tr < 1e29f;
            if (hl && hr) {
                if (sp < 48) stack[sp++] = r;
                cur = l;
            } else if (hl) {
                cur = l;
            } else if (hr) {
                cur = r;
            } else {
                if (sp == 0) break;
                cur = stack[--sp];
            }
        }
    }
    return state;
}

#if defined(SANGUINE_HW_RT) && SANGUINE_HW_RT
inline bool scene_first(device const GpuNode* /*nodes*/, uint /*node_count*/,
                        device const GpuTriGeo* /*tris*/,
                        float3 o, float3 dir, float max_t, uint skip_tri,
                        thread Hit& out_hit,
                        primitive_acceleration_structure accel) {
    intersector<triangle_data> inter;
    inter.assume_geometry_type(geometry_type::triangle);
    inter.force_opacity(forced_opacity::opaque);
    ray r;
    r.origin = o;
    r.direction = dir;
    r.min_distance = 0.0f;
    r.max_distance = max_t;
    for (uint attempt = 0u; attempt < 8u; ++attempt) {
        auto res = inter.intersect(r, accel);
        if (res.type != intersection_type::triangle) return false;
        uint tid = res.primitive_id;
        if (tid == skip_tri) {
            float next_min = res.distance + max(res.distance * 1e-5f, 1e-6f);
            if (next_min >= max_t) return false;
            r.min_distance = next_min;
            continue;
        }
        out_hit.t = res.distance;
        out_hit.u = res.triangle_barycentric_coord.x;
        out_hit.v = res.triangle_barycentric_coord.y;
        out_hit.tri = tid;
        return true;
    }
    return false;
}

inline uint scene_blocked_opaque(device const GpuNode* /*nodes*/, uint /*node_count*/,
                                 device const GpuTriGeo* tris,
                                 uint gp_flags,
                                 float3 o, float3 dir, float max_t, uint skip_tri,
                                 primitive_acceleration_structure accel) {
    // Fast single-query hardware shadow ray when the scene contains no transmissive or alpha-faded materials.
    if ((gp_flags & 4u) == 0u) {
        intersector<triangle_data> inter_any;
        inter_any.assume_geometry_type(geometry_type::triangle);
        inter_any.force_opacity(forced_opacity::opaque);
        inter_any.accept_any_intersection(true);
        ray r;
        r.origin = o;
        r.direction = dir;
        r.min_distance = 0.0f;
        r.max_distance = max_t;
        auto res = inter_any.intersect(r, accel);
        if (res.type != intersection_type::triangle) return 0u;
        if (res.primitive_id != skip_tri) return 1u;
    }
    intersector<triangle_data> inter;
    inter.assume_geometry_type(geometry_type::triangle);
    inter.force_opacity(forced_opacity::opaque);
    ray r;
    r.origin = o;
    r.direction = dir;
    r.min_distance = 0.0f;
    r.max_distance = max_t;
    uint state = 0u;
    for (uint step = 0u; step < 16u; ++step) {
        auto res = inter.intersect(r, accel);
        if (res.type != intersection_type::triangle) return state;
        uint tid = res.primitive_id;
        if (tid != skip_tri) {
            if ((tris[tid].flags & 1u) != 0u) return 1u;
            state = 2u;
        }
        float next_min = res.distance + max(res.distance * 1e-5f, 1e-6f);
        if (next_min >= max_t) return state;
        r.min_distance = next_min;
    }
    return state;
}
#else
inline bool scene_first(device const GpuNode* nodes, uint node_count,
                        device const GpuTriGeo* tris,
                        float3 o, float3 dir, float max_t, uint skip_tri,
                        thread Hit& out_hit) {
    return bvh_first(nodes, node_count, tris, o, dir, max_t, skip_tri, out_hit);
}

inline uint scene_blocked_opaque(device const GpuNode* nodes, uint node_count,
                                 device const GpuTriGeo* tris,
                                 uint /*gp_flags*/,
                                 float3 o, float3 dir, float max_t, uint skip_tri) {
    return bvh_blocked_opaque(nodes, node_count, tris, o, dir, max_t, skip_tri);
}
#endif

// ---------------- Surface Shading Evaluation ----------------

inline void eval_met(Hit h, float3 p, constant GpuParams& gp,
                     device const GpuTriGeo* tris,
                     device const GpuTriNorm* norms,
                     device const GpuTriUv* uvs,
                     device const GpuTriLean* leans,
                     device const GpuTriTint* tints,
                     device const GpuLook* looks,
                     device const GpuWrapDesc* wraps,
                     device const GpuSlideDesc* slides,
                     device const uchar* tex_bytes,
                     thread GpuLook& out_look,
                     thread float3& out_n,
                     thread float3& out_side) {
    uint ti = h.tri;
    uint mat_idx = tris[ti].flags >> 1u;
    GpuLook look = looks[mat_idx];
    GpuTriNorm tn = norms[ti];
    float3 side = float3(tn.sx, tn.sy, tn.sz);
    float w0 = 1.0f - h.u - h.v;
    float3 n = safe_normalize(float3(tn.n0x, tn.n0y, tn.n0z) * w0
                            + float3(tn.n1x, tn.n1y, tn.n1z) * h.u
                            + float3(tn.n2x, tn.n2y, tn.n2z) * h.v);
    if (dot(n, side) < 0.0f) n = side;

    if (((gp.flags & 8u) != 0u) && look.slide > 0u) {
        GpuSlideDesc sl = slides[look.slide - 1u];
        float3 q = p - float3(sl.corner_x, sl.corner_y, sl.corner_z);
        float sx = clamp(dot(q, float3(sl.across_x, sl.across_y, sl.across_z)) * sl.inv_across_sq, 0.0f, 1.0f) * float(sl.width) - 0.5f;
        float sy = clamp(dot(q, float3(sl.down_x, sl.down_y, sl.down_z)) * sl.inv_down_sq, 0.0f, 1.0f) * float(sl.height) - 0.5f;
        float3 c = sample_spot_linear(tex_bytes, sl.rgb_off, sl.width, sl.height, sx, sy);
        if (sl.glows > 0.0f) {
            look.glow_x = c.x * sl.glows; look.glow_y = c.y * sl.glows; look.glow_z = c.z * sl.glows;
        } else {
            look.color_x *= c.x; look.color_y *= c.y; look.color_z *= c.z;
            look_refresh(look);
        }
    }

    if (((gp.flags & 16u) != 0u) && look.wrap > 0u) {
        GpuTriUv uv = uvs[ti];
        float ux = uv.u0 * w0 + uv.u1 * h.u + uv.u2 * h.v;
        float uy = 1.0f - (uv.v0 * w0 + uv.v1 * h.u + uv.v2 * h.v);
        GpuWrapDesc wd = wraps[look.wrap - 1u];
        if (wd.has_surf != 0u && wd.grade_base != 0xFFFFFFFFu) {
            float3 d = sample_plain(tex_bytes, wd.surf_off, wd.surf_w, wd.surf_h, ux, uy);
            float3 prev_col = look_color(look);
            uint gi = min(uint(rint(d.y * 31.0f)), 31u);
            look = looks[wd.grade_base + gi];
            look.color_x = prev_col.x; look.color_y = prev_col.y; look.color_z = prev_col.z;
            look.metal = d.z;
            look_refresh(look);
        }
        if (wd.has_bump != 0u && ((gp.flags & 64u) != 0u)) {
            float3 d = sample_plain(tex_bytes, wd.bump_off, wd.bump_w, wd.bump_h, ux, uy) * 2.0f - float3(1.0f);
            GpuTriLean tl = leans[ti];
            float3 a = float3(tl.l0x, tl.l0y, tl.l0z) * w0
                     + float3(tl.l1x, tl.l1y, tl.l1z) * h.u
                     + float3(tl.l2x, tl.l2y, tl.l2z) * h.v;
            n = safe_normalize(a * d.x + cross(n, a) * (d.y * tl.l0w) + n * d.z);
            float nd = dot(n, side);
            if (nd < 0.02f) n = safe_normalize(n + side * (0.02f - nd));
        }
        float lx = frac_f(ux) * float(wd.look_w) - 0.5f;
        float ly = frac_f(uy) * float(wd.look_h) - 0.5f;
        look_tint(look, sample_spot_linear(tex_bytes, wd.look_off, wd.look_w, wd.look_h, lx, ly));
    }

    if ((gp.flags & 32u) != 0u) {
        GpuTriTint tt = tints[ti];
        float3 c = float3(tt.t0x, tt.t0y, tt.t0z) * w0
                 + float3(tt.t1x, tt.t1y, tt.t1z) * h.u
                 + float3(tt.t2x, tt.t2y, tt.t2z) * h.v;
        look_tint(look, c);
    }

    float3 wp = p + float3(gp.origin_x, gp.origin_y, gp.origin_z);
    if (look.film > 0.0f) {
        look.film *= 1.0f + 1.6f * (noise3_f(wp.x * look.bands, wp.y * look.bands, wp.z * look.bands, 7ULL) - 0.5f);
    }
    if (look.pat_kind > 0u) {
        apply_pattern(look, wp, n, side);
    }

    out_look = look;
    out_n = n;
    out_side = side;
}

// ---------------- Room, Lamps, Shadow Transmittance ----------------

inline float3 eval_sky(constant GpuParams& gp, device const GpuGlow* glows, float3 dir) {
    float3 sum = mix(float3(gp.below_x, gp.below_y, gp.below_z),
                     float3(gp.above_x, gp.above_y, gp.above_z),
                     0.5f + 0.5f * dir.z);
    for (uint i = 0u; i < gp.glow_count; ++i) {
        GpuGlow g = glows[i];
        float k = clamp((dot(dir, float3(g.toward_x, g.toward_y, g.toward_z)) - g.edge) / (1.0f - g.edge), 0.0f, 1.0f);
        sum += float3(g.light_x, g.light_y, g.light_z) * (k * k * (3.0f - 2.0f * k));
    }
    return sum;
}

inline float lamp_meet(GpuLamp l, float3 o, float3 dir) {
    float3 n = float3(l.normal_x, l.normal_y, l.normal_z);
    float face = dot(dir, n);
    if (face >= 0.0f) return 1e30f;
    float3 corner = float3(l.corner_x, l.corner_y, l.corner_z);
    float t = dot(corner - o, n) / face;
    if (t <= 0.0f) return 1e30f;
    float3 p = o + dir * t - corner;
    float u = dot(p, float3(l.across_x, l.across_y, l.across_z)) * l.inv_across_sq;
    if (u < 0.0f || u > 1.0f) return 1e30f;
    float v = dot(p, float3(l.down_x, l.down_y, l.down_z)) * l.inv_down_sq;
    return (v >= 0.0f && v <= 1.0f) ? t : 1e30f;
}

inline float3 calm_firefly(float3 c, uint turn) {
    float top = max(c.x, max(c.y, c.z));
    return (turn > 0u && top > 6.0f) ? (c * (6.0f / top)) : c;
}

inline float3 trace_through(float3 from, float3 dir, float d, uint skip_tri,
                            constant GpuParams& gp,
                            device const GpuNode* nodes,
                            device const GpuTriGeo* tris,
                            device const GpuTriNorm* norms,
                            device const GpuTriUv* uvs,
                            device const GpuTriLean* leans,
                            device const GpuTriTint* tints,
                            device const GpuLook* looks,
                            device const GpuWrapDesc* wraps,
                            device const GpuSlideDesc* slides,
                            device const uchar* tex_bytes
                            SANG_ACCEL_PARAM) {
    uint hit = scene_blocked_opaque(nodes, gp.node_count, tris, gp.flags, from, dir, d, skip_tri SANG_ACCEL_ARG);
    if (hit == 1u) return float3(0.0f);
    if (hit == 0u) return float3(1.0f);

    float3 share = float3(1.0f);
    float3 o = from;
    float left = d;
    bool pane_inside = false;
    float3 pane_facing = float3(0.0f);
    uint skip = skip_tri;

    for (uint step = 0u; step < 32u; ++step) {
        Hit h;
        if (!scene_first(nodes, gp.node_count, tris, o, dir, left, skip, h SANG_ACCEL_ARG)) return share;
        uint mat_idx = tris[h.tri].flags >> 1u;
        if (looks[mat_idx].clear <= 0.0f && looks[mat_idx].fade <= 0.0f) return float3(0.0f);
        float3 p = o + dir * h.t;
        GpuLook mlook;
        float3 mn, mside;
        eval_met(h, p, gp, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes, mlook, mn, mside);
        float3 go = float3(mlook.fade);
        if (mlook.clear > 0.0f) {
            bool inward = dot(dir, mside) < 0.0f;
            bool even = inward ? (!pane_inside) : (pane_inside && dot(pane_facing, mn) < -0.9995f);
            pane_inside = inward;
            pane_facing = mn;
            if (even) {
                float3 gl = look_glint(mlook, abs(dot(dir, mn)), 1.0f / mlook.ior);
                go += look_stain(mlook) * ((1.0f - mlook.fade) * mlook.clear) * (float3(1.0f) - gl);
            }
        }
        share *= go;
        if (share.x + share.y + share.z < 1e-6f) return float3(0.0f);
        o = p + mside * ((dot(dir, mside) > 0.0f) ? gp.eps : -gp.eps);
        left -= h.t;
        skip = h.tri;
    }
    return float3(0.0f);
}

inline float3 eval_lit(thread const GpuLook& look, thread const ViewCache& vc, float3 v, float3 fx, float3 fy, float3 fz,
                       float3 side, float3 from, uint turn, uint skip_tri, float share_max, uint primary_lamp,
                       thread Dice& dice,
                       constant GpuParams& gp,
                       device const GpuLamp* lamps,
                       device const GpuNode* nodes,
                       device const GpuTriGeo* tris,
                       device const GpuTriNorm* norms,
                       device const GpuTriUv* uvs,
                       device const GpuTriLean* leans,
                       device const GpuTriTint* tints,
                       device const GpuLook* looks,
                       device const GpuWrapDesc* wraps,
                       device const GpuSlideDesc* slides,
                       device const uchar* tex_bytes
                       SANG_ACCEL_PARAM) {
    uint count = gp.lamp_count;
    if (count == 0u) return float3(0.0f);
    float3 sum = float3(0.0f);
    bool all = (turn == 0u && primary_lamp >= count);
    bool fast_rng = (turn >= 2u);
    uint pick = all ? 0u : ((turn == 0u) ? primary_lamp : min(uint(dice_roll(dice) * float(count)), count - 1u));
    uint start_i = all ? 0u : pick;
    uint end_i = all ? count : (pick + 1u);
    bool has_floor = (gp.flags & 2u) != 0u;

    for (uint i = start_i; i < end_i; ++i) {
        GpuLamp l = lamps[i];
        float2 ab = fast_rng ? dice_pair_fast(dice) : dice_pair(dice);
        float3 q = float3(l.corner_x, l.corner_y, l.corner_z)
                 + float3(l.across_x, l.across_y, l.across_z) * ab.x
                 + float3(l.down_x, l.down_y, l.down_z) * ab.y;
        float3 to = q - from;
        float d2 = dot(to, to);
        float d = sqrt(d2);
        float3 dir = to / max(d, 1e-30f);
        float face = -dot(dir, float3(l.normal_x, l.normal_y, l.normal_z));
        if (face <= 0.0f || dot(dir, side) <= 0.0f) continue;
        float by_bounce = 0.0f;
        float3 sent = look_sends_cached(look, vc, v, float3(dot(dir, fx), dot(dir, fy), dot(dir, fz)), by_bounce);
        if (dot(sent, sent) == 0.0f) continue;
        float picked = (d2 / face) * (all ? 1.0f : gp.inv_lamp_count);
        float rival = (d2 / face) * gp.inv_lamp_count;
        float w = (rival * rival) / (rival * rival + by_bounce * by_bounce);
        float3 contrib = sent * float3(l.light_x, l.light_y, l.light_z) * (w / picked);
        float pot = share_max * max(contrib.x, max(contrib.y, contrib.z));
        if (pot < 4e-4f) continue;
        if (has_floor && dir.z < 0.0f && (from.z + dir.z * d) < gp.floor_z) continue;
        float3 left = trace_through(from, dir, d * (1.0f - 1e-6f), skip_tri,
                                    gp, nodes, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes SANG_ACCEL_ARG);
        if (left.x == 0.0f && left.y == 0.0f && left.z == 0.0f) continue;
        sum += calm_firefly(contrib * left, turn);
    }
    return sum;
}

// ---------------- Subsurface Scattering (Random Walk) ----------------

struct ExitHit {
    float3 p;
    float3 side;
    float3 n;
    float3 share;
    uint tri;
};

inline bool eval_wander(thread const GpuLook& look, float3 p, float3 side, uint start_tri,
                        thread Dice& dice,
                        constant GpuParams& gp,
                        device const GpuNode* nodes,
                        device const GpuTriGeo* tris,
                        device const GpuTriNorm* norms,
                        device const GpuLook* looks,
                        thread ExitHit& out_exit
                        SANG_ACCEL_PARAM) {
    float3 tx, ty;
    frame_of(-side, tx, ty);
    float3 sp = spray_dir(dice_roll(dice), dice_roll(dice));
    float3 dir = tx * sp.x + ty * sp.y - side * sp.z;
    float3 o = p - side * gp.eps;
    float3 share = float3(1.0f);
    float3 dense = look_dense(look);
    float3 brt = look_bright(look);
    uint skip = start_tri;

    for (uint step = 0u; step < 256u; ++step) {
        float3 odds = share * brt;
        float sum = odds.x + odds.y + odds.z;
        if (sum <= 0.0f) return false;
        odds /= sum;
        float r = dice_roll(dice);
        float d = (r < odds.x) ? dense.x : ((r < odds.x + odds.y) ? dense.y : dense.z);
        float t = -log(max(1.0f - dice_roll(dice), 1e-7f)) / max(d, 1e-30f);
        Hit h;
        bool got = scene_first(nodes, gp.node_count, tris, o, dir, t, skip, h SANG_ACCEL_ARG);
        float gone = got ? h.t : t;
        float3 left = float3(exp(-dense.x * gone), exp(-dense.y * gone), exp(-dense.z * gone));
        if (got) {
            share = (share * left) / max(dot(odds, left), 1e-30f);
            GpuTriNorm tn = norms[h.tri];
            float3 s = float3(tn.sx, tn.sy, tn.sz);
            float3 at = o + dir * h.t;
            if (dot(dir, s) > 0.0f) {
                float w0 = 1.0f - h.u - h.v;
                float3 n = safe_normalize(float3(tn.n0x, tn.n0y, tn.n0z) * w0
                                        + float3(tn.n1x, tn.n1y, tn.n1z) * h.u
                                        + float3(tn.n2x, tn.n2y, tn.n2z) * h.v);
                out_exit.p = at;
                out_exit.side = s;
                out_exit.n = (dot(n, s) < 0.0f) ? s : n;
                out_exit.share = (step == 0u) ? (share * look_color(look)) : share;
                out_exit.tri = h.tri;
                return true;
            }
            uint mat_idx = tris[h.tri].flags >> 1u;
            share *= float3(looks[mat_idx].color_x, looks[mat_idx].color_y, looks[mat_idx].color_z);
            o = at + s * gp.eps;
            skip = h.tri;
            dir = any_way_dir(dice_roll(dice), dice_roll(dice));
            if (dot(dir, s) < 0.0f) dir = -dir;
            continue;
        }
        float3 here = left * dense;
        share = (share * brt * here) / max(dot(odds, here), 1e-30f);
        if (step > 6u) {
            float keep = min(max(share.x, max(share.y, share.z)), 0.99f);
            if (dice_roll(dice) >= keep) return false;
            share /= keep;
        }
        o += dir * t;
        skip = 0xFFFFFFFFu;
        dir = any_way_dir(dice_roll(dice), dice_roll(dice));
    }
    return false;
}

// ---------------- Iterative Path Follower (Exact Split Parity) ----------------

struct WayItem {
    float3 o;
    float3 dir;
    float3 share;
    float3 pane_facing;
    float chance;
    float gone;
    float worth;
    uint turn;
    uint passes;
    uint skip_tri;
    uint flags; // bit0=first, bit1=pane_inside, bit2=update_seen, bit3=way_worth_is_one
};

inline float3 offset_pt(float3 p, float3 side, float3 d, float eps) {
    return p + side * ((dot(d, side) > 0.0f) ? eps : -eps);
}

inline float3 follow_path(float3 init_o, float3 init_dir, uint primary_lamp,
                          thread Dice& dice,
                          thread float3& seen_paint, thread float3& seen_facing, thread bool& seen_done,
                          thread uint& hard_flag, thread uint& hit_any_flag,
                          constant GpuParams& gp,
                          constant GpuLook& ground_look,
                          device const GpuLamp* lamps,
                          device const GpuGlow* glows,
                          device const GpuNode* nodes,
                          device const GpuTriGeo* tris,
                          device const GpuTriNorm* norms,
                          device const GpuTriUv* uvs,
                          device const GpuTriLean* leans,
                          device const GpuTriTint* tints,
                          device const GpuLook* looks,
                          device const GpuWrapDesc* wraps,
                          device const GpuSlideDesc* slides,
                          device const uchar* tex_bytes
                          SANG_ACCEL_PARAM) {
    WayItem stack[6];
    int sp = 0;
    stack[sp].o = init_o;
    stack[sp].dir = init_dir;
    stack[sp].share = float3(1.0f);
    stack[sp].pane_facing = float3(0.0f);
    stack[sp].chance = 0.0f;
    stack[sp].gone = 0.0f;
    stack[sp].worth = 1.0f;
    stack[sp].turn = 0u;
    stack[sp].passes = 0u;
    stack[sp].skip_tri = 0xFFFFFFFFu;
    stack[sp].flags = 1u | 4u | 8u;
    sp = 1;

    float3 total = float3(0.0f);
    float3 backdrop = float3(gp.back_x, gp.back_y, gp.back_z);
    float3 floor_mid = float3(gp.mid_x, gp.mid_y, gp.mid_z);
    bool has_floor = (gp.flags & 2u) != 0u;

    while (sp > 0) {
        WayItem w = stack[--sp];
        float3 o = w.o;
        float3 dir = w.dir;
        float3 share = w.share;
        float3 pane_facing = w.pane_facing;
        float chance = w.chance;
        float gone = w.gone;
        float way_worth = w.worth;
        uint turn = w.turn;
        uint passes = w.passes;
        uint skip_tri = w.skip_tri;
        bool first = (w.flags & 1u) != 0u;
        bool pane_inside = (w.flags & 2u) != 0u;
        bool update_seen = (w.flags & 4u) != 0u;
        bool way_worth_one = (w.flags & 8u) != 0u;

        while (turn <= gp.bounces) {
            Hit h;
            bool got_tri = scene_first(nodes, gp.node_count, tris, o, dir, 1e30f, skip_tri, h SANG_ACCEL_ARG);
            float t = got_tri ? h.t : 1e30f;
            bool on_floor = false;
            if (has_floor && dir.z < 0.0f) {
                float tf = (gp.floor_z - gp.eps * 4.0f - o.z) / dir.z;
                if (tf > 0.0f && tf < t) { t = tf; on_floor = true; }
            }
            if (!first || chance > 0.0f) {
                float near_d = t;
                uint who = gp.lamp_count;
                for (uint i = 0u; i < gp.lamp_count; ++i) {
                    float ld = lamp_meet(lamps[i], o, dir);
                    if (ld < near_d) { near_d = ld; who = i; }
                }
                if (who < gp.lamp_count) {
                    GpuLamp l = lamps[who];
                    float dn = max(abs(dot(dir, float3(l.normal_x, l.normal_y, l.normal_z))), 1e-30f);
                    float by_lamp = (gone + near_d) * (gone + near_d) / dn * gp.inv_lamp_count;
                    float mis = (chance > 0.0f) ? (chance * chance / (chance * chance + by_lamp * by_lamp)) : 1.0f;
                    total += share * float3(l.light_x, l.light_y, l.light_z) * mis;
                    break;
                }
            }
            if (t >= 1e29f) {
                if (update_seen && !seen_done) {
                    seen_paint = backdrop;
                    seen_facing = float3(0.0f);
                    seen_done = true;
                }
                total += share * (first ? backdrop : eval_sky(gp, glows, dir));
                break;
            }

            float3 p = o + dir * t;
            GpuLook look = ground_look;
            float3 n = float3(0.0f, 0.0f, 1.0f);
            float3 side = float3(0.0f, 0.0f, 1.0f);
            uint hit_tri = 0xFFFFFFFFu;

            if (on_floor) {
                if (first) {
                    float3 q = p - floor_mid;
                    float far_f = sqrt(q.x * q.x + q.y * q.y) / gp.fade;
                    float k = clamp((far_f - 0.35f) / 0.65f, 0.0f, 1.0f);
                    float fgone = k * k * (3.0f - 2.0f * k);
                    if (fgone < 0.99f) hit_any_flag = 1u;
                    if (fgone < 0.8f && look.alpha < 0.05f) hard_flag = 1u;
                    total += share * backdrop * fgone;
                    share *= (1.0f - fgone);
                    if (update_seen && !seen_done) {
                        seen_paint = mix(look_color(ground_look), backdrop, fgone);
                        seen_facing = n;
                        seen_done = true;
                    }
                    if (fgone >= 1.0f) break;
                }
            } else {
                hit_any_flag = 1u;
                hit_tri = h.tri;
                eval_met(h, p, gp, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes, look, n, side);
                if (turn == 0u && (look.clear > 0.0f || look_soaks(look) || look.alpha < 0.05f || look.fade > 0.0f)) {
                    hard_flag = 1u;
                }
            }

            bool inward = dot(dir, side) < 0.0f;
            float worth = (turn == 0u) ? (way_worth * max(share.x, max(share.y, share.z))) : 0.0f;

            if (look.fade > 0.0f) {
                if (passes >= 32u) break;
                passes += 1u;
                float3 on = offset_pt(p, side, dir, gp.eps);
                if (worth * min(look.fade, 1.0f - look.fade) > LEAST_F && sp < 6) {
                    bool ahead_seen = update_seen && (look.fade > 0.5f);
                    WayItem ah;
                    ah.o = on;
                    ah.dir = dir;
                    ah.share = share * look.fade;
                    ah.pane_facing = pane_facing;
                    ah.chance = chance;
                    ah.gone = gone + t;
                    ah.worth = worth * look.fade;
                    ah.turn = turn;
                    ah.passes = passes;
                    ah.skip_tri = hit_tri;
                    ah.flags = (first ? 1u : 0u) | (pane_inside ? 2u : 0u) | (ahead_seen ? 4u : 0u);
                    stack[sp++] = ah;
                    if (ahead_seen) update_seen = false;
                    share *= (1.0f - look.fade);
                } else if (dice_roll(dice) < look.fade) {
                    o = on;
                    gone += t;
                    skip_tri = hit_tri;
                    continue;
                }
            }

            if (update_seen && !seen_done && look.clear <= 0.0f) {
                float3 gl = look_glow(look);
                float gtop = max(gl.x, max(gl.y, gl.z));
                seen_paint = look_color(look) + gl * (1.0f / (1.0f + gtop));
                seen_facing = n;
                seen_done = true;
            }
            total += share * look_glow(look);

            if (look.clear > 0.0f && (look.clear >= 1.0f || dice_roll(dice) < look.clear)) {
                if (passes >= 32u) break;
                passes += 1u;
                float3 mvec = inward ? n : -n;
                bool hazy = look.alpha > HAZY_F;
                float3 near_n = inward ? side : -side;
                float3 v_loc = float3(0.0f);
                float3 fx = float3(0.0f), fy = float3(0.0f), fz = mvec;
                if (hazy) {
                    float3 eye_d = -dir;
                    float md = dot(mvec, eye_d);
                    if (md < 1e-3f) mvec = safe_normalize(mvec + eye_d * (1e-3f - md));
                    frame_of(mvec, fx, fy);
                    fz = mvec;
                    v_loc = float3(dot(eye_d, fx), dot(eye_d, fy), dot(eye_d, mvec));
                    float2 ab = dice_pair(dice);
                    float3 hf = look_facet(look, v_loc, ab.x, ab.y);
                    mvec = fx * hf.x + fy * hf.y + mvec * hf.z;
                }
                float ratio = inward ? (1.0f / look.ior) : look.ior;
                float c = clamp(-dot(dir, mvec), 0.0f, 1.0f);
                float k = 1.0f - ratio * ratio * (1.0f - c * c);
                float3 glint = look_glint(look, c, ratio);
                float part = (glint.x + glint.y + glint.z) * (1.0f / 3.0f);
                float3 back = safe_normalize(dir + mvec * (2.0f * c));
                float odds = 0.0f;
                if (hazy) {
                    back = upright_f(back, near_n);
                    if (inward) {
                        GpuLook front_lk = look;
                        front_lk.flags |= 2u; // frosted = true
                        ViewCache fvc = look_view_cache(front_lk, v_loc);
                        float dummy_odds = 0.0f;
                        look_sends_cached(front_lk, fvc, v_loc, float3(dot(back, fx), dot(back, fy), dot(back, fz)), dummy_odds);
                        odds = dummy_odds;
                        float smax = max(share.x, max(share.y, share.z));
                        total += share * eval_lit(front_lk, fvc, v_loc, fx, fy, fz, near_n, offset_pt(p, side, near_n, gp.eps),
                                                  turn, hit_tri, smax, primary_lamp, dice, gp, lamps, nodes, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes SANG_ACCEL_ARG);
                    }
                }
                float3 mir_o = offset_pt(p, side, back, gp.eps);
                bool bent = (part < 1.0f) && (k > 0.0f);
                if (bent && (worth * part > LEAST_F || (way_worth_one && worth > 0.0f && passes <= 2u)) && sp < 6) {
                    WayItem mir;
                    mir.o = mir_o;
                    mir.dir = back;
                    mir.share = share * glint;
                    mir.pane_facing = float3(0.0f);
                    mir.chance = odds;
                    mir.gone = 0.0f;
                    mir.worth = worth * part;
                    mir.turn = turn;
                    mir.passes = 0u;
                    mir.skip_tri = hit_tri;
                    mir.flags = 0u; // first=false, pane_inside=false, update_seen=false, way_worth_one=false
                    stack[sp++] = mir;
                    share *= (float3(1.0f) - glint);
                } else if (bent) {
                    bent = dice_roll(dice) >= part;
                    if (bent) {
                        share *= (float3(1.0f) - glint) * (1.0f / max(1.0f - part, 1e-6f));
                    } else {
                        share *= glint * (1.0f / max(part, 1e-6f));
                    }
                }
                if (bent) {
                    dir = safe_normalize(dir * ratio + mvec * (ratio * c - sqrt(max(k, 0.0f))));
                    if (hazy) {
                        dir = upright_f(dir, -near_n);
                        float hz = min(4.0f * look.alpha, 1.0f);
                        if (first && inward && dice_roll(dice) < hz) {
                            first = false;
                            if (update_seen && !seen_done) {
                                seen_paint = look_color(look);
                                seen_facing = n;
                                seen_done = true;
                            }
                        }
                    }
                    o = offset_pt(p, side, dir, gp.eps);
                    share *= look_stain(look);
                    gone += t;
                    skip_tri = hit_tri;
                    bool even = inward ? (!pane_inside) : (pane_inside && dot(pane_facing, n) < -0.9995f);
                    pane_inside = inward;
                    pane_facing = n;
                    if (!even) chance = 0.0f;
                } else {
                    o = mir_o;
                    dir = back;
                    first = false;
                    chance = odds;
                    gone = 0.0f;
                    skip_tri = hit_tri;
                }
                continue;
            }

            if (turn >= gp.bounces) break;
            if (!inward) { side = -side; n = -n; }
            float3 back_v = -dir;
            float nb = dot(n, back_v);
            if (nb < 1e-3f) n = safe_normalize(n + back_v * (1e-3f - nb));
            float3 tx, ty;
            frame_of(n, tx, ty);
            float3 v = float3(dot(back_v, tx), dot(back_v, ty), dot(back_v, n));
            float3 from = p + side * gp.eps;
            float smax = max(share.x, max(share.y, share.z));
            ViewCache vc = look_view_cache(look, v);
            total += share * eval_lit(look, vc, v, tx, ty, n, side, from, turn, hit_tri, smax, primary_lamp,
                                      dice, gp, lamps, nodes, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes SANG_ACCEL_ARG);

            float3 bi;
            if (look_bounce_cached(look, vc, v, turn >= 2u, dice, bi)) {
                float c_pdf = 0.0f;
                float3 f_val = look_sends_cached(look, vc, v, bi, c_pdf);
                if (c_pdf <= 0.0f) break;
                dir = tx * bi.x + ty * bi.y + n * bi.z;
                if (dot(dir, side) <= 0.0f) break;
                share = (share * f_val) / c_pdf;
                chance = c_pdf;
                o = from;
                skip_tri = hit_tri;
            } else {
                share *= look_let_in(look, v.z) / max(1.0f - vc.share, 1e-6f);
                ExitHit eh;
                if (!eval_wander(look, p, side, hit_tri, dice, gp, nodes, tris, norms, looks, eh SANG_ACCEL_ARG)) break;
                share *= eh.share;
                float3 etx, ety;
                frame_of(eh.n, etx, ety);
                float3 efrom = eh.p + eh.side * gp.eps;
                GpuLook chalk = looks[gp.chalk_idx];
                float smax2 = max(share.x, max(share.y, share.z));
                ViewCache cvc = look_view_cache(chalk, float3(0.0f, 0.0f, 1.0f));
                total += share * eval_lit(chalk, cvc, float3(0.0f, 0.0f, 1.0f), etx, ety, eh.n, eh.side, efrom, turn, eh.tri, smax2, primary_lamp,
                                          dice, gp, lamps, nodes, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes SANG_ACCEL_ARG);
                float3 ci;
                if (!look_bounce_cached(chalk, cvc, float3(0.0f, 0.0f, 1.0f), turn >= 2u, dice, ci)) break;
                float c_pdf2 = 0.0f;
                float3 f_val2 = look_sends_cached(chalk, cvc, float3(0.0f, 0.0f, 1.0f), ci, c_pdf2);
                if (c_pdf2 <= 0.0f) break;
                dir = etx * ci.x + ety * ci.y + eh.n * ci.z;
                if (dot(dir, eh.side) <= 0.0f) break;
                share = (share * f_val2) / c_pdf2;
                chance = c_pdf2;
                o = efrom;
                skip_tri = eh.tri;
            }

            first = false;
            float top_share = max(share.x, max(share.y, share.z));
            if (turn >= 1u && (turn > 2u || top_share < 0.35f)) {
                float keep = clamp(top_share, 0.05f, 0.95f);
                if (dice_roll(dice) >= keep) break;
                share /= keep;
            }
            gone = 0.0f;
            pane_inside = false;
            pane_facing = float3(0.0f);
            turn += 1u;
        }
    }
    return total;
}

// ---------------- Adaptive Convergence Check ----------------

inline bool tally_converged(thread const GpuTally& t) {
    if (t.count < 8u || (t.count & 1u) != 0u || t.grp_k < 4u || (t.grp_k & 1u) != 0u) return false;
    float n = float(t.count);
    float inv_half = 2.0f / n;
    float3 m0 = float3(t.light0_x, t.light0_y, t.light0_z) * inv_half;
    float3 m1 = float3(t.light1_x, t.light1_y, t.light1_z) * inv_half;
    float3 mean = (m0 + m1) * 0.5f;
    float lum = max(bright_f(mean), 0.06f);
    float3 paint = float3(t.paint_x, t.paint_y, t.paint_z) / n;
    float3 facing = float3(t.facing_x, t.facing_y, t.facing_z) / n;
    bool is_edge = (t.paint_sq - dot(paint, paint) * n) > (0.02f * n)
                || (t.facing_sq - dot(facing, facing) * n) > (0.05f * n);
    float se_rel = is_edge ? 0.013f : 0.022f;
    float diff_rel = is_edge ? 0.036f : 0.056f;
    float3 d = abs(m0 - m1);
    if (max(d.x, max(d.y, d.z)) > diff_rel * lum) return false;
    float k = float(t.grp_k);
    float3 gm = float3(t.gmean_x, t.gmean_y, t.gmean_z) / k;
    float3 sq = float3(t.sq_x, t.sq_y, t.sq_z);
    float3 vm = (sq - gm * gm * k) / ((k - 1.0f) * k);
    float max_se2 = max(vm.x, max(vm.y, vm.z));
    float tol = se_rel * lum;
    return max_se2 <= tol * tol;
}

// ---------------- Kernel 1: Chunked Path Tracing ----------------

kernel void sanguine_path_trace(
    constant GpuParams& gp [[buffer(0)]],
    constant GpuLook& ground_look [[buffer(1)]],
    device const GpuNode* nodes [[buffer(2)]],
    device const GpuTriGeo* tris [[buffer(3)]],
    device const GpuTriNorm* norms [[buffer(4)]],
    device const GpuTriUv* uvs [[buffer(5)]],
    device const GpuTriLean* leans [[buffer(6)]],
    device const GpuTriTint* tints [[buffer(7)]],
    device const GpuLook* looks [[buffer(8)]],
    device const GpuWrapDesc* wraps [[buffer(9)]],
    device const GpuSlideDesc* slides [[buffer(10)]],
    device const uchar* tex_bytes [[buffer(11)]],
    device const GpuLamp* lamps [[buffer(12)]],
    device const GpuGlow* glows [[buffer(13)]],
    device GpuTally* tallies [[buffer(14)]],
#if defined(SANGUINE_HW_RT) && SANGUINE_HW_RT
    primitive_acceleration_structure accel [[buffer(15)]],
#endif
    uint2 gid [[thread_position_in_grid]]) {

    if (gid.x >= gp.width || gid.y >= gp.height) return;
    uint idx = gid.y * gp.width + gid.x;
    GpuTally t;

    float3 eye = float3(gp.eye_x, gp.eye_y, gp.eye_z);
    float3 fwd = float3(gp.fwd_x, gp.fwd_y, gp.fwd_z);
    float3 right = float3(gp.right_x, gp.right_y, gp.right_z);
    float3 up = float3(gp.up_x, gp.up_y, gp.up_z);
    float inv_w = 1.0f / float(gp.width);
    float inv_h = 1.0f / float(gp.height);
    bool has_floor = (gp.flags & 2u) != 0u;

    Dice dice;
    if (gp.path_start == 0u) {
        t.light0_x = 0.0f; t.light0_y = 0.0f; t.light0_z = 0.0f; t.paint_sq = 0.0f;
        t.light1_x = 0.0f; t.light1_y = 0.0f; t.light1_z = 0.0f; t.facing_sq = 0.0f;
        t.grp0_x = 0.0f; t.grp0_y = 0.0f; t.grp0_z = 0.0f; t.grp_c0 = 0u;
        t.grp1_x = 0.0f; t.grp1_y = 0.0f; t.grp1_z = 0.0f; t.grp_c1 = 0u;
        t.gmean_x = 0.0f; t.gmean_y = 0.0f; t.gmean_z = 0.0f; t.grp_k = 0u;
        t.sq_x = 0.0f; t.sq_y = 0.0f; t.sq_z = 0.0f; t.pad0 = 0.0f;
        t.paint_x = 0.0f; t.paint_y = 0.0f; t.paint_z = 0.0f; t.pad1 = 0.0f;
        t.facing_x = 0.0f; t.facing_y = 0.0f; t.facing_z = 0.0f; t.pad2 = 0.0f;
        t.count = 0u; t.done_flag = 0u; t.hard_flag = 0u; t.hit_any = 0u;

        // Exact sky early-out for pinhole pixels outside conservative scene AABB & above horizon.
        if (gp.lens == 0.0f) {
            int xi = int(gid.x), yi = int(gid.y);
            if (xi < gp.sbox_x0 || xi > gp.sbox_x1 || yi < gp.sbox_y0 || yi > gp.sbox_y1) {
                float px_c = ((float(gid.x) + 0.5f) * inv_w * 2.0f - 1.0f) * gp.tall * gp.aspect;
                float py_c = (1.0f - (float(gid.y) + 0.5f) * inv_h * 2.0f) * gp.tall;
                float center_dz = fwd.z + right.z * px_c + up.z * py_c;
                bool misses_floor = !has_floor || (eye.z > gp.floor_z - gp.eps * 4.0f && (center_dz - gp.dx_dz_bound) > 1e-6f);
                if (misses_floor) {
                    t.done_flag = 2u; // pure sky
                    t.rng_lo = 0u; t.rng_hi = 0u; t.pattern_lo = 0u; t.pattern_hi = 0u;
                    tallies[idx] = t;
                    return;
                }
            }
        }
        ulong seed64 = (ulong(gp.seed_hi) << 32) | ulong(gp.seed_lo);
        dice.s = dice_seed(ulong(idx), seed64);
        ulong pattern = dice_whole(dice);
        dice.pixel = pattern;
        dice.path = 0ULL;
        dice.path_rev = 0ULL;
        dice.pairs = 0ULL;
        t.pattern_lo = uint(pattern & 0xFFFFFFFFULL);
        t.pattern_hi = uint(pattern >> 32);
    } else {
        t = tallies[idx];
        if (t.done_flag != 0u) return;
        dice.s = (ulong(t.rng_hi) << 32) | ulong(t.rng_lo);
        dice.pixel = (ulong(t.pattern_hi) << 32) | ulong(t.pattern_lo);
        dice.path = ulong(t.count);
        dice.path_rev = turned32(dice.path >> 1);
        dice.pairs = 0ULL;
    }

    uint lamp_n = gp.lamp_count;
    bool strat_lamp = (lamp_n > 1u) && (gp.paths >= 24u) && (gp.paths >= 4u * lamp_n) && ((gp.flags & 1u) != 0u);
    uint lamp_off = strat_lamp ? uint(dice.pixel % ulong(lamp_n)) : 0u;
    uint cycle = strat_lamp ? (2u * lamp_n) : 4u;
    uint full_cycles = strat_lamp ? ((gp.paths / cycle) * cycle) : 0u;

    uint end_path = min(gp.path_start + gp.path_count, gp.paths);
    uint i = gp.path_start;
    while (i < end_path) {
        dice.path = ulong(i);
        dice.path_rev = turned32(ulong(i >> 1));
        dice.pairs = 0ULL;
        float2 ab = dice_pair(dice);
        float a = ab.x * 2.0f;
        float b = ab.y * 2.0f;
        float dx = (a < 1.0f) ? (sqrt(a) - 1.0f) : (1.0f - sqrt(max(2.0f - a, 0.0f)));
        float dy = (b < 1.0f) ? (sqrt(b) - 1.0f) : (1.0f - sqrt(max(2.0f - b, 0.0f)));
        float px = ((float(gid.x) + 0.5f + dx) * inv_w * 2.0f - 1.0f) * gp.tall * gp.aspect;
        float py = (1.0f - (float(gid.y) + 0.5f + dy) * inv_h * 2.0f) * gp.tall;
        float3 dir = fwd + right * px + up * py;
        float3 o = eye;
        if (gp.lens > 0.0f) {
            float2 lab = dice_pair(dice);
            float r = gp.lens * sqrt(max(lab.x, 0.0f));
            float phi = 2.0f * PI_F * lab.y;
            float3 shift = right * (r * cos(phi)) + up * (r * sin(phi));
            dir = (dir * gp.far_dist - shift) / gp.far_dist;
            o += shift;
        }
        float3 seen_paint = float3(0.0f);
        float3 seen_facing = float3(0.0f);
        bool seen_done = false;
        bool in_strat = strat_lamp && (i < full_cycles);
        uint primary_lamp = in_strat ? (((i >> 1) + lamp_off) % lamp_n) : 0xFFFFFFFFu;
        float3 light = follow_path(o, safe_normalize(dir), primary_lamp, dice, seen_paint, seen_facing, seen_done,
                                   t.hard_flag, t.hit_any,
                                   gp, ground_look, lamps, glows, nodes, tris, norms, uvs, leans, tints, looks, wraps, slides, tex_bytes SANG_ACCEL_ARG);
        light *= gp.exposure;
        bool half0 = ((t.count & 1u) == 0u);
        if (half0) {
            t.light0_x += light.x; t.light0_y += light.y; t.light0_z += light.z;
        } else {
            t.light1_x += light.x; t.light1_y += light.y; t.light1_z += light.z;
        }
        if (!in_strat) {
            t.gmean_x += light.x; t.gmean_y += light.y; t.gmean_z += light.z;
            t.sq_x += light.x * light.x; t.sq_y += light.y * light.y; t.sq_z += light.z * light.z;
            t.grp_k += 1u;
        } else if (half0) {
            t.grp0_x += light.x; t.grp0_y += light.y; t.grp0_z += light.z;
            t.grp_c0 += 1u;
            if (t.grp_c0 == lamp_n) {
                float inv_g = 1.0f / float(lamp_n);
                float3 gm = float3(t.grp0_x, t.grp0_y, t.grp0_z) * inv_g;
                t.gmean_x += gm.x; t.gmean_y += gm.y; t.gmean_z += gm.z;
                t.sq_x += gm.x * gm.x; t.sq_y += gm.y * gm.y; t.sq_z += gm.z * gm.z;
                t.grp_k += 1u;
                t.grp0_x = 0.0f; t.grp0_y = 0.0f; t.grp0_z = 0.0f; t.grp_c0 = 0u;
            }
        } else {
            t.grp1_x += light.x; t.grp1_y += light.y; t.grp1_z += light.z;
            t.grp_c1 += 1u;
            if (t.grp_c1 == lamp_n) {
                float inv_g = 1.0f / float(lamp_n);
                float3 gm = float3(t.grp1_x, t.grp1_y, t.grp1_z) * inv_g;
                t.gmean_x += gm.x; t.gmean_y += gm.y; t.gmean_z += gm.z;
                t.sq_x += gm.x * gm.x; t.sq_y += gm.y * gm.y; t.sq_z += gm.z * gm.z;
                t.grp_k += 1u;
                t.grp1_x = 0.0f; t.grp1_y = 0.0f; t.grp1_z = 0.0f; t.grp_c1 = 0u;
            }
        }
        t.paint_x += seen_paint.x; t.paint_y += seen_paint.y; t.paint_z += seen_paint.z;
        t.facing_x += seen_facing.x; t.facing_y += seen_facing.y; t.facing_z += seen_facing.z;
        t.paint_sq += dot(seen_paint, seen_paint);
        t.facing_sq += dot(seen_facing, seen_facing);
        t.count += 1u;
        i += 1u;

        if (gp.adaptive != 0u && i < gp.paths && (i % cycle) == 0u) {
            uint min_base = strat_lamp ? (2u * cycle) : 8u;
            uint min_n = (t.hit_any == 0u) ? max(8u, min_base) : ((t.hard_flag != 0u) ? max(16u, min_base) : max(12u, min_base));
            if (i >= min_n && tally_converged(t)) {
                t.done_flag = 1u;
                break;
            }
        }
    }

    t.rng_lo = uint(dice.s & 0xFFFFFFFFULL);
    t.rng_hi = uint(dice.s >> 32);
    tallies[idx] = t;
}

// ---------------- Kernel 2: Tally -> Dot ----------------

kernel void sanguine_finalize_dots(
    constant GpuParams& gp [[buffer(0)]],
    device const GpuTally* tallies [[buffer(1)]],
    device GpuDot* dots [[buffer(2)]],
    uint2 gid [[thread_position_in_grid]]) {

    if (gid.x >= gp.width || gid.y >= gp.height) return;
    uint idx = gid.y * gp.width + gid.x;
    GpuTally t = tallies[idx];
    GpuDot d;
    if (t.done_flag == 2u || t.count == 0u) {
        float3 b = float3(gp.back_x, gp.back_y, gp.back_z);
        float3 bl = b * gp.exposure;
        d.one_x = bl.x; d.one_y = bl.y; d.one_z = bl.z; d.paint_varies = 0.0f;
        d.two_x = bl.x; d.two_y = bl.y; d.two_z = bl.z; d.facing_varies = 0.0f;
        d.vary_x = 0.0f; d.vary_y = 0.0f; d.vary_z = 0.0f; d.is_sky = 1.0f;
        d.paint_x = b.x; d.paint_y = b.y; d.paint_z = b.z; d.pad0 = 0.0f;
        d.facing_x = 0.0f; d.facing_y = 0.0f; d.facing_z = 0.0f; d.pad1 = 0.0f;
        dots[idx] = d;
        return;
    }

    float n = float(t.count);
    float half_c = max(float(t.count / 2u), 1.0f);
    float3 one = float3(t.light0_x, t.light0_y, t.light0_z) / float((t.count + 1u) / 2u);
    float3 two = (t.count < 2u) ? one : (float3(t.light1_x, t.light1_y, t.light1_z) / half_c);
    float3 paint = float3(t.paint_x, t.paint_y, t.paint_z) / n;
    float3 facing = float3(t.facing_x, t.facing_y, t.facing_z) / n;
    float less = 1.0f / max(n - 1.0f, 1.0f);
    float3 vary = float3(0.0f);
    if (t.grp_k >= 2u) {
        float k = float(t.grp_k);
        float3 gm = float3(t.gmean_x, t.gmean_y, t.gmean_z) / k;
        float half_k = max(float(t.grp_k / 2u), 1.0f);
        float3 off = (float3(t.sq_x, t.sq_y, t.sq_z) - gm * gm * k) / (max(k - 1.0f, 1.0f) * half_k);
        vary = max(off, float3(0.0f));
    }
    float pv = max(t.paint_sq - dot(paint, paint) * n, 0.0f) * less / n;
    float fv = max(t.facing_sq - dot(facing, facing) * n, 0.0f) * less / n;
    bool sky = (facing.x == 0.0f && facing.y == 0.0f && facing.z == 0.0f
             && vary.x == 0.0f && vary.y == 0.0f && vary.z == 0.0f
             && pv == 0.0f && fv == 0.0f);

    d.one_x = one.x; d.one_y = one.y; d.one_z = one.z; d.paint_varies = pv;
    d.two_x = two.x; d.two_y = two.y; d.two_z = two.z; d.facing_varies = fv;
    d.vary_x = vary.x; d.vary_y = vary.y; d.vary_z = vary.z; d.is_sky = sky ? 1.0f : 0.0f;
    d.paint_x = paint.x; d.paint_y = paint.y; d.paint_z = paint.z; d.pad0 = 0.0f;
    d.facing_x = facing.x; d.facing_y = facing.y; d.facing_z = facing.z; d.pad1 = 0.0f;
    dots[idx] = d;
}

// ---------------- Kernel 3 & 4: GPU Rousselle-Knaus-Zwicker NLM Denoiser + Tonemap ----------------

inline float apart3(float3 a, float3 b) {
    float3 d = a - b;
    return dot(d, d);
}

inline int near_i(int x, int by, int n) {
    return clamp(x + by, 0, n - 1);
}

inline float2 differ_dots(device const GpuDot& p, device const GpuDot& q) {
    const float k_scale = 0.49f; // LIGHT * LIGHT = 0.7^2
    float v0 = p.vary_x, u0 = q.vary_x;
    float g0 = v0 + min(v0, u0);
    float s0 = 1.0f / (1e-8f + k_scale * (v0 + u0));
    float a0 = p.one_x - q.one_x, b0 = p.two_x - q.two_x;

    float v1 = p.vary_y, u1 = q.vary_y;
    float g1 = v1 + min(v1, u1);
    float s1 = 1.0f / (1e-8f + k_scale * (v1 + u1));
    float a1 = p.one_y - q.one_y, b1 = p.two_y - q.two_y;

    float v2 = p.vary_z, u2 = q.vary_z;
    float g2 = v2 + min(v2, u2);
    float s2 = 1.0f / (1e-8f + k_scale * (v2 + u2));
    float a2 = p.one_z - q.one_z, b2 = p.two_z - q.two_z;

    float one = ((a0 * a0 - g0) * s0 + (a1 * a1 - g1) * s1 + (a2 * a2 - g2) * s2) * (1.0f / 3.0f);
    float two = ((b0 * b0 - g0) * s0 + (b1 * b1 - g1) * s1 + (b2 * b2 - g2) * s2) * (1.0f / 3.0f);
    return float2(min(one, 1000.0f), min(two, 1000.0f));
}

inline float unlike_dots(thread const GpuDot& p, device const GpuDot& q, float2 give) {
    float3 pp = float3(p.paint_x, p.paint_y, p.paint_z);
    float3 qp = float3(q.paint_x, q.paint_y, q.paint_z);
    float3 pf = float3(p.facing_x, p.facing_y, p.facing_z);
    float3 qf = float3(q.facing_x, q.facing_y, q.facing_z);
    float dp = (apart3(pp, qp) - p.paint_varies - min(p.paint_varies, q.paint_varies)) * give.x;
    float df = (apart3(pf, qf) - p.facing_varies - min(p.facing_varies, q.facing_varies)) * give.y;
    return max(dp, df);
}

kernel void sanguine_denoise_leeway(
    constant GpuParams& gp [[buffer(0)]],
    device const GpuDot* dots [[buffer(1)]],
    device float2* give_out [[buffer(2)]],
    uint2 gid [[thread_position_in_grid]]) {

    if (gid.x >= gp.width || gid.y >= gp.height) return;
    int w = int(gp.width), h = int(gp.height);
    int x = int(gid.x), y = int(gid.y);
    uint idx = gid.y * gp.width + gid.x;
    GpuDot p = dots[idx];
    GpuDot dl = dots[uint(y * w + near_i(x, -1, w))];
    GpuDot dr = dots[uint(y * w + near_i(x, 1, w))];
    GpuDot du = dots[uint(near_i(y, -1, h) * w + x)];
    GpuDot dd = dots[uint(near_i(y, 1, h) * w + x)];

    float3 pp = float3(p.paint_x, p.paint_y, p.paint_z);
    float3 pf = float3(p.facing_x, p.facing_y, p.facing_z);
    float paint = min(apart3(pp, float3(dl.paint_x, dl.paint_y, dl.paint_z)),
                      apart3(pp, float3(dr.paint_x, dr.paint_y, dr.paint_z)))
                + min(apart3(pp, float3(du.paint_x, du.paint_y, du.paint_z)),
                      apart3(pp, float3(dd.paint_x, dd.paint_y, dd.paint_z)));
    float facing = min(apart3(pf, float3(dl.facing_x, dl.facing_y, dl.facing_z)),
                       apart3(pf, float3(dr.facing_x, dr.facing_y, dr.facing_z)))
                 + min(apart3(pf, float3(du.facing_x, du.facing_y, du.facing_z)),
                       apart3(pf, float3(dd.facing_x, dd.facing_y, dd.facing_z)));

    float3 m = 0.5f * (float3(p.one_x, p.one_y, p.one_z) + float3(p.two_x, p.two_y, p.two_z));
    float grain = p.vary_x + p.vary_y + p.vary_z;
    float light = dot(m, m);
    float wide = 0.01f * (1.0f + min(400.0f * grain / max(light, 1e-6f), 30.0f));
    const float sh2 = 0.36f; // SHOWN * SHOWN = 0.6^2
    give_out[idx] = float2(
        1.0f / (sh2 * max(0.001f, max(p.paint_varies, paint))),
        1.0f / (sh2 * max(wide, max(p.facing_varies, facing)))
    );
}

inline void write_srgb_pixel(device uchar* out_rgb, uint idx, float3 linear_rgb) {
    float3 c = tone_map(linear_rgb);
    out_rgb[idx * 3u + 0u] = uchar(clamp(to_display_f(c.x) * 255.0f + 0.5f, 0.0f, 255.0f));
    out_rgb[idx * 3u + 1u] = uchar(clamp(to_display_f(c.y) * 255.0f + 0.5f, 0.0f, 255.0f));
    out_rgb[idx * 3u + 2u] = uchar(clamp(to_display_f(c.z) * 255.0f + 0.5f, 0.0f, 255.0f));
}

kernel void sanguine_denoise_nlm(
    constant GpuParams& gp [[buffer(0)]],
    device const GpuDot* dots [[buffer(1)]],
    device const float2* give_buf [[buffer(2)]],
    device uchar* out_rgb [[buffer(3)]],
    uint2 gid [[thread_position_in_grid]]) {

    if (gid.x >= gp.width || gid.y >= gp.height) return;
    int w = int(gp.width), h = int(gp.height);
    int x = int(gid.x), y = int(gid.y);
    uint idx = gid.y * gp.width + gid.x;
    GpuDot pk = dots[idx];
    if (pk.is_sky != 0.0f) {
        write_srgb_pixel(out_rgb, idx, float3(pk.one_x, pk.one_y, pk.one_z));
        return;
    }

    float2 g_k = give_buf[idx];
    // Analytical (0, 0) self-weight (likeness(0) == 1.0), plus 88 multi-scale stride-2 neighbors
    // (dense 5x5 core + stride-2 outer grid across full REACH=8 footprint = 3.25x fewer reads).
    float3 s0 = float3(pk.one_x, pk.one_y, pk.one_z); float w0 = 1.0f;
    float3 s1 = float3(pk.two_x, pk.two_y, pk.two_z); float w1 = 1.0f;
    const float inv_patch = 1.0f / 25.0f;

    for (int dy = -8; dy <= 8; ++dy) {
        int ty = y + dy;
        if (ty < 0 || ty >= h) continue;
        int ay = abs(dy);
        bool dy_even = ((ay & 1) == 0);
        for (int dx = -8; dx <= 8; ++dx) {
            if (dx == 0 && dy == 0) continue;
            int ax = abs(dx);
            if (!((ax <= 2 && ay <= 2) || (dy_even && ((ax & 1) == 0)))) continue;
            int tx = x + dx;
            if (tx < 0 || tx >= w) continue;
            device const GpuDot& q = dots[uint(ty * w + tx)];
            float shown = unlike_dots(pk, q, g_k);
            if (shown >= 12.0f) continue;

            float2 psum = float2(0.0f);
            for (int py = -2; py <= 2; ++py) {
                int rf = near_i(y, py, h);
                int rt = near_i(rf, dy, h);
                uint rf_off = uint(rf * w);
                uint rt_off = uint(rt * w);
                for (int px = -2; px <= 2; ++px) {
                    int cf = near_i(x, px, w);
                    int ct = near_i(cf, dx, w);
                    psum += differ_dots(dots[rf_off + uint(cf)], dots[rt_off + uint(ct)]);
                }
            }
            float a = max(psum.x * inv_patch, shown);
            float b = max(psum.y * inv_patch, shown);
            if (a < 12.0f || b < 12.0f) {
                float by_one = (a <= 0.0f) ? 1.0f : ((a >= 12.0f) ? 0.0f : exp(-a));
                float by_two = (b <= 0.0f) ? 1.0f : ((b >= 12.0f) ? 0.0f : exp(-b));
                s0 += float3(q.one_x, q.one_y, q.one_z) * by_two;
                w0 += by_two;
                s1 += float3(q.two_x, q.two_y, q.two_z) * by_one;
                w1 += by_one;
            }
        }
    }

    float3 clean_rgb = 0.5f * (s0 / max(w0, 1e-12f) + s1 / max(w1, 1e-12f));
    write_srgb_pixel(out_rgb, idx, clean_rgb);
}

kernel void sanguine_tonemap_raw(
    constant GpuParams& gp [[buffer(0)]],
    device const GpuDot* dots [[buffer(1)]],
    device uchar* out_rgb [[buffer(2)]],
    uint2 gid [[thread_position_in_grid]]) {

    if (gid.x >= gp.width || gid.y >= gp.height) return;
    uint idx = gid.y * gp.width + gid.x;
    GpuDot d = dots[idx];
    float more = float((gp.paths + 1u) / 2u) / float(max(gp.paths, 1u));
    float3 rgb = mix(float3(d.two_x, d.two_y, d.two_z), float3(d.one_x, d.one_y, d.one_z), more);
    write_srgb_pixel(out_rgb, idx, rgb);
}
