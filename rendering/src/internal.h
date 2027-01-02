// Shared internals. Not installed.
#pragma once
#include "simrender.h"

#include "include/core/SkCanvas.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkColorSpace.h"
#include "include/core/SkData.h"
#include "include/core/SkFont.h"
#include "include/core/SkImage.h"
#include "include/core/SkM44.h"
#include "include/core/SkMatrix.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPathBuilder.h"
#include "include/core/SkPathEffect.h"
#include "include/core/SkPicture.h"
#include "include/core/SkPictureRecorder.h"
#include "include/core/SkShader.h"
#include "include/core/SkSurface.h"
#include "include/core/SkSurfaceProps.h"
#include "include/core/SkTypeface.h"

#include <atomic>
#include <map>
#include <string>
#include <cmath>
#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

// Base of every handle. It must be the first base, so that a handle's address
// is also its SrObject's address (sr_retain takes void *).
struct SrObject {
    mutable std::atomic<int> refs{1};
    virtual ~SrObject() = default;
};

template <typename T> T *retained(const T *o) {
    if (o) o->refs.fetch_add(1, std::memory_order_relaxed);
    return const_cast<T *>(o);
}
inline void released(const SrObject *o) {
    if (o && o->refs.fetch_sub(1, std::memory_order_acq_rel) == 1) delete o;
}

// Owning reference.
template <typename T> class Ref {
public:
    Ref() = default;
    explicit Ref(const T *p) : p_(retained(p)) {}
    Ref(const Ref &o) : p_(retained(o.p_)) {}
    Ref(Ref &&o) noexcept : p_(o.p_) { o.p_ = nullptr; }
    ~Ref() { released(p_); }
    Ref &operator=(Ref o) noexcept { std::swap(p_, o.p_); return *this; }
    static Ref adopt(T *p) { Ref r; r.p_ = p; return r; }
    T *get() const { return p_; }
    T *operator->() const { return p_; }
    explicit operator bool() const { return p_ != nullptr; }
private:
    T *p_ = nullptr;
};

// Skia fills a curve as a few straight lines, which can be a third of a pixel
// off. Arcs become cubics here and cubics are cut into shorter ones, which gives
// each its own lines.
SkPath for_filling(const SkPath &);
struct SrPath : SrObject {
    SkPathBuilder b;
    SkPath path(bool even_odd = false) const {
        SkPathBuilder copy = b;
        copy.setFillType(even_odd ? SkPathFillType::kEvenOdd : SkPathFillType::kWinding);
        return copy.detach();
    }
    SkPath drawn(bool even_odd = false) const { return for_filling(path(even_odd)); }  // for canvases only
};
// An image whose pixels may still be worked out on another core. Whoever wants the pixels waits for them, or works them out if
// nobody has begun. Its size is known from the start.
class SoonImage {
public:
    struct Work {
        std::function<void()> run;
        std::atomic<int> state = 0;  // 1: begun, 2: done
        void finish() {
            if (int none = 0; state.compare_exchange_strong(none, 1)) run(), run = nullptr, state = 2, state.notify_all();
            else while (state != 2) state.wait(1);
        }
    };
    SoonImage &operator=(sk_sp<SkImage> i) { image_ = std::move(i), work_ = nullptr; return *this; }
    void set(sk_sp<SkImage> i, std::shared_ptr<Work> work) { image_ = std::move(i), work_ = std::move(work); }
    const sk_sp<SkImage> &ready() const { if (work_) work_->finish(); return image_; }
    const SkImage *size() const { return image_.get(); }  // without its pixels
    SkImage *get() const { return ready().get(); }
    SkImage *operator->() const { return get(); }
    operator const sk_sp<SkImage> &() const { return ready(); }
    explicit operator bool() const { return (bool)image_; }

private:
    sk_sp<SkImage> image_;
    std::shared_ptr<Work> work_;
};
struct SrImage : SrObject {
    SoonImage image;
    double scale = 1;
};
struct SrPicture : SrObject {
    sk_sp<SkPicture> picture;
    sk_sp<SkDrawable> live;  // the same, for a recording with glass, which has to see the pixels it ends up on
    bool erases = false;    // clears or replaces pixels: a layer shows it through a buffer, so that what is behind the layer stays
    void draw(SkCanvas *canvas) const { if (live) canvas->drawDrawable(live.get()); else canvas->drawPicture(picture); }
};

struct SrFont : SrObject {
    int face = -1;  // index in the font registry
    sk_sp<SkTypeface> typeface;
    std::string family, asked;  // `asked`: the name an app used for a font that has a stand-in
    double size = 0, weight = 400;
    bool italic = false;
    double draw_scale = 1;  // glyph size relative to `size`
    double tracking = 0, digit_tracking = 0;  // points added per character to match iOS widths
    double equal_digits = 0;  // width of every digit, or 0 for the font's own widths
    double own_digit_tracking = 0;  // digit_tracking before the digits became equal
    std::map<std::string, int> features;  // of OpenType, without "tnum", which is equal_digits
    mutable std::map<uint16_t, double> shaped;  // widths of letters with the features. Under text_mutex()
    SrFontMetrics metrics{};
    SkFont skfont() const;
};

// Everything that touches the font registry or SkParagraph takes this lock.
std::recursive_mutex &text_mutex();
uint64_t font_changes();  // counts new fonts and languages, after which a text can look different. Under text_mutex()

inline SkColor4f sk(SrColor c) { return {(float)c.r, (float)c.g, (float)c.b, (float)c.a}; }
inline SkPoint sk(SrPoint p) { return {(float)p.x, (float)p.y}; }
inline SkRect sk(SrRect r) {
    return SkRect::MakeXYWH((float)r.origin.x, (float)r.origin.y, (float)r.size.width, (float)r.size.height).makeSorted();
}
inline SkMatrix sk(SrAffine t) {
    return SkMatrix::MakeAll((float)t.a, (float)t.c, (float)t.tx, (float)t.b, (float)t.d, (float)t.ty, 0, 0, 1);
}
inline SrRect sr(const SkRect &r) { return {{r.x(), r.y()}, {r.width(), r.height()}}; }

void set_blend(SkPaint &, int mode);
/// Puts what is behind through a 4 x 5 matrix, as much as the drawing covers it.
sk_sp<SkBlender> behind_blender(const double *matrix);
bool is_glass_blend(int mode);
int which_glass_blend(const SkBlender *);  // in kGlassBlends, or -1
constexpr int kGlassBlendCount = 28;
extern const float kGlassBlends[kGlassBlendCount][5];
SkSamplingOptions sampling(int filter);
// Draws a whole image. Keeps a scaled copy of images that are drawn at the same size again. `in_pixels` says that the canvas's
// matrix leads to real pixels even though it is recording.
extern thread_local bool g_exact_pictures;  // pictures get their exact places right away
extern std::atomic<uint64_t> g_moved_pictures;  // see sr_moved_picture_count
// `screen` is the part of a recording canvas that will be seen, if the canvas itself doesn't end there.
inline constexpr const char *kPiecesBegin = "SrPieces", *kPiecesEnd = "SrPiecesEnd";  // notes in a recording around the pieces of one image
void draw_pixels(SkCanvas *, const SkImage *, const SkPaint *, bool opaque = false);  // at 0, 0, in whole pixels. `opaque`: all but the edges is
void draw_image(SkCanvas *, const SkImage *, const SkRect &, const SkSamplingOptions &, const SkPaint &, bool in_pixels = false, const SkIRect *screen = nullptr);
// A picture whose rows need only two rows of its own each, straight into pixels; false if it is another kind (draw_rows.cpp).
bool draw_rows(SkCanvas *, const SkImage *, const SkRect &from, const SkRect &to, const SkSamplingOptions &, const SkPaint &);
// Mixes pixels with those from before: before * (1 - share) + now * share.
void mix_into(uint32_t *now, const uint32_t *before, int count, float share);
// The part `src` of an image, in `r`. Past the edges of the part it goes on into the image, as a layer's contentsRect does.
void draw_image_part(SkCanvas *, const SkImage *, const SkRect &src, const SkRect &r, const SkSamplingOptions &, const SkPaint &, bool in_pixels = false, const SkIRect *screen = nullptr);
inline thread_local bool in_draw_image = false;  // what comes to the canvas now is from draw_image or draw_kept_gradient itself
bool is_large_gradient(const SkPaint &, const SkRect &pixels);
bool draw_kept_gradient(SkCanvas *, const SkRect &, const SkPaint &, const SkIRect &screen);  // false if it has to be drawn as usual
sk_sp<SkColorFilter> tint_filter(SkColor4f);
sk_sp<SkColorFilter> matrix_filter(const double *matrix20);
sk_sp<SkSurface> make_surface(int w, int h);
sk_sp<SkSurface> surface_on(void *pixels, int w, int h, int64_t bytes_per_row);  // the same on somebody else's memory
std::vector<uint8_t> plain_png(const void *data, size_t length);  // from Apple's own kind of PNG, else empty
std::unique_ptr<class SkCodec> open_codec(const void *data, size_t length);  // PNG, JPEG or WebP
SrImage *wrap_image(sk_sp<SkImage>, double scale);
bool encode_image(SkImage *, double jpeg_quality, SrDataWriter, void *user);

// Appends a rect with `radius` on the masked corners.
void add_corner_rect(SkPathBuilder &, const SkRect &, double radius, uint32_t mask, int curve);
void configure_stroke(SkPaint &, double width, int cap, int join, double miter);
sk_sp<SkPathEffect> dash_effect(const double *lengths, int count, double phase);
sk_sp<SkShader> gradient_shader(int type, const SrColor *, const double *locations, int count, SkPoint p0, double r0,
                                SkPoint p1, double r1, uint32_t options, const SkMatrix *local = nullptr);
// Draws part of an image with fixed-size edges. `caps` is l, t, r, b in points.
void draw_nine(SkCanvas *, const SkImage *, const SkRect &src, const double caps[4], double scale, const SkRect &dst,
               const SkSamplingOptions &, const SkPaint &, bool tiled = false, bool in_pixels = false);
// What is on the canvas inside `area`, through a material. The caller clips.
// `turns`: the filter may work on a rotated picture as it is, which needs the same scale in all directions.
sk_sp<SkImageFilter> soft_shadow(SkVector offset, float sigma, SkColor4f color, bool turns);  // under the picture
sk_sp<SkImageFilter> soft_blur(float sigma, bool turns, sk_sp<SkImageFilter> input = nullptr);
// As wide as the mask's alpha says, stretched over `bounds`; no mask: the same everywhere. `behind`: for a backdrop, with a mirror at its edges.
sk_sp<SkImageFilter> variable_blur(float sigma, sk_sp<SkImage> mask, const SkRect &bounds, bool behind, sk_sp<SkImageFilter> input = nullptr);
bool has_variable_blur(const SkImageFilter *);
// What is behind, through a variable_blur if there is one, and then through 4 x 5 color matrices.
bool draw_blurred_backdrop(SkCanvas *, const SkImageFilter *blur, const std::vector<float> &matrices, const SkRect &area, float opacity);
// Content that gets blurrier and fainter from one side of an area to the other. The values are evenly spaced over the first `fade`
// points, with lines between them, and the last ones go on after that. A glow is a second, very wide blur added to it.
struct SoftEdge {
    SkRect area;
    bool towards_bottom;
    float fade, glow = 0;
    std::vector<float> blurs, strengths, glows = {};
    struct Look { float blur, strength, glow; };
    Look at(float distance) const {
        const int last = (int)blurs.size() - 1;
        const float t = fade > 0 ? std::clamp(distance / fade, 0.f, 1.f) * last : last;
        const int i = std::clamp((int)t, 0, std::max(0, last - 1)), next = std::min(i + 1, last);
        auto value = [&](const std::vector<float> &v) { return v.empty() ? 0 : v[i] + (v[next] - v[i]) * (t - i); };
        return {value(blurs), value(strengths), value(glows)};
    }
};
sk_sp<SkImageFilter> soft_edge(SoftEdge);
const SkRect *soft_edge_area(const SkImageFilter *);  // null if it is something else
bool is_variable_blur(const SkImageFilter *);  // one of these, of what is drawn itself
sk_sp<SkImage> variable_applied(const SkImageFilter *, const SkMatrix &, const SkImage *, SkIPoint at, SkIRect seen, SkIPoint *where);
bool is_soft(const SkImageFilter *);  // one of these, with nothing before it
SkIRect soft_beyond(const SkImageFilter *, const SkMatrix &, SkIRect clear);  // the part of a clear area that the shadow around it doesn't reach
std::array<float, 9> soft_numbers(const SkImageFilter *);  // all there is to know about it
bool casts_shadow(const SkImageFilter *);  // a soft_shadow, which leaves the picture itself as it is
// The same filter for a picture at `at`, with the blur done. Draw a rect with it, without a matrix. `seen`: what may be asked for.
uint64_t shader_key(const SkImageFilter *);  // of one of these: the same for the same function, numbers and place
bool is_shader(const SkImageFilter *);  // one of SwiftUI's shader effects, on what is drawn itself
sk_sp<SkImage> shader_applied(const SkImageFilter *, const SkMatrix &, const SkImage *, SkIPoint at, SkIRect seen, SkIPoint *where);
sk_sp<SkImageFilter> soft_prepared(const SkImageFilter *, const SkMatrix &, sk_sp<SkImage>, SkIPoint at, SkIRect seen, bool once = false);  // `once`: for one frame
SkIRect soft_reach(const SkImageFilter *, const SkMatrix &, SkIRect content);  // where the result of soft_prepared can be
// Draws a part of what soft_prepared made over what is there. False if it has to be drawn as a filter.
bool draw_prepared(SkCanvas *, const SkImageFilter *, SkIRect, const SkPaint &);
sk_sp<SkImageFilter> shader_filter(SrShader *, SrShaderEffect, const SkRect &bounds, SkSize reach);  // null if the function has other parameters
void shader_filter_add(SkImageFilter *, const SkRect &content);  // only for one that shader_filter made, before it is used
sk_sp<SkImageFilter> shader_style(SrShader *, const SkRect &bounds);
void draw_material(SkCanvas *, const SrMaterial &, const SkRect &area, float opacity);
SkColor4f plain_material(const SrMaterial &, float opacity);  // its color with nothing behind it
void draw_text(SkCanvas *, const SrTextLayout *, SkPoint origin, float alpha);
SkCanvas *context_canvas(SrContext *);
const struct Frame *context_frame(SrContext *);  // if its canvas is a frame's
// Inside a group: runs `draw` once the group's own pixels exist. Else false.
bool context_draw_live(SrContext *, std::function<void(SkCanvas *)> draw);
bool context_waits(SrContext *);
