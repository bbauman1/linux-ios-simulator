#include "frame.h"
#include "gradient_rows.h"
#include "tilted_rows.h"
#include "src/core/SkAAClip.h"
#include "kept.h"
#include "trace.h"

#include "include/core/SkBBHFactory.h"
#include "include/core/SkBitmap.h"
#include "include/core/SkDrawable.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkRRect.h"
#include "include/core/SkRegion.h"
#include "include/utils/SkNWayCanvas.h"
#include "include/utils/SkNoDrawCanvas.h"
#include "include/utils/SkPaintFilterCanvas.h"
#include "src/core/SkAnalyticEdge.h"
#include "src/core/SkBlitter.h"
#include "src/core/SkCanvasPriv.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkPathRaw.h"
#include "src/core/SkScan.h"

#include <algorithm>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <optional>
#include <thread>

// Skia cuts a shape at the clip before it smooths the edges, which moves them a little. A shape that crosses two strips, or the
// side of the screen, would get other edges than one in full sight. The linker sends Skia's own calls here (--wrap), and the
// shape stays whole while only the clip is written to.
#define FILL_PATH _ZN6SkScan11AAAFillPathERK9SkPathRawP9SkBlitterRK7SkIRectS7_b
#define JOIN(a, b) a##b
#define NAME(a, b) JOIN(a, b)
#define SET_LINE _ZN14SkAnalyticEdge7setLineERK7SkPointS2_
extern "C" void NAME(__real_, FILL_PATH)(const SkPathRaw &, SkBlitter *, const SkIRect &, const SkIRect &, bool);

namespace {
// Rows that all look the same, because only vertical lines go through them, in a shape that isn't convex: the straight sides of
// a round frame. Skia goes through such a shape row by row, and here every strip does so with the whole of it. So the shape is
// filled without all of these rows but one, and what that one gets is repeated.
struct Shorter {
    std::vector<SkPoint> points;
    SkPathRaw path;
    int row = 0, more = 0;  // the one that stays, and how often it is repeated after it

    bool make(const SkPathRaw &whole, const SkIRect &box) {
        if (box.height() < 64 || box.width() <= 32 || whole.verbs().size() > 400) return false;  // narrow ones get a mask instead of rows
        std::vector<std::pair<float, float>> busy;
        SkPoint first = {0, 0}, last = {0, 0};
        auto line = [&](SkPoint a, SkPoint b) {
            // The outline of a line has sides that lean by a hundred thousandth of a pixel.
            if (std::fabs(a.x() - b.x()) > 0.001f) busy.push_back(std::minmax(a.y(), b.y()));
        };
        const SkPoint *p = whole.points().data();
        for (const SkPathVerb v : whole.verbs()) {
            int n = 0;
            switch (v) {
            case SkPathVerb::kMove: line(last, first); first = last = *p++; continue;
            case SkPathVerb::kLine: line(last, *p); last = *p++; continue;
            case SkPathVerb::kClose: line(last, first); last = first; continue;
            case SkPathVerb::kQuad: case SkPathVerb::kConic: n = 2; break;
            case SkPathVerb::kCubic: n = 3; break;
            }
            float top = last.y(), bottom = top;
            for (int i = 0; i < n; i++) top = std::min(top, p[i].y()), bottom = std::max(bottom, p[i].y());
            busy.push_back({top, bottom});
            last = p[n - 1], p += n;
        }
        line(last, first);
        std::sort(busy.begin(), busy.end());
        busy.push_back({(float)box.bottom(), (float)box.bottom()});
        float from = 0, to = 0, end = (float)box.top();
        for (auto &[top, bottom] : busy) {
            if (top - end > to - from) from = end, to = top;
            end = std::max(end, bottom);
        }
        row = (int)std::ceil(from) + 1, more = (int)std::floor(to) - 2 - row;
        if (more < 24) return false;
        points.assign(whole.points().begin(), whole.points().end());
        for (SkPoint &q : points) q.fY = q.y() >= to ? q.y() - (float)more : std::min(q.y(), to - (float)more);
        path = whole;
        path.fPoints = points;
        path.fBounds.fBottom -= (float)more;
        return true;
    }
};
// Only what a strip can show of a shape. Skia sorts all of a shape's lines, and every strip would do so again. What lies above or
// below the strip only has to stay there, so all points of it but the ends are left out.
struct Near {
    std::vector<SkPoint> points;
    std::vector<SkPathVerb> verbs;
    std::vector<float> conics;
    SkPathRaw path;

    bool make(const SkPathRaw &whole, const SkIRect &box, const SkIRect &clip) {
        const float top = (float)clip.top() - 2, bottom = (float)clip.bottom() + 2;
        // Narrow ones get a mask instead of rows.
        if (whole.verbs().size() <= 64 || box.width() <= 32 || ((float)box.top() > top - 64 && (float)box.bottom() < bottom + 64)) return false;
        points.reserve(whole.points().size()), verbs.reserve(whole.verbs().size());
        SkPoint first = {0, 0}, last = {0, 0};
        bool open = false, there = false;  // there: `last` is in the new path
        auto begin = [&] {
            if (!there) points.push_back(last), verbs.push_back(open ? SkPathVerb::kLine : SkPathVerb::kMove);
            open = there = true;
        };
        auto away = [&](float high, float low) { return low <= top || high >= bottom; };
        auto line = [&](SkPoint to) {
            if (to == last) return;
            if (away(std::min(last.y(), to.y()), std::max(last.y(), to.y()))) there = false;
            else begin(), points.push_back(to), verbs.push_back(SkPathVerb::kLine);
            last = to;
        };
        auto close = [&] {
            line(first);
            if (open) verbs.push_back(SkPathVerb::kClose);
            open = there = false;
        };
        const SkPoint *p = whole.points().data();
        const float *w = whole.conics().data();
        for (const SkPathVerb v : whole.verbs()) {
            int n = 0;
            switch (v) {
            case SkPathVerb::kMove: close(); first = last = *p++; continue;
            case SkPathVerb::kLine: line(*p++); continue;
            case SkPathVerb::kClose: close(); continue;
            case SkPathVerb::kQuad: case SkPathVerb::kConic: n = 2; break;
            case SkPathVerb::kCubic: n = 3; break;
            }
            float high = last.y(), low = high;
            for (int i = 0; i < n; i++) high = std::min(high, p[i].y()), low = std::max(low, p[i].y());
            if (away(high, low)) {
                there = false;
            } else {
                begin();
                points.insert(points.end(), p, p + n), verbs.push_back(v);
                if (v == SkPathVerb::kConic) conics.push_back(*w);
            }
            if (v == SkPathVerb::kConic) w++;
            last = p[n - 1], p += n;
        }
        close();
        points.resize(whole.points().size(), last);  // Skia draws crossings another way when there are many points
        path = whole;
        path.fPoints = points, path.fVerbs = verbs, path.fConics = conics;
        return true;
    }
};
// The row where the edges of a shape begin at the earliest. Skia follows each long line from its top, row by row, also far above the
// strip. This takes it to the place where it would be by then.
thread_local int first_row = INT_MIN;
class Repeating final : public SkBlitter {
public:
    Repeating(SkBlitter *to, const Shorter &s, const SkIRect &clip, bool in_order) : to_(to), row_(s.row), more_(s.more), top_(std::max(s.row, clip.top())), bottom_(std::min(s.row + s.more + 1, clip.bottom())), in_order_(in_order) {}
    void blitH(int x, int y, int width) override {
        if (y != row_) to_->blitH(x, at(y), width);
        else if (bottom_ > top_) to_->blitRect(x, top_, width, bottom_ - top_);
    }
    void blitAntiH(int x, int y, const SkAlpha alpha[], const int16_t runs[]) override {
        if (y != row_) { to_->blitAntiH(x, at(y), alpha, runs); return; }
        if (bottom_ <= top_) return;
        int length = 0, sides = 0;
        for (int n; (n = runs[length]); length += n) if (alpha[length] && alpha[length] != 255) sides += n;
        if (in_order_ || sides > 16) {
            // A blitter that clips changes what it gets.
            for (int i = top_; i < bottom_; i++) {
                runs_.assign(runs, runs + length + 1), alpha_.assign(alpha, alpha + length + 1);
                to_->blitAntiH(x, i, alpha_.data(), runs_.data());
            }
            return;
        }
        for (int i = 0, n; (n = runs[i]); i += n) {
            if (alpha[i] == 255) to_->blitRect(x + i, top_, n, bottom_ - top_);
            else if (alpha[i]) for (int k = 0; k < n; k++) to_->blitV(x + i + k, top_, bottom_ - top_, alpha[i]);
        }
    }
    void blitV(int x, int y, int height, SkAlpha alpha) override { to_->blitV(x, at(y), at(y + height) - at(y), alpha); }
    void blitRect(int x, int y, int width, int height) override { to_->blitRect(x, at(y), width, at(y + height) - at(y)); }
    void blitAntiRect(int x, int y, int width, int height, SkAlpha left, SkAlpha right) override { to_->blitAntiRect(x, at(y), width, at(y + height) - at(y), left, right); }

    // Where to stop, so that `bottom` is reached
    int end(int bottom) const { return bottom <= row_ ? bottom : bottom <= row_ + more_ ? row_ + 1 : bottom - more_; }

private:
    int at(int y) const { return y > row_ ? y + more_ : y; }
    SkBlitter *to_;
    int row_, more_, top_, bottom_;
    bool in_order_;
    std::vector<int16_t> runs_;
    std::vector<SkAlpha> alpha_;
};
}  // namespace

extern "C" bool NAME(__real_, SET_LINE)(SkAnalyticEdge *, const SkPoint &, const SkPoint &);
extern "C" bool NAME(__wrap_, SET_LINE)(SkAnalyticEdge *e, const SkPoint &a, const SkPoint &b) {
    if (!NAME(__real_, SET_LINE)(e, a, b)) return false;
    if (first_row == INT_MIN) return true;
    const SkFixed top = first_row * SK_Fixed1;
    if (e->fUpperY >= top) return true;
    if (e->fLowerY <= top) return false;
    // To the next whole row at once, and then in whole steps
    const SkFixed whole = (e->fUpperY + 0xffff) & ~0xffff;
    e->fX = e->fUpperX = (SkFixed)(e->fUpperX + ((int64_t)e->fDX * (whole - e->fUpperY) >> 16) + (int64_t)e->fDX * ((top - whole) >> 16));
    e->fY = e->fUpperY = top;
    return true;
}
static void fill_near(const SkPathRaw &path, SkBlitter *blitter, const SkIRect &box, const SkIRect &clip, bool rows) {
    if (Shorter shorter; !path.isKnownToBeConvex() && shorter.make(path, box)) {
        Repeating all(blitter, shorter, clip, rows);
        SkIRect part = box;
        part.fBottom = std::min(box.bottom() - shorter.more, all.end(clip.bottom()));
        first_row = clip.top() <= shorter.row ? clip.top() : clip.top() <= shorter.row + shorter.more ? shorter.row : clip.top() - shorter.more;
        if (part.fBottom > part.fTop) NAME(__real_, FILL_PATH)(shorter.path, &all, part, part, rows);
        return;
    }
    // Not on beyond the clip. Narrow ones get a mask, which would look at the size.
    SkIRect part = box;
    if (box.width() > 32) part.fBottom = std::min(box.bottom(), clip.bottom()), first_row = clip.top();
    if (part.fBottom > part.fTop) NAME(__real_, FILL_PATH)(path, blitter, part, part, rows);
}
extern "C" void NAME(__wrap_, FILL_PATH)(const SkPathRaw &path, SkBlitter *blitter, const SkIRect &box, const SkIRect &clip, bool rows) {
    // Beyond about 8,000 pixels, Skia's edges lose their way unless it cuts the shape.
    const SkIRect most = SkIRect::MakeLTRB(-4000, -4000, 7000, 7000);
    if (path.isInverseFillType() || !most.contains(box)) { NAME(__real_, FILL_PATH)(path, blitter, box, clip, rows); return; }
    SkRectClipBlitter inside;
    if (!clip.contains(box)) inside.init(blitter, clip), blitter = &inside;
    if (Near near; near.make(path, box, clip)) {
        fill_near(near.path, blitter, box, clip, rows);
    } else {
        fill_near(path, blitter, box, clip, rows);
    }
    first_row = INT_MIN;
}

// ---------------------------------------------------------------- threads
// Skia finds out where a smooth clip comes to a plain rectangle, which is much faster, but by mistake only if that begins in the
// first row: it takes the last row's place in the clip for one in the picture. The linker sends its calls here (--wrap).
extern "C" bool __real__ZNK8SkAAClip6isRectEv(const SkAAClip *);
extern "C" bool __wrap__ZNK8SkAAClip6isRectEv(const SkAAClip *clip) {
    SkAAClip at_top;
    return clip->translate(0, -clip->getBounds().top(), &at_top) && __real__ZNK8SkAAClip6isRectEv(&at_top);
}

namespace {
class Pool {
public:
    static thread_local bool inside, yields;
    static Pool &shared() { static Pool &p = *new Pool; return p; }
    // Several threads can each have a job at a time. From inside a job or a step, `work` is done alone, unless the step may be `split`:
    // then cores with nothing else to do join in. Nobody can wait in a circle, as such a step waits only for the parts of its own job.
    void run(int count, const std::function<void(int)> &work) {
        if (count < 2 || threads_ == 0 || (inside && !splits)) { for (int i = 0; i < count; i++) work(i); return; }
        // One that can wait leaves most cores to the frames.
        Job job{&work, count, yields ? std::max(1, threads_ / 3) : threads_, splits};
        {
            std::lock_guard<std::mutex> hold(lock_);
            // Those that can't wait come first.
            if (yields) jobs_.push_back(&job); else jobs_.insert(jobs_.begin(), &job);
        }
        wake_.notify_all();
        help(job);
        // Only for those who joined. After a fork() there are none.
        std::unique_lock<std::mutex> hold(lock_);
        std::erase(jobs_, &job);
        done_.wait(hold, [&] { return job.joined == 0; });
    }

    // Things to do of which some wait for others. Each only for those that were added before it.
    struct Steps {
        struct Step { std::function<void()> work; bool split; std::vector<int> next; int waits = 0, rank = 0; };
        std::vector<Step> all;
        int add(std::function<void()> work, std::vector<int> after, bool split = false) {
            const int i = (int)all.size();
            std::sort(after.begin(), after.end());
            after.erase(std::unique(after.begin(), after.end()), after.end());
            all.push_back({std::move(work), split, {}, (int)after.size()});
            for (int a : after) all[a].next.push_back(i);
            return i;
        }
    };
    // Each begins as soon as it can. First come those that the longest row of others waits for.
    void run(Steps &steps) {
        auto &all = steps.all;
        for (int i = (int)all.size() - 1; i >= 0; i--) for (int n : all[i].next) all[i].rank = std::max(all[i].rank, all[n].rank + 1);
        if (all.size() < 2 || threads_ == 0 || (inside && !splits)) {
            for (auto &s : all) s.work();
            return;
        }
        Graph g{&all, {}, 0, 0, yields ? std::max(1, threads_ / 3) : threads_, splits};
        for (int i = 0; i < (int)all.size(); i++) if (!all[i].waits) g.ready.push_back(i);
        std::stable_sort(g.ready.begin(), g.ready.end(), [&](int a, int b) { return all[a].rank < all[b].rank; });
        std::unique_lock<std::mutex> hold(lock_);
        // Others wait for the step that this is in.
        if (g.of) graphs_.insert(graphs_.begin(), &g); else graphs_.push_back(&g);
        wake_.notify_all();
        for (;;) {
            if (!g.ready.empty()) { step(g, hold); continue; }
            if (g.done == (int)all.size()) break;
            // Then parts of its steps
            Job *part = nullptr;
            for (Job *j : jobs_) if (within(j->of, g) && open(*j)) { part = j; break; }
            if (part) { join(*part, hold); continue; }
            Graph *inner = nullptr;
            for (Graph *o : graphs_) if (o != &g && within(o, g) && !o->ready.empty()) { inner = o; break; }
            if (inner) take_step(*inner, hold); else wake_.wait(hold);
        }
        std::erase(graphs_, &g);
        done_.wait(hold, [&] { return g.joined == 0; });
    }

private:
    struct Graph {
        std::vector<Steps::Step> *all;
        std::vector<int> ready;  // the last is next
        int done, joined, most;
        Graph *of;  // whose step this is a part of
    };
    struct Job {
        const std::function<void(int)> *work;
        int count, most;
        Graph *of;  // whose step this is a part of
        int joined = 0;
        std::atomic<int> next{0};
    };
    static bool open(const Job &j) { return j.next < j.count && j.joined < j.most; }
    static bool within(const Graph *part, const Graph &g) { for (; part; part = part->of) if (part == &g) return true; return false; }
    // For those that don't wait for this graph itself.
    void take_step(Graph &g, std::unique_lock<std::mutex> &hold) {
        g.joined++;
        step(g, hold);
        if (--g.joined == 0) done_.notify_all();
    }
    void step(Graph &g, std::unique_lock<std::mutex> &hold) {
        auto &all = *g.all;
        const int i = g.ready.back();
        g.ready.pop_back();
        hold.unlock();
        {
            const bool was = std::exchange(inside, true);
            Graph *const before = std::exchange(splits, all[i].split ? &g : nullptr);
            all[i].work();
            inside = was, splits = before;
        }
        hold.lock();
        size_t more = 0;
        for (int n : all[i].next) if (--all[n].waits == 0) {
            g.ready.insert(std::upper_bound(g.ready.begin(), g.ready.end(), n, [&](int a, int b) { return all[a].rank < all[b].rank; }), n);
            more++;
        }
        if (++g.done == (int)all.size() || more > 1) wake_.notify_all();
        else if (more && g.ready.size() > 1) wake_.notify_all();
    }
    void join(Job &job, std::unique_lock<std::mutex> &hold) {
        job.joined++;
        hold.unlock();
        help(job);
        hold.lock();
        if (--job.joined == 0) done_.notify_all();
    }
    Pool() {
        const int most = std::clamp((int)std::thread::hardware_concurrency(), 1, 8);
        for (int i = 1; i < most; i++) {
            std::thread([this] {
                inside = true;
                std::unique_lock<std::mutex> hold(lock_);
                for (;;) {
                    Job *job = nullptr;
                    Graph *graph = nullptr;
                    wake_.wait(hold, [&] {
                        for (Job *j : jobs_) if (open(*j)) { job = j; return true; }
                        for (Graph *g : graphs_) if (!g->ready.empty() && g->joined < g->most) { graph = g; return true; }
                        return false;
                    });
                    if (job) { join(*job, hold); continue; }
                    take_step(*graph, hold);
                }
            }).detach();
            threads_++;
        }
    }
    static void help(Job &job) {
        const bool was = std::exchange(inside, true);
        Graph *const before = std::exchange(splits, nullptr);
        for (int i; (i = job.next.fetch_add(1)) < job.count;) (*job.work)(i);
        inside = was, splits = before;
    }
    static thread_local Graph *splits;  // set in a step that may share its work
    std::vector<Graph *> graphs_;
    std::mutex lock_;
    std::condition_variable wake_, done_;
    std::vector<Job *> jobs_;
    int threads_ = 0;
};
thread_local bool Pool::inside = false, Pool::yields = false;
thread_local Pool::Graph *Pool::splits = nullptr;

// What one thread does alone. The parts of a parallel job count as that job.
#define TRACE(name, ...) Trace name; if (Trace::limit() >= 0 && !Pool::inside) name.begin(__VA_ARGS__)

// A picture that Skia neither unpacks nor cuts to the clip while recording.
struct Whole final : SkDrawable {
    sk_sp<SkPicture> picture;
    const char *getTypeName() const override { return "SrWhole"; }
    SkRect onGetBounds() override { return picture->cullRect(); }
    void onDraw(SkCanvas *c) override { c->drawPicture(picture); }
    sk_sp<SkPicture> onMakePictureSnapshot() override { return picture; }
};
bool is_whole(SkDrawable *d) { return d->getTypeName() && !std::strcmp(d->getTypeName(), "SrWhole"); }
// Where a round clip, or one with edges between pixels, cuts off only the sides of what is drawn, the middle can go the fast ways, which
// need a rectangle. False if there is no such middle. `r` is in pixels.
template <class Draw> bool with_middle(SkCanvas *c, SkIRect r, const Draw &draw) {
    if (c->isClipRect() || !r.intersect(c->getDeviceClipBounds()) || r.width() < 64) return false;
    const SkM44 matrix = c->getLocalToDevice();
    auto part = [&](SkIRect p, bool middle) {
        SkAutoCanvasRestore back(c, true);
        c->resetMatrix();
        c->clipIRect(p);
        c->setMatrix(matrix);
        if (middle && !c->isClipRect()) return false;
        if (!c->isClipEmpty()) draw(middle);
        return true;
    };
    for (int side : {2, 24, 140}) {
        if (r.width() < side * 6) break;
        if (!part(r.makeInset(side, 0), true)) continue;
        part(SkIRect::MakeLTRB(r.left(), r.top(), r.left() + side, r.bottom()), false);
        part(SkIRect::MakeLTRB(r.right() - side, r.top(), r.right(), r.bottom()), false);
        return true;
    }
    return false;
}
// Something soft that is worked out already
struct Prepared final : SkDrawable {
    sk_sp<SkImageFilter> filter;
    SkIRect area;
    SkPaint paint;
    const char *getTypeName() const override { return "SrPrepared"; }
    SkRect onGetBounds() override { return SkRect::Make(area); }
    void onDraw(SkCanvas *c) override {
        if (c->isClipEmpty() || draw_prepared(c, filter.get(), area, paint)) return;
        const SkRect place = c->getTotalMatrix().mapRect(SkRect::Make(area));
        if (!with_middle(c, place.roundOut(), [&](bool) { if (!draw_prepared(c, filter.get(), area, paint)) slowly(c); })) slowly(c);
    }
    void slowly(SkCanvas *c) const {
        // The filter gives all that it has, whatever the rectangle.
        c->save();
        c->clipIRect(area);
        // Skia gives a rectangle's opacity to what the filter reads, and this filter doesn't read. A layer keeps it.
        if (const SkRect b = SkRect::Make(area); paint.getAlpha() != 255 || paint.getColorFilter()) c->saveLayer(&b, &paint), c->drawRect(b, SkPaint()), c->restore();  // recordings leave empty layers out
        else c->drawRect(b, paint);
        c->restore();
    }
};
// Such a result in parts, around a middle that is clear or that `solid` fills. `corner` is where `done` counts from, and `middle` counts from there too.
void draw_done(SkCanvas *c, const sk_sp<SkImageFilter> &done, SkIPoint corner, SkIRect middle, const SkImage *solid, const SkPaint &with) {
    SkPaint paint = with;
    paint.setImageFilter(done);
    c->translate((float)corner.x(), (float)corner.y());
    const SkIRect all = done->computeFastBounds({}).roundOut();
    auto part = [&](SkIRect r) {
        if (!r.intersect(all)) return;
        auto d = sk_make_sp<Prepared>();
        d->filter = done, d->area = r, d->paint = paint;
        c->drawDrawable(d.get());
    };
    if (!SkIRect::Intersects(middle, all)) { part(all); return; }
    part(SkIRect::MakeLTRB(all.left(), all.top(), all.right(), middle.top()));
    part(SkIRect::MakeLTRB(all.left(), middle.top(), middle.left(), middle.bottom()));
    part(SkIRect::MakeLTRB(middle.right(), middle.top(), all.right(), middle.bottom()));
    part(SkIRect::MakeLTRB(all.left(), middle.bottom(), all.right(), all.bottom()));
    paint.setImageFilter(nullptr);
    if (solid) c->drawImage(solid, (float)middle.left(), (float)middle.top(), SkSamplingOptions(), &paint);
}
SkIRect even_middle(const SkImage &image, bool *clear);
sk_sp<SkImage> solid_part(const sk_sp<SkImage> &image, const SkIRect &r);
// Something soft that is worked out only before the strips begin: all that a page has at once, each on a core of its own.
struct Soon final : SkDrawable {
    sk_sp<SkDrawable> content;
    SkPaint paint;                          // of the layer, with the filter
    SkMatrix matrix;
    SkIRect area, clip;                     // of the content, and what is looked at
    sk_sp<SkImageFilter> done;
    SkIRect middle = SkIRect::MakeEmpty();
    sk_sp<SkImage> solid;
    const char *getTypeName() const override { return "SrPrepared"; }
    SkRect onGetBounds() override {
        SkIRect r = soft_reach(paint.getImageFilter(), matrix, area);
        return r.intersect(clip) ? SkRect::Make(r) : SkRect::MakeEmpty();
    }
    void onDraw(SkCanvas *c) override { if (done) draw_done(c, done, {0, 0}, middle, solid.get(), paint); }
    void work(sk_sp<SkImage> image) {
        done = soft_prepared(paint.getImageFilter(), matrix, image, area.topLeft(), clip);
        content = nullptr;
        if (!done || !paint.isSrcOver()) return;
        bool clear = false;
        middle = even_middle(*image, &clear);
        if (middle.isEmpty()) {}
        else if (clear) middle = soft_beyond(paint.getImageFilter(), matrix, middle);
        else if (!casts_shadow(paint.getImageFilter()) || !(solid = solid_part(image, middle))) middle.setEmpty();
        if (!middle.isEmpty()) middle.offset(area.topLeft());
    }
};
bool is_recorded(SkDrawable *d) { return d->getTypeName() && !std::strcmp(d->getTypeName(), "SkRecordedDrawable"); }
bool is_tilted(SkDrawable *d) { return d->getTypeName() && !std::strcmp(d->getTypeName(), "SrTilted"); }
bool is_prepared(SkDrawable *d) { return (d->getTypeName() && !std::strcmp(d->getTypeName(), "SrPrepared")) || is_rows(d) || is_tilted(d); }

// The filter for shaders uses all cores itself, and works on the whole area at once.
bool has_shader(const SkImageFilter *f) {
    if (!f) return false;
    if (f->getTypeName() && !std::strcmp(f->getTypeName(), "SrShaderFilter")) return true;
    for (int i = 0; i < f->countInputs(); i++) if (has_shader(f->getInput(i))) return true;
    return false;
}
// A wide blur draws a lot around each strip, so it is better done once.
bool blurs(const SkCanvas::SaveLayerRec &rec) { return rec.fPaint && is_soft(rec.fPaint->getImageFilter()); }
bool needs_all(const SkCanvas::SaveLayerRec &rec) { return rec.fBackdrop || (rec.fPaint && (has_shader(rec.fPaint->getImageFilter()) || has_variable_blur(rec.fPaint->getImageFilter()))); }

bool is_whole_image(const SkImage *i, const SkRect &from, const SkSamplingOptions &s) { return s.filter == SkFilterMode::kLinear && !s.useCubic && !s.isAniso() && from == SkRect::Make(i->bounds()); }

// Finds out whether a recording holds something that can't be drawn in strips.
class Search final : public SkNWayCanvas {
public:
    Search() : SkNWayCanvas(1 << 20, 1 << 20) { this->translate(1 << 19, 1 << 19); }
    bool found = false, images = false;  // `images`: or large gradients, which may have a copy
    bool layers = false;
    bool reads = false;  // of what was found, something reads pixels, and is not only blurred
    static bool in(const SkPicture *p) { Search s; p->playback(&s); return s.found; }

private:
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        layers = true, found |= needs_all(rec) || blurs(rec), reads |= needs_all(rec) || (rec.fSaveLayerFlags & SkCanvas::kInitWithPrevious_SaveLayerFlag);
        return SkNWayCanvas::getSaveLayerStrategy(rec);
    }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (is_whole(d)) { Search s; ((Whole *)d)->picture->playback(&s); found |= s.found, reads |= s.reads; }
        else if (!is_prepared(d)) found = reads = true;
    }
    void onDrawPicture(const SkPicture *p, const SkMatrix *, const SkPaint *) override { p->playback(this); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &, const SkSamplingOptions &s, const SkPaint *, SrcRectConstraint c) override { images |= is_whole_image(i, from, s) || c == kFast_SrcRectConstraint; }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { images |= (is_large_gradient(p, SkRect::MakeWH(1e4f, 1e4f)) || is_row_gradient(p)) && !r.isEmpty(); }
};

// Records a layer's contents again. A material that comes first in it has nothing behind it, so it is only a color.
class WithPlain final : public SkPaintFilterCanvas {
public:
    explicit WithPlain(SkCanvas *to) : SkPaintFilterCanvas(to) {}

private:
    mutable bool drawn_ = false;
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        // A copy of nothing
        if (!drawn_ && (rec.fSaveLayerFlags & SkCanvas::kInitWithPrevious_SaveLayerFlag)) return SkPaintFilterCanvas::getSaveLayerStrategy(SaveLayerRec(rec.fBounds, rec.fPaint, rec.fBackdrop, rec.fSaveLayerFlags & ~SkCanvas::kInitWithPrevious_SaveLayerFlag));
        return SkPaintFilterCanvas::getSaveLayerStrategy(rec);
    }
    bool onFilter(SkPaint &) const override { drawn_ = true; return true; }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (is_recorded(d)) { d->draw(this, m); return; }
        if (!drawn_ && d->getTypeName() && !std::strcmp(d->getTypeName(), "SrLive")) if (const auto &plain = ((LiveDrawable *)d)->plain) {
            SkPaint paint;
            paint.setColor4f(plain->color);
            this->save();
            if (m) this->concat(*m);
            this->drawRect(plain->area, paint);
            this->restore();
            return;
        }
        drawn_ = true;
        SkNWayCanvas::onDrawDrawable(d, m);
    }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
};

// The transform of the first thing that is drawn
class FirstMatrix final : public SkPaintFilterCanvas {
public:
    explicit FirstMatrix(SkCanvas *none) : SkPaintFilterCanvas(none) {}
    std::optional<SkMatrix> first;

private:
    void look() { if (!first) first = this->getTotalMatrix(); }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override { look(); return SkPaintFilterCanvas::getSaveLayerStrategy(rec); }
    bool onFilter(SkPaint &) const override { const_cast<FirstMatrix *>(this)->look(); return false; }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (!first && is_recorded(d)) d->draw(this, m); else look();
    }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { if (!first) SkCanvas::onDrawPicture(p, m, paint); }
};

bool kept_gradient(SkCanvas *c, const SkRect &r, const SkPaint &p, const SkIRect &screen) {
    if (in_draw_image || !p.getShader()) return false;
    in_draw_image = true;
    const bool done = draw_gradient_rows(c, r, p, screen) || draw_kept_gradient(c, r, p, screen);
    in_draw_image = false;
    return done;
}

// Records a picture again in the pixels of the screen, with the copies of its images and gradients.
class WithCopies final : public SkNWayCanvas {
public:
    static sk_sp<SkPicture> of(const SkPicture *p, const SkMatrix &matrix, const SkIRect &screen) {
        SkPictureRecorder recorder;
        WithCopies c(screen);
        c.addCanvas(recorder.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f)));
        c.setMatrix(matrix);
        p->playback(&c);
        c.removeAll();
        return recorder.finishRecordingAsPicture();
    }

private:
    explicit WithCopies(const SkIRect &screen) : SkNWayCanvas(1, 1), screen_(screen) { this->resetCanvas(SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000)); }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
        if (!in_draw_image && is_whole_image(i, from, s)) draw_image(this, i, r, s, p ? *p : SkPaint(), true, &screen_);
        else if (!in_draw_image && c == kFast_SrcRectConstraint) draw_image_part(this, i, from, r, s, p ? *p : SkPaint(), true, &screen_);
        else SkNWayCanvas::onDrawImageRect2(i, from, r, s, p, c);
    }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { if (!kept_gradient(this, r, p, screen_)) SkNWayCanvas::onDrawRect(r, p); }
    SkIRect screen_;
};

// Records what the pictures in it hold, so that its bounds are those of what is drawn, not of a picture's paper.
class Unpacked final : public SkNWayCanvas {
public:
    explicit Unpacked(SkCanvas *to) : SkNWayCanvas(1, 1) { this->resetCanvas(SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000)), this->addCanvas(to); }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (is_recorded(d)) d->draw(this, m);
        else SkNWayCanvas::onDrawDrawable(d, m);
    }
};
// Plays what was recorded in a turned layer as if the layer stood upright: `turn` comes before each matrix. What comes out upright
// but for rounding becomes exactly so, as the fast ways look for that.
class Straight final : public SkNWayCanvas {
public:
    Straight(SkCanvas *to, const SkMatrix &turn) : SkNWayCanvas(1, 1), to_(to), turn_(turn) {
        this->resetCanvas(SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000)), this->addCanvas(to), change();
    }
    void didSetM44(const SkM44 &) override { change(); }
    void didConcat44(const SkM44 &) override { change(); }
    void didTranslate(SkScalar, SkScalar) override { change(); }
    void didScale(SkScalar, SkScalar) override { change(); }

private:
    void change() {
        SkMatrix m = SkMatrix::Concat(turn_, this->getTotalMatrix());
        if (const float slip = 1e-5f * (std::fabs(m.getScaleX()) + std::fabs(m.getScaleY())); std::fabs(m.getSkewX()) < slip && std::fabs(m.getSkewY()) < slip) m.setSkewX(0), m.setSkewY(0);
        to_->setMatrix(SkM44(m));
    }
    SkCanvas *to_;
    SkMatrix turn_;
};
}  // namespace

void in_parallel(int count, const std::function<void(int)> &work) { Pool::shared().run(count, work); }
void sr_thread_yields(bool yields) { Pool::yields = yields; }
void draw_reading(SkCanvas *canvas, const SkRect &area, std::function<void(SkCanvas *)> draw, uint64_t key, const void *cache, const SkRect &tight, std::optional<Plain> plain) {
    auto d = sk_make_sp<LiveDrawable>();
    d->draw = std::move(draw);
    d->area = d->whole = area;
    d->key = key;
    d->cache = cache;
    d->tight = tight;
    d->plain = plain;
    canvas->drawDrawable(d.get());
}
void draw_whole(SkCanvas *canvas, sk_sp<SkPicture> p) {
    auto d = sk_make_sp<Whole>();
    d->picture = std::move(p);
    canvas->drawDrawable(d.get());
}

namespace {
// A large part around the middle of the picture where all pixels are solid, or else where all are clear. Empty if there is none.
SkIRect even_middle(const SkImage &image, bool *clear) {
    SkPixmap all;
    if (!image.peekPixels(&all) || all.info().bytesPerPixel() != 4 || (int64_t)all.width() * all.height() < 200000) return SkIRect::MakeEmpty();
    const int w = all.width(), h = all.height(), kRows = 32, bands = (h + kRows - 1) / kRows;
    const uint32_t want = *all.addr32(w / 2, h / 2) >> 24;
    if (want != 0 && want != 255) return SkIRect::MakeEmpty();
    *clear = want == 0;
    const uint32_t flip = want ? ~0u : 0;
    // Of the rows in each band: where they are all as wanted, going out from the middle column
    std::vector<std::pair<int, int>> span(bands);
    in_parallel(bands, [&](int i) {
        int left = 0, right = w;
        for (int y = i * kRows; y < std::min(h, (i + 1) * kRows) && left < right; y++) {
            const uint32_t *p = all.addr32(0, y);
            uint32_t any = 0;
            for (int x = left; x < right; x++) any |= p[x] ^ flip;
            if (any >> 24 == 0) continue;
            int a = w / 2, b = w / 2;
            while (a > left && p[a - 1] >> 24 == want) a--;
            while (b < right && p[b] >> 24 == want) b++;
            left = std::max(left, a), right = std::min(right, b);
        }
        span[i] = {left, right};
    });
    const auto [left, right] = span[bands / 2];
    auto fits = [&, l = left, r = right](int i) { return span[i].first <= l && span[i].second >= r; };
    int first = bands / 2, last = first + 1;
    while (first > 0 && fits(first - 1)) first--;
    while (last < bands && fits(last)) last++;
    const SkIRect r = SkIRect::MakeLTRB(left, first * kRows, right, std::min(h, last * kRows));
    return left < right && (int64_t)r.width() * r.height() > 100000 ? r : SkIRect::MakeEmpty();
}
sk_sp<SkImage> solid_part(const sk_sp<SkImage> &image, const SkIRect &r) {
    SkPixmap all, part;
    if (!image->peekPixels(&all) || !all.extractSubset(&part, r)) return nullptr;
    part.reset(part.info().makeAlphaType(kOpaque_SkAlphaType), part.addr(), part.rowBytes());
    return SkImages::RasterFromPixmap(part, [](const void *, void *image) { ((SkImage *)image)->unref(); }, SkRef(image.get()));
}
}  // namespace

// ----------------------------------------------------------------- canvas
namespace {
// erase: clears what this one leaves out, if there is a way. leaves: whether all of a rectangle in its coordinates stays, if that is known.
struct Clip { SkM44 matrix; std::function<void(SkCanvas *)> apply, erase; std::function<bool(const SkRect &)> leaves; };
// What a LiveDrawable draws on right now, as long as nothing has been saved or clipped since.
struct Reading { const SkCanvas *canvas = nullptr; int saves = 0; const std::vector<Clip> *clips = nullptr; SkBitmap pixels; };
thread_local const Reading *g_reading = nullptr;
// Where the screen lies on the canvas that pixels are being read from. The picture of a layer may end before that.
struct Screen { const SkCanvas *canvas = nullptr; SkIRect area; };
thread_local Screen g_screen;
constexpr SkIRect kNoScreen = {-(1 << 28), -(1 << 28), 1 << 28, 1 << 28};  // its edges are nowhere near
const Reading *reading(const SkCanvas *c) { return g_reading && g_reading->canvas == c && g_reading->saves == c->getSaveCount() ? g_reading : nullptr; }
}  // namespace
SkIRect screen_on(const SkCanvas *c) { return g_screen.canvas == c ? g_screen.area : SkIRect::MakeSize(c->getBaseLayerSize()); }
SkRect part_on_screen(const SkCanvas *c, const SkRect &area) {
    const SkMatrix m = c->getTotalMatrix();
    SkMatrix back;
    SkRect exact = m.mapRect(area);
    if (!m.isScaleTranslate() || (exact.width() < 8192 && exact.height() < 8192) || !m.invert(&back)) return area;
    // Edges that lie within the room stay where they are. The others are too far away to be seen in any blur.
    SkRect part = back.mapRect(SkRect::Make(screen_on(c)).makeOutset(1000, 1000));
    return part.intersect(area) ? part : area;
}
bool clip_leaves(SkCanvas *canvas, const SkIRect &r) {
    const Reading *now = reading(canvas);
    if (!now || !canvas->getDeviceClipBounds().contains(r)) return false;
    for (const Clip &c : *now->clips) {
        const SkMatrix m = c.matrix.asM33();
        const auto back = m.invert();
        if (!c.leaves || !m.isScaleTranslate() || !back || !c.leaves(back->mapRect(SkRect::Make(r.makeOutset(1, 1))))) return false;
    }
    return true;
}
void draw_clipped(SkCanvas *canvas, const SkImage *image, SkIPoint at, const SkPaint *paint) {
    const auto draw = [&](SkCanvas *c) {
        c->resetMatrix();
        c->drawImage(image, (float)at.x(), (float)at.y(), SkSamplingOptions(), paint);
    };
    const Reading *now = reading(canvas);
    SkIRect r = SkIRect::MakePtSize(at, image->dimensions());
    if (!r.intersect(canvas->getDeviceClipBounds())) return;
    constexpr int kRows = 64;
    const int first = r.top() / kRows, count = (r.bottom() + kRows - 1) / kRows - first;
    if (!now || count < 2 || (int64_t)r.width() * r.height() < 20000) {
        SkAutoCanvasRestore back(canvas, true);
        draw(canvas);
        return;
    }
    in_parallel(count, [&](int i) {
        SkCanvas c(now->pixels, canvas->getBaseProps());
        // First, so that shapes are only worked out here, and in a way that lasts when one of the clips resets the others.
        c.androidFramework_setDeviceClipRestriction(SkIRect::MakeLTRB(r.left(), (first + i) * kRows, r.right(), (first + i + 1) * kRows));
        for (const Clip &clip : *now->clips) c.setMatrix(clip.matrix), clip.apply(&c);
        draw(&c);
    });
}

// The finished pixels of things that read what is behind them, such as the blurred column beside a list. While nothing changes there,
// they needn't be worked out again, nor what they cover.
class ReadPixels {
public:
    struct Entry { uint64_t what; SkIRect area; SkColorType type; uint64_t frame = 0, saved = 0; sk_sp<SkImage> image = nullptr; };
    void begin() { now_++; }
    // The pixels, or where to put them if the last frames had the same there, or neither.
    std::shared_ptr<Entry> find(uint64_t what, const SkIRect &area, SkColorType type) {
        if ((int64_t)area.width() * area.height() < 20000) return nullptr;
        for (auto &e : all_) if (e->what == what && e->area == area && e->type == type) { e->frame = now_; return e; }
        all_.push_back(std::make_shared<Entry>(Entry{what, area, type, now_}));
        return nullptr;
    }
    void save(Entry &e, const SkBitmap &pixels) {
        SkBitmap copy;
        if (!copy.tryAllocPixels(pixels.info().makeDimensions(e.area.size()))) return;
        const int rows = e.area.height(), each = 64;
        in_parallel((rows + each - 1) / each, [&](int i) {
            for (int y = i * each; y < std::min(rows, (i + 1) * each); y++) std::memcpy(copy.getAddr32(0, y), pixels.getAddr32(e.area.left(), e.area.top() + y), (size_t)e.area.width() * 4);
        });
        copy.setImmutable();
        e.image = copy.asImage(), e.saved = now_;
    }
    // `exact`: whether all was drawn in its exact place.
    void end(bool exact) {
        int64_t bytes = 0;
        std::stable_sort(all_.begin(), all_.end(), [](auto &a, auto &b) { return a->frame > b->frame; });
        std::erase_if(all_, [&](auto &e) {
            if (!exact && e->saved == now_) e->image = nullptr;
            if (e->image) bytes += (int64_t)e->area.width() * e->area.height() * 4;
            return e->frame + 4 < now_ || bytes > (64 << 20);
        });
    }

private:
    std::vector<std::shared_ptr<Entry>> all_;
    uint64_t now_ = 1;
};

class FrameCanvas final : public SkNWayCanvas {
public:
    // `fresh`: the pixels from before don't count.
    // `own`: the surface is new, and nobody else has it.
    // `old`: with old contents, though it should be clear. Each strip clears its rows before it draws there for the first time.
    explicit FrameCanvas(sk_sp<SkSurface> s, bool fresh = false, bool own = false, bool old = false) : SkNWayCanvas(s->width(), s->height()), surface_(std::move(s)), fresh_(fresh), untouched_(own), own_(own), old_(old ? (size_t)(surface_->height() + kStrip - 1) / kStrip : 0, true) { drawn_.list = true; start(); }
    // `whole`: not only what used() says is needed, if that is a small part.
    void flush(bool whole = true) {
        if (layers_) return;  // comes when the layer is complete
        finish();
        whole_ = true;
        play(0, surface_->height(), whole || !is_small(filled()));
        whole_ = false;
        waiting_.clear();
        covers_.clear();
        std::fill(played_.begin(), played_.end(), 0);
        start();
    }
    bool in_layer() const { return layers_ > 0; }
    // For the picture of a layer: its corner on `outer`, so that what reaches out of the screen is known here too.
    void lies_on(const FrameCanvas &outer, SkIPoint corner) { screen_ = outer.screen_.makeOffset(-corner); }
    void lies_nowhere() { screen_ = kNoScreen; }
    static constexpr int kStrip = 96;
    // For the next flush: which strips have their final pixels already. They aren't drawn, unless something needs them: then they
    // are no longer in kept(), and hold what has been drawn there.
    void keep(std::vector<char> strips) { kept_ = std::move(strips); }
    const std::vector<char> &kept() const { return kept_; }
    void know(std::vector<ReaderSum> sums, ReadPixels *pixels) { sums_ = std::move(sums), read_ = pixels; }
    sk_sp<SkSurface> surface() const { return surface_; }
    SkIRect used() const { return used_; }  // outside, nothing was drawn
    bool is_small(const SkIRect &r) const { return (int64_t)r.width() * r.height() * 4 < (int64_t)surface_->width() * surface_->height() * 3; }

private:
    using Base = SkNWayCanvas;
    struct Level { SkM44 matrix; size_t clips; bool layer, fades = false; };

    // ---- the state, to go on with it on another canvas
    void replay(SkCanvas *to, bool levels) const {
        size_t at = 0;
        auto clips = [&](size_t end) { for (; at < end; at++) { to->setMatrix(clips_[at].matrix); clips_[at].apply(to); } };
        if (levels) for (auto &l : levels_) { clips(l.clips); to->setMatrix(l.matrix); to->save(); }
        clips(clips_.size());
        to->setMatrix(matrix_here());
    }
    SkM44 matrix_here() const { return closing_ ? closing_->matrix : this->getLocalToDevice(); }
    void start() {
        SkCanvas *c = recorder_.beginRecording(SkRect::MakeIWH(surface_->width(), surface_->height()), &drawn_);
        replay(c, true);
        addCanvas(c);
    }
    void push(bool layer) { levels_.push_back({this->getLocalToDevice(), clips_.size(), layer}); }

    // Everything drawn so far is in here, if the pixels were clear at first.
    SkIRect filled() const {
        SkIRect r = used_;
        for (const Part &p : waiting_) r.join(p.area);
        return r;
    }

    // ---- playing
    class Strip final : public SkCanvas {
    public:
        Strip(const SkBitmap &pixels, const SkSurfaceProps &props) : SkCanvas(pixels, props) {}
        void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
            const auto draw = [&](bool) {
                if ((c == kStrict_SrcRectConstraint || from.contains(SkRect::Make(i->bounds()))) && !this->quickReject(r) && draw_rows(this, i, from, r, s, p ? *p : SkPaint())) return;
                SkCanvas::onDrawImageRect2(i, from, r, s, p, c);
            };
            // draw_rows() ends in a drawing without a scale, which comes back here
            if (this->isClipRect() || this->quickReject(r) || !this->getTotalMatrix().isScaleTranslate() || !with_middle(this, this->getTotalMatrix().mapRect(r).roundOut(), draw)) draw(false);
        }
        // Between its round corners, a clip is only a rectangle. Skia would fill the shape into a mask of the whole strip.
        void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override {
            const auto sides = op == SkClipOp::kIntersect && !r.isRect() ? sides_here(SkPath::RRect(r)) : std::nullopt;
            if (sides) SkCanvas::onClipRect(*sides, op, e); else SkCanvas::onClipRRect(r, op, e);
        }
        void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override {
            const auto sides = op == SkClipOp::kIntersect ? sides_here(p) : std::nullopt;
            if (sides) SkCanvas::onClipRect(*sides, op, e); else SkCanvas::onClipPath(p, op, e);
        }

    private:
        // If all that can be seen of a shape here are two upright sides: a rectangle with them.
        std::optional<SkRect> sides_here(const SkPath &p) const {
            const SkMatrix m = this->getTotalMatrix();
            SkMatrix back;
            if (p.isInverseFillType() || p.countVerbs() > 40 || !m.isScaleTranslate() || !m.invert(&back)) return {};
            const SkRect seen = back.mapRect(SkRect::Make(this->getDeviceClipBounds()).makeOutset(2, 2));
            if (seen.isEmpty()) return {};
            float sides[2];
            int found = 0;
            bool upright = true;
            SkPoint first = {0, 0};
            const auto line = [&](SkPoint a, SkPoint b) {
                if (std::max(a.y(), b.y()) <= seen.top() || std::min(a.y(), b.y()) >= seen.bottom()) return;
                if (a.x() != b.x() || std::min(a.y(), b.y()) > seen.top() || std::max(a.y(), b.y()) < seen.bottom() || found == 2) upright = false;
                else sides[found++] = a.x();
            };
            SkPoint last = {0, 0};
            const auto points = p.points();
            size_t at = 0;
            for (const SkPathVerb v : p.verbs()) {
                size_t n = 0;
                switch (v) {
                case SkPathVerb::kMove: line(last, first); first = last = points[at++]; continue;
                case SkPathVerb::kLine: line(last, points[at]); last = points[at++]; continue;
                case SkPathVerb::kClose: line(last, first); last = first; continue;
                case SkPathVerb::kQuad: case SkPathVerb::kConic: n = 2; break;
                case SkPathVerb::kCubic: n = 3; break;
                }
                float top = last.y(), bottom = top;
                for (size_t i = 0; i < n; i++) top = std::min(top, points[at + i].y()), bottom = std::max(bottom, points[at + i].y());
                if (bottom > seen.top() && top < seen.bottom()) return {};
                at += n, last = points[at - 1];
            }
            line(last, first);
            if (!upright || found != 2) return {};
            // Skia moves a rectangle's edge to a pixel less than an eighth away. Next to the corners it would jump.
            for (float x : sides) if (const float on = m.getScaleX() * x + m.getTranslateX(), off = std::fabs(on - std::round(on)); off > 0.001f && off < 0.13f) return {};
            return SkRect::MakeLTRB(std::min(sides[0], sides[1]), seen.top(), std::max(sides[0], sides[1]), seen.bottom());
        }
    };
    // Strips have fixed places, so that the number of cores can't change a pixel.
    // They are low, so that layers in them stay in a core's own memory. Without layers, two are drawn at once.
    struct Part {
        sk_sp<SkDrawable> calls;
        SkIRect area;
        bool layers;
        std::shared_ptr<std::vector<SkRect>> each = nullptr;  // where each thing in it is drawn
        bool touches(const SkIRect &r) const {
            if (!SkIRect::Intersects(area, r)) return false;
            if (!each) return true;
            const SkRect in = SkRect::Make(r).makeOutset(1, 1);
            return std::any_of(each->begin(), each->end(), [&](const SkRect &e) { return e.intersects(in); });
        }
    };
    void finish() {
        removeAll();
        TRACE(trace, "finish the recording");
        // As a drawable, because a picture would hold only the calls that a Prepared makes, not itself.
        sk_sp<SkDrawable> p = recorder_.finishRecordingAsDrawable();
        SkIRect area = drawn_.all->roundOut();
        if (p && area.intersect(SkIRect::MakeWH(surface_->width(), surface_->height()))) waiting_.push_back({std::move(p), area, in_layers_, drawn_.each}), touched(area);
        in_layers_ = false;
    }
    // What comes next hides all pixels here, so what waits needn't be drawn there.
    // `clip`: what is drawn through, a rectangle.
    void cover(SkIRect r, SkIRect clip) {
        const SkIRect all = SkIRect::MakeWH(surface_->width(), surface_->height());
        // An edge of the clip can go through a pixel.
        if (clip.left() > 0) clip.fLeft++;
        if (clip.top() > 0) clip.fTop++;
        if (clip.right() < all.right()) clip.fRight--;
        if (clip.bottom() < all.bottom()) clip.fBottom--;
        if (!r.intersect(clip) || !r.intersect(all) || (int64_t)r.width() * r.height() * 6 < (int64_t)all.width() * all.height()) return;
        finish();
        if (!waiting_.empty() || !old_.empty()) covers_.push_back({r, waiting_.size()});
        start();
    }
    void cover(const SkRect &r, const SkPaint &p) {
        if (layers_ || !this->isClipRect() || p.getAlpha() != 255 || p.getStyle() != SkPaint::kFill_Style || (p.getShader() && !p.getShader()->isOpaque())) return;
        if (p.getColorFilter() || p.getMaskFilter() || p.getImageFilter() || p.getPathEffect() || p.getColor4f().fA != 1) return;
        if (const auto mode = p.asBlendMode(); mode != SkBlendMode::kSrcOver && mode != SkBlendMode::kSrc) return;
        const SkMatrix m = this->getLocalToDeviceAs3x3();
        if (!m.isScaleTranslate()) return;
        SkIRect whole;
        m.mapRect(r).roundIn(&whole);
        cover(whole, this->getDeviceClipBounds());
    }
    SkRect inset_pixels(const SkRect &r) const {  // by one
        const SkMatrix m = this->getLocalToDeviceAs3x3();
        return r.makeInset(1 / std::max(1e-6f, std::fabs(m.getScaleX())), 1 / std::max(1e-6f, std::fabs(m.getScaleY())));
    }
    // What is left of an area for one of the recordings that wait.
    SkIRect uncovered(SkIRect r, size_t part, size_t covers) const {
        for (size_t i = 0; i < covers; i++) {
            const Cover &c = covers_[i];
            if (part >= c.before || !SkIRect::Intersects(c.area, r)) continue;
            const bool rows = c.area.top() <= r.top() && c.area.bottom() >= r.bottom(), columns = c.area.left() <= r.left() && c.area.right() >= r.right();
            if (rows && columns) return SkIRect::MakeEmpty();
            if (rows && c.area.right() >= r.right()) r.fRight = c.area.left();
            else if (rows && c.area.left() <= r.left()) r.fLeft = c.area.right();
            else if (columns && c.area.bottom() >= r.bottom()) r.fBottom = c.area.top();
            else if (columns && c.area.top() <= r.top()) r.fTop = c.area.bottom();
        }
        return r;
    }
    bool is_old(int strip) const { return !old_.empty() && old_[strip]; }
    void clear_strip(const SkPixmap &all, int strip, size_t covers) {
        const int top = strip * kStrip, bottom = std::min(all.height(), top + kStrip);
        // Not what something solid fills next.
        SkIRect solid = SkIRect::MakeEmpty();
        for (size_t i = 0; i < covers; i++) if (const SkIRect &a = covers_[i].area; a.top() <= top && a.bottom() >= bottom && a.width() > solid.width()) solid = a;
        for (int y = top; y < bottom; y++) {
            if (solid.left() > 0 || solid.isEmpty()) std::memset(all.writable_addr32(0, y), 0, (size_t)(solid.isEmpty() ? all.width() : solid.left()) * 4);
            if (!solid.isEmpty() && solid.right() < all.width()) std::memset(all.writable_addr32(solid.right(), y), 0, (size_t)(all.width() - solid.right()) * 4);
        }
        old_[strip] = false;
    }
    // Works out what is soft and small. With only a few, the cores share each instead.
    void prepare() {
        if (soon_.empty()) return;
        TRACE(trace, "%d shadows or blurs", (int)soon_.size());
        const std::vector<sk_sp<Soon>> all = std::move(soon_);
        soon_.clear();
        auto draw = [&](Soon &s, bool strips) {
            auto own = SkSurfaces::Raster(surface_->imageInfo().makeDimensions(s.area.size()), &surface_->props());
            SkPixmap to;
            if (!own || !own->peekPixels(&to)) return;
            if (strips) {
                FrameCanvas inside(own, false, true);
                inside.lies_on(*this, s.area.topLeft());
                inside.translate(-(float)s.area.left(), -(float)s.area.top());
                s.content->draw(&inside);
                inside.flush();
            } else {
                SkBitmap pixels;
                pixels.installPixels(to);
                Strip c(pixels, surface_->props());
                c.translate(-(float)s.area.left(), -(float)s.area.top());
                s.content->draw(&c);
            }
            s.work(own->makeImageSnapshot());
        };
        if (all.size() < 3) for (auto &s : all) draw(*s, true);
        else in_parallel((int)all.size(), [&](int i) { draw(*all[i], false); });
    }
    // Draws all that waits in the strips with some of these rows, and all that reads pixels. Each strip knows how far it is.
    // A strip is drawn up to the next one that reads its pixels, waits for that, and goes on. Strips far from it needn't wait.
    // `clear`: also strips where nothing is drawn, if they hold old contents.
    void play(int top, int bottom, bool clear = true) {
        const int count = (surface_->height() + kStrip - 1) / kStrip, first = std::max(0, top) / kStrip, last = (std::min(bottom, surface_->height()) + kStrip - 1) / kStrip;
        played_.resize(count);
        std::vector<Reader> readers = std::move(readers_);
        readers_.clear();
        if (!whole_) kept_.clear();
        if (!kept_.empty()) {
            // Where something reads, all it reads has to be drawn if a part of it is.
            const auto drawn = [&](const Reader &r) {  // how many of its strips, and of how many
                const auto from = kept_.begin() + r.area.top() / kStrip, to = kept_.begin() + (r.area.bottom() - 1) / kStrip + 1;
                return std::pair(std::count(from, to, 0), to - from);
            };
            for (bool more = true; more;) {
                more = false;
                for (const Reader &r : readers) if (const auto [n, all] = drawn(r); n && n < all) std::fill_n(kept_.begin() + r.area.top() / kStrip, all, 0), more = true;
            }
            std::erase_if(readers, [&](const Reader &r) { return drawn(r).first == 0; });
        }
        // What a strip draws in one step. `covers`: how many of them count. Those that come after something that reads must not hide what it sees.
        struct Rows { int first, count; size_t from, to, covers; };
        std::vector<Rows> rows;
        std::vector<std::pair<bool, int>> order;  // steps: whether it reads, and which one it is
        std::vector<std::vector<int>> after;
        auto within = [](int strip, int count = 1) { return SkIRect::MakeLTRB(INT_MIN / 2, strip * kStrip, INT_MAX / 2, (strip + count) * kStrip); };
        struct State { size_t to; std::vector<int> before, readers; bool cleared = false; };  // the steps that drew up to `to`, and what has read there since
        std::vector<State> state(count);
        for (int i = 0; i < count; i++) state[i].to = played_[i];
        SkIRect all_drawn = SkIRect::MakeEmpty();
        bool pair = false;  // whether the last step can take one more strip
        auto go_on = [&](int i, size_t to, size_t covers, bool clear, bool alone) {
            State &s = state[i];
            if (to <= s.to && !(clear && is_old(i) && !s.cleared)) return;
            bool any = clear && is_old(i) && !s.cleared, layers = false;
            for (size_t k = s.to; k < to; k++) if (SkIRect::Intersects(waiting_[k].area, within(i))) any = true, layers |= waiting_[k].layers, all_drawn.join(waiting_[k].area);
            s.before.insert(s.before.end(), s.readers.begin(), s.readers.end());
            s.readers.clear();
            if (any) {
                s.cleared = true;
                const bool plain = alone && !layers && s.before.empty();
                if (plain && pair && i % 2 && rows.back().first == i - 1 && rows.back().count == 1 && rows.back().from == s.to) rows.back().count = 2;
                else {
                    order.push_back({false, (int)rows.size()});
                    rows.push_back({i, 1, s.to, std::max(s.to, to), covers});
                    after.push_back(std::move(s.before));
                }
                s.before = {(int)order.size() - 1};
                pair = plain;
            }
            s.to = std::max(s.to, to);
        };
        std::stable_sort(readers.begin(), readers.end(), [](const Reader &a, const Reader &b) { return a.at < b.at; });
        std::vector<int> step_of(readers.size());
        for (size_t r = 0; r < readers.size(); r++) {
            const Reader &reader = readers[r];
            const size_t covers = (size_t)(std::find_if(covers_.begin(), covers_.end(), [&](const Cover &c) { return c.before >= reader.at; }) - covers_.begin());
            std::vector<int> waits;
            const int from = reader.area.top() / kStrip, to = (reader.area.bottom() - 1) / kStrip;
            for (int i = from; i <= to; i++) {
                go_on(i, reader.at, covers, true, false);
                waits.insert(waits.end(), state[i].before.begin(), state[i].before.end());
            }
            for (size_t q = 0; q < r; q++) if (reader.meets(readers[q])) waits.push_back(step_of[q]);
            step_of[r] = (int)order.size();
            for (int i = from; i <= to; i++) state[i].readers.push_back(step_of[r]);
            order.push_back({true, (int)r});
            after.push_back(std::move(waits));
        }
        pair = false;
        for (int i = first; i < last; i++) if (kept_.empty() || !kept_[i]) go_on(i, waiting_.size(), covers_.size(), clear, true);
        for (int i = 0; i < count; i++) played_[i] = state[i].to;
        if (order.empty()) return;
        prepare();
        untouched_ = false;
        used_.join(all_drawn);
        {
            TRACE(pixels, "new pixels");
            // Images taken before keep their pixels, and the surface gets others.
            surface_->notifyContentWillChange(fresh_ ? SkSurface::kDiscard_ContentChangeMode : SkSurface::kRetain_ContentChangeMode);
            fresh_ = false;
        }
        SkPixmap all;
        const bool in_strips = surface_->peekPixels(&all);
        const SkSurfaceProps props = surface_->props();
        SkBitmap pixels;
        if (in_strips) pixels.installPixels(all);
        TRACE(trace, "%d strips and %d that read, %d x %d", (int)rows.size(), (int)readers.size(), all_drawn.width(), all_drawn.height());
        auto draw = [&](const Rows &strip, SkCanvas *c) {
            const auto began = trace.on() ? Trace::Clock::now() : Trace::Clock::time_point();
            for (int i = 0; i < strip.count; i++) if (is_old(strip.first + i)) clear_strip(all, strip.first + i, strip.covers);
            if (trace.on()) trace.clearing += (Trace::Clock::now() - began).count();
            for (size_t k = strip.from; k < strip.to; k++) {
                SkIRect area = waiting_[k].area;
                if (!area.intersect(within(strip.first, strip.count)) || (area = uncovered(area, k, strip.covers)).isEmpty()) continue;
                SkAutoCanvasRestore back(c, true);
                c->clipIRect(area);
                waiting_[k].calls->draw(c);
            }
            if (trace.on()) trace.work += (Trace::Clock::now() - began).count();
        };
        const bool exact = g_exact_pictures;
        auto look = [&](const Reader &r) {
            const auto began = trace.on() ? Trace::Clock::now() : Trace::Clock::time_point();
            const bool was = std::exchange(g_exact_pictures, exact);
            SkCanvas c(pixels, props);
            for (const Clip &clip : r.clips) c.setMatrix(clip.matrix), clip.apply(&c);
            c.setMatrix(r.matrix);
            const Reading here{&c, c.getSaveCount(), &r.clips, pixels}, *before = std::exchange(g_reading, &here);
            const Screen last = std::exchange(g_screen, {&c, screen_});
            r.what->draw(&c);
            g_reading = before, g_screen = last;
            g_exact_pictures = was;
            if (r.save) read_->save(*r.save, pixels);
            if (trace.on()) trace.reading += (Trace::Clock::now() - began).count();
        };
        if (!in_strips) for (const Rows &strip : rows) draw(strip, surface_->getCanvas());  // then nothing waits that reads
        else {
            Pool::Steps steps;
            for (size_t i = 0; i < order.size(); i++) {
                const auto [reads, which] = order[i];
                if (reads) steps.add([&look, &r = readers[which]] { look(r); }, std::move(after[i]), true);
                else steps.add([&draw, &pixels, &props, &strip = rows[which]] { Strip c(pixels, props); draw(strip, &c); }, std::move(after[i]));
            }
            Pool::shared().run(steps);
        }
        if (trace.on()) {
            char s[120];
            std::snprintf(s, sizeof s, ", %.2f ms of work, %.2f to clear, %.2f to read", trace.work / 1e6, trace.clearing / 1e6, trace.reading / 1e6);
            trace.note(s);
        }
        if (Trace::with_calls() && trace.so_far() * 4 > Trace::limit()) for (auto &p : waiting_) trace.list_calls(p.calls.get(), surface_->width(), surface_->height());
    }
    // With the pixels in reach, and everything before it drawn. `area`: where it reads and draws, in pixels. Strips without a part of
    // it wait, so that they can draw more at once: going through all of the memory again and again takes most of the time.
    void read(const std::function<void(SkCanvas *)> &draw, const SkRect &area = kAnywhere) {
        if (records_) { failed_ = true; return; }
        TRACE(trace, "alone");
        finish();
        const SkRect rows = area.makeOutset(2, 2);
        play((int)std::floor(std::max(rows.fTop, -10.f)), (int)std::ceil(std::min(rows.fBottom, (float)surface_->height())));
        start();
        TRACE(own, "only that");
        untouched_ = false;
        if (SkRect all = SkRect::MakeWH(surface_->width(), surface_->height()); all.intersect(rows)) used_.join(all.roundOut()), touched(all.roundOut());
        SkCanvas *c = surface_->getCanvas();
        c->save();
        const int count = c->getSaveCount();
        replay(c, false);
        const Screen last = std::exchange(g_screen, {c, screen_});
        draw(c);
        g_screen = last;
        c->restoreToCount(count);
        c->restore();
    }

    // ---- what reads pixels
    // It waits until the pixels are needed. By then, all that is drawn next to it is known, see `play`.
    struct Reader {
        sk_sp<LiveDrawable> what;
        SkIRect area;  // that it reads and draws in
        std::vector<Clip> clips;
        SkM44 matrix;
        size_t at;  // comes before this one of the recordings that wait
        std::shared_ptr<ReadPixels::Entry> save = nullptr;  // where its pixels go
        bool meets(const Reader &o) const { return SkIRect::Intersects(area, o.area) || (what->cache && what->cache == o.what->cache); }
    };
    void read_later(sk_sp<LiveDrawable> what, const SkM44 &matrix, const SkRect &exact) {
        const SkRect outer = what->tight.isEmpty() ? exact.makeOutset(2, 2) : exact;
        SkIRect area = SkIRect::MakeWH(surface_->width(), surface_->height());
        if (!outer.intersects(SkRect::Make(area)) || !area.intersect(outer.roundOut())) return;
        finish();
        std::shared_ptr<ReadPixels::Entry> known;
        if (read_ && fades_.empty())
            if (auto s = std::find_if(sums_.begin(), sums_.end(), [&](const ReaderSum &s) { return s.what == what.get(); }); s != sums_.end()) {
                if (s->area.contains(area)) known = read_->find(s->sum, area, surface_->imageInfo().colorType());
            }
        if (known && known->image) {
            if ((int64_t)area.width() * area.height() * 6 >= (int64_t)surface_->width() * surface_->height()) covers_.push_back({area, waiting_.size()});
            waiting_.push_back({sk_make_sp<Pixels>(known->image, area.topLeft()), area, false});
            untouched_ = false;
        } else read_later({std::move(what), area, clips_, matrix, 0, known});
        used_.join(area), touched(area);
        start();
    }
    // Finished pixels, whatever the clip is
    struct Pixels final : SkDrawable {
        sk_sp<SkImage> image;
        SkIPoint at;
        Pixels(sk_sp<SkImage> i, SkIPoint p) : image(std::move(i)), at(p) {}
        SkRect onGetBounds() override { return SkRect::MakeXYWH((float)at.x(), (float)at.y(), (float)image->width(), (float)image->height()); }
        void onDraw(SkCanvas *c) override {
            SkPaint p;
            p.setBlendMode(SkBlendMode::kSrc);
            c->drawImage(image.get(), (float)at.x(), (float)at.y(), SkSamplingOptions(), &p);
        }
    };
    void read_later(Reader r) {
        // As early as it can be: after the last recording that draws there, and after others that read there.
        for (const Reader &o : readers_) if (r.meets(o)) r.at = std::max(r.at, o.at);
        for (size_t k = waiting_.size(); k > r.at; k--) if (waiting_[k - 1].touches(r.area)) { r.at = k; break; }
        readers_.push_back(std::move(r));
        untouched_ = false;
    }
    // The same for what works on the pixels themselves, without the clips here.
    void work_later(const SkIRect &area, std::function<void(const SkBitmap &)> work) {
        auto d = sk_make_sp<LiveDrawable>();
        d->draw = [work = std::move(work)](SkCanvas *) { work(g_reading->pixels); };
        d->area = d->whole = SkRect::Make(area);
        read_later({std::move(d), area, {}, SkM44(), 0});
    }

    // ---- a faded group with a backdrop further inside, which begins as a copy of what is behind it. It is drawn
    // right over what is there, in strips like anything else, and then mixed with the pixels from before.
    struct Fade {
        SkIRect area, drawn;
        sk_sp<SkData> before;
        float opacity;
        bool ended = false;  // then nothing outside of `drawn` is needed
        uint32_t *row(int x, int y) const { return (uint32_t *)before->writable_data() + (size_t)(y - area.top()) * area.width() + x - area.left(); }
    };
    bool begin_fade(const SaveLayerRec &rec) {
        SkPixmap all;
        const SkIRect area = this->getDeviceClipBounds();
        if (layers_ || !(rec.fSaveLayerFlags & SkCanvas::kInitWithPrevious_SaveLayerFlag) || !rec.fPaint || rec.fPaint->asBlendMode() || rec.fPaint->getImageFilter()) return false;
        if (!surface_->peekPixels(&all) || all.info().bytesPerPixel() != 4 || (all.colorType() != kRGBA_8888_SkColorType && all.colorType() != kBGRA_8888_SkColorType)) return false;
        finish();
        auto f = std::make_shared<Fade>(Fade{area, SkIRect::MakeEmpty(), SkData::MakeUninitialized((size_t)area.width() * area.height() * 4), rec.fPaint->getColor4f().fR});
        if (!area.isEmpty()) work_later(area, [f](const SkBitmap &all) {
            SkIRect r = f->area;
            if (f->ended && !r.intersect(f->drawn)) return;
            by_rows(r, [&](int y) { std::memcpy(f->row(r.left(), y), all.getAddr32(r.left(), y), (size_t)r.width() * 4); });
        });
        start();
        fades_.push_back(std::move(f));
        return true;
    }
    void end_fade() {
        finish();
        const std::shared_ptr<Fade> f = std::move(fades_.back());
        fades_.pop_back();
        f->ended = true;
        SkIRect r = f->drawn;
        if (r.intersect(f->area)) work_later(r, [f, r](const SkBitmap &all) {
            TRACE(trace, "fade, %d x %d", r.width(), r.height());
            by_rows(r, [&](int y) { mix_into(all.getAddr32(r.left(), y), f->row(r.left(), y), r.width(), f->opacity); });
        });
        start();
    }
    static void by_rows(const SkIRect &r, const std::function<void(int)> &work) {
        constexpr int rows = 64;
        in_parallel((r.height() + rows - 1) / rows, [&](int i) { for (int y = r.top() + i * rows; y < std::min(r.bottom(), r.top() + (i + 1) * rows); y++) work(y); });
    }
    void touched(const SkIRect &r) { for (auto &f : fades_) f->drawn.join(r); }

    // Whether a picture that fills this canvas can become its pixels, instead of being copied into them through the clip.
    bool can_take(const SkIRect &area) {
        if (!untouched_ || layers_ || (int64_t)area.width() * area.height() * 4 < (int64_t)surface_->width() * surface_->height() * 3) return false;
        for (const Clip &c : clips_) if (!c.erase) return false;
        finish();
        start();
        return waiting_.empty();
    }
    void take(FrameCanvas &from) {
        surface_ = from.surface_;
        old_ = std::move(from.old_);
        untouched_ = false;
        used_ = from.used_;
        SkPictureRecorder erase;
        SkRTreeFactory bounds;
        SkCanvas *c = erase.beginRecording(SkRect::Make(used_), &bounds);
        for (const Clip &clip : clips_) {
            c->save();
            c->setMatrix(clip.matrix);
            clip.erase(c);
            c->restore();
        }
        finish();
        if (!clips_.empty() && !used_.isEmpty()) waiting_.push_back({erase.finishRecordingAsDrawable(), used_, false});
        start();
    }

    // ---- layers: recorded apart, in case something in them has to be drawn on its own
    void begin_layer(const SaveLayerRec &rec) {
        outer_ = {rec.fBounds ? std::optional(*rec.fBounds) : std::nullopt, rec.fPaint ? *rec.fPaint : SkPaint(), rec.fSaveLayerFlags, needs_all(rec), rec.fBackdrop != nullptr, this->getDeviceClipBounds(), this->isClipRect()};
        alone_ = false;
        SkCanvas *c = layer_.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &contents_);
        c->setMatrix(this->getLocalToDevice());  // first: a backdrop filter's bounds and radii are in these coordinates
        if (rec.fBackdrop) c->saveLayer(rec); else c->save();
        removeAll();
        addCanvas(c);
    }
    // And whether it has old contents
    std::pair<sk_sp<SkSurface>, bool> uncleared_surface(SkISize size) {
        g_old_contents = 1;
        auto s = surface_->makeSurface(size.width(), size.height());
        return {std::move(s), std::exchange(g_old_contents, 0) == 2};
    }
    // Draws the contents over a copy of the pixels here, on all cores, and then the outer layer's filter of that, if it has one.
    void over_copy(SkCanvas *c, SkDrawable *content, const SkIRect &area, const SkMatrix &flat) {
        auto own = surface_->makeSurface(area.width(), area.height());
        SkPixmap from, to;
        if (!own || !surface_->peekPixels(&from) || !own->peekPixels(&to)) return;
        if (SkIRect part = area; part.intersect(from.bounds())) {
            SkPixmap piece;
            if (from.extractSubset(&piece, part) && to.extractSubset(&to, part.makeOffset(-area.topLeft()))) {
                constexpr int kRows = 64;
                in_parallel((part.height() + kRows - 1) / kRows, [&](int i) {
                    SkPixmap a, b;
                    const SkIRect rows = SkIRect::MakeLTRB(0, i * kRows, part.width(), std::min(part.height(), (i + 1) * kRows));
                    if (piece.extractSubset(&a, rows) && to.extractSubset(&b, rows)) a.readPixels(b);
                });
            }
        }
        FrameCanvas inside(own, false, false);
        inside.lies_on(*this, area.topLeft());
        inside.translate(-(float)area.left(), -(float)area.top());
        content->draw(&inside);
        inside.flush();
        auto shaded = own->makeImageSnapshot();
        SkIPoint where = area.topLeft();
        if (outer_.paint.getImageFilter() && !(shaded = variable_applied(outer_.paint.getImageFilter(), flat, shaded.get(), area.topLeft(), outer_.clip, &where))) return;
        SkPaint paint = outer_.paint;
        paint.setImageFilter(nullptr);
        SkBitmap pixels;
        pixels.installPixels(from);
        const Reading here{c, c->getSaveCount(), &clips_, pixels}, *before = std::exchange(g_reading, &here);
        draw_clipped(c, shaded.get(), where, &paint);
        g_reading = before;
    }
    // A card with a shadow that grows or shrinks a little in every frame, as at the edge of a list: its finished picture is drawn at
    // these sizes, as a graphics chip would. It is drawn anew once it rests. False if there is no such picture.
    bool scaled(SkDrawable *content, const SkMatrix &flat, const SkIRect &area) {
        const SkPoint from = {flat.getTranslateX(), flat.getTranslateY()};
        const float scale = flat.getScaleX();
        const SkPaint &paint = outer_.paint;
        if (g_exact_pictures || !flat.isScaleTranslate() || !(scale > 0) || std::fabs(flat.getScaleY() - scale) > 1e-5f * scale || (int64_t)area.width() * area.height() < 40000) return false;
        if (!paint.isSrcOver() || paint.getColorFilter() || outer_.flags || layers_) return false;
        SkIRect all = contents_.all->roundOut();
        if (outer_.bounds && !all.intersect(flat.mapRect(*outer_.bounds).roundOut())) return false;
        if (all.isEmpty() || (int64_t)all.width() * all.height() > (int64_t)surface_->width() * surface_->height()) return false;
        const auto what = fingerprint_at_any_scale([&](SkCanvas *c) { content->draw(c); }, from, scale);
        if (!what) return false;
        uint64_t key = live_key({2}, *what);
        for (float n : soft_numbers(paint.getImageFilter())) key = live_key({n}, key);
        KeptLayer &k = kept_layer(key);
        const uint64_t now = frames_begun();
        const bool again = k.frame && k.frame + 3 >= now, changes = again && k.last_scale != scale;
        k.last = from, k.last_scale = scale, k.frame = now;
        if (!changes) return false;
        const float by = k.image ? scale / k.scale : 0;
        if (by < 0.8f || by > 1.06f) {
            TRACE(trace, "picture for several scales, %d x %d", all.width(), all.height());
            const SkIRect whole = paint.getImageFilter()->filterBounds(all, flat, SkImageFilter::kForward_MapDirection, nullptr).makeOutset(1, 1);
            auto draw = [&](const SkIRect &r, auto work) {
                auto [own, old] = uncleared_surface(r.size());
                if (!own) return sk_sp<SkImage>();
                FrameCanvas inside(own, false, true, old);
                inside.lies_nowhere();
                inside.translate(-(float)r.left(), -(float)r.top());
                work(&inside);
                inside.flush();
                return inside.surface()->makeImageSnapshot();
            };
            const auto image = draw(all, [&](SkCanvas *c) { content->draw(c); });
            const auto done = image ? soft_prepared(paint.getImageFilter(), flat, image, all.topLeft(), whole) : nullptr;
            const auto finished = done ? draw(whole, [&](SkCanvas *c) { draw_done(c, done, {0, 0}, SkIRect::MakeEmpty(), nullptr, SkPaint()); }) : nullptr;
            if (!finished) return false;
            k.image = finished, k.area = whole, k.from = from, k.scale = scale;
        }
        g_moved_pictures++;
        const float size = scale / k.scale;
        SkCanvas *main = recorder_.getRecordingCanvas();
        SkPaint with;
        with.setAlphaf(paint.getAlphaf());
        main->save();
        main->setMatrix(SkM44());
        main->drawImageRect(k.image, SkRect::MakeXYWH(from.x() + ((float)k.area.left() - k.from.x()) * size, from.y() + ((float)k.area.top() - k.from.y()) * size,
                                                     (float)k.area.width() * size, (float)k.area.height() * size), SkSamplingOptions(SkFilterMode::kLinear), &with);
        main->restore();
        return true;
    }
    std::array<float, 11> soft_key(const SkMatrix &m) const {
        std::array<float, 11> key = {m.getScaleX(), m.getScaleY()};
        const auto numbers = soft_numbers(outer_.paint.getImageFilter());
        std::copy(numbers.begin(), numbers.end(), key.begin() + 2);
        return key;
    }
    // What a layer shows, with everything blurred in it worked out. Then the layer needs no picture of its own, nor do the layers
    // around it: all are drawn in strips at once. Nothing if something else in it reads pixels.
    sk_sp<SkDrawable> flattened(SkDrawable *content) {
        Search search;
        content->draw(&search);
        sk_sp<SkDrawable> again;
        if (search.reads) {
            SkPictureRecorder recorder;
            WithPlain plain(recorder.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f)));
            content->draw(&plain);
            again = recorder.finishRecordingAsDrawable(), content = again.get();
            Search still;
            content->draw(&still);
            if (still.reads) return nullptr;
        }
        TRACE(trace, "flat layer");
        FrameCanvas inside(surface_);
        inside.records_ = true, inside.screen_ = screen_;
        content->draw(&inside);
        inside.finish();
        if (inside.failed_ || !inside.readers_.empty() || !inside.fades_.empty()) return nullptr;
        SkPictureRecorder recorder;
        SkRTreeFactory bounds;
        SkCanvas *c = recorder.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &bounds);
        for (const Part &p : inside.waiting_) c->save(), p.calls->draw(c), c->restore();
        soon_.insert(soon_.end(), inside.soon_.begin(), inside.soon_.end());
        return recorder.finishRecordingAsDrawable();
    }
    void end_layer(const SkM44 &place, bool backdrop) {
        removeAll();
        sk_sp<SkDrawable> content = layer_.finishRecordingAsDrawable();
        SkCanvas *main = recorder_.getRecordingCanvas();
        addCanvas(main);
        if (backdrop) { read([&](SkCanvas *c) { c->setMatrix(SkM44()); content->draw(c); }); return; }

        // Where something in the layer reads pixels, the layer gets a frame of its own. Then only that is drawn alone.
        SkIRect area, needed, most;
        sk_sp<SkImage> image;
        bool is_flat = false;
        KeptLayer *kept = nullptr;
        // A turned layer whose shader needs all of it is worked out upright, with all cores, and its picture is turned.
        SkM44 matrix = place;
        std::optional<SkMatrix> turned;
        if (const SkMatrix m = place.asM33(); (is_shader(outer_.paint.getImageFilter()) || is_variable_blur(outer_.paint.getImageFilter())) && !m.isScaleTranslate() && !m.hasPerspective() && outer_.paint.isSrcOver() && !outer_.flags) {
            const float wide = std::hypot(m.getScaleX(), m.getSkewY()), high = wide > 0 ? std::fabs(m.getScaleX() * m.getScaleY() - m.getSkewX() * m.getSkewY()) / wide : 0;
            const SkMatrix size = SkMatrix::Scale(wide, high);
            if (const auto back = m.invert(); back && wide > 1e-3f && high > 1e-3f) {
                const SkMatrix upright = SkMatrix::Concat(size, *back);
                SkPictureRecorder recorder;
                Straight all(recorder.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &contents_), upright);
                content->draw(&all);
                content = recorder.finishRecordingAsDrawable();
                outer_.clip = upright.mapRect(SkRect::Make(outer_.clip)).roundOut();
                turned = SkMatrix::Concat(m, SkMatrix::Scale(1 / wide, 1 / high)), matrix = SkM44(size);
            }
        }
        // The same for a wide blur, or each strip would have to draw a lot around it as well.
        const bool soft = is_soft(outer_.paint.getImageFilter());
        // And for a shader, which works on the whole layer with all cores.
        const SkMatrix flat = matrix.asM33();
        const bool shader = is_shader(outer_.paint.getImageFilter()) && flat.isScaleTranslate() && flat.getScaleX() > 0 && flat.getScaleY() > 0 &&
                            outer_.paint.isSrcOver() && outer_.paint.isSrcOver() && !outer_.flags;
        // And for a blur that changes from place to place.
        const bool varies = is_variable_blur(outer_.paint.getImageFilter()) && flat.isScaleTranslate() && flat.getScaleX() > 0 && flat.getScaleY() > 0 && outer_.paint.isSrcOver() && !outer_.flags;
        // A soft edge with glass in it begins with the pixels behind it.
        if ((outer_.flags & SkCanvas::kInitWithPrevious_SaveLayerFlag) && soft_edge_area(outer_.paint.getImageFilter()) && flat.isScaleTranslate() && flat.getScaleX() > 0 && flat.getScaleY() > 0 &&
            outer_.paint.isSrcOver() && contents_area(matrix, *contents_.all, &area, &needed, &most)) {
            if (!area.isEmpty()) read([&](SkCanvas *c) { over_copy(c, content.get(), area, flat); }, SkRect::Make(area));
            return;
        }
        // So does a layer with a mask around glass or a material.
        if ((outer_.flags & SkCanvas::kInitWithPrevious_SaveLayerFlag) && !outer_.needs_all && !flat.hasPerspective() && outer_.paint.isSrcOver() && !outer_.paint.getColorFilter() && !outer_.paint.getImageFilter()) {
            area = outer_.clip;
            if (outer_.bounds && !area.intersect(flat.mapRect(*outer_.bounds).roundOut())) return;
            if (!area.isEmpty()) read([&](SkCanvas *c) { over_copy(c, content.get(), area, flat); }, SkRect::Make(area));
            return;
        }
        // Other layers that begin like that are drawn alone.
        const bool known = !(outer_.flags & SkCanvas::kInitWithPrevious_SaveLayerFlag) && (alone_ || soft || shader || varies) && contents_area(matrix, *contents_.all, &area, &needed, &most);
        if (known) {
            if (area.isEmpty() && !shader) return;
            SkPoint from = {flat.getTranslateX(), flat.getTranslateY()};
            bool still = false;
            if (!area.isEmpty() && flat.isScaleTranslate()) {
                TRACE(looking, "look for its picture");
                const auto contents = [&](SkCanvas *c) { content->draw(c); };
                if (SkIRect reach; auto what = fingerprint(contents, from, nullptr, &reach)) {
                    // A page that slides out of sight is cut to its own shape, but not the picture on it. Only the page needs room.
                    if (!shader && !varies) for (SkIRect *r : {&area, &needed, &most}) {
                        const SkIPoint corner = r->topLeft();
                        if (!r->intersect(reach)) { r->setEmpty(); continue; }
                        if (r != &needed) r->fLeft = corner.x() + (r->left() - corner.x()) / 48 * 48, r->fTop = corner.y() + (r->top() - corner.y()) / 48 * 48;
                    }
                    if (area.isEmpty() && !shader) return;
                    kept = &kept_layer(*what);
                    if (!kept->image && !from.isZero()) {
                        // The layer may move while what it shows stays in place, as a header does that follows the scrolling.
                        const bool first = !kept->frame || kept->frame + 3 < frames_begun();
                        KeptLayer *fixed = nullptr;
                        if (auto there = fingerprint(contents, {0, 0}, &area)) fixed = &kept_layer(live_key({1}, *there));
                        if (fixed && (first || fixed->image)) {
                            kept->last = from, kept->frame = frames_begun();
                            kept = fixed, from = {0, 0}, most = area;
                        }
                    }
                }
            }
            if (soft && !(kept && kept->image) && scaled(content.get(), flat, area)) return;
            // Something small whose blur changes from frame to frame, such as a digit that rolls away, is worked out beside the others.
            const bool small = !area.isEmpty() && (int64_t)area.width() * area.height() * 6 < (int64_t)surface_->width() * surface_->height();
            if (kept && soft && small && !alone_) if (const auto now = soft_key(flat); kept->made != now || kept->made_in == frames_begun()) kept->made = now, kept->made_in = kept->frame = frames_begun(), kept->last = from, kept->soft = nullptr, kept = nullptr;
            if (kept) {
                const uint64_t now = frames_begun();
                const bool again = kept->frame && kept->frame + 3 >= now;  // some screens draw a few pictures of their own per frame
                still = again && kept->last == from;
                kept->last = from, kept->frame = now;
                const SkVector by = from - kept->from;
                const SkIPoint pixels = {(int)std::lround(by.x()), (int)std::lround(by.y())};
                const bool fits = std::fabs(by.x() - pixels.x()) < 0.02f && std::fabs(by.y() - pixels.y()) < 0.02f && kept->exact;
                if (kept->image && kept->area.contains(needed.makeOffset(-pixels.x(), -pixels.y())) && (fits || !still)) {
                    // Between pixels, a moving layer is drawn at the nearest one. It gets its exact place once it rests.
                    if (!fits) g_moved_pictures++;
                    image = kept->image, area = kept->area.makeOffset(pixels.x(), pixels.y());
                } else if (again) {
                    area = most;
                } else {
                    kept = nullptr;
                }
            }
            // Too small to hide much, so nothing needs to know its pixels before the strips.
            if (soft && !alone_ && !image && !kept && small) {
                auto d = sk_make_sp<Soon>();
                d->content = content, d->paint = outer_.paint, d->matrix = flat, d->area = area, d->clip = outer_.clip;
                if (d->getBounds().isEmpty()) return;
                soon_.push_back(d);
                main = recorder_.getRecordingCanvas();
                main->save();
                main->setMatrix(SkM44());
                main->drawDrawable(d.get());
                main->restore();
                return;
            }
            if (alone_ && !image && !kept && !soft && !shader && !varies && !outer_.needs_all) if (auto flat = flattened(content.get())) {
                content = std::move(flat);
                alone_ = false, is_flat = true;
            }
            const bool take_it = !is_flat && !image && !kept && !soft && !shader && !varies && !area.isEmpty() && outer_.paint.isSrcOver() && outer_.paint.getAlpha() == 255 &&
                                 !outer_.paint.getColorFilter() && !outer_.paint.getImageFilter() && !outer_.flags && can_take(area);
            if (take_it) area = SkIRect::MakeWH(surface_->width(), surface_->height());
            // A small one that isn't kept is drawn beside the page, before the strips that show it. That takes one core, so a large one isn't.
            if (SkPixmap here; small && alone_ && !image && !kept && !take_it && !soft && !shader && !varies && !area.isEmpty() && outer_.paint.isSrcOver() && !outer_.paint.getImageFilter() && !outer_.flags && surface_->peekPixels(&here)) {
                if (auto [own, old] = uncleared_surface(area.size()); own) {
                    auto inside = std::make_shared<FrameCanvas>(own, false, true, old);
                    inside->lies_on(*this, area.topLeft());
                    inside->translate(-(float)area.left(), -(float)area.top());
                    content->draw(inside.get());
                    auto d = sk_make_sp<LiveDrawable>();
                    d->area = d->whole = SkRect::Make(area);
                    d->draw = [inside, area, paint = outer_.paint](SkCanvas *c) {
                        TRACE(trace, "own picture beside the page, %d x %d", area.width(), area.height());
                        inside->flush();
                        auto image = inside->surface()->makeImageSnapshot();
                        const SkIRect used = inside->used();
                        if (!inside->is_small(used)) { draw_clipped(c, image.get(), area.topLeft(), &paint); return; }
                        SkPixmap all, part;
                        if (used.isEmpty() || !image->peekPixels(&all) || !all.extractSubset(&part, used)) return;
                        draw_clipped(c, SkImages::RasterFromPixmap(part, nullptr, nullptr).get(), area.topLeft() + used.topLeft(), &paint);
                    };
                    read_later(std::move(d), SkM44(), SkRect::Make(area));
                    return;
                }
            }
            main = recorder_.getRecordingCanvas();
            if (image || is_flat) {}
            else if (auto [own, old] = area.isEmpty() ? std::pair<sk_sp<SkSurface>, bool>() : uncleared_surface(area.size()); own) {
                TRACE(trace, "own picture, %d x %d%s%s", area.width(), area.height(), alone_ ? ", read" : "", soft ? ", soft" : "");
                // Pictures in it have to be exact too, as it may stay for long.
                struct Exact { bool before = g_exact_pictures; ~Exact() { g_exact_pictures = before; } } exact;
                g_exact_pictures |= kept && still;
                FrameCanvas inside(own, false, true, old);
                if (turned) inside.lies_nowhere(); else inside.lies_on(*this, area.topLeft());
                inside.translate(-(float)area.left(), -(float)area.top());
                content->draw(&inside);
                inside.flush(kept);
                if (take_it) { take(inside); return; }
                own = inside.surface();
                image = own->makeImageSnapshot();
                if (const SkIRect used = inside.used(); !kept && inside.is_small(used)) {
                    if (used.isEmpty()) return;
                    SkPixmap all, part;
                    if (image->peekPixels(&all) && all.extractSubset(&part, used)) {
                        image = SkImages::RasterFromPixmap(part, [](const void *, void *whole) { ((SkImage *)whole)->unref(); }, SkRef(image.get()));
                        area = used.makeOffset(area.topLeft());
                    }
                }
                if (kept) kept->image = image, kept->area = area, kept->from = from, kept->exact = still, kept->looked = false, kept->soft = nullptr;
            }
        }
        TRACE(trace, "layer%s", soft && image ? " with its blur" : "");
        sk_sp<SkImageFilter> done;
        SkIPoint corner = {0, 0};  // where `done` counts from
        if (soft && image && kept && kept->image == image) {
            // The whole of it, to be used again wherever the picture goes
            const auto now = soft_key(flat);
            // One that changes from frame to frame is made for this frame only.
            const bool once = !kept->soft || kept->made != now;
            if (once || kept->soft_once) {
                kept->soft_once = once;
                SkMatrix scale = flat;
                scale.setTranslateX(0), scale.setTranslateY(0);
                kept->soft = soft_prepared(outer_.paint.getImageFilter(), scale, image, {0, 0}, SkIRect::MakeLTRB(-1000000, -1000000, 1000000, 1000000), once), kept->made = now;
            }
            done = kept->soft, corner = area.topLeft();
        } else if (soft && image) {
            done = soft_prepared(outer_.paint.getImageFilter(), flat, image, area.topLeft(), outer_.clip, true);
        }
        // Nothing shows through the solid middle of a picture, so it is copied without looking at the shadow under it. In the clear
        // middle of a frame, there is nothing to draw where its shadow doesn't reach.
        SkIRect middle = SkIRect::MakeEmpty();
        sk_sp<SkImage> solid;
        const bool shadow = done && casts_shadow(outer_.paint.getImageFilter());
        if (done && outer_.paint.isSrcOver()) {
            bool clear = false;
            if (kept && kept->looked) middle = kept->middle, clear = kept->clear;
            else middle = even_middle(*image, &clear);
            if (kept) kept->looked = true, kept->middle = middle, kept->clear = clear;
            if (middle.isEmpty()) {}
            else if (clear) middle = soft_beyond(outer_.paint.getImageFilter(), flat, middle);
            else if (!shadow) middle.setEmpty();
            else if (!(solid = solid_part(image, middle))) middle.setEmpty();
            if (!middle.isEmpty()) middle.offset(area.topLeft());
        }
        SkIPoint where = {0, 0};
        sk_sp<SkImage> shaded;
        if (shader && known && (image || area.isEmpty())) {
            TRACE(work, "shader effect");
            if (!(shaded = shader_applied(outer_.paint.getImageFilter(), flat, image.get(), area.topLeft(), outer_.clip, &where))) return;
        }
        if (varies && image) {
            TRACE(work, "blur that varies");
            if (!(shaded = variable_applied(outer_.paint.getImageFilter(), flat, image.get(), area.topLeft(), outer_.clip, &where))) return;
        }
        if (turned && !shaded) return;
        auto draw = [&](SkCanvas *c) {
            if (shaded) {
                SkPaint paint = outer_.paint;
                paint.setImageFilter(nullptr);
                c->setMatrix(turned ? SkM44(*turned) : SkM44());
                if (turned) paint.setAntiAlias(true);
                c->drawImage(shaded, (float)where.x(), (float)where.y(), SkSamplingOptions(turned ? SkFilterMode::kLinear : SkFilterMode::kNearest), &paint);
                return;
            }
            if (done) {
                c->setMatrix(SkM44());
                if (!middle.isEmpty()) middle.offset(-corner);
                draw_done(c, done, corner, middle, solid.get(), outer_.paint);
                return;
            }
            // A finished picture needs no layer around it.
            if (image && outer_.paint.isSrcOver() && !outer_.paint.getImageFilter() && !outer_.flags) {
                c->setMatrix(SkMatrix::Translate((float)area.left(), (float)area.top()));
                draw_pixels(c, image.get(), &outer_.paint);
                return;
            }
            c->setMatrix(matrix);
            SaveLayerRec rec(outer_.bounds ? &*outer_.bounds : nullptr, &outer_.paint, outer_.flags);
            in_layers_ = true;
            c->saveLayer(rec);
            c->setMatrix(SkM44());
            if (image) c->drawImage(image.get(), (float)area.left(), (float)area.top());
            else content->draw(c);
            c->restore();
        };
        if ((outer_.needs_all && !shaded) || (alone_ && !image && !shaded)) { read(draw); return; }
        if (done) {
            if (solid && outer_.in_rect && outer_.paint.getAlpha() == 255 && !outer_.paint.getColorFilter()) cover(middle, outer_.clip), main = recorder_.getRecordingCanvas();
            main->save();
            draw(main);
            main->restore();
            return;
        }
        // A mask only takes away, so there is nothing to do where nothing is.
        const auto mode = outer_.paint.asBlendMode();
        const bool erases = own_ && (mode == SkBlendMode::kDstIn || mode == SkBlendMode::kDstOut);
        if (erases) finish(), start(), main = recorder_.getRecordingCanvas();
        const SkIRect there = erases ? filled() : SkIRect::MakeEmpty();
        const size_t before = waiting_.size();
        main->save();
        main->setMatrix(SkM44());
        if (is_flat) draw(main);  // not as a picture, which would hold blurs that aren't worked out yet
        else {
            SkPictureRecorder all;
            SkRTreeFactory bounds;
            draw(all.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &bounds));
            draw_whole(main, all.finishRecordingAsPicture());
        }
        main->restore();
        if (!erases) return;
        finish(), start();
        if (waiting_.size() > before && !waiting_.back().area.intersect(there)) waiting_.pop_back();
    }
    // The pixels that the layer needs. False if the layer isn't drawn in the pixels of the screen.
    // `needed`: exactly. `area`: a little more. `most`: also what is out of sight, as far as another screen.
    bool contents_area(const SkM44 &matrix, const SkRect &content, SkIRect *area, SkIRect *needed, SkIRect *most) const {
        const SkMatrix m = matrix.asM33();
        if (m.hasPerspective()) return false;
        SkIRect seen = outer_.clip;
        if (auto *f = outer_.paint.getImageFilter()) {
            if (!m.isScaleTranslate() && as_IFB(f)->getCTMCapability() != SkImageFilter_Base::MatrixCapability::kComplex) return false;
            seen = f->filterBounds(seen, m, SkImageFilter::kReverse_MapDirection, nullptr);
        }
        auto cut = [&](SkIRect r) { return (!outer_.bounds || r.intersect(m.mapRect(*outer_.bounds).roundOut())) && r.intersect(content.roundOut()) ? r : SkIRect::MakeEmpty(); };
        SkIRect around = cut(seen.makeOutset(surface_->width(), surface_->height()));
        auto large = [&](const SkIRect &r) { return (int64_t)r.width() * r.height() > (int64_t)surface_->width() * surface_->height() * 2; };
        if (large(around)) around = cut(seen.makeOutset(surface_->width() / 4, 0));
        if (large(around)) around = cut(seen);
        seen = cut(seen);
        *needed = seen;
        // Blurs work on cells of pixels, which keep their places on the screen in most sizes.
        auto down = [](int v) { return v >= 0 ? v / 48 * 48 : -((47 - v) / 48 * 48); };
        for (SkIRect *r : {&seen, &around}) if (!r->isEmpty()) r->fLeft = down(r->fLeft), r->fTop = down(r->fTop);
        *area = seen, *most = around;
        return true;
    }

    // ---- a page or a card with layers in it, tilted in perspective. It gets a picture of its own that lies flat, where all the
    // fast ways work, about as large as it comes out. Only that is tilted. Layers in perspective would be worked out on one core.
    bool tilted(const std::function<void(SkCanvas *)> &draw) {
        Search search;
        draw(&search);
        if (!search.layers && !search.found) return false;
        // A card or page that also gets larger or smaller, or moves in its plane: that goes with the tilt, so that its picture stays the same.
        SkMatrix m = this->getTotalMatrix(), size = SkMatrix::I();
        {
            SkNoDrawCanvas none(1 << 20, 1 << 20);
            FirstMatrix c(&none);
            draw(&c);
            if (c.first && c.first->isScaleTranslate() && c.first->getScaleX() == c.first->getScaleY() && c.first->getScaleX() > 0.25f && c.first->getScaleX() < 4)
                if (auto other = c.first->invert()) m.preConcat(*c.first), size = *other;
        }
        const auto back = m.invert();
        if (!back) return false;
        KnownBounds known;
        SkPictureRecorder recorder;
        {
            Unpacked all(recorder.beginRecording(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), &known));
            all.concat(size);
            draw(&all);
        }
        const sk_sp<SkDrawable> content = recorder.finishRecordingAsDrawable();
        const SkIRect clip = this->getDeviceClipBounds();
        const SkRect whole = *known.all;
        SkRect all = whole;
        const auto depth = [](const SkMatrix &m, SkPoint p) { return m.getPerspX() * p.x() + m.getPerspY() * p.y() + m.get(SkMatrix::kMPersp2); };
        // What the clip shows of its plane, unless the horizon is in sight
        SkPoint corners[4];
        SkRect::Make(clip.makeOutset(2, 2)).copyToQuad(corners);
        const bool in_front = depth(*back, corners[0]) > 0;
        if (std::all_of(corners, corners + 4, [&](SkPoint p) { return (depth(*back, p) > 0) == in_front && std::fabs(depth(*back, p)) > 1e-6f; }) && !all.intersect(back->mapRect(SkRect::Make(clip.makeOutset(2, 2))))) return true;
        if (all.isEmpty() || this->quickReject(all)) return true;
        // How large it comes out at its corners and in the middle
        all.copyToQuad(corners);
        float wide = 0, high = 0;
        for (int i = 0; i < 5; i++) {
            const SkPoint p = i < 4 ? corners[i] : all.center();
            if (depth(m, p) < 0.05f) return false;
            const SkPoint at = m.mapPoint(p);
            wide = std::max(wide, SkPoint::Distance(at, m.mapPoint({p.x() + 0.01f, p.y()})) * 100), high = std::max(high, SkPoint::Distance(at, m.mapPoint({p.x(), p.y() + 0.01f})) * 100);
        }
        // In steps, so that text and photos in it keep their copies while it turns
        const auto step = [](float v) { const float by = v > 1 ? 4 : v > 0.25f ? 16 : 64; return std::ceil(v * by - 0.01f) / by; };
        wide = step(wide), high = step(high);
        const float screen = (float)surface_->width() * surface_->height(), most = 2 * screen, pixels = all.width() * wide * all.height() * high;
        if (!(pixels > 0) || !std::isfinite(pixels)) return pixels == 0;
        // If it is the same as in the last frame, all of it gets a picture, which then serves every tilt. Smaller ones serve for a while too.
        KeptLayer *kept = nullptr;
        bool again = false;
        if (pixels <= most) if (const auto what = fingerprint_at_any_scale([&](SkCanvas *c) { content->draw(c); }, {0, 0}, 1)) {
            kept = &kept_layer(live_key({3}, *what));
            again = kept->frame && kept->frame + 3 >= frames_begun();
            kept->frame = frames_begun();
        }
        SkMatrix flat;
        SkIRect part;
        const auto lies = [&](SkIPoint corner) { return SkMatrix::Concat(SkMatrix::Scale(1 / wide, 1 / high), SkMatrix::Translate((float)corner.x(), (float)corner.y())); };
        sk_sp<SkImage> image;
        if (kept && kept->image && wide <= kept->wide && high <= kept->high && wide * high > kept->wide * kept->high * 0.6f) {
            image = kept->image, wide = kept->wide, high = kept->high, part = kept->middle;
            flat = lies(kept->area.topLeft());
        } else {
            const bool full = again && whole.width() * wide * whole.height() * high <= screen * 1.5f;
            if (full) all = whole;
            if (pixels > most) wide *= std::sqrt(most / pixels), high *= std::sqrt(most / pixels);
            if (std::max(all.width() * wide, all.height() * high) > 8000) return false;
            const SkIPoint corner = {(int)std::floor(all.left() * wide) - 2, (int)std::floor(all.top() * high) - 2};
            const auto [own, old] = uncleared_surface({(int)std::ceil(all.right() * wide) + 2 - corner.x(), (int)std::ceil(all.bottom() * high) + 2 - corner.y()});
            if (!own) return false;
            TRACE(trace, full ? "tilted, kept, %d x %d" : "tilted, %d x %d", own->width(), own->height());
            FrameCanvas inside(own, false, true, old);
            inside.lies_nowhere();
            inside.translate(-(float)corner.x(), -(float)corner.y());
            inside.scale(wide, high);
            content->draw(&inside);
            inside.flush();
            part = inside.used().makeOutset(1, 1);
            if (!part.intersect(SkIRect::MakeWH(own->width(), own->height()))) return true;
            image = own->makeImageSnapshot();
            flat = lies(corner);
            if (full) kept->image = image, kept->wide = wide, kept->high = high, kept->middle = part, kept->area = image->bounds().makeOffset(corner);
        }
        const auto drawing = tilted_rows(image, part, SkMatrix::Concat(m, flat));
        if (!drawing) return false;
        this->save();
        this->resetMatrix();
        this->drawDrawable(drawing.get());
        this->restore();
        return true;
    }

    // ---- what comes in
    void willSave() override { push(false); Base::willSave(); }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        if (begin_fade(rec)) {
            Base::willSave();
            push(false);
            levels_.back().fades = true;
            return kNoLayer_SaveLayerStrategy;
        }
        const bool outermost = layers_++ == 0;
        if (outermost) begin_layer(rec); else alone_ |= needs_all(rec) || blurs(rec);
        push(true);
        return outermost ? kNoLayer_SaveLayerStrategy : Base::getSaveLayerStrategy(rec);
    }
    void willRestore() override {
        Base::willRestore();
        const Level level = levels_.back();
        levels_.pop_back();
        clips_.resize(level.clips);
        if (level.fades) {
            closing_ = &level;
            end_fade();
            closing_ = nullptr;
        }
        if (!level.layer || --layers_ > 0) return;
        closing_ = &level;  // the matrix here changes back only after this
        end_layer(level.matrix, outer_.backdrop);
        closing_ = nullptr;
    }
    void add(std::function<void(SkCanvas *)> apply, std::function<void(SkCanvas *)> erase = nullptr, std::function<bool(const SkRect &)> leaves = nullptr) { clips_.push_back({this->getLocalToDevice(), std::move(apply), std::move(erase), std::move(leaves)}); }
    template <class Shape> void add_shape(void (SkCanvas::*clip)(const Shape &, SkClipOp, bool), const Shape &shape, SkClipOp op, bool soft) {
        add([=](SkCanvas *c) { (c->*clip)(shape, op, soft); }, [=](SkCanvas *c) {
            SkPaint clear;
            clear.setBlendMode(SkBlendMode::kClear);
            if constexpr (std::is_same_v<Shape, SkRect>) {
                c->clipRect(shape, op == SkClipOp::kIntersect ? SkClipOp::kDifference : SkClipOp::kIntersect, soft);
                c->drawPaint(clear);
            } else {
                // Drawn, not clipped to: a clip would hold the whole shape again in each strip.
                SkPath path;
                if constexpr (std::is_same_v<Shape, SkPath>) path = shape; else path = SkPath::RRect(shape);
                if (op == SkClipOp::kIntersect) path = path.makeToggleInverseFillType();
                clear.setAntiAlias(soft);
                c->drawPath(path, clear);
            }
        }, [=](const SkRect &r) {
            if (op != SkClipOp::kIntersect) return false;
            if constexpr (std::is_same_v<Shape, SkPath>) return !shape.isInverseFillType() && shape.conservativelyContainsRect(r);
            else return shape.contains(r);
        });
    }
    void onClipRect(const SkRect &r, SkClipOp op, ClipEdgeStyle e) override { add_shape(&SkCanvas::clipRect, r, op, e == kSoft_ClipEdgeStyle); Base::onClipRect(r, op, e); }
    void onClipRRect(const SkRRect &r, SkClipOp op, ClipEdgeStyle e) override { add_shape(&SkCanvas::clipRRect, r, op, e == kSoft_ClipEdgeStyle); Base::onClipRRect(r, op, e); }
    void onClipPath(const SkPath &p, SkClipOp op, ClipEdgeStyle e) override { add_shape(&SkCanvas::clipPath, p, op, e == kSoft_ClipEdgeStyle); Base::onClipPath(p, op, e); }
    void onClipShader(sk_sp<SkShader> s, SkClipOp op) override { add([=](SkCanvas *c) { c->clipShader(s, op); }); Base::onClipShader(s, op); }
    void onClipRegion(const SkRegion &r, SkClipOp op) override { add([=](SkCanvas *c) { c->clipRegion(r, op); }); Base::onClipRegion(r, op); }
    void onResetClip() override { add([](SkCanvas *c) { SkCanvasPriv::ResetClip(c); }); Base::onResetClip(); }

    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override {
        // Unpacked, so that what reads pixels is found. In a layer the clip here can be tighter than the real one.
        if (!layers_) {
            if (!paint && this->getTotalMatrix().hasPerspective() && tilted([&](SkCanvas *c) { if (m) c->concat(*m); c->drawPicture(p); })) return;
            SkCanvas::onDrawPicture(p, m, paint);
            return;
        }
        Search search;
        p->playback(&search);
        alone_ |= search.found;
        if (paint) { Base::onDrawPicture(p, m, paint); return; }
        auto d = sk_make_sp<Whole>();
        const SkMatrix matrix = m ? SkMatrix::Concat(this->getTotalMatrix(), *m) : this->getTotalMatrix();
        if (search.images && !matrix.hasPerspective()) {
            d->picture = WithCopies::of(p, matrix, SkIRect::MakeWH(surface_->width(), surface_->height()));
            this->save();
            this->setMatrix(SkM44());
            Base::onDrawDrawable(d.get(), nullptr);
            this->restore();
            return;
        }
        d->picture = sk_ref_sp(p);
        Base::onDrawDrawable(d.get(), m);
    }
    void onDrawPaint(const SkPaint &p) override { cover(SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f), p); Base::onDrawPaint(p); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override {
        SkRect r;
        if (!layers_ && !path.isInverseFillType() && path.isRect(&r)) cover(r, p);
        Base::onDrawPath(path, p);
    }
    void onDrawRect(const SkRect &r, const SkPaint &p) override {
        cover(r, p);
        if (!kept_gradient(this, r, p, SkIRect::MakeWH(surface_->width(), surface_->height()))) Base::onDrawRect(r, p);
    }
    // From a recording, which doesn't know its pixels, so draw_image comes only now.
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &r, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override {
        const SkIRect screen = SkIRect::MakeWH(surface_->width(), surface_->height());
        // While it moves, an image can be drawn up to a pixel away.
        if (!in_draw_image && i->isOpaque()) cover(this->getLocalToDeviceAs3x3().isScaleTranslate() ? inset_pixels(r) : SkRect::MakeEmpty(), p ? *p : SkPaint());
        if (!in_draw_image && is_whole_image(i, from, s)) draw_image(this, i, r, s, p ? *p : SkPaint(), true, &screen);
        else if (!in_draw_image && c == kFast_SrcRectConstraint) draw_image_part(this, i, from, r, s, p ? *p : SkPaint(), true, &screen);
        else Base::onDrawImageRect2(i, from, r, s, p, c);
    }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override {
        if (is_whole(d)) {
            const SkPicture *p = ((Whole *)d)->picture.get();
            const bool found = Search::in(p);
            // It comes from a layer that now has a picture of its own, so what is soft in it can be worked out apart here.
            if (found && !layers_) { SkCanvas::onDrawPicture(p, m, nullptr); return; }
            alone_ |= layers_ && found;
            Base::onDrawDrawable(d, m);
        } else if (is_prepared(d)) {
            Base::onDrawDrawable(d, m);
        } else if (!layers_ && d->getTypeName() && !std::strcmp(d->getTypeName(), "SkRecordedDrawable")) {
            // a recording with something that reads pixels in it
            if (!this->getTotalMatrix().hasPerspective() || !tilted([&](SkCanvas *c) { d->draw(c, m); })) d->draw(this, m);
        } else if (layers_) {
            alone_ = true;
            Base::onDrawDrawable(d, m);
        } else {
            SkRect area = d->getTypeName() && !std::strcmp(d->getTypeName(), "SrLive") ? ((LiveDrawable *)d)->whole : kAnywhere;  // it can read more than the clip shows
            if (area != kAnywhere) {
                if (const SkRect &tight = ((LiveDrawable *)d)->tight; !tight.isEmpty()) area = tight;
                if (m) m->mapRect(&area);
                this->getTotalMatrix().mapRect(&area);
            }
            SkPixmap pixels;
            if (area != kAnywhere && surface_->peekPixels(&pixels)) {
                read_later(sk_ref_sp((LiveDrawable *)d), m ? matrix_here() * SkM44(*m) : matrix_here(), area);
                return;
            }
            read([&](SkCanvas *c) { if (m) c->concat(*m); d->draw(c); }, area);
        }
    }

    sk_sp<SkSurface> surface_;
    std::vector<Part> waiting_;   // recordings that some strips haven't drawn yet
    struct Cover { SkIRect area; size_t before; };
    std::vector<Cover> covers_;   // solid areas, and how many recordings come before each
    std::vector<Reader> readers_;  // that wait to be drawn
    std::vector<size_t> played_;  // for each strip, how many of them it has
    SkPictureRecorder recorder_, layer_;
    KnownBounds drawn_, contents_;  // of recorder_ and layer_
    std::vector<Clip> clips_;
    std::vector<Level> levels_;
    std::vector<std::shared_ptr<Fade>> fades_;
    std::vector<sk_sp<Soon>> soon_;
    int layers_ = 0;
    bool fresh_;
    bool untouched_;  // the pixels are new, ours alone, and still clear
    bool own_;        // they were at first
    std::vector<char> old_;  // for each strip, whether it still has to be cleared; empty if none has
    std::vector<char> kept_;  // see keep()
    std::vector<ReaderSum> sums_;  // see know()
    ReadPixels *read_ = nullptr;
    bool whole_ = false;  // this is the last time it plays
    SkIRect screen_ = SkIRect::MakeWH(surface_->width(), surface_->height());
    SkIRect used_ = SkIRect::MakeEmpty();
    bool in_layers_ = false;  // the recording has layers
    bool alone_ = false;  // something in the layer reads pixels
    bool records_ = false, failed_ = false;  // see flattened()
    struct { std::optional<SkRect> bounds; SkPaint paint; uint32_t flags = 0; bool needs_all = false, backdrop = false; SkIRect clip = SkIRect::MakeEmpty(); bool in_rect = false; } outer_;  // `clip`: before it began, and whether that is all of it
    const Level *closing_ = nullptr;
};

// ------------------------------------------------------------------ frame
Frame::Frame(sk_sp<SkSurface> s, bool fresh) : canvas_(std::make_unique<FrameCanvas>(std::move(s), fresh)) {}
static std::atomic<uint64_t> begun{1};
std::unique_ptr<Frame> Frame::make(sk_sp<SkSurface> s, bool fresh) {
    begun++;
    trim_kept_layers();
    trim_decoded_images();
    return s ? std::unique_ptr<Frame>(new Frame(std::move(s), fresh)) : nullptr;
}
std::shared_ptr<void> trace_frame(int width, int height) {
    if (Trace::limit() < 0) return nullptr;
    auto t = std::make_shared<Trace>();
    t->begin("frame, %d x %d", width, height);
    return t;
}
uint64_t frames_begun() { return begun; }
void Frame::keep(std::vector<char> strips) { canvas_->keep(std::move(strips)); }
void Frame::know(std::vector<ReaderSum> sums, ReadPixels *pixels) { canvas_->know(std::move(sums), pixels); }
const std::vector<char> &Frame::kept() const { return canvas_->kept(); }
void Frame::flush() { drawn_ = 0; if (canvas_) canvas_->flush(); }
void Frame::count() { if (canvas_ && ++drawn_ > 50000) flush(); }
// Passes everything on, and counts layers.
struct Frame::Recording {
    struct Canvas final : SkNWayCanvas {
        using SkNWayCanvas::SkNWayCanvas;
        int layers = 0;
        std::vector<bool> levels;
        void willSave() override { levels.push_back(false); SkNWayCanvas::willSave(); }
        SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override { levels.push_back(true); layers++; return SkNWayCanvas::getSaveLayerStrategy(rec); }
        void willRestore() override { layers -= levels.back(); levels.pop_back(); SkNWayCanvas::willRestore(); }
    } canvas;
    SkPictureRecorder recorder;
    Recording(int w, int h) : canvas(w, h) { canvas.addCanvas(recorder.beginRecording(SkRect::MakeIWH(w, h))); }
};
Frame::Frame() = default;
Frame::~Frame() = default;
SkCanvas *Frame::canvas() const { return recording_ ? &recording_->canvas : (SkCanvas *)canvas_.get(); }
std::unique_ptr<Frame> Frame::make_recording(int width, int height) {
    auto f = std::unique_ptr<Frame>(new Frame);
    f->recording_ = std::make_unique<Recording>(width, height);
    return f;
}
sk_sp<SkDrawable> Frame::finish_recording() {
    recording_->canvas.removeAll();
    return recording_->recorder.finishRecordingAsDrawable();
}

// The thread that draws recorded frames, one after the other
namespace {
class Later {
public:
    static Later &shared() { static Later &l = *new Later; return l; }
    void add(std::function<void()> job) {
        std::lock_guard<std::mutex> hold(lock_);
        if (!runs_) std::thread([this] { run(); }).detach();
        runs_ = true;
        jobs_.push_back(std::move(job));
        changed_.notify_all();
    }
    void wait() {
        if (on_it) return;
        std::vector<std::function<void()>> old;  // freed here, where whatever they hold was made
        std::unique_lock<std::mutex> hold(lock_);
        changed_.wait(hold, [&] { return jobs_.empty(); });
        old.swap(done_);
    }
    static thread_local bool on_it;

private:
    void run() {
        on_it = true;
        std::unique_lock<std::mutex> hold(lock_);
        for (;;) {
            changed_.wait(hold, [&] { return !jobs_.empty(); });
            auto &job = jobs_.front();  // stays at its place while others are added
            hold.unlock();
            job();
            hold.lock();
            done_.push_back(std::move(job));
            jobs_.pop_front();
            changed_.notify_all();
        }
    }
    std::mutex lock_;
    std::condition_variable changed_;
    std::deque<std::function<void()>> jobs_;
    std::vector<std::function<void()>> done_;
    bool runs_ = false;
};
thread_local bool Later::on_it = false;

// What the buffers of a screen hold. A strip in which a frame draws just the same as the frame before it, or as the one that was
// drawn in the same buffer last, keeps its pixels.
class Buffers {
public:
    static Buffers &shared() { static Buffers &b = *new Buffers; return b; }
    void stay(const void *pixels, uint64_t life) {
        std::lock_guard<std::mutex> hold(lock_);
        auto b = std::find_if(all_.begin(), all_.end(), [&](const Buffer &b) { return b.pixels == pixels; });
        if (b != all_.end() && b->life == life) return;
        if (b != all_.end()) all_.erase(b);
        if (!life) return;
        if (all_.size() >= 8) all_.erase(all_.begin());
        all_.push_back({pixels, life, {}, 0, 0, {}});
    }
    // Draws a frame. False if this memory isn't known.
    bool draw(const sk_sp<SkSurface> &surface, SkDrawable *calls) {
        SkPixmap to;
        if (!surface->peekPixels(&to) || to.info().bytesPerPixel() != 4) return false;
        std::unique_lock<std::mutex> hold(lock_);
        auto b = std::find_if(all_.begin(), all_.end(), [&](const Buffer &b) { return b.pixels == to.addr(); });
        if (b == all_.end()) return false;
        const uint64_t life = b->life;
        const auto fits = [&](const Buffer &b) { return b.size == to.dimensions() && b.stride == to.rowBytes() && !b.sums.empty(); };
        const std::vector<uint64_t> here = fits(*b) ? b->sums : std::vector<uint64_t>();
        // Only right after it was drawn is its memory sure to be there still
        const auto l = std::find_if(all_.begin(), all_.end(), [&](const Buffer &b) { return b.frame == last_ && last_; });
        const std::vector<uint64_t> before = l != all_.end() && l != b && fits(*l) ? l->sums : std::vector<uint64_t>();
        const auto *from = before.empty() ? nullptr : (const char *)l->pixels;
        b->sums.clear();
        last_ = 0;
        hold.unlock();

        const int strips = (to.height() + FrameCanvas::kStrip - 1) / FrameCanvas::kStrip;
        std::vector<uint64_t> sums;
        std::vector<ReaderSum> readers;
        std::vector<char> keep((size_t)strips);
        {
            TRACE(trace, "what changed");
            sums = strip_sums(calls, to.dimensions(), FrameCanvas::kStrip, &readers);
            int same = 0;
            for (size_t i = 0; i < keep.size(); i++) same += 0 != (keep[i] = !here.empty() && here[i] == sums[i] ? 1 : !before.empty() && before[i] == sums[i] ? 2 : 0);
            if (!same) keep.clear();
            if (trace.on()) trace.note((" in " + std::to_string(strips - same) + " of " + std::to_string(strips) + " strips").c_str());
        }
        const uint64_t moved = g_moved_pictures;
        auto frame = Frame::make(surface, keep.empty());
        if (!keep.empty()) frame->keep(keep);
        read_.begin();
        frame->know(std::move(readers), &read_);
        calls->draw(frame->canvas());
        frame->flush();
        read_.end(g_moved_pictures == moved);
        const std::vector<char> &kept = frame->kept();
        std::vector<int> copies;
        for (size_t i = 0; i < kept.size(); i++) if (kept[i] == 2) copies.push_back((int)i);
        if (!copies.empty()) {
            TRACE(trace, "copy %d strips", (int)copies.size());
            in_parallel((int)copies.size(), [&](int i) {
                const size_t top = (size_t)copies[(size_t)i] * FrameCanvas::kStrip, rows = std::min((size_t)FrameCanvas::kStrip, (size_t)to.height() - top);
                std::memcpy((char *)to.writable_addr() + top * to.rowBytes(), from + top * to.rowBytes(), rows * to.rowBytes());
            });
        }
        hold.lock();
        b = std::find_if(all_.begin(), all_.end(), [&](const Buffer &b) { return b.pixels == to.addr() && b.life == life; });
        // Pictures that are only near their places are drawn again, though nothing changes.
        if (g_moved_pictures != moved) for (size_t i = 0; i < sums.size(); i++) if (kept.empty() || !kept[i]) sums[i] = 0;
        if (b != all_.end()) b->sums = std::move(sums), b->size = to.dimensions(), b->stride = to.rowBytes(), last_ = b->frame = ++count_;
        return true;
    }

private:
    struct Buffer { const void *pixels; uint64_t life; SkISize size; size_t stride; uint64_t frame; std::vector<uint64_t> sums; };
    std::mutex lock_;
    std::vector<Buffer> all_;
    ReadPixels read_;
    uint64_t count_ = 0, last_ = 0;  // frames; the one that was drawn last, if it is complete
};
}  // namespace
void sr_pixels_stay(const void *pixels, uint64_t life) { Buffers::shared().stay(pixels, life); }
void draw_later(sk_sp<SkSurface> surface, sk_sp<SkDrawable> calls, bool fresh, std::shared_ptr<bool> moved, SrDone done, void *user) {
    Later::shared().add([=] {
        {
            auto trace = trace_frame(surface->width(), surface->height());
            const uint64_t before = g_moved_pictures;
            if (!fresh || !Buffers::shared().draw(surface, calls.get())) {
                auto frame = Frame::make(surface, fresh);
                calls->draw(frame->canvas());
                frame->flush();
            }
            if (moved) *moved = g_moved_pictures != before;
        }
        if (done) done(user);
    });
}
void sr_drawing_wait(void) { Later::shared().wait(); }
bool Frame::rejects(const SkRect &r) const {
    if (recording_) return recording_->canvas.layers == 0 && recording_->canvas.quickReject(r);
    return !canvas_->in_layer() && canvas_->quickReject(r);
}
