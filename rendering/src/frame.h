// Draws a frame on several cores. What is drawn is recorded, and then played in strips that each write their own rows of the
// same pixels. Glass, materials and other things that read what is behind them split the recording: everything before them is
// drawn first, then they are drawn with all pixels in reach.
#pragma once
#include "internal.h"
#include "include/core/SkDrawable.h"
#include "src/core/SkRTree.h"

class FrameCanvas;
struct Frame {
    // Draws into `surface`, whose own canvas must have no clip or matrix.
    // `fresh` promises that the first thing drawn covers all of it.
    static std::unique_ptr<Frame> make(sk_sp<SkSurface> surface, bool fresh = false);
    // Only records, to be drawn on a frame later, maybe on another thread.
    static std::unique_ptr<Frame> make_recording(int width, int height);
    sk_sp<SkDrawable> finish_recording();
    bool records() const { return recording_ != nullptr; }
    ~Frame();
    SkCanvas *canvas() const;
    // For the next flush: strips of rows that have their final pixels, and those that still did after it.
    void keep(std::vector<char> strips);
    const std::vector<char> &kept() const;
    // Also for the next flush: what is known of the things that read pixels. The store must stay until then.
    void know(std::vector<struct ReaderSum>, class ReadPixels *);
    void flush();  // until then the pixels are old
    void count();  // call it for each thing drawn, so that a recording nobody looks at doesn't grow forever
    // Whether a rect, in the canvas's coordinates, is surely out of sight. In a layer, a blur may still bring it back.
    bool rejects(const SkRect &) const;
private:
    Frame(sk_sp<SkSurface>, bool fresh);
    std::unique_ptr<FrameCanvas> canvas_;
    struct Recording;
    std::unique_ptr<Recording> recording_;
    Frame();
    int drawn_ = 0;
};

// Draws a recorded frame on a thread that does only that. sr_drawing_wait waits for it. `moved`: whether pictures were drawn only
// near their places, known after that.
void draw_later(sk_sp<SkSurface>, sk_sp<SkDrawable> calls, bool fresh, std::shared_ptr<bool> moved, SrDone, void *user);

// Counts frames, to tell what is drawn again right away from what comes back later.
uint64_t frames_begun();
// Times a frame for SIMRENDER_TRACE until it is let go.
std::shared_ptr<void> trace_frame(int width, int height);
// Remembers where the contents of a recording are.
struct KnownBounds final : SkBBHFactory {
    struct Tree final : SkRTree {
        std::shared_ptr<SkRect> all;
        std::shared_ptr<std::vector<SkRect>> each;
        void insert(const SkRect r[], const Metadata m[], int count) override {
            // The bounds of a save or a clip are those of all that is drawn in it.
            if (each) for (int i = 0; i < count; i++) if (m[i].isDraw && !r[i].isEmpty()) each->push_back(r[i]);
            insert(r, count);
        }
        void insert(const SkRect r[], int count) override {
            for (int i = 0; i < count; i++) all->join(r[i]);
            SkRTree::insert(r, count);
        }
    };
    std::shared_ptr<SkRect> all = std::make_shared<SkRect>(SkRect::MakeEmpty());
    mutable std::shared_ptr<std::vector<SkRect>> each;  // of the newest recording, if `list`
    bool list = false;
    sk_sp<SkBBoxHierarchy> operator()() const override {
        auto t = sk_make_sp<Tree>();
        if (list) t->each = each = std::make_shared<std::vector<SkRect>>();
        t->all = all;
        *all = SkRect::MakeEmpty();
        return t;
    }
};

// Draws something that reads the pixels behind it, on a frame's canvas or in a recording. It reads and draws only in `area`,
// which counts in the canvas's coordinates.
constexpr SkRect kAnywhere = {-1e6f, -1e6f, 1e6f, 1e6f};
// `key`: a number for what it draws, the same at any place. 0 if that can't be told, which keeps pictures of it from being reused.
// What a material comes to where nothing is behind it
struct Plain { SkRect area; SkColor4f color; };
struct LiveDrawable final : SkDrawable {
    std::function<void(SkCanvas *)> draw;
    // `whole`: also what is outside the clip. `area` reaches kMore past the clip there, so that a picture of it still fits when
    // the clip's edge, in whole pixels, lies a little further out.
    static constexpr float kMore = 3;
    SkRect area, whole;
    SkRect tight = SkRect::MakeEmpty();  // if it reads and draws in no pixel that this doesn't touch
    uint64_t key = 0;
    std::optional<Plain> plain;
    const void *cache = nullptr;  // what it keeps between frames. Two with the same are never drawn at the same time.
    const char *getTypeName() const override { return "SrLive"; }
    SkRect onGetBounds() override { return area; }
    void onDraw(SkCanvas *c) override { draw(c); }
};
uint64_t live_key(std::initializer_list<double> numbers, uint64_t more = 1);
void draw_reading(SkCanvas *, const SkRect &area, std::function<void(SkCanvas *)>, uint64_t key = 0, const void *cache = nullptr, const SkRect &tight = SkRect::MakeEmpty(), std::optional<Plain> plain = {});
// Draws a recording into a layer of a frame's canvas. What is outside the clip stays, since a blur can bring it into sight.
void draw_whole(SkCanvas *, sk_sp<SkPicture>);
// Calls `work` with 0 ..< count, on several cores where it can.
// For one large buffer: 1 asks for it as it is, and 2 is the answer that it still has old contents.
inline thread_local int g_old_contents = 0;
void in_parallel(int count, const std::function<void(int)> &work);
// For something that reads pixels and draws over them, while it draws on the canvas it was given: whether the clip leaves
// all of `r`, so that it can write there itself.
bool clip_leaves(SkCanvas *, const SkIRect &r);
// Draws a finished picture at a place in pixels, through the clip, on several cores where it can.
// Where the screen lies in the canvas's own pixels.
SkIRect screen_on(const SkCanvas *);
// Of an area that is far larger than the screen, the part on the screen with some room around it. Blurs have a limit for their size.
SkRect part_on_screen(const SkCanvas *, const SkRect &area);
void draw_clipped(SkCanvas *, const SkImage *, SkIPoint, const SkPaint * = nullptr);
