// Xcode can store PNGs in a form of Apple's own: a CgBI chunk in front, pixels as premultiplied BGRA, and compressed data without zlib's
// header. iOS reads them, and some projects contain them. This turns one into an ordinary PNG.
#include "internal.h"
#include <cstring>
#include <zlib.h>

static uint32_t number(const uint8_t *p) { return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]; }
static void put(std::vector<uint8_t> &out, uint32_t v) { for (int s = 24; s >= 0; s -= 8) out.push_back((uint8_t)(v >> s)); }
static void chunk(std::vector<uint8_t> &out, const char *type, const uint8_t *data, size_t length) {
    put(out, (uint32_t)length);
    const size_t from = out.size();
    out.insert(out.end(), type, type + 4);
    out.insert(out.end(), data, data + length);
    put(out, (uint32_t)crc32(0, out.data() + from, (uInt)(length + 4)));
}

std::vector<uint8_t> plain_png(const void *data, size_t length) {
    const auto *b = (const uint8_t *)data;
    if (length < 57 || std::memcmp(b, "\x89PNG\r\n\x1a\n", 8) || std::memcmp(b + 12, "CgBI", 4)) return {};
    const uint8_t *head = nullptr;
    std::vector<uint8_t> out(b, b + 8), packed;
    bool ended = false;
    for (size_t at = 8; !ended && at + 12 <= length;) {
        const size_t size = number(b + at);
        const uint8_t *type = b + at + 4, *body = type + 4;
        if (size > length - at - 12) break;
        const auto is = [type](const char *name) { return !std::memcmp(type, name, 4); };
        if (is("IHDR") && size == 13) head = body;
        if (is("IDAT")) packed.insert(packed.end(), body, body + size);
        else if (is("IEND")) ended = true;
        else if (head && packed.empty() && !is("iDOT")) chunk(out, (const char *)type, body, size);
        at += size + 12;
    }
    if (!head || packed.empty()) return {};
    const size_t width = number(head), height = number(head + 4);
    const int depth = head[8], kind = head[9], channels = kind == 2 ? 3 : kind == 6 ? 4 : kind == 4 ? 2 : 1;
    if (!width || !height || width > 30000 || height > 30000 || head[12]) return {};  // interlaced ones haven't been seen
    const size_t row = (width * channels * depth + 7) / 8, step = std::max<size_t>(1, channels * depth / 8);
    std::vector<uint8_t> raw((row + 1) * height);
    z_stream z{};
    if (inflateInit2(&z, -15) != Z_OK) return {};
    z.next_in = packed.data(), z.avail_in = (uInt)packed.size();
    z.next_out = raw.data(), z.avail_out = (uInt)raw.size();
    const int r = inflate(&z, Z_FINISH);
    inflateEnd(&z);
    if (r != Z_STREAM_END && r != Z_OK && r != Z_BUF_ERROR) return {};
    if (depth == 8 && (kind == 2 || kind == 6)) {
        const std::vector<uint8_t> none(row, 0);
        // Undo the filters first, because what is premultiplied can only be divided as whole pixels.
        for (size_t y = 0; y < height; y++) {
            uint8_t *line = raw.data() + y * (row + 1) + 1;
            const uint8_t *up = y ? line - row - 1 : none.data();
            const int filter = line[-1];
            for (size_t x = 0; x < row; x++) {
                const int a = x >= step ? line[x - step] : 0, c = up[x], d = x >= step ? up[x - step] : 0;
                int add = 0;
                if (filter == 1) add = a;
                else if (filter == 2) add = c;
                else if (filter == 3) add = (a + c) / 2;
                else if (filter == 4) {
                    const int p = a + c - d, pa = std::abs(p - a), pc = std::abs(p - c), pd = std::abs(p - d);
                    add = pa <= pc && pa <= pd ? a : pc <= pd ? c : d;
                }
                line[x] = (uint8_t)(line[x] + add);
            }
            line[-1] = 0;
        }
        for (size_t y = 0; y < height; y++) {
            uint8_t *p = raw.data() + y * (row + 1) + 1;
            for (size_t x = 0; x < width; x++, p += channels) {
                std::swap(p[0], p[2]);
                if (kind == 6 && p[3] && p[3] < 255) for (int i = 0; i < 3; i++) p[i] = (uint8_t)std::min(255, (p[i] * 255 + p[3] / 2) / p[3]);
            }
        }
    }
    uLongf size = compressBound((uLong)raw.size());
    std::vector<uint8_t> again(size);
    if (compress2(again.data(), &size, raw.data(), (uLong)raw.size(), 1) != Z_OK) return {};
    chunk(out, "IDAT", again.data(), size);
    chunk(out, "IEND", nullptr, 0);
    return out;
}
