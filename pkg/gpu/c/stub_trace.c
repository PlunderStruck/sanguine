#include <stddef.h>
#include <stdint.h>

/* No-op CPU-fallback stub for non-macOS platforms (Linux, Windows).
 * Keeps Linux/Windows single-binary builds free of any extra runtime library dependencies. */

int32_t sc_gpu_available(void) { return 0; }

/* Returns 2 = no GPU device on this platform (distinct from 0 = shader compile error, 1 = OK). */
int32_t sc_gpu_validate_shader(void) { return 2; }

int32_t sc_gpu_has_scene(uint64_t key_lo, uint64_t key_hi) {
    (void)key_lo;
    (void)key_hi;
    return 0;
}

int32_t sc_gpu_upload_scene(
    uint64_t key_lo, uint64_t key_hi,
    const void *nodes, size_t node_count,
    const void *tris, size_t tri_count,
    const void *norms, size_t norm_count,
    const void *uvs, size_t uv_count,
    const void *leans, size_t lean_count,
    const void *tints, size_t tint_count,
    const void *looks, size_t look_count,
    const void *wraps, size_t wrap_count,
    const void *slides, size_t slide_count,
    const uint8_t *tex_bytes, size_t tex_len
) {
    (void)key_lo; (void)key_hi;
    (void)nodes; (void)node_count;
    (void)tris; (void)tri_count;
    (void)norms; (void)norm_count;
    (void)uvs; (void)uv_count;
    (void)leans; (void)lean_count;
    (void)tints; (void)tint_count;
    (void)looks; (void)look_count;
    (void)wraps; (void)wrap_count;
    (void)slides; (void)slide_count;
    (void)tex_bytes; (void)tex_len;
    return 0;
}

int32_t sc_gpu_render(
    uint64_t key_lo, uint64_t key_hi,
    const void *params,
    const void *ground_look,
    const void *lamps, size_t lamp_count,
    const void *glows, size_t glow_count,
    uint8_t *out_rgb, size_t out_rgb_len
) {
    (void)key_lo; (void)key_hi;
    (void)params; (void)ground_look;
    (void)lamps; (void)lamp_count;
    (void)glows; (void)glow_count;
    (void)out_rgb; (void)out_rgb_len;
    return 0;
}
