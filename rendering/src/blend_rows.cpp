// Blending rows of pixels, where Skia is slow. Its own functions are replaced through the linker.

// Laying a see-through layer over what is below is a large part of every page that fades. Skia does it four pixels at a time;
// this is the same sum, to the last bit, for wider registers. It replaces Skia's through the linker.
#include "internal.h"

#include "include/core/SkBlendMode.h"
#include "include/core/SkColorSpace.h"
#include "include/core/SkPaint.h"
#include "include/core/SkShader.h"
#include "src/core/SkArenaAlloc.h"
#include "src/core/SkBlitRow.h"
#include "src/core/SkColorSpacePriv.h"
#include "src/core/SkSpriteBlitter.h"

#include <algorithm>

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

// Keeps the pixels where the picture is solid. The same sum as Skia's.
SR_CLONES static void keep_row(uint32_t *__restrict d, const uint32_t *__restrict s, int count, uint32_t alpha) {
    const uint32_t half = 0x00FF00FF;
    for (int i = 0; i < count; i++) {
        const uint32_t a = ((s[i] >> 24) * alpha + 255) >> 8;
        d[i] = (((d[i] & half) * a + half) >> 8 & half) | (((d[i] >> 8 & half) * a + half) & ~half);
    }
}

// Soft light over solid pixels. There the formula comes down to d + (2s - a) * t, where t only depends on d and on the sign.
// False, and nothing done, if one of the 16 isn't solid.
typedef float Floats __attribute__((vector_size(64)));
typedef int32_t Ints __attribute__((vector_size(64)));
SR_CLONES static bool soft_light_16(uint32_t *__restrict to, const uint32_t *__restrict from, float alpha) {
    Ints d, s;
    std::copy_n((const int32_t *)to, 16, (int32_t *)&d);
    std::copy_n((const int32_t *)from, 16, (int32_t *)&s);
    uint32_t any = 0, all = ~0u;
    for (int i = 0; i < 16; i++) any |= from[i], all &= to[i];
    if (!any) return true;
    if (all >> 24 != 255) return false;
    const Floats a = __builtin_convertvector(s >> 24 & 255, Floats) * (alpha / 255);
    Ints result = d & (int32_t)0xFF000000;
    for (int k = 0; k < 24; k += 8) {
        const Floats m = __builtin_convertvector(d >> k & 255, Floats) * (1 / 255.f);
        const Floats more = 2 * (__builtin_convertvector(s >> k & 255, Floats) * (alpha / 255)) - a;
        const Floats dark = m * (1 - m), deep = (16 * m * m + 4 * m) * (m - 1) + 7 * m, light = __builtin_elementwise_sqrt(m) - m;
        const Ints darker = more <= 0, low = 4 * m <= 1;
        const Floats t = (Floats)((darker & (Ints)dark) | (~darker & ((low & (Ints)deep) | (~low & (Ints)light))));
        const Floats v = __builtin_elementwise_min(__builtin_elementwise_max((m + more * t) * 255 + .5f, (Floats){}), (Floats){} + 255.f);
        result |= __builtin_convertvector(v, Ints) << k;
    }
    std::copy_n((const int32_t *)&result, 16, (int32_t *)to);
    return true;
}

// What labels and colours on glass do with the glass: the sums of glass_blenders() in context.cpp.
#define WITHIN(v, most) __builtin_elementwise_min(__builtin_elementwise_max((v), (Floats){}), (most))  // a function couldn't take such wide vectors
SR_CLONES static void glass_16(uint32_t *__restrict to, const uint32_t *__restrict from, float alpha, int which) {
    uint32_t any = 0;
    for (int i = 0; i < 16; i++) any |= from[i];
    if (!any) return;
    Ints d, s;
    std::copy_n((const int32_t *)to, 16, (int32_t *)&d);
    std::copy_n((const int32_t *)from, 16, (int32_t *)&s);
    const Floats sa = __builtin_convertvector(s >> 24 & 255, Floats) * (alpha / 255), da = __builtin_convertvector(d >> 24 & 255, Floats) * (1 / 255.f), zero = {};
    const float *u = kGlassBlends[which];
    const Floats a = sa * (u[4] + (1 - u[4]) * da) + da * (1 - sa);
    Floats sc[3], dc[3], out[3];
    for (int k = 0; k < 3; k++) sc[k] = __builtin_convertvector(s >> 8 * k & 255, Floats) * (alpha / 255), dc[k] = __builtin_convertvector(d >> 8 * k & 255, Floats) * (1 / 255.f);
    if (which >= 2) {
        const Floats more = (u[3] * (0.2126f * dc[0] + 0.7152f * dc[1] + 0.0722f * dc[2]) - u[2]) * sa, rest = 1 - u[1] * sa;
        for (int k = 0; k < 3; k++) out[k] = WITHIN(sc[k] * u[0] + dc[k] * rest + more, a);
    } else {
        const Floats one = zero + 1, over = 1 / __builtin_elementwise_max(sa, zero + 0.001f), under = 1 / __builtin_elementwise_max(da, zero + 0.001f);
        const bool dark = u[0] > 0;
        Floats c[3], w[3], x[3];
        for (int k = 0; k < 3; k++) {
            const Floats below = dc[k] * under;
            c[k] = sc[k] * over;
            w[k] = dark ? c[k] : 1 - c[k], x[k] = dark ? below : 1 - below;
        }
        const Floats strong = __builtin_elementwise_max(c[0], __builtin_elementwise_max(c[1], c[2])) - __builtin_elementwise_min(c[0], __builtin_elementwise_min(c[1], c[2]));
        const Floats own = (w[0] * x[0] + w[1] * x[1] + w[2] * x[2]) / __builtin_elementwise_max(w[0] + w[1] + w[2], zero + 0.001f);
        const Floats all = 0.2126f * x[0] + 0.7152f * x[1] + 0.0722f * x[2];
        const Floats gain = (0.483f + 0.113f * strong + 0.059f * c[0]) * (own + (all - own) * (0.285f * c[0]));
        for (int k = 0; k < 3; k++) {
            const Floats t = dark ? c[k] + gain : c[k] - (0.442f - 0.234f * strong + 0.128f * c[k]) * own;
            out[k] = WITHIN(WITHIN(c[k] + (t - c[k]) * da, one) * sa + dc[k] * (1 - sa), a);
        }
    }
    Ints result = __builtin_convertvector(a * 255 + .5f, Ints) << 24;
    for (int k = 0; k < 3; k++) result |= __builtin_convertvector(out[k] * 255 + .5f, Ints) << 8 * k;
    std::copy_n((const int32_t *)&result, 16, (int32_t *)to);
}

namespace {
class GlassBlend final : public SkSpriteBlitter {
public:
    GlassBlend(const SkPixmap &source, int which, float alpha) : SkSpriteBlitter(source), which_(which), alpha_(alpha) {}
    void blitRect(int x, int y, int width, int height) override {
        for (int row = y; row < y + height; row++) {
            uint32_t *d = fDst.writable_addr32(x, row);
            const uint32_t *s = fSource.addr32(x - fLeft, row - fTop);
            int i = 0;
            for (; i + 16 <= width; i += 16) glass_16(d + i, s + i, alpha_, which_);
            if (i == width) continue;
            uint32_t ends[2][16] = {};
            std::copy_n(d + i, width - i, ends[0]), std::copy_n(s + i, width - i, ends[1]);
            glass_16(ends[0], ends[1], alpha_, which_);
            std::copy_n(ends[0], width - i, d + i);
        }
    }

private:
    int which_;
    float alpha_;
};
class Blend final : public SkSpriteBlitter {
public:
    // `other` draws what isn't solid below.
    Blend(const SkPixmap &source, SkBlitter *other, bool light, float alpha) : SkSpriteBlitter(source), other_(other), light_(light), alpha_(alpha) {}
    void blitRect(int x, int y, int width, int height) override {
        for (int row = y; row < y + height; row++) {
            uint32_t *d = fDst.writable_addr32(x, row);
            const uint32_t *s = fSource.addr32(x - fLeft, row - fTop);
            if (!light_) { keep_row(d, s, width, (uint32_t)(alpha_ * 255 + .5f)); continue; }
            for (int i = 0; i < width; i += 16) {
                const int n = std::min(16, width - i);
                uint32_t ends[2][16] = {};
                if (n < 16) std::fill_n(ends[0], 16, 0xFF000000), std::copy_n(d + i, n, ends[0]), std::copy_n(s + i, n, ends[1]);
                if (!soft_light_16(n < 16 ? ends[0] : d + i, n < 16 ? ends[1] : s + i, alpha_)) other_->blitRect(x + i, row, n, 1);
                else if (n < 16) std::copy_n(ends[0], n, d + i);
            }
        }
    }

private:
    SkBlitter *other_;
    bool light_;
    float alpha_;
};
}  // namespace

SkBlitter *choose_real(const SkPixmap &, const SkPaint &, const SkPixmap &, int, int, SkArenaAlloc *, sk_sp<SkShader>) asm("__real__ZN9SkBlitter12ChooseSpriteERK8SkPixmapRK7SkPaintS2_iiP12SkArenaAlloc5sk_spI8SkShaderE");
SkBlitter *choose(const SkPixmap &, const SkPaint &, const SkPixmap &, int, int, SkArenaAlloc *, sk_sp<SkShader>) asm("__wrap__ZN9SkBlitter12ChooseSpriteERK8SkPixmapRK7SkPaintS2_iiP12SkArenaAlloc5sk_spI8SkShaderE");
SkBlitter *choose(const SkPixmap &dst, const SkPaint &paint, const SkPixmap &source, int left, int top, SkArenaAlloc *alloc, sk_sp<SkShader> clip) {
    const bool plain = !clip;
    SkBlitter *b = choose_real(dst, paint, source, left, top, alloc, std::move(clip));
    const auto mode = paint.asBlendMode();
    const int glass = mode ? -1 : which_glass_blend(paint.getBlender());
    if (!b || !plain || (!mode && glass < 0) || (mode && *mode != SkBlendMode::kSoftLight && *mode != SkBlendMode::kDstIn) || paint.getColorFilter() || paint.getMaskFilter() ||
        dst.colorType() != kRGBA_8888_SkColorType || source.colorType() != kRGBA_8888_SkColorType || source.alphaType() == kUnpremul_SkAlphaType ||
        !SkColorSpace::Equals(source.colorSpace() ? source.colorSpace() : sk_srgb_singleton(), dst.colorSpace() ? dst.colorSpace() : sk_srgb_singleton())) return b;
    if (glass >= 0) {
        auto *mine = alloc->make<GlassBlend>(source, glass, paint.getColor4f().fA);
        mine->setup(dst, left, top, paint);
        return mine;
    }
    auto *mine = alloc->make<Blend>(source, b, *mode == SkBlendMode::kSoftLight, paint.getColor4f().fA);
    mine->setup(dst, left, top, paint);
    return mine;
}

extern "C" {
SkBlitRow::Proc32 __real__ZN9SkBlitRow9Factory32Ej(unsigned flags);
SkBlitRow::Proc32 __wrap__ZN9SkBlitRow9Factory32Ej(unsigned flags) {
    if (flags == (SkBlitRow::kGlobalAlpha_Flag32 | SkBlitRow::kSrcPixelAlpha_Flag32)) return blend_layer_row;
    return __real__ZN9SkBlitRow9Factory32Ej(flags);
}
}
