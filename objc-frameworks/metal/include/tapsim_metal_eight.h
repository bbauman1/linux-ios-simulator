// Runs SwiftUI's shader effects eight pixels at a time. Once in every library that has any; metalc adds it.
#pragma once
#include "tapsim_shader.h"
typedef void (*TMEight)(const TMEffectSpan *, volatile int *, float *);  // goes on from pixel *done, and counts there
typedef void (*TMOrdinary)(const TMEffectSpan *, float *);
static thread_local void *tm_back[5];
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
