#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"
#include <dlfcn.h>
#include <pthread.h>

#pragma mark Device and screen

const SIMDevice SIMDeviceIPhone17 = {402, 874, 3, {62, 0, 34, 0}};
const SIMDevice SIMDeviceIPhone16 = {393, 852, 3, {59, 0, 34, 0}};
static SIMDevice gDevice = {402, 874, 3, {62, 0, 34, 0}};
// iOS 18 runs a phone app without a launch screen in a window of 320 x 480, scaled to the screen's width, with black around it. iOS 27.2
// doesn't. Measured on both. Then gDevice is that window, and gWhole always is the real device.
static SIMDevice gWhole = {402, 874, 3, {62, 0, 34, 0}};
static BOOL gSmall;
BOOL SIMHostSmallWindow;
static BOOL gDark;
UIUserInterfaceStyle SIMSystemStyle(void) { return gDark ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight; }
int SIMSystemVersion(void) {
  static int chosen; static dispatch_once_t once;
  dispatch_once(&once, ^{ const char *v = getenv("SIM_IOS"); chosen = v ? atoi(v) : 0; });
  return chosen ?: MIN(gWhole.width, gWhole.height) == 393 && MAX(gWhole.width, gWhole.height) == 852 ? 18 : 27;
}
UIEdgeInsets SIMScreenSafeArea(void) { return gDevice.safeArea; }
CGFloat SIMStatusBarHeight(void) { return gDevice.safeArea.top >= 59 ? 54 : gDevice.safeArea.top; }
static CGSize Screen(SIMDevice d) { return d.screen.width > 0 ? d.screen : CGSizeMake(d.width, d.height); }
static BOOL Sideways(SIMDevice d) { CGSize s = Screen(d); return s.width > s.height; }
CGRect SIMWindowBounds(void) { return CGRectMake(0, 0, gDevice.width, gDevice.height); }
CGSize SIMWholeScreen(void) { return CGSizeMake(gWhole.width, gWhole.height); }
UIEdgeInsets SIMWholeSafeArea(void) { return gWhole.safeArea; }
BOOL SIMInSmallWindow(void) { return gSmall; }
static BOOL LacksLaunchScreen(void) {
  NSDictionary *info = NSBundle.mainBundle.infoDictionary;
  if (!info[@"CFBundleIdentifier"]) return NO;  // a program without an Info.plist, such as a test
  return !info[@"UILaunchScreen"] && !info[@"UILaunchScreens"] && !info[@"UILaunchStoryboardName"];
}
/// Its size on a phone that is held like `d`. On its side is not measured.
static SIMDevice SmallWindow(SIMDevice d) {
  return Sideways(d) ? (SIMDevice){480, 320, d.scale, {0, 0, 0, 0}} : (SIMDevice){320, 480, d.scale, {20, 0, 0, 0}};
}
/// From the window to the device's screen.
static CGAffineTransform FromSmall(void) {
  if (!gSmall) return CGAffineTransformIdentity;
  CGFloat k = MIN(gWhole.width / gDevice.width, gWhole.height / gDevice.height);
  return CGAffineTransformMake(k, 0, 0, k, (gWhole.width - gDevice.width * k) / 2, (gWhole.height - gDevice.height * k) / 2);
}
BOOL SIMOnPad(void) { CGSize s = Screen(gDevice); return MIN(s.width, s.height) >= 700; }
// By Apple's table of sizes in the Human Interface Guidelines, windows of up to 639 points are compact and those from 678 on regular.
BOOL SIMIsPad(void) { return SIMOnPad() && gDevice.width >= 660; }
// While the device turns, the scene and the screen are ahead of the windows. Measured on iOS 18.0 and 27.2.
static UIInterfaceOrientation gSceneNext, gGeometryNow;
static const SIMDevice *gScreenNext;
UIInterfaceOrientation SIMSceneOrientation(void) { return gSceneNext ?: SIMOrientation(); }
UIInterfaceOrientation SIMOrientation(void) { return Sideways(gDevice) ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationPortrait; }
UIUserInterfaceSizeClass SIMSizeClass(BOOL vertical) {
  if (SIMOnPad()) return vertical || SIMIsPad() ? UIUserInterfaceSizeClassRegular : UIUserInterfaceSizeClassCompact;
  if (vertical) return gDevice.width > gDevice.height ? UIUserInterfaceSizeClassCompact : UIUserInterfaceSizeClassRegular;
  return gDevice.width > 900 ? UIUserInterfaceSizeClassRegular : UIUserInterfaceSizeClassCompact;  // the largest iPhones on their side
}

UIApplicationOpenURLOptionsKey const UIApplicationOpenURLOptionsSourceApplicationKey = @"UIApplicationOpenURLOptionsSourceApplicationKey";
UIApplicationOpenURLOptionsKey const UIApplicationOpenURLOptionsAnnotationKey = @"UIApplicationOpenURLOptionsAnnotationKey";
UIApplicationOpenURLOptionsKey const UIApplicationOpenURLOptionsOpenInPlaceKey = @"UIApplicationOpenURLOptionsOpenInPlaceKey";
static id gDelegate;  // see SIMHostLaunchWith
static void (^gLaunched)(void);

@implementation UIScreen
- (CGRect)applicationFrame {
  CGFloat top = UIApplication.sharedApplication.statusBarFrame.size.height;
  return UIEdgeInsetsInsetRect(self.bounds, UIEdgeInsetsMake(top, 0, 0, 0));
}
+ (UIScreen *)mainScreen {
  static UIScreen *s; static dispatch_once_t once;
  dispatch_once(&once, ^{ s = [UIScreen new]; });
  return s;
}
- (CGRect)bounds { return (CGRect){CGPointZero, Screen(gScreenNext ? *gScreenNext : gDevice)}; }
- (CGFloat)scale { return gDevice.scale; }
@end

#pragma mark Window

const UIWindowLevel UIWindowLevelNormal = 0, UIWindowLevelStatusBar = 1000, UIWindowLevelAlert = 2000;

@interface UIScrollView ()
- (void)simTouchDown;
- (void)simTouchUp;
@end

// UIKit puts two container views between a window and its root view. Apps can
// see them in the hierarchy, and accessibility trees show them.
@implementation UITransitionView
@end
@implementation UIDropShadowView
@end

NSNotificationName const UIWindowDidBecomeVisibleNotification = @"UIWindowDidBecomeVisibleNotification";
NSNotificationName const UIWindowDidBecomeHiddenNotification = @"UIWindowDidBecomeHiddenNotification";
NSNotificationName const UIWindowDidBecomeKeyNotification = @"UIWindowDidBecomeKeyNotification";
NSNotificationName const UIWindowDidResignKeyNotification = @"UIWindowDidResignKeyNotification";
@implementation UIWindow { UITransitionView *_container; NSUndoManager *_undo; __weak UIWindowScene *_windowScene; }
// Nothing here keeps a window: one that its app lets go of leaves the screen.
- (void)dealloc {
  [_container simLeaveReleasedWindow:_rootViewController];
  if (self.hidden) return;
  [self.layer removeFromSuperlayer];
  [UIApplication.sharedApplication simFindKeyWindow];
}
- (UIWindowScene *)windowScene { return _windowScene; }
// A window without a scene isn't on any screen, though it doesn't count as hidden and nobody is told (measured on iOS 18.0 and 27.2).
// Some libraries take their windows away like this.
- (void)setWindowScene:(UIWindowScene *)s {
  UIWindowScene *old = _windowScene;
  if (s == old) return;
  _windowScene = s;
  if (!self.hidden && !(s && old)) [UIApplication.sharedApplication simWindow:self visible:s != nil];
}
- (NSUndoManager *)undoManager { if (!_undo) _undo = [NSUndoManager new]; return _undo; }
- (instancetype)init { return [self initWithFrame:SIMWindowBounds()]; }
/// Not public, but apps ask for it. Nothing here keeps a window from turning.
- (BOOL)isInterfaceAutorotationDisabled { return NO; }
- (void)simBeginInScene:(UIWindowScene *)s {
  _screen = UIScreen.mainScreen;
  [super setHidden:YES];  // until shown
  [self simSetWindow:self];
  if (s) self.windowScene = s;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) [self simBeginInScene:UIApplication.sharedApplication.simOwnScene];
  return self;
}
// Doesn't go through initWithFrame:, which a subclass written in Swift with an initializer of its own doesn't have.
- (instancetype)initWithWindowScene:(UIWindowScene *)s {
  if ((self = [super initWithFrame:SIMWindowBounds()])) [self simBeginInScene:s];
  return self;
}
- (void)simSetWindow:(UIWindow *)w { if (w) [super simSetWindow:w]; }
- (UIResponder *)nextResponder { return (UIResponder *)self.windowScene ?: UIApplication.sharedApplication; }
- (void)setRootViewController:(UIViewController *)vc {
  if (_rootViewController == vc) return;
  [_container removeFromSuperview];
  _container = nil;
  _rootViewController = vc;
  if (vc && !self.hidden) [self simInstallRoot];
}
- (void)simInstallRoot {
  if (_container || !_rootViewController) return;
  UIViewAutoresizing fill = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  _container = [[UITransitionView alloc] initWithFrame:self.bounds];
  UIDropShadowView *inner = [[UIDropShadowView alloc] initWithFrame:self.bounds];
  UIView *root = _rootViewController.view;
  root.frame = self.bounds;
  _container.autoresizingMask = inner.autoresizingMask = root.autoresizingMask = fill;
  [inner addSubview:root];
  [_container addSubview:inner];
  [self insertSubview:_container atIndex:0];
}
- (void)setHidden:(BOOL)h {
  if (h == self.hidden) return;
  [super setHidden:h];
  [UIApplication.sharedApplication simWindow:self visible:!h];
  if (!h) [self simInstallRoot];
  [NSNotificationCenter.defaultCenter postNotificationName:h ? UIWindowDidBecomeHiddenNotification : UIWindowDidBecomeVisibleNotification object:self];
}
- (void)setWindowLevel:(UIWindowLevel)l { _windowLevel = l; self.layer.zPosition = l; }
- (BOOL)isKeyWindow { return UIApplication.sharedApplication.keyWindow == self; }
- (BOOL)canBecomeKeyWindow { return YES; }
- (void)makeKeyWindow { if (self.canBecomeKeyWindow) [UIApplication.sharedApplication simMakeKey:self]; }
- (void)makeKeyAndVisible {
  // Pages that load while the window appears find it as the key window already. It is told after it appeared.
  if (self.canBecomeKeyWindow) UIApplication.sharedApplication.simNextKeyWindow = self;
  self.hidden = NO;
  UIApplication.sharedApplication.simNextKeyWindow = nil;
  [self makeKeyWindow];
}
- (void)endEditingForPresentation {
  UIResponder *f = UIApplication.sharedApplication.simFirstResponder;
  if ([f isKindOfClass:[UIView class]] && ((UIView *)f).window == self) [f resignFirstResponder];
}
- (void)becomeKeyWindow {}
- (void)resignKeyWindow {}

- (void)sendEvent:(UIEvent *)e {
  for (UITouch *t in e.allTouches) if (t.window == self && t.phase != UITouchPhaseStationary) [self simRoute:t event:e];
}
- (void)simRoute:(UITouch *)t event:(UIEvent *)e {
  NSSet *set = [NSSet setWithObject:t];
  if (t.phase == UITouchPhaseBegan) {
    t.view = [self hitTest:t.simLocation withEvent:e];
    NSMutableArray *gs = [NSMutableArray new];
    // A UIKit view inside SwiftUI isn't a subview of the views whose gesture recognizers are around it, and says where they start.
    for (UIView *v = t.view; v; v = objc_getAssociatedObject(v, sel_registerName("simTouchesAbove")) ?: v.superview) {
      if ([v isKindOfClass:[UIScrollView class]]) [(UIScrollView *)v simTouchDown];
      for (UIGestureRecognizer *g in v.gestureRecognizers) {
        id<UIGestureRecognizerDelegate> d = g.delegate;
        if (!g.enabled || ![g.allowedTouchTypes containsObject:@(t.type)]) continue;
        if (![g shouldReceiveEvent:e] || ([d respondsToSelector:@selector(gestureRecognizer:shouldReceiveEvent:)] && ![d gestureRecognizer:g shouldReceiveEvent:e])) continue;
        if ([d respondsToSelector:@selector(gestureRecognizer:shouldReceiveTouch:)] && ![d gestureRecognizer:g shouldReceiveTouch:t]) continue;
        [gs addObject:g];
      }
    }
    t.gestureRecognizers = gs;
  }
  for (UIGestureRecognizer *g in t.gestureRecognizers) [g simDeliver:t event:e];
  if (!t.simViewCancelled) {
    BOOL taken = NO;
    for (UIGestureRecognizer *g in t.gestureRecognizers)
      taken |= g.cancelsTouchesInView && [g.simTouches containsObject:t] && g.state != UIGestureRecognizerStatePossible &&
               g.state != UIGestureRecognizerStateFailed && g.state != UIGestureRecognizerStateCancelled &&
               !([t.view isKindOfClass:[UITextView class]] && [(UITextView *)t.view simTapsAlongWith:g]);
    if (taken && t.phase != UITouchPhaseBegan) {
      t.simViewCancelled = YES;
      UITouchPhase p = t.phase;
      t.phase = UITouchPhaseCancelled;
      [t.view touchesCancelled:set withEvent:e];
      t.phase = p;
    } else {
      switch (t.phase) {
        case UITouchPhaseBegan: [t.view touchesBegan:set withEvent:e]; break;
        case UITouchPhaseMoved: [t.view touchesMoved:set withEvent:e]; break;
        case UITouchPhaseEnded: [t.view touchesEnded:set withEvent:e]; break;
        case UITouchPhaseCancelled: [t.view touchesCancelled:set withEvent:e]; break;
        default: break;
      }
    }
  }
  if (t.phase == UITouchPhaseEnded || t.phase == UITouchPhaseCancelled) {
    for (UIGestureRecognizer *g in t.gestureRecognizers) [g simTouchGone:t];
    for (UIView *v = t.view; v; v = v.superview) if ([v isKindOfClass:[UIScrollView class]]) [(UIScrollView *)v simTouchUp];
  }
}
@end

#pragma mark Scenes

UISceneSessionRole const UIWindowSceneSessionRoleApplication = @"UIWindowSceneSessionRoleApplication", UIWindowSceneSessionRoleExternalDisplayNonInteractive = @"UIWindowSceneSessionRoleExternalDisplayNonInteractive",
    UIWindowSceneSessionRoleExternalDisplay = @"UIWindowSceneSessionRoleExternalDisplay";

@interface UISceneSession ()
@property(nonatomic) UISceneSessionRole role;
@property(nonatomic, copy) UISceneConfiguration *configuration;
@property(nonatomic) UIScene *scene;
@end
@implementation UISceneSession { NSString *_name; }
- (NSString *)persistentIdentifier {
  if (_name) return _name;
  NSString *key = @"SIMSceneSession";
  // A second window of the app gets a name of its own, which isn't kept.
  for (UISceneSession *s in UIApplication.sharedApplication.openSessions) if (s != self && s->_name) return _name = NSUUID.UUID.UUIDString;
  _name = [NSUserDefaults.standardUserDefaults stringForKey:key];
  if (!_name) { _name = NSUUID.UUID.UUIDString; [NSUserDefaults.standardUserDefaults setObject:_name forKey:key]; }
  return _name;
}
@end
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsURLKey = @"UIApplicationLaunchOptionsURLKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsSourceApplicationKey = @"UIApplicationLaunchOptionsSourceApplicationKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsAnnotationKey = @"UIApplicationLaunchOptionsAnnotationKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsRemoteNotificationKey = @"UIApplicationLaunchOptionsRemoteNotificationKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsLocalNotificationKey = @"UIApplicationLaunchOptionsLocalNotificationKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsLocationKey = @"UIApplicationLaunchOptionsLocationKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsUserActivityDictionaryKey = @"UIApplicationLaunchOptionsUserActivityDictionaryKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsUserActivityTypeKey = @"UIApplicationLaunchOptionsUserActivityTypeKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsBluetoothCentralsKey = @"UIApplicationLaunchOptionsBluetoothCentralsKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsBluetoothPeripheralsKey = @"UIApplicationLaunchOptionsBluetoothPeripheralsKey";
UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsShortcutItemKey = @"UIApplicationLaunchOptionsShortcutItemKey";
static int gRightToLeft = -1;  // not known yet
void SIMHostSetRightToLeft(BOOL r) { gRightToLeft = r; }
BOOL SIMAppIsRightToLeft(void) {
  if (gRightToLeft < 0) {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSString *l = [NSBundle.mainBundle.preferredLocalizations.firstObject componentsSeparatedByString:@"-"].firstObject;
    // The two arguments are Xcode's "right-to-left pseudolanguage".
    gRightToLeft = ([d boolForKey:@"AppleTextDirection"] && [d boolForKey:@"NSForceRightToLeftWritingDirection"])
        || [@[ @"ar", @"he", @"fa", @"ur", @"ps", @"yi", @"dv", @"ug", @"ckb" ] containsObject:l ?: @""];
  }
  return gRightToLeft;
}
@implementation UISceneSizeRestrictions
@end
@implementation UIWindowSceneWindowingControlStyle
+ (instancetype)automaticStyle { static id s; return s ?: (s = [self new]); }
+ (instancetype)unifiedStyle { static id s; return s ?: (s = [self new]); }
+ (instancetype)minimalStyle { static id s; return s ?: (s = [self new]); }
@end
@implementation UIApplication (UIRemoteNotifications)
- (BOOL)isRegisteredForRemoteNotifications { return NO; }
- (void)registerForRemoteNotifications {
  dispatch_async(dispatch_get_main_queue(), ^{
    id<UIApplicationDelegate> d = self.delegate;
    if ([d respondsToSelector:@selector(application:didFailToRegisterForRemoteNotificationsWithError:)])
      [d application:self didFailToRegisterForRemoteNotificationsWithError:[NSError errorWithDomain:NSCocoaErrorDomain code:3010 userInfo:@{NSLocalizedDescriptionKey : @"remote notifications are not supported in the simulator"}]];
  });
}
- (void)unregisterForRemoteNotifications {}
@end
@implementation UISceneConnectionOptions
- (NSSet *)URLContexts { return [NSSet set]; }
- (NSSet *)userActivities { return [NSSet set]; }
- (UIApplicationShortcutItem *)shortcutItem { return nil; }
- (NSString *)sourceApplication { return nil; }
- (NSString *)handoffUserActivityType { return nil; }
@end
static NSArray<NSDictionary *> *SceneEntries(UISceneSessionRole role) {
  NSDictionary *m = SIMInfo(@"UIApplicationSceneManifest");
  return m[@"UISceneConfigurations"][role ?: UIWindowSceneSessionRoleApplication];
}
@implementation UISceneConfiguration
+ (instancetype)configurationWithName:(NSString *)n sessionRole:(UISceneSessionRole)r { return [[self alloc] initWithName:n sessionRole:r]; }
- (instancetype)initWithName:(NSString *)n sessionRole:(UISceneSessionRole)r { 
  if ((self = [super init])) {
    _name = [n copy]; _role = r;
    // The rest comes from the entry of that name in Info.plist, if there is one.
    for (NSDictionary *d in SceneEntries(r)) {
      if (n && ![d[@"UISceneConfigurationName"] isEqual:n]) continue;
      if (!n) break;
      [self simRead:d];
      break;
    }
  }
  return self;
}
- (void)simRead:(NSDictionary *)d {
  if (d[@"UISceneClassName"]) _sceneClass = NSClassFromString(d[@"UISceneClassName"]);
  if (d[@"UISceneDelegateClassName"]) _delegateClass = NSClassFromString(d[@"UISceneDelegateClassName"]);
  if ([d[@"UISceneStoryboardFile"] length]) _storyboard = [UIStoryboard storyboardWithName:d[@"UISceneStoryboardFile"] bundle:nil];
}
- (id)copyWithZone:(NSZone *)z {
  UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:_name sessionRole:_role];
  c.sceneClass = _sceneClass; c.delegateClass = _delegateClass; c.storyboard = _storyboard;
  return c;
}
@end
@interface UIScene ()
@property(nonatomic, weak) UISceneSession *simSession;
@property(nonatomic) UISceneActivationState activationState;
@end
#define SCENE(n) NSNotificationName const UIScene##n##Notification = @"UIScene" #n "Notification";
SCENE(WillConnect) SCENE(DidDisconnect) SCENE(DidActivate) SCENE(WillDeactivate) SCENE(WillEnterForeground) SCENE(DidEnterBackground)
NSErrorDomain const UISceneErrorDomain = @"UISceneErrorDomain";
static void Tell(NSNotificationName n, UIScene *s) { [NSNotificationCenter.defaultCenter postNotificationName:n object:s]; }
@implementation UIWindowSceneGeometryPreferences
@end
@implementation UIWindowSceneGeometryPreferencesIOS
- (instancetype)init { return [self initWithInterfaceOrientations:UIInterfaceOrientationMaskAllButUpsideDown]; }
- (instancetype)initWithInterfaceOrientations:(UIInterfaceOrientationMask)o { if ((self = [super init])) _interfaceOrientations = o; return self; }
@end
@implementation UISceneWindowingBehaviors
- (instancetype)init { if ((self = [super init])) _closable = _miniaturizable = YES; return self; }
@end
@implementation UIWindowSceneGeometry { @package UIInterfaceOrientation _was; BOOL _locked; id<UICoordinateSpace> _space; }
- (BOOL)isInterfaceOrientationLocked { return _locked; }
- (id<UICoordinateSpace>)coordinateSpace { return _space ?: UIScreen.mainScreen.coordinateSpace; }
- (BOOL)isInteractivelyResizing { return NO; }
- (UIInterfaceOrientation)interfaceOrientation { return _was ?: gGeometryNow ?: SIMOrientation(); }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UISceneOpenExternalURLOptions
@end
@implementation UIScene
- (void)openURL:(NSURL *)u options:(UISceneOpenExternalURLOptions *)o completionHandler:(void (^)(BOOL))done {
  [UIApplication.sharedApplication openURL:u options:o.universalLinksOnly ? @{ UIApplicationOpenURLOptionUniversalLinksOnly : @YES } : @{} completionHandler:done];
}
- (NSString *)title { return _title ?: @""; }
- (NSString *)subtitle { return _subtitle ?: @""; }
- (UISceneSession *)session { return self.simSession; }
- (UIResponder *)nextResponder { return UIApplication.sharedApplication; }
@end
@implementation UIWindowScene
- (UISceneWindowingBehaviors *)windowingBehaviors {
  static char kBehaviors;
  UISceneWindowingBehaviors *b = objc_getAssociatedObject(self, &kBehaviors);
  if (!b) objc_setAssociatedObject(self, &kBehaviors, b = [UISceneWindowingBehaviors new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return b;
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {}
- (BOOL)isFullScreen { return YES; }
- (UIInterfaceOrientation)interfaceOrientation { return SIMSceneOrientation(); }
- (UIWindowSceneGeometry *)effectiveGeometry { UIWindowSceneGeometry *g = [UIWindowSceneGeometry new]; g->_was = SIMOrientation(); g->_space = self.coordinateSpace; g->_locked = self.keyWindow.rootViewController.prefersInterfaceOrientationLocked; return g; }
- (UITraitCollection *)traitCollection {
  UITraitCollection *t = self.screen.traitCollection;
  return SIMAnyOverrides ? [t simWith:SIMOverridesOf(self, NO).simValues] : t;
}
- (id<UICoordinateSpace>)coordinateSpace { return self.screen.coordinateSpace; }
- (void)requestGeometryUpdateWithPreferences:(UIWindowSceneGeometryPreferences *)p errorHandler:(void (^)(NSError *))failed {
  if (![p isKindOfClass:[UIWindowSceneGeometryPreferencesIOS class]]) return;
  UIInterfaceOrientationMask m = ((UIWindowSceneGeometryPreferencesIOS *)p).interfaceOrientations;
  if (m & (SIMOrientation() == UIInterfaceOrientationPortrait ? UIInterfaceOrientationMaskPortrait : UIInterfaceOrientationMaskLandscape)) return;
  if (SIMAskToTurnTo(m)) return;
  if (!failed) return;
  dispatch_async(dispatch_get_main_queue(), ^{ failed([NSError errorWithDomain:UISceneErrorDomain code:UISceneErrorCodeGeometryRequestDenied userInfo:@{NSLocalizedDescriptionKey : @"None of the requested orientations are supported by the view controller."}]); });
}
- (UIScreen *)screen { return UIScreen.mainScreen; }
- (NSArray *)windows {
  return [UIApplication.sharedApplication.windows filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"windowScene == %@", self]];
}
- (UIWindow *)keyWindow { UIWindow *k = UIApplication.sharedApplication.keyWindow; return k.windowScene == self ? k : nil; }
@end

#pragma mark Application

static UIApplication *gApp;

const UIBackgroundTaskIdentifier UIBackgroundTaskInvalid = 0;
#define NOTE(n) NSNotificationName const UIApplication##n = @"UIApplication" #n;
NOTE(DidFinishLaunchingNotification) NOTE(DidBecomeActiveNotification) NOTE(WillResignActiveNotification) NOTE(DidEnterBackgroundNotification)
NOTE(WillEnterForegroundNotification) NOTE(WillTerminateNotification) NOTE(DidReceiveMemoryWarningNotification) NOTE(SignificantTimeChangeNotification)
NOTE(UserDidTakeScreenshotNotification) NOTE(BackgroundRefreshStatusDidChangeNotification) NOTE(ProtectedDataWillBecomeUnavailable) NOTE(ProtectedDataDidBecomeAvailable)

static void Layout(void);
@interface _SIMShownWindow : NSObject { @package __weak UIWindow *window; }
@end
@implementation _SIMShownWindow
@end
@implementation UIApplication {
  NSUInteger _lastTask;
  NSMutableIndexSet *_tasks;  // begun and not ended
  NSTimeInterval _leftAt;
  NSMutableArray<_SIMShownWindow *> *_visible;
  __weak UIWindow *_key;  // one name for each __weak: clang leaves out the second of two pointers
  __weak UIWindow *_keyBefore;
  BOOL _hadKey;
  id _delegateOwner;
  NSArray *_mainNib;  // what the app's main XIB holds
  UISceneSession *_session;
  BOOL _ownScene;  // the app knows nothing of scenes: it still has one, without a delegate
  NSInteger _ignoring;
  NSHashTable<UITouch *> *_ignored;  // touches that began meanwhile, until they end
}
+ (UIApplication *)sharedApplication {
  if (gApp) return gApp;
  // Tests of a package run without an app, and a SwiftUI app's init runs before there is one. Apple's returns nil then, and Swift
  // code that calls it gets nothing back. Swift on Linux stops at that nil, so it gets an application that never starts.
  static UIApplication *standIn;
  if (!standIn) standIn = [UIApplication new];
  return standIn;
}
- (instancetype)init {
  if ((self = [super init])) {
    _visible = [NSMutableArray new];
    _applicationState = UIApplicationStateInactive;
    _simScreenLayer = [CALayer layer];
    _simScreenLayer.simFollowsViews = YES;
    _simScreenLayer.anchorPoint = CGPointZero;
    _simScreenLayer.bounds = SIMWindowBounds();
    _simScreenLayer.simIsScreenRoot = YES;
  }
  return self;
}
- (NSArray *)simWindows {
  NSMutableArray *a = [NSMutableArray new];
  for (_SIMShownWindow *s in _visible) { UIWindow *w = s->window; if (w) [a addObject:w]; }
  return a;
}
// The keyboard's window is the system's.
- (NSArray *)windows {
  NSMutableArray *a = [self.simWindows mutableCopy];
  if (SIMKeyboardWindow()) [a removeObjectIdenticalTo:SIMKeyboardWindow()];
  if (SIMBannerWindow()) [a removeObjectIdenticalTo:SIMBannerWindow()];
  if (SIMQuestionWindow()) [a removeObjectIdenticalTo:SIMQuestionWindow()];
  return a;
}
- (BOOL)supportsAlternateIcons { return YES; }
- (void)setAlternateIconName:(NSString *)n completionHandler:(void (^)(NSError *))h { _alternateIconName = [n copy]; if (h) dispatch_async(dispatch_get_main_queue(), ^{ h(nil); }); }
static NSError *OneScene(void) { return [NSError errorWithDomain:@"UISceneErrorDomain" code:0 userInfo:@{NSLocalizedDescriptionKey : @"This app has one scene"}]; }
- (void)requestSceneSessionActivation:(UISceneSession *)s userActivity:(id)a options:(UISceneActivationRequestOptions *)o errorHandler:(void (^)(NSError *))h {
  if (s && [self.openSessions containsObject:s]) return;  // already in front
  if (h) dispatch_async(dispatch_get_main_queue(), ^{ h(OneScene()); });
}
- (void)activateSceneSessionForRequest:(UISceneSessionActivationRequest *)r errorHandler:(void (^)(NSError *))h { [self requestSceneSessionActivation:r.session userActivity:r.userActivity options:r.options errorHandler:h]; }
- (void)requestSceneSessionDestruction:(UISceneSession *)s options:(UISceneDestructionRequestOptions *)o errorHandler:(void (^)(NSError *))h { if (h) dispatch_async(dispatch_get_main_queue(), ^{ h(OneScene()); }); }
- (void)requestSceneSessionRefresh:(UISceneSession *)s {}
- (NSSet *)openSessions { NSMutableSet *a = [NSMutableSet new]; for (UIScene *s in self.connectedScenes) if (s.session) [a addObject:s.session]; return a; }
- (void)beginReceivingRemoteControlEvents {}
- (void)endReceivingRemoteControlEvents {}
- (void)setMinimumBackgroundFetchInterval:(NSTimeInterval)i {}
- (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirection { return SIMAppIsRightToLeft() ? UIUserInterfaceLayoutDirectionRightToLeft : UIUserInterfaceLayoutDirectionLeftToRight; }
- (BOOL)isProtectedDataAvailable { return YES; }
- (UIBackgroundRefreshStatus)backgroundRefreshStatus { return UIBackgroundRefreshStatusAvailable; }
- (BOOL)supportsMultipleScenes { return NO; }
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithExpirationHandler:(void (^)(void))h { return [self beginBackgroundTaskWithName:nil expirationHandler:h]; }
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithName:(NSString *)n expirationHandler:(void (^)(void))h {
  @synchronized(self) { if (!_tasks) _tasks = [NSMutableIndexSet new]; [_tasks addIndex:++_lastTask]; return _lastTask; }
}
- (BOOL)simHasTasks { @synchronized(self) { return _tasks.count > 0; } }
- (void)endBackgroundTask:(UIBackgroundTaskIdentifier)i { @synchronized(self) { if (i && i != NSNotFound) [_tasks removeIndex:i]; } }
- (NSTimeInterval)backgroundTimeRemaining { return _applicationState == UIApplicationStateBackground ? MAX(0, 30 - (SIMNow() - _leftAt)) : DBL_MAX; }
- (UIWindow *)keyWindow { return _simNextKeyWindow ?: _key; }
- (NSSet *)connectedScenes { return _session.scene ? [NSSet setWithObject:_session.scene] : [NSSet set]; }
// In an app whose scene has a delegate, a window that was made without a scene stays off the screen.
- (BOOL)simLacksScene:(UIWindow *)w { return !w.windowScene && !_ownScene && _session.scene.delegate; }
- (void)simWindow:(UIWindow *)w visible:(BOOL)v {
  if (v) {
    if ([self simLacksScene:w]) return;
    for (_SIMShownWindow *s in _visible) if (s->window == w) return;
    _SIMShownWindow *shown = [_SIMShownWindow new];
    shown->window = w;
    [_visible addObject:shown];
    if (!w.windowScene) w.windowScene = self.simOwnScene;
    [_simScreenLayer addSublayer:w.layer];
  } else {
    [w.layer removeFromSuperlayer];
    [_visible filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(_SIMShownWindow *s, id b) { UIWindow *one = s->window; return one && one != w; }]];
    if (_key == w) [self simMakeKey:[self simNextKeyAfter:w]];
  }
}
// When the key window goes away, the one before it is key again, or else the frontmost of the app's ordinary windows.
- (UIWindow *)simNextKeyAfter:(UIWindow *)gone {
  UIWindow *best = nil;
  for (_SIMShownWindow *s in _visible) {
    UIWindow *w = s->window;
    if (!w || w == gone || w.hidden || !w.canBecomeKeyWindow) continue;
    if (w == _keyBefore) return w;
    if (w.windowLevel == UIWindowLevelNormal) best = w;
  }
  return best;
}
- (void)simFindKeyWindow { if (_hadKey && !_key) [self simMakeKey:[self simNextKeyAfter:nil]]; }
- (void)simMakeKey:(UIWindow *)w {
  if (_key == w || (w && [self simLacksScene:w])) return;
  UIWindow *old = _key;
  UIResponder *f = self.simFirstResponder;
  self.simTouched = nil;
  if (!w || w == self.simSetAside) self.simSetAside = nil;
  else if (old && [f isKindOfClass:[UIView class]] && ((UIView *)f).window == old) self.simSetAside = old;
  [old resignKeyWindow];
  if (old && old != w) _keyBefore = old;
  _key = w; _hadKey |= w != nil;
  if (old) [NSNotificationCenter.defaultCenter postNotificationName:UIWindowDidResignKeyNotification object:old];
  [w becomeKeyWindow];
  if (w) [NSNotificationCenter.defaultCenter postNotificationName:UIWindowDidBecomeKeyNotification object:w];
}
- (UIResponder *)nextResponder {
  id d = self.delegate;
  return [d isKindOfClass:[UIResponder class]] && d != self ? d : nil;
}
- (BOOL)isIgnoringInteractionEvents { return _ignoring > 0; }
- (void)beginIgnoringInteractionEvents { _ignoring++; }
- (void)endIgnoringInteractionEvents { if (_ignoring > 0) _ignoring--; }
- (void)sendEvent:(UIEvent *)e {
  NSMutableOrderedSet<UIWindow *> *ws = [NSMutableOrderedSet new];
  if (_ignoring > 0 && !_ignored) _ignored = [NSHashTable weakObjectsHashTable];
  for (UITouch *t in e.allTouches)
    if (t.phase == UITouchPhaseBegan) { self.simTouched = t.window; if (_ignoring > 0) [_ignored addObject:t]; else [_ignored removeObject:t]; }
  for (UITouch *t in e.allTouches) if (![_ignored containsObject:t]) if (t.window) [ws addObject:t.window];
  for (UIWindow *w in ws) [w sendEvent:e];
}
- (BOOL)sendAction:(SEL)a to:(id)t from:(id)s forEvent:(UIEvent *)e {
  if (!t) {
    t = [self.simFirstResponder targetForAction:a withSender:s];
    if (!t) t = [[s isKindOfClass:[UIResponder class]] ? s : self targetForAction:a withSender:s];
  }
  if (![t respondsToSelector:a]) {
    if (t) [t doesNotRecognizeSelector:a];
    return NO;
  }
  SIMPerform(t, a, s, e);
  return YES;
}

- (void)simLaunch:(id<UIApplicationDelegate>)d {
  SIMListenForBanners();
  // Apps from before storyboards name a XIB. Its owner is the app, and it holds the delegate and the window.
  NSString *nib = SIMInfo(@"NSMainNibFile");
  if (nib.length && !SIMInfo(@"UIMainStoryboardFile") && !SIMInfo(@"UIApplicationSceneManifest") && !gLaunched) {
    [self simMakeOwnScene];
    _mainNib = [[UINib nibWithNibName:nib bundle:nil] instantiateWithOwner:self options:nil];
    if (self.delegate && d == (id)self) d = self.delegate;  // a class named in UIApplicationMain counts more
  }
  _delegateOwner = d;
  self.delegate = d;
  BOOL asks = [d respondsToSelector:@selector(application:configurationForConnectingSceneSession:options:)];
  // A manifest that lists no configurations doesn't make an app one with scenes (TorchCoreMLDemo ships so, and its window comes from its storyboard).
  NSDictionary *listed = SIMInfo(@"UIApplicationSceneManifest")[@"UISceneConfigurations"];
  BOOL scenes = asks || listed.count;
  if (!scenes && !gLaunched && !_mainNib) [self simMakeOwnScene];
  NSString *main = scenes ? nil : SIMInfo(@"UIMainStoryboardFile");
  UIWindow *w = main.length ? [self simOpen:[UIStoryboard storyboardWithName:main bundle:nil] scene:nil for:d] : nil;
  if ([d respondsToSelector:@selector(application:willFinishLaunchingWithOptions:)]) [d application:self willFinishLaunchingWithOptions:nil];
  if ([d respondsToSelector:@selector(application:didFinishLaunchingWithOptions:)]) [d application:self didFinishLaunchingWithOptions:nil];
  else if ([d respondsToSelector:@selector(applicationDidFinishLaunching:)]) [d applicationDidFinishLaunching:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidFinishLaunchingNotification object:self];
  [w makeKeyAndVisible];
  // An app that starts with SwiftUI's App always has a scene, also without the key in its Info.plist.
  if (scenes || gLaunched) [self simConnectScene:d];
  if (gLaunched) {
    // SwiftUI's window goes behind those that the app's own scene delegate has shown by now.
    NSArray<_SIMShownWindow *> *own = [_visible copy];
    gLaunched(); gLaunched = nil;
    for (_SIMShownWindow *s in own) {
      if (![_visible containsObject:s]) continue;
      [_visible removeObject:s]; [_visible addObject:s];
      [_simScreenLayer addSublayer:s->window.layer];
    }
  }
  [self simSetActive:YES];
  // As at Apple, the first layout comes before anything that a timer or a queue does, and after the blocks that the run loop was given.
  void (*blocks)(void) = dlsym(RTLD_DEFAULT, "SIMCombineBeforeFirstLayout");
  if (blocks) blocks();
  Layout();
}
- (void)simSetActive:(BOOL)active {
  UIApplicationState state = active ? UIApplicationStateActive : UIApplicationStateInactive;
  if (_applicationState == state || _applicationState == UIApplicationStateBackground) return;  // a question that closes doesn't bring the app back
  id<UIApplicationDelegate> d = self.delegate;
  UIScene *s = _session.scene;
  if (active) {
    self.applicationState = state;
    if (s) {
      s.activationState = UISceneActivationStateForegroundActive;
      if ([s.delegate respondsToSelector:@selector(sceneDidBecomeActive:)]) [s.delegate sceneDidBecomeActive:s];
      Tell(UISceneDidActivateNotification, s);
    }
    if ((!s || _ownScene) && [d respondsToSelector:@selector(applicationDidBecomeActive:)]) {
      [d applicationDidBecomeActive:self];
    }
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:self];
    return;
  }
  if (s) {
    if ([s.delegate respondsToSelector:@selector(sceneWillResignActive:)]) [s.delegate sceneWillResignActive:s];
    Tell(UISceneWillDeactivateNotification, s);
    s.activationState = UISceneActivationStateForegroundInactive;
  }
  if ((!s || _ownScene) && [d respondsToSelector:@selector(applicationWillResignActive:)]) {
    [d applicationWillResignActive:self];
  }
  [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillResignActiveNotification object:self];
  self.applicationState = state;
}
- (void)simSetInBackground:(BOOL)away {
  if (away == (_applicationState == UIApplicationStateBackground)) return;
  id<UIApplicationDelegate> d = self.delegate;
  UIScene *s = _session.scene;
  if (away) {
    [self simSetActive:NO];
    _leftAt = SIMNow();
    self.applicationState = UIApplicationStateBackground;
    if (s) {
      s.activationState = UISceneActivationStateBackground;
      if ([s.delegate respondsToSelector:@selector(sceneDidEnterBackground:)]) [s.delegate sceneDidEnterBackground:s];
      Tell(UISceneDidEnterBackgroundNotification, s);
    }
    // An app without scenes of its own has one that UIKit made, and its delegate still hears everything.
    if ((!s || _ownScene) && [d respondsToSelector:@selector(applicationDidEnterBackground:)]) [d applicationDidEnterBackground:self];
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:self];
    return;
  }
  if (s) {
    if ([s.delegate respondsToSelector:@selector(sceneWillEnterForeground:)]) [s.delegate sceneWillEnterForeground:s];
    Tell(UISceneWillEnterForegroundNotification, s);
    s.activationState = UISceneActivationStateForegroundInactive;
  }
  if ((!s || _ownScene) && [d respondsToSelector:@selector(applicationWillEnterForeground:)]) [d applicationWillEnterForeground:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:self];
  self.applicationState = UIApplicationStateInactive;
  [self simSetActive:YES];
}
// A window with the storyboard's first screen, given to the delegate before it hears of the launch.
- (UIWindow *)simOpen:(UIStoryboard *)board scene:(UIWindowScene *)scene for:(id)delegate {
  // A window of the delegate's own class, which it has ready, comes first.
  UIWindow *ready = [delegate respondsToSelector:@selector(window)] ? [(id<UIApplicationDelegate>)delegate window] : nil;
  if (scene && ready.windowScene != scene) ready = nil;
  UIWindow *w = ready ?: scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:SIMWindowBounds()];
  w.rootViewController = [board instantiateInitialViewController];
  if (!ready && [delegate respondsToSelector:@selector(setWindow:)]) [delegate setWindow:w];
  return w;
}
- (UIWindowScene *)simOwnScene { return _ownScene ? (UIWindowScene *)_session.scene : nil; }
- (void)simMakeOwnScene {
  UISceneSession *session = [UISceneSession new];
  session.role = UIWindowSceneSessionRoleApplication;
  session.configuration = [UISceneConfiguration configurationWithName:nil sessionRole:session.role];
  UIScene *scene = [UIWindowScene new];
  scene.simSession = session;
  scene.activationState = UISceneActivationStateForegroundInactive;
  session.scene = scene;
  _session = session;
  _ownScene = YES;
  // Measured on iOS 18.0: both come before the delegate hears of the launch.
  Tell(UISceneWillConnectNotification, scene);
  Tell(UISceneWillEnterForegroundNotification, scene);
}
- (void)simConnectScene:(id<UIApplicationDelegate>)d {
  UISceneConnectionOptions *o = [UISceneConnectionOptions new];
  UISceneSession *session = [UISceneSession new];
  session.role = UIWindowSceneSessionRoleApplication;
  // What Info.plist says is there already while the app is asked.
  NSDictionary *first = SceneEntries(session.role).firstObject;
  session.configuration = [UISceneConfiguration configurationWithName:first[@"UISceneConfigurationName"] sessionRole:session.role];
  if (first && !session.configuration.name) [session.configuration simRead:first];  // An entry needs no name.
  if ([d respondsToSelector:@selector(application:configurationForConnectingSceneSession:options:)])
    session.configuration = [d application:self configurationForConnectingSceneSession:session options:o];
  UIScene *scene = [session.configuration.sceneClass ?: [UIWindowScene class] new];
  scene.simSession = session;
  scene.activationState = UISceneActivationStateForegroundInactive;
  session.scene = scene;
  _session = session;
  scene.delegate = [session.configuration.delegateClass new];
  UIStoryboard *board = session.configuration.storyboard;
  UIWindow *w = board ? [self simOpen:board scene:(UIWindowScene *)scene for:scene.delegate] : nil;
  if ([scene.delegate respondsToSelector:@selector(scene:willConnectToSession:options:)]) [scene.delegate scene:scene willConnectToSession:session options:o];
  Tell(UISceneWillConnectNotification, scene);
  if (w && w.hidden) [w makeKeyAndVisible];
  // Templates leave a window in the app's delegate, which iOS doesn't show beside the scene's own.
  for (UIWindow *one in self.simWindows) if ([self simLacksScene:one]) [self simWindow:one visible:NO];
  if ([scene.delegate respondsToSelector:@selector(sceneWillEnterForeground:)]) [scene.delegate sceneWillEnterForeground:scene];
  Tell(UISceneWillEnterForegroundNotification, scene);
}
@end

#pragma mark Host

static SrSurface *gSurface;
// Held while a frame of the surface begins, because another thread goes on with animations while the main one is busy.
static pthread_mutex_t gSurfaceLock = PTHREAD_MUTEX_INITIALIZER;
static BOOL gHasNewPixels;  // a started frame that the status bar hasn't looked at
static double gTime;
static NSMutableDictionary<NSNumber *, UITouch *> *gTouches;

void SIMHostSetDevice(SIMDevice d) { NSCAssert(!gApp, @"Set the device before launching");
  gDevice = gWhole = d;
  gSmall = !SIMOnPad() && SIMSystemVersion() < 26 && (SIMHostSmallWindow || LacksLaunchScreen());
  if (gSmall) gDevice = SmallWindow(d);
}
/// What is drawn: the app's layer, or one around it that also has the black and the system's bars.
static CALayer *DrawnLayer(void) {
  static CALayer *whole;
  CALayer *app = gApp.simScreenLayer;
  if (!gSmall) return app;
  if (!whole) {
    whole = [CALayer layer];
    whole.simFollowsViews = whole.simIsScreenRoot = YES;
    whole.anchorPoint = CGPointZero;
    app.masksToBounds = YES;
    app.cornerRadius = 4;  // about 5 points on the screen
    [whole addSublayer:app];
  }
  CGRect b = {CGPointZero, SIMWholeScreen()};
  CGAffineTransform t = FromSmall();
  if (!CGRectEqualToRect(whole.bounds, b) || !CGAffineTransformEqualToTransform(app.affineTransform, CGAffineTransformMakeScale(t.a, t.d))) {
    whole.bounds = b;
    app.affineTransform = CGAffineTransformMakeScale(t.a, t.d);
    app.position = CGPointMake(t.tx, t.ty);
  }
  return whole;
}

void (*SIMAskToTurn)(BOOL landscape);
static BOOL gHeldSideways, gHeldKnown;
BOOL SIMHeldSideways(void) { return gHeldKnown ? gHeldSideways : Sideways(gDevice); }

static void Layout(void) { SIMUpdateStaleProperties(); for (UIWindow *w in gApp.simWindows) { [w setNeedsLayout]; [w layoutIfNeeded]; } }

id SIMInfo(NSString *key) {
  NSBundle *b = NSBundle.mainBundle;
  return [b objectForInfoDictionaryKey:[key stringByAppendingString:SIMOnPad() ? @"~ipad" : @"~iphone"]] ?: [b objectForInfoDictionaryKey:key];
}

static UIInterfaceOrientationMask FromInfo(void) {
  NSArray *all = SIMInfo(@"UISupportedInterfaceOrientations");
  UIInterfaceOrientationMask m = 0;
  if ([all isKindOfClass:[NSArray class]]) for (NSString *o in all)
    m |= [o hasSuffix:@"LandscapeLeft"] ? UIInterfaceOrientationMaskLandscapeLeft : [o hasSuffix:@"LandscapeRight"] ? UIInterfaceOrientationMaskLandscapeRight
       : [o hasSuffix:@"UpsideDown"] ? UIInterfaceOrientationMaskPortraitUpsideDown : UIInterfaceOrientationMaskPortrait;
  return m ?: UIInterfaceOrientationMaskPortrait;
}
// Whether Info.plist names all four, or none. Only such an app can be beside others on an iPad.
BOOL SIMTurnsAllWays(void) { return !NSBundle.mainBundle.infoDictionary[@"UISupportedInterfaceOrientations"] || FromInfo() == UIInterfaceOrientationMaskAll; }
@implementation UIApplication (Orientations)
- (UIInterfaceOrientationMask)supportedInterfaceOrientationsForWindow:(UIWindow *)w {
  id<UIApplicationDelegate> d = self.delegate;
  return [d respondsToSelector:@selector(application:supportedInterfaceOrientationsForWindow:)] ? [d application:self supportedInterfaceOrientationsForWindow:w] : FromInfo();
}
@end
// What the app allows, by its delegate or Info.plist, and the screen in front.
static UIInterfaceOrientationMask Allowed(void) {
  UIWindow *w = gApp.keyWindow ?: gApp.windows.firstObject;
  UIInterfaceOrientationMask m = gApp ? [gApp supportedInterfaceOrientationsForWindow:w] : FromInfo();
  UIViewController *vc = w.rootViewController;
  while (vc.presentedViewController && !vc.presentedViewController.isBeingDismissed) {
    UIViewController *next = vc.presentedViewController;
    // Only a screen that covers everything decides.
    if (next.modalPresentationStyle != UIModalPresentationFullScreen && next.modalPresentationStyle != UIModalPresentationOverFullScreen) break;
    vc = next;
  }
  if (!vc) return m;
  if (!vc.shouldAutorotate) return m & 1 << SIMOrientation() ?: m;
  return m & vc.supportedInterfaceOrientations ?: m;
}
static void CollectResting(UIView *v, NSMutableArray<UIScrollView *> *found) {
  UIScrollView *s = [v isKindOfClass:[UIScrollView class]] ? (UIScrollView *)v : nil;
  if (s && s.contentOffset.y <= -s.adjustedContentInset.top - s.simTopSlack + 0.5) [found addObject:s];
  for (UIView *sub in v.subviews) CollectResting(sub, found);
}
static void Turn(SIMDevice d) {
  const SIMDevice held = d;
  if (gSmall) d = SmallWindow(d);
  if (d.width == gDevice.width && d.height == gDevice.height && CGSizeEqualToSize(Screen(d), Screen(gDevice))) return;
  UIInterfaceOrientation before = SIMOrientation(), after = Sideways(d) ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationPortrait;
  BOOL turns = before != after;  // or the app only gets more or less of the screen
  NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
  CGSize size = CGSizeMake(d.width, d.height);
  CGRect whole = SIMWindowBounds(), screen = UIScreen.mainScreen.bounds;
  UITraitCollection *traits = gApp.keyWindow.traitCollection;
  if (turns) [center postNotificationName:UIApplicationWillChangeStatusBarOrientationNotification object:gApp userInfo:@{UIApplicationStatusBarOrientationUserInfoKey : @(after)}];
  NSMutableArray<UIViewController *> *screens = [NSMutableArray new];
  for (UIWindow *w in gApp.simWindows) for (UIViewController *vc = w.rootViewController; vc; vc = vc.presentedViewController) [screens addObject:vc];
  SIMTransitionCoordinator *k = [SIMTransitionCoordinator beginIn:gApp.keyWindow from:nil to:nil animated:NO duration:0];
  if (turns) k.targetTransform = CGAffineTransformMakeRotation(after == UIInterfaceOrientationPortrait ? -M_PI_2 : M_PI_2);
  gSceneNext = after; gScreenNext = &d; gGeometryNow = SIMSystemVersion() >= 26 ? after : before;
  for (UIViewController *vc in screens) {
    if (vc.viewIfLoaded) {
      UITraitCollection *now = vc.view.traitCollection;
      const SIMDevice old = gDevice; gDevice = d;
      UITraitCollection *next = vc.view.traitCollection;
      gDevice = old;
      if (next.horizontalSizeClass != now.horizontalSizeClass || next.verticalSizeClass != now.verticalSizeClass) {
        if (vc.presentingViewController) [vc.presentationController willTransitionToTraitCollection:next withTransitionCoordinator:k];
        [vc willTransitionToTraitCollection:next withTransitionCoordinator:k];
      }
    }
    if (turns) [vc willRotateToInterfaceOrientation:after duration:0];
    if (vc.presentingViewController) [vc.presentationController viewWillTransitionToSize:size withTransitionCoordinator:k];
    [vc viewWillTransitionToSize:size withTransitionCoordinator:k];
  }
  // What rests at its top rests there afterwards too, also under a large title that was away.
  NSMutableArray<UIScrollView *> *resting = [NSMutableArray new];
  for (UIWindow *w in gApp.simWindows) CollectResting(w, resting);
  gDevice = d; gWhole = held; gSceneNext = 0; gScreenNext = NULL;
  pthread_mutex_lock(&gSurfaceLock);
  sr_drawing_wait();
  gHasNewPixels = NO;
  if (gSurface) { sr_release(gSurface); gSurface = NULL; }
  pthread_mutex_unlock(&gSurfaceLock);
  [UIView performWithoutAnimation:^{
    for (UIWindow *w in gApp.simWindows) SIMUnshrink(w.rootViewController);
    gApp.simScreenLayer.bounds = SIMWindowBounds();
    for (UIWindow *w in gApp.simWindows) if (CGRectEqualToRect(w.frame, whole) || CGRectEqualToRect(w.frame, screen)) w.frame = SIMWindowBounds();
    SIMSceneTraitsChanged();
    for (UIWindow *w in gApp.simWindows) { [w simUpdateTraits]; [w simSafeAreaChanged]; }
    if (SIMOnPad()) for (UIWindow *w in gApp.simWindows) SIMAdaptPresentations(w.rootViewController);
    for (UIViewController *vc in screens) if (turns) [vc willAnimateRotationToInterfaceOrientation:after duration:0];
    Layout();
    [k run];
    for (UIScrollView *s in resting) if (s.simTopSlack > 0) s.contentOffset = CGPointMake(s.contentOffset.x, -s.adjustedContentInset.top - s.simTopSlack);
    Layout();
  }];
  gGeometryNow = 0;
  if (turns) [center postNotificationName:UIApplicationDidChangeStatusBarOrientationNotification object:gApp userInfo:@{UIApplicationStatusBarOrientationUserInfoKey : @(before)}];
  for (UIScene *s in gApp.connectedScenes) if ([s isKindOfClass:[UIWindowScene class]] && [s.delegate respondsToSelector:@selector(windowScene:didUpdateCoordinateSpace:interfaceOrientation:traitCollection:)])
    [(id<UIWindowSceneDelegate>)s.delegate windowScene:(UIWindowScene *)s didUpdateCoordinateSpace:[[UIView alloc] initWithFrame:whole] interfaceOrientation:before traitCollection:traits];
  UIWindowSceneGeometry *old = [UIWindowSceneGeometry new];
  old->_was = before;
  for (UIScene *s in gApp.connectedScenes) if ([s isKindOfClass:[UIWindowScene class]] && [s.delegate respondsToSelector:@selector(windowScene:didUpdateEffectiveGeometry:)])
    [(id<UIWindowSceneDelegate>)s.delegate windowScene:(UIWindowScene *)s didUpdateEffectiveGeometry:old];
  for (UIViewController *vc in screens) if (turns) [vc didRotateFromInterfaceOrientation:before];
  [k end];
}
static BOOL Allows(UIInterfaceOrientationMask m, BOOL sideways) { return (m & (sideways ? UIInterfaceOrientationMaskLandscape : UIInterfaceOrientationMaskPortrait)) != 0; }
NSString *SIMHostTurn(SIMDevice d, BOOL byApp) {
  BOOL sideways = Sideways(d);
  if (!gHeldKnown) { gHeldSideways = Sideways(gDevice); gHeldKnown = YES; }
  if (byApp) { Turn(d); return nil; }
  BOOL changed = SIMHeldSideways() != sideways;
  gHeldSideways = sideways;
  if (changed && sideways != Sideways(gDevice) && Allows(Allowed(), sideways)) gSceneNext = sideways ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationPortrait;  // the page will follow
  if (changed && UIDevice.currentDevice.isGeneratingDeviceOrientationNotifications)
    [NSNotificationCenter.defaultCenter postNotificationName:UIDeviceOrientationDidChangeNotification object:UIDevice.currentDevice];
  gSceneNext = 0;
  if (!Allows(Allowed(), sideways)) return sideways ? @"this screen only runs upright, by UISupportedInterfaceOrientations in Info.plist or supportedInterfaceOrientations" : @"this screen only runs sideways, by UISupportedInterfaceOrientations in Info.plist or supportedInterfaceOrientations";
  Turn(d);
  return nil;
}
BOOL SIMAskToTurnTo(UIInterfaceOrientationMask m) {
  m &= Allowed();
  BOOL sideways = !Allows(m, NO);
  if (!SIMAskToTurn || !Allows(m, sideways)) return NO;
  SIMAskToTurn(sideways);
  return YES;
}
// After the front screen or what it allows has changed: turns to how the device is held, if that is allowed now.
void SIMTurnIfNeeded(void) {
  if (!SIMAskToTurn || !gApp) return;
  UIInterfaceOrientationMask m = Allowed();
  BOOL now = Sideways(gDevice), held = SIMHeldSideways(), wanted = Allows(m, held) ? held : Allows(m, now) ? now : !now;
  if (wanted != now) SIMAskToTurn(wanted);
}

void SIMHostSetDarkMode(BOOL dark) {
  // An app can ask for one look in its Info.plist, whatever the system uses.
  id look = SIMInfo(@"UIUserInterfaceStyle");
  if ([look isEqual:@"Dark"]) dark = YES;
  else if ([look isEqual:@"Light"]) dark = NO;
  gDark = dark;
  SIMSceneTraitsChanged();
  for (UIWindow *w in gApp.simWindows) [w simUpdateTraits];
}

// GNUstep's run loop doesn't serve libdispatch's main queue; libdispatch offers this to run loops that do.
extern void _dispatch_main_queue_callback_4CF(void *message);
// Called once a frame after layout, for the Swift side's observers of properties. What they change is laid out in the same frame.
static void (*gWatchers)(void);
void SIMSetWatchers(void (*f)(void)) { gWatchers = f; }
void SIMServeMainQueue(void) { @autoreleasepool { _dispatch_main_queue_callback_4CF(NULL); } }
void SIMFrame(void) {
  SIMServeMainQueue();
  SIMFrameWithoutMainQueue();
}
void SIMFrameWithoutMainQueue(void) {
  @autoreleasepool {
    double now = SIMNow();
    CALayer *root = DrawnLayer();
    SIMRunFrameClients(now);
    SIMUpdateKeyboard();
    Layout();
    if (gWatchers) { gWatchers(); Layout(); }
    SIMEndImplicitTransaction();
    SIMRunAfterLayout();
    Layout();
    SIMUpdateStatusBar(root);
    [root simDisplayTree];
    SIMRefreshLiveContents();
    sr_layer_tick(root.srLayer, now);
    SIMStartFreshAnimations();
  }
}
static BOOL gSwiftUIApp;
BOOL SIMAppIsSwiftUI(void) { return gSwiftUIApp; }
void SIMHostLaunchWith(id d, void (^f)(void)) { gSwiftUIApp = YES; gDelegate = d; gLaunched = [f copy]; }
void SIMStartApp(NSString *principal, NSString *delegate) {
  Class appClass = principal ? NSClassFromString(principal) : [UIApplication class];
  gApp = [appClass new];
  id d = gDelegate ?: delegate ? [NSClassFromString(delegate) new] : nil;
  if (delegate && !d) [NSException raise:NSInvalidArgumentException format:@"No app delegate class named %@", delegate];
  [gApp simLaunch:d ?: (id)gApp];
}
void SIMHostLaunch(NSString *delegate) {
  gTime = 1000;
  SIMSetClockOverride(gTime);
  SIMStartApp(nil, delegate);
  SIMFrame();
}
void SIMHostAdvance(NSTimeInterval seconds) {
  int n = MAX(1, (int)round(seconds * 60));
  SIMStartFreshAnimations();  // what was changed between two calls belongs to the time before
  for (int i = 0; i < n; i++) {
    gTime += 1 / 60.0;
    SIMSetClockOverride(gTime);
    @autoreleasepool { [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate distantPast]]; }
    SIMFrame();
  }
}
void SIMHostTouch(UITouchPhase phase, NSInteger ident, CGPoint p) { SIMSendTouch(phase, ident, p, SIMNow()); }
void SIMSendTouch(UITouchPhase phase, NSInteger ident, CGPoint p, NSTimeInterval now) {
  static double lastUp; static CGPoint lastPoint; static NSUInteger lastCount;
  if (!gTouches) gTouches = [NSMutableDictionary new];
  if (gSmall) p = CGPointApplyAffineTransform(p, CGAffineTransformInvert(FromSmall()));
  @autoreleasepool {
    UITouch *t = gTouches[@(ident)];
    if (phase == UITouchPhaseBegan) {
      t = [UITouch new];
      t.simPrevious = p;
      BOOL again = now - lastUp < 0.35 && hypot(p.x - lastPoint.x, p.y - lastPoint.y) < 45;
      t.tapCount = again ? lastCount + 1 : 1;
      // The one in front first: of two on the same level, that is the later one.
      for (UIWindow *w in [gApp.simWindows sortedArrayWithOptions:NSSortStable usingComparator:^(UIWindow *a, UIWindow *b) {
             return [@(a.windowLevel) compare:@(b.windowLevel)]; }].reverseObjectEnumerator)
        if ([w hitTest:p withEvent:nil]) { t.window = w; break; }
      gTouches[@(ident)] = t;
      [SIMEditMenu touchBeganAt:p];
    } else if (!t) {
      return;
    } else {
      t.simPrevious = t.simLocation;
    }
    t.simLocation = p; t.phase = phase; t.timestamp = now;
    UIEvent *e = [UIEvent new];
    e.timestamp = now;
    e.allTouches = [NSSet setWithArray:gTouches.allValues];
    for (UITouch *o in e.allTouches) if (o != t) o.phase = UITouchPhaseStationary;
    [gApp sendEvent:e];
    if (phase == UITouchPhaseEnded || phase == UITouchPhaseCancelled) {
      lastUp = now; lastPoint = p; lastCount = t.tapCount;
      [gTouches removeObjectForKey:@(ident)];
    }
  }
}
void SIMHostTap(CGPoint p) {
  SIMHostTouch(UITouchPhaseBegan, 0, p);
  SIMHostAdvance(0.05);
  SIMHostTouch(UITouchPhaseEnded, 0, p);
  SIMHostAdvance(0);
}
void SIMHostSwipe(CGPoint a, CGPoint b, NSTimeInterval d) {
  int n = MAX(2, (int)round(d * 60));
  SIMHostTouch(UITouchPhaseBegan, 0, a);
  for (int i = 1; i <= n; i++) {
    SIMHostAdvance(0);
    SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(a.x + (b.x - a.x) * i / n, a.y + (b.y - a.y) * i / n));
  }
  SIMHostTouch(UITouchPhaseEnded, 0, b);
  SIMHostAdvance(0);
}
SrSurface *SIMScreenSurface(void) {
  if (!gSurface) gSurface = sr_surface_create(gWhole.width, gWhole.height, gWhole.scale);
  return gSurface;
}
BOOL SIMRender(void) {
  SIMScreenSurface();
  CALayer *root = DrawnLayer();
  BOOL drew = sr_surface_render(gSurface, root.srLayer, SIMNow(), sr_rgba(0, 0, 0, 1));
  int64_t row = 0;
  if (!drew || !SIMStatusBarFollows(sr_surface_pixels(gSurface, &row), row)) return drew;
  [root simDisplayTree];
  sr_surface_render(gSurface, root.srLayer, SIMNow(), sr_rgba(0, 0, 0, 1));
  return YES;
}
_Atomic BOOL SIMDrawingFrame;
BOOL SIMRenderStart(void *(*memory)(int32_t width, int32_t height), SrDone done, void *user) {
  pthread_mutex_lock(&gSurfaceLock);
  const BOOL fresh = !gSurface;
  SrSurface *s = SIMScreenSurface();
  if (fresh) sr_surface_carry_on(s, 0, NULL, NULL);  // from now on the surface keeps what it needs for that
  CALayer *root = DrawnLayer();
  sr_drawing_wait();
  // The status bar follows the page of the frame before, because this one isn't drawn yet. It also looks at the last frame before
  // things rest, since the host asks again after each one. If the bar itself ever made it change back and forth, that ends here.
  static int again;
  if (gHasNewPixels) {
    gHasNewPixels = NO;
    int64_t row = 0;
    const void *pixels = sr_surface_pixels(s, &row);
    if (again >= 3) again = 0;
    else if (SIMStatusBarFollows(pixels, row)) { again++; [root simDisplayTree]; }
    else again = 0;
  }
  int32_t width = sr_surface_pixel_width(s);
  SIMDrawingFrame = YES;
  sr_surface_set_pixels(s, memory(width, sr_surface_pixel_height(s)), (int64_t)width * 4);
  gHasNewPixels = sr_surface_render_start(s, root.srLayer, SIMNow(), sr_rgba(0, 0, 0, 1), done, user);
  if (!gHasNewPixels) SIMDrawingFrame = NO;  // still with the lock, or it could be the next frame's
  pthread_mutex_unlock(&gSurfaceLock);
  return gHasNewPixels;
}
int SIMRenderCarryOn(BOOL (*ready)(void), void *(*memory)(int32_t width, int32_t height), SrDone done, void *user) {
  pthread_mutex_lock(&gSurfaceLock);
  int drew = -1;
  if (gSurface && ready()) {
    int32_t width = sr_surface_pixel_width(gSurface);
    SIMDrawingFrame = YES;
    sr_surface_set_pixels(gSurface, memory(width, sr_surface_pixel_height(gSurface)), (int64_t)width * 4);
    drew = sr_surface_carry_on(gSurface, SIMNow(), done, user);
    if (drew <= 0) SIMDrawingFrame = NO;
  }
  pthread_mutex_unlock(&gSurfaceLock);
  return drew;
}
// SwiftUI's view takes typed text all the time, but wants it only while one of its fields has the focus.
static BOOL SIMTyping(id f) { return [f conformsToProtocol:@protocol(UIKeyInput)] && !([f respondsToSelector:@selector(simPressKeyNamed:)] && ![f simWantsKeyboard]); }
void SIMHostType(NSString *text) {
  if ([gApp.simFirstResponder conformsToProtocol:@protocol(UIKeyInput)]) SIMHostSetHardwareKeyboard(YES);
  // One character at a time, so that delegates see each change.
  for (NSUInteger i = 0; i < text.length;) {
    NSRange r = [text rangeOfComposedCharacterSequenceAtIndex:i];
    NSString *c = [text substringWithRange:r];
    id f = gApp.simFirstResponder;
    i = NSMaxRange(r);
    if (!SIMTyping(f) && (SIMPressKey(c, 0) || SIMPressSwiftUIKey([c isEqualToString:@"\n"] ? @"return" : c, 0))) continue;
    if (!SIMSendPress([c isEqualToString:@"\n"] ? @"return" : c, 0)) continue;
    f = gApp.simFirstResponder;
    if ([c isEqualToString:@"\n"] && [f respondsToSelector:@selector(simKey:)]) [f simKey:@"return"];
    else if ([f respondsToSelector:@selector(simKey:)]) [f simType:c];
    else if ([f conformsToProtocol:@protocol(UIKeyInput)]) [f insertText:c];
  }
}
// "cmd+shift+z" is z with two modifier keys.
static NSString *SplitKey(NSString *k, UIKeyModifierFlags *flags) {
  NSDictionary *names = @{@"cmd" : @(UIKeyModifierCommand), @"command" : @(UIKeyModifierCommand), @"shift" : @(UIKeyModifierShift), @"ctrl" : @(UIKeyModifierControl), @"control" : @(UIKeyModifierControl),
                          @"alt" : @(UIKeyModifierAlternate), @"option" : @(UIKeyModifierAlternate)};
  for (;;) {
    NSRange r = [k rangeOfString:@"+"];
    NSNumber *flag = r.length && r.location && NSMaxRange(r) < k.length ? names[[k substringToIndex:r.location].lowercaseString] : nil;
    if (!flag) return k;
    *flags |= flag.integerValue;
    k = [k substringFromIndex:NSMaxRange(r)];
  }
}
// What a text or the undo manager does with a key and Command, when the app has no command for it.
static BOOL StandardCommand(NSString *k, UIKeyModifierFlags flags) {
  k = k.lowercaseString;
  if (!(flags & UIKeyModifierCommand)) return NO;
  UIResponder *f = gApp.simFirstResponder ?: gApp.keyWindow.rootViewController;
  if ([k isEqualToString:@"z"]) return SIMUndo(f, flags & UIKeyModifierShift ? SIMUndoAgain : SIMUndoBack, nil, nil);
  NSString *edit = @{@"a" : @"selectAll:", @"c" : @"copy:", @"x" : @"cut:", @"v" : @"paste:"}[k];
  if (!edit || flags != UIKeyModifierCommand) return NO;
  if ([gApp sendAction:NSSelectorFromString(edit) to:nil from:nil forEvent:nil]) return YES;
  for (UIResponder *r = [k isEqualToString:@"v"] ? f : nil; r; r = r.nextResponder) if (SIMPasteItems(r, YES)) return YES;
  return NO;
}
void SIMHostSetInBackground(BOOL away) {
  if (away) for (NSNumber *n in gTouches.allKeys) SIMSendTouch(UITouchPhaseCancelled, n.integerValue, CGPointApplyAffineTransform([gTouches[n] locationInView:nil], FromSmall()), SIMNow());
  [gApp simSetInBackground:away];
}
void SIMHostLeave(void) {
  if (!gApp) return;
  SIMHostSetInBackground(YES);
  // What the app began before or just now may end, but not for long.
  double until = NSDate.timeIntervalSinceReferenceDate + 1;
  do [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
  while (!usleep(1000) && gApp.simHasTasks && NSDate.timeIntervalSinceReferenceDate < until);
  [NSUserDefaults.standardUserDefaults synchronize];
  void (*save)(void) = dlsym(RTLD_DEFAULT, "sim_save_defaults");  // Swift apps have UserDefaults of their own
  if (save) save();
}
@interface SIMShakeEvent : UIEvent
@end
@implementation SIMShakeEvent
- (UIEventType)type { return UIEventTypeMotion; }
- (UIEventSubtype)subtype { return UIEventSubtypeMotionShake; }
@end
static void Shake(void) {
  UIResponder *to = gApp.simFirstResponder ?: gApp.keyWindow;
  UIEvent *e = [SIMShakeEvent new];
  [to motionBegan:UIEventSubtypeMotionShake withEvent:e];
  [to motionEnded:UIEventSubtypeMotionShake withEvent:e];
}
static void BackgroundTaskDone(const char *name) { fprintf(stderr, "[tapsim] Background task %s has finished\n", name); }
/// Starts a task that the app scheduled, as the system would at a time of its own. A SwiftUI scene or a registered handler takes it.
static void StartBackgroundTask(const char *name) {
  bool (*scene)(const char *, void (*)(const char *)) = dlsym(RTLD_DEFAULT, "tapsim_background_task_scene");
  bool (*scheduler)(const char *, bool) = dlsym(RTLD_DEFAULT, "tapsim_background_task");
  bool taken = scene && scene(name, BackgroundTaskDone);
  if (scheduler) taken = scheduler(name, taken) || taken;
  fprintf(stderr, taken ? "[tapsim] Background task %s starts\n" : "[tapsim] The app has no handler for the background task %s\n", name);
}
void SIMHostKey(NSString *k) {
  if ([k hasPrefix:@"background-task:"]) { StartBackgroundTask([k substringFromIndex:16].UTF8String); return; }
  if ([k isEqualToString:@"background"]) { SIMHostSetInBackground(YES); return; }
  if ([k isEqualToString:@"foreground"]) { SIMHostSetInBackground(NO); return; }
  if ([k isEqualToString:@"keyboard"]) { SIMToggleKeyboard(); return; }
  if ([k isEqualToString:@"shake"]) { Shake(); return; }
  UIKeyModifierFlags flags = 0;
  k = SplitKey(k, &flags);
  id f = gApp.simFirstResponder;
  BOOL typing = [f conformsToProtocol:@protocol(UIKeyInput)];
  if (typing) SIMHostSetHardwareKeyboard(YES);
  if ((!typing || flags) && SIMPressKey(k, flags)) return;
  // A text in UIKit keeps the arrows, and Command with A, C, V, X and Z.
  BOOL isSwiftUI = [f respondsToSelector:@selector(simPressKeyNamed:)], edits = k.length == 1 && [@"acvxz" containsString:k.lowercaseString];
  if ((!SIMTyping(f) || (isSwiftUI && k.length > 1) || (flags & ~UIKeyModifierShift && (isSwiftUI || !edits))) && SIMPressSwiftUIKey(k, flags)) return;
  if (!SIMSendPress(k, flags) || StandardCommand(k, flags) || flags & (UIKeyModifierCommand | UIKeyModifierControl)) return;
  f = gApp.simFirstResponder;
  if (k.length == 1 && typing) { [f respondsToSelector:@selector(simKey:)] ? [f simType:flags & UIKeyModifierShift ? k.uppercaseString : k] : [f insertText:flags & UIKeyModifierShift ? k.uppercaseString : k]; return; }
  if ([f respondsToSelector:@selector(simKey:)]) [f simKey:k];
  else if ([f conformsToProtocol:@protocol(UIKeyInput)]) { if ([k isEqualToString:@"delete"]) [f deleteBackward]; if ([k isEqualToString:@"return"]) [f insertText:@"\n"]; }
}
BOOL SIMHostWritePNG(NSString *path) { SIMRender(); return sr_surface_write_png(gSurface, path.fileSystemRepresentation); }

static BOOL gFull;
// Tests compare the edges of neighbours. Multiples of 1/1024 add up without an error.
static CGFloat Exact(CGFloat v) { return round(v * 1024) / 1024; }
static NSNumber *Rounded(CGFloat v) { return @(gFull ? Exact(v) : round(v * 1000) / 1000); }
// Apple's trees list siblings by where they are: rows from the top, then left
// to right. Tops up to about 10 points apart count as one row.
static BOOL Before(CGRect a, CGRect b) {
  CGFloat dy = a.origin.y - b.origin.y;
  return fabs(dy) > 10 ? dy < 0 : a.origin.x < b.origin.x;
}
// What UI tests see beyond the shared format: see PROTOCOL.md in viewer/. Only apps that a UI test started write it.
__attribute__((constructor)) static void AskFull(void) { const char *e = getenv("SIM_TEST_TREE"); gFull = e && *e == '1'; }
static NSString *TypeOf(UIView *v) {
  static NSArray<NSArray *> *types;  // the first that fits
  if (!types) types = @[
    @[ @"UITextEffectsWindow", @"window" ], @[ @"UIWindow", @"window" ], @[ @"_UIAlertControllerView", @"alert" ], @[ @"_UIKBKeyboard", @"keyboard" ],
    @[ @"UINavigationBar", @"navigationBar" ], @[ @"UITabBar", @"tabBar" ], @[ @"UIToolbar", @"toolbar" ],
    @[ @"UITableViewCell", @"cell" ], @[ @"UICollectionViewCell", @"cell" ], @[ @"UITableView", @"table" ], @[ @"UICollectionView", @"collectionView" ],
    @[ @"UISearchTextField", @"searchField" ], @[ @"UITextField", @"textField" ], @[ @"UITextView", @"textView" ], @[ @"UISwitch", @"switch" ],
    @[ @"UISegmentedControl", @"segmentedControl" ], @[ @"UIStepper", @"stepper" ], @[ @"UISlider", @"slider" ], @[ @"UIPageControl", @"pageIndicator" ],
    @[ @"UIActivityIndicatorView", @"activityIndicator" ], @[ @"UIProgressView", @"progressIndicator" ], @[ @"_UIPickerColumn", @"pickerWheel" ], @[ @"UIDatePicker", @"datePicker" ],
    @[ @"UIPickerView", @"picker" ], @[ @"_UIPopoverView", @"popover" ], @[ @"WKWebView", @"webView" ], @[ @"MKMapView", @"map" ], @[ @"UIColorWell", @"colorWell" ],
    @[ @"UIScrollView", @"scrollView" ],
  ];
  for (NSArray *t in types) {
    Class c = NSClassFromString(t[0]);
    if (c && [v isKindOfClass:c]) return t[1];
  }
  return nil;
}
// Whether a finger on the element would reach it, or something that it is a part of.
static BOOL Reaches(UIView *v, UIWindow *w, CGRect f) {
  for (UIView *p = v.superview; p && p != w; p = p.superview) if (p.clipsToBounds) f = CGRectIntersection(f, [p convertRect:p.bounds toView:w]);
  f = CGRectIntersection(f, w.bounds);
  if (CGRectIsNull(f) || CGRectIsEmpty(f)) return NO;
  CGPoint p = CGPointMake(CGRectGetMidX(f), CGRectGetMidY(f));
  UIView *hit = nil;
  for (UIWindow *one in [gApp.simWindows sortedArrayWithOptions:NSSortStable usingComparator:^(UIWindow *a, UIWindow *b) { return a.windowLevel < b.windowLevel ? NSOrderedAscending : a.windowLevel > b.windowLevel ? NSOrderedDescending : NSOrderedSame; }].reverseObjectEnumerator)
    if ((hit = [one hitTest:[one convertPoint:p fromWindow:w] withEvent:nil])) break;
  return hit && ([hit isDescendantOfView:v] || [v isDescendantOfView:hit]);
}
static void AddDetails(NSMutableDictionary *d, UIView *v, UIWindow *w, CGRect f) {
  NSString *type = TypeOf(v), *said = v.simTestDetails;
  if (type) d[@"type"] = type;
  BOOL field = [v isKindOfClass:[UITextField class]];
  if (field && ((UITextField *)v).secureTextEntry) d[@"type"] = @"secureTextField";
  if ([v isKindOfClass:NSClassFromString(@"_UIAlertControllerView")]) {
    UIResponder *owner = v.nextResponder;
    if ([owner isKindOfClass:[UIAlertController class]] && ((UIAlertController *)owner).preferredStyle == UIAlertControllerStyleActionSheet) d[@"type"] = @"sheet";
  }
  if ([w isKindOfClass:NSClassFromString(@"_UIQuestionWindow")]) d[@"system"] = @YES;  // asked by the system, not by the app
  if (field && ((UITextField *)v).placeholder) d[@"placeholder"] = ((UITextField *)v).placeholder;
  if (v == (id)gApp.simFirstResponder) d[@"focused"] = @YES;
  BOOL selected = (v.accessibilityTraits & UIAccessibilityTraitSelected) != 0;
  if ([v isKindOfClass:[UITableViewCell class]]) selected |= ((UITableViewCell *)v).selected;
  else if ([v isKindOfClass:[UICollectionViewCell class]]) selected |= ((UICollectionViewCell *)v).selected;
  else if ([v isKindOfClass:[UIControl class]]) selected |= ((UIControl *)v).selected;
  if (selected) d[@"selected"] = @YES;
  if (v.accessibilityTraits & UIAccessibilityTraitNotEnabled) d[@"enabled"] = @NO;
  if (d[@"label"] == NSNull.null && v.accessibilityLabel) d[@"label"] = v.accessibilityLabel;  // it has parts of its own too
  if (!Reaches(v, w, f)) d[@"hittable"] = @NO;
  // The rest is what Apple's simulator was seen to report to tests.
  if ([v isKindOfClass:[UISlider class]] && [d[@"value"] isEqual:[NSString stringWithFormat:@"%g", ((UISlider *)v).value]]) {
    UISlider *s = (id)v;
    float room = s.maximumValue - s.minimumValue;
    d[@"value"] = [NSString stringWithFormat:@"%d%%", room > 0 ? (int)roundf((s.value - s.minimumValue) / room * 100) : 0];
  } else if ([v isKindOfClass:[UIActivityIndicatorView class]]) {
    BOOL turns = ((UIActivityIndicatorView *)v).animating;
    if (!v.accessibilityLabel) d[@"label"] = turns ? @"In progress" : @"Progress halted";
    if (!v.accessibilityValue) d[@"value"] = turns ? @"1" : @"0";
  } else if ([v isKindOfClass:[UITabBar class]]) d[@"label"] = v.accessibilityLabel;
  else if ([v isKindOfClass:[UINavigationBar class]]) {
    // Without a title it goes by the class of the page: "MyApp.StartView" for a StartViewController.
    UIResponder *n = v;
    while (n && ![n isKindOfClass:[UINavigationController class]]) n = n.nextResponder;
    if (![d[@"identifier"] isKindOfClass:[NSString class]] || ![d[@"identifier"] length]) {
      UIViewController *top = ((UINavigationController *)n).topViewController;
      NSString *name = top ? NSStringFromClass(top.class) : @"UINavigationBar";
      d[@"identifier"] = [name hasSuffix:@"Controller"] ? [name substringToIndex:name.length - 10] : name;
    }
  }
  else if ([v isKindOfClass:[UILabel class]] && v.userInteractionEnabled) {
    for (UIGestureRecognizer *g in v.gestureRecognizers) if (g.enabled && [g isKindOfClass:[UITapGestureRecognizer class]]) d[@"type"] = @"button";
  } else if ([v.superview isKindOfClass:[UITableViewCell class]] && [v.accessibilityLabel isEqual:@"chevron"]) d[@"enabled"] = @NO;
  if (said) {
    NSDictionary *more = [NSJSONSerialization JSONObjectWithData:[said dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
    if ([more isKindOfClass:[NSDictionary class]]) [d addEntriesFromDictionary:more];
  }
}
static NSDictionary *Element(UIView *v, UIWindow *w);
// An element that is not in a window, moved to where it would be.
static NSDictionary *Moved(NSDictionary *d, CGPoint by) {
  NSMutableDictionary *m = [d mutableCopy];
  NSArray<NSNumber *> *f = d[@"frame"];
  m[@"frame"] = @[ Rounded(f[0].doubleValue + by.x), Rounded(f[1].doubleValue + by.y), f[2], f[3] ];
  m[@"hittable"] = @NO;
  [m removeObjectForKey:@"activationPoint"];
  NSMutableArray *kids = [NSMutableArray new];
  for (NSDictionary *k in d[@"children"]) [kids addObject:Moved(k, by)];
  m[@"children"] = kids;
  return m;
}
// Tests see all rows of a table, not only the ones on the screen. (A collection view tells only of the cells it has.)
static void AddRows(NSMutableArray *kids, UITableView *t, UIWindow *w) {
  NSUInteger before = kids.count;
  [t simEachRowElsewhere:^(UITableViewCell *c, CGRect row) {
    CGPoint o = [t convertPoint:row.origin toView:w];
    [kids addObject:Moved(Element(c, (UIWindow *)c), o)];
  }];
  if (kids.count == before) return;
  [kids sortWithOptions:NSSortStable usingComparator:^(NSDictionary *a, NSDictionary *b) {
    CGFloat d = [a[@"frame"][1] doubleValue] - [b[@"frame"][1] doubleValue];
    return fabs(d) < 1 ? NSOrderedSame : d < 0 ? NSOrderedAscending : NSOrderedDescending;
  }];
}
// The frontmost view that keeps fingers from all behind it.
static UIView *Blocker(UIView *v) {
  if (v.hidden || v.alpha < 0.01) return nil;
  for (UIView *s in v.subviews.reverseObjectEnumerator) { UIView *b = Blocker(s); if (b) return b; }
  return v.simBlocksBehind ? v : nil;
}
static NSHashTable<UIView *> *gCovered;  // while the viewer's tree is made: the topmost views behind that one
static NSHashTable<UIView *> *Covered(void) {
  NSArray<UIWindow *> *all = gApp.simWindows;
  UIView *b = nil;
  NSInteger i = (NSInteger)all.count;
  while (!b && --i >= 0) b = Blocker(all[(NSUInteger)i]);
  if (!b) return nil;
  NSHashTable *covered = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
  CGRect area = CGRectInset([b convertRect:b.bounds toView:nil], -1, -1), screen = SIMWindowBounds();
  void (^add)(UIView *) = ^(UIView *v) {
    CGRect r = CGRectIntersection([v convertRect:v.bounds toView:nil], screen);
    if (CGRectIsEmpty(r) || CGRectContainsRect(area, r)) [covered addObject:v];
  };
  for (UIView *v = b; v.superview; v = v.superview)
    for (UIView *s in v.superview.subviews) { if (s == v) break; add(s); }
  while (--i >= 0) add(all[(NSUInteger)i]);
  return covered;
}
// Elements that aren't views, as charts and labels with links offer them for what they draw themselves.
static void AddOffered(NSMutableArray *kids, UIView *v, UIWindow *w) {
  NSInteger count = MIN(v.accessibilityElementCount, 500);
  if (count <= 0 || count == NSNotFound) return;
  id none = NSNull.null;
  for (NSInteger i = 0; i < count; i++) {
    NSObject *e = [v accessibilityElementAtIndex:i];
    if (!e || [e isKindOfClass:[UIView class]] || !e.isAccessibilityElement) continue;
    UIAccessibilityTraits t = e.accessibilityTraits;
    CGRect f = [w convertRect:e.accessibilityFrame fromView:nil];
    NSMutableDictionary *d = [@{
      @"role" : t & UIAccessibilityTraitHeader ? @"heading" : t & UIAccessibilityTraitLink ? @"link" : t & UIAccessibilityTraitButton ? @"button" : t & UIAccessibilityTraitImage ? @"image"
              : t & UIAccessibilityTraitAdjustable ? @"slider" : t & UIAccessibilityTraitStaticText ? @"staticText" : @"genericElement",
      @"label" : e.accessibilityLabel ?: none, @"value" : e.accessibilityValue ?: none,
      @"identifier" : ([e respondsToSelector:@selector(accessibilityIdentifier)] ? [(id)e accessibilityIdentifier] : nil) ?: none,
      @"frame" : @[ Rounded(f.origin.x), Rounded(f.origin.y), Rounded(f.size.width), Rounded(f.size.height) ], @"children" : @[],
    } mutableCopy];
    if (t & UIAccessibilityTraitNotEnabled) d[@"enabled"] = @NO;
    if (gFull && t & UIAccessibilityTraitSelected) d[@"selected"] = @YES;
    [kids addObject:d];
  }
}
static NSDictionary *Element(UIView *v, UIWindow *w) {
  NSMutableArray *kids = [NSMutableArray new];
  // An element speaks for what is inside it, except that a control's parts stay visible.
  NSMutableArray<UIView *> *shown = [NSMutableArray new];
  NSArray<UIView *> *fixed = v.simAccessibilityChildren;  // views that give their own order
  // A row that the app itself made one element speaks for all that is in it.
  if (!gFull && SIMSpeaks(v, NO) && ([v isKindOfClass:[UITableViewCell class]] || [v isKindOfClass:[UICollectionViewCell class]])) fixed = @[];
  for (UIView *s in fixed) if (!s.hidden && s.alpha >= 0.01) [shown addObject:s];
  // A test looks for the texts in a row, though a screen reader reads the row as one.
  BOOL row = gFull && ([v isKindOfClass:[UITableViewCell class]] || [v isKindOfClass:[UICollectionViewCell class]]);
  if (!fixed && (row || !v.isAccessibilityElement || [v isKindOfClass:[UIControl class]]))
    for (UIView *s in v.subviews) if (!s.hidden && s.alpha >= 0.01) {
      CGRect r = [s convertRect:s.bounds toView:w];
      NSUInteger i = shown.count;
      while (i > 0 && Before(r, [shown[i - 1] convertRect:shown[i - 1].bounds toView:w])) i--;
      [shown insertObject:s atIndex:i];
    }
  // The title under a tab's picture is the tab's own label, and no text for tests.
  BOOL tab = gFull && [v isKindOfClass:NSClassFromString(@"_UITabBarButton")];
  for (UIView *s in shown) if (!tab || ![s isKindOfClass:[UILabel class]]) [kids addObject:Element(s, w)];
  if (gFull && [v isKindOfClass:[UITableView class]]) AddRows(kids, (UITableView *)v, w);
  if (!fixed && !v.isAccessibilityElement) AddOffered(kids, v, w);
  CGRect f = [v convertRect:v.simAccessibilityRect toView:w];
  if (gFull) f = CGRectMake(Exact(CGRectGetMinX(f)), Exact(CGRectGetMinY(f)), Exact(CGRectGetMaxX(f)) - Exact(CGRectGetMinX(f)), Exact(CGRectGetMaxY(f)) - Exact(CGRectGetMinY(f)));
  id none = [NSNull null];
  BOOL leaf = v.isAccessibilityElement;
  NSString *role = v.simAccessibilityRole;
  if ([role isEqualToString:@"view"]) role = leaf ? @"genericElement" : @"group";
  NSMutableDictionary *d = [@{
    @"role" : role, @"label" : (leaf ? v.accessibilityLabel : nil) ?: none,
    @"identifier" : v.accessibilityIdentifier ?: none, @"value" : v.accessibilityValue ?: none,
    @"frame" : @[ Rounded(f.origin.x), Rounded(f.origin.y), Rounded(f.size.width), Rounded(f.size.height) ],
    @"children" : kids,
  } mutableCopy];
  if ([v isKindOfClass:[UIControl class]] ? !((UIControl *)v).enabled : leaf && (v.accessibilityTraits & UIAccessibilityTraitNotEnabled)) d[@"enabled"] = @NO;
  if (!gFull && [v.simTestDetails isEqualToString:@"{\"covered\":true}"]) d[@"covered"] = @YES;  // a SwiftUI element behind a sheet or an alert
  double x, y;
  if (sscanf(v.simActivation.UTF8String ?: "", "{%lf, %lf}", &x, &y) == 2) {
    CGPoint p = [v convertPoint:CGPointMake(x, y) toView:w];
    d[@"activationPoint"] = @[ Rounded(p.x), Rounded(p.y) ];
  }
  if (gFull) AddDetails(d, v, w, f);
  if (gCovered && [gCovered containsObject:v]) d[@"covered"] = @YES;
  // A wheel's value is the number of its row, as in Apple's tree. An agent wants the words too.
  if (!gFull && [role isEqualToString:@"slider"] && [v.simTestDetails containsString:@"\"value\""]) {
    NSDictionary *said = [NSJSONSerialization JSONObjectWithData:[v.simTestDetails dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
    if ([said[@"value"] isKindOfClass:[NSString class]]) d[@"valueText"] = said[@"value"];
  }
  return d;
}
static NSDictionary *Tree(void);
// Web views then ask their pages, and SwiftUI makes its elements, which are what may be covered.
static void WillRead(void) { [NSNotificationCenter.defaultCenter postNotificationName:@"UISimWillReadAccessibilityTree" object:nil]; }
NSDictionary *SIMHostTreeForViewer(void) {
  WillRead();
  if (!gFull) gCovered = Covered();
  NSDictionary *t = Tree();
  gCovered = nil;
  return t;
}
NSDictionary *SIMHostAccessibilityTree(void) { WillRead(); return Tree(); }
// Where an element is on the device's screen.
static NSDictionary *OnWhole(NSDictionary *d, CGAffineTransform t) {
  NSMutableDictionary *m = [d mutableCopy];
  NSArray<NSNumber *> *f = d[@"frame"], *p = d[@"activationPoint"];
  CGRect r = CGRectApplyAffineTransform(CGRectMake(f[0].doubleValue, f[1].doubleValue, f[2].doubleValue, f[3].doubleValue), t);
  m[@"frame"] = @[ Rounded(r.origin.x), Rounded(r.origin.y), Rounded(r.size.width), Rounded(r.size.height) ];
  if (p) { CGPoint q = CGPointApplyAffineTransform(CGPointMake(p[0].doubleValue, p[1].doubleValue), t); m[@"activationPoint"] = @[ Rounded(q.x), Rounded(q.y) ]; }
  NSMutableArray *kids = [NSMutableArray new];
  for (NSDictionary *k in d[@"children"]) [kids addObject:OnWhole(k, t)];
  m[@"children"] = kids;
  return m;
}
static NSDictionary *Tree(void) {
  NSMutableArray *kids = [NSMutableArray new];
  for (UIWindow *w in gApp.simWindows) [kids addObject:gSmall ? OnWhole(Element(w, w), FromSmall()) : Element(w, w)];
  return @{@"role" : @"application", @"label" : NSProcessInfo.processInfo.processName, @"identifier" : [NSNull null], @"value" : [NSNull null],
           @"frame" : @[ @0, @0, @(gWhole.width), @(gWhole.height) ], @"children" : kids};
}
static NSDictionary *Find(NSDictionary *d, NSString *key, NSString *want) {
  if ([d[key] isEqual:want]) return d;
  for (NSDictionary *k in d[@"children"]) { NSDictionary *hit = Find(k, key, want); if (hit) return hit; }
  return nil;
}
NSDictionary *SIMHostFindElement(NSString *s) {
  NSDictionary *t = SIMHostAccessibilityTree();
  return Find(t, @"identifier", s) ?: Find(t, @"label", s);
}

// Schemes and tests choose the language with AppleLanguages; Foundation reads NSLanguages.
void SIMFindGNUstep(void);
__attribute__((constructor)) static void CopyLanguages(void) {
  SIMFindGNUstep();
  @autoreleasepool {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    id wanted = [[d volatileDomainForName:NSArgumentDomain] objectForKey:@"AppleLanguages"];
    if ([wanted isKindOfClass:[NSString class]]) wanted = [wanted propertyList];  // -AppleLanguages "(fr)"
    if (![wanted isKindOfClass:[NSArray class]]) return;
    NSMutableDictionary *a = [[d volatileDomainForName:NSArgumentDomain] mutableCopy];
    a[@"NSLanguages"] = wanted;
    [d removeVolatileDomainForName:NSArgumentDomain];
    [d setVolatileDomain:a forName:NSArgumentDomain];
    [NSUserDefaults setUserLanguages:wanted];  // already read by now, so replace them too
  }
}
int UIApplicationMain(int argc, char **argv, NSString *principal, NSString *delegate) {
  if (getenv("SIMLINK_SOCKET")) return SIMRunWithViewer(principal, delegate);
  @autoreleasepool { SIMStartApp(principal, delegate); }
  for (;;) @autoreleasepool {
    [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:1 / 60.0]];
    SIMFrame();
  }
  return 0;
}

// The C library, Swift's calendar and a viewer that sets a time zone go by TZ. GNUstep looks at /etc/timezone instead, so
// date formatters would show other hours than the rest of the app.
__attribute__((constructor)) void SIMReadTimeZone(void) {
  const char *tz = getenv("TZ");
  if (!tz || !*tz) return;
  SIMFindGNUstep();
  @autoreleasepool {
    NSTimeZone *z = [NSTimeZone timeZoneWithName:@(tz + (*tz == ':'))];
    if (!z) return;
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSMutableDictionary *a = [[d volatileDomainForName:NSArgumentDomain] mutableCopy] ?: [NSMutableDictionary new];
    a[@"Local Time Zone"] = z.name;
    [d removeVolatileDomainForName:NSArgumentDomain];
    [d setVolatileDomain:a forName:NSArgumentDomain];
    [NSTimeZone resetSystemTimeZone];
  }
}

const NSTimeInterval UIApplicationBackgroundFetchIntervalMinimum = 0, UIApplicationBackgroundFetchIntervalNever = DBL_MAX;
