// HEIC and AVIF pictures, read by libheif if it is installed.
#pragma once
#include "include/core/SkBitmap.h"

#include <cstddef>
#include <memory>

class HeifFile {
public:
    static bool is_heif(const void *data, size_t length);
    static std::unique_ptr<HeifFile> open(const void *data, size_t length);  // copies the data
    ~HeifFile();
    int width = 0, height = 0;  // as stored
    int orientation = 1;        // Exif, 1 to 8
    bool alpha = false, avif = false;
    bool decode(SkBitmap &) const;  // sRGB, premultiplied

private:
    HeifFile() = default;
    std::unique_ptr<uint8_t[]> data;
    struct heif_context *context = nullptr;
    struct heif_image_handle *image = nullptr;
    int left = 0, top = 0;  // where the picture starts in the stored pixels, which can be padded
    bool turned = false;    // cropped after turning, so libheif does both
};
