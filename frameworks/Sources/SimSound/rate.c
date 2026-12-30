// Changes the sample rate of sound in blocks, and its speed or pitch. The audio engine uses both.
#include "SimSound/simsound.h"

#include <math.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

// ---- Another rate ----

enum { SIDE = 16, PHASES = 256, TAPS = SIDE * 2, MAX_CHANNELS = 8 }; // frames on each side of a place that count, and places between two frames
static const double PI = 3.14159265358979323846;
static float slower[PHASES + 1][TAPS]; // for all steps up to 1
static pthread_once_t made = PTHREAD_ONCE_INIT;

/// A sinc with a Blackman window. For steps over 1 it also takes out what the new rate can't hold.
static void weigh(float table[PHASES + 1][TAPS], double width) {
    for (int phase = 0; phase <= PHASES; phase++) {
        double sum = 0, all[TAPS];
        for (int i = 0; i < TAPS; i++) {
            double x = i - (SIDE - 1) - (double)phase / PHASES, t = x / SIDE;
            double sinc = fabs(x) < 1e-9 ? width : sin(PI * x * width) / (PI * x);
            all[i] = fabs(t) >= 1 ? 0 : sinc * (0.42 + 0.5 * cos(PI * t) + 0.08 * cos(2 * PI * t));
            sum += all[i];
        }
        for (int i = 0; i < TAPS; i++) table[phase][i] = (float)(all[i] / sum);
    }
}
static void make_slower(void) { weigh(slower, 0.95); }

struct simsound_rate {
    uint32_t channels;
    double place; // of the next frame, in `kept`
    size_t have, room;
    float *kept[MAX_CHANNELS];
    float (*own)[TAPS]; // weights for a step over 1
    double step;
};

static int grow(float **kept, uint32_t channels, size_t *room, size_t need) {
    if (need <= *room) return 1;
    size_t more = need * 2;
    for (uint32_t c = 0; c < channels; c++) {
        float *new = realloc(kept[c], more * sizeof(float));
        if (!new) return 0;
        kept[c] = new;
    }
    *room = more;
    return 1;
}

simsound_rate *simsound_rate_open(uint32_t channels) {
    simsound_rate *r = calloc(1, sizeof *r);
    r->channels = channels < MAX_CHANNELS ? channels : MAX_CHANNELS;
    pthread_once(&made, make_slower);
    simsound_rate_reset(r);
    return r;
}

void simsound_rate_reset(simsound_rate *r) {
    if (!grow(r->kept, r->channels, &r->room, 4096)) return;
    for (uint32_t c = 0; c < r->channels; c++) memset(r->kept[c], 0, SIDE * sizeof(float));
    r->have = SIDE; r->place = SIDE; // silence before the first frame
}

void simsound_rate_close(simsound_rate *r) {
    if (!r) return;
    for (uint32_t c = 0; c < r->channels; c++) free(r->kept[c]);
    free(r->own); free(r);
}

uint32_t simsound_rate_needs(const simsound_rate *r, double step, uint32_t frames) {
    if (!frames) return 0;
    double last = floor(r->place + step * (frames - 1) + 1e-6) + SIDE + 1;
    return last > (double)r->have ? (uint32_t)(last - (double)r->have) : 0;
}

void simsound_rate_run(simsound_rate *r, double step, const float *const *in, uint32_t count, float *const *out, uint32_t frames) {
    if (!grow(r->kept, r->channels, &r->room, r->have + count)) return;
    for (uint32_t c = 0; c < r->channels; c++) memcpy(r->kept[c] + r->have, in[c], count * sizeof(float));
    r->have += count;
    const float (*table)[TAPS] = (const float (*)[TAPS])slower;
    if (step > 1) {
        if (!r->own) r->own = malloc(sizeof slower);
        if (!r->own) return;
        if (r->step != step) { weigh(r->own, 0.95 / step); r->step = step; }
        table = (const float (*)[TAPS])r->own;
    }
    double place = r->place;
    for (uint32_t i = 0; i < frames; i++, place += step) {
        size_t at = (size_t)(place + 1e-6);
        double rest = fmax(0, place - (double)at) * PHASES;
        if (at + SIDE >= r->have) { for (uint32_t c = 0; c < r->channels; c++) out[c][i] = 0; continue; } // got less than it needs
        if (step == 1 && rest < 1e-3) { for (uint32_t c = 0; c < r->channels; c++) out[c][i] = r->kept[c][at]; continue; }
        int phase = (int)rest;
        float part = (float)(rest - phase), weights[TAPS];
        for (int k = 0; k < TAPS; k++) weights[k] = table[phase][k] + (table[phase + 1][k] - table[phase][k]) * part;
        for (uint32_t c = 0; c < r->channels; c++) {
            const float *from = r->kept[c] + at - SIDE + 1;
            float sum = 0;
            for (int k = 0; k < TAPS; k++) sum += from[k] * weights[k];
            out[c][i] = sum;
        }
    }
    size_t gone = place > SIDE ? (size_t)(place + 1e-6) - SIDE : 0;
    if (gone > r->have) gone = r->have;
    for (uint32_t c = 0; c < r->channels; c++) memmove(r->kept[c], r->kept[c] + gone, (r->have - gone) * sizeof(float));
    r->have -= gone; r->place = place - (double)gone;
}

// ---- Another speed at the same pitch ----

// Overlapping pieces of the sound are laid out closer together or further apart. Each is moved a little, to where it
// continues the one before it best (the WSOLA method).
struct simsound_stretch {
    uint32_t channels, hop, seek; // half a piece, and how far a piece may move
    size_t have, room, ready, given;
    int first; // nothing came before, so the next piece doesn't fade in
    double place; // where the next piece should start, in `kept`
    float *kept[MAX_CHANNELS], *mixed;
    float *tail[MAX_CHANNELS], *done[MAX_CHANNELS]; // the second half of the last piece, and sound that nobody took yet
};

simsound_stretch *simsound_stretch_open(uint32_t channels, double rate) {
    simsound_stretch *s = calloc(1, sizeof *s);
    s->channels = channels < MAX_CHANNELS ? channels : MAX_CHANNELS;
    s->hop = (uint32_t)(rate * 0.02); s->seek = (uint32_t)(rate * 0.008);
    for (uint32_t c = 0; c < s->channels; c++) { s->tail[c] = calloc(s->hop, sizeof(float)); s->done[c] = calloc(s->hop, sizeof(float)); }
    s->mixed = calloc(s->hop * 2 + s->seek * 2, sizeof(float));
    simsound_stretch_reset(s);
    return s;
}

void simsound_stretch_reset(simsound_stretch *s) {
    if (!grow(s->kept, s->channels, &s->room, 8192)) return;
    for (uint32_t c = 0; c < s->channels; c++) { memset(s->kept[c], 0, s->seek * sizeof(float)); memset(s->tail[c], 0, s->hop * sizeof(float)); }
    s->have = s->seek; s->place = s->seek; s->ready = s->given = 0; s->first = 1;
}

void simsound_stretch_close(simsound_stretch *s) {
    if (!s) return;
    for (uint32_t c = 0; c < s->channels; c++) { free(s->kept[c]); free(s->tail[c]); free(s->done[c]); }
    free(s->mixed); free(s);
}

uint32_t simsound_stretch_needs(const simsound_stretch *s, double speed, uint32_t frames) {
    size_t left = s->ready - s->given;
    if (frames <= left) return 0;
    uint32_t pieces = (uint32_t)((frames - left + s->hop - 1) / s->hop);
    double end = s->place + speed * s->hop * (pieces - 1) + s->hop * 2 + s->seek + 1;
    return end > (double)s->have ? (uint32_t)ceil(end - (double)s->have) : 0;
}

/// How far to move a piece so that it goes on where the last one stopped.
static int best(const simsound_stretch *s, size_t at) {
    uint32_t hop = s->hop, seek = s->seek;
    // Every fourth frame is enough to find the place, and then its neighbors are tried.
    float *all = s->mixed, last[hop];
    for (uint32_t i = 0; i < hop + 2 * seek; i++) { all[i] = 0; for (uint32_t c = 0; c < s->channels; c++) all[i] += s->kept[c][at - seek + i]; }
    for (uint32_t i = 0; i < hop; i++) { last[i] = 0; for (uint32_t c = 0; c < s->channels; c++) last[i] += s->tail[c][i]; }
    int found = (int)seek;
    for (int pass = 0; pass < 2; pass++) {
        int from = pass ? found - 3 : 0, to = pass ? found + 3 : (int)(2 * seek), by = pass ? 1 : 4;
        float top = -INFINITY;
        if (from < 0) from = 0;
        if (to > (int)(2 * seek)) to = (int)(2 * seek);
        for (int move = from; move <= to; move += by) {
            float sum = 0, power = 1e-6f;
            for (uint32_t i = 0; i < hop; i += 2) { sum += last[i] * all[(uint32_t)move + i]; power += all[(uint32_t)move + i] * all[(uint32_t)move + i]; }
            float score = sum / sqrtf(power);
            if (score > top + 1e-6f || (score >= top && move == (int)seek)) { top = score; found = move; }
        }
    }
    return found - (int)seek;
}

void simsound_stretch_run(simsound_stretch *s, double speed, const float *const *in, uint32_t count, float *const *out, uint32_t frames) {
    if (!grow(s->kept, s->channels, &s->room, s->have + count)) return;
    for (uint32_t c = 0; c < s->channels; c++) memcpy(s->kept[c] + s->have, in[c], count * sizeof(float));
    s->have += count;
    for (uint32_t made = 0; made < frames;) {
        if (s->given < s->ready) {
            uint32_t n = (uint32_t)(s->ready - s->given);
            if (n > frames - made) n = frames - made;
            for (uint32_t c = 0; c < s->channels; c++) memcpy(out[c] + made, s->done[c] + s->given, n * sizeof(float));
            s->given += n; made += n;
            continue;
        }
        size_t at = (size_t)s->place;
        if (at + s->hop * 2 + s->seek > s->have) { // got less than it needs
            for (uint32_t c = 0; c < s->channels; c++) memset(out[c] + made, 0, (frames - made) * sizeof(float));
            return;
        }
        at = (size_t)((int64_t)at + best(s, at));
        for (uint32_t c = 0; c < s->channels; c++) {
            const float *piece = s->kept[c] + at;
            for (uint32_t i = 0; i < s->hop; i++) {
                float in_ = s->first ? 1 : 0.5f - 0.5f * cosf((float)PI * ((float)i + 0.5f) / (float)s->hop);
                s->done[c][i] = s->tail[c][i] * (1 - in_) + piece[i] * in_;
            }
            memcpy(s->tail[c], piece + s->hop, s->hop * sizeof(float));
        }
        s->ready = s->hop; s->given = 0; s->first = 0;
        s->place += speed * s->hop;
        size_t gone = s->place > s->seek ? (size_t)s->place - s->seek : 0;
        if (gone > s->have) gone = s->have;
        for (uint32_t c = 0; c < s->channels; c++) memmove(s->kept[c], s->kept[c] + gone, (s->have - gone) * sizeof(float));
        s->have -= gone; s->place -= (double)gone;
    }
}
