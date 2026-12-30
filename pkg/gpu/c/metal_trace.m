#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "gpu_types.h"
#include "metal_shader.h"

/* Compile-time ABI layout verification matching Blood `@repr(C)` structs in `pkg/core/trace/gpu_pack.blood`. */
_Static_assert(sizeof(GpuNode) == 32, "GpuNode size mismatch");
_Static_assert(sizeof(GpuTriGeo) == 48, "GpuTriGeo size mismatch");
_Static_assert(sizeof(GpuTriNorm) == 48, "GpuTriNorm size mismatch");
_Static_assert(sizeof(GpuTriUv) == 32, "GpuTriUv size mismatch");
_Static_assert(sizeof(GpuTriLean) == 48, "GpuTriLean size mismatch");
_Static_assert(sizeof(GpuTriTint) == 48, "GpuTriTint size mismatch");
_Static_assert(sizeof(GpuLook) == 288, "GpuLook size mismatch");
_Static_assert(sizeof(GpuWrapDesc) == 48, "GpuWrapDesc size mismatch");
_Static_assert(sizeof(GpuSlideDesc) == 64, "GpuSlideDesc size mismatch");
_Static_assert(sizeof(GpuLamp) == 80, "GpuLamp size mismatch");
_Static_assert(sizeof(GpuGlow) == 32, "GpuGlow size mismatch");
_Static_assert(sizeof(GpuParams) == 240, "GpuParams size mismatch");
_Static_assert(sizeof(GpuTally) == 160, "GpuTally size mismatch");
_Static_assert(sizeof(GpuDot) == 80, "GpuDot size mismatch");

@interface SanguineCachedScene : NSObject
@property (nonatomic, assign) uint64_t keyLo;
@property (nonatomic, assign) uint64_t keyHi;
@property (nonatomic, assign) uint64_t useTick;
@property (nonatomic, assign) uint32_t nodeCount;
@property (nonatomic, assign) uint32_t triCount;
@property (nonatomic, assign) uint32_t lookCount;
@property (nonatomic, assign) uint32_t wrapCount;
@property (nonatomic, assign) uint32_t slideCount;
@property (nonatomic, assign) uint32_t texLen;
@property (nonatomic, strong) id<MTLBuffer> nodes;
@property (nonatomic, strong) id<MTLBuffer> tris;
@property (nonatomic, strong) id<MTLBuffer> norms;
@property (nonatomic, strong) id<MTLBuffer> uvs;
@property (nonatomic, strong) id<MTLBuffer> leans;
@property (nonatomic, strong) id<MTLBuffer> tints;
@property (nonatomic, strong) id<MTLBuffer> looks;
@property (nonatomic, strong) id<MTLBuffer> wraps;
@property (nonatomic, strong) id<MTLBuffer> slides;
@property (nonatomic, strong) id<MTLBuffer> texBytes;
@property (nonatomic, strong) id accel; /* id<MTLAccelerationStructure> on macOS 12+ HW RT */
@end

@implementation SanguineCachedScene
@end

@interface SanguineMetalState : NSObject
@property (nonatomic, assign) int32_t status; /* 0 = init error, 1 = ready, 2 = no device / disabled */
@property (nonatomic, assign) BOOL useHwRt;
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@property (nonatomic, strong) id<MTLComputePipelineState> psoTrace;
@property (nonatomic, strong) id<MTLComputePipelineState> psoFinalize;
@property (nonatomic, strong) id<MTLComputePipelineState> psoLeeway;
@property (nonatomic, strong) id<MTLComputePipelineState> psoNlm;
@property (nonatomic, strong) id<MTLComputePipelineState> psoTonemap;
@property (nonatomic, strong) id<MTLBuffer> dummyBuf;
@property (nonatomic, strong) NSMutableArray<SanguineCachedScene *> *scenes;
@property (nonatomic, assign) uint64_t tick;
/* Reusable frame scratch buffers (resized only when pixel count grows). */
@property (nonatomic, assign) size_t scratchPixels;
@property (nonatomic, strong) id<MTLBuffer> tallyBuf;
@property (nonatomic, strong) id<MTLBuffer> dotBuf;
@property (nonatomic, strong) id<MTLBuffer> giveBuf;
@property (nonatomic, strong) id<MTLBuffer> outBuf;
@end

@implementation SanguineMetalState
@end

static BOOL compile_pipelines(
    id<MTLDevice> dev, NSString *src, BOOL hwRt,
    NSMutableArray<id<MTLComputePipelineState>> *outPsos, BOOL logError
) {
    [outPsos removeAllObjects];
    MTLCompileOptions *opts = [[MTLCompileOptions alloc] init];
    opts.preprocessorMacros = @{ @"SANGUINE_HW_RT": hwRt ? @1 : @0 };
    NSError *err = nil;
    id<MTLLibrary> lib = [dev newLibraryWithSource:src options:opts error:&err];
    if (lib == nil) {
        if (logError && err != nil) {
            fprintf(stderr, "sanguine metal: shader compile failed (hwrt=%d): %s\n",
                    hwRt ? 1 : 0, [[err localizedDescription] UTF8String]);
        }
        return NO;
    }
    NSArray<NSString *> *names = @[
        @"sanguine_path_trace",
        @"sanguine_finalize_dots",
        @"sanguine_denoise_leeway",
        @"sanguine_denoise_nlm",
        @"sanguine_tonemap_raw"
    ];
    for (NSString *fnName in names) {
        id<MTLFunction> fn = [lib newFunctionWithName:fnName];
        if (fn == nil) {
            if (logError) fprintf(stderr, "sanguine metal: missing kernel %s\n", [fnName UTF8String]);
            return NO;
        }
        id<MTLComputePipelineState> pso = [dev newComputePipelineStateWithFunction:fn error:&err];
        if (pso == nil) {
            if (logError) {
                fprintf(stderr, "sanguine metal: pipeline failed for %s: %s\n",
                        [fnName UTF8String], err ? [[err localizedDescription] UTF8String] : "unknown");
            }
            return NO;
        }
        [outPsos addObject:pso];
    }
    return YES;
}

static SanguineMetalState *sanguine_state(void) {
    static SanguineMetalState *state = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        @autoreleasepool {
            state = [[SanguineMetalState alloc] init];
            state.status = 2;
            state.useHwRt = NO;
            state.scenes = [NSMutableArray arrayWithCapacity:2];

            const char *no_gpu = getenv("SANGUINE_NO_GPU");
            if (no_gpu != NULL && no_gpu[0] != '\0' && strcmp(no_gpu, "0") != 0) {
                return;
            }

            id<MTLDevice> dev = MTLCreateSystemDefaultDevice();
            if (dev == nil) {
                return;
            }

            id<MTLCommandQueue> q = [dev newCommandQueue];
            if (q == nil) {
                state.status = 0;
                return;
            }

            NSString *src = [NSString stringWithUTF8String:SANGUINE_MSL_SOURCE];
            NSMutableArray<id<MTLComputePipelineState>> *psos = [NSMutableArray arrayWithCapacity:5];

            /* Prefer Apple Silicon hardware ray tracing when supported, with automatic fallback to software BVH2. */
            BOOL wantHwRt = NO;
            const char *no_hwrt = getenv("SANGUINE_NO_HWRT");
            BOOL hwrtAllowed = (no_hwrt == NULL || no_hwrt[0] == '\0' || strcmp(no_hwrt, "0") == 0);
            if (@available(macOS 12.0, *)) {
                if (hwrtAllowed && dev.supportsRaytracing) {
                    wantHwRt = YES;
                }
            }

            BOOL compiled = NO;
            BOOL activeHwRt = NO;
            if (wantHwRt) {
                compiled = compile_pipelines(dev, src, YES, psos, NO);
                if (compiled) {
                    activeHwRt = YES;
                }
            }
            if (!compiled) {
                compiled = compile_pipelines(dev, src, NO, psos, YES);
            }
            if (!compiled) {
                state.status = 0;
                return;
            }

            id<MTLBuffer> dummy = [dev newBufferWithLength:64 options:MTLResourceStorageModeShared];
            if (dummy == nil) {
                state.status = 0;
                return;
            }
            memset([dummy contents], 0, 64);

            state.device = dev;
            state.queue = q;
            state.useHwRt = activeHwRt;
            state.psoTrace = psos[0];
            state.psoFinalize = psos[1];
            state.psoLeeway = psos[2];
            state.psoNlm = psos[3];
            state.psoTonemap = psos[4];
            state.dummyBuf = dummy;
            state.status = 1;
        }
    });
    return state;
}

static id<MTLBuffer> upload_or_dummy(SanguineMetalState *st, const void *ptr, size_t bytes) {
    if (ptr == NULL || bytes == 0) {
        return st.dummyBuf;
    }
    return [st.device newBufferWithBytes:ptr length:bytes options:MTLResourceStorageModeShared];
}

static SanguineCachedScene *find_scene_locked(SanguineMetalState *st, uint64_t key_lo, uint64_t key_hi) {
    for (SanguineCachedScene *sc in st.scenes) {
        if (sc.keyLo == key_lo && sc.keyHi == key_hi) {
            st.tick += 1;
            sc.useTick = st.tick;
            return sc;
        }
    }
    return nil;
}

static void dispatch_2d(id<MTLComputeCommandEncoder> enc, id<MTLComputePipelineState> pso, uint32_t w, uint32_t h) {
    [enc setComputePipelineState:pso];
    NSUInteger tw = 16;
    NSUInteger th = 16;
    NSUInteger maxT = pso.maxTotalThreadsPerThreadgroup;
    while (tw * th > maxT && th > 1) {
        th >>= 1;
    }
    MTLSize groups = MTLSizeMake(((NSUInteger)w + tw - 1) / tw, ((NSUInteger)h + th - 1) / th, 1);
    MTLSize tg = MTLSizeMake(tw, th, 1);
    [enc dispatchThreadgroups:groups threadsPerThreadgroup:tg];
}

int32_t sc_gpu_available(void) {
    const char *no_gpu = getenv("SANGUINE_NO_GPU");
    if (no_gpu != NULL && no_gpu[0] != '\0' && strcmp(no_gpu, "0") != 0) {
        return 0;
    }
    SanguineMetalState *st = sanguine_state();
    return (st.status == 1) ? 1 : 0;
}

int32_t sc_gpu_validate_shader(void) {
    SanguineMetalState *st = sanguine_state();
    return st.status;
}

int32_t sc_gpu_has_scene(uint64_t key_lo, uint64_t key_hi) {
    SanguineMetalState *st = sanguine_state();
    if (st.status != 1) return 0;
    @synchronized(st) {
        return (find_scene_locked(st, key_lo, key_hi) != nil) ? 1 : 0;
    }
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
    SanguineMetalState *st = sanguine_state();
    if (st.status != 1 || node_count == 0 || tri_count == 0 || norm_count != tri_count || look_count == 0) {
        return 0;
    }
    @autoreleasepool {
        @synchronized(st) {
            if (find_scene_locked(st, key_lo, key_hi) != nil) {
                return 1;
            }
            SanguineCachedScene *sc = [[SanguineCachedScene alloc] init];
            sc.keyLo = key_lo;
            sc.keyHi = key_hi;
            st.tick += 1;
            sc.useTick = st.tick;
            sc.nodeCount = (uint32_t)node_count;
            sc.triCount = (uint32_t)tri_count;
            sc.lookCount = (uint32_t)look_count;
            sc.wrapCount = (uint32_t)wrap_count;
            sc.slideCount = (uint32_t)slide_count;
            sc.texLen = (uint32_t)tex_len;

            sc.nodes = upload_or_dummy(st, nodes, node_count * sizeof(GpuNode));
            sc.tris = upload_or_dummy(st, tris, tri_count * sizeof(GpuTriGeo));
            sc.norms = upload_or_dummy(st, norms, norm_count * sizeof(GpuTriNorm));
            sc.uvs = upload_or_dummy(st, uvs, uv_count * sizeof(GpuTriUv));
            sc.leans = upload_or_dummy(st, leans, lean_count * sizeof(GpuTriLean));
            sc.tints = upload_or_dummy(st, tints, tint_count * sizeof(GpuTriTint));
            sc.looks = upload_or_dummy(st, looks, look_count * sizeof(GpuLook));
            sc.wraps = upload_or_dummy(st, wraps, wrap_count * sizeof(GpuWrapDesc));
            sc.slides = upload_or_dummy(st, slides, slide_count * sizeof(GpuSlideDesc));
            sc.texBytes = upload_or_dummy(st, tex_bytes, tex_len);

            if (!sc.nodes || !sc.tris || !sc.norms || !sc.uvs || !sc.leans ||
                !sc.tints || !sc.looks || !sc.wraps || !sc.slides || !sc.texBytes) {
                return 0;
            }

            /* Build and cache GPU-private hardware ray-tracing acceleration structure once per scene. */
            if (st.useHwRt) {
                if (@available(macOS 12.0, *)) {
                    size_t vtxBytes = tri_count * 3 * sizeof(float) * 3;
                    id<MTLBuffer> vtxBuf = [st.device newBufferWithLength:vtxBytes options:MTLResourceStorageModeShared];
                    if (vtxBuf == nil) return 0;
                    const GpuTriGeo *tg = (const GpuTriGeo *)tris;
                    float *dst = (float *)[vtxBuf contents];
                    for (size_t ti = 0; ti < tri_count; ++ti) {
                        float ax = tg[ti].ax, ay = tg[ti].ay, az = tg[ti].az;
                        size_t base = ti * 9;
                        dst[base + 0] = ax;
                        dst[base + 1] = ay;
                        dst[base + 2] = az;
                        dst[base + 3] = ax + tg[ti].e1x;
                        dst[base + 4] = ay + tg[ti].e1y;
                        dst[base + 5] = az + tg[ti].e1z;
                        dst[base + 6] = ax + tg[ti].e2x;
                        dst[base + 7] = ay + tg[ti].e2y;
                        dst[base + 8] = az + tg[ti].e2z;
                    }

                    MTLAccelerationStructureTriangleGeometryDescriptor *geo =
                        [MTLAccelerationStructureTriangleGeometryDescriptor descriptor];
                    geo.vertexBuffer = vtxBuf;
                    geo.vertexBufferOffset = 0;
                    geo.vertexFormat = MTLAttributeFormatFloat3;
                    geo.vertexStride = sizeof(float) * 3;
                    geo.triangleCount = (NSUInteger)tri_count;
                    geo.opaque = YES;
                    geo.allowDuplicateIntersectionFunctionInvocation = NO;

                    MTLPrimitiveAccelerationStructureDescriptor *desc =
                        [MTLPrimitiveAccelerationStructureDescriptor descriptor];
                    desc.geometryDescriptors = @[geo];
#ifdef __MAC_13_0
                    if (@available(macOS 13.0, *)) {
                        desc.usage = MTLAccelerationStructureUsagePreferFastTrace;
                    }
#endif

                    MTLAccelerationStructureSizes sizes = [st.device accelerationStructureSizesWithDescriptor:desc];
                    id<MTLAccelerationStructure> accel =
                        [st.device newAccelerationStructureWithSize:sizes.accelerationStructureSize];
                    id<MTLBuffer> scratch =
                        [st.device newBufferWithLength:sizes.buildScratchBufferSize options:MTLResourceStorageModePrivate];
                    if (accel == nil || scratch == nil) return 0;

                    id<MTLCommandBuffer> cmd = [st.queue commandBuffer];
                    if (cmd == nil) return 0;
                    id<MTLAccelerationStructureCommandEncoder> asEnc = [cmd accelerationStructureCommandEncoder];
                    if (asEnc == nil) return 0;
                    [asEnc buildAccelerationStructure:accel descriptor:desc scratchBuffer:scratch scratchBufferOffset:0];
                    [asEnc endEncoding];
                    [cmd commit];
                    [cmd waitUntilCompleted];
                    if (cmd.status != MTLCommandBufferStatusCompleted) return 0;
                    sc.accel = accel;
                }
            }

            if (st.scenes.count >= 2) {
                NSUInteger evict = 0;
                if (st.scenes[1].useTick < st.scenes[0].useTick) evict = 1;
                [st.scenes removeObjectAtIndex:evict];
            }
            [st.scenes addObject:sc];
            return 1;
        }
    }
}

int32_t sc_gpu_render(
    uint64_t key_lo, uint64_t key_hi,
    const void *params_ptr,
    const void *ground_look_ptr,
    const void *lamps, size_t lamp_count,
    const void *glows, size_t glow_count,
    uint8_t *out_rgb, size_t out_rgb_len
) {
    SanguineMetalState *st = sanguine_state();
    if (st.status != 1 || params_ptr == NULL || ground_look_ptr == NULL || out_rgb == NULL) {
        return 0;
    }

    @autoreleasepool {
        @synchronized(st) {
            SanguineCachedScene *sc = find_scene_locked(st, key_lo, key_hi);
            if (sc == nil) {
                return 0;
            }

            GpuParams gp;
            memcpy(&gp, params_ptr, sizeof(GpuParams));
            GpuLook ground;
            memcpy(&ground, ground_look_ptr, sizeof(GpuLook));

            size_t pixels = (size_t)gp.width * (size_t)gp.height;
            if (pixels == 0 || out_rgb_len != pixels * 3) {
                return 0;
            }

            gp.node_count = sc.nodeCount;
            gp.tri_count = sc.triCount;
            gp.look_count = sc.lookCount;
            gp.wrap_count = sc.wrapCount;
            gp.slide_count = sc.slideCount;
            gp.tex_len = sc.texLen;

            /* Ensure reusable scratch buffers fit this frame. */
            if (pixels > st.scratchPixels) {
                id<MTLBuffer> tb = [st.device newBufferWithLength:pixels * sizeof(GpuTally) options:MTLResourceStorageModePrivate];
                id<MTLBuffer> db = [st.device newBufferWithLength:pixels * sizeof(GpuDot) options:MTLResourceStorageModePrivate];
                id<MTLBuffer> gb = [st.device newBufferWithLength:pixels * sizeof(float) * 2 options:MTLResourceStorageModePrivate];
                id<MTLBuffer> ob = [st.device newBufferWithLength:pixels * 3 options:MTLResourceStorageModeShared];
                if (!tb || !db || !gb || !ob) {
                    return 0;
                }
                st.tallyBuf = tb;
                st.dotBuf = db;
                st.giveBuf = gb;
                st.outBuf = ob;
                st.scratchPixels = pixels;
            }

            id<MTLBuffer> lampBuf = upload_or_dummy(st, lamps, lamp_count * sizeof(GpuLamp));
            id<MTLBuffer> glowBuf = upload_or_dummy(st, glows, glow_count * sizeof(GpuGlow));
            if (!lampBuf || !glowBuf) {
                return 0;
            }

            /* Dispatch path tracing in pipelined watchdog-safe chunks (no inter-chunk CPU stalls). */
            const uint32_t CHUNK = st.useHwRt ? 32u : 16u;
            uint32_t total_paths = gp.paths > 0 ? gp.paths : 1;
            NSMutableArray<id<MTLCommandBuffer>> *cmds = [NSMutableArray arrayWithCapacity:(total_paths + CHUNK - 1) / CHUNK];
            for (uint32_t p0 = 0; p0 < total_paths; p0 += CHUNK) {
                uint32_t pn = total_paths - p0;
                if (pn > CHUNK) pn = CHUNK;
                gp.path_start = p0;
                gp.path_count = pn;

                id<MTLCommandBuffer> cmd = [st.queue commandBuffer];
                if (cmd == nil) return 0;
                id<MTLComputeCommandEncoder> enc = [cmd computeCommandEncoder];
                if (enc == nil) return 0;

                [enc setBytes:&gp length:sizeof(GpuParams) atIndex:0];
                [enc setBytes:&ground length:sizeof(GpuLook) atIndex:1];
                [enc setBuffer:sc.nodes offset:0 atIndex:2];
                [enc setBuffer:sc.tris offset:0 atIndex:3];
                [enc setBuffer:sc.norms offset:0 atIndex:4];
                [enc setBuffer:sc.uvs offset:0 atIndex:5];
                [enc setBuffer:sc.leans offset:0 atIndex:6];
                [enc setBuffer:sc.tints offset:0 atIndex:7];
                [enc setBuffer:sc.looks offset:0 atIndex:8];
                [enc setBuffer:sc.wraps offset:0 atIndex:9];
                [enc setBuffer:sc.slides offset:0 atIndex:10];
                [enc setBuffer:sc.texBytes offset:0 atIndex:11];
                [enc setBuffer:lampBuf offset:0 atIndex:12];
                [enc setBuffer:glowBuf offset:0 atIndex:13];
                [enc setBuffer:st.tallyBuf offset:0 atIndex:14];
                if (st.useHwRt) {
                    if (@available(macOS 12.0, *)) {
                        id<MTLAccelerationStructure> as = (id<MTLAccelerationStructure>)sc.accel;
                        if (as == nil) {
                            [enc endEncoding];
                            return 0;
                        }
                        [enc setAccelerationStructure:as atBufferIndex:15];
                        [enc useResource:as usage:MTLResourceUsageRead];
                    }
                }
                dispatch_2d(enc, st.psoTrace, gp.width, gp.height);
                [enc endEncoding];

                /* On the final chunk, chain finalize + denoise/tonemap into the same command buffer. */
                if (p0 + pn >= total_paths) {
                    id<MTLComputeCommandEncoder> fin = [cmd computeCommandEncoder];
                    [fin setBytes:&gp length:sizeof(GpuParams) atIndex:0];
                    [fin setBuffer:st.tallyBuf offset:0 atIndex:1];
                    [fin setBuffer:st.dotBuf offset:0 atIndex:2];
                    dispatch_2d(fin, st.psoFinalize, gp.width, gp.height);
                    [fin endEncoding];

                    if ((gp.flags & 1u) != 0u && total_paths >= 4u) {
                        id<MTLComputeCommandEncoder> lw = [cmd computeCommandEncoder];
                        [lw setBytes:&gp length:sizeof(GpuParams) atIndex:0];
                        [lw setBuffer:st.dotBuf offset:0 atIndex:1];
                        [lw setBuffer:st.giveBuf offset:0 atIndex:2];
                        dispatch_2d(lw, st.psoLeeway, gp.width, gp.height);
                        [lw endEncoding];

                        id<MTLComputeCommandEncoder> nlm = [cmd computeCommandEncoder];
                        [nlm setBytes:&gp length:sizeof(GpuParams) atIndex:0];
                        [nlm setBuffer:st.dotBuf offset:0 atIndex:1];
                        [nlm setBuffer:st.giveBuf offset:0 atIndex:2];
                        [nlm setBuffer:st.outBuf offset:0 atIndex:3];
                        dispatch_2d(nlm, st.psoNlm, gp.width, gp.height);
                        [nlm endEncoding];
                    } else {
                        id<MTLComputeCommandEncoder> tm = [cmd computeCommandEncoder];
                        [tm setBytes:&gp length:sizeof(GpuParams) atIndex:0];
                        [tm setBuffer:st.dotBuf offset:0 atIndex:1];
                        [tm setBuffer:st.outBuf offset:0 atIndex:2];
                        dispatch_2d(tm, st.psoTonemap, gp.width, gp.height);
                        [tm endEncoding];
                    }
                }

                [cmd commit];
                [cmds addObject:cmd];
            }

            [[cmds lastObject] waitUntilCompleted];
            for (id<MTLCommandBuffer> cmd in cmds) {
                if (cmd.status != MTLCommandBufferStatusCompleted) {
                    return 0;
                }
            }

            memcpy(out_rgb, [st.outBuf contents], out_rgb_len);
            return 1;
        }
    }
}
