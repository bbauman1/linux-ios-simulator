// A picture that keeps its width but sits between two rows of pixels, as in a list at rest anywhere, or whose rows have one color each,
// as the stretched parts of a bubble or a button. Skia works out each pixel from four; here a row comes from two rows, or two colors,
// and goes on as pixels that only need copying.
#include "internal.h"

#include <algorithm>
#include <cmath>
#include <vector>

// By feature level, as in glass.cpp.
#if defined(__x86_64__) && defined(__linux__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif

// (a * (256 - w) + b * w) * cover, both of 256
SR_CLONES static void mix_rows(uint8_t *__restrict to, const uint8_t *__restrict a, const uint8_t *__restrict b, int bytes, int w, int cover) {
    const uint32_t wa = (uint32_t)((256 - w) * cover), wb = (uint32_t)(w * cover);
    for (int i = 0; i < bytes; i++) to[i] = (uint8_t)((a[i] * wa + b[i] * wb + 32768) >> 16);
}
SR_CLONES static void mix_bytes(uint8_t *__restrict now, const uint8_t *__restrict before, int bytes, uint32_t share) {
    const uint32_t rest = 65536 - share;
    for (int i = 0; i < bytes; i++) now[i] = (uint8_t)((now[i] * share + before[i] * rest + 32768) >> 16);
}
void mix_into(uint32_t *now, const uint32_t *before, int count, float share) {
    mix_bytes((uint8_t *)now, (const uint8_t *)before, count * 4, (uint32_t)std::lround(std::clamp(share, 0.f, 1.f) * 65536));
}
static bool one_color_rows(const SkPixmap &b) {
    if (b.width() == 1) return true;
    if ((int64_t)b.width() * b.height() > 4096) return false;
    for (int y = 0; y < b.height(); y++) {
        const uint32_t *row = b.addr32(0, y);
        for (int x = 1; x < b.width(); x++) if (row[x] != row[0]) return false;
    }
    return true;
}
static float near(float v) { return std::round(v * 256) / 256; }  // the same in every strip and layer

bool draw_rows(SkCanvas *canvas, const SkImage *image, const SkRect &from, const SkRect &to, const SkSamplingOptions &how, const SkPaint &paint) {
    const SkMatrix m = canvas->getTotalMatrix();
    if (how.useCubic || how.isAniso() || how.filter != SkFilterMode::kLinear || !m.isScaleTranslate() || m.getScaleX() <= 0 || m.getScaleY() <= 0) return false;
    if (paint.getColorFilter() || paint.getMaskFilter() || paint.getImageFilter() || paint.getPathEffect() || paint.asBlendMode() != SkBlendMode::kSrcOver) return false;
    SkIRect part;
    SkPixmap all, b;
    from.round(&part);
    if (SkRect::Make(part) != from || !image->peekPixels(&all) || !all.extractSubset(&b, part) || b.dimensions() != part.size()) return false;
    if ((b.colorType() != kRGBA_8888_SkColorType && b.colorType() != kBGRA_8888_SkColorType) || b.alphaType() == kUnpremul_SkAlphaType) return false;
    const int w = b.width(), h = b.height();
    const SkRect place = m.mapRect(to);
    const float left = near(place.left()), top = near(place.top()), right = near(place.right()), bottom = near(place.bottom());
    if (!(std::fabs(left) < 1e6f && std::fabs(top) < 1e6f && right < 1e6f && bottom < 1e6f && right > left && bottom > top)) return false;
    if (how.mipmap != SkMipmapMode::kNone && (right - left < w || bottom - top < h)) return false;
    const bool smooth = paint.isAntiAlias(), same = left == std::floor(left) && right - left == w;
    if (same && top == std::floor(top) && bottom - top == h) return false;  // plain pixels already
    if (!same && ((smooth && (left != std::floor(left) || right != std::floor(right))) || !one_color_rows(b))) return false;
    auto edge = [](float v) { return (int)std::floor(v + 0.5f); };
    SkIRect at = smooth ? SkIRect::MakeLTRB((int)left, (int)std::floor(top), (int)right, (int)std::ceil(bottom)) : SkIRect::MakeLTRB(edge(place.left()), edge(place.top()), edge(place.right()), edge(place.bottom()));  // as Skia does, so that parts meet
    const int x0 = at.left();
    if (!at.intersect(canvas->getDeviceClipBounds())) return true;
    const int wide = at.width();
    thread_local std::vector<uint32_t> pixels;
    if (pixels.size() < (size_t)wide * at.height()) pixels.resize((size_t)wide * at.height());
    const float step = h / (bottom - top);
    for (int y = at.top(); y < at.bottom(); y++) {
        const float s = std::clamp((y + 0.5f - top) * step - 0.5f, 0.f, (float)(h - 1));
        const int i = (int)s, mix = (int)std::lround((s - i) * 256), j = std::min(i + 1, h - 1);
        const int cover = smooth ? (int)std::lround((std::min(bottom, y + 1.f) - std::max(top, (float)y)) * 256) : 256;
        uint32_t *row = pixels.data() + (size_t)wide * (y - at.top());
        const int x = same ? at.left() - x0 : 0;
        mix_rows((uint8_t *)row, (const uint8_t *)b.addr32(x, i), (const uint8_t *)b.addr32(x, j), same ? wide * 4 : 4, mix, cover);
    }
    // The middle of a bubble or of its outline: many rows of one color, or of none.
    struct Run { int top, bottom; bool one; };
    thread_local std::vector<Run> runs;
    runs.clear();
    const bool plain_colors = !same && (!image->colorSpace() || image->colorSpace()->isSRGB()) && (!canvas->imageInfo().colorSpace() || canvas->imageInfo().colorSpace()->isSRGB());
    for (int y = 0, end; y < at.height(); y = end) {
        const uint32_t color = pixels[(size_t)wide * y];
        for (end = y + 1; plain_colors && end < at.height() && pixels[(size_t)wide * end] == color;) end++;
        const bool one = plain_colors && (!(color >> 24) || (color >> 24 == 255 && paint.getAlpha() == 255 && (end - y) * wide >= 256));
        if (!one && !runs.empty() && !runs.back().one) runs.back().bottom = end;
        else runs.push_back({y, end, one});
    }
    const bool solid = image->isOpaque() && (!smooth || (top == std::floor(top) && bottom == std::floor(bottom)));
    SkPaint plain = paint;
    plain.setAntiAlias(false);
    // Where the clip has soft edges, Skia copies only what lies inside of them, so the picture goes in low pieces.
    const int most = canvas->isClipRect() ? at.height() : 16;
    canvas->save();
    canvas->setMatrix(SkMatrix::I());
    for (const Run &run : runs) {
        if (run.one) {
            const uint32_t color = pixels[(size_t)wide * run.top], x = color & 255, g = color >> 8 & 255, z = color >> 16 & 255;
            if (!(color >> 24)) continue;
            SkPaint fill = plain;
            fill.setColor(b.colorType() == kRGBA_8888_SkColorType ? SkColorSetRGB(x, g, z) : SkColorSetRGB(z, g, x));
            canvas->drawIRect(SkIRect::MakeLTRB(at.left(), at.top() + run.top, at.right(), at.top() + run.bottom), fill);
            continue;
        }
        if (!same) for (int y = run.top; y < run.bottom; y++) std::fill_n(pixels.data() + (size_t)wide * y, wide, pixels[(size_t)wide * y]);
        for (int y = run.top; y < run.bottom; y += most) {
            const SkImageInfo info = b.info().makeWH(wide, std::min(most, run.bottom - y)).makeAlphaType(solid ? kOpaque_SkAlphaType : kPremul_SkAlphaType);
            // Drawn before this returns, so the pixels can stay here.
            auto piece = SkImages::RasterFromPixmap(SkPixmap(info, pixels.data() + (size_t)wide * y, (size_t)wide * 4), nullptr, nullptr);
            canvas->drawImage(piece, (float)at.left(), (float)(at.top() + y), SkSamplingOptions(), &plain);
        }
    }
    canvas->restore();
    return true;
}
