// The finished pictures of layers that hold something slow, kept from frame to frame. A page that only slides is drawn once and
// then moved.
#pragma once
#include "internal.h"

#include <array>
#include <optional>

// What a recording draws, as a number: the same if it draws the same at another place. `from` is the layer's own origin in
// pixels, which counts as 0 0. Nothing if part of it can't be known. With `seen`, what is drawn outside of it doesn't count.
std::optional<uint64_t> fingerprint(const std::function<void(SkCanvas *)> &draw, SkPoint from, const SkIRect *seen = nullptr, SkIRect *reach = nullptr);
// The same for a layer that is drawn `scale` times as large as its coordinates: the number is the same at another scale.
std::optional<uint64_t> fingerprint_at_any_scale(const std::function<void(SkCanvas *)> &draw, SkPoint from, float scale);

// For each strip of so many rows, a number for all that a frame's recording draws there, in the exact places. If it is the same as
// for another frame, the strip's pixels are too. What can't be known gets a new number each time.
// `readers`: also, for each thing outside of layers that reads pixels and is drawn once, a number for them and what it does with them. The same number
// means the same pixels where it draws.
struct ReaderSum { const void *what; SkIRect area; uint64_t sum; };
std::vector<uint64_t> strip_sums(SkDrawable *calls, SkISize size, int strip, std::vector<ReaderSum> *readers = nullptr);

struct KeptLayer {
    uint64_t what = 0;
    SkPoint from = {0, 0}, last = {0, 0};  // where the layer was for the picture, and in the last frame
    uint64_t frame = 0;
    sk_sp<SkImage> image;
    SkIRect area = SkIRect::MakeEmpty();  // of the image, on the screen, when the layer was at `from`
    float scale = 0, last_scale = 0;  // the same for its scale, if the picture serves others too
    float wide = 0, high = 0;  // for a picture that is tilted: pixels for each point
    bool exact = false;  // drawn while the layer stood still
    // The image's middle, if it is all solid or all clear
    bool looked = false, clear = false;
    SkIRect middle = SkIRect::MakeEmpty();
    // Its shadow or blur, from the image's corner, and what that was made with
    sk_sp<SkImageFilter> soft;
    std::array<float, 11> made = {};
    bool soft_once = false;  // `soft` was made for a single frame
    uint64_t made_in = 0;  // the frame in which `made` changed
};
// The layer with this content, new or from the last frames. Good until the next call.
KeptLayer &kept_layer(uint64_t what);
void trim_kept_layers();
void trim_decoded_images();  // in context.cpp
