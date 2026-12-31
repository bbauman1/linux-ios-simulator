// The sound output of one app: everything it plays is mixed here and sent to the viewer (viewer/PROTOCOL.md, "Sound").
// All sound is 48 kHz stereo. Every function may be called on any thread, but not while holding a lock that a render function takes.
#pragma once
#include <stddef.h>
#include <stdint.h>

#define SIMSOUND_RATE 48000

#ifdef __cplusplus
extern "C" {
#endif

// ---- Voices: sound that the caller computes ----

typedef struct simsound_voice simsound_voice;
/// Fills `samples` (left, right, left, …), which holds zeros. Runs on the mixer's thread, about every 10 ms.
/// `time` is when the first frame is heard, in ns on CLOCK_MONOTONIC.
typedef void (*simsound_render)(void *context, float *samples, uint32_t frames, int64_t time);
simsound_voice *simsound_voice_start(simsound_render render, void *context);
/// The same with another sample rate, and always for `slice` frames at a time.
simsound_voice *simsound_voice_start_with_rate(simsound_render render, void *context, double rate, uint32_t slice);
/// Changes the rate of a voice that was started with one, also from inside its render function.
void simsound_voice_set_rate(simsound_voice *voice, double rate);
/// The render function does not run any more once this returns, unless that function itself is the caller.
void simsound_voice_stop(simsound_voice *voice);

/// Tells the viewer what is about to be heard, for people and agents who can't listen. Players do this themselves.
void simsound_note(const char *name);

// ---- Players: sound from a file or from the web, in any format that ffmpeg reads ----

typedef struct simsound_player simsound_player;
/// `location` is a path or an http(s) address. Nothing is read before `prepare` or `play`.
simsound_player *simsound_player_open(const char *location);
void simsound_player_close(simsound_player *player);
/// Changes the player's sound before its volume is applied: left and right in turn. `seconds` is the place in the file.
enum { SIMSOUND_BEGINS = 1, SIMSOUND_ENDS = 2 };
typedef void (*simsound_filter)(void *context, float *samples, uint32_t frames, double seconds, int state);
/// Before the player first plays. The filter runs on the mixer's thread, and no more once the player is closed.
void simsound_player_set_filter(simsound_player *player, simsound_filter filter, void *context);
/// `ended` runs each time the sound has played to its end or can't be read, on the mixer's thread. It must not wait for anything.
/// Once this or `simsound_player_close` returns, the old `ended` isn't running and won't be called, unless it is `ended` that called them.
void simsound_player_on_end(simsound_player *player, void (*ended)(void *context), void *context);
/// Reads the start, so that `play` is heard at once.
void simsound_player_prepare(simsound_player *player, double seconds);
/// Plays from a place in the sound. A rate other than 1 keeps the pitch. `loops`: how often to start again, or -1 for ever.
void simsound_player_play(simsound_player *player, double seconds, double rate, int loops);
/// Nothing happens if `player` is NULL.
void simsound_player_pause(simsound_player *player);
/// For sound that belongs to a picture: jumps there if the sound is more than a tenth of a second away from it.
void simsound_player_follow(simsound_player *player, double seconds);
/// `volume` from 0 to 1, reached after `fade` seconds. `pan` from -1 (left) to 1 (right).
void simsound_player_set_volume(simsound_player *player, float volume, float pan, double fade);
/// How long a sound is, in seconds, or 0 if it can't be read. Takes a moment, because it asks ffprobe.
double simsound_length(const char *location);
/// How loud each channel was just now, from 0 to 1.
void simsound_player_levels(simsound_player *player, float average[2], float peak[2]);

// ---- The microphone: the sound file that SIM_MICROPHONE names, or silence ----

/// Reads the file, so that the first `read` with this sample rate doesn't have to wait for it.
void simsound_microphone_prepare(double rate);
/// One channel. `frame` counts from when the caller began to listen, which is where the file starts; after its end comes silence.
void simsound_microphone_read(float *samples, uint32_t frames, int64_t frame, double rate);

// ---- For callers that compute sound in blocks: one array for each channel, up to 8 ----

/// Another sample rate. `step` is the rate of the input divided by that of the output, and may change from call to call.
typedef struct simsound_rate simsound_rate;
simsound_rate *simsound_rate_open(uint32_t channels);
void simsound_rate_close(simsound_rate *rate);
void simsound_rate_reset(simsound_rate *rate);
/// How many frames `run` needs to make so many.
uint32_t simsound_rate_needs(const simsound_rate *rate, double step, uint32_t frames);
void simsound_rate_run(simsound_rate *rate, double step, const float *const *in, uint32_t count, float *const *out, uint32_t frames);

/// Another speed at the same pitch, from about 1/32 to 32. It works like the functions above.
typedef struct simsound_stretch simsound_stretch;
simsound_stretch *simsound_stretch_open(uint32_t channels, double rate);
void simsound_stretch_close(simsound_stretch *stretch);
void simsound_stretch_reset(simsound_stretch *stretch);
uint32_t simsound_stretch_needs(const simsound_stretch *stretch, double speed, uint32_t frames);
void simsound_stretch_run(simsound_stretch *stretch, double speed, const float *const *in, uint32_t count, float *const *out, uint32_t frames);

/// While `on`, nothing is heard, though every voice goes on. For a phone call.
void simsound_hush(int on);

/// A new file with these bytes that lies in memory and has no name. It's gone once it's closed. -1 if that fails.
int simsound_memory_file(const void *bytes, size_t count);

/// What an audio unit is, laid out like AudioComponentDescription
typedef struct { uint32_t type, subtype, manufacturer, flags, mask; } SimSoundUnitKind;
/// Calls the initializer of an app's own audio unit, `init(componentDescription:options:) throws`, which was found in the table of its class.
void *simsound_make_unit(const void *make, const void *type, SimSoundUnitKind kind, uint32_t options, void **error);

#ifdef __cplusplus
}
#endif
