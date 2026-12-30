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
extern BOOL SIMRenderStart(void *(*memory)(int32_t width, int32_t height), SrDone done, void *user);
/// Draws the layers as the last frame left them, but with their animations further on. For another thread, while the main one is busy.
/// `ready` is asked while no other frame can begin. 1: started, 0: nothing moves, -1: not ready.
extern int SIMRenderCarryOn(BOOL (*ready)(void), void *(*memory)(int32_t width, int32_t height), SrDone done, void *user);
/// `time` is when the finger moved, on SIMNow's clock.
extern void SIMSendTouch(UITouchPhase phase, NSInteger identifier, CGPoint p, NSTimeInterval time);
extern int SIMRunWithViewer(NSString *principal, NSString *delegate);
