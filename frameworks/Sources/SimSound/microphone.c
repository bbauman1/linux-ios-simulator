// What apps hear through the microphone: the sound file that SIM_MICROPHONE names, or silence.
#define _GNU_SOURCE
#include "SimSound/simsound.h"

#include <errno.h>
#include <pthread.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include "tools.h"

/// The file in one sample rate. These stay, because an app rarely asks for more than one or two.
typedef struct sound {
    int rate;
    float *samples;
    size_t count;
    struct sound *next;
} sound;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static sound *sounds;

static const char *file(void) {
    const char *name = getenv("SIM_MICROPHONE");
    return name && *name && strcmp(name, "allow") && strcmp(name, "deny") ? name : NULL;
}

/// Reads all of it. An hour at 48 kHz is the most, which takes 700 MB.
static void load(sound *s, const char *name) {
    char rate[16], input[8 + strlen(name)];
    snprintf(rate, sizeof rate, "%d", s->rate);
    const char *arguments[32] = { "ffmpeg", "-v", "error", "-nostdin", "-t", "3600" };
    int n = simsound_add_input(arguments, 6, name, input);
    const char *rest[] = { "-map", "0:a:0", "-ac", "1", "-ar", rate, "-f", "f32le", "pipe:1", NULL };
    memcpy(arguments + n, rest, sizeof rest);
    pid_t child;
    int in = simsound_start_tool("ffmpeg", arguments, &child);
    size_t have = 0, room = 0;
    for (ssize_t got; in >= 0;) {
        if (have == room) {
            float *more = realloc(s->samples, room = room ? room * 2 : 1 << 20);
            if (!more) break;
            s->samples = more;
        }
        got = read(in, (char *)s->samples + have, room - have);
        if (got < 0 && errno == EINTR) continue;
        if (got <= 0) break;
        have += (size_t)got;
    }
    if (in >= 0) { close(in); while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {} }
    s->count = have / sizeof(float);
    if (!s->count) fprintf(stderr, "tapsim: SIM_MICROPHONE names no sound that can be read: %s\n", name);
}

/// The first use of a rate reads the file, and others who want it wait for that.
static const sound *get(double rate) {
    const char *name = file();
    if (!name) return NULL;
    pthread_mutex_lock(&lock);
    sound *s = sounds;
    while (s && s->rate != (int)rate) s = s->next;
    if (!s && (s = calloc(1, sizeof *s))) {
        s->rate = (int)rate; s->next = sounds; sounds = s;
        load(s, name);
    }
    pthread_mutex_unlock(&lock);
    return s;
}

void simsound_microphone_prepare(double rate) { get(rate); }

void simsound_microphone_read(float *samples, uint32_t frames, int64_t frame, double rate) {
    const sound *s = get(rate);
    size_t count = 0;
    if (s && frame >= 0 && (uint64_t)frame < s->count) {
        count = s->count - (size_t)frame;
        if (count > frames) count = frames;
        memcpy(samples, s->samples + frame, count * sizeof *samples);
    }
    memset(samples + count, 0, (frames - count) * sizeof *samples);
}
