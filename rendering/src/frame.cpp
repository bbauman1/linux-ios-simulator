#include "frame.h"

#include "include/core/SkBBHFactory.h"
#include "include/core/SkDrawable.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkRRect.h"
#include "include/core/SkRegion.h"
#include "include/utils/SkNWayCanvas.h"
#include "src/core/SkBlitter.h"
#include "src/core/SkCanvasPriv.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkPathRaw.h"
#include "src/core/SkScan.h"

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdarg>
#include <cstdlib>
#include <cstring>
#include <optional>
#include <thread>

// Skia cuts a shape at the clip before it smooths the edges, which moves them a little. A shape that crosses two strips, or the
// side of the screen, would get other edges than one in full sight. The linker sends Skia's own calls here (--wrap), and the
// shape stays whole while only the clip is written to.
#define FILL_PATH _ZN6SkScan11AAAFillPathERK9SkPathRawP9SkBlitterRK7SkIRectS7_b
#define JOIN(a, b) a##b
#define NAME(a, b) JOIN(a, b)
extern "C" void NAME(__real_, FILL_PATH)(const SkPathRaw &, SkBlitter *, const SkIRect &, const SkIRect &, bool);
extern "C" void NAME(__wrap_, FILL_PATH)(const SkPathRaw &path, SkBlitter *blitter, const SkIRect &box, const SkIRect &clip, bool rows) {
    const SkIRect most = SkIRect::MakeLTRB(-8000, -8000, 16000, 16000);
    if (clip.contains(box) || path.isInverseFillType() || !most.contains(box)) { NAME(__real_, FILL_PATH)(path, blitter, box, clip, rows); return; }
    SkRectClipBlitter inside;
    inside.init(blitter, clip);
    NAME(__real_, FILL_PATH)(path, &inside, box, box, rows);
}

// ---------------------------------------------------------------- threads
namespace {
class Pool {
public:
    static thread_local bool inside;
    static Pool &shared() { static Pool &p = *new Pool; return p; }
    void run(int count, const std::function<void(int)> &work) {
        // One job at a time. Whoever comes second, or from inside a job, does its work alone.
        std::unique_lock<std::mutex> mine(busy_, std::try_to_lock);
        if (count < 2 || threads_ == 0 || inside || !mine) { for (int i = 0; i < count; i++) work(i); return; }
        {
            std::lock_guard<std::mutex> hold(lock_);
            work_ = &work, count_ = count, next_ = 0;
            round_++;
        }
        wake_.notify_all();
        help(work, count);
        // Only for those who joined. After a fork() there are none.
        std::unique_lock<std::mutex> hold(lock_);
        work_ = nullptr;
        done_.wait(hold, [&] { return joined_ == 0; });
    }

private:
    Pool() {
        const int most = std::clamp((int)std::thread::hardware_concurrency(), 1, 8);
        for (int i = 1; i < most; i++) {
            std::thread([this] {
                inside = true;
                uint64_t seen = 0;
                std::unique_lock<std::mutex> hold(lock_);
                for (;;) {
                    wake_.wait(hold, [&] { return work_ && round_ != seen; });
                    seen = round_;
                    joined_++;
                    // The caller waits for those who joined, but clears the job before that.
                    const auto &work = *work_;
                    const int count = count_;
                    hold.unlock();
                    help(work, count);
                    hold.lock();
                    if (--joined_ == 0) done_.notify_all();
                }
            }).detach();
            threads_++;
        }
    }
    void help(const std::function<void(int)> &work, int count) {
        const bool was = inside;
        inside = true;
        for (int i; (i = next_.fetch_add(1)) < count;) work(i);
        inside = was;
    }
    std::mutex busy_, lock_;
    std::condition_variable wake_, done_;
    const std::function<void(int)> *work_ = nullptr;
    int count_ = 0, joined_ = 0, threads_ = 0;
    uint64_t round_ = 0;
    std::atomic<int> next_{0};
};
thread_local bool Pool::inside = false;

// With SIMRENDER_TRACE=<milliseconds> in the environment, every frame that took longer prints what its time went to.
struct Trace {
    using Clock = std::chrono::steady_clock;
    static double limit() { static const double ms = [] { const char *v = std::getenv("SIMRENDER_TRACE"); return v ? std::atof(v) : -1; }(); return ms; }
    static thread_local std::string lines;
    static thread_local int depth;
    std::string what;
    size_t at = 0;
    Clock::time_point began;
    const bool on;
    __attribute__((format(printf, 2, 3))) explicit Trace(const char *format, ...) : on(limit() >= 0 && !Pool::inside) {
        if (!on) return;
        char text[200];
        va_list args;
        va_start(args, format);
        std::vsnprintf(text, sizeof text, format, args);
        va_end(args);
        what = std::string((size_t)++depth * 2, ' ') + text, at = lines.size(), began = Clock::now();
    }
    ~Trace() {
        if (!on) return;
        const double ms = std::chrono::duration<double, std::milli>(Clock::now() - began).count();
        char text[32];
        std::snprintf(text, sizeof text, ": %.2f ms\n", ms);
        lines.insert(at, what + text);
        if (--depth > 0) return;
        if (ms >= limit()) std::fprintf(stderr, "[simrender]\n%s", lines.c_str());
        lines.clear();
    }
};
thread_local std::string Trace::lines;
thread_local int Trace::depth = 0;

struct Reading final : SkDrawable {
    std::function<void(SkCanvas *)> draw;
    SkRect onGetBounds() override { return SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f); }
    void onDraw(SkCanvas *c) override { draw(c); }
};
// A picture that Skia neither unpacks nor cuts to the clip while recording.
struct Whole final : SkDrawable {
    sk_sp<SkPicture> picture;
    const char *getTypeName() const override { return "SrWhole"; }
    SkRect onGetBounds() override { return picture->cullRect(); }
    void onDraw(SkCanvas *c) override { c->drawPicture(picture); }
    sk_sp<SkPicture> onMakePictureSnapshot() override { return picture; }
};
bool is_whole(SkDrawable *d) { return d->getTypeName() && !std::strcmp(d->getTypeName(), "SrWhole"); }

// The filter for shaders uses all cores itself, and works on the whole area at once.
bool has_shader(const SkImageFilter *f) {
    if (!f) return false;
    if (f->getTypeName() && !std::strcmp(f->getTypeName(), "SrShaderFilter")) return true;
    for (int i = 0; i < f->countInputs(); i++) if (has_shader(f->getInput(i))) return true;
    return false;
}
bool needs_all(const SkCanvas::SaveLayerRec &rec) { return rec.fBackdrop || (rec.fPaint && has_shader(rec.fPaint->getImageFilter())); }

// Finds out whether a recording holds something that can't be drawn in strips.
class Search final : public SkNWayCanvas {
public:
    Search() : SkNWayCanvas(1 << 20, 1 << 20) { this->translate(1 << 19, 1 << 19); }
    bool found = false;
    static bool in(const SkPicture *p) { Search s; p->playback(&s); return s.found; }

private:
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override { found |= needs_all(rec); return SkNWayCanvas::getSaveLayerStrategy(rec); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override { if (is_whole(d)) found |= in(((Whole *)d)->picture.get()); else found = true; }
    void onDrawPicture(const SkPicture *p, const SkMatrix *, const SkPaint *) override { found |= in(p); }
};
}  // namespace

void in_parallel(int count, const std::function<void(int)> &work) { Pool::shared().run(count, work); }
void draw_reading(SkCanvas *canvas, std::function<void(SkCanvas *)> draw) {
    auto d = sk_make_sp<Reading>();
    d->draw = std::move(draw);
    canvas->drawDrawable(d.get());
}
void draw_whole(SkCanvas *canvas, sk_sp<SkPicture> p) {
    auto d = sk_make_sp<Whole>();
    d->picture = std::move(p);
    canvas->drawDrawable(d.get());
}

// ----------------------------------------------------------------- canvas
class FrameCanvas final : public SkNWayCanvas {
public:
    explicit FrameCanvas(sk_sp<SkSurface> s) : SkNWayCanvas(s->width(), s->height()), surface_(std::move(s)) { start(); }
    void flush() {
        if (layers_) return;  // comes when the layer is complete
        removeAll();
        if (auto p = recorder_.finishRecordingAsPicture()) play(p);
        start();
    }
    bool in_layer() const { return layers_ > 0; }

private:
    using Base = SkNWayCanvas;
    struct Clip { SkM44 matrix; std::function<void(SkCanvas *)> apply; };
    struct Level { SkM44 matrix; size_t clips; bool layer; };

    // ---- the state, to go on with it on another canvas
    void replay(SkCanvas *to, bool levels) const {
        size_t at = 0;
        auto clips = [&](size_t end) { for (; at < end; at++) { to->setMatrix(clips_[at].matrix); clips_[at].apply(to); } };
        if (levels) for (auto &l : levels_) { clips(l.clips); to->setMatrix(l.matrix); to->save(); }
        clips(clips_.size());
        to->setMatrix(closing_ ? closing_->matrix : this->getLocalToDevice());
    }
    void start() {
        SkRTreeFactory bounds;
        SkCanvas *c = recorder_.beginRecording(SkRect::MakeIWH(surface_->width(), surface_->height()), &bounds);
        replay(c, true);
        addCanvas(c);
    }
    void push(bool layer) { levels_.push_back({this->getLocalToDevice(), clips_.size(), layer}); }

    // ---- playing
    void play(const sk_sp<SkPicture> &p) {
        SkIRect area = p->cullRect().roundOut();
        if (!area.intersect(SkIRect::MakeWH(surface_->width(), surface_->height()))) return;
        surface_->notifyContentWillChange(SkSurface::kRetain_ContentChangeMode);  // images taken before keep their pixels
        SkPixmap all;
        // Strips have fixed places, so that the number of cores can't change a pixel.
        constexpr int kStrip = 192;
        const int first = area.top() / kStrip, last = (area.bottom() - 1) / kStrip;
        if (first == last || !surface_->peekPixels(&all)) { surface_->getCanvas()->drawPicture(p); return; }
        const SkSurfaceProps props = surface_->props();
        Trace trace("%d calls in %d strips, %d x %d", p->approximateOpCount(true), last - first + 1, area.width(), area.height());
        in_parallel(last - first + 1, [&](int i) {
            auto strip = SkSurfaces::WrapPixels(all, &props);
            SkCanvas *c = strip->getCanvas();
            c->clipRect(SkRect::MakeLTRB((float)area.left(), (float)((first + i) * kStrip), (float)area.right(), (float)((first + i + 1) * kStrip)));
            p->playback(c);
        });
    }
    // With all pixels in reach, and everything before it drawn.
    void read(const std::function<void(SkCanvas *)> &draw) {
        Trace trace("alone");
        flush();
        Trace own("only that");
        SkCanvas *c = surface_->getCanvas();
        c->save();
        const int count = c->getSaveCount();
        replay(c, false);
        draw(c);
        c->restoreToCount(count);
        c->restore();
    }

    // ---- layers: recorded apart, in case something in them has to be drawn on its own
    void begin_layer(const SaveLayerRec &rec) {
        outer_ = {rec.fBounds ? std::optional(*rec.fBounds) : std::nullopt, rec.fPaint ? *rec.fPaint : SkPaint(), rec.fSaveLayerFlags, needs_all(rec), rec.fBackdrop != nullptr, this->getDeviceClipBounds()};
        alone_ = false;
        SkRTreeFactory bounds;
        SkCanvas *c = layer_.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &bounds);
        if (rec.fBackdrop) c->saveLayer(rec); else c->save();
        c->setMatrix(this->getLocalToDevice());
        removeAll();
        addCanvas(c);
    }
    void end_layer(const SkM44 &matrix, bool backdrop) {
        removeAll();
        sk_sp<SkDrawable> content = layer_.finishRecordingAsDrawable();
        SkCanvas *main = recorder_.getRecordingCanvas();
        addCanvas(main);
        if (backdrop) { read([&](SkCanvas *c) { c->setMatrix(SkM44()); content->draw(c); }); return; }

        // Where something in the layer reads pixels, the layer gets a frame of its own. Then only that is drawn alone.
        SkIRect area;
        sk_sp<SkImage> image;
        // The same for a wide blur, or each strip would have to draw a lot around it as well.
        const bool soft = is_soft(outer_.paint.getImageFilter());
        if ((alone_ || soft) && contents_area(matrix, content->getBounds(), &area)) {
            if (area.isEmpty()) return;
            if (auto own = surface_->makeSurface(area.width(), area.height())) {
                Trace trace("own picture, %d x %d%s%s", area.width(), area.height(), alone_ ? ", read" : "", soft ? ", soft" : "");
                FrameCanvas inside(own);
                inside.translate(-(float)area.left(), -(float)area.top());
                content->draw(&inside);
                inside.flush();
                image = own->makeImageSnapshot();
            }
        }
        Trace trace("layer%s", soft && image ? " with its blur" : "");
        sk_sp<SkImageFilter> done = soft && image ? soft_prepared(outer_.paint.getImageFilter(), matrix.asM33(), image, area.topLeft(), outer_.clip) : nullptr;
        auto draw = [&](SkCanvas *c) {
            if (done) {
                SkPaint paint = outer_.paint;
                paint.setImageFilter(done);
                c->setMatrix(SkM44());
                c->drawRect(done->computeFastBounds({}), paint);
                return;
            }
            c->setMatrix(matrix);
            SaveLayerRec rec(outer_.bounds ? &*outer_.bounds : nullptr, &outer_.paint, outer_.flags);
            c->saveLayer(rec);
            c->setMatrix(SkM44());
            if (image) c->drawImage(image.get(), (float)area.left(), (float)area.top());
            else content->draw(c);
            c->restore();
        };
        if (outer_.needs_all || (alone_ && !image)) { read(draw); return; }
        SkPictureRecorder all;
        SkRTreeFactory bounds;
        draw(all.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &bounds));
        main->save();
        main->setMatrix(SkM44());
        draw_whole(main, all.finishRecordingAsPicture());
        main->restore();
    }
    // The pixels that the layer needs. False if the layer isn't drawn in the pixels of the screen.
    bool contents_area(const SkM44 &matrix, const SkRect &content, SkIRect *area) const {
        const SkMatrix m = matrix.asM33();
        if (m.hasPerspective()) return false;
        SkIRect seen = outer_.clip;
        if (auto *f = outer_.paint.getImageFilter()) {
            if (!m.isScaleTranslate() && as_IFB(f)->getCTMCapability() != SkImageFilter_Base::MatrixCapability::kComplex) return false;
            seen = f->filterBounds(seen, m, SkImageFilter::kReverse_MapDirection, nullptr);
        }
        if (outer_.bounds && !seen.intersect(m.mapRect(*outer_.bounds).roundOut())) seen.setEmpty();
        if (!seen.intersect(content.roundOut())) seen.setEmpty();
        // Blurs work on cells of pixels, which keep their places on the screen in most sizes.
        if (!seen.isEmpty()) seen.fLeft = seen.fLeft >= 0 ? seen.fLeft / 48 * 48 : -((47 - seen.fLeft) / 48 * 48), seen.fTop = seen.fTop >= 0 ? seen.fTop / 48 * 48 : -((47 - seen.fTop) / 48 * 48);
        *area = seen;
        return true;
    }

    // ---- what comes in
    void willSave() override { push(false); Base::willSave(); }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        const bool outermost = layers_++ == 0;
        if (outermost) begin_layer(rec); else alone_ |= needs_all(rec);
        push(true);
        return outermost ? kNoLayer_SaveLayerStrategy : Base::getSaveLayerStrategy(rec);
    }
    void willRestore() override {
        Base::willRestore();
        const Level level = levels_.back();
        levels_.pop_back();
        clips_.resize(level.clips);
        if (!level.layer || --layers_ > 0) return;
        closing_ = &level;  // the matrix here changes back only after this
        end_layer(level.matrix, outer_.backdrop);
        closing_ = nullptr;
    }
    void add(std::function<void(SkCanvas *)> apply) { clips_.push_back({this->getLocalToDevice(), std::move(apply)}); }
    void onClipRect(const SkRect &r, SkClipOp op, ClipEdgeStyle e) override { add([=](SkCanvas *c) { c->clipRect(r, op, e == kSoft_ClipEdgeStyle); }); Base::onClipRect(r, op, e); }
    void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override { add([=](SkCanvas *c) { c->clipRRect(r, op, e == kSoft_ClipEdgeStyle); }); Base::onClipRRect(r, op, e); }
    void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override { add([=](SkCanvas *c) { c->clipPath(p, op, e == kSoft_ClipEdgeStyle); }); Base::onClipPath(p, op, e); }
    void onClipShader(sk_sp<SkShader> s, SkClipOp op) override { add([=](SkCanvas *c) { c->clipShader(s, op); }); Base::onClipShader(s, op); }
    void onClipRegion(const SkRegion &r, SkClipOp op) override { add([=](SkCanvas *c) { c->clipRegion(r, op); }); Base::onClipRegion(r, op); }
    void onResetClip() override { add([](SkCanvas *c) { SkCanvasPriv::ResetClip(c); }); Base::onResetClip(); }

    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override {
        // Unpacked, so that what reads pixels is found. In a layer the clip here can be tighter than the real one.
        if (!layers_) { SkCanvas::onDrawPicture(p, m, paint); return; }
        alone_ |= Search::in(p);
        if (paint) { Base::onDrawPicture(p, m, paint); return; }
        auto d = sk_make_sp<Whole>();
        d->picture = sk_ref_sp(p);
        Base::onDrawDrawable(d.get(), m);
    }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (is_whole(d)) {
            if (layers_) alone_ |= Search::in(((Whole *)d)->picture.get());
            Base::onDrawDrawable(d, m);
        } else if (!layers_ && d->getTypeName() && !std::strcmp(d->getTypeName(), "SkRecordedDrawable")) {
            d->draw(this, m);  // a recording with something that reads pixels in it
        } else if (layers_) {
            alone_ = true;
            Base::onDrawDrawable(d, m);
        } else {
            read([&](SkCanvas *c) { if (m) c->concat(*m); d->draw(c); });
        }
    }

    sk_sp<SkSurface> surface_;
    SkPictureRecorder recorder_, layer_;
    std::vector<Clip> clips_;
    std::vector<Level> levels_;
    int layers_ = 0;
    bool alone_ = false;  // something in the layer reads pixels
    struct { std::optional<SkRect> bounds; SkPaint paint; uint32_t flags = 0; bool needs_all = false, backdrop = false; SkIRect clip = SkIRect::MakeEmpty(); } outer_;  // `clip`: before it began
    const Level *closing_ = nullptr;
};

// ------------------------------------------------------------------ frame
Frame::Frame(sk_sp<SkSurface> s) : canvas_(std::make_unique<FrameCanvas>(std::move(s))) {}
Frame::~Frame() = default;
std::unique_ptr<Frame> Frame::make(sk_sp<SkSurface> s) { return s ? std::unique_ptr<Frame>(new Frame(std::move(s))) : nullptr; }
std::shared_ptr<void> trace_frame(int width, int height) { return std::make_shared<Trace>("frame, %d x %d", width, height); }
SkCanvas *Frame::canvas() const { return canvas_.get(); }
void Frame::flush() { drawn_ = 0; canvas_->flush(); }
void Frame::count() { if (++drawn_ > 50000) flush(); }
bool Frame::rejects(const SkRect &r) const { return !canvas_->in_layer() && canvas_->quickReject(r); }
