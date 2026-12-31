#include "kept.h"
#include "frame.h"
#include "gradient_rows.h"

#include "include/core/SkBlender.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkData.h"
#include "include/core/SkMaskFilter.h"
#include "include/core/SkPathEffect.h"
#include "include/core/SkPicture.h"
#include "include/core/SkRRect.h"
#include "include/core/SkRegion.h"
#include "include/core/SkSerialProcs.h"
#include "include/core/SkShader.h"
#include "include/core/SkTextBlob.h"
#include "include/utils/SkNWayCanvas.h"
#include "src/core/SkChecksum.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkPathPriv.h"

#include <cmath>
#include <list>

namespace {
SkSerialProcs by_id() {
    SkSerialProcs p;
    p.fImageProc = [](SkImage *i, void *) -> SkSerialReturnType { const uint32_t id = i->uniqueID(); return SkData::MakeWithCopy(&id, sizeof id); };
    p.fTypefaceProc = [](SkTypeface *t, void *) -> SkSerialReturnType { const uint32_t id = t->uniqueID(); return SkData::MakeWithCopy(&id, sizeof id); };
    return p;
}

class Fingerprint final : public SkNWayCanvas {
public:
    Fingerprint(SkPoint from, const SkIRect *seen) : SkNWayCanvas(1, 1), from_(from), partly_(seen) {
        this->resetCanvas(seen ? *seen : SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000));
        if (seen) add(*seen);
    }
    uint64_t sum = 0;
    bool known = true;

private:
    using Base = SkNWayCanvas;
    void bytes(const void *p, size_t n) { sum = SkChecksum::Hash64(p, n, sum); }
    template <class... T> void add(const T &...v) { (bytes(&v, sizeof v), ...); }
    // Sums of the same numbers can differ a little at another place.
    static int near(float v) { return (int)std::lround(std::clamp(v, -1e6f, 1e6f) * 32); }
    void place(char op) {
        const SkM44 m = this->getLocalToDevice();
        const SkMatrix flat = m.asM33();
        if (flat.hasPerspective()) { known = false; return; }
        const float turn[4] = {flat.getScaleX(), flat.getSkewX(), flat.getSkewY(), flat.getScaleY()};
        const int at[2] = {near(flat.getTranslateX() - from_.x()), near(flat.getTranslateY() - from_.y())};
        add(op, turn, at);
    }
    void part(const SkFlattenable *f) {
        if (!f) { add('0'); return; }
        static const SkSerialProcs procs = by_id();
        if (auto data = f->serialize(&procs)) bytes(data->data(), data->size()); else known = false;
    }
    static bool ours(const SkImageFilter *f) {
        if (!f) return false;
        if (f->getTypeName() && !std::strncmp(f->getTypeName(), "Sr", 2)) return true;
        for (int i = 0; i < f->countInputs(); i++) if (ours(f->getInput(i))) return true;
        return false;
    }
    void paint(const SkPaint &p) {
        const SkColor4f c = p.getColor4f();
        const float numbers[6] = {c.fR, c.fG, c.fB, c.fA, p.getStrokeWidth(), p.getStrokeMiter()};
        const uint8_t kinds[5] = {(uint8_t)p.getStyle(), (uint8_t)p.getStrokeCap(), (uint8_t)p.getStrokeJoin(), p.isAntiAlias(), p.isDither()};
        add(numbers, kinds);
        if (auto mode = p.asBlendMode()) add((int)*mode); else part(p.getBlender());
        part(p.getShader());
        part(p.getColorFilter()), part(p.getPathEffect()), part(p.getMaskFilter());
        if (const SkImageFilter *f = p.getImageFilter()) {
            if (is_soft(f)) add(soft_numbers(f)); else if (ours(f)) known = false; else part(f);
        }
    }
    void paint(const SkPaint *p) { if (p) paint(*p); else add('-'); }
    void image(const SkImage *i, const SkSamplingOptions &s) {
        add(whole_ ? whole_ : i->uniqueID(), s.maxAniso, s.useCubic, s.cubic.B, s.cubic.C, (int)s.filter, (int)s.mipmap);
    }
    void shape(const SkPath &p) {
        add((int)p.getFillType());
        for (auto [verb, points, weight] : SkPathPriv::Iterate(p)) {
            static constexpr int count[] = {1, 2, 3, 3, 4, 0};
            const int v = (int)verb;
            add(v);
            if (v < 5) bytes(points, count[v] * sizeof(SkPoint));
            if (verb == SkPathVerb::kConic) add(*weight);
        }
    }

    // With `seen`, only what draws there counts. So a group in which nothing does leaves no trace, whatever its place and clip.
    struct Group { uint64_t before; bool drew; };
    bool unseen(const SkRect &r, const SkPaint *p) {
        if (!partly_) return false;
        SkRect room;
        // In a layer with a filter, Skia's clip already includes what the filter brings in.
        if ((!p || p->canComputeFastBounds()) && this->quickReject(p ? p->computeFastBounds(r, &room) : r)) return true;
        if (!groups_.empty()) groups_.back().drew = true;
        return false;
    }
    void draws() { if (!groups_.empty()) groups_.back().drew = true; }
    void willSave() override { const uint64_t before = sum; add('s'); groups_.push_back({before, false}); Base::willSave(); }
    void willRestore() override {
        add('r');
        if (!groups_.empty()) {
            const Group g = groups_.back();
            groups_.pop_back();
            if (g.drew) draws(); else if (partly_) sum = g.before;
        }
        Base::willRestore();
    }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        const uint64_t before = sum;
        // Where a layer begins says nothing about its pixels, unless it has edges or a filter.
        if (partly_ && !rec.fBounds && !(rec.fPaint && rec.fPaint->getImageFilter())) add('L'); else place('L');
        if (rec.fBackdrop) known = false;
        if (rec.fBounds) add(*rec.fBounds);
        paint(rec.fPaint);
        add(rec.fSaveLayerFlags);
        // An empty layer can change pixels too, unless it is only put on top.
        const bool plain = !rec.fPaint || (rec.fPaint->isSrcOver() && !rec.fPaint->getColorFilter() && (!rec.fPaint->getImageFilter() || is_soft(rec.fPaint->getImageFilter())));
        groups_.push_back({before, !plain});
        return Base::getSaveLayerStrategy(rec);
    }
    void onDrawPaint(const SkPaint &p) override { draws(); place('p'); paint(p); }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { if (unseen(r, &p)) return; place('R'); add(r); paint(p); }
    void onDrawOval(const SkRect &r, const SkPaint &p) override { if (unseen(r, &p)) return; place('O'); add(r); paint(p); }
    void onDrawArc(const SkRect &r, SkScalar a, SkScalar b, bool c, const SkPaint &p) override { if (unseen(r, &p)) return; place('A'); add(r, a, b, c); paint(p); }
    void onDrawRRect(const SkRRect &r, const SkPaint &p) override { if (unseen(r.rect(), &p)) return; place('Q'); add(r); paint(p); }
    void onDrawDRRect(const SkRRect &a, const SkRRect &b, const SkPaint &p) override { if (unseen(a.rect(), &p)) return; place('D'); add(a, b); paint(p); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override { if (path.isInverseFillType() ? (draws(), false) : unseen(path.getBounds(), &p)) return; place('P'); shape(path); paint(p); }
    void onDrawPoints(PointMode mode, size_t count, const SkPoint points[], const SkPaint &p) override { draws(); place('.'); add((int)mode); bytes(points, count * sizeof(SkPoint)); paint(p); }
    void onDrawTextBlob(const SkTextBlob *blob, SkScalar x, SkScalar y, const SkPaint &p) override {
        if (unseen(blob->bounds().makeOffset(x, y), &p)) return;
        static const SkSerialProcs procs = by_id();
        place('T');
        add(x, y);
        if (auto data = blob->serialize(procs)) bytes(data->data(), data->size()); else known = false;
        paint(p);
    }
    void onDrawImage2(const SkImage *i, SkScalar x, SkScalar y, const SkSamplingOptions &s, const SkPaint *p) override { if (unseen(SkRect::MakeXYWH(x, y, (float)i->width(), (float)i->height()), p)) return; place('i'); add(x, y); image(i, s); paint(p); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
        if (unseen(r, p)) return;
        place('I');
        add(from, r, (int)c);
        image(i, s);
        paint(p);
    }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *with) override {
        if (with) { known = false; return; }
        this->save();
        if (m) this->concat(*m);
        p->playback(this);
        this->restore();
    }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        const char *name = d->getTypeName();
        this->save();
        if (m) this->concat(*m);
        if (partly_ && this->quickReject(d->getBounds())) { this->restore(); return; }
        const bool nested = name && (!std::strcmp(name, "SkRecordedDrawable") || !std::strcmp(name, "SrWhole"));
        if (!nested) draws();
        if (name && !std::strcmp(name, "SrLive")) {
            // Its place is in its bounds, since some have a matrix and some don't. Where the clip cuts it, only roughly.
            auto *live = static_cast<LiveDrawable *>(d);
            const uint64_t key = live->key;
            const SkMatrix m = this->getTotalMatrix();
            const SkRect r = m.mapRect(live->whole).makeOffset(-from_), cut = m.mapRect(live->area).makeOffset(-from_);
            const float step = std::max(1.f, 2 * std::min(std::fabs(m.getScaleX()) + std::fabs(m.getSkewX()), std::fabs(m.getScaleY()) + std::fabs(m.getSkewY())));
            auto edge = [&](float all, float seen) { return std::fabs(all - seen) < 0.01f ? 1 << 30 : (int)std::floor(std::clamp(seen, -1e6f, 1e6f) / step); };
            const int at[8] = {near(r.left()), near(r.top()), near(r.right()), near(r.bottom()),
                               edge(r.left(), cut.left()), edge(r.top(), cut.top()), edge(r.right(), cut.right()), edge(r.bottom(), cut.bottom())};
            if (!key || m.hasPerspective()) known = false;
            add('G', key, at);
        } else if (nested) {
            d->draw(this);
        } else if (is_rows(d)) {
            const SkRect r = this->getTotalMatrix().mapRect(d->getBounds()).makeOffset(-from_);
            const int at[4] = {near(r.left()), near(r.top()), near(r.right()), near(r.bottom())};
            add('g', rows_key(d), at);
        } else {
            known = false;
        }
        this->restore();
    }
    void onClipRect(const SkRect &r, SkClipOp op, ClipEdgeStyle e) override { place('1'); add(r, (int)op, (int)e); Base::onClipRect(r, op, e); }
    void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override { place('2'); add(r, (int)op, (int)e); Base::onClipRRect(r, op, e); }
    void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override { place('3'); shape(p); add((int)op, (int)e); Base::onClipPath(p, op, e); }
    void onClipShader(sk_sp<SkShader> s, SkClipOp op) override { known = false; Base::onClipShader(std::move(s), op); }
    void onClipRegion(const SkRegion &r, SkClipOp op) override { known = false; Base::onClipRegion(r, op); }
    void onResetClip() override { known = false; Base::onResetClip(); }
    // Not used here so far
    void onDrawGlyphRunList(const sktext::GlyphRunList &, const SkPaint &) override { known = false; }
    void onDrawSlug(const sktext::gpu::Slug *, const SkPaint &) override { known = false; }
    void onDrawPatch(const SkPoint[12], const SkColor[4], const SkPoint[4], SkBlendMode, const SkPaint &) override { known = false; }
    void onDrawBehind(const SkPaint &) override { known = false; }
    bool onDoSaveBehind(const SkRect *) override { known = false; return false; }
    void onDrawRegion(const SkRegion &, const SkPaint &) override { known = false; }
    void onDrawImageLattice2(const SkImage *, const Lattice &, const SkRect &, SkFilterMode, const SkPaint *) override { known = false; }
    void onDrawAtlas2(const SkImage *, const SkRSXform[], const SkRect[], const SkColor[], int, SkBlendMode, const SkSamplingOptions &, const SkRect *, const SkPaint *) override { known = false; }
    void onDrawMesh(const SkMesh &, sk_sp<SkBlender>, const SkPaint &) override { known = false; }
    void onDrawVerticesObject(const SkVertices *, SkBlendMode, const SkPaint &) override { known = false; }
    void onDrawShadowRec(const SkPath &, const SkDrawShadowRec &) override { known = false; }
    void onDrawAnnotation(const SkRect &, const char what[], SkData *id) override {
        if (!std::strcmp(what, kPiecesBegin) && id && id->size() == 4) std::memcpy(&whole_, id->data(), 4);
        else if (!std::strcmp(what, kPiecesEnd)) whole_ = 0;
    }
    uint32_t whole_ = 0;  // the image whose pieces follow
    void onDrawEdgeAAQuad(const SkRect &, const SkPoint[4], QuadAAFlags, const SkColor4f &, SkBlendMode) override { known = false; }
    void onDrawEdgeAAImageSet2(const ImageSetEntry[], int, const SkPoint[], const SkMatrix[], const SkSamplingOptions &, const SkPaint *, SrcRectConstraint) override { known = false; }
    SkPoint from_;
    const bool partly_;
    std::vector<Group> groups_;
};

std::list<KeptLayer> &layers() { static thread_local auto &l = *new std::list<KeptLayer>; return l; }
}  // namespace

std::optional<uint64_t> fingerprint(const std::function<void(SkCanvas *)> &draw, SkPoint from, const SkIRect *seen) {
    Fingerprint f(from, seen);
    draw(&f);
    if (!f.known) return {};
    return f.sum;
}
uint64_t live_key(std::initializer_list<double> numbers, uint64_t more) {
    const uint64_t k = SkChecksum::Hash64(numbers.begin(), numbers.size() * sizeof(double), more);
    return k ? k : 1;
}
KeptLayer &kept_layer(uint64_t what) {
    auto &all = layers();
    for (auto l = all.begin(); l != all.end(); ++l) if (l->what == what) { all.splice(all.begin(), all, l); return all.front(); }
    all.emplace_front();
    all.front().what = what;
    return all.front();
}
// What a few frames didn't use goes, and so do the oldest pictures beyond 128 MB.
void trim_kept_layers() {
    const uint64_t now = frames_begun();
    int64_t bytes = 0;
    layers().remove_if([&](const KeptLayer &l) {
        if (l.image) bytes += (int64_t)l.image->width() * l.image->height() * 4;
        return l.frame + 8 < now || bytes > (128 << 20);
    });
}
