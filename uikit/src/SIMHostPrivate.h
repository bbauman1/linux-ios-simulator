// Private. The pieces of the app loop, shared by the run loop, the headless
// host and the viewer connection.
#pragma once
#import "UIKitPrivate.h"
#import <SIMHost.h>
extern void SIMStartApp(NSString *principal, NSString *delegate);
extern void SIMUpdateKeyboard(void), SIMToggleKeyboard(void);
extern void SIMFrame(void);   // gestures, scrolling, layout, drawing, animations
extern BOOL SIMRender(void);  // YES when the pixels changed
extern SrSurface *SIMScreenSurface(void);
/// `time` is when the finger moved, on SIMNow's clock.
extern void SIMSendTouch(UITouchPhase phase, NSInteger identifier, CGPoint p, NSTimeInterval time);
extern int SIMRunWithViewer(NSString *principal, NSString *delegate);
