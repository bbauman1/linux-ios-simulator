#include "kept.h"
#include "frame.h"
#include "gradient_rows.h"
#include "tilted_rows.h"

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

#include <atomic>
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
    // `scale`: a number for any scale, if this is the one now. 0: only for this one.
    Fingerprint(SkPoint from, const SkIRect *seen, float scale = 0) : SkNWayCanvas(1, 1), from_(from), partly_(seen), scale_(scale) {
        this->resetCanvas(seen ? *seen : SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000));
        if (seen) add(*seen);
    }
    // A sum for each strip of rows of a frame, see strip_sums. Then `sum` is only that of the thing at hand.
    Fingerprint(SkISize size, int strip) : SkNWayCanvas(1, 1), from_{0, 0}, partly_(true), size_(size), strip_(strip), sums_((size_t)((size.height() + strip - 1) / strip)) {
        this->resetCanvas(SkIRect::MakeSize(size));
    }
    uint64_t sum = 0;
    bool known = true;
    SkIRect reach = SkIRect::MakeEmpty();  // all that is drawn, as far as its clips let it. A recording's own bounds leave those out
    std::vector<uint64_t> take_sums() { return std::move(sums_); }
    std::vector<ReaderSum> take_readers() {
        // What is drawn more than once can't be told apart later.
        std::sort(readers_.begin(), readers_.end(), [](const ReaderSum &a, const ReaderSum &b) { return a.what < b.what; });
        std::vector<ReaderSum> once;
        for (size_t i = 0, end; i < readers_.size(); i = end) {
            for (end = i + 1; end < readers_.size() && readers_[end].what == readers_[i].what;) end++;
            if (end == i + 1 && !readers_[i].area.isEmpty()) once.push_back(readers_[i]);
        }
        return once;
    }

private:
    using Base = SkNWayCanvas;
    void bytes(const void *p, size_t n) { sum = SkChecksum::Hash64(p, n, sum); }
    template <class... T> void add(const T &...v) { (bytes(&v, sizeof v), ...); }
    // Sums of the same numbers can differ a little at another place.
    static int near(float v) { return (int)std::lround(std::clamp(v, -1e6f, 1e6f) * 32); }
    void place(char op) {
        const SkM44 m = this->getLocalToDevice();
        if (strip_) { add(op, m); return; }
        const SkMatrix flat = m.asM33();
        if (flat.hasPerspective()) { known = false; return; }
        if (scale_ > 0) {
            const auto part = [&](float v) { return (int)std::lround(std::clamp(v / scale_, -1e5f, 1e5f) * 4096); };
            const int turn[4] = {part(flat.getScaleX()), part(flat.getSkewX()), part(flat.getSkewY()), part(flat.getScaleY())};
            const int at[2] = {near((flat.getTranslateX() - from_.x()) / scale_), near((flat.getTranslateY() - from_.y()) / scale_)};
            add(op, turn, at);
            return;
        }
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
            if (is_soft(f)) add(soft_numbers(f)); else if (is_shader(f)) add(shader_key(f)); else if (ours(f)) known = false; else part(f);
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
    struct Group {
        uint64_t before;  // the sum, or the state for strips
        bool drew, layer = false;
        enum { NOWHERE, SOFT, ALL } spreads = NOWHERE;
        sk_sp<SkImageFilter> filter = nullptr;
        SkMatrix matrix = SkMatrix::I();
        SkIRect clip = SkIRect::MakeEmpty(), touched = SkIRect::MakeEmpty();
    };
    void reaches(const SkRect *r, const SkPaint *p) {
        const SkMatrix m = this->getTotalMatrix();
        SkIRect there = this->getDeviceClipBounds();
        SkRect room;
        if (r && (!p || p->canComputeFastBounds()) && !m.hasPerspective() && !there.intersect(m.mapRect(p ? p->computeFastBounds(*r, &room) : *r).makeOutset(2, 2).roundOut())) return;
        reach.join(there);
    }
    bool unseen(const SkRect &r, const SkPaint *p) {
        if (!partly_) { reaches(&r, p); return false; }
        SkRect room;
        // In a layer with a filter, Skia's clip already includes what the filter brings in.
        if ((!p || p->canComputeFastBounds()) && this->quickReject(p ? p->computeFastBounds(r, &room) : r)) return true;
        if (!groups_.empty()) groups_.back().drew = true;
        return false;
    }
    // ---- strips
    // Something that is drawn, between its first and last number. `reads`: it also depends on all that is there already.
    struct Each {
        Fingerprint &f;
        bool seen = true;
        SkIRect area = SkIRect::MakeEmpty(), below = SkIRect::MakeEmpty();
        // All that the clip leaves
        explicit Each(Fingerprint *f) : f(*f) { if (f->strip_) start(f->getDeviceClipBounds()); else f->draws(), f->reaches(nullptr, nullptr); }
        Each(Fingerprint *f, const SkRect &r, const SkPaint *p) : f(*f) {
            if (!f->strip_) { seen = !f->unseen(r, p); return; }
            const SkMatrix m = f->getTotalMatrix();
            SkIRect clip = f->getDeviceClipBounds();
            SkRect room;
            if ((!p || p->canComputeFastBounds()) && !m.hasPerspective() && !clip.intersect(m.mapRect(p ? p->computeFastBounds(r, &room) : r).makeOutset(2, 2).roundOut())) { seen = false; return; }
            start(clip);
        }
        void start(const SkIRect &r) { area = r, seen = !r.isEmpty(), f.sum = f.state_; }
        void reads(const SkIRect &r) { below = r; }
        explicit operator bool() const { return seen; }
        void done() { if (seen && f.strip_) f.finish(area, below); seen = false; }
        ~Each() { done(); }
    };
    static uint64_t mixed(uint64_t a, uint64_t b) { a = (a ^ b) * 0x9E3779B97F4A7C15u; return a ^ a >> 29; }
    template <class Work> void in_strips(const SkIRect &r, Work work) {
        if (r.isEmpty()) return;
        for (int i = std::max(0, r.top()) / strip_, end = std::min((int)sums_.size(), (r.bottom() + strip_ - 1) / strip_); i < end; i++) work(sums_[(size_t)i]);
    }
    uint64_t unique() {
        static std::atomic<uint64_t> next{1};
        return mixed(next++, 0x7461707369u);
    }
    void finish(SkIRect r, const SkIRect &below) {
        if (!known) sum = unique(), known = true;
        if (!below.isEmpty()) for (const Drawn &d : drawn_) if (SkIRect::Intersects(d.area, below)) sum = mixed(sum, d.sum);
        r.join(below);
        for (size_t i = groups_.size(); i-- > 0;) if (Group &g = groups_[i]; g.layer) {
            if (g.spreads == Group::ALL) r = g.clip;
            else if (g.spreads == Group::SOFT) r.join(g.filter->filterBounds(r, g.matrix, SkImageFilter::kForward_MapDirection, nullptr).makeOutset(2, 2));
            // A blur outside takes in what is beyond the clip here
            g.touched.join(r);
        }
        in_strips(r, [&](uint64_t &s) { s = mixed(s, sum); });
        drawn_.push_back({r, sum});
    }
    void begin_layer(const SaveLayerRec &rec, Group &g, bool plain) {
        const SkImageFilter *f = rec.fPaint ? rec.fPaint->getImageFilter() : nullptr;
        g.layer = true, g.matrix = this->getTotalMatrix(), g.clip = this->getDeviceClipBounds();
        // A shader effect says itself how far it reaches.
        if (is_shader(f) && g.matrix.isScaleTranslate()) if (!g.clip.intersect(g.matrix.mapRect(f->computeFastBounds(SkRect::MakeEmpty())).makeOutset(2, 2).roundOut())) g.clip.setEmpty();
        if (f) g.filter = sk_ref_sp(f), g.spreads = is_soft(f) && !g.matrix.hasPerspective() ? Group::SOFT : Group::ALL;
        if (!known) sum = unique(), known = true;
        state_ = sum;
        if (rec.fBackdrop || (rec.fSaveLayerFlags & SkCanvas::kInitWithPrevious_SaveLayerFlag)) finish(g.clip, g.clip), g.touched = g.clip;
        else if (!plain) finish(g.clip, SkIRect::MakeEmpty()), g.touched = g.clip;
    }
    void clipped() {
        if (!strip_) return;
        if (!known) sum = unique(), known = true;
        state_ = sum;
    }

    void draws() { if (!groups_.empty()) groups_.back().drew = true; }
    void willSave() override { if (strip_) { groups_.push_back({state_, false}); Base::willSave(); return; } const uint64_t before = sum; add('s'); groups_.push_back({before, false}); Base::willSave(); }
    void willRestore() override {
        if (strip_) {
            const Group g = std::move(groups_.back());
            groups_.pop_back();
            // Two layers with one thing each aren't one with both.
            if (g.layer) {
                in_strips(g.touched, [&](uint64_t &s) { s = mixed(s, state_ + 1); });
                drawn_.push_back({g.touched, state_ + 1});
            }
            state_ = g.before;
            Base::willRestore();
            return;
        }
        add('r');
        if (!groups_.empty()) {
            const Group g = groups_.back();
            groups_.pop_back();
            if (g.drew) draws(); else if (partly_) sum = g.before;
        }
        Base::willRestore();
    }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        if (strip_) sum = state_;
        const uint64_t before = sum;
        // Where a layer begins says nothing about its pixels, unless it has edges or a filter.
        if (partly_ && !rec.fBounds && !(rec.fPaint && rec.fPaint->getImageFilter())) add('L'); else place('L');
        if (rec.fBackdrop) known = false;
        // Often whole pixels around the contents, so they change a little while a layer moves. Their contents say the rest.
        if (rec.fBounds && strip_) add(*rec.fBounds);
        else if (rec.fBounds) for (float v : {rec.fBounds->fLeft, rec.fBounds->fTop, rec.fBounds->fRight, rec.fBounds->fBottom}) add(std::floor(v / 8));
        paint(rec.fPaint);
        add(rec.fSaveLayerFlags);
        // An empty layer can change pixels too, unless it is only put on top.
        const bool plain = !rec.fPaint || (rec.fPaint->isSrcOver() && !rec.fPaint->getColorFilter() && (!rec.fPaint->getImageFilter() || is_soft(rec.fPaint->getImageFilter())));
        Group g{before, !plain};
        if (strip_) begin_layer(rec, g, plain);
        else if (!plain || rec.fSaveLayerFlags || (rec.fPaint && rec.fPaint->getImageFilter())) reaches(nullptr, nullptr);
        groups_.push_back(std::move(g));
        return Base::getSaveLayerStrategy(rec);
    }
    void onDrawPaint(const SkPaint &p) override { Each e(this); if (!e) return; place('p'); paint(p); }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { Each e(this, r, &p); if (!e) return; place('R'); add(r); paint(p); }
    void onDrawOval(const SkRect &r, const SkPaint &p) override { Each e(this, r, &p); if (!e) return; place('O'); add(r); paint(p); }
    void onDrawArc(const SkRect &r, SkScalar a, SkScalar b, bool c, const SkPaint &p) override { Each e(this, r, &p); if (!e) return; place('A'); add(r, a, b, c); paint(p); }
    void onDrawRRect(const SkRRect &r, const SkPaint &p) override { Each e(this, r.rect(), &p); if (!e) return; place('Q'); add(r); paint(p); }
    void onDrawDRRect(const SkRRect &a, const SkRRect &b, const SkPaint &p) override { Each e(this, a.rect(), &p); if (!e) return; place('D'); add(a, b); paint(p); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override {
        const auto work = [&] { place('P'); shape(path); paint(p); };
        if (path.isInverseFillType()) { Each e(this); if (e) work(); } else { Each e(this, path.getBounds(), &p); if (e) work(); }
    }
    void onDrawPoints(PointMode mode, size_t count, const SkPoint points[], const SkPaint &p) override { Each e(this); if (!e) return; place('.'); add((int)mode); bytes(points, count * sizeof(SkPoint)); paint(p); }
    void onDrawTextBlob(const SkTextBlob *blob, SkScalar x, SkScalar y, const SkPaint &p) override {
        Each e(this, blob->bounds().makeOffset(x, y), &p);
        if (!e) return;
        static const SkSerialProcs procs = by_id();
        place('T');
        add(x, y);
        if (strip_) add(blob->uniqueID());
        else if (auto data = blob->serialize(procs)) bytes(data->data(), data->size()); else known = false;
        paint(p);
    }
    void onDrawImage2(const SkImage *i, SkScalar x, SkScalar y, const SkSamplingOptions &s, const SkPaint *p) override { Each e(this, SkRect::MakeXYWH(x, y, (float)i->width(), (float)i->height()), p); if (!e) return; place('i'); add(x, y); image(i, s); paint(p); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
        Each e(this, r, p);
        if (!e) return;
        place('I');
        add(from, r, (int)c);
        image(i, s);
        paint(p);
    }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *with) override {
        if (with) { unknown(); return; }
        this->save();
        if (m) this->concat(*m);
        p->playback(this);
        this->restore();
    }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        const char *name = d->getTypeName();
        this->save();
        if (m) this->concat(*m);
        const bool nested = name && (!std::strcmp(name, "SkRecordedDrawable") || !std::strcmp(name, "SrWhole"));
        if (nested) {
            if (!partly_ || !this->quickReject(d->getBounds())) d->draw(this);
        } else if (strip_) {
            if (!this->quickReject(d->getBounds())) one_drawable(d, name); else readers_.push_back({d, SkIRect::MakeEmpty(), 0});
        } else if (!partly_ || !this->quickReject(d->getBounds())) {
            draws();
            drawable(d, name);
        }
        this->restore();
    }
    void one_drawable(SkDrawable *d, const char *name) {
        const SkMatrix m = this->getTotalMatrix();
        if (!name || std::strcmp(name, "SrLive")) {
            Each e(this, d->getBounds(), nullptr);
            if (!e) return;
            place('g');
            if (is_rows(d)) add(rows_key(d)); else if (const auto look = tilted_look(d)) tilted(*look, look->matrix); else known = false;
            return;
        }
        auto *live = static_cast<LiveDrawable *>(d);
        SkIRect all = SkIRect::MakeSize(size_);
        readers_.push_back({live, SkIRect::MakeEmpty(), 0});
        if (live->whole != kAnywhere && !m.hasPerspective()) {
            const SkIRect reach = live->tight.isEmpty() ? m.mapRect(live->whole).makeOutset(4, 4).roundOut() : m.mapRect(live->tight).roundOut();
            if (!all.intersect(reach)) return;
        }
        Each e(this);
        if (!e) return;
        e.area = all, e.reads(all);
        place('G');
        add(live->key, live->whole, live->area);
        if (!live->key) { known = false; return; }
        if (std::any_of(groups_.begin(), groups_.end(), [](const Group &g) { return g.layer; })) return;
        e.done();
        readers_.back() = {live, all, sum};
    }
    void tilted(const TiltedLook &look, const SkMatrix &m) {
        float nine[9];
        m.get9(nine);
        add(look.image, look.every, look.color_rb, look.color_ga, look.part, nine);
    }
    void unknown() { Each e(this); known = false; }
    void drawable(SkDrawable *d, const char *name) {
        if (scale_ > 0) { known = false; return; }  // made for this scale
        if (name && !std::strcmp(name, "SrLive")) {
            // Its place is in its bounds, since some have a matrix and some don't. Where the clip cuts it, only roughly.
            auto *live = static_cast<LiveDrawable *>(d);
            const uint64_t key = live->key;
            const SkMatrix m = this->getTotalMatrix();
            // It reads all of this, also where a clip keeps it from drawing.
            if (live->whole == kAnywhere || m.hasPerspective()) reaches(nullptr, nullptr); else reach.join(m.mapRect(live->whole).makeOutset(4, 4).roundOut());
            const SkRect r = m.mapRect(live->whole).makeOffset(-from_), cut = m.mapRect(live->area).makeOffset(-from_);
            const float step = std::max(1.f, 2 * std::min(std::fabs(m.getScaleX()) + std::fabs(m.getSkewX()), std::fabs(m.getScaleY()) + std::fabs(m.getSkewY())));
            auto edge = [&](float all, float seen) { return std::fabs(all - seen) < 0.01f ? 1 << 30 : (int)std::floor(std::clamp(seen, -1e6f, 1e6f) / step); };
            const int at[8] = {near(r.left()), near(r.top()), near(r.right()), near(r.bottom()),
                               edge(r.left(), cut.left()), edge(r.top(), cut.top()), edge(r.right(), cut.right()), edge(r.bottom(), cut.bottom())};
            if (!key || m.hasPerspective()) known = false;
            add('G', key, at);
        } else if (is_rows(d)) {
            const SkRect all = d->getBounds();
            reaches(&all, nullptr);
            const SkRect r = this->getTotalMatrix().mapRect(d->getBounds()).makeOffset(-from_);
            const int at[4] = {near(r.left()), near(r.top()), near(r.right()), near(r.bottom())};
            add('g', rows_key(d), at);
        } else if (const auto look = tilted_look(d)) {
            const SkMatrix m = SkMatrix::Concat(this->getTotalMatrix(), look->matrix);
            const SkRect all = d->getBounds();
            reaches(&all, nullptr);
            if (m.hasPerspective()) { known = false; return; }
            add('t', near(m.getTranslateX() - from_.x()), near(m.getTranslateY() - from_.y()));
            tilted(*look, SkMatrix::MakeAll(m.getScaleX(), m.getSkewX(), 0, m.getSkewY(), m.getScaleY(), 0, 0, 0, 1));
        } else {
            known = false;
        }
    }
    void onClipRect(const SkRect &r, SkClipOp op, ClipEdgeStyle e) override { if (strip_) sum = state_; place('1'); add(r, (int)op, (int)e); clipped(); Base::onClipRect(r, op, e); }
    void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override { if (strip_) sum = state_; place('2'); add(r, (int)op, (int)e); clipped(); Base::onClipRRect(r, op, e); }
    void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override { if (strip_) sum = state_; place('3'); shape(p); add((int)op, (int)e); clipped(); Base::onClipPath(p, op, e); }
    void onClipShader(sk_sp<SkShader> s, SkClipOp op) override { if (strip_) sum = state_; known = false; clipped(); Base::onClipShader(std::move(s), op); }
    void onClipRegion(const SkRegion &r, SkClipOp op) override { if (strip_) sum = state_; known = false; clipped(); Base::onClipRegion(r, op); }
    void onResetClip() override { if (strip_) sum = state_; known = false; clipped(); Base::onResetClip(); }
    // Not used here so far
    void onDrawGlyphRunList(const sktext::GlyphRunList &, const SkPaint &) override { unknown(); }
    void onDrawSlug(const sktext::gpu::Slug *, const SkPaint &) override { unknown(); }
    void onDrawPatch(const SkPoint[12], const SkColor[4], const SkPoint[4], SkBlendMode, const SkPaint &) override { unknown(); }
    void onDrawBehind(const SkPaint &) override { unknown(); }
    bool onDoSaveBehind(const SkRect *) override { unknown(); return false; }
    void onDrawRegion(const SkRegion &, const SkPaint &) override { unknown(); }
    void onDrawImageLattice2(const SkImage *, const Lattice &, const SkRect &, SkFilterMode, const SkPaint *) override { unknown(); }
    void onDrawAtlas2(const SkImage *, const SkRSXform[], const SkRect[], const SkColor[], int, SkBlendMode, const SkSamplingOptions &, const SkRect *, const SkPaint *) override { unknown(); }
    void onDrawMesh(const SkMesh &, sk_sp<SkBlender>, const SkPaint &) override { unknown(); }
    void onDrawVerticesObject(const SkVertices *, SkBlendMode, const SkPaint &) override { unknown(); }
    void onDrawShadowRec(const SkPath &, const SkDrawShadowRec &) override { unknown(); }
    void onDrawAnnotation(const SkRect &, const char what[], SkData *id) override {
        if (!std::strcmp(what, kPiecesBegin) && id && id->size() == 4) std::memcpy(&whole_, id->data(), 4);
        else if (!std::strcmp(what, kPiecesEnd)) whole_ = 0;
    }
    uint32_t whole_ = 0;  // the image whose pieces follow
    void onDrawEdgeAAQuad(const SkRect &, const SkPoint[4], QuadAAFlags, const SkColor4f &, SkBlendMode) override { unknown(); }
    void onDrawEdgeAAImageSet2(const ImageSetEntry[], int, const SkPoint[], const SkMatrix[], const SkSamplingOptions &, const SkPaint *, SrcRectConstraint) override { unknown(); }
    SkPoint from_;
    const bool partly_;
    const float scale_ = 0;
    std::vector<Group> groups_;
    // Only for strips
    const SkISize size_ = {0, 0};
    const int strip_ = 0;
    std::vector<uint64_t> sums_;
    struct Drawn { SkIRect area; uint64_t sum; };
    std::vector<Drawn> drawn_;  // so far, and where
    std::vector<ReaderSum> readers_;
    uint64_t state_ = 0;  // of the clips and layers around
};

std::list<KeptLayer> &layers() { static thread_local auto &l = *new std::list<KeptLayer>; return l; }
}  // namespace

std::optional<uint64_t> fingerprint(const std::function<void(SkCanvas *)> &draw, SkPoint from, const SkIRect *seen, SkIRect *reach) {
    Fingerprint f(from, seen);
    draw(&f);
    if (reach) *reach = f.reach;
    if (!f.known) return {};
    return f.sum;
}
std::optional<uint64_t> fingerprint_at_any_scale(const std::function<void(SkCanvas *)> &draw, SkPoint from, float scale) {
    Fingerprint f(from, nullptr, scale);
    draw(&f);
    if (!f.known) return {};
    return f.sum;
}
std::vector<uint64_t> strip_sums(SkDrawable *calls, SkISize size, int strip, std::vector<ReaderSum> *readers) {
    Fingerprint f(size, strip);
    calls->draw(&f);
    if (readers) *readers = f.take_readers();
    return f.take_sums();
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
