#ifndef SANGUINE_GPU_TYPES_H
#define SANGUINE_GPU_TYPES_H

#include <stdint.h>

typedef struct GpuNode {
    float min_x, min_y, min_z;
    uint32_t first;
    float max_x, max_y, max_z;
    uint32_t count;
} GpuNode;

typedef struct GpuTriGeo {
    float ax, ay, az;
    uint32_t flags;
    float e1x, e1y, e1z;
    uint32_t orig_id;
    float e2x, e2y, e2z;
    float pad;
} GpuTriGeo;

typedef struct GpuTriNorm {
    float n0x, n0y, n0z, sx;
    float n1x, n1y, n1z, sy;
    float n2x, n2y, n2z, sz;
} GpuTriNorm;

typedef struct GpuTriUv {
    float u0, v0, u1, v1;
    float u2, v2, pad0, pad1;
} GpuTriUv;

typedef struct GpuTriLean {
    float l0x, l0y, l0z, l0w;
    float l1x, l1y, l1z, l1w;
    float l2x, l2y, l2z, l2w;
} GpuTriLean;

typedef struct GpuTriTint {
    float t0x, t0y, t0z, p0;
    float t1x, t1y, t1z, p1;
    float t2x, t2y, t2z, p2;
} GpuTriTint;

typedef struct GpuLook {
    float color_x, color_y, color_z, metal;
    float glow_x, glow_y, glow_z, alpha;
    float dense_x, dense_y, dense_z, clear;
    float bright_x, bright_y, bright_z, fade;
    float ior, kept, whole, far_dist;
    float film, bands, sheen, gloss;
    float pat_scale, pat_contrast, coat_v, rim_v;
    float base_x, base_y, base_z, inv_kept;
    float many_x, many_y, many_z, inv_caught;
    uint32_t slide, wrap, pat_kind, flags;
    float mirror[16];
    float edge[16];
} GpuLook;

typedef struct GpuWrapDesc {
    uint32_t look_off, look_w, look_h, grade_base;
    uint32_t bump_off, bump_w, bump_h, has_bump;
    uint32_t surf_off, surf_w, surf_h, has_surf;
} GpuWrapDesc;

typedef struct GpuSlideDesc {
    float corner_x, corner_y, corner_z, glows;
    float across_x, across_y, across_z, inv_across_sq;
    float down_x, down_y, down_z, inv_down_sq;
    uint32_t rgb_off, width, height, pad;
} GpuSlideDesc;

typedef struct GpuLamp {
    float corner_x, corner_y, corner_z, inv_across_sq;
    float across_x, across_y, across_z, inv_down_sq;
    float down_x, down_y, down_z, pad0;
    float light_x, light_y, light_z, pad1;
    float normal_x, normal_y, normal_z, pad2;
} GpuLamp;

typedef struct GpuGlow {
    float toward_x, toward_y, toward_z, edge;
    float light_x, light_y, light_z, pad;
} GpuGlow;

typedef struct GpuParams {
    float eye_x, eye_y, eye_z, lens;
    float fwd_x, fwd_y, fwd_z, far_dist;
    float right_x, right_y, right_z, tall;
    float up_x, up_y, up_z, aspect;
    float above_x, above_y, above_z, exposure;
    float below_x, below_y, below_z, floor_z;
    float back_x, back_y, back_z, fade;
    float mid_x, mid_y, mid_z, eps;
    float origin_x, origin_y, origin_z, dx_dz_bound;
    uint32_t width, height, paths, bounces;
    uint32_t seed_lo, seed_hi, lamp_count, glow_count;
    uint32_t flags, chalk_idx, path_start, path_count;
    int32_t sbox_x0, sbox_y0, sbox_x1, sbox_y1;
    float inv_lamp_count;
    uint32_t adaptive, look_count, tri_count;
    uint32_t node_count, wrap_count, slide_count, tex_len;
} GpuParams;

typedef struct GpuTally {
    float light0_x, light0_y, light0_z, paint_sq;
    float light1_x, light1_y, light1_z, facing_sq;
    float grp0_x, grp0_y, grp0_z;
    uint32_t grp_c0;
    float grp1_x, grp1_y, grp1_z;
    uint32_t grp_c1;
    float gmean_x, gmean_y, gmean_z;
    uint32_t grp_k;
    float sq_x, sq_y, sq_z, pad0;
    float paint_x, paint_y, paint_z, pad1;
    float facing_x, facing_y, facing_z, pad2;
    uint32_t count, done_flag, hard_flag, hit_any;
    uint32_t rng_lo, rng_hi, pattern_lo, pattern_hi;
} GpuTally;

typedef struct GpuDot {
    float one_x, one_y, one_z, paint_varies;
    float two_x, two_y, two_z, facing_varies;
    float vary_x, vary_y, vary_z, is_sky;
    float paint_x, paint_y, paint_z, pad0;
    float facing_x, facing_y, facing_z, pad1;
} GpuDot;

#endif
