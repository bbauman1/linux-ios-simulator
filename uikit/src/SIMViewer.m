#import "SIMHostPrivate.h"
#include <signal.h>
#include <pthread.h>
#include <sys/prctl.h>
#include <unistd.h>

#if !SIM_HAS_VIEWER
int SIMRunWithViewer(NSString *principal, NSString *delegate) {
  fprintf(stderr, "This UIKit was built without the viewer connection (SIMLINK_DIR).\n");
  return 1;
}
#else
#import "simlink.h"

static void ReplyTree(simlink *link, int64_t id) {
  NSData *j = [NSJSONSerialization dataWithJSONObject:SIMHostTreeForViewer() options:0 error:NULL];
  NSString *s = j ? [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding] : nil;
  if (s) simlink_reply_tree(link, id, s.UTF8String);
  else simlink_reply_error(link, id, "could not write the accessibility tree");
}

// With SIM_FRAME_TIMES set to a number, prints medians and the slowest frame after every so many drawn frames, in milliseconds.
// Drawing goes on beside the layout of the next frame. "send" is how long the app then still waited for it, and "whole" is layout
// and that wait, which is how soon one frame can follow the other.
static int CompareTimes(const void *a, const void *b) { double d = *(const double *)a - *(const double *)b; return d < 0 ? -1 : d > 0; }
static void FrameTimes(double layout, double draw, double send) {
  static int every = -1, n;
  static double t[4][1000];
  if (every < 0) { const char *e = getenv("SIM_FRAME_TIMES"); every = e ? MIN(MAX(atoi(e), 0), 1000) : 0; }
  if (!every) return;
  double v[4] = {layout, draw, send, layout + send};
  for (int i = 0; i < 4; i++) t[i][n] = v[i] * 1000;
  if (++n < every) return;
  for (int i = 0; i < 4; i++) qsort(t[i], (size_t)n, sizeof(double), CompareTimes);
  fprintf(stderr, "%d frames, ms: layout %.1f, draw %.1f, send %.1f, whole %.1f, 95%% %.1f, slowest %.1f\n", n, t[0][n / 2], t[1][n / 2], t[2][n / 2], t[3][n / 2], t[3][n * 95 / 100], t[3][n - 1]);
  n = 0;
}
// Whether Info.plist lists orientations for such a device, and only sideways ones.
static BOOL LandscapeOnly(NSString *device) {
  NSDictionary *info = NSBundle.mainBundle.infoDictionary;
  NSString *key = @"UISupportedInterfaceOrientations";
  NSArray *all = info[[NSString stringWithFormat:@"%@~%@", key, device]] ?: info[key];
  if (![all isKindOfClass:[NSArray class]] || !all.count) return NO;
  for (NSString *o in all) if (![o containsString:@"Landscape"]) return NO;
  return YES;
}

// While the app's own libraries still load, another core can look through the fonts.
__attribute__((constructor)) static void PrepareFonts(void) { if (getenv("SIMLINK_SOCKET")) sr_fonts_prepare(); }

static simlink *gLink;
static _Atomic double gLastFrame;  // when the main thread last began one, or 0 while it hasn't
static void *MoreMemory(int32_t width, int32_t height) {
  void *pixels = simlink_begin_frame(gLink, width, height);
  if (pixels) sr_pixels_stay(pixels, simlink_frame_life(gLink));
  return pixels;
}
static void *Memory(int32_t width, int32_t height) {
  gLastFrame = SIMNow();
  return MoreMemory(width, height);
}
static double gDrawStart, gDrawTime;  // of the last frame; the main thread looks after waiting for it
static void Drawn(void *link) {
  gDrawTime = SIMNow() - gDrawStart;
  simlink_end_frame(link);
  SIMDrawingFrame = NO;
}

// While the main thread is busy for longer than a frame, animations go on from what it showed last, as Apple's render server does.
// Touches, scrolling and what display links do still wait for it.
static double gCarriedFrom;
static BOOL StillBusy(void) { return gLastFrame == gCarriedFrom && !SIMDrawingFrame; }  // looked at with the surface held
static void *CarryOn(void *link) {
  prctl(PR_SET_NAME, "animations");
  double idle = 0;  // nothing moves in the frame of that time
  for (;;) {
    usleep(4000);
    const double last = gLastFrame, now = SIMNow();
    if (!last || last == idle || now - last < 0.025 || SIMDrawingFrame) continue;
    gCarriedFrom = last;
    const int r = SIMRenderCarryOn(StillBusy, MoreMemory, Drawn, link);
    if (!r) idle = last;
    const double left = 1 / 60.0 - (SIMNow() - now);
    if (r > 0 && left > 0) usleep((useconds_t)(left * 1e6));
  }
  return NULL;
}
static void AskToTurn(BOOL landscape) { simlink_ask_to_turn(gLink, landscape); }

// "stop" sends this. The app first goes to the background, as when someone leaves it, because many apps save their work then. A second
// one ends an app that hangs.
static volatile sig_atomic_t gStopped;
static void Stop(int s) { gStopped = 1; }
static NSString *gPrincipal, *gDelegate;
static BOOL started;
static double frameStart;
static int shown;  // frames since the start

// `clockOffset` leads from the viewer's touch clock to ours.
static double clockOffset = NAN;
static void SendTouch(simlink_event e) {
  double now = SIMNow(), sent = e.time_ms / 1000;
  // The smallest delay seen is the best estimate of the clocks' difference.
  if (isnan(clockOffset) || now - sent < clockOffset) clockOffset = now - sent;
  static const UITouchPhase phases[] = {UITouchPhaseBegan, UITouchPhaseMoved, UITouchPhaseEnded, UITouchPhaseCancelled};
  SIMSendTouch(phases[e.phase], (NSInteger)e.touch_id, CGPointMake(e.x, e.y), MIN(now, sent + clockOffset));
}
// Where fingers have moved to since the last frame. As on iOS, the app hears of a finger once for each frame, however many events
// came. Otherwise an app that needs longer for a move than the time to the next one would never get to draw.
static simlink_event gMoves[16];
static int gMoveCount;
static void SendMoves(void) {
  simlink_event moves[16];
  int n = gMoveCount;
  memcpy(moves, gMoves, sizeof moves[0] * (size_t)n);
  gMoveCount = 0;
  for (int i = 0; i < n; i++) SendTouch(moves[i]);
}
static void KeepMove(simlink_event e) {
  int i = 0;
  while (i < gMoveCount && gMoves[i].touch_id != e.touch_id) i++;
  if (i == 16) { SendMoves(); i = 0; }
  gMoves[i] = e;
  if (i == gMoveCount) gMoveCount++;
}

// Takes what the viewer sent and draws a frame. NO once the viewer is gone.
static BOOL Turn(void) {
  simlink *link = gLink;
  static NSMutableArray<NSNumber *> *waiting;
  if (!waiting) waiting = [NSMutableArray new];
  static int quiet, calm;  // frames in a row that had nothing new to show, and in which nothing moved that comes to an end
  // Frames start 1/60 s apart, not that long after a late one. After a pause the count starts again.
  double now = SIMNow();
  double due = frameStart + 1 / 60.0;
  frameStart = due <= now && now < due + 1 / 60.0 ? due : now;
  simlink_event e;
  int more;
  BOOL tapped = NO;
  while ((more = simlink_next(link, &e)) == 1) {
    quiet = calm = 0;
    if (e.type == SIMLINK_TOUCH && e.phase == SIMLINK_MOVED) { if (started) KeepMove(e); continue; }
    SendMoves();
    if (e.request_id) sr_drawing_wait();  // an answer comes after the frames before it
    switch (e.type) {
      case SIMLINK_CONFIGURE:
        if (started) break;
        SIMHostSetDevice((SIMDevice){e.width, e.height, e.scale, {e.safe_top, e.safe_left, e.safe_bottom, e.safe_right}, {e.screen_width, e.screen_height}});
        SIMHostSetDarkMode(e.dark != 0);
        SIMStartApp(gPrincipal, gDelegate);
        started = YES;
        break;
      case SIMLINK_TOUCH:
        if (!started) break;
        tapped = YES;
        SendTouch(e);
        break;
      case SIMLINK_TURN: {
        NSString *problem = started ? SIMHostTurn((SIMDevice){e.width, e.height, e.scale, {e.safe_top, e.safe_left, e.safe_bottom, e.safe_right}, {e.screen_width, e.screen_height}}, e.by_app) : @"the app has not started";
        if (problem) simlink_reply_error(link, e.request_id, problem.UTF8String); else simlink_reply_ok(link, e.request_id);
        break;
      }
      case SIMLINK_TREE:
        if (started) { SIMFrame(); ReplyTree(link, e.request_id); }
        else simlink_reply_error(link, e.request_id, "the app has not started");
        break;
      case SIMLINK_APPEARANCE:
        SIMHostSetDarkMode(e.dark != 0);
        if (e.request_id) simlink_reply_ok(link, e.request_id);
        break;
      case SIMLINK_ACCESSIBILITY: {
        // "<text size or nothing> <settings or nothing>"
        NSArray<NSString *> *parts = [@(e.text ?: "") componentsSeparatedByString:@" "];
        if (SIMSizeIndex(parts[0]) >= 0) SIMHostSetContentSizeCategory(parts[0]);
        if (parts.count > 1) SIMHostSetAccessibility(parts[1]);
        if (e.request_id) simlink_reply_ok(link, e.request_id);
        break;
      }
      case SIMLINK_TEXT: case SIMLINK_KEY: {
        NSString *t = e.text ? @(e.text) : @"";
        if (started) { if (e.type == SIMLINK_TEXT) SIMHostType(t); else SIMHostKey(t); }
        if (e.request_id) simlink_reply_ok(link, e.request_id);
        break;
      }
      case SIMLINK_OPEN_URL: {
        NSString *problem = started ? SIMHostOpenLink(e.text ? @(e.text) : @"") : @"the app has not started";
        if (problem) simlink_reply_error(link, e.request_id, problem.UTF8String); else simlink_reply_ok(link, e.request_id);
        break;
      }
      case SIMLINK_IDLE: [waiting addObject:@(e.request_id)]; break;
      default:
        if (e.request_id && !simlink_serve(link, &e)) simlink_reply_error(link, e.request_id, "not supported by UIKit yet");
    }
  }
  if (more < 0) { sr_drawing_wait(); return NO; }
  SendMoves();
  if (gStopped) {
    sr_drawing_wait();
    if (started) SIMHostLeave();
    fflush(NULL);
    _exit(0);
  }
  if (started) {
    double t0 = SIMNow();
    // What a tap starts, such as a switch that slides, is shown before the blocks it left on the main queue, which can take long.
    // So it is on iOS, where a touch and what it changed belong to one update.
    if (tapped) SIMFrameWithoutMainQueue(); else SIMFrame();
    double t1 = SIMNow();
    // Straight into the memory that the viewer reads.
    sr_drawing_wait();
    double t2 = SIMNow(), drawTime = gDrawTime;
    gDrawStart = t2;
    BOOL drew = SIMRenderStart(Memory, Drawn, link);
    if (tapped) SIMServeMainQueue();
    if (drew) FrameTimes(t1 - t0, drawTime, SIMNow() - t1);
    BOOL busy = SIMFiniteAnimations > 0 || !SIMFrameWorkIsIdle();
    quiet = drew || busy ? 0 : quiet + 1;
    calm = busy ? 0 : calm + 1;
    // The second one also has what the main queue and timers did after the first.
    // Animations without an end, such as spinners, draw in every frame. After 0.4 s of nothing else it is only them.
    if ((quiet > 1 || calm > 24) && waiting.count && !simlink_app_waits_for()) {
      for (NSNumber *n in waiting) simlink_reply_ok(link, n.longLongValue);
      [waiting removeAllObjects];
    }
  }
  if (started) shown++;
  return YES;
}

// Unit tests that need the app run inside it, called from here and not from a frame, so that they can wait while the app goes on.
static void (*gGuest)(void);
void SIMWhenStarted(void (*guest)(void)) { gGuest = guest; }
// One frame for a guest that waits. NO before there is an app.
BOOL SIMPump(void) {
  static BOOL inside;
  if (!started || inside) return started;
  inside = YES;
  @autoreleasepool {
    if (!Turn()) exit(0);
    [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate date]];
  }
  inside = NO;
  return YES;
}

int SIMRunWithViewer(NSString *principal, NSString *delegate) {
  simlink *link = gLink = simlink_connect(NULL);
  if (!link) { fprintf(stderr, "Could not connect to the viewer.\n"); return 1; }
  struct sigaction stop = {.sa_handler = Stop, .sa_flags = SA_RESETHAND | SA_RESTART}, old;
  if (!sigaction(SIGTERM, NULL, &old) && old.sa_handler == SIG_DFL) sigaction(SIGTERM, &stop, NULL);
  SIMAskToTurn = AskToTurn;
  gPrincipal = principal; gDelegate = delegate;
  pthread_t animations;
  if (!pthread_create(&animations, NULL, CarryOn, link)) pthread_detach(animations);
  NSString *name = NSProcessInfo.processInfo.processName;
  simlink_hello(link, name.UTF8String, (NSBundle.mainBundle.bundleIdentifier ?: name).UTF8String,
                (LandscapeOnly(@"iphone") ? SIMLINK_LANDSCAPE_PHONE : 0) | (LandscapeOnly(@"ipad") ? SIMLINK_LANDSCAPE_PAD : 0));
  for (;;) @autoreleasepool {
    if (!Turn()) return 0;
    if (gGuest && shown > 2) { void (*guest)(void) = gGuest; gGuest = NULL; guest(); }
    double left = 1 / 60.0 - (SIMNow() - frameStart);
    // Serve the main queue and timers until the next frame is due.
    [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:MAX(0, left)]];
    left = 1 / 60.0 - (SIMNow() - frameStart);
    if (left > 0) usleep((useconds_t)(left * 1e6));  // the run loop returns at once when it has no sources
  }
}
#endif
