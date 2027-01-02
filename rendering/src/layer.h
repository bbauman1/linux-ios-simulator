// Layers, animations and presentation values.
#pragma once
#include "internal.h"
#include "glass.h"

#include <array>
#include <bitset>
#include <map>
#include <mutex>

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

    // What drawing needs of it.
    Ref<SrAnimation> copy() const {
        auto c = Ref<SrAnimation>::adopt(new SrAnimation);
        c->property = property, c->duration = duration, c->keys = keys, c->timing = timing;
        c->spring = spring, c->mass = mass, c->stiffness = stiffness, c->damping = damping, c->velocity = velocity;
        c->mode = mode, c->repeat = repeat, c->speed = speed, c->offset = offset;
        c->autoreverses = autoreverses, c->additive = additive, c->removed = removed, c->fill = fill;
        c->key = key, c->begin = begin, c->done = done;
        return c;
    }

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
    bool only_there = false;          // one of them hides it at its own place
    std::vector<Ref<SrLayer>> children;
    SrLayer *parent = nullptr;
    SrLayer *masked = nullptr;  // the layer this one is the mask of
    std::vector<Ref<SrAnimation>> animations;
    void *user = nullptr;
    std::string name;
    mutable std::map<int, std::shared_ptr<GlassCache>> glass;  // by index of the style within a container

    // See committed.cpp. What changed since `copy` was brought up to date:
    Ref<SrLayer> copy;
    std::bitset<SR_LAYER_PROPERTY_COUNT> new_props;
    enum { CONTENTS = 1, PATHS = 2, CHILDREN = 4, LINKS = 8, ANIMATIONS = 16 };
    int new_parts = 0;
    bool is_copy = false;
    bool stale = true;  // this layer or one below it changed. Then all above it are stale too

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
const SrLayer *top_of(const SrLayer *);
const SrLayer *seen_through(const SrLayer *portal);  // all of the tree that can change what it shows
// Every change to a layer goes through one of these.
void changed(SrLayer *, int parts);
void changed_property(SrLayer *, int property);
// The copy of a tree that only drawing uses, brought up to date. Hold the lock while using it.
std::recursive_mutex &committed_lock();
SrLayer *commit(SrLayer *root);
void note_portal(SrLayer *, bool is_one);
bool moves(const SrLayer *, double time, int portals = 0);  // whether an animation runs at that time, by the clock alone
// Nothing in a hidden layer needs new frames, such as a spinner that waits for its time. A portal can still show what is in it.
inline bool stays_hidden(const SrLayer *l) { return l->props[SR_HIDDEN][0] != 0 && l->animations.empty(); }
// moving: leaves out stopped clocks and what is hidden. The source of a portal can be in another tree. portals: how many we came through.
bool tree_animating(const SrLayer *, bool moving_only = false, int portals = 0);
int property_count(int p);  // 0: any number of values
