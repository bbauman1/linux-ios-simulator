#include "more_images.h"

#include "include/codec/SkCodec.h"
#include "include/core/SkData.h"
#include "include/encode/SkPngEncoder.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <zlib.h>

namespace {
constexpr int64_t kMaxPixels = int64_t(1) << 28;
using Bytes = std::vector<uint8_t>;

SkImageInfo rgba(int w, int h, bool premul = true) { return SkImageInfo::Make(w, h, kRGBA_8888_SkColorType, premul ? kPremul_SkAlphaType : kUnpremul_SkAlphaType, SkColorSpace::MakeSRGB()); }
bool fits(int64_t w, int64_t h) { return w > 0 && h > 0 && w < 1 << 24 && h < 1 << 24 && w * h <= kMaxPixels; }
// Writes straight colours into premultiplied pixels.
void set(SkBitmap &b, int x, int y, int r, int g, int bl, int a) {
    auto *p = (uint8_t *)b.getAddr(x, y);
    const auto times = [a](int v) { return (uint8_t)((v * a + 127) / 255); };
    p[0] = times(r), p[1] = times(g), p[2] = times(bl), p[3] = (uint8_t)a;
}
bool decode_png(const Bytes &file, SkBitmap &out) {
    auto codec = open_codec(file.data(), file.size());
    if (!codec) return false;
    const auto r = codec->getPixels(out.pixmap());
    return r == SkCodec::kSuccess || r == SkCodec::kIncompleteInput || r == SkCodec::kErrorInInput;
}

// ---------------------------------------------------------------- animated PNG (third edition of the PNG specification)
constexpr uint8_t kPng[8] = {0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n'};
uint32_t big(const uint8_t *p) { return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]; }
void put_big(Bytes &o, uint32_t v, int bytes = 4) { while (bytes--) o.push_back((uint8_t)(v >> (bytes * 8))); }
void put_chunk(Bytes &o, const char *type, const uint8_t *data, size_t n) {
    put_big(o, (uint32_t)n);
    const size_t at = o.size();
    o.insert(o.end(), type, type + 4);
    if (n) o.insert(o.end(), data, data + n);
    put_big(o, (uint32_t)crc32(0, o.data() + at, (uInt)(n + 4)));
}
void put_chunk(Bytes &o, const char *type, const Bytes &d) { put_chunk(o, type, d.data(), d.size()); }

struct Apng final : Frames {
    struct Part { int x, y, w, h, disposal, blend; Bytes data; };
    int w = 0, h = 0, shown = -1;
    bool clear = false;  // its pixels can be see-through
    Bytes size, before;  // the header chunk's contents, and the other chunks that come before the pixels
    std::vector<Part> parts;
    SkBitmap canvas, next;

    static std::unique_ptr<Frames> open(const uint8_t *p, size_t n) {
        if (n < 8 + 25 || memcmp(p, kPng, 8) || memcmp(p + 12, "IHDR", 4)) return nullptr;
        auto f = std::make_unique<Apng>();
        f->format = SR_IMAGE_PNG, f->complete = false;
        bool animated = false, pixels = false;
        for (size_t at = 8; at + 8 <= n;) {
            const size_t size = big(p + at), room = n - at - 8;
            const auto is = [&](const char *type) { return !memcmp(p + at + 4, type, 4); };
            const uint8_t *d = p + at + 8;
            const bool whole = size + 4 <= room;
            if (!whole && !is("IDAT") && !is("fdAT")) break;
            if (is("IHDR") && size == 13) f->size.assign(d, d + 13), f->w = (int)big(d), f->h = (int)big(d + 4), f->clear = d[9] == 4 || d[9] == 6;
            else if (is("acTL") && size >= 8) animated = true, f->loops = (int)std::min(big(d + 4), 1u << 30);
            else if (is("fcTL") && size >= 26) {
                Part k{(int)big(d + 12), (int)big(d + 16), (int)big(d + 4), (int)big(d + 8), d[24], d[25], {}};
                if (!fits(k.w, k.h) || k.x < 0 || k.y < 0 || (int64_t)k.x + k.w > f->w || (int64_t)k.y + k.h > f->h) break;
                const int time = d[20] << 8 | d[21], unit = d[22] << 8 | d[23];
                f->parts.push_back(std::move(k));
                f->all.push_back({f->w, f->h, (double)time / (unit ? unit : 100), true});
            } else if (is("IDAT")) {
                // Without a control chunk before it, this picture is only for viewers that show no animation.
                pixels = true;
                if (!animated) return nullptr;
                if (f->parts.size() == 1) f->parts[0].data.insert(f->parts[0].data.end(), d, d + std::min(size, room));
            } else if (is("fdAT") && size >= 4 && room > 4) {
                if (!f->parts.empty()) f->parts.back().data.insert(f->parts.back().data.end(), d + 4, d + std::min(size, room));
            } else if (is("IEND")) { f->complete = true; break; }
            else if (!pixels && !is("acTL")) f->clear |= is("tRNS"), put_chunk(f->before, (const char *)p + at + 4, d, size);
            if (!whole) break;
            at += size + 12;
        }
        while (!f->parts.empty() && f->parts.back().data.empty()) f->parts.pop_back(), f->all.pop_back();
        if (!animated || f->parts.empty() || !fits(f->w, f->h)) return nullptr;
        const Part &first = f->parts[0];
        const bool alpha = f->clear || first.w < f->w || first.h < f->h || std::any_of(f->parts.begin(), f->parts.end(), [](const Part &k) { return k.disposal == 1; });
        for (Frame &k : f->all) k.alpha = alpha;
        return f;
    }
    bool step(int i) {
        const Part &k = parts[(size_t)i];
        SkBitmap own;
        Bytes file(kPng, kPng + 8), header = size;
        for (int b = 0; b < 4; b++) header[(size_t)b] = (uint8_t)(k.w >> (24 - b * 8)), header[(size_t)b + 4] = (uint8_t)(k.h >> (24 - b * 8));
        put_chunk(file, "IHDR", header);
        file.insert(file.end(), before.begin(), before.end());
        put_chunk(file, "IDAT", k.data);
        put_chunk(file, "IEND", nullptr, 0);
        if (!own.tryAllocPixels(rgba(k.w, k.h))) return false;
        own.eraseColor(SK_ColorTRANSPARENT);
        decode_png(file, own);  // a damaged one shows nothing
        memcpy(canvas.getPixels(), next.getPixels(), canvas.computeByteSize());
        for (int y = 0; y < k.h; y++) {
            const auto *from = (const uint8_t *)own.getAddr(0, y);
            auto *to = (uint8_t *)canvas.getAddr(k.x, k.y + y);
            if (k.blend != 1) memcpy(to, from, (size_t)k.w * 4);
            else for (int x = 0; x < k.w * 4; x += 4) {
                const int rest = 255 - from[x + 3];
                for (int c = 0; c < 4; c++) to[x + c] = (uint8_t)(from[x + c] + (to[x + c] * rest + 127) / 255);
            }
        }
        if (k.disposal == 2 && i) return true;  // the next frame starts from what was there before
        memcpy(next.getPixels(), canvas.getPixels(), canvas.computeByteSize());
        if (k.disposal) for (int y = 0; y < k.h; y++) memset(next.getAddr(k.x, k.y + y), 0, (size_t)k.w * 4);
        return true;
    }
    bool decode(int i, SkBitmap &out) override {
        if (canvas.isNull() && (!canvas.tryAllocPixels(rgba(w, h)) || !next.tryAllocPixels(rgba(w, h)))) return false;
        if (shown < 0 || shown > i) shown = -1, next.eraseColor(SK_ColorTRANSPARENT);
        while (shown < i) if (!step(++shown)) { shown = -1; return false; }
        return canvas.readPixels(out.pixmap());
    }
};

// ---------------------------------------------------------------- TIFF (revision 6.0)
struct Tiff final : Frames {
    struct Page {
        int w = 0, h = 0, compression = 1, photometric = -1, samples = 1, planar = 1, predictor = 1, orientation = 1, extra = -1, format = 1, fill = 1;
        int tile_w = 0, tile_h = 0;  // strips are tiles as wide as the page
        std::vector<uint32_t> bits, offsets, counts, colors;
    };
    Bytes data;
    bool swapped = false;  // most significant byte first
    std::vector<Page> pages;

    uint32_t number(size_t at, int bytes) const {
        uint32_t v = 0;
        if (at > data.size() || data.size() - at < (size_t)bytes) return 0;
        for (int i = 0; i < bytes; i++) v |= (uint32_t)data[at + (size_t)i] << 8 * (swapped ? bytes - 1 - i : i);
        return v;
    }
    static std::unique_ptr<Frames> open(const uint8_t *p, size_t n) {
        if (n < 14 || (memcmp(p, "II*\0", 4) && memcmp(p, "MM\0*", 4))) return nullptr;
        auto f = std::make_unique<Tiff>();
        f->format = SR_IMAGE_TIFF, f->data.assign(p, p + n), f->swapped = *p == 'M';
        size_t at = f->number(4, 4);
        while (at && at + 2 <= n && f->pages.size() < 1000) {
            Page k;
            const size_t count = f->number(at, 2);
            if (at + 2 + count * 12 + 4 > n) { f->complete = false; break; }
            for (size_t i = 0; i < count; i++) {
                const size_t e = at + 2 + i * 12;
                const uint32_t tag = f->number(e, 2), type = f->number(e + 2, 2), many = f->number(e + 4, 4);
                const int bytes = type == 3 ? 2 : type == 4 ? 4 : type == 1 ? 1 : 0;
                if (!bytes || !many || many > n) continue;
                const size_t from = (size_t)many * (size_t)bytes <= 4 ? e + 8 : f->number(e + 8, 4);
                const int first = (int)f->number(from, bytes);
                const auto list = [&] { std::vector<uint32_t> v(many); for (size_t j = 0; j < many; j++) v[j] = f->number(from + j * (size_t)bytes, bytes); return v; };
                switch (tag) {
                case 256: k.w = first; break;
                case 257: k.h = first; break;
                case 258: k.bits = list(); break;
                case 259: k.compression = first; break;
                case 262: k.photometric = first; break;
                case 266: k.fill = first; break;
                case 273: case 324: k.offsets = list(); break;
                case 274: k.orientation = first; break;
                case 277: k.samples = first; break;
                case 278: k.tile_h = first; break;
                case 279: case 325: k.counts = list(); break;
                case 284: k.planar = first; break;
                case 317: k.predictor = first; break;
                case 320: k.colors = list(); break;
                case 322: k.tile_w = first; break;
                case 323: k.tile_h = first; break;
                case 338: k.extra = first; break;
                case 339: k.format = first; break;
                }
            }
            at = f->number(at + 2 + count * 12, 4);
            if (std::any_of(f->pages.begin(), f->pages.end(), [&](const Page &o) { return o.offsets == k.offsets; })) break;  // a circle
            if (!fits(k.w, k.h) || k.offsets.empty() || k.samples < 1 || k.samples > 16) continue;
            if (k.tile_w <= 0) k.tile_w = k.w;
            if (k.tile_h <= 0 || k.tile_h > 1 << 24) k.tile_h = k.h;
            if (k.bits.empty()) k.bits = {1};
            if (!fits(k.tile_w, std::min(k.tile_h, k.h))) continue;
            f->all.push_back({k.w, k.h, 0, k.samples > colors(k)});
            f->pages.push_back(std::move(k));
        }
        if (f->pages.empty()) return nullptr;
        const int o = f->pages[0].orientation;
        f->orientation = o >= 1 && o <= 8 ? o : 1;
        return f;
    }
    static int colors(const Page &k) { return k.photometric == 5 ? 4 : k.photometric == 2 || k.photometric == 6 ? 3 : 1; }

    static void unpack_bits(const uint8_t *p, size_t n, Bytes &out) {
        for (size_t i = 0; i < n && out.size() < out.capacity();) {
            const int c = (int8_t)p[i++];
            if (c >= 0) { const size_t m = std::min<size_t>((size_t)c + 1, n - i); out.insert(out.end(), p + i, p + i + m), i += m; }
            else if (c != -128 && i < n) out.insert(out.end(), (size_t)(1 - c), p[i++]);
        }
    }
    static void unpack_lzw(const uint8_t *p, size_t n, Bytes &out, size_t want) {
        struct Code { uint16_t before, length; uint8_t first, last; };
        std::vector<Code> table(4097);
        for (int i = 0; i < 256; i++) table[(size_t)i] = {0, 1, (uint8_t)i, (uint8_t)i};
        int next = 258, bits = 9, held = 0, old = -1;
        uint32_t hold = 0;
        for (size_t i = 0; i < n; i++) {
            hold = hold << 8 | p[i], held += 8;
            if (held < bits) continue;
            const int code = hold >> (held - bits) & ((1 << bits) - 1);
            held -= bits;
            if (code == 256) { next = 258, bits = 9, old = -1; continue; }
            if (code == 257 || out.size() >= want || (old < 0 ? code > 255 : code > next)) return;
            if (old >= 0 && next < 4096) {
                table[(size_t)next] = {(uint16_t)old, (uint16_t)(table[(size_t)old].length + 1), table[(size_t)old].first, table[(size_t)(code == next ? old : code)].first};
                next++;
                if (next >= (1 << bits) - 1 && bits < 12) bits++;  // a code earlier than in GIFs
            }
            size_t size = table[(size_t)code].length, end = out.size() + size;
            out.resize(end);
            for (int c = code; size--; c = table[(size_t)c].before) out[--end] = table[(size_t)c].last;
            old = code;
        }
    }
    bool block(const Page &k, size_t i, size_t want, Bytes &out) const {
        const size_t from = k.offsets[i], size = i < k.counts.size() ? k.counts[i] : k.offsets.size() == 1 ? data.size() : 0;
        if (from >= data.size()) return false;
        const uint8_t *p = data.data() + from;
        const size_t n = std::min(size, data.size() - from);
        out.clear();
        out.reserve(want + 130);
        if (k.compression == 1) out.assign(p, p + std::min(n, want));
        else if (k.compression == 5) unpack_lzw(p, n, out, want);
        else if (k.compression == 32773) unpack_bits(p, n, out);
        else if (k.compression == 8 || k.compression == 32946) {
            out.resize(want);
            z_stream z{};
            z.next_in = const_cast<Bytef *>(p), z.avail_in = (uInt)n, z.next_out = out.data(), z.avail_out = (uInt)want;
            if (inflateInit(&z) != Z_OK) return false;
            inflate(&z, Z_FINISH);
            inflateEnd(&z);
        } else return false;
        out.resize(want);
        return true;
    }
    bool decode(int i, SkBitmap &out) override {
        const Page &k = pages[(size_t)i];
        const int bits = (int)k.bits[0], color = colors(k), bands = k.planar == 2 ? k.samples : 1, each = k.planar == 2 ? 1 : k.samples;
        const bool any = k.photometric >= 0 && k.photometric <= 3;
        if (!(any || k.photometric == 5) || !(bits == 1 || bits == 2 || bits == 4 || bits == 8 || bits == 16 || bits == 32) || (bits == 32 && k.format != 3) || (bits != 32 && k.format == 3) || k.samples < color) {
            std::fprintf(stderr, "[SimRender] Can't read this kind of TIFF picture: %d bits, colours %d\n", bits, k.photometric);
            return false;
        }
        const int across = (k.w + k.tile_w - 1) / k.tile_w, down = (k.h + k.tile_h - 1) / k.tile_h;
        const size_t row = ((size_t)k.tile_w * (size_t)each * (size_t)bits + 7) / 8;
        const bool alpha = k.samples > color && k.extra != 0, straight = k.extra != 1;
        std::vector<Bytes> blocks((size_t)bands);
        const auto sample = [&](const Bytes &d, size_t y, size_t at) -> int {  // 0 to 255, or the number of a colour in a table
            const uint8_t *r = d.data() + y * row;
            if (bits == 8) return r[at];
            if (bits == 16) return r[at * 2 + (swapped ? 0 : 1)];
            if (bits == 32) {
                uint32_t v = 0;
                for (size_t b = 0; b < 4; b++) v |= (uint32_t)r[at * 4 + b] << 8 * (swapped ? 3 - b : b);
                float x; memcpy(&x, &v, 4);
                return (int)std::lround(std::clamp(std::isfinite(x) ? x : 0.f, 0.f, 1.f) * 255);
            }
            const int v = r[at * (size_t)bits / 8] >> (8 - bits - (int)(at * (size_t)bits % 8)) & ((1 << bits) - 1);
            return k.photometric == 3 ? v : v * 255 / ((1 << bits) - 1);
        };
        const size_t table = k.colors.size() / 3;
        out.eraseColor(SK_ColorTRANSPARENT);
        for (int ty = 0; ty < down; ty++) for (int tx = 0; tx < across; tx++) {
            const int rows = std::min(k.tile_h, k.h - ty * k.tile_h);
            const size_t first = (size_t)ty * (size_t)across + (size_t)tx;
            bool there = true;
            for (int b = 0; b < bands; b++) {
                const size_t at = first + (size_t)b * (size_t)across * (size_t)down;
                Bytes &d = blocks[(size_t)b];
                if (at >= k.offsets.size() || !block(k, at, row * (size_t)rows, d)) { there = false; break; }
                if (k.predictor != 2 && !(k.predictor == 3 && bits == 32)) continue;
                for (int y = 0; y < rows; y++) {
                    uint8_t *r = d.data() + (size_t)y * row;
                    if (k.predictor == 3) {
                        // Differences of bytes: first the highest byte of each number of the row, then the next ones.
                        for (size_t x = (size_t)each; x < row; x++) r[x] = (uint8_t)(r[x] + r[x - (size_t)each]);
                        const Bytes apart(r, r + row);
                        for (size_t x = 0; x < row / 4; x++) for (size_t b = 0; b < 4; b++) r[x * 4 + (swapped ? b : 3 - b)] = apart[b * (row / 4) + x];
                        continue;
                    }
                    if (bits == 8) for (size_t x = (size_t)each; x < row; x++) r[x] = (uint8_t)(r[x] + r[x - (size_t)each]);
                    if (bits == 16) for (size_t x = (size_t)each * 2; x + 1 < row; x += 2) {
                        const int lo = swapped ? 1 : 0, o = each * 2;
                        const uint8_t *q = r + x - o;
                        const int v = (r[x + (size_t)lo] | r[x + (size_t)(1 - lo)] << 8) + (q[lo] | q[1 - lo] << 8);
                        r[x + (size_t)lo] = (uint8_t)v, r[x + (size_t)(1 - lo)] = (uint8_t)(v >> 8);
                    }
                }
            }
            if (!there) { if (!first) return false; continue; }
            for (int y = 0; y < rows; y++) for (int x = 0; x < std::min(k.tile_w, k.w - tx * k.tile_w); x++) {
                int v[5];
                for (int c = 0; c < std::min(color + (alpha ? 1 : 0), 5); c++) v[c] = bands > 1 ? sample(blocks[(size_t)c], (size_t)y, (size_t)x) : sample(blocks[0], (size_t)y, (size_t)x * (size_t)each + (size_t)c);
                const int a = alpha ? v[color] : 255;
                int r = v[0], g = v[0], b = v[0];
                if (k.photometric == 0) r = g = b = 255 - v[0];
                else if (k.photometric == 2) g = v[1], b = v[2];
                else if (k.photometric == 5) r = (255 - v[0]) * (255 - v[3]) / 255, g = (255 - v[1]) * (255 - v[3]) / 255, b = (255 - v[2]) * (255 - v[3]) / 255;
                else if (k.photometric == 3) {
                    const size_t c = (size_t)v[0];
                    if (c >= table) r = g = b = 0;
                    else r = (int)k.colors[c] >> 8, g = (int)k.colors[c + table] >> 8, b = (int)k.colors[c + table * 2] >> 8;
                }
                const int px = tx * k.tile_w + x, py = ty * k.tile_h + y;
                if (straight) set(out, px, py, r, g, b, a);
                else { auto *p = (uint8_t *)out.getAddr(px, py); p[0] = (uint8_t)std::min(r, a), p[1] = (uint8_t)std::min(g, a), p[2] = (uint8_t)std::min(b, a), p[3] = (uint8_t)a; }
            }
        }
        return true;
    }
};

// ---------------------------------------------------------------- BMP, and icons, which hold several of them or PNGs
uint32_t little(const uint8_t *p, int bytes) { uint32_t v = 0; for (int i = 0; i < bytes; i++) v |= (uint32_t)p[i] << 8 * i; return v; }
struct Bmp final : Frames {
    struct Picture { Bytes data; size_t pixels = 0; bool icon = false; };  // `pixels`: where they start, 0 if right after the header
    std::vector<Picture> pictures;

    struct Header { int w = 0, h = 0, bits = 0, compression = 0; bool up = true; size_t size = 0, colors = 0, entry = 4; uint32_t masks[4] = {}; };
    static bool read(const Picture &k, Header &o) {
        const uint8_t *p = k.data.data();
        const size_t n = k.data.size();
        if (n < 12) return false;
        o.size = little(p, 4);
        if (o.size > n) return false;
        if (o.size == 12) o.w = (int)little(p + 4, 2), o.h = (int)little(p + 6, 2), o.bits = (int)little(p + 10, 2), o.entry = 3;
        else if (o.size >= 40) {
            o.w = (int)little(p + 4, 4), o.h = (int)little(p + 8, 4), o.bits = (int)little(p + 14, 2), o.compression = (int)little(p + 16, 4), o.colors = little(p + 32, 4);
            if (o.h < 0 && o.h != INT32_MIN) o.up = false, o.h = -o.h;
        } else return false;
        if (k.icon) o.h /= 2;  // the mask counts, too
        if (!fits(o.w, o.h) || !(o.bits == 1 || o.bits == 4 || o.bits == 8 || o.bits == 16 || o.bits == 24 || o.bits == 32)) return false;
        const uint32_t usual[2][4] = {{0x7C00, 0x3E0, 0x1F, 0}, {0xFF0000, 0xFF00, 0xFF, k.icon ? 0xFF000000 : 0}};
        std::copy_n(usual[o.bits == 32], 4, o.masks);
        if (o.compression == 3 || o.compression == 6) {
            if (n < 40 + 16) return false;
            for (int i = 0; i < 4; i++) o.masks[i] = i < 3 || o.size >= 56 || o.compression == 6 ? little(p + 40 + i * 4, 4) : 0;
            if (o.size == 40) o.size += o.compression == 6 ? 16 : 12;
        } else if (o.compression == 1 ? o.bits != 8 : o.compression == 2 ? o.bits != 4 : o.compression != 0) return false;
        if (o.bits > 8) o.colors = 0; else if (!o.colors || o.colors > (size_t)1 << o.bits) o.colors = (size_t)1 << o.bits;
        return true;
    }
    static bool is_png(const Bytes &d) { return d.size() > 33 && !memcmp(d.data(), kPng, 8); }
    void add(Picture k) {
        Header o;
        if (is_png(k.data)) all.push_back({(int)big(&k.data[16]), (int)big(&k.data[20]), 0, true});
        else if (read(k, o)) all.push_back({o.w, o.h, 0, k.icon || (o.bits == 32 && o.masks[3])});
        else return;
        if (fits(all.back().w, all.back().h)) pictures.push_back(std::move(k)); else all.pop_back();
    }
    static std::unique_ptr<Frames> open(const uint8_t *p, size_t n) {
        auto f = std::make_unique<Bmp>();
        if (n > 26 && !memcmp(p, "BM", 2)) {
            const size_t at = little(p + 10, 4);
            f->format = SR_IMAGE_BMP, f->complete = n >= little(p + 2, 4);
            f->add({Bytes(p + 14, p + n), at > 14 ? at - 14 : 0, false});
        } else if (n > 22 && !memcmp(p, "\0\0\1\0", 4)) {
            f->format = SR_IMAGE_ICO;
            const size_t count = little(p + 4, 2);
            for (size_t i = 0; i < count && 6 + (i + 1) * 16 <= n; i++) {
                const size_t size = little(p + 6 + i * 16 + 8, 4), at = little(p + 6 + i * 16 + 12, 4);
                if (at >= n || size > n - at) { f->complete = false; continue; }
                f->add({Bytes(p + at, p + at + size), 0, true});
            }
        }
        return f->all.empty() ? nullptr : std::move(f);
    }
    bool decode(int i, SkBitmap &out) override {
        const Picture &k = pictures[(size_t)i];
        if (is_png(k.data)) return decode_png(k.data, out);
        Header o;
        if (!read(k, o)) return false;
        const Bytes &d = k.data;
        const size_t table = o.size, start = k.pixels ? k.pixels : table + o.colors * o.entry, row = ((size_t)o.w * (size_t)o.bits + 31) / 32 * 4;
        const auto from_table = [&](size_t c, int x, int y) {
            const size_t at = table + c * o.entry;
            if (c < o.colors && at + 3 <= d.size()) set(out, x, y, d[at + 2], d[at + 1], d[at], 255); else set(out, x, y, 0, 0, 0, 255);
        };
        const auto line = [&](int y) { return o.up ? o.h - 1 - y : y; };
        out.eraseColor(SK_ColorTRANSPARENT);
        if (o.compression == 1 || o.compression == 2) {
            // Runs: how many, and of what. After a 0: the end of a line, of the picture, a jump, or so many as they are.
            int x = 0, y = 0;
            for (size_t at = start; at + 1 < d.size() && y < o.h;) {
                const int n = d[at], c = d[at + 1];
                at += 2;
                const auto put = [&](int v) { if (x < o.w) from_table((size_t)v, x, line(y)); x++; };
                if (n) for (int j = 0; j < n; j++) put(o.bits == 8 ? c : j % 2 ? c & 15 : c >> 4);
                else if (c == 0) x = 0, y++;
                else if (c == 1) break;
                else if (c == 2) { if (at + 1 < d.size()) x += d[at], y += d[at + 1]; at += 2; }
                else {
                    const size_t bytes = o.bits == 8 ? (size_t)c : (size_t)(c + 1) / 2;
                    if (at + bytes > d.size()) break;
                    for (int j = 0; j < c; j++) put(o.bits == 8 ? d[at + (size_t)j] : j % 2 ? d[at + (size_t)j / 2] & 15 : d[at + (size_t)j / 2] >> 4);
                    at += (bytes + 1) / 2 * 2;
                }
            }
            return true;
        }
        bool any_alpha = false;
        const auto part = [](uint32_t v, uint32_t mask) { return mask ? (int)((uint64_t)((v & mask) >> __builtin_ctz(mask)) * 255 / (mask >> __builtin_ctz(mask))) : 0; };
        if (o.bits == 32 && k.icon) for (size_t at = start + 3; at < std::min(d.size(), start + row * (size_t)o.h); at += 4) any_alpha |= d[at] != 0;
        for (int y = 0; y < o.h; y++) {
            const size_t at = start + (size_t)y * row;
            if (at + row > d.size()) break;
            const uint8_t *r = &d[at];
            for (int x = 0; x < o.w; x++) {
                if (o.bits <= 8) from_table((size_t)(r[(size_t)x * (size_t)o.bits / 8] >> (8 - o.bits - x * o.bits % 8) & ((1 << o.bits) - 1)), x, line(y));
                else if (o.bits == 24) set(out, x, line(y), r[x * 3 + 2], r[x * 3 + 1], r[x * 3], 255);
                else {
                    const uint32_t v = little(r + x * (o.bits / 8), o.bits / 8);
                    set(out, x, line(y), part(v, o.masks[0]), part(v, o.masks[1]), part(v, o.masks[2]), o.masks[3] && (!k.icon || any_alpha) ? part(v, o.masks[3]) : 255);
                }
            }
        }
        if (!k.icon || any_alpha) return true;
        const size_t mask = start + row * (size_t)o.h, wide = ((size_t)o.w + 31) / 32 * 4;
        for (int y = 0; y < o.h && mask + (size_t)(y + 1) * wide <= d.size(); y++)
            for (int x = 0; x < o.w; x++) if (d[mask + (size_t)y * wide + (size_t)x / 8] >> (7 - x % 8) & 1) std::memset(out.getAddr(x, line(y)), 0, 4);
        return true;
    }
};
}  // namespace

std::unique_ptr<Frames> open_frames(const void *data, size_t n) {
    const auto *p = (const uint8_t *)data;
    if (auto f = Apng::open(p, n)) return f;
    if (auto f = Tiff::open(p, n)) return f;
    return Bmp::open(p, n);
}

// ---------------------------------------------------------------- writing
static bool straight(const SrImage *i, int w, int h, SkBitmap &out) {
    return i && out.tryAllocPixels(rgba(w, h, false)) && i->image->scalePixels(out.pixmap(), SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear));
}
bool sr_apng_encode(const SrImage *const *images, const double *seconds, int32_t count, int32_t loops, SrDataWriter write, void *user) {
    if (!images || count < 1 || !write || !images[0]) return false;
    const int w = images[0]->image->width(), h = images[0]->image->height();
    Bytes out(kPng, kPng + 8);
    uint32_t number = 0;
    for (int32_t i = 0; i < count; i++) {
        SkBitmap b;
        if (!straight(images[i], w, h, b)) return false;
        SkPngEncoder::Options o;
        o.fZLibLevel = 3, o.fFilterFlags = SkPngEncoder::FilterFlag::kSub;
        const sk_sp<SkData> file = SkPngEncoder::Encode(b.pixmap(), o);
        if (!file) return false;
        const uint8_t *p = file->bytes();
        bool begun = false;
        for (size_t at = 8; at + 12 <= file->size();) {
            const size_t size = big(p + at);
            const char *type = (const char *)p + at + 4;
            const uint8_t *d = p + at + 8;
            const bool pixels = !memcmp(type, "IDAT", 4);
            if (pixels && !begun) {
                begun = true;
                if (!i) {
                    Bytes all;
                    put_big(all, (uint32_t)count), put_big(all, (uint32_t)std::max(loops, 0));
                    put_chunk(out, "acTL", all);
                }
                Bytes c;
                for (uint32_t v : {number++, (uint32_t)w, (uint32_t)h, 0u, 0u}) put_big(c, v);
                put_big(c, (uint32_t)std::clamp(std::lround((seconds ? seconds[i] : 0) * 1000), 0l, 65535l), 2), put_big(c, 1000, 2);
                c.push_back(0), c.push_back(0);
                put_chunk(out, "fcTL", c);
            }
            if (pixels && i) {
                Bytes c;
                put_big(c, number++);
                c.insert(c.end(), d, d + size);
                put_chunk(out, "fdAT", c);
            } else if (pixels || (!i && !begun)) put_chunk(out, std::string(type, 4).c_str(), d, size);
            at += size + 12;
        }
    }
    put_chunk(out, "IEND", nullptr, 0);
    write(user, out.data(), out.size());
    return true;
}
bool sr_tiff_encode(const SrImage *const *images, int32_t count, int32_t orientation, SrDataWriter write, void *user) {
    if (!images || count < 1 || !write) return false;
    Bytes out{'I', 'I', 42, 0};
    const auto put = [&](uint32_t v, int bytes) { for (int i = 0; i < bytes; i++) out.push_back((uint8_t)(v >> 8 * i)); };
    size_t link = out.size();
    put(0, 4);
    for (int32_t i = 0; i < count; i++) {
        if (!images[i]) return false;
        const int w = images[i]->image->width(), h = images[i]->image->height();
        const bool alpha = !images[i]->image->isOpaque();
        SkBitmap b;
        if (!straight(images[i], w, h, b)) return false;
        const uint32_t each = alpha ? 4 : 3, pixels = (uint32_t)out.size(), size = (uint32_t)w * (uint32_t)h * each;
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { const auto *p = (const uint8_t *)b.getAddr(x, y); out.insert(out.end(), p, p + each); }
        if (out.size() % 2) out.push_back(0);
        const uint32_t bits = (uint32_t)out.size();
        for (uint32_t k = 0; k < each; k++) put(8, 2);
        const uint32_t dpi = (uint32_t)out.size();
        put(72, 4), put(1, 4);
        const uint32_t here = (uint32_t)out.size();
        for (int k = 0; k < 4; k++) out[link + (size_t)k] = (uint8_t)(here >> 8 * k);
        const uint32_t o = orientation >= 1 && orientation <= 8 ? (uint32_t)orientation : 1;
        std::vector<std::array<uint32_t, 4>> tags = {{256, 4, 1, (uint32_t)w}, {257, 4, 1, (uint32_t)h}, {258, 3, each, bits}, {259, 3, 1, 1}, {262, 3, 1, 2}, {273, 4, 1, pixels}, {274, 3, 1, o},
            {277, 3, 1, each}, {278, 4, 1, (uint32_t)h}, {279, 4, 1, size}, {282, 5, 1, dpi}, {283, 5, 1, dpi}, {284, 3, 1, 1}, {296, 3, 1, 2}};
        if (alpha) tags.push_back({338, 3, 1, 2});  // colours aren't multiplied with it
        put((uint32_t)tags.size(), 2);
        for (const auto &t : tags) put(t[0], 2), put(t[1], 2), put(t[2], 4), put(t[3], 4);
        link = out.size();
        put(0, 4);
    }
    write(user, out.data(), out.size());
    return true;
}
