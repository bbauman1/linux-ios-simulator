// With SIMRENDER_TRACE=<milliseconds> in the environment, every frame that took longer prints what its time went to. With
// SIMRENDER_TRACE_CALLS as well, the slow parts are drawn once more on one core, to list their slowest calls.
#include "trace.h"

#include "include/core/SkBlendMode.h"
#include "include/core/SkDrawable.h"
#include "include/core/SkRRect.h"
#include "include/core/SkSurface.h"
#include "include/core/SkTextBlob.h"
#include "include/effects/SkGradient.h"
#include "include/utils/SkNWayCanvas.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/shaders/SkShaderBase.h"
#include "src/text/GlyphRun.h"

#include <algorithm>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <map>

namespace {
double read_limit() { const char *v = std::getenv("SIMRENDER_TRACE"); return v ? std::atof(v) : -1; }
thread_local std::string lines;
thread_local int depth = 0;
double since(Trace::Clock::time_point t) { return std::chrono::duration<double, std::milli>(Trace::Clock::now() - t).count(); }

std::string text(const char *format, ...) __attribute__((format(printf, 1, 2)));
std::string text(const char *format, ...) {
    char s[300];
    va_list args;
    va_start(args, format);
    std::vsnprintf(s, sizeof s, format, args);
    va_end(args);
    return s;
}

class Timing final : public SkNWayCanvas {
public:
    struct Total { double ms = 0; int count = 0; };
    std::map<std::string, Total> calls;
    explicit Timing(SkCanvas *to) : SkNWayCanvas(to->imageInfo().width(), to->imageInfo().height()), to_(to) { addCanvas(to); }

private:
    using Base = SkNWayCanvas;
    std::string about(const SkRect *r, const SkPaint *p) {
        const SkIRect clip = getDeviceClipBounds();
        SkIRect at = r ? getTotalMatrix().mapRect(*r).roundOut() : clip;
        std::string s = text(" %d x %d", at.width(), at.height());
        if (!at.intersect(clip)) at.setEmpty();
        s += text(", seen %d x %d", at.width(), at.height());
        if (!to_->isClipRect()) s += ", shaped clip";
        const SkMatrix m = getTotalMatrix();
        if (!m.isScaleTranslate()) s += ", rotated";
        if (!p) return s;
        if (p->getStyle() != SkPaint::kFill_Style) s += ", stroke";
        if (auto *f = p->getShader()) s += f->isAImage() ? ", image" : as_SB(f)->asGradient() != SkShaderBase::GradientType::kNone ? ", gradient" : ", shader";
        if (p->getMaskFilter()) s += ", mask blur";
        if (p->getColorFilter()) s += ", color filter";
        if (auto *f = p->getImageFilter()) s += text(", filter %s", f->getTypeName());
        if (auto b = p->asBlendMode(); !b) s += ", own blend"; else if (*b != SkBlendMode::kSrcOver) s += text(", %s", SkBlendMode_Name(*b));
        if (p->getAlphaf() < 1) s += ", clear";
        return s;
    }
    template <class Draw> void timed(std::string name, Draw draw) {
        const auto t = Trace::Clock::now();
        draw();
        auto &c = calls[std::move(name)];
        c.ms += since(t), c.count++;
    }
    static std::string sampling(const SkSamplingOptions &s) {
        return s.isAniso() ? ", aniso" : s.useCubic ? ", cubic" : text(", %s%s", s.filter == SkFilterMode::kLinear ? "linear" : "nearest", s.mipmap == SkMipmapMode::kNone ? "" : " mipmap");
    }

    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        std::string about_layer = about(rec.fBounds, rec.fPaint);
        SaveLayerStrategy result{};
        timed("begin layer" + about_layer, [&] { result = Base::getSaveLayerStrategy(rec); });
        layers_[getSaveCount()] = about_layer;
        return result;
    }
    void willRestore() override {
        auto i = layers_.find(getSaveCount() - 1);
        if (i == layers_.end()) { Base::willRestore(); return; }
        timed("end layer" + i->second, [&] { Base::willRestore(); });
        layers_.erase(i);
    }
    void onDrawPaint(const SkPaint &p) override { timed("paint" + about(nullptr, &p), [&] { Base::onDrawPaint(p); }); }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { timed("rect" + about(&r, &p), [&] { Base::onDrawRect(r, p); }); }
    void onDrawOval(const SkRect &r, const SkPaint &p) override { timed("oval" + about(&r, &p), [&] { Base::onDrawOval(r, p); }); }
    void onDrawRRect(const SkRRect &r, const SkPaint &p) override { timed("round rect" + about(&r.rect(), &p), [&] { Base::onDrawRRect(r, p); }); }
    void onDrawDRRect(const SkRRect &r, const SkRRect &i, const SkPaint &p) override { timed("ring" + about(&r.rect(), &p), [&] { Base::onDrawDRRect(r, i, p); }); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override {
        const SkRect r = path.getBounds();
        timed(text("path of %d%s", path.countVerbs(), path.isInverseFillType() ? ", inverse" : "") + about(&r, &p), [&] { Base::onDrawPath(path, p); });
    }
    void onDrawGlyphRunList(const sktext::GlyphRunList &g, const SkPaint &p) override { const SkRect r = g.sourceBoundsWithOrigin(); timed("text" + about(&r, &p), [&] { Base::onDrawGlyphRunList(g, p); }); }
    void onDrawImage2(const SkImage *i, SkScalar x, SkScalar y, const SkSamplingOptions &s, const SkPaint *p) override {
        const SkRect r = SkRect::MakeXYWH(x, y, (float)i->width(), (float)i->height());
        timed(text("image %d x %d", i->width(), i->height()) + sampling(s) + about(&r, p), [&] { Base::onDrawImage2(i, x, y, s, p); });
    }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
        timed(text("image %d x %d", i->width(), i->height()) + sampling(s) + about(&r, p), [&] { Base::onDrawImageRect2(i, from, r, s, p, c); });
    }
    void onDrawVerticesObject(const SkVertices *v, SkBlendMode b, const SkPaint &p) override { timed("mesh" + about(nullptr, &p), [&] { Base::onDrawVerticesObject(v, b, p); }); }
    void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override { timed(text("clip to path of %d", p.countVerbs()) + about(&p.getBounds(), nullptr), [&] { Base::onClipPath(p, op, e); }); }
    void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override { timed("clip to round rect" + about(&r.rect(), nullptr), [&] { Base::onClipRRect(r, op, e); }); }
    void onClipShader(sk_sp<SkShader> s, SkClipOp op) override { timed("clip to shader", [&] { Base::onClipShader(s, op); }); }
    // Unpacked.
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (d->getTypeName() && !std::strcmp(d->getTypeName(), "SrPrepared")) { const SkRect r = d->getBounds(); timed("finished shadow or blur" + about(&r, nullptr), [&] { Base::onDrawDrawable(d, m); }); }
        else d->draw(this, m);
    }

    SkCanvas *to_;
    std::map<int, std::string> layers_;
};
}  // namespace

double Trace::limit() { static const double ms = read_limit(); return ms; }
bool Trace::with_calls() { static const bool yes = limit() >= 0 && std::getenv("SIMRENDER_TRACE_CALLS"); return yes; }

void Trace::begin(const char *format, ...) {
    char s[200];
    va_list args;
    va_start(args, format);
    std::vsnprintf(s, sizeof s, format, args);
    va_end(args);
    on_ = true, what_ = std::string((size_t)++depth * 2, ' ') + s, at_ = lines.size(), began_ = Clock::now();
}
double Trace::so_far() const { return on_ ? since(began_) - extra_ : 0; }
void Trace::list_calls(SkDrawable *p, int width, int height) {
    const auto t = Clock::now();
    auto s = SkSurfaces::Raster(SkImageInfo::MakeN32Premul(width, height));
    if (!s) return;
    Timing timing(s->getCanvas());
    p->draw(&timing);
    std::vector<std::pair<std::string, Timing::Total>> all(timing.calls.begin(), timing.calls.end());
    std::sort(all.begin(), all.end(), [](auto &a, auto &b) { return a.second.ms > b.second.ms; });
    double sum = 0;
    for (auto &c : all) sum += c.second.ms;
    more_ += std::string((size_t)depth * 2 + 2, ' ') + text("again on one core: %.2f ms\n", sum);
    for (size_t i = 0; i < all.size() && i < 14 && all[i].second.ms > 0.1; i++) more_ += std::string((size_t)depth * 2 + 4, ' ') + text("%.2f ms, %d of ", all[i].second.ms, all[i].second.count) + all[i].first + "\n";
    extra_ += since(t);
}
void Trace::end() {
    const double ms = so_far();
    // The frame around it shouldn't count what only the list took.
    static thread_local double listed = 0;
    listed += extra_;
    lines.insert(std::min(at_, lines.size()), what_ + text(": %.2f ms%s\n", ms, extra_ == 0 && listed > 0 ? " (with the lists)" : "") + more_);
    if (--depth > 0) return;
    if (ms - (extra_ == 0 ? listed : 0) >= limit()) std::fprintf(stderr, "[simrender]\n%s", lines.c_str());
    lines.clear();
    listed = 0;
}
