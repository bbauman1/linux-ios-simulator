// Laying a see-through layer over what is below is a large part of every page that fades. Skia does it four pixels at a time;
// this is the same sum, to the last bit, for wider registers. It replaces Skia's through the linker.
#include "src/core/SkBlitRow.h"

// By feature level, as in glass.cpp.
#if defined(__x86_64__) && defined(__linux__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif

SR_CLONES static void blend_layer_row(uint32_t *__restrict d, const SkPMColor *__restrict s, int count, U8CPU alpha) {
    const uint32_t a = alpha + 1, half = 0x00FF00FF;
    for (int i = 0; i < count; i++) {
        uint32_t rest = 0xFFFF - (s[i] >> 24) * a;
        rest = (rest + (rest >> 8)) >> 8;
        const uint32_t rb = (s[i] & half) * a + (d[i] & half) * rest, ag = (s[i] >> 8 & half) * a + (d[i] >> 8 & half) * rest;
        d[i] = (rb >> 8 & half) | (ag & ~half);
    }
}

extern "C" {
SkBlitRow::Proc32 __real__ZN9SkBlitRow9Factory32Ej(unsigned flags);
SkBlitRow::Proc32 __wrap__ZN9SkBlitRow9Factory32Ej(unsigned flags) {
    if (flags == (SkBlitRow::kGlobalAlpha_Flag32 | SkBlitRow::kSrcPixelAlpha_Flag32)) return blend_layer_row;
    return __real__ZN9SkBlitRow9Factory32Ej(flags);
}
}
