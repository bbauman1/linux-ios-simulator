// Private. The pieces of the app loop, shared by the run loop, the headless
// host and the viewer connection.
#pragma once
#import "UIKitPrivate.h"
#import <SIMHost.h>
extern void SIMStartApp(NSString *principal, NSString *delegate);
extern void SIMUpdateKeyboard(void), SIMToggleKeyboard(void);
extern void SIMFrame(void);   // the main queue, gestures, scrolling, layout, drawing, animations
extern void SIMFrameWithoutMainQueue(void);
extern void SIMServeMainQueue(void);
extern BOOL SIMRender(void);  // YES when the pixels changed
extern SrSurface *SIMScreenSurface(void);
// Draws the next frame on the engine's own thread, into what `memory` gives for it, while the app goes on. Waits for the last one
// first. `done` is called on that thread. NO if there is nothing new.
/// From the start of a frame until `done` has been called for it, which sets it back. A frame with nothing new sets it back itself.
extern _Atomic BOOL SIMDrawingFrame;
extern BOOL SIMRenderStart(void *(*memory)(int32_t width, int32_t height), SrDone done, void *user);
/// Draws the layers as the last frame left them, but with their animations further on. For another thread, while the main one is busy.
/// `ready` is asked while no other frame can begin. 1: started, 0: nothing moves, -1: not ready.
extern int SIMRenderCarryOn(BOOL (*ready)(void), void *(*memory)(int32_t width, int32_t height), SrDone done, void *user);
/// `time` is when the finger moved, on SIMNow's clock.
extern void SIMSendTouch(UITouchPhase phase, NSInteger identifier, CGPoint p, NSTimeInterval time);
extern int SIMRunWithViewer(NSString *principal, NSString *delegate);
// Gives a link to the app. Returns why the app didn't take it, or nil.
NSString *SIMHostOpenLink(NSString *url);
BOOL SIMAppHasScheme(NSURL *u);  // Info.plist lists it
typedef BOOL (*SIMLinkTaker)(const char *url, BOOL web);
void SIMAddLinkTaker(SIMLinkTaker t);
void SIMIgnoreLink(void);
BOOL SIMLinkWasIgnored(void);  // since the last time it was asked
BOOL SIMAppIsSwiftUI(void);  // it starts with SwiftUI's App
