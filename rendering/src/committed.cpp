// A second tree of layers, which only drawing uses. An app changes its layers whenever it likes; at the end of a frame the copy is
// brought up to date with what changed, and from then on another thread can go on drawing it while the app is busy.
#include "layer.h"

#include <algorithm>
#include <utility>

std::recursive_mutex &committed_lock() { static auto &l = *new std::recursive_mutex; return l; }

const SrLayer *top_of(const SrLayer *l) {
    while (const SrLayer *up = l->parent ? l->parent : l->masked) l = up;
    return l;
}
const SrLayer *seen_through(const SrLayer *p) { return p->portal_flags & SR_PORTAL_MATCHES_POSITION ? top_of(p->portal) : p->portal; }
void changed(SrLayer *l, int parts) {
    l->new_parts |= parts;
    for (SrLayer *a = l; a && !a->stale; a = a->parent ? a->parent : a->masked) a->stale = true;
    g_tree_version++;
}
void changed_property(SrLayer *l, int p) {
    l->new_props.set((size_t)p);
    changed(l, 0);
}

static SrLayer *copy_of(SrLayer *l) {
    if (!l) return nullptr;
    if (!l->copy) {
        l->copy = Ref<SrLayer>::adopt(new SrLayer);
        l->copy->kind = l->kind;
        l->copy->is_copy = true;
    }
    return l->copy.get();
}
// Skia works these out when they are first asked for, and then two threads could do so at once.
static const SkPath &ready(const SkPath &p) {
    (void)p.getBounds();
    (void)p.isConvex();
    return p;
}
static void update(SrLayer *l) {
    if (!l->stale) return;
    l->stale = false;
    SrLayer *c = copy_of(l);
    if (l->new_props.any()) for (size_t i = 0; i < l->new_props.size(); i++) if (l->new_props[i]) c->props[i] = l->props[i];
    l->new_props.reset();
    const int parts = std::exchange(l->new_parts, 0);
    if (parts & SrLayer::CONTENTS) { c->image = l->image; c->picture = l->picture; c->blur_mask = l->blur_mask; }
    if (parts & SrLayer::PATHS) { c->path = ready(l->path); c->shadow_path = ready(l->shadow_path); c->has_shadow_path = l->has_shadow_path; }
    if (parts & SrLayer::ANIMATIONS) {
        // Copies, since the app may take one off and add it again, which sets when it begins.
        c->animations.clear();
        for (auto &a : l->animations) {
            for (auto &k : a->keys) ready(k.path);
            c->animations.push_back(a->copy());
        }
    }
    if (parts & SrLayer::CHILDREN) {
        const auto old = std::move(c->children);
        for (auto &k : old) if (k->parent == c) k->parent = nullptr;
        c->children.clear();
        for (auto &k : l->children) {
            c->children.emplace_back(copy_of(k.get()));
            k->copy->parent = c;
        }
    }
    if (parts & SrLayer::LINKS) {
        if (c->mask && c->mask->masked == c) c->mask->masked = nullptr;
        c->mask = Ref<SrLayer>(copy_of(l->mask.get()));
        if (c->mask) c->mask->masked = c;
        if (c->portal) std::erase(c->portal->shown_in, c);
        c->portal = copy_of(l->portal);
        c->portal_flags = l->portal_flags;
        c->only_there = l->only_there;
        if (c->portal) c->portal->shown_in.push_back(c);
    }
    for (auto &k : l->children) update(k.get());
    if (l->mask) update(l->mask.get());
}
static std::vector<SrLayer *> &portals() { static auto &all = *new std::vector<SrLayer *>; return all; }
void note_portal(SrLayer *l, bool is_one) {
    if (l->is_copy) return;
    std::lock_guard<std::recursive_mutex> hold(committed_lock());
    std::erase(portals(), l);
    if (is_one) portals().push_back(l);
}
// What it was taken from may not be part of any tree now, and then nobody told its copy.
static void at_top(SrLayer *l) { if (!l->parent && !l->masked) l->copy->parent = l->copy->masked = nullptr; }
SrLayer *commit(SrLayer *root) {
    update(root);
    at_top(root);
    // The source of a portal can be in another tree, and where it lies there counts as well, so all of that tree is needed.
    for (bool more = true; more;) {
        more = false;
        for (SrLayer *p : portals()) {
            if (!p->copy) continue;
            auto *top = (SrLayer *)top_of(p->portal);
            if (top->stale) { update(top); more = true; }
            at_top(top);
        }
    }
    return copy_of(root);
}

// `done` isn't asked, because that is set by the thread that is busy.
bool moves(const SrLayer *l, double time, int portals) {
    if (l->props[SR_SPEED][0] == 0 || (portals == 0 && stays_hidden(l))) return false;
    if (!l->animations.empty()) {
        const double local = sr_layer_convert_time(l, time);
        for (auto &a : l->animations) if (a->speed != 0 && !a->finished(local)) return true;
    }
    for (auto &c : l->children) if (moves(c.get(), time, portals)) return true;
    if (l->portal && portals < 3 && moves(seen_through(l), time, portals + 1)) return true;
    return l->mask && moves(l->mask.get(), time, portals);
}
