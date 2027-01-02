// Liquid Glass for a CPU.
//
// Every number here was measured from screenshots of public API (test-apps/glass-probe): a colour ramp behind the glass
// shows where each pixel was fetched from, flat tiles give the colour response, an edge gives the blur.
//
// The picture is made of
//   S, the backdrop almost sharp, bent near the rim as by a lens with a circular bevel,
//   W, the backdrop blurred with a sigma of 15 points, not bent (regular glass only; frosted glass has W in place of S),
//   a colour response to S and W, then rim light, an outline just outside the shape, and a shadow.
// W is so smooth that it is made at one sample per 4 points. The geometry goes into a map that is kept while the shape
// stays the same, so a frame costs one bilinear fetch and one polynomial per pixel. Past the bevel nothing is bent, and
// the fetch goes too. The shadow never needs the backdrop: it only darkens.
//
// The loops marked SR_CLONES are written for the compiler to vectorise: short runs of plain arrays, no branches.
#include "glass.h"
#include "frame.h"

#include "include/effects/SkImageFilters.h"

#include <algorithm>
#include <cstring>
#include <tuple>

// By feature level: naming a CPU, as in arch=haswell, would match that exact model only.
#if defined(__x86_64__) && defined(__linux__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif

namespace {
constexpr float kWideSigma = 15, kWideCell = 4;  // points
// Large glass also takes some of its tone from far around: this much of a very wide blur. Its other blur is a little narrower.
// What lies further out than `margin` in render() counts as more of the same, which is as close to Apple's as reading further.
constexpr float kFarNear = 12;
struct Far { float weight, sigma; };
constexpr Far kFar = {0.2f, 50}, kFarFrosted = {0.1f, 70};

// Colour response of regular glass, for shapes 44, 62 and 160 or more points across.
// out = 1, a, b, aa, bb, ab, S, W, SS, WW, SW; a and b are the luminance of S and W.
constexpr float kResponse[2][3][11] = {
    {{0.5227f, -0.0884f, -0.3692f, -0.0543f, -0.0398f, 0.1054f, 0.1375f, 0.8236f, 0.3763f, 0.1946f, -0.6184f},
     {0.5242f, 0.0071f, -0.4842f, -0.1036f, 0.0977f, 0.0422f, 0.0420f, 0.9368f, 0.3799f, -0.0029f, -0.4477f},
     {}},  // see kLarge
    {{0.1299f, -0.2971f, -0.0163f, 0.0864f, -0.3156f, 0.0300f, 0.6095f, 0.7015f, -0.4521f, -0.1819f, 0.4321f},
     {0.1298f, -0.2202f, -0.0791f, 0.0576f, -0.2568f, -0.0153f, 0.5779f, 0.7221f, -0.4234f, -0.1815f, 0.4150f},
     {}}};  // see kLarge
// Large glass: a curve of the luminance of W, and the colour of W on top, weaker where W is bright. Fitted to uniform grays,
// the pages of glass-probe and test-apps/14-glass-swiftui (-page glass-menus and tinted). Dark, light, and light frosted.
// On frosted glass the colour of the very wide blur F counts by itself, most where light glass is bright and dark glass dark: near a cyan card, a white menu is cyan.
// out = 1, b, bb, bbb, W - b, b (W - b), bb (W - b), a, ab, aa, S, b S, F - luminance of F, b times that (never less than nothing)
constexpr float kLarge[4][14] = {
    {0.1299f, 0.7324f, -0.1744f, -0.1939f, 1.2587f, -0.5670f, -0.1765f, 0.0518f, -0.1224f, -0.0194f, 0.0585f, 0.0041f, 0, 0},
    {0.5299f, 0.4838f, 0.2065f, -0.2478f, 0.9864f, -0.0265f, -0.1668f, 0.0015f, 0.0601f, 0, 0.0028f, -0.0458f, 0, 0},
    {0.5309f, 0.5437f, -0.0656f, -0.013f, 1.283f, -0.5992f, 0, 0, 0, 0, 0, 0, -0.2865f, 0.7163f},
    {0.1293f, 0.8388f, -0.2998f, -0.2019f, 1.2716f, -0.516f, 0, 0, 0, 0, 0, 0, 0.2819f, -0.5637f}};
// The fit holds while S is this close to W, as it is on either side of an edge. Text differs more, and Apple's glass shows it
// hardly stronger than that; past it the fit would turn back and make black letters white.
constexpr float kFarthest = 0.5f;
// Clear glass and the on-screen keyboard's (light, dark) only read S: base for red, green and blue, then the slopes of
// luminance and of what differs from it, colour. The keyboard's is nearly gray.
constexpr float kPlain[3][5] = {{0.1248f, 0.1248f, 0.1248f, 0.9561f, 1.0605f}, {0.754f, 0.757f, 0.776f, 0.134f, 0.215f}, {0.1255f, 0.1255f, 0.1255f, 0.09f, 0.313f}};
// Light added at the rim where it faces up or down, by depth in thirds of a point, 0...255.
constexpr int kRimSteps = 22;
constexpr float kRim[5][kRimSteps] = {
    {29, 32, 22, 10, 8, 7, 6.5f, 5.5f, 5, 4.6f, 4.2f, 3.8f, 3.4f, 3, 2.6f, 2.2f, 1.8f, 1.4f, 1, 0.6f, 0.3f, 0},   // regular, light
    {37, 38, 25, 11, 9, 8, 6.5f, 5.5f, 5, 4.5f, 4, 3.6f, 3.2f, 2.8f, 2.4f, 2, 1.6f, 1.2f, 0.9f, 0.6f, 0.3f, 0},  // regular, dark
    {53, 74, 50, 20, 16, 13, 11, 9, 8, 7, 6.2f, 5.5f, 4.8f, 4.1f, 3.5f, 3, 2.4f, 1.8f, 1.3f, 0.8f, 0.4f, 0},     // clear, on black
    {4, 17, 14, 9, 4, 2.5f, 2, 2, 2, 1.8f, 1.5f, 1.4f, 1.2f, 1, 1, 0.8f, 0.8f, 0.6f, 0.4f, 0.2f, 0, 0},              // keyboard, light
    {30, 30, 20, 6, 4, 3.6f, 3.2f, 2.8f, 2.4f, 2, 1.8f, 1.5f, 1.2f, 1, 1, 0.8f, 0.6f, 0.5f, 0.3f, 0.2f, 0, 0}};      // keyboard, dark

struct Shadow { float alpha, sigma, dy; };  // points

float mix(float a, float b, float t) { return a + (b - a) * t; }
// Rim light at a depth in thirds of a point.
float rim_light(int look, float depth) {
    float s = std::max(0.f, depth - 0.5f);
    int j = std::min((int)s, kRimSteps - 2);
    return mix(kRim[look][j], kRim[look][j + 1], s - (float)j) / 255;
}
float unit(float v) { return std::clamp(v, 0.f, 1.f); }
// 1 for the behaviour of a large shape (160 points), 0 for that of a small one.
float largeness(float size) { return unit((size - 62) / (160 - 62)); }

struct Bits {
    std::vector<uint32_t> px;
    int w = 0, h = 0;
    void size(int nw, int nh) { w = nw; h = nh; px.resize((size_t)w * (size_t)h); }
    uint32_t *row(int y) { return px.data() + (size_t)y * (size_t)w; }
    const uint32_t *row(int y) const { return px.data() + (size_t)y * (size_t)w; }
};

// Someone else's pixels.
struct View {
    const uint32_t *px;
    int w, h;
    size_t stride;
    const uint32_t *row(int y) const { return px + (size_t)y * stride; }
};
// Tells whether the backdrop changed without keeping a copy of it: 512 bits, each depending on every row.
// Calls `work` with ranges of rows, on several cores where that is worth it. The ranges are the same on any machine.
constexpr int kBand = 48;
int bands(int rows) { return (rows + kBand - 1) / kBand; }
template <class Work> void in_bands(int rows, int width, const Work &work) {
    auto band = [&](int i) { work(i * kBand, std::min(rows, (i + 1) * kBand)); };
    if ((int64_t)rows * width < 30000) for (int i = 0; i < bands(rows); i++) band(i);
    else in_parallel(bands(rows), band);
}

struct Print {
    alignas(64) uint32_t h[16] = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16};
    bool operator==(const Print &o) const { return std::memcmp(h, o.h, sizeof h) == 0; }
};
SR_CLONES void fingerprint(const uint32_t *px, int n, Print &p) {
    typedef uint32_t Sixteen __attribute__((vector_size(64)));
    Sixteen h, v;
    std::memcpy(&h, p.h, sizeof h);
    int i = 0;
    for (; i + 16 <= n; i += 16) {
        std::memcpy(&v, px + i, sizeof v);
        h = (h ^ v) * 0x9e3779b1u;
    }
    for (; i < n; i++) h[i & 15] = (h[i & 15] ^ px[i]) * 0x9e3779b1u;
    h ^= h >> 15;
    std::memcpy(p.h, &h, sizeof h);
}

constexpr int kRun = 64, kKnot = 8;
typedef float Eight __attribute__((vector_size(32)));
constexpr Eight kRamp = {0, 0.125f, 0.25f, 0.375f, 0.5f, 0.625f, 0.75f, 0.875f};
// A function of 0...1, sampled.
struct Curve {
    static constexpr int N = 128;
    float v[N + 2];
    template <typename F> explicit Curve(F f) {
        for (int i = 0; i <= N; i++) v[i] = f((float)i / N);
        v[N + 1] = v[N];
    }
};

// ---------------------------------------------------------------------- map
// Geometry per pixel of the box around the glass, small so that reading it is cheap.
constexpr float kRimMost = 0.32f;
struct Map {
    SkIRect box{}, shadow_box{};      // device; the glass with its outline, and its shadow
    std::vector<int16_t> sx, sy;      // how far S is read from the pixel, in 1/64 pixel
    std::vector<uint8_t> rim;         // light added, 0...kRimMost
    std::vector<uint8_t> cover;       // 0 outside, 255 inside
    std::vector<uint8_t> ink;         // outline just outside
    std::vector<int16_t> tx, ty;      // lens only: one step of the colour fringes, in 1/64 pixel
    std::vector<int16_t> in_sx, in_sy, in_tx, in_ty;  // lens only: the same four for its contents
    std::vector<uint8_t> dim;         // lens only: shade under the upper rim
    // Columns with glass, columns past the bevel, where nothing bends, and columns that hide the backdrop.
    struct Row { int first, last, flat_first, flat_last, solid_first, solid_last; };
    std::vector<Row> rows;
    std::vector<uint8_t> shade;       // shadow, 0...255; empty when there is none
    std::vector<Row> shade_rows;      // `solid` is the part hidden by the glass
    // Between the corners of a single shape every row is the same, and is stored once: where each row is, in the arrays above.
    // That is what makes a sheet that changes its height every frame affordable.
    std::vector<int> line, shade_line;
    // What the glass itself loses along its upper edge and its sides, 0...255. `solid` is the part in the middle that loses nothing.
    std::vector<uint8_t> inner;
    std::vector<Row> inner_rows;
    std::vector<int> inner_line;
    std::vector<std::shared_ptr<const struct Outline>> outlines;  // of the shapes that have one
};
// Gives rows a to b (not b itself) one place and all others their own. Returns the number of places.
int share_rows(std::vector<int> &line, int h, int a, int b) {
    line.resize((size_t)h);
    int n = 0;
    for (int y = 0; y < h; y++) line[(size_t)y] = y > a && y < b ? n - 1 : n++;
    return n;
}

// How far every point is from an outline, positive inside, and the direction out of it, at every kFine-th pixel.
constexpr int kFine = 2;
struct Outline {
    SkPath path;
    int w = 0, h = 0;
    float left = 0, top = 0;  // the middle of the first cell, in pixels from the corner of the shape's rectangle
    float thick = 0;          // pixels across where it is widest
    std::vector<float> d, nx, ny;
};
// Outlines are measured at sizes in steps of about 1.4, the largest 1024 pixels, and the distances enlarged from there. So glass
// that grows is measured once in a while and not in every frame. Returns how many times larger than that an outline is.
float grain_of(const SkPath &path) {
    const SkRect b = path.getBounds();
    const float size = std::max(b.width(), b.height());
    return size > 1 ? size / std::min(std::exp2(std::round(2 * std::log2(size)) / 2), 1024.f) : 1;
}
// A piece of the outline, with the directions out of it at its ends. Where the outline turns sharply, those are its own.
struct Edge { SkPoint a, b; SkVector from, to; int before, after; float lo = 2, hi = -1; };  // the pieces next to it, and which part of it, 0...1, has glass on one side only
// The outline in short straight pieces, `scale` smaller and moved by `at`.
void flatten(const SkPath &path, float scale, SkPoint at, std::vector<Edge> &out) {
    std::vector<SkPoint> line;
    const auto finish = [&] {
        // Filling closes it, too. Tiny pieces would point anywhere.
        while (line.size() > 1 && SkPoint::Distance(line.front(), line.back()) < 0.1f) line.pop_back();
        if (line.size() > 1) line.push_back(line.front());
        const size_t n = line.size() < 3 ? 0 : line.size() - 1, first = out.size();
        for (size_t i = 0; i < n; i++) {
            SkVector along = line[i + 1] - line[i];
            along.normalize();
            out.push_back({line[i], line[i + 1], {along.fY, -along.fX}, {along.fY, -along.fX}, (int)(first + (i + n - 1) % n), (int)(first + (i + 1) % n)});
        }
        for (size_t i = 0; i < n; i++) {
            Edge &e = out[first + i], &next = out[first + (i + 1) % n];
            SkVector mid = e.to + next.from;
            if (e.to.dot(next.from) < 0.85f || !mid.normalize()) continue;  // 32 degrees
            e.to = next.from = mid;
        }
        line.clear();
    };
    const auto to = [&](SkPoint p) { p = {p.fX * scale + at.fX, p.fY * scale + at.fY}; if (line.empty() || SkPoint::Distance(line.back(), p) > 0.1f) line.push_back(p); };
    // As many pieces as keep each within a 50th of a pixel, and turn little enough for the light to run along smoothly.
    const auto curve = [&](const SkPoint *p, int order, float w) {
        float bow = 0;
        for (int i = 0; i + 2 <= order; i++) bow = std::max(bow, (p[i] - p[i + 1] - p[i + 1] + p[i + 2]).length() * scale);
        const int n = std::clamp((int)std::ceil(std::sqrt(bow * (order == 3 ? 37.5f : 12.5f))), 2, 64);
        for (int i = 1; i <= n; i++) {
            const float t = (float)i / (float)n, u = 1 - t;
            if (order == 3) to(p[0] * (u * u * u) + p[1] * (3 * u * u * t) + p[2] * (3 * u * t * t) + p[3] * (t * t * t));
            else to((p[0] * (u * u) + p[1] * (2 * u * t * w) + p[2] * (t * t)) * (1 / (u * u + 2 * u * t * w + t * t)));
        }
    };
    SkPath::Iter all(path, false);
    SkPoint p[4];
    for (SkPath::Verb v; (v = all.next(p)) != SkPath::kDone_Verb;) switch (v) {
        case SkPath::kMove_Verb: finish(); to(p[0]); break;
        case SkPath::kLine_Verb: to(p[1]); break;
        case SkPath::kQuad_Verb: curve(p, 2, 1); break;
        case SkPath::kConic_Verb: curve(p, 2, all.conicWeight()); break;
        case SkPath::kCubic_Verb: curve(p, 3, 1); break;
        default: break;
    }
    finish();
}
// For each of n cells in a line, which one has the smallest squared distance, counting the one it already has
// (Felzenszwalb and Huttenlocher, "Distance Transforms of Sampled Functions").
constexpr float kNone = 1e9f;
bool nearest(const float *from, int *to, int n, std::vector<int> &at, std::vector<float> &until) {
    at.resize((size_t)n);
    until.resize((size_t)n + 1);
    int k = -1;
    for (int q = 0; q < n; q++) {
        if (from[q] >= kNone) continue;
        float s = -INFINITY;
        for (; k >= 0; k--) {
            const int v = at[(size_t)k];
            s = (from[q] - from[v] + (float)(q * q - v * v)) / (float)(2 * (q - v));
            if (s > until[(size_t)k]) break;
            s = -INFINITY;
        }
        at[(size_t)++k] = q;
        until[(size_t)k] = s;
    }
    for (int q = 0, j = 0; q < n && k >= 0; q++) {
        while (j < k && until[(size_t)j + 1] < (float)q) j++;
        to[q] = at[(size_t)j];
    }
    return k >= 0;
}
std::shared_ptr<const Outline> measure(const SkPath &path) {
    auto o = std::make_shared<Outline>();
    o->path = path;
    // Further out than this margin, distances are guessed from the nearest known one. Only the shadow looks there.
    constexpr int kMargin = 8;
    const SkRect b = path.getBounds();
    const int w = o->w = (int)std::ceil(b.width() / kFine) + 2 * kMargin, h = o->h = (int)std::ceil(b.height() / kFine) + 2 * kMargin;
    o->left = b.fLeft + (0.5f - kMargin) * kFine;
    o->top = b.fTop + (0.5f - kMargin) * kFine;
    const SkPoint shift = {kMargin - b.fLeft / kFine, kMargin - b.fTop / kFine};
    SkBitmap mask;  // which cells have their middle inside
    mask.allocPixels(SkImageInfo::MakeA8(w, h));
    mask.eraseColor(0);
    SkCanvas canvas(mask);
    canvas.translate(shift.fX, shift.fY);
    canvas.scale(1.f / kFine, 1.f / kFine);
    canvas.drawPath(path, SkPaint());
    std::vector<Edge> edges;
    flatten(path, 1.f / kFine, shift, edges);
    const size_t n = (size_t)w * (size_t)h;
    o->d.assign(n, 0);
    o->nx.assign(n, 0);
    o->ny.assign(n, 0);
    if (edges.empty()) { std::fill(o->d.begin(), o->d.end(), -1e3f); return o; }
    // Returns how far p is from the piece, squared, and the direction out of the shape there.
    const auto reach = [&](const Edge &e, SkPoint p, SkVector &out, SkVector &away) {
        const SkVector along = e.b - e.a, to = p - e.a;
        const float t = std::clamp(to.dot(along) / std::max(along.dot(along), 1e-9f), e.lo, e.hi);
        away = to - along * t;
        out = e.from * (1 - t) + e.to * t;
        // At a sharp corner it is straight away from the corner.
        if ((t <= e.lo || t >= e.hi) && away.dot(away) > 0.01f) out = away;
        return away.dot(away);
    };
    // Where paths overlap, a piece with glass on both sides isn't an edge. Strokes are full of those.
    std::vector<int> piece(n, -1);
    std::vector<float> off(n, kNone);
    const auto inside = [&](int x, int y) { return *mask.getAddr8(x, y) != 0; };
    const auto holds = [&](SkPoint p) { return inside(std::clamp((int)p.fX, 0, w - 1), std::clamp((int)p.fY, 0, h - 1)); };
    const auto steps_of = [](const Edge &e) { return (int)std::ceil(SkPoint::Distance(e.a, e.b) * 1.5f) + 1; };
    for (Edge &e : edges) {
        const int steps = steps_of(e);
        SkVector side = {e.b.fY - e.a.fY, e.a.fX - e.b.fX};
        side.normalize();
        for (int s = 0; s <= steps; s++) {
            const SkPoint p = e.a + (e.b - e.a) * ((float)s / (float)steps);
            if (holds(p + side) && holds(p - side)) continue;
            e.lo = std::min(e.lo, (float)std::max(s - 1, 0) / (float)steps);
            e.hi = std::max(e.hi, (float)std::min(s + 1, steps) / (float)steps);
        }
    }
    // The cells that the edge runs through know which piece that is.
    for (size_t i = 0; i < edges.size(); i++) {
        const Edge &e = edges[i];
        if (e.hi < 0) continue;
        const int steps = steps_of(e);
        for (int s = 0; s <= steps; s++) {
            const float t = (float)s / (float)steps;
            if (t < e.lo || t > e.hi) continue;
            const SkPoint p = e.a + (e.b - e.a) * t;
            const int x = std::clamp((int)p.fX, 1, w - 2), y = std::clamp((int)p.fY, 1, h - 2);
            const bool own = inside(x, y);
            bool edge = false;
            for (int j = -1; j <= 1; j++) for (int k = -1; k <= 1; k++) edge |= inside(x + k, y + j) != own;
            if (!edge) continue;
            SkVector out, away;
            const float far = reach(e, {(float)x + 0.5f, (float)y + 0.5f}, out, away);
            const size_t at = (size_t)(y * w + x);
            if (far < off[at]) off[at] = far, piece[at] = (int)i;
        }
    }
    // Every cell finds the nearest of them, and measures from that piece and its neighbours.
    std::vector<int> above(n, -1);
    in_bands(w, 8 * h, [&](int first, int last) {
        std::vector<float> a((size_t)h), until;
        std::vector<int> to((size_t)h), at;
        for (int x = first; x < last; x++) {
            for (int y = 0; y < h; y++) a[(size_t)y] = piece[(size_t)(y * w + x)] < 0 ? kNone : 0;
            if (nearest(a.data(), to.data(), h, at, until)) for (int y = 0; y < h; y++) above[(size_t)(y * w + x)] = to[(size_t)y];
        }
    });
    std::vector<float> most((size_t)bands(h));
    in_bands(h, 16 * w, [&](int first, int last) {
        std::vector<float> a((size_t)w), until;
        std::vector<int> to((size_t)w), at;
        for (int y = first; y < last; y++) {
            const size_t row = (size_t)(y * w);
            for (int x = 0; x < w; x++) { const int v = above[row + (size_t)x]; a[(size_t)x] = v < 0 ? kNone : (float)((y - v) * (y - v)); }
            if (!nearest(a.data(), to.data(), w, at, until)) { std::fill_n(&o->d[row], w, -1e3f); continue; }
            for (int x = 0; x < w; x++) {
                const int from = to[(size_t)x], i = piece[(size_t)(above[row + (size_t)from] * w + from)];
                const SkPoint p = {(float)x + 0.5f, (float)y + 0.5f};
                SkVector out, other, away, apart;
                float far = reach(edges[(size_t)i], p, out, away);
                const int before = edges[(size_t)i].before, after = edges[(size_t)i].after;
                for (const int k : {before, after, edges[(size_t)before].before, edges[(size_t)after].after}) {
                    if (edges[(size_t)k].hi < 0) continue;
                    if (const float f = reach(edges[(size_t)k], p, other, apart); f < far) far = f, out = other, away = apart;
                }
                bool in = inside(x, y);
                const float d = std::sqrt(far) * kFine;
                // Which side of a piece is outside depends on the way round it was drawn, so that is taken from the mask.
                out.normalize();
                // Right at the edge the mask isn't exact enough, but a step further it is.
                if (far > 0.1f ? (out.dot(away) > 0) == in : inside(std::clamp((int)(p.fX + out.fX), 0, w - 1), std::clamp((int)(p.fY + out.fY), 0, h - 1))) out = -out;
                if (far <= 0.1f) in = out.dot(away) <= 0;
                o->d[row + (size_t)x] = in ? d : -d;
                o->nx[row + (size_t)x] = out.fX;
                o->ny[row + (size_t)x] = out.fY;
                if (in) most[(size_t)(first / kBand)] = std::max(most[(size_t)(first / kBand)], d);
            }
        }
    });
    o->thick = 2 * *std::max_element(most.begin(), most.end());
    return o;
}
// Whether two outlines are the same but for rounding, as when an app works one out anew at every place.
bool alike(const SkPath &a, const SkPath &b) {
    const auto p = a.points(), q = b.points();
    const auto v = a.verbs(), w = b.verbs();
    if (p.size() != q.size() || v.size() != w.size() || !std::equal(v.begin(), v.end(), w.begin())) return false;
    for (size_t i = 0; i < p.size(); i++) if (std::fabs(p[i].fX - q[i].fX) > 0.03f || std::fabs(p[i].fY - q[i].fY) > 0.03f) return false;
    return true;
}
struct Prepared {
    float cx, cy, hx, hy, r, size, bend, zone;
    bool turned;
    const Outline *outline = nullptr;  // from the corner (cx - hx, cy - hy)
    float grain = 1;  // how many times larger than `outline` it is
    float r2, ease2;  // for the lower half
    float ease;  // 0 for circular corners; more for corners that ease into the sides
    float reach = 0;  // how far a capsule's ends ease into the long sides, in radii; 0 for plain round ends
};
Prepared prepare(const GlassShape &s, const Outline *outline, float scale, bool clear) {
    Prepared q;
    if (outline) q.grain = grain_of(s.outline);
    q.cx = s.rect.centerX(); q.cy = s.rect.centerY();
    q.hx = s.rect.width() / 2; q.hy = s.rect.height() / 2;
    q.turned = s.turned;
    if (q.turned) q.hx = q.hy = q.hx * 0.70710678f;
    float half = std::min(q.hx, q.hy);
    // Corners with room to spare start 7% earlier and are fuller in the middle.
    auto corner = [&](float radius, float &r_out, float &ease_out) {
    float r = std::min(radius, half), ease = r > 0 ? std::min(1.07f, half / r) : 1;
    r_out = r * ease;
    // With this much at 45 degrees, the outline is that of |x|^p + |y|^p = 1 for p = 2 + 3.5 (ease - 1), near enough.
    ease_out = 1 - std::pow(2.f, 1 / (2 + (ease - 1) * 3.5f) - 0.5f);
    };
    corner(s.radius, q.r, q.ease);
    corner(s.low, q.r2, q.ease2);
    if (s.eased && !s.turned && q.hx > q.hy && std::min(q.r, q.r2) > 0.995f * q.hy) q.reach = std::min(q.hx / q.hy, 1.5287f);
    q.size = (outline ? outline->thick * q.grain : 2 * half) / scale;
    q.outline = outline;
    // Small regular glass bends less than clear glass, large glass the same.
    float big = clear ? 1 : largeness(q.size);
    q.bend = std::min(mix(0.5f, 0.65f, big) * q.size, 59.2f) * scale;
    q.zone = std::min(mix(0.27f, 0.364f, big) * q.size, 20.2f) * scale;
    return q;
}
struct Field { alignas(64) float d[kRun], nx[kRun], ny[kRun], bend[kRun], zone[kRun]; };

// Signed distance, positive inside, and the unit direction out of the shape, for the pixels from (x, y) rightwards.
SR_CLONES void distances_turned(const Prepared &s, float x, float y, float step, Field &f) {
    const float c = 0.70710678f, in = s.hx - s.r, r = s.r, uy = y - s.cy, x0 = x - s.cx, bend = s.bend, zone = s.zone;
    for (int i = 0; i < kRun; i++) {
        float ux = x0 + (float)i * step, a = (ux + uy) * c, b = (uy - ux) * c;  // along the sides of the square
        float qa = std::fabs(a) - in, qb = std::fabs(b) - in, sa = a < 0 ? -1.f : 1.f, sb = b < 0 ? -1.f : 1.f;
        float aa = std::max(qa, 0.f), ab = std::max(qb, 0.f), o = std::sqrt(aa * aa + ab * ab + 1e-9f), inv = 1 / o;
        bool corner = qa > 0 && qb > 0, side = qa > qb;
        f.d[i] = corner ? r - o : r - (side ? qa : qb);
        float na = corner ? sa * aa * inv : side ? sa : 0.f, nb = corner ? sb * ab * inv : side ? 0.f : sb;
        f.nx[i] = (na - nb) * c;
        f.ny[i] = (na + nb) * c;
        f.bend[i] = bend;
        f.zone[i] = zone;
    }
}
SR_CLONES void distances_upright(const Prepared &s, float x, float y, float step, Field &f) {
    const float uy = y - s.cy, r = uy < 0 ? s.r : s.r2, qy = std::fabs(uy) - (s.hy - r), sy = uy < 0 ? -1.f : 1.f, ix = s.hx - r, x0 = x - s.cx;
    const float ay = std::max(qy, 0.f), ease = (uy < 0 ? s.ease : s.ease2) * 4, bend = s.bend, zone = s.zone;
    for (int i = 0; i < kRun; i++) {
        float ux = x0 + (float)i * step, qx = std::fabs(ux) - ix, sx = ux < 0 ? -1.f : 1.f;
        float ax = std::max(qx, 0.f), o2 = ax * ax + ay * ay + 1e-9f, o = std::sqrt(o2), inv = 1 / o;
        float bulge = ax * ax * ay * ay / (o2 * o2);  // 0 at the ends of the corner, 1/4 at 45 degrees
        bool corner = qx > 0 && qy > 0, side = qx > qy;
        f.d[i] = corner ? r - o * (1 - ease * bulge) : r - (side ? qx : qy);
        f.nx[i] = corner ? sx * ax * inv : side ? sx : 0.f;
        f.ny[i] = corner ? sy * ay * inv : side ? 0.f : sy;
        f.bend[i] = bend;
        f.zone[i] = zone;
    }
}
// A capsule whose ends begin to curve earlier: half circles, stretched along the sides where they meet them. Within 0.1 point
// of the outlines of the tab bar, toolbar and search field on iOS 27.2.
SR_CLONES void distances_eased(const Prepared &s, float x, float y, float step, Field &f) {
    const float r = s.hy, inv_r = 1 / r, uy = y - s.cy, ay = std::fabs(uy), sy = uy < 0 ? -1.f : 1.f, x0 = x - s.cx, bend = s.bend, zone = s.zone;
    const float from = 0.35f, c = (s.reach - 1) / ((s.reach - from) * (s.reach - from)), reach = s.reach, hx = s.hx;
    for (int i = 0; i < kRun; i++) {
        float ux = x0 + (float)i * step, sx = ux < 0 ? -1.f : 1.f, v = (hx - std::fabs(ux)) * inv_r;  // from the end, in radii
        float w = std::max(v - from, 0.f), ax = v < reach ? std::max(r * (1 - v + c * w * w), 0.f) : 0.f, nx = ax * (1 - 2 * c * w);
        float o = std::sqrt(ax * ax + ay * ay + 1e-9f), inv = 1 / std::sqrt(nx * nx + ay * ay + 1e-9f);
        f.d[i] = std::min(r - o, r * std::max(v, 0.f) + (v < 0 ? 1e9f : 0.f));
        f.nx[i] = sx * nx * inv;
        f.ny[i] = sy * ay * inv;
        f.bend[i] = bend;
        f.zone[i] = zone;
    }
}
SR_CLONES void distances_drawn(const Prepared &s, float x, float y, float step, Field &f) {
    const Outline &o = *s.outline;
    const float grain = s.grain, cell = kFine * grain, inv = 1 / cell;
    const float right = (float)(o.w - 1), x0 = (x - (s.cx - s.hx) - o.left * grain) * inv, by = step * inv, v0 = (y - (s.cy - s.hy) - o.top * grain) * inv;
    const float v = std::clamp(v0, 0.f, (float)(o.h - 1)), dy = v0 - v;
    const int j = std::min((int)v, o.h - 2);
    const float t = v - (float)j, bend = s.bend, zone = s.zone;
    const float *d = &o.d[(size_t)(j * o.w)], *nx = &o.nx[(size_t)(j * o.w)], *ny = &o.ny[(size_t)(j * o.w)];
    const int w = o.w;
    for (int i = 0; i < kRun; i++) {
        const float u0 = x0 + (float)i * by, u = std::min(std::max(u0, 0.f), right), dx = u0 - u;
        const int k = std::min((int)u, w - 2);
        const float r = u - (float)k, a = (1 - r) * (1 - t), b = r * (1 - t), c = (1 - r) * t, e = r * t;
        f.d[i] = (d[k] * a + d[k + 1] * b + d[k + w] * c + d[k + w + 1] * e) * grain - std::sqrt(dx * dx + dy * dy) * cell;
        // Where two sides meet in the middle these are shorter, which softens the crease.
        f.nx[i] = nx[k] * a + nx[k + 1] * b + nx[k + w] * c + nx[k + w + 1] * e;
        f.ny[i] = ny[k] * a + ny[k + 1] * b + ny[k + w] * c + ny[k + w + 1] * e;
        f.bend[i] = bend;
        f.zone[i] = zone;
    }
}
void distances(const Prepared &s, float x, float y, float step, Field &f) {
    if (s.outline) distances_drawn(s, x, y, step, f);
    else if (s.turned) distances_turned(s, x, y, step, f);
    else if (s.reach > 1) distances_eased(s, x, y, step, f);
    else distances_upright(s, x, y, step, f);
}
// Joins shape e into d, flowing together over a distance of k.
SR_CLONES void join(Field &d, const Field &e, float k) {
    const float inv = 1 / std::max(k, 1e-3f);
    for (int i = 0; i < kRun; i++) {
        float t = std::min(std::max(0.5f + 0.5f * (e.d[i] - d.d[i]) * inv, 0.f), 1.f);
        // Only edges that face each other flow together. Shapes on top of each other keep their outline, as they do on iOS 27.2.
        float facing = std::min(std::max(0.5f - 0.5f * (d.nx[i] * e.nx[i] + d.ny[i] * e.ny[i]), 0.f), 1.f);
        float further = std::max(d.d[i], e.d[i]);
        d.d[i] = further + (d.d[i] + (e.d[i] - d.d[i]) * t + k * t * (1 - t) - further) * facing;
        d.nx[i] += (e.nx[i] - d.nx[i]) * t;
        d.ny[i] += (e.ny[i] - d.ny[i]) * t;
        d.bend[i] += (e.bend[i] - d.bend[i]) * t;
        d.zone[i] += (e.zone[i] - d.zone[i]) * t;
    }
}
// Joins an arrow into d, with the two inner corners filled in.
SR_CLONES void attach(Field &d, const Field &e, float k) {
    const float inv = 1 / k;
    for (int i = 0; i < kRun; i++) {
        float t = std::min(std::max(0.5f + 0.5f * (e.d[i] - d.d[i]) * inv, 0.f), 1.f);
        // Deep inside there is no seam.
        float near = std::min(std::max(1 - std::max(d.d[i], e.d[i]) * inv, 0.f), 1.f);
        d.d[i] += (e.d[i] - d.d[i]) * t + k * t * (1 - t) * near;
        d.nx[i] += (e.nx[i] - d.nx[i]) * t;
        d.ny[i] += (e.ny[i] - d.ny[i]) * t;
    }
}
// The lifted lens, fitted to recordings of tab bars on iOS 27.2 (for one, test-apps/06-store-uikit, tab-drag-light.mp4). It
// bends two things apart. What it lies on is read from further out, so what surrounds the lens shows in the rim. Its contents,
// drawn after SR_GLASS_LENS_BELOW, are read from further in, so they stretch to the rim. The colours are split along the rim.
struct LensCurves {
    static constexpr float kDepth = 16.1f;  // points, for a lens 71.5 points high
    Curve shift{[](float u) { return table(u, kShift); }}, split{[](float u) { return table(u, kSplit); }}, dim{[](float u) { return table(u, kDim); }};
    // At 0, 1/13, ... of the depth, in points (dim: of 1)
    static constexpr float kShift[14] = {0, 0.77f, 2.48f, 4.18f, 4.95f, 4.03f, 3.65f, 3.41f, 3.05f, 2.4f, 1.5f, 0.8f, 0.3f, 0};
    static constexpr float kSplit[14] = {5.73f, 5.73f, 5.73f, 5.73f, 5.73f, 5.7f, 5.57f, 3.92f, 2.6f, 1.7f, 0.6f, 0, 0, 0};
    static constexpr float kDim[14] = {0, 0.004f, 0.016f, 0.033f, 0.044f, 0.052f, 0.06f, 0.063f, 0.057f, 0.047f, 0.035f, 0.024f, 0.013f, 0};
    // The same for the contents. These are split the other way round.
    static constexpr float kInner = 10.5f;
    Curve pull{[](float u) { return table(u, kPull); }};
    static constexpr float kPull[14] = {10.4f, 9.45f, 8.15f, 6.95f, 5.95f, 4.75f, 3.95f, 3.15f, 2.4f, 1.8f, 1.2f, 0.65f, 0.2f, 0};
    static constexpr float kInnerSplit = 3;
    static float table(float u, const float *t) {
        float at = u * 13;
        int i = std::min((int)at, 12);
        return mix(t[i], t[i + 1], at - (float)i);
    }
};
constexpr int kFringes = 7;
// Of the reads at -3...3 steps along the rim, out of 256.
constexpr uint32_t kFringe[3][kFringes] = {{0, 10, 23, 44, 51, 62, 66}, {13, 26, 51, 76, 51, 26, 13}, {66, 62, 51, 44, 23, 10, 0}};
SR_CLONES void lens_bevel(const Field &f, const LensCurves &k, float depth, float px, int16_t *__restrict sx, int16_t *__restrict sy, int16_t *__restrict tx, int16_t *__restrict ty, uint8_t *__restrict dim) {
    const float inv = Curve::N / depth, far = px * 64, step = px * 64 / 3;
    for (int i = 0; i < kRun; i++) {
        float at = std::min(std::max(f.d[i], 0.f) * inv, (float)Curve::N);
        int j = (int)at;
        float t = at - (float)j, s = mix(k.shift.v[j], k.shift.v[j + 1], t) * far, c = mix(k.split.v[j], k.split.v[j + 1], t) * step;
        sx[i] = (int16_t)(int)(f.nx[i] * s);
        sy[i] = (int16_t)(int)(f.ny[i] * s);
        tx[i] = (int16_t)(int)(f.ny[i] * c);
        ty[i] = (int16_t)(int)(-f.nx[i] * c);
        dim[i] = (uint8_t)(int)(mix(k.dim.v[j], k.dim.v[j + 1], t) * std::max(-f.ny[i], 0.f) * 255 + 0.5f);
    }
}
SR_CLONES void lens_pull(const Field &f, const LensCurves &k, float px, int16_t *__restrict sx, int16_t *__restrict sy, int16_t *__restrict tx, int16_t *__restrict ty) {
    const float inv = Curve::N / (LensCurves::kInner * px), far = px * 64, step = px * 64 / 3 * LensCurves::kInnerSplit;
    for (int i = 0; i < kRun; i++) {
        float at = std::min(std::max(f.d[i], 0.f) * inv, (float)Curve::N);
        int j = (int)at;
        float s = mix(k.pull.v[j], k.pull.v[j + 1], at - (float)j) * far, c = (1 - at * (1.f / Curve::N)) * step;
        sx[i] = (int16_t)(int)(-f.nx[i] * s);
        sy[i] = (int16_t)(int)(-f.ny[i] * s);
        tx[i] = (int16_t)(int)(-f.ny[i] * c);
        ty[i] = (int16_t)(int)(f.nx[i] * c);
    }
}
struct Optics {
    const Curve *rim;  // by depth, 0...7 points
    float per_px;      // points per pixel
    float top;         // strength of the outline where it faces up or down
    float inset;       // how much of a pixel on the edge stays uncovered
    bool sinks;        // the outline also darkens the pixel inside
};
SR_CLONES void bevel(const Field &f, const Optics &o, int16_t *__restrict sx, int16_t *__restrict sy, uint8_t *__restrict rim, uint8_t *__restrict cover, uint8_t *__restrict ink) {
    alignas(64) float light[kRun];
    for (int i = 0; i < kRun; i++) {
        float in = std::min(std::max(f.d[i] + 0.5f - o.inset, 0.f), 1.f), depth = std::max(f.d[i], 0.f), up = std::fabs(f.ny[i]);
        // A lens with a circular bevel `zone` wide.
        float t = std::max(1 - depth / f.zone[i], 0.f), shift = f.bend[i] * (1 - std::sqrt(std::max(1 - t * t, 0.f)));
        shift = in > 0 ? shift : 0.f;
        sx[i] = (int16_t)(int)(-f.nx[i] * shift * 64);
        sy[i] = (int16_t)(int)(-f.ny[i] * shift * 64);
        cover[i] = (uint8_t)(int)(in * 255 + 0.5f);
        float up2 = up * up, up4 = up2 * up2;
        light[i] = 0.28f * up + 0.72f * up4 * up4 * up2;
        // Outside: 1 over the first third of a point, 0.5 over the second. Strongest where it faces sideways.
        float out = std::max(-f.d[i], 0.f) * o.per_px * 3, line = std::max(std::min(1.25f - 0.5f * out, 1.f), 0.f);
        float facing = std::min(up * std::sqrt(std::sqrt(up)) * (1.12f - 0.12f * up), 1.f);
        // On light glass it also reaches the first pixel inside, see shade().
        const float first = o.top > 0 && o.sinks ? std::min(std::max(std::min(f.d[i] - 0.2f, 1.2f - f.d[i]) * (1 / 0.3f), 0.f), 1.f) : 0.f, soft = line * (0.6f + (o.top - 0.6f) * facing);
        ink[i] = (uint8_t)(int)((in < 1 ? soft + (1 - soft) * first : first) * 255 + 0.5f);
    }
    for (int i = 0; i < kRun; i++) {
        float at = std::min(std::max(f.d[i] * o.per_px * (1 / 7.f), 0.f), 1.f) * Curve::N;
        int j = (int)at;
        light[i] = f.d[i] > -0.5f ? light[i] * mix(o.rim->v[j], o.rim->v[j + 1], at - (float)j) : 0.f;
        rim[i] = (uint8_t)(int)(light[i] * (255 / kRimMost) + 0.5f);
    }
}

// One row of a picture four times larger, `t` of the way from row a to row b.
SR_CLONES void enlarge_row(const float *a, const float *b, float t, uint8_t *out, int n) {
    const int whole = n / 4;
    auto at = [&](int i, int k) {
        const float l = a[i] * (1 - t) + b[i] * t, r = a[i + 1] * (1 - t) + b[i + 1] * t;
        return (uint8_t)(int)(l + (r - l) * (float)k * 0.25f + 0.5f);
    };
    for (int i = 0; i < whole; i++) for (int k = 0; k < 4; k++) out[4 * i + k] = at(i, k);
    for (int x = 4 * whole; x < n; x++) out[x] = at(whole, x - 4 * whole);
}

// The longest run of columns with the value `want`.
std::pair<int, int> longest(int from, int to, const uint8_t *v, uint8_t want) {
    int a = to, b = to, start = -1;
    const uint64_t all = 0x0101010101010101u * want;
    for (int x = from; x <= to; x++) {
        // Eight at a time inside a run.
        for (uint64_t eight; start >= 0 && x + 8 <= to; x += 8) {
            std::memcpy(&eight, v + x, 8);
            if (eight != all) break;
        }
        bool on = x < to && v[x] == want;
        if (on && start < 0) start = x;
        if (!on && start >= 0) {
            if (x - start > b - a) { a = start; b = x; }
            start = -1;
        }
    }
    return {a, b};
}

// Only for the part inside `sight`, the whole screen if the glass isn't much larger than that.
void build_map(Map &m, const std::vector<GlassShape> &shapes, const GlassStyle &st, SkIRect sight) {
    std::vector<std::shared_ptr<const Outline>> outlines;
    for (auto &s : shapes) {
        if (s.outline.isEmpty()) { outlines.push_back(nullptr); continue; }
        // Most often only other pieces of the group have changed, or the place.
        const float grain = grain_of(s.outline);
        const SkPath path = s.outline.makeTransform(SkMatrix::Scale(1 / grain, 1 / grain));
        const auto old = std::find_if(m.outlines.begin(), m.outlines.end(), [&](auto &o) { return o && alike(o->path, path); });
        outlines.push_back(old == m.outlines.end() ? measure(path) : *old);
    }
    m.outlines = std::move(outlines);
    static const Curve cdf([](float u) { return u < 0.02f ? 0.f : 0.5f * std::erfc(-(u * 6 - 3) * 0.70710678f); });  // -3...3 sigma
    static const Curve rims[5] = {Curve([](float u) { return rim_light(0, u * 21); }), Curve([](float u) { return rim_light(1, u * 21); }), Curve([](float u) { return rim_light(2, u * 21); }),
                                 Curve([](float u) { return rim_light(3, u * 21); }), Curve([](float u) { return rim_light(4, u * 21); })};
    const bool lens = st.kind == SR_GLASS_LENS, clear = st.kind == SR_GLASS_CLEAR || lens, keyboard = st.kind == SR_GLASS_KEYBOARD;
    static const LensCurves curves;
    const float px = st.scale, k = st.merge * px;
    std::vector<Prepared> p;
    SkRect all = SkRect::MakeEmpty();
    float size = 0;
    for (size_t i = 0; i < shapes.size(); i++) { auto &s = shapes[i]; p.push_back(prepare(s, m.outlines[i].get(), px, clear)); if (lens) p.back().reach = 0; all.join(s.rect); size = std::max(size, p.back().size); }
    // An arrow is part of the shape before it and bends like it. Its foot is rounded, whatever is merged.
    for (size_t i = 1; i < p.size(); i++) if (p[i].turned) { p[i].bend = p[i - 1].bend; p[i].zone = p[i - 1].zone; }

    // Pieces can be spread over the whole screen. Those further away from a run than `seen` and where they flow together don't
    // change what can be seen there. Returns false if none are nearer, and then there is nothing.
    const bool scattered = p.size() > 1 && std::none_of(p.begin(), p.end(), [](auto &q) { return q.turned; });
    auto field = [&](float x, float y, float step, float seen, Field &f) {
        alignas(64) Field g;
        bool any = false;
        for (size_t i = 0; i < p.size(); i++) {
            const Prepared &q = p[i];
            if (scattered) {
                const float across = std::max({q.cx - q.hx - (x + (kRun - 1) * step), x - q.cx - q.hx, 0.f}), along = std::max(std::fabs(y - q.cy) - q.hy, 0.f), far = seen + k;
                if (across * across + along * along > far * far) continue;
            }
            distances(q, x, y, step, any ? g : f);
            if (any) { if (q.turned) attach(f, g, 4 * px); else join(f, g, k); }
            any = true;
        }
        return any;
    };
    // Rows are built in whole runs, so round the width up; the extra columns are empty.
    m.box = all.makeOutset(px, px).roundOut();
    if (!m.box.intersect(sight)) m.box.setXYWH(sight.fLeft, sight.fTop, kRun, 1);
    m.box.fRight = m.box.fLeft + (m.box.width() + kRun - 1) / kRun * kRun;
    const int w = m.box.width(), h = m.box.height();
    // Smaller lenses have a smaller bevel.
    const float bevels = px * std::min(size / 71.5f, 1.f), lens_depth = LensCurves::kDepth * bevels;
    // The rows further than `deep` from the upper and lower edges, in device pixels.
    const auto alike = [&](float deep, float dy, int top, int rows) {
        if (p.size() != 1 || p[0].turned || p[0].outline) return std::pair{0, 0};
        deep = std::max({deep, p[0].r, p[0].r2}) + 2;
        return std::pair{std::clamp((int)std::ceil(p[0].cy - p[0].hy + dy + deep) - top, 0, rows), std::clamp((int)std::floor(p[0].cy + p[0].hy + dy - deep) - top, 0, rows)};
    };
    const auto [same_from, same_to] = alike(std::max({p[0].zone, lens ? lens_depth : 0.f, 7 * px}), 0, m.box.fTop, h);
    const size_t stored = (size_t)w * (size_t)share_rows(m.line, h, same_from, same_to);
    for (auto *v : {&m.sx, &m.sy}) v->resize(stored);
    for (auto *v : {&m.rim, &m.cover, &m.ink}) v->resize(stored);
    for (auto *v : {&m.tx, &m.ty, &m.in_sx, &m.in_sy, &m.in_tx, &m.in_ty}) v->resize(lens ? stored : 0);
    m.dim.resize(m.tx.size());
    m.rows.assign((size_t)h, {w, 0, 0, 0, 0, 0});
    static const Curve lens_rim([](float u) { float d = std::fabs(u * 7 - 1.25f); return 0.055f * unit(1.8f - 1.8f * d); });
    const Optics o{&(lens ? lens_rim : rims[clear ? 2 : (keyboard ? 3 : 0) + (st.dark ? 1 : 0)]), 1 / px, lens ? 0.22f : clear || st.dark ? 0.f : 0.19f, clear || keyboard ? 0.f : st.dark ? 0.15f : 0.f, !clear && !keyboard && !st.dark};
    const float pr = std::max(p[0].r, p[0].r2), px_r = p[0].reach > 1 ? p[0].reach * p[0].hy : pr;  // how far the corners reach down and along
    in_bands(h, 4 * w, [&, from = same_from, to = same_to](int first, int last) { for (int y = first; y < last; y++) {
        Map::Row &r = m.rows[(size_t)y];
        if (y > from && y < to) continue;  // like the one above, see below
        static thread_local std::vector<uint8_t> flat;
        flat.resize((size_t)w);
        alignas(64) Field f;
        const size_t row = (size_t)m.line[(size_t)y] * (size_t)w;
        int before = -1;
        for (int x = 0; x < w; x += kRun) {
            const size_t at = row + (size_t)x;
            const float X = (float)(m.box.fLeft + x) + 0.5f, Y = (float)(m.box.fTop + y) + 0.5f;
            // Between the corners of a single shape, everything depends on the row alone.
            const float qy = std::fabs(Y - p[0].cy) - (p[0].hy - pr), qx = std::max(std::fabs(X - p[0].cx), std::fabs(X + kRun - 1 - p[0].cx)) - (p[0].hx - px_r);
            const bool straight = p.size() == 1 && !p[0].outline && qx <= std::min(qy, 0.f);
            if (straight && before >= 0) {
                for (auto *v : {&m.sx, &m.sy}) std::memcpy(&(*v)[at], &(*v)[row + (size_t)before], kRun * sizeof(int16_t));
                for (auto *v : {&m.rim, &m.cover, &m.ink}) std::memcpy(&(*v)[at], &(*v)[row + (size_t)before], kRun);
                if (lens) {
                    for (auto *v : {&m.tx, &m.ty, &m.in_sx, &m.in_sy, &m.in_tx, &m.in_ty}) std::memcpy(&(*v)[at], &(*v)[row + (size_t)before], kRun * sizeof(int16_t));
                    std::memcpy(&m.dim[at], &m.dim[row + (size_t)before], kRun);
                }
                std::memcpy(&flat[(size_t)x], &flat[(size_t)before], kRun);
                continue;
            }
            if (straight) before = x;
            if (!field(X, Y, 1, 2 * px + 2, f)) {
                for (auto *v : {&m.sx, &m.sy}) std::fill_n(&(*v)[at], kRun, 0);
                for (auto *v : {&m.rim, &m.cover, &m.ink}) std::fill_n(&(*v)[at], kRun, 0);
                std::fill_n(&flat[(size_t)x], kRun, 0);
                continue;
            }
            bevel(f, o, &m.sx[at], &m.sy[at], &m.rim[at], &m.cover[at], &m.ink[at]);
            if (lens) lens_bevel(f, curves, lens_depth, bevels, &m.sx[at], &m.sy[at], &m.tx[at], &m.ty[at], &m.dim[at]);
            if (lens) lens_pull(f, curves, bevels, &m.in_sx[at], &m.in_sy[at], &m.in_tx[at], &m.in_ty[at]);
            if (st.light == SR_GLASS_WITHOUT_LIGHT || (keyboard && Y > p[0].cy)) std::memset(&m.rim[at], 0, kRun);  // none along the edge of the screen
            for (int i = 0; i < kRun; i++) flat[(size_t)(x + i)] = (uint8_t)((f.d[i] >= (lens ? lens_depth : f.zone[i])) & (m.rim[at + (size_t)i] == 0));
        }
        const uint8_t *c = &m.cover[row], *ink = &m.ink[row];
        while (r.last < w && !c[r.last] && !ink[r.last]) r.last++;
        r.first = r.last;
        r.last = w;
        while (r.last > r.first && !c[r.last - 1] && !ink[r.last - 1]) r.last--;
        std::tie(r.flat_first, r.flat_last) = longest(r.first, r.last, flat.data(), 1);
        std::tie(r.solid_first, r.solid_last) = longest(r.first, r.last, c, 255);
    } });
    for (int y = same_from + 1; y < same_to; y++) m.rows[(size_t)y] = m.rows[(size_t)y - 1];

    m.shade.clear();
    m.shade_rows.clear();
    m.inner.clear();
    m.inner_rows.clear();
    if ((clear && !lens) || keyboard || st.light == SR_GLASS_ONLY_LIGHT) return;
    const float big = largeness(size);
    const Shadow sh = lens ? Shadow{0.054f, 2.5f * px, 8.4f * px} : Shadow{mix(0.016f, st.dark ? 0.165f : 0.12f, big), mix(4, 18.5f, big) * px, mix(4, 8, big) * px};
    const float spread = 2.1f * sh.sigma;
    m.shadow_box = all.makeOffset(0, sh.dy).makeOutset(spread, spread).roundOut();
    if (!m.shadow_box.intersect(sight)) m.shadow_box.setXYWH(sight.fLeft, sight.fTop, 1, 1);
    const int sw = m.shadow_box.width(), shh = m.shadow_box.height();
    // Smooth enough to compute at every fourth pixel.
    constexpr int kStep = 4;
    // The shape in `box`, moved by the shadow's dy, `inset` smaller and blurred. A negative alpha gives what is outside of it.
    // Returns the width of a row of `coarse`, and the rows of the box that are alike.
    std::vector<float> coarse;
    const auto blurred = [&](const SkIRect &box, const Shadow &s, float inset) {
        const int cw = (box.width() / kStep + 2 + kRun - 1) / kRun * kRun, ch = box.height() / kStep + 2;
        coarse.resize((size_t)cw * (size_t)ch);
        // It has its full strength 3 sigma inside the edge. One step of margin, because it is made at every fourth row.
        const auto same = alike(inset + 3 * s.sigma + 2 * kStep, s.dy, box.fTop, box.height());
        const auto deep = [&](int y) { return y * kStep > same.first + kStep && y * kStep < same.second - kStep; };
        // Columns this far from the middle have neither a corner nor a side within reach, so each row has one value there.
        const float plain = p.size() == 1 && !p[0].turned && !p[0].outline ? p[0].hx - std::max(px_r, inset + 3 * s.sigma) - 1 : 0;
        in_bands(ch, 16 * cw, [&](int first, int last) { for (int y = first; y < last; y++)
            for (int x = 0, before = -1; !deep(y) && x < cw; x += kRun) {
                const float left = (float)(box.fLeft + x * kStep) + 0.5f - p[0].cx, right = left + (kRun - 1) * kStep;
                if (std::max(-left, right) < plain) {
                    if (before >= 0) { std::copy_n(&coarse[(size_t)y * (size_t)cw + (size_t)before], kRun, &coarse[(size_t)y * (size_t)cw + (size_t)x]); continue; }
                    before = x;
                }
                alignas(64) Field f;
                float *to = &coarse[(size_t)y * (size_t)cw + (size_t)x];
                const float slope = (s.alpha < 0 ? -1 : 1) / (s.sigma * 6), strength = std::fabs(s.alpha) * 255;
                if (!field((float)(box.fLeft + x * kStep) + 0.5f, (float)(box.fTop + y * kStep) + 0.5f - s.dy, kStep, 3 * s.sigma, f)) { std::fill_n(to, kRun, s.alpha < 0 ? strength : 0); continue; }
                for (int i = 0; i < kRun; i++) {
                    float at = unit((f.d[i] - inset) * slope + 0.5f) * Curve::N;
                    int j = (int)at;
                    to[i] = mix(cdf.v[j], cdf.v[j + 1], at - (float)j) * strength;
                }
            }
        });
        for (int y = 1; y < ch; y++) if (deep(y)) std::copy_n(&coarse[(size_t)(y - 1) * (size_t)cw], cw, &coarse[(size_t)y * (size_t)cw]);
        return std::pair{cw, same};
    };
    if (!lens) {
        // Apple's glass is about 2% darker within 7 points of its sides and 16 of its upper edge, as if it had an edge that throws
        // a shadow on it. Measured on plain grays, page "flip" of test app 14.
        const auto [cw, same] = blurred(m.box, {st.dark ? -0.022f : -0.017f, 2.6f * px, 8 * px}, 7 * px);
        m.inner.resize((size_t)w * (size_t)share_rows(m.inner_line, h, same.first, same.second));
        m.inner_rows.assign((size_t)h, {0, w, 0, 0, 0, 0});
        in_bands(h, w, [&, cw = cw, same = same](int first, int last) { for (int y = first; y < last; y++) {
            if (y > same.first && y < same.second) continue;
            uint8_t *row = &m.inner[(size_t)m.inner_line[(size_t)y] * (size_t)w];
            const float *a = &coarse[(size_t)(y / kStep) * (size_t)cw];
            enlarge_row(a, a + cw, (float)(y % kStep) / kStep, row, w);
            Map::Row &r = m.inner_rows[(size_t)y];
            std::tie(r.solid_first, r.solid_last) = longest(0, w, row, 0);
        } });
        for (int y = same.first + 1; y < same.second; y++) m.inner_rows[(size_t)y] = m.inner_rows[(size_t)y - 1];
    }
    const auto [cw, deep_rows] = blurred(m.shadow_box, sh, 0);
    const auto [deep_from, deep_to] = deep_rows;
    // Rows are alike where both the shadow and the glass that covers it are.
    const int to_glass = m.shadow_box.fTop - m.box.fTop, shade_from = std::max(deep_from, same_from - to_glass), shade_to = std::min(deep_to, same_to - to_glass);
    m.shade.resize((size_t)sw * (size_t)share_rows(m.shade_line, shh, shade_from, shade_to));
    m.shade_rows.assign((size_t)shh, {0, 0, 0, 0, 0, 0});
    in_bands(shh, 4 * sw, [&, cw = cw, from = shade_from, to = shade_to](int first, int last) { for (int y = first; y < last; y++) {
        if (y > from && y < to) continue;
        uint8_t *row = &m.shade[(size_t)m.shade_line[(size_t)y] * (size_t)sw];
        const float *a = &coarse[(size_t)(y / kStep) * (size_t)cw];
        enlarge_row(a, a + cw, (float)(y % kStep) / kStep, row, sw);
        Map::Row &r = m.shade_rows[(size_t)y];
        while (r.last < sw && !row[r.last]) r.last++;
        r.first = r.last;
        r.last = sw;
        while (r.last > r.first && !row[r.last - 1]) r.last--;
        r.solid_first = r.solid_last = r.last;
        // None under the glass itself; at its soft edge, only the part outside.
        const int gy = m.shadow_box.fTop + y - m.box.fTop, shift = m.shadow_box.fLeft - m.box.fLeft;
        if (gy < 0 || gy >= h) continue;
        const Map::Row &g = m.rows[(size_t)gy];
        if (g.solid_last > g.solid_first) { r.solid_first = g.solid_first - shift; r.solid_last = g.solid_last - shift; }
        const uint8_t *c = &m.cover[(size_t)m.line[(size_t)gy] * (size_t)w];
        for (int x = std::max(g.first, shift); x < std::min(g.last, sw + shift); x++) {
            if (x == g.solid_first && g.solid_last > x) x = g.solid_last;
            if (x < std::min(g.last, sw + shift)) row[x - shift] = (uint8_t)((row[x - shift] * (255 - c[x]) + 127) / 255);
        }
    } });
    for (int y = shade_from + 1; y < shade_to; y++) m.shade_rows[(size_t)y] = m.shade_rows[(size_t)y - 1];
}

// --------------------------------------------------------------- blurring
SR_CLONES void soften_row(const uint8_t *__restrict a, const uint8_t *__restrict b, const uint8_t *__restrict c, uint8_t *__restrict out, int bytes) {
    // In bytes throughout: the average of a and c rounded down, then with b rounded up.
    for (int i = 0; i < bytes; i++) {
        uint8_t t = (uint8_t)((a[i] & c[i]) + ((a[i] ^ c[i]) >> 1));
        out[i] = (uint8_t)((t | b[i]) - ((t ^ b[i]) >> 1));
    }
}
// 1-2-1 each way, of pixels `gap` apart, for the part of the picture inside `part`. The rest is left undefined.
template <typename Source> void soften(const Source &in, SkIRect part, Bits &out, int gap = 1) {
    out.size(in.w, in.h);
    if (!part.intersect(SkIRect::MakeWH(in.w, in.h))) return;
    const int from = std::max(0, part.fLeft - gap), to = std::min(in.w, part.fRight + gap), bytes = (to - from) * 4;
    in_bands(part.height(), part.width(), [&](int first, int last) {
        static thread_local std::vector<uint32_t> line;
        line.resize((size_t)(in.w + 2 * gap));
        for (int y = part.fTop + first; y < part.fTop + last; y++) {
        soften_row((const uint8_t *)(in.row(std::max(0, y - gap)) + from), (const uint8_t *)(in.row(y) + from),
                   (const uint8_t *)(in.row(std::min(in.h - 1, y + gap)) + from), (uint8_t *)(line.data() + gap), bytes);
        for (int i = 0; i < gap; i++) {
            line[(size_t)i] = line[(size_t)gap];
            line[(size_t)(to - from + gap + i)] = line[(size_t)(to - from + gap - 1)];
        }
        auto *l = (const uint8_t *)line.data();
        soften_row(l, l + 4 * gap, l + 8 * gap, (uint8_t *)(out.row(y) + from), bytes);
        }
    });
}
SR_CLONES void halve_row(const uint32_t *__restrict a, const uint32_t *__restrict b, uint32_t *__restrict d, int pixels) {
    constexpr uint32_t M = 0xff00ff, H = 0x20002;  // two channels at a time
    for (int x = 0; x < pixels; x++) {
        const uint32_t p = a[2 * x], q = a[2 * x + 1], r = b[2 * x], s = b[2 * x + 1];
        const uint32_t rb = (p & M) + (q & M) + (r & M) + (s & M) + H, ga = (p >> 8 & M) + (q >> 8 & M) + (r >> 8 & M) + (s >> 8 & M) + H;
        d[x] = (rb >> 2 & M) | (ga >> 2 & M) << 8;
    }
}
void halve(const View &in, Bits &out) {
    out.size((in.w + 1) / 2, (in.h + 1) / 2);
    in_bands(out.h, in.w, [&](int first, int last) { for (int y = first; y < last; y++) {
        const uint32_t *a = in.row(2 * y), *b = in.row(std::min(2 * y + 1, in.h - 1));
        halve_row(a, b, out.row(y), in.w / 2);
        if (in.w & 1) out.row(y)[out.w - 1] = a[in.w - 1];
    } });
}

// The wide blur: averages over cells, then a Gaussian over the cells.
struct Wide {
    int w = 0, h = 0, cell = 1;
    std::vector<float> v, t;  // rows of w reds, w greens, w blues, 0...1
    std::vector<float> far;   // the very wide one that is part of it, empty if there is none
};
SR_CLONES void add_row(uint16_t *sum, const uint8_t *row, int n) { for (int i = 0; i < n; i++) sum[i] = (uint16_t)(sum[i] + row[i]); }
SR_CLONES void mix_rows(const float *__restrict a, const float *__restrict b, float t, float *__restrict out, int n) { for (int i = 0; i < n; i++) out[i] = a[i] * (1 - t) + b[i] * t; }
SR_CLONES void add_scaled(float *d, const float *s, float k, int n) { for (int i = 0; i < n; i++) d[i] += k * s[i]; }
// Adds `weight` of a blur of `sigma` cells, worked out on cells four times as large.
void add_far(Wide &o, const std::vector<float> &cells, float sigma, float weight) {
    const int w = (o.w + 3) / 4, h = (o.h + 3) / 4, r = (int)std::ceil(sigma / 4 * 2.6f);
    std::vector<float> a((size_t)(w * h * 3)), b(a.size()), k((size_t)r + 1);
    for (int y = 0; y < h; y++) for (int c = 0; c < 3; c++) for (int x = 0; x < w; x++) {
        float sum = 0;
        int n = 0;
        for (int v = 4 * y; v < std::min(o.h, 4 * y + 4); v++) for (int u = 4 * x; u < std::min(o.w, 4 * x + 4); u++, n++) sum += cells[(size_t)((v * 3 + c) * o.w + u)];
        a[(size_t)((y * 3 + c) * w + x)] = sum / (float)n;
    }
    float total = 0;
    for (int i = 0; i <= r; i++) total += (k[(size_t)i] = std::exp(-(float)(i * i) * 8 / (sigma * sigma))) * (i ? 2.f : 1.f);
    for (float &x : k) x /= total;
    for (int y = 0; y < h; y++) for (int i = -r; i <= r; i++) add_scaled(&b[(size_t)(y * 3 * w)], &a[(size_t)(std::clamp(y + i, 0, h - 1) * 3 * w)], k[(size_t)std::abs(i)], w * 3);
    std::fill(a.begin(), a.end(), 0.f);
    for (int y = 0; y < h * 3; y++) for (int x = 0; x < w; x++) for (int i = -r; i <= r; i++) a[(size_t)(y * w + x)] += b[(size_t)(y * w + std::clamp(x + i, 0, w - 1))] * k[(size_t)std::abs(i)];
    o.far.resize(o.v.size());
    for (int y = 0; y < o.h; y++) {
        const float v = std::clamp(((float)y + 0.5f) / 4 - 0.5f, 0.f, (float)(h - 1));
        const int j = std::min((int)v, std::max(0, h - 2)), below = h > 1;
        for (int c = 0; c < 3; c++) {
            const float *p = &a[(size_t)((j * 3 + c) * w)], *q = &a[(size_t)(((j + below) * 3 + c) * w)];
            float *to = &o.v[(size_t)((y * 3 + c) * o.w)], *far = &o.far[(size_t)((y * 3 + c) * o.w)];
            for (int x = 0; x < o.w; x++) {
                const float u = std::clamp(((float)x + 0.5f) / 4 - 0.5f, 0.f, (float)(w - 1));
                const int i = std::min((int)u, std::max(0, w - 2)), next = w > 1;
                far[x] = mix(mix(p[i], p[i + next], u - (float)i), mix(q[i], q[i + next], u - (float)i), v - (float)j);
                to[x] += weight * (far[x] - to[x]);
            }
        }
    }
}
// `far`: how much of `more` counts.
void widen(const View &in, float scale, float far, const Far &more, Wide &o) {
    o.cell = std::max(1, (int)std::lround(kWideCell * scale));
    o.w = (in.w + o.cell - 1) / o.cell;
    o.h = (in.h + o.cell - 1) / o.cell;
    const float sigma = mix(kWideSigma, kFarNear, far) * scale / (float)o.cell;
    const int r = (int)std::ceil(sigma * 2.6f), pw = o.w + 2 * r;
    const size_t line = (size_t)o.w * 3;
    o.v.assign(line * (size_t)o.h, 0);
    // Each row of cells reads many rows of pixels.
    in_bands(o.h * o.cell, in.w, [&](int first, int last) {
        static thread_local std::vector<uint16_t> sum;
        for (int cy = (first + o.cell - 1) / o.cell; cy * o.cell < last; cy++) {
        const int y0 = cy * o.cell, y1 = std::min(in.h, y0 + o.cell);
        // 16 bits hold 257 rows of 255.
        sum.assign((size_t)in.w * 4, 0);
        for (int y = y0; y < y1; y++) add_row(sum.data(), (const uint8_t *)in.row(y), in.w * 4);
        float *to = &o.v[line * (size_t)cy];
        for (int cx = 0; cx < o.w; cx++) {
            const int x0 = cx * o.cell, x1 = std::min(in.w, x0 + o.cell);
            uint32_t s[4] = {0, 0, 0, 0};
            for (int x = x0; x < x1; x++) for (int c = 0; c < 4; c++) s[c] += sum[(size_t)(4 * x + c)];
            const float k = 1 / (255.f * (float)((x1 - x0) * (y1 - y0)));
            for (int c = 0; c < 3; c++) to[cx + c * o.w] = (float)s[c] * k;
        }
        }
    });
    std::vector<float> k((size_t)r + 1), pad((size_t)pw), cells;
    if (far > 0) cells = o.v;
    float total = 0;
    for (int i = 0; i <= r; i++) total += (k[(size_t)i] = std::exp(-(float)(i * i) / (2 * sigma * sigma))) * (i ? 2.f : 1.f);
    for (float &x : k) x /= total;
    o.t.assign(o.v.size(), 0);
    for (int y = 0; y < o.h; y++)
        for (int i = -r; i <= r; i++)
            add_scaled(&o.t[line * (size_t)y], &o.v[line * (size_t)std::clamp(y + i, 0, o.h - 1)], k[(size_t)std::abs(i)], (int)line);
    std::fill(o.v.begin(), o.v.end(), 0.f);
    for (int y = 0; y < o.h * 3; y++) {
        const float *from = &o.t[(size_t)y * (size_t)o.w];
        for (int x = 0; x < pw; x++) pad[(size_t)x] = from[std::clamp(x - r, 0, o.w - 1)];
        for (int i = 0; i <= 2 * r; i++) add_scaled(&o.v[(size_t)y * (size_t)o.w], &pad[(size_t)i], k[(size_t)std::abs(i - r)], o.w);
    }
    o.far.clear();
    if (far > 0) add_far(o, cells, more.sigma * scale / (float)o.cell, more.weight * far);
}

// ---------------------------------------------------------------- shading
// Bilinear, at (x + sx[i], y + sy[i]) for i = 0, 1, ... in the coordinates of a picture `shrink` times smaller.
SR_CLONES void fetch(const uint32_t *px, int w, int h, float x, float y, float shrink, const int16_t *sx, const int16_t *sy, uint32_t *out) {
    alignas(64) uint32_t t[4][kRun], fx[kRun], fy[kRun];
    alignas(64) int at[kRun];
    const float half = 0.5f * shrink - 0.5f, top_x = (float)(w - 1), top_y = (float)(h - 1);
    for (int i = 0; i < kRun; i++) {
        float u = std::min(std::max((x + (float)i + (float)sx[i] * (1 / 64.f)) * shrink + half, 0.f), top_x);
        float v = std::min(std::max((y + (float)sy[i] * (1 / 64.f)) * shrink + half, 0.f), top_y);
        int ix = std::min((int)u, w - 2), iy = std::min((int)v, h - 2);
        fx[i] = (uint32_t)(int)((u - (float)ix) * 256);
        fy[i] = (uint32_t)(int)((v - (float)iy) * 256);
        at[i] = iy * w + ix;
    }
    // One load for each pair of neighbours.
    for (int i = 0; i < kRun; i++) {
        uint64_t a, b;
        std::memcpy(&a, px + at[i], 8);
        std::memcpy(&b, px + at[i] + w, 8);
        t[0][i] = (uint32_t)a;
        t[1][i] = (uint32_t)(a >> 32);
        t[2][i] = (uint32_t)b;
        t[3][i] = (uint32_t)(b >> 32);
    }
    for (int i = 0; i < kRun; i++) {
        // Two channels at a time.
        constexpr uint32_t M = 0xff00ff, H = 0x800080;
        const uint32_t x1 = fx[i], x0 = 256 - x1, y1 = fy[i], y0 = 256 - y1;
        uint32_t rb0 = (((t[0][i] & M) * x0 + (t[1][i] & M) * x1 + H) >> 8) & M, ga0 = (((t[0][i] >> 8 & M) * x0 + (t[1][i] >> 8 & M) * x1 + H) >> 8) & M;
        uint32_t rb1 = (((t[2][i] & M) * x0 + (t[3][i] & M) * x1 + H) >> 8) & M, ga1 = (((t[2][i] >> 8 & M) * x0 + (t[3][i] >> 8 & M) * x1 + H) >> 8) & M;
        out[i] = ((rb0 * y0 + rb1 * y1 + H) >> 8 & M) | ((ga0 * y0 + ga1 * y1 + H) & ~M);
    }
}

// The same as fetch() with shrink 0.5 and nothing bent, away from the edges of the picture. `x` is even or odd, `a` and `b` the
// rows around y, and `y1` how far it is from a to b, of 256.
SR_CLONES void enlarge_twice(const uint32_t *__restrict a, const uint32_t *__restrict b, int x, uint32_t y1, uint32_t *__restrict out) {
    constexpr uint32_t M = 0xff00ff, H = 0x800080;
    alignas(64) uint32_t even[kRun / 2 + 1], odd[kRun / 2 + 1];
    // Pixels 2 k + 1 and 2 k + 2 lie between k and k + 1.
    const int first = (x - 1) >> 1;
    const uint32_t y0 = 256 - y1;
    a += first, b += first;
    auto between = [&](int k, uint32_t x1) {
        const uint32_t x0 = 256 - x1;
        uint32_t rb0 = (((a[k] & M) * x0 + (a[k + 1] & M) * x1 + H) >> 8) & M, ga0 = (((a[k] >> 8 & M) * x0 + (a[k + 1] >> 8 & M) * x1 + H) >> 8) & M;
        uint32_t rb1 = (((b[k] & M) * x0 + (b[k + 1] & M) * x1 + H) >> 8) & M, ga1 = (((b[k] >> 8 & M) * x0 + (b[k + 1] >> 8 & M) * x1 + H) >> 8) & M;
        return ((rb0 * y0 + rb1 * y1 + H) >> 8 & M) | ((ga0 * y0 + ga1 * y1 + H) & ~M);
    };
    for (int k = 0; k < kRun / 2 + 1; k++) odd[k] = between(k, 64);
    for (int k = 0; k < kRun / 2 + 1; k++) even[k] = between(k, 192);
    if (x & 1) for (int k = 0; k < kRun / 2; k++) out[2 * k] = odd[k], out[2 * k + 1] = even[k];
    else for (int k = 0; k < kRun / 2; k++) out[2 * k] = even[k], out[2 * k + 1] = odd[k + 1];
}

// W as pixels, from its values at the knots.
SR_CLONES void frost(const float *w, int stride, uint32_t *out) {
    alignas(64) float v[3][kRun];
    for (int c = 0; c < 3; c++)
        for (int j = 0; j < kRun / kKnot; j++) {
            const float *k = w + c * stride + j;
            const Eight e = (k[0] + (k[1] - k[0]) * kRamp) * 255 + 0.5f;
            std::memcpy(&v[c][j * kKnot], &e, sizeof e);
        }
    for (int i = 0; i < kRun; i++) out[i] = (uint32_t)(int)v[0][i] | (uint32_t)(int)v[1][i] << 8 | (uint32_t)(int)v[2][i] << 16 | 0xff000000u;
}

// The colour response. For regular glass, everything that depends on W is worked out at every eighth pixel, as
//   out[c] = base[c] + a (lift[c] + kaa a) + S[c] (gain[c] + kss S[c])
// where a is the luminance of S. The tint comes on top: T[c] = tint_base[c] + tint_gain[c] (0.65 luminance of W + 0.35 a), after
// the glass below is limited to what a screen can show.
struct Shade {
    float k[11];
    float deep;      // how much of `large` there is in it
    const float *large;  // a row of kLarge
    float plain[5];  // see kPlain
    float glare;     // how much more rim light there is over a bright backdrop, on clear glass
    float edge[3];   // the rim light of other glass: strength, how much of it bright glass loses, and how vivid it is
    float tint[4], tint_base[3], tint_gain[3], tint_chroma = 0;
    bool clear, frosted, dark;  // clear: reads S only
    float glow;      // for pick_up(), 0 for none
    float alpha;
};
constexpr int kPlanes = 8;  // base, gain, one lift, and the luminance for the tint
SR_CLONES void response(const Shade &f, const float *w, const float *far, float *out, int n, int stride) {
    const float k0 = f.k[0], ka = f.k[1], kb = f.k[2], kbb = f.k[4], kab = f.k[5], ks = f.k[6], kw = f.k[7], kww = f.k[9], ksw = f.k[10];
    for (int i = 0; i < n; i++) out[6 * stride + i] = 0.2126f * w[i] + 0.7152f * w[stride + i] + 0.0722f * w[2 * stride + i];
    for (int c = 0; c < 3; c++) {
        for (int i = 0; i < n; i++) {
            float v = w[c * stride + i], b = out[6 * stride + i];
            out[c * stride + i] = k0 + b * (kb + kbb * b) + v * (kw + kww * v);
            out[(3 + c) * stride + i] = ks + ksw * v;
        }
    }
    if (f.deep > 0) {
        const float t = f.deep, rest = 1 - t, *k = f.large;
        for (int c = 0; c < 3; c++) for (int i = 0; i < n; i++) {
            const float b = out[6 * stride + i], v = w[c * stride + i] - b;
            const float own = k[0] + b * (k[1] + b * (k[2] + b * k[3])) + v * (k[4] + b * (k[5] + b * k[6]));
            out[c * stride + i] = rest * out[c * stride + i] + t * own;
            out[(3 + c) * stride + i] = rest * out[(3 + c) * stride + i] + t * (k[10] + b * k[11]);
        }
        if (f.frosted) for (int c = 0; c < 3; c++) for (int i = 0; i < n; i++)
            // W holds some of F already.
            out[c * stride + i] += t * (std::max(k[12] + out[6 * stride + i] * k[13], 0.f) - kFarFrosted.weight * (k[4] + out[6 * stride + i] * k[5])) * (far[c * stride + i] - (0.2126f * far[i] + 0.7152f * far[stride + i] + 0.0722f * far[2 * stride + i]));
    }
    const float lift = mix(ka, f.large[7], f.deep), lift_b = mix(kab, f.large[8], f.deep);
    for (int i = 0; i < n; i++) {
        const float b = out[6 * stride + i];
        out[6 * stride + i] = lift + lift_b * b;
        out[7 * stride + i] = 0.65f * b;
    }
}
// What shade() makes of frosted glass without rim light, at the knots. In between it is as good as straight.
SR_CLONES void frosted_response(const Shade &f, const float *w, const float *planes, float *out, int n) {
    const float t = f.tint[3], rest = 1 - t, kaa = f.k[3], kss = f.k[8];
    for (int c = 0; c < 3; c++) {
        const float base = t * f.tint_base[c], gain = t * f.tint_gain[c];
        for (int i = 0; i < n; i++) {
            const float s = w[c * n + i], a = 0.2126f * w[i] + 0.7152f * w[n + i] + 0.0722f * w[2 * n + i];
            const float plain = std::min(std::max(planes[c * n + i] + a * (planes[6 * n + i] + kaa * a) + s * (planes[(3 + c) * n + i] + kss * s), 0.f), 1.f);
            out[c * n + i] = std::min(std::max(rest * plain + base + gain * (planes[7 * n + i] + 0.35f * a), 0.f), 1.f);
        }
    }
}
struct Run {
    alignas(64) uint32_t s[kRun];
    alignas(64) float rim[kRun], cover[kRun], ink[kRun];
    const float *knots;  // kPlanes rows, `stride` apart
    const float *wide;   // the wide blur there, in three such rows
    int stride;
    float glow[3][kRun];     // what large light glass picks up along its rim, see pick_up()
};
SR_CLONES void widen_bytes(const uint8_t *in, float scale, float *out) { for (int i = 0; i < kRun; i++) out[i] = (float)(int)in[i] * scale; }

// Colour, light, outline and packing, premultiplied. `solid`: covered everywhere, without rim light.
// Along its rim, large light glass picks up light from further in: where W, read as far inwards as the bevel reads S, is brighter
// than W in place, up to 0.4 of the difference comes on top. Where it is darker, nothing changes, and dark glass doesn't do it.
// Measured on the pages "scene", "ramp" and -page glass-menus, 3 to 20 points deep. `per` is 1.25 through the bevel's reach.
SR_CLONES void pick_up(const float *px, int w, int h, float x, float y, float per_cell, float per, const int16_t *__restrict sx, const int16_t *__restrict sy, const float *here, int stride, float glow[3][kRun]) {
    // For every second pixel: all of it is soft, and reading W is most of the work. The ones between take the middle.
    constexpr int kHalf = kRun / 2;
    alignas(64) float fx[kHalf], fy[kHalf], k[kHalf], some[kHalf + 1];
    alignas(64) int at[kHalf];
    const float top_x = (float)(w - 1), top_y = (float)(h - 1);
    for (int i = 0; i < kHalf; i++) {
        const float dx = (float)sx[2 * i] * (1 / 64.f), dy = (float)sy[2 * i] * (1 / 64.f);
        const float u = std::min(std::max((x + (float)(2 * i) + dx + 0.5f) * per_cell - 0.5f, 0.f), top_x), v = std::min(std::max((y + dy + 0.5f) * per_cell - 0.5f, 0.f), top_y);
        const int ix = std::min((int)u, w - 2), iy = std::min((int)v, h - 2);
        fx[i] = u - (float)ix, fy[i] = v - (float)iy;
        at[i] = iy * 3 * w + ix;
        k[i] = std::min(std::sqrt(dx * dx + dy * dy) * per, 0.4f);
    }
    for (int c = 0; c < 3; c++) {
        const float *p = px + c * w, *q = p + 3 * w, *mine = here + c * stride;
        for (int i = 0; i < kHalf; i++) {
            const int knot = i / (kKnot / 2);
            const float own = mine[knot] + (mine[knot + 1] - mine[knot]) * (float)(i % (kKnot / 2)) * (2.f / kKnot);
            const float a = p[at[i]] + (p[at[i] + 1] - p[at[i]]) * fx[i], b = q[at[i]] + (q[at[i] + 1] - q[at[i]]) * fx[i];
            some[i] = k[i] * std::max(a + (b - a) * fy[i] - own, 0.f);
        }
        some[kHalf] = some[kHalf - 1];
        for (int i = 0; i < kHalf; i++) glow[c][2 * i] = some[i], glow[c][2 * i + 1] = (some[i] + some[i + 1]) * 0.5f;
    }
}

SR_CLONES void shade(const Shade &f, const Run &q, bool solid, uint32_t *out) {
    alignas(64) float s[3][kRun], c[3][kRun], a[kRun], light[kRun];
    for (int ch = 0; ch < 3; ch++) for (int i = 0; i < kRun; i++) s[ch][i] = (float)(int)((q.s[i] >> (8 * ch)) & 255) * (1 / 255.f);
    if (!f.clear) {
        for (int ch = 0; ch < 3; ch++) {
            const float *k = q.wide + ch * q.stride;
            for (int j = 0; j < kRun / kKnot; j++) {
                const Eight v = k[j] + (k[j + 1] - k[j]) * kRamp;
                std::memcpy(&a[j * kKnot], &v, sizeof v);
            }
            for (int i = 0; i < kRun; i++) s[ch][i] = std::min(std::max(s[ch][i], a[i] - kFarthest), a[i] + kFarthest);
        }
    }
    for (int i = 0; i < kRun; i++) a[i] = 0.2126f * s[0][i] + 0.7152f * s[1][i] + 0.0722f * s[2][i];
    if (f.clear) {
        const float t = f.tint[3], rest = 1 - t, chroma = f.plain[4], luma = f.plain[3] - chroma;
        for (int ch = 0; ch < 3; ch++) {
            const float base = f.plain[ch];
            for (int i = 0; i < kRun; i++) c[ch][i] = rest * (base + luma * a[i] + chroma * s[ch][i]) + t * (f.tint_base[ch] + f.tint_gain[ch] * a[i]);
        }
    } else {
        alignas(64) float plane[kPlanes][kRun];
        const float t = f.tint[3], rest = 1 - t;
        for (int p = 0; p < (t > 0 ? kPlanes : 7); p++) {
            const float *k = q.knots + p * q.stride;
            for (int j = 0; j < kRun / kKnot; j++) {
                const Eight v = k[j] + (k[j + 1] - k[j]) * kRamp;
                std::memcpy(&plane[p][j * kKnot], &v, sizeof v);
            }
        }
        const float kaa = f.k[3], kss = f.k[8];
        for (int ch = 0; ch < 3; ch++) {
            for (int i = 0; i < kRun; i++) c[ch][i] = plane[ch][i] + a[i] * (plane[6][i] + kaa * a[i]) + s[ch][i] * (plane[3 + ch][i] + kss * s[ch][i]);
            if (f.glow > 0 && !solid) for (int i = 0; i < kRun; i++) c[ch][i] += q.glow[ch][i];
            if (t <= 0) continue;
            const float base = t * f.tint_base[ch], gain = t * f.tint_gain[ch];
            const float chroma = t * f.tint_chroma;
            for (int i = 0; i < kRun; i++) c[ch][i] = rest * std::min(std::max(c[ch][i], 0.f), 1.f) + base + gain * (plane[7][i] + 0.35f * a[i]) + chroma * (s[ch][i] - a[i]);
        }
    }
    if (solid) {
        for (int i = 0; i < kRun; i++) {
            float r = std::min(std::max(c[0][i], 0.f), 1.f), g = std::min(std::max(c[1][i], 0.f), 1.f), bl = std::min(std::max(c[2][i], 0.f), 1.f);
            out[i] = (uint32_t)(int)(r * 255 + 0.5f) | (uint32_t)(int)(g * 255 + 0.5f) << 8 | (uint32_t)(int)(bl * 255 + 0.5f) << 16 | 0xff000000u;
        }
        return;
    }
    const float steady = f.dark ? 1.f : 0.f, glare = f.glare, sunk = f.clear || f.dark ? 0.f : 0.08f;
    if (f.clear) {
        for (int i = 0; i < kRun; i++) light[i] = q.rim[i] * std::min(1 + glare * a[i], 3 * (1 - a[i]));
        for (int ch = 0; ch < 3; ch++) for (int i = 0; i < kRun; i++) c[ch][i] += light[i];
    } else {
        // The light takes the colour of the glass, more vivid, and is weaker on bright glass.
        const float gain = f.edge[0], fall = f.edge[1], vivid = f.edge[2];
        for (int i = 0; i < kRun; i++) {
            const float r = std::min(std::max(c[0][i], 0.f), 1.f), g = std::min(std::max(c[1][i], 0.f), 1.f), b = std::min(std::max(c[2][i], 0.f), 1.f);
            const float y = 0.2126f * r + 0.7152f * g + 0.0722f * b, l = q.rim[i] * (gain - fall * y), base = l * (1 - vivid * y);
            c[0][i] = r + base + l * vivid * r;
            c[1][i] = g + base + l * vivid * g;
            c[2][i] = b + base + l * vivid * b;
        }
    }
    for (int i = 0; i < kRun; i++) {
        // The outline fades over a bright backdrop, except on dark glass.
        float ink = q.ink[i] * std::max(steady, 1 - std::max(0.f, a[i] - 0.5f));
        float alpha = (q.cover[i] + (1 - q.cover[i]) * ink) * f.alpha * 255 + 0.5f, k = q.cover[i] * f.alpha * 255 * (1 - sunk * q.ink[i] * std::max(0.f, 1 - a[i]));
        float r = std::min(std::max(c[0][i], 0.f), 1.f), g = std::min(std::max(c[1][i], 0.f), 1.f), bl = std::min(std::max(c[2][i], 0.f), 1.f);
        out[i] = (uint32_t)(int)(r * k + 0.5f) | (uint32_t)(int)(g * k + 0.5f) << 8 | (uint32_t)(int)(bl * k + 0.5f) << 16 | (uint32_t)(int)alpha << 24;
    }
}

// The lens, from its reads along the rim (one read if nothing is split here).
SR_CLONES void add_fringe(const uint32_t *__restrict s, const uint32_t *__restrict weight, uint32_t *__restrict rb, uint32_t *__restrict g) {
    const uint32_t r = weight[0], gr = weight[1], b = weight[2];
    for (int i = 0; i < kRun; i++) {
        rb[i] += (s[i] & 255) * r + ((s[i] >> 16 & 255) * b << 16);
        g[i] += (s[i] >> 8 & 255) * gr;
    }
}
SR_CLONES void lens_shade(const uint32_t *__restrict rb, const uint32_t *__restrict g, const uint8_t *__restrict dim, const Run &q, float alpha, uint32_t *__restrict out) {
    for (int i = 0; i < kRun; i++) {
        const float keep = (1 - (float)(int)dim[i] * (1 / 255.f)) * (1 / 65280.f);
        const float R = (float)(int)(rb[i] & 0xffff) * keep, G = (float)(int)g[i] * keep, B = (float)(int)(rb[i] >> 16) * keep;
        const float a = 0.2126f * R + 0.7152f * G + 0.0722f * B, light = q.rim[i] * (1 + 1.1f * a), ink = q.ink[i] * (1 - std::max(0.f, a - 0.5f));
        const float k = q.cover[i] * alpha * 255, over = (q.cover[i] + (1 - q.cover[i]) * ink) * alpha * 255 + 0.5f;
        out[i] = (uint32_t)(int)(std::min(R + light, 1.f) * k + 0.5f) | (uint32_t)(int)(std::min(G + light, 1.f) * k + 0.5f) << 8 |
                 (uint32_t)(int)(std::min(B + light, 1.f) * k + 0.5f) << 16 | (uint32_t)(int)over << 24;
    }
}
// Adds what the contents changed, `with` against `without` them, to what the lens shows of its surroundings.
SR_CLONES void add_contents(const uint32_t *__restrict rb1, const uint32_t *__restrict g1, const uint32_t *__restrict rb0, const uint32_t *__restrict g0, uint32_t *__restrict rb, uint32_t *__restrict g) {
    auto sum = [](uint32_t a, uint32_t with, uint32_t without) { return (uint32_t)std::min(std::max((int)a + (int)with - (int)without, 0), 65280); };
    for (int i = 0; i < kRun; i++) {
        rb[i] = sum(rb[i] & 0xffff, rb1[i] & 0xffff, rb0[i] & 0xffff) | sum(rb[i] >> 16, rb1[i] >> 16, rb0[i] >> 16) << 16;
        g[i] = sum(g[i], g1[i], g0[i]);
    }
}
SR_CLONES void along(const int16_t *__restrict s, const int16_t *__restrict t, int by, int16_t *__restrict out) {
    for (int i = 0; i < kRun; i++) out[i] = (int16_t)(s[i] + by * t[i]);
}

// ------------------------------------------------------------ compositing
SR_CLONES void blend_over(uint8_t *__restrict d, const uint8_t *__restrict s, int pixels) {
    auto *__restrict p = (uint32_t *)d;
    auto *__restrict q = (const uint32_t *)s;
    for (int i = 0; i < pixels; i++) {
        const uint32_t k = 255u - (q[i] >> 24), v = p[i];  // two channels at a time
        uint32_t rb = (v & 0xff00ffu) * k + 0x800080u, ga = ((v >> 8) & 0xff00ffu) * k + 0x800080u;
        rb = ((rb + ((rb >> 8) & 0xff00ffu)) >> 8) & 0xff00ffu;
        ga = (ga + ((ga >> 8) & 0xff00ffu)) & 0xff00ff00u;
        p[i] = q[i] + (rb | ga);
    }
}
// Blends black in.
SR_CLONES void blend_shadow(uint8_t *__restrict d, const uint8_t *__restrict shade, int pixels, unsigned alpha) {
    auto *__restrict p = (uint32_t *)d;
    for (int i = 0; i < pixels; i++) {
        // Two channels at a time.
        const uint32_t a = (shade[i] * alpha + 128) >> 8, k = 255u - a, v = p[i];
        uint32_t rb = (v & 0xff00ffu) * k + 0x800080u, ga = ((v >> 8) & 0xff00ffu) * k + 0x800080u;
        rb = ((rb + ((rb >> 8) & 0xff00ffu)) >> 8) & 0xff00ffu;
        ga = (ga + ((ga >> 8) & 0xff00ffu)) & 0xff00ff00u;
        p[i] = (rb | ga) + (a << 24);
    }
}
// Darkens premultiplied pixels.
SR_CLONES void darken(uint32_t *__restrict p, const uint8_t *__restrict by, int pixels) {
    for (int i = 0; i < pixels; i++) {
        const uint32_t k = 255u - by[i], v = p[i];
        uint32_t rb = (v & 0xff00ffu) * k + 0x800080u, g = (v >> 8 & 0xffu) * k + 0x80u;
        rb = ((rb + ((rb >> 8) & 0xff00ffu)) >> 8) & 0xff00ffu;
        g = (g + (g >> 8)) & 0xff00u;
        p[i] = rb | g | (v & 0xff000000u);
    }
}
// Lights up what is in the glass already, as shade() does with the glass itself.
SR_CLONES void light_up(uint32_t *__restrict p, const uint8_t *__restrict rim, const uint8_t *__restrict cover, float alpha, bool clear, int pixels) {
    for (int i = 0; i < pixels; i++) {
        const uint32_t v = p[i];
        const float r = (float)(int)(v & 255) * (1 / 255.f), g = (float)(int)(v >> 8 & 255) * (1 / 255.f), b = (float)(int)(v >> 16 & 255) * (1 / 255.f), a = (float)(int)(v >> 24);
        const float y = 0.2126f * r + 0.7152f * g + 0.0722f * b, light = (float)(int)rim[i] * (float)(int)cover[i] * (kRimMost / (255.f * 255.f)) * alpha;
        const float l = light * (clear ? std::min(1 + 1.1f * y, 3 * (1 - y)) : 1.15f - 0.45f * y), vivid = clear ? 0.f : 1.7f, base = l * (1 - vivid * y);
        const auto lit = [&](float c) { return (uint32_t)(int)(std::min((c + base + l * vivid * c) * 255, a) + 0.5f); };
        p[i] = lit(r) | lit(g) << 8 | lit(b) << 16 | (v & 0xff000000u);
    }
}
}  // namespace

struct GlassCache::Data {
    std::vector<GlassShape> shapes;
    GlassStyle style;
    float alpha = -1;
    SkPoint asked = {NAN, NAN};  // where the first shape should have been the last time
    SkIRect source{}, drawn{};
    SkIRect sight{};      // which part of the screen the map is for, when
    bool partly = false;  // it is not for the whole glass
    Map map;
    Print print;
    bool kept = false;  // `out` holds the whole glass; otherwise one row
    std::vector<uint8_t> near;  // by cells of kCell pixels: whether a lens has contents as near as its rim reads
    int near_w = 0;
    Bits soft, half, half2, out, below;  // `below`: what a lens lies on, without its contents; empty if that is not known
    Wide wide;
    std::vector<float> far_knots;   // the same of its very wide part, for large glass
    std::vector<float> wide_knots;  // the wide blur at every eighth column of the glass: for each of its rows, `knots` reds, greens and blues
    int knots = 0;
    // Where only a little behind the glass changes, only what reads it is worked out again, in tiles of kRun x kTile pixels of `out`.
    struct Tiles {
        bool valid = false;  // `out` is what these numbers say
        bool placed = false;  // `sharp` and `blurred` are those of the map and the source
        int top = 0, w = 0, h = 0;  // the first row, on the screen
        std::vector<Print> cells;  // of the backdrop, kRun x kCellRows pixels each. Empty after a picture that didn't compare
        std::vector<uint8_t> changed, moved, stale;
        std::vector<SkIRect> sharp, blurred;  // the cells of the backdrop, and of the wide blur, that a tile reads
        std::vector<float> used, used_far;  // the wide blur that `out` was made with
        std::vector<std::pair<double, size_t>> light;
    } tiles;
};
constexpr int kTile = 16, kCellRows = 24;  // both go into kBand, so that no two threads work on one
static_assert(kBand % kTile == 0 && kBand % kCellRows == 0);
// Compares the backdrop with the last one, cell by cell. Returns how many cells have changed.
static int compare_cells(GlassCache::Data::Tiles &t, const View &back) {
    const int w = (back.w + kRun - 1) / kRun, h = (back.h + kCellRows - 1) / kCellRows;
    std::vector<Print> now((size_t)(w * h));
    in_bands(back.h, back.w, [&](int first, int last) {
        for (int y = first; y < last; y++) for (int x = 0; x < w; x++) fingerprint(back.row(y) + x * kRun, std::min(kRun, back.w - x * kRun), now[(size_t)(y / kCellRows * w + x)]);
    });
    int n = 0;
    const bool known = t.cells.size() == now.size();
    t.changed.assign(now.size(), 1);
    for (size_t i = 0; i < now.size(); i++) n += t.changed[i] = !known || !(t.cells[i] == now[i]);
    t.cells = std::move(now);
    return n;
}
// Which cells each tile reads. `reach`: how much further the fine blur looks.
static void place_tiles(GlassCache::Data &d, int reach, bool frosted) {
    auto &t = d.tiles;
    const Map &m = d.map;
    const int runs = m.box.width() / kRun, ox = m.box.fLeft - d.source.fLeft, oy = m.box.fTop - d.source.fTop, cell = d.wide.cell;
    struct Span { int16_t x0 = 0, x1 = 0, y0 = 0, y1 = 0; void join(const Span &o) { x0 = std::min(x0, o.x0), x1 = std::max(x1, o.x1), y0 = std::min(y0, o.y0), y1 = std::max(y1, o.y1); } };
    std::vector<Span> spans(m.sx.size() / kRun);
    for (size_t i = 0; i < spans.size() && !frosted; i++) {
        Span s;
        const int16_t *x = &m.sx[i * kRun], *y = &m.sy[i * kRun];
        for (int j = 0; j < kRun; j++) s.x0 = std::min(s.x0, x[j]), s.x1 = std::max(s.x1, x[j]), s.y0 = std::min(s.y0, y[j]), s.y1 = std::max(s.y1, y[j]);
        spans[i] = s;
    }
    const auto cells = [](float x0, float y0, float x1, float y1, int w, int h) {
        return SkIRect::MakeLTRB(std::clamp((int)std::floor(x0), 0, w - 1), std::clamp((int)std::floor(y0), 0, h - 1), std::clamp((int)std::floor(x1), 0, w - 1) + 1, std::clamp((int)std::floor(y1), 0, h - 1) + 1);
    };
    const int cw = (d.source.width() + kRun - 1) / kRun, ch = (d.source.height() + kCellRows - 1) / kCellRows;
    t.sharp.resize((size_t)(t.w * t.h)), t.blurred.resize(t.sharp.size());
    for (int j = 0; j < t.h; j++) {
        const int from = std::max(t.top + j * kTile, m.box.fTop) - m.box.fTop, to = std::min(t.top + (j + 1) * kTile, m.box.fBottom) - m.box.fTop;
        for (int i = 0; i < t.w; i++) {
            Span s;
            for (int y = from; y < to; y++) s.join(spans[(size_t)(m.line[(size_t)y] * runs + i)]);
            const float x0 = (float)(i * kRun + ox) + (float)s.x0 / 64, x1 = (float)((i + 1) * kRun + ox) + (float)s.x1 / 64, y0 = (float)(from + oy) + (float)s.y0 / 64, y1 = (float)(to + oy) + (float)s.y1 / 64;
            auto &at = t.sharp[(size_t)(j * t.w + i)];
            at = frosted ? SkIRect::MakeEmpty() : cells((x0 - (float)reach) / kRun, (y0 - (float)reach) / kCellRows, (x1 + (float)reach) / kRun, (y1 + (float)reach) / kCellRows, cw, ch);
            const float per = 1 / (float)cell;
            t.blurred[(size_t)(j * t.w + i)] = cells(x0 * per - 0.5f, y0 * per - 0.5f, (x1 + kKnot + 1) * per + 0.5f, (y1 + 1) * per + 0.5f, d.wide.w, d.wide.h);
        }
    }
    t.placed = true;
}
// Finds the tiles to draw again. What the wide blur changes by less than a quarter of a step isn't seen; it adds up until it is.
static void find_stale(GlassCache::Data &d, bool clear) {
    auto &t = d.tiles;
    const Wide &wide = d.wide;
    const int cw = (d.source.width() + kRun - 1) / kRun;
    const bool knows = t.valid && !clear && t.used.size() == wide.v.size() && t.used_far.size() == wide.far.size();
    if (!knows && !clear) t.valid = false, t.used = wide.v, t.used_far = wide.far;
    t.stale.assign((size_t)(t.w * t.h), !t.valid);
    if (!t.valid) return;
    if (!clear) {
        t.moved.assign((size_t)(wide.w * wide.h), 0);
        for (int y = 0; y < wide.h; y++) for (int x = 0; x < wide.w; x++) {
            float most = 0;
            for (int c = 0; c < 3; c++) {
                const size_t at = (size_t)((y * 3 + c) * wide.w + x);
                most = std::max(most, std::fabs(wide.v[at] - t.used[at]));
                if (!wide.far.empty()) most = std::max(most, std::fabs(wide.far[at] - t.used_far[at]));
            }
            if (most < 0.25f / 255) continue;
            t.moved[(size_t)(y * wide.w + x)] = 1;
            for (int c = 0; c < 3; c++) {
                const size_t at = (size_t)((y * 3 + c) * wide.w + x);
                t.used[at] = wide.v[at];
                if (!wide.far.empty()) t.used_far[at] = wide.far[at];
            }
        }
    }
    const auto any = [](const std::vector<uint8_t> &of, int w, const SkIRect &r) {
        for (int y = r.fTop; y < r.fBottom; y++) for (int x = r.fLeft; x < r.fRight; x++) if (of[(size_t)(y * w + x)]) return true;
        return false;
    };
    for (size_t i = 0; i < t.stale.size(); i++) t.stale[i] = any(t.changed, cw, t.sharp[i]) || (!clear && any(t.moved, wide.w, t.blurred[i]));
}
// Finds out where a lens has contents, so that the rest of its rim takes one read instead of three.
constexpr int kCell = 32;
static void find_contents(const Bits &with, const Bits &without, int reach, std::vector<uint8_t> &near, int &w) {
    w = with.w / kCell + 1;
    const int h = with.h / kCell + 1, far = (reach + kCell - 1) / kCell;
    std::vector<uint8_t> own((size_t)(w * h));
    near.assign((size_t)(w * h), 0);
    for (int y = 0; y < with.h; y++) for (int x = 0; x < w; x++) {
        const int from = x * kCell, n = std::min(kCell, with.w - from);
        if (n > 0 && std::memcmp(with.row(y) + from, without.row(y) + from, (size_t)n * 4)) own[(size_t)(y / kCell * w + x)] = 1;
    }
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (own[(size_t)(y * w + x)])
        for (int j = std::max(y - far, 0); j <= std::min(y + far, h - 1); j++) for (int i = std::max(x - far, 0); i <= std::min(x + far, w - 1); i++) near[(size_t)(j * w + i)] = 1;
}

// The pixels under lenses, from SR_GLASS_LENS_BELOW until the lens itself is drawn into the same picture.
struct Below { const void *picture; SkIRect source; Bits px; };
static std::mutex below_lock;
static std::vector<Below> below_lenses;
static void keep_below(Below b) {
    std::lock_guard<std::mutex> hold(below_lock);
    std::erase_if(below_lenses, [&](auto &x) { return x.picture == b.picture && x.source == b.source; });
    if (below_lenses.size() >= 8) below_lenses.erase(below_lenses.begin());  // their lenses never came
    below_lenses.push_back(std::move(b));
}
static Bits take_below(const void *picture, const SkIRect &source) {
    std::lock_guard<std::mutex> hold(below_lock);
    for (auto i = below_lenses.begin(); i != below_lenses.end(); ++i) if (i->picture == picture && i->source == source) {
        Bits b = std::move(i->px);
        below_lenses.erase(i);
        return b;
    }
    return {};
}

GlassCache::GlassCache() = default;
GlassCache::~GlassCache() = default;

// Blurs the backdrop and picks the colour response.
static Shade prepare_frame(GlassCache::Data &d, const View &back) {
    const GlassStyle &style = d.style;
    if (style.kind == SR_GLASS_LENS) {  // sharp, but copied, because the lens is drawn over what it reads
        d.soft.size(back.w, back.h);
        in_bands(back.h, back.w, [&](int first, int last) { for (int y = first; y < last; y++) std::memcpy(d.soft.row(y), back.row(y), (size_t)back.w * 4); });
        if (d.below.w == back.w && d.below.h == back.h) find_contents(d.soft, d.below, (int)std::ceil((LensCurves::kPull[0] + LensCurves::kInnerSplit + 1) * style.scale), d.near, d.near_w);
        Shade f{};
        f.clear = true;
        f.alpha = d.alpha;
        return f;
    }
    float size = 0;
    for (size_t i = 0; i < d.shapes.size(); i++) {
        const auto &s = d.shapes[i];
        size = std::max(size, (d.map.outlines[i] ? d.map.outlines[i]->thick : std::min(s.rect.width(), s.rect.height())) / style.scale);
    }
    // Dark glass takes the tone of large glass much earlier than light glass: 80 points are half way in the "merge" page.
    // Light menus have the tone of large glass at 104 points, and smaller ones weren't measured.
    const float big = style.dark ? (style.tint.fA == 0 ? unit((size - 62) / 46) : largeness(size)) : style.kind == SR_GLASS_FROSTED ? 1 : largeness(size);
    const bool keyboard = style.kind == SR_GLASS_KEYBOARD, clear = style.kind == SR_GLASS_CLEAR || keyboard;
    if (clear) {  // a sigma of about 1.1 points, or 1.8
        halve(back, d.half);
        // A pass with twice the gap blurs as much as four, but needs two fine ones before it.
        const int n = std::max(1, (int)std::lround(style.scale * style.scale * (keyboard ? 1.1f : 0.42f))), coarse = std::max(0, (n - 2) / 4);
        for (int i = 0; i < n - 3 * coarse; i++) {
            soften(d.half, SkIRect::MakeWH(d.half.w, d.half.h), d.half2, i < n - 4 * coarse ? 1 : 2);
            std::swap(d.half, d.half2);
        }
    } else {
        // The lens only reads inwards.
        if (style.kind != SR_GLASS_FROSTED) {
            const SkIRect all = d.map.box.makeOffset(-d.source.fLeft, -d.source.fTop).makeOutset(2, 2);
            if (!d.tiles.valid) soften(back, all, d.soft);
            else {  // the rest of it is still there
                const int w = (back.w + kRun - 1) / kRun, h = (back.h + kCellRows - 1) / kCellRows;
                for (int y = 0; y < h; y++) {
                    const uint8_t *row = &d.tiles.changed[(size_t)(y * w)], *end = row + w, *from = std::find(row, end, 1);
                    if (from == end) continue;
                    while (!end[-1]) end--;
                    SkIRect r = SkIRect::MakeLTRB((int)(from - row) * kRun, y * kCellRows, (int)(end - row) * kRun, (y + 1) * kCellRows).makeOutset(1, 1);
                    if (r.intersect(all)) soften(back, r, d.soft);
                }
            }
        }
        widen(back, style.scale, big, style.kind == SR_GLASS_FROSTED ? kFarFrosted : kFar, d.wide);
        // Where the knots fall between the cells.
        const int w = d.map.box.width(), n = w / kKnot + 1, next = d.wide.w > 1;
        d.knots = n;
        d.wide_knots.resize((size_t)(n * 3 * d.wide.h));
        d.far_knots.resize(d.wide.far.empty() ? 0 : d.wide_knots.size());
        for (int j = 0; j < n; j++) {
            float u = std::clamp(((float)(j * kKnot + d.map.box.fLeft - d.source.fLeft) + 0.5f) / (float)d.wide.cell - 0.5f, 0.f, (float)(d.wide.w - 1));
            int i = std::clamp((int)u, 0, std::max(0, d.wide.w - 2));
            const float t = next ? u - (float)i : 0;
            for (int row = 0; row < 3 * d.wide.h; row++) {
                const float *from = &d.wide.v[(size_t)(row * d.wide.w + i)];
                d.wide_knots[(size_t)(row * n + j)] = mix(from[0], from[next], t);
                if (d.wide.far.empty()) continue;
                from = &d.wide.far[(size_t)(row * d.wide.w + i)];
                d.far_knots[(size_t)(row * n + j)] = mix(from[0], from[next], t);
            }
        }
    }
    Shade f{};
    f.clear = clear;
    f.frosted = style.kind == SR_GLASS_FROSTED;
    f.dark = style.dark && style.kind != SR_GLASS_CLEAR;
    std::copy_n(kPlain[keyboard ? 1 + style.dark : 0], 5, f.plain);
    f.glare = clear && !keyboard ? 1.1f : 0;
    f.edge[0] = 1.15f, f.edge[1] = 0.45f, f.edge[2] = 1.7f;
    f.alpha = d.alpha;
    const float tint[4] = {style.tint.fR, style.tint.fG, style.tint.fB, style.tint.fA};
    for (int i = 0; i < 4; i++) f.tint[i] = tint[i];
    // Tinted glass keeps the tint's hue; the backdrop only moves its brightness. Dark glass mixes in some light gray, light glass
    // makes the tint a little stronger. Measured with blue, green, yellow, orange and pink. Clear glass has the bare tint over white.
    const float gray = 0.2126f * tint[0] + 0.7152f * tint[1] + 0.0722f * tint[2];
    const float most = std::max({tint[0], tint[1], tint[2]}), least = std::min({tint[0], tint[1], tint[2]});
    // On light glass half opaque grays, as on turned-off buttons (page glass-off of test app 18), are like other tints. White and black aren't.
    const float middle = 1 - std::pow(2 * most - 1, 4.f);
    const float colorless = (1 - unit((most - least) / 0.15f)) * (style.dark ? 1 : 1 - middle * (1 - unit((tint[3] - 0.45f) / 0.55f)));
    // Pale tints get more colour on light glass and less on dark glass. Measured with one, (0.6, 0.9, 0.7), on page light-tints;
    // purple with a quarter of white doesn't do it yet.
    const float pale = unit((least / std::max(most, 0.01f) - 0.3f) / 0.365f);
    for (int i = 0; i < 3; i++) {
        f.tint_base[i] = clear ? tint[i] * 0.808f : style.dark ? tint[i] : tint[i] * 0.772f + 0.065f * (tint[i] - gray);
        f.tint_gain[i] = clear ? tint[i] * 0.192f : style.dark ? 0.118f - 0.142f * tint[i] : tint[i] * 0.198f;
        if (!clear) f.tint_base[i] += pale * (style.dark ? 0.154f - 0.147f * tint[i] : 0.27f * (tint[i] - gray) + 0.02f * tint[i]);
        // White tints shine a little brighter than white, and the backdrop doesn't move white or black ones. Measured with white
        // and black (-page tinted) and a gray of 0.6 (light-tints); that it ends at nearly gray tints is a guess.
        if (!clear) f.tint_base[i] = mix(f.tint_base[i], tint[i] * (1.08f + (style.dark ? 0 : 0.235f * (1 - tint[i]))), colorless), f.tint_gain[i] *= 1 - colorless;
    }
    // They let a quarter of the page's colour through, without its brightness.
    if (!clear) f.tint_chroma = 0.27f * colorless * (style.dark ? unit(most * 4) : 1);  // in dark mode black stays black
    auto &table = kResponse[style.dark ? 1 : 0];
    f.deep = big;
    f.large = kLarge[f.frosted ? 2 + style.dark : !style.dark];
    for (int i = 0; i < 11; i++)
        f.k[i] = size <= 62 ? mix(table[0][i], table[1][i], unit((size - 44) / 18)) : table[1][i];
    f.k[3] = mix(f.k[3], f.large[9], f.deep);
    f.k[8] *= 1 - f.deep;
    if (!clear && !f.frosted && !style.dark && d.wide.w > 1 && d.wide.h > 1) f.glow = f.deep * 1.25f / (std::min(mix(0.5f, 0.65f, big) * size, 59.2f) * style.scale);
    return f;
}

static void render_lens_row(const GlassCache::Data &d, int y, int x0, int x1, uint32_t *out) {
    const Map &m = d.map;
    const Map::Row &r = m.rows[(size_t)y];
    const Bits &from = d.soft;
    const int ox = m.box.fLeft - d.source.fLeft, oy = m.box.fTop - d.source.fTop;
    const size_t row = (size_t)m.line[(size_t)y] * (size_t)m.box.width();
    alignas(64) Run q;
    alignas(64) uint32_t rb[kRun], g[kRun];
    alignas(64) int16_t sx[kRun], sy[kRun];
    for (int x = x0 / kRun * kRun; x < x1; x += kRun) {
        const size_t at = row + (size_t)x;
        if (d.alpha >= 1 && x >= r.flat_first && x + kRun <= r.flat_last && x + ox >= 0 && x + ox + kRun <= from.w && y + oy >= 0 && y + oy < from.h) {
            std::memcpy(out + x, from.row(y + oy) + x + ox, sizeof q.s);
            continue;
        }
        const int16_t *tx = &m.tx[at], *ty = &m.ty[at];
        int split = 0;
        for (int i = 0; i < kRun; i++) split |= tx[i] | ty[i];
        std::memset(rb, 0, sizeof rb);
        std::memset(g, 0, sizeof g);
        const bool parts = d.below.w == from.w && d.below.h == from.h;
        auto read = [&](const Bits &b, const int16_t *ax, const int16_t *ay, const int16_t *bx, const int16_t *by, uint32_t *to_rb, uint32_t *to_g) {
            for (int j = split ? 0 : kFringes / 2; j < (split ? kFringes : kFringes / 2 + 1); j++) {
                along(ax, bx, j - kFringes / 2, sx);
                along(ay, by, j - kFringes / 2, sy);
                fetch(b.px.data(), b.w, b.h, (float)(x + ox), (float)(y + oy), 1, sx, sy, q.s);
                const uint32_t w[3] = {split ? kFringe[0][j] : 256, split ? kFringe[1][j] : 256, split ? kFringe[2][j] : 256};
                add_fringe(q.s, w, to_rb, to_g);
            }
        };
        read(parts ? d.below : from, &m.sx[at], &m.sy[at], tx, ty, rb, g);
        const auto has = [&](int column) { return d.near[(size_t)(std::clamp(y + oy, 0, from.h - 1) / kCell * d.near_w + std::clamp(column + ox, 0, from.w - 1) / kCell)]; };
        if (parts && (has(x) || has(x + kRun - 1))) {
            alignas(64) uint32_t rb1[kRun] = {}, g1[kRun] = {}, rb0[kRun] = {}, g0[kRun] = {};
            split = 0;
            for (int i = 0; i < kRun; i++) split |= m.in_tx[at + (size_t)i] | m.in_ty[at + (size_t)i];
            read(from, &m.in_sx[at], &m.in_sy[at], &m.in_tx[at], &m.in_ty[at], rb1, g1);
            read(d.below, &m.in_sx[at], &m.in_sy[at], &m.in_tx[at], &m.in_ty[at], rb0, g0);
            add_contents(rb1, g1, rb0, g0, rb, g);
        }
        widen_bytes(&m.rim[at], kRimMost / 255, q.rim);
        widen_bytes(&m.cover[at], 1 / 255.f, q.cover);
        widen_bytes(&m.ink[at], 1 / 255.f, q.ink);
        lens_shade(rb, g, &m.dim[at], q, d.alpha, out + x);
    }
}

// Row y of the glass, columns x0 to x1 rounded out to whole runs, into `out` (a whole row of m.box).
// What one row needs on the way.
struct Lines { std::vector<float> wide_knots, far_knots, knots, done; std::vector<uint32_t> out; };
static bool nothing(const uint8_t *v) {
    uint64_t eight[kRun / 8], any = 0;
    std::memcpy(eight, v, sizeof eight);
    for (uint64_t x : eight) any |= x;
    return !any;
}
// `again`: another part of the row that `l` was filled for.
static void render_row(const GlassCache::Data &d, Lines &l, const Shade &f, int y, int x0, int x1, uint32_t *out, double *light, size_t *lit, bool again = false) {
    const Map &m = d.map;
    const Map::Row &r = m.rows[(size_t)y];
    const Bits &sharp = f.clear ? d.half : d.soft;
    const Wide &wide = d.wide;
    const int ox = m.box.fLeft - d.source.fLeft, oy = m.box.fTop - d.source.fTop;
    const size_t row = (size_t)m.line[(size_t)y] * (size_t)m.box.width();
    if (!f.clear && !again) {
        const int n = d.knots;
        l.wide_knots.resize((size_t)n * 3);
        l.knots.resize((size_t)n * kPlanes);
        float v = std::clamp(((float)(y + oy) + 0.5f) / (float)wide.cell - 0.5f, 0.f, (float)(wide.h - 1));
        int i = std::clamp((int)v, 0, std::max(0, wide.h - 2));
        const float *above = &d.wide_knots[(size_t)(i * 3 * n)];
        mix_rows(above, wide.h > 1 ? above + 3 * n : above, v - (float)i, l.wide_knots.data(), 3 * n);
        if (!d.far_knots.empty()) {
            const float *high = &d.far_knots[(size_t)(i * 3 * n)];
            l.far_knots.resize((size_t)n * 3);
            mix_rows(high, wide.h > 1 ? high + 3 * n : high, v - (float)i, l.far_knots.data(), 3 * n);
        }
        response(f, l.wide_knots.data(), l.far_knots.data(), l.knots.data(), n, n);
        if (f.frosted) {
            l.done.resize((size_t)n * 3);
            frosted_response(f, l.wide_knots.data(), l.knots.data(), l.done.data(), n);
        }
    }
    alignas(64) Run q;
    for (int x = x0 / kRun * kRun; x < x1; x += kRun) {
        const size_t at = row + (size_t)x;
        // Past the bevel, glass reads the backdrop where it is.
        const bool flat = x >= r.flat_first && x + kRun <= r.flat_last &&
                          (f.frosted || (f.clear ? x + ox >= 2 && x + ox + kRun <= 2 * sharp.w - 4 && y + oy >= 1 && y + oy < 2 * sharp.h - 2
                                                 : x + ox >= 0 && x + ox + kRun <= sharp.w && y + oy >= 0 && y + oy < sharp.h));
        const bool solid = flat && f.alpha >= 1;
        // Between pieces that are spread out.
        if (!flat && nothing(&m.cover[at]) && nothing(&m.ink[at])) { std::fill_n(out + x, kRun, 0); continue; }
        if (solid && f.frosted) {
            frost(&l.done[(size_t)(x / kKnot)], d.knots, out + x);
            if (y % 8 == 0)
                for (int j = x / kKnot; j < (x + kRun) / kKnot; j++, ++*lit) {
                    const float *k = &l.wide_knots[(size_t)j];
                    *light += 0.2126f * k[0] + 0.7152f * k[d.knots] + 0.0722f * k[2 * d.knots];
                }
            continue;
        }
        if (f.frosted) frost(&l.wide_knots[(size_t)(x / kKnot)], d.knots, q.s);
        else if (flat && f.clear) enlarge_twice(sharp.row((y + oy - 1) >> 1), sharp.row(((y + oy - 1) >> 1) + 1), x + ox, (y + oy) & 1 ? 64 : 192, q.s);
        else if (flat) std::memcpy(q.s, sharp.row(y + oy) + x + ox, sizeof q.s);
        else fetch(sharp.px.data(), sharp.w, sharp.h, (float)(x + ox), (float)(y + oy), f.clear ? 0.5f : 1.f, &m.sx[at], &m.sy[at], q.s);
        if (!solid) {
            widen_bytes(&m.rim[at], kRimMost / 255, q.rim);
            widen_bytes(&m.cover[at], 1 / 255.f, q.cover);
            widen_bytes(&m.ink[at], 1 / 255.f, q.ink);
        }
        if (!f.clear) {
            q.knots = &l.knots[(size_t)(x / kKnot)];
            q.stride = d.knots;
            q.wide = &l.wide_knots[(size_t)(x / kKnot)];
            if (f.glow > 0 && !solid) {
                if (flat) std::memset(q.glow, 0, sizeof q.glow);
                else pick_up(wide.v.data(), wide.w, wide.h, (float)(x + ox), (float)(y + oy), 1 / (float)wide.cell, f.glow, &m.sx[at], &m.sy[at], q.wide, q.stride, q.glow);
            }
        }
        if (y % 8 == 0)
            for (int i = 0; i < kRun; i += 8)
                if (solid || q.cover[i] > 0) { *light += (0.2126 * (q.s[i] & 255) + 0.7152 * (q.s[i] >> 8 & 255) + 0.0722 * (q.s[i] >> 16 & 255)) / 255; ++*lit; }
        shade(f, q, solid, out + x);
    }
}

static bool draw_with(SkCanvas *canvas, const std::vector<GlassShape> &given, const GlassStyle &style, float alpha, GlassCache &cache);
bool draw_glass(SkCanvas *canvas, const std::vector<GlassShape> &given, const GlassStyle &style, float alpha, GlassCache &cache) {
    if (given.empty()) return true;
    // An app can make a picture of a view while a frame with the same view is drawn. The second one keeps nothing.
    if (cache.busy.exchange(true)) {
        GlassCache own;
        return draw_with(canvas, given, style, alpha, own);
    }
    const bool drawn = draw_with(canvas, given, style, alpha, cache);
    cache.busy = false;
    return drawn;
}
static bool draw_with(SkCanvas *canvas, const std::vector<GlassShape> &given, const GlassStyle &style, float alpha, GlassCache &cache) {
    std::vector<GlassShape> shapes = given;
    // A keyboard slides in with the same shape. On whole pixels it keeps its map, which is the largest part of drawing it.
    if (style.kind == SR_GLASS_KEYBOARD) for (auto &s : shapes)
        s.rect = SkRect::MakeXYWH(std::round(s.rect.fLeft), std::round(s.rect.fTop), std::round(s.rect.width()), std::round(s.rect.height()));
    // Other glass keeps its map on a page that slides, at the nearest whole pixel. It gets its exact place once it rests.
    if (cache.data && style.kind != SR_GLASS_LENS && style.kind != SR_GLASS_LENS_BELOW) {
        auto &d = *cache.data;
        const SkPoint now = {shapes[0].rect.fLeft, shapes[0].rect.fTop}, before = d.asked;
        d.asked = now;
        bool slides = !g_exact_pictures && before != now && d.shapes.size() == shapes.size();
        for (size_t i = 0; slides && i < shapes.size(); i++) {
            const SkRect a = d.shapes[i].rect.makeOffset(-d.shapes[0].rect.fLeft, -d.shapes[0].rect.fTop), b = shapes[i].rect.makeOffset(-now.fX, -now.fY);
            slides = std::fabs(a.fLeft - b.fLeft) < 0.02f && std::fabs(a.fTop - b.fTop) < 0.02f && std::fabs(a.fRight - b.fRight) < 0.02f && std::fabs(a.fBottom - b.fBottom) < 0.02f;
        }
        if (slides) {
            const float x = now.fX - d.shapes[0].rect.fLeft, y = now.fY - d.shapes[0].rect.fTop;
            const float dx = std::round(x) - x, dy = std::round(y) - y;
            for (auto &s : shapes) s.rect.offset(dx, dy);
            if (std::fabs(dx) > 0.02f || std::fabs(dy) > 0.02f) g_moved_pictures++;
        }
    }
    SkImageInfo info;
    size_t stride = 0;
    SkIPoint origin{};
    auto *pixels = (uint8_t *)canvas->accessTopLayerPixels(&info, &stride, &origin);
    if (!pixels || info.colorType() != kRGBA_8888_SkColorType) return false;
    SkRect tight = SkRect::MakeEmpty();
    for (auto &s : shapes) tight.join(s.rect);
    if (!(tight.width() < 8192 && tight.height() < 8192 && std::fabs(tight.fLeft) < 1e6f && std::fabs(tight.fTop) < 1e6f)) return false;
    SkIRect layer = SkIRect::MakeXYWH(origin.x(), origin.y(), info.width(), info.height()), clip = canvas->getDeviceClipBounds();
    if (!clip.intersect(layer)) return true;
    // What is out of focus comes into sight from further away.
    const int soft = style.blur > 0.2f && style.light != SR_GLASS_ONLY_LIGHT ? (int)std::ceil(3 * style.blur) : 0;
    if (soft) clip = clip.makeOutset(soft, soft);
    const float reach = kGlassReach * style.scale;
    if (!SkRect::Make(clip).intersects(tight.makeOutset(reach, reach))) return true;  // off screen
    const auto source_for = [&](int margin, int cell) {
        SkIRect r = tight.roundOut().makeOutset(margin, margin);
        // Cells stay put on screen, so that nothing shimmers when the glass moves.
        r.fLeft = (int)std::floor((float)r.fLeft / (float)cell) * cell;
        r.fTop = (int)std::floor((float)r.fTop / (float)cell) * cell;
        if (!r.intersect(layer) || r.width() < 4 || r.height() < 4) r.setEmpty();
        return r;
    };
    const void *picture = pixels;
    if (style.kind == SR_GLASS_LENS_BELOW) {
        const SkIRect r = source_for((int)std::ceil(8 * style.scale), 1);
        Below b{picture, r, {}};
        b.px.size(r.width(), r.height());
        in_bands(r.height(), r.width(), [&](int first, int last) { for (int y = first; y < last; y++) std::memcpy(b.px.row(y), pixels + (size_t)(r.fTop + y - origin.y()) * stride + (size_t)(r.fLeft - origin.x()) * 4, (size_t)r.width() * 4); });
        if (!r.isEmpty()) keep_below(std::move(b));
        return true;
    }
    if (!cache.data) cache.data = std::make_unique<GlassCache::Data>();
    auto &d = *cache.data;

    // Keep the map when the glass only moved by whole pixels.
    GlassStyle plain = style;
    plain.tint = d.style.tint, plain.blur = d.style.blur;  // the map has neither in it
    // Glass far larger than what is to be seen of it, as when a symbol grows past the screen, gets a map for that part only.
    const SkIRect whole = tight.makeOutset(reach, reach).roundOut();
    const SkIRect sight = (int64_t)whole.width() * whole.height() > 2 * (int64_t)clip.width() * clip.height() ? clip : whole;
    const bool partly = sight != whole;
    bool same = d.style == plain && d.shapes.size() == shapes.size() && partly == d.partly && (!partly || sight == d.sight);
    float mx = 0, my = 0;
    if (same) {
        mx = std::round(shapes[0].rect.fLeft - d.shapes[0].rect.fLeft);
        my = std::round(shapes[0].rect.fTop - d.shapes[0].rect.fTop);
        if (partly && (mx || my)) same = false;
        for (size_t i = 0; same && i < shapes.size(); i++) {
            SkRect a = d.shapes[i].rect.makeOffset(mx, my), b = shapes[i].rect;
            same = alike(d.shapes[i].outline, shapes[i].outline) && std::fabs(d.shapes[i].radius - shapes[i].radius) < 0.02f && std::fabs(d.shapes[i].low - shapes[i].low) < 0.02f && d.shapes[i].turned == shapes[i].turned && d.shapes[i].eased == shapes[i].eased && std::fabs(a.fLeft - b.fLeft) < 0.02f && std::fabs(a.fTop - b.fTop) < 0.02f &&
                   std::fabs(a.fRight - b.fRight) < 0.02f && std::fabs(a.fBottom - b.fBottom) < 0.02f;
        }
    }
    bool fresh = !same || d.alpha != alpha || !(d.style == style);
    if (same) {
        d.map.box.offset((int)mx, (int)my);
        d.map.shadow_box.offset((int)mx, (int)my);
        for (auto &s : d.shapes) s.rect.offset(mx, my);
        if (mx || my) d.tiles.placed = d.tiles.valid = false;
        d.style = style;
    } else {
        d.shapes = shapes;
        d.style = style;
        d.sight = sight, d.partly = partly;
        d.tiles.placed = false;
        build_map(d.map, shapes, style, sight);
    }
    d.alpha = alpha;
    const Map &m = d.map;

    if (style.light == SR_GLASS_ONLY_LIGHT) {
        SkIRect area = m.box;
        if (!area.intersect(clip)) return true;
        SkBitmap aside;
        const bool direct = canvas->isClipRect() || clip_leaves(canvas, area);
        if (!direct) {
            aside.allocPixels(SkImageInfo::Make(area.width(), area.height(), kRGBA_8888_SkColorType, kPremul_SkAlphaType, info.refColorSpace()));
            canvas->readPixels(aside.pixmap(), area.fLeft, area.fTop);
        }
        in_bands(area.height(), area.width(), [&](int first, int last) {
            for (int y = area.fTop + first; y < area.fTop + last; y++) {
                const int left = m.box.fLeft;
                const Map::Row &r = m.rows[(size_t)(y - m.box.fTop)];
                const size_t at = (size_t)m.line[(size_t)(y - m.box.fTop)] * (size_t)m.box.width();
                auto *row = direct ? (uint32_t *)(pixels + (size_t)(y - origin.y()) * stride) + (left - origin.x()) : (uint32_t *)aside.getAddr32(0, y - area.fTop) + (left - area.fLeft);
                const auto span = [&](int a, int b) {
                    a = std::max(a, area.fLeft - left), b = std::min(b, area.fRight - left);
                    if (a < b) light_up(row + a, &m.rim[at + (size_t)a], &m.cover[at + (size_t)a], alpha, style.kind == SR_GLASS_CLEAR, b - a);
                };
                span(r.first, std::min(r.flat_first, r.last));
                span(std::max(r.flat_last, r.first), r.last);
            }
        });
        if (!direct) {
            aside.setImmutable();
            draw_clipped(canvas, aside.asImage().get(), area.topLeft());
        }
        return true;
    }

    SkIRect part = m.box, area = m.box;  // the glass and that with its shadow, as far as they are in sight
    if (!m.shade.empty()) area.join(m.shadow_box);
    if (!area.intersect(clip)) area.setEmpty();
    Shade f{};
    bool still = false, keep = false, tiled = false;
    if (part.intersect(clip)) {
        // What the glass can read: itself, and for regular glass the reach of the wide blur.
        const bool lens = style.kind == SR_GLASS_LENS;
        const int margin = (int)std::ceil((lens || style.kind == SR_GLASS_KEYBOARD ? 8 : style.kind == SR_GLASS_CLEAR ? 4 : kWideSigma * 2.6f) * style.scale), cell = lens ? 1 : std::max(2, (int)std::lround(kWideCell * style.scale));
        const SkIRect source = source_for(margin, cell);
        if (source.isEmpty()) return true;
        if (lens) d.below = take_below(picture, source);
        if (d.source != source || d.drawn != part) fresh = true, d.tiles.placed = false;
        d.source = source;
        d.drawn = part;
        const View back{(const uint32_t *)(pixels + (size_t)(source.fTop - origin.y()) * stride) + (source.fLeft - origin.x()), source.width(), source.height(), stride / 4};
        // While the glass itself changes, nothing is kept, so there is nothing to compare either.
        auto &t = d.tiles;
        Print print;
        if (fresh) t.cells.clear();
        const bool first = t.cells.empty();
        const int changed = fresh ? 1 : compare_cells(t, back);
        if (!fresh) fingerprint(d.below.px.data(), (int)d.below.px.size(), print);
        // Over a moving backdrop, colour each row just before it is used. Once the backdrop stands still, keep the result.
        still = !fresh && !changed && print == d.print;
        keep = still && !d.kept;
        // Where most of it stands still, keep the result too and draw over it where something has changed.
        const int top = area.fTop;
        if (t.top != top) t.placed = t.valid = false;
        tiled = keep || (!still && !fresh && !first && !lens && !g_exact_pictures && (size_t)changed * 2 < t.cells.size());
        if (!still && !tiled) t.valid = false;
        if (keep) t.valid = false;  // all of it once more, exactly
        if (!still || keep) f = prepare_frame(d, back);
        if (tiled) {
            t.top = top;
            t.w = m.box.width() / kRun, t.h = (area.height() + kTile - 1) / kTile;
            d.out.size(m.box.width(), m.box.height());
            if (lens) tiled = false;
            else {
                if (!t.placed) t.valid = false, place_tiles(d, f.clear ? margin + 2 : 3, f.frosted);
                find_stale(d, f.clear);
                if (!t.valid) t.light.assign(t.stale.size(), {});
                for (size_t i = 0; i < t.stale.size(); i++) if (t.stale[i]) t.light[i] = {};
                t.valid = true;
            }
        }
        d.kept = still;
        d.print = print;
    } else {
        part.setEmpty();  // only the shadow is in sight, and intersect() has left `part` as it was
    }

    // Write straight to the pixels when the clip is a rectangle; otherwise let Skia clip a picture of the result.
    SkBitmap aside;
    if (area.isEmpty()) return true;
    const bool direct = !soft && (canvas->isClipRect() || clip_leaves(canvas, area));
    if (!direct) {
        aside.allocPixels(SkImageInfo::Make(area.width(), area.height(), kRGBA_8888_SkColorType, kPremul_SkAlphaType, info.refColorSpace()));
        in_bands(area.height(), area.width(), [&](int first, int last) { std::memset(aside.getAddr32(0, first), 0, (size_t)(last - first) * aside.rowBytes()); });
        pixels = (uint8_t *)aside.getPixels();
        stride = aside.rowBytes();
        origin = {area.fLeft, area.fTop};
    }
    std::vector<std::pair<double, size_t>> lights((size_t)bands(area.height()));
    in_bands(area.height(), area.width(), [&](int first, int last) {
    static thread_local Lines lines;
    lines.out.resize((size_t)m.box.width() + kRun);
    auto &[light, lit] = lights[(size_t)(first / kBand)];
    for (int y = area.fTop + first; y < area.fTop + last; y++) {
        uint8_t *row = pixels + (size_t)(y - origin.y()) * stride;
        if (!m.shade.empty() && y >= m.shadow_box.fTop && y < m.shadow_box.fBottom) {
            const int sy = y - m.shadow_box.fTop, left = m.shadow_box.fLeft;
            const Map::Row &r = m.shade_rows[(size_t)sy];
            const uint8_t *shade = &m.shade[(size_t)m.shade_line[(size_t)sy] * (size_t)m.shadow_box.width()];
            auto span = [&](int a, int b) {
                a = std::max(a, area.fLeft - left);
                b = std::min(b, area.fRight - left);
                if (a < b) blend_shadow(row + (size_t)(left + a - origin.x()) * 4, shade + a, b - a, (unsigned)std::lround(alpha * 256));
            };
            span(r.first, std::min(r.solid_first, r.last));
            span(std::max(r.solid_last, r.first), r.last);
        }
        if (y >= part.fTop && y < part.fBottom && !part.isEmpty()) {
            const int gy = y - m.box.fTop, left = m.box.fLeft;
            const Map::Row &r = m.rows[(size_t)gy];
            const int a = std::max(r.first, part.fLeft - left), b = std::min(r.last, part.fRight - left);
            uint32_t *glass_row = still || tiled ? d.out.row(gy) : lines.out.data();
            const auto darken_part = [&](int a, int b) {
                if (m.inner.empty() || style.tint.fA > 0.5f) return;  // tinted glass has the same light all over
                const Map::Row &n = m.inner_rows[(size_t)gy];
                const uint8_t *by = &m.inner[(size_t)m.inner_line[(size_t)gy] * (size_t)m.box.width()];
                if (const int to = std::min(b, n.solid_first); a < to) darken(glass_row + a, by + a, to - a);
                if (const int from = std::max(a, n.solid_last); from < b) darken(glass_row + from, by + from, b - from);
            };
            if (a < b && tiled) {
                const size_t tiles = (size_t)((y - area.fTop) / kTile * d.tiles.w);
                bool again = false;
                for (int run = a / kRun; run * kRun < b; run++) if (d.tiles.stale[tiles + (size_t)run]) {
                    const int from = std::max(a, run * kRun), to = std::min(b, (run + 1) * kRun);
                    auto &[light, lit] = d.tiles.light[tiles + (size_t)run];
                    render_row(d, lines, f, gy, from, to, glass_row, &light, &lit, std::exchange(again, true));
                    darken_part(from, to);
                }
            } else if (a < b && (!still || keep)) {
                if (style.kind == SR_GLASS_LENS) render_lens_row(d, gy, a, b, glass_row);
                else render_row(d, lines, f, gy, a, b, glass_row, &light, &lit);
                darken_part(a, b);
            }
            auto over = [&](int from, int to, bool solid) {
                from = std::max(from, a);
                to = std::min(to, b);
                if (from >= to) return;
                uint8_t *at = row + (size_t)(left + from - origin.x()) * 4;
                auto *glass = (const uint8_t *)(glass_row + from);
                if (solid) std::memcpy(at, glass, (size_t)(to - from) * 4);
                else blend_over(at, glass, to - from);
            };
            const int s0 = alpha >= 1 ? r.solid_first : b, s1 = alpha >= 1 ? r.solid_last : b;
            over(a, s0, false);
            over(s0, s1, true);
            over(s1, b, false);
        }
    }
    });
    double light = 0;
    size_t lit = 0;
    for (auto &l : lights) light += l.first, lit += l.second;
    if (tiled) for (auto &l : d.tiles.light) light += l.first, lit += l.second;
    if (lit) cache.luminance = (float)(light / (double)lit);
    if (!direct) {
        aside.setImmutable();
        if (soft) {
            SkIRect made;
            SkIPoint at{};
            const SkIRect all = SkIRect::MakeWH(area.width(), area.height());
            const auto blurred = SkImages::MakeWithFilter(aside.asImage(), soft_blur(style.blur, false).get(), all, all.makeOutset(soft, soft), &made, &at);
            if (blurred) draw_clipped(canvas, blurred->makeSubset(nullptr, made, {}).get(), area.topLeft() + at);
        } else draw_clipped(canvas, aside.asImage().get(), area.topLeft());
    }
    return true;
}

// In the average colour of glass.
SkColor4f plain_glass(const GlassStyle &s, float alpha) {
    if (s.kind == SR_GLASS_LENS_BELOW || s.light == SR_GLASS_ONLY_LIGHT) return {0, 0, 0, 0};
    if (s.tint.fA > 0) return {s.tint.fR, s.tint.fG, s.tint.fB, s.tint.fA * 0.9f * alpha};
    float v = s.dark ? 0.15f : 0.97f;
    return {v, v, v, (s.kind == SR_GLASS_CLEAR || s.kind == SR_GLASS_LENS ? 0.12f : 0.6f) * alpha};
}
