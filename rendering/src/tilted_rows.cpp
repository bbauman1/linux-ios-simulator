// Pictures tilted in perspective, such as cards that turn. Skia goes through a dozen steps for each pixel. Here it is one loop.
#include "tilted_rows.h"
#include "include/core/SkBitmap.h"
#include "include/core/SkPath.h"
#include "include/core/SkSurface.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <list>
#include <mutex>
#include <vector>

// By feature level, as in glass.cpp.
#if defined(__x86_64__) && defined(__linux__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif

namespace {
struct Row {
    float u, v, w;           // at the first pixel, not yet divided
    float du, dv, dw;        // for each step to the right
    float right, bottom;     // the last place that has a neighbour
    const uint32_t *pixels;
    int stride;
};
constexpr uint32_t kTwo = 0x00ff00ff, kHalf = 0x00800080;
// Two channels at once, w of 256
inline uint32_t between(uint32_t a, uint32_t b, uint32_t w) { return ((a * (256 - w) + b * w + kHalf) >> 8) & kTwo; }
inline uint32_t of_255(uint32_t v) { v += kHalf; return ((v + ((v >> 8) & kTwo)) >> 8) & kTwo; }

SR_CLONES void tilted_row(uint32_t *__restrict to, int count, const Row &row) {
    const Row r = row;
    const uint32_t *__restrict from = r.pixels;
    for (int x = 0; x < count; x++) {
        const float near = 1 / (r.w + r.dw * (float)x);
        float u = (r.u + r.du * (float)x) * near, v = (r.v + r.dv * (float)x) * near;
        u = u > 0 ? u : 0, u = u < r.right ? u : r.right;
        v = v > 0 ? v : 0, v = v < r.bottom ? v : r.bottom;
        const int i = (int)u, j = (int)v, at = j * r.stride + i;
        const uint32_t across = (uint32_t)(int)((u - (float)i) * 256 + 0.5f), down = (uint32_t)(int)((v - (float)j) * 256 + 0.5f);
        const uint32_t a = from[at], b = from[at + 1], c = from[at + r.stride], d = from[at + r.stride + 1];
        const uint32_t rb = between(between(a & kTwo, b & kTwo, across), between(c & kTwo, d & kTwo, across), down);
        const uint32_t ga = between(between(a >> 8 & kTwo, b >> 8 & kTwo, across), between(c >> 8 & kTwo, d >> 8 & kTwo, across), down);
        const uint32_t rest = 255 - (ga >> 16), below = to[x];
        to[x] = (rb + of_255((below & kTwo) * rest)) | (ga + of_255((below >> 8 & kTwo) * rest)) << 8;
    }
}

// One color, whose alpha runs evenly from `alpha` on, in 65536ths of 255
SR_CLONES void even_row(uint32_t *__restrict to, int count, int alpha, int each, uint32_t color_rb, uint32_t color_ga) {
    for (int x = 0; x < count; x++) {
        const uint32_t a = (uint32_t)(alpha + each * x) >> 16, rest = 255 - a, below = to[x];
        to[x] = of_255(color_rb * a + (below & kTwo) * rest) | of_255(color_ga * a + (below >> 8 & kTwo) * rest) << 8;
    }
}

struct Tilted final : SkDrawable {
    int every = 0;  // for a soft shadow: its alpha is worked out at each so many pixels, and runs evenly between them
    uint32_t color_rb = 0, color_ga = 0;
    sk_sp<SkImage> image;
    SkPixmap pixels;
    SkRect part;
    SkMatrix matrix;
    SkIRect area;  // in the pixels of the recording
    const char *getTypeName() const override { return "SrTilted"; }
    SkRect onGetBounds() override { return SkRect::Make(area); }

    void rows(const SkPixmap &to, SkIPoint origin, const SkIRect &seen, const SkMatrix &back) const {
        const double a = back.getScaleX(), b = back.getSkewX(), c = back.getTranslateX(), d = back.getSkewY(), e = back.getScaleY(), f = back.getTranslateY();
        const double g = back.getPerspX(), h = back.getPerspY(), i = back.get(SkMatrix::kMPersp2);
        for (int y = seen.top(); y < seen.bottom(); y++) {
            const double my = y + 0.5, u = b * my + c, v = e * my + f, w = h * my + i;
            // Where it is inside, from the four edges and the horizon
            double first = seen.left() + 0.5, last = seen.right() - 0.5;
            auto keep = [&](double slope, double at) {  // slope * x + at >= 0
                if (std::fabs(slope) < 1e-12) { if (at < 0) last = first - 1; }
                else if (slope > 0) first = std::max(first, -at / slope);
                else last = std::min(last, -at / slope);
            };
            keep(g, w - 1e-9);
            keep(a - part.left() * g, u - part.left() * w);
            keep(part.right() * g - a, part.right() * w - u);
            keep(d - part.top() * g, v - part.top() * w);
            keep(part.bottom() * g - d, part.bottom() * w - v);
            if (!(last >= first)) continue;
            const int x0 = std::max(seen.left(), (int)std::ceil(first - 0.5)), x1 = std::min(seen.right(), (int)std::floor(last - 0.5) + 1);
            if (every) {
                auto alpha = [&](int x) {
                    const float px = std::clamp((float)(a * (x + 0.5) + u - 0.5), 0.f, (float)(pixels.width() - 2)), py = std::clamp((float)(d * (x + 0.5) + v - 0.5), 0.f, (float)(pixels.height() - 2));
                    const int i = (int)px, j = (int)py;
                    const uint32_t *at = pixels.addr32(i, j), *next = at + pixels.rowBytesAsPixels();
                    const float across = px - (float)i, down = py - (float)j;
                    const float top = (float)(at[0] >> 24) * (1 - across) + (float)(at[1] >> 24) * across, low = (float)(next[0] >> 24) * (1 - across) + (float)(next[1] >> 24) * across;
                    return (int)((top * (1 - down) + low * down) * 65536 + 32768);
                };
                int from = x0 >= 0 ? x0 / every * every : -((-x0 + every - 1) / every * every), here = alpha(from);
                for (int x = x0; x < x1;) {
                    const int end = from + every, then = alpha(end), each = (then - here) / every, stop = std::min(x1, end);
                    if (here > 65535 || then > 65535) even_row(to.writable_addr32(x - origin.x(), y - origin.y()), stop - x, here + each * (x - from), each, color_rb, color_ga);
                    x = stop, from = end, here = then;
                }
                continue;
            }
            // Short pieces, so that the numbers stay exact, at places that no strip or clip changes
            for (int x = x0; x < x1;) {
                const int start = x & ~63, end = std::min(x1, start + 64);
                const double mx = start + 0.5, un = a * mx + u, vn = d * mx + v, wn = g * mx + w;
                Row row = {(float)(un - 0.5 * wn), (float)(vn - 0.5 * wn), (float)wn, (float)(a - 0.5 * g), (float)(d - 0.5 * g), (float)g,
                           (float)(pixels.width() - 2), (float)(pixels.height() - 2), pixels.addr32(), pixels.rowBytesAsPixels()};
                const float skip = (float)(x - start);
                row.u += row.du * skip, row.v += row.dv * skip, row.w += row.dw * skip;
                tilted_row(to.writable_addr32(x - origin.x(), y - origin.y()), end - x, row);
                x = end;
            }
        }
    }
    void onDraw(SkCanvas *c) override {
        const SkMatrix m = c->getTotalMatrix();
        const float x = std::round(m.getTranslateX()), y = std::round(m.getTranslateY());
        SkIRect seen = c->getDeviceClipBounds();
        SkMatrix back;
        if (!m.isTranslate() || std::fabs(x - m.getTranslateX()) > 1e-3f || std::fabs(y - m.getTranslateY()) > 1e-3f || c->imageInfo().colorType() != kRGBA_8888_SkColorType) {
            c->save();
            c->concat(matrix);
            c->drawImageRect(image, part, part, SkSamplingOptions(SkFilterMode::kLinear), nullptr, SkCanvas::kFast_SrcRectConstraint);
            c->restore();
            return;
        }
        if (!seen.intersect(area.makeOffset((int)x, (int)y)) || !matrix.invert(&back)) return;
        const SkIPoint moved = {(int)x, (int)y};
        SkImageInfo info;
        size_t stride = 0;
        SkIPoint origin{};
        void *top = c->isClipRect() ? c->accessTopLayerPixels(&info, &stride, &origin) : nullptr;
        if (top && info.colorType() == kRGBA_8888_SkColorType && info.alphaType() != kUnpremul_SkAlphaType) {
            if (seen.intersect(SkIRect::MakeXYWH(origin.x(), origin.y(), info.width(), info.height()))) rows(SkPixmap(info, top, stride), origin - moved, seen.makeOffset(-moved), back);
            return;
        }
        SkBitmap own;
        if (!own.tryAllocPixels(SkImageInfo::Make(seen.size(), kRGBA_8888_SkColorType, kPremul_SkAlphaType, c->imageInfo().refColorSpace()))) return;
        own.eraseColor(0);
        rows(own.pixmap(), seen.topLeft() - moved, seen.makeOffset(-moved), back);
        own.setImmutable();
        c->save();
        c->resetMatrix();
        c->drawImage(own.asImage(), (float)seen.left(), (float)seen.top());
        c->restore();
    }
};
}  // namespace

sk_sp<SkDrawable> tilted_rows(sk_sp<SkImage> image, const SkIRect &part, const SkMatrix &matrix) {
    auto d = sk_make_sp<Tilted>();
    if (!image || !image->peekPixels(&d->pixels) || d->pixels.colorType() != kRGBA_8888_SkColorType || d->pixels.alphaType() == kUnpremul_SkAlphaType) return nullptr;
    if (d->pixels.width() < 2 || d->pixels.height() < 2) return nullptr;
    d->image = std::move(image);
    d->part = SkRect::Make(part);
    d->matrix = matrix;
    d->area = matrix.mapRect(d->part).roundOut();
    return d;
}

std::optional<TiltedLook> tilted_look(const SkDrawable *d) {
    const char *name = const_cast<SkDrawable *>(d)->getTypeName();
    if (!name || std::strcmp(name, "SrTilted")) return {};
    auto *t = static_cast<const Tilted *>(d);
    return TiltedLook{t->image->uniqueID(), t->every, t->color_rb, t->color_ga, t->part.round(), t->matrix};
}

namespace {
struct Coarse { SkPath shape; float sigma; SkColor4f color; sk_sp<SkImage> image; };
std::mutex coarse_lock;
std::list<Coarse> coarse;  // the one used last comes first
}  // namespace

bool coarse_shadow(SkCanvas *canvas, const SkPath &shape, float sigma, SkColor4f color, const SkRect &hidden) {
    const float cell = sigma / 4, pad = 3.5f * sigma;
    const SkRect all = shape.getBounds().makeOutset(pad, pad);
    if (!all.isFinite() || all.width() > 2000 * cell || all.height() > 2000 * cell) return false;
    std::lock_guard<std::mutex> only(coarse_lock);
    sk_sp<SkImage> image;
    for (auto i = coarse.begin(); i != coarse.end(); ++i) {
        if (i->sigma != sigma || i->color != color || i->shape != shape) continue;
        coarse.splice(coarse.begin(), coarse, i);
        image = i->image;
        break;
    }
    if (!image) {
        auto own = SkSurfaces::Raster(SkImageInfo::Make((int)std::ceil(all.width() / cell) + 1, (int)std::ceil(all.height() / cell) + 1, kRGBA_8888_SkColorType, kPremul_SkAlphaType, canvas->imageInfo().refColorSpace()));
        if (!own) return false;
        SkCanvas *c = own->getCanvas();
        c->scale(1 / cell, 1 / cell);
        c->translate(-all.left(), -all.top());
        SkPaint soft, paint;
        soft.setImageFilter(soft_blur(sigma, false));
        paint.setAntiAlias(true);
        paint.setColor4f(color);
        c->saveLayer(nullptr, &soft);
        c->drawPath(shape, paint);
        c->restore();
        image = own->makeImageSnapshot();
        coarse.push_front({shape, sigma, color, image});
        if (coarse.size() > 60) coarse.pop_back();
    }
    const SkMatrix to = SkMatrix::Concat(canvas->getLocalToDeviceAs3x3(), SkMatrix::Translate(all.left(), all.top()) * SkMatrix::Scale(cell, cell));
    const SkIRect whole = image->bounds();
    SkIRect hole = hidden.isEmpty() ? SkIRect::MakeEmpty()
        : SkRect::MakeLTRB((hidden.left() - all.left()) / cell, (hidden.top() - all.top()) / cell, (hidden.right() - all.left()) / cell, (hidden.bottom() - all.top()) / cell).roundIn();
    if (hole.isEmpty() || !whole.contains(hole)) hole = SkIRect::MakeLTRB(whole.right(), whole.bottom(), whole.right(), whole.bottom());
    canvas->save();
    canvas->resetMatrix();
    for (const SkIRect &part : {SkIRect::MakeLTRB(0, 0, whole.right(), hole.top()), SkIRect::MakeLTRB(0, hole.top(), hole.left(), hole.bottom()),
                                SkIRect::MakeLTRB(hole.right(), hole.top(), whole.right(), hole.bottom()), SkIRect::MakeLTRB(0, hole.bottom(), whole.right(), whole.bottom())})
        if (!part.isEmpty()) if (auto d = tilted_rows(image, part, to)) {
            if (!to.hasPerspective()) {
                auto *soft = static_cast<Tilted *>(d.get());
                const uint32_t c = color.toSkColor();
                soft->every = 4 * std::sqrt(std::fabs(to.getScaleX() * to.getScaleY() - to.getSkewX() * to.getSkewY())) >= 20 ? 8 : 4;
                soft->color_rb = SkColorGetR(c) | SkColorGetB(c) << 16, soft->color_ga = SkColorGetG(c) | 255u << 16;
            }
            canvas->drawDrawable(d.get());
        }
    canvas->restore();
    return true;
}
