// Draws a frame on several cores. What is drawn is recorded, and then played in strips that each write their own rows of the
// same pixels. Glass, materials and other things that read what is behind them split the recording: everything before them is
// drawn first, then they are drawn with all pixels in reach.
#pragma once
#include "internal.h"
#include "src/core/SkRTree.h"

class FrameCanvas;
struct Frame {
    // Draws into `surface`, whose own canvas must have no clip or matrix.
    // `fresh` promises that the first thing drawn covers all of it.
    static std::unique_ptr<Frame> make(sk_sp<SkSurface> surface, bool fresh = false);
    ~Frame();
    SkCanvas *canvas() const;
    void flush();  // until then the pixels are old
    void count();  // call it for each thing drawn, so that a recording nobody looks at doesn't grow forever
    // Whether a rect, in the canvas's coordinates, is surely out of sight. In a layer, a blur may still bring it back.
    bool rejects(const SkRect &) const;
private:
    Frame(sk_sp<SkSurface>, bool fresh);
    std::unique_ptr<FrameCanvas> canvas_;
    int drawn_ = 0;
};

// Counts frames, to tell what is drawn again right away from what comes back later.
uint64_t frames_begun();
// Times a frame for SIMRENDER_TRACE until it is let go.
std::shared_ptr<void> trace_frame(int width, int height);
// Remembers where the contents of a recording are.
struct KnownBounds final : SkBBHFactory {
    struct Tree final : SkRTree {
        std::shared_ptr<SkRect> all;
        void insert(const SkRect r[], int count) override {
            for (int i = 0; i < count; i++) all->join(r[i]);
            SkRTree::insert(r, count);
        }
    };
    std::shared_ptr<SkRect> all = std::make_shared<SkRect>(SkRect::MakeEmpty());
    sk_sp<SkBBoxHierarchy> operator()() const override {
        auto t = sk_make_sp<Tree>();
        t->all = all;
        *all = SkRect::MakeEmpty();
        return t;
    }
};

// Draws something that reads the pixels behind it, on a frame's canvas or in a recording. It reads and draws only in `area`,
// which counts in the canvas's coordinates.
constexpr SkRect kAnywhere = {-1e6f, -1e6f, 1e6f, 1e6f};
void draw_reading(SkCanvas *, const SkRect &area, std::function<void(SkCanvas *)>);
// Draws a recording into a layer of a frame's canvas. What is outside the clip stays, since a blur can bring it into sight.
void draw_whole(SkCanvas *, sk_sp<SkPicture>);
// Calls `work` with 0 ..< count, on several cores where it can.
void in_parallel(int count, const std::function<void(int)> &work);
