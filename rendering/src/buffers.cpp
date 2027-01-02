// Layers need the same large buffers in every frame. The system takes longer to hand them out and take them back than most
// drawing takes, so the last ones are kept. The linker sends Skia's own calls here (--wrap).
#include "frame.h"

#include <malloc.h>
#include <sys/mman.h>

#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <map>
#include <mutex>
#include <vector>

#define MALLOC _Z15sk_malloc_flagsmj
#define FREE _Z7sk_freePv
#define REALLOC _Z16sk_realloc_throwPvm
#define JOIN(a, b) a##b
#define NAME(a, b) JOIN(a, b)
extern "C" void *NAME(__real_, MALLOC)(size_t, unsigned);
extern "C" void NAME(__real_, FREE)(void *);
extern "C" void *NAME(__real_, REALLOC)(void *, size_t);

namespace {
constexpr size_t kLarge = 256 << 10, kPage = 4096, kLargePage = 2 << 20, kKept = 160 << 20;
struct Buffers {
    std::mutex lock;
    std::map<void *, size_t> used;
    std::vector<std::pair<void *, size_t>> idle;  // the oldest first
    size_t kept = 0;
    static Buffers &shared() { static Buffers &b = *new Buffers; return b; }

    void *take(size_t size, bool clear) {
        // A few sizes, so that a slightly larger or smaller layer finds one.
        const size_t step = std::max(kPage * 16, (size_t)1 << (60 - __builtin_clzl(size)));
        if (size > SIZE_MAX / 2) return nullptr;
        const size_t whole = (size + step - 1) / step * step;
        void *p = nullptr;
        {
            std::lock_guard<std::mutex> hold(lock);
            // The smallest that is large enough, since a layer that slides off the screen is a little smaller in every frame.
            size_t best = idle.size();
            for (size_t i = idle.size(); i-- > 0;) if (idle[i].second >= whole && idle[i].second <= whole * 2 && (best == idle.size() || idle[i].second < idle[best].second)) best = i;
            if (best < idle.size()) {
                p = idle[best].first;
                kept -= idle[best].second;
                used[p] = idle[best].second;
                idle.erase(idle.begin() + (long)best);
            }
        }
        if (p) {
            constexpr size_t kPart = 1 << 20;
            if (clear && g_old_contents == 1) g_old_contents = 2;
            else if (clear) in_parallel((int)((size + kPart - 1) / kPart), [&](int i) { std::memset((char *)p + (size_t)i * kPart, 0, std::min(kPart, size - (size_t)i * kPart)); });
            return p;
        }
        if (!(p = map(whole))) return nullptr;
        std::lock_guard<std::mutex> hold(lock);
        used[p] = whole;
        return p;
    }
    // New memory. The first touch of each page is slow, most of all from several cores at once, so large buffers ask for large pages,
    // and smaller ones get all of theirs at once.
    static void *map(size_t size) {
        const size_t extra = size >= kLargePage ? kLargePage : 0;
        void *p = mmap(nullptr, size + extra, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | (extra ? 0 : MAP_POPULATE), -1, 0);
        if (p == MAP_FAILED) return nullptr;
        if (!extra) return p;
        char *from = (char *)p, *at = (char *)(((uintptr_t)p + extra - 1) / extra * extra);
        if (at > from) munmap(from, (size_t)(at - from));
        if (char *end = from + size + extra; end > at + size) munmap(at + size, (size_t)(end - at - size));
        madvise(at, size, MADV_HUGEPAGE);
        return at;
    }
    // 0 if it isn't one of these. They start at a page, which hardly any others do.
    size_t size_of(void *p) {
        if ((uintptr_t)p % kPage) return 0;
        std::lock_guard<std::mutex> hold(lock);
        auto i = used.find(p);
        return i == used.end() ? 0 : i->second;
    }
    bool give(void *p) {
        if (!p || (uintptr_t)p % kPage) return false;
        std::vector<std::pair<void *, size_t>> old;
        {
            std::lock_guard<std::mutex> hold(lock);
            auto i = used.find(p);
            if (i == used.end()) return false;
            idle.emplace_back(p, i->second);
            kept += i->second;
            used.erase(i);
            while (kept > kKept) { old.push_back(idle.front()); kept -= idle.front().second; idle.erase(idle.begin()); }
        }
        for (auto &[q, size] : old) munmap(q, size);
        return true;
    }
};
}  // namespace

extern "C" void *NAME(__wrap_, MALLOC)(size_t size, unsigned flags) {
    if (size >= kLarge) if (void *p = Buffers::shared().take(size, flags & 1)) return p;  // 1: SK_MALLOC_ZERO_INITIALIZE
    return NAME(__real_, MALLOC)(size, flags);
}
extern "C" void NAME(__wrap_, FREE)(void *p) { if (!Buffers::shared().give(p)) NAME(__real_, FREE)(p); }
extern "C" void *NAME(__wrap_, REALLOC)(void *p, size_t size) {
    const size_t had = p ? Buffers::shared().size_of(p) : 0;
    if (!had) return NAME(__real_, REALLOC)(p, size);
    void *to = size ? NAME(__real_, REALLOC)(nullptr, size) : nullptr;
    if (to) std::memcpy(to, p, std::min(had, size));
    Buffers::shared().give(p);
    return to;
}

// Apps that make their own pixels (games, video filters) also ask for the same megabytes in every frame. The C library gives them back to the system
// each time, and clearing new ones takes longer than filling them. So it keeps up to 64 MB. Settings from outside win.
__attribute__((constructor)) static void keep_large_memory() {
    if (std::getenv("MALLOC_TRIM_THRESHOLD_") || std::getenv("MALLOC_MMAP_THRESHOLD_") || std::getenv("GLIBC_TUNABLES")) return;
    mallopt(M_MMAP_THRESHOLD, 32 << 20);
    mallopt(M_TRIM_THRESHOLD, 64 << 20);
}
