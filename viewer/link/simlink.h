/*
 * simlink: the connection between a simulated iOS app process and the viewer
 * server. Plain C11 with no dependencies, so UIKit, SwiftUI or a test program
 * can use it from its main loop. The wire format is in ../PROTOCOL.md.
 *
 * All coordinates are screen points with the origin at the top left.
 * Functions returning int give 0 on success and -1 once the link is closed.
 * A link must only be used from one thread at a time.
 */
#ifndef SIMLINK_H
#define SIMLINK_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct simlink simlink;

typedef enum {
    SIMLINK_CONFIGURE = 1, /* width, height, scale, safe_*, dark */
    SIMLINK_TOUCH,         /* phase, touch_id, x, y, time_ms */
    SIMLINK_TEXT,          /* text: insert at the focused text input */
    SIMLINK_KEY,           /* text: "return", "delete", "tab", "escape", "up", ... */
    SIMLINK_TREE,          /* answer with simlink_reply_tree */
    SIMLINK_IDLE,          /* answer with simlink_reply_ok once settled */
    SIMLINK_APPEARANCE,    /* dark */
    SIMLINK_LOCATION,      /* latitude, longitude, altitude, speed, course, heading */
    SIMLINK_ROUTE,         /* text: points and times */
    SIMLINK_BUSY,          /* what the app waits for */
    SIMLINK_PUSH,          /* text: the APNs payload as JSON */
    SIMLINK_OPEN_URL,      /* text: the URL */
    SIMLINK_TURN,          /* the device was turned, or the app gets another part of an iPad's screen: width, height, safe_*, by_app. Answer with simlink_reply_ok
                              if the app turned too, else with simlink_reply_error and why not */
    SIMLINK_SHORTCUTS,     /* which shortcuts the app has: leave it to simlink_serve */
    SIMLINK_SHORTCUT,      /* text: which one to run, as JSON: leave it to simlink_serve */
    SIMLINK_NOTIFICATIONS, /* text: what to do with one, as JSON: leave it to simlink_serve */
    SIMLINK_SOUND,         /* text: "call_start", "call_end", "headphones_in" or "headphones_out": leave it to simlink_serve */
    SIMLINK_ACCESSIBILITY, /* text: the name of a text size, a space, and the accessibility settings that are on, with commas. Both can be empty */
    SIMLINK_NOW_PLAYING,   /* text: a press on the lock screen or nothing, as JSON: leave it to simlink_serve */
    SIMLINK_UNKNOWN        /* a newer request: answer with simlink_reply_error */
} simlink_event_type;

typedef enum {
    SIMLINK_BEGAN, SIMLINK_MOVED, SIMLINK_ENDED, SIMLINK_CANCELLED
} simlink_touch_phase;

typedef struct {
    simlink_event_type type;
    int64_t request_id; /* 0 when no reply is expected */
    double width, height, scale, safe_top, safe_bottom, safe_left, safe_right;
    int dark;
    simlink_touch_phase phase;
    int64_t touch_id;
    double x, y;
    double time_ms; /* use this, not arrival time, to work out velocity */
    double latitude, longitude, altitude;
    double speed, course, heading; /* NaN if not given */
    double screen_width, screen_height; /* the whole screen. On an iPad, width can be less: the app has part of it */
    double hinge;     /* how far a folding iPhone is open, in degrees from 0 (closed) to 180 (flat). NaN on other devices */
    int by_app;       /* the turn is an answer to simlink_ask_to_turn */
    const char *text; /* UTF-8, valid until the next simlink_next call */
} simlink_event;

typedef enum { SIMLINK_BGRA8, SIMLINK_RGBA8 } simlink_pixel_format;

/* Connects to `path`, or to $SIMLINK_SOCKET when it is NULL. NULL on failure. */
simlink *simlink_connect(const char *path);
void simlink_close(simlink *link);

/* For poll() or a run loop source: readable when an event may be waiting. */
int simlink_fd(const simlink *link);

/* Must be the first message. The server answers with SIMLINK_CONFIGURE. */
/* `landscape` says on which devices the app only runs sideways, going by its Info.plist. The device is then
 * turned before `configure`. */
enum { SIMLINK_LANDSCAPE_PHONE = 1, SIMLINK_LANDSCAPE_PAD = 2 };
int simlink_hello(simlink *link, const char *name, const char *bundle_id, int landscape);

/* The app wants to be sideways or upright by itself, for example for a video. SIMLINK_TURN follows. */
int simlink_ask_to_turn(simlink *link, int landscape);

/* Never blocks. 1: *event was filled. 0: nothing waiting. -1: closed.
 * Call it until it returns 0, because one read can bring several events. */
int simlink_next(simlink *link, simlink_event *event);

/* What the app still waits for although nothing moves, such as the streets of a map, or NULL. Ask on the main thread before
 * answering SIMLINK_IDLE, and don't answer while there is something. The viewer gives up on its own. */
const char *simlink_app_waits_for(void);

/* Hands SIMLINK_LOCATION, SIMLINK_ROUTE, SIMLINK_BUSY, SIMLINK_PUSH, SIMLINK_NOTIFICATIONS and SIMLINK_SHORTCUT(S) to the CoreLocation, UserNotifications and AppIntents
 * that the app has loaded, and replies. 0 for other events, which it leaves alone. */
int simlink_serve(simlink *link, const simlink_event *event);

int simlink_reply_ok(simlink *link, int64_t request_id);
int simlink_reply_error(simlink *link, int64_t request_id, const char *message);
/* `tree_json` is one root element in the accessibility tree format. */
int simlink_reply_tree(simlink *link, int64_t request_id, const char *tree_json);

/* Memory for the next frame, width * 4 bytes for each row, as opaque RGBA. What is in it is from an older frame or
 * none, so draw all of it. Then present it with simlink_end_frame. It stays readable until the simlink_begin_frame
 * after that. NULL without memory or once the link is closed. Asking again before simlink_end_frame gives the same. */
void *simlink_begin_frame(simlink *link, int width, int height);
/* After simlink_begin_frame: a number for this memory. As long as it gives the same number, what the app last drew there is still
 * there, with an alpha of 255. See sr_pixels_stay. */
uint64_t simlink_frame_life(simlink *link);
/* Presents that frame. A thread of the link compares it with the last one and sends what changed, so the app can draw
 * the next frame meanwhile. Blocks while two frames are on their way, which paces the app. A reply arrives after the
 * frames presented before it. */
int simlink_end_frame(simlink *link);

/* The same with a copy, for a whole opaque frame in memory of your own. `stride` is in bytes. */
int simlink_send_frame(simlink *link, const void *pixels, int width, int height,
                       size_t stride, simlink_pixel_format format);

#ifdef __cplusplus
}
#endif
#endif
