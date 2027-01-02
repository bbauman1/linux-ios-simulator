// Pictures that Skia works out slowly, one pixel from four at a time, or because it has to tint them or swap red and blue: those that sit
// between pixels, as in a list at rest anywhere, stretched ones, and icons. Here each row comes from two rows, or from two colors where each
// row has a single one, as in the stretched parts of a bubble or a button, and goes on as pixels that only need copying.
#include "internal.h"

#include <algorithm>
#include <cmath>
#include <vector>
#ifdef __SSE2__
#include <emmintrin.h>
#endif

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
// One row of the picture between two, times 128
SR_CLONES static void between_rows(uint16_t *__restrict to, const uint8_t *__restrict a, const uint8_t *__restrict b, int bytes, int w) {
    for (int i = 0; i < bytes; i++) to[i] = (uint16_t)(a[i] * (128 - w) + b[i] * w);
}
// Each pixel between two neighbors, with the same share for all
SR_CLONES static void between_columns(uint8_t *__restrict to, const uint16_t *__restrict from, int bytes, int w) {
    for (int i = 0; i < bytes; i++) to[i] = (uint8_t)((from[i] * (uint32_t)(128 - w) + from[i + 4] * (uint32_t)w + 8192) >> 14);
}
// Each pixel from the two at its own place
struct Column { int from; int16_t before, after; };
static void stretch_row(uint32_t *to, const uint16_t *from, const Column *at, int count) {
    for (int x = 0; x < count; x++) {
        const uint16_t *f = from + (size_t)at[x].from * 4;
#ifdef __SSE2__
        const __m128i two = _mm_loadu_si128((const __m128i *)f), share = _mm_set1_epi32((uint16_t)at[x].before | (int)at[x].after << 16);
        const __m128i sum = _mm_srli_epi32(_mm_add_epi32(_mm_madd_epi16(_mm_unpacklo_epi16(two, _mm_srli_si128(two, 8)), share), _mm_set1_epi32(8192)), 14);
        const __m128i narrow = _mm_packs_epi32(sum, sum);
        to[x] = (uint32_t)_mm_cvtsi128_si32(_mm_packus_epi16(narrow, narrow));
#else
        uint8_t *t = (uint8_t *)(to + x);
        for (int k = 0; k < 4; k++) t[k] = (uint8_t)((f[k] * at[x].before + f[k + 4] * at[x].after + 8192) >> 14);
#endif
    }
}
SR_CLONES static void cover_bytes(uint8_t *p, int bytes, int cover) {
    for (int i = 0; i < bytes; i++) p[i] = (uint8_t)((p[i] * cover + 128) >> 8);
}
SR_CLONES static void swap_red_and_blue(uint32_t *p, int count) {
    for (int i = 0; i < count; i++) p[i] = (p[i] & 0xff00ff00) | (p[i] >> 16 & 255) | (p[i] & 255) << 16;
}
static uint32_t of_255(uint32_t v) { return (v + 128 + ((v + 128) >> 8)) >> 8; }
// A color, premultiplied, where the picture is
SR_CLONES static void tint(uint32_t *p, int count, uint32_t r, uint32_t g, uint32_t b, uint32_t a) {
    for (int i = 0; i < count; i++) {
        const uint32_t on = p[i] >> 24;
        p[i] = of_255(on * r) | of_255(on * g) << 8 | of_255(on * b) << 16 | of_255(on * a) << 24;
    }
}
// With exact sums, so that a picture that was kept looks like what it was made from
SR_CLONES static void put_over(uint32_t *__restrict to, const uint32_t *__restrict top, int n) {
    for (int x = 0; x < n; x++) {
        const uint32_t s = top[x], d = to[x], keep = 255 - (s >> 24);
        uint32_t even = (d & 0xff00ff) * keep + 0x800080, odd = (d >> 8 & 0xff00ff) * keep + 0x800080;
        even = (even + (even >> 8 & 0xff00ff)) >> 8 & 0xff00ff, odd = (odd + (odd >> 8 & 0xff00ff)) & 0xff00ff00;
        to[x] = s + (even | odd);
    }
}
static float near(float v) { return std::round(v * 256) / 256; }  // the same in every strip and layer

bool draw_rows(SkCanvas *canvas, const SkImage *image, const SkRect &from, const SkRect &to, const SkSamplingOptions &how, const SkPaint &paint) {
    const SkMatrix m = canvas->getTotalMatrix();
    if (how.useCubic || how.isAniso() || !m.isScaleTranslate() || m.getScaleX() <= 0 || m.getScaleY() <= 0) return false;
    if (paint.getMaskFilter() || paint.getImageFilter() || paint.getPathEffect() || paint.asBlendMode() != SkBlendMode::kSrcOver) return false;
    SkColor color = 0;
    SkBlendMode mode = SkBlendMode::kSrcIn;
    const bool tinted = paint.getColorFilter();
    if (tinted && (!paint.getColorFilter()->asAColorMode(&color, &mode) || mode != SkBlendMode::kSrcIn)) return false;
    auto plain_space = [](const SkColorSpace *s) { return !s || s->isSRGB(); };
    if (canvas->imageInfo().colorType() != kRGBA_8888_SkColorType || !plain_space(canvas->imageInfo().colorSpace()) || !plain_space(image->colorSpace())) return false;
    SkIRect part;
    SkPixmap all, b;
    from.round(&part);
    if (SkRect::Make(part) != from || !image->peekPixels(&all) || !all.extractSubset(&b, part) || b.dimensions() != part.size()) return false;
    if ((b.colorType() != kRGBA_8888_SkColorType && b.colorType() != kBGRA_8888_SkColorType) || b.alphaType() == kUnpremul_SkAlphaType) return false;
    const int w = b.width(), h = b.height();
    const bool swapped = b.colorType() == kBGRA_8888_SkColorType;
    const SkRect place = m.mapRect(to);
    const float left = near(place.left()), top = near(place.top()), right = near(place.right()), bottom = near(place.bottom());
    if (!(std::fabs(left) < 1e6f && std::fabs(top) < 1e6f && right < 1e6f && bottom < 1e6f && right > left && bottom > top)) return false;
    const bool whole = left == std::floor(left) && top == std::floor(top) && right - left == w && bottom - top == h;
    if (how.filter != SkFilterMode::kLinear && !whole) return false;
    if (how.mipmap != SkMipmapMode::kNone && (right - left < w || bottom - top < h)) return false;
    const bool smooth = paint.isAntiAlias(), wide_as_is = right - left == w, same = wide_as_is && left == std::floor(left);
    if (whole && !swapped && !tinted) {  // plain pixels already
        if (part == SkIRect::MakeSize(all.dimensions())) return false;
        // Skia puts a whole image over the canvas, but asks for each pixel of a part.
        if (!canvas->isClipRect() || paint.getAlpha() != 255) return false;
        SkImageInfo info;
        size_t stride = 0;
        SkIPoint corner{};
        auto *pixels = (uint8_t *)canvas->accessTopLayerPixels(&info, &stride, &corner);
        if (!pixels || info.colorType() != kRGBA_8888_SkColorType || info.alphaType() == kUnpremul_SkAlphaType) return false;
        SkIRect seen = canvas->getDeviceClipBounds();
        if (!seen.intersect(SkIRect::MakeXYWH(corner.x(), corner.y(), info.width(), info.height())) || !seen.intersect(SkIRect::MakeXYWH((int)left, (int)top, w, h))) return true;
        for (int y = seen.top(); y < seen.bottom(); y++) {
            auto *to = (uint32_t *)(void *)(pixels + (size_t)(y - corner.y()) * stride) + (seen.left() - corner.x());
            put_over(to, b.addr32(seen.left() - (int)left, y - (int)top), seen.width());
        }
        return true;
    }
    auto edge = [](float v) { return (int)std::floor(v + 0.5f); };
    SkIRect at = smooth ? SkRect::MakeLTRB(left, top, right, bottom).roundOut() : SkIRect::MakeLTRB(edge(place.left()), edge(place.top()), edge(place.right()), edge(place.bottom()));  // as Skia does, so that parts meet
    const int x0 = at.left();
    if (!at.intersect(canvas->getDeviceClipBounds())) return true;
    const bool even = !same && one_color_rows(b) && (!smooth || (left == std::floor(left) && right == std::floor(right)));
    const int wide = at.width(), done = even ? 1 : wide;  // in each row
    thread_local std::vector<uint32_t> pixels;
    if (pixels.size() < (size_t)wide * at.height()) pixels.resize((size_t)wide * at.height());
    // Where the columns come from, if not one from one
    thread_local std::vector<Column> columns;
    thread_local std::vector<uint16_t> line;
    int first = 0, last = 0;
    bool shifted = false;
    if (!same && !even) {
        columns.resize(wide);
        const float step = w / (right - left);
        for (int x = 0; x < wide; x++) {
            const float s = std::clamp((at.left() + x + 0.5f - left) * step - 0.5f, 0.f, (float)(w - 1));
            const int after = (int)std::lround((s - (int)s) * 128);
            columns[x] = {(int)s, (int16_t)(128 - after), (int16_t)after};
        }
        first = columns.front().from, last = columns.back().from + 1;
        for (Column &c : columns) c.from -= first;
        line.resize((size_t)(last - first + 1) * 4);
        shifted = wide_as_is && wide > 2;
    }
    const float step = h / (bottom - top);
    uint32_t red = SkColorGetR(color), green = SkColorGetG(color), blue = SkColorGetB(color);
    const uint32_t strong = SkColorGetA(color);
    red = of_255(red * strong), green = of_255(green * strong), blue = of_255(blue * strong);
    for (int y = at.top(); y < at.bottom(); y++) {
        const float s = std::clamp((y + 0.5f - top) * step - 0.5f, 0.f, (float)(h - 1));
        const int i = (int)s, j = std::min(i + 1, h - 1);
        const int cover = smooth ? (int)std::lround((std::min(bottom, y + 1.f) - std::max(top, (float)y)) * 256) : 256;
        uint32_t *row = pixels.data() + (size_t)wide * (y - at.top());
        if (same || even) {
            const int x = same ? at.left() - x0 : 0;
            mix_rows((uint8_t *)row, (const uint8_t *)b.addr32(x, i), (const uint8_t *)b.addr32(x, j), done * 4, (int)std::lround((s - i) * 256), cover);
        } else {
            const int there = std::min(last, w - 1) - first + 1;
            between_rows(line.data(), (const uint8_t *)b.addr32(first, i), (const uint8_t *)b.addr32(first, j), there * 4, (int)std::lround((s - i) * 128));
            for (int k = there; k <= last - first; k++) std::copy_n(&line[(size_t)(there - 1) * 4], 4, &line[(size_t)k * 4]);
            if (shifted) {  // all but the ends are equally far from their neighbors
                stretch_row(row, line.data(), columns.data(), 1);
                between_columns((uint8_t *)(row + 1), &line[(size_t)columns[1].from * 4], (wide - 2) * 4, columns[1].after);
                stretch_row(row + wide - 1, line.data(), &columns[wide - 1], 1);
            } else stretch_row(row, line.data(), columns.data(), wide);
            if (cover < 256) cover_bytes((uint8_t *)row, wide * 4, cover);
            if (smooth) for (int x : {0, wide - 1}) {
                const int part = (int)std::lround((std::min(right, at.left() + x + 1.f) - std::max(left, (float)(at.left() + x))) * 256);
                if (part < 256) cover_bytes((uint8_t *)(row + x), 4, part);
                if (wide == 1) break;
            }
        }
        if (tinted) tint(row, done, red, green, blue, strong);
        else if (swapped) swap_red_and_blue(row, done);
    }
    // The middle of a bubble or of its outline: many rows of one color, or of none.
    struct Run { int top, bottom; bool one; };
    thread_local std::vector<Run> runs;
    runs.clear();
    for (int y = 0, end; y < at.height(); y = end) {
        const uint32_t color = pixels[(size_t)wide * y];
        for (end = y + 1; even && end < at.height() && pixels[(size_t)wide * end] == color;) end++;
        const bool one = even && (!(color >> 24) || (color >> 24 == 255 && paint.getAlpha() == 255 && (end - y) * wide >= 256));
        if (!one && !runs.empty() && !runs.back().one) runs.back().bottom = end;
        else runs.push_back({y, end, one});
    }
    const bool solid = image->isOpaque() && !tinted && (!smooth || (left == std::floor(left) && right == std::floor(right) && top == std::floor(top) && bottom == std::floor(bottom)));
    SkPaint plain = paint;
    plain.setAntiAlias(false);
    plain.setColorFilter(nullptr);
    // Where the clip has soft edges, Skia copies only what lies inside of them, so the picture goes in low pieces.
    const int most = canvas->isClipRect() ? at.height() : 16;
    canvas->save();
    canvas->setMatrix(SkMatrix::I());
    for (const Run &run : runs) {
        if (run.one) {
            const uint32_t color = pixels[(size_t)wide * run.top];
            if (!(color >> 24)) continue;
            SkPaint fill = plain;
            fill.setColor(SkColorSetRGB(color & 255, color >> 8 & 255, color >> 16 & 255));
            canvas->drawIRect(SkIRect::MakeLTRB(at.left(), at.top() + run.top, at.right(), at.top() + run.bottom), fill);
            continue;
        }
        if (even) for (int y = run.top; y < run.bottom; y++) std::fill_n(pixels.data() + (size_t)wide * y, wide, pixels[(size_t)wide * y]);
        for (int y = run.top; y < run.bottom; y += most) {
            const SkImageInfo info = SkImageInfo::Make(wide, std::min(most, run.bottom - y), kRGBA_8888_SkColorType, solid ? kOpaque_SkAlphaType : kPremul_SkAlphaType);
            // Drawn before this returns, so the pixels can stay here.
            auto piece = SkImages::RasterFromPixmap(SkPixmap(info, pixels.data() + (size_t)wide * y, (size_t)wide * 4), nullptr, nullptr);
            canvas->drawImage(piece, (float)at.left(), (float)(at.top() + y), SkSamplingOptions(), &plain);
        }
    }
    canvas->restore();
    return true;
}
