// Gradients that run straight down, such as those that fade out the end of a page. Skia works out the colour of each pixel.
// Here each row has one, worked out by Skia too, which leaves only the blending.
#include "frame.h"
#include "gradient_rows.h"

#include "src/core/SkChecksum.h"
#include "src/shaders/SkShaderBase.h"

#include <cmath>

// By feature level, as in glass.cpp.
#if defined(__x86_64__) && defined(__linux__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif

// `color` in 256ths of a step, `rest` in 256ths: what stays of the pixels.
SR_CLONES static void blend_color(uint8_t *__restrict to, int pixels, const uint16_t color[4], uint16_t rest) {
    if (rest == 256 && !(color[0] | color[1] | color[2] | color[3])) return;  // nothing to see
    if (rest == 0) {  // nothing to see below it
        const uint8_t one[4] = {(uint8_t)((color[0] + 128) >> 8), (uint8_t)((color[1] + 128) >> 8), (uint8_t)((color[2] + 128) >> 8), (uint8_t)((color[3] + 128) >> 8)};
        uint32_t all;
        std::memcpy(&all, one, 4);
        std::fill_n((uint32_t *)(void *)to, pixels, all);
        return;
    }
    // In whole vectors, because a compiler took a plain loop apart into single bytes, many times as slow.
    typedef uint16_t Words __attribute__((vector_size(64)));
    Words even, odd;
    for (int i = 0; i < 32; i++) even[i] = (uint16_t)(color[i % 2 * 2] + 128), odd[i] = (uint16_t)(color[i % 2 * 2 + 1] + 128);
    int x = 0;
    for (; x + 16 <= pixels; x += 16) {
        Words v;
        std::memcpy(&v, to + x * 4, sizeof v);
        v = ((v & 255) * rest + even) >> 8 | (((v >> 8) * rest + odd) & 0xff00);
        std::memcpy(to + x * 4, &v, sizeof v);
    }
    for (int i = x * 4; i < pixels * 4; i++) to[i] = (uint8_t)((uint16_t)(color[i % 4] + 128 + to[i] * rest) >> 8);
}

bool is_row_gradient(const SkPaint &paint) {
    const auto mode = paint.asBlendMode();
    if (!paint.getShader() || !mode || (*mode != SkBlendMode::kSrcOver && *mode != SkBlendMode::kDstIn) || paint.getAlpha() != 255 || paint.getStyle() != SkPaint::kFill_Style ||
        paint.getMaskFilter() || paint.getImageFilter() || paint.getColorFilter() || paint.getPathEffect()) return false;
    return as_SB(paint.getShader())->asGradient() == SkShaderBase::GradientType::kLinear;
}

namespace {
struct Rows final : SkDrawable {
    SkRect r;
    SkPaint paint;
    SkMatrix matrix;                // to pixels
    SkIRect area;                   // in pixels
    std::vector<SkRGBA4f<kPremul_SkAlphaType>> colors;  // one for each row of it
    uint64_t key = 0;
    const char *getTypeName() const override { return "SrRows"; }
    SkRect onGetBounds() override { return SkRect::Make(area); }
    void onDraw(SkCanvas *c) override {
        const SkMatrix m = c->getTotalMatrix();
        const float x = std::round(m.getTranslateX()), y = std::round(m.getTranslateY());
        if (!m.isTranslate() || std::fabs(x - m.getTranslateX()) > 1e-3f || std::fabs(y - m.getTranslateY()) > 1e-3f) {
            c->save();
            c->clipIRect(area);
            c->concat(matrix);
            c->drawRect(r, paint);
            c->restore();
            return;
        }
        const SkIRect at = area.makeOffset((int)x, (int)y);
        SkIRect seen = c->getDeviceClipBounds();
        if (!seen.intersect(at)) return;
        const bool keep = paint.asBlendMode() == SkBlendMode::kDstIn;
        SkImageInfo info;
        size_t stride = 0;
        SkIPoint origin{};
        auto *pixels = c->isClipRect() ? (uint8_t *)c->accessTopLayerPixels(&info, &stride, &origin) : nullptr;
        if (pixels && info.colorType() == kRGBA_8888_SkColorType && info.alphaType() == kPremul_SkAlphaType && seen.intersect(SkIRect::MakeXYWH(origin.x(), origin.y(), info.width(), info.height()))) {
            for (int row = seen.top(); row < seen.bottom(); row++) {
                const auto &f = colors[(size_t)(row - at.top())];
                auto part = [](float v) { return (uint16_t)std::lround(std::clamp(v, 0.f, 1.f) * 255 * 256); };
                const uint16_t color[4] = {part(f.fR), part(f.fG), part(f.fB), part(f.fA)}, none[4] = {};
                // Together they never come to more than 255 steps.
                const uint16_t rest = keep ? (uint16_t)std::lround(std::clamp(f.fA, 0.f, 1.f) * 256) : (uint16_t)((255 * 256 - color[3]) / 255);
                blend_color(pixels + (size_t)(row - origin.y()) * stride + (size_t)(seen.left() - origin.x()) * 4, seen.width(), keep ? none : color, rest);
            }
            return;
        }
        c->save();
        c->resetMatrix();
        for (int row = seen.top(); row < seen.bottom(); row++) {
            SkPaint p;
            p.setColor4f(colors[(size_t)(row - at.top())].unpremul());
            p.setBlendMode(*paint.asBlendMode());
            c->drawIRect(SkIRect::MakeLTRB(seen.left(), row, seen.right(), row + 1), p);
        }
        c->restore();
    }
};
}  // namespace

bool is_rows(const SkDrawable *d) { return const_cast<SkDrawable *>(d)->getTypeName() && !std::strcmp(const_cast<SkDrawable *>(d)->getTypeName(), "SrRows"); }
uint64_t rows_key(const SkDrawable *d) { return ((const Rows *)d)->key; }

bool draw_gradient_rows(SkCanvas *canvas, const SkRect &r, const SkPaint &paint, const SkIRect &screen) {
    const SkMatrix m = canvas->getTotalMatrix();
    if (!m.isScaleTranslate() || !is_row_gradient(paint)) return false;
    const SkRect d = m.mapRect(r);
    SkIRect area = canvas->getDeviceClipBounds(), whole;
    d.roundIn(&whole);
    if (!area.intersect(screen) || !area.intersect(whole) || (int64_t)area.width() * area.height() < 60000 || area.width() < 100) return false;
    SkShaderBase::GradientInfo info;
    SkMatrix local;
    as_SB(paint.getShader())->asGradient(&info, &local);
    const SkMatrix place = SkMatrix::Concat(m, local);
    const SkVector along = place.mapVector(info.fPoint[1].fX - info.fPoint[0].fX, info.fPoint[1].fY - info.fPoint[0].fY);
    // Lines of one colour stand at a right angle to it only while the scale is the same in both directions.
    if (along.fX != 0 || !place.isScaleTranslate()) return false;
    auto rows = sk_make_sp<Rows>();
    rows->colors.resize((size_t)area.height());
    const auto one = SkImageInfo::Make(1, area.height(), kRGBA_F32_SkColorType, kPremul_SkAlphaType, SkColorSpace::MakeSRGB());
    auto line = SkSurfaces::WrapPixels(one, rows->colors.data(), sizeof(SkColor4f));
    if (!line) return false;
    SkPaint p = paint;
    p.setBlendMode(SkBlendMode::kSrc);
    p.setDither(false);
    line->getCanvas()->translate((float)-area.left(), (float)-area.top());
    line->getCanvas()->concat(m);
    line->getCanvas()->drawPaint(p);
    line = nullptr;
    rows->r = r, rows->paint = paint, rows->matrix = m, rows->area = area;
    rows->key = SkChecksum::Hash64(rows->colors.data(), rows->colors.size() * sizeof(SkColor4f), (uint64_t)*paint.asBlendMode() + 1);
    canvas->save();
    canvas->setMatrix(SkMatrix::I());
    canvas->drawDrawable(rows.get());
    const SkRect in = SkRect::Make(area), out = d.makeOutset(2, 2);  // the edges, and what is out of sight
    for (const SkRect &rest : {SkRect{out.fLeft, out.fTop, out.fRight, in.fTop}, SkRect{out.fLeft, in.fBottom, out.fRight, out.fBottom},
                               SkRect{out.fLeft, in.fTop, in.fLeft, in.fBottom}, SkRect{in.fRight, in.fTop, out.fRight, in.fBottom}}) {
        if (rest.isEmpty() || canvas->quickReject(rest)) continue;
        canvas->save();
        canvas->clipRect(rest, false);
        canvas->concat(m);
        canvas->drawRect(r, paint);
        canvas->restore();
    }
    canvas->restore();
    return true;
}
