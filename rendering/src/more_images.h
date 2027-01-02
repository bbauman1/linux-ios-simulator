// Image files that Skia doesn't read here: animated PNG, TIFF, BMP, Targa, Photoshop and Windows icons.
#pragma once
#include "internal.h"
#include "include/core/SkBitmap.h"

#include <memory>
#include <vector>

struct Frames {
    virtual ~Frames() = default;
    SrImageFormat format = SR_IMAGE_UNKNOWN;
    int loops = -1, orientation = 1;
    bool complete = true;
    struct Frame { int w, h; double seconds; bool alpha; };
    std::vector<Frame> all;  // at least one
    virtual bool decode(int frame, SkBitmap &) = 0;  // into 8-bit RGBA, premultiplied, of the frame's size
};
// Nothing for other files, also for a PNG that doesn't move.
std::unique_ptr<Frames> open_frames(const void *data, size_t length);
