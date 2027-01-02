// The simulator's side of UIKit: a headless device that hosts one app.
// Not part of UIKit; the agent API and tests use it. Main thread only.
#pragma once
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
/// `screen` is the whole screen if the app has only part of an iPad's, or zero. `folds`: a folding iPhone, and `hinge` is how far it is open, in
/// degrees from 0 (closed) to 180 (flat).
typedef struct { CGFloat width, height, scale; UIEdgeInsets safeArea; CGSize screen; BOOL folds; CGFloat hinge; } SIMDevice;
UIKIT_EXTERN const SIMDevice SIMDeviceIPhone17, SIMDeviceIPhone16;
/// Call before launching. Defaults to iPhone 17.
UIKIT_EXTERN void SIMHostSetDevice(SIMDevice device);
/// For tests: as if the Info.plist had no launch screen. Set it before the device. iOS 18 then gives a phone app 320 x 480 points.
UIKIT_EXTERN BOOL SIMHostSmallWindow;
/// Turns the running app, or opens and closes a folding iPhone. Answers why not if the app doesn't turn that way. `byApp`: the app asked, so it isn't asked again.
UIKIT_EXTERN NSString *_Nullable SIMHostTurn(SIMDevice turned, BOOL byApp);
/// Called when the app wants to be sideways or upright. SIMHostTurn should follow, after this returns.
UIKIT_EXTERN void (*_Nullable SIMAskToTurn)(BOOL landscape);
/// Works before and after launching.
UIKIT_EXTERN void SIMHostSetDarkMode(BOOL dark);
/// The text size setting. Works before and after launching; -UIPreferredContentSizeCategoryName as a launch argument does the same.
/// For tests: as if the app were in a language that goes from right to left. Views made before keep their layout until the next one.
UIKIT_EXTERN void SIMHostSetRightToLeft(BOOL rightToLeft);
UIKIT_EXTERN void SIMHostSetContentSizeCategory(UIContentSizeCategory category);
/// The accessibility settings that are on, with commas between them: voice_over, reduce_motion, reduce_transparency, increase_contrast,
/// differentiate_without_color, button_shapes, bold_text. The app is told, but UIKit's own look stays the same. SIM_ACCESSIBILITY does it at launch.
UIKIT_EXTERN void SIMHostSetAccessibility(NSString *names);
/// Launches the app without entering a run loop, and takes over the clock:
/// time moves only in SIMHostAdvance, so runs are repeatable.
UIKIT_EXTERN void SIMHostLaunch(NSString *_Nullable delegateClassName);
/// Runs 60 Hz frames for this many simulated seconds; at least one frame.
UIKIT_EXTERN void SIMHostAdvance(NSTimeInterval seconds);
/// `identifier` tells fingers apart. Points are in screen coordinates.
UIKIT_EXTERN void SIMHostTouch(UITouchPhase phase, NSInteger identifier, CGPoint point);
UIKIT_EXTERN void SIMHostTap(CGPoint point);
/// Moves in a straight line for `duration`, then lifts. For a flick, keep it short.
UIKIT_EXTERN void SIMHostSwipe(CGPoint from, CGPoint to, NSTimeInterval duration);
/// The app starts with `delegate` instead of making one from its class, and calls `launched` when its scene is there, before it becomes active.
extern void SIMHostLaunchWith(id delegate, void (^launched)(void));
/// Types into the first responder, as a hardware keyboard would. "\n" is the return key.
UIKIT_EXTERN void SIMHostType(NSString *text);
/// With one, the on-screen keyboard stays hidden. SIMHostType and SIMHostKey connect one, and the key "keyboard" switches.
/// Off at launch, unless the environment has SIM_HARDWARE_KEYBOARD=1.
UIKIT_EXTERN void SIMHostSetHardwareKeyboard(BOOL connected);
/// "return", "delete", "left", "right", "up", "down".
/// "background" and "foreground" send the app away and bring it back.
UIKIT_EXTERN void SIMHostKey(NSString *name);
UIKIT_EXTERN void SIMHostSetInBackground(BOOL background);
/// Before the app is ended: to the background, and up to a second for background tasks to finish.
UIKIT_EXTERN void SIMHostLeave(void);
UIKIT_EXTERN BOOL SIMHostWritePNG(NSString *path);
/// role, label, identifier, value, frame, children, and enabled: false when
/// disabled: the format in contracts and test-apps/README.md.
UIKIT_EXTERN NSDictionary *SIMHostAccessibilityTree(void);
/// The same with "covered": true on the topmost elements behind an alert, a sheet that dims, a popover or a menu.
UIKIT_EXTERN NSDictionary *SIMHostTreeForViewer(void);
/// First element with this identifier, else this label. nil if there is none.
UIKIT_EXTERN NSDictionary *_Nullable SIMHostFindElement(NSString *identifierOrLabel);
NS_ASSUME_NONNULL_END
