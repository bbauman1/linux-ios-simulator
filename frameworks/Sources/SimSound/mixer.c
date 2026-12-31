// The mixer: a thread that asks every voice for 10 ms of sound at a time and sends the sum to the viewer.
#define _GNU_SOURCE
#include "SimSound/simsound.h"

#include <errno.h>
#include <math.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

enum { BLOCK = SIMSOUND_RATE / 100, SEND = 2 * BLOCK };
static const int64_t BLOCK_NS = 10000000;
/// After a longer pause of the whole process, sound goes on from now instead of catching up.
static const int64_t MAX_LATE = 300000000;

struct simsound_voice {
    simsound_render render;
    void *context;
    int stopped;
    simsound_voice *next;
    // Only for voices with a rate of their own: what they gave so far, and the place in it.
    double rate, place;
    uint32_t slice, have;
    float *given;
};

static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t changed = PTHREAD_COND_INITIALIZER;
static simsound_voice *voices, *current; // `current` is being asked for sound right now
static int mixing; // the mixer goes through the list, so only it takes voices out
static pthread_t mixer;
static int has_mixer, hushed;
static char notes[8][100]; // names that weren't sent yet
static int noted;

// ---- Output. Only the mixer's thread uses it. ----

/// What comes before the samples (16 bits, little endian) in the socket.
struct head { int64_t time; uint32_t bytes, kind; }; // kind 0 is samples, 1 a name in UTF-8
static struct { struct head head; int16_t samples[SEND * 2]; } packet;
static int filled, output = -1;
static size_t unsent, sent_part; // of `partial`
static uint8_t partial[sizeof packet];

static void open_output(void) {
    const char *path = getenv("SIMLINK_SOUND");
    struct sockaddr_un address = { .sun_family = AF_UNIX };
    if (!path || !*path || strlen(path) >= sizeof address.sun_path) return;
    strcpy(address.sun_path, path);
    output = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    int size = 1 << 20;
    setsockopt(output, SOL_SOCKET, SO_SNDBUF, &size, sizeof size);
    if (output >= 0 && connect(output, (struct sockaddr *)&address, sizeof address)) { close(output); output = -1; }
}

/// Never waits. When the server is far behind, whole packets are left out.
static int push(void) {
    while (unsent) {
        ssize_t n = send(output, partial + sent_part, unsent, MSG_DONTWAIT | MSG_NOSIGNAL);
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) {
            if (errno != EAGAIN && errno != EWOULDBLOCK) { close(output); output = -1; }
            return 0;
        }
        sent_part += (size_t)n; unsent -= (size_t)n;
    }
    return 1;
}

static void pass(struct head head, const void *content) {
    if (output < 0 || !push()) return;
    memcpy(partial, &head, sizeof head);
    memcpy(partial + sizeof head, content, head.bytes);
    unsent = sizeof head + head.bytes; sent_part = 0;
    push();
}

static void flush(void) {
    packet.head.bytes = (uint32_t)filled * 4;
    if (filled) pass(packet.head, packet.samples);
    filled = 0;
}

static void put(const float *mix, int64_t time) {
    float loudest = 0;
    for (int i = 0; i < BLOCK * 2; i++) loudest = fmaxf(loudest, fabsf(mix[i]));
    // Silence isn't sent, so the other side knows when something can be heard.
    if (loudest < 0.5f / 32768) { flush(); return; }
    if (!filled) packet.head.time = time;
    for (int i = 0; i < BLOCK * 2; i++) packet.samples[filled * 2 + i] = (int16_t)lrintf(fmaxf(-1, fminf(1, mix[i])) * 32767);
    if ((filled += BLOCK) == SEND) flush();
}

// ---- Other rates ----

enum { SIDE = 16, PHASES = 256 }; // frames on each side of a place that count, and places between two frames
static const double PI = 3.14159265358979323846;

/// A sinc with a Blackman window. Above 48 kHz it also takes out what can't be heard at 48 kHz.
static void weights(float *to, double offset, double width) {
    double sum = 0, all[SIDE * 2];
    for (int i = 0; i < SIDE * 2; i++) {
        double x = i - (SIDE - 1) - offset, t = x / SIDE;
        double sinc = fabs(x) < 1e-9 ? width : sin(PI * x * width) / (PI * x);
        all[i] = fabs(t) >= 1 ? 0 : sinc * (0.42 + 0.5 * cos(PI * t) + 0.08 * cos(2 * PI * t));
        sum += all[i];
    }
    for (int i = 0; i < SIDE * 2; i++) to[i] = (float)(all[i] / sum);
}

static void convert(simsound_voice *v, float *out, int64_t time) {
    static float table[PHASES + 1][SIDE * 2]; // for the last width; only the mixer's thread is here
    static double made;
    double step = v->rate / SIMSOUND_RATE, width = step > 1 ? 0.95 / step : 0.95;
    if (step != 1 && made != width) {
        for (int i = 0; i <= PHASES; i++) weights(table[i], (double)i / PHASES, width);
        made = width;
    }
    for (int i = 0; i < BLOCK; i++, v->place += step) {
        while (v->place + SIDE + 1 >= v->have) {
            uint32_t gone = (uint32_t)v->place - SIDE + 1;
            memmove(v->given, v->given + gone * 2, (v->have - gone) * 2 * sizeof(float));
            v->have -= gone; v->place -= gone;
            float *to = v->given + v->have * 2;
            memset(to, 0, v->slice * 2 * sizeof(float));
            double wait = (double)i / SIMSOUND_RATE + (v->have - v->place) / v->rate;
            v->render(v->context, to, v->slice, time + (int64_t)(wait * 1e9));
            v->have += v->slice;
            step = v->rate / SIMSOUND_RATE;
            if (v->stopped) return;
        }
        uint32_t at = (uint32_t)v->place;
        double rest = (v->place - at) * PHASES;
        const float *from = v->given + (at - SIDE + 1) * 2;
        if (step == 1 && rest == 0) { memcpy(out + i * 2, v->given + at * 2, 2 * sizeof(float)); continue; }
        int phase = (int)rest; float part = (float)(rest - phase), left = 0, right = 0;
        for (int k = 0; k < SIDE * 2; k++) {
            float weight = table[phase][k] + (table[phase + 1][k] - table[phase][k]) * part;
            left += from[k * 2] * weight; right += from[k * 2 + 1] * weight;
        }
        out[i * 2] = left; out[i * 2 + 1] = right;
    }
}

// ---- The thread ----

static int64_t now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void *run(void *unused) {
    (void)unused;
    float mix[BLOCK * 2], one[BLOCK * 2];
    pthread_setname_np(pthread_self(), "simsound");
    open_output();
    int64_t due = now();
    pthread_mutex_lock(&lock);
    for (;;) {
        if (!voices) {
            pthread_mutex_unlock(&lock);
            flush();
            pthread_mutex_lock(&lock);
            while (!voices) pthread_cond_wait(&changed, &lock);
            if (due < now()) due = now();
        }
        for (int i = 0; i < noted; i++) pass((struct head){ now(), (uint32_t)strlen(notes[i]), 1 }, notes[i]);
        noted = 0;
        memset(mix, 0, sizeof mix);
        mixing = 1;
        for (simsound_voice **at = &voices; *at;) {
            simsound_voice *voice = *at;
            if (!voice->stopped) {
                current = voice;
                pthread_mutex_unlock(&lock);
                memset(one, 0, sizeof one);
                if (voice->slice) convert(voice, one, due); else voice->render(voice->context, one, BLOCK, due);
                for (int i = 0; i < BLOCK * 2; i++) mix[i] += one[i];
                pthread_mutex_lock(&lock);
                current = NULL;
                pthread_cond_broadcast(&changed);
            }
            // New voices are put in at the front meanwhile, so the place of this one is looked up again.
            if (at == &voices) while (*at != voice) at = &(*at)->next;
            if (voice->stopped) { *at = voice->next; free(voice->given); free(voice); } else at = &voice->next;
        }
        mixing = 0;
        if (hushed) memset(mix, 0, sizeof mix);
        pthread_mutex_unlock(&lock);
        put(mix, due);
        due += BLOCK_NS;
        int64_t late = now() - due;
        if (late > MAX_LATE) { flush(); due += late; }
        struct timespec until = { due / 1000000000, due % 1000000000 };
        while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &until, NULL) == EINTR) {}
        pthread_mutex_lock(&lock);
    }
    return NULL;
}

void simsound_hush(int on) { pthread_mutex_lock(&lock); hushed = on; pthread_mutex_unlock(&lock); }

void simsound_note(const char *name) {
    pthread_mutex_lock(&lock);
    if (noted < 8) {
        size_t length = strnlen(name, sizeof notes[0] - 1);
        while (length && length < strlen(name) && ((unsigned char)name[length] & 0xC0) == 0x80) length--; // whole characters
        memcpy(notes[noted], name, length); notes[noted++][length] = 0;
    }
    pthread_mutex_unlock(&lock);
}

simsound_voice *simsound_voice_start(simsound_render render, void *context) { return simsound_voice_start_with_rate(render, context, SIMSOUND_RATE, 0); }

void simsound_voice_set_rate(simsound_voice *voice, double rate) { voice->rate = fmax(1000, fmin(rate, 800000)); }

simsound_voice *simsound_voice_start_with_rate(simsound_render render, void *context, double rate, uint32_t slice) {
    simsound_voice *voice = calloc(1, sizeof *voice);
    voice->render = render; voice->context = context;
    simsound_voice_set_rate(voice, rate);
    if (slice) {
        voice->slice = slice;
        voice->given = calloc((size_t)slice + 40 * SIDE, 2 * sizeof(float));
        voice->have = SIDE; voice->place = SIDE; // silence before the first frame
    }
    pthread_mutex_lock(&lock);
    voice->next = voices; voices = voice;
    if (!has_mixer) {
        pthread_attr_t attributes;
        pthread_attr_init(&attributes);
        pthread_attr_setdetachstate(&attributes, PTHREAD_CREATE_DETACHED);
        has_mixer = pthread_create(&mixer, &attributes, run, NULL) == 0;
        pthread_attr_destroy(&attributes);
    }
    pthread_cond_broadcast(&changed);
    pthread_mutex_unlock(&lock);
    return voice;
}

void simsound_voice_stop(simsound_voice *voice) {
    if (!voice) return;
    pthread_mutex_lock(&lock);
    voice->stopped = 1;
    if (mixing) {
        // From here on the voice may be freed, so only its address is used.
        if (!pthread_equal(pthread_self(), mixer)) while (current == voice) pthread_cond_wait(&changed, &lock);
    } else for (simsound_voice **at = &voices; *at; at = &(*at)->next) if (*at == voice) { *at = voice->next; free(voice->given); free(voice); break; }
    pthread_mutex_unlock(&lock);
}
