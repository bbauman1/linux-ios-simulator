// Sound from files and from the web. ffmpeg turns it into samples, which a clip keeps for one player, or for all of them if it is short.
#define _GNU_SOURCE
#include "SimSound/simsound.h"

#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include "tools.h"

extern char **environ;

/// In frames. A clip that is no longer than SHORT stays in memory as a whole, so it can start again without a gap.
enum { RATE = SIMSOUND_RATE, SHORT = 60 * RATE, AHEAD = 20 * RATE, CHUNK = RATE / 10, MAX_KEPT = 160 * RATE };

typedef struct clip {
    int uses; // players, the decoding thread and the list of kept clips
    char *location;
    int64_t size, changed; // of the file, to notice a new one with the same name
    double rate, from; // where the first frame is in the sound, in seconds
    int again;         // how often to go on from the start after the end, or -1
    int16_t *samples;  // the frames from `first` to `end`
    int64_t first, end, room;
    int64_t read;      // the place that the player needs next
    int ended, whole, cancelled, kept;
    pid_t child;
    pthread_t thread;
    struct clip *next; // in the list of kept clips, newest first
} clip;

struct simsound_player {
    char *location;
    clip *clip;
    simsound_voice *voice;
    int64_t place;     // the next frame, in the clip
    int64_t length;    // of one round, for clips that are repeated
    int loops, waited;
    double rate;
    float volume, pan, target, step, gain[2], average[2], peak[2];
    int fresh, ending, jumps; // `jumps`: fades out in the next block and goes on at `jump`
    double jump;
    void (*ended)(void *);
    void *context;
    simsound_filter filter;
    void *filter_context;
    int filtering;
};

/// Guards everything in this file.
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t moved = PTHREAD_COND_INITIALIZER;
static clip *kept;
/// The player whose end is being told right now, and the mixer's thread, which tells it.
static simsound_player *telling;
static pthread_t teller;

// ---- Clips ----

static void drop(clip *c) {
    if (--c->uses) return;
    free(c->samples); free(c->location); free(c);
}

static void cancel(clip *c) {
    if (!c) return;
    if (!c->kept) {
        c->cancelled = 1;
        if (c->child > 0) kill(c->child, SIGKILL);
        pthread_cond_broadcast(&moved);
    }
    drop(c);
}

/// Short clips stay for the next time, within a limit. Those from the web may change, so they don't.
static void keep(clip *c) {
    if (c->kept || !c->whole || strstr(c->location, "://")) return;
    c->kept = 1; c->uses++; c->next = kept; kept = c;
    int64_t total = 0;
    for (clip **at = &kept; *at;) {
        clip *old = *at;
        total += old->end;
        if (total <= MAX_KEPT || old == c) { at = &old->next; continue; }
        *at = old->next; old->kept = 0; drop(old);
    }
}

int simsound_start_tool(const char *name, const char *const *arguments, pid_t *child) {
    int ends[2];
    if (pipe2(ends, O_CLOEXEC)) return -1;
    posix_spawn_file_actions_t files; posix_spawnattr_t attributes; sigset_t none;
    posix_spawn_file_actions_init(&files);
    posix_spawn_file_actions_addopen(&files, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&files, ends[1], 1);
    posix_spawn_file_actions_addopen(&files, 2, "/dev/null", O_WRONLY, 0);
    sigemptyset(&none);
    posix_spawnattr_init(&attributes);
    posix_spawnattr_setsigmask(&attributes, &none);
    posix_spawnattr_setflags(&attributes, POSIX_SPAWN_SETSIGMASK);
    int failed = posix_spawnp(child, name, &files, &attributes, (char *const *)arguments, environ);
    posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&attributes);
    close(ends[1]);
    if (failed) { close(ends[0]); return -1; }
    return ends[0];
}

int simsound_add_input(const char **arguments, int n, const char *location, char *room) {
    int web = !strncasecmp(location, "http://", 7) || !strncasecmp(location, "https://", 8);
    const char *certificates = getenv("SSL_CERT_FILE");
    arguments[n++] = "-protocol_whitelist";
    arguments[n++] = web ? "http,https,tcp,tls,crypto,httpproxy" : "file";
    if (web && !strncasecmp(location, "https", 5)) {
        arguments[n++] = "-tls_verify"; arguments[n++] = "1";
        arguments[n++] = "-ca_file"; arguments[n++] = certificates ? certificates : "/etc/ssl/certs/ca-certificates.crt";
    }
    sprintf(room, "%s%s", web ? "" : "file:", location);
    arguments[n++] = "-i"; arguments[n++] = room;
    return n;
}

double simsound_length(const char *location) {
    const char *arguments[20] = { "ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0" };
    char room[strlen(location) + 8], text[64] = "";
    arguments[simsound_add_input(arguments, 7, location, room)] = NULL;
    pid_t child;
    int in = simsound_start_tool("ffprobe", arguments, &child);
    if (in < 0) return 0;
    size_t have = 0;
    for (ssize_t got; have < sizeof text - 1 && ((got = read(in, text + have, sizeof text - 1 - have)) > 0 || (got < 0 && errno == EINTR));) if (got > 0) have += (size_t)got;
    close(in);
    while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {}
    double seconds = strtod(text, NULL);
    return seconds > 0 ? seconds : 0;
}

/// Starts ffmpeg and returns the end of a pipe with its samples, or -1.
static int start_decoder(const clip *c, double from, pid_t *child) {
    const char *arguments[40]; int n = 0;
    char start[32], filter[160], input[8 + strlen(c->location)];
#define ADD(...) do { const char *more[] = { __VA_ARGS__ }; memcpy(arguments + n, more, sizeof more); n += (int)(sizeof more / sizeof *more); } while (0)
    ADD("ffmpeg", "-v", "error", "-nostdin");
    if (from > 0) { snprintf(start, sizeof start, "%.4f", from); ADD("-ss", start); }
    n = simsound_add_input(arguments, n, c->location, input);
    // Mono stays mono, because ffmpeg would make it quieter in stereo.
    int at = snprintf(filter, sizeof filter, "aformat=channel_layouts=mono|stereo");
    double rate = c->rate; // One filter only goes down to half the speed.
    for (; rate < 0.5; rate *= 2) at += snprintf(filter + at, sizeof filter - (size_t)at, ",atempo=0.5");
    if (rate != 1) snprintf(filter + at, sizeof filter - (size_t)at, ",atempo=%.4f", rate);
    ADD("-map", "0:a:0", "-ar", "48000", "-af", filter, "-c:a", "pcm_s16be", "-f", "au", "pipe:1", NULL);
#undef ADD
    return simsound_start_tool("ffmpeg", arguments, child);
}

/// Room for one more chunk. Frames that were played go, if the clip is too long to be kept.
static int make_room(clip *c) {
    if (c->end - c->first + CHUNK <= c->room) return 1;
    int64_t old = c->end > SHORT ? c->read - RATE - c->first : 0;
    if (old > 0) {
        memmove(c->samples, c->samples + old * 2, (size_t)(c->end - c->first - old) * 4);
        c->first += old;
        if (c->end - c->first + CHUNK <= c->room) return 1;
    }
    int64_t room = c->room ? c->room * 2 : 5 * RATE;
    int16_t *samples = realloc(c->samples, (size_t)room * 4);
    if (!samples) return 0;
    c->samples = samples; c->room = room;
    return 1;
}

/// Reads the header of ffmpeg's output, a Sun audio file: the only simple format that says how many channels there are. 0 at the end.
static int read_header(int in) {
    uint8_t head[24], rest[64];
    size_t skip = 0;
    for (size_t have = 0; have < sizeof head + skip;) {
        ssize_t got = have < sizeof head ? read(in, head + have, sizeof head - have) : read(in, rest, sizeof head + skip - have < sizeof rest ? sizeof head + skip - have : sizeof rest);
        if (got < 0 && errno == EINTR) continue;
        if (got <= 0) return 0;
        have += (size_t)got;
        if (have == sizeof head) skip = (size_t)(head[4] << 24 | head[5] << 16 | head[6] << 8 | head[7]) - sizeof head;
    }
    return head[23] == 1 ? 1 : 2;
}

static void *decode(void *context) {
    clip *c = context;
    pthread_setname_np(pthread_self(), "simsound-decode");
    int16_t *chunk = malloc(CHUNK * 4);
    pthread_mutex_lock(&lock);
    for (double from = c->from;; from = 0) {
        pthread_mutex_unlock(&lock);
        pid_t child = 0;
        int in = start_decoder(c, from, &child);
        pthread_mutex_lock(&lock);
        if (in < 0) break;
        c->child = child;
        if (c->cancelled) kill(child, SIGKILL);
        int64_t before = c->end;
        size_t have = 0;
        pthread_mutex_unlock(&lock);
        int channels = read_header(in);
        pthread_mutex_lock(&lock);
        while (channels && !c->cancelled) {
            pthread_mutex_unlock(&lock);
            ssize_t got = read(in, (char *)chunk + have, CHUNK * 2 * (size_t)channels - have);
            pthread_mutex_lock(&lock);
            if (got < 0 && errno == EINTR) continue;
            if (got > 0) have += (size_t)got;
            size_t width = 2 * (size_t)channels, frames = have / width;
            if (frames && make_room(c)) {
                int16_t *to = c->samples + (c->end - c->first) * 2;
                for (size_t i = 0; i < frames; i++) {
                    to[i * 2] = (int16_t)__builtin_bswap16((uint16_t)chunk[i * (size_t)channels]);
                    to[i * 2 + 1] = channels == 1 ? to[i * 2] : (int16_t)__builtin_bswap16((uint16_t)chunk[i * 2 + 1]);
                }
                c->end += (int64_t)frames;
                memmove(chunk, (char *)chunk + frames * width, have - frames * width);
                have -= frames * width;
                pthread_cond_broadcast(&moved);
            }
            if (got <= 0) break;
            while (!c->cancelled && c->end > SHORT && c->end - c->read > AHEAD) pthread_cond_wait(&moved, &lock);
        }
        // Nobody else can reuse the number before this waits for it.
        pthread_mutex_unlock(&lock);
        close(in);
        if (c->cancelled) kill(child, SIGKILL);
        siginfo_t info;
        while (waitid(P_PID, (id_t)child, &info, WEXITED | WNOWAIT) && errno == EINTR) {}
        pthread_mutex_lock(&lock);
        c->child = 0;
        waitpid(child, NULL, WNOHANG);
        if (c->cancelled || c->end == before) break;
        c->whole = c->from == 0 && before == 0 && c->end <= SHORT;
        if (c->whole || !c->again) break;
        if (c->again > 0) c->again--;
    }
    c->ended = 1;
    keep(c);
    pthread_cond_broadcast(&moved);
    drop(c);
    pthread_mutex_unlock(&lock);
    free(chunk);
    return NULL;
}

static clip *open_clip(const char *location, double from, double rate, int again) {
    struct stat file = {0};
    stat(location, &file);
    int64_t changed = file.st_mtim.tv_sec * 1000000000LL + file.st_mtim.tv_nsec;
    for (clip **at = &kept; *at; at = &(*at)->next) {
        clip *c = *at;
        if (strcmp(c->location, location) || c->rate != rate || c->size != file.st_size || c->changed != changed) continue;
        *at = c->next; c->next = kept; kept = c; // the newest again
        c->uses++;
        return c;
    }
    clip *c = calloc(1, sizeof *c);
    c->uses = 2; c->location = strdup(location); c->size = file.st_size; c->changed = changed;
    c->rate = rate; c->from = from; c->again = again;
    c->read = 0;
    pthread_attr_t attributes;
    pthread_attr_init(&attributes);
    pthread_attr_setdetachstate(&attributes, PTHREAD_CREATE_DETACHED);
    if (pthread_create(&c->thread, &attributes, decode, c)) { c->ended = 1; c->uses = 1; }
    pthread_attr_destroy(&attributes);
    return c;
}

int simsound_memory_file(const void *bytes, size_t count) {
    int file = memfd_create("sound", MFD_CLOEXEC);
    for (size_t at = 0; file >= 0 && at < count;) {
        ssize_t n = write(file, (const char *)bytes + at, count - at);
        if (n > 0) at += (size_t)n;
        else if (n == 0 || errno != EINTR) { close(file); file = -1; }
    }
    return file;
}

// ---- Players ----

/// Whether the clip has, or will soon have, this second. Then `place` is where.
static int find(const simsound_player *p, double seconds, int64_t *place) {
    const clip *c = p->clip;
    if (!c || c->rate != p->rate) return 0;
    *place = llround((seconds - c->from) / c->rate * RATE);
    if (*place < c->first) return 0;
    // Decoding is much faster than listening, so a place a little further on is there soon.
    return *place <= c->end + AHEAD / 2 || c->ended;
}

/// Makes sure the clip has this second, with a new one if need be.
static void go(simsound_player *p, double seconds) {
    if (!(seconds > 0)) seconds = 0;
    if (!find(p, seconds, &p->place) || (p->clip->ended && !p->clip->whole && (p->loops || !p->clip->end))) {
        cancel(p->clip);
        // The start of a short sound is worth having, because the rest of it is then there for every later place.
        p->clip = open_clip(p->location, seconds < 2 ? 0 : seconds, p->rate, p->loops);
        if (!find(p, seconds, &p->place)) p->place = 0;
    }
    if (!p->clip->kept) p->clip->read = p->place;
    p->waited = 0;
    pthread_cond_broadcast(&moved);
}

/// The next frame, or NULL if there is none now. `over` says whether there never will be.
static const int16_t *next(simsound_player *p, int *over) {
    clip *c = p->clip;
    if (c->whole && c->end > 0 && p->place >= c->end) {
        if (!p->loops) { *over = 1; return NULL; }
        if (p->loops > 0) p->loops--;
        p->place %= c->end;
    }
    if (p->place >= c->first && p->place < c->end) return c->samples + (p->place++ - c->first) * 2;
    *over = c->ended;
    return NULL;
}

static void render(void *context, float *samples, uint32_t frames, int64_t time) {
    (void)time;
    simsound_player *p = context;
    float sum[2] = {0}, peak[2] = {0}, to[2], raw[frames * 2];
    int over = 0;
    uint32_t count = 0;
    pthread_mutex_lock(&lock);
    // A sound that had to wait for its first samples starts from its beginning, unless it is very late.
    if (p->clip->end > p->place && p->waited > RATE / 4) p->place += p->waited;
    if (p->clip->end > p->place) p->waited = 0;
    for (; count < frames; count++) {
        const int16_t *frame = next(p, &over);
        if (!frame) { if (!over) p->waited += (int)(frames - count); break; }
        for (int c = 0; c < 2; c++) raw[count * 2 + (uint32_t)c] = (float)frame[c] / 32768;
    }
    if (p->filter && count) {
        // The app's own code runs here, so nothing may wait for it but a change of the filter and the player's end.
        simsound_filter filter = p->filter; void *of = p->filter_context;
        p->filtering = 1;
        pthread_mutex_unlock(&lock);
        filter(of, raw, count);
        pthread_mutex_lock(&lock);
        p->filtering = 0;
        pthread_cond_broadcast(&moved);
    }
    if (p->volume != p->target) {
        p->volume += p->step;
        if ((p->step >= 0) == (p->volume >= p->target)) p->volume = p->target;
    }
    int quiet = p->ending || p->jumps;
    to[0] = quiet ? 0 : p->volume * fminf(1, 1 - p->pan);
    to[1] = quiet ? 0 : p->volume * fminf(1, 1 + p->pan);
    if (p->fresh) memcpy(p->gain, to, sizeof to);
    p->fresh = 0;
    for (uint32_t i = 0; i < count; i++) {
        for (int c = 0; c < 2; c++) {
            // Gains change along the block, so that nothing clicks.
            float gain = p->gain[c] + (to[c] - p->gain[c]) * (float)(i + 1) / (float)frames, value = raw[i * 2 + (uint32_t)c] * gain;
            samples[i * 2 + (uint32_t)c] = value;
            sum[c] += value * value; peak[c] = fmaxf(peak[c], fabsf(value));
        }
    }
    memcpy(p->gain, to, sizeof to);
    for (int c = 0; c < 2; c++) {
        p->average[c] += (sqrtf(sum[c] / (float)frames) - p->average[c]) * 0.2f;
        p->peak[c] = fmaxf(peak[c], p->peak[c] * 0.95f);
    }
    if (p->jumps) { p->jumps = 0; if (!over && !p->ending) go(p, p->jump + (double)frames / RATE * p->rate); }
    if (!p->clip->kept) { p->clip->read = p->place; pthread_cond_broadcast(&moved); }
    simsound_voice *done = NULL;
    int was_ending = p->ending;
    if (over || p->ending) { done = p->voice; p->voice = NULL; p->ending = 0; }
    void (*ended)(void *) = over && !was_ending ? p->ended : NULL;
    void *of = p->context;
    if (ended && done) { telling = p; teller = pthread_self(); }
    pthread_mutex_unlock(&lock);
    simsound_voice_stop(done);
    if (!ended || !done) return;
    ended(of);
    // The player may be gone by now, if that closed it.
    pthread_mutex_lock(&lock);
    telling = NULL;
    pthread_cond_broadcast(&moved);
    pthread_mutex_unlock(&lock);
}

/// Waits until nobody uses the context of the player's end any more. With the lock.
static void wait_for_end(const simsound_player *p) {
    while (telling == p && !pthread_equal(teller, pthread_self())) pthread_cond_wait(&moved, &lock);
}

void simsound_player_on_end(simsound_player *p, void (*ended)(void *), void *context) {
    pthread_mutex_lock(&lock);
    wait_for_end(p);
    p->ended = ended; p->context = context;
    pthread_mutex_unlock(&lock);
}

void simsound_player_set_filter(simsound_player *p, simsound_filter filter, void *context) {
    pthread_mutex_lock(&lock);
    while (p->filtering) pthread_cond_wait(&moved, &lock);
    p->filter = filter; p->filter_context = context;
    pthread_mutex_unlock(&lock);
}

simsound_player *simsound_player_open(const char *location) {
    simsound_player *p = calloc(1, sizeof *p);
    p->location = strdup(location);
    p->rate = 1; p->volume = p->target = 1;
    return p;
}

/// The player's voice, taken away from it. Stop it without the lock.
static simsound_voice *silence(simsound_player *p) {
    simsound_voice *voice = p->voice;
    p->voice = NULL; p->ending = 0;
    return voice;
}

void simsound_player_close(simsound_player *p) {
    if (!p) return;
    pthread_mutex_lock(&lock);
    simsound_voice *voice = silence(p);
    pthread_mutex_unlock(&lock);
    simsound_voice_stop(voice);
    pthread_mutex_lock(&lock);
    wait_for_end(p);
    cancel(p->clip);
    pthread_mutex_unlock(&lock);
    free(p->location); free(p);
}

void simsound_player_prepare(simsound_player *p, double seconds) {
    pthread_mutex_lock(&lock);
    if (!p->voice) go(p, seconds);
    pthread_mutex_unlock(&lock);
}

void simsound_player_play(simsound_player *p, double seconds, double rate, int loops) {
    pthread_mutex_lock(&lock);
    p->rate = rate > 0.05 ? fmin(rate, 32) : 0.05;
    p->loops = loops;
    if (p->clip && !p->clip->ended) p->clip->again = loops;
    go(p, seconds);
    p->ending = p->jumps = 0;
    int start = !p->voice;
    if (start) p->fresh = 1;
    pthread_mutex_unlock(&lock);
    if (!start) return;
    const char *slash = strrchr(p->location, '/');
    simsound_note(!strncmp(p->location, "/proc/", 6) ? "sound without a name" : slash ? slash + 1 : p->location);
    // Two threads that start one player at once would be the app's mistake.
    simsound_voice *voice = simsound_voice_start(render, p);
    pthread_mutex_lock(&lock);
    p->voice = voice;
    pthread_mutex_unlock(&lock);
}

void simsound_player_pause(simsound_player *p) {
    if (!p) return;
    pthread_mutex_lock(&lock);
    if (p->voice) p->ending = 1; // the last block fades out
    pthread_mutex_unlock(&lock);
}

void simsound_player_follow(simsound_player *p, double seconds) {
    pthread_mutex_lock(&lock);
    if (p->clip && p->voice && !p->ending) {
        double at = p->clip->from + (double)p->place / RATE * p->clip->rate;
        // While the first samples are on their way, only the wanted place moves on.
        if (p->waited) { go(p, seconds); p->waited = 1; }
        else if (fabs(at - seconds) > 0.1 * fmax(1, p->rate)) { p->jumps = 1; p->jump = seconds; }
    }
    pthread_mutex_unlock(&lock);
}

void simsound_player_set_volume(simsound_player *p, float volume, float pan, double fade) {
    pthread_mutex_lock(&lock);
    p->target = fmaxf(0, volume); p->pan = fmaxf(-1, fminf(1, pan));
    if (fade > 0.01 && p->voice) p->step = (p->target - p->volume) / (float)(fade * 100);
    else p->volume = p->target;
    pthread_mutex_unlock(&lock);
}

void simsound_player_levels(simsound_player *p, float average[2], float peak[2]) {
    pthread_mutex_lock(&lock);
    for (int c = 0; c < 2; c++) { average[c] = p->voice ? p->average[c] : 0; peak[c] = p->voice ? p->peak[c] : 0; }
    pthread_mutex_unlock(&lock);
}
