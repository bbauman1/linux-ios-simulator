// Runs SwiftUI's shader effects and fragment functions eight pixels at a time. Once in every library that has any; metalc adds it.
#pragma once
#include "tapsim_shader.h"
typedef void (*TMEight)(const TMEffectSpan *, volatile int *, float *);  // goes on from pixel *done, and counts there
typedef void (*TMOrdinary)(const TMEffectSpan *, float *);
static thread_local void *tm_back[5];
extern "C" { __attribute__((visibility("hidden"))) thread_local bool tm_asked; }  // a derivative wants blocks of four by two
// Called where these pixels want to go different ways
extern "C" __attribute__((noinline, noreturn)) void tm_leave() { __builtin_longjmp(tm_back, 1); }
__attribute__((noinline)) static bool together(TMEight f, const TMEffectSpan *s, volatile int *done, float *out) {
  if (__builtin_setjmp(tm_back)) return false;
  f(s, done, out);
  return true;
}
// One row, eight pixels at a time. `one` is the ordinary version, for the rest and for pixels that part ways.
extern "C" void tm_rows(TMEight f, TMOrdinary one, const TMEffectSpan *s, float *out) {
  auto ordinary = [&](int i, int n) { TMEffectSpan t = *s; t.x += i, t.count = n; if (t.colors) t.colors += i * 4; one(&t, out + i * 4); };
  volatile int done = 0;
  int last = -64, missed = 0;
  while (done + 8 <= s->count && !together(f, s, &done, out)) {
    // A shader whose pixels keep parting ways is quicker without trying.
    const int i = done;
    missed = i - last < 32 ? missed + 1 : 0;
    const int n = missed < 4 ? 8 : s->count - i < 64 ? s->count - i : 64;
    ordinary(i, n);
    last = i + n, done = i + n;
  }
  if (done >= s->count) return;
  // The rest, together with pixels that have been drawn already
  const int rest = done;
  if (s->count >= 8 && missed < 4) { done = s->count - 8; if (together(f, s, &done, out)) return; }
  ordinary(rest, s->count - rest);
}

typedef void (*TMEightFragments)(const TMArguments *, const TMSpan *, volatile int *, float *, uint8_t *, bool quads);
typedef void (*TMOrdinaryFragments)(const TMArguments *, const TMSpan *, float *, float *, uint8_t *);
__attribute__((noinline)) static bool together(TMEightFragments f, const TMArguments *a, const TMSpan *s, volatile int *done, float *colors, uint8_t *live, bool quads) {
  if (__builtin_setjmp(tm_back)) return false;
  f(a, s, done, colors, live, quads);
  return true;
}
// The same for a row of a triangle, which has at most 128 pixels
extern "C" void tm_fragments(TMEightFragments f, TMOrdinaryFragments one, const TMArguments *a, const TMSpan *s, float *colors, float *depths, uint8_t *live, int targets, bool quads, bool lazily) {
  if (s->count < 8) {
    // A short row: the places after its end are worked out too, but count for nothing.
    const int n = s->count;
    TMSpan whole = *s;
    whole.count = 8;
    uint8_t only[8] = {};
    __builtin_memcpy(only, live, n);
    alignas(32) float all[8 * 4 * 8];
    for (int tries = 0; tries < 2 && targets <= 8; tries++) {
      volatile int done = 0;
      if (together(f, a, &whole, &done, all, only, quads)) {
        __builtin_memcpy(colors, all, n * targets * 16);
        __builtin_memcpy(live, only, n);
        return;
      }
      if (!tm_asked || !lazily || quads) break;
      tm_asked = false, quads = true;
      __builtin_memcpy(only, live, n);
    }
    one(a, s, colors, depths, live);
    return;
  }
  auto ordinary = [&](int i, int n) {
    uint8_t only[128] = {};
    __builtin_memcpy(only + i, live + i, n);
    one(a, s, colors, depths, only);
    __builtin_memcpy(live + i, only + i, n);
  };
  volatile int done = 0;
  int last = -64, missed = 0;
  while (done + 8 <= s->count && !together(f, a, s, &done, colors, live, quads)) {
    if (tm_asked && lazily && !quads) { tm_asked = false, quads = true; continue; }
    const int i = done;
    missed = i - last < 32 ? missed + 1 : 0;
    const int n = missed < 4 ? 8 : s->count - i;
    ordinary(i, n);
    last = i + n, done = i + n;
  }
  if (done >= s->count) return;
  const int rest = done;
  if (s->count >= 8 && missed < 4) {
    done = s->count - 8;
    if (together(f, a, s, &done, colors, live, quads)) return;
    if (tm_asked && lazily && !quads) { tm_asked = false; if (together(f, a, s, &done, colors, live, true)) return; }
  }
  ordinary(rest, s->count - rest);
}

typedef void (*TMEightThreads)(const TMArguments *, const uint32_t *group, const uint32_t *size, const uint32_t *groups, const uint32_t *threads, const uint32_t *p, const uint32_t *at, uint32_t count, volatile int *);
__attribute__((noinline)) static bool together(TMEightThreads f, const TMArguments *a, const uint32_t *group, const uint32_t *size, const uint32_t *groups, const uint32_t *threads, const uint32_t *p, const uint32_t *at, uint32_t count, volatile int *done) {
  if (__builtin_setjmp(tm_back)) return false;
  f(a, group, size, groups, threads, p, at, count, done);
  return true;
}
// One row of a threadgroup, whose first thread is number `first`. Returns how many threads have run: the rest, less than eight, is left.
extern "C" uint32_t tm_threads8(TMEightThreads f, void (*one)(void *, uint32_t), void *context, const TMArguments *a, const uint32_t *group, const uint32_t *size, const uint32_t *groups, const uint32_t *threads, const uint32_t *p, const uint32_t *at, uint32_t first, uint32_t count) {
  volatile int done = 0;
  while (done + 8 <= (int)count && !together(f, a, group, size, groups, threads, p, at, count, &done)) {
    const int i = done;
    for (int k = 0; k < 8; k++) one(context, first + i + k);
    done = i + 8;
  }
  return done;
}
