// Image files with one or more frames: what kind they are, their frames, smaller copies, and writing GIFs.
#include "internal.h"
#include "heif.h"
#include "more_images.h"

#include "include/codec/SkCodec.h"
#include "include/codec/SkEncodedImageFormat.h"
#include "include/codec/SkEncodedOrigin.h"
#include "include/core/SkBitmap.h"

#include <algorithm>
#include <array>
#include <cstring>
#include <unordered_map>

namespace {

constexpr int64_t kMaxPixels = int64_t(1) << 28;

SkImageInfo rgba(int w, int h) { return SkImageInfo::Make(w, h, kRGBA_8888_SkColorType, kPremul_SkAlphaType, SkColorSpace::MakeSRGB()); }

// ---------------------------------------------------------------- GIF (version 89a of the specification)
struct GifFrame {
    int x, y, w, h, delay = 0, disposal = 0, transparent = -1, code_size;
    bool interlaced;
    std::array<uint8_t, 768> colors;
    std::vector<uint8_t> data;
};
struct Gif {
    int w = 0, h = 0, loops = -1;  // -1: no loop block
    bool complete = false;
    std::vector<GifFrame> frames;
};

// Reads as much as is there. False if not even the size is.
bool parse_gif(const uint8_t *p, size_t n, Gif &g) {
    if (n < 13 || (memcmp(p, "GIF87a", 6) && memcmp(p, "GIF89a", 6))) return false;
    g.w = p[6] | p[7] << 8, g.h = p[8] | p[9] << 8;
    if (!g.w || !g.h || (int64_t)g.w * g.h > kMaxPixels) return false;
    size_t at = 13;
    std::array<uint8_t, 768> global{};
    auto colors = [&](uint8_t flags, std::array<uint8_t, 768> &out) {
        size_t size = 3u << ((flags & 7) + 1);
        if (at + size > n) return false;
        out = {};
        memcpy(out.data(), p + at, size);
        at += size;
        return true;
    };
    if ((p[10] & 0x80) && !colors(p[10], global)) return true;
    // Data comes in blocks of up to 255 bytes, and an empty one ends it.
    auto blocks = [&](std::vector<uint8_t> *out) {
        while (at < n) {
            size_t size = p[at++];
            if (!size) return true;
            if (at + size > n) return false;
            if (out) out->insert(out->end(), p + at, p + at + size);
            at += size;
        }
        return false;
    };
    int delay = 0, disposal = 0, transparent = -1;
    while (at < n) {
        uint8_t kind = p[at++];
        if (kind == 0x3B) { g.complete = true; break; }
        if (kind == 0x21) {
            if (at >= n) break;
            uint8_t label = p[at++];
            std::vector<uint8_t> d;
            if (!blocks(&d)) break;
            if (label == 0xF9 && d.size() >= 4) {
                disposal = d[0] >> 2 & 7, delay = d[1] | d[2] << 8, transparent = d[0] & 1 ? d[3] : -1;
            } else if (label == 0xFF && d.size() >= 14 && (!memcmp(d.data(), "NETSCAPE2.0", 11) || !memcmp(d.data(), "ANIMEXTS1.0", 11)) && d[11] == 1) {
                g.loops = d[12] | d[13] << 8;
            }
        } else if (kind == 0x2C) {
            if (at + 9 > n) break;
            const uint8_t *q = p + at;
            GifFrame f;
            f.x = q[0] | q[1] << 8, f.y = q[2] | q[3] << 8, f.w = q[4] | q[5] << 8, f.h = q[6] | q[7] << 8;
            f.interlaced = q[8] & 0x40;
            f.delay = delay, f.disposal = disposal, f.transparent = transparent;
            delay = disposal = 0, transparent = -1;
            at += 9;
            f.colors = global;
            if ((q[8] & 0x80) && !colors(q[8], f.colors)) break;
            if (at >= n) break;
            f.code_size = p[at++];
            if ((int64_t)f.w * f.h > kMaxPixels) break;
            bool whole = f.code_size >= 1 && f.code_size <= 8 && blocks(&f.data);
            if (f.code_size < 1 || f.code_size > 8) break;
            if (whole || !f.data.empty()) g.frames.push_back(std::move(f));
            if (!whole) break;
        } else if (kind) {
            break;
        }
    }
    return true;
}

// The colour numbers of a frame. Shorter than width x height if the data ends early.
std::vector<uint8_t> unpack(const GifFrame &f) {
    size_t want = (size_t)f.w * f.h;
    std::vector<uint8_t> out;
    out.reserve(std::min<size_t>(want, 1 << 24));
    uint16_t before[4096], length[4096];
    uint8_t last[4096], first[4096];
    int clear = 1 << f.code_size, next = clear + 2, bits = f.code_size + 1, old = -1;
    for (int i = 0; i < clear; i++) before[i] = 0, length[i] = 1, last[i] = first[i] = (uint8_t)i;
    uint32_t hold = 0;
    int held = 0;
    for (uint8_t byte : f.data) {
        hold |= (uint32_t)byte << held, held += 8;
        while (held >= bits) {
            int code = hold & ((1u << bits) - 1);
            hold >>= bits, held -= bits;
            if (code == clear) { next = clear + 2, bits = f.code_size + 1, old = -1; continue; }
            if (code == clear + 1 || out.size() >= want) return out;
            if (old < 0 ? code >= clear : code > next || (code == next && next >= 4096)) return out;  // damaged
            if (old >= 0 && next < 4096) {
                before[next] = (uint16_t)old, length[next] = length[old] + 1, first[next] = first[old];
                last[next] = first[code == next ? old : code];
                if (++next == 1 << bits && bits < 12) bits++;
            }
            size_t start = out.size(), size = length[code];
            out.resize(start + size);
            for (int c = code; size--; c = before[c]) out[start + size] = last[c];
            old = code;
        }
    }
    return out;
}

void paint(const GifFrame &f, int w, int h, std::vector<uint32_t> &canvas) {
    std::vector<uint8_t> px = unpack(f);
    static const int from[] = {0, 4, 2, 1}, step[] = {8, 8, 4, 2};
    size_t row = 0;
    auto line = [&](int y) {
        const size_t start = row++ * f.w;
        if (y + f.y >= h) return;
        for (int x = 0; x < f.w && x + f.x < w && start + x < px.size(); x++) {
            int c = px[start + x];
            if (c == f.transparent) continue;
            const uint8_t *k = &f.colors[c * 3];
            const uint8_t out[4] = {k[0], k[1], k[2], 255};
            memcpy(&canvas[(size_t)(y + f.y) * w + x + f.x], out, 4);
        }
    };
    if (!f.interlaced) for (int y = 0; y < f.h; y++) line(y);
    else for (int pass = 0; pass < 4; pass++) for (int y = from[pass]; y < f.h; y += step[pass]) line(y);
}

// ---------------------------------------------------------------- writing GIFs
struct Box { size_t from, to; };
// Up to `most` colours for the given ones, by halving the box of colours that spreads widest.
std::vector<uint32_t> choose_colors(std::vector<uint32_t> &all, size_t most) {
    auto part = [](uint32_t c, int i) { return (int)(c >> (i * 8) & 255); };
    std::vector<Box> boxes{{0, all.size()}};
    while (boxes.size() < most) {
        int best = -1, axis = 0, spread = 0;
        for (size_t b = 0; b < boxes.size(); b++) for (int i = 0; i < 3; i++) {
            int lo = 255, hi = 0;
            for (size_t k = boxes[b].from; k < boxes[b].to; k++) lo = std::min(lo, part(all[k], i)), hi = std::max(hi, part(all[k], i));
            if (hi - lo > spread) best = (int)b, axis = i, spread = hi - lo;
        }
        if (best < 0) break;
        Box b = boxes[best];
        size_t mid = (b.from + b.to) / 2;
        std::nth_element(all.begin() + b.from, all.begin() + mid, all.begin() + b.to, [&](uint32_t x, uint32_t y) { return part(x, axis) < part(y, axis); });
        boxes[best] = {b.from, mid};
        boxes.push_back({mid, b.to});
    }
    std::vector<uint32_t> out;
    for (const Box &b : boxes) {
        uint64_t sum[3] = {};
        for (size_t k = b.from; k < b.to; k++) for (int i = 0; i < 3; i++) sum[i] += part(all[k], i);
        uint32_t c = 0;
        for (int i = 0; i < 3; i++) c |= (uint32_t)((sum[i] + (b.to - b.from) / 2) / (b.to - b.from)) << (i * 8);
        out.push_back(c);
    }
    return out;
}

void put16(std::vector<uint8_t> &o, int v) { o.push_back(v & 255), o.push_back(v >> 8 & 255); }

void pack(std::vector<uint8_t> &out, const std::vector<uint8_t> &px) {
    out.push_back(8);
    std::vector<uint8_t> bytes;
    uint32_t hold = 0;
    int held = 0, bits = 9, next = 258;
    auto put = [&](int code) {
        hold |= (uint32_t)code << held, held += bits;
        while (held >= 8) bytes.push_back(hold & 255), hold >>= 8, held -= 8;
    };
    std::unordered_map<uint32_t, int> known;
    put(256);
    int now = px[0];
    for (size_t i = 1; i < px.size(); i++) {
        uint32_t key = (uint32_t)now << 8 | px[i];
        auto hit = known.find(key);
        if (hit != known.end()) { now = hit->second; continue; }
        put(now);
        if (next == 4096) {
            put(256);
            known.clear(), next = 258, bits = 9;
        } else {
            if (next == 1 << bits) bits++;
            known[key] = next++;
        }
        now = px[i];
    }
    put(now);
    // The reader adds a code after every one it reads, so it may be a bit wider by now.
    if (next == 1 << bits && bits < 12) bits++;
    put(257);
    if (held) bytes.push_back(hold & 255);
    for (size_t i = 0; i < bytes.size(); i += 255) {
        size_t n = std::min<size_t>(255, bytes.size() - i);
        out.push_back((uint8_t)n);
        out.insert(out.end(), bytes.begin() + i, bytes.begin() + i + n);
    }
    out.push_back(0);
}

bool has_holes(const SkBitmap &b) {
    for (int y = 0; y < b.height(); y++) for (int x = 0; x < b.width(); x++) if (((const uint8_t *)b.getAddr(x, y))[3] < 128) return true;
    return false;
}

void write_frame(std::vector<uint8_t> &out, const SkBitmap &b, double seconds, bool holes) {
    const int w = b.width(), h = b.height();
    std::vector<uint32_t> px((size_t)w * h), all;
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
        const uint8_t *c = (const uint8_t *)b.getAddr(x, y);
        uint32_t &o = px[(size_t)y * w + x];
        if (c[3] < 128) { o = 0xFFFFFFFF; continue; }
        o = 0;
        for (int i = 0; i < 3; i++) o |= (uint32_t)std::min(255, (c[i] * 255 + c[3] / 2) / c[3]) << (i * 8);
    }
    std::unordered_map<uint32_t, uint8_t> index;
    for (uint32_t c : px) if (c != 0xFFFFFFFF && index.emplace(c, 0).second) all.push_back(c);
    std::vector<uint32_t> table = all.size() <= 255 ? all : choose_colors(all, 255);
    if (all.empty()) table.push_back(0);
    for (auto &[c, i] : index) {
        int best = 1 << 30;
        for (size_t t = 0; t < table.size() && best; t++) {
            int d = 0;
            for (int k = 0; k < 3; k++) { int e = (int)(c >> (k * 8) & 255) - (int)(table[t] >> (k * 8) & 255); d += e * e; }
            if (d < best) best = d, i = (uint8_t)t;
        }
    }
    // Colour 255 is see-through. Each frame is whole, so if any has holes, nothing may stay from the one before. Some
    // viewers clear to a colour instead unless the frame says it has a see-through one, so then all of them do.
    out.insert(out.end(), {0x21, 0xF9, 4, (uint8_t)(holes ? 2 << 2 | 1 : 1 << 2)});
    put16(out, (int)std::clamp(std::lround(seconds * 100), 0l, 65535l));
    out.insert(out.end(), {255, 0, 0x2C, 0, 0, 0, 0});
    put16(out, w), put16(out, h);
    out.push_back(0x87);
    for (size_t t = 0; t < 256; t++) for (int k = 0; k < 3; k++) out.push_back(t < table.size() ? table[t] >> (k * 8) & 255 : 0);
    std::vector<uint8_t> numbers(px.size());
    for (size_t i = 0; i < px.size(); i++) numbers[i] = px[i] == 0xFFFFFFFF ? 255 : index[px[i]];
    pack(out, numbers);
}

}  // namespace

struct SrImageFile : SrObject {
    std::unique_ptr<SkCodec> codec;  // PNG, JPEG, WebP
    std::unique_ptr<HeifFile> heif;
    std::unique_ptr<Frames> more;  // animated PNG, TIFF, BMP, icons
    Gif gif;
    std::vector<SkCodec::FrameInfo> frames;
    SrImageFormat format = SR_IMAGE_PNG;
    bool complete = false;
    std::mutex lock;
    // The GIF frame drawn last, and the picture the next one starts from.
    int shown = -1;
    std::vector<uint32_t> canvas, next;
};

static bool ends_well(SrImageFormat f, const uint8_t *p, size_t n) {
    if (f == SR_IMAGE_PNG) return n >= 12 && !memcmp(p + n - 8, "IEND", 4);
    if (f == SR_IMAGE_WEBP) return n >= 12 && n - 8 >= ((size_t)p[4] | (size_t)p[5] << 8 | (size_t)p[6] << 16 | (size_t)p[7] << 24);
    while (n > 2 && !p[n - 1]) n--;  // some cameras pad their JPEGs
    return n >= 2 && p[n - 2] == 0xFF && p[n - 1] == 0xD9;
}

SrImageFile *sr_image_file_open(const void *data, size_t length) {
    if (!data || length < 4) return nullptr;
    auto f = std::make_unique<SrImageFile>();
    if (!memcmp(data, "GIF8", 4)) {
        if (!parse_gif((const uint8_t *)data, length, f->gif)) return nullptr;
        f->format = SR_IMAGE_GIF, f->complete = f->gif.complete;
        return f.release();
    }
    if (HeifFile::is_heif(data, length)) {
        if (!(f->heif = HeifFile::open(data, length))) return nullptr;
        f->format = f->heif->avif ? SR_IMAGE_AVIF : SR_IMAGE_HEIC, f->complete = true;
        return f.release();
    }
    if ((f->more = open_frames(data, length))) {
        f->format = f->more->format, f->complete = f->more->complete;
        return f.release();
    }
    f->codec = open_codec(data, length);
    if (!f->codec) return nullptr;
    auto kind = f->codec->getEncodedFormat();
    f->format = kind == SkEncodedImageFormat::kJPEG ? SR_IMAGE_JPEG : kind == SkEncodedImageFormat::kWEBP ? SR_IMAGE_WEBP : SR_IMAGE_PNG;
    f->frames = f->codec->getFrameInfo();
    f->complete = ends_well(f->format, (const uint8_t *)data, length);
    return f.release();
}
SrImageFormat sr_image_file_format(const SrImageFile *f) { return f ? f->format : SR_IMAGE_UNKNOWN; }
bool sr_image_file_is_complete(const SrImageFile *f) { return f && f->complete; }
int32_t sr_image_file_frame_count(const SrImageFile *f) {
    if (!f) return 0;
    if (f->heif) return 1;
    if (f->more) return (int32_t)f->more->all.size();
    return f->codec ? std::max<int32_t>(1, (int32_t)f->frames.size()) : (int32_t)f->gif.frames.size();
}
int32_t sr_image_file_width(const SrImageFile *f) { return !f ? 0 : f->more ? f->more->all[0].w : f->heif ? f->heif->width : f->codec ? f->codec->dimensions().width() : f->gif.w; }
int32_t sr_image_file_height(const SrImageFile *f) { return !f ? 0 : f->more ? f->more->all[0].h : f->heif ? f->heif->height : f->codec ? f->codec->dimensions().height() : f->gif.h; }
int32_t sr_image_file_frame_width(const SrImageFile *f, int32_t i) { return f && f->more && i >= 0 && (size_t)i < f->more->all.size() ? f->more->all[(size_t)i].w : sr_image_file_width(f); }
int32_t sr_image_file_frame_height(const SrImageFile *f, int32_t i) { return f && f->more && i >= 0 && (size_t)i < f->more->all.size() ? f->more->all[(size_t)i].h : sr_image_file_height(f); }
int32_t sr_image_file_orientation(const SrImageFile *f) { return !f ? 0 : f->more ? f->more->orientation : f->heif ? f->heif->orientation : f->codec ? (int32_t)f->codec->getOrigin() : 1; }
bool sr_image_file_has_alpha(const SrImageFile *f) {
    if (!f) return false;
    if (f->heif) return f->heif->alpha;
    if (f->more) return f->more->all[0].alpha;
    if (f->codec) return f->codec->getInfo().alphaType() != kOpaque_SkAlphaType;
    return std::any_of(f->gif.frames.begin(), f->gif.frames.end(), [](const GifFrame &g) { return g.transparent >= 0; });
}
double sr_image_file_frame_duration(const SrImageFile *f, int32_t i) {
    if (i < 0 || i >= sr_image_file_frame_count(f) || f->heif) return 0;
    if (f->more) return f->more->all[(size_t)i].seconds;
    return f->codec ? ((size_t)i < f->frames.size() ? f->frames[i].fDuration / 1000.0 : 0) : f->gif.frames[i].delay / 100.0;
}
int32_t sr_image_file_loop_count(const SrImageFile *f) {
    if (!f || f->heif) return -1;
    if (f->more) return f->more->loops;
    if (!f->codec) return f->gif.loops;
    if (f->frames.size() < 2) return -1;
    int n = f->codec->getRepetitionCount();
    return n < 0 ? 0 : n + 1;
}

static bool draw_gif(SrImageFile *f, int i) {
    const Gif &g = f->gif;
    size_t size = (size_t)g.w * g.h;
    if (f->shown == i) return true;
    if (f->shown < 0 || f->shown > i) f->shown = -1, f->next.assign(size, 0);
    while (f->shown < i) {
        const GifFrame &k = g.frames[++f->shown];
        f->canvas = f->next;
        paint(k, g.w, g.h, f->canvas);
        if (k.disposal == 3) continue;  // the next frame starts from what was there before
        f->next = f->canvas;
        if (k.disposal != 2) continue;
        for (int y = k.y; y < std::min(g.h, k.y + k.h); y++)
            for (int x = k.x; x < std::min(g.w, k.x + k.w); x++) f->next[(size_t)y * g.w + x] = 0;
    }
    return true;
}

SrImage *sr_image_file_copy_frame(SrImageFile *f, int32_t i, int32_t max_size) {
    if (!f || i < 0 || i >= sr_image_file_frame_count(f)) return nullptr;
    std::lock_guard<std::mutex> hold(f->lock);
    int w = f->more ? f->more->all[(size_t)i].w : sr_image_file_width(f), h = f->more ? f->more->all[(size_t)i].h : sr_image_file_height(f);
    if ((int64_t)w * h > kMaxPixels) return nullptr;
    double shrink = max_size > 0 && std::max(w, h) > max_size ? (double)max_size / std::max(w, h) : 1;
    SkBitmap b;
    if (f->heif) {
        if (!b.tryAllocPixels(rgba(w, h)) || !f->heif->decode(b)) return nullptr;
    } else if (f->more) {
        if (!b.tryAllocPixels(rgba(w, h)) || !f->more->decode(i, b)) return nullptr;
    } else if (f->codec) {
        // JPEG can skip most of the work for a small copy.
        SkISize size = shrink < 1 ? f->codec->getScaledDimensions((float)shrink) : f->codec->dimensions();
        if (std::max(size.width(), size.height()) < max_size) size = f->codec->dimensions();
        SkCodec::Options o;
        o.fFrameIndex = i;
        if (!b.tryAllocPixels(rgba(size.width(), size.height()))) return nullptr;
        b.eraseColor(SK_ColorTRANSPARENT);
        auto r = f->codec->getPixels(b.info(), b.getPixels(), b.rowBytes(), &o);
        if (r != SkCodec::kSuccess && r != SkCodec::kIncompleteInput && r != SkCodec::kErrorInInput) return nullptr;
    } else {
        if (!draw_gif(f, i) || !b.tryAllocPixels(rgba(w, h))) return nullptr;
        memcpy(b.getPixels(), f->canvas.data(), f->canvas.size() * 4);
    }
    int tw = std::max(1, (int)std::lround(w * shrink)), th = std::max(1, (int)std::lround(h * shrink));
    if (shrink < 1 && (b.width() != tw || b.height() != th)) {
        SkBitmap small;
        if (!small.tryAllocPixels(rgba(tw, th))) return nullptr;
        if (!b.pixmap().scalePixels(small.pixmap(), SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear))) return nullptr;
        b = small;
    }
    b.setImmutable();
    return wrap_image(b.asImage(), 1);
}

SrImage *sr_image_copy_upright(const SrImage *i, int32_t orientation) {
    if (!i || orientation < 1 || orientation > 8) return nullptr;
    if (orientation == 1) return retained(i);
    int w = i->image->width(), h = i->image->height();
    auto origin = (SkEncodedOrigin)orientation;
    if (SkEncodedOriginSwapsWidthHeight(origin)) std::swap(w, h);
    auto s = make_surface(w, h);
    if (!s) return nullptr;
    s->getCanvas()->concat(SkEncodedOriginToMatrix(origin, w, h));
    s->getCanvas()->drawImage(i->image, 0, 0);
    return wrap_image(s->makeImageSnapshot(), i->scale);
}

bool sr_gif_encode(const SrImage *const *images, const double *seconds, int32_t count, int32_t loops, SrDataWriter write, void *user) {
    if (!images || count < 1 || !write || !images[0]) return false;
    const int w = images[0]->image->width(), h = images[0]->image->height();
    if (w > 65535 || h > 65535) return false;
    std::vector<uint8_t> out{'G', 'I', 'F', '8', '9', 'a'};
    put16(out, w), put16(out, h);
    out.insert(out.end(), {0x70, 0, 0});
    if (loops >= 0) {
        out.insert(out.end(), {0x21, 0xFF, 11, 'N', 'E', 'T', 'S', 'C', 'A', 'P', 'E', '2', '.', '0', 3, 1});
        put16(out, std::min(loops, 65535));
        out.push_back(0);
    }
    std::vector<SkBitmap> frames(count);  // the first image sets the size
    bool holes = false;
    for (int32_t i = 0; i < count; i++) {
        SkBitmap &b = frames[i];
        if (!images[i]) return false;
        if (!b.tryAllocPixels(rgba(w, h))) return false;
        if (!images[i]->image->scalePixels(b.pixmap(), SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear))) return false;
        holes = holes || has_holes(b);
    }
    for (int32_t i = 0; i < count; i++) write_frame(out, frames[i], seconds ? seconds[i] : 0, holes);
    out.push_back(0x3B);
    write(user, out.data(), out.size());
    return true;
}
