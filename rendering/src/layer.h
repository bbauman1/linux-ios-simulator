// Layers, animations and presentation values.
#pragma once
#include "internal.h"
#include "glass.h"

#include <array>
#include <map>

using Values = std::vector<double>;

struct SrAnimation : SrObject {
    int property = 0;
    double duration = 0.25;
    struct Key { double time; Values values; SkPath path; };
    std::vector<Key> keys;
    std::map<int, std::array<double, 4>> timing;  // by segment, -1 for the whole
    bool spring = false;
    double mass = 1, stiffness = 100, damping = 10, velocity = 0;
    int mode = SR_CALC_LINEAR;
    double repeat = 1, speed = 1, offset = 0;
    bool autoreverses = false, additive = false, removed = true;
    int fill = SR_FILL_REMOVED;
    SrAnimationCompletion completion = nullptr;
    void *user = nullptr;
    // Set when added to a layer.
    std::string key;
    double begin = 0;
    bool done = false;

    double local(double time) const { return (time - begin) * speed + offset; }
    double cycle() const { return duration * (autoreverses ? 2 : 1); }
    double active() const { return cycle() * repeat; }
    bool finished(double time) const { return speed > 0 && local(time) >= active(); }
    // Progress through the keyframes, or false when it has no effect.
    bool progress(double time, double *out) const;
    bool evaluate(double p, Values *v, SkPath *path) const;
};

struct SrLayer : SrObject {
    int kind = SR_LAYER_PLAIN;
    std::array<Values, SR_LAYER_PROPERTY_COUNT> props;
    Ref<SrImage> image;
    Ref<SrPicture> picture;
    SkPath path, shadow_path;
    bool has_shadow_path = false;
    Ref<SrLayer> mask;
    Ref<SrImage> blur_mask;  // how wide the layer's blurs are
    SrLayer *portal = nullptr;  // a layer drawn again inside this one; not kept alive
    int portal_flags = 0;
    std::vector<SrLayer *> shown_in;  // the layers this one is the portal of
    std::vector<Ref<SrLayer>> children;
    SrLayer *parent = nullptr;
    SrLayer *masked = nullptr;  // the layer this one is the mask of
    std::vector<Ref<SrAnimation>> animations;
    void *user = nullptr;
    std::string name;
    mutable std::map<int, std::shared_ptr<GlassCache>> glass;  // by index of the style within a container

    SrLayer();
    ~SrLayer() override;
};

// Values of a layer at a time. NAN means the model values.
struct Presentation {
    const SrLayer *layer;
    std::map<int, Values> changed;
    SkPath path;

    Presentation(const SrLayer *, double time);
    const Values &get(int p) const {
        auto it = changed.find(p);
        return it != changed.end() ? it->second : layer->props[p];
    }
    double num(int p) const { return get(p)[0]; }
    SkRect bounds() const { auto &b = get(SR_BOUNDS); return SkRect::MakeXYWH((float)b[0], (float)b[1], (float)b[2], (float)b[3]); }
    SrColor color(int p) const { auto &c = get(p); return {c[0], c[1], c[2], c[3]}; }
};

// Bumped by every change to any layer, so a surface can skip idle frames.
extern std::atomic<uint64_t> g_tree_version;
bool tree_animating(const SrLayer *, bool moving_only = false);  // moving: leaves out stopped clocks
int property_count(int p);  // 0: any number of values
