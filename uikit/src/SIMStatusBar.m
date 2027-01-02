// The status bar and the home indicator over the app. The drawing is shared with SwiftUI's host, see contracts/simstatusbar.h.
#import "UIKitPrivate.h"
#import "CALayerPrivate.h"
#import <simstatusbar.h>

static NSString *AppName(void) {
  NSBundle *b = NSBundle.mainBundle;
  return [b objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: [b objectForInfoDictionaryKey:@"CFBundleName"] ?: @"";
}
@interface _UIStatusBarLayer : CALayer { @public int _look; }  // a SimBarLook
@end
@implementation _UIStatusBarLayer
- (void)drawInContext:(CGContextRef)c {
  if (SIMHasVerticalBar()) {
    CGSize s = SIMWholeScreen();
    sr_context_translate(SIMContext(c), self.bounds.size.width - s.width, 0);
    sim_status_side_draw(SIMContext(c), s.width, s.height, !SIMIsOpen(), _look == SIM_BAR_LIGHT);
    return;
  }
  sim_status_bar_draw(SIMContext(c), self.bounds.size.width, SIMWholeSafeArea().top, SIMSystemVersion(), _look | (SIMTurnsAllWays() ? SIM_BAR_WINDOWS : 0), AppName().UTF8String); }
@end

@interface _UIHomeIndicatorLayer : CALayer { @public BOOL _light; }
@end
@implementation _UIHomeIndicatorLayer
- (void)drawInContext:(CGContextRef)c {
  CGSize s = self.superlayer.bounds.size;
  UIEdgeInsets e = SIMWholeSafeArea();
  sr_context_translate(SIMContext(c), 0, self.bounds.size.height - s.height);
  // Apple's bar fades out about a second after launch. In the captures of UIKit apps on an iPad only the handle beside it is left.
  if (SIMOnPad() && SIMSystemVersion() >= 26) { sim_pad_handle_draw(SIMContext(c), s.width, s.height, _light); return; }
  sim_home_indicator_draw(SIMContext(c), s.width, s.height, e.bottom, SIMSystemVersion(), _light);
}
@end

BOOL SIMHasWindowButtons(void) { return SIMOnPad() && SIMSystemVersion() >= 26 && SIMWindowBounds().size.width < UIScreen.mainScreen.bounds.size.width - 0.5; }
static CALayer *gButtons;
static void PlaceWindowButtons(CALayer *screen) {
  BOOL shows = SIMHasWindowButtons();
  if (!gButtons) {
    if (!shows) return;
    gButtons = [CALayer layer];
    gButtons.simFollowsViews = YES;
    gButtons.zPosition = UIWindowLevelStatusBar;
    SrRect place = sim_window_buttons_place();
    gButtons.frame = CGRectMake(place.origin.x, place.origin.y, place.size.width, place.size.height);
    gButtons.cornerRadius = place.size.height / 2;
    for (int i = 0; i < 3; i++) {
      SrColor c;
      SrRect r = sim_window_button(i, &c);
      CALayer *dot = [CALayer layer];
      dot.simFollowsViews = YES;
      dot.frame = CGRectMake(r.origin.x - place.origin.x, r.origin.y - place.origin.y, r.size.width, r.size.height);
      dot.cornerRadius = r.size.height / 2;
      dot.backgroundColor = [UIColor colorWithRed:c.r green:c.g blue:c.b alpha:1].CGColor;
      [gButtons addSublayer:dot];
    }
    sr_layer_set_number(gButtons.srLayer, SR_GLASS, SR_GLASS_REGULAR);
  }
  if (gButtons.superlayer != screen) [screen addSublayer:gButtons];
  gButtons.hidden = !shows;
  sr_layer_set_number(gButtons.srLayer, SR_GLASS_DARK, UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
}
static _UIStatusBarLayer *gBar;
static _UIHomeIndicatorLayer *gHome;
static BOOL gHomeAway;
static BOOL gAsk = YES, gHidden;
static UIStatusBarStyle gStyle;
static const void *gSeen[24];
// For apps from before iOS 7's way, which set the bar on the application.
static UIStatusBarStyle gAppStyle;
static BOOL gAppHidden;
// The Info.plist says how they start. The app may set them before the first frame.
static void ReadStart(void) {
  static BOOL done;
  if (done) return;
  done = YES;
  gAppHidden = [SIMInfo(@"UIStatusBarHidden") boolValue];
  NSString *style = SIMInfo(@"UIStatusBarStyle");
  if ([style isEqual:@"UIStatusBarStyleLightContent"]) gAppStyle = UIStatusBarStyleLightContent;
  if ([style isEqual:@"UIStatusBarStyleDarkContent"]) gAppStyle = UIStatusBarStyleDarkContent;
}

static double gTime;  // how long the next change of being hidden takes
static UIStatusBarAnimation gAppWay;
static BOOL gAway;  // hidden, or on its way there
void SIMStatusBarChanged(void) { gAsk = YES; gTime = SIMAnimationState.current.duration; }
void SIMStatusBarWay(UIStatusBarAnimation way) { gAppWay = way; gTime = way == UIStatusBarAnimationNone ? 0 : 0.35; }
static UIViewController *PageThatHides(void);
static BOOL PagesDecide(void);
/// The window whose page decides: the frontmost one that fills the screen, whether or not it's key.
static UIWindow *Deciding(void) {
  UIWindow *best = nil;
  for (UIWindow *w in UIApplication.sharedApplication.windows) {  // without the system's own
    if (w.hidden || !w.rootViewController || (best && w.windowLevel < best.windowLevel)) continue;
    if (CGRectContainsRect(w.frame, SIMWindowBounds())) best = w;
  }
  return best ?: UIApplication.sharedApplication.keyWindow;
}
/// Fades or slides, as the page wants, if it was asked for inside an animation.
static void SetAway(BOOL away, BOOL side) {
  double time = side ? 0 : gTime;
  gTime = 0;
  if (gAway == away) return;
  gAway = away;
  UIStatusBarAnimation way = PagesDecide() ? PageThatHides().preferredStatusBarUpdateAnimation : gAppWay;
  _UIStatusBarLayer *bar = gBar;
  CATransform3D up = CATransform3DMakeTranslation(0, -bar.bounds.size.height, 0);
  if (time <= 0 || way == UIStatusBarAnimationNone) {
    [bar removeAllAnimations];
    bar.opacity = 1; bar.transform = CATransform3DIdentity; bar.hidden = away;
    return;
  }
  if (bar.hidden) {
    [UIView performWithoutAnimation:^{
      bar.opacity = way == UIStatusBarAnimationFade ? 0 : 1;
      bar.transform = way == UIStatusBarAnimationSlide ? up : CATransform3DIdentity;
    }];
    bar.hidden = NO;
  }
  [UIView animateWithDuration:time delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
    bar.opacity = away && way == UIStatusBarAnimationFade ? 0 : 1;
    bar.transform = away && way == UIStatusBarAnimationSlide ? up : CATransform3DIdentity;
  } completion:^(BOOL done) { if (gAway) bar.hidden = YES; }];
}
static BOOL PagesDecide(void) { id v = SIMInfo(@"UIViewControllerBasedStatusBarAppearance"); return !v || [v boolValue]; }

// Presented pages that don't fill the screen leave the bar to the page below, unless they ask for it.
static UIViewController *Above(UIViewController *c) {
  // A full-screen page can also stand on a sheet.
  for (UIViewController *p = c.presentedViewController; p && !p.isBeingDismissed; p = p.presentedViewController) {
    UIModalPresentationStyle s = p.modalPresentationStyle;
    if (s == UIModalPresentationFullScreen || s == UIModalPresentationOverFullScreen || p.modalPresentationCapturesStatusBarAppearance) return p;
  }
  return nil;
}
UIViewController *SIMStatusBarPage(UIWindow *w, SEL child) {
  UIViewController *c = w.rootViewController;
  if (!c) return nil;
  for (UIViewController *p; (p = Above(c));) c = p;
  for (UIViewController *n; c && (n = ((id (*)(id, SEL))[c methodForSelector:child])(c, child)) && n != c;) c = n;
  return c;
}
// Whether other pages are in front than when the app was last asked. This calls none of the app's code.
static BOOL PagesChanged(void) {
  const void *now[24] = {0};
  int n = 0;
  UIWindow *w = Deciding();
  now[n++] = (__bridge void *)w;
  for (UIViewController *c = w.rootViewController; c && n < 22;) {
    now[n++] = (__bridge void *)c;
    if ([c isKindOfClass:UINavigationController.class]) now[n++] = (void *)(uintptr_t)(1 + ((UINavigationController *)c).navigationBarHidden + 2 * ((UINavigationController *)c).navigationBar.barStyle);
    UIViewController *p = Above(c);
    c = p ?: [c isKindOfClass:UINavigationController.class] ? ((UINavigationController *)c).topViewController
           : [c isKindOfClass:UITabBarController.class] ? ((UITabBarController *)c).selectedViewController : c.childViewControllers.lastObject;
  }
  if (!memcmp(now, gSeen, sizeof now)) return NO;
  memcpy(gSeen, now, sizeof now);
  return YES;
}
static void Show(int look) {
  if (gBar->_look == look) return;
  gBar->_look = look;
  [gBar setNeedsDisplay];
}
static UIViewController *PageThatHides(void) { return SIMStatusBarPage(Deciding(), @selector(childViewControllerForStatusBarHidden)); }
/// It stays when the app hides the status bar.
static void PlaceIsland(CALayer *screen) {
  static CALayer *island;
  CGSize s = SIMWholeScreen();
  CGFloat top = SIMWholeSafeArea().top;
  BOOL shows = sim_island_shows(s.width, s.height, top);
  if (!shows && !island) return;
  if (!island) {
    island = [CALayer layer];
    island.simFollowsViews = YES;
    island.zPosition = 16000;  // over the keyboard's window and all others
    island.backgroundColor = UIColor.blackColor.CGColor;
  }
  if (island.superlayer != screen) [screen addSublayer:island];
  island.hidden = !shows;
  SrRect r = sim_island_place(s.width, top);
  CGRect place = CGRectMake(r.origin.x, r.origin.y, r.size.width, r.size.height);
  if (!CGRectEqualToRect(island.frame, place)) { island.frame = place; island.cornerRadius = place.size.height / 2; }
}
/// Before a frame is drawn.
void SIMUpdateStatusBar(CALayer *screen) {
  PlaceIsland(screen);
  if (!gBar) {
    gBar = [_UIStatusBarLayer layer];
    gBar.simFollowsViews = YES;
    gBar.anchorPoint = CGPointZero;
    gBar.zPosition = UIWindowLevelStatusBar;
    gBar.contentsScale = UIScreen.mainScreen.scale;
    ReadStart();
    [gBar setNeedsDisplay];
    gHome = [_UIHomeIndicatorLayer layer];
    gHome.simFollowsViews = YES;
    gHome.anchorPoint = CGPointZero;
    gHome.zPosition = 15000;  // Over the keyboard's window.
    gHome.contentsScale = UIScreen.mainScreen.scale;
  }
  CGRect place = CGRectMake(0, 0, SIMWholeScreen().width, MAX(SIMWholeSafeArea().top, 20));
  if (SIMHasVerticalBar()) {
    SrRect r = sim_status_side_place(SIMWholeScreen().width, SIMWholeScreen().height, !SIMIsOpen());
    place = CGRectMake(r.origin.x, 0, r.size.width, r.size.height);
  }
  if (gBar.superlayer != screen) [screen addSublayer:gBar];
  if (!CGSizeEqualToSize(gBar.bounds.size, place.size)) { gBar.bounds = (CGRect){CGPointZero, place.size}; [gBar setNeedsDisplay]; }
  if (gBar.position.x != place.origin.x) gBar.position = place.origin;
  if (gHome.superlayer != screen) [screen addSublayer:gHome];
  CGFloat high = SIMOnPad() && SIMSystemVersion() >= 26 ? 40 : 14;  // An iPad's handle in the corner is taller.
  gHome.zPosition = high > 14 ? 9999 : 15000;  // the handle goes below the keyboard
  CGRect low = CGRectMake(0, SIMWholeScreen().height - high, SIMWholeScreen().width, high);
  if (!CGRectEqualToRect(gHome.frame, low)) { gHome.frame = low; [gHome setNeedsDisplay]; }
  if (PagesChanged()) gAsk = YES;
  if (gAsk) {
    gAsk = NO;
    UIWindow *w = Deciding();
    gHomeAway = SIMStatusBarPage(w, @selector(childViewControllerForHomeIndicatorAutoHidden)).prefersHomeIndicatorAutoHidden;
    if (PagesDecide() && w.rootViewController) {
      gStyle = SIMStatusBarPage(w, @selector(childViewControllerForStatusBarStyle)).preferredStatusBarStyle;
      gHidden = SIMStatusBarPage(w, @selector(childViewControllerForStatusBarHidden)).prefersStatusBarHidden;
    } else if (!PagesDecide()) { gStyle = gAppStyle; gHidden = gAppHidden; }
  }
  // A phone on its side shows no status bar.
  BOOL side = !SIMOnPad() && !SIMHasVerticalBar() && SIMWholeScreen().width > SIMWholeScreen().height;
  PlaceWindowButtons(screen);
  side = side || SIMHasWindowButtons();
  SetAway(gHidden || side, side);
  gHome.hidden = gHomeAway;
  if (SIMInSmallWindow()) { Show(SIM_BAR_LIGHT); return; }  // the system's, on black
  if (gStyle != UIStatusBarStyleDefault) Show(gStyle == UIStatusBarStyleLightContent ? SIM_BAR_LIGHT : SIM_BAR_DARK);
}
/// After it is drawn: whether the bar has to change for the page that turned out to be under it.
BOOL SIMStatusBarFollows(const void *pixels, int64_t row) {
  if (!gBar || !pixels) return NO;
  BOOL changed = NO;
  CGSize size = gBar.superlayer.bounds.size;
  double scale = UIScreen.mainScreen.scale;
  if (!gBar.hidden && gStyle == UIStatusBarStyleDefault && !SIMInSmallWindow()) {
    static BOOL looked;
    BOOL dark = UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    int look = SIMHasVerticalBar() ? sim_status_side_wants_light(pixels, row, scale, size.width, size.height, !SIMIsOpen(), looked ? gBar->_look == SIM_BAR_LIGHT : dark) ? SIM_BAR_LIGHT : SIM_BAR_DARK
                                   : sim_status_bar_wants_light(pixels, row, scale, size.width, MAX(SIMWholeSafeArea().top, 20), SIMSystemVersion(), looked ? gBar->_look : UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? -2 : -1);
    looked = YES;
    if (look != gBar->_look) { Show(look); changed = YES; }
  }
  if (!gHome.hidden && (SIMOnPad() || SIMSystemVersion() < 27) && SIMWholeSafeArea().bottom > 0) {
    BOOL light = sim_home_indicator_wants_light(pixels, row, scale, size.width, size.height, gHome->_light);
    if (light != gHome->_light) { gHome->_light = light; [gHome setNeedsDisplay]; changed = YES; }
  }
  return changed;
}
UIStatusBarStyle SIMAppStatusBarStyle(void) { ReadStart(); return PagesDecide() ? gStyle : gAppStyle; }
BOOL SIMAppStatusBarHidden(void) { ReadStart(); return PagesDecide() ? gHidden : gAppHidden; }
void SIMSetAppStatusBar(UIStatusBarStyle style, BOOL hidden) { ReadStart(); gAppStyle = style; gAppHidden = hidden; gAsk = YES; }
UIStatusBarStyle SIMOwnStatusBarStyle(void) { ReadStart(); return gAppStyle; }
BOOL SIMOwnStatusBarHidden(void) { ReadStart(); return gAppHidden; }
/// For tests: how much of the bar shows (0 to 1), and how far it is moved.
CGPoint SIMHostStatusBarMove(void) {
  CALayer *now = gBar.presentationLayer ?: gBar;
  return CGPointMake(gBar.hidden ? 0 : now.opacity, now.transform.m42);
}
/// For tests: hidden, dark, light, or split where the two sides differ.
NSString *SIMHostStatusBar(void) { return !gBar || gAway ? @"hidden" : gBar->_look == SIM_BAR_LIGHT ? @"light" : gBar->_look == SIM_BAR_DARK ? @"dark" : @"split"; }
