// Headless UIKit tests. Usage: uikit_tests [output folder for screenshots] [iphone16]
// With iphone16 it only takes the test apps' screenshots, on iOS 18.
#include "../../contracts/simstatusbar.h"
#import <CoreGraphics/SIMSelectorKeys.h>  // as apps get it
#import "../src/SIMHostPrivate.h"
#import "../src/UICollectionViewPrivate.h"
#import <SIMHost.h>
#import "../src/CALayerPrivate.h"
#include <sys/stat.h>
#include <objc/message.h>

static int gFailures, gChecks;
#define CHECK(cond, ...) do { gChecks++; if (!(cond)) { gFailures++; \
  fprintf(stderr, "FAIL %s:%d %s  %s\n", __func__, __LINE__, #cond, [NSString stringWithFormat:@"" __VA_ARGS__].UTF8String); } } while (0)
#define NEAR(a, b, tol) CHECK(fabs((double)(a) - (double)(b)) <= (tol), "got %g, want %g", (double)(a), (double)(b))


#include "../examples/HelloApp.h"
#include "../examples/CanvasApp.h"
#include "../examples/ContactsApp.h"
#include "../examples/SettingsApp.h"
#include "../examples/MenusApp.h"
#include "../examples/SheetsApp.h"
#include "../examples/GridsApp.h"
#include "../examples/TextApp.h"
#include "../examples/TasksApp.h"
#include "../examples/StoreApp.h"
#include "../examples/MotionApp.h"
#include "../examples/CalendarApp.h"

// The tests make windows without a scene, which an app whose scene has a delegate doesn't show.
static void LaunchForTests(void) {
  SIMHostLaunch(@"AppDelegate");
  for (UIScene *s in UIApplication.sharedApplication.connectedScenes) s.delegate = nil;
}
static UIView *FreshRoot(void) {
  UIViewController *vc = [UIViewController new];
  vc.view.backgroundColor = UIColor.whiteColor;
  gWindow.rootViewController = vc;
  SIMHostAdvance(0);
  return vc.view;
}
static CGRect FrameOf(NSString *ident) { NSArray<NSNumber *> *f = SIMHostFindElement(ident)[@"frame"]; return f ? CGRectMake(f[0].doubleValue, f[1].doubleValue, f[2].doubleValue, f[3].doubleValue) : CGRectNull; }
static BOOL Near(CGRect a, CGFloat x, CGFloat y, CGFloat w, CGFloat h) { return fabs(a.origin.x - x) < 0.5 && fabs(a.origin.y - y) < 0.5 && fabs(a.size.width - w) < 0.5 && fabs(a.size.height - h) < 0.5; }
static CGPoint Center(NSString *ident) {
  NSArray *f = SIMHostFindElement(ident)[@"frame"];
  return CGPointMake([f[0] doubleValue] + [f[2] doubleValue] / 2, [f[1] doubleValue] + [f[3] doubleValue] / 2);
}
static void WriteOutput(NSString *dir, NSString *name) {
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:[name stringByAppendingString:@".png"]]));
  NSData *j = [NSJSONSerialization dataWithJSONObject:SIMHostAccessibilityTree() options:NSJSONWritingPrettyPrinted error:NULL];
  [j writeToFile:[dir stringByAppendingPathComponent:[name stringByAppendingString:@".json"]] atomically:YES];
}

// The status bar over the app: its colour follows the page, or what the page asks for.
extern NSString *SIMHostStatusBar(void);
extern BOOL SIMRender(void);
extern SrSurface *SIMScreenSurface(void);
extern int SIMSystemVersion(void);
extern UIView *SIMViewOfTab(id tab);
@interface BarPage : UIViewController @property(nonatomic) UIStatusBarStyle style; @property(nonatomic) BOOL hides, hidesHome; @property(nonatomic) UIStatusBarAnimation way; @property(nonatomic) int asked; @end
@implementation BarPage
- (UIStatusBarStyle)preferredStatusBarStyle { self.asked++; return self.style; }
- (BOOL)prefersStatusBarHidden { return self.hides; }
- (UIStatusBarAnimation)preferredStatusBarUpdateAnimation { return self.way ?: UIStatusBarAnimationFade; }
- (BOOL)prefersHomeIndicatorAutoHidden { return self.hidesHome; }
@end
static NSString *BarNow(void) { SIMHostAdvance(0.05); SIMRender(); return SIMHostStatusBar(); }
// Parts that a view draws itself and names with accessibility elements are in the tree.
static void TestOfferedElements(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIView *chart = [[UIView alloc] initWithFrame:CGRectMake(20, 100, 200, 100)];
  w.hidden = NO; [w addSubview:chart];
  UIAccessibilityElement *bar = [[UIAccessibilityElement alloc] initWithAccessibilityContainer:chart];
  bar.accessibilityLabel = @"March"; bar.accessibilityValue = @"12"; bar.accessibilityIdentifier = @"offered bar";
  bar.accessibilityTraits = UIAccessibilityTraitButton;
  bar.accessibilityFrameInContainerSpace = CGRectMake(10, 20, 30, 40);
  chart.accessibilityElements = @[ bar ];
  NSDictionary *d = SIMHostFindElement(@"offered bar");
  CHECK([d[@"label"] isEqual:@"March"] && [d[@"value"] isEqual:@"12"] && [d[@"role"] isEqual:@"button"]);
  CHECK(CGRectEqualToRect(FrameOf(@"offered bar"), CGRectMake(30, 120, 30, 40)));
  chart.isAccessibilityElement = YES;  // then the view speaks for itself
  CHECK(!SIMHostFindElement(@"offered bar"));
  w.hidden = YES;
}
// Libraries set a line spacing below zero, which counts as none. Keys that only iOS has are left alone.
@interface Restless : UIView { @public UILabel *_part; int _times; }
@end
@implementation Restless
- (void)layoutSubviews { _times++; [_part invalidateIntrinsicContentSize]; [_part layoutIfNeeded]; [super layoutSubviews]; }
@end
// A view that invalidates its part's size in each layout comes to rest, and still follows a size that did change.
static void TestLayoutComesToRest(void) {
  UIViewController *page = [UIViewController new];
  gWindow.rootViewController = page;
  Restless *r = [[Restless alloc] initWithFrame:CGRectMake(0, 100, 300, 300)];
  r->_part = [UILabel new]; r->_part.text = @"short"; r->_part.translatesAutoresizingMaskIntoConstraints = NO;
  [r addSubview:r->_part];
  [NSLayoutConstraint activateConstraints:@[ [r->_part.leadingAnchor constraintEqualToAnchor:r.leadingAnchor], [r->_part.topAnchor constraintEqualToAnchor:r.topAnchor] ]];
  [page.view addSubview:r];
  SIMHostAdvance(0.5);
  int before = r->_times;
  CGFloat width = r->_part.frame.size.width;
  SIMHostAdvance(0.5);
  CHECK(r->_times == before, "%d more", r->_times - before);
  r->_part.text = @"a much longer text";
  SIMHostAdvance(0.1);
  CHECK(r->_part.frame.size.width > width + 30 && r->_times > before);
}
static void TestSmallLeniencies(void) {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  CGFloat (^high)(CGFloat) = ^CGFloat(CGFloat spacing) {
    p.lineSpacing = spacing;
    return [[[NSAttributedString alloc] initWithString:@"one\u2028two\u2028three" attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:17], NSParagraphStyleAttributeName : p}]
        boundingRectWithSize:CGSizeMake(300, 1000) options:NSStringDrawingUsesLineFragmentOrigin context:nil].size.height;
  };
  CHECK(high(-100) == high(0) && high(10) > high(0) + 15);
  CHECK([[UIView new] valueForKey:@"_aKeyOfAppleAlone"] == nil);
  UIVisualEffectView *e = [UIVisualEffectView new];
  [e setValue:@"bars" forKey:@"groupName"];
  CHECK([[e valueForKey:@"groupName"] isEqual:@"bars"]);
  CALayer *l = [CALayer new];
  [l setValue:@3 forKeyPath:@"transform.scale.xy"];
  CHECK(l.transform.m11 == 3 && l.transform.m22 == 3 && [[l valueForKeyPath:@"transform.scale.xy"] doubleValue] == 3);
}
static void TestStatusBar(NSString *dir) {
  BarPage *page = [BarPage new];
  page.view.backgroundColor = UIColor.whiteColor;
  gWindow.rootViewController = page;
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  WriteOutput(dir, @"status-dark");
  // The page's colour decides, not dark mode.
  SIMHostSetDarkMode(YES);
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  SIMHostSetDarkMode(NO);
  page.view.backgroundColor = UIColor.blackColor;
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  WriteOutput(dir, @"status-light");
  {  // No window of an app covers the bar, whatever its level.
    UIWindow *high = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    high.windowLevel = UIWindowLevelAlert + 1;
    high.rootViewController = [UIViewController new];
    high.rootViewController.view.backgroundColor = UIColor.blackColor;
    high.hidden = NO;
    SIMHostAdvance(0.05);
    SIMRender();
    int64_t row; const uint8_t *p = sr_surface_pixels(SIMScreenSurface(), &row);
    int lit = 0;
    for (int y = 60; y < 110; y++) for (int x = 100; x < 300; x++) lit += p[y * row + x * 4] > 200;
    CHECK(lit > 300, "%d", lit);
    high.hidden = YES;
  }
  // The home indicator, which a page can hide.
  __auto_type low = ^{ SIMHostAdvance(0.05); SIMRender(); int64_t row; const uint8_t *p = sr_surface_pixels(SIMScreenSurface(), &row); return (int)p[(852 * 3 - 32) * row + 590 * 4]; };
  if (SIMSystemVersion() < 27) {
    int shown = low();
    CHECK(abs(shown - 46) < 4, "%d", shown);
    page.hidesHome = YES; [page setNeedsUpdateOfHomeIndicatorAutoHidden];
    CHECK(low() == 0);
    page.hidesHome = NO; [page setNeedsUpdateOfHomeIndicatorAutoHidden];
    CHECK(low() == shown);
  }
  // It changes over later on the way back than on the way there.
  page.view.backgroundColor = [UIColor colorWithWhite:0.6 alpha:1];
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  page.view.backgroundColor = [UIColor colorWithWhite:0.8 alpha:1];
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  page.view.backgroundColor = [UIColor colorWithWhite:0.6 alpha:1];
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  page.view.backgroundColor = [UIColor colorWithWhite:0.3 alpha:1];
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  // From iOS 26 on each side goes by what is under it.
  UIView *left = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 852)];
  left.backgroundColor = UIColor.blackColor; page.view.backgroundColor = UIColor.whiteColor;
  [page.view addSubview:left];
  if (SIMSystemVersion() >= 26) CHECK([BarNow() isEqual:@"split"], "%@", SIMHostStatusBar());
  [left removeFromSuperview];
  page.view.backgroundColor = UIColor.blackColor;
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  // It never makes a frame of its own.
  SIMRender();
  int asked = page.asked;
  for (int i = 0; i < 5; i++) { SIMHostAdvance(0.05); CHECK(!SIMRender()); }
  CHECK(page.asked == asked, "asked %d more times", page.asked - asked);
  // Asking for a style, which counts from setNeedsStatusBarAppearanceUpdate on.
  page.style = UIStatusBarStyleDarkContent;
  CHECK([BarNow() isEqual:@"light"]);
  [page setNeedsStatusBarAppearanceUpdate];
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  page.hides = YES;
  [page setNeedsStatusBarAppearanceUpdate];
  CHECK([BarNow() isEqual:@"hidden"], "%@", SIMHostStatusBar());
  CHECK(UIApplication.sharedApplication.statusBarHidden);
  WriteOutput(dir, @"status-hidden");
  // A page in front that fills the screen decides; a sheet doesn't.
  BarPage *front = [BarPage new];
  front.style = UIStatusBarStyleLightContent;
  front.modalPresentationStyle = UIModalPresentationPageSheet;
  [page presentViewController:front animated:NO completion:nil];
  CHECK([BarNow() isEqual:@"hidden"], "%@", SIMHostStatusBar());
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.5);
  front.modalPresentationStyle = UIModalPresentationFullScreen;
  [page presentViewController:front animated:NO completion:nil];
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.5);
  CHECK([BarNow() isEqual:@"hidden"], "%@", SIMHostStatusBar());
  // A page that fills the screen decides on top of a sheet too.
  BarPage *sheet = [BarPage new];
  sheet.modalPresentationStyle = UIModalPresentationPageSheet;
  [page presentViewController:sheet animated:NO completion:nil];
  [sheet presentViewController:front animated:NO completion:nil];
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.5);
  CHECK([BarNow() isEqual:@"hidden"], "%@", SIMHostStatusBar());
  // In a navigation controller the bar's style decides, and the page whether it hides.
  BarPage *inner = [BarPage new];
  inner.style = UIStatusBarStyleLightContent;
  inner.view.backgroundColor = UIColor.whiteColor;
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:inner];
  UITabBarController *tabs = [UITabBarController new];
  tabs.viewControllers = @[ nav ];
  gWindow.rootViewController = tabs;
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
  nav.navigationBar.barStyle = UIBarStyleBlack;
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  nav.navigationBar.barStyle = UIBarStyleDefault;
  nav.navigationBarHidden = YES;
  CHECK([BarNow() isEqual:@"light"], "%@", SIMHostStatusBar());
  inner.hides = YES;
  [inner setNeedsStatusBarAppearanceUpdate];
  CHECK([BarNow() isEqual:@"hidden"], "%@", SIMHostStatusBar());
  // Coming back inside an animation, it fades or slides, as the page wants.
  extern CGPoint SIMHostStatusBarMove(void);
  inner.hides = NO;
  [UIView animateWithDuration:0.4 animations:^{ [inner setNeedsStatusBarAppearanceUpdate]; }];
  SIMHostAdvance(0.02); SIMRender(); SIMHostAdvance(0.2);
  CGPoint half = SIMHostStatusBarMove();
  CHECK(half.x > 0.2 && half.x < 0.8 && half.y == 0, "%f %f", half.x, half.y);
  SIMHostAdvance(0.5);
  CHECK(SIMHostStatusBarMove().x == 1);
  inner.hides = YES;
  inner.way = UIStatusBarAnimationSlide;
  [UIView animateWithDuration:0.4 animations:^{ [inner setNeedsStatusBarAppearanceUpdate]; }];
  SIMHostAdvance(0.02); SIMRender(); SIMHostAdvance(0.2);
  half = SIMHostStatusBarMove();
  CHECK(half.x == 1 && half.y < -5 && half.y > -50, "%f %f", half.x, half.y);
  SIMHostAdvance(0.5);
  CHECK(SIMHostStatusBarMove().x == 0);
  SIMRender();
  CHECK(!SIMRender());
  // A window without a page
  gWindow.rootViewController = nil;
  SIMHostAdvance(0.05);
  FreshRoot();
  CHECK([BarNow() isEqual:@"dark"], "%@", SIMHostStatusBar());
}

static void TestHello(NSString *dir) {
  CHECK(([gLog isEqualToArray:@[ @"willConnect", @"viewDidLoad", @"viewWillAppear", @"viewDidAppear" ]]), "%@", gLog);
  SIMHostSetDarkMode(YES);
  SIMHostAdvance(0);
  WriteOutput(dir, @"initial-dark");
  SIMHostSetDarkMode(NO);
  SIMHostAdvance(0);
  WriteOutput(dir, @"initial-light");
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 0 times"]);
  SIMHostTap(Center(@"tapButton"));
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 1 time"]);
  WriteOutput(dir, @"tapped-once-light");
  SIMHostTap(Center(@"tapButton"));
  SIMHostTap(Center(@"tapButton"));
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 3 times"]);
  WriteOutput(dir, @"tapped-three-times-light");
}

static void TestGeometry(void) {
  UIView *root = FreshRoot();
  UIView *a = [[UIView alloc] initWithFrame:CGRectMake(10, 20, 100, 50)];
  UIView *b = [[UIView alloc] initWithFrame:CGRectMake(5, 5, 20, 20)];
  [root addSubview:a];
  [a addSubview:b];
  CGPoint p = [b convertPoint:CGPointMake(1, 2) toView:root];
  NEAR(p.x, 16, 1e-9); NEAR(p.y, 27, 1e-9);
  a.bounds = CGRectMake(0, 10, 100, 50);  // scrolled
  p = [b convertPoint:CGPointZero toView:nil];
  NEAR(p.y, 15, 1e-9);
  a.bounds = CGRectMake(0, 0, 100, 50);
  a.transform = CGAffineTransformMakeRotation(M_PI_2);
  NEAR(a.frame.size.width, 50, 1e-6); NEAR(a.frame.size.height, 100, 1e-6);
  NEAR(a.center.x, 60, 1e-9);
  a.transform = CGAffineTransformIdentity;
  b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
  a.frame = CGRectMake(10, 20, 150, 80);
  CHECK(CGRectEqualToRect(b.frame, CGRectMake(5, 35, 70, 20)), "%@", NSStringFromCGRect(b.frame));
  NEAR(root.safeAreaInsets.top, 62, 0); NEAR(root.safeAreaInsets.bottom, 34, 0);
  CHECK([root hitTest:CGPointMake(20, 60) withEvent:nil] == b);
  a.userInteractionEnabled = NO;
  CHECK([root hitTest:CGPointMake(20, 60) withEvent:nil] == root);
}

static void TestOrder(void) {
  UIView *root = FreshRoot(), *a = [UIView new], *b = [UIView new], *c = [UIView new];
  [root addSubview:a]; [root addSubview:b]; [root insertSubview:c atIndex:1];
  CHECK([root.subviews isEqual:(@[ a, c, b ])]);
  [root bringSubviewToFront:a];
  CHECK([root.subviews isEqual:(@[ c, b, a ])]);
  [root exchangeSubviewAtIndex:0 withSubviewAtIndex:2];
  CHECK([root.subviews isEqual:(@[ a, b, c ])]);
  [root insertSubview:c belowSubview:a];
  CHECK([root.subviews isEqual:(@[ c, a, b ])]);
  CHECK([root.layer.sublayers isEqual:(@[ c.layer, a.layer, b.layer ])]);
  __weak UIView *weak;
  @autoreleasepool { UIView *t = [UIView new]; weak = t; [root addSubview:t]; [t removeFromSuperview]; t = nil; }
  CHECK(weak == nil);
}

static void TestLabel(void) {
  UIView *root = FreshRoot();
  UILabel *l = [UILabel new];
  l.text = @"The quick brown fox jumps over the lazy dog and keeps on running";
  CGSize one = l.intrinsicContentSize;
  NEAR(one.height, 20.33, 0.4);
  l.numberOfLines = 0;
  CGSize many = [l sizeThatFits:CGSizeMake(200, 0)];
  CHECK(many.width <= 200 && many.height > one.height * 2, "%@", NSStringFromCGSize(many));
  l.numberOfLines = 2;
  NEAR([l sizeThatFits:CGSizeMake(200, 0)].height, one.height * 2, 1);
  l.text = nil;
  CHECK(CGSizeEqualToSize(l.intrinsicContentSize, CGSizeZero));
  [root addSubview:l];
}

// Like a subclass in Swift with an initializer of its own, which has no init(frame:)
@interface SceneWindow : UIWindow
@end
@implementation SceneWindow
- (instancetype)initWithFrame:(CGRect)f { CHECK(false, "a window for a scene doesn't ask for this"); return [super initWithFrame:f]; }
@end
// Hide a delegate of their own behind the one others set, as apps do.
@interface Structs : NSObject
@property(nonatomic) NSRange range; @property(nonatomic) CGAffineTransform turn; @property(nonatomic) UIScrollView *inner;
@end
@implementation Structs @end
@interface Noted : NSObject @property(nonatomic) NSMutableArray<NSString *> *values; @end
@implementation Noted
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { [_values addObject:k]; }
@end
@interface HidingNavigation : UINavigationController <UINavigationControllerDelegate> @property(nonatomic) int shows; @end
@implementation HidingNavigation
- (id<UINavigationControllerDelegate>)delegate { return nil; }
- (void)navigationController:(UINavigationController *)n willShowViewController:(UIViewController *)c animated:(BOOL)a { _shows++; }
@end
@interface HidingTextView : UITextView <UITextViewDelegate> @property(nonatomic) int scrolls, changes; @end
@implementation HidingTextView
- (id<UITextViewDelegate>)delegate { return nil; }
- (void)scrollViewDidScroll:(UIScrollView *)s { _scrolls++; }
- (void)textViewDidChangeSelection:(UITextView *)t { _changes++; }
@end
@interface Probe : UIControl
@property(nonatomic) int swipes;
@property(nonatomic) UISwipeGestureRecognizerDirection swipe;
@property(nonatomic) int downs, ups, outs, cancels, taps, doubles, longs;
@end
@implementation Probe
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    [self addTarget:self action:@selector(down) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(up:) forControlEvents:UIControlEventTouchUpInside];
    [self addTarget:self action:@selector(out:event:) forControlEvents:UIControlEventTouchUpOutside];
    [self addTarget:self action:@selector(cancel) forControlEvents:UIControlEventTouchCancel];
  }
  return self;
}
- (void)down { _downs++; }
- (void)up:(id)s { CHECK(s == self); _ups++; }
- (void)out:(id)s event:(UIEvent *)e { CHECK([e isKindOfClass:[UIEvent class]]); _outs++; }
- (void)cancel { _cancels++; }
- (void)tap { _taps++; }
- (void)twice { _doubles++; }
- (void)swiped:(UISwipeGestureRecognizer *)g { _swipe = g.direction; _swipes++; }
- (void)longPress:(UIGestureRecognizer *)g { if (g.state == UIGestureRecognizerStateBegan) _longs++; }
@end

// As image libraries use for display links, so that these don't keep a view alive.
@interface PassingProxy : NSProxy { @public __weak id _to; } @end
@implementation PassingProxy
- (id)forwardingTargetForSelector:(SEL)s { return _to; }
- (BOOL)respondsToSelector:(SEL)s { return [_to respondsToSelector:s]; }
@end
@interface TapCounter : NSObject @property int taps; @end
@implementation TapCounter
- (void)tapped:(id)sender { _taps++; }
@end
// Like cells that update their fonts in here, which only works once they are set up.
@interface CountingCell : UICollectionViewCell @property int asked; @end
@implementation CountingCell
- (void)setNeedsLayout { _asked++; [super setNeedsLayout]; }
@end
static void TestCellSetUp(void) {
  CountingCell *cell = [[CountingCell alloc] initWithFrame:CGRectMake(0, 0, 100, 50)];
  cell.preservesSuperviewLayoutMargins = NO; cell.backgroundView = [UIView new]; cell.selectedBackgroundView = [UIView new];
  CHECK(cell.asked == 0 && cell.layer.needsLayout);
  cell.frame = CGRectMake(0, 0, 120, 60);
  cell.contentView.translatesAutoresizingMaskIntoConstraints = NO;
  cell.contentView.translatesAutoresizingMaskIntoConstraints = YES;
  CHECK(cell.asked == 0);
  CHECK(!cell.contentView.autoresizingMask && CGRectEqualToRect(cell.contentView.frame, CGRectMake(0, 0, 120, 60)));
}
@interface SafePage : UIViewController { @public int told; CGFloat top; } @end
@implementation SafePage
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; told++; top = self.view.safeAreaInsets.top; }
@end
static void TestKeptMargins(void) {
  UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 400)], *list = [[UIScrollView alloc] initWithFrame:page.bounds];
  page.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 20);
  [page addSubview:list];
  CHECK(list.layoutMargins.left == 8);
  list.preservesSuperviewLayoutMargins = YES;
  CHECK(list.layoutMargins.left == 16 && list.layoutMargins.right == 20 && list.layoutMargins.top == 8);
  list.frame = CGRectMake(10, 0, 290, 400);
  CHECK(list.layoutMargins.left == 8 && list.directionalLayoutMargins.trailing == 20);
}
@interface ToolPage : UIViewController @property BOOL asks; @end
@implementation ToolPage
- (void)viewDidLoad {
  [super viewDidLoad];
  self.toolbarItems = @[ [[UIBarButtonItem alloc] initWithTitle:@"Tool" style:UIBarButtonItemStylePlain target:nil action:NULL] ];
  if (_asks) [self.navigationController setToolbarHidden:NO animated:NO];
}
@end
// A page can hide the tab bar and still bring its own toolbar.
static void TestToolbarInsteadOfTabs(void) {
  UITabBarController *tabs = [UITabBarController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
  tabs.viewControllers = @[ n ];
  gWindow.rootViewController = tabs; SIMHostAdvance(0.1);
  ToolPage *page = [ToolPage new]; page.asks = YES; page.hidesBottomBarWhenPushed = YES;
  [n pushViewController:page animated:NO]; SIMHostAdvance(0.1);
  CGFloat bottom = SIMScreenSafeArea().bottom, height = gWindow.bounds.size.height;
  CHECK(CGRectGetMinY(n.toolbar.frame) < height - bottom - 10 && page.view.safeAreaInsets.bottom > bottom + 30);
  ToolPage *quiet = [ToolPage new]; quiet.hidesBottomBarWhenPushed = YES;
  [n pushViewController:quiet animated:NO]; SIMHostAdvance(0.1);
  CHECK(n.toolbar.frame.origin.y >= height && quiet.view.safeAreaInsets.bottom == bottom);
  [n setToolbarHidden:NO animated:NO]; SIMHostAdvance(0.1);
  CHECK(n.toolbar.frame.origin.y < height);
  [n popToRootViewControllerAnimated:NO]; [n setToolbarHidden:YES animated:NO]; SIMHostAdvance(0.1);
  CHECK(n.toolbar.frame.origin.y >= height);
}
static void TestSafeAreaTold(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
  UIViewController *root = [UIViewController new];
  w.rootViewController = root; w.hidden = NO;
  [root.view layoutIfNeeded];
  // A page that is added later is told once, before it is laid out.
  SafePage *page = [SafePage new];
  [root addChildViewController:page];
  page.view.frame = root.view.bounds;
  [root.view addSubview:page.view];
  [page didMoveToParentViewController:root];
  [root.view layoutIfNeeded];
  CHECK(page->told == 1 && page->top == root.view.safeAreaInsets.top && page->top > 0);
  [page.view setNeedsLayout]; [page.view layoutIfNeeded];
  CHECK(page->told == 1);
  page.view.frame = CGRectMake(0, 200, 402, 400);
  [root.view layoutIfNeeded];
  CHECK(page->told == 2 && page->top == 0);
  page.additionalSafeAreaInsets = UIEdgeInsetsMake(10, 0, 0, 0);
  [root.view layoutIfNeeded];
  CHECK(page->told == 3 && page->top == 10);
  page.view.frame = CGRectMake(0, 0, 402, 400);  // moved, with the same size
  [root.view layoutIfNeeded];
  CHECK(page->told == 4 && page->top == root.view.safeAreaInsets.top + 10);
  // One that was laid out before it came to the screen
  SafePage *early = [SafePage new];
  early.view.frame = root.view.bounds;
  [early.view layoutIfNeeded];
  CHECK(early->told == 0);
  [root addChildViewController:early]; [root.view addSubview:early.view];
  [root.view layoutIfNeeded];
  CHECK(early->told == 1 && early->top == root.view.safeAreaInsets.top);
  w.hidden = YES;
}
static void TestButtonTitleTied(void) {
  UIButton *b = [[UIButton alloc] initWithFrame:CGRectMake(0, 0, 100, 40)];
  UIView *mark = [UIView new];
  mark.translatesAutoresizingMaskIntoConstraints = NO;
  [b addSubview:mark];
  [mark.trailingAnchor constraintEqualToAnchor:b.titleLabel.leadingAnchor constant:-6].active = YES;
  CHECK(b.titleLabel.superview == b);
  [b setTitle:@"EN" forState:UIControlStateNormal];
  [b layoutIfNeeded];
  CHECK(b.titleLabel.frame.size.width > 0 && fabs(CGRectGetMaxX(mark.frame) - (CGRectGetMinX(b.titleLabel.frame) - 6)) < 1);
}
static void TestProxyTarget(void) {
  TapCounter *counter = [TapCounter new];
  PassingProxy *proxy = [PassingProxy alloc]; proxy->_to = counter;
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b addTarget:proxy action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside];
  [b sendActionsForControlEvents:UIControlEventTouchUpInside];
  CHECK(counter.taps == 1);
}
@interface BothGestures : NSObject <UIGestureRecognizerDelegate> { @public BOOL _allows; } @end
@implementation BothGestures
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)a shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)b { return _allows; }
@end
static void TestControlsAndGestures(void) {
  UIView *root = FreshRoot();
  Probe *p = [[Probe alloc] initWithFrame:CGRectMake(100, 300, 100, 50)];
  [root addSubview:p];
  // A tap recognizer behind a control doesn't take the control's taps.
  Probe *other = [Probe new];
  [root addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:other action:@selector(tap)]];
  SIMHostTap(CGPointMake(150, 320));
  CHECK(p.downs == 1 && p.ups == 1 && other.taps == 0, "%d %d %d", p.downs, p.ups, other.taps);
  SIMHostTap(CGPointMake(50, 700));
  CHECK(other.taps == 1);
  SIMHostSwipe(CGPointMake(150, 320), CGPointMake(150, 600), 0.2);
  CHECK(p.outs == 1 && p.ups == 1);
  p.enabled = NO;
  SIMHostTap(CGPointMake(150, 320));
  CHECK(p.downs == 2);
  // Nor the taps in a text.
  UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(100, 400, 200, 100)];
  [root addSubview:text];
  SIMHostTap(CGPointMake(150, 430));
  CHECK(other.taps == 2 && text.isFirstResponder, "%d", other.taps);
  text.editable = NO;
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(150, 430));
  CHECK(other.taps == 3, "%d", other.taps);
  // A tap on the text itself, for links or boxes to tick, lets the text be edited if its delegate allows both.
  text.editable = YES;
  [text resignFirstResponder];
  UITapGestureRecognizer *ticks = [[UITapGestureRecognizer alloc] initWithTarget:other action:@selector(tap)];
  BothGestures *both = [BothGestures new];
  ticks.delegate = both;
  [text addGestureRecognizer:ticks];
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(150, 430));
  CHECK(!text.isFirstResponder);
  both->_allows = YES;
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(150, 430));
  CHECK(other.taps == 5 && text.isFirstResponder, "%d", other.taps);

  root = FreshRoot();
  Probe *q = [Probe new];
  UITapGestureRecognizer *one = [[UITapGestureRecognizer alloc] initWithTarget:q action:@selector(tap)];
  UITapGestureRecognizer *two = [[UITapGestureRecognizer alloc] initWithTarget:q action:@selector(twice)];
  two.numberOfTapsRequired = 2;
  [one requireGestureRecognizerToFail:two];
  UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:q action:@selector(longPress:)];
  for (UIGestureRecognizer *g in @[ one, two, lp ]) [root addGestureRecognizer:g];
  SIMHostTap(CGPointMake(100, 400));
  CHECK(q.taps == 0);  // still waiting for a second tap
  SIMHostAdvance(0.5);
  CHECK(q.taps == 1 && q.doubles == 0, "%d %d", q.taps, q.doubles);
  SIMHostTap(CGPointMake(100, 400));
  SIMHostTap(CGPointMake(100, 400));
  SIMHostAdvance(0.5);
  CHECK(q.taps == 1 && q.doubles == 1, "%d %d", q.taps, q.doubles);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(100, 400));
  SIMHostAdvance(0.6);
  CHECK(q.longs == 1);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(100, 400));
  SIMHostAdvance(0.5);
  CHECK(q.taps == 1 && q.longs == 1);
}

@interface ScrollLog : NSObject <UIScrollViewDelegate>
@property(nonatomic) int scrolls, began, ended, decelerated;
@property(nonatomic) CGFloat minY, maxY;
@end
@implementation ScrollLog
- (void)scrollViewDidScroll:(UIScrollView *)s { _scrolls++; _minY = MIN(_minY, s.contentOffset.y); _maxY = MAX(_maxY, s.contentOffset.y); }
- (void)scrollViewWillBeginDragging:(UIScrollView *)s { _began++; }
- (void)scrollViewDidEndDragging:(UIScrollView *)s willDecelerate:(BOOL)d { _ended++; }
- (void)scrollViewDidEndDecelerating:(UIScrollView *)s { _decelerated++; }
@end

// Measured on iOS 18.0 and 27.2: room for the bars only where there is something to scroll up and down, or in a navigation
// controller; and a view that is turned in space has no plain transform, but the outline that is seen.
static void TestSidewaysPages(void) {
  UIView *root = FreshRoot();
  UIScrollView *s = [[UIScrollView alloc] initWithFrame:root.bounds];
  ScrollLog *log = [ScrollLog new];
  s.delegate = log;
  [root addSubview:s];
  CGSize size = root.bounds.size;
  s.contentSize = CGSizeMake(size.width * 3, size.height);
  CHECK(s.contentOffset.y == 0 && s.adjustedContentInset.top == 0 && s.adjustedContentInset.bottom == 0, "%g", s.contentOffset.y);
  s.contentSize = CGSizeMake(size.width, 3000);
  CHECK(s.contentOffset.y == -root.safeAreaInsets.top && s.adjustedContentInset.top == root.safeAreaInsets.top, "%g", s.contentOffset.y);
  s.contentSize = CGSizeMake(size.width, 100);
  CHECK(s.adjustedContentInset.top == 0);
  s.alwaysBounceVertical = YES;
  CHECK(s.adjustedContentInset.top == root.safeAreaInsets.top);
  UIView *card = [[UIView alloc] initWithFrame:CGRectMake(402, 0, 402, 874)];
  CATransform3D t = CATransform3DIdentity;
  t.m34 = 1 / 500.0;
  card.layer.transform = CATransform3DRotate(t, -M_PI / 3, 0, 1, 0);
  CHECK(CGAffineTransformIsIdentity(card.transform));
  CGRect f = card.frame;
  CHECK(round(f.origin.x) == 449 && round(f.origin.y) == -233 && round(f.size.width) == 229 && round(f.size.height) == 1341, "%g %g %g %g", f.origin.x, f.origin.y, f.size.width, f.size.height);
  card.layer.transform = CATransform3DMakeRotation(M_PI / 2, 0, 0, 1);
  CHECK(fabs(card.transform.b - 1) < 1e-9);
}
static void TestScroll(NSString *dir) {
  UIView *root = FreshRoot();
  UIScrollView *s = [[UIScrollView alloc] initWithFrame:root.bounds];
  s.contentSize = CGSizeMake(402, 3000);
  s.accessibilityIdentifier = @"scroll";
  ScrollLog *log = [ScrollLog new];
  Probe *button = [[Probe alloc] initWithFrame:CGRectMake(20, 340, 362, 50)];
  for (int i = 0; i < 50; i++) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, i * 60, 362, 59)];
    l.text = [NSString stringWithFormat:@"Row %d", i];
    [s addSubview:l];
  }
  [s addSubview:button];
  [root addSubview:s];
  NEAR(s.contentOffset.y, -62, 0);  // rests below the status bar
  s.delegate = log;
  // Slow drag with a pause: content follows the finger less the 10 point slop.
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(200, 430));
  for (int i = 1; i <= 20; i++) { SIMHostAdvance(0); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(200, 430 - i * 10)); }
  NEAR(s.contentOffset.y, -62 + 190, 0.01);
  CHECK(s.dragging && button.downs == 1 && button.cancels == 1, "%d %d", button.downs, button.cancels);
  SIMHostAdvance(0.3);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(200, 230));
  SIMHostAdvance(1);
  NEAR(s.contentOffset.y, 128, 0.01);
  CHECK(log.began == 1 && log.ended == 1 && log.decelerated == 0 && button.ups == 0);
  // Flick: keeps going after the finger lifts, then stops.
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 500), 0.1);
  CGFloat lifted = s.contentOffset.y;
  CHECK(s.decelerating);
  SIMHostAdvance(0.2);
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"scrolling.png"]));
  SIMHostAdvance(5);
  CHECK(!s.decelerating && log.decelerated == 1);
  NEAR(s.contentOffset.y - lifted, 2000 / 2.002, 40);
  // Pull past the top: resists, then springs back exactly.
  [s setContentOffset:CGPointMake(0, -62)];
  log.minY = 0;
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 600), 0.4);
  CHECK(log.minY < -62 - 60 && log.minY > -62 - 290, "%g", log.minY);
  SIMHostAdvance(2);
  NEAR(s.contentOffset.y, -62, 0.001);
  // Flick into the bottom edge: overshoots and returns.
  [s setContentOffset:CGPointMake(0, 3000 + 34 - 874 - 100)];
  log.maxY = 0;
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 500), 0.1);
  SIMHostAdvance(3);
  CHECK(log.maxY > 2160 + 5);
  NEAR(s.contentOffset.y, 2160, 0.001);
  [s setContentOffset:CGPointMake(0, 500) animated:YES];
  SIMHostAdvance(0.15);
  CHECK(s.contentOffset.y > 500 && s.contentOffset.y < 2160);
  SIMHostAdvance(0.3);
  NEAR(s.contentOffset.y, 500, 0);
  // Off screen there is no animation to wait for.
  UIScrollView *early = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  early.contentSize = CGSizeMake(100, 900);
  [early setContentOffset:CGPointMake(0, 300) animated:YES];
  NEAR(early.contentOffset.y, 300, 0);
  // Paging.
  UIView *root2 = FreshRoot();
  UIScrollView *pager = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, 402, 300)];
  pager.contentSize = CGSizeMake(402 * 3, 300);
  pager.pagingEnabled = YES;
  [root2 addSubview:pager];
  SIMHostSwipe(CGPointMake(300, 200), CGPointMake(200, 200), 0.1);
  SIMHostAdvance(2);
  NEAR(pager.contentOffset.x, 402, 0.001);
}

static void TestAnimation(void) {
  UIView *root = FreshRoot();
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 100, 50, 50)];
  v.backgroundColor = UIColor.redColor;
  [root addSubview:v];
  SIMHostAdvance(0);
  __block int done = 0;
  [UIView animateWithDuration:0.5 delay:0 options:UIViewAnimationOptionCurveLinear
                   animations:^{ v.center = CGPointMake(225, 125); v.alpha = 0; }
                   completion:^(BOOL f) { done = f ? 1 : -1; }];
  NEAR(v.center.x, 225, 0);  // the model value changes at once
  SIMHostAdvance(0.25);
  NEAR(((CALayer *)v.layer.presentationLayer).position.x, 125, 8);
  CHECK(done == 0);
  SIMHostAdvance(0.4);
  CHECK(done == 1, "%d", done);
  __block BOOL empty = NO;
  [UIView animateWithDuration:0.2 animations:^{} completion:^(BOOL f) { empty = YES; }];
  CHECK(!empty);
  SIMHostAdvance(0.3);
  CHECK(empty);
  done = 0;
  [UIView animateWithDuration:1 delay:0 usingSpringWithDamping:0.5 initialSpringVelocity:0 options:0
                   animations:^{ v.center = CGPointMake(100, 125); } completion:^(BOOL f) { done = f ? 1 : -1; }];
  SIMHostAdvance(0.3);
  [v removeFromSuperview];  // still tells the app that it ended
  SIMHostAdvance(0);
  CHECK(done == -1, "%d", done);
}

#define FRAME(v, x, y, w, h) CHECK(CGRectEqualToRect((v).frame, CGRectMake(x, y, w, h)), "got %@", NSStringFromCGRect((v).frame))
static UIView *Auto(UIView *parent, UIView *v) {
  v.translatesAutoresizingMaskIntoConstraints = NO;
  [parent addSubview:v];
  return v;
}
@interface OwnEdges : UIView @end
@implementation OwnEdges
- (UIEdgeInsets)safeAreaInsets { return UIEdgeInsetsMake(5, 0, 10, 0); }
@end
static void TestAutoLayout(NSString *dir) {
  UIView *root = FreshRoot();
  // Layout guides follow what a class says about its edges, also where the view is off the screen.
  UIView *own = [[OwnEdges alloc] initWithFrame:CGRectMake(0, 1200, 200, 300)], *in = [[UIView alloc] initWithFrame:own.bounds];
  [root addSubview:own]; [own addSubview:in];
  UIView *whole = Auto(in, [UIView new]);
  [NSLayoutConstraint activateConstraints:@[
    [whole.topAnchor constraintEqualToAnchor:in.safeAreaLayoutGuide.topAnchor], [whole.bottomAnchor constraintEqualToAnchor:in.safeAreaLayoutGuide.bottomAnchor],
    [whole.leadingAnchor constraintEqualToAnchor:in.leadingAnchor], [whole.trailingAnchor constraintEqualToAnchor:in.trailingAnchor],
  ]];
  SIMHostAdvance(0);
  FRAME(whole, 0, 5, 200, 285);
  [own removeFromSuperview];
  UIView *a = Auto(root, [UIView new]), *b = Auto(a, [UIView new]);
  NSLayoutConstraint *h = [a.heightAnchor constraintEqualToConstant:100];
  [NSLayoutConstraint activateConstraints:@[
    [a.topAnchor constraintEqualToAnchor:root.safeAreaLayoutGuide.topAnchor constant:8],
    [a.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:16],
    [a.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-16], h,
    [b.centerXAnchor constraintEqualToAnchor:a.centerXAnchor], [b.centerYAnchor constraintEqualToAnchor:a.centerYAnchor],
    [b.widthAnchor constraintEqualToAnchor:a.widthAnchor multiplier:0.5], [b.heightAnchor constraintEqualToAnchor:b.widthAnchor multiplier:0.2],
  ]];
  SIMHostAdvance(0);
  FRAME(a, 16, 70, 370, 100);
  NEAR(b.frame.origin.x, 92.667, 0.001); NEAR(b.frame.origin.y, 31.667, 0.001);  // half points land on whole pixels
  // Without a constraint for its place, a view lies in its superview's corner.
  UIView *lost = Auto(a, [UIView new]), *halfLost = Auto(a, [UIView new]);
  [NSLayoutConstraint activateConstraints:@[
    [lost.widthAnchor constraintEqualToAnchor:a.widthAnchor], [lost.heightAnchor constraintEqualToAnchor:a.heightAnchor],
    [halfLost.widthAnchor constraintEqualToConstant:20], [halfLost.heightAnchor constraintEqualToConstant:20], [halfLost.trailingAnchor constraintEqualToAnchor:a.trailingAnchor],
  ]];
  [root layoutIfNeeded];
  FRAME(lost, 0, 0, 370, 100);
  FRAME(halfLost, 350, 0, 20, 20);
  [lost removeFromSuperview]; [halfLost removeFromSuperview];
  // Animating a constraint: the frame moves inside layoutIfNeeded.
  [UIView animateWithDuration:0.4 animations:^{ h.constant = 200; [root layoutIfNeeded]; }];
  NEAR(a.frame.size.height, 200, 0);
  SIMHostAdvance(0.2);
  CGFloat mid = ((CALayer *)a.layer.presentationLayer).bounds.size.height;
  CHECK(mid > 110 && mid < 190, "%g", mid);

  // Priorities: the strongest wins outright; two weak ones never outvote it.
  UIView *c = Auto(root, [UIView new]);
  NSLayoutConstraint *w1 = [c.widthAnchor constraintEqualToConstant:100], *w2 = [c.widthAnchor constraintEqualToConstant:300], *w3 = [c.widthAnchor constraintEqualToConstant:400];
  w1.priority = 501; w2.priority = 500; w3.priority = 500;
  [NSLayoutConstraint activateConstraints:@[ w1, w2, w3, [c.widthAnchor constraintLessThanOrEqualToConstant:90], [c.heightAnchor constraintEqualToConstant:10] ]];
  [root layoutIfNeeded];
  NEAR(c.frame.size.width, 90, 0);

  // Labels: hugging, compression and wrapping.
  UILabel *l = (UILabel *)Auto(root, [UILabel new]), *r = (UILabel *)Auto(root, [UILabel new]);
  l.text = @"Name"; r.text = @"A long value that has to wrap over several lines to fit beside its name";
  r.numberOfLines = 0;
  [l setContentHuggingPriority:252 forAxis:UILayoutConstraintAxisHorizontal];
  [l setContentCompressionResistancePriority:751 forAxis:UILayoutConstraintAxisHorizontal];
  UIView *below = Auto(root, [UIView new]);
  [NSLayoutConstraint activateConstraints:@[
    [l.leadingAnchor constraintEqualToAnchor:root.layoutMarginsGuide.leadingAnchor], [l.topAnchor constraintEqualToAnchor:a.bottomAnchor constant:10],
    [r.leadingAnchor constraintEqualToAnchor:l.trailingAnchor constant:8], [r.firstBaselineAnchor constraintEqualToAnchor:l.firstBaselineAnchor],
    [r.trailingAnchor constraintEqualToAnchor:root.layoutMarginsGuide.trailingAnchor],
    [below.topAnchor constraintEqualToAnchor:r.bottomAnchor], [below.heightAnchor constraintEqualToConstant:5],
  ]];
  [root layoutIfNeeded];
  NEAR(l.frame.size.width, l.intrinsicContentSize.width, 0.34);
  NEAR(l.frame.origin.x, 16, 0);
  NEAR(CGRectGetMaxX(r.frame), 386, 0.01);
  CHECK(r.frame.size.height > 39, "%@", NSStringFromCGRect(r.frame));
  NEAR(r.frame.size.height, [r sizeThatFits:CGSizeMake(r.frame.size.width, 0)].height, 0.34);
  NEAR(below.frame.origin.y, CGRectGetMaxY(r.frame), 0.01);

  // A required conflict is reported and skipped, not fatal.
  [c.widthAnchor constraintEqualToConstant:500].active = YES;
  [root layoutIfNeeded];
  NEAR(c.frame.size.width, 90, 0);

  // Removing a view drops the constraints that reached it.
  NSUInteger before = root.constraints.count;
  [below removeFromSuperview];
  CHECK(root.constraints.count == before - 1);
  SIMHostAdvance(0);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"autolayout.png"]);
}

static NSUInteger LightPixels(CALayer *l, CGRect in) {
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new]; f.scale = 1;
  UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithSize:l.bounds.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) { [l renderInContext:c.CGContext]; }];
  size_t w = CGImageGetWidth(i.CGImage), h = CGImageGetHeight(i.CGImage);
  uint8_t *px = calloc(w * h, 4); CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(px, w, h, 8, w * 4, space, kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(c, CGRectMake(0, 0, w, h), i.CGImage);
  NSUInteger n = 0;
  for (int y = CGRectGetMinY(in); y < CGRectGetMaxY(in); y++) for (int x = CGRectGetMinX(in); x < CGRectGetMaxX(in); x++) n += px[(y * w + x) * 4 + 3] > 128;
  CGContextRelease(c); CGColorSpaceRelease(space); free(px);
  return n;
}
// Views with a frame of their own are solved alone. That must give what solving the whole window gives, whatever changes in between.
extern BOOL SIMSolveWhole;
static unsigned gDice;
static int Dice(int n) { gDice = gDice * 1103515245 + 12345; return (int)(gDice >> 16 & 0x7fff) % n; }
static void AllFrames(UIView *v, NSMutableArray *into) {
  for (UIView *c in v.subviews) { [into addObject:[NSValue valueWithCGRect:c.frame]]; AllFrames(c, into); }
}
static void TestSolvedAlone(void) {
  int differ = 0;
  for (int seed = 1; seed <= 60; seed++) {
    gDice = seed;
    UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    w.hidden = NO;
    UIView *page = [[UIView alloc] initWithFrame:w.bounds];
    [w addSubview:page];
    NSMutableArray<UIView *> *all = [NSMutableArray arrayWithObject:page];
    NSMutableArray<NSLayoutConstraint *> *cs = [NSMutableArray new];
    void (^place)(UIView *, UIView *) = ^(UIView *v, UIView *in) {
      UIView *to = in;
      while (Dice(4) == 0 && to.superview && to != page) to = to.superview;  // reaches out of the views between
      id item = Dice(3) == 0 ? (Dice(2) ? to.safeAreaLayoutGuide : to.layoutMarginsGuide) : to;
      NSArray *made = @[ [v.leftAnchor constraintEqualToAnchor:[item leftAnchor] constant:Dice(30)], [v.topAnchor constraintEqualToAnchor:[item topAnchor] constant:Dice(300)],
                         Dice(2) ? [v.widthAnchor constraintEqualToConstant:20 + Dice(100)] : [v.widthAnchor constraintEqualToAnchor:[item widthAnchor] multiplier:0.5],
                         [v.heightAnchor constraintEqualToConstant:20 + Dice(200)] ];
      [NSLayoutConstraint activateConstraints:made];
      [cs addObjectsFromArray:made];
    };
    for (int step = 0; step < 40; step++) {
      UIView *v = all[Dice((int)all.count)];
      switch (step < 14 ? 0 : Dice(8)) {
        case 0: case 1: {
          UIView *n = [[UIView alloc] initWithFrame:CGRectMake(Dice(50), Dice(300) / 3.0, 30 + Dice(200), 30 + Dice(300))];
          if (Dice(3) == 0) n.autoresizingMask = UIViewAutoresizingFlexibleWidth | (Dice(2) ? UIViewAutoresizingFlexibleHeight : 0);
          [v addSubview:n];
          if (Dice(2)) { n.translatesAutoresizingMaskIntoConstraints = NO; place(n, v); }
          [all addObject:n];
          break;
        }
        case 2: if (v.translatesAutoresizingMaskIntoConstraints) v.frame = CGRectOffset(CGRectInset(v.frame, 2 - Dice(5), 2 - Dice(5)), Dice(9) - 4, Dice(9) - 4); else v.alpha = 1; if (Dice(3) == 0 && v.translatesAutoresizingMaskIntoConstraints) v.center = CGPointMake(v.center.x + 3, v.center.y); break;
        case 3: case 4: if (cs.count) { NSLayoutConstraint *c = cs[Dice((int)cs.count)]; if (c.active) c.constant += 1 + Dice(9); } break;
        case 5: v.layoutMargins = UIEdgeInsetsMake(Dice(20), Dice(20), Dice(20), Dice(20)); break;
        case 6: if (v != page && v.translatesAutoresizingMaskIntoConstraints) { UIView *up = v.superview; [v removeFromSuperview]; [w layoutIfNeeded]; [up addSubview:v]; for (NSLayoutConstraint *c in cs) if (!c.active) c.active = YES; } break;
        case 7: if (v != page) v.autoresizingMask ^= UIViewAutoresizingFlexibleHeight; break;
      }
      [w layoutIfNeeded];
      NSMutableArray *alone = [NSMutableArray new], *whole = [NSMutableArray new];
      AllFrames(w, alone);
      SIMSolveWhole = YES;
      [w setNeedsUpdateConstraints];
      [w layoutIfNeeded];
      AllFrames(w, whole);
      SIMSolveWhole = NO;
      for (NSUInteger i = 0; i < whole.count; i++) {
        CGRect a = [alone[i] CGRectValue], b = [whole[i] CGRectValue];
        if (fabs(a.origin.x - b.origin.x) + fabs(a.origin.y - b.origin.y) + fabs(a.size.width - b.size.width) + fabs(a.size.height - b.size.height) < 0.01) continue;
        if (differ++ < 4) fprintf(stderr, "seed %d step %d view %d: %s, whole %s\n", seed, step, (int)i, NSStringFromCGRect(a).UTF8String, NSStringFromCGRect(b).UTF8String);
      }
    }
    w.hidden = YES;
  }
  CHECK(differ == 0, "%d frames differ from a solution of the whole window", differ);

  // A badge is as large as what its blur holds, and a cell that nothing changes in rests after one layout.
  UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 200)], *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 30, 12)];
  UIVisualEffectView *badge = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleRegular]];
  [host addSubview:badge]; [badge.contentView addSubview:box];
  badge.translatesAutoresizingMaskIntoConstraints = box.translatesAutoresizingMaskIntoConstraints = NO;
  UIView *in = badge.contentView;
  [NSLayoutConstraint activateConstraints:@[ [box.widthAnchor constraintEqualToConstant:30], [box.heightAnchor constraintEqualToConstant:12],
    [box.leftAnchor constraintEqualToAnchor:in.leftAnchor constant:3], [box.rightAnchor constraintEqualToAnchor:in.rightAnchor constant:-3],
    [box.topAnchor constraintEqualToAnchor:in.topAnchor constant:3], [box.bottomAnchor constraintEqualToAnchor:in.bottomAnchor constant:-3],
    [badge.rightAnchor constraintEqualToAnchor:host.rightAnchor constant:-4], [badge.bottomAnchor constraintEqualToAnchor:host.bottomAnchor constant:-4] ]];
  [host layoutIfNeeded];
  CHECK(CGRectEqualToRect(badge.frame, CGRectMake(160, 178, 36, 18)), "%s", NSStringFromCGRect(badge.frame).UTF8String);
}

static void TestReplicator(void) {
  CAReplicatorLayer *many = [CAReplicatorLayer layer];
  many.frame = CGRectMake(0, 0, 100, 20);
  CALayer *mark = [CALayer layer]; mark.frame = CGRectMake(0, 0, 2, 20); mark.backgroundColor = UIColor.redColor.CGColor;
  [many addSublayer:mark];
  CHECK(many.instanceCount == 1 && LightPixels(many, many.bounds) == 40);
  many.instanceCount = 10; many.instanceTransform = CATransform3DMakeTranslation(10, 0, 0);
  CHECK(LightPixels(many, many.bounds) == 400 && LightPixels(many, CGRectMake(90, 0, 2, 20)) == 40);
  many.instanceAlphaOffset = -0.2;
  CHECK(LightPixels(many, many.bounds) == 120 && fabs(many.instanceAlphaOffset + 0.2) < 1e-6 && many.instanceRedOffset == 0, "%lu", (unsigned long)LightPixels(many, many.bounds));
}
static void TestLooseColumn(void) {
  UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 600)];
  UIView *before = nil, *first = nil;
  for (int i = 0; i < 4; i++) {
    UIView *v = [UIView new]; v.translatesAutoresizingMaskIntoConstraints = NO; [root addSubview:v];
    [v.widthAnchor constraintEqualToAnchor:root.widthAnchor].active = YES; [v.heightAnchor constraintEqualToConstant:88].active = YES;
    if (before) [v.topAnchor constraintEqualToAnchor:before.bottomAnchor constant:10].active = YES; else first = v;
    before = v;
  }
  [root layoutIfNeeded];
  CHECK(first.frame.origin.y == 0 && before.frame.origin.y == 294, "a column that nothing places starts at 0, not %g to %g", first.frame.origin.y, before.frame.origin.y);
  UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  cell.frame = CGRectMake(0, 0, 300, 50);
  cell.imageView.image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 100)] imageWithActions:^(UIGraphicsImageRendererContext *c) {}];
  [cell layoutIfNeeded];
  CHECK(cell.imageView.frame.size.width == 100 && cell.imageView.frame.size.height == 50, "a large picture shrinks to its row");
}
static void TestStacksAndScroll(NSString *dir) {
  UIView *root = FreshRoot();
  NSMutableArray<UIView *> *vs = [NSMutableArray new];
  UIColor *colors[] = {UIColor.systemRedColor, UIColor.systemGreenColor, UIColor.systemBlueColor};
  for (int i = 0; i < 3; i++) {
    UIView *v = [UIView new];
    v.backgroundColor = colors[i];
    [v.heightAnchor constraintEqualToConstant:20 + i * 10].active = YES;
    [vs addObject:v];
  }
  UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:vs];
  s.axis = UILayoutConstraintAxisVertical; s.spacing = 5;
  Auto(root, s);
  [NSLayoutConstraint activateConstraints:@[ [s.topAnchor constraintEqualToAnchor:root.topAnchor constant:100],
    [s.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:20], [s.widthAnchor constraintEqualToConstant:200] ]];
  SIMHostAdvance(0);
  FRAME(s, 20, 100, 200, 100);
  FRAME(vs[2], 0, 60, 200, 40);
  vs[1].hidden = YES;
  SIMHostAdvance(0);
  FRAME(s, 20, 100, 200, 65);
  FRAME(vs[2], 0, 25, 200, 40);
  vs[1].hidden = NO;
  s.axis = UILayoutConstraintAxisHorizontal; s.distribution = UIStackViewDistributionFillEqually; s.alignment = UIStackViewAlignmentCenter; s.spacing = 10;
  SIMHostAdvance(0);
  FRAME(s, 20, 100, 200, 40);
  FRAME(vs[0], 0, 10, 60, 20);
  FRAME(vs[2], 140, 0, 60, 40);
  [vs[1] removeFromSuperview];
  CHECK(s.arrangedSubviews.count == 2);

  // Content size from constraints, and a size measured without a window.
  UIScrollView *sv = (UIScrollView *)Auto(root, [UIScrollView new]);
  UIView *content = Auto(sv, [UIView new]);
  [NSLayoutConstraint activateConstraints:@[
    [sv.topAnchor constraintEqualToAnchor:root.topAnchor constant:200], [sv.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
    [sv.leadingAnchor constraintEqualToAnchor:root.leadingAnchor], [sv.trailingAnchor constraintEqualToAnchor:root.trailingAnchor],
    [content.topAnchor constraintEqualToAnchor:sv.topAnchor], [content.bottomAnchor constraintEqualToAnchor:sv.bottomAnchor constant:-10],
    [content.leadingAnchor constraintEqualToAnchor:sv.contentLayoutGuide.leadingAnchor], [content.trailingAnchor constraintEqualToAnchor:sv.contentLayoutGuide.trailingAnchor],
    [content.widthAnchor constraintEqualToAnchor:sv.frameLayoutGuide.widthAnchor], [content.heightAnchor constraintEqualToConstant:1500] ]];
  SIMHostAdvance(0);
  FRAME(sv, 0, 200, 402, 674);
  CHECK(CGSizeEqualToSize(sv.contentSize, CGSizeMake(402, 1510)), "%@", NSStringFromCGSize(sv.contentSize));
  // The center is that of the frame. So a left edge and the center make a label as wide as the page, and its text wraps.
  UIScrollView *story = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 402, 600)];
  UILabel *text = [UILabel new];
  text.numberOfLines = 0; text.text = [@"" stringByPaddingToLength:300 withString:@"many words " startingAtIndex:0]; text.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:story]; [story addSubview:text];
  [NSLayoutConstraint activateConstraints:@[ [text.leftAnchor constraintEqualToAnchor:story.leftAnchor constant:10], [text.centerXAnchor constraintEqualToAnchor:story.centerXAnchor],
    [text.topAnchor constraintEqualToAnchor:story.topAnchor], [text.bottomAnchor constraintEqualToAnchor:story.bottomAnchor] ]];
  [root layoutIfNeeded];
  CHECK(text.frame.origin.x == 10 && text.frame.size.width == 382 && text.frame.size.height > 60, "%@", NSStringFromCGRect(text.frame));
  [story removeFromSuperview];
  // Only left and top are tied to the content: its size stays what the app set, here a pager of three pages.
  UIScrollView *pages = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 402, 600)];
  UIView *page = [UIView new];
  page.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:pages]; [pages addSubview:page];
  [NSLayoutConstraint activateConstraints:@[ [page.leftAnchor constraintEqualToAnchor:pages.leftAnchor constant:402], [page.topAnchor constraintEqualToAnchor:pages.topAnchor],
    [page.widthAnchor constraintEqualToConstant:402], [page.heightAnchor constraintEqualToAnchor:pages.heightAnchor] ]];
  pages.contentSize = CGSizeMake(1206, 0);
  [root layoutIfNeeded];
  CHECK(CGSizeEqualToSize(pages.contentSize, CGSizeMake(1206, 0)), "%@", NSStringFromCGSize(pages.contentSize));
  CHECK(CGRectEqualToRect(page.frame, CGRectMake(402, 0, 402, 600)), "%@", NSStringFromCGRect(page.frame));
  [page.bottomAnchor constraintEqualToAnchor:pages.bottomAnchor].active = YES;
  [root layoutIfNeeded];
  CHECK(CGSizeEqualToSize(pages.contentSize, CGSizeMake(1206, 600)), "%@", NSStringFromCGSize(pages.contentSize));
  [pages removeFromSuperview];
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 400), 0.1);
  SIMHostAdvance(3);
  CHECK(sv.contentOffset.y > 200);
  FRAME(content, 0, 0, 402, 1500);

  UIView *card = [UIView new];
  UILabel *t = (UILabel *)Auto(card, [UILabel new]);
  t.numberOfLines = 0;
  t.text = @"Some text long enough that it takes more than one line when it is narrow";
  [NSLayoutConstraint activateConstraints:@[ [t.topAnchor constraintEqualToAnchor:card.topAnchor constant:10], [t.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10],
    [t.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:10], [t.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-10] ]];
  CGSize fit = [card systemLayoutSizeFittingSize:CGSizeMake(200, 0) withHorizontalFittingPriority:1000 verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
  NEAR(fit.width, 200, 0);
  NEAR(fit.height, 20 + [t sizeThatFits:CGSizeMake(180, 0)].height, 0.34);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"stack.png"]);
}

static void TestCanvas(NSString *dir) {
  for (NSString *name in CanvasPageNames())
    for (NSString *mode in @[ @"light", @"dark" ]) {
      SIMHostSetDarkMode([mode isEqual:@"dark"]);
      gWindow.rootViewController = CanvasPage(name);
      SIMHostAdvance(0);
      WriteOutput(dir, [NSString stringWithFormat:@"%@-%@", name, mode]);
    }
  SIMHostSetDarkMode(NO);
}

@interface TraitView : UIView
@property(nonatomic) int changes, draws;
@property(nonatomic) CGFloat drawnWhite;
@end
@implementation TraitView
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; self.changes++; }
- (void)drawRect:(CGRect)r { CGFloat w; [UIColor.labelColor getRed:&w green:NULL blue:NULL alpha:NULL]; self.drawnWhite = w; self.draws++; }
@end
static CGFloat Red(CGColorRef c) { return CGColorGetComponents(c)[0]; }
// A label that gets its text while its view is laid out, as many apps do it
@interface RowView : UIView
@property (nonatomic, strong) UILabel *label;
@property (nonatomic) int layouts;
@end
@implementation RowView
- (void)layoutSubviews { [super layoutSubviews]; _layouts++; _label.text = @"Same"; _label.font = [UIFont systemFontOfSize:13]; _label.textAlignment = NSTextAlignmentCenter; }
@end
static void TestSameText(void) {
  UIView *root = FreshRoot();
  RowView *row = [[RowView alloc] initWithFrame:CGRectMake(0, 0, 100, 40)];
  [row addSubview:row.label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 100, 20)]];
  [root addSubview:row];
  for (int i = 0; i < 4; i++) SIMHostAdvance(0);
  CHECK(row.layouts <= 3);
  row.layouts = 0;
  row.label.text = @"Other";
  SIMHostAdvance(0); SIMHostAdvance(0);
  CHECK(row.layouts >= 1 && row.layouts <= 3 && [row.label.text isEqual:@"Same"]);
  row.label.attributedText = [[NSAttributedString alloc] initWithString:@"Same" attributes:@{NSForegroundColorAttributeName : UIColor.redColor}];
  row.label.text = @"Same";
  CHECK(![row.label.attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL] || row.label.attributedText.length == 4);
}
static void TestDarkMode(void) {
  // A layer of all buttons to come does nothing, but there is one.
  CHECK([[(UIView *)[UIButton appearance] layer] isKindOfClass:[CALayer class]]);
  UIView *root = FreshRoot();
  TraitView *v = [[TraitView alloc] initWithFrame:CGRectMake(0, 0, 50, 50)];
  TraitView *pinned = [[TraitView alloc] initWithFrame:CGRectMake(0, 60, 50, 50)];
  v.backgroundColor = pinned.backgroundColor = UIColor.systemBackgroundColor;
  pinned.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
  [root addSubview:v];
  [root addSubview:pinned];
  SIMHostAdvance(0);
  CHECK(v.changes == 0); NEAR(Red(v.layer.backgroundColor), 1, 1e-9); NEAR(v.drawnWhite, 0, 1e-9);
  SIMHostSetDarkMode(YES);
  SIMHostAdvance(0);
  CHECK(v.changes == 1 && v.draws == 2); NEAR(Red(v.layer.backgroundColor), 0, 1e-9); NEAR(v.drawnWhite, 1, 1e-9);
  CHECK(pinned.changes == 0 && pinned.draws == 1); NEAR(Red(pinned.layer.backgroundColor), 1, 1e-9);
  CHECK(v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  UIColor *faded = [UIColor.labelColor colorWithAlphaComponent:0.5];
  NEAR(Red([faded resolvedColorWithTraitCollection:v.traitCollection].CGColor), 1, 1e-9);
  NEAR(Red([faded resolvedColorWithTraitCollection:pinned.traitCollection].CGColor), 0, 1e-9);
  UIColor *accent = [UIColor colorNamed:@"Accent"];
  NEAR(Red([accent resolvedColorWithTraitCollection:pinned.traitCollection].CGColor), 0.5, 1e-9);
  NEAR(Red([accent resolvedColorWithTraitCollection:v.traitCollection].CGColor), 48 / 255.0, 1e-9);
  CHECK([UIColor colorNamed:@"Nothing"] == nil);
  UIImage *i = [UIImage imageNamed:@"DarkPair"];
  CHECK(i.scale == 1 && i.renderingMode == UIImageRenderingModeAlwaysTemplate);
  UIImageView *iv = [[UIImageView alloc] initWithImage:i];
  [root addSubview:iv];
  size_t dark = CGImageGetWidth((__bridge CGImageRef)iv.layer.contents);
  SIMHostSetDarkMode(NO);
  SIMHostAdvance(0);
  CHECK(CGImageGetWidth((__bridge CGImageRef)iv.layer.contents) == dark * 3);
  CHECK(v.changes == 2);
}
static void TestImages(void) {
  UIImage *i = [UIImage imageNamed:@"Pattern"];
  CHECK(i.scale == 3); CHECK([UIImage imageNamed:@"Nothing"] == nil);
  CHECK([UIImage imageWithData:[@"junk" dataUsingEncoding:NSUTF8StringEncoding]] == nil);
  UIImage *made = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(10, 5)] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.redColor setFill];
    [c fillRect:CGRectMake(0, 0, 10, 5)];
    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(1, 1, 3, 3)] fill];
  }];
  CHECK(made.size.width == 10 && made.size.height == 5 && made.scale == 3);
  UIImage *back = [UIImage imageWithData:UIImagePNGRepresentation(made) scale:3];
  UIImage *heic = [UIImage imageWithData:UIImageHEICRepresentation(made) scale:3];
  CHECK(heic != nil && heic.size.width == back.size.width);
  CHECK(back.size.width == 10 && CGImageGetHeight(back.CGImage) == 15);
  UIImageView *v = [[UIImageView alloc] initWithImage:made];
  CHECK(CGSizeEqualToSize(v.bounds.size, made.size) && CGSizeEqualToSize(v.intrinsicContentSize, made.size));
  UIImage *star = [UIImage systemImageNamed:@"star.fill"];
  if (star) {
    UIImage *big = [UIImage systemImageNamed:@"star.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:34]];
    CHECK(star.symbolImage && star.scale == 3 && star.size.width > 15 && star.size.width < 25, "%g", star.size.width);
    NEAR(big.size.width, star.size.width * 2, 2);
    UIImageView *sv = [[UIImageView alloc] initWithImage:star];
    sv.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:34];
    NEAR(sv.intrinsicContentSize.width, big.size.width, 1e-9);
    sv.tintColor = UIColor.redColor;
    CHECK(star.baselineOffsetFromBottom > 0);
  }
  UIBezierPath *p = [UIBezierPath bezierPathWithRect:CGRectMake(0, 0, 10, 10)];
  [p appendPath:[UIBezierPath bezierPathWithRect:CGRectMake(2, 2, 6, 6)]];
  CHECK([p containsPoint:CGPointMake(5, 5)]);
  p.usesEvenOddFillRule = YES;
  CHECK(![p containsPoint:CGPointMake(5, 5)]);
  [p applyTransform:CGAffineTransformMakeTranslation(5, 0)];
  NEAR(p.bounds.origin.x, 5, 1e-9);
}

@interface LogVC : UIViewController
@property(nonatomic, copy) NSString *name;
@end
@implementation LogVC
- (void)viewDidLoad { [super viewDidLoad]; self.view.backgroundColor = UIColor.whiteColor; }
- (void)viewWillAppear:(BOOL)a { Log([NSString stringWithFormat:@"%@ willAppear %d", _name, a]); }
- (void)viewDidAppear:(BOOL)a { Log([NSString stringWithFormat:@"%@ didAppear %d", _name, a]); }
- (void)viewWillDisappear:(BOOL)a { Log([NSString stringWithFormat:@"%@ willDisappear %d", _name, a]); }
- (void)viewDidDisappear:(BOOL)a { Log([NSString stringWithFormat:@"%@ didDisappear %d", _name, a]); }
@end
static LogVC *Named(NSString *n) { LogVC *v = [LogVC new]; v.name = n; v.title = n; return v; }
// Chooses its pages when its view is loaded. Their views come later, so that code which watches what it reads doesn't watch theirs.
@interface LateNav : UINavigationController
@property(nonatomic, strong) UIViewController *page;
@property(nonatomic) BOOL early;
@end
@implementation LateNav
- (void)viewDidLoad { [super viewDidLoad]; self.viewControllers = @[ [UIViewController new] ]; self.viewControllers = @[ _page ]; _early = _page.isViewLoaded; }
@end
static void TestNavigation(void) {
  LateNav *late = [LateNav new];
  late.page = Named(@"Late");
  [late loadViewIfNeeded];
  CHECK(!late.early && late.topViewController == late.page && late.childViewControllers.count == 1);
  [late.view layoutIfNeeded];
  CHECK(late.page.viewIfLoaded.superview != nil && late.childViewControllers.count == 1);
  [gLog removeAllObjects];
  LogVC *a = Named(@"A"), *b = Named(@"B");
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  gWindow.rootViewController = n;
  SIMHostAdvance(0.1);
  CHECK(([gLog isEqualToArray:@[ @"A willAppear 0", @"A didAppear 0" ]]), "%@", gLog);
  CGFloat bar = n.navigationBar.frame.size.height;
  NEAR(a.view.safeAreaInsets.top, 62 + bar, 1e-9);
  [gLog removeAllObjects];
  [n pushViewController:b animated:YES];
  SIMHostAdvance(0.1);
  CHECK(([gLog isEqualToArray:@[ @"A willDisappear 1", @"B willAppear 1" ]]), "%@", gLog);
  CHECK(a.view.window && b.view.window && b.navigationController == n && n.topViewController == b);
  SIMHostAdvance(0.5);
  CHECK(([[gLog subarrayWithRange:NSMakeRange(2, gLog.count - 2)] isEqualToArray:@[ @"A didDisappear 1", @"B didAppear 1" ]]), "%@", gLog);
  CHECK(!a.view.window);
  [gLog removeAllObjects];
  SIMHostTap(Center(@"BackButton"));
  SIMHostAdvance(0.6);
  CHECK(([gLog isEqualToArray:@[ @"B willDisappear 1", @"A willAppear 1", @"B didDisappear 1", @"A didAppear 1" ]]), "%@", gLog);
  CHECK(!b.parentViewController && n.viewControllers.count == 1);
  // Swipe from the edge: a short one springs back, a long one pops.
  [n pushViewController:b animated:NO];
  SIMHostAdvance(0.1);
  SIMHostSwipe(CGPointMake(5, 400), CGPointMake(60, 400), 1);
  SIMHostAdvance(0.5);
  CHECK(n.topViewController == b && b.view.window && !a.view.window);
  [gLog removeAllObjects];
  SIMHostSwipe(CGPointMake(5, 400), CGPointMake(300, 400), 0.3);
  SIMHostAdvance(0.6);
  CHECK(n.topViewController == a && a.view.window && !b.view.window);
  CHECK([gLog.lastObject isEqual:@"A didAppear 1"], "%@", gLog);
  [n setNavigationBarHidden:YES animated:NO];
  SIMHostAdvance(0);
  NEAR(a.view.safeAreaInsets.top, 62, 1e-9);
}

static void TestContacts(NSString *dir) {
  ContactList *list = [ContactList new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:list];
  gWindow.rootViewController = n;
  SIMHostAdvance(0.1);
  WriteOutput(dir, @"contacts-list");
  UITableView *t = list.tableView;
  CGFloat inset = t.adjustedContentInset.top, bar = n.navigationBar.frame.size.height;
  NEAR(inset, CGRectGetMaxY(n.navigationBar.frame), 1e-9);
  NEAR(t.contentOffset.y, -inset, 1e-9);
  CHECK(t.numberOfSections == 15 && t.visibleCells.count >= 5);
  CHECK(SIMHostFindElement(@"Austin"));
  SIMHostTap(Center(@"toggleCities"));
  CHECK(!SIMHostFindElement(@"Austin"));
  SIMHostTap(Center(@"toggleCities"));
  // Scrolling folds the large title away; pulling down brings it back.
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 300), 0.25);
  SIMHostAdvance(2);
  WriteOutput(dir, @"contacts-scrolled");
  NEAR(n.navigationBar.frame.size.height, bar - 52, 1e-9);
  CHECK(t.contentOffset.y > 50);
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 800), 0.1);
  SIMHostAdvance(3);
  NEAR(n.navigationBar.frame.size.height, bar, 1e-6);
  NEAR(t.contentOffset.y, -inset, 1e-6);
  // A small drag must not leave it half open.
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 565), 1);
  SIMHostAdvance(2);
  CGFloat h = n.navigationBar.frame.size.height;
  CHECK(fabs(h - bar) < 1e-6 || fabs(h - bar + 52) < 1e-6, "%g", h);
  t.contentOffset = CGPointMake(0, -inset);
  SIMHostAdvance(0);

  SIMHostTap(Center(@"contact-barnes"));
  SIMHostAdvance(0.15);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"contacts-pushing.png"]);
  SIMHostAdvance(0.6);
  WriteOutput(dir, @"contacts-detail");
  CHECK([SIMHostFindElement(@"name")[@"label"] isEqual:@"Bea Barnes"] && [SIMHostFindElement(@"city-value")[@"label"] isEqual:@"Boston"]);
  SIMHostTap(CGPointMake(30, 80));
  SIMHostAdvance(0.8);
  CHECK(n.topViewController == list && !t.indexPathForSelectedRow);
  NEAR(t.contentOffset.y, -inset, 1e-6);

  // Partial swipe opens Delete, a tap elsewhere closes it, a full swipe deletes.
  CGPoint p = Center(@"contact-aziz");
  SIMHostSwipe(CGPointMake(380, p.y), CGPointMake(290, p.y), 0.4);
  SIMHostAdvance(0.5);
  WriteOutput(dir, @"contacts-swiped");
  CHECK(SIMHostFindElement(@"Delete"));
  SIMHostTap(Center(@"contact-abbott"));
  SIMHostAdvance(0.5);
  CHECK(!SIMHostFindElement(@"Delete") && n.topViewController == list);
  SIMHostSwipe(CGPointMake(380, p.y), CGPointMake(30, p.y), 0.3);
  SIMHostAdvance(0.1);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"contacts-deleting.png"]);
  SIMHostAdvance(0.8);
  CHECK(!SIMHostFindElement(@"contact-aziz") && [t numberOfRowsInSection:0] == 1);
  p = Center(@"contact-abbott");
  SIMHostSwipe(CGPointMake(380, p.y), CGPointMake(290, p.y), 0.4);
  SIMHostAdvance(0.5);
  SIMHostTap(Center(@"Delete"));
  SIMHostAdvance(0.8);
  CHECK(t.numberOfSections == 14 && !SIMHostFindElement(@"contact-abbott"));
  WriteOutput(dir, @"contacts-after-delete");

  NSString *stop = UIScreen.mainScreen.bounds.size.width == 402 ? @"close" : @"Cancel";  // glass from iOS 26
  // Searching from further down: the four results must be in view.
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 200), 0.15);
  SIMHostAdvance(3);
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 500), 1);
  SIMHostAdvance(2);
  CGFloat down = t.contentOffset.y;
  CHECK(down > 200, "%g", down);
  if (SIMHostFindElement(@"Search")) {
    SIMHostTap(Center(@"Search"));
    SIMHostAdvance(0.5);
    SIMHostType(@"an");
    SIMHostAdvance(0.5);
    CHECK(t.numberOfSections == 4 && t.visibleCells.count >= 4, "%d cells at %g", (int)t.visibleCells.count, t.contentOffset.y);
    SIMHostTap(Center(stop));
    SIMHostAdvance(0.5);
  } else CHECK(NO, "no search field");
  t.contentOffset = CGPointMake(0, -inset);
  SIMHostAdvance(0.5);

  // Search: the bar takes the place of the titles, typing filters, Cancel brings everything back.
  SIMHostTap(Center(@"Search"));
  SIMHostAdvance(0.5);
  CHECK(!SIMHostFindElement(@"toggleCities") && SIMHostFindElement(stop));
  SIMHostType(@"an");
  SIMHostAdvance(0.1);
  WriteOutput(dir, @"contacts-search");
  CHECK([list.navigationItem.searchController.searchBar.text isEqual:@"An"]);  // sentences start with a capital
  CHECK(t.numberOfSections == 4 && t.contentOffset.y == -t.adjustedContentInset.top);
  SIMHostTap(Center(@"Clear text"));
  CHECK(t.numberOfSections == 14);
  SIMHostTap(Center(stop));
  SIMHostAdvance(0.5);
  CHECK(SIMHostFindElement(@"toggleCities") && !SIMHostFindElement(stop));
  NEAR(n.navigationBar.frame.size.height, bar, 1e-6);
  NEAR(t.contentOffset.y, -inset, 1e-6);
}

@interface FieldDelegate : NSObject <UITextFieldDelegate>
@end
@implementation FieldDelegate
- (void)textFieldDidBeginEditing:(UITextField *)f { Log(@"begin"); }
- (void)textFieldDidEndEditing:(UITextField *)f { Log(@"end"); }
- (BOOL)textField:(UITextField *)f shouldChangeCharactersInRange:(NSRange)r replacementString:(NSString *)s {
  return [s rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet].length == 0;
}
- (BOOL)textFieldShouldReturn:(UITextField *)f { [f resignFirstResponder]; return YES; }
@end
static void TestTextField(void) {
  UIViewController *vc = [UIViewController new];
  gWindow.rootViewController = vc;
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(50, 200, 120, 34)];
  f.borderStyle = UITextBorderStyleRoundedRect;
  f.placeholder = @"Name";
  f.accessibilityIdentifier = @"field";
  FieldDelegate *d = [FieldDelegate new];
  f.delegate = d;
  [vc.view addSubview:f];
  SIMHostAdvance(0);
  [gLog removeAllObjects];
  __block int changes = 0;
  [f addAction:[UIAction actionWithHandler:^(UIAction *a) { changes++; }] forControlEvents:UIControlEventEditingChanged];
  SIMHostType(@"lost");
  CHECK(!f.hasText && [SIMHostFindElement(@"field")[@"value"] isEqual:@"Name"]);
  SIMHostTap(Center(@"field"));
  CHECK(f.isFirstResponder && f.editing && [gLog isEqualToArray:@[ @"begin" ]]);
  SIMHostType(@"zoë 7is. ok 😀");
  CHECK([f.text isEqual:@"Zoë is. Ok 😀"], "%@", f.text);
  CHECK(changes == 12, "%d", changes);
  SIMHostKey(@"delete"); SIMHostKey(@"delete");
  CHECK([f.text isEqual:@"Zoë is. Ok"], "%@", f.text);
  SIMHostKey(@"left"); SIMHostKey(@"left"); SIMHostType(@"x");
  CHECK([f.text isEqual:@"Zoë is. XOk"], "%@", f.text);
  // A tap puts the caret between letters, two taps pick a word.
  SIMHostAdvance(1);
  SIMHostTap(CGPointMake(58, 217));
  CHECK([f offsetFromPosition:f.beginningOfDocument toPosition:f.selectedTextRange.start] == 0);
  SIMHostTap(CGPointMake(62, 217));
  CHECK([[f textInRange:f.selectedTextRange] isEqual:@"Zoë"], "%@", [f textInRange:f.selectedTextRange]);
  SIMHostKey(@"delete");
  CHECK([f.text isEqual:@" is. XOk"], "%@", f.text);
  SIMHostType(@"\n");
  CHECK(!f.isFirstResponder && [gLog.lastObject isEqual:@"end"]);
  f.secureTextEntry = YES;
  CHECK([SIMHostFindElement(@"field")[@"value"] isEqual:@"••••••••"]);
  // Passwords start with a small letter.
  f.text = @"";
  [f becomeFirstResponder];
  SIMHostType(@"ab");
  CHECK([f.text isEqual:@"ab"], "%@", f.text);
  [f resignFirstResponder];
}

// 1,000 rows whose text wraps, changed in batches.
@interface BigTable : UITableViewController
@property(nonatomic, strong) NSMutableArray<NSString *> *rows;
@property(nonatomic) int made;
@end
@implementation BigTable
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"x"];
  if (!c) { c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"x"]; _made++; }
  c.textLabel.numberOfLines = 0;
  c.textLabel.text = _rows[p.row];
  return c;
}
@end
static void TestTable(void) {
  BigTable *b = [[BigTable alloc] initWithStyle:UITableViewStyleInsetGrouped];
  b.rows = [NSMutableArray new];
  for (int i = 0; i < 1000; i++) [b.rows addObject:[NSString stringWithFormat:@"Row %d%@", i, i % 3 ? @"" : @" with enough words in it that the text has to go on to a second line of the cell"]];
  gWindow.rootViewController = b;
  SIMHostAdvance(0);
  UITableView *t = b.tableView;
  CGRect r0 = [t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]], r1 = [t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:0]];
  CHECK(r0.size.height > r1.size.height && r0.origin.x == 16 && r0.size.width == 370, "%@", NSStringFromCGRect(r0));
  for (int i = 0; i < 5; i++) { SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 100), 0.08); SIMHostAdvance(0.3); }
  SIMHostAdvance(3);
  CHECK(b.made < 30, "%d cells made", b.made);
  [t scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:999 inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:NO];
  SIMHostAdvance(0);
  t.contentOffset = CGPointMake(0, -t.adjustedContentInset.top);
  SIMHostAdvance(0);
  [t performBatchUpdates:^{
    [b.rows removeObjectAtIndex:1];
    [b.rows insertObject:@"New" atIndex:0];
    [t deleteRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:1 inSection:0] ] withRowAnimation:UITableViewRowAnimationFade];
    [t insertRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:0 inSection:0] ] withRowAnimation:UITableViewRowAnimationFade];
  } completion:nil];
  SIMHostAdvance(0.5);
  for (int i = 0; i < 4; i++) {
    UITableViewCell *c = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]];
    CHECK([c.textLabel.text isEqual:b.rows[i]], "%@", c.textLabel.text);
    CHECK(CGRectEqualToRect(c.frame, [t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]]));
  }
  BOOL threw = NO;
  @try { [t deleteRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:0 inSection:0] ] withRowAnimation:UITableViewRowAnimationNone]; }
  @catch (NSException *e) { threw = [e.name isEqual:NSInternalInconsistencyException]; }
  CHECK(threw);

  // A table that hasn't asked for its rows yet: the app adds one, and inserts it.
  BigTable *early = [[BigTable alloc] initWithStyle:UITableViewStylePlain];
  early.rows = [NSMutableArray arrayWithObject:@"First"];
  [early.tableView insertRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:0 inSection:0] ] withRowAnimation:UITableViewRowAnimationAutomatic];
  CHECK([early.tableView numberOfRowsInSection:0] == 1);
  gWindow.rootViewController = early;
  SIMHostAdvance(0);
  CHECK([[early.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].textLabel.text isEqual:@"First"]);
}

static void Both(NSString *dir, NSString *name) {
  SIMHostSetDarkMode(YES);
  SIMHostAdvance(0);
  WriteOutput(dir, [name stringByAppendingString:@"-dark"]);
  SIMHostSetDarkMode(NO);
  SIMHostAdvance(0);
  WriteOutput(dir, [name stringByAppendingString:@"-light"]);
}
// The steps of test-apps/04-settings-uikit/flow.json, then what it doesn't touch.
// The last step of test-apps/04-settings-uikit/flow.json.
static void TestTextSizes(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"settings"];
  UILabel *follows = [UILabel new], *stays = [UILabel new];
  follows.font = stays.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
  follows.adjustsFontForContentSizeCategory = YES;
  UIFont *standard = [UIFont preferredFontForTextStyle:UIFontTextStyleBody compatibleWithTraitCollection:[UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge]];
  UIFont *capped = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:standard maximumPointSize:20 compatibleWithTraitCollection:[UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryAccessibilityLarge]];
  CHECK(standard.pointSize == 17 && capped.pointSize == 20, "a style's font at the standard size can be scaled: %g", capped.pointSize);
  UIFont *own = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:[UIFont boldSystemFontOfSize:17] maximumPointSize:30];
  CHECK([[UIFontMetrics defaultMetrics] scaledFontForFont:[UIFont preferredFontForTextStyle:UIFontTextStyleBody] maximumPointSize:21].pointSize <= 21);
  BOOL refused = NO;
  @try { [[UIFontMetrics defaultMetrics] scaledFontForFont:own]; } @catch (NSException *e) { refused = YES; }
  CHECK(refused);
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[SettingsList new]];
  gWindow.rootViewController = nav;
  [nav.view addSubview:follows]; [nav.view addSubview:stays];
  __block int told = 0;
  id token = [NSNotificationCenter.defaultCenter addObserverForName:UIContentSizeCategoryDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) { told++; }];
  SIMHostSetContentSizeCategory(UIContentSizeCategoryAccessibilityLarge);
  CHECK(told == 1 && UIContentSizeCategoryIsAccessibilityCategory(nav.traitCollection.preferredContentSizeCategory));
  CHECK(follows.font.pointSize == 33 && stays.font.pointSize == 17, "%g %g", follows.font.pointSize, stays.font.pointSize);
  extern UIFont *SIMFontIn(UIFont *, UITraitCollection *);
  own = SIMFontIn(own, nav.traitCollection);
  NEAR(own.pointSize, 30, 1e-6);
  [follows removeFromSuperview]; [stays removeFromSuperview];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:[SettingsList new]];
  SIMHostAdvance(0.1);
  Both(dir, @"accessibility-text-size");
  CHECK(Center(@"Home").y > Center(@"Network").y + 30);
  SIMHostSetContentSizeCategory(UIContentSizeCategoryLarge);
  [NSNotificationCenter.defaultCenter removeObserver:token];

  // The other settings: what changed is told, and the contrast is a trait
  NSMutableArray *changes = [NSMutableArray new];
  id motion = [NSNotificationCenter.defaultCenter addObserverForName:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [changes addObject:@"motion"]; }];
  id contrast = [NSNotificationCenter.defaultCenter addObserverForName:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [changes addObject:@"contrast"]; }];
  UIView *page = gWindow.rootViewController.view;
  CHECK(page.traitCollection.accessibilityContrast == UIAccessibilityContrastNormal && !UIAccessibilityIsReduceMotionEnabled());
  SIMHostSetAccessibility(@"reduce_motion,increase_contrast");
  CHECK(page.traitCollection.accessibilityContrast == UIAccessibilityContrastHigh && UIAccessibilityIsReduceMotionEnabled() && UIAccessibilityDarkerSystemColorsEnabled());
  SIMHostSetAccessibility(@"increase_contrast");
  SIMHostSetAccessibility(@"");
  CHECK(page.traitCollection.accessibilityContrast == UIAccessibilityContrastNormal && !UIAccessibilityIsReduceMotionEnabled());
  CHECK([changes isEqual:(@[ @"motion", @"contrast", @"motion", @"contrast" ])], "%@", changes);
  id bold = [NSNotificationCenter.defaultCenter addObserverForName:UIAccessibilityBoldTextStatusDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [changes addObject:@"bold"]; }];
  SIMHostSetAccessibility(@"bold_text");
  CHECK(page.traitCollection.legibilityWeight == UILegibilityWeightBold && UIAccessibilityIsBoldTextEnabled() && page.traitCollection.accessibilityContrast == UIAccessibilityContrastNormal);
  SIMHostSetAccessibility(@"");
  CHECK(page.traitCollection.legibilityWeight == UILegibilityWeightRegular && [changes.lastObject isEqual:@"bold"] && changes.count == 6, "%@", changes);
  [NSNotificationCenter.defaultCenter removeObserver:bold];
  [NSNotificationCenter.defaultCenter removeObserver:motion]; [NSNotificationCenter.defaultCenter removeObserver:contrast];
}

static void TestSettings(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"settings"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  SettingsList *list = [SettingsList new];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:list];
  SIMHostAdvance(0.1);
  Both(dir, @"initial");
  SIMHostTap(Center(@"wifi")); SIMHostTap(Center(@"Dark")); SIMHostTap(Center(@"Increment")); SIMHostTap(Center(@"Increment"));
  SIMHostAdvance(0.5);
  Both(dir, @"changed");
  CHECK([SIMHostFindElement(@"wifi")[@"value"] isEqual:@"0"] && SIMHostFindElement(@"Off"));
  CHECK([SIMHostFindElement(@"copiesLabel")[@"label"] isEqual:@"Copies: 3"]);
  CHECK([SIMHostFindElement(@"Dark")[@"value"] isEqual:@"1"] && [SIMHostFindElement(@"Auto")[@"value"] isEqual:@"0"]);

  SIMHostSwipe(CGPointMake(30, 700), CGPointMake(30, 300), 0.3);
  SIMHostAdvance(1.5);
  SIMHostTap(Center(@"reset"));
  SIMHostAdvance(0.5);
  Both(dir, @"reset-alert");
  CHECK(list.presentedViewController && list.presentedViewController.presentingViewController == list.navigationController);
  SIMHostTap(CGPointMake(20, 200));  // outside: an alert stays
  SIMHostAdvance(0.5);
  CHECK(list.presentedViewController);
  SIMHostTap(Center(@"Reset"));
  SIMHostAdvance(1);
  Both(dir, @"after-reset");
  CHECK(!list.presentedViewController && [SIMHostFindElement(@"copiesLabel")[@"label"] isEqual:@"Copies: 1"]);

  // Drag the thumb to the end; the table must stay where it is.
  CGFloat y = list.tableView.contentOffset.y;
  CGPoint p = Center(@"volume");
  SIMHostSwipe(p, CGPointMake(p.x + 120, p.y - 40), 0.3);
  CHECK([SIMHostFindElement(@"volumeLabel")[@"label"] isEqual:@"Volume 100%"], "%@", SIMHostFindElement(@"volumeLabel")[@"label"]);
  NEAR(list.tableView.contentOffset.y, y, 1e-9);

  SIMHostTap(Center(@"language"));
  SIMHostAdvance(0.5);
  Both(dir, @"menu");
  SIMHostTap(Center(@"Français"));
  SIMHostAdvance(0.5);
  CHECK([SIMHostFindElement(@"language")[@"label"] isEqual:@"Français"] && !SIMHostFindElement(@"日本語"));

  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:[SettingsList new]];
  SIMHostAdvance(0.1);
  SIMHostTap(Center(@"name"));
  SIMHostType(@"Sam Rivera\n");
  SIMHostAdvance(1);
  Both(dir, @"name-entered");
}

// The steps of test-apps/05-tasks-uikit/flow.json, then a swipe.
static void TestTasks(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"tasks"], *file = [root stringByAppendingPathComponent:@"tasks.json"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  [NSFileManager.defaultManager removeItemAtPath:file error:NULL];
  TaskList *list = [[TaskList alloc] initWithStore:[[TaskStore alloc] initWithFile:file]];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:list];
  SIMHostAdvance(0.1);
  Both(dir, @"empty");
  SIMHostTap(Center(@"add")); SIMHostAdvance(1);
  Both(dir, @"editor");
  CHECK([SIMHostFindElement(@"save")[@"enabled"] isEqual:@NO]);
  SIMHostTap(Center(@"title")); SIMHostType(@"Buy milk"); SIMHostTap(Center(@"notes")); SIMHostType(@"Two bottles");
  SIMHostTap(Center(@"High")); SIMHostTap(Center(@"save")); SIMHostAdvance(1);
  SIMHostTap(Center(@"add")); SIMHostAdvance(1);
  SIMHostTap(Center(@"title")); SIMHostType(@"Call the dentist"); SIMHostTap(Center(@"save")); SIMHostAdvance(1);
  Both(dir, @"two-tasks");
  CHECK([SIMHostFindElement(@"task-1")[@"label"] isEqual:@"Buy milk, Two bottles"] && [SIMHostFindElement(@"task-1")[@"value"] isEqual:@"High"]);
  CHECK(!SIMHostFindElement(@"empty"));
  SIMHostTap(Center(@"task-1")); SIMHostAdvance(1);
  Both(dir, @"first-done");
  SIMHostTap(Center(@"Active")); SIMHostAdvance(1);
  Both(dir, @"active-only");
  CHECK(!SIMHostFindElement(@"task-1") && SIMHostFindElement(@"task-2"));
  list = [[TaskList alloc] initWithStore:[[TaskStore alloc] initWithFile:file]];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:list];
  SIMHostAdvance(0.5);
  Both(dir, @"after-relaunch");
  CHECK(list.collectionView.visibleCells.count == 2);
  CGPoint p = Center(@"task-1");
  SIMHostSwipe(CGPointMake(300, p.y), CGPointMake(200, p.y), 0.3); SIMHostAdvance(0.5);
  Both(dir, @"swiped");
  SIMHostTap(Center(@"Delete")); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"task-1") && SIMHostFindElement(@"task-2") && list.collectionView.visibleCells.count == 1);
}

// The steps of test-apps/06-store-uikit/flow.json.
// A bar that an app draws itself and moves the system's lens over, found by name.
static void TestLiquidLens(NSString *root) {
  if (SIMSystemVersion() < 26) return;
  NSString *dir = [root stringByAppendingPathComponent:@"glass"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  UIViewController *page = [UIViewController new];
  gWindow.rootViewController = page;
  page.view.backgroundColor = UIColor.whiteColor;
  for (int i = 0; i < 12; i++) { UIView *stripe = [[UIView alloc] initWithFrame:CGRectMake(0, 640 + 20 * i, 402, 10)]; stripe.backgroundColor = [UIColor colorWithHue:i / 12.0 saturation:0.5 brightness:1 alpha:1]; [page.view addSubview:stripe]; }
  UIVisualEffectView *bar = [[UIVisualEffectView alloc] initWithEffect:[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]];
  bar.frame = CGRectMake(21, 740, 360, 62);
  bar.layer.cornerRadius = 31;
  [page.view addSubview:bar];
  ((UIGlassEffect *)bar.effect).interactive = YES; bar.effect = bar.effect;
  UIView *holder = [[UIView alloc] initWithFrame:bar.bounds], *chosen = [[UIView alloc] initWithFrame:bar.bounds], *items = [[UIView alloc] initWithFrame:bar.bounds];
  [bar.contentView addSubview:holder];
  UIView *pill = [[UIView alloc] initWithFrame:bar.bounds];
  pill.backgroundColor = [UIColor colorWithWhite:0.85 alpha:1];
  [chosen addSubview:pill];
  for (int i = 0; i < 4; i++) for (UIView *into in @[ chosen, items ]) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(4 + 88 * i, 0, 88, 62)];
    l.text = [NSString stringWithFormat:@"Tab %d", i]; l.textAlignment = NSTextAlignmentCenter; l.textColor = into == chosen ? UIColor.redColor : UIColor.blackColor;
    [into addSubview:l];
  }
  [holder addSubview:chosen];
  UIView *lens = ((UIView * (*)(id, SEL, UIView *))objc_msgSend)([NSClassFromString(@"_UILiquidLensView") alloc], NSSelectorFromString(@"initWithRestingBackground:"), [UIView new]);
  ((void (*)(id, SEL, UIView *))objc_msgSend)(lens, NSSelectorFromString(@"setLiftedContainerView:"), page.view);
  ((void (*)(id, SEL, UIView *))objc_msgSend)(lens, NSSelectorFromString(@"setLiftedContentView:"), chosen);
  ((void (*)(id, SEL, int))objc_msgSend)(lens, NSSelectorFromString(@"setLiftedContentMode:"), 1);
  ((void (*)(id, SEL, int))objc_msgSend)(lens, NSSelectorFromString(@"setStyle:"), 1);
  ((void (*)(id, SEL, BOOL))objc_msgSend)(lens, NSSelectorFromString(@"setWarpsContentBelow:"), YES);
  lens.layer.zPosition = 10;
  [holder addSubview:lens];
  [holder addSubview:items];
  UIView *cut = [UIView new];
  cut.backgroundColor = UIColor.blackColor;
  cut.layer.compositingFilter = @"destOut";
  [holder addSubview:cut];
  void (^place)(CGFloat, CGFloat) = ^(CGFloat x, CGFloat grow) {
    for (UIView *v in @[ lens, cut ]) { v.bounds = CGRectMake(0, 0, 88 + 2 * grow, 54 + 2 * grow); v.center = CGPointMake(x, 31); }
    cut.layer.cornerRadius = 27 + grow;
  };
  __block int done = 0;
  void (^lift)(BOOL, BOOL) = ^(BOOL up, BOOL animated) {
    ((void (*)(id, SEL, BOOL, BOOL, id, id))objc_msgSend)(lens, NSSelectorFromString(@"setLifted:animated:alongsideAnimations:completion:"), up, animated, nil, ^{ done++; });
    pill.hidden = up;
  };
  BOOL (^lifted)(void) = ^{ return ((BOOL (*)(id, SEL))objc_msgSend)(lens, NSSelectorFromString(@"_lifted")); };
  // Where the content is on screen, though the lens moves.
  CGFloat (^still)(void) = ^{ return [chosen.layer.presentationLayer convertPoint:CGPointZero toLayer:holder.layer.presentationLayer].x; };
  place(48, 0);
  SIMHostAdvance(0.1);
  CHECK(!lifted() && fabs(still()) < 0.01);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-rest.png"]);
  lift(NO, NO);
  CHECK(done == 1);
  lift(YES, YES);
  CHECK(lifted() && done == 1);
  [UIView animateWithDuration:0.25 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:^{ place(48 + 176, 4); } completion:nil];
  SIMHostAdvance(0.06);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-moving.png"]);
  CGFloat x = lens.layer.presentationLayer.position.x;
  CHECK(x > 60 && x < 220);
  SIMHostAdvance(1);
  CHECK(done == 2);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-lifted.png"]);
  lift(NO, YES); place(48 + 176, 0);
  SIMHostAdvance(0.05);
  CHECK(done == 2);
  SIMHostAdvance(0.1);
  CHECK(done == 3);  // the glass has faded, so the app's capsule takes over
  SIMHostAdvance(1);
  CHECK(done == 3 && !lifted() && fabs(still()) < 0.01);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-landed.png"]);
  // A stretched lens shows the same content in the same place and size.
  lift(YES, NO);
  lens.transform = CGAffineTransformMakeScale(1.3, 0.8);
  SIMHostAdvance(0.05);
  CGRect whole = [chosen convertRect:chosen.bounds toView:holder];
  CHECK(fabs(whole.size.width - 360) < 0.1 && fabs(whole.size.height - 62) < 0.1);
  lens.transform = CGAffineTransformIdentity;
  lift(NO, NO);
  int before = done;
  // The bar grows under a finger, which its frame doesn't say.
  CGFloat (^wide)(void) = ^{ return bar.layer.presentationLayer.frame.size.width; };
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, 771)); SIMHostAdvance(0.4);
  CHECK(fabs(wide() - 374) < 0.5 && bar.frame.size.width == 360, "%g", wide());
  NSUInteger lit = bar.layer.sublayers.count;
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(100, 771)); SIMHostAdvance(1);
  CHECK(fabs(wide() - 360) < 0.1);
  CHECK(bar.layer.sublayers.count == lit - 2, "%lu", (unsigned long)bar.layer.sublayers.count);  // the light is gone
  // A scale and a turn of the app's own stay.
  bar.transform = CGAffineTransformRotate(CGAffineTransformMakeScale(0.5, 0.5), 0.1);
  CGFloat (^scale)(void) = ^{ CATransform3D t = bar.layer.presentationLayer.transform; return hypot(t.m11, t.m12); };
  SIMHostTouch(UITouchPhaseBegan, 1, bar.center); SIMHostAdvance(0.4);
  CHECK(fabs(scale() - 0.5 * 374 / 360) < 0.001, "%g", scale());
  CHECK(fabs(atan2(bar.layer.presentationLayer.transform.m12, bar.layer.presentationLayer.transform.m11) - 0.1) < 0.001);
  SIMHostTouch(UITouchPhaseEnded, 1, bar.center); SIMHostAdvance(1);
  CHECK(fabs(scale() - 0.5) < 0.001, "%g", scale());
  bar.transform = CGAffineTransformIdentity;
  // Taken away while it moves, it still reports back.
  lift(YES, YES);
  [lens removeFromSuperview];
  CHECK(done == before + 1);
}
static void TestStore(NSString *root) {
  CGFloat corner = [[UIScreen.mainScreen valueForKey:@"_displayCornerRadius"] doubleValue];
  CGRect camera = [[[UIScreen.mainScreen valueForKey:@"_exclusionArea"] valueForKey:@"rect"] CGRectValue];
  BOOL island = SIMScreenSafeArea().top >= 59;
  CHECK((camera.size.width == 125) == island && (!island || (corner >= 55 && fabs(CGRectGetMidX(camera) - UIScreen.mainScreen.bounds.size.width / 2) < 0.01)));
  NSString *dir = [root stringByAppendingPathComponent:@"store"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  NSString *file = [NSBundle.mainBundle.executablePath.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"products.json"];
  gWindow.rootViewController = [[StoreTabs alloc] initWithFile:file];
  SIMHostAdvance(0.5);  // the products arrive through the main dispatch queue
  Both(dir, @"shop");
  if (UIScreen.mainScreen.bounds.size.width == 402) {
    // As in tab-drag-light.mp4: held on Shop, dragged to Cart, let go.
    UITabBarController *tabs = (UITabBarController *)gWindow.rootViewController;
    CGPoint b = Center(@"Cart"), a = CGPointMake(b.x - 86.67, b.y);  // "Shop" is also the page's title
    SIMHostTouch(UITouchPhaseBegan, 1, a); SIMHostAdvance(0.05);
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-lifting.png"]);
    SIMHostAdvance(0.35);
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-shop.png"]);
    for (int i = 1; i <= 60; i++) {
      SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(a.x + (b.x - a.x) * i / 60, a.y)); SIMHostAdvance(1 / 60.0);
      if (i == 30) SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-between.png"]);
    }
    SIMHostAdvance(0.2);
    CHECK(tabs.selectedIndex == 0);
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-cart.png"]);
    SIMHostTouch(UITouchPhaseEnded, 1, b); SIMHostAdvance(0.05);
    CHECK(tabs.selectedIndex == 1);
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"lens-landing.png"]);
    SIMHostAdvance(1);
    SIMHostTap(a); SIMHostAdvance(1);
    CHECK(tabs.selectedIndex == 0);
  }
  CHECK([SIMHostFindElement(@"Shop")[@"role"] length] && SIMHostFindElement(@"featured-1"));
  SIMHostSwipe(CGPointMake(330, 280), CGPointMake(60, 280), 0.3); SIMHostAdvance(1);
  Both(dir, @"carousel-scrolled");
  NEAR([SIMHostFindElement(@"featured-2")[@"frame"][0] doubleValue], 16, 0.4);
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 250), 0.3); SIMHostAdvance(2);
  Both(dir, @"grid-scrolled");

  StoreTabs *tabs = [[StoreTabs alloc] initWithFile:file];
  gWindow.rootViewController = tabs;
  SIMHostAdvance(0.5);
  SIMHostTap(Center(@"featured-1")); SIMHostAdvance(1);
  CHECK(tabs.tabBar.hidden);
  SIMHostTap(Center(@"Increment")); SIMHostAdvance(0.5);
  Both(dir, @"product");
  SIMHostTap(Center(@"addToCart")); SIMHostAdvance(1);
  CHECK(!tabs.tabBar.hidden && tabs.tabBar.superview == tabs.view);
  CHECK([tabs.tabBar.items[1].badgeValue isEqual:@"2"], "%@", tabs.tabBar.items[1].badgeValue);
  Both(dir, @"cart-badge");
  SIMHostTap(Center(@"Cart")); SIMHostAdvance(1);
  CHECK(tabs.selectedIndex == 1);
  Both(dir, @"cart");
  SIMHostTap(Center(@"checkout")); SIMHostAdvance(1);
  Both(dir, @"order-placed");
  SIMHostTap(Center(@"OK")); SIMHostAdvance(1);
  Both(dir, @"cart-empty");
  CHECK(SIMHostFindElement(@"emptyCart") && !tabs.tabBar.items[1].badgeValue);
}

@interface Recorder : UIViewController
@property(nonatomic) NSMutableArray *log;
@end
@implementation Recorder
- (instancetype)init { if ((self = [super init])) _log = [NSMutableArray new]; return self; }
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; [_log addObject:@"willAppear"]; }
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; [_log addObject:@"didAppear"]; }
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; [_log addObject:@"willDisappear"]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [_log addObject:@"didDisappear"]; }
@end
static double Read(UIView *v, SrLayerProperty p) { return [v.layer simNumber:p]; }
static void TestEffects(void) {
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
  glass.tintColor = UIColor.redColor;
  UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:glass];
  glass.tintColor = nil;  // the view has its own copy
  CHECK(((UIGlassEffect *)v.effect).tintColor != nil && v.contentView.superview == v);
  // An app can keep some of the filters of a blur, and then nothing else of it is drawn.
  UIVisualEffectView *soft = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleLight]];
  CALayer *behind = soft.layer.sublayers[0];
  UIView *behindView = (UIView *)behind.delegate;
  CHECK([[behind.filters valueForKey:@"description"] isEqual:(@[ @"colorSaturate", @"gaussianBlur" ])] && Read(behindView, SR_MATERIAL) != 0);
  behind.filters = [behind.filters filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id f, NSDictionary *d) { return [[f description] isEqual:@"gaussianBlur"]; }]];
  NEAR(Read(behindView, SR_MATERIAL), 0, 0); NEAR(Read(behindView, SR_BACKDROP_BLUR_RADIUS), 30, 0); NEAR(Read(behindView, SR_BACKDROP_SATURATION), 1, 0);
  [behind setValue:@12 forKeyPath:@"filters.gaussianBlur.inputRadius"];
  NEAR(Read(behindView, SR_BACKDROP_BLUR_RADIUS), 12, 0); CHECK([[behind valueForKeyPath:@"filters.gaussianBlur.inputRadius"] isEqual:@12]);
  CABasicAnimation *sharpen = [CABasicAnimation animationWithKeyPath:@"filters.gaussianBlur.inputRadius"];
  sharpen.fromValue = @20; sharpen.toValue = @0; sharpen.duration = 1;
  [behind addAnimation:sharpen forKey:@"sharpen"];
  double seen = 0;
  sr_layer_get_presentation(behind.srLayer, SR_BACKDROP_BLUR_RADIUS, sr_layer_convert_time(behind.srLayer, SIMNow()), &seen, 1);
  CHECK(seen > 15);  // the value itself is 12
  [behind removeAllAnimations];
  [soft traitCollectionDidChange:nil];
  NEAR(Read(behindView, SR_MATERIAL), 0, 0);
  soft.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
  CHECK(Read(behindView, SR_MATERIAL) != 0 && Read(behindView, SR_BACKDROP_BLUR_RADIUS) == 0 && behind.filters.count == 2);
  UIGlassContainerEffect *group = [UIGlassContainerEffect new];
  group.spacing = 12;
  UIVisualEffectView *all = [[UIVisualEffectView alloc] initWithEffect:group];
  all.frame = CGRectMake(20, 100, 300, 100);
  v.frame = CGRectMake(10, 10, 120, 40);
  [all.contentView addSubview:v];
  [c.view addSubview:all];
  SIMHostAdvance(0.05);
  UIView *back = v.subviews.firstObject;
  CHECK(back != v.contentView && CGSizeEqualToSize(v.contentView.bounds.size, CGSizeMake(120, 40)));
  NEAR(Read(back, SR_GLASS), SR_GLASS_CLEAR, 0);
  NEAR(Read(all.contentView, SR_GLASS_SPACING), 12, 0);
  NEAR(back.layer.cornerRadius, 20, 0);  // a capsule, unless the view says otherwise
  v.layer.cornerRadius = 8;
  v.effect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
  gWindow.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
  SIMHostAdvance(0.05);
  NEAR(back.layer.cornerRadius, 8, 0);
  CHECK(Read(back, SR_GLASS) == SR_GLASS_REGULAR && Read(back, SR_GLASS_DARK) == 1 && Read(back, SR_MATERIAL) == 0);
  gWindow.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
  // The system's colours change on glass, an app's own don't.
  UIView *fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)], *inner = [[UIView alloc] initWithFrame:fill.bounds];
  UILabel *word = [UILabel new];
  word.text = @"Red"; word.textColor = UIColor.systemRedColor;
  fill.backgroundColor = UIColor.systemRedColor; inner.backgroundColor = UIColor.systemBlueColor;
  [fill addSubview:inner]; [fill addSubview:word];
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == SR_BLEND_NORMAL);
  [v.contentView addSubview:fill];
  const double on = SIMSystemVersion() >= 26 ? SR_BLEND_GLASS_TINT_LIGHT : SR_BLEND_NORMAL, onDark = SIMSystemVersion() >= 26 ? SR_BLEND_GLASS_TINT_DARK : SR_BLEND_NORMAL;
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == on && Read(inner, SR_BACKGROUND_BLEND_MODE) == on && Read(word, SR_BLEND_MODE) == on && Read(fill, SR_BLEND_MODE) == SR_BLEND_NORMAL);
  gWindow.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
  SIMHostAdvance(0.05);
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == onDark && Read(word, SR_BLEND_MODE) == onDark);
  gWindow.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
  SIMHostAdvance(0.05);
  // Also when a view moves out of the glass and back within a window
  [v.superview addSubview:fill];
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == SR_BLEND_NORMAL && Read(inner, SR_BACKGROUND_BLEND_MODE) == SR_BLEND_NORMAL && Read(word, SR_BLEND_MODE) == SR_BLEND_NORMAL);
  [v.contentView addSubview:fill];
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == on && Read(inner, SR_BACKGROUND_BLEND_MODE) == on && Read(word, SR_BLEND_MODE) == on);
  fill.backgroundColor = [UIColor.systemRedColor colorWithAlphaComponent:0.95]; word.textColor = UIColor.redColor;
  CHECK(Read(fill, SR_BACKGROUND_BLEND_MODE) == SR_BLEND_NORMAL && Read(word, SR_BLEND_MODE) == SR_BLEND_NORMAL);
  v.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterial];
  CHECK(Read(inner, SR_BACKGROUND_BLEND_MODE) == SR_BLEND_NORMAL);
  CHECK(Read(back, SR_GLASS) == SR_GLASS_NONE && Read(back, SR_MATERIAL) > 0);
  v.effect = nil;
  CHECK(Read(back, SR_MATERIAL) == 0);
}
// Font features by Apple's numbers: fractions are narrower than three signs, and turning a feature off brings the plain look back.
// Measured on iOS 18.0 and 27.2 (label-probe).
@interface SIMTopBar : NSObject <UINavigationBarDelegate> @end
@implementation SIMTopBar
- (UIBarPosition)positionForBar:(id<UIBarPositioning>)bar { return UIBarPositionTopAttached; }
@end
@interface SIMTabsSeen : UITabBarController @property NSUInteger pages, indexes; @end
@implementation SIMTabsSeen
- (void)setSelectedViewController:(UIViewController *)c { _pages++; [super setSelectedViewController:c]; }
- (void)setSelectedIndex:(NSUInteger)i { _indexes++; [super setSelectedIndex:i]; }
@end
@interface SIMReloadSeen : UITableView @property NSUInteger reloads; @end
@implementation SIMReloadSeen
- (void)reloadData { _reloads++; [super reloadData]; }
@end
@interface SIMGridReloadSeen : UICollectionView @property NSUInteger reloads; @end
@implementation SIMGridReloadSeen
- (void)reloadData { _reloads++; [super reloadData]; }
@end
@interface SIMRowsOfOne : NSObject <UITableViewDataSource>
@end
@implementation SIMRowsOfOne
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 1; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil]; c.textLabel.text = @"One"; return c; }
@end
@interface UIViewController (SIMContentUnderTests)
- (void)simShowContentUnder:(NSNumber *)edges;
@end
static void TestContentUnderBars(void) {
  // A page without a scroll view of UIKit's says itself whether its content goes on under the bars, as SwiftUI's pages do.
  UIViewController *page = [UIViewController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  UITabBarController *t = [UITabBarController new];
  t.viewControllers = @[ n ];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  w.rootViewController = t;
  [w makeKeyAndVisible];
  [w layoutIfNeeded];
  BOOL (^solid)(UIView *) = ^BOOL(UIView *bar) { [w layoutIfNeeded]; return [[bar valueForKey:@"simShowsBackground"] boolValue]; };
  CHECK(!solid(n.navigationBar) && !solid(t.tabBar));
  [page simShowContentUnder:@(UIRectEdgeTop)];
  CHECK(solid(n.navigationBar) && !solid(t.tabBar));
  [page simShowContentUnder:@(UIRectEdgeBottom)];
  CHECK(!solid(n.navigationBar) && solid(t.tabBar));
  [page simShowContentUnder:@0];
  CHECK(!solid(n.navigationBar) && !solid(t.tabBar));
  w.hidden = YES;
}
@interface SIMTitledRows : SIMRowsOfOne
@end
@implementation SIMTitledRows
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return @"Title"; }
@end
static UILabel *SIMLabelSaying(UIView *v, NSString *text);
@interface SIMBarMeasurer : UIViewController { @package CGRect _bar; }
@end
@implementation SIMBarMeasurer
- (void)viewDidLoad { [super viewDidLoad]; _bar = self.navigationController.navigationBar.frame; }
@end
static void TestBarBeforeLayout(void) {
  // The first page can measure the navigation bar while it loads.
  SIMBarMeasurer *page = [SIMBarMeasurer new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  (void)n.view; (void)page.view;
  CHECK(page->_bar.size.width == UIScreen.mainScreen.bounds.size.width && page->_bar.size.height == 44, "%@", NSStringFromCGRect(page->_bar));
  // A black toolbar is dark also in an app that is light.
  CGFloat (^shade)(UIBarStyle) = ^CGFloat(UIBarStyle style) {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 44)]; v.backgroundColor = UIColor.grayColor;
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:v.bounds]; bar.barStyle = style; [v addSubview:bar]; [v layoutIfNeeded];
    __block CGFloat seen = -1;
    (void)[[[UIGraphicsImageRenderer alloc] initWithBounds:v.bounds] imageWithActions:^(UIGraphicsImageRendererContext *c) {
      [v.layer renderInContext:c.CGContext];
      seen = ((const uint8_t *)CGBitmapContextGetData(c.CGContext))[CGBitmapContextGetBytesPerRow(c.CGContext) * 30 + 30 * 4 + 1];
    }];
    return seen;
  };
  CHECK(shade(UIBarStyleDefault) > 150 && shade(UIBarStyleBlack) < 100, "%g %g", shade(UIBarStyleDefault), shade(UIBarStyleBlack));
}
// A path that can't change is its own copy, which some libraries count on when they don't keep theirs.
static void TestFixedPaths(void) {
  CGPathRef p = CGPathCreateWithRect(CGRectMake(0, 0, 9, 9), NULL), c = CGPathCreateCopy(p);
  CGAffineTransform twice = CGAffineTransformMakeScale(2, 2); CGPathRef big = CGPathCreateCopyByTransformingPath(p, &twice);
  CAShapeLayer *l = [CAShapeLayer layer]; l.path = big;
  CHECK(c == p && l.path == big);
  CGMutablePathRef m = CGPathCreateMutable(); CGPathAddRect(m, NULL, CGRectMake(0, 0, 1, 1)); l.path = m;
  CGPathAddRect(m, NULL, CGRectMake(0, 0, 50, 50));
  CHECK(l.path != m && CGPathGetBoundingBox(l.path).size.width == 1);
  CGPathRelease(p); CGPathRelease(c); CGPathRelease(big); CGPathRelease(m);
}
static void TestScrollViewInMovedCard(void) {
  // A text view in a card that slides in from above the screen had room for the safe area at first, and loses it on the way.
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, -400, 300, 300)];
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 100, 300, 70)];
  [card addSubview:t]; [c.view addSubview:card];
  SIMHostAdvance(0.05);
  CHECK(t.adjustedContentInset.top > 0, "%g", t.adjustedContentInset.top);
  card.center = CGPointMake(196, 426);
  SIMHostAdvance(0.05);
  CHECK(t.adjustedContentInset.top == 0 && t.contentOffset.y == 0, "offset %g", t.contentOffset.y);
}
static void TestWrappedButtons(void) {
  // A configured button in a stack grows with a title that wraps, and its texts stay inside.
  for (NSNumber *wide in @[ @900, @220 ]) {
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 1000, 600)];
    UIButtonConfiguration *c = [UIButtonConfiguration filledButtonConfiguration];
    c.title = @"A title that is far too long for one line of this button"; c.subtitle = @"Below"; c.buttonSize = UIButtonConfigurationSizeLarge;
    UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:nil];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ b ]];
    stack.axis = UILayoutConstraintAxisVertical; stack.alignment = UIStackViewAlignmentLeading; stack.translatesAutoresizingMaskIntoConstraints = NO;
    [page addSubview:stack];
    [stack.topAnchor constraintEqualToAnchor:page.topAnchor].active = YES;
    [stack.leadingAnchor constraintEqualToAnchor:page.leadingAnchor].active = YES;
    [stack.widthAnchor constraintEqualToConstant:wide.doubleValue].active = YES;
    [page layoutIfNeeded]; [b layoutIfNeeded];
    CGFloat one = b.intrinsicContentSize.height;
    if (wide.doubleValue > 500) CHECK(fabs(b.frame.size.height - one) < 0.5);
    else CHECK(b.frame.size.height > one + 15);
    CHECK(b.frame.size.width <= wide.doubleValue + 0.5);
    CHECK(CGRectGetMinY(b.titleLabel.frame) >= 0 && CGRectGetMaxY(b.subtitleLabel.frame) <= b.frame.size.height + 0.5);
    CHECK(fabs(stack.frame.size.height - b.frame.size.height) < 0.5);
  }
}
static void TestNarrowTables(void) {
  // Tables at most 320 wide have margins of 16 on iOS 18.
  for (NSNumber *wide in @[ @320, @393 ]) {
    CGFloat side = wide.doubleValue > 320 ? 20 : 16;
    SIMRowsOfOne *rows = [SIMRowsOfOne new];
    UITableView *t = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, wide.doubleValue, 200) style:UITableViewStyleInsetGrouped]; t.dataSource = rows; [t layoutIfNeeded];
    UITableViewCell *c = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]]; [c layoutIfNeeded];
    CHECK(c.frame.origin.x == side); CHECK(c.textLabel.frame.origin.x == side);
  }
  // A table that was narrow at first, as in a storyboard, and its titles, which start where the rows' text does.
  SIMTitledRows *titled = [SIMTitledRows new];
  for (NSNumber *style in @[ @(UITableViewStyleGrouped), @(UITableViewStyleInsetGrouped), @(UITableViewStylePlain) ]) {
    UITableView *t = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 320, 300) style:style.integerValue]; t.dataSource = titled; [t layoutIfNeeded];
    for (NSNumber *wide in @[ @320, @393, @320 ]) {
      t.frame = CGRectMake(0, 0, wide.doubleValue, 300); [t layoutIfNeeded];
      UITableViewCell *c = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]]; [c layoutIfNeeded];
      UIView *h = [t headerViewForSection:0]; [h layoutIfNeeded];
      UILabel *title = SIMLabelSaying(h, style.integerValue == UITableViewStylePlain ? @"Title" : @"TITLE"); CHECK(title != nil);
      CGFloat row = [c.textLabel convertPoint:CGPointZero toView:t].x, want = (wide.doubleValue > 320 ? 20 : 16) * (style.integerValue == UITableViewStyleInsetGrouped ? 2 : 1);
      CHECK(row == want); CHECK(fabs([title convertPoint:CGPointZero toView:t].x - want) < 0.01, "style %@ width %@: %g, want %g", style, wide, [title convertPoint:CGPointZero toView:t].x, want);
    }
  }
}
static UILabel *SIMLabelSaying(UIView *v, NSString *text) {
  if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqual:text]) return (UILabel *)v;
  for (UIView *s in v.subviews) { UILabel *l = SIMLabelSaying(s, text); if (l) return l; }
  return nil;
}
static void TestTallText(void) {
  // A bar moves its small title by what the app asks for.
  UINavigationBar *high = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 0, 393, 44)];
  high.items = @[[[UINavigationItem alloc] initWithTitle:@"Moved"]]; [high layoutIfNeeded];
  UILabel *said = SIMLabelSaying(high, @"Moved"); CHECK(said != nil);
  CGFloat rest = [said convertRect:said.bounds toView:high].origin.y;
  [high setTitleVerticalPositionAdjustment:-5 forBarMetrics:UIBarMetricsDefault]; [high layoutIfNeeded];
  said = SIMLabelSaying(high, @"Moved");
  CHECK(fabs([said convertRect:said.bounds toView:high].origin.y - (rest - 5)) < 0.01);
  CHECK([high titleVerticalPositionAdjustmentForBarMetrics:UIBarMetricsDefault] == -5);
  // A compact date picker that is taller than it needs keeps its fields 36 high in the middle.
  UIDatePicker *when = [[UIDatePicker alloc] initWithFrame:CGRectMake(0, 0, 360, 90)];
  when.preferredDatePickerStyle = UIDatePickerStyleCompact; when.frame = CGRectMake(0, 0, 360, 90); [when layoutIfNeeded];
  UIView *fields = when.subviews.firstObject, *hour = fields.subviews.lastObject; [fields layoutIfNeeded];
  CGRect hourAt = [hour convertRect:hour.bounds toView:when];
  CHECK(fabs(hourAt.origin.y - 27) < 0.01); CHECK(fabs(hourAt.size.height - 36) < 0.01); CHECK(fabs(CGRectGetMaxX(hourAt) - 360) < 0.01);
  // Centers of a scroll view are those of its frame, also for its content, so this one gets a width.
  UIScrollView *around = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 300, 200)];
  UIView *inner = [UIView new]; inner.translatesAutoresizingMaskIntoConstraints = NO; [around addSubview:inner];
  [NSLayoutConstraint activateConstraints:@[
    [inner.leadingAnchor constraintEqualToAnchor:around.leadingAnchor], [inner.trailingAnchor constraintEqualToAnchor:around.trailingAnchor],
    [inner.topAnchor constraintEqualToAnchor:around.topAnchor], [inner.bottomAnchor constraintEqualToAnchor:around.bottomAnchor],
    [inner.centerXAnchor constraintEqualToAnchor:around.centerXAnchor], [inner.heightAnchor constraintEqualToConstant:500]]];
  [around layoutIfNeeded];
  CHECK(CGRectEqualToRect(inner.frame, CGRectMake(0, 0, 300, 500))); CHECK(CGSizeEqualToSize(around.contentSize, CGSizeMake(300, 500)));
  // A text layer takes its font as Core Foundation's type.
  CATextLayer *plain = [CATextLayer layer]; plain.font = (__bridge const void *)[UIFont systemFontOfSize:9];
  CHECK([((__bridge UIFont *)plain.font) isKindOfClass:[UIFont class]]);
  // A new data source doesn't go through an app's own reloadData.
  SIMReloadSeen *list = [[SIMReloadSeen alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  SIMGridReloadSeen *grid = [[SIMGridReloadSeen alloc] initWithFrame:CGRectMake(0, 0, 100, 100) collectionViewLayout:[UICollectionViewFlowLayout new]];
  id anyone = [NSObject new]; list.dataSource = anyone; grid.dataSource = anyone; list.dataSource = nil; grid.dataSource = nil;
  CHECK(list.reloads == 0 && grid.reloads == 0);
  [list reloadData]; [grid reloadData]; CHECK(list.reloads == 1 && grid.reloads == 1);
  // A tap on a tab selects the page, not the index. New titles leave the buttons below an app's own views.
  SIMTabsSeen *tabs = [SIMTabsSeen new];
  UIViewController *one = [UIViewController new], *two = [UIViewController new]; one.title = @"One"; two.title = @"Two";
  tabs.viewControllers = @[one, two];
  UIViewController *before = gWindow.rootViewController; gWindow.rootViewController = tabs; [gWindow layoutIfNeeded];
  UIView *over = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)]; [tabs.tabBar addSubview:over];
  NSUInteger pages = tabs.pages, indexes = tabs.indexes;
  ((void (*)(id, SEL, id))objc_msgSend)(tabs, NSSelectorFromString(@"simTap:"), two.tabBarItem);
  CHECK(tabs.selectedIndex == 1 && tabs.pages == pages + 1 && tabs.indexes == indexes);
  two.tabBarItem.title = @"Other"; [gWindow layoutIfNeeded];
  CHECK(tabs.tabBar.subviews.lastObject == over);
  tabs.selectedIndex = 0; CHECK(tabs.pages == pages + 1 && tabs.selectedViewController == one);
  gWindow.rootViewController = before; [gWindow layoutIfNeeded];
  // A view in a scroll view that is pinned to something outside of it stays in place while the content moves.
  UIView *frame = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
  UIScrollView *moving = [[UIScrollView alloc] initWithFrame:frame.bounds]; moving.contentSize = CGSizeMake(600, 100);
  UIView *floats = [UIView new], *goes = [UIView new];
  floats.translatesAutoresizingMaskIntoConstraints = goes.translatesAutoresizingMaskIntoConstraints = NO;
  [frame addSubview:moving]; [moving addSubview:floats]; [moving addSubview:goes];
  [NSLayoutConstraint activateConstraints:@[[floats.rightAnchor constraintEqualToAnchor:frame.rightAnchor], [floats.topAnchor constraintEqualToAnchor:frame.topAnchor], [floats.widthAnchor constraintEqualToConstant:50], [floats.heightAnchor constraintEqualToConstant:40],
    [goes.leftAnchor constraintEqualToAnchor:moving.leftAnchor constant:10], [goes.topAnchor constraintEqualToAnchor:moving.topAnchor], [goes.widthAnchor constraintEqualToAnchor:frame.widthAnchor], [goes.heightAnchor constraintEqualToConstant:40]]];
  [gWindow.rootViewController.view addSubview:frame]; [frame layoutIfNeeded];
  CHECK(floats.frame.origin.x == 150 && goes.frame.origin.x == 10 && goes.frame.size.width == 200);
  moving.contentOffset = CGPointMake(120, 0); [frame layoutIfNeeded];
  CHECK(floats.frame.origin.x == 270 && goes.frame.origin.x == 10 && CGPointEqualToPoint([floats convertPoint:CGPointZero toView:frame], CGPointMake(150, 0)));
  [frame removeFromSuperview];
  // A new cell has only its content view, as libraries expect that move its subviews.
  UITableViewCell *fresh = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
  CHECK(fresh.subviews.count == 1 && fresh.subviews[0] == fresh.contentView && [NSStringFromClass(fresh.contentView.class) isEqual:@"UITableViewCellContentView"]);
  UIView *under = [UIView new]; fresh.backgroundView = under; [fresh layoutIfNeeded];
  CHECK(fresh.subviews.count > 2 && fresh.subviews[0] == under && [fresh.subviews indexOfObject:fresh.contentView] == 2);
  // A bar that an app places itself ends at its own edges, unless its delegate says that it is attached to the top.
  UINavigationBar *loose = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 60, 393, 44)];
  [gWindow.rootViewController.view addSubview:loose]; [loose layoutIfNeeded];
  UIView *behind = [loose valueForKey:@"_backgroundView"];
  CHECK(CGRectEqualToRect(behind.frame, loose.bounds));
  SIMTopBar *attached = [SIMTopBar new]; loose.delegate = attached; [loose setNeedsLayout]; [loose layoutIfNeeded];
  CHECK(behind.frame.origin.y == -60 && behind.frame.size.height == 104);
  [loose removeFromSuperview];
  // What a getter finds under its own selector, _cmd, is what the setter put under @selector().
  UITapGestureRecognizer *press = [UITapGestureRecognizer new]; press.allowedPressTypes = @[ @4 ];
  UINavigationItem *bar = [UINavigationItem new]; bar.searchBarPlacementAllowsToolbarIntegration = NO;
  CHECK([press.allowedPressTypes isEqual:@[ @4 ]] && !bar.searchBarPlacementAllowsToolbarIntegration);
  UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Sheet" delegate:nil cancelButtonTitle:@"Cancel" destructiveButtonTitle:nil otherButtonTitles:nil];
  [sheet showFromToolbar:[UIToolbar new]]; SIMHostAdvance(0.6);
  CHECK(sheet.visible && SIMHostFindElement(@"Sheet"));
  [sheet dismissWithClickedButtonIndex:0 animated:NO]; SIMHostAdvance(0.3);
  CHECK(!sheet.visible);
  // Nothing to add is nothing wrong, also in a view with a layer of its own.
  UIView *host = [UIView new], *none = nil;
  [host.layer addSublayer:[CALayer new]]; [host addSubview:none]; [host insertSubview:none atIndex:0];
  CHECK(!host.subviews.count);
  CHECK(CGRectGetMaxY(UIScreen.mainScreen.applicationFrame) == UIScreen.mainScreen.bounds.size.height && UIScreen.mainScreen.applicationFrame.origin.y == UIApplication.sharedApplication.statusBarFrame.size.height);
  UIViewController *from = [UIViewController new], *to = [UIViewController new];
  CHECK([[UIStoryboardPopoverSegue alloc] initWithIdentifier:@"p" source:from destination:to].popoverController.contentViewController == to);
  CHECK([[[UINavigationBar new] valueForKey:@"_backgroundView"] isKindOfClass:UIView.class] && NSUnderlinePatternDot == NSUnderlineStylePatternDot);
  UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 200, 16)];
  l.font = [UIFont systemFontOfSize:17]; l.text = @"Hxpg";
  CGRect r = [l textRectForBounds:l.bounds limitedToNumberOfLines:1];
  CHECK(r.origin.y == -2 && r.size.height == 16);
  r = [l textRectForBounds:CGRectMake(0, 0, 200, 30) limitedToNumberOfLines:1];
  CHECK(r.origin.y == 0 && fabs(r.size.height - 20.33) < 0.01);
  CGFloat (^scaled)(UIFontTextStyle, UIContentSizeCategory) = ^CGFloat(UIFontTextStyle s, UIContentSizeCategory c) {
    return [[UIFontMetrics metricsForTextStyle:s] scaledValueForValue:100 compatibleWithTraitCollection:[UITraitCollection traitCollectionWithPreferredContentSizeCategory:c]];
  };
  CHECK(fabs(scaled(UIFontTextStyleBody, UIContentSizeCategoryExtraLarge) - 109) < 0.01);
  CHECK(fabs(scaled(UIFontTextStyleTitle1, UIContentSizeCategoryExtraLarge) - 106) < 0.01);
  CHECK(fabs(scaled(UIFontTextStyleCaption2, UIContentSizeCategoryAccessibilityExtraExtraExtraLarge) - 369.33) < 0.01);
  UITraitCollection *xs = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryExtraSmall];
  CHECK([[UIFontMetrics defaultMetrics] scaledFontForFont:[UIFont systemFontOfSize:20] compatibleWithTraitCollection:xs].pointSize == 17);
}
static void TestFontFeatures(void) {
  CGRect slice, rest;
  CGRectDivide(CGRectMake(10, 20, 100, 50), &slice, &rest, 30, CGRectMaxXEdge);
  CHECK(CGRectEqualToRect(slice, CGRectMake(80, 20, 30, 50)) && CGRectEqualToRect(rest, CGRectMake(10, 20, 70, 50)));
  CGRectDivide(CGRectMake(10, 20, 100, 50), &slice, &rest, 80, CGRectMinYEdge);
  CHECK(CGRectEqualToRect(slice, CGRectMake(10, 20, 100, 50)) && CGRectEqualToRect(rest, CGRectMake(10, 70, 100, 0)));
  CGFloat (^wide)(NSString *, NSArray *) = ^CGFloat(NSString *t, NSArray *f) {
    UIFontDescriptor *d = [[UIFont systemFontOfSize:40].fontDescriptor fontDescriptorByAddingAttributes:@{UIFontDescriptorFeatureSettingsAttribute : f}];
    return [t sizeWithAttributes:@{NSFontAttributeName : [UIFont fontWithDescriptor:d size:0]}].width;
  };
  NSDictionary *(^of)(int, int) = ^NSDictionary *(int type, int selector) { return @{UIFontFeatureTypeIdentifierKey : @(type), UIFontFeatureSelectorIdentifierKey : @(selector)}; };
  NSArray *none = @[], *fraction = @[ of(11, 2) ], *tag = @[ @{@"CTFeatureOpenTypeTag" : @"frac", @"CTFeatureOpenTypeValue" : @1} ];
  CHECK(wide(@"1/2", fraction) < wide(@"1/2", none) - 4);
  CHECK(wide(@"1/2", tag) == wide(@"1/2", fraction));
  CHECK(wide(@"111", @[ of(6, 0) ]) == wide(@"888", @[ of(6, 0) ]));
  UIFontDescriptor *plain = [UIFont systemFontOfSize:40].fontDescriptor;
  CHECK(![[UIFont fontWithDescriptor:[plain fontDescriptorByAddingAttributes:@{UIFontDescriptorFeatureSettingsAttribute : fraction}] size:0] isEqual:[UIFont systemFontOfSize:40]]);
  CHECK([[UIFont fontWithDescriptor:plain size:0] isEqual:[UIFont systemFontOfSize:40]]);
}
static void TestButtons(void) {
  UIButton *lines = [UIButton new];
  [lines setTitle:@"add\nphoto" forState:UIControlStateNormal];
  CGFloat oneLine = lines.intrinsicContentSize.height;
  lines.titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
  CHECK(CGSizeEqualToSize(lines.titleLabel.shadowOffset, CGSizeZero));
  CHECK(lines.titleLabel.numberOfLines == 0 && lines.intrinsicContentSize.height > oneLine + 10);
  UIView *root = FreshRoot();
  UIImage *plus = [UIImage systemImageNamed:@"plus"];
  UIButtonConfiguration *c = [UIButtonConfiguration borderedButtonConfiguration];
  c.title = @"Add"; c.image = plus; c.imagePadding = 6;
  __block int taps = 0;
  UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:[UIAction actionWithHandler:^(UIAction *a) { taps++; }]];
  b.accessibilityIdentifier = @"b";
  [root addSubview:b];
  b.frame = CGRectMake(50, 200, 200, 60);
  SIMHostAdvance(0);
  CGSize z = b.intrinsicContentSize;
  NEAR(z.height, 34.33, 0.01);
  NEAR(z.width, 24 + b.imageView.bounds.size.width + 6 + b.titleLabel.bounds.size.width, 0.4);
  NEAR(CGRectGetMaxX(b.imageView.frame) + 6, b.titleLabel.frame.origin.x, 0.4);
  SIMHostTap(Center(@"b"));
  CHECK(taps == 1);
  c.imagePlacement = NSDirectionalRectEdgeTop;
  c.subtitle = @"To the list";
  b.configuration = c;
  SIMHostAdvance(0);
  CHECK(CGRectGetMaxY(b.imageView.frame) + 5.5 < b.titleLabel.frame.origin.y);
  CHECK([SIMHostFindElement(@"b")[@"label"] isEqual:@"Add, To the list"]);
  c.title = @"Changed after";  // a button keeps its own copy
  CHECK([b.configuration.title isEqual:@"Add"]);
  b.configurationUpdateHandler = ^(UIButton *u) { UIButtonConfiguration *n = u.configuration; n.title = u.enabled ? @"On" : @"Off"; u.configuration = n; };
  CHECK([b.currentTitle isEqual:@"On"]);
  b.enabled = NO;
  CHECK([b.currentTitle isEqual:@"Off"]);

  UIButton *old = [UIButton buttonWithType:UIButtonTypeCustom];
  [old setImage:plus forState:UIControlStateNormal];
  NEAR(old.intrinsicContentSize.height, old.imageView.intrinsicContentSize.height, 0.01);
  [old setImage:[UIImage systemImageNamed:@"minus"] forState:UIControlStateSelected];
  old.selected = YES;
  CHECK(old.currentImage != plus && [old imageForState:UIControlStateNormal] == plus);

  // Tabs: a controller without a navigation bar, the delegate and a second tap.
  UITabBarController *tabs = [UITabBarController new];
  UIViewController *one = [UIViewController new], *two = [UIViewController new];
  one.title = @"One"; two.title = @"Two";
  [tabs loadViewIfNeeded];
  CHECK(tabs.tabBar.frame.size.height > 40 && tabs.tabBar.frame.size.height < 90 && CGRectGetMaxY(tabs.tabBar.frame) == tabs.view.bounds.size.height);
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:one];
  tabs.viewControllers = @[ nav, two ];
  gWindow.rootViewController = tabs;
  SIMHostAdvance(0);
  CHECK([nav.tabBarItem.title isEqual:@"One"] && one.tabBarController == tabs);
  // Pictures in tabs and segments take the color of their text, unless they ask to keep their own.
  UIImage *plain = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(20, 20)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [UIColor.redColor setFill]; [x fillRect:CGRectMake(0, 0, 20, 20)]; }];
  UISegmentedControl *parts = [[UISegmentedControl alloc] initWithItems:@[ plain, [plain imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] ]];
  NSMutableArray<NSNumber *> *modes = [NSMutableArray new];
  for (UIView *part in parts.subviews) for (UIView *v in part.subviews) if ([v isKindOfClass:[UIImageView class]] && ((UIImageView *)v).image) [modes addObject:@(((UIImageView *)v).image.renderingMode)];
  CHECK([parts imageForSegmentAtIndex:0] == plain && [modes containsObject:@(UIImageRenderingModeAlwaysTemplate)] && [modes containsObject:@(UIImageRenderingModeAlwaysOriginal)], "%@", modes);
  [nav pushViewController:[UIViewController new] animated:NO];
  SIMHostTap(Center(@"Two")); SIMHostAdvance(0.1);
  CHECK(tabs.selectedViewController == two && two.view.window && !nav.view.window);
  NEAR(two.view.safeAreaInsets.bottom, 83, 0.01);
  SIMHostTap(Center(@"One")); SIMHostAdvance(0.1);
  CHECK(nav.viewControllers.count == 2);
  SIMHostTap(CGPointMake(Center(@"Two").x - 86, Center(@"Two").y)); SIMHostAdvance(1);
  CHECK(nav.viewControllers.count == 1);
}

// Flow layout and batch updates.
@interface GridSource : NSObject <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property(nonatomic) NSMutableArray<NSMutableArray<NSString *> *> *rows;
@property(nonatomic) NSIndexPath *picked;
@end
@implementation GridSource
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return (NSInteger)_rows.count; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return (NSInteger)_rows[(NSUInteger)s].count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *v = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  v.accessibilityIdentifier = _rows[(NSUInteger)p.section][(NSUInteger)p.item];
  return v;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)c viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  UICollectionReusableView *v = [c dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"h" forIndexPath:p];
  v.accessibilityIdentifier = [NSString stringWithFormat:@"head-%d", (int)p.section];
  return v;
}
- (void)collectionView:(UICollectionView *)c didSelectItemAtIndexPath:(NSIndexPath *)p { _picked = p; }
@end
static NSString *Shown(UICollectionView *c) {
  NSMutableArray *a = [NSMutableArray new];
  for (NSIndexPath *p in [c.indexPathsForVisibleItems sortedArrayUsingSelector:@selector(compare:)]) [a addObject:[c cellForItemAtIndexPath:p].accessibilityIdentifier ?: @"?"];
  return [a componentsJoinedByString:@" "];
}
static void TestFlow(void) {
  UIView *root = FreshRoot();
  UICollectionViewFlowLayout *flow = [UICollectionViewFlowLayout new];
  flow.itemSize = CGSizeMake(80, 40);
  flow.minimumInteritemSpacing = 10; flow.minimumLineSpacing = 12;
  flow.sectionInset = UIEdgeInsetsMake(5, 20, 7, 20);
  flow.headerReferenceSize = CGSizeMake(0, 30);
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, 300, 400) collectionViewLayout:flow];
  c.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  [c registerClass:[UICollectionReusableView class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
  GridSource *g = [GridSource new];
  g.rows = [@[ [@[ @"a", @"b", @"c", @"d" ] mutableCopy], [@[ @"x", @"y" ] mutableCopy] ] mutableCopy];
  c.dataSource = g; c.delegate = g;
  [root addSubview:c];
  SIMHostAdvance(0);
  NSIndexPath *(^at)(NSInteger, NSInteger) = ^(NSInteger s, NSInteger i) { return [NSIndexPath indexPathForItem:i inSection:s]; };
  // 260 free, three 80 wide items, so 10 between them.
  CGRect f = [c layoutAttributesForItemAtIndexPath:at(0, 1)].frame;
  NEAR(f.origin.x, 110, 0.01); NEAR(f.origin.y, 35, 0.01);
  f = [c layoutAttributesForItemAtIndexPath:at(0, 3)].frame;
  NEAR(f.origin.x, 20, 0.01); NEAR(f.origin.y, 87, 0.01);
  f = [c layoutAttributesForItemAtIndexPath:at(1, 0)].frame;
  NEAR(f.origin.y, 87 + 40 + 7 + 30 + 5, 0.01);
  NEAR(c.contentSize.height, 169 + 40 + 7, 0.01);
  CHECK([Shown(c) isEqual:@"a b c d x y"], "%@", Shown(c));
  SIMHostTap(Center(@"y"));
  CHECK([g.picked isEqual:at(1, 1)], "%@", g.picked);
  UICollectionViewCell *d = [c cellForItemAtIndexPath:at(0, 3)];
  __block BOOL done = NO;
  // A cell keeps the list's size, also when its own code wants nothing but constraints, as JSQMessagesViewController's cells do.
  UIView *inner = [UIView new]; d.translatesAutoresizingMaskIntoConstraints = inner.translatesAutoresizingMaskIntoConstraints = NO; [d.contentView addSubview:inner];
  [NSLayoutConstraint activateConstraints:@[ [inner.widthAnchor constraintEqualToConstant:10], [inner.topAnchor constraintEqualToAnchor:d.contentView.topAnchor], [inner.bottomAnchor constraintEqualToAnchor:d.contentView.bottomAnchor], [inner.trailingAnchor constraintEqualToAnchor:d.contentView.trailingAnchor] ]];
  SIMHostAdvance(0);
  CHECK(CGRectEqualToRect(d.frame, CGRectMake(20, 87, 80, 40)) && CGRectEqualToRect(inner.frame, CGRectMake(70, 0, 10, 40)), "%@ %@", NSStringFromCGRect(d.frame), NSStringFromCGRect(inner.frame));
  [c performBatchUpdates:^{
    [g.rows[0] removeObjectAtIndex:0];
    [g.rows[0] insertObject:@"n" atIndex:3];
    [c deleteItemsAtIndexPaths:@[ at(0, 0) ]];
    [c insertItemsAtIndexPaths:@[ at(0, 3) ]];
  } completion:^(BOOL f) { done = YES; }];
  SIMHostAdvance(1);
  CHECK(done);
  CHECK([Shown(c) isEqual:@"b c d n x y"], "%@", Shown(c));
  CHECK([c cellForItemAtIndexPath:at(0, 2)] == d);
  CHECK([c.indexPathsForSelectedItems isEqual:@[ at(1, 1) ]], "%@", c.indexPathsForSelectedItems);
  NSString *m = g.rows[1][0]; [g.rows[1] removeObjectAtIndex:0]; [g.rows[0] insertObject:m atIndex:0];
  [c moveItemAtIndexPath:at(1, 0) toIndexPath:at(0, 0)];
  SIMHostAdvance(1);
  CHECK([Shown(c) isEqual:@"x b c d n y"], "%@", Shown(c));
  [g.rows removeObjectAtIndex:0];
  [c deleteSections:[NSIndexSet indexSetWithIndex:0]];
  SIMHostAdvance(1);
  CHECK([Shown(c) isEqual:@"y"], "%@", Shown(c));
  CHECK([c supplementaryViewForElementKind:UICollectionElementKindSectionHeader atIndexPath:at(0, 0)] != nil);
  // Sideways, with more items than fit.
  NSMutableArray *many = [NSMutableArray new];
  for (int i = 0; i < 50; i++) [many addObject:[NSString stringWithFormat:@"i%d", i]];
  g.rows = [@[ many ] mutableCopy];
  flow.scrollDirection = UICollectionViewScrollDirectionHorizontal;
  flow.headerReferenceSize = CGSizeZero;
  c.frame = CGRectMake(0, 100, 300, 60);
  [c reloadData];
  SIMHostAdvance(0);
  NEAR(c.contentSize.width, 40 + 50 * 80 + 49 * 12, 0.01);
  CHECK(c.visibleCells.count < 7, "%d", (int)c.visibleCells.count);
  [c scrollToItemAtIndexPath:at(0, 20) atScrollPosition:UICollectionViewScrollPositionLeft animated:NO];
  SIMHostAdvance(0);
  NEAR(c.contentOffset.x, 20 + 20 * 92, 0.01);
  CHECK([c cellForItemAtIndexPath:at(0, 20)] != nil && ![c cellForItemAtIndexPath:at(0, 0)]);
  // Scrolling to the end of new data doesn't wait for the next layout.
  for (int i = 50; i < 60; i++) [many addObject:[NSString stringWithFormat:@"i%d", i]];
  [c reloadData];
  CGFloat whole = c.collectionViewLayout.collectionViewContentSize.width;
  [c scrollRectToVisible:CGRectMake(whole - 1, 0, 1, 1) animated:NO];
  SIMHostAdvance(0);
  NEAR(c.contentOffset.x, whole - 300, 0.01);
}

// The labels in the viewer's tree that can be used, or those that something in front covers
static void CollectLabels(NSDictionary *d, BOOL covered, BOOL want, NSMutableArray *to) {
  covered |= [d[@"covered"] boolValue];
  if (covered == want && [d[@"label"] isKindOfClass:[NSString class]] && [d[@"role"] isEqual:@"button"]) [to addObject:d[@"label"]];
  for (NSDictionary *k in d[@"children"]) CollectLabels(k, covered, want, to);
}
static NSString *Buttons(BOOL covered) {
  SIMHostAdvance(1);
  NSMutableArray *a = [NSMutableArray new];
  CollectLabels(SIMHostTreeForViewer(), NO, covered, a);
  return [a componentsJoinedByString:@","];
}
static UIButton *Plain(NSString *title, CGFloat y, UIView *in) {
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b setTitle:title forState:UIControlStateNormal]; b.frame = CGRectMake(20, y, 200, 44); [in addSubview:b];
  return b;
}
static void TestCovered(void) {
  UIViewController *page = [UIViewController new], *sheet = [UIViewController new];
  gWindow.rootViewController = page;
  UIButton *menu = Plain(@"Save", 200, page.view);
  Plain(@"Send", 100, sheet.view);
  CHECK([Buttons(NO) isEqual:@"Save"] && ![Buttons(YES) length]);
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Sure?" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:nil]];
  [page presentViewController:a animated:YES completion:nil];
  CHECK([Buttons(NO) isEqual:@"Save"] && [Buttons(YES) isEqual:@"Save"], "%@ / %@", Buttons(NO), Buttons(YES));
  CHECK(![[SIMHostAccessibilityTree() description] containsString:@"covered"]);  // only the viewer's
  [page dismissViewControllerAnimated:YES completion:nil];
  CHECK([Buttons(NO) isEqual:@"Save"] && ![Buttons(YES) length]);
  // A sheet, and an alert over it
  [page presentViewController:sheet animated:YES completion:nil];
  CHECK([Buttons(NO) isEqual:@"Send"] && [Buttons(YES) isEqual:@"Save"], "%@ / %@", Buttons(NO), Buttons(YES));
  a = [UIAlertController alertControllerWithTitle:@"Sure?" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
  [sheet presentViewController:a animated:YES completion:nil];
  CHECK([Buttons(NO) isEqual:@"OK"] && [Buttons(YES) isEqual:@"Save,Send"], "%@ / %@", Buttons(NO), Buttons(YES));
  [page dismissViewControllerAnimated:NO completion:nil];
  // One that leaves the page usable at half its height
  sheet = [UIViewController new]; Plain(@"Send", 100, sheet.view);
  UISheetPresentationController *c = sheet.sheetPresentationController;
  c.detents = @[ UISheetPresentationControllerDetent.mediumDetent, UISheetPresentationControllerDetent.largeDetent ];
  c.largestUndimmedDetentIdentifier = UISheetPresentationControllerDetentIdentifierMedium;
  [page presentViewController:sheet animated:YES completion:nil];
  CHECK([Buttons(NO) isEqual:@"Save,Send"] && ![Buttons(YES) length], "%@ / %@", Buttons(NO), Buttons(YES));
  c.selectedDetentIdentifier = UISheetPresentationControllerDetentIdentifierLarge;
  CHECK([Buttons(NO) isEqual:@"Send"] && [Buttons(YES) isEqual:@"Save"], "%@ / %@", Buttons(NO), Buttons(YES));
  [page dismissViewControllerAnimated:NO completion:nil];
  // One as high as its content, which is known only for the sheet's width, and which grows while the sheet opens
  sheet = [UIViewController new];
  UIView *tall = [UIView new];
  tall.translatesAutoresizingMaskIntoConstraints = NO;
  [sheet.view addSubview:tall];
  [tall.topAnchor constraintEqualToAnchor:sheet.view.topAnchor].active = YES;
  [tall.leadingAnchor constraintEqualToAnchor:sheet.view.leadingAnchor].active = YES;
  [tall.trailingAnchor constraintEqualToAnchor:sheet.view.trailingAnchor].active = YES;
  NSLayoutConstraint *height = [tall.heightAnchor constraintEqualToAnchor:tall.widthAnchor multiplier:0.5];
  height.active = YES;
  c = sheet.sheetPresentationController;
  __weak UISheetPresentationController *its = c;
  c.detents = @[ [UISheetPresentationControllerDetent customDetentWithIdentifier:@"content" resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> x) {
    UIView *v = its.presentedViewController.view;
    if (!v.superview) { CGRect f = v.frame; f.size.width = its.frameOfPresentedViewInContainerView.size.width; v.frame = f; [v layoutIfNeeded]; }
    return tall.bounds.size.height;
  }] ];
  [page presentViewController:sheet animated:YES completion:nil];
  CGFloat safe = gWindow.safeAreaInsets.bottom, wide = gWindow.bounds.size.width;
  CHECK(fabs(sheet.view.bounds.size.height - wide / 2 - safe) < 1, "a sheet as high as its content: %f, not %f", sheet.view.bounds.size.height, wide / 2 + safe);
  height.active = NO;
  [tall.heightAnchor constraintEqualToConstant:300].active = YES;
  [sheet.view layoutIfNeeded];
  [c invalidateDetents];
  SIMHostAdvance(0.6); SIMHostAdvance(0.6);
  CHECK(fabs(sheet.view.bounds.size.height - 300 - safe) < 1, "which grew while it opened: %f", sheet.view.bounds.size.height);
  [page dismissViewControllerAnimated:NO completion:nil];
  menu.menu = [UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"Copy" image:nil identifier:nil handler:^(UIAction *x) {}] ]];
  menu.showsMenuAsPrimaryAction = YES;
  __block int ups = 0, cancels = 0;
  [menu addAction:[UIAction actionWithHandler:^(UIAction *x) { ups++; }] forControlEvents:UIControlEventTouchUpInside];
  [menu addAction:[UIAction actionWithHandler:^(UIAction *x) { cancels++; }] forControlEvents:UIControlEventTouchCancel];
  CHECK([Buttons(NO) isEqual:@"Save"]);
  SIMHostTap(CGPointMake(120, 222));
  CHECK(ups == 0 && cancels == 1, "the menu takes the touch: %d %d", ups, cancels);
  CHECK([Buttons(NO) isEqual:@"Copy"] && [Buttons(YES) isEqual:@"Save"], "%@ / %@", Buttons(NO), Buttons(YES));
  SIMHostTap(CGPointMake(120, 700));
  CHECK([Buttons(NO) isEqual:@"Save"] && ![Buttons(YES) length]);
}
// Asks as it leaves the window whether another page may come. SwiftUI's onDisappear runs there.
@interface LeavingView : UIView @property(nonatomic, weak) UIViewController *page; @property(nonatomic) BOOL wasFree; @end
@implementation LeavingView
- (void)didMoveToWindow { [super didMoveToWindow]; if (!self.window) self.wasFree = !self.page.presentedViewController; }
@end
static void TestNextPageWhileOneLeaves(void) {
  UIViewController *a = [UIViewController new], *b = [UIViewController new];
  gWindow.rootViewController = a; SIMHostAdvance(0);
  LeavingView *v = [LeavingView new]; v.page = a; [b.view addSubview:v];
  for (int animated = 0; animated < 2; animated++) {
    [a presentViewController:b animated:animated completion:nil]; SIMHostAdvance(1);
    v.wasFree = NO;
    [a dismissViewControllerAnimated:animated completion:nil]; SIMHostAdvance(1);
    CHECK(v.wasFree && !b.view.window, "animated: %d", animated);
  }
}
static void TestPresenting(NSString *dir) {
  Recorder *a = [Recorder new], *b = [Recorder new];
  a.view.backgroundColor = UIColor.systemTealColor;
  b.view.backgroundColor = UIColor.systemBackgroundColor;
  gWindow.rootViewController = a;
  SIMHostAdvance(0);
  __block int done = 0;
  // A sheet leaves the screen below in place; full screen takes it away.
  [a presentViewController:b animated:YES completion:^{ done++; }];
  SIMHostAdvance(1);
  Both(dir, @"sheet");
  CHECK(done == 1 && a.presentedViewController == b && b.presentingViewController == a);
  CHECK(a.log.count == 2 && [b.log isEqual:(@[ @"willAppear", @"didAppear" ])], "%@ %@", a.log, b.log);
  CHECK(b.view.safeAreaInsets.top == 0);
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 340), 0.6);  // springs back
  SIMHostAdvance(1);
  CHECK(a.presentedViewController == b);
  SIMHostSwipe(CGPointMake(200, 200), CGPointMake(200, 750), 0.3);
  SIMHostAdvance(1);
  CHECK(!a.presentedViewController && !b.view.window && b.log.count == 4, "%@", b.log);
  CHECK(CGAffineTransformIsIdentity(a.view.superview.transform));

  [a.log removeAllObjects];
  b.modalPresentationStyle = UIModalPresentationFullScreen;
  [a presentViewController:b animated:YES completion:nil];
  // Dismissing before it has arrived waits for it.
  SIMHostAdvance(0.1);
  [b dismissViewControllerAnimated:YES completion:^{ done++; }];
  SIMHostAdvance(1.5);
  CHECK(done == 2 && !a.presentedViewController);
  CHECK([a.log isEqual:(@[ @"willDisappear", @"didDisappear", @"willAppear", @"didAppear" ])], "%@", a.log);
  [a presentViewController:b animated:NO completion:^{ done++; }];
  CHECK(done == 3 && b.view.window);
  [a dismissViewControllerAnimated:NO completion:nil];
  CHECK(!b.view.window);

  __block NSString *typed = nil;
  UIAlertController *q = [UIAlertController alertControllerWithTitle:@"Rename" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [q addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"Name"; f.accessibilityIdentifier = @"rename"; }];
  __weak UIAlertController *weak = q;
  for (NSString *t in @[ @"Save", @"Save a Copy", @"Cancel" ])
    [q addAction:[UIAlertAction actionWithTitle:t style:[t isEqual:@"Cancel"] ? UIAlertActionStyleCancel : UIAlertActionStyleDefault handler:^(UIAlertAction *x) { typed = weak.textFields[0].text; }]];
  [a presentViewController:q animated:YES completion:nil];
  SIMHostAdvance(0.5);
  SIMHostType(@"Bob");
  SIMHostAdvance(0.1);
  Both(dir, @"alert-field");
  CHECK([SIMHostFindElement(@"Cancel")[@"frame"][1] doubleValue] > [SIMHostFindElement(@"Save a Copy")[@"frame"][1] doubleValue]);
  SIMHostTap(Center(@"Save"));
  SIMHostAdvance(0.5);
  CHECK([typed isEqual:@"Bob"], "%@", typed);

  if (SIMSystemVersion() >= 27) {
    // The preferred action's fill isn't the plain tint. These are the colours in test app 11's prompt on iOS 27.2.
    UIAlertController *r = [UIAlertController alertControllerWithTitle:@"New Folder" message:nil preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction *save = [UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:nil];
    [r addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [r addAction:save];
    r.preferredAction = save;
    [a presentViewController:r animated:YES completion:nil];
    SIMHostAdvance(0.5);
    UIView *button = [a.view.window hitTest:Center(@"Save") withEvent:nil];
    const CGFloat want[2][3] = {{0, 130, 247}, {24, 169, 255}};
    for (int dark = 0; dark < 2; dark++) {
      CGFloat c[4] = {-1, -1, -1, -1};
      [[button.backgroundColor resolvedColorWithTraitCollection:[UITraitCollection traitCollectionWithUserInterfaceStyle:dark ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight]] getRed:c green:c + 1 blue:c + 2 alpha:c + 3];
      for (int i = 0; i < 3; i++) NEAR(c[i] * 255, want[dark][i], 1.5);
    }
    SIMHostTap(Center(@"Save"));
    SIMHostAdvance(0.5);
  }

  UIAlertController *s = [UIAlertController alertControllerWithTitle:nil message:@"Pick one" preferredStyle:UIAlertControllerStyleActionSheet];
  [s addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:nil]];
  __block BOOL cancelled = NO;
  [s addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x) { cancelled = YES; }]];
  [a presentViewController:s animated:YES completion:nil];
  SIMHostAdvance(0.5);
  Both(dir, @"action-sheet");
  SIMHostTap(CGPointMake(200, 200));
  SIMHostAdvance(0.5);
  CHECK(cancelled && !a.presentedViewController);
}
// The swipe that recorded Apple's screens: iOS sees none of the first 0.14 s, then a finger that has come a quarter of the way.
static void CaptureSwipe(CGPoint a, CGPoint b) {
  SIMHostTouch(UITouchPhaseBegan, 0, a);
  for (int i = 1; i <= 35; i++) {
    SIMHostAdvance(0);
    double f = i < 9 ? 0 : 0.25 + 0.75 * (i - 9) / 26;
    SIMHostTouch(i == 35 ? UITouchPhaseEnded : UITouchPhaseMoved, 0, CGPointMake(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f));
  }
  SIMHostAdvance(0);
}
// Measures from test-apps/scroll-probe.
// Text that has to go around something, or whose glyphs a delegate or subclass changes
@interface LayoutSpy : NSObject <NSLayoutManagerDelegate> @end
@implementation LayoutSpy { @public BOOL _hides, _sets; NSUInteger _asked; }
- (BOOL)respondsToSelector:(SEL)s {
  if (s == @selector(layoutManager:shouldGenerateGlyphs:properties:characterIndexes:font:forGlyphRange:)) return _hides;
  if (s == @selector(layoutManager:shouldSetLineFragmentRect:lineFragmentUsedRect:baselineOffset:inTextContainer:forGlyphRange:)) return _sets;
  return [super respondsToSelector:s];
}
- (NSUInteger)layoutManager:(NSLayoutManager *)l shouldGenerateGlyphs:(const CGGlyph *)g properties:(const NSGlyphProperty *)p characterIndexes:(const NSUInteger *)c font:(UIFont *)f forGlyphRange:(NSRange)r {
  _asked += r.length;
  NSGlyphProperty *q = malloc(r.length * sizeof *q);
  for (NSUInteger i = 0; i < r.length; i++) q[i] = [l.textStorage.string characterAtIndex:c[i]] == '*' ? NSGlyphPropertyNull : p[i];
  [l setGlyphs:g properties:q characterIndexes:c font:f forGlyphRange:r];
  free(q);
  return r.length;
}
- (BOOL)layoutManager:(NSLayoutManager *)l shouldSetLineFragmentRect:(inout CGRect *)f lineFragmentUsedRect:(inout CGRect *)u baselineOffset:(inout CGFloat *)b inTextContainer:(NSTextContainer *)c forGlyphRange:(NSRange)r { f->size.height = 40; *b = 30; return YES; }
@end
@interface GlyphSpy : NSLayoutManager @end
@implementation GlyphSpy { @public NSInteger _shown; }
- (void)showCGGlyphs:(const CGGlyph *)g positions:(const CGPoint *)p count:(NSInteger)n font:(UIFont *)f textMatrix:(CGAffineTransform)m attributes:(NSDictionary *)a inContext:(CGContextRef)c {
  _shown += n;
  [super showCGGlyphs:g positions:p count:n font:f textMatrix:m attributes:a inContext:c];
}
@end
@interface PlainShape : NSTextContainer @end
@implementation PlainShape
- (CGRect)lineFragmentRectForProposedRect:(CGRect)r atIndex:(NSUInteger)i writingDirection:(NSWritingDirection)d remainingRect:(CGRect *)rest { return [super lineFragmentRectForProposedRect:r atIndex:i writingDirection:d remainingRect:rest]; }
@end
@interface MovedLines : NSTextContainer @end
@implementation MovedLines
- (CGRect)lineFragmentRectForProposedRect:(CGRect)r atIndex:(NSUInteger)i writingDirection:(NSWritingDirection)d remainingRect:(CGRect *)rest { return CGRectOffset([super lineFragmentRectForProposedRect:r atIndex:i writingDirection:d remainingRect:rest], -5, 0); }
@end
static NSArray<NSString *> *LinesOf(NSLayoutManager *l) {
  NSMutableArray *a = [NSMutableArray new];
  [l enumerateLineFragmentsForGlyphRange:NSMakeRange(0, l.numberOfGlyphs) usingBlock:^(CGRect f, CGRect u, NSTextContainer *c, NSRange r, BOOL *stop) {
    [a addObject:[NSString stringWithFormat:@"%lu+%lu %.1f %.1f %.1f %.1f", (unsigned long)r.location, (unsigned long)r.length, f.origin.y, f.size.height, u.size.width, [l locationForGlyphAtIndex:r.location].y]];
  }];
  return a;
}
@interface EdgesSource : NSObject <UICollectionViewDataSource> @property(nonatomic) NSInteger count; @end
@implementation EdgesSource
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return self.count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *c = [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  c.backgroundColor = UIColor.systemBlueColor;
  return c;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)v viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  UICollectionReusableView *r = [v dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"s" forIndexPath:p];
  r.backgroundColor = UIColor.systemRedColor;
  return r;
}
@end
// Space around items, anchors, headers around the whole layout, and effects while scrolling.
// Buttons and fields keep their text in the middle, so their baselines follow the center.
static void TestBaselines(void) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 400)];
  UIButton *fixed = [UIButton buttonWithType:UIButtonTypeSystem], *open = [UIButton buttonWithType:UIButtonTypeSystem];
  UITextField *field = [UITextField new];
  UILabel *name = [UILabel new];
  field.borderStyle = UITextBorderStyleRoundedRect; field.font = [UIFont systemFontOfSize:17]; field.text = @"Text";
  name.text = @"Name"; name.font = field.font;
  [fixed setTitle:@"Lap" forState:UIControlStateNormal]; [open setTitle:@"Start" forState:UIControlStateNormal];
  for (UIView *x in @[ fixed, open, field, name ]) { x.translatesAutoresizingMaskIntoConstraints = NO; [v addSubview:x]; }
  [NSLayoutConstraint activateConstraints:@[
    [fixed.heightAnchor constraintEqualToConstant:60], [fixed.topAnchor constraintEqualToAnchor:v.topAnchor constant:20], [fixed.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
    [open.topAnchor constraintEqualToAnchor:fixed.topAnchor], [open.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
    [open.lastBaselineAnchor constraintEqualToAnchor:fixed.firstBaselineAnchor], [fixed.lastBaselineAnchor constraintEqualToAnchor:open.firstBaselineAnchor],
    [field.topAnchor constraintEqualToAnchor:fixed.bottomAnchor constant:10], [field.heightAnchor constraintEqualToConstant:50], [field.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
    [name.firstBaselineAnchor constraintEqualToAnchor:field.firstBaselineAnchor], [name.leadingAnchor constraintEqualToAnchor:v.leadingAnchor] ]];
  [v layoutIfNeeded];
  CHECK(fixed.frame.size.height == 60 && fabs(open.frame.size.height - 60) < 0.5, "buttons on one baseline: %g %g", fixed.frame.size.height, open.frame.size.height);
  CHECK(fabs(CGRectGetMidY(name.frame) - CGRectGetMidY(field.frame)) < 0.5, "a label beside a field: %g %g", CGRectGetMidY(name.frame), CGRectGetMidY(field.frame));
  CHECK(fixed.viewForFirstBaselineLayout == fixed.titleLabel, "a button's baseline is its title's");
}
static void TestLayoutEdges(void) {
  UIView *root = FreshRoot();
  EdgesSource *source = [EdgesSource new];
  source.count = 2;
  NSCollectionLayoutDimension *(^pt)(CGFloat) = ^(CGFloat v) { return [NSCollectionLayoutDimension absoluteDimension:v]; };
  NSCollectionLayoutSize *(^size)(CGFloat, CGFloat) = ^(CGFloat w, CGFloat h) { return [NSCollectionLayoutSize sizeWithWidthDimension:pt(w) heightDimension:pt(h)]; };
  NSCollectionLayoutSpacing *flex = [NSCollectionLayoutSpacing flexibleSpacing:0], *ten = [NSCollectionLayoutSpacing fixedSpacing:10];
  NSCollectionLayoutSupplementaryItem *badge = [NSCollectionLayoutSupplementaryItem supplementaryItemWithLayoutSize:size(20, 20) elementKind:@"badge"
    containerAnchor:[NSCollectionLayoutAnchor layoutAnchorWithEdges:NSDirectionalRectEdgeTop | NSDirectionalRectEdgeTrailing]
    itemAnchor:[NSCollectionLayoutAnchor layoutAnchorWithEdges:NSDirectionalRectEdgeBottom | NSDirectionalRectEdgeLeading]];
  NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:size(50, 40) supplementaryItems:@[ badge ]];
  // Two items of 50 in 300: four flexible sides of 50 each. Down, 10 points above, and the rest below.
  item.edgeSpacing = [NSCollectionLayoutEdgeSpacing spacingForLeading:flex top:ten trailing:flex bottom:nil];
  NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:size(300, 100) subitems:@[ item ]];
  g.edgeSpacing = [NSCollectionLayoutEdgeSpacing spacingForLeading:flex top:ten trailing:flex bottom:ten];
  UICollectionViewCompositionalLayoutConfiguration *conf = [UICollectionViewCompositionalLayoutConfiguration new];
  NSCollectionLayoutBoundarySupplementaryItem *head = [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:size(400, 30) elementKind:@"whole" alignment:NSRectAlignmentTop];
  head.pinToVisibleBounds = YES;
  conf.boundarySupplementaryItems = @[ head ];
  UICollectionViewCompositionalLayout *l = [[UICollectionViewCompositionalLayout alloc] initWithSection:[NSCollectionLayoutSection sectionWithGroup:g] configuration:conf];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, 400, 200) collectionViewLayout:l];
  v.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  [v registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"c"];
  for (NSString *k in @[ @"badge", @"whole" ]) [v registerClass:UICollectionReusableView.class forSupplementaryViewOfKind:k withReuseIdentifier:@"s"];
  v.dataSource = source;
  [root addSubview:v];
  SIMHostAdvance(0.05);
  CGRect (^at)(NSInteger) = ^(NSInteger i) { return [l layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:i inSection:0]].frame; };
  CGRect first = at(0), second = at(1);
  CHECK(CGRectEqualToRect(first, CGRectMake(100, 50, 50, 40)), "%@", NSStringFromCGRect(first));
  CHECK(CGRectEqualToRect(second, CGRectMake(250, 50, 50, 40)), "%@", NSStringFromCGRect(second));
  CGRect b = [l layoutAttributesForSupplementaryViewOfKind:@"badge" atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame;
  CHECK(CGRectEqualToRect(b, CGRectMake(150, 30, 20, 20)), "%@", NSStringFromCGRect(b));
  CHECK(l.collectionViewContentSize.height == 150, "%f", l.collectionViewContentSize.height);
  source.count = 20;
  [v reloadData];
  v.contentOffset = CGPointMake(0, 200);
  SIMHostAdvance(0.05);
  UIView *top = [v supplementaryViewForElementKind:@"whole" atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  CHECK(top && top.frame.origin.y == 200, "%@", top);
  // A row that shrinks what is away from its middle.
  NSCollectionLayoutGroup *card = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:size(200, 100) subitems:@[ [NSCollectionLayoutItem itemWithLayoutSize:size(200, 100)] ]];
  NSCollectionLayoutSection *row = [NSCollectionLayoutSection sectionWithGroup:card];
  row.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
  __block int calls = 0;
  __block CGFloat offset = -1;
  row.visibleItemsInvalidationHandler = ^(NSArray<id<NSCollectionLayoutVisibleItem>> *items, CGPoint o, id<NSCollectionLayoutEnvironment> env) {
    calls++; offset = o.x;
    for (id<NSCollectionLayoutVisibleItem> i in items) {
      CGFloat far = fabs(CGRectGetMidX(i.frame) - o.x - env.container.contentSize.width / 2);
      i.transform = CGAffineTransformMakeScale(1 - far / 1000, 1 - far / 1000);
      i.alpha = i.indexPath.item == 1 ? 0.5 : 1;
    }
  };
  [v setCollectionViewLayout:[[UICollectionViewCompositionalLayout alloc] initWithSection:row] animated:NO];
  v.contentOffset = CGPointZero;
  SIMHostAdvance(0.05);
  UIView *one = [v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]], *two = [v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]];
  NEAR(one.transform.a, 0.9, 0.001);
  CHECK(two.alpha == 0.5 && offset == 0);
  int was = calls;
  UIScrollView *inner = (UIScrollView *)one.superview;
  inner.contentOffset = CGPointMake(100, 0);
  SIMHostAdvance(0.05);
  CHECK(calls > was && offset == 100, "%d %f", calls - was, offset);
  NEAR([v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]].transform.a, 1, 0.001);
  [v removeFromSuperview];
}
static NSAttributedString *FromHTML(NSString *h) {
  NSError *e = nil;
  NSAttributedString *s = [[NSAttributedString alloc] initWithData:[h dataUsingEncoding:NSUTF8StringEncoding] options:@{NSDocumentTypeDocumentOption : NSHTMLTextDocumentType, NSCharacterEncodingDocumentOption : @(NSUTF8StringEncoding)} documentAttributes:NULL error:&e];
  CHECK(s && !e, "%@", e);
  return s;
}
// What is set at the first place where `part` stands.
static NSDictionary *StyleAt(NSAttributedString *s, NSString *part) {
  NSRange r = [s.string rangeOfString:part];
  CHECK(r.length, "%@ isn't in %@", part, s.string);
  return r.length ? [s attributesAtIndex:r.location effectiveRange:NULL] : @{};
}
static BOOL IsBold(NSDictionary *a) { return ([a[NSFontAttributeName] fontDescriptor].symbolicTraits & UIFontDescriptorTraitBold) != 0; }
static BOOL IsItalic(NSDictionary *a) { return ([a[NSFontAttributeName] fontDescriptor].symbolicTraits & UIFontDescriptorTraitItalic) != 0; }
static CGFloat PixelAt(UIImage *i, int x, int y, int channel);
@interface LateItem : UIActivityItemProvider
@end
@implementation LateItem
- (id)item { return @"made"; }
@end
// Cells and headers that follow their state.
@interface StateCell : UITableViewCell { @public int updates; BOOL last; }
@end
@implementation StateCell
- (void)updateConfigurationUsingState:(UICellConfigurationState *)s { [super updateConfigurationUsingState:s]; updates++; last = s.selected; }
@end
@interface Follower : NSObject <UIContentConfiguration> { @public BOOL on; }
@end
@implementation Follower
- (id)copyWithZone:(NSZone *)z { Follower *f = [Follower new]; f->on = on; return f; }
- (UIView<UIContentView> *)makeContentView { return [[UIListContentView alloc] initWithConfiguration:[UIListContentConfiguration cellConfiguration]]; }
- (instancetype)updatedConfigurationForState:(id<UIConfigurationState>)s { Follower *f = [Follower new]; f->on = [(UICellConfigurationState *)s isSelected] || [[s customStateForKey:@"on"] boolValue]; return f; }
@end
static void TestCellStates(NSString *dir) {
  UIView *root = FreshRoot();
  StateCell *c = [[StateCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  c.frame = CGRectMake(0, 100, 300, 44);
  __block int asked = 0;
  c.configurationUpdateHandler = ^(StateCell *me, UICellConfigurationState *s) {
    asked++;
    UIListContentConfiguration *l = me.defaultContentConfiguration;
    l.text = s.selected ? @"Chosen" : @"Free";
    me.contentConfiguration = l;
  };
  CHECK(!c->updates && !asked);  // not before it is laid out
  [root addSubview:c]; SIMHostAdvance(0.05);
  CHECK(c->updates == 1 && asked == 1, "%d %d", c->updates, asked);
  CHECK([((UIListContentConfiguration *)c.contentConfiguration).text isEqual:@"Free"]);
  c.selected = YES; c.highlighted = YES; SIMHostAdvance(0.05);
  CHECK(c->updates == 2 && c->last && [((UIListContentConfiguration *)c.contentConfiguration).text isEqual:@"Chosen"], "%d", c->updates);
  c.selected = YES; SIMHostAdvance(0.05); CHECK(c->updates == 2);  // nothing changed
  c.highlighted = NO; c.selected = NO; c.editing = YES;
  CHECK(c.configurationState.editing && !c.configurationState.selected && !c.configurationState.disabled);
  // Content of the app's own is asked for its look in the new state.
  c.configurationUpdateHandler = nil; c.contentConfiguration = [Follower new];
  // A list content view doesn't take it, so ask the function itself.
  UICellConfigurationState *s = c.configurationState;
  [s setCustomState:@YES forKey:@"on"];
  CHECK(((Follower *)[[Follower new] updatedConfigurationForState:s])->on && [[[s copy] customStateForKey:@"on"] boolValue]);

  // The background: gray while selected, unless the app chose the colour.
  StateCell *d = [[StateCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  d.frame = CGRectMake(0, 200, 300, 44);
  UIBackgroundConfiguration *b = [UIBackgroundConfiguration listPlainCellConfiguration];
  b.cornerRadius = 12; b.backgroundInsets = NSDirectionalEdgeInsetsMake(2, 10, 2, 10); b.strokeColor = UIColor.redColor; b.strokeWidth = 2; b.strokeOutset = 3;
  d.backgroundConfiguration = b;
  [root addSubview:d]; SIMHostAdvance(0.05);
  CHECK([d.backgroundConfiguration.backgroundColor isEqual:UIColor.systemBackgroundColor]);
  d.selected = YES; SIMHostAdvance(0.05);
  CHECK([d.backgroundConfiguration.backgroundColor isEqual:UIColor.systemGray4Color]);
  WriteOutput(dir, @"cell-background");
  b.edgesAddingLayoutMarginsToBackgroundInsets = NSDirectionalRectEdgeLeading; d.backgroundConfiguration = b; SIMHostAdvance(0.05);
  CHECK([(NSObject *)[b copy] isKindOfClass:UIBackgroundConfiguration.class] && [(UIBackgroundConfiguration *)[b copy] edgesAddingLayoutMarginsToBackgroundInsets] == NSDirectionalRectEdgeLeading);
  b.edgesAddingLayoutMarginsToBackgroundInsets = 0;
  b.backgroundColor = UIColor.yellowColor; d.backgroundConfiguration = b; SIMHostAdvance(0.05);
  CHECK([d.backgroundConfiguration.backgroundColor isEqual:UIColor.yellowColor]);
  b.backgroundColorTransformer = ^(UIColor *x) { return UIColor.greenColor; };
  CHECK([[b resolvedBackgroundColorForTintColor:UIColor.redColor] isEqual:UIColor.greenColor]);
  b.backgroundColorTransformer = nil; b.backgroundColor = nil;
  CHECK([[b resolvedBackgroundColorForTintColor:UIColor.redColor] isEqual:UIColor.redColor]);
  d.backgroundConfiguration = nil; SIMHostAdvance(0.05); CHECK(!d.backgroundConfiguration);

  UITableViewHeaderFooterView *h = [[UITableViewHeaderFooterView alloc] initWithReuseIdentifier:nil];
  h.frame = CGRectMake(0, 300, 300, 30);
  __block int heads = 0;
  h.configurationUpdateHandler = ^(UITableViewHeaderFooterView *me, UIViewConfigurationState *st) { heads++; };
  UIBackgroundConfiguration *g = [UIBackgroundConfiguration clearConfiguration]; g.backgroundColor = UIColor.orangeColor; h.backgroundConfiguration = g;
  [root addSubview:h]; SIMHostAdvance(0.05);
  CHECK(heads == 1 && h.backgroundConfiguration, "%d", heads);
}
// Base classes of renderers, highlighted text, and pictures that grow with the text.
@interface Seeker : NSObject <UISearchTextFieldDelegate>
@end
@implementation Seeker
@end
static void TestCommonNames(void) {
  UIGraphicsRenderer *r = [[UIGraphicsImageRenderer alloc] initWithBounds:CGRectMake(5, 5, 4, 4)];
  CHECK(r.allowsImageOutput && [r.format isKindOfClass:[UIGraphicsRendererFormat class]]);
  UIImage *i = [(UIGraphicsImageRenderer *)r imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.redColor setFill]; [c fillRect:c.format.bounds];
    [UIColor.whiteColor setFill]; [c fillRect:CGRectMake(5, 5, 2, 2) blendMode:kCGBlendModeClear];
  }];
  CHECK(PixelAt(i, 1, 1, 3) == 0 && PixelAt(i, 10, 10, 0) == 1 && PixelAt(i, 10, 10, 3) == 1);
  UIGraphicsPDFRenderer *pdf = [[UIGraphicsPDFRenderer alloc] initWithBounds:CGRectMake(0, 0, 50, 60)];
  __block CGRect page = CGRectZero;
  NSData *d = [pdf PDFDataWithActions:^(UIGraphicsPDFRendererContext *c) { [c beginPage]; [c fillRect:CGRectMake(0, 0, 9, 9)]; page = c.format.bounds; }];
  CHECK(d.length > 100 && page.size.height == 60 && !pdf.allowsImageOutput);
  UIImage *(^draw)(NSDictionary *) = ^(NSDictionary *a) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 20)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [@"     x" drawAtPoint:CGPointZero withAttributes:a]; }];
  };
  UIImage *plain = draw(@{}), *marked = draw(@{ NSTextHighlightStyleAttributeName: NSTextHighlightStyleDefault, NSTextHighlightColorSchemeAttributeName: NSTextHighlightColorSchemePink });
  CHECK(PixelAt(plain, 6, 15, 3) == 0 && PixelAt(marked, 6, 15, 3) > 0.2 && PixelAt(marked, 6, 15, 0) > PixelAt(marked, 6, 15, 1));
  CHECK(UITraitCollection.currentTraitCollection.activeAppearance == UIUserInterfaceActiveAppearanceActive);
  UIImageView *v = [[UIImageView alloc] initWithImage:i];
  CGFloat was = v.intrinsicContentSize.width;
  v.adjustsImageSizeForAccessibilityContentSizeCategory = YES;
  NEAR(v.intrinsicContentSize.width, was, 0.01);  // only at the accessibility sizes
}
static void TestGeometryText(void) {
  CHECK(CGRectEqualToRect(CGRectFromString(NSStringFromCGRect(CGRectMake(1, 2.5, -3, 4))), CGRectMake(1, 2.5, -3, 4)));
  CHECK(CGPointEqualToPoint(CGPointFromString(@"{7,8}"), CGPointMake(7, 8)) && CGSizeEqualToSize(CGSizeFromString(@"nonsense"), CGSizeZero));
  CGAffineTransform t = CGAffineTransformMakeRotation(0.3);
  CHECK(CGAffineTransformEqualToTransform(CGAffineTransformFromString(NSStringFromCGAffineTransform(t)), t));
  CHECK(UIEdgeInsetsEqualToEdgeInsets(UIEdgeInsetsFromString(@"{1, 2, 3, 4}"), UIEdgeInsetsMake(1, 2, 3, 4)));
  CHECK(UIOffsetEqualToOffset(UIOffsetFromString(NSStringFromUIOffset(UIOffsetMake(0.1, -2))), UIOffsetMake(0.1, -2)));
  CHECK(UIDeviceOrientationIsValidInterfaceOrientation(UIDeviceOrientationLandscapeLeft) && !UIDeviceOrientationIsValidInterfaceOrientation(UIDeviceOrientationFaceUp));
  LateItem *late = [[LateItem alloc] initWithPlaceholderItem:@""];
  UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[ late ] applicationActivities:nil];
  CHECK([[late activityViewControllerPlaceholderItem:sheet] isEqual:@""] && [[late activityViewController:sheet itemForActivityType:UIActivityTypeCopyToPasteboard] isEqual:@"made"]);
  CHECK([late.activityType isEqual:UIActivityTypeCopyToPasteboard]);
  CGFloat white = 0, alpha = 0;
  CHECK([UIConfigurationColorTransformerGrayscale(UIColor.redColor) getWhite:&white alpha:&alpha] && fabs(white - 0.2126) < 0.01 && alpha == 1);
  CHECK([UIApplication.sharedApplication canOpenURL:[NSURL URLWithString:UIApplicationOpenNotificationSettingsURLString]]);
  CHECK(!UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(@"/nowhere/a.mp4"));
  UIView *large = [UIView new];
  large.largeContentTitle = @"Big"; large.showsLargeContentViewer = YES;
  CHECK([large.largeContentTitle isEqual:@"Big"] && large.showsLargeContentViewer && [large conformsToProtocol:@protocol(UILargeContentViewerItem)]);
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new]; f.scale = 1;
  UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(10, 10) format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.redColor setFill];
    UIRectFrame(CGRectMake(0, 0, 10, 10));
    UIRectClip(CGRectMake(4, 4, 2, 2));
    UIRectFillUsingBlendMode(CGRectMake(0, 0, 10, 10), kCGBlendModeNormal);
  }];
  CHECK(PixelAt(i, 0, 0, 3) == 1 && PixelAt(i, 2, 2, 3) == 0 && PixelAt(i, 5, 5, 3) == 1 && PixelAt(i, 9, 9, 3) == 1);
}
// Letters drawn as an outline, and filled ones with an edge.
static void TestOutlinedText(void) {
  int (^count)(NSDictionary *, int) = ^(NSDictionary *more, int channel) {
    NSMutableDictionary *d = [@{NSFontAttributeName : [UIFont boldSystemFontOfSize:60], NSForegroundColorAttributeName : UIColor.redColor} mutableCopy];
    [d addEntriesFromDictionary:more];
    unsigned char *px = calloc(100 * 100, 4);
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(px, 100, 100, 8, 400, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    UIGraphicsPushContext(c);
    [[[NSAttributedString alloc] initWithString:@"I" attributes:d] drawAtPoint:CGPointMake(20, 10)];
    UIGraphicsPopContext();
    int n = 0;
    for (int i = 0; i < 100 * 100; i++) n += px[i * 4 + channel] > 200;
    CGContextRelease(c);
    free(px);
    return n;
  };
  int full = count(@{}, 0), hollow = count(@{NSStrokeWidthAttributeName : @3}, 0);
  CHECK(full > 100 && hollow > 10 && hollow < full * 0.7, "%d %d", full, hollow);
  NSDictionary *edge = @{NSStrokeWidthAttributeName : @(-6), NSStrokeColorAttributeName : UIColor.blueColor};
  CHECK(count(edge, 0) > full / 4 && count(edge, 2) > 20, "%d %d", count(edge, 0), count(edge, 2));
}
static void TestDocumentFormats(void) {
  NSAttributedString *s = FromHTML(@"Hello <b>big</b> <i>world</i> &amp; caf&eacute; &#x1F600;");
  CHECK([s.string isEqual:@"Hello big world & café 😀"], "%@", s.string);
  CHECK(IsBold(StyleAt(s, @"big")) && !IsBold(StyleAt(s, @"Hello")) && IsItalic(StyleAt(s, @"world")));
  CHECK([StyleAt(s, @"Hello")[NSFontAttributeName] pointSize] == 12);
  s = FromHTML(@"<!DOCTYPE html><html><head><title>No</title><style>p.note, .x { color: #ff0000; font-size: 20px } div p { text-align: center } @media print { p { color: blue } }</style></head>\n<body>\n<h1>Title</h1>\n<p class=\"note\">Red\n  text</p><div><p>Middle</p></div><script>alert('<p>')</script>End<br/>line</body></html>");
  CHECK([s.string isEqual:@"Title\nRed text\nMiddle\nEnd\u2028line"], "%@", s.string);
  CHECK([StyleAt(s, @"Title")[NSFontAttributeName] pointSize] == 24 && IsBold(StyleAt(s, @"Title")));
  CHECK([StyleAt(s, @"Red")[NSFontAttributeName] pointSize] == 20);
  CGFloat r, g, b, a;
  [StyleAt(s, @"Red")[NSForegroundColorAttributeName] getRed:&r green:&g blue:&b alpha:&a];
  CHECK(r == 1 && g == 0 && b == 0);
  CHECK([StyleAt(s, @"Middle")[NSParagraphStyleAttributeName] alignment] == NSTextAlignmentCenter);
  CHECK([StyleAt(s, @"Middle")[NSParagraphStyleAttributeName] paragraphSpacing] == 12);
  s = FromHTML(@"<ul><li>One</li><li>Two<ol start=3><li>Three</ol></li></ul><a href='https://example.com/a?b=1&amp;c=2'>Go</a> <span style=\"text-decoration:line-through;background:yellow;font:italic bold 15px/18px -apple-system\">Gone</span><span style='display:none'>x</span>");
  CHECK([s.string isEqual:@"\t•\tOne\n\t•\tTwo\n\t3.\tThree\nGo Gone"], "%@", s.string);
  CHECK([[StyleAt(s, @"Go")[NSLinkAttributeName] absoluteString] isEqual:@"https://example.com/a?b=1&c=2"]);
  CHECK([StyleAt(s, @"One")[NSParagraphStyleAttributeName] headIndent] == 36 && [StyleAt(s, @"Three")[NSParagraphStyleAttributeName] headIndent] == 72);
  NSDictionary *gone = StyleAt(s, @"Gone");
  CHECK(gone[NSStrikethroughStyleAttributeName] && gone[NSBackgroundColorAttributeName] && IsBold(gone) && IsItalic(gone) && [gone[NSFontAttributeName] pointSize] == 15);
  s = FromHTML(@"<table><tr><td>a<td>b<tr><td>c</table><pre>x\n  y</pre> 1 < 2");
  CHECK([s.string isEqual:@"a\nb\nc\nx\u2028  y\n1 < 2"], "%@", s.string);
  s = FromHTML(@"<li>One</li><p style='text-indent:20px'><span>x</span></p>");
  CHECK([s.string isEqual:@"\t•\tOne\nx\n"] && [StyleAt(s, @"x")[NSParagraphStyleAttributeName] firstLineHeadIndent] == 20, "%@", s.string);
  for (NSString *head in @[ @"\xEF\xBB\xBF", @"" ]) {
    NSMutableData *page = [NSMutableData dataWithBytes:"\xEF\xBB\xBF" length:head.length ? 3 : 0];
    if (head.length) [page appendData:[@"<html><b>Bé</b></html>" dataUsingEncoding:NSUTF8StringEncoding]];
    else { unichar mark = 0xFEFF; [page appendBytes:&mark length:2]; [page appendData:[@"<html><b>Bé</b></html>" dataUsingEncoding:NSUTF16LittleEndianStringEncoding]]; }
    s = [[NSAttributedString alloc] initWithData:page options:@{} documentAttributes:NULL error:NULL];
    CHECK([s.string isEqual:@"Bé"], "%@", s.string);
  }
  for (NSString *text in @[ @"a  b\tc", @" lead", @"tail ", @"one two" ]) {
    NSData *kept = [[[NSAttributedString alloc] initWithString:text] dataFromRange:NSMakeRange(0, text.length) documentAttributes:@{NSDocumentTypeDocumentAttribute : NSHTMLTextDocumentType} error:NULL];
    s = [[NSAttributedString alloc] initWithData:kept options:@{} documentAttributes:NULL error:NULL];
    CHECK([s.string isEqual:[text stringByAppendingString:@"\n"]], "%@", s.string);
  }
  CHECK(FromHTML(@"").length == 0 && FromHTML(@"<<<>>&&; <b").length > 0);
  // Without an encoding, iOS reads Windows Latin 1.
  s = [[NSAttributedString alloc] initWithData:[@"é" dataUsingEncoding:NSUTF8StringEncoding] options:@{NSDocumentTypeDocumentOption : NSHTMLTextDocumentType} documentAttributes:NULL error:NULL];
  CHECK([s.string isEqual:@"Ã©"], "%@", s.string);

  const char *rtf = "{\\rtf1\\ansi\\ansicpg1252\\cocoartf2639\n{\\fonttbl\\f0\\fswiss\\fcharset0 Helvetica;\\f1\\fswiss\\fcharset0 Helvetica-Bold;}\n{\\colortbl;\\red255\\green255\\blue255;\\red0\\green128\\blue0;}\n{\\*\\expandedcolortbl;;}\n\\paperw11900\\paperh16840\\deftab720\n"
    "\\pard\\qc\\li200\\sa120 \\f0\\fs28 Plain \\f1\\b bold\\b0  \\cf2 \\i caf\\'e9\\i0  \\u8364 ?\\uc0\\u8364 \\\n\\pard\\ul under\\ulnone  {\\field{\\*\\fldinst{HYPERLINK \"https://example.com\"}}{\\fldrslt link}} \\{x\\}}";
  NSDictionary *found = nil;
  s = [[NSAttributedString alloc] initWithData:[NSData dataWithBytes:rtf length:strlen(rtf)] options:@{} documentAttributes:&found error:NULL];
  CHECK([s.string isEqual:@"Plain bold café €€\nunder link {x}"], "%@", s.string);
  CHECK([found[NSDocumentTypeDocumentAttribute] isEqual:NSRTFTextDocumentType] && [found[NSPaperSizeDocumentAttribute] CGSizeValue].width == 595);
  CHECK([StyleAt(s, @"Plain")[NSFontAttributeName] pointSize] == 14 && IsBold(StyleAt(s, @"bold")) && IsItalic(StyleAt(s, @"caf")) && !IsItalic(StyleAt(s, @"€")));
  CHECK([StyleAt(s, @"Plain")[NSParagraphStyleAttributeName] alignment] == NSTextAlignmentCenter && [StyleAt(s, @"Plain")[NSParagraphStyleAttributeName] headIndent] == 10 && [StyleAt(s, @"Plain")[NSParagraphStyleAttributeName] paragraphSpacing] == 6);
  CHECK(StyleAt(s, @"under")[NSUnderlineStyleAttributeName] && !StyleAt(s, @"{x}")[NSUnderlineStyleAttributeName] && [[StyleAt(s, @"link")[NSLinkAttributeName] absoluteString] isEqual:@"https://example.com"] && !StyleAt(s, @"{x}")[NSLinkAttributeName]);

  // There and back.
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.alignment = NSTextAlignmentRight; p.paragraphSpacing = 9; p.headIndent = 15;
  NSMutableAttributedString *m = [[NSMutableAttributedString alloc] initWithString:@"Größe {1} <2>\n" attributes:@{NSFontAttributeName : [UIFont boldSystemFontOfSize:19], NSForegroundColorAttributeName : [UIColor colorWithRed:0.2 green:0.4 blue:0.6 alpha:1], NSParagraphStyleAttributeName : p}];
  [m appendAttributedString:[[NSAttributedString alloc] initWithString:@"日本\\ end" attributes:@{NSFontAttributeName : [UIFont italicSystemFontOfSize:11], NSUnderlineStyleAttributeName : @1, NSLinkAttributeName : [NSURL URLWithString:@"https://example.com/?a=1&b=2"]}]];
  const char *halves = "{\\rtf1\\ansi Dear \\u-10180 ?\\u-8373 ? end{\\b \\uc0\\u-10180\\u-8267}\\u-10180 ?.}";
  s = [[NSAttributedString alloc] initWithData:[NSData dataWithBytes:halves length:strlen(halves)] options:@{} documentAttributes:NULL error:NULL];
  CHECK([s.string isEqual:@"Dear 🍋 end🎵."]);
  s = [[NSAttributedString alloc] initWithString:@"Dear 🍋 end 👩‍🚀🇸🇴 م"];
  for (NSString *type in @[ NSRTFTextDocumentType, NSHTMLTextDocumentType ]) {
    NSData *d = [s dataFromRange:NSMakeRange(0, s.length) documentAttributes:@{NSDocumentTypeDocumentAttribute : type} error:NULL];
    CHECK([[[[NSAttributedString alloc] initWithData:d options:@{NSDocumentTypeDocumentOption : type} documentAttributes:NULL error:NULL].string stringByTrimmingCharactersInSet:NSCharacterSet.newlineCharacterSet] isEqual:s.string]);
  }
  for (NSString *type in @[ NSRTFTextDocumentType, NSHTMLTextDocumentType ]) {
    NSData *d = [m dataFromRange:NSMakeRange(0, m.length) documentAttributes:@{NSDocumentTypeDocumentAttribute : type} error:NULL];
    s = [[NSAttributedString alloc] initWithData:d options:@{NSDocumentTypeDocumentOption : type} documentAttributes:NULL error:NULL];
    CHECK([s.string isEqual:[type isEqual:NSHTMLTextDocumentType] ? [m.string stringByAppendingString:@"\n"] : m.string], "%@ from %@", s.string, [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding]);
    NSDictionary *one = StyleAt(s, @"Gr"), *two = StyleAt(s, @"end");
    CHECK(IsBold(one) && !IsBold(two) && IsItalic(two) && [one[NSFontAttributeName] pointSize] == 19 && [two[NSFontAttributeName] pointSize] == 11);
    CHECK([one[NSParagraphStyleAttributeName] alignment] == NSTextAlignmentRight && [one[NSParagraphStyleAttributeName] paragraphSpacing] == 9 && [one[NSParagraphStyleAttributeName] headIndent] == 15);
    [one[NSForegroundColorAttributeName] getRed:&r green:&g blue:&b alpha:&a];
    CHECK(fabs(r - 0.2) < 0.003 && fabs(g - 0.4) < 0.003 && fabs(b - 0.6) < 0.003);
    CHECK(two[NSUnderlineStyleAttributeName] && [[two[NSLinkAttributeName] absoluteString] isEqual:@"https://example.com/?a=1&b=2"]);
  }
  NSData *plain = [m dataFromRange:NSMakeRange(0, 5) documentAttributes:@{NSDocumentTypeDocumentAttribute : NSPlainTextDocumentType} error:NULL];
  CHECK([[[NSString alloc] initWithData:plain encoding:NSUTF8StringEncoding] isEqual:@"Größe"]);
  NSError *e = nil;
  CHECK(![[NSMutableAttributedString new] readFromData:[@"no" dataUsingEncoding:NSUTF8StringEncoding] options:@{NSDocumentTypeDocumentOption : NSRTFTextDocumentType} documentAttributes:NULL error:&e] && e);
}
@interface OldAnimationTarget : NSObject
@property(nonatomic) NSMutableArray *log;
@end
@implementation OldAnimationTarget
- (void)start:(NSString *)n context:(void *)c { [_log addObject:[NSString stringWithFormat:@"start %@ %d", n, *(int *)c]]; }
- (void)stop:(NSString *)n finished:(NSNumber *)f context:(void *)c { [_log addObject:[NSString stringWithFormat:@"stop %@ %@ %d", n, f, *(int *)c]]; }
@end
// Text that Auto Layout gave exactly its own width isn't cut, wherever the label lands.
@interface UILabel (Cut)
- (SrTextLayout *)simLayout:(CGSize)limit lines:(NSInteger)n;
@end
static void TestConstraintInWeakOutlet(void) {
  UIView *page = [UIView new], *button = [UIView new]; [page addSubview:button];
  @autoreleasepool {
    __weak NSLayoutConstraint *outlet = [button.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-8];
    CHECK(outlet != nil);
    if (outlet) [NSLayoutConstraint activateConstraints:@[outlet]];
    CHECK(outlet.active);
  }
  __weak NSLayoutConstraint *unused;
  @autoreleasepool { unused = [button.topAnchor constraintEqualToAnchor:page.topAnchor]; }
  CHECK(unused == nil);
}
static void TestLabelSettingsByName(void) {
  UILabel *from = [UILabel new], *to = [UILabel new];
  from.numberOfLines = 3; from.minimumScaleFactor = 0.5; from.textAlignment = NSTextAlignmentCenter;
  for (NSString *name in @[@"baselineAdjustment", @"enabled", @"highlighted", @"highlightedTextColor", @"minimumFontSize", @"shadowOffset", @"textAlignment", @"userInteractionEnabled",
                           @"adjustsFontSizeToFitWidth", @"minimumScaleFactor", @"lineBreakMode", @"numberOfLines", @"contentMode"]) [to setValue:[from valueForKey:name] forKey:name];
  CHECK(to.numberOfLines == 3 && to.minimumScaleFactor == 0.5 && to.textAlignment == NSTextAlignmentCenter);
}
static void TestLabelsKeepTheirText(void) {
  UIWindow *was = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UIView *root = w.rootViewController.view;
  int cut = 0;
  for (NSString *text in [@"First Second Third Milk Bread Fir Fi Will Tea Total Apply Settings Wifi" componentsSeparatedByString:@" "])
    for (int size = 11; size < 36; size += 3) {
      UILabel *l = [UILabel new];
      l.text = text; l.font = [UIFont systemFontOfSize:size]; l.translatesAutoresizingMaskIntoConstraints = NO;
      [root addSubview:l];
      [l.centerXAnchor constraintEqualToAnchor:root.centerXAnchor].active = [l.centerYAnchor constraintEqualToAnchor:root.centerYAnchor].active = YES;
      [root layoutIfNeeded];
      SrTextLayout *t = [l simLayout:l.bounds.size lines:1];
      if (sr_text_layout_is_truncated(t)) { cut++; if (cut < 5) printf("cut: %s %d in %.6f, needs %.6f\n", text.UTF8String, size, l.bounds.size.width, l.intrinsicContentSize.width); }
      sr_release(t);
      [l removeFromSuperview];
    }
  CHECK(cut == 0);
  w.hidden = YES;
  [was makeKeyAndVisible];
}
// Cells of a layout that apps wrote themselves take the size that their constraints need, if the layout asks.
@interface AskingLayout : UICollectionViewLayout
@property(nonatomic) NSMutableDictionary<NSNumber *, NSNumber *> *widths;
@end
@implementation AskingLayout
- (CGSize)collectionViewContentSize { return CGSizeMake(1000, 40); }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:p];
  CGFloat x = 0;
  for (NSInteger i = 0; i < p.item; i++) x += [_widths[@(i)] ?: @50 doubleValue];
  a.frame = CGRectMake(x, 0, [_widths[@(p.item)] ?: @50 doubleValue], 40);
  return a;
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r { return @[ [self layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]], [self layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]] ]; }
- (BOOL)shouldInvalidateLayoutForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)p withOriginalAttributes:(UICollectionViewLayoutAttributes *)o {
  if (!_widths) _widths = [NSMutableDictionary new];
  NSNumber *k = @(o.indexPath.item);
  if ([_widths[k] doubleValue] == p.frame.size.width) return NO;
  _widths[k] = @(p.frame.size.width);
  return YES;
}
@end
@interface AskingSource : NSObject <UICollectionViewDataSource>
@end
@implementation AskingSource
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 2; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *cell = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  UIView *v = [UIView new];
  v.translatesAutoresizingMaskIntoConstraints = NO;
  [cell.contentView addSubview:v];
  [NSLayoutConstraint activateConstraints:@[
    [v.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:10], [v.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-10],
    [v.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor], [v.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor], [v.widthAnchor constraintEqualToConstant:p.item ? 120 : 70]
  ]];
  return cell;
}
@end
#pragma mark Members apps use now and then
@interface _TurningLayout : UICollectionViewFlowLayout
@property(nonatomic) NSMutableArray *log;
@end
@implementation _TurningLayout
- (void)prepareForTransitionToLayout:(UICollectionViewLayout *)l { [_log addObject:@"to"]; }
- (void)prepareForTransitionFromLayout:(UICollectionViewLayout *)l { [_log addObject:@"from"]; }
- (void)finalizeLayoutTransition { [_log addObject:@"end"]; }
- (void)prepareForAnimatedBoundsChange:(CGRect)b { [_log addObject:[NSString stringWithFormat:@"was %g", b.size.width]]; }
- (void)finalizeAnimatedBoundsChange { [_log addObject:@"resized"]; }
@end
@interface _PropertyView : UIView { @public int set, laid; UILabel *label; }
@end
@implementation _PropertyView
- (void)updateProperties { [super updateProperties]; if (!set++) CHECK(!laid, "properties before layout"); }
- (void)layoutSubviews { [super layoutSubviews]; laid++; }
- (UIView *)viewForFirstBaselineLayout { return label ?: self; }
@end
@interface _PropertyPage : UIViewController { @public int set; }
@end
@implementation _PropertyPage
- (void)updateProperties { [super updateProperties]; set++; }
@end
@interface _StateCell : UITableViewCell { @public NSMutableArray *log; }
@end
@implementation _StateCell
- (void)willTransitionToState:(UITableViewCellStateMask)s { [super willTransitionToState:s]; [log addObject:@(s)]; }
- (void)didTransitionToState:(UITableViewCellStateMask)s { [super didTransitionToState:s]; [log addObject:@(s + 10)]; }
@end
@interface _MissedPage : UIViewController <UITableViewDataSource, UITableViewDelegate, UIGestureRecognizerDelegate, UINavigationControllerDelegate> { @package NSMutableString *log; int margins; BOOL refuses; }
@end
@implementation _MissedPage
- (void)viewLayoutMarginsDidChange { [super viewLayoutMarginsDidChange]; margins++; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 3; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { UITableViewCell *c = [UITableViewCell new]; c.textLabel.text = @"Row"; return c; }
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { [log appendString:@"s"]; }
- (BOOL)tableView:(UITableView *)t canPerformPrimaryActionForRowAtIndexPath:(NSIndexPath *)p { return p.row != 1; }
- (void)tableView:(UITableView *)t performPrimaryActionForRowAtIndexPath:(NSIndexPath *)p { [log appendString:@"p"]; }
- (UIContextMenuConfiguration *)tableView:(UITableView *)t contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)p point:(CGPoint)at {
  return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *a) { return [UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"Copy" image:nil identifier:nil handler:^(UIAction *x) {}] ]]; }];
}
- (void)tableView:(UITableView *)t willDisplayContextMenuWithConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { [log appendString:@"d"]; }
- (void)tableView:(UITableView *)t willEndContextMenuInteractionWithConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { [log appendString:@"e"]; }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveEvent:(UIEvent *)e { return !refuses; }
- (UIInterfaceOrientationMask)navigationControllerSupportedInterfaceOrientations:(UINavigationController *)n { return UIInterfaceOrientationMaskLandscape; }
@end
@interface _ShowingBox : UIViewController { @package UIViewController *shown; }
@end
@implementation _ShowingBox
- (void)showViewController:(UIViewController *)c sender:(id)s { shown = c; }
@end
static void TestMissedMembers(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  NSMutableArray *told = [NSMutableArray new];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  NSMutableArray *tokens = [NSMutableArray new];
  for (NSString *n in @[ UIWindowDidBecomeVisibleNotification, UIWindowDidBecomeHiddenNotification, UIWindowDidBecomeKeyNotification, UIWindowDidResignKeyNotification ])
    [tokens addObject:[NSNotificationCenter.defaultCenter addObserverForName:n object:w queue:nil usingBlock:^(NSNotification *x) { [told addObject:x.name]; }]];
  _MissedPage *page = [_MissedPage new];
  page->log = [NSMutableString new];
  w.rootViewController = page;
  [w makeKeyAndVisible];
  CHECK([told isEqual:(@[ UIWindowDidBecomeVisibleNotification, UIWindowDidBecomeKeyNotification ])], "windows tell: %s", told.description.UTF8String);
  SIMHostAdvance(0.1);
  // Margins of a page.
  int first = page->margins;
  page.view.layoutMargins = UIEdgeInsetsMake(5, 0, 0, 40);
  UIEdgeInsets m = page.view.layoutMargins;
  CHECK(m.left == 16 && m.right == 40 && fabs(m.top - page.view.safeAreaInsets.top - 5) < 0.001 && page->margins == first + 1, "least margins: %g %g %d", m.left, m.right, page->margins - first);
  page.viewRespectsSystemMinimumLayoutMargins = NO;
  page.view.layoutMargins = UIEdgeInsetsZero;
  CHECK(page.view.layoutMargins.left == 0, "own margins");
  // Rows: the main action, and what is told about menus.
  UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, 393, 300) style:UITableViewStylePlain];
  table.dataSource = page; table.delegate = page;
  [page.view addSubview:table];
  SIMHostAdvance(0.1);
  for (int i = 0; i < 2; i++) {
    CGPoint p = CGPointMake(100, 122 + 44 * i);
    SIMHostTouch(UITouchPhaseBegan, 0, p); SIMHostAdvance(0.1); SIMHostTouch(UITouchPhaseEnded, 0, p); SIMHostAdvance(0.5);
  }
  CHECK([page->log isEqual:@"sps"], "main action of rows: %s", page->log.UTF8String);
  [page->log setString:@""];
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(100, 122));
  for (int i = 0; i < 12; i++) SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(100, 122));
  for (int i = 0; i < 5; i++) SIMHostAdvance(0.1);
  CHECK([page->log isEqual:@"d"], "a menu opens: %s", page->log.UTF8String);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(200, 800)); SIMHostAdvance(0.05); SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(200, 800));
  for (int i = 0; i < 8; i++) SIMHostAdvance(0.1);
  CHECK([page->log isEqual:@"de"], "and closes: %s", page->log.UTF8String);
  // A tap and then a finger that stays.
  UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 500, 393, 200)];
  [page.view addSubview:pad];
  UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:nil action:NULL];
  press.numberOfTapsRequired = 1; press.delegate = page;
  [pad addGestureRecognizer:press];
  CGPoint at = CGPointMake(200, 600);
  SIMHostTouch(UITouchPhaseBegan, 0, at);
  for (int i = 0; i < 7; i++) SIMHostAdvance(0.1);
  CHECK(press.state == UIGestureRecognizerStatePossible, "no press without the tap");
  SIMHostTouch(UITouchPhaseEnded, 0, at); SIMHostAdvance(0.6);
  SIMHostTouch(UITouchPhaseBegan, 0, at); SIMHostAdvance(0.05); SIMHostTouch(UITouchPhaseEnded, 0, at); SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseBegan, 0, at);
  for (int i = 0; i < 7; i++) SIMHostAdvance(0.1);
  CHECK(press.state == UIGestureRecognizerStateBegan, "tap and press: %d", (int)press.state);
  SIMHostTouch(UITouchPhaseEnded, 0, at); SIMHostAdvance(0.6);
  // Two fingers.
  press.numberOfTapsRequired = 0; press.numberOfTouchesRequired = 2;
  SIMHostTouch(UITouchPhaseBegan, 0, at);
  for (int i = 0; i < 7; i++) SIMHostAdvance(0.1);
  CHECK(press.state == UIGestureRecognizerStatePossible, "one finger of two");
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(260, 600));
  for (int i = 0; i < 7; i++) SIMHostAdvance(0.1);
  CHECK(press.state == UIGestureRecognizerStateBegan && press.numberOfTouches == 2, "two fingers: %d", (int)press.state);
  SIMHostTouch(UITouchPhaseEnded, 0, at); SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(260, 600)); SIMHostAdvance(0.6);
  press.numberOfTouchesRequired = 1; page->refuses = YES;
  SIMHostTouch(UITouchPhaseBegan, 0, at);
  for (int i = 0; i < 7; i++) SIMHostAdvance(0.1);
  CHECK(press.numberOfTouches == 0, "refused events");
  SIMHostTouch(UITouchPhaseEnded, 0, at); SIMHostAdvance(0.6);
  // Turning around a corner.
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(10, 10, 100, 50)];
  v.anchorPoint = CGPointZero;
  CHECK(v.center.x == 60 && v.frame.origin.x == 60 && v.frame.origin.y == 35, "anchor point: %g %g", v.frame.origin.x, v.frame.origin.y);
  // Containers that show pages in their own way.
  _ShowingBox *box = [_ShowingBox new];
  UIViewController *inner = [UIViewController new], *next = [UIViewController new];
  [box addChildViewController:inner];
  [inner showViewController:next sender:nil];
  CHECK(box->shown == next && [inner targetViewControllerForAction:@selector(showViewController:sender:) sender:nil] == box, "own ways to show");
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
  CHECK(nav.supportedInterfaceOrientations == UIInterfaceOrientationMaskAllButUpsideDown, "turning");
  nav.delegate = page;
  CHECK(nav.supportedInterfaceOrientations == UIInterfaceOrientationMaskLandscape, "turning by the delegate");
  UITab *tab = [[UITab alloc] initWithTitle:@"One" image:nil identifier:@"one" viewControllerProvider:^UIViewController *(UITab *t) { return [[UINavigationController alloc] initWithRootViewController:[UIViewController new]]; }];
  UITabBarController *tabs = [UITabBarController new];
  tabs.tabs = @[ tab ];
  [tabs loadViewIfNeeded];
  CHECK(((UINavigationController *)tabs.selectedViewController).topViewController.tab == tab, "the tab of a page");
  UIListContentConfiguration *c = [UIListContentConfiguration prominentInsetGroupedHeaderConfiguration];
  c.text = @"Header"; c.alpha = 0.5;
  UIView *made = [c makeContentView];
  CHECK(made.subviews.firstObject.alpha == 0.5 && [(UIListContentConfiguration *)[c copy] alpha] == 0.5, "faint content");
  w.hidden = YES;
  [before makeKeyWindow];
  CHECK([told.lastObject isEqual:UIWindowDidBecomeHiddenNotification] && [told containsObject:UIWindowDidResignKeyNotification], "windows tell at the end: %s", told.description.UTF8String);
  for (id x in tokens) [NSNotificationCenter.defaultCenter removeObserver:x];
}
static BOOL AtAbout(CGFloat a, CGFloat b) { return fabs(a - b) < 0.1; }
static void TestSubtitles(NSString *dir) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  UIViewController *page = [UIViewController new];
  page.view.backgroundColor = UIColor.systemBackgroundColor;
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
  w.rootViewController = nav;
  [w makeKeyAndVisible];
  page.title = @"Trips";
  SIMHostAdvance(0.1);
  CGFloat plain = nav.navigationBar.frame.size.height, first = page.view.safeAreaInsets.top;
  page.navigationItem.subtitle = @"3 this week";
  SIMHostAdvance(0.1);
  nav.navigationBar.accessibilityIdentifier = @"bar";  // it answers to the title otherwise
  CGRect a = FrameOf(@"Trips"), b = FrameOf(@"3 this week");
  CHECK(!CGRectIsNull(b) && nav.navigationBar.frame.size.height == plain && fabs(CGRectGetMidX(a) - CGRectGetMidX(b)) < 1 && fabs(CGRectGetMaxY(a) - CGRectGetMinY(b)) < 1, "small title and subtitle: %g %g", CGRectGetMaxY(a), CGRectGetMinY(b));
  // As Apple's on iOS 27.2, between the tops, the page's start and the heights of the lines
  CHECK(SIMSystemVersion() < 27 || (fabs(a.size.height - 18.33) < 0.4 && fabs(b.size.height - 14.67) < 0.4 && fabs((CGRectGetMinY(a) + CGRectGetMaxY(b)) / 2 - 84) < 0.4), "%g %g, middle %g", a.size.height, b.size.height, (CGRectGetMinY(a) + CGRectGetMaxY(b)) / 2);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"subtitle-small.png"]);
  nav.navigationBar.prefersLargeTitles = YES;
  page.navigationItem.largeTitle = @"All trips"; page.navigationItem.largeSubtitle = @"In the whole year";
  SIMHostAdvance(0.1); SIMHostAdvance(0.1);
  a = FrameOf(@"All trips"); b = FrameOf(@"In the whole year");
  CHECK(!CGRectIsNull(b) && a.origin.x == b.origin.x && page.view.safeAreaInsets.top > first + 60 && CGRectGetMaxY(b) <= page.view.safeAreaInsets.top, "large title and subtitle: %g, page from %g", CGRectGetMaxY(b), page.view.safeAreaInsets.top);
  CHECK(SIMSystemVersion() < 27 || (AtAbout(b.origin.y - a.origin.y, 38.33) && AtAbout(a.origin.y, 122.67) && AtAbout(page.view.safeAreaInsets.top, 116 + 71.33)), "%g %g, page %g", a.origin.y, b.origin.y, page.view.safeAreaInsets.top);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"subtitle-large.png"]);
  w.hidden = YES;
  [before makeKeyWindow];
}
@interface _LinesLayout : UICollectionViewFlowLayout
@end
@implementation _LinesLayout
- (UICollectionViewLayoutAttributes *)layoutAttributesForDecorationViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForDecorationViewOfKind:k withIndexPath:p];
  a.frame = CGRectMake(0, 40, 200, 1); a.zIndex = p.item ? NSIntegerMax - 1 : NSIntegerMax;
  return a;
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r {
  return @[ [self layoutAttributesForDecorationViewOfKind:@"line" atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]], [self layoutAttributesForDecorationViewOfKind:@"line" atIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]] ];
}
@end
static void TestHugeOrder(void) {
  _LinesLayout *l = [_LinesLayout new];
  [l registerClass:[UICollectionReusableView class] forDecorationViewOfKind:@"line"];
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 200, 50) collectionViewLayout:l];
  [c layoutIfNeeded];
  NSMutableArray *order = [NSMutableArray new];
  for (UIView *v in c.subviews) if ([v isKindOfClass:[UICollectionReusableView class]]) [order addObject:@([(UICollectionReusableView *)v simOrder] == NSIntegerMax)];
  CHECK([order isEqual:(@[ @NO, @YES ])], "huge orders: %s", order.description.UTF8String);
}
static void TestBarImageInsets(void) {
  UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 393, 44)];
  UIBarButtonItem *item = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"plus"] style:UIBarButtonItemStylePlain target:nil action:NULL];
  bar.items = @[ item ];
  [bar layoutIfNeeded];
  UIImageView *(^picture)(UIView *) = ^UIImageView *(UIView *v) {
    for (NSMutableArray *all = [NSMutableArray arrayWithObject:v]; all.count; [all removeObjectAtIndex:0]) {
      if ([all[0] isKindOfClass:[UIImageView class]] && [[all[0] superview] isKindOfClass:NSClassFromString(@"_UIButtonBarButton")]) return all[0];
      [all addObjectsFromArray:[all[0] subviews]];
    }
    return nil;
  };
  CGRect before = picture(bar).frame;
  item.imageInsets = UIEdgeInsetsMake(3, 0, -3, 0);
  [bar layoutIfNeeded];
  CHECK(picture(bar) && CGRectEqualToRect(picture(bar).frame, CGRectOffset(before, 0, 3)), "a bar button's image moves: %s", NSStringFromCGRect(picture(bar).frame).UTF8String);
}
static void TestArrangement(void) {
  UIArrangementViewController *a = [UIArrangementViewController new];
  UIViewController *one = [UIViewController new], *two = [UIViewController new];
  a.view.frame = CGRectMake(0, 0, 300, 600);
  [a setViewController:one forPlacement:UIArrangementViewControllerViewPlacementPrimary];
  [a setViewController:two forPlacement:UIArrangementViewControllerViewPlacementSecondary];
  [a.view layoutIfNeeded];
  CHECK(CGRectEqualToRect(one.view.frame, CGRectMake(0, 0, 300, 300)) && CGRectEqualToRect(two.view.frame, CGRectMake(0, 300, 300, 300)), "a split puts the primary page on top in an upright container");
  CHECK(two.parentViewController == a && [a placementForViewController:two] == UIArrangementViewControllerViewPlacementSecondary && [a stateForPlacement:UIArrangementViewControllerViewPlacementPrimary].splitAxis == UIAxisVertical, "pages are children and know their place");
  UISplitArrangement *s = [UISplitArrangement splitArrangement];
  UISplitArrangementViewProperties *p = [s.defaultViewProperties copy];
  UISplitArrangementDimensionRange *r = [UISplitArrangementDimensionRange new];
  r.minimum = [UISplitArrangementDimension absoluteDimension:250]; r.preferred = [UISplitArrangementDimension fractionalDimension:0.3];
  p.width = r;
  [s setViewProperties:p forPlacement:UIArrangementViewControllerViewPlacementPrimary];
  [a updateArrangement:s];
  a.view.frame = CGRectMake(0, 0, 600, 300); [a.view layoutIfNeeded];
  CHECK(CGRectEqualToRect(one.view.frame, CGRectMake(0, 0, 250, 300)) && CGRectEqualToRect(two.view.frame, CGRectMake(250, 0, 350, 300)), "a split keeps to the least width");
  s.axes = UIAxisVertical; [a updateArrangement:s]; [a.view layoutIfNeeded];
  CHECK(two.view.hidden && one.view.frame.size.width == 600 && [a stateForPlacement:UIArrangementViewControllerViewPlacementSecondary].hidden, "along an axis that is left out only the primary page shows");
  [a updateArrangement:[UIOverlayArrangement overlayArrangement]]; [a.view layoutIfNeeded];
  CHECK(!two.view.hidden && a.view.subviews.lastObject == one.view && two.view.frame.size.width == 600 && [a stateForPlacement:UIArrangementViewControllerViewPlacementPrimary].zIndex == 1, "an overlay puts the primary page over the other");
  [a setViewController:nil forPlacement:UIArrangementViewControllerViewPlacementPrimary];
  CHECK(!one.parentViewController && !one.view.superview, "a page taken out leaves");

  id<UITraitOverrides> o = two.traitOverrides; o.userInterfaceStyle = UIUserInterfaceStyleDark;
  CHECK([o containsTrait:UITraitUserInterfaceStyle.class], "trait overrides are a protocol in Objective-C");
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 300, 600)]; UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(30, 40, 10, 10)]; [w addSubview:dot];
  id<UIPopoverPresentationControllerSourceItem> source = dot;
  CHECK(CGRectEqualToRect([source frameInView:w], CGRectMake(30, 40, 10, 10)), "where a source item is");
  NSObject *holder = [NSObject new];
  objc_setAssociatedObject(holder, (void *)&objc_setAssociatedObject, @1, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  objc_setAssociatedObject(holder, @selector(count), @2, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  CHECK([objc_getAssociatedObject(holder, (void *)&objc_setAssociatedObject) isEqual:@1] && [objc_getAssociatedObject(holder, sel_registerName("count")) isEqual:@2], "functions and selectors are keys");
  CATransform3D t = CATransform3DMakeScale(2, 3, 4); NSValue *boxed = @(t);
  CHECK(CATransform3DEqualToTransform(boxed.CATransform3DValue, t), "a transform in a box");
  UIToolbarAppearance *look = [UIToolbarAppearance new]; look.backgroundColor = UIColor.redColor; look.prominentButtonAppearance.normal.titleTextAttributes = @{ NSForegroundColorAttributeName: UIColor.greenColor };
  NSData *data = [NSKeyedArchiver archivedDataWithRootObject:look];
  UIToolbarAppearance *back = [NSKeyedUnarchiver unarchiveObjectWithData:data];
  CHECK([back.backgroundColor isEqual:UIColor.redColor] && back.backgroundEffect && [back.doneButtonAppearance.normal.titleTextAttributes[NSForegroundColorAttributeName] isEqual:UIColor.greenColor], "a bar's look in an archive");
}
static void TestBarsAndCommands(void) {
  UINavigationBar *empty = [UINavigationBar new];  // as a storyboard sets it, before the bar has items
  empty.barStyle = UIBarStyleBlack; empty.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.redColor};
  UIImage *plus = [UIImage systemImageNamed:@"plus"];
  UINavigationBar *bar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 0, 393, 54)];
  UINavigationItem *item = [[UINavigationItem alloc] initWithTitle:@"T"];
  NSMutableArray *b = [NSMutableArray new];
  for (int i = 0; i < 3; i++) [b addObject:[[UIBarButtonItem alloc] initWithImage:plus landscapeImagePhone:nil style:UIBarButtonItemStylePlain target:nil action:NULL]];
  item.rightBarButtonItems = b;
  bar.items = @[ item ];
  [bar layoutIfNeeded];
  UIView *(^content)(void) = ^UIView * { for (UIView *v in bar.subviews) if ([v isKindOfClass:NSClassFromString(@"_UINavigationBarContentView")]) return v; return nil; };
  int (^pieces)(void) = ^{ int n = 0; for (UIView *v in content().subviews) if ([v isKindOfClass:NSClassFromString(@"SIMGlassView")]) n++; return n; };
  if (SIMSystemVersion() >= 26) {
    CHECK(pieces() == 1, "one piece of glass: %d", pieces());
    [b[0] setSharesBackground:NO]; [bar layoutIfNeeded];
    CHECK(pieces() == 1 && [b[1] sharesBackground] && ![b[0] sharesBackground], "two of three share");
    [b[1] setHidesSharedBackground:YES]; [bar layoutIfNeeded];
    CHECK(pieces() == 0, "none share: %d", pieces());
  }
  UITabBar *tabs = [[UITabBar alloc] initWithFrame:CGRectMake(0, 0, 393, 49)];
  UITabBarItem *one = [[UITabBarItem alloc] initWithTitle:@"One" image:plus tag:0];
  tabs.items = @[ one ];
  [tabs layoutIfNeeded];
  UILabel *(^label)(UIView *) = nil;
  __block __weak UILabel *(^again)(UIView *);
  again = label = ^UILabel *(UIView *v) { if ([v isKindOfClass:[UILabel class]]) return (UILabel *)v; for (UIView *x in v.subviews) { UILabel *l = again(x); if (l) return l; } return nil; };
  CGFloat y = label(tabs).frame.origin.y;
  one.titlePositionAdjustment = UIOffsetMake(0, -3);
  tabs.items = @[ one ]; [tabs layoutIfNeeded];
  CHECK(label(tabs).frame.origin.y == y - 3, "moved title: %g %g", y, label(tabs).frame.origin.y);
  if (SIMSystemVersion() >= 26) {
    UITabBar *five = [[UITabBar alloc] initWithFrame:CGRectMake(0, 0, 360, 49)];
    NSMutableArray *all = [NSMutableArray new];
    for (int i = 0; i < 5; i++) [all addObject:[[UITabBarItem alloc] initWithTitle:@"One" image:plus tag:i]];
    five.items = all; [five layoutIfNeeded];
    CGFloat pill = label(five).superview.bounds.size.width;
    CHECK(fabs(pill - 67.87) < 0.1, "five tabs in a narrow bar have narrower pills: %g", pill);
  }
  UICommand *c = [UICommand commandWithTitle:@"C" image:nil action:@selector(copy:) propertyList:nil];
  [c simSetAlternates:@[ [UICommandAlternate alternateWithTitle:@"D" action:@selector(cut:) modifierFlags:UIKeyModifierAlternate] ]];
  CHECK([[(UICommand *)[c copy] alternates].firstObject.title isEqual:@"D"], "alternates");
  UIScene *scene = UIApplication.sharedApplication.connectedScenes.anyObject;
  CHECK([[SceneWindow alloc] initWithWindowScene:(UIWindowScene *)scene].windowScene == scene, "a window that only a scene can make");
  UITextField *secret = [UITextField new];
  CHECK([NSStringFromClass([secret.subviews.firstObject class]) containsString:@"TextLayoutCanvasView"], "what hides a page from screenshots: %@", secret.subviews);
  HidingNavigation *hiding = [HidingNavigation new];
  hiding.delegate = hiding;
  (void)hiding.view;
  [hiding pushViewController:[UIViewController new] animated:NO];
  [hiding.view layoutIfNeeded];  // off the screen, that is when pages change
  CHECK(hiding.shows == 1, "a delegate that an app hides is still asked: %d", hiding.shows);
  HidingTextView *hidden = [[HidingTextView alloc] initWithFrame:CGRectMake(0, 0, 100, 50)];
  hidden.delegate = hidden;
  hidden.text = @"one\ntwo\nthree\nfour\nfive\nsix";
  hidden.selectedRange = NSMakeRange(2, 1);
  hidden.contentOffset = CGPointMake(0, 20);
  CHECK(hidden.scrolls && hidden.changes, "and of a text view: %d %d", hidden.scrolls, hidden.changes);
  {
    // An English app whose only other language is Arabic: the Base folder stands for English.
    NSString *folder = [NSTemporaryDirectory() stringByAppendingPathComponent:@"base-and-arabic.bundle"];
    for (NSString *l in @[ @"Base.lproj", @"ar.lproj" ])
      [NSFileManager.defaultManager createDirectoryAtPath:[folder stringByAppendingPathComponent:l] withIntermediateDirectories:YES attributes:nil error:NULL];
    [@{@"CFBundleDevelopmentRegion" : @"en"} writeToFile:[folder stringByAppendingPathComponent:@"Info.plist"] atomically:YES];
    CHECK([[NSBundle bundleWithPath:folder].preferredLocalizations.firstObject isEqual:@"en"]);
  }
  {
    // A search controller's bar above a table, without sizeToFit.
    UISearchController *search = [[UISearchController alloc] initWithSearchResultsController:nil];
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) style:UITableViewStylePlain];
    table.tableHeaderView = search.searchBar;
    [table layoutIfNeeded];
    CHECK(search.searchBar.frame.size.height >= 56);
    CGRect f = [search.searchBar convertRect:search.searchBar.searchTextField.bounds fromView:search.searchBar.searchTextField];
    CHECK(f.origin.y >= 5 && f.size.height >= 20);
  }
  CHECK(CGRectIsNull([[UIView new] convertRect:CGRectNull fromView:nil]));
  NSArray *(^fits)(NSArray *, NSString *) = ^(NSArray *all, NSString *wanted) { return [NSBundle preferredLocalizationsFromArray:all forPreferences:@[ wanted ]]; };
  CHECK([fits(@[ @"ro", @"en_GB", @"en" ], @"en-US") isEqual:@[ @"en" ]] && [fits(@[ @"ro", @"en-GB" ], @"en-US") isEqual:@[ @"en-GB" ]]);
  CHECK([fits(@[ @"it", @"zh_CN", @"zh_TW" ], @"zh-Hant-HK") isEqual:@[ @"zh_TW" ]] && [fits(@[ @"zh_HK", @"zh-Hans" ], @"zh-Hans-US") isEqual:@[ @"zh-Hans" ]]);
  CHECK([fits(@[ @"ro", @"pt", @"pt_BR" ], @"pt-BR") isEqual:@[ @"pt_BR" ]] && [fits(@[ @"ro", @"nb" ], @"de") isEqual:@[ @"ro" ]] && !fits(@[], @"de").count);
  // Base.lproj counts as the language that an app was written in.
  NSString *small = [NSTemporaryDirectory() stringByAppendingPathComponent:@"small.bundle"];
  for (NSString *l in @[ @"Base.lproj", @"he.lproj" ]) [NSFileManager.defaultManager createDirectoryAtPath:[small stringByAppendingPathComponent:l] withIntermediateDirectories:YES attributes:nil error:NULL];
  [@{@"CFBundleDevelopmentRegion" : @"en"} writeToFile:[small stringByAppendingPathComponent:@"Info.plist"] atomically:YES];
  CHECK([[NSBundle bundleWithPath:small].preferredLocalizations isEqual:@[ @"en" ]], "%s", [NSBundle bundleWithPath:small].preferredLocalizations.description.UTF8String);
  // Observed structs arrive whole
  Noted *noted = [Noted new]; noted.values = [NSMutableArray new];
  Structs *parts = [Structs new]; parts.inner = [UIScrollView new];
  NSArray *paths = @[ @"range", @"turn", @"inner.bounds", @"inner.center", @"inner.contentSize", @"inner.contentOffset", @"inner.contentInset" ];
  for (NSString *k in paths) [parts addObserver:noted forKeyPath:k options:NSKeyValueObservingOptionNew context:NULL];
  parts.range = NSMakeRange(3, 4); parts.turn = CGAffineTransformMake(1, 2, 3, 4, 5, 6);
  parts.inner.bounds = CGRectMake(0, 0, 30, 40); parts.inner.center = CGPointMake(7, 8); parts.inner.contentSize = CGSizeMake(300, 400);
  parts.inner.contentInset = UIEdgeInsetsMake(1, 2, 3, 4); parts.inner.contentOffset = CGPointMake(5, 6);
  CHECK(NSEqualRanges(parts.range, NSMakeRange(3, 4)) && parts.turn.ty == 6 && parts.turn.a == 1);
  CHECK(CGSizeEqualToSize(parts.inner.bounds.size, CGSizeMake(30, 40)) && CGPointEqualToPoint(parts.inner.center, CGPointMake(7, 8)) && parts.inner.contentSize.height == 400);
  CHECK(parts.inner.contentInset.right == 4 && parts.inner.contentInset.top == 1 && CGPointEqualToPoint(parts.inner.contentOffset, CGPointMake(5, 6)), "%s", NSStringFromCGPoint(parts.inner.contentOffset).UTF8String);
  for (NSString *k in paths) { CHECK([noted.values containsObject:k], "%s is told", k.UTF8String); [parts removeObserver:noted forKeyPath:k]; }
  UIView *sheet = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
  UIScrollView *early = [UIScrollView new];
  early.translatesAutoresizingMaskIntoConstraints = NO;
  [sheet addSubview:early];
  for (NSNumber *n in @[ @(NSLayoutAttributeTop), @(NSLayoutAttributeBottom), @(NSLayoutAttributeLeading), @(NSLayoutAttributeTrailing) ])
    [NSLayoutConstraint constraintWithItem:early attribute:n.integerValue relatedBy:NSLayoutRelationEqual toItem:sheet attribute:n.integerValue multiplier:1 constant:0].active = YES;
  early.contentSize = CGSizeMake(200, 100);
  early.contentOffset = CGPointMake(0, 100);  // the end, for a height of 0
  [sheet layoutIfNeeded];
  CHECK(early.bounds.size.height == 100 && early.contentOffset.y == 0, "an offset from before the first layout: %f", early.contentOffset.y);
  __block int answered = 0;
  [scene openURL:[NSURL URLWithString:@"nothing-has-this:x"] options:nil completionHandler:^(BOOL ok) { answered = ok ? 1 : 2; }];
  for (int i = 0; i < 5 && !answered; i++) { SIMHostAdvance(0.1); [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]]; }
  CHECK(!scene || answered == 2, "links from a scene: %d", answered);
}
// Pages start below bars that aren't translucent.
static void TestSolidBars(void) {
  UIViewController *was = gWindow.rootViewController;
  UIViewController *page = [UIViewController new], *next = [UIViewController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  gWindow.rootViewController = n; [gWindow layoutIfNeeded];
  CGFloat high = gWindow.bounds.size.height, top = page.view.safeAreaInsets.top, low = page.view.safeAreaInsets.bottom;
  CHECK(page.view.frame.origin.y == 0 && page.view.bounds.size.height == high && top > 90, "under a translucent bar: %g", top);
  n.navigationBar.translucent = NO; [gWindow layoutIfNeeded];
  CHECK(fabs(page.view.frame.origin.y - top) < 0.01 && page.view.bounds.size.height - high + top < 0.01 && page.view.safeAreaInsets.top == 0 && page.view.safeAreaInsets.bottom == low, "below a solid bar: %g %g", page.view.frame.origin.y, page.view.safeAreaInsets.top);
  page.extendedLayoutIncludesOpaqueBars = YES; [gWindow layoutIfNeeded];
  CHECK(page.view.frame.origin.y == 0 && page.view.safeAreaInsets.top == top, "under it by its own wish");
  page.edgesForExtendedLayout = UIRectEdgeNone;
  CHECK(page.view.frame.origin.y == 0, "a page's edges count from the next layout on");
  page.edgesForExtendedLayout = UIRectEdgeAll;
  [n pushViewController:next animated:NO]; [gWindow layoutIfNeeded];
  CHECK(fabs(next.view.frame.origin.y - top) < 0.01 && next.view.safeAreaInsets.top == 0, "a pushed page: %g", next.view.frame.origin.y);
  next.edgesForExtendedLayout = UIRectEdgeNone; n.navigationBar.translucent = YES; [gWindow layoutIfNeeded];
  CHECK(fabs(next.view.frame.origin.y - top) < 0.01, "no edge under bars");
  [n setNavigationBarHidden:YES animated:NO]; [gWindow layoutIfNeeded];
  CHECK(next.view.frame.origin.y == 0, "without a bar: %g", next.view.frame.origin.y);
  // Made solid before there is a window, with a stack in a scroll view: its margins don't count the bar again.
  page = [UIViewController new]; n = [[UINavigationController alloc] initWithRootViewController:page]; n.navigationBar.translucent = NO;
  UIScrollView *roll = [[UIScrollView alloc] initWithFrame:gWindow.bounds]; UIStackView *stack = [UIStackView new]; UILabel *text = [UILabel new];
  text.numberOfLines = 0; text.text = [@"" stringByPaddingToLength:200 withString:@"long words " startingAtIndex:0];
  [text setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
  stack.layoutMarginsRelativeArrangement = YES; stack.layoutMargins = UIEdgeInsetsMake(30, 30, 30, 30); [stack addArrangedSubview:text];
  for (UIView *v in @[ roll, stack ]) {
    UIView *in = v == roll ? page.view : roll; v.translatesAutoresizingMaskIntoConstraints = NO; [in addSubview:v];
    [NSLayoutConstraint activateConstraints:@[ [v.topAnchor constraintEqualToAnchor:in.topAnchor], [v.bottomAnchor constraintEqualToAnchor:in.bottomAnchor], [v.leftAnchor constraintEqualToAnchor:in.leftAnchor], [v.rightAnchor constraintEqualToAnchor:in.rightAnchor], [v.widthAnchor constraintEqualToAnchor:page.view.widthAnchor] ]];
  }
  UIWindow *late = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds]; late.rootViewController = n; late.hidden = NO; [late layoutIfNeeded];
  CHECK(fabs(page.view.frame.origin.y - top) < 0.01 && fabs(text.frame.origin.y - 30) < 0.01, "solid before the window: %g %g", page.view.frame.origin.y, text.frame.origin.y);
  CHECK(fabs(text.frame.size.width - (gWindow.bounds.size.width - 60)) < 0.01 && text.frame.size.height > 50, "text wraps although it resists: %g %g", text.frame.size.width, text.frame.size.height);
  late.hidden = YES;
  UITableViewController *list = [UITableViewController new];
  n = [[UINavigationController alloc] initWithRootViewController:list]; n.navigationBar.translucent = NO;
  UITabBarController *tabs = [UITabBarController new]; UIViewController *plain = [UIViewController new];
  tabs.viewControllers = @[ n, plain ]; tabs.tabBar.translucent = NO;
  gWindow.rootViewController = tabs; [gWindow layoutIfNeeded];
  CGFloat bar = tabs.tabBar.frame.origin.y;
  CHECK(list.tableView.contentOffset.y == 0 && list.tableView.adjustedContentInset.top == 0 && fabs(list.tableView.frame.origin.y - top) < 0.01, "a list: %g", list.tableView.contentOffset.y);
  CHECK(CGRectGetMaxY(list.view.frame) == bar, "above a solid tab bar: %g %g", CGRectGetMaxY(list.view.frame), bar);
  // Measured on iOS 18.0 and 27.2: a solid tab bar doesn't count for a page that goes on under it.
  list.extendedLayoutIncludesOpaqueBars = YES; [gWindow layoutIfNeeded];
  CHECK(list.view.frame.size.height == high && list.view.safeAreaInsets.top == top && list.view.safeAreaInsets.bottom == low, "under a solid tab bar by its own wish: %g", list.view.safeAreaInsets.bottom);
  tabs.selectedIndex = 1; [gWindow layoutIfNeeded];
  CHECK(plain.view.frame.size.height == bar && plain.view.safeAreaInsets.bottom == 0, "a page without navigation: %g %g", plain.view.frame.size.height, bar);
  tabs.tabBar.translucent = YES; [gWindow layoutIfNeeded];
  CHECK(plain.view.frame.size.height == high && plain.view.safeAreaInsets.bottom == high - bar, "translucent again: %g", plain.view.safeAreaInsets.bottom);
  gWindow.rootViewController = was; [gWindow layoutIfNeeded];
}
@interface SIMRangesDelegate : NSObject <UITextFieldDelegate, UITextViewDelegate>
@property(nonatomic) int many, one, shown, closed;
@end
@implementation SIMRangesDelegate
- (BOOL)textField:(UITextField *)f shouldChangeCharactersInRange:(NSRange)r replacementString:(NSString *)s { _one++; return YES; }
- (BOOL)textField:(UITextField *)f shouldChangeCharactersInRanges:(NSArray<NSValue *> *)r replacementString:(NSString *)s { _many += r.count; return ![s isEqual:@"no"]; }
- (void)textView:(UITextView *)v willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { _shown++; }
- (void)textView:(UITextView *)v willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { _closed++; }
@end
@interface SIMValidatingView : UIView
@end
@implementation SIMValidatingView
- (BOOL)canBecomeFirstResponder { return YES; }
- (void)validateCommand:(UICommand *)c { if (sel_isEqual(c.action, @selector(simDoIt:))) c.state = UIMenuElementStateOn; }
- (void)simDoIt:(id)s {}
@end
extern UICommand *SIMValidated(UICommand *command);
static void TestKeyboardProxy(UITextField *f) {
  id<UITextDocumentProxy> p = [UIInputViewController new].textDocumentProxy;
  [f becomeFirstResponder]; f.text = @"";
  [p setMarkedText:@"ka" selectedRange:NSMakeRange(2, 0)];
  CHECK([f.text isEqual:@"ka"] && f.markedTextRange, "marked through the proxy");
  [p unmarkText];
  CHECK([f.text isEqual:@"ka"] && !f.markedTextRange && p.documentIdentifier, "and unmarked");
}
static void TestTextMembers(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UIView *v = w.rootViewController.view;
  SIMRangesDelegate *d = [SIMRangesDelegate new];
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, 300, 34)];
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(20, 200, 300, 200)];
  f.delegate = d; t.delegate = d;
  [v addSubview:f]; [v addSubview:t];
  [f becomeFirstResponder];
  [f insertText:@"ab"]; [f insertText:@"no"];
  if (SIMSystemVersion() >= 26) CHECK([f.text isEqual:@"ab"] && d.many == 2 && d.one == 0, "several ranges: %d %d", d.many, d.one);
  else CHECK([f.text isEqual:@"abno"] && d.many == 0 && d.one == 2, "one range: %d %d", d.many, d.one);
  t.text = @"Hello world";
  [t becomeFirstResponder];
  [t beginFloatingCursorAtPoint:[t caretRectForPosition:[t positionFromPosition:t.beginningOfDocument offset:3]].origin];
  NSUInteger near = t.selectedRange.location;
  [t updateFloatingCursorAtPoint:CGPointMake(290, 18)]; [t endFloatingCursor];
  CHECK(near == 3 && t.selectedRange.location == 11 && !t.selectedRange.length, "a floating cursor takes the caret along: %lu %lu", (unsigned long)near, (unsigned long)t.selectedRange.location);
  t.selectedRange = NSMakeRange(6, 5);
  UITextRange *r = t.selectedTextRange;
  id state = t.interactionState;
  CHECK([[t attributedTextInRange:r].string isEqual:@"world"] && [t characterOffsetOfPosition:r.end withinRange:r] == 5 && ![t positionWithinRange:r atCharacterOffset:6], "text in a range");
  [t select:nil]; [t copy:nil];
  UIWindow *key = w;
  SIMHostTouch(UITouchPhaseBegan, 1, [t convertPoint:CGPointMake(30, 18) toView:key]);
  for (int i = 0; i < 8; i++) SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseEnded, 1, [t convertPoint:CGPointMake(30, 18) toView:key]);
  for (int i = 0; i < 4; i++) SIMHostAdvance(0.1);
  CHECK(d.shown == 1 && d.closed == 0, "the edit menu opens: %d %d", d.shown, d.closed);
  NSMutableArray *names = [NSMutableArray new];
  for (UIMenu *g in [SIMEditMenu standardActionsFor:t]) for (UIMenuElement *e in g.children) [names addObject:e.title];
  CHECK([[names componentsJoinedByString:@" "] hasSuffix:@"AutoFill Look Up Share…"], "what the system adds: %s", [names componentsJoinedByString:@" "].UTF8String);
  t.text = @"Hello world!";
  for (int i = 0; i < 5; i++) SIMHostAdvance(0.1);
  CHECK(d.closed == 1, "and closes: %d", d.closed);
  [t resignFirstResponder];
  t.interactionState = state;
  CHECK(t.isFirstResponder && NSEqualRanges(t.selectedRange, NSMakeRange(6, 5)), "interaction state");
  [t replaceRange:t.selectedTextRange withAttributedText:[[NSAttributedString alloc] initWithString:@"you" attributes:@{ NSForegroundColorAttributeName : UIColor.redColor }]];
  CHECK([t.text isEqual:@"Hello you!"] && [[t.textStorage attribute:NSForegroundColorAttributeName atIndex:7 effectiveRange:NULL] isEqual:UIColor.redColor], "text with looks: %s", t.text.UTF8String);
  TestKeyboardProxy(f);
  SIMValidatingView *m = [SIMValidatingView new];
  [v addSubview:m]; [m becomeFirstResponder];
  UICommand *yes = SIMValidated([UICommand commandWithTitle:@"Y" image:nil action:@selector(simDoIt:) propertyList:nil]), *no = SIMValidated([UICommand commandWithTitle:@"N" image:nil action:@selector(simNobodyDoes:) propertyList:nil]);
  CHECK(yes.state == UIMenuElementStateOn && !yes.attributes && no.attributes == UIMenuElementAttributesDisabled, "commands are validated");
  [m resignFirstResponder];
  w.hidden = YES;
  [before makeKeyWindow];
}
@interface SIMSlideTabs : NSObject <UITabBarControllerDelegate, UIViewControllerAnimatedTransitioning>
@property(nonatomic) int ended, completed;
@property(nonatomic, strong) UIPercentDrivenInteractiveTransition *hand;
@end
@implementation SIMSlideTabs
- (id<UIViewControllerAnimatedTransitioning>)tabBarController:(UITabBarController *)t animationControllerForTransitionFromViewController:(UIViewController *)a toViewController:(UIViewController *)b { return self; }
- (id<UIViewControllerInteractiveTransitioning>)tabBarController:(UITabBarController *)t interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)a { return _hand; }
- (NSTimeInterval)transitionDuration:(id<UIViewControllerContextTransitioning>)x { return 0.4; }
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)x {
  UIView *to = [x viewForKey:UITransitionContextToViewKey], *from = [x viewForKey:UITransitionContextFromViewKey];
  CGFloat w = x.containerView.bounds.size.width;
  [x.containerView addSubview:to];
  to.transform = CGAffineTransformMakeTranslation(w, 0);
  [UIView animateWithDuration:0.4 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{ to.transform = CGAffineTransformIdentity; from.transform = CGAffineTransformMakeTranslation(-w, 0); }
                   completion:^(BOOL f) { from.transform = CGAffineTransformIdentity; [x completeTransition:!x.transitionWasCancelled]; }];
}
- (void)animationEnded:(BOOL)done { _ended++; _completed += done; }
@end
@interface SIMHeardPage : UIViewController
@property(nonatomic, strong) NSMutableString *heard;
@end
@implementation SIMHeardPage
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; [_heard appendFormat:@"+%@", self.title]; }
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; [_heard appendFormat:@"!%@", self.title]; }
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; [_heard appendFormat:@"-%@", self.title]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [_heard appendFormat:@".%@", self.title]; }
@end
static void TestTabTransitions(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  UITabBarController *t = [UITabBarController new];
  NSMutableString *heard = [NSMutableString new];
  NSMutableArray *pages = [NSMutableArray new];
  for (NSString *n in @[ @"A", @"B", @"C" ]) { SIMHeardPage *p = [SIMHeardPage new]; p.title = n; p.heard = heard; [pages addObject:p]; }
  t.viewControllers = pages;
  w.rootViewController = t;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.2);
  UIView *a = [pages[0] view], *b = [pages[1] view], *c = [pages[2] view];
  SIMSlideTabs *d = [SIMSlideTabs new];
  t.delegate = d;
  [heard setString:@""];
  t.selectedIndex = 1;
  SIMHostAdvance(0.2);
  CGFloat x = b.layer.presentationLayer.frame.origin.x;
  CHECK(a.window && b.window && x > 100 && x < 300, "halfway between two tabs: %g", x);
  CHECK([heard isEqual:@"-A+B"], "told at the start: %s", heard.UTF8String);
  for (int i = 0; i < 4; i++) SIMHostAdvance(0.1);
  CHECK(!a.window && b.window && d.ended == 1 && d.completed == 1 && [heard isEqual:@"-A+B.A!B"], "and at the end: %s", heard.UTF8String);
  // A second change ends the first at once.
  t.selectedIndex = 2; SIMHostAdvance(0.1); t.selectedIndex = 0;
  for (int i = 0; i < 6; i++) SIMHostAdvance(0.1);
  CHECK(a.window && !b.window && !c.window && d.ended == 3 && t.selectedIndex == 0, "two changes in a row: %d", d.ended);
  // By hand, and given up.
  d.hand = [UIPercentDrivenInteractiveTransition new];
  [heard setString:@""];
  t.selectedIndex = 1;
  [d.hand updateInteractiveTransition:0.5]; SIMHostAdvance(0.05);
  x = b.layer.presentationLayer.frame.origin.x;
  CHECK(fabs(x - 196.5) < 2, "under the finger: %g", x);
  [d.hand cancelInteractiveTransition];
  for (int i = 0; i < 6; i++) SIMHostAdvance(0.1);
  CHECK(t.selectedIndex == 0 && a.window && !b.window && t.tabBar.selectedItem == [pages[0] tabBarItem] && d.completed == 3, "given up: %d %s", d.completed, heard.UTF8String);
  w.hidden = YES;
  [before makeKeyWindow];
}
// A popover that becomes a sheet, notes of a text storage, and named accessibility actions.
@interface SIMAdaptWatcher : NSObject <UIPopoverPresentationControllerDelegate> @property(nonatomic) NSMutableArray *log; @end
@implementation SIMAdaptWatcher
- (void)presentationController:(UIPresentationController *)c prepareAdaptivePresentationController:(UIPresentationController *)a { [_log addObject:[a isKindOfClass:UISheetPresentationController.class] ? @"sheet" : @"other"]; }
- (void)presentationController:(UIPresentationController *)c willPresentWithAdaptiveStyle:(UIModalPresentationStyle)s transitionCoordinator:(id<UIViewControllerTransitionCoordinator>)k { [_log addObject:s == UIModalPresentationNone ? @"none" : @"adapted"]; }
@end
static void TestAdaptAndStorage(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new]; [w makeKeyAndVisible];
  SIMAdaptWatcher *d = [SIMAdaptWatcher new]; d.log = [NSMutableArray array];
  UIViewController *p = [UIViewController new]; p.modalPresentationStyle = UIModalPresentationPopover;
  p.popoverPresentationController.sourceView = w.rootViewController.view; p.popoverPresentationController.delegate = d;
  [w.rootViewController presentViewController:p animated:NO completion:nil]; SIMHostAdvance(0.1);
  NSArray *adapted = @[@"sheet", @"adapted"];
  CHECK([d.log isEqual:adapted], "popover as a sheet: %s", d.log.description.UTF8String);
  [p dismissViewControllerAnimated:NO completion:nil]; SIMHostAdvance(0.1);
  [d.log removeAllObjects];
  UIViewController *q = [UIViewController new]; q.modalPresentationStyle = UIModalPresentationPageSheet; q.presentationController.delegate = (id)d;
  [w.rootViewController presentViewController:q animated:NO completion:nil]; SIMHostAdvance(0.1);
  CHECK([d.log isEqual:(@[@"none"])], "plain sheet: %s", d.log.description.UTF8String);
  if (UIDevice.currentDevice.systemVersion.intValue >= 26 && UIScreen.mainScreen.bounds.size.width < 500) {
    // A full sheet over it begins 10 points lower, and it gets 15 points narrower at each side.
    CGRect one = [q.view convertRect:q.view.bounds toView:nil];
    UIViewController *r = [UIViewController new]; r.modalPresentationStyle = UIModalPresentationPageSheet;
    [q presentViewController:r animated:NO completion:nil]; SIMHostAdvance(0.1);
    CGRect two = [r.view convertRect:r.view.bounds toView:nil], under = [q.view convertRect:q.view.bounds toView:nil];
    CHECK(fabs(two.origin.y - one.origin.y - 10) < 0.5 && fabs(under.origin.y - one.origin.y) < 0.5 && fabs(under.origin.x - 15) < 0.5, "sheet over a sheet: %g %g %g %g", one.origin.y, two.origin.y, under.origin.y, under.origin.x);
    [r dismissViewControllerAnimated:YES completion:nil]; SIMHostAdvance(1);
    CHECK(CGRectEqualToRect([q.view convertRect:q.view.bounds toView:nil], one), "sheet uncovered");
  }
  [q dismissViewControllerAnimated:NO completion:nil]; SIMHostAdvance(0.1);
  w.hidden = YES; [before makeKeyAndVisible];

  NSTextStorage *t = [[NSTextStorage alloc] initWithString:@"one"];
  __block int will = 0, did = 0;
  id a = [NSNotificationCenter.defaultCenter addObserverForName:NSTextStorageWillProcessEditingNotification object:t queue:nil usingBlock:^(NSNotification *n) { will++; }];
  id b = [NSNotificationCenter.defaultCenter addObserverForName:NSTextStorageDidProcessEditingNotification object:t queue:nil usingBlock:^(NSNotification *n) { did++; }];
  [t replaceCharactersInRange:NSMakeRange(0, 3) withString:@"two"];
  CHECK(will == 1 && did == 1, "storage notes %d %d", will, did);
  [NSNotificationCenter.defaultCenter removeObserver:a]; [NSNotificationCenter.defaultCenter removeObserver:b];

  __block int ran = 0;
  UIAccessibilityCustomAction *act = [[UIAccessibilityCustomAction alloc] initWithAttributedName:[[NSAttributedString alloc] initWithString:@"Edit"] image:nil actionHandler:^BOOL(UIAccessibilityCustomAction *x) { ran++; return YES; }];
  act.category = UIAccessibilityCustomActionCategoryEdit;
  act.actionHandler(act);
  CHECK([act.name isEqual:@"Edit"] && ran == 1 && [act.category isEqual:UIAccessibilityCustomActionCategoryEdit], "named action");
  UIAccessibilityCustomRotor *r = [[UIAccessibilityCustomRotor alloc] initWithAttributedName:[[NSAttributedString alloc] initWithString:@"Links"] itemSearchBlock:^UIAccessibilityCustomRotorItemResult *(UIAccessibilityCustomRotorSearchPredicate *x) { return nil; }];
  CHECK([r.name isEqual:@"Links"], "rotor name"); r.name = @"Pictures";
  CHECK([r.attributedName.string isEqual:@"Pictures"], "rotor attributed name");
}
// Two fingers over a list, and one over its circles.
@interface SIMManyPicker : UIViewController <UITableViewDataSource, UITableViewDelegate> @property(nonatomic) NSMutableArray *log; @property(nonatomic) UITableView *list; @end
@implementation SIMManyPicker
- (void)viewDidLoad { [super viewDidLoad]; _log = [NSMutableArray new]; _list = [[UITableView alloc] initWithFrame:self.view.bounds]; _list.rowHeight = 50; _list.dataSource = self; _list.delegate = self; _list.allowsMultipleSelectionDuringEditing = YES; [self.view addSubview:_list]; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 60; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil]; c.textLabel.text = [NSString stringWithFormat:@"%d", (int)p.row]; return c; }
- (BOOL)tableView:(UITableView *)t shouldBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)p { [_log addObject:@"should"]; return YES; }
- (void)tableView:(UITableView *)t didBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)p { [_log addObject:@"began"]; [t setEditing:YES animated:NO]; }
- (void)tableViewDidEndMultipleSelectionInteraction:(UITableView *)t { [_log addObject:@"ended"]; }
@end
static void TestManyPicks(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  SIMManyPicker *v = [SIMManyPicker new]; w.rootViewController = v; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
  UITableView *t = v.list;
  CGFloat (^at)(int) = ^CGFloat(int row) { return CGRectGetMidY([t convertRect:[t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]] toView:nil]); };
  CGFloat top = t.contentOffset.y, y = at(2) + (at(3) - at(2)) / 2 - 3;  // close to the row's end, so that the pan begins in the next one
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(150, y)); SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(200, y)); SIMHostAdvance(0.02);
  for (int i = 1; i <= 10; i++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(150, y + 20 * i)); SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(200, y + 20 * i)); SIMHostAdvance(0.02); }
  CHECK(t.editing && t.indexPathsForSelectedRows.count == 5, "two fingers: %d rows, %s", (int)t.indexPathsForSelectedRows.count, v.log.description.UTF8String);
  // Going back lets go of the rows below.
  y = at(4);
  SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(150, y)); SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(200, y)); SIMHostAdvance(0.02);
  CHECK(t.indexPathsForSelectedRows.count == 3, "back: %d rows", (int)t.indexPathsForSelectedRows.count);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(150, y)); SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(200, y)); SIMHostAdvance(0.1);
  NSArray *all = @[ @"should", @"began", @"ended" ];
  CHECK([v.log isEqual:all], "asked once: %s", v.log.description.UTF8String);
  CHECK(t.contentOffset.y == top, "the list stays: %g", t.contentOffset.y);
  // One finger over the circles, from a picked row, takes rows away.
  SIMHostSwipe(CGPointMake(20, at(3)), CGPointMake(20, at(7)), 0.3); SIMHostAdvance(0.2);
  CHECK(t.indexPathsForSelectedRows.count == 1 && t.contentOffset.y == top, "circles: %d rows, at %g", (int)t.indexPathsForSelectedRows.count, t.contentOffset.y);
  // Elsewhere one finger scrolls.
  SIMHostSwipe(CGPointMake(200, at(9)), CGPointMake(200, at(4)), 0.3); SIMHostAdvance(1);
  CHECK(t.contentOffset.y > top + 50 && t.indexPathsForSelectedRows.count == 1, "one finger scrolls: %g", t.contentOffset.y);
  // Held at the bottom, two fingers scroll the list and pick what comes.
  [t setContentOffset:CGPointMake(0, top) animated:NO]; SIMHostAdvance(0.1);
  NSUInteger picked = t.indexPathsForSelectedRows.count;
  CGFloat low = UIScreen.mainScreen.bounds.size.height - 40;
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(150, low - 120)); SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(200, low - 120)); SIMHostAdvance(0.02);
  for (int i = 1; i <= 6; i++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(150, low - 120 + 20 * i)); SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(200, low - 120 + 20 * i)); SIMHostAdvance(0.02); }
  SIMHostAdvance(0.6);
  CHECK(t.contentOffset.y > top + 80 && t.indexPathsForSelectedRows.count > picked + 3, "at the edge: %g, %d rows", t.contentOffset.y - top, (int)(t.indexPathsForSelectedRows.count - picked));
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(150, low)); SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(200, low));
  CGFloat rests = t.contentOffset.y; SIMHostAdvance(0.3);
  CHECK(t.contentOffset.y == rests, "stops with the fingers: %g", t.contentOffset.y - rests);
  w.hidden = YES; [before makeKeyAndVisible];
}
// A control of the app's own with a menu.
@interface SIMMenuKnob : UIControl @property(nonatomic) int picked, told, opened; @property(nonatomic) BOOL hangs; @end
@implementation SIMMenuKnob
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  __weak SIMMenuKnob *me = self;
  UIAction *a = [UIAction actionWithTitle:@"Louder" image:nil identifier:nil handler:^(UIAction *x) { me.picked++; }], *b = [UIAction actionWithTitle:@"Quieter" image:nil identifier:nil handler:^(UIAction *x) {}];
  return [UIContextMenuConfiguration configurationWithIdentifier:@"knob" previewProvider:nil actionProvider:^UIMenu *(NSArray *s) { return [UIMenu menuWithTitle:@"" children:@[ a, b ]]; }];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { if ([(id)c.identifier isEqual:@"knob"]) _opened++; }
- (void)triggered { _told++; }
@end
@interface SIMHungKnob : SIMMenuKnob @end
@implementation SIMHungKnob - (CGPoint)menuAttachmentPointForConfiguration:(UIContextMenuConfiguration *)c { return CGPointMake(10, [(id)c.identifier isEqual:@"knob"] ? 200 : 0); } @end
static void TestKnobMenus(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new]; [w makeKeyAndVisible];
  CGFloat top[2];
  for (int i = 0; i < 2; i++) {
    SIMMenuKnob *k = [(i ? [SIMHungKnob class] : [SIMMenuKnob class]) new];
    k.frame = CGRectMake(100, 200, 60, 40); k.contextMenuInteractionEnabled = YES; k.showsMenuAsPrimaryAction = YES;
    [k addTarget:k action:@selector(triggered) forControlEvents:UIControlEventMenuActionTriggered];
    [w.rootViewController.view addSubview:k]; SIMHostAdvance(0.1);
    SIMHostTap(CGPointMake(130, 220)); SIMHostAdvance(0.6);
    CGRect row = FrameOf(@"Louder");
    top[i] = row.origin.y;
    CHECK(k.opened == 1 && k.told == 1 && row.size.height > 20, "menu of a control: opened %d told %d", k.opened, k.told);
    SIMHostTap(CGPointMake(CGRectGetMidX(row), CGRectGetMidY(row))); SIMHostAdvance(0.6);
    CHECK(k.picked == 1 && !SIMHostFindElement(@"Louder"), "picked %d", k.picked);
    [k removeFromSuperview];
  }
  CHECK(top[1] - top[0] > 100, "a menu where the control wants it: %g %g", top[0], top[1]);
  w.hidden = YES; [before makeKeyAndVisible];
}
static void TestSmallMembers(void) {
  UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:@[ @"A", @"B", @"C" ]];
  s.frame = CGRectMake(0, 0, 300, 32); [s layoutIfNeeded];
  UILabel *(^label)(int) = ^UILabel *(int n) { NSMutableArray *all = [NSMutableArray arrayWithObject:s]; for (NSUInteger i = 0; i < all.count; i++) { UIView *v = all[i]; if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqual:@[ @"A", @"B", @"C" ][n]]) return (UILabel *)v; [all addObjectsFromArray:v.subviews]; } return nil; };
  CGFloat a = label(0).frame.origin.x, b = label(1).frame.origin.x;
  [s setContentPositionAdjustment:UIOffsetMake(7, 0) forSegmentType:UISegmentedControlSegmentLeft barMetrics:UIBarMetricsDefault];
  [s layoutIfNeeded]; for (UIView *v in s.subviews) [v layoutIfNeeded];
  CHECK(label(0).frame.origin.x == a + 7 && label(1).frame.origin.x == b, "moved segments: %g %g", label(0).frame.origin.x - a, label(1).frame.origin.x - b);
  UIImage *line = [UIImage new];
  [s setDividerImage:line forLeftSegmentState:UIControlStateSelected rightSegmentState:UIControlStateNormal barMetrics:UIBarMetricsDefault];
  CHECK([s dividerImageForLeftSegmentState:UIControlStateSelected rightSegmentState:UIControlStateNormal barMetrics:UIBarMetricsDefault] == line, "divider kept");
  UISearchBar *bar = [UISearchBar new];
  [bar setScopeBarButtonDividerImage:line forLeftSegmentState:UIControlStateNormal rightSegmentState:UIControlStateSelected];
  bar.scopeButtonTitles = @[ @"X", @"Y" ]; bar.showsScopeBar = YES; [bar layoutIfNeeded];
  CHECK([bar scopeBarButtonDividerImageForLeftSegmentState:UIControlStateNormal rightSegmentState:UIControlStateSelected] == line && ![bar scopeBarButtonBackgroundImageForState:UIControlStateNormal], "scope divider kept");
  UITabBarAppearance *look = [UITabBarAppearance new]; look.stackedItemWidth = 70; look.stackedItemPositioning = UITabBarItemPositioningCentered;
  UITabBarAppearance *copy = [look copy];
  CHECK(copy.stackedItemWidth == 70 && copy.stackedItemPositioning == UITabBarItemPositioningCentered, "tab bar appearance copies");
  CHECK([UISwitch new].style == UISwitchStyleSliding && [[UINavigationItem alloc] initWithTitle:@""].searchBarPlacement == UINavigationItemSearchBarPlacementStacked, "styles");
}
static void TestBackground(void) {
  UIApplication *app = UIApplication.sharedApplication;
  NSMutableArray *seen = [NSMutableArray new], *keys = [NSMutableArray new];
  for (NSString *n in @[ UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationWillEnterForegroundNotification, UIApplicationDidBecomeActiveNotification ])
    [keys addObject:[NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) { [seen addObject:[NSString stringWithFormat:@"%@ %d", [x.name substringFromIndex:13], (int)app.applicationState]]; }]];
  UIApplicationState before = app.applicationState;
  SIMHostSetInBackground(NO);
  CHECK(!seen.count, "already in front: %s", [seen componentsJoinedByString:@", "].UTF8String);
  if (before != UIApplicationStateActive) [app simSetActive:YES];
  [seen removeAllObjects];
  SIMHostKey(@"background");
  CHECK(app.applicationState == UIApplicationStateBackground && app.backgroundTimeRemaining <= 30, "away");
  [app simSetActive:YES];
  CHECK(app.applicationState == UIApplicationStateBackground, "a closed question leaves it away");
  UIBackgroundTaskIdentifier t = [app beginBackgroundTaskWithExpirationHandler:nil], u = [app beginBackgroundTaskWithExpirationHandler:nil];
  [app endBackgroundTask:t]; [app endBackgroundTask:t]; CHECK(app.simHasTasks && t != u, "one task left");
  [app endBackgroundTask:u]; [app endBackgroundTask:UIBackgroundTaskInvalid]; CHECK(!app.simHasTasks, "no task left");
  SIMHostKey(@"foreground");
  CHECK(app.applicationState == UIApplicationStateActive && app.backgroundTimeRemaining > 1e6, "back");
  NSString *all = [seen componentsJoinedByString:@", "];
  CHECK([all isEqual:@"WillResignActiveNotification 0, DidEnterBackgroundNotification 2, WillEnterForegroundNotification 2, DidBecomeActiveNotification 0"], "order: %s", all.UTF8String);
  for (id k in keys) [NSNotificationCenter.defaultCenter removeObserver:k];
  if (before != UIApplicationStateActive) [app simSetActive:NO];
}

// A terminal: it takes keys, and follows its own scrolling.
@interface TerminalLike : UIScrollView <UIKeyInput>
@property(nonatomic) int moves; @property(nonatomic) CGFloat floorAt;
@end
@implementation TerminalLike
- (BOOL)canBecomeFirstResponder { return YES; }
- (BOOL)hasText { return YES; }
- (void)insertText:(NSString *)t {}
- (void)deleteBackward {}
- (void)setContentOffset:(CGPoint)o { [super setContentOffset:o]; _moves++; if (_floorAt > 0 && self.contentOffset.y > _floorAt) [super setContentOffset:CGPointMake(0, _floorAt)]; }
@end
@interface GrowingBar : UIView
@property(nonatomic) CGFloat wanted;
@end
@implementation GrowingBar
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, _wanted); }
@end
@interface InputBarPage : UIViewController
@property(nonatomic) UIView *bar;
@end
@implementation InputBarPage
- (BOOL)canBecomeFirstResponder { return YES; }
- (UIView *)inputAccessoryView { if (!_bar) { _bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 50)]; _bar.backgroundColor = UIColor.redColor; } return _bar; }
@end
static void TestAccessoryPages(void) {
  printf("pages with a bar above the keyboard\n");
  UIWindow *w = UIApplication.sharedApplication.windows.firstObject;
  UIViewController *was = w.rootViewController, *first = [UIViewController new];
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:first];
  w.rootViewController = nav;
  SIMHostAdvance(1);
  CHECK(!first.isFirstResponder);
  InputBarPage *page = [InputBarPage new], *next = [InputBarPage new];
  [nav pushViewController:page animated:YES];
  SIMHostAdvance(1);
  CHECK(page.isFirstResponder);
  CHECK(page.bar.window != nil);
  UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(10, 5, 80, 40)];
  [page.bar addSubview:field];
  CHECK([field becomeFirstResponder]);
  SIMHostAdvance(1);
  CHECK(field.isFirstResponder && page.bar.window);
  [field resignFirstResponder];
  SIMHostAdvance(1);
  CHECK(page.isFirstResponder && page.bar.window);
  [field becomeFirstResponder];
  SIMHostAdvance(.5);
  [nav pushViewController:next animated:YES];
  SIMHostAdvance(1);
  CHECK(next.isFirstResponder && !page.isFirstResponder);
  CHECK(page.bar.window == nil);
  [nav popViewControllerAnimated:YES];
  SIMHostAdvance(1);
  CHECK(page.isFirstResponder);
  [nav popViewControllerAnimated:YES];
  SIMHostAdvance(1);
  CHECK(!page.isFirstResponder);
  CHECK(page.bar.window == nil);
  // A bar that leaves its place to constraints is as wide as the keyboard.
  UIView *own = [UIView new];
  own.translatesAutoresizingMaskIntoConstraints = NO;
  [own.heightAnchor constraintEqualToConstant:44].active = YES;
  InputBarPage *pinned = [InputBarPage new];
  pinned.bar = own;
  [nav pushViewController:pinned animated:NO];
  SIMHostAdvance(1);
  CHECK(own.window && own.bounds.size.width == w.bounds.size.width && own.bounds.size.height == 44);
  CHECK(own.frame.origin.x == 0 && own.frame.origin.y == 0);
  [nav popViewControllerAnimated:NO];
  SIMHostAdvance(1);
  // A bar that grows with its contents
  GrowingBar *growing = [[GrowingBar alloc] initWithFrame:CGRectMake(0, 0, 100, 50)];
  growing.autoresizingMask = UIViewAutoresizingFlexibleHeight;
  growing.wanted = 60;
  InputBarPage *tall = [InputBarPage new];
  tall.bar = growing;
  [nav pushViewController:tall animated:NO];
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 60);
  growing.wanted = 90;
  [growing invalidateIntrinsicContentSize];
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 90);
  // What the constraints inside need counts too, when the bar says less.
  UIView *row = [UIView new];
  row.translatesAutoresizingMaskIntoConstraints = NO;
  [growing addSubview:row];
  NSLayoutConstraint *high = [row.heightAnchor constraintEqualToConstant:100];
  high.active = YES;
  [row.topAnchor constraintEqualToAnchor:growing.topAnchor constant:10].active = YES;
  [row.leadingAnchor constraintEqualToAnchor:growing.leadingAnchor].active = YES;
  [row.trailingAnchor constraintEqualToAnchor:growing.trailingAnchor].active = YES;
  [row.bottomAnchor constraintLessThanOrEqualToAnchor:growing.bottomAnchor].active = YES;
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 110);
  high.constant = 120;
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 130);
  high.constant = 20;
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 90);
  // The keyboard gives it its width, also when the bar's own code wants nothing but constraints.
  growing.translatesAutoresizingMaskIntoConstraints = NO;
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.width == growing.superview.bounds.size.width && row.frame.size.width == growing.bounds.size.width && growing.bounds.size.height == 90, "%@ %@", NSStringFromCGRect(growing.frame), NSStringFromCGRect(row.frame));
  growing.translatesAutoresizingMaskIntoConstraints = YES;
  // Also through a view that only stretches along, as an effect view's content does.
  UIVisualEffectView *shell = [[UIVisualEffectView alloc] initWithEffect:nil];
  shell.translatesAutoresizingMaskIntoConstraints = NO;
  [growing addSubview:shell];
  UIView *deep = [UIView new];
  deep.translatesAutoresizingMaskIntoConstraints = NO;
  [shell.contentView addSubview:deep];
  [deep.heightAnchor constraintEqualToConstant:140].active = YES;
  [deep.topAnchor constraintEqualToAnchor:shell.contentView.topAnchor].active = YES;
  [deep.bottomAnchor constraintEqualToAnchor:shell.contentView.bottomAnchor].active = YES;
  [shell.topAnchor constraintEqualToAnchor:growing.topAnchor].active = YES;
  [shell.bottomAnchor constraintEqualToAnchor:growing.bottomAnchor].active = YES;
  [shell.leadingAnchor constraintEqualToAnchor:growing.leadingAnchor].active = YES;
  SIMHostAdvance(1);
  CHECK(growing.bounds.size.height == 140 && shell.contentView.bounds.size.height == 140 && deep.bounds.size.height == 140, "%g %g %g", growing.bounds.size.height, shell.contentView.bounds.size.height, deep.bounds.size.height);
  [nav popViewControllerAnimated:NO];
  w.rootViewController = was;
  SIMHostAdvance(1);
}
static void TestTerminal(void) {
  SIMHostSetHardwareKeyboard(NO);
  UIViewController *page = [UIViewController new];
  gWindow.rootViewController = page;
  TerminalLike *t = [TerminalLike new];
  t.translatesAutoresizingMaskIntoConstraints = NO; [page.view addSubview:t];
  [NSLayoutConstraint activateConstraints:@[ [t.topAnchor constraintEqualToAnchor:page.view.topAnchor], [t.leadingAnchor constraintEqualToAnchor:page.view.leadingAnchor],
    [t.trailingAnchor constraintEqualToAnchor:page.view.trailingAnchor], [t.bottomAnchor constraintEqualToAnchor:page.view.keyboardLayoutGuide.topAnchor] ]];
  t.contentSize = CGSizeMake(300, 5000); SIMHostAdvance(0.5);
  CGFloat h = UIScreen.mainScreen.bounds.size.height, was = t.frame.size.height;
  CHECK(was == h - 34, "%f", was);
  // Nothing in the page changes but the keyboard
  t.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
  [t becomeFirstResponder]; SIMHostAdvance(1);
  // The keys look like the view that they type into.
  CHECK(SIMKeyboardWindow().traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  t.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
  CHECK(t.frame.size.height < h - 250, "%f", t.frame.size.height);
  [t resignFirstResponder]; SIMHostAdvance(1);
  CHECK(t.frame.size.height == was, "%f", t.frame.size.height);
  t.moves = 0;
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 300), 0.1);
  int dragged = t.moves; SIMHostAdvance(0.3);
  CHECK(dragged > 1 && t.moves > dragged + 5, "%d %d", dragged, t.moves);
  SIMHostAdvance(3);
  t.moves = 0; [t setContentOffset:CGPointMake(0, 2000) animated:YES]; SIMHostAdvance(1);
  CHECK(t.moves > 5 && t.contentOffset.y == 2000, "%d %f", t.moves, t.contentOffset.y);
  // An app that sets the offset in its setter stops the motion there
  t.floorAt = 2100;
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 300), 0.1); SIMHostAdvance(3);
  CHECK(t.contentOffset.y == 2100 && !t.decelerating, "%f", t.contentOffset.y);
  CHECK(!t.hasAmbiguousLayout);
}
static void TestMemberNames(void) {
  _StateCell *cell = [[_StateCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  cell->log = [NSMutableArray new];
  [cell setEditing:YES animated:NO]; [cell setEditing:YES animated:NO];
  SIMHostAdvance(0.1);
  CHECK([cell->log isEqual:(@[ @1, @11 ])], "cell states: %s", cell->log.description.UTF8String);
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  _PropertyPage *page = [_PropertyPage new];
  w.rootViewController = page;
  [w makeKeyAndVisible];
  _PropertyView *v = [[_PropertyView alloc] initWithFrame:CGRectMake(0, 100, 200, 100)];
  [page.view addSubview:v];
  SIMHostAdvance(0.1);
  CHECK(page->set == 1 && v->set == 1, "properties once: %d %d", page->set, v->set);
  [v setNeedsLayout]; SIMHostAdvance(0.1);
  CHECK(v->set == 1 && v->laid == 2, "not with every layout: %d %d", v->set, v->laid);
  [v setNeedsUpdateProperties]; [page setNeedsUpdateProperties]; [page updatePropertiesIfNeeded];
  CHECK(v->set == 2 && page->set == 2, "properties when asked");
  UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(0, 30, 200, 20)];
  l.font = [UIFont systemFontOfSize:17];
  [v addSubview:l]; v->label = l;
  UILabel *beside = [UILabel new];
  beside.text = @"Beside"; beside.font = l.font; beside.translatesAutoresizingMaskIntoConstraints = NO;
  [page.view addSubview:beside];
  [NSLayoutConstraint activateConstraints:@[ [beside.firstBaselineAnchor constraintEqualToAnchor:v.firstBaselineAnchor], [beside.leadingAnchor constraintEqualToAnchor:v.trailingAnchor] ]];
  SIMHostAdvance(0.1);
  CHECK(fabs(beside.frame.origin.y - 130) < 0.5, "a view's baseline is its label's: %g", beside.frame.origin.y);
  UISwitch *s = [UISwitch new];
  CGRect r = [s alignmentRectForFrame:CGRectMake(0, 0, 51, 31)], back = [s frameForAlignmentRect:r];
  CHECK(r.size.width == 49 && back.size.width == 51, "alignment rectangles");
  UIImage *red = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4, 4)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.redColor setFill]; UIRectFill(CGRectMake(0, 0, 4, 4)); }];
  UIProgressView *p = [UIProgressView new];
  p.progressImage = red;
  CHECK(((UIImageView *)p.subviews.lastObject).image == red, "progress image");
  UIStepper *st = [UIStepper new];
  [st setIncrementImage:red forState:UIControlStateNormal];
  CHECK([st incrementImageForState:UIControlStateHighlighted] == red && ![st decrementImageForState:UIControlStateNormal], "stepper images");

  _TurningLayout *a = [_TurningLayout new], *b = [_TurningLayout new];
  a.log = b.log = [NSMutableArray new];
  UICollectionView *grid = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 300, 300, 200) collectionViewLayout:a];
  [page.view addSubview:grid];
  SIMHostAdvance(0.1);
  [grid setCollectionViewLayout:b animated:NO];
  CHECK([[a.log componentsJoinedByString:@" "] isEqual:@"to from end end"], "layouts told: %s", [a.log componentsJoinedByString:@" "].UTF8String);
  [a.log removeAllObjects];
  grid.frame = CGRectMake(0, 300, 250, 200);
  [grid layoutIfNeeded];
  CHECK([[a.log componentsJoinedByString:@" "] isEqual:@"was 300 resized"], "size told: %s", [a.log componentsJoinedByString:@" "].UTF8String);

  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 500, 300, 100)];
  t.allowsEditingTextAttributes = YES;
  t.font = [UIFont systemFontOfSize:17]; t.text = @"some bold words";
  [page.view addSubview:t];
  [t becomeFirstResponder];
  t.selectedRange = NSMakeRange(5, 4);
  CHECK([t canPerformAction:@selector(toggleBoldface:) withSender:nil], "styles offered");
  [t toggleBoldface:nil]; [t toggleUnderline:nil];
  UIFont *(^at)(NSUInteger) = ^UIFont *(NSUInteger i) { return [t.attributedText attribute:NSFontAttributeName atIndex:i effectiveRange:NULL]; };
  CHECK((at(5).fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold) && !(at(4).fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold) && at(5).pointSize == 17, "bold");
  CHECK([[t.attributedText attribute:NSUnderlineStyleAttributeName atIndex:6 effectiveRange:NULL] integerValue] == 1, "underlined");
  [t.undoManager undo];
  CHECK(![[t.attributedText attribute:NSUnderlineStyleAttributeName atIndex:6 effectiveRange:NULL] integerValue], "underline undone");
  // Both were done at once, so they are one step.
  CHECK(!(at(5).fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold), "bold undone");
  [t toggleBoldface:nil]; [t toggleBoldface:nil];
  CHECK(!(at(5).fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold), "not bold again");
  [t resignFirstResponder];

  UIKeyCommand *c = [UIKeyCommand keyCommandWithInput:@"k" modifierFlags:UIKeyModifierCommand action:@selector(description)];
  [page addKeyCommand:c];
  CHECK(page.keyCommands.firstObject == c, "added command");
  [page removeKeyCommand:c];
  CHECK(!page.keyCommands.count, "removed command");
  UIView *one = [UIView new], *two = [UIView new], *three = [UIView new];
  for (UIView *x in @[ one, two, three ]) { x.translatesAutoresizingMaskIntoConstraints = NO; [page.view addSubview:x]; [x.widthAnchor constraintEqualToConstant:50].active = YES; [x.topAnchor constraintEqualToAnchor:page.view.topAnchor].active = YES; [x.heightAnchor constraintEqualToConstant:10].active = YES; }
  [NSLayoutConstraint activateConstraints:@[ [one.leftAnchor constraintEqualToAnchor:page.view.leftAnchor], [three.rightAnchor constraintEqualToAnchor:page.view.leftAnchor constant:300],
    [[one.rightAnchor anchorWithOffsetToAnchor:two.leftAnchor] constraintEqualToAnchor:[two.rightAnchor anchorWithOffsetToAnchor:three.leftAnchor] multiplier:2] ]];
  SIMHostAdvance(0.1);
  CHECK(fabs(two.frame.origin.x - 150) < 0.5, "twice the gap before as after: %g", two.frame.origin.x);
  CHECK(!page.view.layoutGuides.count, "the guides between are ours: %d", (int)page.view.layoutGuides.count);
  UIButton *shady = [UIButton buttonWithType:UIButtonTypeCustom];
  [shady setTitle:@"Shadow" forState:UIControlStateNormal];
  [shady setTitleShadowColor:UIColor.redColor forState:UIControlStateNormal];
  CHECK([shady.titleLabel.shadowColor isEqual:UIColor.redColor], "title shadow");

  UIPasteboard *pb = [UIPasteboard pasteboardWithUniqueName];
  pb.items = @[ @{UIPasteboardTypeAutomatic : @"typed"}, @{UIPasteboardTypeAutomatic : [NSURL URLWithString:@"https://example.com/"]} ];
  CHECK([pb.string isEqual:@"typed"] && pb.URLs.count == 1 && ![pb containsPasteboardTypes:@[ UIPasteboardTypeAutomatic ]], "values that say their types themselves");
  pb.images = @[ red, red ];
  [pb addItems:@[ @{@"public.url" : [NSURL URLWithString:@"https://example.com/a"]} ]];
  CHECK(pb.images.count == 2 && pb.numberOfItems == 3 && pb.URLs.count == 1, "pasteboard items: %d %d %d", (int)pb.images.count, (int)pb.numberOfItems, (int)pb.URLs.count);
  CHECK([[pb itemSetWithPasteboardTypes:@[ @"public.url" ]] isEqual:[NSIndexSet indexSetWithIndex:2]], "items of a type");
  CHECK(![pb containsPasteboardTypes:@[ @"public.png" ] inItemSet:nil] && [pb containsPasteboardTypes:@[ @"public.png" ] inItemSet:[NSIndexSet indexSetWithIndex:1]], "types in items");
  CHECK([pb dataForPasteboardType:@"public.png" inItemSet:nil].count == 2 && !pb.colors, "data of items");
  NSString *board = pb.name;
  [UIPasteboard removePasteboardWithName:board];
  CHECK(![UIPasteboard pasteboardWithName:board create:NO], "pasteboard removed");

  UIViewController *up = [UIViewController new];
  CHECK(!up.activePresentationController, "not presented");
  [page presentViewController:up animated:NO completion:nil];
  CHECK(up.activePresentationController == up.presentationController, "presented");
  [page dismissViewControllerAnimated:NO completion:nil];
  w.hidden = YES;
  [before makeKeyAndVisible];
}
// Links that are opened in the running app.
@interface LinkDelegate : NSObject <UIWindowSceneDelegate>
@property(nonatomic) NSURL *got;
@end
@implementation LinkDelegate
- (void)scene:(UIScene *)s openURLContexts:(NSSet<UIOpenURLContext *> *)c { _got = c.anyObject.options.openInPlace ? nil : c.anyObject.URL; }
@end
static NSURL *gTakenLink;
static BOOL gTakesLinks;
static BOOL TakeLink(const char *u, BOOL web) { if (gTakesLinks) gTakenLink = [NSURL URLWithString:@(u)]; return gTakesLinks; }
static void TestTimedPaths(void) {
  CALayer *l = [CALayer layer];
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
  [v.layer addSublayer:l];
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  [w addSubview:v];
  w.hidden = NO;
  CGMutablePathRef p = CGPathCreateMutable();
  CGPathMoveToPoint(p, NULL, 0, 0); CGPathAddLineToPoint(p, NULL, 100, 0); CGPathAddLineToPoint(p, NULL, 100, 50); CGPathCloseSubpath(p);
  CAKeyframeAnimation *k = [CAKeyframeAnimation animationWithKeyPath:@"position"];
  k.path = p;
  CGPathRelease(p);
  k.duration = 1; k.speed = 0; k.fillMode = kCAFillModeBoth;
  k.keyTimes = @[ @0, @0.8, @1 ];
  k.timingFunctions = @[ [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn], [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear] ];
  k.timeOffset = 0.4;
  [l addAnimation:k forKey:@"a"];
  SIMHostAdvance(0.05);
  CGPoint half = l.presentationLayer.position;
  k.timeOffset = 0.9;
  [l addAnimation:k forKey:@"a"];
  SIMHostAdvance(0.05);
  CGPoint late = l.presentationLayer.position;
  CALayer *shown = l.presentationLayer;
  CHECK([shown animationForKey:@"a"] && [shown.animationKeys isEqual:@[ @"a" ]] && shown.presentationLayer == shown && ![shown animationForKey:@"b"], "%s", shown.animationKeys.description.UTF8String);
  CHECK(half.x > 28 && half.x < 34 && fabs(half.y) < 0.01 && fabs(late.x - 100) < 0.01 && fabs(late.y - 25) < 0.1, "%g %g / %g %g", half.x, half.y, late.x, late.y);
  [l removeAllAnimations];
  k.keyPath = @"transform.translation";
  CAAnimationGroup *g = [CAAnimationGroup animation];
  k.speed = 1; k.timeOffset = 0;
  g.animations = @[ k ];
  g.duration = 1; g.speed = 0; g.timeOffset = 0.9; g.fillMode = kCAFillModeBoth;
  [l addAnimation:g forKey:@"a"];
  SIMHostAdvance(0.05);
  CATransform3D m = l.presentationLayer.transform;
  CHECK(fabs(m.m41 - 100) < 0.01 && fabs(m.m42 - 25) < 0.1, "path %g %g", m.m41, m.m42);
  k.path = NULL;
  k.values = @[ [NSValue valueWithCGPoint:CGPointZero], [NSValue valueWithCGPoint:CGPointMake(100, 0)], [NSValue valueWithCGPoint:CGPointMake(100, 50)] ];
  g.animations = @[ k ];
  [l addAnimation:g forKey:@"a"];
  SIMHostAdvance(0.05);
  m = l.presentationLayer.transform;
  CHECK(fabs(m.m41 - 100) < 0.01 && fabs(m.m42 - 25) < 0.1, "values %g %g", m.m41, m.m42);
  w.hidden = YES;
}
static UILabel *LabelIn(UIView *v) { if ([v isKindOfClass:[UILabel class]]) return (UILabel *)v; for (UIView *s in v.subviews) { UILabel *l = LabelIn(s); if (l) return l; } return nil; }
static void TestBackTitles(void) {
  if (SIMSystemVersion() >= 27) return;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  NSString *names[4][3] = { { @"Shop", @"Cart", @"Shop" }, { @"Charts Demonstration", @"Line Chart 1", @"Back" }, { @"Shop", @"A title that takes all of the room there is in the bar", @"" }, { @"Everything here", @"A title with some more words in it", @"Back" } };
  for (int i = 0; i < 4; i++) {
    UIViewController *a = [UIViewController new], *b = [UIViewController new];
    a.title = names[i][0]; b.title = names[i][1];
    UINavigationController *n = [UINavigationController new];
    n.viewControllers = @[ a, b ];
    w.rootViewController = n; w.hidden = NO; [w layoutIfNeeded];
    NSString *shown = nil;
    NSMutableArray<UIView *> *all = [NSMutableArray arrayWithObject:n.navigationBar];
    for (NSUInteger k = 0; k < all.count; k++) { [all addObjectsFromArray:all[k].subviews]; if ([all[k].accessibilityLabel isEqual:names[i][0]]) shown = LabelIn(all[k]).text; }
    CHECK([shown isEqual:names[i][2]], "before %s the back button reads %s", names[i][1].UTF8String, shown.UTF8String);
  }
  w.hidden = YES;
}
@interface RefillingView : UIView
@property(nonatomic) int passes, asks;
@end
@implementation RefillingView
- (void)layoutSubviews {
  [super layoutSubviews];
  _passes++;
  for (UIView *v in self.subviews) [v removeFromSuperview];
  [self addSubview:[[UIView alloc] initWithFrame:self.bounds]];
  if (_asks > 0) { _asks--; [self setNeedsLayout]; }
}
@end
// A storyboard gives a bar its colours before the bar has any titles.
static void TestEarlyBarLook(void) {
  UINavigationBar *bar = [UINavigationBar new];
  bar.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.redColor};
  bar.largeTitleTextAttributes = bar.titleTextAttributes;
  bar.items = @[ [[UINavigationItem alloc] initWithTitle:@"Early"] ];
  CHECK([bar.titleTextAttributes[NSForegroundColorAttributeName] isEqual:UIColor.redColor]);
  CHECK(bar.preferredFocusedView == nil && [bar viewForBaselineLayout] == bar);
  UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithTitle:@"Add" style:UIBarButtonItemStylePlain target:nil action:NULL];
  CHECK([add valueForKey:@"view"] == nil);
  bar.items[0].rightBarButtonItem = add;
  CHECK([[add valueForKey:@"view"] isDescendantOfView:bar]);
  CHECK([UIApplication.sharedApplication supportedInterfaceOrientationsForWindow:nil] & UIInterfaceOrientationMaskPortrait);
}
// The first layout comes at the end of launching, before anything that a timer does. And a bar without a width doesn't spoil its title view.
static int gFirstLayouts = 0;
extern void SIMStartApp(NSString *principal, NSString *delegate);
@interface FirstPage : UIViewController
@end
@implementation FirstPage
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; gFirstLayouts++; }
@end
@interface FirstDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic) UIWindow *window;
@end
@implementation FirstDelegate
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
  self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  self.window.rootViewController = [FirstPage new];
  [self.window makeKeyAndVisible];
  return YES;
}
@end
static void TestLooseWindows(void) {
  UIApplication *app = UIApplication.sharedApplication;
  NSUInteger before = app.windows.count;
  __weak UIWindow *gone;
  @autoreleasepool {
    UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    BarPage *page = [BarPage new];
    page.hides = YES;
    w.rootViewController = page;
    w.windowLevel = 5; w.hidden = NO;  // in front, though it isn't the key window
    gone = w;
    CHECK([BarNow() isEqual:@"hidden"] && !w.keyWindow);
    CHECK(app.windows.count == before + 1);
    UIWindowScene *s = w.windowScene;
    if (s) {
      w.windowScene = nil;
      CHECK(app.windows.count == before && !w.hidden);
      w.windowScene = s;
      CHECK(app.windows.count == before + 1);
    }
  }
  SIMHostAdvance(0.1);
  CHECK(!gone && app.windows.count == before);
  CHECK(![BarNow() isEqual:@"hidden"]);
  // A key window that goes away, by hiding or because nobody holds it, leaves the role to the one before it.
  [gWindow makeKeyWindow];
  @autoreleasepool {
    UIWindow *w = [[UIWindow alloc] initWithFrame:gWindow.bounds];
    w.rootViewController = [UIViewController new];
    [w makeKeyAndVisible]; CHECK(w.keyWindow);
    w.hidden = YES; CHECK(gWindow.keyWindow);
    [w makeKeyAndVisible]; CHECK(w.keyWindow);
  }
  SIMHostAdvance(0.1);
  CHECK(gWindow.keyWindow);
}
static UIAction *Small(NSString *t, NSString *symbol) { return [UIAction actionWithTitle:t image:symbol ? [UIImage systemImageNamed:symbol] : nil identifier:nil handler:^(UIAction *a) {}]; }
// What the chat app built with tapsim ran into.
// Headers written for Apple's SDK use these.
NS_HEADER_AUDIT_BEGIN(nullability, sendability)
@interface Audited : NSObject
- (void)load:(void (^)(NSInteger))done NS_SWIFT_DISABLE_ASYNC NS_DIRECT;
- (void)fetch:(void (^)(NSInteger))done NS_SWIFT_ASYNC(1);
- (NSInteger)value NS_WARN_UNUSED_RESULT;
@end
NS_HEADER_AUDIT_END(nullability, sendability)
@implementation Audited
- (void)load:(void (^)(NSInteger))done { done(1); }
- (void)fetch:(void (^)(NSInteger))done { done(2); }
- (NSInteger)value { return 3; }
@end
@interface ShakenView : UIView
@property(nonatomic) NSInteger began, ended;
@end
@implementation ShakenView
- (BOOL)canBecomeFirstResponder { return YES; }
- (void)motionBegan:(UIEventSubtype)m withEvent:(UIEvent *)e { _began += m == UIEventSubtypeMotionShake && e.type == UIEventTypeMotion; }
- (void)motionEnded:(UIEventSubtype)m withEvent:(UIEvent *)e { _ended += e.subtype == UIEventSubtypeMotionShake; }
@end
@interface ShakenWindow : UIWindow
@property(nonatomic) NSInteger ended;
@end
@implementation ShakenWindow
- (void)motionEnded:(UIEventSubtype)m withEvent:(UIEvent *)e { _ended++; }
@end
static void TestLinksAndShaking(void) {
  __block NSInteger got = 0;
  [[Audited new] load:^(NSInteger n) { got += n; }]; [[Audited new] fetch:^(NSInteger n) { got += n; }];
  CHECK(got + [[Audited new] value] == 6, "headers with Apple's notes for Swift");
  NSURL *u = [NSURL URLWithString:@"trip://paris?day=2"];
  CHECK(u && [u.absoluteString isEqual:@"trip://paris?day=2"] && [u.host isEqual:@"paris"] && [u.query isEqual:@"day=2"] && u.path.length == 0, "a link without a path");
  u = [NSURL URLWithString:@"https://a.com:80?x=1#top"];
  CHECK([u.absoluteString isEqual:@"https://a.com:80?x=1#top"] && u.port.intValue == 80 && [u.query isEqual:@"x=1"] && [u.fragment isEqual:@"top"], "its port and fragment");
  CHECK([[NSURL URLWithString:@"https://a.com#x/y"].fragment isEqual:@"x/y"], "a slash after the fragment's start");
  CHECK([[NSURL URLWithString:@"https://a.com?x=1"] isEqual:[NSURL URLWithString:@"https://a.com?x=1"]], "equal links");
  CHECK([[NSURL URLWithString:@"next" relativeToURL:[NSURL URLWithString:@"https://a.com?x=1"]].absoluteString isEqual:@"https://a.com/next"], "a link relative to one");
  NSURL *base = [NSURL URLWithString:@"https://a.com/b/c?x=1#top"];
  CHECK([[NSURL URLWithString:@"d" relativeToURL:base].absoluteString isEqual:@"https://a.com/b/d"], "a relative link leaves the query");
  CHECK([[NSURL URLWithString:@"?y=2" relativeToURL:base].absoluteString isEqual:@"https://a.com/b/c?y=2"], "a new query");
  CHECK([[NSURL URLWithString:@"#end" relativeToURL:base].absoluteString isEqual:@"https://a.com/b/c?x=1#end"], "a new fragment keeps the query");
  CHECK([[NSURL URLWithString:@"https://a.com/b?x=1"].path isEqual:@"/b"] && ![NSURL URLWithString:@"https://a b.com?x"], "other links as before");
  UIWindow *before = UIApplication.sharedApplication.keyWindow;
  ShakenWindow *w = [[ShakenWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIViewController *page = [UIViewController new];
  ShakenView *v = [ShakenView new];
  w.rootViewController = page; [page.view addSubview:v]; [w makeKeyAndVisible];
  SIMHostKey(@"shake");
  CHECK(w.ended == 1 && v.ended == 0, "a shake reaches the window");
  [v becomeFirstResponder];
  SIMHostKey(@"shake");
  CHECK(v.began == 1 && v.ended == 1 && w.ended == 1, "and the first responder before it");
  [v resignFirstResponder];
  w.hidden = YES; [before makeKeyWindow];
}
// Sizes and colors that Apple's simulator showed for test-apps/27-parts-uikit.
@interface PartsSource : NSObject <UICollectionViewDataSource> @end
@implementation PartsSource
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)v { return 2; }
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return 3; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewListCell *c = [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  UIListContentConfiguration *t = c.defaultContentConfiguration; t.text = [NSString stringWithFormat:@"Part %d-%d", (int)p.section, (int)p.item]; c.contentConfiguration = t;
  return c;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)v viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  UICollectionViewListCell *c = [v dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"h" forIndexPath:p];
  UIListContentConfiguration *t = c.defaultContentConfiguration; t.text = [NSString stringWithFormat:@"Heading %d", (int)p.section]; c.contentConfiguration = t;
  return c;
}
@end
static UICollectionView *PartsList(UIView *in, UICollectionViewLayout *l, PartsSource *source) {
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:in.bounds collectionViewLayout:l];
  v.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  [v registerClass:[UICollectionViewListCell class] forCellWithReuseIdentifier:@"c"];
  [v registerClass:[UICollectionViewListCell class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
  v.dataSource = source; [in addSubview:v]; SIMHostAdvance(0.2);
  return v;
}
static void TestParts(void) {
  if (SIMSystemVersion() >= 26) return;
  UIWindow *before = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new]; [w makeKeyAndVisible];
  UIView *in = w.rootViewController.view;
  PartsSource *source = [PartsSource new];
  for (int look = 0; look < 3; look++) {
    UICollectionLayoutListConfiguration *c = [[UICollectionLayoutListConfiguration alloc] initWithAppearance:look];
    c.headerMode = UICollectionLayoutListHeaderModeSupplementary;
    UICollectionViewCompositionalLayout *l = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^(NSInteger i, id<NSCollectionLayoutEnvironment> e) { return [NSCollectionLayoutSection sectionWithListConfiguration:c layoutEnvironment:e]; }];
    UICollectionView *v = PartsList(in, l, source);
    CGRect head = [v supplementaryViewForElementKind:UICollectionElementKindSectionHeader atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame, row = [v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame;
    CGFloat tall = look ? 38.67 : 26, side = look == 2 ? 20 : 0;
    CHECK(fabs(head.size.height - tall) < 0.1 && fabs(head.origin.y - (look ? 0 : 22)) < 0.1 && head.origin.x == side, "%d: %s", look, NSStringFromCGRect(head).UTF8String);
    CHECK(fabs(row.origin.y - CGRectGetMaxY(head)) < 0.1 && row.origin.x == side, "%d: %s", look, NSStringFromCGRect(row).UTF8String);
    CHECK(FrameOf(@"Part 0-0").size.width > 0 && SIMHostFindElement(look ? @"HEADING 0" : @"Heading 0"));
    UIView *back = [v hitTest:CGPointMake(-1, -1) withEvent:nil];
    for (UIView *s in v.subviews) if ([NSStringFromClass([s class]) isEqual:@"SIMListBackground"] && CGRectContainsPoint(s.frame, CGPointMake(2, 2))) back = s;
    CHECK([back.backgroundColor isEqual:look ? UIColor.systemGroupedBackgroundColor : UIColor.systemBackgroundColor], "%d", look);
    [v removeFromSuperview];
  }
  // Centered groups rest in the middle from the start
  for (int way = 0; way < 2; way++) {
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]]];
    NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:260] heightDimension:[NSCollectionLayoutDimension absoluteDimension:110]] subitems:@[ item ]];
    NSCollectionLayoutSection *s = [NSCollectionLayoutSection sectionWithGroup:g];
    s.interGroupSpacing = 16; s.contentInsets = NSDirectionalEdgeInsetsMake(20, 18, 20, 18);
    s.orthogonalScrollingBehavior = way ? UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPaging : UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPagingCentered;
    UICollectionView *v = PartsList(in, [[UICollectionViewCompositionalLayout alloc] initWithSection:s], source);
    CGRect f = FrameOf(@"Part 0-0");
    CGFloat want = way ? 18 : (in.bounds.size.width - 260) / 2;
    UIView *cell = [v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
    f = [cell convertRect:cell.bounds toView:w];
    CHECK(fabs(f.origin.x - want) < 0.5, "%d: %g, not %g", way, f.origin.x, want);
    [v removeFromSuperview];
  }
  UIButton *x = [UIButton buttonWithType:UIButtonTypeClose];
  x.frame = CGRectMake(20, 200, 60, 60); [in addSubview:x]; SIMHostAdvance(0.1);
  CHECK(x.subviews.firstObject.frame.size.width == 60 && x.subviews.firstObject.layer.cornerRadius == 30);
  // Four small elements share a row, and the fifth has its own
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem]; b.frame = CGRectMake(138, 300, 112, 44); [b setTitle:@"Parts" forState:UIControlStateNormal];
  NSMutableArray *five = [NSMutableArray new];
  for (NSString *t in @[ @"One", @"Two", @"Three", @"Four", @"Five" ]) [five addObject:[UIAction actionWithTitle:t image:[UIImage systemImageNamed:@"star"] identifier:nil handler:^(UIAction *a) {}]];
  UIMenu *small = [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:five]; small.preferredElementSize = UIMenuElementSizeSmall;
  b.menu = [UIMenu menuWithTitle:@"" children:@[ small, [UIAction actionWithTitle:@"Below" image:nil identifier:nil handler:^(UIAction *a) {}] ]]; b.showsMenuAsPrimaryAction = YES;
  [in addSubview:b]; SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(194, 322)); SIMHostAdvance(0.6);
  CGRect one = FrameOf(@"One"), last = FrameOf(@"Five"), below = FrameOf(@"Below");
  CHECK(fabs(one.size.height - 51.67) < 0.1 && fabs(one.origin.y - 344.33) < 0.1 && last.size.width == 250 && fabs(last.origin.y - CGRectGetMaxY(one)) < 0.1 && fabs(below.origin.y - CGRectGetMaxY(last) - 8) < 0.1, "%s %s %s", NSStringFromCGRect(one).UTF8String, NSStringFromCGRect(last).UTF8String, NSStringFromCGRect(below).UTF8String);
  SIMHostTap(CGPointMake(CGRectGetMidX(below), CGRectGetMidY(below))); SIMHostAdvance(0.6);
  w.hidden = YES; [before makeKeyWindow]; SIMHostAdvance(0.1);
}
// Changes the bar's buttons while the bar is laid out, which replaces what the bar shows.
@interface BusyTitle : UIView @property(weak) UINavigationItem *item; @property int turns; @end
@implementation BusyTitle
- (void)layoutSubviews {
  [super layoutSubviews];
  if (_turns++ < 3) _item.rightBarButtonItems = @[ [[UIBarButtonItem alloc] initWithTitle:[NSString stringWithFormat:@"Turn %d", _turns] style:UIBarButtonItemStylePlain target:nil action:nil] ];
}
@end
// Apps from before properties connect outlets to instance variables.
@interface SIMOldOwner : UIViewController { @public UILabel *_score; UIView *board; }
@end
@implementation SIMOldOwner
@end
// What Interface Builder calls attributed text
/// Keeps the content at 100, as layouts for chats do.
@interface PinnedLayout : UICollectionViewFlowLayout { @public int times; } @end
@implementation PinnedLayout
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b { return YES; }
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)c {
  if (times++ < 50 && self.collectionView) c.contentOffsetAdjustment = CGPointMake(0, 100 - self.collectionView.contentOffset.y);
  [super invalidateLayoutWithContext:c];
}
@end
static void TestLayoutThatMovesContent(void) {
  PinnedLayout *l = [PinnedLayout new];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) collectionViewLayout:l];
  [v layoutIfNeeded];
  l->times = 0;
  v.contentOffset = CGPointMake(0, 40);
  CHECK(v.contentOffset.y == 100 && l->times < 5);
}
/// Keeps its own number of items, as ChatLayout does.
@interface OwnListLayout : UICollectionViewFlowLayout { @public NSInteger items; BOOL counted; } @end
@implementation OwnListLayout { BOOL _again; }
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)c { _again = _again || c.invalidateEverything; counted = c.invalidateDataSourceCounts; [super invalidateLayoutWithContext:c]; }
- (void)prepareLayout { if (_again) items = [self.collectionView numberOfItemsInSection:0]; _again = NO; [super prepareLayout]; }
- (void)prepareForCollectionViewUpdates:(NSArray<UICollectionViewUpdateItem *> *)u { for (UICollectionViewUpdateItem *i in u) items += i.updateAction == UICollectionUpdateActionInsert ? 1 : i.updateAction == UICollectionUpdateActionDelete ? -1 : 0; [super prepareForCollectionViewUpdates:u]; }
@end
@interface ChangingItems : NSObject <UICollectionViewDataSource> { @public NSInteger n; } @end
@implementation ChangingItems
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return n; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p { return [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p]; }
@end
static void TestLayoutThatCounts(void) {
  OwnListLayout *l = [OwnListLayout new];
  ChangingItems *d = [ChangingItems new]; d->n = 3;
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) collectionViewLayout:l];
  [v registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  v.dataSource = d;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  [w addSubview:v]; w.hidden = NO;
  [v reloadData]; CHECK(l->counted); [v layoutIfNeeded];
  CHECK(l->items == 3);
  [v performBatchUpdates:^{ d->n = 5; [v deleteItemsAtIndexPaths:@[ [NSIndexPath indexPathForItem:0 inSection:0] ]]; [v insertItemsAtIndexPaths:@[ [NSIndexPath indexPathForItem:0 inSection:0], [NSIndexPath indexPathForItem:3 inSection:0], [NSIndexPath indexPathForItem:4 inSection:0] ]]; } completion:nil];
  [v layoutIfNeeded];
  CHECK(l->items == 5);
  [v reloadData];  // and changes right after a reload
  [v performBatchUpdates:^{ d->n = 6; [v insertItemsAtIndexPaths:@[ [NSIndexPath indexPathForItem:0 inSection:0] ]]; } completion:nil];
  [v layoutIfNeeded];
  CHECK(l->items == 6);
  w.hidden = YES;
}
// ChatLayout forgets its sizes in invalidateLayout, and hears them again from the cells on screen.
@interface ForgetfulLayout : UICollectionViewLayout { @public CGFloat height; } @end
@implementation ForgetfulLayout
- (CGSize)collectionViewContentSize { return CGSizeMake(300, height ?: 10); }
- (void)invalidateLayout { height = 0; [super invalidateLayout]; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:p];
  a.frame = CGRectMake(0, 0, 300, height ?: 10);
  return a;
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r { return @[ [self layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]] ]; }
- (BOOL)shouldInvalidateLayoutForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)p withOriginalAttributes:(UICollectionViewLayoutAttributes *)o {
  if (height == p.size.height) return NO;
  height = p.size.height;
  return YES;
}
@end
@interface TallCell : UICollectionViewCell @end
@implementation TallCell
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)a { a = [a copy]; a.size = CGSizeMake(300, 70); return a; }
@end
static void TestLayoutThatForgets(void) {
  ForgetfulLayout *l = [ForgetfulLayout new];
  ChangingItems *d = [ChangingItems new]; d->n = 1;
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) collectionViewLayout:l];
  [v registerClass:[TallCell class] forCellWithReuseIdentifier:@"c"];
  v.dataSource = d;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  [w addSubview:v]; w.hidden = NO; [v layoutIfNeeded];
  CHECK(v.visibleCells.firstObject.frame.size.height == 70);
  [l invalidateLayout]; [v layoutIfNeeded];
  CHECK(v.visibleCells.firstObject.frame.size.height == 70, "%g", v.visibleCells.firstObject.frame.size.height);
  w.hidden = YES;
}
// "Please / be patient", not "Please be / patient". Measured on iOS 18.0 and 27.2.
static void TestLastWordHasCompany(void) {
  UIFont *f = [UIFont boldSystemFontOfSize:26];
  CGFloat (^wide)(NSString *) = ^CGFloat(NSString *t) { return [t sizeWithAttributes:@{NSFontAttributeName : f}].width; };
  UILabel *l = [UILabel new]; l.font = f; l.numberOfLines = 0; l.text = @"Please be patient";
  CGSize s = [l sizeThatFits:CGSizeMake(wide(@"be patient") + 2, 0)];
  CHECK(fabs(s.width - wide(@"be patient")) < 2, "%g", s.width);
  l.lineBreakStrategy = NSLineBreakStrategyNone;
  CGSize old = [l sizeThatFits:CGSizeMake(wide(@"be patient") + 2, 0)];
  CHECK(old.width != s.width && old.height == s.height, "%g %g", old.width, s.width);
  l.lineBreakStrategy = NSLineBreakStrategyStandard; l.text = @"A be patientpatient";  // the first line would get much shorter
  CHECK(fabs([l sizeThatFits:CGSizeMake(wide(@"patientpatient") + 2, 0)].width - wide(@"patientpatient")) < 2);
}
@interface LateRows : NSObject <UIPickerViewDataSource, UIPickerViewDelegate> { @public NSInteger rows; } @end
@implementation LateRows
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)p { return 1; }
- (NSInteger)pickerView:(UIPickerView *)p numberOfRowsInComponent:(NSInteger)c { return rows; }
- (NSString *)pickerView:(UIPickerView *)p titleForRow:(NSInteger)r forComponent:(NSInteger)c { return [NSString stringWithFormat:@"%ld", (long)r]; }
@end
static void TestPickerRowsBeforeShown(void) {
  LateRows *from = [LateRows new];
  UIPickerView *p = [UIPickerView new];
  from->rows = 1; p.dataSource = from; p.delegate = from;
  [p selectRow:2 inComponent:0 animated:NO];
  from->rows = 5;
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  [w addSubview:p];
  CHECK([p numberOfRowsInComponent:0] == 5 && [p selectedRowInComponent:0] == 2);
  [p selectRow:3 inComponent:0 animated:NO];
  [p removeFromSuperview]; [w addSubview:p]; [w layoutIfNeeded];
  CHECK([p selectedRowInComponent:0] == 3);  // the choice stays
}
@interface OldOutlets : NSObject { @public UILabel *name; __weak UILabel *_other; NSInteger count; } @end
@implementation OldOutlets @end
static void TestOutletsInVariables(void) {
  NSDictionary *owner = @{@"class" : @"OldOutlets", @"customClass" : @"OldOutlets", @"id" : @"o", @"outlets" : @[ @{@"property" : @"name", @"destination" : @"a"}, @{@"property" : @"other", @"destination" : @"b"} ]};
  NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"objects" : @[ owner, @{@"class" : @"UILabel", @"id" : @"a"}, @{@"class" : @"UILabel", @"id" : @"b"} ]} options:0 error:NULL];
  OldOutlets *o; __weak UILabel *first;
  @autoreleasepool {
    NSArray *made = [[UINib nibWithData:data bundle:nil] instantiateWithOwner:nil options:nil];
    CHECK(made.count == 3);
    o = made.firstObject; first = made[1];
    CHECK([o isKindOfClass:OldOutlets.class] && o->name == made[1] && o->_other == made[2]);
  }
  CHECK(first && o->name == first && !o->_other);  // one is kept, and the weak one isn't
}
static void TestStyledTextInNibs(void) {
  NSData *old = [NSJSONSerialization dataWithJSONObject:@{@"objects" : @[
    @{@"class" : @"UILabel", @"id" : @"x"}, @{@"class" : @"UIView", @"id" : @"y"},
    @{@"class" : @"UIViewController", @"customClass" : @"SIMOldOwner", @"id" : @"z", @"outlets" : @[ @{@"property" : @"_score", @"destination" : @"x"}, @{@"property" : @"board", @"destination" : @"y"} ]} ]} options:0 error:NULL];
  SIMOldOwner *owner = [[UINib nibWithData:old bundle:nil] instantiateWithOwner:nil options:nil].lastObject;
  CHECK([owner isKindOfClass:SIMOldOwner.class] && [owner->_score isKindOfClass:UILabel.class] && [owner->board isKindOfClass:UIView.class]);
  CGRect screen = UIScreen.mainScreen.bounds, room = UIScreen.mainScreen.applicationFrame;
  CHECK(CGRectGetMaxY(room) == CGRectGetMaxY(screen) && room.origin.y == UIApplication.sharedApplication.statusBarFrame.size.height);
  NSDictionary *text = @{@"attributedString" : @[
    @{@"string" : @"Big ", @"NSFont" : @{@"font" : @{@"type" : @"boldSystem", @"size" : @20}}, @"NSParagraphStyle" : @{@"paragraphStyle" : @{@"alignment" : @2, @"lineSpacing" : @3}}},
    @{@"string" : @"red", @"NSColor" : @{@"color" : @[ @1, @0, @0, @1 ]}, @"NSKern" : @2} ]};
  NSArray *nodes = @[ @{@"class" : @"UIButton", @"id" : @"a", @"states" : @[ @{@"state" : @0, @"attributedTitle" : text} ]}, @{@"class" : @"UILabel", @"id" : @"b", @"properties" : @{@"attributedText" : text}} ];
  NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"objects" : nodes} options:0 error:NULL];
  NSArray *made = [[UINib nibWithData:data bundle:nil] instantiateWithOwner:nil options:nil];
  CHECK(made.count == 2);
  for (id one in made) {
    NSAttributedString *s = [one isKindOfClass:UIButton.class] ? [one attributedTitleForState:UIControlStateNormal] : [one attributedText];
    CHECK([s.string isEqual:@"Big red"], "%s", s.string.UTF8String);
    if (s.length != 7) continue;
    NSDictionary *first = [s attributesAtIndex:0 effectiveRange:NULL], *last = [s attributesAtIndex:5 effectiveRange:NULL];
    NSParagraphStyle *p = first[NSParagraphStyleAttributeName]; CGFloat r = 0, g = 1;
    CHECK([(UIFont *)first[NSFontAttributeName] pointSize] == 20 && p.alignment == NSTextAlignmentRight && p.lineSpacing == 3);
    CHECK([(UIColor *)last[NSForegroundColorAttributeName] getRed:&r green:&g blue:NULL alpha:NULL] && r == 1 && g == 0 && [last[NSKernAttributeName] intValue] == 2);
  }
}
static void TestBarThatChangesInLayout(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
  w.rootViewController = nav; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
  @autoreleasepool {
    UIViewController *page = [UIViewController new];
    BusyTitle *title = [[BusyTitle alloc] initWithFrame:CGRectMake(0, 0, 80, 30)]; title.item = page.navigationItem;
    page.navigationItem.titleView = title;
    [nav pushViewController:page animated:YES]; SIMHostAdvance(1);
    CHECK(title.window == w && title.turns >= 1 && FrameOf([NSString stringWithFormat:@"Turn %d", MIN(title.turns, 3)]).size.width > 20, "%d turns", title.turns);
    [nav popViewControllerAnimated:NO]; SIMHostAdvance(0.1);
  }
  w.hidden = YES; [before makeKeyWindow]; SIMHostAdvance(0.1);
}
static void TestChatFeedback(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIViewController *page = [UIViewController new];
  UILabel *name = [UILabel new], *sub = [UILabel new];
  name.text = @"Name"; sub.text = @"A longer line";
  UIStackView *title = [[UIStackView alloc] initWithArrangedSubviews:@[ name, sub ]];
  title.axis = UILayoutConstraintAxisVertical;
  page.navigationItem.titleView = title;
  page.view.backgroundColor = UIColor.whiteColor;
  w.rootViewController = [[UINavigationController alloc] initWithRootViewController:page]; [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  CGRect at = [title convertRect:title.bounds toView:nil];
  CGFloat first = at.size.width;
  CHECK(at.size.width > 80 && at.size.height > 35 && fabs(CGRectGetMidX(at) - w.bounds.size.width / 2) < 1, "a stack as title: %g %g", at.size.width, at.size.height);
  sub.text = @"A much longer line than before"; SIMHostAdvance(0.1);
  CHECK(title.bounds.size.width > first + 40, "and it grows: %g", title.bounds.size.width);
  // The close button
  UIButton *close = [UIButton buttonWithType:UIButtonTypeClose];
  CGSize s = close.intrinsicContentSize;
  CHECK(s.width == 30 && s.height == 30);
  close.frame = CGRectMake(20, 200, 30, 30); [page.view addSubview:close]; SIMHostAdvance(0.1);
  CHECK(CGRectEqualToRect([close.subviews.firstObject frame], CGRectMake(0, 0, 30, 30)) && fabs(close.imageView.center.x - 15) < 0.6);
  // Small and medium elements stand beside each other
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  b.frame = CGRectMake(100, 200, 80, 40);
  UIMenu *few = [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[ Small(@"Cut", @"scissors"), Small(@"Copy", @"doc.on.doc"), Small(@"Zed", nil) ]];
  UIMenu *more = [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[ Small(@"Un", @"star"), Small(@"Deux", @"heart"), Small(@"Trois", @"bell"), Small(@"Quatre", @"bell") ]];
  few.preferredElementSize = UIMenuElementSizeSmall; more.preferredElementSize = UIMenuElementSizeMedium;
  b.menu = [UIMenu menuWithTitle:@"" children:@[ few, more, Small(@"Other", nil) ]];
  b.showsMenuAsPrimaryAction = YES; [page.view addSubview:b]; SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(140, 220)); SIMHostAdvance(0.6);
  CGRect cut = FrameOf(@"Cut"), copy = FrameOf(@"Copy"), un = FrameOf(@"Un"), three = FrameOf(@"Trois"), four = FrameOf(@"Quatre"), other = FrameOf(@"Other");
  CHECK(cut.origin.y == copy.origin.y && copy.origin.x > cut.origin.x && cut.size.width * 3 > other.size.width * 0.85 && cut.size.width * 3 < other.size.width + 1, "small: %g of %g", cut.size.width, other.size.width);
  CHECK(un.origin.y == three.origin.y && four.origin.y > un.origin.y && un.size.height > cut.size.height && other.origin.y > four.origin.y);
  SIMHostTap(CGPointMake(CGRectGetMidX(copy), CGRectGetMidY(copy))); SIMHostAdvance(0.6);
  CHECK(!SIMHostFindElement(@"Other"));
  // What the app says about accessibility counts, and a row that is one element has no parts
  UICollectionViewListCell *row = [[UICollectionViewListCell alloc] initWithFrame:CGRectMake(0, 300, 393, 50)];
  UILabel *inner = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 100, 20)]; inner.text = @"inner";
  [row.contentView addSubview:inner]; row.isAccessibilityElement = YES; row.accessibilityLabel = @"Row"; row.accessibilityIdentifier = @"row";
  [page.view addSubview:row]; SIMHostAdvance(0.1);
  NSDictionary *d = SIMHostFindElement(@"row");
  CHECK([d[@"label"] isEqual:@"Row"] && [d[@"children"] count] == 0, "%@", d);
  inner.isAccessibilityElement = NO; CHECK(!inner.isAccessibilityElement);
  // Separators with an inset on one side only
  UIListSeparatorConfiguration *q = [[UIListSeparatorConfiguration alloc] initWithListAppearance:UICollectionLayoutListAppearancePlain];
  NSDirectionalEdgeInsets one = q.bottomSeparatorInsets; one.leading = 84; q.bottomSeparatorInsets = one;
  row.simSeparator = q; [row setNeedsLayout]; [row layoutIfNeeded];
  BOOL drawn = NO;
  for (UIView *v in row.subviews) drawn |= v.frame.origin.x == 84 && v.frame.size.width > 250 && v.frame.size.height <= 1;
  CHECK(!drawn, "one side alone counts for nothing, as measured on iOS 18.0");
  one.trailing = 0; q.bottomSeparatorInsets = one;
  row.simSeparator = q; [row setNeedsLayout]; [row layoutIfNeeded];
  for (UIView *v in row.subviews) drawn |= v.frame.origin.x == 84 && v.frame.size.width > 250 && v.frame.size.height <= 1;
  CHECK(drawn, "a separator that starts at 84");
  // A background configuration moves with a swipe, and uncovers the actions
  UIBackgroundConfiguration *bg = [UIBackgroundConfiguration clearConfiguration]; bg.backgroundColor = UIColor.whiteColor;
  row.backgroundConfiguration = bg; [row setValue:@74 forKey:@"simSwipe"]; [row layoutIfNeeded];
  BOOL covers = NO;
  for (UIView *v in row.subviews) covers |= [v.backgroundColor isEqual:UIColor.whiteColor] && CGRectGetMaxX(v.frame) > 393 - 70;
  CHECK(!covers); [row setValue:@0 forKey:@"simSwipe"];
  // A press between two words takes a word
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 360, 300, 60)];
  t.text = @"Some words here"; t.editable = NO; [page.view addSubview:t];
  CHECK(NSEqualRanges([t simWordRangeAt:4], NSMakeRange(0, 4)) && NSEqualRanges([t simWordRangeAt:15], NSMakeRange(11, 4)) && NSEqualRanges([t simWordRangeAt:6], NSMakeRange(5, 5)));
  UIDatePicker *wheels = [[UIDatePicker alloc] initWithFrame:CGRectMake(0, 430, 320, 216)];
  wheels.datePickerMode = UIDatePickerModeDate; wheels.preferredDatePickerStyle = UIDatePickerStyleWheels;
  NSDateComponents *dec = [NSDateComponents new]; dec.year = 2032; dec.month = 12; dec.day = 5;
  wheels.date = [NSCalendar.currentCalendar dateFromComponents:dec]; [page.view addSubview:wheels]; SIMHostAdvance(0.2);
  NSString *all = [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:SIMHostAccessibilityTree() options:0 error:NULL] encoding:NSUTF8StringEncoding];
  all = [all stringByReplacingOccurrencesOfString:@" " withString:@""];
  CHECK([all containsString:@"\"valueText\":\"December\""] && [all containsString:@"\"valueText\":\"2032\""], "the words of wheels");
  UICalendarView *c = [UICalendarView new];
  CHECK([c.fontDesign isEqual:UIFontDescriptorSystemDesignDefault]);
  c.fontDesign = UIFontDescriptorSystemDesignRounded; CHECK([c.fontDesign isEqual:UIFontDescriptorSystemDesignRounded]);
  w.hidden = YES; [before makeKeyAndVisible];
}
// A tab bar that slides back in takes taps, with or without a keyboard that leaves.
static void TestTabDuringPop(void) {
  UIWindow *before = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (int typing = 0; typing < 2; typing++)
    for (double wait = 0; wait < 0.7; wait += 0.1) {
      UIViewController *a = [UIViewController new], *b = [UIViewController new], *c = [UIViewController new];
      a.view.backgroundColor = b.view.backgroundColor = c.view.backgroundColor = UIColor.whiteColor;
      c.hidesBottomBarWhenPushed = YES;
      UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 200, 200, 40)]; [c.view addSubview:f];
      UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
      n.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"First" image:[UIImage systemImageNamed:@"star"] tag:0];
      b.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Second" image:[UIImage systemImageNamed:@"heart"] tag:1];
      UITabBarController *t = [UITabBarController new]; t.viewControllers = @[ n, b ];
      w.rootViewController = t; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
      CGRect tab = FrameOf(@"Second");
      [n pushViewController:c animated:YES]; SIMHostAdvance(1);
      if (typing) { [f becomeFirstResponder]; SIMHostAdvance(1); }
      [n popViewControllerAnimated:YES]; SIMHostAdvance(wait);
      SIMHostTap(CGPointMake(CGRectGetMidX(tab), CGRectGetMidY(tab))); SIMHostAdvance(1);
      CHECK(t.selectedIndex == 1, "a tap on a tab %g s after going back, typing %d", wait, typing);
    }
  w.hidden = YES; [before makeKeyAndVisible];
}
static void TestFirstLayout(void) {
  UINavigationBar *bar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 0, 0, 44)];
  UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:@[ @"Top", @"Center", @"Bottom" ]];
  UINavigationItem *i = [[UINavigationItem alloc] initWithTitle:@"Hidden"];
  CGFloat wide = s.bounds.size.width;
  i.titleView = s; bar.items = @[ i ];
  [bar layoutIfNeeded];
  bar.frame = CGRectMake(0, 0, 393, 44); [bar layoutIfNeeded];
  // On iOS 27 it becomes glass in the bar, with larger titles.
  CHECK(wide > 50 && (SIMSystemVersion() > 26 ? s.bounds.size.width > wide && s.bounds.size.width == [s sizeThatFits:CGSizeZero].width : s.bounds.size.width == wide));
  // Long content of a scroll view that leaves the insets to the app isn't inset by all that lies past the edge.
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIScrollView *all = [[UIScrollView alloc] initWithFrame:w.bounds];
  all.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  UIView *tall = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w.bounds.size.width, 6000)];
  w.hidden = NO; [w addSubview:all]; [all addSubview:tall]; [w layoutIfNeeded];
  CHECK(tall.safeAreaInsets.bottom <= w.safeAreaInsets.bottom && tall.safeAreaInsets.top == w.safeAreaInsets.top);
  w.hidden = YES;
  s.bounds = CGRectMake(0, 0, 90, 31); [bar setNeedsLayout]; [bar layoutIfNeeded];
  for (UIView *v in bar.subviews) { [v setNeedsLayout]; [v layoutIfNeeded]; }
  CHECK(s.bounds.size.width == 90);
}
static void TestRefilling(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  w.hidden = NO;
  RefillingView *v = [[RefillingView alloc] initWithFrame:w.bounds];
  [w addSubview:v]; [w layoutIfNeeded]; [w layoutIfNeeded];
  CHECK(v.passes == 1 && v.subviews.count == 1, "new subviews in a layout don't start the next one: %d", v.passes);
  [v addSubview:[UIView new]]; [w layoutIfNeeded];
  CHECK(v.passes == 2, "outside of it they do: %d", v.passes);
  v.asks = 2; [v setNeedsLayout]; [w layoutIfNeeded];
  CHECK(v.passes == 5, "and so does asking for it: %d", v.passes);
  w.hidden = YES;
}
static NSData *Seen(void) { NSString *f = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"seen-%d.png", getpid()]]; SIMHostWritePNG(f); NSData *d = [NSData dataWithContentsOfFile:f]; [NSFileManager.defaultManager removeItemAtPath:f error:NULL]; return d; }
static void TestMovingMasks(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  for (int how = 0; how < 4; how++) {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 100, 300, 100)];
    v.backgroundColor = UIColor.redColor;
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = v.bounds; g.startPoint = CGPointMake(0, 0.5); g.endPoint = CGPointMake(1, 0.5);
    g.colors = @[ (__bridge id)UIColor.blackColor.CGColor, (__bridge id)UIColor.clearColor.CGColor ];
    if (how & 1) v.layer.mask = g; else [v.layer addSublayer:g];
    CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"locations"];
    a.fromValue = @[ @0, @0.1 ]; a.toValue = @[ @0.9, @1 ]; a.duration = 1.2; a.repeatCount = INFINITY;
    if (how & 2) { w.hidden = NO; [w addSubview:v]; }
    [g addAnimation:a forKey:@"s"];
    if (!(how & 2)) { [w addSubview:v]; w.hidden = NO; }
    SIMHostAdvance(0.05);
    NSData *one = Seen();
    SIMHostAdvance(0.9);
    NSData *two = Seen();
    CHECK(![one isEqual:two], "a gradient that moves, %s, %s", how & 1 ? "a mask" : "a sublayer", how & 2 ? "added on the screen" : "added before");
    [v removeFromSuperview];
  }
  w.hidden = YES;
}
static void TestLongSubtitles(void) {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
  c.textLabel.text = @"Title";
  c.detailTextLabel.text = @"A second text that is so long that it needs more than one line in a row that is as wide as a phone";
  c.detailTextLabel.numberOfLines = 0;
  CGFloat plain = [c simHeightForWidth:393];
  c.imageView.image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 30)] imageWithActions:^(UIGraphicsImageRendererContext *x) {}];
  CGFloat high = [c simHeightForWidth:393];
  c.frame = CGRectMake(0, 0, 393, high);
  [c layoutIfNeeded];
  CGRect f = c.detailTextLabel.frame;
  CGFloat need = [c.detailTextLabel sizeThatFits:CGSizeMake(393 - 200 - 48, 0)].height;
  CHECK(high > plain && need > 40 && fabs(f.size.height - need) < 0.5 && CGRectGetMaxX(f) <= 378 && CGRectGetMaxY(f) <= high, "%g %g %g %s", plain, high, need, NSStringFromCGRect(f).UTF8String);
}
static void TestLinks(void) {
  TestLongSubtitles();
    TestMovingMasks();
    TestFirstLayout(); TestTabDuringPop(); TestLinksAndShaking();
  TestParts();
    TestBarThatChangesInLayout();
  TestPickerRowsBeforeShown(); TestLayoutThatMovesContent(); TestLayoutThatCounts(); TestLayoutThatForgets(); TestLastWordHasCompany(); TestOutletsInVariables(); TestStyledTextInNibs();
  TestChatFeedback(); TestLooseWindows(); TestEarlyBarLook();
    TestRefilling();
    TestBackTitles();
  TestTimedPaths();
  UIScene *s = UIApplication.sharedApplication.connectedScenes.anyObject;
  id was = s.delegate;
  LinkDelegate *d = [LinkDelegate new];
  s.delegate = d;
  CHECK([SIMHostOpenLink(@"nonsense") containsString:@"scheme"]);
  CHECK([SIMHostOpenLink(@"other://a") containsString:@"CFBundleURLTypes"]);
  CHECK(!d.got);
  CHECK(!SIMHostOpenLink(@"file:///tmp/a.txt") && [d.got.path isEqual:@"/tmp/a.txt"]);
  CHECK([SIMHostOpenLink(@"https://example.com/a") containsString:@"web pages"]);
  s.delegate = (id)[NSObject new];
  CHECK([SIMHostOpenLink(@"file:///tmp/b.txt") containsString:@"no handler"]);
  SIMAddLinkTaker(TakeLink);
  gTakesLinks = YES;
  CHECK(!SIMHostOpenLink(@"https://example.com/b") && [gTakenLink.path isEqual:@"/b"]);
  gTakesLinks = NO;
  s.delegate = was;
}
// A cell that is used again has the size of its new place when the app fills it.
@interface PlacedCell : UICollectionViewCell
@property(nonatomic) CGSize placed;
@end
@implementation PlacedCell
- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)a { _placed = a.size; }
@end
@interface PlacedSource : NSObject <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property(nonatomic) int cells, wrong;
@end
@implementation PlacedSource
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 40; }
- (CGSize)collectionView:(UICollectionView *)c layout:(UICollectionViewLayout *)l sizeForItemAtIndexPath:(NSIndexPath *)p { return CGSizeMake(100 + 5 * p.item, 40); }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  PlacedCell *x = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  CGSize want = CGSizeMake(100 + 5 * p.item, 40);
  _cells++;
  if (!CGSizeEqualToSize(x.bounds.size, want) || !CGSizeEqualToSize(x.placed, want)) _wrong++;
  return x;
}
@end
/// Adds to its items' heights what its own attributes say, which it asks for while the sizes are being worked out.
@interface AskingFlow : UICollectionViewFlowLayout <UICollectionViewDelegateFlowLayout> @end
@implementation AskingFlow
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p { UICollectionViewLayoutAttributes *a = [super layoutAttributesForItemAtIndexPath:p]; a.zIndex = 20; return a; }
- (CGSize)collectionView:(UICollectionView *)c layout:(UICollectionViewLayout *)l sizeForItemAtIndexPath:(NSIndexPath *)p { return CGSizeMake(100, 30 + [self layoutAttributesForItemAtIndexPath:p].zIndex); }
@end
static void TestSizesForOwnLayouts(void) {
  AskingFlow *asking = [AskingFlow new]; PlacedSource *some = [PlacedSource new];
  UICollectionView *asked = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 320, 200) collectionViewLayout:asking];
  asked.dataSource = some; asked.delegate = asking;
  CHECK([asking layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:3 inSection:0]].size.height == 50);
  UICollectionView *rows = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 320, 200) collectionViewLayout:[UICollectionViewFlowLayout new]];
  PlacedSource *sizes = [PlacedSource new];
  rows.dataSource = sizes; rows.delegate = sizes;
  [rows registerClass:[PlacedCell class] forCellWithReuseIdentifier:@"c"];
  [FreshRoot() addSubview:rows];
  [rows layoutIfNeeded];
  for (int y = 0; y < 1200; y += 100) { rows.contentOffset = CGPointMake(0, y); [rows layoutIfNeeded]; }
  CHECK(sizes.cells > 20 && sizes.wrong == 0, "sizes before cells are filled: %d of %d wrong", sizes.wrong, sizes.cells);
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 300, 40) collectionViewLayout:[AskingLayout new]];
  AskingSource *s = [AskingSource new];
  c.dataSource = s;
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  [FreshRoot() addSubview:c];
  [c layoutIfNeeded];
  CHECK(CGRectEqualToRect([c cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame, CGRectMake(0, 0, 90, 40)));
  CHECK(CGRectEqualToRect([c cellForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]].frame, CGRectMake(90, 0, 140, 40)));
  CHECK([UIFontTextStyleLargeTitle isEqual:@"UICTFontTextStyleTitle0"] && [UIFont preferredFontForTextStyle:@"UICTFontTextStyleTitle0"].pointSize == 34);
}
static CGFloat PixelAt(UIImage *i, int x, int y, int channel);
static void TestSmallLooks(void) {
  UIWindow *was = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UIView *root = w.rootViewController.view;
  UIImage *(^plain)(UIColor *) = ^(UIColor *c) { return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [c setFill]; [x fillRect:CGRectMake(0, 0, 8, 8)]; }]; };
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, 200, 40)];
  f.background = plain(UIColor.redColor); f.disabledBackground = plain(UIColor.blueColor); f.text = @"old";
  [root addSubview:f];
  CGFloat (^at)(CGPoint, int) = ^(CGPoint p, int channel) {
    SIMHostAdvance(0.1);
    UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithBounds:w.bounds] imageWithActions:^(UIGraphicsImageRendererContext *x) { [w drawViewHierarchyInRect:w.bounds afterScreenUpdates:YES]; }];
    CGFloat s = CGImageGetWidth(i.CGImage) / w.bounds.size.width;
    return PixelAt(i, p.x * s, p.y * s, channel);
  };
  CHECK(at(CGPointMake(180, 120), 0) > 0.9 && at(CGPointMake(180, 120), 2) < 0.2);
  f.enabled = NO;
  CHECK(at(CGPointMake(180, 120), 2) > 0.9 && at(CGPointMake(180, 120), 0) < 0.2);
  f.enabled = YES;
  [f becomeFirstResponder];
  f.clearsOnInsertion = YES;
  [f insertText:@"n"]; [f insertText:@"ew"];
  CHECK([f.text isEqual:@"new"] && !f.clearsOnInsertion);
  [f resignFirstResponder];

  UILabel *a = [UILabel new], *b = [UILabel new], *c = [UILabel new];
  a.text = b.text = c.text = @"Line";
  UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:@[ a, b, c ]];
  s.axis = UILayoutConstraintAxisVertical; s.spacing = 30;
  s.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:s];
  NSLayoutConstraint *top = [s.topAnchor constraintEqualToAnchor:root.topAnchor constant:200], *left = [s.leftAnchor constraintEqualToAnchor:root.leftAnchor];
  [NSLayoutConstraint activateConstraints:(@[ top, left ])];
  [s setCustomSpacing:UIStackViewSpacingUseSystem afterView:b];
  CHECK([s customSpacingAfterView:a] == UIStackViewSpacingUseDefault);
  [root layoutIfNeeded];
  CHECK(fabs(b.frame.origin.y - CGRectGetMaxY(a.frame) - 30) < 0.4 && fabs(c.frame.origin.y - CGRectGetMaxY(b.frame) - 8) < 0.4, "%g %g", b.frame.origin.y - CGRectGetMaxY(a.frame), c.frame.origin.y - CGRectGetMaxY(b.frame));
  s.baselineRelativeArrangement = YES;
  [root layoutIfNeeded];
  CHECK(fabs(b.frame.origin.y - a.frame.origin.y - 30) < 0.4, "from line to line: %g", b.frame.origin.y - a.frame.origin.y);
  CHECK([[s constraintsAffectingLayoutForAxis:UILayoutConstraintAxisVertical] containsObject:top] && ![[s constraintsAffectingLayoutForAxis:UILayoutConstraintAxisVertical] containsObject:left]);

  UISearchBar *bar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 400, 300, 56)];
  [bar setScopeBarButtonTitleTextAttributes:(@{NSForegroundColorAttributeName : UIColor.redColor}) forState:UIControlStateNormal];
  bar.scopeButtonTitles = @[ @"One", @"Two" ];
  CHECK([[bar scopeBarButtonTitleTextAttributesForState:UIControlStateNormal][NSForegroundColorAttributeName] isEqual:UIColor.redColor]);
  [bar setPositionAdjustment:UIOffsetMake(3, 0) forSearchBarIcon:UISearchBarIconSearch];
  CHECK([bar positionAdjustmentForSearchBarIcon:UISearchBarIconSearch].horizontal == 3);
  UISegmentedControl *g = [[UISegmentedControl alloc] initWithItems:(@[ @"A", @"B" ])];
  [g setContentOffset:CGSizeMake(4, 2) forSegmentAtIndex:1];
  CHECK([g contentOffsetForSegmentAtIndex:1].width == 4 && [g contentOffsetForSegmentAtIndex:0].width == 0);
  UITabBarItem *t = [[UITabBarItem alloc] initWithTitle:@"T" image:nil tag:0];
  [t setBadgeTextAttributes:(@{NSForegroundColorAttributeName : UIColor.blackColor}) forState:UIControlStateNormal];
  CHECK([[t badgeTextAttributesForState:UIControlStateNormal][NSForegroundColorAttributeName] isEqual:UIColor.blackColor]);
  UIControl *k = [UIControl new];
  k.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
  CHECK(k.effectiveContentHorizontalAlignment == UIControlContentHorizontalAlignmentLeft);
  k.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
  CHECK(k.effectiveContentHorizontalAlignment == UIControlContentHorizontalAlignmentRight);
  w.hidden = YES;
  [was makeKeyWindow];
}
static void TestOldAnimations(void) {
  UIWindow *was = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
  [w.rootViewController.view addSubview:v];
  SIMHostAdvance(0.1);
  static int context = 7;
  OldAnimationTarget *t = [OldAnimationTarget new];
  t.log = [NSMutableArray new];
  [UIView beginAnimations:@"move" context:&context];
  [UIView setAnimationDuration:0.4];
  [UIView setAnimationCurve:UIViewAnimationCurveLinear];
  [UIView setAnimationDelegate:t];
  [UIView setAnimationWillStartSelector:@selector(start:context:)];
  [UIView setAnimationDidStopSelector:@selector(stop:finished:context:)];
  v.center = CGPointMake(220, 20);
  [UIView commitAnimations];
  CHECK(!SIMAnimationState.current);
  SIMHostAdvance(0.2);
  CGFloat x = ((CALayer *)v.layer.presentationLayer).position.x;
  CHECK(x > 80 && x < 160);
  CHECK([t.log isEqual:(@[ @"start move 7" ])]);
  SIMHostAdvance(0.5);
  CHECK([t.log isEqual:(@[ @"start move 7", @"stop move 1 7" ])]);
  [UIView commitAnimations];  // one too many does nothing
  [UIView beginAnimations:nil context:nil];
  [UIView setAnimationTransition:UIViewAnimationTransitionFlipFromLeft forView:v cache:YES];
  v.backgroundColor = UIColor.redColor;
  [UIView commitAnimations];
  SIMHostAdvance(0.5);
  CHECK(!v.layer.hidden && [v.backgroundColor isEqual:UIColor.redColor]);
  // A delay holds the picture before, and only then does it turn or fade.
  for (int k = 0; k < 2; k++) {
    v.frame = CGRectMake(100, 100, 40, 40); v.backgroundColor = UIColor.redColor;
    SIMHostAdvance(0.1);
    [UIView beginAnimations:nil context:nil];
    [UIView setAnimationDuration:0.4]; [UIView setAnimationDelay:1];
    if (k) [UIView setAnimationTransition:UIViewAnimationTransitionCurlUp forView:v cache:YES]; else [UIView setAnimationTransition:UIViewAnimationTransitionFlipFromLeft forView:v cache:YES];
    v.backgroundColor = UIColor.blueColor;
    [UIView commitAnimations];
    int red[3], blue[3];
    for (int i = 0; i < 3; i++) {
      SIMHostAdvance(i == 0 ? 0.8 : i == 1 ? 0.5 : 0.3);
      NSString *shot = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"delay-%d.png", getpid()]];
      SIMHostWritePNG(shot);
      UIImage *seen = [UIImage imageWithData:[NSData dataWithContentsOfFile:shot]];
      [NSFileManager.defaultManager removeItemAtPath:shot error:NULL];
      int px = CGImageGetWidth(seen.CGImage) / w.bounds.size.width;
      red[i] = 255 * PixelAt(seen, 120 * px, 120 * px, 0); blue[i] = 255 * PixelAt(seen, 120 * px, 120 * px, 2);
    }
    CHECK(red[0] > 200 && blue[0] < 80, "still the picture before: %d %d", red[0], blue[0]);
    CHECK(blue[2] > 200 && red[2] < 80, "and then the one after: %d %d", red[2], blue[2]);
  }

  UIView *a = [UIView new], *b = [UIView new];
  a.translatesAutoresizingMaskIntoConstraints = b.translatesAutoresizingMaskIntoConstraints = NO;
  UIView *root = w.rootViewController.view;
  [root addSubview:a]; [root addSubview:b];
  [NSLayoutConstraint activateConstraints:@[
    [a.topAnchor constraintEqualToAnchor:root.topAnchor], [a.leftAnchor constraintEqualToAnchor:root.leftAnchor], [a.widthAnchor constraintEqualToConstant:50], [a.heightAnchor constraintEqualToConstant:30],
    [b.topAnchor constraintEqualToSystemSpacingBelowAnchor:a.bottomAnchor multiplier:2], [b.leftAnchor constraintEqualToSystemSpacingAfterAnchor:a.rightAnchor multiplier:1],
    [b.widthAnchor constraintGreaterThanOrEqualToAnchor:a.widthAnchor multiplier:2 constant:5], [b.widthAnchor constraintLessThanOrEqualToAnchor:a.widthAnchor multiplier:2 constant:5], [b.heightAnchor constraintEqualToConstant:1]
  ]];
  [root layoutIfNeeded];
  CHECK(CGRectEqualToRect(b.frame, CGRectMake(58, 46, 105, 1)));
  CATransition *c = [CATransition animation];
  CHECK(c.startProgress == 0 && c.endProgress == 1);
  w.hidden = YES;
  [was makeKeyAndVisible];
}
static void TestLayoutManager(void) {
  NSString *words = @"The quick brown fox jumps over the lazy dog and runs along the river until evening.\nThen it sleeps under an old tree, and nothing wakes it before the sun is up again.";
  NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
  style.lineSpacing = 3; style.paragraphSpacing = 7; style.headIndent = 12;
  NSDictionary *look = @{NSFontAttributeName: [UIFont systemFontOfSize:15], NSParagraphStyleAttributeName: style};
  NSTextStorage *(^text)(NSString *) = ^(NSString *s) { return [[NSTextStorage alloc] initWithString:s attributes:look]; };
  // Line by line gives what the renderer's own layout gives.
  NSTextStorage *s = text(words), *s2 = text(words);
  NSLayoutManager *a = [NSLayoutManager new], *b = [NSLayoutManager new];
  [s addLayoutManager:a]; [s2 addLayoutManager:b];
  NSTextContainer *ca = [[NSTextContainer alloc] initWithSize:CGSizeMake(200, 0)], *cb = [[PlainShape alloc] initWithSize:CGSizeMake(200, 0)];
  [a addTextContainer:ca]; [b addTextContainer:cb];
  NSArray *la = LinesOf(a), *lb = LinesOf(b);
  CHECK(la.count > 4 && [la isEqual:lb], "%s\n%s", la.description.UTF8String, lb.description.UTF8String);
  CGRect ua = [a usedRectForTextContainer:ca], ub = [b usedRectForTextContainer:cb];
  NEAR(ua.size.height, ub.size.height, 0.6); NEAR(ua.size.width, ub.size.width, 0.6);
  for (NSUInteger i = 0; i < words.length; i += 23) {
    CGRect r = [b boundingRectForGlyphRange:NSMakeRange(i, 1) inTextContainer:cb];
    CHECK([b characterIndexForPoint:CGPointMake(CGRectGetMidX(r) - 0.5, CGRectGetMidY(r)) inTextContainer:cb fractionOfDistanceBetweenInsertionPoints:NULL] == i, "at %lu", (unsigned long)i);
  }
  // Around a picture on the right, then one in the middle with text on both sides
  cb.exclusionPaths = @[[UIBezierPath bezierPathWithRect:CGRectMake(120, 0, 80, 40)]];
  CHECK(!cb.simpleRectangularTextContainer);
  CGRect f = [b lineFragmentRectForGlyphAtIndex:0 effectiveRange:NULL];
  NEAR(CGRectGetMaxX(f), 120, 0.01);
  NEAR([b lineFragmentRectForGlyphAtIndex:words.length - 1 effectiveRange:NULL].size.width, 200, 0.01);
  CHECK(LinesOf(b).count > la.count);
  cb.size = CGSizeMake(300, 0);
  cb.exclusionPaths = @[[UIBezierPath bezierPathWithOvalInRect:CGRectMake(110, -30, 80, 100)]];
  NSRange first, second;
  f = [b lineFragmentRectForGlyphAtIndex:0 effectiveRange:&first];
  CGRect g = [b lineFragmentRectForGlyphAtIndex:NSMaxRange(first) effectiveRange:&second];
  CHECK(f.origin.y == g.origin.y && CGRectGetMaxX(f) < 125 && g.origin.x > 175, "%g to %g, then from %g", f.origin.x, CGRectGetMaxX(f), g.origin.x);
  // What doesn't fit goes on in the next container.
  cb.exclusionPaths = @[];
  cb.size = CGSizeMake(200, 45);
  NSTextContainer *next = [[NSTextContainer alloc] initWithSize:CGSizeMake(150, 0)];
  [b addTextContainer:next];
  NSRange r1 = [b glyphRangeForTextContainer:cb], r2 = [b glyphRangeForTextContainer:next];
  CHECK(r1.length && NSMaxRange(r1) == r2.location && NSMaxRange(r2) == words.length, "%s %s", NSStringFromRange(r1).UTF8String, NSStringFromRange(r2).UTF8String);
  CHECK([b textContainerForGlyphAtIndex:words.length - 1 effectiveRange:NULL] == next);
  NEAR([b lineFragmentRectForGlyphAtIndex:r2.location effectiveRange:NULL].origin.y, 0, 0.01);
  [b removeTextContainerAtIndex:1];
  [b ensureLayoutForTextContainer:cb];
  CHECK([b firstUnlaidCharacterIndex] == NSMaxRange(r1), "%lu", (unsigned long)b.firstUnlaidCharacterIndex);
  // An ellipsis hides the rest.
  ca.maximumNumberOfLines = 2; ca.lineBreakMode = NSLineBreakByTruncatingTail;
  NSRange last, hidden;
  [a lineFragmentRectForGlyphAtIndex:30 effectiveRange:&last];
  hidden = [a truncatedGlyphRangeInLineFragmentForGlyphAtIndex:last.location];
  CHECK(hidden.location != NSNotFound && hidden.location > last.location && NSMaxRange(hidden) == words.length, "%s in %s", NSStringFromRange(hidden).UTF8String, NSStringFromRange(last).UTF8String);
  // A delegate hides the marks and sets the line height.
  LayoutSpy *spy = [LayoutSpy new];
  spy->_hides = YES;
  NSTextStorage *marked = text(@"some *bold* words"), *plain = text(@"some bold words");
  NSLayoutManager *m = [NSLayoutManager new], *p = [NSLayoutManager new];
  NSTextContainer *cm = [[NSTextContainer alloc] initWithSize:CGSizeZero], *cp = [[NSTextContainer alloc] initWithSize:CGSizeZero];
  [marked addLayoutManager:m]; [plain addLayoutManager:p]; [m addTextContainer:cm]; [p addTextContainer:cp];
  CHECK([m usedRectForTextContainer:cm].size.width > [p usedRectForTextContainer:cp].size.width + 5);
  m.delegate = spy;
  NEAR([m usedRectForTextContainer:cm].size.width, [p usedRectForTextContainer:cp].size.width, 0.6);
  CHECK(spy->_asked == marked.length && [m propertyForGlyphAtIndex:5] == NSGlyphPropertyNull && [p propertyForGlyphAtIndex:4] == NSGlyphPropertyElastic && [p CGGlyphAtIndex:0] != 0);
  spy = [LayoutSpy new]; spy->_sets = YES;
  p.delegate = spy;
  NEAR([p lineFragmentRectForGlyphAtIndex:0 effectiveRange:NULL].size.height, 40, 0.01); NEAR([p locationForGlyphAtIndex:0].y, 30, 0.01);
  // The empty line after a newline
  NSTextStorage *open = text(@"one\n");
  NSLayoutManager *e = [NSLayoutManager new];
  [open addLayoutManager:e]; [e addTextContainer:[[NSTextContainer alloc] initWithSize:CGSizeMake(200, 0)]];
  CHECK(e.extraLineFragmentRect.size.height > 10 && e.extraLineFragmentRect.origin.y > 10 && LinesOf(e).count == 1, "%s", NSStringFromCGRect(e.extraLineFragmentRect).UTF8String);
  CHECK(a.extraLineFragmentTextContainer == nil);
  // A subclass that draws the glyphs itself draws the same picture.
  NSData *(^draw)(NSLayoutManager *) = ^(NSLayoutManager *l) {
    NSTextStorage *t = text(words);
    NSTextContainer *c = [[NSTextContainer alloc] initWithSize:CGSizeMake(200, 0)];
    [t addLayoutManager:l]; [l addTextContainer:c];
    return UIImagePNGRepresentation([[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 200)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [l drawGlyphsForGlyphRange:NSMakeRange(0, l.numberOfGlyphs) atPoint:CGPointMake(0, 4)]; }]);
  };
  GlyphSpy *own = [GlyphSpy new];
  NSData *one = draw([NSLayoutManager new]), *two = draw(own);
  CHECK(own->_shown > 100, "%ld glyphs", (long)own->_shown);
  CHECK(one.length > 500 && [one isEqual:two], "%lu and %lu bytes", (unsigned long)one.length, (unsigned long)two.length);
  [one writeToFile:@"/tmp/out/layout-a.png" atomically:YES]; [two writeToFile:@"/tmp/out/layout-b.png" atomically:YES];
}

// Zooming, and names that Telegram's modules use
@interface ZoomSpy : NSObject <UIScrollViewDelegate> { @public UIView *_shown; int _began, _zoomed, _ended; CGFloat _final; } @end
@implementation ZoomSpy
- (UIView *)viewForZoomingInScrollView:(UIScrollView *)s { return _shown; }
- (void)scrollViewWillBeginZooming:(UIScrollView *)s withView:(UIView *)v { _began++; }
- (void)scrollViewDidZoom:(UIScrollView *)s { _zoomed++; }
- (void)scrollViewDidEndZooming:(UIScrollView *)s withView:(UIView *)v atScale:(CGFloat)k { _ended++; _final = k; }
@end
static void Pinch(CGPoint middle, CGFloat from, CGFloat to) {
  for (int i = 0; i < 2; i++) SIMHostTouch(UITouchPhaseBegan, i, CGPointMake(middle.x + (i ? from : -from), middle.y));
  for (int n = 1; n <= 20; n++) {
    CGFloat d = from + (to - from) * n / 20;
    for (int i = 0; i < 2; i++) SIMHostTouch(UITouchPhaseMoved, i, CGPointMake(middle.x + (i ? d : -d), middle.y));
    SIMHostAdvance(1.0 / 60);
  }
  for (int i = 0; i < 2; i++) SIMHostTouch(UITouchPhaseEnded, i, CGPointMake(middle.x + (i ? to : -to), middle.y));
}
static void TestZoom(void) {
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UIScrollView *v = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, 300, 300)];
  v.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  UIView *in = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 600)];
  [v addSubview:in]; [c.view addSubview:v];
  v.contentSize = in.bounds.size;
  ZoomSpy *spy = [ZoomSpy new];
  spy->_shown = in; v.delegate = spy;
  CHECK(!v.pinchGestureRecognizer && v.zoomScale == 1);
  v.maximumZoomScale = 3;
  CHECK(v.pinchGestureRecognizer != nil);
  v.contentOffset = CGPointMake(0, 100);
  v.zoomScale = 2;
  // The middle stays where it is.
  NEAR(v.contentSize.width, 600, 0.01); NEAR(v.contentSize.height, 1200, 0.01); NEAR(v.contentOffset.x, 150, 0.01); NEAR(v.contentOffset.y, 350, 0.01); NEAR(in.frame.origin.x, 0, 0.01);
  v.zoomScale = 9; NEAR(v.zoomScale, 3, 0.001);
  [v zoomToRect:CGRectMake(100, 200, 150, 150) animated:NO];
  NEAR(v.zoomScale, 2, 0.001); NEAR(v.contentOffset.x, 200, 0.01); NEAR(v.contentOffset.y, 400, 0.01);
  [v setZoomScale:1 animated:YES]; SIMHostAdvance(1);
  NEAR(v.zoomScale, 1, 0.001); CHECK(spy->_ended == 1 && spy->_final == 1, "%d", spy->_ended);
  // Two fingers keep hold of what is under them.
  v.contentOffset = CGPointMake(0, 100); SIMHostAdvance(0.1);
  CGPoint finger = CGPointMake(200, 250), was = [in convertPoint:finger fromView:nil];
  Pinch(finger, 40, 90);
  CGPoint is = [in convertPoint:finger fromView:nil];
  CHECK(spy->_began == 2 && spy->_ended == 2 && v.zoomScale > 1.6 && v.zoomScale < 2.3, "%d %d %g", spy->_began, spy->_ended, v.zoomScale);
  NEAR(is.x, was.x, 1); NEAR(is.y, was.y, 1);
  SIMHostAdvance(1);
  // Past the limit it gives a little, and goes back.
  Pinch(finger, 20, 90);
  CHECK(v.zoomBouncing && !v.zooming); SIMHostAdvance(1);
  CHECK(!v.zoomBouncing); NEAR(v.zoomScale, 3, 0.001);
  Pinch(finger, 90, 15); SIMHostAdvance(1);
  NEAR(v.zoomScale, 1, 0.001); NEAR(v.contentOffset.x, 0, 0.01);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(150, 300));
  CGFloat y = v.contentOffset.y;
  for (int n = 1; n <= 10; n++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(150, 300 - 8 * n)); SIMHostAdvance(1.0 / 60); }
  CHECK(v.contentOffset.y > y + 40, "one finger still scrolls: %g", v.contentOffset.y - y);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(150, 220)); SIMHostAdvance(2);
  // The keyboard's owner lets go when a drag begins.
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(0, 40, 200, 30)];
  [c.view addSubview:f]; [f becomeFirstResponder];
  CHECK(f.isFirstResponder);
  CHECK([v endEditing:NO] && f.isFirstResponder);
  v.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(150, 200));
  for (int n = 1; n <= 5; n++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(150, 200 + 8 * n)); SIMHostAdvance(1.0 / 60); }
  CHECK(!f.isFirstResponder);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(150, 240)); SIMHostAdvance(2);
  [f becomeFirstResponder];
  CHECK([c.view endEditing:YES] && !f.isFirstResponder);
  // Asked before they are in a window, views take the keyboard once they get there, unless they are told to let go again.
  UIView *page = [UIView new];
  UITextField *early = [[UITextField alloc] initWithFrame:CGRectMake(0, 80, 200, 30)];
  UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(0, 120, 200, 30)];
  [page addSubview:early]; [page addSubview:text];
  CHECK(![early becomeFirstResponder] && !early.isFirstResponder);
  [c.view addSubview:page]; SIMHostAdvance(0.1);
  CHECK(early.isFirstResponder && early.isEditing);
  [page removeFromSuperview];
  CHECK(!early.isFirstResponder);
  [c.view addSubview:page]; SIMHostAdvance(0.1);
  CHECK(!early.isFirstResponder, "only once");
  [page removeFromSuperview];
  [text becomeFirstResponder]; [text resignFirstResponder];
  [c.view addSubview:page]; SIMHostAdvance(0.1);
  CHECK(!text.isFirstResponder);
  [page removeFromSuperview];
  [text becomeFirstResponder];
  [c.view addSubview:page]; SIMHostAdvance(0.1);
  CHECK(text.isFirstResponder);
  [page removeFromSuperview];
}
static CGFloat PixelAt(UIImage *i, int x, int y, int channel);
// A menu above the keyboard opens upwards and ends 8 points above it, instead of going on below it.
static void TestMenuAboveKeyboard(void) {
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(80, 100, 200, 44)];
  __block CGFloat top = 0;
  id o = [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardDidShowNotification object:nil queue:nil usingBlock:^(NSNotification *n) { top = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y; }];
  SIMHostSetHardwareKeyboard(NO);
  [c.view addSubview:f]; [f becomeFirstResponder]; SIMHostAdvance(1);
  [NSNotificationCenter.defaultCenter removeObserver:o];
  CHECK(top > 300 && top < 700, "%g", top);
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b setTitle:@"Open" forState:UIControlStateNormal];
  b.frame = CGRectMake(16, top - 52, 80, 44);
  NSMutableArray *rows = [NSMutableArray new];
  for (NSString *t in @[ @"One", @"Two", @"Three" ]) [rows addObject:[UIAction actionWithTitle:t image:nil identifier:nil handler:^(UIAction *a) {}]];
  b.menu = [UIMenu menuWithTitle:@"" children:rows];
  b.showsMenuAsPrimaryAction = YES;
  [c.view addSubview:b]; SIMHostAdvance(0.1);
  SIMHostTap(b.center); SIMHostAdvance(1);
  for (NSString *t in @[ @"One", @"Two", @"Three" ]) CHECK(Center(t).y > 0 && Center(t).y < top - 8, "%s %g", t.UTF8String, Center(t).y);
  SIMHostTap(Center(@"Two")); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"Two"));
  [f resignFirstResponder]; SIMHostAdvance(1);
}
@interface UILabel (Shrinking)
- (CGFloat)simShrinkFor:(CGSize)room lines:(NSInteger)n;
@end
// The sizes that iOS 18.0 and 27.2 draw with, from the heights of two lines: 48.33 and 42 points.
// "Please be patient" is 26.25 there, because iOS keeps a last word company ("be patient"), which labels here don't do yet.
static void TestShrinkingLines(void) {
  struct { NSString *text; double size; } all[] = { { @"I didn't mean to say that", 20.25 }, { @"Extraordinarily long", 17.5 }, { @"Short", 28 } };
  for (int i = 0; i < 3; i++) for (int n = 0; n <= 3; n++) {
    if (n == 1) continue;
    UILabel *l = [UILabel new];
    l.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold]; l.numberOfLines = n; l.text = all[i].text; l.minimumScaleFactor = 0.5;
    NEAR([l simShrinkFor:CGSizeMake(124, 72) lines:n], 1, 1e-9);
    l.adjustsFontSizeToFitWidth = YES;
    NEAR([l simShrinkFor:CGSizeMake(124, 72) lines:n] * 28, all[i].size, 0.26);
    l.minimumScaleFactor = 0.9;
    CHECK([l simShrinkFor:CGSizeMake(124, 72) lines:n] >= 0.9);
  }
}
// Calls and their order as on iOS 18.0 and 27.2 (layout-questions/mask-view.swift).
@interface MovingMask : UIView @end
static NSMutableArray<NSString *> *gMoves;
@implementation MovingMask
- (void)willMoveToSuperview:(UIView *)v { [gMoves addObject:v ? @"will view" : @"will no view"]; }
- (void)didMoveToSuperview { [gMoves addObject:self.superview ? @"view" : @"no view"]; }
- (void)willMoveToWindow:(UIWindow *)w { [gMoves addObject:w ? @"will window" : @"will no window"]; }
- (void)didMoveToWindow { [gMoves addObject:self.window ? @"window" : @"no window"]; }
@end
static void TestMaskMoves(void) {
  gMoves = [NSMutableArray new];
  NSArray *(^told)(void) = ^{ NSArray *t = [gMoves copy]; [gMoves removeAllObjects]; return t; };
  UIViewController *c = [UIViewController new]; gWindow.rootViewController = c;
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 50, 50)], *m = [[MovingMask alloc] initWithFrame:CGRectMake(0, 0, 9, 9)];
  v.maskView = m;
  CHECK([told() isEqual:(@[ @"will view", @"view" ])]);
  CHECK(m.superview == v && m.nextResponder == v && !m.window && v.subviews.count == 0 && m.layer.superlayer == v.layer);
  [c.view addSubview:v];
  CHECK([told() isEqual:(@[ @"will window", @"window" ])] && m.window == gWindow);
  v.maskView = nil;
  CHECK([told() isEqual:(@[ @"will no view", @"will no window", @"no window", @"no view" ])] && !m.superview && !v.layer.mask && !m.layer.superlayer);
  v.maskView = m;
  CHECK([told() isEqual:(@[ @"will window", @"will view", @"window", @"view" ])]);
  [c.view addSubview:m];  // as a subview it is no mask any more
  CHECK(!v.maskView && !v.layer.mask && m.superview == c.view && c.view.subviews.lastObject == m);
  v.maskView = m;
  CHECK(m.superview == v && ![c.view.subviews containsObject:m] && v.layer.mask == m.layer);
  [m removeFromSuperview];
  CHECK(!v.maskView && !v.layer.mask && !m.window);
}
@interface UIImage (Sliced)
- (UIImage *)simSliced:(NSDictionary *)c scale:(double)s;
@end
static void TestSmallNames(void) {
  CGFloat h, s, b, a;
  [[UIColor colorWithHue:0.7 saturation:0.4 brightness:0.8 alpha:0.5] getHue:&h saturation:&s brightness:&b alpha:&a];
  NEAR(h, 0.7, 0.001); NEAR(s, 0.4, 0.001); NEAR(b, 0.8, 0.001); NEAR(a, 0.5, 0.001);
  CHECK([UIColor.redColor.accessibilityName isEqual:@"red"] && [UIColor.whiteColor.accessibilityName isEqual:@"white"] && [[UIColor colorWithRed:0 green:0 blue:0.4 alpha:1].accessibilityName isEqual:@"dark blue"]);
  UIImage *dot = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(9, 9)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [UIColor.whiteColor setFill]; [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 9, 9)] fill]; }];
  UIImage *wide = [dot stretchableImageWithLeftCapWidth:4 topCapHeight:4];
  CHECK(UIEdgeInsetsEqualToEdgeInsets(wide.capInsets, UIEdgeInsetsMake(4, 4, 4, 4)) && wide.leftCapWidth == 4 && wide.resizingMode == UIImageResizingModeStretch);
  // A sliced picture of a catalog: edges of 2 and 3 pixels of the file, and one pixel of what is stretched.
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat preferredFormat]; f.scale = 2;
  UIImage *sliced = [[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(10, 6) format:f] imageWithActions:^(UIGraphicsImageRendererContext *x) {
    [UIColor.redColor setFill]; [x fillRect:CGRectMake(0, 0, 1, 6)]; [UIColor.greenColor setFill]; [x fillRect:CGRectMake(1, 0, 7.5, 6)]; [UIColor.blueColor setFill]; [x fillRect:CGRectMake(8.5, 0, 1.5, 6)];
  }] simSliced:@{ @"left" : @2, @"right" : @3 } scale:2];
  CHECK(CGSizeEqualToSize(sliced.size, CGSizeMake(3, 6)) && CGImageGetWidth(sliced.CGImage) == 6 && sliced.scale == 2);
  NSData *row = CGDataProviderCopyNSData(CGImageGetDataProvider(sliced.CGImage));
  const uint32_t *q = row.bytes;  // two red pixels, one green, three blue
  CHECK(q[0] == q[1] && ((const uint8_t *)(q + 2))[1] == 255 && ((const uint8_t *)(q + 2))[0] == 0 && q[3] == q[5] && q[1] != q[3]);
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(10, 300, 100, 100)], *m = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 50, 100)];
  v.backgroundColor = UIColor.redColor; m.backgroundColor = UIColor.blackColor; v.maskView = m;
  [c.view addSubview:v];
  __block NSTimeInterval d = 0;
  [UIView animateWithDuration:0.7 animations:^{ d = UIView.inheritedAnimationDuration; }];
  NEAR(d, 0.7, 0.001); CHECK(UIView.inheritedAnimationDuration == 0 && v.layer.mask == m.layer);
  // A mask is outside the tree, but its views are laid out all the same.
  UIView *inner = [UIView new];
  inner.autoresizingMask = UIViewAutoresizingNone; inner.translatesAutoresizingMaskIntoConstraints = NO;
  [m addSubview:inner];
  [NSLayoutConstraint activateConstraints:@[ [inner.widthAnchor constraintEqualToAnchor:m.widthAnchor], [inner.heightAnchor constraintEqualToConstant:20], [inner.topAnchor constraintEqualToAnchor:m.topAnchor], [inner.leftAnchor constraintEqualToAnchor:m.leftAnchor] ]];
  [c.view layoutIfNeeded];
  NEAR(inner.frame.size.width, 50, 0.01); NEAR(inner.frame.size.height, 20, 0.01);
  UIPointerInteraction *p = [[UIPointerInteraction alloc] initWithDelegate:nil];
  [v addInteraction:p];
  CHECK(p.view == v && [[UIPointerRegion regionWithRect:v.bounds identifier:@"a"] isEqual:[UIPointerRegion regionWithRect:v.bounds identifier:@"a"]]);
  // A turn given through a value function
  CABasicAnimation *turn = [CABasicAnimation animationWithKeyPath:@"transform"];
  turn.valueFunction = [CAValueFunction functionWithName:kCAValueFunctionRotateZ];
  turn.fromValue = @0; turn.toValue = @(M_PI); turn.duration = 1;
  [v.layer addAnimation:turn forKey:@"turn"]; SIMHostAdvance(0.5);
  NEAR(((CALayer *)v.layer.presentationLayer).transform.m11, 0, 0.1);
  // Confetti
  CAEmitterCell *cell = [CAEmitterCell emitterCell];
  cell.contents = (__bridge id)dot.CGImage; cell.contentsScale = dot.scale; cell.birthRate = 50; cell.lifetime = 1; cell.velocity = 100; cell.emissionRange = M_PI; cell.yAcceleration = 50;
  cell.color = UIColor.greenColor.CGColor;
  CAEmitterLayer *e = [CAEmitterLayer new];
  e.emitterPosition = CGPointMake(200, 400); e.emitterCells = @[cell];
  [c.view.layer addSublayer:e];
  for (int i = 0; i < 120; i++) SIMHostAdvance(1.0 / 60);
  long (^born)(void) = ^{ return [[e valueForKey:@"simParticleCount"] longValue]; };
  CHECK(labs(born() - 50) <= 3, "%ld particles", born());
  UIImage *(^shot)(void) = ^{ return [[[UIGraphicsImageRenderer alloc] initWithBounds:c.view.bounds] imageWithActions:^(UIGraphicsImageRendererContext *x) { [c.view.layer renderInContext:x.CGContext]; }]; };
  const int px = UIScreen.mainScreen.scale;
  int (^green)(UIImage *, CGRect) = ^(UIImage *i, CGRect r) { int n = 0; for (int y = CGRectGetMinY(r); y < CGRectGetMaxY(r); y += 2) for (int x = CGRectGetMinX(r); x < CGRectGetMaxX(r); x += 2) n += PixelAt(i, x * px, y * px, 1) > 0.3 && PixelAt(i, x * px, y * px, 0) < 0.2 && PixelAt(i, x * px, y * px, 3) > 0.3; return n; };
  CHECK(green(shot(), CGRectMake(120, 320, 160, 200)) > 10);
  // By name: a cell's value, and particles that fade in over their life, between two rectangles
  cell.name = @"dust"; [e setValue:@400 forKeyPath:@"emitterCells.dust.birthRate"]; CHECK(cell.birthRate == 400);
  [cell setValue:@"point" forKey:@"particleType"]; CHECK([[cell valueForKey:@"particleType"] isEqual:@"point"]);
  id fade = [NSClassFromString(@"CAEmitterBehavior") performSelector:NSSelectorFromString(@"behaviorWithType:") withObject:@"valueOverLife"];
  [fade setValue:@"fade" forKey:@"name"]; [fade setValue:@"color.alpha" forKey:@"keyPath"]; [fade setValue:@[@0, @0] forKey:@"values"];
  cell.velocity = 0; cell.yAcceleration = 0; cell.lifetime = 0.5;
  e.emitterShape = @"rectangles";
  [e setValue:@[[NSValue valueWithCGRect:CGRectMake(20, 100, 60, 20)], [NSValue valueWithCGRect:CGRectMake(300, 600, 60, 20)]] forKey:@"emitterRects"];
  [e setValue:@[fade] forKey:@"emitterBehaviors"];
  for (int i = 0; i < 80; i++) SIMHostAdvance(1.0 / 60);
  CHECK(born() > 150 && !green(shot(), c.view.bounds));
  [e setValue:@NO forKeyPath:@"emitterBehaviors.fade.enabled"];
  SIMHostAdvance(1.0 / 60);
  UIImage *two = shot();
  CHECK(green(two, CGRectMake(10, 90, 80, 40)) > 10 && green(two, CGRectMake(290, 590, 80, 40)) > 10 && !green(two, CGRectMake(120, 300, 150, 200)));
  // Far more colors than are kept exactly: none of them has any blue, though the picture does.
  c.view.backgroundColor = UIColor.blackColor;
  cell.color = [UIColor colorWithRed:0.5 green:0.5 blue:0 alpha:1].CGColor; cell.redRange = cell.greenRange = 1; cell.birthRate = 8000;
  for (int i = 0; i < 40; i++) SIMHostAdvance(1.0 / 60);
  UIImage *many = shot(); int blue = 0, lit = 0;
  for (int y = 100; y < 120; y++) for (int x = 20; x < 80; x++) { blue += PixelAt(many, x * px, y * px, 2) > 0.1; lit += PixelAt(many, x * px, y * px, 0) > 0.3; }
  CHECK(born() > 3000 && !blue && lit > 100, "%d of %d", blue, lit);
  c.view.backgroundColor = nil; cell.color = UIColor.greenColor.CGColor; cell.redRange = cell.greenRange = 0;
  e.birthRate = 0; for (int i = 0; i < 80; i++) SIMHostAdvance(1.0 / 60);
  CHECK(!born() && !green(shot(), c.view.bounds), "%ld left", born());
  // Snow: from a line, a longitude of .pi is down
  cell.birthRate = 100; cell.lifetime = 2; cell.velocity = 200; cell.emissionLongitude = M_PI; cell.emissionRange = 0; e.birthRate = 1;
  e.emitterShape = kCAEmitterLayerLine; e.emitterPosition = CGPointMake(200, 300); e.emitterSize = CGSizeMake(200, 1);
  for (int i = 0; i < 90; i++) SIMHostAdvance(1.0 / 60);
  UIImage *snow = shot();
  CHECK(green(snow, CGRectMake(90, 400, 220, 180)) > 10 && !green(snow, CGRectMake(0, 0, 390, 290)) && !green(snow, CGRectMake(320, 290, 70, 300)));
  [e removeFromSuperlayer];
}
@interface WheelRows : NSObject <UIPickerViewDataSource, UIPickerViewDelegate>
@property(nonatomic) NSInteger told;
@end
@implementation WheelRows
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)p { return 1; }
- (NSInteger)pickerView:(UIPickerView *)p numberOfRowsInComponent:(NSInteger)c { return 20; }
- (NSString *)pickerView:(UIPickerView *)p titleForRow:(NSInteger)r forComponent:(NSInteger)c { return @(r).stringValue; }
- (void)pickerView:(UIPickerView *)p didSelectRow:(NSInteger)r inComponent:(NSInteger)c { _told = r; }
@end
// A wheel let go between two rows comes to rest quickly, and tells its value only then.
// A view that becomes a mask stops drawing itself.
static void TestFontMatrix(void) {
  UIFontDescriptor *plain = [UIFontDescriptor fontDescriptorWithName:@"Helvetica-Bold" size:20];
  CHECK(CGAffineTransformIsIdentity(plain.matrix));
  CGAffineTransform lean = CGAffineTransformMake(1, 0, 0.25, 1, 0, 0);
  UIFontDescriptor *leaning = [UIFontDescriptor fontDescriptorWithName:@"Helvetica-Bold" matrix:lean];
  CHECK(CGAffineTransformEqualToTransform(leaning.matrix, lean));
  CHECK([leaning.postscriptName isEqual:plain.postscriptName]);
  CHECK(CGAffineTransformEqualToTransform([[plain fontDescriptorWithMatrix:lean] fontDescriptorWithSize:9].matrix, lean));
}
/// Takes its sizes from the collection view after calling super, as many libraries do.
@interface LateSizes : UICollectionViewFlowLayout
@property(nonatomic) int prepared;
@end
@implementation LateSizes
- (void)prepareLayout {
  [super prepareLayout]; _prepared++;
  CGSize s = self.collectionView.bounds.size;
  self.itemSize = CGSizeMake(s.width / 2, s.height);
}
@end
static void TestSizesWhilePreparing(void) {
  UIView *root = FreshRoot();
  LateSizes *l = [LateSizes new];
  l.scrollDirection = UICollectionViewScrollDirectionHorizontal; l.itemSize = CGSizeMake(1, 1); l.minimumLineSpacing = l.minimumInteritemSpacing = 0;
  GridSource *data = [GridSource new]; data.rows = [NSMutableArray arrayWithObject:[@[ @"a", @"b", @"c", @"d" ] mutableCopy]];
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, 300, 40) collectionViewLayout:l];
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  c.dataSource = data;
  [root addSubview:c]; [root layoutIfNeeded];
  CHECK(c.visibleCells.count == 2); CHECK([c layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]].frame.origin.x == 150);
  int before = l.prepared;
  for (int k = 0; k < 5; k++) { SIMHostAdvance(1 / 60.0); [root layoutIfNeeded]; }
  CHECK(l.prepared == before);
}
@interface ChoosingView : UIView { @public int asked; NSLayoutConstraint *wide; } @end
@implementation ChoosingView
- (void)updateConstraints { [super updateConstraints]; asked++; wide.active = YES; }
@end
@interface FrameOnlyView : ChoosingView @end
@implementation FrameOnlyView
+ (BOOL)requiresConstraintBasedLayout { return YES; }
@end
@interface AsideView : UIView { @public UIEdgeInsets before; } @end
@implementation AsideView
- (UIEdgeInsets)layoutMargins { return self.frame.origin.x != 0 ? before : super.layoutMargins; }
@end
// A page whose content lies in a stack inside a stack: viewDidLayoutSubviews has to come once more when that has its size (Mantis).
@interface DeepPage : UIViewController
@property(nonatomic, strong) UIView *deep;
@property(nonatomic) CGSize heard;
@property(nonatomic) int times;
@end
@implementation DeepPage
- (void)viewDidLoad {
  [super viewDidLoad];
  self.deep = [UIView new];
  UIStackView *inner = [[UIStackView alloc] initWithArrangedSubviews:@[ self.deep ]], *outer = [[UIStackView alloc] initWithArrangedSubviews:@[ inner ]];
  inner.translatesAutoresizingMaskIntoConstraints = outer.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:outer];
  UILayoutGuide *g = self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[ [outer.topAnchor constraintEqualToAnchor:g.topAnchor], [outer.bottomAnchor constraintEqualToAnchor:g.bottomAnchor],
                                             [outer.leftAnchor constraintEqualToAnchor:g.leftAnchor], [outer.rightAnchor constraintEqualToAnchor:g.rightAnchor] ]];
}
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; self.times++; self.heard = self.deep.bounds.size; }
@end
static void TestDeepPage(void) {
  FreshRoot();
  DeepPage *p = [DeepPage new];
  p.modalPresentationStyle = UIModalPresentationFullScreen;
  [gWindow.rootViewController presentViewController:p animated:NO completion:nil];
  SIMHostAdvance(1 / 60.0);
  CHECK(p.heard.width > 300 && p.heard.height > 600);
  CHECK(p.times == 2);
  [gWindow.rootViewController dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(1 / 60.0);
}

// More buttons than fit with their full size: the pictures give way, as they resist less than the texts, and the last one stays inside (Mantis).
static void TestCrowdedCenters(void) {
  UIView *root = FreshRoot();
  UIStackView *row = [UIStackView new];
  row.distribution = UIStackViewDistributionEqualCentering;
  row.layoutMarginsRelativeArrangement = YES;
  row.layoutMargins = UIEdgeInsetsMake(0, 20, 0, 20);
  row.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:row];
  [NSLayoutConstraint activateConstraints:@[ [row.leftAnchor constraintEqualToAnchor:root.leftAnchor], [row.rightAnchor constraintEqualToAnchor:root.rightAnchor],
                                             [row.topAnchor constraintEqualToAnchor:root.topAnchor constant:300], [row.heightAnchor constraintEqualToConstant:44] ]];
  NSMutableArray<UIButton *> *all = [NSMutableArray new];
  for (int i = 0; i < 7; i++) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.translatesAutoresizingMaskIntoConstraints = NO;
    b.titleLabel.font = [UIFont systemFontOfSize:17];
    BOOL text = i == 0 || i == 6;
    if (text) [b setTitle:i ? @"Done" : @"Cancel" forState:UIControlStateNormal];
    [b setContentCompressionResistancePriority:text ? 752 : 751 forAxis:UILayoutConstraintAxisHorizontal];
    fprintf(stderr, "EMPTY %d %g\n", i, b.intrinsicContentSize.width);
    [b.widthAnchor constraintGreaterThanOrEqualToConstant:b.intrinsicContentSize.width].active = YES;
    b.contentEdgeInsets = UIEdgeInsetsMake(4, 10, 4, 10);
    if (!text) [b setImage:[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(31, 24)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [c fillRect:CGRectMake(0, 0, 31, 24)]; }] forState:UIControlStateNormal];
    [row addArrangedSubview:b];
    [all addObject:b];
    if (i == 4) b.hidden = YES;
  }
  SIMHostAdvance(1 / 60.0);
  all[4].hidden = NO;
  SIMHostAdvance(1 / 60.0);
  for (UIButton *b in all) fprintf(stderr, "AT %s\n", NSStringFromCGRect(b.frame).UTF8String);
  CHECK(fabs(CGRectGetMaxX(all[6].frame) - 373) < 0.5);
  CHECK(all[0].frame.size.width > 70 && all[1].frame.size.width < 51);
}

// Right after reloadData the old rows and headers are still there, until the next layout.
static NSMutableString *gSaid;
@interface ToldCell : UITableViewCell
@end
@implementation ToldCell
- (void)prepareForReuse { [super prepareForReuse]; [gSaid appendString:self.superview ? @"in " : @"out "]; }
@end
@interface ToldPage : UIViewController
@end
@implementation ToldPage
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; [gSaid appendString:self.view.window ? @"will " : @"will-alone "]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [gSaid appendString:@"did "]; }
@end
// Hiding a window or taking its scene says nothing to its page. Letting go of it does.
static void TestReleasedWindows(void) {
  for (int way = 0; way < 4; way++) {
    gSaid = [NSMutableString new];
    __weak UIViewController *page;
    @autoreleasepool {
      UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
      ToldPage *p = [ToldPage new]; page = p;
      w.rootViewController = p; w.hidden = NO;
      SIMHostAdvance(0.1);
      if (way == 1) w.hidden = YES;
      if (way == 2) w.windowScene = nil;
      if (way == 3) w.rootViewController = nil;
      CHECK([gSaid isEqual:way == 3 ? @"will " : @""]);
    }
    if (way == 3) SIMHostAdvance(0.1);
    CHECK([gSaid isEqual:way == 3 ? @"will did " : @"will-alone did "]);
    CHECK(!page);
  }
  gSaid = nil;
  SIMHostAdvance(0.1);
}
// A window whose field has the keyboard goes away when its app lets go of it.
static void TestReleasedFields(void) {
  for (int way = 0; way < 4; way++) {
    __weak UIWindow *gone; __weak UITextField *field;
    gSaid = [NSMutableString new];
    @autoreleasepool {
      UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds]; gone = w;
      w.rootViewController = [ToldPage new]; w.hidden = NO;
      UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 200, 300, 40)]; field = f;
      [w.rootViewController.view addSubview:f];
      if (way == 1) { SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(60, 220)); SIMHostAdvance(0.05); SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(60, 220)); }
      else [f becomeFirstResponder];
      SIMHostAdvance(0.6);
      CHECK(f.isFirstResponder);
      if (way == 2) { [w endEditing:YES]; SIMHostAdvance(0.6); }
      // Another window becomes the key one while the field has the keyboard, as when a form over the app closes.
      if (way == 3) { UIWindow *before = UIApplication.sharedApplication.keyWindow; [w makeKeyWindow]; SIMHostAdvance(0.1); [before makeKeyWindow]; }
      w.windowScene = nil;
    }
    SIMHostAdvance(0.6);
    if (gone || field) fprintf(stderr, "way %d: window %d field %d\n", way, gone != nil, field != nil);
    CHECK(!gone && !field && [gSaid isEqual:@"will-alone did "]);
  }
  gSaid = nil;
}
@interface ReloadSource : NSObject <UITableViewDataSource, UITableViewDelegate, UICollectionViewDataSource>
@end
@implementation ReloadSource
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 3; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { return [t dequeueReusableCellWithIdentifier:@"c" forIndexPath:p]; }
- (UIView *)tableView:(UITableView *)t viewForHeaderInSection:(NSInteger)s { return [t dequeueReusableHeaderFooterViewWithIdentifier:@"h"]; }
- (CGFloat)tableView:(UITableView *)t heightForHeaderInSection:(NSInteger)s { return 30; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 3; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p { return [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p]; }
@end
static NSArray<UIView *> *Kind(UIView *v, Class k) { NSMutableArray *a = [NSMutableArray new]; for (UIView *s in v.subviews) if ([s isKindOfClass:k]) [a addObject:s]; return a; }
static void TestReloadKeepsViews(void) {
  UIView *root = FreshRoot();
  ReloadSource *source = [ReloadSource new];
  UITableView *t = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, 300, 300) style:UITableViewStylePlain];
  [t registerClass:[ToldCell class] forCellReuseIdentifier:@"c"];
  [t registerClass:[UITableViewHeaderFooterView class] forHeaderFooterViewReuseIdentifier:@"h"];
  t.dataSource = source; t.delegate = source;
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 420, 300, 300) collectionViewLayout:[UICollectionViewFlowLayout new]];
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  c.dataSource = source;
  [root addSubview:t]; [root addSubview:c]; SIMHostAdvance(0.1);
  NSSet *rows = [NSSet setWithArray:Kind(t, [UITableViewCell class])], *items = [NSSet setWithArray:Kind(c, [UICollectionViewCell class])];
  UIView *header = Kind(t, [UITableViewHeaderFooterView class]).firstObject;
  CHECK(rows.count == 3 && items.count == 3 && header);
  gSaid = [NSMutableString new];
  [t reloadData]; [c reloadData];
  CHECK([[NSSet setWithArray:Kind(t, [UITableViewCell class])] isEqual:rows] && header.superview == t);
  CHECK([[NSSet setWithArray:Kind(c, [UICollectionViewCell class])] isEqual:items]);
  CHECK(!gSaid.length && t.visibleCells.count == 3 && [gSaid isEqual:@"in in in "] && c.visibleCells.count == 0);
  SIMHostAdvance(0.1);
  CHECK([[NSSet setWithArray:Kind(t, [UITableViewCell class])] isEqual:rows] && Kind(t, [UITableViewCell class]).count == 3);
  CHECK(Kind(t, [UITableViewHeaderFooterView class]).count == 1 && Kind(c, [UICollectionViewCell class]).count == 3);
  t.dataSource = nil; SIMHostAdvance(0.1);
  CHECK(Kind(t, [UITableViewCell class]).count == 0);
  FreshRoot();
}

// A photo cropper's cover: a view of 1000 points with a hole of 4 points, scaled until the hole fits the crop (Mantis).
static void TestScaledHole(NSString *dir) {
  for (int kind = 0; kind < 6; kind++) {  // a blur with a mask view, a plain view with one, and a shape layer
    UIView *root = FreshRoot();
    root.backgroundColor = UIColor.greenColor;
    UIView *v = kind == 0 || kind > 2 ? [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]] : [UIView new];
    if (kind == 1) v.backgroundColor = [UIColor colorWithWhite:0.95 alpha:0.98];
    v.frame = CGRectMake(196.5 - 500, 426 - 500, 1000, 1000);
    CAShapeLayer *m = [CAShapeLayer layer];
    UIBezierPath *path = [UIBezierPath bezierPathWithRect:v.bounds];
    [path appendPath:[UIBezierPath bezierPathWithRect:CGRectMake(498, 498, 4, 4)]];
    path.usesEvenOddFillRule = YES;
    m.path = path.CGPath; m.fillRule = kCAFillRuleEvenOdd; m.fillColor = UIColor.blackColor.CGColor; m.opacity = kind == 2 ? 0.5 : 0.98;
    if (kind == 2) [v.layer addSublayer:m];
    else if (kind != 3) {
      UIView *mask = [[UIView alloc] initWithFrame:v.bounds];
      mask.clipsToBounds = YES;
      [mask.layer addSublayer:m];
      v.maskView = mask;
    }
    [root addSubview:v];
    v.transform = kind == 4 ? CGAffineTransformIdentity : kind == 5 ? CGAffineTransformMakeScale(10, 10) : CGAffineTransformMakeScale(75, 100);
    CFTimeInterval t = CACurrentMediaTime();
    SIMHostAdvance(1 / 60.0);
    SIMHostWritePNG([dir stringByAppendingPathComponent:[NSString stringWithFormat:@"hole-%d.png", kind]]);
    fprintf(stderr, "HOLE %d %.0f ms\n", kind, (CACurrentMediaTime() - t) * 1000);
  }
}

// Where an app's own views and buttons stand in bars, measured on an iPhone 16 with iOS 18.0.
static UIBarButtonItem *Own(CGFloat w, CGFloat h) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
  return [[UIBarButtonItem alloc] initWithCustomView:v];
}
// Over a page of medium brightness the status bar starts as the device's look asks, and then goes only by clear changes. Measured on iOS 27.2.
static void TestFirstBarLook(void) {
  enum { W = 100, H = 62 };
  static uint8_t page[W * H * 4];
  int (^look)(int, int) = ^(int gray, int was) { memset(page, gray, sizeof page); return sim_status_bar_wants_light(page, W * 4, 1, W, H, 27, was); };
  CHECK(look(128, -1) == SIM_BAR_DARK && look(128, -2) == SIM_BAR_LIGHT && look(145, -2) == SIM_BAR_LIGHT);
  CHECK(look(77, -1) == SIM_BAR_LIGHT && look(204, -2) == SIM_BAR_DARK);
}
// On an iPhone 17 with iOS 27.2 they are on glass.
static void TestSegmentsInBar(void) {
  UIViewController *vc = [UIViewController new];
  UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:@[ @"Income", @"Spending" ]], *wide = [[UISegmentedControl alloc] initWithItems:@[ @"All", @"New" ]];
  s.selectedSegmentIndex = 0;
  wide.frame = CGRectMake(0, 0, 240, 32);
  vc.navigationItem.titleView = s;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:vc];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
  w.rootViewController = n;
  [w makeKeyAndVisible];
  [w layoutIfNeeded];
  CGRect r = [s convertRect:s.bounds toView:n.navigationBar];
  CHECK(r.size.height == 48 && fabs(CGRectGetMidX(r) - 201) < 0.5 && fabs(CGRectGetMidY(r) - 22) < 0.5);
  vc.navigationItem.titleView = wide;
  [w layoutIfNeeded];
  CHECK(wide.bounds.size.height == 48 && wide.bounds.size.width == 240);
  w.hidden = YES;
}
// SwiftUI's bars veil a scroll view inside a UIKit view, and the navigation bar leaves that to them.
@protocol VeiledBars - (void)simVeilBars:(NSValue *)bars; @end
static void TestVeilsOfSwiftUIBars(void) {
  UIViewController *vc = [UIViewController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:vc];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
  w.rootViewController = n;
  [w makeKeyAndVisible];
  UIView *holder = [[UIView alloc] initWithFrame:vc.view.bounds], *between = [[UIView alloc] initWithFrame:vc.view.bounds];
  UIScrollView *s = [[UIScrollView alloc] initWithFrame:vc.view.bounds];
  s.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  s.contentInset = UIEdgeInsetsMake(160, 0, 100, 0);
  [vc.view addSubview:holder]; [holder addSubview:between]; [between addSubview:s];
  [vc setContentScrollView:s];
  [(id<VeiledBars>)holder simVeilBars:[NSValue valueWithUIEdgeInsets:UIEdgeInsetsMake(160, 44, 100, 0)]];
  s.contentSize = CGSizeMake(402, 2000);
  s.contentOffset = CGPointMake(0, -160);
  [w layoutIfNeeded];
  NSArray<UIView *> *(^veils)(void) = ^{ return [holder.subviews filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(UIView *v, NSDictionary *b) { return v != between && !v.hidden; }]]; };
  // At the top nothing lies under the bar there, but under the one at the bottom.
  CHECK(veils().count == 1 && CGRectEqualToRect(veils().firstObject.frame, CGRectMake(0, 774, 402, 100)));
  s.contentOffset = CGPointMake(0, 0);
  CHECK(veils().count == 2 && ![[n.navigationBar valueForKey:@"simShowsBackground"] boolValue]);
  s.contentOffset = CGPointMake(0, 2000 - 774);
  CHECK(veils().count == 1 && CGRectEqualToRect(veils().firstObject.frame, CGRectMake(0, 0, 402, 160)));
  // Measured on iOS 27.2: one that only counts for the top has no veil at the bottom, unless its style is hard.
  [vc setContentScrollView:nil forEdge:NSDirectionalRectEdgeBottom];
  s.contentOffset = CGPointMake(0, 0);
  CHECK(veils().count == 1);
  s.bottomEdgeEffect.style = UIScrollEdgeEffectStyle.hardStyle;
  s.contentOffset = CGPointMake(0, 1);
  CHECK(veils().count == 2);
  // A large title is whole while the bar's room is in sight, and goes with the content from there.
  n.navigationBar.prefersLargeTitles = YES;
  CGFloat (^height)(void) = ^{ [w layoutIfNeeded]; return n.navigationBar.bounds.size.height; };
  CGFloat top = n.navigationBar.frame.origin.y;
  s.contentOffset = CGPointMake(0, -(top + 54 + 52 + 44));
  CHECK(height() == 106);
  s.contentOffset = CGPointMake(0, -(top + 54 + 20 + 44));
  CHECK(height() == 74);
  n.navigationBar.prefersLargeTitles = NO;
  [(id<VeiledBars>)holder simVeilBars:[NSValue valueWithUIEdgeInsets:UIEdgeInsetsZero]];
  s.contentOffset = CGPointMake(0, 20);
  CHECK(veils().count == 0 && [[n.navigationBar valueForKey:@"simShowsBackground"] boolValue]);
  w.hidden = YES;
}
static void TestOwnViewsOnGlass(void) {
  UIViewController *vc = [UIViewController new];
  vc.title = @"Title";
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:vc];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
  w.rootViewController = n;
  [w makeKeyAndVisible];
  CGRect (^at)(UIBarButtonItem *) = ^(UIBarButtonItem *i) { [w layoutIfNeeded]; return [i.customView convertRect:i.customView.bounds toView:n.navigationBar]; };
  BOOL (^is)(CGRect, CGFloat, CGFloat, CGFloat, CGFloat) = ^BOOL(CGRect r, CGFloat x, CGFloat y, CGFloat wide, CGFloat high) {
    BOOL same = fabs(r.origin.x - x) < 0.5 && fabs(r.origin.y - y) < 0.5 && fabs(r.size.width - wide) < 0.5 && fabs(r.size.height - high) < 0.5;
    if (!same) printf("%g %g %g %g, not %g %g %g %g\n", r.origin.x, r.origin.y, r.size.width, r.size.height, x, y, wide, high);
    return same;
  };
  UIBarButtonItem *a = Own(30, 30), *b = Own(40, 30), *c = Own(30, 30), *d = Own(40, 30);
  vc.navigationItem.leftBarButtonItems = @[ a ]; vc.navigationItem.rightBarButtonItems = @[ c ];
  CHECK(is(at(a), 23, 7, 30, 30) && is(at(c), 349, 7, 30, 30));
  vc.navigationItem.leftBarButtonItems = @[ a, b ]; vc.navigationItem.rightBarButtonItems = @[ c, d ];
  CHECK(is(at(a), 23, 7, 30, 30) && is(at(b), 72, 7, 40, 30) && is(at(c), 349, 7, 30, 30) && is(at(d), 290, 7, 40, 30));
  UIBarButtonItem *tall = Own(100, 60), *text = [[UIBarButtonItem alloc] initWithTitle:@"Edit" style:UIBarButtonItemStylePlain target:nil action:nil];
  vc.navigationItem.leftBarButtonItems = @[ tall ]; vc.navigationItem.rightBarButtonItems = nil;
  CHECK(is(at(tall), 20, 4, 100, 36));
  vc.navigationItem.leftBarButtonItems = @[ text, a ];
  CHECK(is(at(a), 97.33, 7, 30, 30));
  // One with constraints can change its size while it is there.
  UILabel *label = [UILabel new]; label.text = @"Ten"; label.translatesAutoresizingMaskIntoConstraints = NO;
  vc.navigationItem.leftBarButtonItems = @[ [[UIBarButtonItem alloc] initWithCustomView:label] ];
  [w layoutIfNeeded];
  label.text = @"Ten thousand";
  [w layoutIfNeeded];
  CHECK(fabs(label.bounds.size.width - label.intrinsicContentSize.width) < 0.5 && fabs(label.superview.bounds.size.width - label.bounds.size.width - 8) < 0.5, "%g", label.bounds.size.width);
  vc.navigationItem.leftBarButtonItems = @[ a ];
  vc.navigationItem.titleView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 60)];
  [w layoutIfNeeded];
  CHECK(is([vc.navigationItem.titleView convertRect:vc.navigationItem.titleView.bounds toView:n.navigationBar], 72, -8, 314, 60));
  w.hidden = YES;
}
static void TestOwnViewsInBars(void) {
  if (SIMSystemVersion() != 18) return;
  UIViewController *vc = [UIViewController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:vc];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  w.rootViewController = n;
  [w makeKeyAndVisible];
  UIBarButtonItem *a = Own(30, 30), *b = Own(40, 30), *c = Own(30, 30), *d = Own(40, 30);
  vc.navigationItem.leftBarButtonItems = @[ a, b ];
  vc.navigationItem.rightBarButtonItems = @[ c, d ];
  [w layoutIfNeeded];
  CGFloat (^x)(UIBarButtonItem *) = ^(UIBarButtonItem *i) { return [i.customView convertRect:i.customView.bounds toView:w].origin.x; };
  CHECK(fabs(x(a) - 16) < 0.5 && fabs(x(b) - 54) < 0.5);
  CHECK(fabs(x(c) - 347) < 0.5 && fabs(x(d) - 299) < 0.5);
  UIBarButtonItem *tall = Own(100, 60);
  vc.navigationItem.leftBarButtonItems = @[ tall ];
  [w layoutIfNeeded];
  CHECK(fabs(tall.customView.bounds.size.height - 44) < 0.5);
  UIView *title = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 60)];
  vc.navigationItem.titleView = title;
  for (int i = 0; i < 2; i++) {
    [n.navigationBar setNeedsLayout];
    [w layoutIfNeeded];
    CHECK(fabs(title.bounds.size.height - 44) < 0.5 && fabs([title convertRect:title.bounds toView:n.navigationBar].origin.y) < 0.5, @"%@", NSStringFromCGRect(title.frame));
  }
  vc.navigationItem.titleView = nil;
  UIBarButtonItem *e = Own(30, 30), *f = Own(40, 30), *g = Own(30, 30);
  UIBarButtonItem *space = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
  n.toolbarHidden = NO;
  vc.toolbarItems = @[ e, f, space, g ];
  [w layoutIfNeeded];
  CHECK(fabs(x(e) - 16) < 0.5 && fabs(x(f) - 46) < 0.5 && fabs(x(g) - 347) < 0.5);
  w.hidden = YES;
}

static void TestAskedForConstraints(void) {
  UIView *root = FreshRoot();
  // A view chooses its constraints where UIKit asks for them, without asking to be asked.
  ChoosingView *v = [ChoosingView new];
  UIView *in = [UIView new];
  in.translatesAutoresizingMaskIntoConstraints = v.translatesAutoresizingMaskIntoConstraints = NO;
  [v addSubview:in]; [root addSubview:v];
  v->wide = [in.widthAnchor constraintEqualToConstant:70];
  [NSLayoutConstraint activateConstraints:@[ [v.topAnchor constraintEqualToAnchor:root.topAnchor], [v.leftAnchor constraintEqualToAnchor:root.leftAnchor], [in.leftAnchor constraintEqualToAnchor:v.leftAnchor], [in.topAnchor constraintEqualToAnchor:v.topAnchor], [in.heightAnchor constraintEqualToConstant:20] ]];
  [root layoutIfNeeded];
  CHECK(v->asked == 1 && in.frame.size.width == 70, "%d, %g wide", v->asked, in.frame.size.width);
  [v setNeedsLayout]; [root layoutIfNeeded];
  CHECK(v->asked == 1, "%d", v->asked);
  FrameOnlyView *f = [[FrameOnlyView alloc] initWithFrame:CGRectMake(0, 100, 50, 50)];
  [root addSubview:f]; [root layoutIfNeeded];
  CHECK(f->asked == 1, "%d", f->asked);
  // A row that moves aside keeps the margins it gives, and what is in it stays where it is.
  root.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);
  AsideView *row = [[AsideView alloc] initWithFrame:CGRectMake(0, 200, root.bounds.size.width, 44)];
  UIView *content = [[UIView alloc] initWithFrame:row.bounds], *text = [UIView new];
  row.preservesSuperviewLayoutMargins = content.preservesSuperviewLayoutMargins = YES;
  text.translatesAutoresizingMaskIntoConstraints = NO;
  [row addSubview:content]; [content addSubview:text]; [root addSubview:row];
  [NSLayoutConstraint activateConstraints:@[ [text.leftAnchor constraintEqualToAnchor:content.layoutMarginsGuide.leftAnchor], [text.rightAnchor constraintEqualToAnchor:content.layoutMarginsGuide.rightAnchor], [text.topAnchor constraintEqualToAnchor:content.topAnchor], [text.heightAnchor constraintEqualToConstant:20] ]];
  [root layoutIfNeeded];
  const CGRect at = text.frame; row->before = row.layoutMargins;
  row.frame = CGRectOffset(row.frame, -200, 0); [root layoutIfNeeded];
  CHECK(at.origin.x == 16 && CGRectEqualToRect(text.frame, at), "%s, was %s", NSStringFromCGRect(text.frame).UTF8String, NSStringFromCGRect(at).UTF8String);
}
static void TestLabelValuesByKey(void) {
  UILabel *a = [UILabel new], *b = [UILabel new];
  a.font = [UIFont systemFontOfSize:20]; a.minimumScaleFactor = 0.5; a.numberOfLines = 3;
  for (NSString *k in @[ @"baselineAdjustment", @"enabled", @"highlighted", @"highlightedTextColor", @"minimumFontSize", @"shadowOffset", @"textAlignment", @"userInteractionEnabled", @"adjustsFontSizeToFitWidth", @"lineBreakMode", @"numberOfLines", @"contentMode" ])
    [b setValue:[a valueForKey:k] forKey:k];
  NEAR([[a valueForKey:@"minimumFontSize"] doubleValue], 10, 0.01);
  CHECK(b.numberOfLines == 3 && b.minimumScaleFactor > 0.5);
}
static void TestKeptPaths(void) {
  @autoreleasepool {
    CAShapeLayer *l = [CAShapeLayer layer];
    CGPathRef p; CGColorRef c;
    { p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 30, 30) cornerRadius:15].CGPath; c = [UIColor colorWithRed:0.1 green:0.2 blue:0.3 alpha:1].CGColor; }
    for (int k = 0; k < 20; k++) (void)[UIBezierPath bezierPathWithRect:CGRectMake(0, 0, k, k)];
    l.path = p; l.fillColor = c;
    CHECK(CGPathGetBoundingBox(l.path).size.width == 30); CHECK(CGColorGetComponents(l.fillColor)[2] > 0.29);
    UIBezierPath *b = [UIBezierPath bezierPathWithRect:CGRectMake(0, 0, 10, 10)];
    CGPathRef was = b.CGPath; [b addLineToPoint:CGPointMake(50, 50)];
    CHECK(CGPathGetBoundingBox(was).size.width == 10);
  }
}
// Eureka's picker rows: the cell has an empty text label, and a picker held by constraints that decides the height.
static void TestOwnViewsBesideLabels(void) {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
  UIPickerView *p = [UIPickerView new];
  p.translatesAutoresizingMaskIntoConstraints = NO;
  [c.contentView addSubview:p];
  for (NSString *f in (@[ @"V:|-0-[p]-0-|", @"H:|-0-[p]-0-|" ])) [c.contentView addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:f options:0 metrics:nil views:@{@"p" : p}]];
  c.textLabel.text = nil; c.detailTextLabel.text = nil;
  CGFloat h = [c simHeightForWidth:393];
  CHECK(h >= 216 && h < 218, "%f", h);
  c.textLabel.text = @"Year";  // text makes the row no lower
  CHECK([c simHeightForWidth:393] == h, "%f", [c simHeightForWidth:393]);
  UITableViewCell *plain = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  plain.textLabel.text = @"Year";
  [plain.contentView addSubview:[UIView new]];
  CHECK([plain simHeightForWidth:393] < 45, "%f", [plain simHeightForWidth:393]);
}
// Eureka's selector adds its buttons when its view has loaded.
@interface LateAlert : UIAlertController
@end
@implementation LateAlert
- (void)viewDidLoad {
  [super viewDidLoad];
  [self addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
  for (NSString *t in (@[ @"One", @"Two" ])) [self addAction:[UIAlertAction actionWithTitle:t style:UIAlertActionStyleDefault handler:nil]];
}
@end
static NSArray<UIControl *> *ButtonsIn(UIView *v) {
  NSMutableArray *a = [NSMutableArray new];
  for (UIView *x in v.subviews) { if ([x isKindOfClass:[UIControl class]] && ![x isKindOfClass:[UITextField class]]) [a addObject:x]; [a addObjectsFromArray:ButtonsIn(x)]; }
  return a;
}
// A field that sets its border and its views' modes in each layout comes to rest.
@interface RestlessField : UITextField { @public int _count; }
@end
@implementation RestlessField
- (void)layoutSubviews {
  [super layoutSubviews]; _count++;
  self.borderStyle = UITextBorderStyleNone; self.leftViewMode = UITextFieldViewModeAlways; self.clearButtonMode = UITextFieldViewModeNever;
  CALayer *l = [CALayer layer]; l.name = @"line"; l.frame = self.bounds;
  for (CALayer *o in [self.layer.sublayers copy]) if ([o.name isEqual:@"line"]) [o removeFromSuperlayer];
  [self.layer insertSublayer:l atIndex:0];
}
@end
@interface RestlessView : UIView { @public int _count; }
@end
@implementation RestlessView
- (void)layoutSubviews { [super layoutSubviews]; _count++; [self setNeedsLayout]; }
@end
static void TestRestlessLayout(void) {
  UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 300)];
  RestlessField *f = [[RestlessField alloc] initWithFrame:CGRectMake(0, 0, 200, 40)];
  [page addSubview:f]; [page layoutIfNeeded];
  CHECK(f->_count <= 3, "%d", f->_count);
  RestlessView *v = [[RestlessView alloc] initWithFrame:CGRectMake(0, 50, 200, 40)];
  [page addSubview:v]; [page layoutIfNeeded];
  CHECK(v->_count <= 100, "%d", v->_count);
}
// setValue(bar, forKey: "tabBar"), before and after the page is open.
@interface StopPage : UIViewController @end
static int gStops;
@implementation StopPage
- (void)stopHere:(UIBarButtonItem *)i { CHECK([i isKindOfClass:[UIBarButtonItem class]]); gStops++; }
@end
// A bar button without a target, in a bar that the page places itself
static void TestBarButtonWithoutTarget(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  StopPage *p = [StopPage new]; w.rootViewController = p; [w makeKeyAndVisible];
  UINavigationBar *bar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 60, 393, 44)];
  UINavigationItem *item = [[UINavigationItem alloc] initWithTitle:@"Own"];
  item.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Halt" style:UIBarButtonItemStylePlain target:nil action:@selector(stopHere:)];
  bar.items = @[ item ]; [p.view addSubview:bar]; SIMHostAdvance(0.1);
  SIMHostTap(Center(@"Halt")); SIMHostAdvance(0.3);
  CHECK(gStops == 1);
  w.hidden = YES;
}
// The glass around one wide symbol is 12 points wider than it, and a circle around others. Measured on iOS 27.2.
static void TestWideSymbolInBar(void) {
  if (SIMSystemVersion() != 27) return;
  UIViewController *vc = [UIViewController new];
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc]; [w makeKeyAndVisible];
  UIBarButtonItem *(^symbol)(NSString *) = ^(NSString *name) { return [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:name] style:UIBarButtonItemStylePlain target:nil action:nil]; };
  UIBarButtonItem *people = symbol(@"person.3.fill"), *star = symbol(@"star");
  vc.navigationItem.leftBarButtonItem = people; vc.navigationItem.rightBarButtonItem = star;
  [w layoutIfNeeded];
  UIView *(^shown)(UIBarButtonItem *) = ^(UIBarButtonItem *i) { return (UIView *)[i valueForKey:@"view"]; };
  CHECK(fabs(shown(people).bounds.size.width - 58) < 1 && shown(star).bounds.size.width == 44, @"%@ %@", shown(people), shown(star));
  w.hidden = YES;
}
// An app that hides the bar itself gets its room too.
@interface CountingLayout : UICollectionViewFlowLayout
@property(nonatomic) NSInteger asked;
@end
@implementation CountingLayout
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b { _asked++; [self.collectionView numberOfSections]; return NO; }
@end
// Apps swap a class's dealloc with one that logs. Were it only inherited, NSObject's would be swapped, for every object.
static void TestOwnDealloc(void) {
  SEL d = sel_registerName("dealloc");
  for (Class c in @[ UIResponder.class, UIView.class, UIViewController.class, UINavigationController.class, UIWindow.class, UIControl.class, UIButton.class, UILabel.class, UIImageView.class, UIScrollView.class, UITableView.class, UICollectionView.class, UITextField.class, UITextView.class, UITableViewCell.class, UIGestureRecognizer.class ])
    CHECK(class_getInstanceMethod(c, d) != class_getInstanceMethod(class_getSuperclass(c), d), "%s", class_getName(c));
  UIImageView *v = [UIImageView new];
  CHECK(v.coordinateSpace == v && [v conformsToProtocol:@protocol(UIFocusItemContainer)]);
  UIViewController *p = [UIViewController new];
  p.restorationClass = (Class)UIViewController.class;
  CHECK((id)p.restorationClass == UIViewController.class);
}
static void TestBarRegions(void) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 200)];
  UIViewLayoutRegion *low = [UIViewLayoutRegion layoutRegionForBarOnEdge:UIRectEdgeBottom extent:50], *first = [UIViewLayoutRegion layoutRegionForBarOnDirectionalEdge:NSDirectionalRectEdgeLeading extent:30];
  UIEdgeInsets a = [v edgeInsetsForLayoutRegion:low], b = [v edgeInsetsForLayoutRegion:first];
  CHECK(a.top == 150 && a.left == 0 && a.bottom == 0 && a.right == 0);
  CHECK(b.left == 0 && b.right == 270 && b.top == 0 && b.bottom == 0);
  v.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
  b = [v edgeInsetsForLayoutRegion:first];
  CHECK(b.left == 270 && b.right == 0);
  UILayoutGuide *g = [v layoutGuideForLayoutRegion:low];
  [v layoutIfNeeded];
  CHECK(CGRectEqualToRect(g.layoutFrame, CGRectMake(0, 150, 300, 50)));
  CHECK(g == [v layoutGuideForLayoutRegion:[UIViewLayoutRegion layoutRegionForBarOnEdge:UIRectEdgeBottom extent:50]]);
}
static void TestDynamicRangeNames(void) {
  UITraitCollection *high = [UITraitCollection traitCollectionWithImageDynamicRange:UIImageDynamicRangeHigh];
  CHECK(high.imageDynamicRange == UIImageDynamicRangeHigh && UIScreen.mainScreen.traitCollection.imageDynamicRange == UIImageDynamicRangeStandard);
  CHECK(![UIGraphicsImageRendererFormat formatForTraitCollection:high].supportsHighDynamicRange);
  CHECK([UIGraphicsImageRendererFormat formatForTraitCollection:[UITraitCollection traitCollectionWithDisplayScale:1]].scale == 1);
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB(); CHECK(CGColorSpaceSupportsOutput(s)); CGColorSpaceRelease(s);
}
static void TestInsetBeforeFirstLayout(void) {
  CountingLayout *l = [CountingLayout new];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 200, 200) collectionViewLayout:l];
  v.contentInset = UIEdgeInsetsMake(0, 12, 6, 12);
  CHECK(l.asked == 0);
  [v layoutIfNeeded];
  v.contentInset = UIEdgeInsetsMake(5, 20, 6, 12);
  CHECK(l.asked > 0);
}
@interface TurnedCells : NSObject <UICollectionViewDataSource>
@end
@implementation TurnedCells
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return 2; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *c = [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  if (p.item == 0) c.transform = CGAffineTransformMakeScale(-1, 1);
  return c;
}
@end
static void TestTurnedCells(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:w.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
  TurnedCells *cells = [TurnedCells new];
  [v registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  v.dataSource = cells; [w addSubview:v]; w.hidden = NO;
  for (int i = 0; i < 2; i++) {
    [v layoutIfNeeded];
    CHECK([v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].transform.a == -1 && [v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]].transform.a == 1);
    [v reloadData];
  }
  w.hidden = YES;
}
static void TestBarHiddenByApp(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIViewController *a = [UIViewController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  w.rootViewController = n; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
  CGFloat with = a.view.safeAreaInsets.top, screen = w.safeAreaInsets.top;
  n.navigationBar.hidden = YES; SIMHostAdvance(0.1);
  CHECK(with > screen + 30 && a.view.safeAreaInsets.top == screen && !n.navigationBarHidden, "%g %g %g", with, screen, a.view.safeAreaInsets.top);
  n.navigationBar.hidden = NO; SIMHostAdvance(0.1);
  CHECK(a.view.safeAreaInsets.top == with);
  [n setNavigationBarHidden:YES animated:YES]; SIMHostAdvance(0.5); CHECK(a.view.safeAreaInsets.top == screen && n.navigationBar.hidden);
  [n setNavigationBarHidden:NO animated:YES]; SIMHostAdvance(0.5); CHECK(a.view.safeAreaInsets.top == with && !n.navigationBar.hidden);
  w.hidden = YES;
}
static void TestOwnBars(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UITabBarController *tabs = [UITabBarController new];
  UIViewController *a = [UIViewController new], *b = [UIViewController new];
  a.title = @"One"; b.title = @"Two";
  UITabBar *early = [UITabBar new], *late = [UITabBar new];
  [tabs setValue:early forKey:@"tabBar"];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  tabs.viewControllers = @[ n, b ];
  w.rootViewController = tabs; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
  CHECK(tabs.tabBar == early && early.window && early.items.count == 2);
  [tabs setValue:late forKey:@"tabBar"]; SIMHostAdvance(0.1);
  CHECK(!early.window && late.window && late.items.count == 2 && late.selectedItem == n.tabBarItem && CGRectEqualToRect(early.frame, late.frame));
  SIMHostTap(Center(@"Two")); SIMHostAdvance(0.1);
  CHECK(tabs.selectedIndex == 1);
  tabs.selectedIndex = 0;
  UINavigationBar *bar = [UINavigationBar new];
  [n setValue:bar forKey:@"navigationBar"]; SIMHostAdvance(0.1);
  CHECK(bar.window && bar.topItem == a.navigationItem && bar.frame.size.height > 40);
  [n pushViewController:[UIViewController new] animated:NO]; SIMHostAdvance(0.1);
  CHECK(bar.items.count == 2);
}
static void TestLateAlertActions(void) {
  for (int style = 0; style < 2; style++) {
    LateAlert *c = [LateAlert alertControllerWithTitle:@"Pick" message:nil preferredStyle:style];
    [c.view setNeedsLayout]; [c.view layoutIfNeeded];
    NSArray<UIControl *> *b = ButtonsIn(c.view);
    BOOL tall = YES;
    for (UIControl *x in b) tall = tall && x.bounds.size.height >= 44;
    CHECK(b.count == 3 && tall, "style %d: %lu buttons", style, (unsigned long)b.count);
    [c addAction:[UIAlertAction actionWithTitle:@"Three" style:UIAlertActionStyleDefault handler:nil]];
    CHECK(ButtonsIn(c.view).count == 4, "style %d: %lu", style, (unsigned long)ButtonsIn(c.view).count);
  }
}
// Context-Menu.iOS moves the anchor of an icon in a reused row, and constraints put the icon back.
@interface AnchorRows : NSObject <UITableViewDataSource>
@end
@implementation AnchorRows
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 3; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"a"];
  UIView *icon = [c.contentView viewWithTag:7];
  if (!c) {
    c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"a"];
    icon = [UIView new]; icon.tag = 7; icon.translatesAutoresizingMaskIntoConstraints = NO;
    [c.contentView addSubview:icon];
    for (NSString *f in (@[ @"V:|[i]|", @"H:|[i]|" ])) [c.contentView addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:f options:0 metrics:nil views:@{@"i" : icon}]];
  }
  icon.layer.anchorPoint = CGPointMake(0.5, 0.5);
  return c;
}
@end
static void TestAnchorsInReusedRows(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  UITableView *t = [[UITableView alloc] initWithFrame:w.bounds style:UITableViewStylePlain];
  AnchorRows *rows = [AnchorRows new];
  t.rowHeight = 60; t.dataSource = rows;
  [w addSubview:t]; w.hidden = NO;
  [t layoutIfNeeded];
  for (UITableViewCell *c in t.visibleCells) [c.contentView viewWithTag:7].layer.anchorPoint = CGPointMake(0.5, 0);
  [t reloadData]; [t layoutIfNeeded];
  CHECK(t.visibleCells.count == 3, "%lu", (unsigned long)t.visibleCells.count);
  for (UITableViewCell *c in t.visibleCells) { CGRect f = [c.contentView viewWithTag:7].frame; CHECK(fabs(f.origin.y) < 0.01 && f.size.height > 50, "%s", NSStringFromCGRect(f).UTF8String); }
  // And when the anchor was moved together with the position, as the library does
  for (UITableViewCell *c in t.visibleCells) { CALayer *l = [c.contentView viewWithTag:7].layer; CGRect f = l.frame; l.anchorPoint = CGPointMake(0.5, 0); l.position = CGPointMake(CGRectGetMidX(f), f.origin.y); }
  [t reloadData]; [t layoutIfNeeded];
  for (UITableViewCell *c in t.visibleCells) { CGRect f = [c.contentView viewWithTag:7].frame; CHECK(fabs(f.origin.y) < 0.01 && f.size.height > 50, "moved: %s", NSStringFromCGRect(f).UTF8String); }
  w.hidden = YES;
}
static void TestMaskLeavesTree(void) {
  UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)], *fade = [[UIView alloc] initWithFrame:page.bounds], *other = [UIView new];
  [page addSubview:fade]; [page addSubview:other];
  page.layer.mask = fade.layer;
  CHECK(fade.layer.superlayer == page.layer && page.layer.sublayers.count == 1 && fade.superview == page, "%lu", (unsigned long)page.layer.sublayers.count);
  page.layer.mask = fade.layer;
  CHECK(page.layer.mask == fade.layer, "the mask stays");
}
static UILabel *LabelWith(UIView *in, NSString *text);
static void TestWheelSettles(void) {
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  WheelRows *rows = [WheelRows new];
  UIPickerView *p = [[UIPickerView alloc] initWithFrame:CGRectMake(20, 100, 300, 216)];
  [p selectRow:3 inComponent:0 animated:NO]; [p reloadComponent:0]; CHECK([p selectedRowInComponent:0] == -1);  // before it has any rows
  p.dataSource = rows; p.delegate = rows;
  [c.view addSubview:p];
  SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(170, 260));
  for (int i = 1; i <= 25; i++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(170, 260 - 2 * i)); SIMHostAdvance(1 / 60.0); }
  for (int i = 0; i < 20; i++) SIMHostAdvance(1 / 60.0);  // the finger rests before it lifts
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(170, 210));
  CHECK(rows.told == 0, "%ld", (long)rows.told);
  double t = 0;
  while (!rows.told && t < 2) { SIMHostAdvance(1 / 60.0); t += 1 / 60.0; }
  CHECK(rows.told == 1, "%ld", (long)rows.told);
  CHECK(t > 0.1 && t < 0.4, "%g", t);
  // Thrown, it coasts as a scroll view does: y = (way + 5) (1 - e^(-2t)).
  [p selectRow:0 inComponent:0 animated:NO]; rows.told = 0; SIMHostAdvance(1 / 60.0);
  for (int i = 0; i <= 5; i++) { SIMHostTouch(i ? UITouchPhaseMoved : UITouchPhaseBegan, 0, CGPointMake(170, 260 - 8 * i)); SIMHostAdvance(1 / 60.0); }
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(170, 220));
  t = 0;
  while (!rows.told && t < 4) { SIMHostAdvance(1 / 60.0); t += 1 / 60.0; }
  CHECK(rows.told > 2, "%ld", (long)rows.told);
  CHECK(t > 1.2 && t < 3, "%g", t);
}
static void TestSegmentWidths(void) {
  BOOL now = SIMSystemVersion() >= 26;
  // The widths of Apple's segments.
  NSDictionary *each = @{@"Two" : @44, @"Three" : @55, @"Only" : @47, @"i" : now ? @32 : @22, @"A much longer one" : @135};
  UISegmentedControl *none = [UISegmentedControl new];
  none.selectedSegmentIndex = 0;  // nothing to choose, and no exception
  CHECK(none.selectedSegmentIndex == UISegmentedControlNoSegment);
  for (NSString *t in each) NEAR([[UISegmentedControl alloc] initWithItems:@[ t ]].intrinsicContentSize.width, [each[t] doubleValue], 0.01);
  UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:@[ @"One", @"A much longer one", @"3" ]];
  CGFloat wide = 135 * 3 + (now ? 0 : 2);
  NEAR(s.intrinsicContentSize.width, wide, 0.01);
  s.selectedSegmentIndex = 1; [s layoutIfNeeded];
  NEAR(s.intrinsicContentSize.width, wide, 0.01);
  s.frame = CGRectMake(0, 0, 120, 32); [s layoutIfNeeded];
  UILabel *l = LabelWith(s, @"A much longer one");
  NEAR(l.frame.origin.x, 6, 0.01);
}
static void TestScrollDistance(void) {
  UIViewController *c = [UIViewController new];
  gWindow.rootViewController = c;
  UIScrollView *v = [[UIScrollView alloc] initWithFrame:c.view.bounds];
  v.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  v.contentSize = CGSizeMake(v.bounds.size.width, 10000);
  [c.view addSubview:v];
  SIMHostAdvance(0.1);
  CaptureSwipe(CGPointMake(200, 700), CGPointMake(200, 300));
  CHECK(fabs(v.contentOffset.y - 305) < 8, "%g", v.contentOffset.y);
  double t = 0;
  while (v.decelerating && t < 4) { SIMHostAdvance(1 / 60.0); t += 1 / 60.0; }
  CHECK(v.contentOffset.y > 640 && v.contentOffset.y < 700, "%g", v.contentOffset.y);
  CHECK(t > 2.05 && t < 2.25, "%g", t);
  double end = 10000 - v.bounds.size.height, most = 0;
  v.contentOffset = CGPointMake(0, end - 548);
  CaptureSwipe(CGPointMake(200, 700), CGPointMake(200, 300));
  double off = 0;  // from whole pixels
  for (t = 0; v.decelerating && t < 4; t += 1 / 60.0) {
    SIMHostAdvance(1 / 60.0);
    most = MAX(most, v.contentOffset.y - end);
    double y = v.contentOffset.y * UIScreen.mainScreen.scale;
    if (v.decelerating) off = MAX(off, fabs(y - round(y)));
  }
  CHECK(off < 1e-6, "%g", off);
  CHECK(most > 5 && most < 13 && v.contentOffset.y == end, "%g %g", most, t);
}
extern int SIMSystemVersion(void);
static void TestGrids(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"grids"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
#define OPEN_GRID(c) gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:c]; SIMHostAdvance(0.5)
#define UP CaptureSwipe(CGPointMake(200, 750), CGPointMake(200, 150))
  OPEN_GRID([GridSectionsController new]);
  Both(dir, @"sections");
  SIMHostSwipe(CGPointMake(320, 250), CGPointMake(120, 250), 1); SIMHostAdvance(1.5);
  Both(dir, @"sections-next-card");
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 300), 1); SIMHostAdvance(1);
  Both(dir, @"sections-pinned-header");
  // A pinned header is see-through only while it has the system background.
  if (SIMSystemVersion() >= 26) {
    UIView *header = nil;
    NSMutableArray<UIView *> *views = [NSMutableArray arrayWithObject:gWindow];
    while (views.count && !header) {
      UIView *v = views.lastObject;
      [views removeLastObject];
      if ([v isKindOfClass:UICollectionReusableView.class] && [v.backgroundColor isEqual:UIColor.systemBackgroundColor] && CGColorGetAlpha(v.layer.backgroundColor) == 0) header = v;
      [views addObjectsFromArray:v.subviews];
    }
    CHECK(header != nil);
    header.backgroundColor = UIColor.redColor;
    NEAR(CGColorGetAlpha(header.layer.backgroundColor), 1, 1e-9);
    header.backgroundColor = UIColor.systemBackgroundColor;
    NEAR(CGColorGetAlpha(header.layer.backgroundColor), 0, 1e-9);
  }
  UP; UP; UP; UP; SIMHostAdvance(1.5);
  Both(dir, @"sections-bottom");
  OPEN_GRID([GridWaterfallController new]);
  Both(dir, @"waterfall");
  UP; UP; SIMHostAdvance(1.5);
  Both(dir, @"waterfall-bottom");
  GridOutlineController *page = [GridOutlineController new];
  OPEN_GRID(page);
  Both(dir, @"outline");
  CHECK(UIScreen.mainScreen.bounds.size.width != 393 || fabs(Center(@"row-Apple").y - 198.67) < 1, "%g", Center(@"row-Apple").y);
  SIMHostTap(Center(@"row-Vegetables")); SIMHostAdvance(1);
  CHECK([[page.source snapshot].itemIdentifiers isEqual:(@[ @"Fruit", @"Apple", @"Banana", @"Cherry", @"Vegetables", @"Carrot", @"Leek", @"Drinks" ])]);
  SIMHostTap(Center(@"row-Fruit")); SIMHostAdvance(1);
  Both(dir, @"outline-changed");
  CHECK([[page.source snapshot].itemIdentifiers isEqual:(@[ @"Fruit", @"Vegetables", @"Carrot", @"Leek", @"Drinks" ])]);
  NSDiffableDataSourceSectionSnapshot *t = [page.source snapshotForSection:@0];
  CHECK([t.expandedItems isEqual:@[ @"Vegetables" ]] && t.items.count == 11 && [t levelOfItem:@"Leek"] == 1 && [t levelOfItem:@"Fruit"] == 0);
  CHECK(![t isVisible:@"Apple"] && [[t parentOfChildItem:@"Tea"] isEqual:@"Drinks"] && ![t parentOfChildItem:@"Fruit"]);
  [t deleteItems:@[ @"Drinks", @"Tea" ]];
  [t insertItems:@[ @"Plum" ] afterItem:@"Apple"];
  CHECK([[t snapshotOfParentItem:@"Fruit"].rootItems isEqual:(@[ @"Apple", @"Plum", @"Banana", @"Cherry" ])] && ![t containsItem:@"Water"]);
  page.source.sectionSnapshotHandlers.shouldExpandItemHandler = ^BOOL(NSString *i) { return NO; };
  SIMHostTap(Center(@"row-Fruit")); SIMHostAdvance(1);
  CHECK([page.source snapshot].numberOfItems == 5);
}
static void TestSheets(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"sheets"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  SheetsPage *page;
#define OPEN_SHEETS gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:page = [SheetsPage new]]; SIMHostAdvance(0.5)
#define RESULT(t) CHECK([page.status.text isEqual:@"Result: " t], "%@", page.status.text)
#define TAP(n) SIMHostTap(Center(n)); SIMHostAdvance(1)
  OPEN_SHEETS;
  Both(dir, @"start");
  TAP(@"sheet"); TAP(@"done");
  RESULT("Sheet closed");
  Both(dir, @"after-sheet");
  TAP(@"sheet");
  Both(dir, @"sheet");
  const BOOL glass = UIDevice.currentDevice.systemVersion.intValue >= 26;
  if (glass) CHECK(Near(FrameOf(@"content"), 147.67, 156, 107, 20.33));
  SIMHostSwipe(CGPointMake(200, 100), CGPointMake(200, 700), 0.5); SIMHostAdvance(1);
  CHECK(!page.presentedViewController);
  Both(dir, @"sheet-dragged-away");

  OPEN_SHEETS;
  TAP(@"detents");
  Both(dir, @"detent-medium");
  if (glass) {  // smaller, and 8 points from the edges
    CGRect card = [page.presentedViewController.view convertRect:page.presentedViewController.view.bounds toView:nil];
    CHECK(Near(card, 8, 415.03, 386, 450.97), "%@", NSStringFromCGRect(card));
    CHECK(Near(FrameOf(@"content"), 136.03, 505.29, 130.27, 19.52));
  }
  SIMHostSwipe(CGPointMake(200, 445), CGPointMake(200, 100), 0.6); SIMHostAdvance(1);
  Both(dir, @"detent-large");
  UISheetPresentationController *s = page.presentedViewController.sheetPresentationController;
  CHECK([s.selectedDetentIdentifier isEqual:UISheetPresentationControllerDetentIdentifierLarge], "%@", s.selectedDetentIdentifier);
  [s animateChanges:^{ s.selectedDetentIdentifier = UISheetPresentationControllerDetentIdentifierMedium; }];
  SIMHostAdvance(1);
  SIMHostSwipe(CGPointMake(200, 445), CGPointMake(200, 660), 0.6); SIMHostAdvance(1);
  Both(dir, @"detent-small");
  if (glass) {  // a colour of the app's in place of the glass, and back
    CGFloat px = UIScreen.mainScreen.scale;
    UIImage *(^shot)(void) = ^{ return [[[UIGraphicsImageRenderer alloc] initWithSize:gWindow.bounds.size] imageWithActions:^(UIGraphicsImageRendererContext *c) { [gWindow drawViewHierarchyInRect:gWindow.bounds afterScreenUpdates:YES]; }]; };
    s.backgroundEffect = [UIColorEffect effectWithColor:UIColor.redColor];
    UIImage *red = shot();
    CHECK(PixelAt(red, 200 * px, 830 * px, 0) > 0.9 && PixelAt(red, 200 * px, 830 * px, 1) < 0.4, "%f %f", PixelAt(red, 200 * px, 830 * px, 0), PixelAt(red, 200 * px, 830 * px, 1));
    s.backgroundEffect = nil;
    CHECK(PixelAt(shot(), 200 * px, 830 * px, 1) > 0.8);
  }
  // Up to its largest undimmed height, the screen behind keeps working.
  s.largestUndimmedDetentIdentifier = s.selectedDetentIdentifier;
  SIMHostAdvance(0.1);
  Both(dir, @"undimmed");
  UIView *behind = page.view;
  CHECK([[gWindow hitTest:CGPointMake(200, 300) withEvent:nil] isDescendantOfView:behind]);
  TAP(@"done");
  RESULT("Resizable closed");

  TAP(@"cover");
  Both(dir, @"cover");
  TAP(@"done");
  TAP(@"alert");
  TAP(@"Cancel");
  TAP(@"alert");
  Both(dir, @"alert");
  TAP(@"Delete");
  RESULT("Delete");
  Both(dir, @"after-alert");
  OPEN_SHEETS;
  TAP(@"prompt");
  Both(dir, @"prompt");
  SIMHostType(@"Trips");
  TAP(@"Save");
  RESULT("Trips");
  Both(dir, @"after-prompt");
  TAP(@"choices"); TAP(@"Share");
  RESULT("Share");
  TAP(@"choices");
  Both(dir, @"choices");
  if (glass) {  // beside its button, and without a Cancel of its own
    CHECK(!SIMHostFindElement(@"Cancel") && Near(FrameOf(@"Save"), 97, 255.33, 208, 48) && Near(FrameOf(@"Delete"), 97, 367.33, 208, 48));
    SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
    RESULT("Cancel");
  } else { TAP(@"Cancel"); }
  OPEN_SHEETS;
  TAP(@"popover");
  Both(dir, @"popover");
  if (glass) CHECK(Near(FrameOf(@"note"), 101, 407.33, 200, 80));
  SIMHostTap(CGPointMake(200, 700)); SIMHostAdvance(1);
  CHECK(!page.presentedViewController);
}
// A presentation of the app's own: half the screen, with its own animation.
@interface HalfController : UIPresentationController
@property(nonatomic) NSMutableArray *log;
@end
@implementation HalfController
- (CGRect)frameOfPresentedViewInContainerView { CGRect b = self.containerView.bounds; return CGRectMake(0, b.size.height / 2, b.size.width, b.size.height / 2); }
- (void)presentationTransitionWillBegin {
  [_log addObject:@"will"];
  UIView *dim = [[UIView alloc] initWithFrame:self.containerView.bounds];
  dim.tag = 7; dim.alpha = 0;
  [self.containerView insertSubview:dim atIndex:0];
  [self.presentingViewController.transitionCoordinator animateAlongsideTransition:^(id c) { dim.alpha = 0.5; } completion:^(id c) { [self.log addObject:@"alongside"]; }];
}
- (void)presentationTransitionDidEnd:(BOOL)f { [_log addObject:@"did"]; }
- (void)dismissalTransitionDidEnd:(BOOL)f { [_log addObject:@"gone"]; }
@end
@interface HalfDelegate : NSObject <UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning, UIAdaptivePresentationControllerDelegate>
@property(nonatomic) NSMutableArray *log;
@property(nonatomic) BOOL refuse;
@end
@implementation HalfDelegate
- (UIPresentationController *)presentationControllerForPresentedViewController:(UIViewController *)p presentingViewController:(UIViewController *)b sourceViewController:(UIViewController *)s {
  HalfController *c = [[HalfController alloc] initWithPresentedViewController:p presentingViewController:b];
  c.log = _log;
  return c;
}
- (id<UIViewControllerAnimatedTransitioning>)animationControllerForPresentedController:(UIViewController *)p presentingController:(UIViewController *)b sourceController:(UIViewController *)s { return self; }
- (NSTimeInterval)transitionDuration:(id)c { return 0.3; }
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)c {
  UIView *v = [c viewForKey:UITransitionContextToViewKey];
  CHECK(v && ![c viewForKey:UITransitionContextFromViewKey]);
  [c.containerView addSubview:v];
  v.frame = [c finalFrameForViewController:[c viewControllerForKey:UITransitionContextToViewControllerKey]];
  v.alpha = 0;
  [UIView animateWithDuration:0.3 animations:^{ v.alpha = 1; } completion:^(BOOL f) { [c completeTransition:YES]; }];
}
- (BOOL)presentationControllerShouldDismiss:(UIPresentationController *)c { return !_refuse; }
- (void)presentationControllerDidAttemptToDismiss:(UIPresentationController *)c { [_log addObject:@"attempt"]; }
- (void)presentationControllerDidDismiss:(UIPresentationController *)c { [_log addObject:@"dismissed"]; }
@end
static void TestCustomPresentation(void) {
  UIViewController *a = [UIViewController new], *b = [UIViewController new];
  gWindow.rootViewController = a;
  SIMHostAdvance(0);
  HalfDelegate *d = [HalfDelegate new];
  d.log = [NSMutableArray new];
  b.modalPresentationStyle = UIModalPresentationCustom;
  b.transitioningDelegate = d;
  [a presentViewController:b animated:YES completion:^{ [d.log addObject:@"completion"]; }];
  SIMHostAdvance(1);
  CHECK([d.log isEqual:(@[ @"will", @"did", @"alongside", @"completion" ])], "%@", d.log);
  CGRect r = [b.view convertRect:b.view.bounds toView:nil];
  NEAR(r.origin.y, gWindow.bounds.size.height / 2, 0.5);
  NEAR([gWindow viewWithTag:7].alpha, 0.5, 0.001);
  [b dismissViewControllerAnimated:YES completion:nil];
  SIMHostAdvance(1);
  CHECK([d.log.lastObject isEqual:@"gone"] && !b.view.window && !a.presentedViewController);

  [d.log removeAllObjects];
  UIViewController *c = [UIViewController new];
  c.presentationController.delegate = d;
  d.refuse = YES;
  [a presentViewController:c animated:YES completion:nil];
  SIMHostAdvance(1);
  SIMHostSwipe(CGPointMake(200, 200), CGPointMake(200, 750), 0.3); SIMHostAdvance(1);
  CHECK([d.log isEqual:@[ @"attempt" ]] && a.presentedViewController == c, "%@", d.log);
  d.refuse = NO;
  SIMHostSwipe(CGPointMake(200, 200), CGPointMake(200, 750), 0.3); SIMHostAdvance(1);
  CHECK([d.log.lastObject isEqual:@"dismissed"] && !a.presentedViewController, "%@", d.log);
}
static void TestControls(void) {
  UIView *root = FreshRoot();
  UIStepper *s = [UIStepper new];
  s.frame = CGRectMake(20, 100, 0, 0);
  s.maximumValue = 2; s.wraps = YES;
  s.accessibilityIdentifier = @"s";
  [root addSubview:s];
  SIMHostAdvance(0);
  for (int i = 0; i < 3; i++) SIMHostTap(Center(@"s-Increment"));
  NEAR(s.value, 0, 0);
  UISegmentedControl *g = [[UISegmentedControl alloc] initWithItems:@[ @"A", @"B", @"C" ]];
  g.frame = CGRectMake(20, 200, 300, 32);
  [root addSubview:g];
  g.selectedSegmentIndex = 1;
  [g insertSegmentWithTitle:@"Z" atIndex:0 animated:NO];
  CHECK(g.selectedSegmentIndex == 2 && g.numberOfSegments == 4);
  [g removeSegmentAtIndex:2 animated:NO];
  CHECK(g.selectedSegmentIndex == UISegmentedControlNoSegment);
  [g setEnabled:NO forSegmentAtIndex:0];
  SIMHostAdvance(0);
  SIMHostTap(Center(@"Z"));
  CHECK(g.selectedSegmentIndex == -1);
  UISlider *l = [[UISlider alloc] initWithFrame:CGRectMake(20, 300, 200, 33)];
  l.minimumValue = 10; l.maximumValue = 20; l.value = 50;
  NEAR(l.value, 20, 0);
  // A spinner keeps to its size too, in the middle of a larger view.
  UIActivityIndicatorView *turning = [[UIActivityIndicatorView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
  [turning startAnimating]; [root addSubview:turning]; SIMHostAdvance(0);
  NSUInteger inked = LightPixels(turning.layer, turning.bounds);
  CHECK(inked > 0 && LightPixels(turning.layer, CGRectMake(90, 40, 20, 20)) == inked, "%zu", (size_t)inked);
  [turning removeFromSuperview];
  // A switch keeps to its size, and Auto Layout sees it 2 points narrower.
  UISwitch *w = [[UISwitch alloc] initWithFrame:CGRectMake(5, 5, 300, 300)];
  w.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:w];
  [NSLayoutConstraint activateConstraints:@[ [w.trailingAnchor constraintEqualToAnchor:root.leadingAnchor constant:200], [w.topAnchor constraintEqualToAnchor:root.topAnchor constant:400] ]];
  SIMHostAdvance(0);
  NEAR(CGRectGetMaxX(w.frame), 202, 1e-6); NEAR(w.frame.origin.y, 400, 1e-6);
  NEAR(w.bounds.size.width, w.intrinsicContentSize.width + 2, 1e-6);
  // layoutIfNeeded goes up as long as the views above need layout, and leaves alone what waits beyond one that doesn't.
  UIView *far = [UIView new], *near = [UIView new], *own = [UIView new]; [far addSubview:near]; [near addSubview:own]; [far layoutIfNeeded];
  [far setNeedsLayout]; [own setNeedsLayout]; [own layoutIfNeeded];
  CHECK(far.layer.needsLayout && !own.layer.needsLayout);
  [near setNeedsLayout]; [own layoutIfNeeded];
  CHECK(!far.layer.needsLayout && !near.layer.needsLayout);
  // A view that no constraint mentions keeps its frame, though it takes part in Auto Layout.
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(30, 450, 200, 60)];
  t.translatesAutoresizingMaskIntoConstraints = NO;
  UIView *holder = [[UIView alloc] initWithFrame:CGRectMake(0, 20, 300, 600)]; [holder addSubview:t]; [root addSubview:holder];
  SIMHostAdvance(0);
  CHECK(CGRectEqualToRect(t.frame, CGRectMake(30, 450, 200, 60)));
  [t.widthAnchor constraintEqualToConstant:120].active = YES;
  SIMHostAdvance(0);
  NEAR(t.bounds.size.width, 120, 1e-6);
  [holder removeFromSuperview];
}

// The steps of test-apps/08-motion-uikit/flow.json, and its curves against the recording from Apple's simulator.
// test-apps/text-probe, page "paragraphs", in Objective-C.
static void StyleLike(NSString *n, NSMutableParagraphStyle *p) {
  if ([n isEqual:@"first line indent"]) p.firstLineHeadIndent = 30;
  if ([n isEqual:@"hanging indent"]) p.headIndent = 30;
  if ([n isEqual:@"tail inset"]) p.tailIndent = -60;
  if ([n isEqual:@"tail from start"]) p.tailIndent = 250;
  if ([n isEqual:@"line spacing"]) p.lineSpacing = 8;
  if ([n isEqual:@"line height multiple"]) p.lineHeightMultiple = 1.5;
  if ([n isEqual:@"fixed line height"]) p.minimumLineHeight = p.maximumLineHeight = 28;
  if ([n isEqual:@"small line height"]) p.maximumLineHeight = 16;
  if ([n isEqual:@"paragraph spacing"]) { p.paragraphSpacing = 10; p.paragraphSpacingBefore = 4; }
  if ([n isEqual:@"tabs"]) p.tabStops = @[ [[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentLeft location:100 options:@{}], [[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentRight location:240 options:@{}] ];
  if ([n isEqual:@"justified"] || [n hasSuffix:@" justified"]) p.alignment = NSTextAlignmentJustified;
  if ([n hasSuffix:@" left"]) p.alignment = NSTextAlignmentLeft;
  if ([n hasSuffix:@" center"]) p.alignment = NSTextAlignmentCenter;
  if ([n isEqual:@"by character"]) p.lineBreakMode = NSLineBreakByCharWrapping;
  if ([n isEqual:@"english forced rtl"]) p.baseWritingDirection = NSWritingDirectionRightToLeft;
}
static id JSONAt(NSString *path) { NSData *d = [NSData dataWithContentsOfFile:path]; return d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] : nil; }
static void TestTextProbe(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"text"], *from = @TEXT_PROBE;
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  NSArray *pages = JSONAt([from stringByAppendingPathComponent:@"text-probe.json"])[@"pages"];
  CHECK(pages.count == 5);
  for (NSDictionary *page in pages) {
    int same = 0, sized = 0;
    NSMutableArray *off = [NSMutableArray new];
    NSDictionary *frames = JSONAt([NSString stringWithFormat:@"%@/page-%@.json", from, page[@"page"]]);
    UIViewController *c = [UIViewController new];
    c.view.backgroundColor = UIColor.whiteColor;
    for (NSDictionary *s in page[@"samples"]) {
      NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
      StyleLike(s[@"name"], p);
      double w = [s[@"available"] doubleValue];
      NSInteger most = [s[@"maxLines"] integerValue];
      NSAttributedString *a = [[NSAttributedString alloc] initWithString:s[@"text"] attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:[s[@"size"] doubleValue] weight:[s[@"weight"] doubleValue]], NSParagraphStyleAttributeName : p, NSForegroundColorAttributeName : UIColor.blackColor}];
      UILabel *l = [UILabel new];
      l.numberOfLines = most;
      l.attributedText = a;
      if (most) l.lineBreakMode = NSLineBreakByTruncatingTail;
      l.backgroundColor = [UIColor colorWithWhite:0.94 alpha:1];
      CGSize fit = [l sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)];
      BOOL size = fabs(fit.width - [s[@"label"][0] doubleValue]) <= 1.5 && fabs(fit.height - [s[@"label"][1] doubleValue]) < 0.5;
      sized += size;
      NSTextStorage *storage = [[NSTextStorage alloc] initWithAttributedString:a];
      NSLayoutManager *m = [NSLayoutManager new];
      NSTextContainer *box = [[NSTextContainer alloc] initWithSize:CGSizeMake(w, 100000)];
      box.lineFragmentPadding = 0;
      box.maximumNumberOfLines = (NSUInteger)most;
      if (most) box.lineBreakMode = NSLineBreakByTruncatingTail;
      [m addTextContainer:box];
      [storage addLayoutManager:m];
      NSMutableArray *starts = [NSMutableArray new], *theirs = [NSMutableArray new];
      [m enumerateLineFragmentsForGlyphRange:[m glyphRangeForTextContainer:box] usingBlock:^(CGRect r, CGRect u, NSTextContainer *t, NSRange g, BOOL *stop) { [starts addObject:@(g.location)]; }];
      for (NSDictionary *line in s[@"lines"]) [theirs addObject:line[@"start"]];
      BOOL breaks = [starts isEqual:theirs];
      same += breaks;
      if (!size || !breaks) [off addObject:[NSString stringWithFormat:@"%@ (%gx%g for %@x%@%@)", s[@"name"], fit.width, fit.height, s[@"label"][0], s[@"label"][1], breaks ? @"" : @", breaks elsewhere"]];
      NSArray *f = frames[@"frames"][s[@"name"]];
      l.frame = CGRectMake([f[1] doubleValue], [f[2] doubleValue], [f[3] doubleValue], [f[4] doubleValue]);
      if ([f[0] intValue] == 1) [c.view addSubview:l];
    }
    gWindow.rootViewController = c;
    SIMHostAdvance(0.1);
    SIMHostWritePNG([NSString stringWithFormat:@"%@/%@-1.png", dir, page[@"page"]]);
    int all = (int)[page[@"samples"] count];
    printf("  text %s: at most %d of %d break elsewhere, %d differ in size: %s\n", [page[@"page"] UTF8String], all - same, all, all - sized, [off componentsJoinedByString:@"; "].UTF8String);
    if ([page[@"page"] isEqual:@"paragraphs"]) CHECK(same >= all - 1 && sized >= all - 3, "%d %d", same, sized);
  }
}

@interface TextSpy : NSObject <UITextViewDelegate, NSTextStorageDelegate>
@property(nonatomic) NSMutableArray<NSString *> *log;
@property(nonatomic) NSString *refused;
@end
@implementation TextSpy
- (instancetype)init { if ((self = [super init])) _log = [NSMutableArray new]; return self; }
- (void)textViewDidBeginEditing:(UITextView *)t { [_log addObject:@"begin"]; }
- (void)textViewDidEndEditing:(UITextView *)t { [_log addObject:@"end"]; }
- (void)textViewDidChange:(UITextView *)t { [_log addObject:[@"change " stringByAppendingString:t.text]]; }
- (BOOL)textView:(UITextView *)t shouldChangeTextInRange:(NSRange)r replacementText:(NSString *)s { return ![s isEqual:_refused]; }
- (BOOL)textView:(UITextView *)t shouldInteractWithURL:(NSURL *)u inRange:(NSRange)r interaction:(UITextItemInteraction)i { [_log addObject:[NSString stringWithFormat:@"link %@ %d %d", u, (int)r.location, (int)r.length]]; return YES; }
- (void)textStorage:(NSTextStorage *)s didProcessEditing:(NSTextStorageEditActions)m range:(NSRange)r changeInLength:(NSInteger)d { [_log addObject:[NSString stringWithFormat:@"edited %d,%d %+d", (int)r.location, (int)r.length, (int)d]]; }
@end
@interface OldLinks : NSObject <UITextViewDelegate> { @public int asked; } @end
@implementation OldLinks
- (BOOL)textView:(UITextView *)t shouldInteractWithURL:(NSURL *)u inRange:(NSRange)r { asked++; return NO; }
@end
static void TestOldLinks(void) {
  OldLinks *d = [OldLinks new];
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(20, 100, 300, 60)];
  t.editable = NO; t.delegate = d;
  t.attributedText = [[NSAttributedString alloc] initWithString:@"A link here" attributes:@{NSLinkAttributeName : [NSURL URLWithString:@"https://example.com"], NSFontAttributeName : [UIFont systemFontOfSize:20]}];
  [FreshRoot() addSubview:t]; SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(50, 120)); SIMHostAdvance(0.5);
  CHECK(d->asked == 1, "%d", d->asked);
  [t removeFromSuperview];
}
static void TestTextView(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"text"];
  UIViewController *c = [UIViewController new];
  c.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
  gWindow.rootViewController = c;
  TextSpy *spy = [TextSpy new];
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(16, 100, 300, 160)];
  t.accessibilityIdentifier = @"notes";
  t.font = [UIFont systemFontOfSize:17];
  t.delegate = spy;
  [c.view addSubview:t];
  SIMHostAdvance(0.1);
  CHECK(fabs([t sizeThatFits:CGSizeMake(300, CGFLOAT_MAX)].height - 36.33) < 0.4, "%g", [t sizeThatFits:CGSizeMake(300, CGFLOAT_MAX)].height);
  SIMHostTap(CGPointMake(150, 180));
  CHECK(t.isFirstResponder && [spy.log isEqual:@[ @"begin" ]]);
  SIMHostType(@"hello\nsecond \U0001F389 line");
  CHECK([t.text isEqual:@"Hello\nSecond \U0001F389 line"], "%@", t.text);
  CHECK([spy.log.lastObject isEqual:[@"change " stringByAppendingString:t.text]]);
  CHECK(t.selectedRange.location == t.text.length);
  // Up from the end of the second line goes to the end of the shorter first one, and down comes back.
  SIMHostKey(@"up"); CHECK(t.selectedRange.location == 5, "%d", (int)t.selectedRange.location);
  SIMHostKey(@"down"); CHECK(t.selectedRange.location == t.text.length, "%d", (int)t.selectedRange.location);
  for (int i = 0; i < 5; i++) SIMHostKey(@"left");
  SIMHostKey(@"delete");  // the whole emoji
  CHECK([t.text isEqual:@"Hello\nSecond  line"], "%@", t.text);
  spy.refused = @"x";
  SIMHostType(@"xy");
  CHECK([t.text isEqual:@"Hello\nSecond y line"], "%@", t.text);
  // Double tap picks a word; copy, then paste at the end.
  CGPoint word = CGPointMake(16 + 5 + 20, 100 + 8 + 10);
  SIMHostTap(word); SIMHostTap(word);
  CHECK(NSEqualRanges(t.selectedRange, NSMakeRange(0, 5)), "%@", NSStringFromRange(t.selectedRange));
  Both(dir, @"selected");
  SIMHostKey(@"copy"); SIMHostKey(@"end"); SIMHostKey(@"paste");
  CHECK([t.text hasSuffix:@"lineHello"] && [UIPasteboard.generalPasteboard.string isEqual:@"Hello"]);
  // Long text scrolls so that the caret stays in view.
  for (int i = 0; i < 12; i++) SIMHostType(@"\nmore");
  SIMHostAdvance(0.5);
  CGRect caret = [t caretRectForPosition:t.endOfDocument];
  CHECK(t.contentSize.height > 300 && CGRectContainsRect(CGRectInset(t.bounds, -1, -1), caret), "%@ %@", NSStringFromRect(t.bounds), NSStringFromRect(caret));
  CHECK([SIMHostFindElement(@"notes")[@"role"] isEqual:@"textView"] && [SIMHostFindElement(@"notes")[@"value"] isEqual:t.text]);
  [t resignFirstResponder];
  CHECK([spy.log.lastObject isEqual:@"end"]);

  // Styled text with a link and pictures, as tall as its text in Auto Layout.
  UITextView *r = [UITextView new];
  r.translatesAutoresizingMaskIntoConstraints = NO;
  r.editable = r.scrollEnabled = NO;
  r.delegate = spy;
  UIFont *body = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
  NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithString:@"Read the manual " attributes:@{NSFontAttributeName : body}];
  [a addAttribute:NSLinkAttributeName value:[NSURL URLWithString:@"https://example.com/manual"] range:NSMakeRange(9, 6)];
  NSTextAttachment *star = [NSTextAttachment textAttachmentWithImage:[UIImage systemImageNamed:@"star.fill"]];
  NSMutableAttributedString *s = [[NSAttributedString attributedStringWithAttachment:star] mutableCopy];
  [s addAttributes:@{NSFontAttributeName : body, NSForegroundColorAttributeName : UIColor.systemOrangeColor} range:NSMakeRange(0, 1)];
  [a appendAttributedString:s];
  NSShadow *shadow = [NSShadow new];
  shadow.shadowOffset = CGSizeMake(1, 2); shadow.shadowBlurRadius = 2; shadow.shadowColor = UIColor.systemGrayColor;
  NSMutableParagraphStyle *indent = [NSMutableParagraphStyle new];
  indent.headIndent = 24; indent.paragraphSpacingBefore = 12;
  [a appendAttributedString:[[NSAttributedString alloc] initWithString:@"\nA second paragraph hangs from its first line, and is long enough to need three lines or more on a phone." attributes:@{NSFontAttributeName : body, NSParagraphStyleAttributeName : indent}]];
  [a appendAttributedString:[[NSAttributedString alloc] initWithString:@"\nShadow" attributes:@{NSFontAttributeName : [UIFont boldSystemFontOfSize:28], NSShadowAttributeName : shadow}]];
  r.attributedText = a;
  [c.view addSubview:r];
  [NSLayoutConstraint activateConstraints:@[ [r.topAnchor constraintEqualToAnchor:t.bottomAnchor constant:20], [r.leadingAnchor constraintEqualToAnchor:c.view.leadingAnchor constant:16], [r.trailingAnchor constraintEqualToAnchor:c.view.trailingAnchor constant:-16] ]];
  SIMHostAdvance(0.3);
  CHECK(fabs(r.frame.size.height - [r sizeThatFits:CGSizeMake(r.frame.size.width, CGFLOAT_MAX)].height) < 0.01 && r.frame.size.height > 130, "%g", r.frame.size.height);
  Both(dir, @"rich");
  CGRect link = [r.layoutManager boundingRectForGlyphRange:NSMakeRange(9, 6) inTextContainer:r.textContainer];
  SIMHostTap([r convertPoint:CGPointMake(CGRectGetMidX(link), CGRectGetMidY(link) + 8) toView:nil]);
  CHECK([spy.log.lastObject isEqual:@"link https://example.com/manual 9 6"], "%@", spy.log.lastObject);
  CHECK([SIMHostOpenedURLs().lastObject.absoluteString isEqual:@"https://example.com/manual"]);
  r.textStorage.delegate = spy;
  [r.textStorage replaceCharactersInRange:NSMakeRange(0, 4) withString:@"Study"];
  CHECK([spy.log.lastObject isEqual:@"edited 0,5 +1"] && [r.text hasPrefix:@"Study the manual"], "%@", spy.log.lastObject);

  // Strings on their own.
  NSDictionary *d = @{NSFontAttributeName : [UIFont systemFontOfSize:17]};
  CGSize one = [@"Hello" sizeWithAttributes:d];
  CHECK(fabs(one.height - 20.287) < 0.01, "%g", one.height);
  CGRect two = [@"Hello Hello Hello" boundingRectWithSize:CGSizeMake(100, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin attributes:d context:nil];
  CHECK(fabs(two.size.height - 2 * one.height) < 0.01 && two.size.width <= 100);
  CGFloat space = [@" " sizeWithAttributes:d].width;
  CHECK(space > 4 && space < 5 && fabs([@"Hello " sizeWithAttributes:d].width - one.width - space) < 0.1, "%g", space);
  CHECK([@"Hello     " boundingRectWithSize:CGSizeMake(one.width + 5, 100) options:NSStringDrawingUsesLineFragmentOrigin attributes:d context:nil].size.width <= one.width + 5.01);
  UILabel *spaced = [UILabel new]; spaced.font = d[NSFontAttributeName]; spaced.numberOfLines = 0;
  UITextView *typed = [UITextView new]; typed.font = spaced.font; typed.textContainerInset = UIEdgeInsetsZero; typed.textContainer.lineFragmentPadding = 0;
  // The text, then the widths of the string, the label and the text view on iOS 27.2, at most 100 wide
  for (NSArray *m in @[ @[ @" ", @4.35, @4.667, @4.667 ], @[ @"a   ", @21.997, @22, @22 ], @[ @"a \nb", @13.298, @13.333, @13.333 ], @[ @"wrapping words here ", @84.56, @84.667, @89 ], @[ @"wrapping words    ", @75.147, @75.333, @75.333 ] ]) {
    spaced.text = typed.text = m[0];
    double got[] = {[m[0] boundingRectWithSize:CGSizeMake(100, 100) options:NSStringDrawingUsesLineFragmentOrigin attributes:d context:nil].size.width, [spaced sizeThatFits:CGSizeMake(100, 100)].width, [typed sizeThatFits:CGSizeMake(100, 100)].width};
    if ([m[0] hasSuffix:@"s    "] && UIDevice.currentDevice.systemVersion.intValue < 27) continue;  // the space at which it wraps
    for (int k = 0; k < 3; k++) CHECK(fabs(got[k] - [m[k + 1] doubleValue]) < 0.7, "%d %g %@", k, got[k], m);
  }
  // Emoji in a text field: positions count UTF-16 units.
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(16, 700, 300, 30)];
  f.text = @"\U0001F389\U0001F389 ab";
  [c.view addSubview:f];
  [f becomeFirstResponder];
  SIMHostAdvance(0.1);
  CGRect k = [f caretRectForPosition:[f positionFromPosition:f.beginningOfDocument offset:4]];
  CHECK([f offsetFromPosition:f.beginningOfDocument toPosition:[f closestPositionToPoint:CGPointMake(k.origin.x + 1, 15)]] == 4);
}

// Moves, then rests before it lifts, so that nothing keeps rolling.
static void DragAndRest(CGPoint a, CGPoint b) {
  SIMHostTouch(UITouchPhaseBegan, 0, a);
  for (int i = 1; i <= 20; i++) { SIMHostAdvance(1.0 / 60); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(a.x + (b.x - a.x) * i / 20, a.y + (b.y - a.y) * i / 20)); }
  SIMHostAdvance(0.3);
  SIMHostTouch(UITouchPhaseEnded, 0, b);
}
// The steps of test-apps/10-calendar-uikit/flow.json.
// The steps of test-apps/09-menus-uikit/flow.json.
static void Hold(CGPoint p) {
  SIMHostTouch(UITouchPhaseBegan, 1, p);
  SIMHostAdvance(1);
  SIMHostTouch(UITouchPhaseEnded, 1, p);
}
static void TestMenus(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"menus"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  MenusPage *page;
#define OPEN_MENUS SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(0.5); SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1); gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:page = [MenusPage new]]; SIMHostAdvance(0.5)
#define STATUS(t) CHECK([page.status.text isEqual:@"Last action: " t], "%@", page.status.text)
  OPEN_MENUS;
  Both(dir, @"start");
  SIMHostTap(Center(@"options")); SIMHostAdvance(1);
  Both(dir, @"pull-down");
  const BOOL glass = UIDevice.currentDevice.systemVersion.intValue >= 26;
  if (glass) CHECK(Near(FrameOf(@"Rename"), 16, 186.33, 250, 42) && Near(FrameOf(@"Sort By"), 16, 333.33, 250, 42) && Near(FrameOf(@"Delete"), 16, 396.33, 250, 42));
  SIMHostTap(Center(@"Move")); SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Rename"));  // disabled
  SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"Rename"));
  STATUS("None");
  SIMHostTap(Center(@"options")); SIMHostAdvance(1);
  SIMHostTap(Center(@"Duplicate")); SIMHostAdvance(1);
  Both(dir, @"after-duplicate");
  STATUS("Duplicate");
  // A finger can slide from the button to a row.
  CGPoint p = Center(@"options");
  SIMHostSwipe(p, CGPointMake(p.x + 40, p.y + (UIDevice.currentDevice.systemVersion.intValue >= 26 ? 20 : 45)), 0.5); SIMHostAdvance(1);  // on glass the menu covers the button
  STATUS("Rename");

  OPEN_MENUS;
  SIMHostTap(Center(@"options")); SIMHostAdvance(1);
  SIMHostTap(Center(@"Sort By")); SIMHostAdvance(1);
  SIMHostTap(CGPointMake(100, 220)); SIMHostAdvance(1);  // the menu behind closes only the submenu
  CHECK(!SIMHostFindElement(@"Date") && SIMHostFindElement(@"Rename"));
  SIMHostTap(Center(@"Sort By")); SIMHostAdvance(1);
  SIMHostTap(Center(@"Date")); SIMHostAdvance(1);
  Both(dir, @"after-sort");
  STATUS("Sort by Date");
  SIMHostTap(Center(@"options")); SIMHostAdvance(1);
  SIMHostTap(Center(@"Sort By")); SIMHostAdvance(1);
  Both(dir, @"submenu");
  if (glass) CHECK(Near(FrameOf(@"Name"), 16, 388.62, 250, 42) && Near(FrameOf(@"Size"), 16, 472.62, 250, 42));

  OPEN_MENUS;
  SIMHostTap(Center(@"size")); SIMHostAdvance(1);
  SIMHostTap(Center(@"Large")); SIMHostAdvance(1);
  Both(dir, @"after-pop-up");
  STATUS("Large");
  SIMHostTap(Center(@"size")); SIMHostAdvance(1);
  Both(dir, @"pop-up");

  OPEN_MENUS;
  Hold(Center(@"card")); SIMHostAdvance(1.5);
  CHECK(SIMHostFindElement(@"Remove"));
  SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"Remove"));
  Hold(Center(@"card")); SIMHostAdvance(1);
  Both(dir, @"context-menu");
  SIMHostTap(Center(@"Copy")); SIMHostAdvance(1);
  Both(dir, @"after-context-menu");
  STATUS("Copy");
  SIMHostTap(Center(@"card")); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"Remove"));  // a tap is not a press

  OPEN_MENUS;
  SIMHostTap(Center(@"more")); SIMHostAdvance(1);
  Both(dir, @"bar-menu");
  SIMHostTap(Center(@"Scan")); SIMHostAdvance(1);
  STATUS("Scan");
}
static void TestCalendar(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"calendar"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  CalendarPage *page;
#define OPEN(name) gWindow.rootViewController = page = [[CalendarPage alloc] initWithPage:name]; SIMHostAdvance(0.5)
  OPEN(@"inline");
  Both(dir, @"inline");
  CHECK([page.status.text isEqual:@"Mar 18, 2025"], "%@", page.status.text);
  SIMHostTap(Center(@"25")); SIMHostAdvance(1);
  CHECK([page.status.text isEqual:@"Mar 25, 2025"], "%@", page.status.text);
  SIMHostTap(Center(@"4")); SIMHostAdvance(0.5);
  CHECK([page.status.text isEqual:@"Mar 25, 2025"]);  // before the minimum
  SIMHostTap(CGPointMake(361, 160)); SIMHostAdvance(1.5);
  CHECK(SIMHostFindElement(@"April 2025"));
  SIMHostTap(Center(@"DatePicker.NextMonth")); SIMHostAdvance(1.5);
  SIMHostTap(Center(@"DatePicker.PreviousMonth")); SIMHostAdvance(1.5);
  Both(dir, @"inline-april");
  SIMHostTap(CGPointMake(70, 160)); SIMHostAdvance(1);
  Both(dir, @"inline-year-picker");
  CHECK(SIMHostFindElement(@"DatePicker.Hide"));
  OPEN(@"compact");
  Both(dir, @"compact");
  SIMHostTap(Center(@"Mar 18, 2025")); SIMHostAdvance(1);
  Both(dir, @"compact-date");
  SIMHostTap(Center(@"26")); SIMHostAdvance(1);
  Both(dir, @"compact-date-picked");
  CHECK([page.status.text isEqual:@"Mar 26, 2025 at 2:30\u202fPM"], "%@", page.status.text);
  SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"DatePicker.Show"));
  OPEN(@"compact");
  SIMHostTap(Center(@"2:30\u202fPM")); SIMHostAdvance(1);
  Both(dir, @"compact-time");
  OPEN(@"wheels");
  Both(dir, @"wheels");
  DragAndRest(CGPointMake(90, 240), CGPointMake(90, 176)); SIMHostAdvance(1.5);
  Both(dir, @"wheels-moved");
  CHECK([page.status.text hasPrefix:@"Mar 20, 2025"], "%@", page.status.text);
  SIMHostSwipe(CGPointMake(90, 176), CGPointMake(90, 290), 0.05); SIMHostAdvance(4);
  SIMHostSwipe(CGPointMake(90, 176), CGPointMake(90, 290), 0.05); SIMHostAdvance(4);
  SIMHostSwipe(CGPointMake(90, 176), CGPointMake(90, 290), 0.05); SIMHostAdvance(4);
  CHECK([page.status.text hasPrefix:@"Mar 5, 2025"], "%@", page.status.text);  // springs back to the minimum
  page.picker.datePickerMode = UIDatePickerModeCountDownTimer;
  page.picker.countDownDuration = 3720;
  SIMHostAdvance(0.5);
  CHECK(page.picker.countDownDuration == 3720);
  page.picker.datePickerMode = UIDatePickerModeTime;
  page.picker.preferredDatePickerStyle = UIDatePickerStyleCompact;
  SIMHostAdvance(0.5);
  CHECK([SIMHostFindElement(@"Time Picker")[@"value"] length] > 0);
  OPEN(@"multiple");
  Both(dir, @"multiple");
  SIMHostTap(Center(@"13")); SIMHostTap(Center(@"20")); SIMHostAdvance(1);
  Both(dir, @"multiple-changed");
  CHECK([page.status.text isEqual:@"4 dates"], "%@", page.status.text);
#undef OPEN
}

// Key paths that go on into a value, and the parts of sublayerTransform, which animate like those of transform.
static void TestTransformKeyPaths(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(20, 30, 100, 50)];
  CALayer *l = v.layer;
  [w addSubview:v]; w.hidden = NO;
#define NUMBER(o, p) [[(o) valueForKeyPath:p] doubleValue]
  CHECK(NUMBER(l, @"sublayerTransform.scale") == 1); CHECK(NUMBER(l, @"transform.scale.z") == 1);
  l.transform = CATransform3DTranslate(CATransform3DMakeScale(2, 3, 4), 5, 6, 7);
  CHECK(NUMBER(l, @"transform.scale.z") == 4); CHECK(NUMBER(l, @"transform.translation.z") == 28);
  CHECK([[l valueForKeyPath:@"transform.translation"] CGSizeValue].height == 18);
  CHECK(NUMBER([NSValue valueWithCATransform3D:l.transform], @"scale.y") == 3);
  CHECK(NUMBER(v, @"layer.transform.scale.x") == 2);
  [l setValue:@8 forKeyPath:@"transform.scale.z"]; CHECK(l.transform.m33 == 8);
  [l setValue:[NSValue valueWithCGSize:CGSizeMake(9, 10)] forKeyPath:@"transform.translation"]; CHECK(l.transform.m41 == 9 && l.transform.m42 == 10);
  [l setValue:@3 forKeyPath:@"sublayerTransform.translation.z"]; CHECK(l.sublayerTransform.m43 == 3);
  [l setValue:@0.5 forKeyPath:@"sublayerTransform.scale"]; CHECK(l.sublayerTransform.m11 == .5 && l.sublayerTransform.m22 == .5);
  [l setValue:@7 forKeyPath:@"sublayerTransform.translation.x"]; CHECK(l.sublayerTransform.m41 == 7); CHECK(NUMBER(l, @"sublayerTransform.translation.x") == 7);
  CHECK(l.transform.m11 == 2);
  l.transform = l.sublayerTransform = CATransform3DIdentity;
  // Setting a turn replaces the old one, around each axis and past a right angle.
  for (NSString *whole in @[ @"transform", @"sublayerTransform" ]) for (NSString *axis in @[ @"x", @"y", @"z" ]) {
    NSString *path = [NSString stringWithFormat:@"%@.rotation.%@", whole, axis];
    for (NSNumber *turn in @[ @.5, @.5, @2, @-1, @2.5, @0 ]) {
      [l setValue:turn forKeyPath:path];
      CHECK(fabs(NUMBER(l, path) - turn.doubleValue) < 1e-9, "%@ %@: %g", path, turn, NUMBER(l, path));
      CATransform3D is = [[l valueForKey:whole] CATransform3DValue], want = CATransform3DMakeRotation(turn.doubleValue, [axis isEqual:@"x"], [axis isEqual:@"y"], [axis isEqual:@"z"]);
      for (int i = 0; i < 16; i++) CHECK(fabs((&is.m11)[i] - (&want.m11)[i]) < 1e-9);
    }
  }
  v.center = CGPointMake(33, 44);
  CHECK(NUMBER(v, @"center.x") == 33); CHECK(NUMBER(v, @"frame.size.width") == 100); CHECK(NUMBER(v, @"bounds.origin.y") == 0);
  CHECK([[@5 valueForKey:@"intValue"] intValue] == 5);
  BOOL threw = NO;
  @try { [v valueForKeyPath:@"center.nothing"]; } @catch (NSException *e) { threw = YES; }
  CHECK(threw);

  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"sublayerTransform.scale"];
  a.fromValue = @3; a.toValue = @3; a.duration = 5;
  [l addAnimation:a forKey:@"s"];
  SIMHostAdvance(.1);
  CHECK(fabs(l.presentationLayer.sublayerTransform.m11 - 3) < 1e-6); CHECK(fabs(l.presentationLayer.sublayerTransform.m22 - 3) < 1e-6);
  CHECK(l.presentationLayer.transform.m11 == 1); CHECK(l.sublayerTransform.m11 == 1);
  w.hidden = YES;
}

@interface FadeListener : NSObject <CAAnimationDelegate> @property NSMutableArray *log; @property NSString *name; @end
@implementation FadeListener
- (void)animationDidStart:(CAAnimation *)a { [_log addObject:[_name stringByAppendingString:@" start"]]; }
- (void)animationDidStop:(CAAnimation *)a finished:(BOOL)f { [_log addObject:[_name stringByAppendingString:f ? @" end" : @" cut"]]; }
@end
// As measured on iOS 27.2: what is replaced says so with the next frame, and a layer that moves to another parent goes on.
static void TestReplacedAnimations(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  w.hidden = NO;
  CALayer *l = [CALayer layer], *other = [CALayer layer];
  [w.layer addSublayer:l]; [w.layer addSublayer:other];
  SIMHostAdvance(0.1);
  NSMutableArray *log = [NSMutableArray new];
  CABasicAnimation *(^fade)(NSString *) = ^(NSString *name) {
    FadeListener *f = [FadeListener new]; f.log = log; f.name = name;
    CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"opacity"];
    a.fromValue = @1; a.toValue = @0; a.duration = 0.3; a.delegate = f;
    return a;
  };
  [l addAnimation:fade(@"first") forKey:@"k"];
  [l addAnimation:fade(@"second") forKey:@"k"];
  CHECK(!log.count, "%@", log);
  SIMHostAdvance(0.1);
  CHECK([[NSSet setWithArray:log] isEqual:([NSSet setWithArray:@[ @"first start", @"first cut", @"second start" ]])], "%@", log);
  SIMHostAdvance(0.3);
  CHECK([log.lastObject isEqual:@"second end"], "%@", log);
  [log removeAllObjects];
  [l addAnimation:fade(@"moved") forKey:@"k"];
  [other addSublayer:l];
  SIMHostAdvance(0.1);
  CHECK([l.animationKeys isEqual:@[ @"k" ]] && [log isEqual:@[ @"moved start" ]], "%@", log);
  [l removeFromSuperlayer];
  SIMHostAdvance(0.1);
  CHECK(!l.animationKeys.count && [log.lastObject isEqual:@"moved cut"], "%@", log);
  w.hidden = YES;
}
@interface OrderedLayer : CALayer @property NSMutableArray *log; @end
@implementation OrderedLayer
- (id<CAAction>)actionForKey:(NSString *)e { if ([e hasPrefix:@"onOrder"]) [_log addObject:self.name ? [NSString stringWithFormat:@"%@ %@", self.name, e] : e]; return [super actionForKey:e]; }
@end
@interface OrderedView : UIView @property NSMutableArray *log; @end
@implementation OrderedView
- (id<CAAction>)actionForLayer:(CALayer *)l forKey:(NSString *)e {
  if ([e hasPrefix:@"onOrder"]) [_log addObject:[NSString stringWithFormat:@"%@ %d", e, self.window != nil]];
  return [super actionForLayer:l forKey:e];
}
@end
// Layers hear when they come on the screen and when they leave it, also as part of a tree.
static void TestOrderActions(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  OrderedLayer *l = [OrderedLayer layer]; l.log = [NSMutableArray new];
  CALayer *holder = [CALayer layer]; [holder addSublayer:l];
  UIView *v = [UIView new]; [v.layer addSublayer:holder];
  [w addSubview:v];
  CHECK(!l.log.count, "%@", l.log);
  w.hidden = NO;
  CHECK([l.log isEqual:@[ kCAOnOrderIn ]], "%@", l.log);
  [v removeFromSuperview];
  CHECK(([l.log isEqual:@[ kCAOnOrderIn, kCAOnOrderOut ]]), "%@", l.log);
  [holder removeFromSuperlayer]; [holder addSublayer:l];
  CHECK(l.log.count == 2, "%@", l.log);
  // Children first, out and then in for a move, and nothing while actions are off.
  OrderedLayer *top = [OrderedLayer layer], *low = [OrderedLayer layer]; NSMutableArray *log = top.log = low.log = [NSMutableArray new];
  top.name = @"top"; low.name = @"low"; [top addSublayer:low];
  top.hidden = YES;
  [w.layer addSublayer:top];
  CHECK(([log isEqual:@[ @"low onOrderIn", @"top onOrderIn" ]]), "%@", log);
  [log removeAllObjects];
  CALayer *other = [CALayer layer]; [w.layer addSublayer:other]; [other addSublayer:top];
  CHECK(([log isEqual:@[ @"low onOrderOut", @"top onOrderOut", @"low onOrderIn", @"top onOrderIn" ]]), "%@", log);
  [top removeFromSuperlayer]; [log removeAllObjects];
  [CATransaction begin]; [CATransaction setDisableActions:YES]; [other addSublayer:top]; [CATransaction commit];
  CHECK(!log.count, "%@", log);
  [top removeFromSuperlayer];
  CHECK(([log isEqual:@[ @"low onOrderOut", @"top onOrderOut" ]]), "%@", log);
  // A view is told out while it still has its window, and in before it has one.
  OrderedView *ordered = [OrderedView new]; ordered.log = [NSMutableArray new];
  [w addSubview:ordered]; [ordered removeFromSuperview];
  CHECK(([ordered.log isEqual:@[ @"onOrderIn 0", @"onOrderOut 1" ]]), "%@", ordered.log);
  // The action it gets runs.
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"opacity"]; a.fromValue = @0; a.duration = 0.3;
  l.actions = @{kCAOnOrderIn : a};
  [w.layer addSublayer:holder];
  CHECK([l.animationKeys isEqual:@[ kCAOnOrderIn ]], "%@", l.animationKeys);
  SIMHostAdvance(0.1);
  // Taken out of a tree that has just left: its animation ends all the same.
  FadeListener *f = [FadeListener new]; f.log = [NSMutableArray new]; f.name = @"left"; a.delegate = f;
  [l addAnimation:a forKey:@"k"];
  SIMHostAdvance(0.1);
  [holder removeFromSuperlayer]; [l removeFromSuperlayer];
  SIMHostAdvance(0.1);
  CHECK(!l.animationKeys.count && [f.log.lastObject isEqual:@"left cut"], "%@ %@", l.animationKeys, f.log);
  w.hidden = YES;
}
// An animation counts from the frame that shows it first, however long the app was busy after adding it. One with a time of its own doesn't.
static void TestFreshAnimations(void) {
  extern void SIMSetClockOverride(double), SIMStartFreshAnimations(void);
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  w.hidden = NO;
  SIMHostAdvance(0.1);
  CALayer *l = [CALayer layer], *own = [CALayer layer];
  [w.layer addSublayer:l]; [w.layer addSublayer:own];
  SIMHostAdvance(0.1);
  const double now = CACurrentMediaTime();
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"opacity"];
  a.fromValue = @1; a.toValue = @0; a.duration = 0.4; a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
  [l addAnimation:a forKey:@"a"];
  a.beginTime = now;
  [own addAnimation:a forKey:@"a"];
  SIMSetClockOverride(now + 0.3);  // busy
  SIMStartFreshAnimations();
  NEAR(l.presentationLayer.opacity, 1, 0.01);
  NEAR(own.presentationLayer.opacity, 0.25, 0.01);
  SIMSetClockOverride(now + 0.5);
  SIMStartFreshAnimations();  // only once
  NEAR(l.presentationLayer.opacity, 0.5, 0.01);
  // An animator counts from there too, or it would jump when it is paused.
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
  SIMSetClockOverride(now);
  [w addSubview:v]; SIMHostAdvance(0.1);
  const double then = CACurrentMediaTime();
  UIViewPropertyAnimator *mover = [[UIViewPropertyAnimator alloc] initWithDuration:1 curve:UIViewAnimationCurveLinear animations:^{ v.alpha = 0; }];
  [mover startAnimation];
  SIMSetClockOverride(then + 0.3); SIMStartFreshAnimations();
  NEAR(mover.fractionComplete, 0, 0.001);
  SIMSetClockOverride(then + 0.7); SIMStartFreshAnimations();
  NEAR(mover.fractionComplete, 0.4, 0.001);
  [mover pauseAnimation];
  NEAR(v.layer.presentationLayer.opacity, 0.6, 0.01);
  [mover stopAnimation:YES];
  SIMSetClockOverride(now);
  [l removeAllAnimations]; [own removeAllAnimations];
  w.hidden = YES;
}
static void TestMotion(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"motion"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  CurvesPage *curves = [[CurvesPage alloc] initWithProgress:-1];
  curves.trace = YES;
  gWindow.rootViewController = curves;
  SIMHostAdvance(0.5);
  Both(dir, @"curves-start");
  SIMHostTap(Center(@"play")); SIMHostAdvance(3);
  Both(dir, @"curves-end");
  NSData *data = [NSData dataWithContentsOfFile:@MOTION_TRACE];
  NSDictionary *apple = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
  CHECK(apple.count == 6 && curves.samples.count == 6);
  for (NSString *lane in apple) {
    // Apple's animations begin a little after its clock starts, by the same time in every lane.
    double best = 1, shift = 0;
    for (double s = 0; s < 0.05; s += 0.0005) {
      double worst = 0;
      for (NSArray *p in apple[lane]) {
        double t = [p[0] doubleValue] - s;
        NSArray *a = nil, *b = nil;
        for (NSArray *q in curves.samples[lane]) { a = b; b = q; if ([q[0] doubleValue] >= t) break; }
        if (!a || t < 0.05) continue;
        double f = ([a[1] doubleValue] + ([b[1] doubleValue] - [a[1] doubleValue]) * MIN(1, (t - [a[0] doubleValue]) / ([b[0] doubleValue] - [a[0] doubleValue])));
        worst = MAX(worst, fabs(f - [p[1] doubleValue]));
      }
      if (worst < best) { best = worst; shift = s; }
    }
    printf("  %s: at most %.4f of the way from Apple's, begun %.1f ms later\n", lane.UTF8String, best, shift * 1000);
    CHECK(best < 0.01, "%@ %g", lane, best);
  }
  for (NSString *at in @[ @"0.25", @"0.50", @"0.75" ]) {
    gWindow.rootViewController = [[CurvesPage alloc] initWithProgress:at.doubleValue];
    SIMHostAdvance(1);
    Both(dir, [NSString stringWithFormat:@"curves-%@s", at]);
  }
  gWindow.rootViewController = [TransitionsPage new];
  SIMHostAdvance(0.5);
  Both(dir, @"transitions-start");
  SIMHostTap(Center(@"toggle")); SIMHostAdvance(0.3); SIMHostWritePNG([dir stringByAppendingPathComponent:@"mid-toggle.png"]); SIMHostAdvance(1);
  SIMHostTap(Center(@"expand")); SIMHostAdvance(1);
  SIMHostTap(Center(@"count")); SIMHostAdvance(0.2); SIMHostWritePNG([dir stringByAppendingPathComponent:@"mid-count.png"]); SIMHostAdvance(1);
  Both(dir, @"transitions-end");
  SIMHostTap(Center(@"toggle")); SIMHostTap(Center(@"expand")); SIMHostAdvance(1.5);
  Both(dir, @"transitions-back");
}

@interface Stops : NSObject <CAAnimationDelegate>
@property(nonatomic) int started, stopped, finished;
@end
@implementation Stops
- (void)animationDidStart:(CAAnimation *)a { _started++; }
- (void)animationDidStop:(CAAnimation *)a finished:(BOOL)f { _stopped++; _finished += f; }
@end
static double ShownAt(CALayer *l, NSString *path) { return [[l.presentationLayer valueForKeyPath:path] doubleValue]; }
static void TestCoreAnimation(void) {
  UIView *root = FreshRoot();
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 100, 50, 50)];
  v.backgroundColor = UIColor.redColor;
  [root addSubview:v];
  SIMHostAdvance(0);
  CAMediaTimingFunction *linear = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
  // A basic animation leaves the model alone and tells its delegate.
  Stops *d = [Stops new];
  CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
  b.toValue = @(M_PI / 2); b.duration = 1; b.timingFunction = linear; b.delegate = d;
  [b setValue:@"turn" forKey:@"name"];
  [v.layer addAnimation:b forKey:@"turn"];
  CHECK([[v.layer animationForKey:@"turn"] valueForKey:@"name"] && [v.layer.animationKeys isEqual:@[ @"turn" ]]);
  SIMHostAdvance(0.5);
  NEAR(ShownAt(v.layer, @"transform.rotation.z"), M_PI / 4, 0.05);
  CHECK(CGAffineTransformIsIdentity(v.transform) && d.started == 1 && d.stopped == 0);
  SIMHostAdvance(0.6);
  CHECK(d.stopped == 1 && d.finished == 1 && !v.layer.animationKeys);
  NEAR(ShownAt(v.layer, @"transform.rotation.z"), 0, 0.001);
  // Stays when told to, until removed.
  b.fillMode = kCAFillModeForwards; b.removedOnCompletion = NO; b.duration = 0.2;
  [v.layer addAnimation:b forKey:@"turn"];
  SIMHostAdvance(0.5);
  NEAR(ShownAt(v.layer, @"transform.rotation.z"), M_PI / 2, 0.001);
  CHECK(d.stopped == 2 && [v.layer animationForKey:@"turn"]);
  [v.layer removeAnimationForKey:@"turn"];
  NEAR(ShownAt(v.layer, @"transform.rotation.z"), 0, 0.001);
  CHECK(d.stopped == 2 && !v.layer.animationKeys);
  // Keyframes, by value and along a path.
  CAKeyframeAnimation *k = [CAKeyframeAnimation animationWithKeyPath:@"position.x"];
  k.values = @[ @0, @100, @50 ]; k.keyTimes = @[ @0, @0.5, @1 ]; k.duration = 1; k.additive = YES;
  [v.layer addAnimation:k forKey:nil];
  SIMHostAdvance(0.25); NEAR(ShownAt(v.layer, @"position.x"), 75, 4);
  SIMHostAdvance(0.5); NEAR(ShownAt(v.layer, @"position.x"), 100, 4);
  SIMHostAdvance(0.5); NEAR(ShownAt(v.layer, @"position.x"), 25, 0.01);
  CAKeyframeAnimation *p = [CAKeyframeAnimation animationWithKeyPath:@"position"];
  p.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(100, 200, 100, 100)].CGPath;
  p.calculationMode = kCAAnimationPaced; p.duration = 1;
  [v.layer addAnimation:p forKey:@"round"];
  for (int i = 0; i < 4; i++) {
    SIMHostAdvance(0.2);
    CGPoint at = ((CALayer *)v.layer.presentationLayer).position;
    NEAR(hypot(at.x - 150, at.y - 250), 50, 0.3);
  }
  SIMHostAdvance(0.3);
  // A group whose members come one after the other.
  CABasicAnimation *g1 = [CABasicAnimation animationWithKeyPath:@"opacity"], *g2 = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
  g1.toValue = @0; g1.duration = 0.5; g1.fillMode = kCAFillModeForwards; g1.timingFunction = linear;
  g2.toValue = @3; g2.beginTime = 0.5; g2.duration = 0.5; g2.timingFunction = linear;
  CAAnimationGroup *g = [CAAnimationGroup animation];
  g.animations = @[ g1, g2 ]; g.duration = 1; g.delegate = d;
  [v.layer addAnimation:g forKey:@"g"];
  SIMHostAdvance(0.25); NEAR(ShownAt(v.layer, @"opacity"), 0.5, 0.05); NEAR(ShownAt(v.layer, @"transform.scale"), 1, 0.01);
  SIMHostAdvance(0.5); NEAR(ShownAt(v.layer, @"opacity"), 0, 0.01); NEAR(ShownAt(v.layer, @"transform.scale"), 2, 0.1);
  SIMHostAdvance(0.5); CHECK(d.stopped == 3);
  [v.layer setValue:@(M_PI / 6) forKeyPath:@"transform.rotation.z"]; [v.layer setValue:@2 forKeyPath:@"transform.scale"];
  NEAR(v.transform.a, 2 * cos(M_PI / 6), 1e-6); NEAR(v.transform.b, 2 * sin(M_PI / 6), 1e-6);
  v.transform = CGAffineTransformIdentity;
  [v.layer setValue:@60 forKeyPath:@"bounds.size.width"];
  NEAR(v.bounds.size.width, 60, 0); NEAR(v.bounds.size.height, 50, 0);
  v.frame = CGRectMake(0, 100, 50, 50);
  // A spring's length follows from its numbers.
  CASpringAnimation *s = [[CASpringAnimation alloc] initWithPerceptualDuration:0.5 bounce:0.25];
  NEAR(s.perceptualDuration, 0.5, 0.001); NEAR(s.bounce, 0.25, 0.001);
  CHECK(s.settlingDuration > 0.5 && s.settlingDuration < 2);
  // A layer of its own animates by itself, a view's doesn't.
  CALayer *own = [CALayer layer];
  own.frame = CGRectMake(0, 300, 20, 20);
  [root.layer addSublayer:own];
  SIMHostAdvance(0.1);
  __block int done = 0;
  own.position = CGPointMake(110, 310);
  v.layer.position = CGPointMake(200, 125);
  NEAR(ShownAt(v.layer, @"position.x"), 200, 0);
  SIMHostAdvance(0.12);
  CHECK(ShownAt(own, @"position.x") > 15 && ShownAt(own, @"position.x") < 105, "%g", ShownAt(own, @"position.x"));
  SIMHostAdvance(0.3);
  NEAR(ShownAt(own, @"position.x"), 110, 0);
  [CATransaction begin];
  CATransaction.disableActions = YES;
  own.position = CGPointMake(10, 310);
  [CATransaction commit];
  NEAR(ShownAt(own, @"position.x"), 10, 0);
  [CATransaction begin];
  CATransaction.animationDuration = 1;
  CATransaction.completionBlock = ^{ done++; };
  own.position = CGPointMake(110, 310);
  [CATransaction commit];
  SIMHostAdvance(0.6); CHECK(done == 0);
  SIMHostAdvance(0.6); CHECK(done == 1);
  // Pausing and going on, as Apple's sample code does it.
  [UIView animateWithDuration:1 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{ v.center = CGPointMake(300, 125); } completion:nil];
  SIMHostAdvance(0.5);
  v.layer.timeOffset = [v.layer convertTime:CACurrentMediaTime() fromLayer:nil];
  v.layer.speed = 0;
  double x = ShownAt(v.layer, @"position.x");
  NEAR(x, 250, 3);
  SIMHostAdvance(2);
  NEAR(ShownAt(v.layer, @"position.x"), x, 0.01);
  double paused = v.layer.timeOffset;
  v.layer.speed = 1; v.layer.timeOffset = 0; v.layer.beginTime = 0;
  v.layer.beginTime = [v.layer convertTime:CACurrentMediaTime() fromLayer:nil] - paused;
  NEAR(ShownAt(v.layer, @"position.x"), x, 0.01);
  SIMHostAdvance(0.25);
  NEAR(ShownAt(v.layer, @"position.x"), x + 25, 2);
  SIMHostAdvance(1);
}
static void TestAnimator(void) {
  UIView *root = FreshRoot();
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 100, 50, 50)];
  v.backgroundColor = UIColor.redColor;
  [root addSubview:v];
  SIMHostAdvance(0);
  __block NSInteger ended = -1;
  UIViewPropertyAnimator *(^make)(void) = ^{
    v.center = CGPointMake(25, 125);
    ended = -1;
    UIViewPropertyAnimator *a = [[UIViewPropertyAnimator alloc] initWithDuration:1 curve:UIViewAnimationCurveLinear animations:^{ v.center = CGPointMake(125, 125); }];
    [a addCompletion:^(UIViewAnimatingPosition p) { ended = p; }];
    return a;
  };
  UIViewPropertyAnimator *a = make();
  CHECK(a.state == UIViewAnimatingStateInactive);
  [a startAnimation];
  SIMHostAdvance(0.5);
  NEAR(a.fractionComplete, 0.5, 0.03); NEAR(ShownAt(v.layer, @"position.x"), 75, 3);
  [a pauseAnimation];
  SIMHostAdvance(1);
  NEAR(ShownAt(v.layer, @"position.x"), 75, 3); CHECK(!a.running && a.state == UIViewAnimatingStateActive && ended == -1);
  a.fractionComplete = 0.2;
  SIMHostAdvance(0); NEAR(ShownAt(v.layer, @"position.x"), 45, 0.01);
  [a startAnimation];
  SIMHostAdvance(0.4); NEAR(ShownAt(v.layer, @"position.x"), 85, 3);
  a.reversed = YES;
  SIMHostAdvance(0.3); NEAR(ShownAt(v.layer, @"position.x"), 55, 4);
  SIMHostAdvance(1);
  CHECK(ended == UIViewAnimatingPositionStart, "%ld", (long)ended); NEAR(v.center.x, 25, 0);
  a = make();
  [a startAnimation]; SIMHostAdvance(0.5);
  [a stopAnimation:NO];
  CHECK(a.state == UIViewAnimatingStateStopped);
  [a finishAnimationAtPosition:UIViewAnimatingPositionCurrent];
  NEAR(v.center.x, 75, 3); CHECK(ended == UIViewAnimatingPositionCurrent && a.state == UIViewAnimatingStateInactive);
  a = make();
  [a startAnimation]; SIMHostAdvance(1.2);
  CHECK(ended == UIViewAnimatingPositionEnd && !a.running); NEAR(v.center.x, 125, 0);
  // Keyframes: across in the first half, down in the second.
  v.center = CGPointMake(25, 125);
  __block int done = 0;
  [UIView animateKeyframesWithDuration:1 delay:0 options:(UIViewKeyframeAnimationOptions)UIViewAnimationOptionCurveLinear animations:^{
    [UIView addKeyframeWithRelativeStartTime:0 relativeDuration:0.5 animations:^{ v.center = CGPointMake(125, 125); }];
    [UIView addKeyframeWithRelativeStartTime:0.5 relativeDuration:0.5 animations:^{ v.center = CGPointMake(125, 325); }];
  } completion:^(BOOL f) { done = f; }];
  SIMHostAdvance(0.25); NEAR(ShownAt(v.layer, @"position.x"), 75, 4); NEAR(ShownAt(v.layer, @"position.y"), 125, 0.01);
  SIMHostAdvance(0.5); NEAR(ShownAt(v.layer, @"position.x"), 125, 0.01); NEAR(ShownAt(v.layer, @"position.y"), 225, 8);
  SIMHostAdvance(0.5); CHECK(done == 1);
  // Changing one view for another.
  UIView *w = [[UIView alloc] initWithFrame:v.frame];
  done = 0;
  [UIView transitionFromView:v toView:w duration:0.4 options:UIViewAnimationOptionTransitionFlipFromLeft completion:^(BOOL f) { done = f; }];
  CHECK(!v.superview && w.superview == root && !done);
  SIMHostAdvance(0.6); CHECK(done == 1);
  CHECK([w snapshotViewAfterScreenUpdates:YES].bounds.size.width == 50);
  // A snapshot made lower keeps its size with a content mode that says so: here only the red upper half is left.
  UIView *two = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)], *low = [[UIView alloc] initWithFrame:CGRectMake(0, 20, 40, 20)];
  two.backgroundColor = UIColor.redColor; low.backgroundColor = UIColor.blueColor; [two addSubview:low];
  UIView *cut = [two snapshotViewAfterScreenUpdates:YES];
  cut.clipsToBounds = YES; cut.contentMode = UIViewContentModeTop; cut.frame = CGRectMake(0, 0, 40, 20);
  UIImage *seen = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 20)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [cut drawViewHierarchyInRect:cut.bounds afterScreenUpdates:YES]; }];
  int bottom = (int)CGImageGetHeight(seen.CGImage) - 4;
  CHECK(PixelAt(seen, 20, 4, 0) > 0.8 && PixelAt(seen, 20, bottom, 0) > 0.8 && PixelAt(seen, 20, bottom, 2) < 0.4, "%f %f", PixelAt(seen, 20, bottom, 0), PixelAt(seen, 20, bottom, 2));
}

@interface Tag : UIView
@property(nonatomic) CGFloat size UI_APPEARANCE_SELECTOR;
@end
@implementation Tag
@end
// What Objective-C pods lean on.
typedef NS_ERROR_ENUM(NSCocoaErrorDomain, SampleError) { SampleErrorOne = 1 };
@interface Keys : UIViewController
@property(nonatomic) NSMutableArray *heard;
@end
@implementation Keys
- (NSArray *)keyCommands { return @[ [UIKeyCommand keyCommandWithInput:UIKeyInputUpArrow modifierFlags:0 action:@selector(up:)], [UIKeyCommand keyCommandWithInput:@"n" modifierFlags:UIKeyModifierCommand action:@selector(up:)] ]; }
- (void)up:(UIKeyCommand *)c { [self.heard addObject:c.input]; }
- (void)fromMenu:(UIKeyCommand *)c { [self.heard addObject:c.title]; }
@end
@interface MenuApp : UIResponder <UIApplicationDelegate>
@end
@implementation MenuApp
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)b {
  [b removeMenuForIdentifier:UIMenuFormat];
  CHECK(![b menuForIdentifier:UIMenuFormat] && ![b menuForIdentifier:UIMenuFont] && [b menuForIdentifier:UIMenuUndoRedo]);
  UIKeyCommand *k = [UIKeyCommand commandWithTitle:@"Restart" image:nil action:@selector(fromMenu:) input:@"R" modifierFlags:0 propertyList:nil];
  [b replaceChildrenOfMenuForIdentifier:UIMenuFile fromChildrenBlock:^(NSArray *old) { return [@[ k ] arrayByAddingObjectsFromArray:old]; }];
  CHECK([b menuForIdentifier:UIMenuFile].children.firstObject == k && [b menuForIdentifier:UIMenuClose]);
  UIMenu *mine = [UIMenu menuWithTitle:@"Mine" image:nil identifier:@"mine" options:0 children:@[]];
  [b insertSiblingMenu:mine afterMenuForIdentifier:UIMenuFile];
  CHECK([b menuForIdentifier:@"mine"] == mine);
}
@end
static UILabel *LabelNamed(UIView *v, NSString *t) {
  if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqual:t]) return (UILabel *)v;
  for (UIView *s in v.subviews) { UILabel *l = LabelNamed(s, t); if (l) return l; }
  return nil;
}
static void TestBarItemAppearance(void) {
  [[UIBarButtonItem appearance] setTitleTextAttributes:@{NSForegroundColorAttributeName : UIColor.redColor, NSFontAttributeName : [UIFont systemFontOfSize:12]} forState:UIControlStateNormal];
  UIViewController *c = [UIViewController new];
  UIBarButtonItem *a = [[UIBarButtonItem alloc] initWithTitle:@"One" style:UIBarButtonItemStylePlain target:nil action:NULL], *b = [[UIBarButtonItem alloc] initWithTitle:@"Two" style:UIBarButtonItemStylePlain target:nil action:NULL];
  [b setTitleTextAttributes:@{NSForegroundColorAttributeName : UIColor.greenColor} forState:UIControlStateNormal];
  c.navigationItem.rightBarButtonItems = @[ a, b ];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:c];
  SIMHostAdvance(0.1);
  UILabel *one = LabelNamed(gWindow, @"One"), *two = LabelNamed(gWindow, @"Two");
  CHECK([one.textColor isEqual:UIColor.redColor] && one.font.pointSize == 12 && one.frame.size.height < 18);
  CHECK([two.textColor isEqual:UIColor.greenColor] && two.font.pointSize == 12);
  [[UIBarButtonItem appearance] setTitleTextAttributes:nil forState:UIControlStateNormal];
}
static void TestKeys(void) {
  Keys *k = [Keys new];
  k.heard = [NSMutableArray new];
  gWindow.rootViewController = k;
  id<UIApplicationDelegate> old = UIApplication.sharedApplication.delegate;
  MenuApp *app = [MenuApp new];
  UIApplication.sharedApplication.delegate = app;
  [UIMenuSystem.mainSystem setNeedsRebuild];
  SIMHostKey(@"up"); SIMHostKey(@"down"); SIMHostType(@"nr");
  CHECK(([k.heard isEqual:@[ UIKeyInputUpArrow, @"Restart" ]]), "%s", k.heard.description.UTF8String);
  // A configuration says what is there at first, and its handler is asked instead of the app.
  UIMainMenuSystemConfiguration *menus = [UIMainMenuSystemConfiguration new];
  menus.printingPreference = UIMenuSystemElementGroupPreferenceRemoved; menus.findingPreference = UIMenuSystemElementGroupPreferenceIncluded;
  menus.findingConfiguration.style = UIMenuSystemFindElementGroupConfigurationStyleSearch;
  __block int asked = 0;
  [UIMainMenuSystem.sharedSystem setBuildConfiguration:menus buildHandler:^(id<UIMenuBuilder> b) {
    if (b.system == UIMenuSystem.mainSystem && ![b menuForIdentifier:UIMenuPrint] && [b menuForIdentifier:UIMenuFind]) asked++;
  }];
  SIMHostType(@"r"); SIMHostType(@"r");
  CHECK(k.heard.count == 2 && asked == 1, "%d", asked);
  [UIMainMenuSystem.sharedSystem setBuildConfiguration:[UIMainMenuSystemConfiguration new] buildHandler:nil];
  UIApplication.sharedApplication.delegate = old;
  [UIMenuSystem.mainSystem setNeedsRebuild];

  UIView *root = FreshRoot();
  Probe *p = [Probe new];
  for (int i = 0; i < 4; i++) {
    UISwipeGestureRecognizer *g = [[UISwipeGestureRecognizer alloc] initWithTarget:p action:@selector(swiped:)];
    CHECK(g.direction == UISwipeGestureRecognizerDirectionRight);
    g.direction = 1 << i;
    [root addGestureRecognizer:g];
  }
  CGPoint c = CGPointMake(200, 400);
  CGPoint ends[] = {{320, 410}, {80, 390}, {210, 280}, {190, 520}};
  for (int i = 0; i < 4; i++) {
    SIMHostSwipe(c, ends[i], 0.2);
    CHECK(p.swipe == 1 << i && p.swipes == i + 1, "%d: %d %d", i, (int)p.swipe, p.swipes);
  }
  SIMHostSwipe(c, CGPointMake(220, 400), 0.2);  // too short
  SIMHostSwipe(c, CGPointMake(320, 400), 2);    // too slow
  SIMHostSwipe(c, CGPointMake(300, 490), 0.2);  // aslant
  CHECK(p.swipes == 4, "%d", p.swipes);
}
static void TestPods(void) {
  UIView *root = FreshRoot();
  UIView *a = Auto(root, [UIView new]), *b = Auto(root, [UIView new]);
  NSMutableArray *all = [NSMutableArray new];
  NSDictionary *views = NSDictionaryOfVariableBindings(a, b);
  CHECK(views[@"a"] == a && views[@"b"] == b);
  [all addObjectsFromArray:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-20-[a(>=50,==b)]-gap-[b]-(20)-|" options:NSLayoutFormatAlignAllTop metrics:@{ @"gap" : @12 } views:views]];
  [all addObjectsFromArray:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-100-[a(40@900)]" options:0 metrics:nil views:views]];
  [all addObjectsFromArray:[NSLayoutConstraint constraintsWithVisualFormat:@"V:[b(==a)]" options:0 metrics:nil views:views]];
  CHECK(all.count == 9, "%d", (int)all.count);
  [NSLayoutConstraint activateConstraints:all];
  SIMHostAdvance(0);
  CGFloat w = (root.bounds.size.width - 52) / 2;
  FRAME(a, 20, 100, w, 40); FRAME(b, 32 + w, 100, w, 40);
  BOOL threw = NO;
  @try { [NSLayoutConstraint constraintsWithVisualFormat:@"H:|-[c]" options:0 metrics:nil views:views]; } @catch (NSException *e) { threw = YES; }
  CHECK(threw);
  UIViewController *vc = gWindow.rootViewController;
  UIView *c = Auto(vc.view, [UIView new]);
  [NSLayoutConstraint activateConstraints:@[
    [NSLayoutConstraint constraintWithItem:c attribute:NSLayoutAttributeTop relatedBy:NSLayoutRelationEqual toItem:vc.topLayoutGuide attribute:NSLayoutAttributeBottom multiplier:1 constant:0],
    [c.bottomAnchor constraintEqualToAnchor:vc.bottomLayoutGuide.topAnchor],
  ]];
  SIMHostAdvance(0);
  UIEdgeInsets safe = vc.view.safeAreaInsets;
  NEAR(c.frame.origin.y, safe.top, 0); NEAR(CGRectGetMaxY(c.frame), vc.view.bounds.size.height - safe.bottom, 0.001);
  NEAR(vc.topLayoutGuide.length, safe.top, 0);

  [Tag appearance].size = 7;
  [Tag appearanceWhenContainedInInstancesOfClasses:@[ [UIScrollView class] ]].size = 9;
  [Tag appearance].backgroundColor = UIColor.redColor;
  Tag *t = [Tag new], *in = [Tag new];
  UIScrollView *s = [UIScrollView new];
  [root addSubview:t]; [s addSubview:in]; [root addSubview:s];
  CHECK(t.size == 7 && in.size == 9 && [t.backgroundColor isEqual:UIColor.redColor]);
  __unused int nothing;
}

@interface CountedItems : NSObject <UICollectionViewDataSource>
@end
@implementation CountedItems
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 4; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p { return [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p]; }
@end
// The steps of test-apps/12-text-uikit/flow.json, then what it doesn't touch.
static void TapKeys(NSString *text) {
  for (NSUInteger i = 0; i < text.length; i++) {
    NSString *c = [text substringWithRange:NSMakeRange(i, 1)];
    if ([c isEqual:@"\n"]) { SIMHostTap(Center(@"Return")); SIMHostAdvance(0.1); continue; }
    if ([c isEqual:@" "]) c = @"space";
    else if (!SIMHostFindElement(c)) {
      BOOL shows = SIMHostFindElement(@"shift") != nil, letter = [NSCharacterSet.letterCharacterSet characterIsMember:[c characterAtIndex:0]];
      SIMHostTap(Center(letter ? (shows ? @"shift" : @"letters") : @"numbers")); SIMHostAdvance(0.1);
      if (letter && !SIMHostFindElement(c)) { SIMHostTap(Center(@"shift")); SIMHostAdvance(0.1); }
    }
    CHECK(SIMHostFindElement(c), "no key %@", c);
    SIMHostTap(Center(c)); SIMHostAdvance(0.1);
  }
}
static void TestOldNames(void) {
  UIFont *f = [UIFont systemFontOfSize:17];
  CGSize one = [@"Hello there" sizeWithFont:f], two = [@"Hello there" sizeWithFont:f constrainedToSize:CGSizeMake(60, 100) lineBreakMode:NSLineBreakByWordWrapping];
  CHECK(one.height < 25 && two.width <= 60 && two.height > 1.5 * one.height, "%f %f", two.width, two.height);
  NSMutableData *data = [NSMutableData new];
  NSKeyedArchiver *a = [[NSKeyedArchiver alloc] initForWritingWithMutableData:data];
  [a encodeCGSize:CGSizeMake(3, 4.5) forKey:@"s"]; [a encodeCGRect:CGRectMake(1, 2, 3, 4) forKey:@"r"]; [a finishEncoding];
  NSKeyedUnarchiver *u = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
  CHECK([u decodeCGSizeForKey:@"s"].height == 4.5 && CGRectEqualToRect([u decodeCGRectForKey:@"r"], CGRectMake(1, 2, 3, 4)) && [u decodeCGPointForKey:@"none"].x == 0);
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(0, 0, 200, 80)];
  v.text = @"ab";
  [v setMarkedText:@"xyz" selectedRange:NSMakeRange(1, 0)];
  CHECK([v.text isEqual:@"abxyz"] && v.markedTextRange && v.selectedRange.location == 3);
  [v setMarkedText:@"q" selectedRange:NSMakeRange(1, 0)];
  CHECK([v.text isEqual:@"abq"], "%@", v.text);
  [v unmarkText];
  CHECK(!v.markedTextRange && [v.text isEqual:@"abq"]);
  UICollectionViewFlowLayout *small = [UICollectionViewFlowLayout new], *large = [UICollectionViewFlowLayout new];
  small.itemSize = CGSizeMake(50, 50); large.itemSize = CGSizeMake(100, 100);
  UICollectionViewTransitionLayout *t = [[UICollectionViewTransitionLayout alloc] initWithCurrentLayout:small nextLayout:large];
  CountedItems *items = [CountedItems new];
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 300, 300) collectionViewLayout:t];
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  c.dataSource = items;
  t.transitionProgress = 0.5;
  [c layoutIfNeeded];
  CHECK([c cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame.size.width == 75, "%f", [c cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame.size.width);
  UICollectionViewCell *stored = [[UICollectionViewCell alloc] initWithFrame:CGRectMake(0, 0, 50, 50)];
  stored.contentView.autoresizingMask = UIViewAutoresizingNone;  // as storyboards have it
  stored.frame = CGRectMake(0, 0, 80, 120);
  [stored layoutIfNeeded];
  CHECK(stored.contentView.frame.size.height == 120);
}
@interface Bubble : UIView <UIEditMenuInteractionDelegate>
@end
@implementation Bubble
- (BOOL)canBecomeFirstResponder { return YES; }
- (void)copy:(id)s { UIPasteboard.generalPasteboard.string = @"bubble"; }
- (void)translate:(id)s { UIPasteboard.generalPasteboard.string = @"translated"; }
- (UIMenu *)editMenuInteraction:(UIEditMenuInteraction *)i menuForConfiguration:(UIEditMenuConfiguration *)c suggestedActions:(NSArray *)a {
  NSMutableArray *all = [a mutableCopy];
  for (int n = 0; n < 6; n++) [all addObject:[UIAction actionWithTitle:[NSString stringWithFormat:@"Action %d", n] image:nil identifier:nil handler:^(UIAction *x) { UIPasteboard.generalPasteboard.string = x.title; }]];
  return [UIMenu menuWithChildren:all];
}
@end
@interface EditRows : UITableViewController
@property(nonatomic) NSMutableArray<NSMutableArray *> *rows;
@end
@implementation EditRows
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Rows";
  self.navigationItem.rightBarButtonItem = self.editButtonItem;
  self.toolbarItems = @[ [[UIBarButtonItem alloc] initWithTitle:@"Tool" style:0 target:self action:@selector(tool)] ];
}
- (void)tool { [_rows[0] insertObject:@"tooled" atIndex:0]; [self.tableView insertRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:0 inSection:0] ] withRowAnimation:UITableViewRowAnimationAutomatic]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return (NSInteger)_rows.count; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows[s].count; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return s ? @"Second" : nil; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"r"] ?: [[UITableViewCell alloc] initWithStyle:0 reuseIdentifier:@"r"];
  c.textLabel.text = _rows[p.section][p.row];
  c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
  return c;
}
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)e forRowAtIndexPath:(NSIndexPath *)p {
  if (e == UITableViewCellEditingStyleDelete) { [_rows[p.section] removeObjectAtIndex:p.row]; [t deleteRowsAtIndexPaths:@[ p ] withRowAnimation:UITableViewRowAnimationAutomatic]; }
}
- (UISwipeActionsConfiguration *)tableView:(UITableView *)t leadingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)p {
  UIContextualAction *a = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Pin" handler:^(UIContextualAction *x, UIView *s, void (^done)(BOOL)) { UIPasteboard.generalPasteboard.string = @"pinned"; done(YES); }];
  UIContextualAction *b = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Flag" handler:^(UIContextualAction *x, UIView *s, void (^done)(BOOL)) { done(YES); }];
  return [UISwipeActionsConfiguration configurationWithActions:@[ a, b ]];
}
- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)a toIndexPath:(NSIndexPath *)b {
  id x = _rows[a.section][a.row];
  [_rows[a.section] removeObjectAtIndex:a.row];
  [_rows[b.section] insertObject:x atIndex:b.row];
}
@end
static void DragRow(CGPoint a, CGPoint b) {
  SIMHostTouch(UITouchPhaseBegan, 0, a); SIMHostAdvance(0.1);
  for (int i = 1; i <= 10; i++) { SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(a.x + (b.x - a.x) * i / 10, a.y + (b.y - a.y) * i / 10)); SIMHostAdvance(1 / 60.0); }
  SIMHostAdvance(0.4);
}
// Contents that change by themselves, as an IOSurface does
@interface LivePicture : NSObject { @public uint64_t _changes; NSMutableArray *_asked; } @end
@implementation LivePicture
- (instancetype)init { if ((self = [super init])) _asked = [NSMutableArray new]; return self; }
- (uint64_t)simChanges { return _changes; }
- (CGImageRef)simCopyImageIn:(CGRect)unit { [_asked addObject:NSStringFromCGRect(unit)]; return NULL; }
@end
static void TestLiveContents(NSString *root) {
  UIView *r = FreshRoot();
  LivePicture *p = [LivePicture new];
  CALayer *l = [CALayer layer];
  l.frame = CGRectMake(0, 0, 50, 50);
  l.contentsRect = CGRectMake(0, 0, 0.5, 1);
  l.contents = (id)p;
  [r.layer addSublayer:l];
  SIMHostAdvance(0.1);
  CHECK([p->_asked isEqual:@[ @"{{0, 0}, {0.5, 1}}" ]] && l.contents == (id)p, "%@", p->_asked);  // once, as nothing changed
  p->_changes++; SIMHostAdvance(0.1);
  l.contentsRect = CGRectMake(0.5, 0, 0.5, 1); SIMHostAdvance(0.1);
  CHECK(p->_asked.count == 3 && [p->_asked[2] isEqual:@"{{0.5, 0}, {0.5, 1}}"], "%@", p->_asked);
  l.contents = nil; p->_changes++; SIMHostAdvance(0.1);
  CHECK(p->_asked.count == 3 && CGRectEqualToRect(l.contentsRect, CGRectMake(0.5, 0, 0.5, 1)));
  [l removeFromSuperlayer];
  // Glass that goes away while a finger is on it
  @autoreleasepool {
    UIGlassEffect *e = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]; e.interactive = YES;
    UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:e];
    v.frame = CGRectMake(100, 300, 60, 60);
    [r addSubview:v]; SIMHostAdvance(0.1);
    SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(130, 330)); SIMHostAdvance(0.1);
    [v removeFromSuperview]; v = nil; SIMHostAdvance(0.5);
  }
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(130, 330)); SIMHostAdvance(0.5);
}
static void TestTableEditing(NSString *root) {
  UIView *r = FreshRoot();
  EditRows *v = [[EditRows alloc] initWithStyle:UITableViewStylePlain];
  v.rows = [@[ [@[ @"One", @"Two", @"Three", @"Four" ] mutableCopy], [@[ @"Five", @"Six" ] mutableCopy] ] mutableCopy];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:v];
  UIWindow *w = r.window;
  UIViewController *before = w.rootViewController;
  w.rootViewController = n; SIMHostAdvance(0.2);
  CGFloat low = v.tableView.adjustedContentInset.bottom;
  CHECK(n.toolbarHidden && !SIMHostFindElement(@"Tool"));
  [n setToolbarHidden:NO animated:YES]; SIMHostAdvance(0.5);
  CHECK(v.tableView.adjustedContentInset.bottom == low + 49 && SIMHostFindElement(@"Tool"), "%g after %g", v.tableView.adjustedContentInset.bottom, low);  // measured on iOS 18.0
  CHECK(CGRectGetMaxY(n.toolbar.frame) == w.bounds.size.height - w.safeAreaInsets.bottom);
  SIMHostTap(Center(@"Tool")); SIMHostAdvance(0.5);
  CHECK([v.rows[0][0] isEqual:@"tooled"] && SIMHostFindElement(@"tooled"));
  CHECK(!SIMHostFindElement(@"Remove tooled"));
  SIMHostTap(Center(@"Edit")); SIMHostAdvance(0.5);
  CHECK(v.editing && v.tableView.editing && SIMHostFindElement(@"Remove tooled") && SIMHostFindElement(@"Done") && SIMHostFindElement(@"Reorder One"));
  UITableViewCell *one = [v.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:0]];
  CHECK(one.editing && one.contentView.frame.origin.x == 40 && one.editingStyle == UITableViewCellEditingStyleDelete);
  WriteOutput(root, @"table-editing");
  // The minus of the first row opens its delete button.
  SIMHostTap(Center(@"Remove tooled")); SIMHostAdvance(0.5);
  SIMHostTap(Center(@"Delete")); SIMHostAdvance(0.6);
  CHECK(v.rows[0].count == 4 && !SIMHostFindElement(@"tooled") && !SIMHostFindElement(@"Delete"));
  // One goes under Three.
  CGPoint a = Center(@"Reorder One"), b = Center(@"Reorder Three");
  DragRow(a, b);
  CHECK([v.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:0]].center.y < b.y - 60);
  WriteOutput(root, @"table-moving");
  SIMHostTouch(UITouchPhaseEnded, 0, b); SIMHostAdvance(0.5);
  CHECK([v.rows[0] isEqual:(@[ @"Two", @"Three", @"One", @"Four" ])]);
  CHECK(fabs(Center(@"Reorder One").y - b.y) < 0.5 && one.layer.zPosition == 0);
  // And into the second section, above Six.
  b = Center(@"Reorder Six");
  DragRow(Center(@"Reorder One"), CGPointMake(b.x, b.y - 15));
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(b.x, b.y - 15)); SIMHostAdvance(0.5);
  CHECK([v.rows[0] isEqual:(@[ @"Two", @"Three", @"Four" ])] && [v.rows[1] isEqual:(@[ @"Five", @"One", @"Six" ])]);
  CHECK(Center(@"Reorder Five").y < Center(@"Reorder One").y && Center(@"Reorder One").y < Center(@"Reorder Six").y);
  // Back to the first place of all.
  DragRow(Center(@"Reorder One"), CGPointMake(b.x, Center(@"Reorder Two").y - 5));
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(b.x, 160)); SIMHostAdvance(0.5);
  CHECK([v.rows[0] isEqual:(@[ @"One", @"Two", @"Three", @"Four" ])]);
  SIMHostSwipe(Center(@"One"), CGPointMake(Center(@"One").x + 150, Center(@"One").y), 0.3); SIMHostAdvance(0.5);
  CHECK(!SIMHostFindElement(@"Pin"));  // not while editing
  SIMHostTap(Center(@"Done")); SIMHostAdvance(0.5);
  SIMHostSwipe(Center(@"One"), CGPointMake(Center(@"One").x + 150, Center(@"One").y), 0.3); SIMHostAdvance(0.5);
  CHECK(SIMHostFindElement(@"Pin") && SIMHostFindElement(@"Flag") && Center(@"Pin").x < Center(@"Flag").x && Center(@"One").x > 164);
  WriteOutput(root, @"table-leading");
  SIMHostTap(Center(@"Pin")); SIMHostAdvance(0.5);
  CHECK([UIPasteboard.generalPasteboard.string isEqual:@"pinned"] && !SIMHostFindElement(@"Pin"));
  CHECK(!v.tableView.editing && !SIMHostFindElement(@"Remove") && one.contentView.frame.origin.x == 0 && SIMHostFindElement(@"chevron"));
  // Circles to pick several rows with.
  v.tableView.allowsMultipleSelectionDuringEditing = YES;
  [v setEditing:YES animated:NO]; SIMHostAdvance(0.2);
  SIMHostTap(Center(@"Two")); SIMHostTap(Center(@"Four")); SIMHostAdvance(0.2);
  CHECK(v.tableView.indexPathsForSelectedRows.count == 2 && SIMHostFindElement(@"Selected") && SIMHostFindElement(@"Not selected"));
  WriteOutput(root, @"table-picking");
  SIMHostTap(Center(@"Two")); SIMHostAdvance(0.2);
  CHECK(v.tableView.indexPathsForSelectedRows.count == 1);
  [v setEditing:NO animated:NO];
  CHECK(!v.tableView.indexPathsForSelectedRows);
  [n setToolbarHidden:YES animated:YES]; SIMHostAdvance(0.5);
  CHECK(n.toolbar.hidden && v.tableView.adjustedContentInset.bottom == low);
  w.rootViewController = before; SIMHostAdvance(0.2);
}
// Slides the new page in from below, or the old one out.
@interface Slider : NSObject <UIViewControllerAnimatedTransitioning, UINavigationControllerDelegate, UIViewControllerTransitioningDelegate>
@property(nonatomic) UIPercentDrivenInteractiveTransition *hand;
@property(nonatomic) BOOL back;
@property(nonatomic) int ended;
@end
@implementation Slider
- (NSTimeInterval)transitionDuration:(id)c { return 0.4; }
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)c {
  UIView *from = [c viewForKey:UITransitionContextFromViewKey], *to = [c viewForKey:UITransitionContextToViewKey], *box = c.containerView;
  CGFloat h = box.bounds.size.height;
  if (to) { if (_back) [box insertSubview:to belowSubview:from]; else [box addSubview:to]; to.frame = [c finalFrameForViewController:[c viewControllerForKey:UITransitionContextToViewControllerKey]]; }
  UIView *moves = _back ? from : to;
  if (!_back) moves.transform = CGAffineTransformMakeTranslation(0, h);
  [UIView animateWithDuration:0.4 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{ moves.transform = self.back ? CGAffineTransformMakeTranslation(0, h) : CGAffineTransformIdentity; } completion:^(BOOL f) {
    moves.transform = CGAffineTransformIdentity;
    [c completeTransition:!c.transitionWasCancelled];
  }];
}
- (void)animationEnded:(BOOL)done { _ended = done ? 1 : -1; }
- (id)navigationController:(UINavigationController *)n animationControllerForOperation:(UINavigationControllerOperation)o fromViewController:(UIViewController *)a toViewController:(UIViewController *)b { _back = o == UINavigationControllerOperationPop; return self; }
- (id)navigationController:(UINavigationController *)n interactionControllerForAnimationController:(id)a { return _hand; }
- (id)animationControllerForPresentedController:(UIViewController *)p presentingController:(UIViewController *)q sourceController:(UIViewController *)s { _back = NO; return self; }
- (id)animationControllerForDismissedController:(UIViewController *)d { _back = YES; return self; }
- (id)interactionControllerForDismissal:(id)a { return _hand; }
@end
// A side menu: the page behind goes into the stage as well, and slides away without being covered.
@interface PushedMenu : Slider
@end
@implementation PushedMenu
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)c {
  BOOL back = self.back;
  UIView *page = [c viewControllerForKey:back ? UITransitionContextToViewControllerKey : UITransitionContextFromViewControllerKey].view;
  UIView *menu = [c viewControllerForKey:back ? UITransitionContextFromViewControllerKey : UITransitionContextToViewControllerKey].view;
  if (!back) { [c.containerView addSubview:page]; [c.containerView addSubview:menu]; menu.frame = CGRectMake(0, 0, 250, c.containerView.bounds.size.height); menu.layer.zPosition = -1; }
  [UIView animateWithDuration:0.4 animations:^{ page.transform = back ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(250, 0); }
                   completion:^(BOOL f) { [c completeTransition:!c.transitionWasCancelled]; }];
}
@end
static void TestSideMenuGivenUp(void) {
  UIViewController *a = [UIViewController new], *b = [UIViewController new];
  gWindow.rootViewController = a;
  SIMHostAdvance(0);
  UIView *home = a.view.superview;
  PushedMenu *d = [PushedMenu new];
  b.modalPresentationStyle = UIModalPresentationOverFullScreen;
  b.transitioningDelegate = d;
  [a presentViewController:b animated:YES completion:nil];
  SIMHostAdvance(1);
  CHECK(d.ended == 1 && a.view.superview == b.view.superview && a.view.superview != home);
  NEAR(a.view.frame.origin.x, 250, 0.01);
  // A swipe that is given up leaves both where they are.
  d.hand = [UIPercentDrivenInteractiveTransition new];
  [a dismissViewControllerAnimated:YES completion:nil];
  [d.hand updateInteractiveTransition:0.3]; SIMHostAdvance(0.1);
  [d.hand cancelInteractiveTransition]; SIMHostAdvance(1);
  CHECK(d.ended == -1 && a.presentedViewController == b && a.view.superview == b.view.superview);
  NEAR(a.view.frame.origin.x, 250, 0.01);
  d.hand = nil;
  [a dismissViewControllerAnimated:YES completion:nil]; SIMHostAdvance(1);
  CHECK(!a.presentedViewController && a.view.superview == home && !b.view.superview);
  NEAR(a.view.frame.origin.x, 0, 0.01);
}
@interface Page : UIViewController
@property(nonatomic) NSMutableString *log;
@end
@implementation Page
- (void)viewDidLoad { [super viewDidLoad]; self.view.backgroundColor = UIColor.systemYellowColor; }
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; [_log appendFormat:@"+%@ ", self.title]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [_log appendFormat:@"-%@ ", self.title]; }
@end
static CGFloat ShownY(UIView *v) { double p[2]; CALayer *l = v.layer.presentationLayer ?: v.layer; (void)p; return l.affineTransform.ty; }
// A side menu below the page that it pushes away: the page moves into the container and stays there until the menu closes.
@interface SideMenu : NSObject <UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning>
@end
@implementation SideMenu { BOOL _back; __weak UIView *_home; }
- (NSTimeInterval)transitionDuration:(id)c { return 0.2; }
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)c {
  UIViewController *page = [c viewControllerForKey:_back ? UITransitionContextToViewControllerKey : UITransitionContextFromViewControllerKey];
  UIViewController *menu = [c viewControllerForKey:_back ? UITransitionContextFromViewControllerKey : UITransitionContextToViewControllerKey];
  if (!_back) {
    _home = page.view.superview;
    c.containerView.backgroundColor = [UIColor colorWithPatternImage:[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [UIColor.blueColor setFill]; [x fillRect:CGRectMake(0, 0, 8, 8)]; }]];
    [c.containerView addSubview:page.view];
    [c.containerView addSubview:menu.view];
    menu.view.frame = CGRectMake(0, 0, 200, 852);
    menu.view.layer.zPosition = -1;
  }
  [UIView animateWithDuration:0.2 animations:^{ page.view.transform = self->_back ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(200, 0); } completion:^(BOOL f) {
    if (self->_back) [self->_home addSubview:page.view];
    [c completeTransition:YES];
  }];
}
- (id)animationControllerForPresentedController:(UIViewController *)p presentingController:(UIViewController *)q sourceController:(UIViewController *)s { _back = NO; return self; }
- (id)animationControllerForDismissedController:(UIViewController *)d { _back = YES; return self; }
@end
static void TestSideMenu(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  UIViewController *page = [UIViewController new], *menu = [UIViewController new];
  page.view.backgroundColor = UIColor.whiteColor;
  w.rootViewController = page;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  SideMenu *side = [SideMenu new];
  UIView *home = page.view.superview;
  menu.view.backgroundColor = UIColor.redColor;
  menu.modalPresentationStyle = UIModalPresentationOverFullScreen;
  menu.transitioningDelegate = side;
  [page presentViewController:menu animated:YES completion:nil];
  SIMHostAdvance(0.5);
  CHECK(page.view.superview == menu.view.superview && page.view.superview != home);
  unsigned char left[4], right[4];
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new];
  f.scale = 1;
  UIImage *shot = [[[UIGraphicsImageRenderer alloc] initWithSize:w.bounds.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *x) { [w.layer renderInContext:x.CGContext]; }];
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  for (int i = 0; i < 2; i++) {
    CGContextRef c = CGBitmapContextCreate(i ? right : left, 1, 1, 8, 4, rgb, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(c, CGRectMake(i ? -300 : -100, -400, shot.size.width, shot.size.height), shot.CGImage);
    CGContextRelease(c);
  }
  CGColorSpaceRelease(rgb);
  CHECK(left[0] > 200 && left[1] < 100 && left[2] < 100);
  CHECK(right[0] > 200 && right[1] > 200 && right[2] > 200);
  [page dismissViewControllerAnimated:YES completion:nil];
  SIMHostAdvance(0.5);
  CHECK(page.view.superview == home && CGAffineTransformIsIdentity(page.view.transform) && !page.presentedViewController);
  w.hidden = YES;
  [before makeKeyWindow];
}

// A label that works out its height from the width that the first round gave it, as calendars do.
@interface WidthLabel : UILabel
@end
@implementation WidthLabel
- (CGSize)intrinsicContentSize {
  CGFloat w = self.preferredMaxLayoutWidth;
  return w == 0 ? [super intrinsicContentSize] : CGSizeMake(UIViewNoIntrinsicMetric, w / 2);
}
@end
static void TestLabelSecondPass(void) {
  UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 393, 700)], *box = [UIView new];
  WidthLabel *l = [WidthLabel new];
  l.numberOfLines = 0;
  box.translatesAutoresizingMaskIntoConstraints = l.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:box];
  [box addSubview:l];
  NSLayoutConstraint *wide = [box.widthAnchor constraintEqualToConstant:300];
  wide.priority = UILayoutPriorityDefaultLow;
  NSArray *all = @[
    [box.centerXAnchor constraintEqualToAnchor:root.centerXAnchor], [box.topAnchor constraintEqualToAnchor:root.topAnchor], wide,
    [l.leadingAnchor constraintEqualToAnchor:box.leadingAnchor], [l.trailingAnchor constraintEqualToAnchor:box.trailingAnchor],
    [l.topAnchor constraintEqualToAnchor:box.topAnchor], [l.bottomAnchor constraintEqualToAnchor:box.bottomAnchor]
  ];
  [NSLayoutConstraint activateConstraints:all];
  [root layoutIfNeeded];
  CHECK(box.bounds.size.width == 300);
  CHECK(box.bounds.size.height == 150);
  CHECK(l.preferredMaxLayoutWidth == 0);
}

@interface PushesOnce : UIViewController
@property(nonatomic) UIViewController *next;
@end
@implementation PushesOnce
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; UIViewController *n = _next; _next = nil; if (n) [self.navigationController pushViewController:n animated:YES]; }
@end
// layoutMargins tells of the safe area, and setting adds it again: the numbers of Apple's simulator, uikit/margins-probe.
@interface MarginTeller : UIView
@property(nonatomic) int told;
@end
@implementation MarginTeller
- (void)layoutMarginsDidChange { [super layoutMarginsDidChange]; self.told++; }
@end
// A view that measures its content in the middle of a layout, as the panels of FloatingPanel do.
@interface MeasuringPanel : UIView @property(nonatomic) UIView *content; @property(nonatomic) int laidOut; @end
@implementation MeasuringPanel
- (CGSize)intrinsicContentSize { return [_content systemLayoutSizeFittingSize:UILayoutFittingCompressedSize]; }
- (void)layoutSubviews { [super layoutSubviews]; _laidOut++; }
@end
static void TestMeasuringDuringLayout(void) {
  UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 600)];
  MeasuringPanel *panel = [MeasuringPanel new];
  UILabel *text = [UILabel new];
  text.numberOfLines = 0;
  text.text = @"A long text that needs more than one line at a width of two hundred points";
  UIView *content = panel.content = [UIView new];
  NSArray<UIView *> *all = @[ panel, content, text ];
  for (UIView *v in all) v.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:panel]; [panel addSubview:content]; [content addSubview:text];
  [NSLayoutConstraint activateConstraints:@[
    [panel.topAnchor constraintEqualToAnchor:root.topAnchor], [panel.leadingAnchor constraintEqualToAnchor:root.leadingAnchor], [panel.widthAnchor constraintEqualToConstant:200],
    [content.topAnchor constraintEqualToAnchor:panel.topAnchor], [content.leadingAnchor constraintEqualToAnchor:panel.leadingAnchor], [content.trailingAnchor constraintEqualToAnchor:panel.trailingAnchor],
    [text.topAnchor constraintEqualToAnchor:content.topAnchor], [text.bottomAnchor constraintEqualToAnchor:content.bottomAnchor],
    [text.leadingAnchor constraintEqualToAnchor:content.leadingAnchor], [text.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
  ]];
  [root layoutIfNeeded];
  CHECK(panel.laidOut < 5 && !root.layer.needsLayout);
  CGFloat high = text.frame.size.height;
  CHECK(high > 30 && text.frame.size.width == 200);
  // Measuring changes nothing that is laid out.
  CGSize one = [content systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
  CHECK(one.width > 200 && one.height < high && !root.layer.needsLayout);
  [root setNeedsLayout];
  [root layoutIfNeeded];
  CHECK(text.frame.size.height == high);
}
// A scroll view that adds its constraints in its first layout, calls super and then reads frames to choose its offset.
@interface LateConstraintsScroll : UIScrollView { @public UIView *_page; CGRect _seen; CGSize _size; }
@end
@implementation LateConstraintsScroll
- (void)layoutSubviews {
  if (!_page) {
    _page = [UIView new];
    _page.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:_page];
    [NSLayoutConstraint activateConstraints:@[
      [_page.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:30], [_page.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-20],
      [_page.topAnchor constraintEqualToAnchor:self.topAnchor], [_page.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
      [_page.widthAnchor constraintEqualToConstant:300], [_page.heightAnchor constraintEqualToConstant:80] ]];
    [super layoutSubviews];
    _seen = _page.frame; _size = self.contentSize;
  } else [super layoutSubviews];
}
@end
/// Says when it is laid out.
@interface Telling : UIView
@property(nonatomic) NSString *name;
@property(nonatomic, copy) void (^during)(void);
@end
static NSMutableArray<NSString *> *gTold;
@implementation Telling
- (void)layoutSubviews { [super layoutSubviews]; [gTold addObject:_name]; void (^b)(void) = _during; _during = nil; if (b) b(); }
@end
static Telling *Tells(NSString *name, UIView *child) {
  Telling *t = [[Telling alloc] initWithFrame:CGRectMake(0, 0, 10, 10)]; t.name = name;
  if (child) [t addSubview:child];
  return t;
}
// Every line as measured on iOS 18.0 and 27.2; where they differ, as on 27.2.
static void TestLayoutOrder(void) {
  gTold = [NSMutableArray new];
  NSString *(^told)(void) = ^{ SIMHostAdvance(1 / 60.0); NSString *s = [gTold componentsJoinedByString:@" "]; [gTold removeAllObjects]; return s; };
  Telling *e = Tells(@"E", nil), *c = Tells(@"C", e), *d = Tells(@"D", nil), *f = Tells(@"F", d), *a = Tells(@"A", c), *b = Tells(@"B", f), *root = Tells(@"root", a);
  [root addSubview:b];
  NSArray<Telling *> *all = @[ root, a, b, c, d, e, f ];
  [FreshRoot() addSubview:root];
  CHECK([told() isEqual:@"root B F D A C E"]);
  for (Telling *t in all) [t setNeedsLayout];
  [root layoutIfNeeded];
  CHECK([told() isEqual:@"root B F D A C E"]);
  a.during = ^{ [c setNeedsLayout]; [d setNeedsLayout]; }; [a setNeedsLayout];
  CHECK([told() isEqual:@"A D C"]);
  e.during = ^{ b.frame = CGRectMake(0, 0, 11, 10); };
  for (Telling *t in all) [t setNeedsLayout];
  CHECK([told() isEqual:@"root B F D A C E B"]);
  d.during = ^{ [a setNeedsLayout]; };
  for (Telling *t in all) [t setNeedsLayout];
  CHECK([told() isEqual:@"root B F D A C E"]);
  [c setNeedsLayout]; [b setNeedsLayout]; [c layoutIfNeeded];
  CHECK([gTold isEqual:@[ @"C" ]]); CHECK([told() isEqual:@"C B"]);
  // A mask, and a branch that was marked before it was added
  CALayer *mask = [CALayer layer]; c.layer.mask = mask; (void)told();
  CHECK(!mask.needsLayout); [mask setNeedsLayout]; (void)told(); CHECK(!mask.needsLayout);
  Telling *late = Tells(@"late", Tells(@"inner", nil)); [e addSubview:late];
  CHECK([told() isEqual:@"E late inner"]);
}
static void TestConstraintsInLayout(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  LateConstraintsScroll *s = [[LateConstraintsScroll alloc] initWithFrame:CGRectMake(0, 0, 200, 80)];
  [w addSubview:s];
  [w layoutIfNeeded];
  CHECK(CGRectEqualToRect(s->_seen, CGRectMake(30, 0, 300, 80)));
  CHECK(CGSizeEqualToSize(s->_size, CGSizeMake(350, 80)));
}
static void TestMarginsWithSafeArea(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  UIViewController *page = [UIViewController new];
  MarginTeller *full = [[MarginTeller alloc] initWithFrame:w.bounds];
  full.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [page.view addSubview:full];
  CHECK(full.layoutMargins.top == 8 && full.layoutMargins.left == 8 && full.told == 0);
  w.rootViewController = page;
  [w makeKeyAndVisible];
  SIMHostAdvance(0);
  UIEdgeInsets s = page.view.safeAreaInsets, m = full.layoutMargins;
  CHECK(s.top > 0 && full.told >= 1);
  NEAR(m.top, s.top + 8, 0.001); NEAR(m.bottom, s.bottom + 8, 0.001);
  NEAR(page.view.layoutMargins.top, s.top, 0.001); NEAR(page.view.directionalLayoutMargins.leading, 16, 0.001);
  int told = full.told;
  m.left = 30;
  full.layoutMargins = m;
  CHECK(full.told == told + 1);
  NEAR(full.layoutMargins.top, 2 * s.top + 8, 0.001); NEAR(full.layoutMargins.left, 30, 0.001);
  full.layoutMargins = UIEdgeInsetsMake(1, 2, 3, 4);
  NEAR(full.layoutMargins.top, s.top + 1, 0.001); NEAR(full.layoutMargins.bottom, s.bottom + 3, 0.001);
  full.insetsLayoutMarginsFromSafeArea = NO;
  CHECK(full.layoutMargins.top == 1 && full.layoutMargins.bottom == 3);
  w.hidden = YES;
  [before makeKeyWindow];
}
// In an app that goes from right to left, an empty field that was typed in with the on-screen keyboard keeps its side.
@interface UITextField (Side)
- (NSTextAlignment)simAlign;
@end
BOOL SIMHardwareKeyboard(void);
static void TestEmptyFieldKeepsSide(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, 200, 30)];
  f.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
  [w.rootViewController.view addSubview:f];
  const BOOL had = SIMHardwareKeyboard();
  for (int hard = 1; hard >= 0; hard--) {
    SIMHostSetHardwareKeyboard(hard);
    CHECK(f.simAlign == NSTextAlignmentRight);
    [f becomeFirstResponder];
    CHECK(f.simAlign == NSTextAlignmentNatural);
    [f resignFirstResponder];
    CHECK(f.simAlign == (hard ? NSTextAlignmentRight : NSTextAlignmentNatural));
  }
  SIMHostSetHardwareKeyboard(had);
  SIMHostAdvance(1);
  w.hidden = YES;
  [before makeKeyWindow];
}
// A message that slides in, stays and leaves: the second animation waits and leaves the first alone.
static void TestDelayedAfterRunning(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UIView *toast = [[UIView alloc] initWithFrame:CGRectMake(20, 60, 300, 50)];
  [w.rootViewController.view addSubview:toast];
  toast.transform = CGAffineTransformMakeTranslation(0, -140);
  toast.alpha = 0;
  SIMHostAdvance(0);
  __block int came = -1, left = -1;
  [UIView animateWithDuration:0.6 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0 options:0 animations:^{ toast.transform = CGAffineTransformIdentity; toast.alpha = 1; } completion:^(BOOL f) { came = f; }];
  [UIView animateWithDuration:0.3 delay:3.2 options:0 animations:^{ toast.transform = CGAffineTransformMakeTranslation(0, -140); toast.alpha = 0; } completion:^(BOOL f) { left = f; }];
  double (^y)(void) = ^{ return [toast.layer.presentationLayer affineTransform].ty; };
  CHECK(toast.alpha == 0 && toast.transform.ty == -140);
  NEAR(y(), -140, 1);
  SIMHostAdvance(0.15);
  CHECK(y() > -130 && y() < -5);
  SIMHostAdvance(0.85);
  NEAR(y(), 0, 0.01); NEAR(toast.layer.presentationLayer.opacity, 1, 0.01);
  CHECK(came == 1 && left == -1);
  SIMHostAdvance(1.8);
  NEAR(y(), 0, 0.01);
  SIMHostAdvance(0.6);
  CHECK(y() < -10 && y() > -139);
  SIMHostAdvance(0.4);
  NEAR(y(), -140, 0.01);
  CHECK(left == 1);
  // A change in between takes over from what is on screen.
  [UIView animateWithDuration:0.2 animations:^{ toast.transform = CGAffineTransformIdentity; }];
  [UIView animateWithDuration:0.2 delay:1 options:0 animations:^{ toast.transform = CGAffineTransformMakeTranslation(0, -140); } completion:^(BOOL f) { left = 10 + f; }];
  SIMHostAdvance(0.5);
  NEAR(y(), 0, 0.01);
  [UIView animateWithDuration:0.2 animations:^{ toast.transform = CGAffineTransformMakeTranslation(0, 50); }];
  CHECK(left == 10);
  SIMHostAdvance(0.05);
  CHECK(y() >= 0 && y() < 40);
  SIMHostAdvance(1.5);
  NEAR(y(), 50, 0.01);
  w.hidden = YES;
  [before makeKeyWindow];
}
// Pushes and pops move as in Apple's recording, test-apps/03-contacts-swiftui/reference/iphone16-ios18.0/push-light.mp4.
static void TestPushMotion(const char *pictures) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  UITableViewController *list = [[UITableViewController alloc] initWithStyle:UITableViewStylePlain];
  UIViewController *page = [UIViewController new];
  list.title = @"Contacts"; page.title = @"Ada Abbott";
  list.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Hide Cities" style:UIBarButtonItemStylePlain target:nil action:nil];
  list.navigationItem.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
  list.navigationItem.hidesSearchBarWhenScrolling = NO;
  page.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
  page.view.backgroundColor = UIColor.systemBackgroundColor;
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:list];
  nav.navigationBar.prefersLargeTitles = YES;
  w.rootViewController = nav;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  CGFloat wide = w.bounds.size.width, speed = SIMSystemVersion() < 26 ? 18 : 22;
  for (int pop = 0; pop < 2; pop++) {
    if (pop) [nav popViewControllerAnimated:YES]; else [nav pushViewController:page animated:YES];
    SIMHostAdvance(0);
    for (int i = 1; i <= 6; i++) {
      SIMHostAdvance(0.05);
      if (pictures) SIMHostWritePNG([NSString stringWithFormat:@"%s/push-%d-%d.png", pictures, pop, i]);
      double t = speed * (0.05 * i + 1 / 60.0), left = (1 + t) * exp(-t);
      double x = [page.view.superview.layer.presentationLayer affineTransform].tx;
      NEAR(x / wide, pop ? 1 - left : left, 0.08);
    }
    SIMHostAdvance(0.5);
    if (pictures) SIMHostWritePNG([NSString stringWithFormat:@"%s/push-%d-7.png", pictures, pop]);
    CHECK(nav.topViewController == (pop ? list : page));
  }
  w.hidden = YES;
  [before makeKeyWindow];
}
// Presentations move as measured on Apple's simulator: what is left of the way after t is (1 + w t) e^(-w t).
static void TestPresentationMotion(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  UIViewController *root = [UIViewController new], *cover = [UIViewController new];
  w.rootViewController = root;
  [w makeKeyAndVisible];
  SIMHostAdvance(0);
  cover.modalPresentationStyle = UIModalPresentationFullScreen;
  __block BOOL shown = NO, gone = NO;
  [root presentViewController:cover animated:YES completion:^{ shown = YES; }];
  SIMHostAdvance(0);
  SIMHostAdvance(0.1);
  CGFloat h = w.bounds.size.height, y = [cover.view.layer.presentationLayer convertRect:cover.view.layer.presentationLayer.bounds toLayer:nil].origin.y;
  CGFloat t = 18 * (0.1 + 1 / 60.0), left = (1 + t) * exp(-t);  // the first frame counts too
  NEAR(y / h, left, 0.03);
  SIMHostAdvance(0.6);
  CHECK(shown && root.presentedViewController == cover);
  [cover dismissViewControllerAnimated:YES completion:^{ gone = YES; }];
  SIMHostAdvance(0);
  SIMHostAdvance(0.6);
  CHECK(gone && !root.presentedViewController);

  UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"Sure?" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [ask addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDefault handler:nil]];
  [root presentViewController:ask animated:YES completion:nil];
  SIMHostAdvance(0);
  SIMHostAdvance(0.6);
  CHECK(CGAffineTransformIsIdentity(ask.view.transform));
  [ask dismissViewControllerAnimated:YES completion:nil];
  SIMHostAdvance(0);
  if (SIMSystemVersion() < 26) CHECK(CGAffineTransformIsIdentity(ask.view.transform));
  SIMHostAdvance(0.6);
  CHECK(!root.presentedViewController);
  w.hidden = YES;
  [before makeKeyWindow];
}
@interface OwnLabel : UILabel
@end
@implementation OwnLabel
@end
// Protocols that the headers give to classes in categories without methods.
static void TestConformances(void) {
  CHECK([UIViewController conformsToProtocol:@protocol(UIAppearanceContainer)] && [UIView conformsToProtocol:@protocol(UIAppearanceContainer)]);
  CHECK([UIView conformsToProtocol:@protocol(UITraitChangeObservable)] && [UIViewController conformsToProtocol:@protocol(UITraitChangeObservable)] && [UIWindowScene conformsToProtocol:@protocol(UITraitChangeObservable)]);
  CHECK([UITextField conformsToProtocol:@protocol(UITextDraggable)] && [UITextView conformsToProtocol:@protocol(UITextDroppable)]);
  CHECK([UIView conformsToProtocol:@protocol(UIAccessibilityIdentification)] && [UIResponder conformsToProtocol:@protocol(UIUserActivityRestoring)] && [UICellConfigurationState conformsToProtocol:@protocol(UIConfigurationState)]);
}
static void TestAppearanceOrder(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  [OwnLabel appearance].textColor = UIColor.redColor;
  [OwnLabel appearance].backgroundColor = UIColor.greenColor;
  [OwnLabel appearance].numberOfLines = 3;
  [OwnLabel appearance].tintColor = UIColor.orangeColor;
  OwnLabel *plain = [OwnLabel new], *own = [OwnLabel new];
  own.textColor = UIColor.blueColor;
  own.numberOfLines = 2;
  own.tintColor = UIColor.brownColor;
  [w addSubview:plain]; [w addSubview:own];
  [w makeKeyAndVisible];
  CHECK([plain.textColor isEqual:UIColor.redColor] && plain.numberOfLines == 3 && [plain.tintColor isEqual:UIColor.orangeColor]);
  // What was set on the label itself stays; the rest comes from the appearance.
  CHECK([own.textColor isEqual:UIColor.blueColor] && own.numberOfLines == 2 && [own.tintColor isEqual:UIColor.brownColor] && [own.backgroundColor isEqual:UIColor.greenColor]);
  // An app's windows can have an appearance too.
  [UIWindow appearance].tintColor = UIColor.redColor;
  [UIWindow appearance].backgroundColor = UIColor.greenColor;
  NSUInteger windows = UIApplication.sharedApplication.windows.count;
  UIWindow *styled = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  [styled makeKeyAndVisible];
  CHECK([styled.tintColor isEqual:UIColor.redColor] && [styled.backgroundColor isEqual:UIColor.greenColor]);
  CHECK(UIApplication.sharedApplication.windows.count == windows + 1);
  styled.hidden = YES;
  [UIWindow appearance].tintColor = nil;
  [UIWindow appearance].backgroundColor = nil;
  w.hidden = YES;
  [before makeKeyWindow];
}
static void TestNarrowSplit(void) {
  UIWindow *before = nil, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  for (UIWindow *x in UIApplication.sharedApplication.windows) if (x.isKeyWindow) before = x;
  UISplitViewController *split = [UISplitViewController new];
  UIViewController *list = [UIViewController new], *item = [UIViewController new];
  UINavigationController *outer = [[UINavigationController alloc] initWithRootViewController:list], *inner = [[UINavigationController alloc] initWithRootViewController:item];
  split.viewControllers = @[ outer ];
  w.rootViewController = split;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  [list showDetailViewController:inner sender:nil];
  SIMHostAdvance(1);
  // The page of the shown navigation controller joins the first one, so there is one bar.
  CHECK(outer.topViewController == item && item.navigationController == outer && item.view.window == w);
  CHECK(split.viewControllers.count == 1 && split.viewControllers[0] == outer);
  // A page that pushes another while a pop shows it.
  PushesOnce *first = [PushesOnce new];
  UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:first];
  w.rootViewController = nav;
  [nav pushViewController:[UIViewController new] animated:NO];
  SIMHostAdvance(0.1);
  first.next = [UIViewController new];
  UIViewController *next = first.next;
  [nav popViewControllerAnimated:YES];
  SIMHostAdvance(1);
  CHECK(nav.topViewController == next && next.view.window == w && !first.view.window && nav.viewControllers.count == 2);
  [nav popViewControllerAnimated:YES];
  SIMHostAdvance(1);
  CHECK(nav.topViewController == first && first.view.window == w && !next.view.window);
  w.hidden = YES;
  [before makeKeyWindow];
}

static void TestTransitions(void) {
  UIWindow *w = FreshRoot().window;
  UIViewController *before = w.rootViewController;
  NSMutableString *log = [NSMutableString new];
  Page *a = [Page new], *b = [Page new];
  a.title = @"A"; b.title = @"B"; a.log = b.log = log;
  Slider *s = [Slider new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  n.delegate = s;
  w.rootViewController = n; SIMHostAdvance(0.1);
  CGFloat h = w.bounds.size.height, top = a.view.safeAreaInsets.top;
  [n pushViewController:b animated:YES]; SIMHostAdvance(0.2);
  CHECK(fabs(ShownY(b.view) - h / 2) < 30, "%g", ShownY(b.view));
  CHECK(b.view.safeAreaInsets.top == top, "%g %g", b.view.safeAreaInsets.top, top);
  SIMHostAdvance(0.5);
  CHECK(s.ended == 1 && b.view.window && !a.view.window && b.view.safeAreaInsets.top == top && SIMHostFindElement(@"B"));
  // Pulled down by hand, let go, and back up.
  s.hand = [UIPercentDrivenInteractiveTransition new];
  [n popViewControllerAnimated:YES]; SIMHostAdvance(0.3);
  CHECK(fabs(ShownY(b.view)) < 1 && n.transitionCoordinator.interactive, "%g", ShownY(b.view));
  [s.hand updateInteractiveTransition:0.25]; SIMHostAdvance(0.1);
  CHECK(fabs(ShownY(b.view) - h / 4) < 1, "%g", ShownY(b.view));
  __block int told = 0;
  [n.transitionCoordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> c) { told = c.cancelled ? -1 : 1; }];
  CHECK(n.transitionCoordinator.percentComplete == 0.25 && CGAffineTransformIsIdentity(n.transitionCoordinator.targetTransform) && !n.transitionCoordinator.isInterruptible);
  [s.hand cancelInteractiveTransition]; SIMHostAdvance(0.6);
  CHECK(told == -1 && s.ended == -1 && n.topViewController == b && n.viewControllers.count == 2 && b.view.window && !a.view.window && ShownY(b.view) == 0);
  CHECK(b.parentViewController == n && SIMHostFindElement(@"B") && !n.transitionCoordinator);
  // Again, and through to the end.
  [log setString:@""];
  [n popViewControllerAnimated:YES]; SIMHostAdvance(0.1);
  [s.hand updateInteractiveTransition:0.6]; [s.hand finishInteractiveTransition]; SIMHostAdvance(0.6);
  CHECK(n.topViewController == a && a.view.window && !b.view.window && !b.parentViewController && a.view.safeAreaInsets.top == top);
  CHECK([log isEqual:@"+A -B "], "%s", log.UTF8String);
  n.delegate = nil;
  // The same for something presented.
  b = [Page new]; b.title = @"P"; b.log = log;
  b.modalPresentationStyle = UIModalPresentationFullScreen;
  b.transitioningDelegate = s;
  [a presentViewController:b animated:YES completion:nil]; SIMHostAdvance(0.6);
  CHECK(b.view.window && a.presentedViewController == b);
  [a dismissViewControllerAnimated:YES completion:nil]; SIMHostAdvance(0.1);
  [s.hand updateInteractiveTransition:0.5]; SIMHostAdvance(0.1);
  CHECK(fabs(ShownY(b.view.superview) - h / 2) < 1, "%g", ShownY(b.view.superview));
  s.ended = 0; [s.hand cancelInteractiveTransition]; SIMHostAdvance(0.6);
  CHECK(s.ended == -1);
  CHECK(b.view.window && a.presentedViewController == b && ShownY(b.view.superview) == 0);
  [a dismissViewControllerAnimated:YES completion:nil]; SIMHostAdvance(0.1);
  [s.hand finishInteractiveTransition]; SIMHostAdvance(0.6);
  CHECK(!b.view.window && !a.presentedViewController && a.view.window);
  w.rootViewController = before; SIMHostAdvance(0.1);
}
@interface AcrossItems : CountedItems
@end
@implementation AcrossItems
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return 3; }
- (UICollectionReusableView *)collectionView:(UICollectionView *)c viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return [c dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"h" forIndexPath:p]; }
@end
// Four 100 x 100 items a section, two to a column, with a 30 point pinned header over each.
static void TestAcross(void) {
  UIView *root = FreshRoot();
#define ABS(v) [NSCollectionLayoutDimension absoluteDimension:v]
#define ALL_W [NSCollectionLayoutDimension fractionalWidthDimension:1]
  NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:ABS(100) heightDimension:ABS(100)]];
  NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:ABS(100) heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]] subitems:@[ item ]];
  NSCollectionLayoutSection *sec = [NSCollectionLayoutSection sectionWithGroup:g];
  sec.interGroupSpacing = 10; sec.contentInsets = NSDirectionalEdgeInsetsMake(5, 20, 5, 20);
  NSCollectionLayoutBoundarySupplementaryItem *h = [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:ABS(80) heightDimension:ABS(30)] elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTopLeading];
  h.pinToVisibleBounds = YES;
  sec.boundarySupplementaryItems = @[ h ]; sec.supplementariesFollowContentInsets = NO;
  UICollectionViewCompositionalLayoutConfiguration *conf = [UICollectionViewCompositionalLayoutConfiguration new];
  conf.scrollDirection = UICollectionViewScrollDirectionHorizontal; conf.interSectionSpacing = 50;
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, 300, 250) collectionViewLayout:[[UICollectionViewCompositionalLayout alloc] initWithSection:sec configuration:conf]];
  [v registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  [v registerClass:[UICollectionReusableView class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
  AcrossItems *items = [AcrossItems new];
  v.dataSource = items;
  [root addSubview:v]; SIMHostAdvance(0.1);
  CHECK(CGSizeEqualToSize(v.contentSize, CGSizeMake(3 * 250 + 2 * 50, 250)), "%s", NSStringFromCGSize(v.contentSize).UTF8String);
#define FRAME(i, s) [v layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:i inSection:s]].frame
  CHECK(CGRectEqualToRect(FRAME(1, 0), CGRectMake(20, 135, 100, 100)) && CGRectEqualToRect(FRAME(2, 1), CGRectMake(430, 35, 100, 100)), "%s", NSStringFromCGRect(FRAME(2, 1)).UTF8String);
  CHECK(v.visibleCells.count == 4, "%d", (int)v.visibleCells.count);
  SIMHostSwipe(CGPointMake(250, 200), CGPointMake(50, 200), 0.3); SIMHostAdvance(3);
  CHECK(v.contentOffset.x > 100 && v.contentOffset.y == 0, "%f", v.contentOffset.x);
  v.contentOffset = CGPointMake(100, 0); SIMHostAdvance(0.1);
  UICollectionReusableView *head = [v supplementaryViewForElementKind:UICollectionElementKindSectionHeader atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  CHECK(CGRectEqualToRect(head.frame, CGRectMake(100, 0, 80, 30)), "%s", NSStringFromCGRect(head.frame).UTF8String);
  v.contentOffset = CGPointMake(550, 0); SIMHostAdvance(0.1);
  CHECK([v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:2]] && ![v cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]]);
}
// On iOS 27 a header with the system background shows a little of what is behind it, only while it is pinned.
static void TestPinnedHeader(void) {
  UIView *root = FreshRoot();
  UICollectionViewFlowLayout *l = [UICollectionViewFlowLayout new];
  l.itemSize = CGSizeMake(300, 200); l.headerReferenceSize = CGSizeMake(300, 40); l.sectionHeadersPinToVisibleBounds = YES;
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, 300, 500) collectionViewLayout:l];
  [v registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  [v registerClass:[UICollectionReusableView class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
  AcrossItems *items = [AcrossItems new];
  v.dataSource = items;
  [root addSubview:v]; SIMHostAdvance(0.1);
  UICollectionReusableView *h = [v supplementaryViewForElementKind:UICollectionElementKindSectionHeader atIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  BOOL now = SIMSystemVersion() >= 26;
  h.backgroundColor = UIColor.systemBackgroundColor;
  CHECK(Read(h, SR_MATERIAL) == 0 && CGColorGetAlpha(h.layer.backgroundColor) == 1);
  v.contentOffset = CGPointMake(0, 60); SIMHostAdvance(0.1);
  CHECK(h.frame.origin.y == 60, "%f", h.frame.origin.y);
  CHECK((Read(h, SR_MATERIAL) > 0) == now && CGColorGetAlpha(h.layer.backgroundColor) == (now ? 0 : 1));
  CHECK([h.backgroundColor isEqual:UIColor.systemBackgroundColor]);
  v.contentOffset = CGPointZero; SIMHostAdvance(0.1);
  CHECK(Read(h, SR_MATERIAL) == 0 && CGColorGetAlpha(h.layer.backgroundColor) == 1);
  h.backgroundColor = UIColor.redColor;
  v.contentOffset = CGPointMake(0, 60); SIMHostAdvance(0.1);
  CHECK(Read(h, SR_MATERIAL) == 0 && CGColorGetAlpha(h.layer.backgroundColor) == 1);
}
@interface RowsSource : NSObject <UITableViewDataSource>
@end
@implementation RowsSource
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 40; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  c.textLabel.text = [NSString stringWithFormat:@"Row %d", (int)p.row];
  return c;
}
@end
static UILabel *LabelWith(UIView *in, NSString *text) {
  for (UIView *v in in.subviews) { if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqual:text]) return (UILabel *)v; UILabel *l = LabelWith(v, text); if (l) return l; }
  return nil;
}
static void TestBarAppearance(NSString *root) {
  UITableViewController *page = [UITableViewController new];
  RowsSource *rows = [RowsSource new];
  page.tableView.dataSource = rows;
  page.title = @"Inbox";
  page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Edit" style:UIBarButtonItemStylePlain target:nil action:NULL];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  n.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Mail" image:[UIImage systemImageNamed:@"envelope"] tag:0];
  UIViewController *other = [UIViewController new];
  other.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"More" image:[UIImage systemImageNamed:@"star"] tag:1];
  UITabBarController *t = [UITabBarController new];
  t.viewControllers = @[ n, other ];
  UINavigationBarAppearance *a = [UINavigationBarAppearance new];
  [a configureWithOpaqueBackground];
  a.backgroundColor = UIColor.systemIndigoColor;
  a.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.whiteColor};
  a.buttonAppearance.normal.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.yellowColor};
  n.navigationBar.standardAppearance = a;
  a.titleTextAttributes = @{};  // the bar has a copy
  CHECK([n.navigationBar.standardAppearance.titleTextAttributes[NSForegroundColorAttributeName] isEqual:UIColor.whiteColor]);
  UITabBarAppearance *b = [UITabBarAppearance new];
  [b configureWithOpaqueBackground];
  b.backgroundColor = UIColor.blackColor;
  b.stackedLayoutAppearance.selected.iconColor = UIColor.systemOrangeColor;
  b.stackedLayoutAppearance.selected.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.systemOrangeColor};
  b.stackedLayoutAppearance.normal.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.whiteColor};
  t.tabBar.standardAppearance = b; t.tabBar.scrollEdgeAppearance = b;
  gWindow.rootViewController = t; SIMHostAdvance(0.5);
  WriteOutput(root, @"appearance-top");
  // Without a scroll edge appearance, only the background goes away at the top.
  UILabel *title = LabelWith(n.navigationBar, @"Inbox"), *edit = LabelWith(n.navigationBar, @"Edit");
  CHECK([title.textColor isEqual:UIColor.whiteColor] && [edit.textColor isEqual:UIColor.yellowColor]);
  UINavigationBarAppearance *edge = [UINavigationBarAppearance new];
  [edge configureWithTransparentBackground];
  edge.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.redColor};
  n.navigationBar.scrollEdgeAppearance = edge; SIMHostAdvance(0.1);
  CHECK([LabelWith(n.navigationBar, @"Inbox").textColor isEqual:UIColor.redColor]);
  page.tableView.contentOffset = CGPointMake(0, 200); SIMHostAdvance(0.1);
  CHECK([LabelWith(n.navigationBar, @"Inbox").textColor isEqual:UIColor.whiteColor]);
  WriteOutput(root, @"appearance-scrolled");
  CHECK([LabelWith(t.tabBar, @"Mail").textColor isEqual:UIColor.systemOrangeColor] && [LabelWith(t.tabBar, @"More").textColor isEqual:UIColor.whiteColor]);
  n.navigationBar.standardAppearance.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.greenColor}; SIMHostAdvance(0.1);
  CHECK([LabelWith(n.navigationBar, @"Inbox").textColor isEqual:UIColor.greenColor]);
  UINavigationBarAppearance *own = [n.navigationBar.standardAppearance copy];
  own.titleTextAttributes = @{NSForegroundColorAttributeName : UIColor.blueColor};
  page.navigationItem.standardAppearance = own; SIMHostAdvance(0.1);
  CHECK([LabelWith(n.navigationBar, @"Inbox").textColor isEqual:UIColor.blueColor]);
  FreshRoot();
}
@interface Counter : NSObject
@property(nonatomic) int n;
- (void)count;
@end
@implementation Counter
- (void)count { _n++; }
@end
// The primary action of a control with a value runs when that has changed, and sees the new one.
static void TestPrimaryActions(void) {
  gWindow.rootViewController = [UIViewController new];
  UIView *v = gWindow.rootViewController.view;
  __block int n = 0; __block BOOL on = NO;
  UISwitch *s = [[UISwitch alloc] initWithFrame:CGRectMake(100, 200, 0, 0) primaryAction:[UIAction actionWithHandler:^(UIAction *a) { n++; on = ((UISwitch *)a.sender).on; }]];
  [v addSubview:s]; SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(120, 215));
  CHECK(n == 1 && on && s.on, "%d %d", n, on);
  __block float value = 0;
  UISlider *l = [[UISlider alloc] initWithFrame:CGRectMake(50, 300, 300, 30) primaryAction:[UIAction actionWithHandler:^(UIAction *a) { value = ((UISlider *)a.sender).value; }]];
  [v addSubview:l]; SIMHostAdvance(0.1);
  SIMHostSwipe(CGPointMake(64, 315), CGPointMake(200, 315), 0.3);
  CHECK(l.value > 0.3 && value == l.value, "%f %f", l.value, value);
  [l sendActionsForControlEvents:UIControlEventValueChanged];
}
// A page's guides already have their size when it is about to lay out its views for the first time.
@interface GuidePage : UIViewController { @public CGRect safe, margins; }
@end
@implementation GuidePage
- (void)viewWillLayoutSubviews { [super viewWillLayoutSubviews]; if (!safe.size.width) { safe = self.view.safeAreaLayoutGuide.layoutFrame; margins = self.view.layoutMarginsGuide.layoutFrame; } }
@end
static void TestGuideFrames(void) {
  GuidePage *p = [GuidePage new];
  gWindow.rootViewController = p; SIMHostAdvance(0.1);
  CGRect b = p.view.bounds; UIEdgeInsets i = p.view.safeAreaInsets;
  CHECK(CGRectEqualToRect(p->safe, UIEdgeInsetsInsetRect(b, i)), "%@", NSStringFromCGRect(p->safe));
  CHECK(p->margins.size.width < b.size.width && p->margins.size.width > b.size.width - 80, "%@", NSStringFromCGRect(p->margins));
  UIView *none = [UIView new];
  CHECK(CGRectEqualToRect(none.safeAreaLayoutGuide.layoutFrame, CGRectZero));
}
static void TestRefresh(NSString *root) {
  for (int large = 0; large < 2; large++) {
    UITableViewController *page = [UITableViewController new];
    RowsSource *rows = [RowsSource new];
    page.tableView.dataSource = rows;
    page.title = @"Inbox";
    UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
    n.navigationBar.prefersLargeTitles = large;
    gWindow.rootViewController = n; SIMHostAdvance(0.5);
    UIRefreshControl *c = [UIRefreshControl new];
    Counter *k = [Counter new];
    [c addTarget:k action:@selector(count) forControlEvents:UIControlEventValueChanged];
    page.refreshControl = c; SIMHostAdvance(0.1);
    UITableView *t = page.tableView;
    CGFloat rest = t.contentOffset.y;
    CHECK(c.hidden && !c.refreshing);
    // A short pull does nothing.
    SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 380), 0.3); SIMHostAdvance(1.5);
    CHECK(k.n == 0 && t.contentOffset.y == rest, "%d %f", k.n, t.contentOffset.y);
    SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(200, 300)); SIMHostAdvance(0.02);
    CGFloat last = 0, jump = 0;
    for (int i = 1; i <= 50; i++) {
      SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(200, 300 + 8 * i)); SIMHostAdvance(0.016);
      if (i > 3) jump = MAX(jump, fabs(t.contentOffset.y - last));
      last = t.contentOffset.y;
      if (i == 28) WriteOutput(root, large ? @"refresh-pulled-large" : @"refresh-pulled");
    }
    CHECK(k.n == 1 && c.refreshing && jump < 9, "%d %f", k.n, jump);
    SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(200, 700)); SIMHostAdvance(1.5);
    NEAR(t.contentOffset.y, rest - 60, 0.5);
    CHECK(!c.hidden);
    WriteOutput(root, large ? @"refresh-running-large" : @"refresh-running");
    [c endRefreshing]; SIMHostAdvance(1);
    NEAR(t.contentOffset.y, rest, 0.5);
    CHECK(c.hidden && k.n == 1);
    // Started by the app: the room is there, but nothing scrolls.
    [c beginRefreshing]; SIMHostAdvance(0.2);
    CHECK(t.contentOffset.y == rest && k.n == 1);
    [t setContentOffset:CGPointMake(0, rest - 60) animated:NO];
    page.refreshControl = nil; SIMHostAdvance(1);
    NEAR(t.contentOffset.y, rest, 0.5);
    CHECK(c.superview == nil);
  }
  {  // A storyboard sets it before the table is there, which must not load the table.
    UITableViewController *page = [UITableViewController new];
    UIRefreshControl *c = [UIRefreshControl new];
    page.refreshControl = c;
    CHECK(!page.viewIfLoaded && page.refreshControl == c);
    UITableView *own = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 300, 500) style:UITableViewStylePlain];
    page.tableView = own;
    CHECK(own.refreshControl == c && page.refreshControl == c);
  }
  FreshRoot();
}
@interface NumberedPage : UIViewController
@property(nonatomic) int number;
@end
static NSMutableString *gPages;
@implementation NumberedPage
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = @[ UIColor.systemRedColor, UIColor.systemGreenColor, UIColor.systemBlueColor ][_number];
}
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; [gPages appendFormat:@"+%d", _number]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [gPages appendFormat:@"-%d", _number]; }
@end
@interface PageMaker : NSObject <UIPageViewControllerDataSource, UIPageViewControllerDelegate>
@end
@implementation PageMaker
- (UIViewController *)page:(int)n { if (n < 0 || n > 2) return nil; NumberedPage *p = [NumberedPage new]; p.number = n; return p; }
- (UIViewController *)pageViewController:(UIPageViewController *)c viewControllerBeforeViewController:(NumberedPage *)p { return [self page:p.number - 1]; }
- (UIViewController *)pageViewController:(UIPageViewController *)c viewControllerAfterViewController:(NumberedPage *)p { return [self page:p.number + 1]; }
- (NSInteger)presentationCountForPageViewController:(UIPageViewController *)c { return 3; }
- (NSInteger)presentationIndexForPageViewController:(UIPageViewController *)c { return ((NumberedPage *)c.viewControllers.firstObject).number; }
- (void)pageViewController:(UIPageViewController *)c willTransitionToViewControllers:(NSArray *)p { [gPages appendFormat:@"w%d", ((NumberedPage *)p[0]).number]; }
- (void)pageViewController:(UIPageViewController *)c didFinishAnimating:(BOOL)f previousViewControllers:(NSArray *)p transitionCompleted:(BOOL)d { [gPages appendFormat:@"%@%d", d ? @"d" : @"x", ((NumberedPage *)p[0]).number]; }
@end
@interface PageFollower : NSObject <UIScrollViewDelegate>
@property(nonatomic) CGFloat most, last;
@property(nonatomic) int ended;
@end
@implementation PageFollower
- (void)scrollViewDidScroll:(UIScrollView *)s { _last = s.contentOffset.x; _most = MAX(_most, _last); }
- (void)scrollViewDidEndDecelerating:(UIScrollView *)s { _ended++; }
@end
static void TestPages(NSString *root) {
  gPages = [NSMutableString new];
  PageMaker *maker = [PageMaker new];
  UIPageViewController *c = [[UIPageViewController alloc] initWithTransitionStyle:UIPageViewControllerTransitionStyleScroll navigationOrientation:UIPageViewControllerNavigationOrientationHorizontal options:@{UIPageViewControllerOptionInterPageSpacingKey : @20}];
  c.dataSource = maker; c.delegate = maker;
  [c setViewControllers:@[ [maker page:0] ] direction:UIPageViewControllerNavigationDirectionForward animated:NO completion:nil];
  gWindow.rootViewController = c; SIMHostAdvance(0.3);
#define PAGE ((NumberedPage *)c.viewControllers.firstObject)
#define SAID(want) CHECK([gPages isEqual:want], "%@", gPages); [gPages setString:@""]
  SAID(@"+0");
  // The current page lies in the middle of three, also the first one, and an app may become the delegate of the scroll view.
  UIScrollView *inner = (UIScrollView *)c.view.subviews.firstObject;
  PageFollower *follower = [PageFollower new];
  inner.delegate = follower;
  const CGFloat wide = inner.bounds.size.width;
  CHECK(inner.contentOffset.x == wide && inner.contentSize.width == 3 * wide && inner.contentInset.left == -wide && inner.contentInset.right == 0);
  SIMHostSwipe(CGPointMake(300, 400), CGPointMake(60, 400), 0.2); SIMHostAdvance(2);
  CHECK(PAGE.number == 1 && c.childViewControllers.count == 1);
  CHECK(follower.most > 1.9 * wide && follower.ended == 1 && follower.last == wide && inner.delegate == follower);
  CHECK([gPages hasPrefix:@"w1"] && [gPages containsString:@"+1"] && [gPages containsString:@"-0"] && [gPages containsString:@"d0"], "%@", gPages); [gPages setString:@""];
  // Not far enough, so it goes back.
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(300, 400));
  for (int i = 1; i <= 20; i++) { SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(300 - 4 * i, 400)); SIMHostAdvance(0.03); }
  WriteOutput(root, @"pages-between");
  SIMHostAdvance(0.3);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(220, 400)); SIMHostAdvance(2);
  CHECK(PAGE.number == 1 && [gPages containsString:@"x1"] && ![gPages containsString:@"d"], "%@", gPages); [gPages setString:@""];
  __block int done = 0;
  [c setViewControllers:@[ [maker page:2] ] direction:UIPageViewControllerNavigationDirectionForward animated:YES completion:^(BOOL f) { done++; }];
  CHECK(done == 0); SIMHostAdvance(1);
  CHECK(((UIPageControl *)c.view.subviews.lastObject).currentPage == 2);
  CHECK(done == 1 && PAGE.number == 2 && ![gPages containsString:@"w"] && ![gPages containsString:@"d"], "%@", gPages);
  // Nothing after the last page.
  SIMHostSwipe(CGPointMake(300, 400), CGPointMake(60, 400), 0.2); SIMHostAdvance(2);
  CHECK(PAGE.number == 2);
  SIMHostSwipe(CGPointMake(60, 400), CGPointMake(300, 400), 0.2); SIMHostAdvance(2);
  CHECK(PAGE.number == 1);
  CHECK(CGRectEqualToRect([PAGE.view convertRect:PAGE.view.bounds toView:nil], CGRectMake(0, 0, c.view.bounds.size.width, c.view.bounds.size.height - 37 - c.view.safeAreaInsets.bottom)));
  // Without a data source, fingers no longer turn pages.
  c.dataSource = nil; SIMHostAdvance(0.1);
  SIMHostSwipe(CGPointMake(300, 400), CGPointMake(60, 400), 0.2); SIMHostAdvance(2);
  CHECK(PAGE.number == 1 && c.childViewControllers.count == 1);
  FreshRoot();
}
static void TestTextInput(void) {
  UIView *root = FreshRoot();
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(20, 100, 200, 200)];
  v.font = [UIFont systemFontOfSize:17];
  v.text = @"Hello there. It's one\nand a second line";
  [root addSubview:v]; SIMHostAdvance(0.1);
  id<UITextInputTokenizer> k = v.tokenizer;
  UITextPosition *p = [v positionFromPosition:v.beginningOfDocument offset:7];
  CHECK([[v textInRange:[k rangeEnclosingPosition:p withGranularity:UITextGranularityWord inDirection:UITextStorageDirectionForward]] isEqual:@"there"]);
  CHECK([[v textInRange:[k rangeEnclosingPosition:p withGranularity:UITextGranularitySentence inDirection:UITextStorageDirectionForward]] isEqual:@"Hello there. "]);
  CHECK([[v textInRange:[k rangeEnclosingPosition:[v positionFromPosition:p offset:7] withGranularity:UITextGranularityWord inDirection:UITextStorageDirectionForward]] isEqual:@"It's"]);
  CHECK([v offsetFromPosition:v.beginningOfDocument toPosition:[k positionFromPosition:p toBoundary:UITextGranularityWord inDirection:UITextStorageDirectionForward]] == 11);
  CHECK([k isPosition:v.beginningOfDocument atBoundary:UITextGranularityWord inDirection:UITextStorageDirectionBackward]);
  NSArray<UITextSelectionRect *> *r = [v selectionRectsForRange:[v textRangeFromPosition:v.beginningOfDocument toPosition:v.endOfDocument]];
  CHECK(r.count >= 2 && r.firstObject.containsStart && !r.firstObject.containsEnd && r.lastObject.containsEnd);
  CHECK([v positionFromPosition:p inDirection:UITextLayoutDirectionUp offset:1] == nil);
  CHECK([v comparePosition:[v positionFromPosition:p inDirection:UITextLayoutDirectionDown offset:1] toPosition:p] == NSOrderedDescending);

  // Hyphens: a narrow label with long words needs fewer lines.
  NSString *s = @"Characteristically extraordinary representations demonstrate internationalization responsibilities";
  CGFloat h[2];
  for (int i = 0; i < 2; i++) {
    NSMutableParagraphStyle *ps = [NSMutableParagraphStyle new]; ps.hyphenationFactor = i;
    NSAttributedString *a = [[NSAttributedString alloc] initWithString:s attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:17], NSParagraphStyleAttributeName : ps}];
    h[i] = [a boundingRectWithSize:CGSizeMake(210, 1000) options:NSStringDrawingUsesLineFragmentOrigin context:nil].size.height;
  }
  CHECK(h[1] < h[0]);

  UICollectionViewLayoutAttributes *at = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  at.transform3D = CATransform3DMakeRotation(1, 0, 1, 0);
  CHECK(CATransform3DEqualToTransform(((UICollectionViewLayoutAttributes *)[at copy]).transform3D, at.transform3D));
  at.transform = CGAffineTransformMakeScale(2, 2); at.size = CGSizeMake(10, 10);
  NEAR(at.frame.size.width, 20, 0.01);
  UINavigationController *n = [[UINavigationController alloc] initWithNavigationBarClass:nil toolbarClass:[UIToolbar class]];
  CHECK(n.navigationBar != nil && n.toolbar != nil);
  // the older pictures of a toolbar: an empty one shows nothing
  UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 100, 44)];
  UIView *line = bar.subviews.firstObject.subviews.lastObject;
  CHECK(line.alpha > 0);
  [bar setBackgroundImage:[UIImage new] forToolbarPosition:UIBarPositionAny barMetrics:UIBarMetricsDefault];
  [bar setShadowImage:[UIImage new] forToolbarPosition:UIBarPositionAny];
  CHECK(line.alpha == 0);
  CHECK([bar backgroundImageForToolbarPosition:UIBarPositionAny barMetrics:UIBarMetricsDefault] && [bar shadowImageForToolbarPosition:UIBarPositionAny]);
}
@interface FilesPicked : NSObject <UIDocumentPickerDelegate>
@property(nonatomic, copy) NSArray<NSURL *> *URLs;
@end
@implementation FilesPicked
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)u { _URLs = u; }
@end
static void TestFilePicker(UIViewController *top) {
  NSFileManager *files = NSFileManager.defaultManager;
  NSString *folder = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString], *inside = [folder stringByAppendingPathComponent:@"Songs"];
  [files createDirectoryAtPath:inside withIntermediateDirectories:YES attributes:nil error:NULL];
  [@"one" writeToFile:[folder stringByAppendingPathComponent:@"Notes.txt"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  [@"two" writeToFile:[inside stringByAppendingPathComponent:@"Wave.mp3"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  // Copies from earlier runs would give this one another name.
  [files removeItemAtPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-Inbox", NSBundle.mainBundle.bundleIdentifier ?: @"App"]] error:NULL];
  setenv("SIM_FILES", folder.fileSystemRepresentation, 1);
  FilesPicked *d = [FilesPicked new];
  // One file is picked by a tap, here a copy of one in a folder.
  UIDocumentPickerViewController *p = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[ @"public.data" ] inMode:UIDocumentPickerModeImport];
  p.delegate = d;
  [top presentViewController:p animated:YES completion:nil]; SIMHostAdvance(0.7);
  SIMHostTap(Center(@"Songs")); SIMHostAdvance(0.7);
  SIMHostTap(Center(@"Wave.mp3")); SIMHostAdvance(0.7);
  CHECK(!top.presentedViewController && d.URLs.count == 1 && [d.URLs[0].lastPathComponent hasPrefix:@"Wave"] && ![d.URLs[0].path hasPrefix:folder]);  // "Wave 2.mp3" beside another run's copy
  CHECK([[NSString stringWithContentsOfURL:d.URLs[0] encoding:NSUTF8StringEncoding error:NULL] isEqual:@"two"]);
  [files removeItemAtURL:d.URLs[0] error:NULL];
  // With more than one, a tap only marks a file.
  p = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[ @"public.data" ] inMode:UIDocumentPickerModeOpen];
  p.delegate = d; p.allowsMultipleSelection = YES; d.URLs = nil;
  [top presentViewController:p animated:YES completion:nil]; SIMHostAdvance(0.7);
  SIMHostTap(Center(@"Notes.txt")); SIMHostAdvance(0.3);
  CHECK(top.presentedViewController && !d.URLs);
  SIMHostTap(Center(@"Open")); SIMHostAdvance(0.7);
  CHECK(!top.presentedViewController && d.URLs.count == 1 && [d.URLs[0].path isEqual:[folder stringByAppendingPathComponent:@"Notes.txt"]]);
  // What the app hands out goes into the folder, under a name of its own.
  p = [[UIDocumentPickerViewController alloc] initForExportingURLs:d.URLs asCopy:YES];
  p.delegate = d; d.URLs = nil;
  [top presentViewController:p animated:YES completion:nil]; SIMHostAdvance(0.7);
  SIMHostTap(Center(@"Save")); SIMHostAdvance(0.7);
  CHECK(d.URLs.count == 1 && [d.URLs[0].lastPathComponent isEqual:@"Notes 2.txt"] && [files fileExistsAtPath:d.URLs[0].path]);
  unsetenv("SIM_FILES"); [files removeItemAtPath:folder error:NULL];
}
static CGFloat PixelAt(UIImage *i, int x, int y, int channel);
static void TestMoreNames(NSString *root) {
  UIView *r = FreshRoot();
  UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, 100, 200, 40)];
  l.text = @"Shadow"; l.font = [UIFont boldSystemFontOfSize:30];
  l.shadowColor = UIColor.redColor; l.shadowOffset = CGSizeMake(2, 2);
  [r addSubview:l];
  UIImage *tile = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(20, 20)] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.blueColor setFill]; UIRectFill(CGRectMake(0, 0, 20, 20));
    [UIColor.yellowColor setFill]; UIRectFill(CGRectMake(0, 0, 10, 10));
  }];
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(20, 160, 100, 60)];
  v.backgroundColor = [UIColor colorWithPatternImage:tile];
  UIView *in = [[UIView alloc] initWithFrame:CGRectMake(40, 20, 20, 20)];
  in.backgroundColor = UIColor.greenColor;
  [v addSubview:in];
  [r addSubview:v];
  // A view that is moved behind its siblings still covers the tiles.
  UIGraphicsImageRendererFormat *plain = [UIGraphicsImageRendererFormat new];
  plain.scale = 1;
  for (NSNumber *z in @[ @0, @-1, @-30 ]) {
    in.layer.zPosition = z.doubleValue;
    SIMHostAdvance(0.05);
    UIImage *drawn = [[[UIGraphicsImageRenderer alloc] initWithSize:v.bounds.size format:plain] imageWithActions:^(UIGraphicsImageRendererContext *c) { [v.layer renderInContext:c.CGContext]; }];
    CHECK(PixelAt(drawn, 50, 30, 1) > 0.9 && PixelAt(drawn, 50, 30, 0) < 0.1 && PixelAt(drawn, 25, 5, 0) > 0.9, "z %@: %g %g", z, PixelAt(drawn, 50, 30, 0), PixelAt(drawn, 25, 5, 0));
  }
  const CGFloat *k = CGColorGetComponents(v.backgroundColor.CGColor);
  CHECK(fabs(k[0] - 0.25) < 0.05 && fabs(k[2] - 0.75) < 0.05, "%g %g", k[0], k[2]);
  UINavigationBar *bar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 300, r.bounds.size.width, 44)];
  [r addSubview:bar];
  [bar pushNavigationItem:[[UINavigationItem alloc] initWithTitle:@"First"] animated:NO];
  [bar pushNavigationItem:[[UINavigationItem alloc] initWithTitle:@"Second"] animated:NO];
  SIMHostAdvance(0.1);
  WriteOutput(root, @"more-names");
  CHECK(bar.items.count == 2 && [[bar popNavigationItemAnimated:NO].title isEqual:@"Second"] && [bar.topItem.title isEqual:@"First"] && ![bar popNavigationItemAnimated:NO]);
  CHECK([[UIKeyCommand keyCommandWithInput:@"k" modifierFlags:0 action:@selector(copy:) discoverabilityTitle:@"Keep"].discoverabilityTitle isEqual:@"Keep"]);
  // The old popover, and pickers that can only be cancelled.
  UIViewController *c = [UIViewController new];
  c.contentSizeForViewInPopover = CGSizeMake(200, 100);
  UIPopoverController *p = [[UIPopoverController alloc] initWithContentViewController:c];
  [p presentPopoverFromRect:l.bounds inView:l permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES]; SIMHostAdvance(0.5);
  CHECK(p.popoverVisible && c.view.window && p.popoverArrowDirection == UIPopoverArrowDirectionUp);
  [p dismissPopoverAnimated:YES]; SIMHostAdvance(0.5);
  CHECK(!p.popoverVisible && !c.view.window);
  UIViewController *top = r.window.rootViewController;
  [top presentViewController:[UIImagePickerController new] animated:YES completion:nil]; SIMHostAdvance(0.7);
  CHECK(SIMHostFindElement(@"No Photos"));
  SIMHostTap(Center(@"Cancel")); SIMHostAdvance(0.6);
  CHECK(!top.presentedViewController);
  [top presentViewController:[[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[ @"public.data" ] inMode:UIDocumentPickerModeImport] animated:YES completion:nil]; SIMHostAdvance(0.7);
  CHECK(SIMHostFindElement(@"Folder is Empty"));
  SIMHostTap(Center(@"Cancel")); SIMHostAdvance(0.6);
  CHECK(!top.presentedViewController);
  TestFilePicker(top);
  // A half height sheet goes up by the keyboard's height, and back.
  c = [UIViewController new];
  c.sheetPresentationController.detents = @[ [UISheetPresentationControllerDetent mediumDetent] ];
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 40, 200, 30)];
  f.accessibilityLabel = @"In a sheet";
  [c.view addSubview:f];
  [top presentViewController:c animated:YES completion:nil]; SIMHostAdvance(0.8);
  CGFloat low = Center(@"In a sheet").y;
  SIMHostSetHardwareKeyboard(NO);
  [f becomeFirstResponder]; SIMHostAdvance(0.8);
  CGFloat up = low - Center(@"In a sheet").y;
  CHECK(up > 200 && up < 400, "%g", up);
  [f resignFirstResponder]; SIMHostAdvance(0.8);
  SIMHostSetHardwareKeyboard(YES);
  CHECK(fabs(Center(@"In a sheet").y - low) < 0.5, "%g", Center(@"In a sheet").y - low);
  [top dismissViewControllerAnimated:NO completion:nil]; SIMHostAdvance(0.3);
}
static void TestEditMenu(void) {
  UIView *root = FreshRoot();
  Bubble *b = [[Bubble alloc] initWithFrame:CGRectMake(50, 300, 200, 40)];
  [root addSubview:b];
  [b becomeFirstResponder];
  UIEditMenuInteraction *i = [[UIEditMenuInteraction alloc] initWithDelegate:b];
  [b addInteraction:i];
  [i presentEditMenuWithConfiguration:[UIEditMenuConfiguration configurationWithIdentifier:nil sourcePoint:CGPointMake(100, 0)]]; SIMHostAdvance(0.5);
  CHECK(SIMHostFindElement(@"Copy") && !SIMHostFindElement(@"Paste") && SIMHostFindElement(@"Action 0") && !SIMHostFindElement(@"Action 5"));
  for (int n = 0; n < 4 && !SIMHostFindElement(@"Action 5"); n++) { SIMHostTap(Center(@"Forward")); SIMHostAdvance(0.2); }
  CHECK(SIMHostFindElement(@"Action 5") && SIMHostFindElement(@"Back") && !SIMHostFindElement(@"Forward"));
  SIMHostTap(Center(@"Action 5")); SIMHostAdvance(0.5);
  CHECK([UIPasteboard.generalPasteboard.string isEqual:@"Action 5"] && !SIMHostFindElement(@"Back"));
  UIMenuController *m = UIMenuController.sharedMenuController;
  m.menuItems = @[ [[UIMenuItem alloc] initWithTitle:@"Translate" action:@selector(translate:)] ];
  [m showMenuFromView:b rect:b.bounds]; SIMHostAdvance(0.5);
  CHECK(m.menuVisible && m.menuFrame.size.height == 48 && CGRectGetMaxY(m.menuFrame) < 300);
  SIMHostTap(Center(@"Translate")); SIMHostAdvance(0.5);
  CHECK(!m.menuVisible && [UIPasteboard.generalPasteboard.string isEqual:@"translated"]);
  [m showMenuFromView:b rect:b.bounds]; SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(200, 700)); SIMHostAdvance(0.5);
  CHECK(!m.menuVisible && !SIMHostFindElement(@"Translate"));
  m.menuItems = nil;
  [b resignFirstResponder];
}
static NSUInteger CountKind(NSArray<UIView *> *views, NSString *kind) {
  NSUInteger n = 0;
  for (UIView *v in views) n += [NSStringFromClass([v class]) isEqualToString:kind] + CountKind(v.subviews, kind);
  return n;
}
// The keyboard belongs to the key window. It leaves when another window becomes key, and comes back with the old one.
static void TestKeyboardOfKeyWindow(void) {
  SIMHostSetHardwareKeyboard(NO);
  __block BOOL shown = NO;
  id a = [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillShowNotification object:nil queue:nil usingBlock:^(NSNotification *n) { shown = YES; }];
  id b = [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillHideNotification object:nil queue:nil usingBlock:^(NSNotification *n) { shown = NO; }];
  UIView *root = FreshRoot();
  UITextField *under = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, 200, 40)], *over = [[UITextField alloc] initWithFrame:CGRectMake(20, 200, 200, 40)];
  over.accessibilityIdentifier = @"over";
  [root addSubview:under]; [under becomeFirstResponder]; SIMHostAdvance(1);
  CHECK(shown);
  UIWindow *w = [[UIWindow alloc] initWithFrame:gWindow.bounds];
  w.rootViewController = [UIViewController new];
  [w.rootViewController.view addSubview:over];
  [w makeKeyAndVisible]; SIMHostAdvance(1);
  CHECK(!shown); CHECK(under.isFirstResponder);
  // Focus that code gives to a field below doesn't bring it back, a finger on a field in front does.
  [under resignFirstResponder]; [under becomeFirstResponder]; SIMHostAdvance(1);
  CHECK(!shown); CHECK(w.isKeyWindow);
  SIMHostTap(Center(@"over")); SIMHostAdvance(1);
  CHECK(shown); CHECK(over.isFirstResponder);
  [over resignFirstResponder]; [under becomeFirstResponder]; SIMHostAdvance(1);
  CHECK(!shown);
  w.hidden = YES; [gWindow makeKeyWindow]; SIMHostAdvance(1);
  CHECK(shown);
  [under resignFirstResponder]; SIMHostAdvance(1);
  CHECK(!shown);
  // A field in a window that isn't key takes the keyboard when it is tapped.
  UIWindow *part = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, gWindow.bounds.size.width, 300)];
  part.rootViewController = [UIViewController new];
  [part.rootViewController.view addSubview:over];
  part.hidden = NO; SIMHostAdvance(0.1);
  CHECK(!part.isKeyWindow);
  SIMHostTap(Center(@"over")); SIMHostAdvance(1);
  CHECK(shown); CHECK(part.isKeyWindow);
  [over resignFirstResponder]; part.hidden = YES; [gWindow makeKeyWindow]; SIMHostAdvance(1);
  // Without a scene a window is off the screen, and the one before it is key again.
  [under becomeFirstResponder]; SIMHostAdvance(1);
  UIWindowScene *scene = [UIWindowScene new];  // this program has none
  w.windowScene = scene;
  w.hidden = NO; [w makeKeyWindow]; SIMHostAdvance(1);
  CHECK(!shown); CHECK(w.isKeyWindow);
  w.windowScene = nil; SIMHostAdvance(1);
  CHECK(!w.hidden); CHECK(![UIApplication.sharedApplication.windows containsObject:w]); CHECK(gWindow.isKeyWindow); CHECK(shown);
  w.windowScene = scene; SIMHostAdvance(0.1);
  CHECK([UIApplication.sharedApplication.windows containsObject:w]); CHECK(gWindow.isKeyWindow);
  w.hidden = YES;
  UIWindow *own = [[SceneWindow alloc] initWithWindowScene:scene];
  CHECK(own.windowScene == scene && own.hidden && own.screen == UIScreen.mainScreen && CGRectEqualToRect(own.bounds, UIScreen.mainScreen.bounds));
  [under resignFirstResponder]; SIMHostAdvance(1);
  [NSNotificationCenter.defaultCenter removeObserver:a]; [NSNotificationCenter.defaultCenter removeObserver:b];
  SIMHostSetHardwareKeyboard(YES);
}
static void TestKeyboard(NSString *root) {
  NSString *dir = [root stringByAppendingPathComponent:@"text"];
  [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
  SIMHostSetHardwareKeyboard(NO);
  NSMutableArray *notes = [NSMutableArray new];
  NSArray *names = @[ UIKeyboardWillShowNotification, UIKeyboardDidShowNotification, UIKeyboardWillHideNotification, UIKeyboardDidHideNotification ];
  NSMutableArray *watching = [NSMutableArray new];
  __block CGRect end = CGRectZero;
  for (NSString *n in names) [watching addObject:[NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) {
    [notes addObject:[n substringWithRange:NSMakeRange(10, n.length - 22)]];
    end = [x.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
  }]];
  TextViewController *page = [TextViewController new];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:page]; SIMHostAdvance(0.5);
  UIView *follower = [UIView new];
  follower.translatesAutoresizingMaskIntoConstraints = NO;
  [page.view addSubview:follower];
  [NSLayoutConstraint activateConstraints:@[ [follower.bottomAnchor constraintEqualToAnchor:page.view.keyboardLayoutGuide.topAnchor], [follower.heightAnchor constraintEqualToConstant:10], [follower.leadingAnchor constraintEqualToAnchor:page.view.leadingAnchor], [follower.widthAnchor constraintEqualToConstant:0] ]];
  SIMHostAdvance(0);
  CGFloat h = UIScreen.mainScreen.bounds.size.height;
  CHECK(CGRectGetMaxY(follower.frame) == h - 34, "%f", CGRectGetMaxY(follower.frame));
  Both(dir, @"start");
  SIMHostTap(Center(@"name")); SIMHostAdvance(1);
  CHECK([notes isEqual:(@[ @"WillShow", @"DidShow" ])], "%@", notes);
  CHECK(end.origin.y == h - 291 && end.size.height == 291);
  CHECK(CGRectGetMaxY(follower.frame) == h - 291, "%f", CGRectGetMaxY(follower.frame));
  TapKeys(@"Hi");
  CHECK([SIMHostFindElement(@"name")[@"value"] isEqual:@"Hi"], "%@", SIMHostFindElement(@"name"));
  Both(dir, @"name-typed");
  // Letters over held keys. They stay inside the screen, and go when the finger does.
  NSUInteger before = CountKind([UIApplication.sharedApplication valueForKey:@"simWindows"], @"_UIKBKeyPopup");
  SIMHostTouch(UITouchPhaseBegan, 1, Center(@"q")); SIMHostTouch(UITouchPhaseMoved, 1, Center(@"g")); SIMHostAdvance(0.05);
  WriteOutput(dir, @"key-held-light");
  CHECK(before == 0 && CountKind([UIApplication.sharedApplication valueForKey:@"simWindows"], @"_UIKBKeyPopup") == 1);
  SIMHostTouch(UITouchPhaseMoved, 1, Center(@"p")); SIMHostAdvance(0.05);
  WriteOutput(dir, @"key-held-edge-light");
  SIMHostTouch(UITouchPhaseCancelled, 1, Center(@"p")); SIMHostAdvance(0.05);
  CHECK(CountKind([UIApplication.sharedApplication valueForKey:@"simWindows"], @"_UIKBKeyPopup") == 0);
  SIMHostTap(Center(@"next")); SIMHostAdvance(1);
  Both(dir, @"email-keyboard");
  CHECK(end.size.height == 336);
  TapKeys(@"a@b");
  CHECK([SIMHostFindElement(@"email")[@"value"] isEqual:@"a@b"], "%@", SIMHostFindElement(@"email"));
  SIMHostTap(Center(@"next")); SIMHostAdvance(1);
  TapKeys(@"abc"); SIMHostAdvance(2);
  Both(dir, @"password-typed");
  [notes removeAllObjects];
  SIMHostTap(Center(@"done")); SIMHostAdvance(1);
  CHECK([notes isEqual:(@[ @"WillHide", @"DidHide" ])], "%@", notes);
  CHECK(!SIMHostFindElement(@"space") && CGRectGetMaxY(follower.frame) == h - 34);
  Both(dir, @"fields-done");

  page = [TextViewController new];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:page]; SIMHostAdvance(0.5);
  SIMHostTap(Center(@"amount")); SIMHostAdvance(1);
  TapKeys(@"12.5");
  CHECK([SIMHostFindElement(@"amount")[@"value"] isEqual:@"12.5"], "%@", SIMHostFindElement(@"amount"));
  Both(dir, @"decimal-pad");
  SIMHostTap(Center(@"keyboard-done")); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"keyboard-done"));
  SIMHostTap(Center(@"editor")); SIMHostAdvance(1);
  UITextView *editor = (UITextView *)[page valueForKey:@"_editor"];
  UIPasteboard.generalPasteboard.string = @"pasted";
  CGPoint mid = Center(@"editor");
  SIMHostTouch(UITouchPhaseBegan, 0, mid); SIMHostAdvance(1); SIMHostTouch(UITouchPhaseEnded, 0, mid); SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Select All") && SIMHostFindElement(@"Paste") && !SIMHostFindElement(@"Copy"));
  Both(dir, @"edit-menu");
  SIMHostTap(Center(@"Select All")); SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Copy") && !SIMHostFindElement(@"Select All") && editor.selectedRange.length == 15);
  Both(dir, @"selected");
  // The lower handle, dragged left over "text."
  CGRect last = [editor convertRect:[editor caretRectForPosition:editor.endOfDocument] toView:nil];
  CGFloat to = [editor convertRect:[editor caretRectForPosition:[editor positionFromPosition:editor.beginningOfDocument offset:10]] toView:nil].origin.x;
  SIMHostSwipe(CGPointMake(last.origin.x + 1, CGRectGetMaxY(last) + 6), CGPointMake(to + 1, CGRectGetMaxY(last) + 6), 0.5); SIMHostAdvance(0.5);
  CHECK(NSEqualRanges(editor.selectedRange, NSMakeRange(0, 10)), "%@", NSStringFromRange(editor.selectedRange));
  SIMHostTap(Center(@"Copy")); SIMHostAdvance(0.5);
  CHECK([UIPasteboard.generalPasteboard.string isEqual:@"Edit this "] && !SIMHostFindElement(@"Copy"), "%@", UIPasteboard.generalPasteboard.string);
  [editor selectAll:nil]; SIMHostAdvance(0.5);
  TapKeys(@"Ok\nTwo\nThree"); SIMHostAdvance(1);
  CHECK([editor.text isEqual:@"Ok\nTwo\nThree"], "%@", editor.text);
  Both(dir, @"editor-lines");
  // Capital letters: two taps on shift lock it. Two spaces end a sentence. Delete repeats while held.
  editor.text = @"x"; SIMHostAdvance(0.1);
  CGPoint shift = Center(@"shift");
  SIMHostTap(shift); SIMHostAdvance(0.05); SIMHostTap(shift); SIMHostAdvance(0.1);
  TapKeys(@"AB");
  SIMHostTap(shift); SIMHostAdvance(0.1);
  TapKeys(@"c  d");
  CHECK([editor.text isEqual:@"xABc. d"] || [editor.text isEqual:@"xABc. D"], "%@", editor.text);
  SIMHostTouch(UITouchPhaseBegan, 0, Center(@"delete")); SIMHostAdvance(2); SIMHostTouch(UITouchPhaseEnded, 0, Center(@"delete")); SIMHostAdvance(0.1);
  CHECK(!editor.text.length, "%@", editor.text);
  // A hardware keyboard sends the keys away and keeps the view above them.
  SIMHostType(@"q"); SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"space") && SIMHostFindElement(@"keyboard-done"));
  CHECK(CGRectGetMaxY(gWindow.bounds) - end.origin.y == 44 + 34, "%f", end.origin.y);
  SIMHostKey(@"keyboard"); SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"space"));
  SIMHostTap(Center(@"keyboard-done")); SIMHostAdvance(1);
  Both(dir, @"editor-done");
  for (id w in watching) [NSNotificationCenter.defaultCenter removeObserver:w];
  SIMHostSetHardwareKeyboard(YES);
}

// The controls of test-apps/14-glass-uikit; frames are those of iOS 27.2.
static void TestGlass(NSString *root) {
  UITabBarController *tabs = [UITabBarController new];
  __block UIScrollView *scroll = nil;
  UITabViewControllerProvider page = ^UIViewController *(UITab *t) {
    UIViewController *c = [UIViewController new];
    c.title = @"Page";
    UIScrollView *s = [[UIScrollView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    s.contentSize = CGSizeMake(402, 3000);
    c.view = s;
    if (!scroll) scroll = s;
    UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithPrimaryAction:[UIAction actionWithTitle:@"Done" image:nil identifier:nil handler:^(UIAction *a) {}]];
    done.style = UIBarButtonItemStyleProminent;
    UIBarButtonItem *like = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"heart"] style:UIBarButtonItemStylePlain target:nil action:NULL];
    UIBarButtonItem *share = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"heart"] style:UIBarButtonItemStylePlain target:nil action:NULL];
    like.accessibilityIdentifier = @"like"; share.accessibilityIdentifier = @"share"; done.accessibilityIdentifier = @"done";
    c.navigationItem.rightBarButtonItems = @[ done, [UIBarButtonItem fixedSpaceItem], share, like ];
    return [[UINavigationController alloc] initWithRootViewController:c];
  };
  UISearchTab *search = [[UISearchTab alloc] initWithViewControllerProvider:page];
  tabs.tabs = @[ [[UITab alloc] initWithTitle:@"Home" image:[UIImage systemImageNamed:@"house"] identifier:@"home" viewControllerProvider:page],
                 [[UITab alloc] initWithTitle:@"Library" image:nil identifier:@"library" viewControllerProvider:page], search ];
  tabs.tabBarMinimizeBehavior = UITabBarMinimizeBehaviorOnScrollDown;
  UILabel *l = [UILabel new];
  l.text = @"Now playing";
  l.accessibilityIdentifier = @"accessory";
  tabs.bottomAccessory = [[UITabAccessory alloc] initWithContentView:l];
  CHECK(l.traitCollection.tabAccessoryEnvironment != UITabAccessoryEnvironmentInline);
  __block int moved = 0;
  [l registerForTraitChanges:@[ UITraitTabAccessoryEnvironment.class ] withHandler:^(id who, UITraitCollection *old) { moved++; }];
  gWindow.rootViewController = tabs;
  SIMHostAdvance(0.1);
  CHECK(l.traitCollection.tabAccessoryEnvironment == UITabAccessoryEnvironmentRegular && tabs.view.traitCollection.tabAccessoryEnvironment == UITabAccessoryEnvironmentNone);
  moved = 0;
  CHECK(tabs.selectedTab == tabs.tabs[0] && search.tabBarController == tabs);
  CHECK(Near(FrameOf(@"Home"), 25, 795, 124, 54) && Near(FrameOf(@"Library"), 139, 795, 124, 54) && Near(FrameOf(@"Search"), 253, 795, 124, 54));
  UIView *button = SIMViewOfTab(tabs.tabs[1]);  // what a popover from a tab points at
  CHECK(button && button == SIMViewOfTab(tabs.viewControllers[1].tabBarItem) && CGRectContainsRect(CGRectInset(FrameOf(@"Library"), -1, -1), [button convertRect:button.bounds toView:nil]));
  CHECK(Near(FrameOf(@"accessory"), 21, 735, 360, 48));
  // The two images share a capsule, so they touch; the space keeps Done 12 points away.
  CGRect like = FrameOf(@"like"), share = FrameOf(@"share"), done = FrameOf(@"done");
  CHECK(fabs(CGRectGetMaxX(like) - share.origin.x) < 0.5 && fabs(done.origin.x - CGRectGetMaxX(share) - 12) < 0.5 && fabs(CGRectGetMaxX(done) - 386) < 0.5);
  CGFloat inset = scroll.adjustedContentInset.bottom;
  SIMHostSwipe(CGPointMake(200, 500), CGPointMake(200, 480), 0.3);
  SIMHostAdvance(1);
  CHECK(Near(FrameOf(@"Library"), 139, 795, 124, 54));  // not far enough
  SIMHostSwipe(CGPointMake(200, 650), CGPointMake(200, 300), 0.3);
  SIMHostAdvance(2);
  CHECK(Near(FrameOf(@"Home"), 28, 798, 48, 48) && Near(FrameOf(@"Search"), 326, 798, 48, 48) && CGRectIsNull(FrameOf(@"Library")));
  CHECK(Near(FrameOf(@"accessory"), 90, 798, 222, 48));
  CHECK(l.traitCollection.tabAccessoryEnvironment == UITabAccessoryEnvironmentInline && moved == 1);
  CHECK(fabs(inset - scroll.adjustedContentInset.bottom - 56) < 0.5);
  // Scrolling up a little keeps it small, a tap brings it back.
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 400), 0.6);
  SIMHostAdvance(1);
  CHECK(Near(FrameOf(@"Home"), 28, 798, 48, 48));
  SIMHostTap(CGPointMake(51, 821));
  SIMHostAdvance(1);
  CHECK(Near(FrameOf(@"Home"), 25, 795, 124, 54) && Near(FrameOf(@"accessory"), 21, 735, 360, 48) && tabs.selectedIndex == 0);
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 500), 0.3);
  SIMHostAdvance(1);
  CHECK(CGRectIsNull(FrameOf(@"Library")));
  for (int i = 0; i < 6; i++) { SIMHostSwipe(CGPointMake(200, 200), CGPointMake(200, 700), 0.2); SIMHostAdvance(1.5); }
  CHECK(!CGRectIsNull(FrameOf(@"Library")));  // back at the top
  SIMHostSwipe(CGPointMake(200, 650), CGPointMake(200, 300), 0.3);
  SIMHostAdvance(2);
  SIMHostTap(CGPointMake(350, 821));
  SIMHostAdvance(1);
  CHECK(tabs.selectedTab == search && !CGRectIsNull(FrameOf(@"Library")), "%@ %@ %@", tabs.selectedTab.title, NSStringFromCGRect(FrameOf(@"Library")), NSStringFromCGRect(FrameOf(@"Search")));

  // Controls: a tap on a segment, and a drag of the selection.
  UIViewController *c = [UIViewController new];
  UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:@[ @"Day", @"Week", @"Month" ]];
  s.frame = CGRectMake(24, 545, 340, 36);
  s.selectedSegmentIndex = 0;
  [c.view addSubview:s];
  UIButtonConfiguration *k = [UIButtonConfiguration glassButtonConfiguration];
  k.title = @"Glass";
  UIButton *b = [UIButton buttonWithConfiguration:k primaryAction:nil];
  b.frame = CGRectMake(40, 110, 0, 0);
  [b sizeToFit];
  CHECK(b.bounds.size.height > 30);
  // A control made before it has a place takes the accent of where it is put.
  UIView *accented = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
  accented.tintColor = UIColor.redColor;
  UISlider *late = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 200, 34)];
  late.value = 0.5;
  [accented addSubview:late];
  BOOL red = NO;
  for (UIView *part in late.subviews) red |= [part.backgroundColor isEqual:UIColor.redColor];
  CHECK(red);
  NEAR(b.frame.origin.x, 40, 1e-6); NEAR(b.frame.origin.y, 110, 1e-6);
  UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]];
  v.frame = CGRectMake(0, 0, 80, 60);
  v.cornerConfiguration = [UICornerConfiguration configurationWithUniformRadius:[[UICornerRadius alloc] initWithFixedRadius:12]];
  [v layoutIfNeeded];
  CHECK(v.layer.cornerRadius == 12);
  v.cornerConfiguration = [UICornerConfiguration capsuleConfiguration];
  [v layoutIfNeeded];
  CHECK(v.layer.cornerRadius == 30);
  gWindow.rootViewController = c;
  SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(307, 563));
  SIMHostAdvance(0.5);
  CHECK(s.selectedSegmentIndex == 2);
  SIMHostSwipe(CGPointMake(307, 563), CGPointMake(194, 563), 0.4);
  SIMHostAdvance(0.5);
  CHECK(s.selectedSegmentIndex == 1);
  SIMHostTap(CGPointMake(194, 563));
  SIMHostAdvance(0.5);
  CHECK(s.selectedSegmentIndex == 1);
}


#pragma mark Appearance, traits and "nothing here" pages
static NSMutableArray<NSString *> *gLife;
@interface LifePage : UIViewController
@property(nonatomic) BOOL ownsChildren, hasSearch;
@property(nonatomic) NSInteger asked;
@end
@implementation LifePage
- (void)say:(NSString *)what {
  NSString *how = self.isBeingPresented ? @"presented" : self.isBeingDismissed ? @"dismissed" : self.isMovingToParentViewController ? @"in" : self.isMovingFromParentViewController ? @"out" : @"-";
  [gLife addObject:[NSString stringWithFormat:@"%@ %@ %@", self.title, what, how]];
}
- (BOOL)shouldAutomaticallyForwardAppearanceMethods { return !_ownsChildren; }
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; [self say:@"will"]; }
- (void)viewIsAppearing:(BOOL)a { [super viewIsAppearing:a]; CHECK(self.view.window != nil && self.view.bounds.size.width > 0); [self say:@"is"]; }
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; [self say:@"did"]; }
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; [self say:@"leaves"]; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [self say:@"left"]; }
- (void)updateContentUnavailableConfigurationUsingState:(UIContentUnavailableConfigurationState *)s { _asked++; if (_hasSearch) self.contentUnavailableConfiguration = [UIContentUnavailableConfiguration searchConfiguration]; }
- (void)styleOf:(LifePage *)c was:(UITraitCollection *)old { [gLife addObject:[NSString stringWithFormat:@"action %d", (int)old.userInterfaceStyle]]; }
@end
static LifePage *Life(NSString *t) { LifePage *p = [LifePage new]; p.title = t; p.view.backgroundColor = UIColor.systemBackgroundColor; return p; }
static void TestAppearing(NSString *dir) {
#define LIFE(...) { NSArray *want = @[ __VA_ARGS__ ]; CHECK([gLife isEqual:want], "%@", [gLife componentsJoinedByString:@", "]); [gLife removeAllObjects]; }
  gLife = [NSMutableArray new];
  LifePage *a = Life(@"a"), *b = Life(@"b"), *c = Life(@"c");
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  gWindow.rootViewController = n; SIMHostAdvance(0.3);
  LIFE(@"a will in", @"a is in", @"a did in");
  [n pushViewController:b animated:YES]; SIMHostAdvance(1);
  LIFE(@"a leaves -", @"b will in", @"b is in", @"a left -", @"b did in");
  [n popViewControllerAnimated:YES]; SIMHostAdvance(1);
  LIFE(@"b leaves out", @"a will -", @"a is -", @"b left out", @"a did -");
  c.modalPresentationStyle = UIModalPresentationFullScreen;
  [n presentViewController:c animated:YES completion:nil]; SIMHostAdvance(1);
  LIFE(@"a leaves -", @"c will presented", @"c is presented", @"a left -", @"c did presented");
  [c dismissViewControllerAnimated:YES completion:nil]; SIMHostAdvance(1);
  LIFE(@"c leaves dismissed", @"a will -", @"a is -", @"c left dismissed", @"a did -");
  // A container that tells its children itself.
  LifePage *box = Life(@"box"), *x = Life(@"x"), *y = Life(@"y");
  box.ownsChildren = YES;
  [box addChildViewController:x]; [box.view addSubview:x.view]; [x didMoveToParentViewController:box];
  gWindow.rootViewController = box; SIMHostAdvance(0.3);
  CHECK(![[gLife componentsJoinedByString:@","] containsString:@",x "]); [gLife removeAllObjects];
  [x beginAppearanceTransition:YES animated:NO]; [x endAppearanceTransition];
  LIFE(@"x will in", @"x is in", @"x did in");
  box.ownsChildren = NO;
  [box addChildViewController:y];
  __block BOOL done = NO;
  [box transitionFromViewController:x toViewController:y duration:0.3 options:0 animations:nil completion:^(BOOL f) { done = f; }];
  SIMHostAdvance(1);
  CHECK(done && !x.view.superview && y.view.superview == box.view);
  LIFE(@"x leaves -", @"y will in", @"y is in", @"x left -", @"y did in");
  // Measured on iOS 27.2: a container without child controllers that says it itself is the only one who does. If nobody does, UIKit does.
  LifePage *h = Life(@"h"), *k = Life(@"k"), *kid = Life(@"kid");
  [k addChildViewController:kid]; [k.view addSubview:kid.view];
  [h viewWillAppear:NO]; [box.view addSubview:h.view]; [h viewDidAppear:NO]; SIMHostAdvance(0.1);
  LIFE(@"h will -", @"h did -");
  [h.view removeFromSuperview]; SIMHostAdvance(0.1);
  LIFE(@"h leaves -", @"h left -");
  [k viewWillAppear:NO]; [box.view addSubview:k.view]; [k viewDidAppear:NO]; SIMHostAdvance(0.1);
  LIFE(@"k will -", @"kid will in", @"k did -", @"kid is in", @"kid did in");
  [k.view removeFromSuperview]; SIMHostAdvance(0.1); [gLife removeAllObjects];
  [box.view addSubview:h.view]; SIMHostAdvance(0.1);
  LIFE(@"h will -", @"h is -", @"h did -");
  [h.view removeFromSuperview]; SIMHostAdvance(0.1); [gLife removeAllObjects];
  // Trait changes.
  __block int told = 0;
  id r = [box registerForTraitChanges:@[ [UITraitUserInterfaceStyle class] ] withHandler:^(LifePage *me, UITraitCollection *old) { told++; CHECK(me == box && old.userInterfaceStyle != me.traitCollection.userInterfaceStyle); }];
  [box.view registerForTraitChanges:@[ [UITraitPreferredContentSizeCategory class] ] withHandler:^(UIView *me, UITraitCollection *old) { told += 100; }];
  [box registerForTraitChanges:@[ [UITraitUserInterfaceStyle class] ] withTarget:y action:@selector(styleOf:was:)];
  box.overrideUserInterfaceStyle = UIUserInterfaceStyleDark; SIMHostAdvance(0.1);
  CHECK(told == 1, "%d", told); LIFE(@"action 1");
  [box unregisterForTraitChanges:r];
  box.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified; SIMHostAdvance(0.1);
  CHECK(told == 1, "%d", told);
  // Nothing here.
  LifePage *e = Life(@"Inbox");
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:e]; SIMHostAdvance(0.3);
  CHECK(e.asked == 1 && !e.contentUnavailableConfiguration, "%d", (int)e.asked);
  UIContentUnavailableConfiguration *u = [UIContentUnavailableConfiguration emptyConfiguration];
  u.image = [UIImage systemImageNamed:@"tray"]; u.text = @"No Mail"; u.secondaryText = @"New messages you receive will appear here.";
  u.button.title = @"Check Now";
  __block int pressed = 0;
  u.buttonProperties.primaryAction = [UIAction actionWithHandler:^(UIAction *x) { pressed++; }];
  e.contentUnavailableConfiguration = u; SIMHostAdvance(0.3);
  WriteOutput(dir, @"unavailable-empty");
  CGPoint p = Center(@"No Mail"); NEAR(p.x, gWindow.bounds.size.width / 2, 1);
  SIMHostTap(Center(@"Check Now")); SIMHostAdvance(0.3);
  CHECK(pressed == 1);
  e.contentUnavailableConfiguration = [UIContentUnavailableConfiguration loadingConfiguration]; SIMHostAdvance(0.3);
  CHECK(!SIMHostFindElement(@"No Mail") && SIMHostFindElement(@"Loading…"));
  WriteOutput(dir, @"unavailable-loading");
  UISearchController *find = [[UISearchController alloc] initWithSearchResultsController:nil];
  find.searchBar.text = @"Zebra"; e.navigationItem.searchController = find; e.hasSearch = YES;
  [e setNeedsUpdateContentUnavailableConfiguration]; SIMHostAdvance(0.3);
  CHECK(e.asked == 2 && SIMHostFindElement(@"No Results for “Zebra”"));
  WriteOutput(dir, @"unavailable-search");
  e.contentUnavailableConfiguration = nil; SIMHostAdvance(0.3);
  CHECK(!SIMHostFindElement(@"No Results for “Zebra”"));
  FreshRoot();
}

#pragma mark Search, sliders, segments and bars
@interface CancelHeard : NSObject <UISearchBarDelegate>
@property(nonatomic) int count;
@end
@implementation CancelHeard
- (void)searchBarCancelButtonClicked:(UISearchBar *)b { _count++; }
@end
@interface ScopeHeard : NSObject <UISearchBarDelegate, UISearchResultsUpdating>
@property(nonatomic) NSInteger scope, updates, books;
@property(nonatomic) id<UISearchSuggestion> chosen;
@end
@implementation ScopeHeard
- (void)searchBar:(UISearchBar *)b selectedScopeButtonIndexDidChange:(NSInteger)i { _scope = i; }
- (void)searchBarBookmarkButtonClicked:(UISearchBar *)b { _books++; }
- (BOOL)searchBar:(UISearchBar *)b shouldChangeTextInRange:(NSRange)r replacementText:(NSString *)t { return ![t isEqual:@"x"]; }
- (void)updateSearchResultsForSearchController:(UISearchController *)c { _updates++; }
- (void)updateSearchResultsForSearchController:(UISearchController *)c selectingSearchSuggestion:(id<UISearchSuggestion>)x { _chosen = x; }
@end
static UITableViewController *RowsPage(NSString *title, RowsSource *rows) {
  UITableViewController *t = [[UITableViewController alloc] initWithStyle:UITableViewStylePlain];
  t.title = title; t.tableView.dataSource = rows;
  return t;
}
#pragma mark Table members
@interface LettersPage : NSObject <UITableViewDataSource, UITableViewDelegate, UITableViewDataSourcePrefetching>
@property(nonatomic, strong) NSMutableArray<NSString *> *letters, *heard;
@property(nonatomic, strong) NSMutableSet *ahead;
@property(nonatomic) int made, cancelled;
@property(nonatomic) BOOL second;
@end
@implementation LettersPage
- (instancetype)init {
  if ((self = [super init])) {
    _letters = [NSMutableArray new]; _heard = [NSMutableArray new]; _ahead = [NSMutableSet new];
    for (char c = 'A'; c <= 'Z'; c++) [_letters addObject:[NSString stringWithFormat:@"%c", c]];
  }
  return self;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return (NSInteger)_letters.count; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 4; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return _letters[s]; }
- (NSArray *)sectionIndexTitlesForTableView:(UITableView *)t { return _letters; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  _made++;
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"c" forIndexPath:p];
  c.textLabel.text = [NSString stringWithFormat:@"%@%d%@", _letters[p.section], (int)p.row, _second ? @" again" : @""];
  return c;
}
- (void)tableView:(UITableView *)t prefetchRowsAtIndexPaths:(NSArray *)p { [_ahead addObjectsFromArray:p]; }
- (void)tableView:(UITableView *)t cancelPrefetchingForRowsAtIndexPaths:(NSArray *)p { _cancelled += p.count; }
- (void)tableView:(UITableView *)t willDisplayHeaderView:(UIView *)v forSection:(NSInteger)s { [_heard addObject:[@"show " stringByAppendingString:_letters[s]]]; }
- (void)tableView:(UITableView *)t didEndDisplayingHeaderView:(UIView *)v forSection:(NSInteger)s { [_heard addObject:[@"hide " stringByAppendingString:_letters[s]]]; }
- (void)tableView:(UITableView *)t didHighlightRowAtIndexPath:(NSIndexPath *)p { [_heard addObject:@"down"]; }
- (void)tableView:(UITableView *)t didUnhighlightRowAtIndexPath:(NSIndexPath *)p { [_heard addObject:@"up"]; }
- (NSIndexPath *)tableView:(UITableView *)t willDeselectRowAtIndexPath:(NSIndexPath *)p { [_heard addObject:@"leaving"]; return p; }
- (NSInteger)tableView:(UITableView *)t indentationLevelForRowAtIndexPath:(NSIndexPath *)p { return p.row == 1 ? 2 : 0; }
- (void)tableView:(UITableView *)t willBeginEditingRowAtIndexPath:(NSIndexPath *)p { [_heard addObject:@"open"]; }
- (void)tableView:(UITableView *)t didEndEditingRowAtIndexPath:(NSIndexPath *)p { [_heard addObject:@"shut"]; }
- (NSArray *)tableView:(UITableView *)t editActionsForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewRowAction *a = [UITableViewRowAction rowActionWithStyle:UITableViewRowActionStyleNormal title:@"Flag" handler:^(UITableViewRowAction *a, NSIndexPath *q) { [self.heard addObject:[NSString stringWithFormat:@"flag %d", (int)q.row]]; }];
  return @[ a ];
}
@end
static void TestTableMembers(NSString *dir) {
  LettersPage *m = [LettersPage new];
  UITableViewController *page = [[UITableViewController alloc] initWithStyle:UITableViewStylePlain];
  UITableView *t = page.tableView;
  [t registerClass:[UITableViewCell class] forCellReuseIdentifier:@"c"];
  t.dataSource = m; t.delegate = m; t.prefetchDataSource = m;
  gWindow.rootViewController = page; SIMHostAdvance(0.3);
  WriteOutput(dir, @"table-index");
  CHECK([m.heard containsObject:@"show A"] && ![m.heard containsObject:@"show Z"]);
  CHECK(m.ahead.count > 5 && ![m.ahead containsObject:[NSIndexPath indexPathForRow:0 inSection:0]]);
  CGFloat plain = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].textLabel.frame.origin.x;
  NEAR([t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:0]].textLabel.frame.origin.x, plain + 20, 0.01);
  NEAR(CGRectGetMaxY([t rectForHeaderInSection:2]), [t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:2]].origin.y, 0.01);
  CHECK([t indexPathsForRowsInRect:[t rectForSection:3]].count == 4);
  // Row touches.
  [m.heard removeAllObjects];
  UITableViewCell *first = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]], *third = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0]];
  SIMHostTap([first convertPoint:CGPointMake(100, 20) toView:nil]); SIMHostAdvance(0.2);
  SIMHostTap([third convertPoint:CGPointMake(100, 20) toView:nil]); SIMHostAdvance(0.2);
  CHECK([m.heard isEqual:(@[ @"down", @"up", @"down", @"leaving", @"up" ])]);
  // The old kind of swipe action.
  [m.heard removeAllObjects];
  CGPoint at = [third convertPoint:CGPointMake(300, 20) toView:nil];
  SIMHostSwipe(at, CGPointMake(at.x - 120, at.y), 0.3); SIMHostAdvance(0.6);
  CHECK([m.heard containsObject:@"open"]);
  SIMHostTap(CGPointMake(gWindow.bounds.size.width - 30, at.y)); SIMHostAdvance(0.6);
  CHECK([m.heard containsObject:@"flag 2"]);
  SIMHostTap(CGPointMake(100, at.y + 200)); SIMHostAdvance(0.6);
  CHECK([m.heard containsObject:@"shut"]);
  // Filling a row again keeps its cell.
  m.second = YES;
  int made = m.made;
  [t reconfigureRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:0 inSection:0] ]]; SIMHostAdvance(0.1);
  CHECK([t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]] == first && [first.textLabel.text isEqual:@"A0 again"] && m.made == made + 1);
  // Sections change places, with their cells.
  NSString *a = m.letters[0];
  [m.letters removeObjectAtIndex:0]; [m.letters insertObject:a atIndex:1];
  [t moveSection:0 toSection:1]; SIMHostAdvance(0.6);
  CHECK([t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]] == first);
  CHECK([[t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].textLabel.text hasPrefix:@"B0"]);
  // The index: near its end is Z, the last section.
  [m.heard removeAllObjects];
  UIView *index = nil;
  for (UIView *v in t.subviews) if ([v.accessibilityLabel isEqual:@"Section index"]) index = v;
  CHECK(index != nil);
  CGFloat edge = gWindow.bounds.size.width - 6, mid = [index convertPoint:CGPointMake(0, CGRectGetMidY(index.bounds)) toView:nil].y;
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(edge, mid));
  CGFloat half = t.contentOffset.y;
  CHECK(half > [t rectForSection:10].origin.y && half < [t rectForSection:15].origin.y);
  SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(edge, mid + 300)); SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(edge, mid + 300)); SIMHostAdvance(0.3);
  CHECK([t.indexPathsForVisibleRows.lastObject section] == 25);
  CHECK([m.heard containsObject:@"hide A"] && [m.heard containsObject:@"show Z"] && m.cancelled > 0);
  FreshRoot();
}
#pragma mark Collection view members
@interface UpdatesLayout : UICollectionViewFlowLayout
@property(nonatomic, copy) NSArray<UICollectionViewUpdateItem *> *seen;
@property(nonatomic) int finals, finalized, contexts;
@end
@implementation UpdatesLayout
- (void)prepareForCollectionViewUpdates:(NSArray *)u { [super prepareForCollectionViewUpdates:u]; _seen = u; }
- (void)finalizeCollectionViewUpdates { _finalized++; }
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)c { _contexts++; [super invalidateLayoutWithContext:c]; }
- (UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingItemAtIndexPath:(NSIndexPath *)p { _finals++; return nil; }
@end
@interface TilesPage : UICollectionViewController <UICollectionViewDataSourcePrefetching>
@property(nonatomic, strong) NSMutableArray<NSMutableArray<NSString *> *> *tiles;
@property(nonatomic, strong) NSMutableSet *ahead;
@property(nonatomic) int moves, cancelled, primary, headers;
@end
@implementation TilesPage
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)l {
  if ((self = [super initWithCollectionViewLayout:l])) {
    _ahead = [NSMutableSet new]; _tiles = [NSMutableArray new];
    for (int s = 0; s < 2; s++) { NSMutableArray *a = [NSMutableArray new]; for (int i = 0; i < (s ? 60 : 6); i++) [a addObject:[NSString stringWithFormat:@"%c%d", 'A' + s, i]]; [_tiles addObject:a]; }
  }
  return self;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  [self.collectionView registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  [self.collectionView registerClass:[UICollectionReusableView class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
  self.collectionView.prefetchDataSource = self;
}
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return (NSInteger)_tiles.count; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return (NSInteger)_tiles[s].count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *c = [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  UILabel *l = c.contentView.subviews.firstObject ?: [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 90, 60)];
  if (!l.superview) [c.contentView addSubview:l];
  l.text = _tiles[p.section][p.item]; l.textAlignment = NSTextAlignmentCenter;
  c.backgroundColor = p.section ? UIColor.systemTealColor : UIColor.systemOrangeColor;
  return c;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)v viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return [v dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"h" forIndexPath:p]; }
- (void)collectionView:(UICollectionView *)v willDisplaySupplementaryView:(UICollectionReusableView *)h forElementKind:(NSString *)k atIndexPath:(NSIndexPath *)p { _headers++; }
- (void)collectionView:(UICollectionView *)v moveItemAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)t { _moves++; NSString *x = _tiles[f.section][f.item]; [_tiles[f.section] removeObjectAtIndex:f.item]; [_tiles[t.section] insertObject:x atIndex:t.item]; }
- (void)collectionView:(UICollectionView *)v prefetchItemsAtIndexPaths:(NSArray *)p { [_ahead addObjectsFromArray:p]; }
- (void)collectionView:(UICollectionView *)v cancelPrefetchingForItemsAtIndexPaths:(NSArray *)p { _cancelled += p.count; }
- (void)collectionView:(UICollectionView *)v performPrimaryActionForItemAtIndexPath:(NSIndexPath *)p { _primary++; }
@end
#define AT(i, s) [NSIndexPath indexPathForItem:i inSection:s]
static NSString *TileText(UICollectionView *c, NSIndexPath *p) { return ((UILabel *)[c cellForItemAtIndexPath:p].contentView.subviews.firstObject).text; }
static void TestCollectionMembers(NSString *dir) {
  UICollectionViewController *bare = [[UICollectionViewController alloc] initWithNibName:nil bundle:nil];
  UICollectionView *own = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 100, 200) collectionViewLayout:[UICollectionViewFlowLayout new]];
  bare.view = own;  // as a storyboard does it
  CHECK(bare.collectionView == own && own.superview == bare.view && own.dataSource == bare);
  UpdatesLayout *l = [UpdatesLayout new];
  l.itemSize = CGSizeMake(90, 60); l.headerReferenceSize = CGSizeMake(0, 30); l.sectionInset = UIEdgeInsetsMake(10, 10, 10, 10);
  TilesPage *page = [[TilesPage alloc] initWithCollectionViewLayout:l];
  gWindow.rootViewController = page; SIMHostAdvance(0.3);
  UICollectionView *c = page.collectionView;
  CHECK(page.ahead.count > 5 && page.headers == 2 && [c indexPathsForVisibleSupplementaryElementsOfKind:UICollectionElementKindSectionHeader].count == 2);
  SIMHostTap([[c cellForItemAtIndexPath:AT(1, 0)] convertPoint:CGPointMake(20, 20) toView:nil]); SIMHostAdvance(0.2);
  CHECK(page.primary == 1);
  // Hold A1 and take it past A2, then into the second section.
#define MIDDLE(p) ([c convertPoint:[l layoutAttributesForItemAtIndexPath:p].center toView:nil])
  UICollectionViewCell *held = [c cellForItemAtIndexPath:AT(1, 0)], *next = [c cellForItemAtIndexPath:AT(2, 0)];
  CGPoint a1 = MIDDLE(AT(1, 0)), a2 = MIDDLE(AT(2, 0)), b1 = MIDDLE(AT(1, 1));
  SIMHostTouch(UITouchPhaseBegan, 1, a1); SIMHostAdvance(0.8);
  SIMHostTouch(UITouchPhaseMoved, 1, a2); SIMHostAdvance(0.4);
  CGPoint shown = [next.superview convertPoint:next.center toView:nil], finger = [held.superview convertPoint:held.center toView:nil];
  NEAR(shown.x, a1.x, 0.5); NEAR(finger.x, a2.x, 0.5); CHECK(page.moves == 0);
  WriteOutput(dir, @"collection-moving");
  SIMHostTouch(UITouchPhaseMoved, 1, b1); SIMHostAdvance(0.4);
  CHECK([c numberOfItemsInSection:0] == 5 && [c numberOfItemsInSection:1] == 61);
  SIMHostTouch(UITouchPhaseEnded, 1, b1); SIMHostAdvance(0.6);
  CHECK(page.moves == 1 && [page.tiles[1][1] isEqual:@"A1"] && page.tiles[0].count == 5);
  CHECK([c cellForItemAtIndexPath:AT(1, 1)] == held && [c cellForItemAtIndexPath:AT(1, 0)] == next);
  NEAR(held.center.x, [l layoutAttributesForItemAtIndexPath:AT(1, 1)].center.x, 0.5);
  // Cancelled, everything goes back.
  CHECK([c beginInteractiveMovementForItemAtIndexPath:AT(0, 0)]);
  [c updateInteractiveMovementTargetPosition:[l layoutAttributesForItemAtIndexPath:AT(3, 1)].center]; SIMHostAdvance(0.3);
  [c cancelInteractiveMovement]; SIMHostAdvance(0.5);
  CHECK(page.moves == 1 && [c numberOfItemsInSection:0] == 5 && [TileText(c, AT(0, 0)) isEqual:@"A0"]);
  NEAR([c cellForItemAtIndexPath:AT(0, 0)].center.x, [l layoutAttributesForItemAtIndexPath:AT(0, 0)].center.x, 0.5);
  // A custom layout hears about changes.
  [page.tiles[0] removeObjectAtIndex:0]; [page.tiles[1] insertObject:@"new" atIndex:0];
  [c performBatchUpdates:^{ [c deleteItemsAtIndexPaths:@[ AT(0, 0) ]]; [c insertItemsAtIndexPaths:@[ AT(0, 1) ]]; } completion:nil]; SIMHostAdvance(0.6);
  CHECK(l.seen.count == 2 && l.seen[0].updateAction == UICollectionUpdateActionDelete && [l.seen[1].indexPathAfterUpdate isEqual:AT(0, 1)] && l.finals == 1 && l.finalized == 1 && l.contexts > 0);
  [page.tiles exchangeObjectAtIndex:0 withObjectAtIndex:1];
  [c moveSection:0 toSection:1]; SIMHostAdvance(0.6);
  CHECK([c numberOfItemsInSection:0] == 62 && [TileText(c, AT(0, 0)) isEqual:@"new"] && l.seen.count == 1 && l.seen[0].updateAction == UICollectionUpdateActionMove);
  SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 200), 0.1); SIMHostAdvance(2);
  c.editing = YES;
  CHECK(((UICollectionViewCell *)c.visibleCells.firstObject).configurationState.editing);
  SIMHostTap(CGPointMake(200, 400)); SIMHostAdvance(0.2);
  CHECK(page.primary == 1 && c.indexPathsForSelectedItems.count == 0);
  FreshRoot();
}
#pragma mark More names
@interface NamedThing : NSObject
@property(nonatomic, copy) NSString *name;
@end
@implementation NamedThing
@end
extern void SIMReadTimeZone(void);
// A quick swipe on a row inside a scrolling page: both pans wait for the same press to fail, and the row's wins.
static void TestInnerPanGoesFirst(void) {
  for (int i = 0; i < 12; i++) {
    UIView *root = FreshRoot(), *row = [[UIView alloc] initWithFrame:CGRectMake(0, 300, 400, 100)];
    [root addSubview:row];
    UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:nil action:NULL];
    UIPanGestureRecognizer *a = [[UIPanGestureRecognizer alloc] initWithTarget:nil action:NULL], *b = [[UIPanGestureRecognizer alloc] initWithTarget:nil action:NULL], *page = i % 2 ? a : b, *mine = i % 2 ? b : a;
    for (UIGestureRecognizer *g in i % 4 < 2 ? @[ page, mine ] : @[ mine, page ]) [g requireGestureRecognizerToFail:press];
    [root addGestureRecognizer:page]; [root addGestureRecognizer:press]; [row addGestureRecognizer:mine];
    SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(300, 350)); SIMHostAdvance(0.02);
    SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(270, 350)); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(240, 350));
    CHECK(mine.state == UIGestureRecognizerStateChanged && page.state != UIGestureRecognizerStateChanged, "%d: %d %d", i, (int)mine.state, (int)page.state);
    SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(240, 350)); SIMHostAdvance(0.02);
  }
}
static void TestInsetKeepsPossibleOffset(void) {
  // A sheet: room above for all of it, so it rests at the bottom of its view.
  UIScrollView *s = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 400, 800)];
  s.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  s.contentSize = CGSizeMake(400, 600);
  s.contentInset = UIEdgeInsetsMake(800, 0, 0, 0);
  CHECK(s.contentOffset.y == -200, "%g", s.contentOffset.y);
  // Room for a keyboard, and back
  s = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 400, 800)];
  s.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  s.contentSize = CGSizeMake(400, 1000);
  s.contentInset = UIEdgeInsetsMake(0, 0, 300, 0);
  CHECK(s.contentOffset.y == 0);
  s.contentOffset = CGPointMake(0, 500);
  s.contentInset = UIEdgeInsetsZero;
  CHECK(s.contentOffset.y == 200, "%g", s.contentOffset.y);
  // Set before there is content
  s = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 400, 800)];
  s.contentInset = UIEdgeInsetsMake(20, 0, 0, 0);
  CHECK(s.contentOffset.y == -20, "%g", s.contentOffset.y);
}
static void TestLooseCoordinateSpaces(void) {
  UIView *top = [[UIView alloc] initWithFrame:CGRectMake(5, 5, 100, 100)], *mid = [[UIView alloc] initWithFrame:CGRectMake(16, 8, 60, 60)], *low = [[UIView alloc] initWithFrame:CGRectMake(1, 2, 10, 10)];
  [top addSubview:mid]; [mid addSubview:low];
  CHECK(CGRectEqualToRect([low convertRect:low.bounds toCoordinateSpace:top], CGRectMake(17, 10, 10, 10)));
  CHECK(CGPointEqualToPoint([low convertPoint:CGPointMake(17, 10) fromCoordinateSpace:top], CGPointZero));
}
static void TestMovedCaret(void) {
  // An empty text has its caret where the container puts its first line.
  NSTextStorage *t = [NSTextStorage new]; NSLayoutManager *l = [NSLayoutManager new]; [t addLayoutManager:l];
  MovedLines *c = [[MovedLines alloc] initWithSize:CGSizeMake(200, 1000)]; [l addTextContainer:c];
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(0, 0, 200, 40) textContainer:c];
  v.textContainerInset = UIEdgeInsetsZero;
  CGFloat empty = [v caretRectForPosition:v.beginningOfDocument].origin.x;
  v.text = @"a";
  CHECK(empty == 0 && [v caretRectForPosition:v.beginningOfDocument].origin.x == 0);
}
static void TestContainerOfTheApp(void) {
  // A container without a size takes the width of its text view, so the text has lines.
  NSTextStorage *t = [NSTextStorage new]; NSLayoutManager *l = [NSLayoutManager new]; [t addLayoutManager:l];
  NSTextContainer *c = [[NSTextContainer alloc] initWithSize:CGSizeZero]; [l addTextContainer:c];
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectZero textContainer:c];
  v.scrollEnabled = NO;
  v.text = @"Good design begins with clear structure and careful details";
  CHECK(c.widthTracksTextView && [v sizeThatFits:CGSizeMake(120, CGFLOAT_MAX)].height > 3 * v.font.lineHeight);
}
static void TestTimeZone(void) {
  const char *was = getenv("TZ");
  NSString *before = was ? @(was) : nil;
  setenv("TZ", "Asia/Tokyo", 1);
  SIMReadTimeZone();
  NSDateFormatter *f = [NSDateFormatter new];
  f.dateFormat = @"HH:mm";
  CHECK([NSTimeZone.systemTimeZone.name isEqual:@"Asia/Tokyo"] && [[f stringFromDate:[NSDate dateWithTimeIntervalSince1970:0]] isEqual:@"09:00"]);
  setenv("TZ", "Nowhere/Land", 1);
  SIMReadTimeZone();
  CHECK([NSTimeZone.systemTimeZone.name isEqual:@"Asia/Tokyo"]);  // a name nobody knows changes nothing
  setenv("TZ", "Etc/UTC", 1);
  SIMReadTimeZone();
  if (before) { setenv("TZ", before.UTF8String, 1); SIMReadTimeZone(); } else unsetenv("TZ");
}
static CGFloat PixelAt(UIImage *i, int x, int y, int channel) {
  uint8_t p[4] = {0};
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(p, 1, 1, 8, 4, s, kCGImageAlphaPremultipliedLast);
  size_t h = CGImageGetHeight(i.CGImage);
  CGContextDrawImage(c, CGRectMake(-x, (CGFloat)y + 1 - (CGFloat)h, CGImageGetWidth(i.CGImage), h), i.CGImage);
  CGContextRelease(c); CGColorSpaceRelease(s);
  return p[channel] / 255.0;
}
@interface NoPlainInitLayer : CALayer
@property(nonatomic) int number;
@end
@implementation NoPlainInitLayer
- (instancetype)init { [NSException raise:NSInternalInconsistencyException format:@"no plain init"]; return nil; }
- (instancetype)initWithNumber:(int)n { if ((self = [super init])) _number = n; return self; }
- (instancetype)initWithLayer:(id)l { if ((self = [super initWithLayer:l])) _number = ((NoPlainInitLayer *)l).number; return self; }
@end
static void TestDrawingState(void) {
  NoPlainInitLayer *numbered = [[NoPlainInitLayer alloc] initWithNumber:7];
  numbered.bounds = CGRectMake(0, 0, 30, 40);
  @autoreleasepool { CHECK(numbered.presentationLayer.number == 7 && numbered.presentationLayer.bounds.size.height == 40); }

  UIGraphicsImageRendererFormat *one = [UIGraphicsImageRendererFormat new];
  one.scale = 1;
  UIImage *(^draw)(void (^)(CGContextRef)) = ^(void (^body)(CGContextRef)) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(20, 20) format:one] imageWithActions:^(UIGraphicsImageRendererContext *x) { body(x.CGContext); }];
  };
  // Stops in any order, and a single colour, which fills everything between the ends.
  static const CGFloat back[] = {1, 0}, ends[] = {0, 1};
  UIImage *turned = draw(^(CGContextRef c) {
    CGGradientRef g = CGGradientCreateWithColors(NULL, (@[ (id)UIColor.redColor.CGColor, (id)UIColor.blueColor.CGColor ]), back);
    CGContextDrawLinearGradient(c, g, CGPointZero, CGPointMake(20, 0), 0); CGGradientRelease(g);
  });
  CHECK(PixelAt(turned, 1, 10, 2) > 0.9 && PixelAt(turned, 18, 10, 0) > 0.9);
  UIImage *flat = draw(^(CGContextRef c) {
    CGGradientRef g = CGGradientCreateWithColors(NULL, (@[ (id)UIColor.redColor.CGColor ]), ends);
    CGContextDrawLinearGradient(c, g, CGPointZero, CGPointMake(20, 0), 0); CGGradientRelease(g);
  });
  CHECK(PixelAt(flat, 10, 10, 0) == 1 && PixelAt(flat, 10, 10, 3) == 1);

  // A multiplied layer: white becomes the colour, black stays black, and nil or NSNull turns it off.
  CALayer *l = [CALayer layer];
  l.frame = CGRectMake(0, 0, 20, 20);
  l.contents = (id)draw(^(CGContextRef c) {
    CGContextSetRGBFillColor(c, 1, 1, 1, 1); CGContextFillRect(c, CGRectMake(0, 0, 20, 20));
    CGContextSetRGBFillColor(c, 0, 0, 0, 1); CGContextFillRect(c, CGRectMake(10, 0, 10, 20));
  }).CGImage;
  UIImage *(^shown)(void) = ^{ return draw(^(CGContextRef c) { [l renderInContext:c]; }); };
  [l setValue:(id)UIColor.redColor.CGColor forKey:@"contentsMultiplyColor"];
  UIImage *red = shown();
  CHECK(PixelAt(red, 5, 10, 0) == 1 && PixelAt(red, 5, 10, 1) == 0 && PixelAt(red, 15, 10, 0) == 0 && PixelAt(red, 15, 10, 3) == 1);
  CHECK([l valueForKey:@"contentsMultiplyColor"] == (id)UIColor.redColor.CGColor || CGColorEqualToColor((__bridge CGColorRef)[l valueForKey:@"contentsMultiplyColor"], UIColor.redColor.CGColor));
  [l setValue:nil forKey:@"contentsMultiplyColor"];
  CHECK(PixelAt(shown(), 5, 10, 1) == 1);
  // Compositing filters by name. "destOut" cuts what its siblings drew and leaves the parent.
  CALayer *parent = [CALayer layer], *drawn = [CALayer layer], *cut = [CALayer layer];
  parent.frame = drawn.frame = CGRectMake(0, 0, 20, 20); cut.frame = CGRectMake(0, 0, 10, 20);
  parent.backgroundColor = UIColor.greenColor.CGColor; drawn.backgroundColor = UIColor.redColor.CGColor; cut.backgroundColor = UIColor.blackColor.CGColor;
  [parent addSublayer:drawn]; [parent addSublayer:cut];
  cut.compositingFilter = @"destOut";
  UIImage *holed = draw(^(CGContextRef c) { [parent renderInContext:c]; });
  CHECK(PixelAt(holed, 5, 10, 1) == 1 && PixelAt(holed, 5, 10, 0) == 0 && PixelAt(holed, 15, 10, 0) == 1);
  cut.compositingFilter = @"multiplyBlendMode";
  holed = draw(^(CGContextRef c) { [parent renderInContext:c]; });
  CHECK(PixelAt(holed, 5, 10, 0) == 0 && PixelAt(holed, 5, 10, 1) == 0 && [cut.compositingFilter isEqual:@"multiplyBlendMode"]);
  cut.compositingFilter = nil;
  [l setValue:(id)UIColor.redColor.CGColor forKey:@"contentsMultiplyColor"];
  [l setValue:NSNull.null forKey:@"contentsMultiplyColor"];
  CHECK(PixelAt(shown(), 5, 10, 1) == 1);

  // Display P3: pixels an app writes itself are converted for the screen, and colours it draws come out as they were.
  CGColorSpaceRef p3 = CGColorSpaceCreateWithName(kCGColorSpaceDisplayP3);
  uint32_t raw[4];
  CGContextRef own = CGBitmapContextCreate(raw, 2, 2, 8, 8, p3, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
  for (int i = 0; i < 4; i++) raw[i] = 0xffc86432;  // 200, 100, 50
  CGImageRef written = CGBitmapContextCreateImage(own);
  UIImage *look = [UIImage imageWithCGImage:written];
  NEAR(PixelAt(look, 0, 0, 0), 215 / 255.0, 0.01); NEAR(PixelAt(look, 0, 0, 1), 93 / 255.0, 0.01); NEAR(PixelAt(look, 0, 0, 2), 31 / 255.0, 0.01);
  CGContextSetFillColorWithColor(own, [UIColor colorWithRed:0 green:0.5 blue:1 alpha:1].CGColor);
  CGContextFillRect(own, CGRectMake(0, 0, 2, 2));
  CHECK((raw[0] & 0xff) < 255 && (raw[0] >> 16 & 0xff) > 0);  // P3 values in memory
  CGImageRef painted = CGBitmapContextCreateImage(own);
  look = [UIImage imageWithCGImage:painted];
  NEAR(PixelAt(look, 0, 0, 0), 0, 0.02); NEAR(PixelAt(look, 0, 0, 1), 0.5, 0.01); NEAR(PixelAt(look, 0, 0, 2), 1, 0.01);
  // Pixels with the alpha first: what was in the buffer stays, and the app sees what was drawn.
  uint8_t ahead[8] = {255, 200, 100, 50, 255, 200, 100, 50};
  CGContextRef first = CGBitmapContextCreate(ahead, 2, 1, 8, 8, CGColorSpaceCreateDeviceRGB(), kCGImageAlphaPremultipliedFirst);
  CGContextSetRGBFillColor(first, 0, 1, 0, 1); CGContextFillRect(first, CGRectMake(1, 0, 1, 1));
  look = [UIImage imageWithCGImage:CGBitmapContextCreateImage(first)];
  NEAR(PixelAt(look, 0, 0, 0), 200 / 255.0, 0.01); NEAR(PixelAt(look, 1, 0, 1), 1, 0.01); NEAR(PixelAt(look, 1, 0, 0), 0, 0.01);
  CHECK(CGBitmapContextGetData(first) == ahead && ahead[0] == 255 && ahead[1] == 200 && ahead[3] == 50 && ahead[4] == 255 && ahead[5] == 0 && ahead[6] == 255);
  // A large picture takes a shorter way there and back
  UIGraphicsImageRenderer *paint = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 200)];
  UIImage *large = [paint imageWithActions:^(UIGraphicsImageRendererContext *x) { [[UIColor colorWithRed:0.9 green:0.3 blue:0.1 alpha:1] setFill]; [x fillRect:CGRectMake(0, 0, 150, 200)]; [[UIColor colorWithRed:0.2 green:0.6 blue:0.9 alpha:0.5] setFill]; [x fillRect:CGRectMake(150, 0, 150, 200)]; }];
  const size_t across = 300 * large.scale, down = 200 * large.scale;
  CGContextRef big = CGBitmapContextCreate(NULL, across, down, 8, across * 4, p3, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
  CGContextDrawImage(big, CGRectMake(0, 0, across, down), large.CGImage);
  CGImageRef there = CGBitmapContextCreateImage(big);
  look = [UIImage imageWithCGImage:there];
  const uint8_t *kept = CGBitmapContextGetData(big);
  CHECK(kept[2] < 224 && kept[1] > 80);  // red is less, green more in P3 numbers
  NEAR(PixelAt(look, 20, 20, 0), 0.9, 0.01); NEAR(PixelAt(look, 20, 20, 1), 0.3, 0.01); NEAR(PixelAt(look, 20, 20, 2), 0.1, 0.01);
  NEAR(PixelAt(look, across - 20, 20, 0), 0.1, 0.01); NEAR(PixelAt(look, across - 20, 20, 2), 0.45, 0.01); NEAR(PixelAt(look, across - 20, 20, 3), 0.5, 0.01);
  CGImageRelease(there); CGContextRelease(big);
  CGFloat ones[] = {1, 1, 1, 1};
  CGColorRef white = CGColorCreate(p3, ones);
  NEAR(CGColorGetComponents(white)[0], 1, 0.001); NEAR(CGColorGetComponents(white)[2], 1, 0.001);
  CGColorRelease(white); CGImageRelease(written); CGImageRelease(painted); CGContextRelease(own); CGColorSpaceRelease(p3);
  // The tint of a picture is that same value, so setting it again changes nothing.
  UIImageView *tinted = [[UIImageView alloc] initWithImage:[draw(^(CGContextRef c) { CGContextFillRect(c, CGRectMake(0, 0, 20, 20)); }) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
  tinted.tintColor = [UIColor colorWithRed:0 green:0.5 blue:1 alpha:1];
  UIImage *(^tint)(void) = ^{ return draw(^(CGContextRef c) { [tinted.layer renderInContext:c]; }); };
  NEAR(PixelAt(tint(), 5, 10, 1), 0.5, 0.01);
  CHECK(CGColorEqualToColor((__bridge CGColorRef)[tinted.layer valueForKey:@"contentsMultiplyColor"], tinted.tintColor.CGColor));
  [tinted.layer setValue:(id)tinted.tintColor.CGColor forKey:@"contentsMultiplyColor"];
  NEAR(PixelAt(tint(), 5, 10, 1), 0.5, 0.01);

  // Every thread has its own current context, image context, traits and transactions.
  __block int wrong = 0;
  dispatch_apply(8, dispatch_get_global_queue(0, 0), ^(size_t n) {
    for (int i = 0; i < 60; i++) @autoreleasepool {
      UIColor *mine = n % 2 ? UIColor.redColor : UIColor.blueColor;
      UIGraphicsBeginImageContextWithOptions(CGSizeMake(8, 8), NO, 1);
      CGContextRef c = UIGraphicsGetCurrentContext();
      [mine setFill];
      usleep(20);
      UIRectFill(CGRectMake(0, 0, 8, 8));
      UIImage *made = UIGraphicsGetImageFromCurrentImageContext();
      BOOL same = c == UIGraphicsGetCurrentContext();
      UIGraphicsEndImageContext();
      __block BOOL style = NO;
      UIUserInterfaceStyle want = n % 2 ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
      [[UITraitCollection traitCollectionWithUserInterfaceStyle:want] performAsCurrentTraitCollection:^{ usleep(20); style = UITraitCollection.currentTraitCollection.userInterfaceStyle == want; }];
      if (!same || !style || made.size.width != 8 || PixelAt(made, 4, 4, n % 2 ? 0 : 2) != 1) __atomic_add_fetch(&wrong, 1, __ATOMIC_RELAXED);
    }
  });
  CHECK(wrong == 0);
  CHECK(!UIGraphicsGetCurrentContext());

  CHECK([[[UIScrollView new] valueForKey:@"_verticalVelocity"] isEqual:@0]);

  // Views among layers that aren't views: indexes count those layers, and a view added last goes on top.
  UIView *mixed = [UIView new], *va = [UIView new], *vb = [UIView new], *vc = [UIView new];
  CALayer *plain = [CALayer layer];
  [mixed addSubview:va]; [mixed.layer addSublayer:plain]; [mixed addSubview:vb];
  CHECK([mixed.layer.sublayers isEqual:(@[ va.layer, plain, vb.layer ])]);
  [mixed insertSubview:vc atIndex:1];
  CHECK([mixed.layer.sublayers isEqual:(@[ va.layer, vc.layer, plain, vb.layer ])] && [mixed.subviews isEqual:(@[ va, vc, vb ])]);
  [mixed bringSubviewToFront:va];
  CHECK([mixed.layer.sublayers isEqual:(@[ vc.layer, plain, vb.layer, va.layer ])] && [mixed.subviews isEqual:(@[ vc, vb, va ])]);
  [mixed sendSubviewToBack:vb];
  CHECK([mixed.layer.sublayers isEqual:(@[ vb.layer, vc.layer, plain, va.layer ])] && [mixed.subviews isEqual:(@[ vb, vc, va ])]);
  UIScrollView *bars = [UIScrollView new];
  [bars addSubview:va]; [bars insertSubview:vb atIndex:0]; [bars insertSubview:vc atIndex:1];
  CHECK([bars.subviews isEqual:(@[ vb, vc, va ])]);

  // An empty input view hides the keyboard and keeps the caret; one that may stretch gets a keyboard's height.
  UIWindow *top = UIApplication.sharedApplication.windows.firstObject;
  UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, 200, 40)];
  [top addSubview:field];
  __block CGFloat height = -1;
  id seen = [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillChangeFrameNotification object:nil queue:nil usingBlock:^(NSNotification *n) { height = CGRectGetHeight(top.bounds) - [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y; }];
  SIMHostSetHardwareKeyboard(NO);
  field.inputView = [UIView new];
  [field becomeFirstResponder]; SIMHostAdvance(0.02);
  CHECK(field.isFirstResponder && height <= 0);
  field.inputView = nil; [field reloadInputViews]; SIMHostAdvance(0.6);
  CHECK(height > 200);
  field.inputView = [UIView new]; [field reloadInputViews]; SIMHostAdvance(0.6);
  CHECK(height == 0);
  UIView *wide = [UIView new]; wide.autoresizingMask = UIViewAutoresizingFlexibleHeight;
  field.inputView = wide; [field reloadInputViews]; SIMHostAdvance(0.6);
  CHECK(height > 200);
  [field resignFirstResponder]; SIMHostAdvance(0.6);
  SIMHostSetHardwareKeyboard(YES);
  [NSNotificationCenter.defaultCenter removeObserver:seen];
  [field removeFromSuperview];

  // The status bar can ask about a window that has no page yet.
  UIWindow *w = UIApplication.sharedApplication.windows.firstObject;
  UIViewController *page = w.rootViewController;
  w.rootViewController = nil;
  CHECK(w.windowScene.statusBarManager.statusBarStyle == UIStatusBarStyleDefault && !w.windowScene.statusBarManager.statusBarHidden);
  w.rootViewController = page;
  UIView *screen = [w.screen snapshotViewAfterScreenUpdates:NO];
  CHECK(CGSizeEqualToSize(screen.bounds.size, w.screen.bounds.size) && screen.subviews.count);
}
static void TestNamesAgain(NSString *dir) {
  UIGraphicsImageRendererFormat *one = [UIGraphicsImageRendererFormat new];
  one.scale = 1;
  UIImage *(^half)(UIColor *) = ^(UIColor *c) { return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 20) format:one] imageWithActions:^(UIGraphicsImageRendererContext *x) { [c setFill]; [x fillRect:CGRectMake(0, 0, 20, 20)]; }]; };
  UIImage *red = half(UIColor.redColor), *flip = red.imageWithHorizontallyFlippedOrientation;
  CHECK(PixelAt(red, 5, 5, 0) == 1 && PixelAt(red, 30, 5, 3) == 0 && PixelAt(flip, 5, 5, 3) == 0 && PixelAt(flip, 30, 5, 0) == 1);
  UIImage *small = [red imageByPreparingThumbnailOfSize:CGSizeMake(10, 10)];
  CHECK(small.size.width == 10 && small.size.height == 5);
  // One name, two looks.
  [red.imageAsset registerImage:half(UIColor.blueColor) withTraitCollection:[UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark]];
  UIImage *dark = [red.imageAsset imageWithTraitCollection:[UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark]];
  CHECK(PixelAt(dark, 5, 5, 2) == 1 && PixelAt([red.imageAsset imageWithTraitCollection:[UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight]], 5, 5, 0) == 1);
  UIView *root = FreshRoot();
  UIImageView *a = [[UIImageView alloc] initWithImage:red], *b = [[UIImageView alloc] initWithImage:red];
  a.frame = CGRectMake(20, 100, 40, 20); b.frame = CGRectMake(20, 130, 40, 20);
  b.traitOverrides.userInterfaceStyle = UIUserInterfaceStyleDark;
  UIImageView *c = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"plus.circle.fill" withConfiguration:[[UIImageSymbolConfiguration configurationWithPointSize:60] configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithPaletteColors:@[ UIColor.whiteColor, UIColor.systemRedColor ]]]]];
  UIImageView *d = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"plus.circle.fill" withConfiguration:[[UIImageSymbolConfiguration configurationWithPointSize:60] configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithHierarchicalColor:UIColor.systemBlueColor]]]];
  c.center = CGPointMake(120, 130); d.center = CGPointMake(220, 130);
  for (UIView *v in @[ a, b, c, d ]) [root addSubview:v];
  SIMHostAdvance(0.1);
  WriteOutput(dir, @"image-names");
  CHECK(b.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  CHECK([UIFont.familyNames containsObject:[UIFont systemFontOfSize:12].familyName] || UIFont.familyNames.count > 3);
  CGFloat r, g, bl, al;
  [[UIColor colorWithDisplayP3Red:1 green:1 blue:1 alpha:0.5] getRed:&r green:&g blue:&bl alpha:&al];
  NEAR(r, 1, 0.002); NEAR(g, 1, 0.002); NEAR(bl, 1, 0.002); NEAR(al, 0.5, 0.01);
  __block int hits = 0;
  UIControl *k = [UIControl new];
  UIAction *act = [UIAction actionWithHandler:^(UIAction *x) { hits++; }];
  [k addAction:act forControlEvents:UIControlEventPrimaryActionTriggered];
  CHECK(k.allControlEvents == UIControlEventPrimaryActionTriggered);
  [k performPrimaryAction]; [k removeAction:act forControlEvents:UIControlEventPrimaryActionTriggered]; [k performPrimaryAction];
  CHECK(hits == 1 && k.allControlEvents == 0);
  UILocalizedIndexedCollation *l = UILocalizedIndexedCollation.currentCollation;
  NSMutableArray *names = [NSMutableArray new];
  for (NSString *n in @[ @"zoe", @"Élan", @"bob", @"42" ]) { NamedThing *t = [NamedThing new]; t.name = n; [names addObject:t]; }
  CHECK([l sectionForObject:names[0] collationStringSelector:@selector(name)] == 25 && [l sectionForObject:names[1] collationStringSelector:@selector(name)] == 4 && [l sectionForObject:names[3] collationStringSelector:@selector(name)] == 26);
  CHECK([[[l sortedArrayFromArray:names collationStringSelector:@selector(name)][1] name] isEqual:@"bob"]);
  CHECK([UIView userInterfaceLayoutDirectionForSemanticContentAttribute:UISemanticContentAttributeForceRightToLeft] == UIUserInterfaceLayoutDirectionRightToLeft);
  [UIView performSystemAnimation:UISystemAnimationDelete onViews:@[ a ] options:0 animations:nil completion:nil]; SIMHostAdvance(0.5);
  CHECK(!a.superview && b.superview);
  FreshRoot();
}
#pragma mark Editing a list
static void TestListEditing(NSString *dir) {
  UIView *root = FreshRoot();
  UICollectionLayoutListConfiguration *k = [[UICollectionLayoutListConfiguration alloc] initWithAppearance:UICollectionLayoutListAppearanceInsetGrouped];
  __block NSInteger deleted = 0;
  k.trailingSwipeActionsConfigurationProvider = ^UISwipeActionsConfiguration *(NSIndexPath *p) {
    return [UISwipeActionsConfiguration configurationWithActions:@[ [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"Delete" handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) { deleted++; done(NO); }] ]];
  };
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:root.bounds collectionViewLayout:[UICollectionViewCompositionalLayout layoutWithListConfiguration:k]];
  [root addSubview:c];
  UICollectionViewCellRegistration *r = [UICollectionViewCellRegistration registrationWithCellClass:[UICollectionViewListCell class] configurationHandler:^(UICollectionViewListCell *cell, NSIndexPath *p, NSString *name) {
    UIListContentConfiguration *t = cell.defaultContentConfiguration; t.text = name; cell.contentConfiguration = t;
    UICellAccessory *lead = p.section == 0 ? [UICellAccessoryDelete new] : [UICellAccessoryMultiselect new];
    UICellAccessoryDisclosureIndicator *more = [UICellAccessoryDisclosureIndicator new]; more.displayedState = UICellAccessoryDisplayedStateWhenNotEditing;
    cell.accessories = @[ lead, more, [UICellAccessoryDetail new], [UICellAccessoryReorder new] ];
  }];
  UICollectionViewDiffableDataSource<NSString *, NSString *> *d = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:c cellProvider:^(UICollectionView *v, NSIndexPath *p, NSString *name) { return [v dequeueConfiguredReusableCellWithRegistration:r forIndexPath:p item:name]; }];
  c.dataSource = d;
  NSDiffableDataSourceSnapshot *s = [NSDiffableDataSourceSnapshot new];
  [s appendSectionsWithIdentifiers:@[ @"one", @"two" ]];
  [s appendItemsWithIdentifiers:@[ @"Apple", @"Banana", @"Cherry" ] intoSectionWithIdentifier:@"one"];
  [s appendItemsWithIdentifiers:@[ @"Date", @"Elder" ] intoSectionWithIdentifier:@"two"];
  [d applySnapshot:s animatingDifferences:NO]; SIMHostAdvance(0.2);
  UICollectionViewListCell *a = (id)[c cellForItemAtIndexPath:AT(0, 0)], *b = (id)[c cellForItemAtIndexPath:AT(1, 0)];
  CGFloat x = a.contentView.frame.origin.x;
  c.allowsMultipleSelectionDuringEditing = YES;
  c.editing = YES; SIMHostAdvance(0.5);
  NEAR(a.contentView.frame.origin.x, x + 38, 0.1);
  SIMHostTap([[c cellForItemAtIndexPath:AT(1, 1)] convertPoint:CGPointMake(100, 20) toView:nil]); SIMHostAdvance(0.2);
  CHECK([c.indexPathsForSelectedItems isEqual:@[ AT(1, 1) ]] && SIMHostFindElement(@"Selected") && SIMHostFindElement(@"Not selected"));
  WriteOutput(dir, @"list-editing");
  // The minus opens the swipe actions.
  SIMHostTap([a convertPoint:CGPointMake(31, 22) toView:nil]); SIMHostAdvance(0.6);
  CHECK(SIMHostFindElement(@"Delete"));
  SIMHostTap(Center(@"Delete")); SIMHostAdvance(0.6);
  CHECK(deleted == 1);
  // Nothing moves until the app says that it may.
#define GRIP(cell) ([cell convertPoint:CGPointMake(cell.bounds.size.width - 29, cell.bounds.size.height / 2) toView:nil])
  void (^drag)(CGPoint, CGFloat) = ^(CGPoint q, CGFloat dy) {
    SIMHostTouch(UITouchPhaseBegan, 1, q); SIMHostAdvance(0.05);
    for (int i = 1; i <= 5; i++) { SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(q.x, q.y + dy * i / 5)); SIMHostAdvance(0.05); }
    SIMHostAdvance(0.3);
  };
  void (^drop)(CGPoint, CGFloat) = ^(CGPoint q, CGFloat dy) { SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(q.x, q.y + dy)); SIMHostAdvance(0.6); };
  CGPoint q = GRIP(a);
  drag(q, 60); drop(q, 60);
  CHECK([[d itemIdentifierForIndexPath:AT(0, 0)] isEqual:@"Apple"]);
  UICollectionViewDiffableDataSourceReorderingHandlers *h = [UICollectionViewDiffableDataSourceReorderingHandlers new];
  __block NSDiffableDataSourceTransaction *seen; __block NSInteger will = 0;
  h.canReorderItemHandler = ^(NSString *i) { return (BOOL)![i isEqual:@"Banana"]; };
  h.willReorderHandler = ^(NSDiffableDataSourceTransaction *t) { will++; };
  h.didReorderHandler = ^(NSDiffableDataSourceTransaction *t) { seen = t; };
  d.reorderingHandlers = h;
  q = GRIP(b); drag(q, -44); drop(q, -44);
  CHECK(will == 0);
  q = GRIP(a); drag(q, 50);
  WriteOutput(dir, @"list-moving");
  drop(q, 50);
  CHECK(will == 1 && seen && [[seen.finalSnapshot itemIdentifiersInSectionWithIdentifier:@"one"] isEqual:(@[ @"Banana", @"Apple", @"Cherry" ])] && seen.sectionTransactions.count == 1);
  CHECK([c cellForItemAtIndexPath:AT(1, 0)] == a && [[seen.initialSnapshot itemIdentifiersInSectionWithIdentifier:@"one"][0] isEqual:@"Apple"]);
  [d applySnapshot:seen.finalSnapshot animatingDifferences:YES]; SIMHostAdvance(0.5);
  CHECK([c cellForItemAtIndexPath:AT(1, 0)] == a);
  c.editing = NO; SIMHostAdvance(0.5);
  NEAR(a.contentView.frame.origin.x, x, 0.1); CHECK(!SIMHostFindElement(@"Reorder"));
  // Into the other section, and a folder with what is in it.
  [d collectionView:c moveItemAtIndexPath:AT(2, 0) toIndexPath:AT(2, 1)]; SIMHostAdvance(0.1);
  CHECK([[d.snapshot itemIdentifiersInSectionWithIdentifier:@"two"] isEqual:(@[ @"Date", @"Elder", @"Cherry" ])] && seen.sectionTransactions.count == 2);
  NSDiffableDataSourceSectionSnapshot *tree = [NSDiffableDataSourceSectionSnapshot new];
  [tree appendItems:@[ @"Folder", @"File" ]]; [tree appendItems:@[ @"Inside" ] intoParentItem:@"Folder"];
  [d applySnapshot:tree toSection:@"one" animatingDifferences:NO];
  [d collectionView:c moveItemAtIndexPath:AT(0, 0) toIndexPath:AT(1, 0)]; SIMHostAdvance(0.1);
  tree = [d snapshotForSection:@"one"];
  CHECK([tree.rootItems isEqual:(@[ @"File", @"Folder" ])] && [[tree parentOfChildItem:@"Inside"] isEqual:@"Folder"]);
  [tree appendItems:@[ @"Next" ] intoParentItem:@"Folder"]; [tree expandItems:@[ @"Folder" ]]; [tree appendItems:@[ @"Last" ]];
  [d applySnapshot:tree toSection:@"one" animatingDifferences:NO];
  [d collectionView:c moveItemAtIndexPath:AT(2, 0) toIndexPath:AT(3, 0)]; SIMHostAdvance(0.1);
  CHECK([[d snapshotForSection:@"one"].visibleItems isEqual:(@[ @"File", @"Folder", @"Next", @"Inside", @"Last" ])] && [[[d snapshotForSection:@"one"] parentOfChildItem:@"Inside"] isEqual:@"Folder"]);
  [d collectionView:c moveItemAtIndexPath:AT(1, 0) toIndexPath:AT(4, 0)]; SIMHostAdvance(0.5);
  CHECK([[d.snapshot itemIdentifiersInSectionWithIdentifier:@"one"] isEqual:(@[ @"File", @"Last", @"Folder", @"Next", @"Inside" ])] && [c numberOfItemsInSection:0] == 5);
  FreshRoot();
}
// A 2 x 1 GIF: red, then see-through.
static void TestImageFiles(void) {
  const uint8_t gif[] = {'G','I','F','8','9','a', 2,0,1,0, 0x80,0,0, 255,0,0, 0,0,255, 0x21,0xF9,4,1,0,0,1,0, 0x2C,0,0,0,0,2,0,1,0,0, 2,2,0x44,0x0A,0, 0x3B};
  UIImage *g = [UIImage imageWithData:[NSData dataWithBytes:gif length:sizeof gif] scale:1];
  CHECK(g && g.size.width == 2 && PixelAt(g, 0, 0, 0) == 1 && PixelAt(g, 1, 0, 3) == 0);
  // A photo that lies on its side.
  UIGraphicsImageRendererFormat *one = [UIGraphicsImageRendererFormat new];
  one.scale = 1;
  UIImage *wide = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32, 16) format:one] imageWithActions:^(UIGraphicsImageRendererContext *x) { [UIColor.blueColor setFill]; UIRectFill(CGRectMake(0, 0, 32, 16)); [UIColor.redColor setFill]; UIRectFill(CGRectMake(0, 0, 16, 16)); }];
  NSMutableData *jpeg = [UIImageJPEGRepresentation(wide, 1) mutableCopy];
  const uint8_t exif[] = {0xFF,0xE1, 0,34, 'E','x','i','f',0,0, 'M','M',0,42,0,0,0,8, 0,1, 1,0x12,0,3,0,0,0,1,0,6,0,0, 0,0,0,0};
  [jpeg replaceBytesInRange:NSMakeRange(2, 0) withBytes:exif length:sizeof exif];
  UIImage *p = [UIImage imageWithData:jpeg];
  CHECK(p.imageOrientation == UIImageOrientationRight && p.size.width == 16 && p.size.height == 32 && CGImageGetWidth(p.CGImage) == 32);
  CHECK(CGImageGetAlphaInfo(p.CGImage) == kCGImageAlphaNoneSkipLast && CGImageGetAlphaInfo(g.CGImage) == kCGImageAlphaPremultipliedLast);
  UIImage *drawn = [[[UIGraphicsImageRenderer alloc] initWithSize:p.size format:one] imageWithActions:^(UIGraphicsImageRendererContext *x) { [p drawAtPoint:CGPointZero]; }];
  CHECK(PixelAt(drawn, 8, 4, 0) > 0.9 && PixelAt(drawn, 8, 28, 2) > 0.9);
  UIImage *again = [UIImage imageWithData:UIImagePNGRepresentation(p)];
  CHECK(again.size.width == 16 && again.imageOrientation == UIImageOrientationUp && [p imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate].imageOrientation == UIImageOrientationRight);
}
#pragma mark Traits
@interface ThemeTrait : NSObject <UINSIntegerTraitDefinition>
@end
@implementation ThemeTrait
+ (NSInteger)defaultValue { return 7; }
@end
static void TestTraits(void) {
  UITraitCollection *none = [UITraitCollection new];
  CHECK(none.displayScale == 0 && none.horizontalSizeClass == UIUserInterfaceSizeClassUnspecified && none.userInterfaceLevel == UIUserInterfaceLevelUnspecified);
  UITraitCollection *both = [UITraitCollection traitCollectionWithTraitsFromCollections:@[ [UITraitCollection traitCollectionWithDisplayScale:2], [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark] ]];
  CHECK(both.displayScale == 2 && both.userInterfaceStyle == UIUserInterfaceStyleDark && [both containsTraitsInCollection:[UITraitCollection traitCollectionWithDisplayScale:2]] && ![none containsTraitsInCollection:both]);
  UIView *root = FreshRoot(), *box = [[UIView alloc] initWithFrame:CGRectMake(0, 100, 300, 200)];
  UILabel *big = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 300, 50)], *late = [UILabel new];
  for (UILabel *l in @[ big, late ]) { l.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; l.adjustsFontForContentSizeCategory = YES; }
  [root addSubview:box]; [box addSubview:big];
  CHECK([root.traitCollection containsTraitsInCollection:[UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassCompact]]);
  __block NSInteger told = 0;
  [big registerForTraitChanges:@[ [ThemeTrait class] ] withHandler:^(UIView *v, UITraitCollection *old) { told += [v.traitCollection valueForNSIntegerTrait:[ThemeTrait class]] * 100 + [old valueForNSIntegerTrait:[ThemeTrait class]]; }];
  box.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryExtraExtraExtraLarge;
  [box addSubview:late];
  CHECK(big.font.pointSize == 23 && late.font.pointSize == 23 && told == 0);
  [root.traitOverrides setNSIntegerValue:3 forTrait:[ThemeTrait class]];
  CHECK(told == 307 && [late.traitCollection valueForNSIntegerTrait:[ThemeTrait class]] == 3 && late.traitCollection.displayScale == UIScreen.mainScreen.scale);
  root.traitOverrides.horizontalSizeClass = UIUserInterfaceSizeClassRegular;
  CHECK(big.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular && [root.traitOverrides containsTrait:[UITraitHorizontalSizeClass class]] && told == 307);
  box.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryUnspecified;
  [root.traitOverrides removeTrait:[ThemeTrait class]];
  CHECK(big.font.pointSize == 17 && told == 307 + 703);
  box.minimumContentSizeCategory = UIContentSizeCategoryExtraExtraExtraLarge;
  CHECK(big.font.pointSize == 23);
  box.minimumContentSizeCategory = nil; box.maximumContentSizeCategory = UIContentSizeCategoryExtraSmall;
  CHECK(big.font.pointSize == 14);
  box.maximumContentSizeCategory = nil;
  UIViewController *parent = [UIViewController new], *child = [UIViewController new];
  [parent addChildViewController:child]; [parent.view addSubview:child.view];
  [parent setOverrideTraitCollection:[UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassRegular] forChildViewController:child];
  CHECK(child.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular && parent.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassCompact);
  UITraitCollection *made = [root.traitCollection traitCollectionByModifyingTraits:^(id<UIMutableTraits> m) { m.legibilityWeight = UILegibilityWeightBold; }];
  CHECK(made.legibilityWeight == UILegibilityWeightBold && made.displayScale == UIScreen.mainScreen.scale && ![made isEqual:root.traitCollection]);
  // A scene's overrides reach its windows, where nothing nearer has its own.
  UIWindowScene *scene = [UIWindowScene new];
  UIWindowScene *before = root.window.windowScene;
  root.window.windowScene = scene;
  scene.traitOverrides.verticalSizeClass = UIUserInterfaceSizeClassCompact;
  scene.traitOverrides.horizontalSizeClass = UIUserInterfaceSizeClassCompact;
  CHECK(scene.traitCollection.verticalSizeClass == UIUserInterfaceSizeClassCompact && root.traitCollection.verticalSizeClass == UIUserInterfaceSizeClassCompact);
  CHECK(root.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular);
  root.window.windowScene = before;
  FreshRoot();
}
// Falling, resting, stacking, bouncing, hanging, snapping and pushing.
@interface Contacts : NSObject <UICollisionBehaviorDelegate, UIDynamicAnimatorDelegate> { @public NSMutableArray *log; int paused, resumed; }
@end
@implementation Contacts
- (instancetype)init { if ((self = [super init])) log = [NSMutableArray new]; return self; }
- (void)collisionBehavior:(UICollisionBehavior *)b beganContactForItem:(id<UIDynamicItem>)i withBoundaryIdentifier:(id<NSCopying>)n atPoint:(CGPoint)p { [log addObject:(id)n ?: @"edge"]; }
- (void)collisionBehavior:(UICollisionBehavior *)b endedContactForItem:(id<UIDynamicItem>)i withBoundaryIdentifier:(id<NSCopying>)n { [log addObject:[NSString stringWithFormat:@"-%@", (id)n ?: @"edge"]]; }
- (void)collisionBehavior:(UICollisionBehavior *)b beganContactForItem:(id<UIDynamicItem>)i withItem:(id<UIDynamicItem>)j atPoint:(CGPoint)p { [log addObject:@"items"]; }
- (void)dynamicAnimatorWillResume:(UIDynamicAnimator *)a { resumed++; }
- (void)dynamicAnimatorDidPause:(UIDynamicAnimator *)a { paused++; }
@end
static UIView *Block(UIView *in, CGFloat x, CGFloat y, CGFloat side) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(x - side / 2, y - side / 2, side, side)];
  v.backgroundColor = UIColor.systemBlueColor;
  [in addSubview:v];
  return v;
}
static void TestDynamics(void) {
  UIView *root = FreshRoot();
  CGFloat floor = CGRectGetHeight(root.bounds);
  Contacts *d = [Contacts new];
  UIView *a = Block(root, 100, 100, 100);
  UIDynamicAnimator *m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  m.delegate = d;
  UIGravityBehavior *g = [[UIGravityBehavior alloc] initWithItems:@[ a ]];
  NEAR(g.magnitude, 1, 0.001); NEAR(g.angle, M_PI_2, 0.001);
  __block int steps = 0;
  g.action = ^{ steps++; };
  [m addBehavior:g];
  CHECK(m.running && d->resumed == 1 && g.dynamicAnimator == m);
  SIMHostAdvance(0.5);
  NEAR(a.center.y, 225, 18);  // half of 1000 points per second squared for half a second
  CHECK(steps > 20);
  // It lands on the bottom edge, stays there and the animator rests.
  UICollisionBehavior *c = [[UICollisionBehavior alloc] initWithItems:@[ a ]];
  c.translatesReferenceBoundsIntoBoundary = YES; c.collisionDelegate = d;
  [m addBehavior:c];
  SIMHostAdvance(4);
  NEAR(a.center.y, floor - 50, 1); NEAR(a.center.x, 100, 0.5); NEAR(a.transform.b, 0, 0.01);
  CHECK([d->log.firstObject isEqual:@"edge"] && !m.running && d->paused == 1);
  // A second one, off to the side, falls on it and turns over.
  UIView *b = Block(root, 170, 300, 100);
  [g addItem:b]; [c addItem:b];
  UIDynamicItemBehavior *rough = [[UIDynamicItemBehavior alloc] initWithItems:@[ a, b ]];
  rough.friction = 0.5;
  [m addBehavior:rough];
  CHECK(m.running && d->resumed == 2);
  SIMHostAdvance(1.05);
  CHECK([d->log containsObject:@"items"] && fabs(b.transform.b) > 0.02);
  SIMHostAdvance(6);
  CHECK(!m.running && b.center.y > floor - 200 && b.center.y < floor - 49 && CGRectGetMinY(b.frame) > floor - 210);
  // Exactly above, it stays on top.
  [m removeAllBehaviors];
  a.transform = b.transform = CGAffineTransformIdentity;
  a.center = CGPointMake(200, floor - 50); b.center = CGPointMake(200, floor - 250);
  m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  g = [[UIGravityBehavior alloc] initWithItems:@[ a, b ]]; c = [[UICollisionBehavior alloc] initWithItems:@[ a, b ]];
  c.translatesReferenceBoundsIntoBoundary = YES;
  [m addBehavior:g]; [m addBehavior:c];
  SIMHostAdvance(4);
  NEAR(a.center.y, floor - 50, 1); NEAR(b.center.y, floor - 150, 1.5); NEAR(b.center.x, 200, 1);
  [m removeAllBehaviors];
  // A bouncing ball on a line comes back up; a line with a name reports it.
  d = [Contacts new];
  b.hidden = YES; a.center = CGPointMake(200, 200);
  m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  g = [[UIGravityBehavior alloc] initWithItems:@[ a ]]; c = [[UICollisionBehavior alloc] initWithItems:@[ a ]];
  c.collisionDelegate = d;
  [c addBoundaryWithIdentifier:@"line" fromPoint:CGPointMake(0, 450) toPoint:CGPointMake(400, 450)];
  CHECK([c.boundaryIdentifiers isEqual:@[ @"line" ]] && [c boundaryWithIdentifier:@"line"]);
  UIDynamicItemBehavior *i = [[UIDynamicItemBehavior alloc] initWithItems:@[ a ]];
  i.elasticity = 0.8; i.allowsRotation = NO;
  UIDynamicBehavior *all = [UIDynamicBehavior new];
  [all addChildBehavior:g]; [all addChildBehavior:c]; [all addChildBehavior:i];
  [m addBehavior:all];
  CHECK(all.childBehaviors.count == 3 && g.dynamicAnimator == m);
  __block CGFloat low = 0, high = 1000; __block BOOL hit = NO;
  all.action = ^{ if ([d->log containsObject:@"-line"]) { hit = YES; high = MIN(high, a.center.y); } low = MAX(low, a.center.y); };
  SIMHostAdvance(1.2);
  CHECK(hit && [d->log.firstObject isEqual:@"line"]);
  NEAR(low, 400, 3); NEAR(high, 400 - 200 * 0.64, 14);
  [m removeAllBehaviors];
  CHECK(!g.dynamicAnimator);
  // A pendulum keeps its length.
  a.center = CGPointMake(300, 200);
  UIAttachmentBehavior *rod = [[UIAttachmentBehavior alloc] initWithItem:a attachedToAnchor:CGPointMake(200, 200)];
  NEAR(rod.length, 100, 0.001);
  CHECK(rod.attachedBehaviorType == UIAttachmentBehaviorTypeAnchor);
  [m addBehavior:rod]; [m addBehavior:[[UIGravityBehavior alloc] initWithItems:@[ a ]]];
  __block CGFloat off = 0, left = 1000;
  rod.action = ^{ off = MAX(off, fabs(hypot(a.center.x - 200, a.center.y - 200) - 100)); left = MIN(left, a.center.x); };
  SIMHostAdvance(1.5);
  CHECK(off < 3 && left < 125);
  [m removeAllBehaviors];
  // Snapping ends at the point, upright.
  a.transform = CGAffineTransformMakeRotation(0.6);
  [m updateItemUsingCurrentState:a];
  UISnapBehavior *snap = [[UISnapBehavior alloc] initWithItem:a snapToPoint:CGPointMake(120, 500)];
  [m addBehavior:snap];
  SIMHostAdvance(2.5);
  NEAR(a.center.x, 120, 0.5); NEAR(a.center.y, 500, 0.5); NEAR(a.transform.b, 0, 0.01);
  CHECK(!m.running);
  [m removeAllBehaviors];
  // A push of 1 gives 100 by 100 points a speed of 100; velocity added before joining counts.
  m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  UIPushBehavior *push = [[UIPushBehavior alloc] initWithItems:@[ a ] mode:UIPushBehaviorModeInstantaneous];
  push.pushDirection = CGVectorMake(1, 0);
  i = [[UIDynamicItemBehavior alloc] initWithItems:@[ a ]];
  [i addLinearVelocity:CGPointMake(0, -50) forItem:a];
  [m addBehavior:push]; [m addBehavior:i];
  SIMHostAdvance(0.5);
  CGPoint v = [i linearVelocityForItem:a];
  NEAR(v.x, 100, 0.5); NEAR(v.y, -50, 0.5); CHECK(!push.active);
  [m removeAllBehaviors];
  // An animator that nobody keeps stops.
  __weak UIDynamicAnimator *gone;
  @autoreleasepool { UIDynamicAnimator *x = [[UIDynamicAnimator alloc] initWithReferenceView:root]; [x addBehavior:[[UIGravityBehavior alloc] initWithItems:@[ b ]]]; gone = x; SIMHostAdvance(0.1); }
  SIMHostAdvance(0.1);
  CHECK(!gone);
  // A field pulls only inside its region.
  a.center = CGPointMake(100, 300); b.hidden = NO; b.transform = CGAffineTransformIdentity; b.center = CGPointMake(100, 700);
  m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  UIFieldBehavior *f = [UIFieldBehavior radialGravityFieldWithPosition:CGPointMake(200, 300)];
  f.region = [[UIRegion alloc] initWithRadius:150];
  [f addItem:a]; [f addItem:b];
  [m addBehavior:f];
  SIMHostAdvance(0.2);
  CHECK(a.center.x > 110 && b.center.x == 100 && f.items.count == 2);
  CHECK([[UIRegion.infiniteRegion regionByDifferenceFromRegion:f.region] containsPoint:CGPointMake(151, 0)] && ![f.region.inverseRegion containsPoint:CGPointZero]);
  CHECK([[m itemsInRect:CGRectMake(50, 650, 100, 100)] isEqual:@[ b ]]);
  [m removeAllBehaviors];
}
// Dragging between views, within a table and within a collection view.
@interface Dragger : NSObject <UIDragInteractionDelegate, UIDropInteractionDelegate, UITableViewDataSource, UITableViewDragDelegate, UITableViewDropDelegate, UICollectionViewDataSource, UICollectionViewDragDelegate> { @public NSMutableArray *log; NSMutableArray<NSString *> *rows; UIDropOperation op; UITableViewDropIntent intent; NSString *said; }
@end
@implementation Dragger
- (instancetype)init { if ((self = [super init])) { log = [NSMutableArray new]; rows = [@[ @"a", @"b", @"c", @"d", @"e" ] mutableCopy]; op = UIDropOperationCopy; intent = UITableViewDropIntentInsertAtDestinationIndexPath; } return self; }
- (void)say:(NSString *)s { if (![log.lastObject isEqual:s]) [log addObject:s]; }
static UIDragItem *Carry(id x) { UIDragItem *i = [[UIDragItem alloc] initWithItemProvider:x]; i.localObject = x; return i; }
- (NSArray *)dragInteraction:(UIDragInteraction *)i itemsForBeginningSession:(id<UIDragSession>)s { [self say:@"items"]; return @[ Carry(@"box") ]; }
- (void)dragInteraction:(UIDragInteraction *)i sessionWillBegin:(id<UIDragSession>)s { [self say:@"begin"]; }
- (void)dragInteraction:(UIDragInteraction *)i session:(id<UIDragSession>)s willEndWithOperation:(UIDropOperation)o { [self say:[NSString stringWithFormat:@"ending%d", (int)o]]; }
- (void)dragInteraction:(UIDragInteraction *)i session:(id<UIDragSession>)s didEndWithOperation:(UIDropOperation)o { [self say:[NSString stringWithFormat:@"ended%d", (int)o]]; }
- (BOOL)dropInteraction:(UIDropInteraction *)i canHandleSession:(id<UIDropSession>)s { return [s.localDragSession.items[0].localObject isEqual:@"box"]; }
- (void)dropInteraction:(UIDropInteraction *)i sessionDidEnter:(id<UIDropSession>)s { [self say:@"enter"]; }
- (void)dropInteraction:(UIDropInteraction *)i sessionDidExit:(id<UIDropSession>)s { [self say:@"exit"]; }
- (UIDropProposal *)dropInteraction:(UIDropInteraction *)i sessionDidUpdate:(id<UIDropSession>)s { [self say:@"update"]; return [[UIDropProposal alloc] initWithDropOperation:op]; }
- (void)dropInteraction:(UIDropInteraction *)i performDrop:(id<UIDropSession>)s { CGPoint p = [s locationInView:i.view]; [self say:[NSString stringWithFormat:@"drop %.0f %.0f", p.x, p.y]]; }
- (void)dropInteraction:(UIDropInteraction *)i concludeDrop:(id<UIDropSession>)s { [self say:@"done"]; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)rows.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil]; c.textLabel.text = rows[p.row]; return c; }
- (NSArray *)tableView:(UITableView *)t itemsForBeginningDragSession:(id<UIDragSession>)s atIndexPath:(NSIndexPath *)p { return p.row == 4 ? @[] : @[ Carry(rows[p.row]) ]; }
- (UITableViewDropProposal *)tableView:(UITableView *)t dropSessionDidUpdate:(id<UIDropSession>)s withDestinationIndexPath:(NSIndexPath *)p { return [[UITableViewDropProposal alloc] initWithDropOperation:op intent:intent]; }
- (void)tableView:(UITableView *)t performDropWithCoordinator:(id<UITableViewDropCoordinator>)c {
  NSIndexPath *from = c.items[0].sourceIndexPath, *to = c.destinationIndexPath;
  NSString *x = c.items[0].dragItem.localObject;
  said = [NSString stringWithFormat:@"%@ %@ %@", x, from ? @(from.row) : @"-", @(to.row)];
  if (intent == UITableViewDropIntentInsertIntoDestinationIndexPath) { [c dropItem:c.items[0].dragItem intoRowAtIndexPath:to rect:CGRectMake(0, 0, 40, 40)]; return; }
  [t performBatchUpdates:^{
    if (from) { [self->rows removeObjectAtIndex:from.row]; [t deleteRowsAtIndexPaths:@[ from ] withRowAnimation:UITableViewRowAnimationAutomatic]; }
    [self->rows insertObject:x atIndex:to.row]; [t insertRowsAtIndexPaths:@[ to ] withRowAnimation:UITableViewRowAnimationAutomatic];
  } completion:nil];
  [c dropItem:c.items[0].dragItem toRowAtIndexPath:to];
}
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return (NSInteger)rows.count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p { UICollectionViewCell *x = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p]; x.backgroundColor = UIColor.systemTealColor; return x; }
- (void)collectionView:(UICollectionView *)c moveItemAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)t { NSString *x = rows[f.item]; [rows removeObjectAtIndex:f.item]; [rows insertObject:x atIndex:t.item]; }
- (NSArray *)collectionView:(UICollectionView *)c itemsForBeginningDragSession:(id<UIDragSession>)s atIndexPath:(NSIndexPath *)p { return @[ Carry(rows[p.item]) ]; }
@end
static void Carried(CGPoint a, CGPoint b, void (^before)(void)) {
  SIMHostTouch(UITouchPhaseBegan, 1, a); SIMHostAdvance(0.8);
  for (int i = 1; i <= 10; i++) { SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(a.x + (b.x - a.x) * i / 10, a.y + (b.y - a.y) * i / 10)); SIMHostAdvance(0.05); }
  SIMHostAdvance(0.3);
  if (before) before();
  SIMHostTouch(UITouchPhaseEnded, 1, b); SIMHostAdvance(1);
}
static void TestDragging(NSString *dir) {
  UIView *root = FreshRoot();
  Dragger *d = [Dragger new];
  UIView *a = Block(root, 100, 200, 80), *b = Block(root, 280, 500, 160);
  b.backgroundColor = UIColor.systemGray5Color;
  a.userInteractionEnabled = YES;
  UIDragInteraction *drag = [[UIDragInteraction alloc] initWithDelegate:d];
  [a addInteraction:drag]; [b addInteraction:[[UIDropInteraction alloc] initWithDelegate:d]];
  CHECK(drag.view == a && drag.enabled && UIDragInteraction.enabledByDefault);
  Carried(CGPointMake(100, 200), CGPointMake(280, 480), ^{ WriteOutput(dir, @"drag-copy"); });
  NSArray *want = @[ @"items", @"begin", @"enter", @"update", @"ending2", @"drop 80 60", @"done", @"ended2" ];
  CHECK([d->log isEqual:want], "%@", d->log);
  CHECK(root.window.subviews.count == 1);
  // Let go elsewhere, or where it is not allowed, it goes back.
  [d->log removeAllObjects];
  Carried(CGPointMake(100, 200), CGPointMake(100, 700), nil);
  want = @[ @"items", @"begin", @"ending0", @"ended0" ];
  CHECK([d->log isEqual:want], "%@", d->log);
  [d->log removeAllObjects]; d->op = UIDropOperationForbidden;
  Carried(CGPointMake(100, 200), CGPointMake(280, 480), ^{ WriteOutput(dir, @"drag-forbidden"); });
  want = @[ @"items", @"begin", @"enter", @"update", @"ending0", @"exit", @"ended0" ];
  CHECK([d->log isEqual:want], "%@", d->log);
  // Held without moving, nothing begins; switched off, it isn't even asked.
  [d->log removeAllObjects];
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, 200)); SIMHostAdvance(0.8); SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(100, 200)); SIMHostAdvance(1);
  CHECK([d->log isEqual:@[ @"items" ]] && root.window.subviews.count == 1, "%@", d->log);
  drag.enabled = NO; [d->log removeAllObjects];
  Carried(CGPointMake(100, 200), CGPointMake(280, 480), nil);
  CHECK(!d->log.count);

  // A table: the others make way, then the data changes.
  root = FreshRoot(); d = [Dragger new]; d->op = UIDropOperationMove;
  UITableView *t = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, root.bounds.size.width, 500)];
  t.dataSource = d; t.dragDelegate = d; t.dropDelegate = d;
  CHECK(t.dragInteractionEnabled && t.dragDelegate == d);
  [root addSubview:t]; SIMHostAdvance(0.2);
  CGFloat h = [t rectForRowAtIndexPath:AT(0, 0)].size.height;
#define ROW(i) CGPointMake(150, 100 + h * ((i) + 0.5))
  __weak UITableView *wt = t;
  Carried(ROW(0), ROW(2.2), ^{ CHECK(wt.hasActiveDrag && wt.hasActiveDrop); NEAR([wt cellForRowAtIndexPath:AT(1, 0)].frame.origin.y, 0, 0.5); CHECK([wt cellForRowAtIndexPath:AT(0, 0)].alpha == 0); WriteOutput(dir, @"drag-table"); });
  CHECK([d->said isEqual:@"a 0 2"], "%@", d->said);
  CHECK([[d->rows componentsJoinedByString:@""] isEqual:@"bcade"] && !t.hasActiveDrag);
  for (int i = 0; i < 5; i++) { UITableViewCell *c = [t cellForRowAtIndexPath:AT(i, 0)]; CHECK([c.textLabel.text isEqual:d->rows[i]] && c.alpha == 1); NEAR(c.frame.origin.y, i * h, 0.5); }
  // Into a row; and a row without items stays.
  d->intent = UITableViewDropIntentInsertIntoDestinationIndexPath;
  Carried(ROW(0), ROW(3), ^{ CHECK([wt cellForRowAtIndexPath:AT(3, 0)].highlighted); });
  CHECK([d->said isEqual:@"b 0 3"] && ![t cellForRowAtIndexPath:AT(3, 0)].highlighted, "%@", d->said);
  d->said = nil; Carried(ROW(4), ROW(1), nil); CHECK(!d->said);

  // A collection view without a drop delegate moves items through its data source.
  root = FreshRoot(); d = [Dragger new];
  UICollectionViewFlowLayout *l = [UICollectionViewFlowLayout new];
  l.itemSize = CGSizeMake(80, 80); l.minimumInteritemSpacing = l.minimumLineSpacing = 10;
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(10, 100, 350, 400) collectionViewLayout:l];
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  c.dataSource = d; c.dragDelegate = d;
  [root addSubview:c]; SIMHostAdvance(0.2);
  Carried(CGPointMake(50, 140), CGPointMake(240, 145), ^{ WriteOutput(dir, @"drag-grid"); });
  CHECK([[d->rows componentsJoinedByString:@""] isEqual:@"bcade"], "%@", d->rows);
  for (UICollectionViewCell *x in c.visibleCells) CHECK(x.alpha == 1);
  CHECK(c.visibleCells.count == 5);
}
// Placeholders hold the place of what was dropped until its data is there, and a second finger adds to a running drag.
@interface Waiter : Dragger <UITableViewDelegate, UICollectionViewDropDelegate> { @public NSMutableArray *held; NSMutableArray *asked; NSArray *gone; }
@end
@implementation Waiter
- (instancetype)init { if ((self = [super init])) { held = [NSMutableArray new]; asked = [NSMutableArray new]; op = UIDropOperationCopy; } return self; }
- (NSArray *)tableView:(UITableView *)t itemsForAddingToDragSession:(id<UIDragSession>)s atIndexPath:(NSIndexPath *)p point:(CGPoint)q { [self say:[NSString stringWithFormat:@"add %d", (int)p.row]]; return @[ Carry(rows[p.row]) ]; }
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { [self say:[NSString stringWithFormat:@"chose %@", rows[p.row]]]; }
- (CGFloat)tableView:(UITableView *)t heightForRowAtIndexPath:(NSIndexPath *)p { [asked addObject:@(p.row)]; return 50; }
- (void)tableView:(UITableView *)t performDropWithCoordinator:(id<UITableViewDropCoordinator>)c {
  for (id<UITableViewDropItem> x in c.items) {
    UITableViewDropPlaceholder *p = [[UITableViewDropPlaceholder alloc] initWithInsertionIndexPath:c.destinationIndexPath reuseIdentifier:@"wait" rowHeight:70];
    p.cellUpdateHandler = ^(UITableViewCell *k) { k.textLabel.text = @"Loading"; };
    [held addObject:[c dropItem:x.dragItem toPlaceholder:p]];
  }
}
- (UICollectionViewDropProposal *)collectionView:(UICollectionView *)c dropSessionDidUpdate:(id<UIDropSession>)s withDestinationIndexPath:(NSIndexPath *)p { return [[UICollectionViewDropProposal alloc] initWithDropOperation:UIDropOperationCopy intent:UICollectionViewDropIntentInsertAtDestinationIndexPath]; }
- (void)collectionView:(UICollectionView *)c performDropWithCoordinator:(id<UICollectionViewDropCoordinator>)k {
  UICollectionViewDropPlaceholder *p = [[UICollectionViewDropPlaceholder alloc] initWithInsertionIndexPath:k.destinationIndexPath reuseIdentifier:@"wait"];
  p.cellUpdateHandler = ^(UICollectionViewCell *x) { x.backgroundColor = UIColor.systemGray4Color; };
  [held addObject:[k dropItem:k.items[0].dragItem toPlaceholder:p]];
}
@end
static NSString *RowsShown(UITableView *t) {
  NSMutableArray *a = [NSMutableArray new];
  for (NSInteger i = 0; i < [t numberOfRowsInSection:0]; i++) { NSString *x = [t cellForRowAtIndexPath:AT(i, 0)].textLabel.text; [a addObject:[x isEqual:@"Loading"] ? @"*" : x ?: @"?"]; }
  return [a componentsJoinedByString:@""];
}
static void TestPlaceholders(NSString *dir) {
  UIView *root = FreshRoot();
  Waiter *d = [Waiter new];
  UITableView *t = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, root.bounds.size.width, 600)];
  [t registerClass:[UITableViewCell class] forCellReuseIdentifier:@"wait"];
  t.dataSource = d; t.delegate = d; t.dragDelegate = d; t.dropDelegate = d;
  [root addSubview:t]; SIMHostAdvance(0.2);
  const CGFloat h = 50;
  // During the drag of the first row, another finger taps the third, and once more, which adds nothing.
  Carried(ROW(0), ROW(1.6), ^{
    for (int i = 0; i < 2; i++) { SIMHostTouch(UITouchPhaseBegan, 2, ROW(2)); SIMHostAdvance(0.05); SIMHostTouch(UITouchPhaseEnded, 2, ROW(2)); SIMHostAdvance(0.4); }
    WriteOutput(dir, @"drag-two");
  });
  CHECK([d->log isEqual:@[ @"add 2" ]], "%@", d->log);
  CHECK(d->held.count == 2, "%d", (int)d->held.count);
  CHECK(t.hasUncommittedUpdates && [RowsShown(t) isEqual:@"ab**cde"], "%@", RowsShown(t));
  WriteOutput(dir, @"placeholders");
  if (d->held.count != 2) return;
  NEAR([t rectForRowAtIndexPath:AT(3, 0)].size.height, 70, 0.1); NEAR([t rectForRowAtIndexPath:AT(4, 0)].origin.y, 240, 0.1);
  CHECK(![d->asked containsObject:@5] && ![d->asked containsObject:@6]);
  CHECK([t dataSourceIndexPathForPresentationIndexPath:AT(4, 0)].row == 2 && ![t dataSourceIndexPathForPresentationIndexPath:AT(3, 0)] && [t presentationIndexPathForDataSourceIndexPath:AT(2, 0)].row == 4);
  // Choosing a row below them gives the app's index path; a placeholder can't be chosen.
  [d->log removeAllObjects];
  SIMHostTap(CGPointMake(150, 100 + 240 + 25)); SIMHostAdvance(0.3); SIMHostTap(CGPointMake(150, 100 + 135)); SIMHostAdvance(0.3);
  CHECK([d->log isEqual:@[ @"chose c" ]], "%@", d->log);
  // The app changes other rows meanwhile, in its own index paths.
  [d->rows removeObjectAtIndex:0]; [d->rows addObject:@"z"];
  [t performBatchUpdates:^{ [t deleteRowsAtIndexPaths:@[ AT(0, 0) ] withRowAnimation:UITableViewRowAnimationAutomatic]; [t insertRowsAtIndexPaths:@[ AT(4, 0) ] withRowAnimation:UITableViewRowAnimationAutomatic]; } completion:nil];
  SIMHostAdvance(0.5);
  CHECK([RowsShown(t) isEqual:@"b**cdez"], "%@", RowsShown(t));
  // The second one's data arrives first.
  id<UITableViewDropPlaceholderContext> one = d->held[0], two = d->held[1];
  CHECK([two.dragItem.localObject isEqual:@"c"]);
  __block NSInteger at = -1;
  CHECK([two commitInsertionWithDataSourceUpdates:^(NSIndexPath *p) { at = p.row; [d->rows insertObject:@"Y" atIndex:p.row]; }]);
  SIMHostAdvance(0.5);
  CHECK(at == 1 && [RowsShown(t) isEqual:@"b*Ycdez"], "%d %@", (int)at, RowsShown(t));
  CHECK(![two deletePlaceholder]);
  CHECK([one commitInsertionWithDataSourceUpdates:^(NSIndexPath *p) { at = p.row; [d->rows insertObject:@"X" atIndex:p.row]; }]);
  SIMHostAdvance(0.5);
  CHECK(at == 1 && [RowsShown(t) isEqual:@"bXYcdez"] && !t.hasUncommittedUpdates, "%d %@", (int)at, RowsShown(t));
  // Deleted, or lost when everything loads again.
  [d->held removeAllObjects];
  Carried(ROW(0), ROW(1.6), nil);
  CHECK([RowsShown(t) isEqual:@"bX*Ycdez"], "%@", RowsShown(t));
  CHECK([d->held[0] deletePlaceholder]); SIMHostAdvance(0.5);
  CHECK([RowsShown(t) isEqual:@"bXYcdez"] && !t.hasUncommittedUpdates, "%@", RowsShown(t));
  Carried(ROW(0), ROW(1.6), nil);
  [t reloadData]; SIMHostAdvance(0.1);
  CHECK([RowsShown(t) isEqual:@"bXYcdez"] && ![d->held[1] commitInsertionWithDataSourceUpdates:^(NSIndexPath *p) {}], "%@", RowsShown(t));
  // Outside a drag, a tap chooses a row as before.
  [d->log removeAllObjects];
  SIMHostTap(ROW(3)); SIMHostAdvance(0.3);
  CHECK([d->log isEqual:@[ @"chose c" ]], "%@", d->log);

  // A diffable data source shows no placeholder.
  UITableViewDiffableDataSource *own = [[UITableViewDiffableDataSource alloc] initWithTableView:t cellProvider:^(UITableView *v, NSIndexPath *p, id x) { UITableViewCell *k = [UITableViewCell new]; k.textLabel.text = x; return k; }];
  NSDiffableDataSourceSnapshot *shot = [NSDiffableDataSourceSnapshot new];
  [shot appendSectionsWithIdentifiers:@[ @0 ]]; [shot appendItemsWithIdentifiers:@[ @"p", @"q", @"r" ]];
  [own applySnapshot:shot animatingDifferences:NO]; [d->held removeAllObjects];
  SIMHostAdvance(0.1);
  Carried(ROW(0), ROW(1.6), nil);
  CHECK([RowsShown(t) isEqual:@"pqr"] && d->held.count == 1 && ![d->held[0] commitInsertionWithDataSourceUpdates:^(NSIndexPath *p) {}], "%@", RowsShown(t));

  // A grid.
  root = FreshRoot(); d = [Waiter new];
  UICollectionViewFlowLayout *l = [UICollectionViewFlowLayout new];
  l.itemSize = CGSizeMake(80, 80); l.minimumInteritemSpacing = l.minimumLineSpacing = 10;
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(10, 100, 350, 400) collectionViewLayout:l];
  [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"]; [c registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"wait"];
  c.dataSource = d; c.dragDelegate = d; c.dropDelegate = d;
  [root addSubview:c]; SIMHostAdvance(0.2);
  Carried(CGPointMake(50, 140), CGPointMake(200, 145), nil);
  CHECK([c numberOfItemsInSection:0] == 6 && c.hasUncommittedUpdates && d->held.count == 1);
  WriteOutput(dir, @"placeholder-grid");
  id<UICollectionViewDropPlaceholderContext> k = d->held.firstObject;
  [k setNeedsCellUpdate];
  CHECK([k commitInsertionWithDataSourceUpdates:^(NSIndexPath *p) { at = p.item; [d->rows insertObject:@"N" atIndex:p.item]; }]);
  SIMHostAdvance(0.5);
  CHECK([c numberOfItemsInSection:0] == 6 && !c.hasUncommittedUpdates && at == 2, "%d", (int)at);
  CHECK([[c cellForItemAtIndexPath:AT(2, 0)].backgroundColor isEqual:[c cellForItemAtIndexPath:AT(0, 0)].backgroundColor]);
}
// Links, attachments and tags in a text view: what a tap does, and the menu of one that is held.
@interface Linker : NSObject <UITextViewDelegate> { @public NSMutableArray *log; BOOL own; }
@end
@implementation Linker
- (UIAction *)textView:(UITextView *)v primaryActionForTextItem:(UITextItem *)i defaultAction:(UIAction *)a {
  if (!log) log = [NSMutableArray new];
  NSString *x = i.link.absoluteString ?: i.tagIdentifier ?: @"picture";
  [log addObject:[NSString stringWithFormat:@"%d %@ %d+%d", (int)i.contentType, x, (int)i.range.location, (int)i.range.length]];
  return [UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *b) { [self->log addObject:@"ran"]; }];
}
- (UITextItemMenuConfiguration *)textView:(UITextView *)v menuConfigurationForTextItem:(UITextItem *)i defaultMenu:(UIMenu *)m {
  if (i.contentType == UITextItemContentTypeTag) return nil;
  if (!own) return [UITextItemMenuConfiguration configurationWithMenu:m];
  return [UITextItemMenuConfiguration configurationWithPreview:nil menu:[UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"Mine" image:nil identifier:nil handler:^(UIAction *b) { [self->log addObject:@"mine"]; }] ]]];
}
- (void)textView:(UITextView *)v textItemMenuWillDisplayForTextItem:(UITextItem *)i animator:(id)a { [log addObject:@"shows"]; }
- (void)textView:(UITextView *)v textItemMenuWillEndForTextItem:(UITextItem *)i animator:(id)a { [log addObject:@"ends"]; }
@end
static CGPoint CenterOf(NSString *name) { NSArray *f = SIMHostFindElement(name)[@"frame"]; return f.count == 4 ? CGPointMake([f[0] doubleValue] + [f[2] doubleValue] / 2, [f[1] doubleValue] + [f[3] doubleValue] / 2) : CGPointZero; }
static CGPoint MiddleOf(UITextView *v, NSRange r) {
  CGRect b = [v.layoutManager boundingRectForGlyphRange:r inTextContainer:v.textContainer];
  return [v convertPoint:CGPointMake(CGRectGetMidX(b) + v.textContainerInset.left, CGRectGetMidY(b) + v.textContainerInset.top) toView:nil];
}
static void TestTextItems(NSString *dir) {
  UIView *root = FreshRoot();
  Linker *d = [Linker new]; d->log = [NSMutableArray new];
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(20, 150, 340, 200)];
  UIFont *f = [UIFont systemFontOfSize:20];
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:@"Read the manual, or ask the team for help." attributes:@{NSFontAttributeName : f}];
  [s addAttribute:NSLinkAttributeName value:[NSURL URLWithString:@"https://example.com/manual"] range:NSMakeRange(9, 6)];
  [s addAttribute:UITextItemTagAttributeName value:@"team" range:NSMakeRange(28, 4)];
  v.editable = NO; v.attributedText = s; v.delegate = d;
  [root addSubview:v]; SIMHostAdvance(0.1);
  NSUInteger most = v.interactions.count;
  SIMHostTap(MiddleOf(v, NSMakeRange(9, 6))); SIMHostAdvance(0.5);
  SIMHostTap(MiddleOf(v, NSMakeRange(28, 4))); SIMHostAdvance(0.5);
  SIMHostTap(MiddleOf(v, NSMakeRange(0, 4))); SIMHostAdvance(0.5);
  NSArray *want = @[ @"0 https://example.com/manual 9+6", @"ran", @"2 team 28+4", @"ran" ];
  CHECK([d->log isEqual:want], "%@", d->log);
  // Held, the link lifts and shows its menu.
  [d->log removeAllObjects];
  CGPoint p = MiddleOf(v, NSMakeRange(9, 6));
  SIMHostTouch(UITouchPhaseBegan, 1, p); SIMHostAdvance(1); SIMHostTouch(UITouchPhaseEnded, 1, p); SIMHostAdvance(0.6);
  WriteOutput(dir, @"link-menu");
  CHECK([d->log isEqual:@[ @"shows" ]] && SIMHostFindElement(@"Copy Link") && SIMHostFindElement(@"Open Link"), "%@", d->log);
  SIMHostTap(CenterOf(@"Copy Link")); SIMHostAdvance(1);
  CHECK([UIPasteboard.generalPasteboard.URL.absoluteString isEqual:@"https://example.com/manual"]);
  want = @[ @"shows", @"ends" ];
  CHECK([d->log isEqual:want] && v.selectedRange.length == 0, "%@", d->log);
  NSUInteger parts = v.subviews.count;
  d->own = YES;
  SIMHostTouch(UITouchPhaseBegan, 1, p); SIMHostAdvance(1); SIMHostTouch(UITouchPhaseEnded, 1, p); SIMHostAdvance(0.6);
  CHECK(SIMHostFindElement(@"Mine") && !SIMHostFindElement(@"Copy Link"));
  SIMHostTap(CenterOf(@"Mine")); SIMHostAdvance(1);
  CHECK([d->log.lastObject isEqual:@"mine"] || [d->log containsObject:@"mine"], "%@", d->log);
  CHECK(v.subviews.count == parts);
  // Text that is edited has no such items.
  v.editable = YES;
  CHECK(v.interactions.count == most - 1);
}
// Which separators a list shows, where they start and in which colour.
@interface Lines : NSObject <UICollectionViewDataSource> @end
@implementation Lines
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 5; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewListCell *x = [c dequeueReusableCellWithReuseIdentifier:@"r" forIndexPath:p];
  UIListContentConfiguration *k = x.defaultContentConfiguration; k.text = [NSString stringWithFormat:@"Row %d", (int)p.item]; x.contentConfiguration = k;
  if (p.item == 4) [x.separatorLayoutGuide.leadingAnchor constraintEqualToAnchor:x.leadingAnchor constant:100].active = YES;
  return x;
}
@end
static void TestSeparators(NSString *dir) {
  UIView *root = FreshRoot();
  UICollectionLayoutListConfiguration *k = [[UICollectionLayoutListConfiguration alloc] initWithAppearance:UICollectionLayoutListAppearancePlain];
  UIListSeparatorConfiguration *q = k.separatorConfiguration;
  CHECK(q.bottomSeparatorVisibility == UIListSeparatorVisibilityAutomatic && q.topSeparatorInsets.leading == UIListSeparatorAutomaticInsets.leading);
  q.color = UIColor.systemRedColor; k.separatorConfiguration = q;
  k.itemSeparatorHandler = ^(NSIndexPath *p, UIListSeparatorConfiguration *c) {
    if (p.item == 0) c.topSeparatorVisibility = UIListSeparatorVisibilityVisible;
    if (p.item == 1) c.bottomSeparatorVisibility = UIListSeparatorVisibilityHidden;
    if (p.item == 2) c.bottomSeparatorInsets = NSDirectionalEdgeInsetsMake(0, 60, 0, 40);
    return c;
  };
  UICollectionView *c = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 100, root.bounds.size.width, 400) collectionViewLayout:[UICollectionViewCompositionalLayout layoutWithListConfiguration:[k copy]]];
  [c registerClass:[UICollectionViewListCell class] forCellWithReuseIdentifier:@"r"];
  Lines *l = [Lines new]; c.dataSource = l;
  [root addSubview:c]; SIMHostAdvance(0.2);
  WriteOutput(dir, @"separators");
  UIView *(^line)(int, BOOL) = ^UIView *(int i, BOOL top) {
    UIView *x = [c cellForItemAtIndexPath:AT(i, 0)];
    for (UIView *s in x.subviews) if (!s.hidden && s.frame.size.height <= 1 && s.frame.size.height > 0 && (s.frame.origin.y < 5) == top) return s;
    return nil;
  };
  CGFloat w = c.bounds.size.width;
  CHECK(line(0, YES) && line(0, NO) && !line(1, YES) && !line(1, NO) && [line(0, NO).backgroundColor isEqual:UIColor.systemRedColor]);
  NEAR(line(2, NO).frame.origin.x, 60, 0.1); NEAR(CGRectGetMaxX(line(2, NO).frame), w - 40, 0.1);
  NEAR(line(3, NO).frame.origin.x, 16, 5);
  NEAR(line(4, NO).frame.origin.x, 100, 0.1); NEAR(CGRectGetMaxX(line(4, NO).frame), w, 0.1);
}
@interface Notes : UIDocument { @public NSString *text; int errors; }
@end
@implementation Notes
- (id)contentsForType:(NSString *)t error:(NSError **)e { return [text dataUsingEncoding:NSUTF8StringEncoding]; }
- (BOOL)loadFromContents:(id)c ofType:(NSString *)t error:(NSError **)e { text = [[NSString alloc] initWithData:c encoding:NSUTF8StringEncoding]; return YES; }
- (void)handleError:(NSError *)e userInteractionPermitted:(BOOL)p { errors++; }
- (void)change:(NSString *)t { [self.undoManager registerUndoWithTarget:self selector:@selector(change:) object:text]; text = t; }
@end
@interface KeyPage : UIViewController { @public NSMutableArray *log; }
@end
@implementation KeyPage
- (void)pressesBegan:(NSSet *)ps withEvent:(UIPressesEvent *)e { for (UIPress *p in ps) [log addObject:[NSString stringWithFormat:@"%ld%@", (long)p.key.keyCode, p.key.characters]]; [super pressesBegan:ps withEvent:e]; }
- (void)pressesEnded:(NSSet *)ps withEvent:(UIPressesEvent *)e { [log addObject:@"up"]; [super pressesEnded:ps withEvent:e]; }
- (NSArray *)keyCommands { return @[ [UIKeyCommand keyCommandWithInput:@"s" modifierFlags:UIKeyModifierCommand action:@selector(save)], [UIKeyCommand keyCommandWithInput:@"j" modifierFlags:0 action:@selector(save)] ]; }
- (void)save { [log addObject:@"save"]; }
@end
// A folder of this run's own, because two runs go on at the same time.
static NSString *Scratch(void) {
  NSString *d = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"uikit-tests-%d", getpid()]];
  [NSFileManager.defaultManager createDirectoryAtPath:d withIntermediateDirectories:YES attributes:nil error:NULL];
  return d;
}
static BOOL Finishes(void (^start)(void (^)(BOOL))) {
  __block int got = -1;
  start(^(BOOL ok) { got = ok; });
  NSDate *end = [NSDate dateWithTimeIntervalSinceNow:3];
  while (got < 0 && end.timeIntervalSinceNow > 0) { SIMHostAdvance(0); usleep(2000); }
  return got == 1;
}
@interface Runs : NSObject { @public id got; } @end
@implementation Runs
- (void)go:(id)s { got = s; }
@end
@interface UICalendarView (Test)
- (void)simTap:(NSDate *)d;
- (BOOL)simCan:(NSDate *)d;
- (NSDateComponents *)simFind:(NSDate *)d;
@end
@interface Weeks : NSObject <UICalendarSelectionWeekOfYearDelegate> { @public NSDateComponents *got; int calls; } @end
@implementation Weeks
- (void)weekOfYearSelection:(UICalendarSelectionWeekOfYear *)s didSelectWeekOfYear:(NSDateComponents *)w { got = w; calls++; }
- (BOOL)weekOfYearSelection:(UICalendarSelectionWeekOfYear *)s canSelectWeekOfYear:(NSDateComponents *)w { return w.weekOfYear != 2; }
@end
@interface OldSheets : NSObject <UIActionSheetDelegate>
@end
@implementation OldSheets { @public NSInteger clicked, gone; }
- (void)actionSheet:(UIActionSheet *)s clickedButtonAtIndex:(NSInteger)i { clicked = i; }
- (void)actionSheet:(UIActionSheet *)s didDismissWithButtonIndex:(NSInteger)i { gone = i; }
@end
static void TestOlderNames(void) {
  UIView *root = FreshRoot();
  OldSheets *d = [OldSheets new];
  d->clicked = d->gone = -1;
  UIActionSheet *s = [[UIActionSheet alloc] initWithTitle:@"Photo" delegate:d cancelButtonTitle:@"Cancel" destructiveButtonTitle:@"Delete" otherButtonTitles:@"Share", @"Copy", nil];
  CHECK(s.numberOfButtons == 4 && s.destructiveButtonIndex == 0 && s.firstOtherButtonIndex == 1 && s.cancelButtonIndex == 3);
  [s showInView:root];
  SIMHostAdvance(1);
  CHECK(s.visible);
  SIMHostTap(Center(@"Copy"));
  SIMHostAdvance(1);
  CHECK(d->clicked == 2 && d->gone == 2 && !s.visible);
  UIMutableUserNotificationAction *a = [UIMutableUserNotificationAction new];
  a.identifier = @"yes"; a.title = @"Yes"; a.destructive = YES;
  UIMutableUserNotificationCategory *c = [UIMutableUserNotificationCategory new];
  c.identifier = @"ask"; [c setActions:@[ a ] forContext:UIUserNotificationActionContextDefault];
  a.title = @"No";  // the category has its own copy
  [UIApplication.sharedApplication registerUserNotificationSettings:[UIUserNotificationSettings settingsForTypes:UIUserNotificationTypeAlert categories:[NSSet setWithObject:c]]];
  UIUserNotificationSettings *now = UIApplication.sharedApplication.currentUserNotificationSettings;
  UIUserNotificationAction *kept = [now.categories.anyObject actionsForContext:UIUserNotificationActionContextDefault].firstObject;
  CHECK(now.types == UIUserNotificationTypeAlert && [kept.title isEqual:@"Yes"] && kept.destructive);
  UIButton *b = [UIButton new];
  b.toolTip = @"Help";
  CHECK([b.toolTipInteraction.defaultToolTip isEqual:@"Help"] && b.interactions.count == 1);
  b.toolTip = nil;
  CHECK(!b.toolTipInteraction);
  // Wide views keep their text readable.
  UIView *wide = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 1000, 100)], *in = [UIView new];
  wide.insetsLayoutMarginsFromSafeArea = NO; wide.layoutMargins = UIEdgeInsetsMake(8, 20, 8, 20);
  [root addSubview:wide]; [wide addSubview:in];
  in.translatesAutoresizingMaskIntoConstraints = NO;
  UILayoutGuide *g = [wide layoutGuideForLayoutRegion:[UIViewLayoutRegion readableContentLayoutRegionWithCornerAdaptation:UIViewLayoutRegionAdaptivityAxisNone]];
  CHECK(g == wide.readableContentGuide);
  [NSLayoutConstraint activateConstraints:@[ [in.leadingAnchor constraintEqualToAnchor:g.leadingAnchor], [in.trailingAnchor constraintEqualToAnchor:g.trailingAnchor], [in.topAnchor constraintEqualToAnchor:g.topAnchor], [in.bottomAnchor constraintEqualToAnchor:g.bottomAnchor] ]];
  [wide layoutIfNeeded];
  NEAR(in.frame.origin.x, 164, 0.01); NEAR(in.frame.size.width, 672, 0.01); NEAR(in.frame.size.height, 84, 0.01);
  NEAR([wide edgeInsetsForLayoutRegion:[UIViewLayoutRegion marginsLayoutRegionWithCornerAdaptation:UIViewLayoutRegionAdaptivityAxisNone]].left, 20, 0.001);
  // A view that reaches into its superview's margins can keep them.
  UIView *inner = [[UIView alloc] initWithFrame:CGRectMake(5, 0, 995, 100)];
  inner.insetsLayoutMarginsFromSafeArea = NO; inner.layoutMargins = UIEdgeInsetsZero;
  [wide addSubview:inner];
  UIViewLayoutRegion *margins = [UIViewLayoutRegion marginsLayoutRegionWithCornerAdaptation:UIViewLayoutRegionAdaptivityAxisNone];
  NEAR([inner edgeInsetsForLayoutRegion:margins].left, 0, 0.001);
  inner.preservesSuperviewLayoutMargins = YES;
  CHECK(UIEdgeInsetsEqualToEdgeInsets([inner edgeInsetsForLayoutRegion:margins], UIEdgeInsetsMake(8, 15, 8, 20)));
  // Margins count the safe area where a view ends up, not where it was before the layout.
  UIViewController *pc = [UIViewController new];
  UIView *page = pc.view, *box = [UIView new], *row = [UIView new];
  page.frame = root.bounds; pc.additionalSafeAreaInsets = UIEdgeInsetsMake(60, 0, 0, 0);
  [root addSubview:page]; [page addSubview:box]; [box addSubview:row];
  box.translatesAutoresizingMaskIntoConstraints = row.translatesAutoresizingMaskIntoConstraints = NO;
  box.layoutMargins = UIEdgeInsetsMake(12, 16, 12, 16);
  UILayoutGuide *m = box.layoutMarginsGuide;
  [NSLayoutConstraint activateConstraints:@[ [box.topAnchor constraintEqualToAnchor:page.topAnchor constant:200], [box.leadingAnchor constraintEqualToAnchor:page.leadingAnchor], [box.widthAnchor constraintEqualToConstant:200],
    [row.topAnchor constraintEqualToAnchor:m.topAnchor], [row.bottomAnchor constraintEqualToAnchor:m.bottomAnchor], [row.leadingAnchor constraintEqualToAnchor:m.leadingAnchor], [row.trailingAnchor constraintEqualToAnchor:m.trailingAnchor], [row.heightAnchor constraintEqualToConstant:20] ]];
  [page layoutIfNeeded];
  NEAR(row.frame.origin.y, 12, 0.01); NEAR(box.frame.size.height, 44, 0.01);
}
static void TestSliding(void) {
  UIView *root = FreshRoot(), *a = Block(root, 100, 100, 100);
  UIDynamicAnimator *m = [[UIDynamicAnimator alloc] initWithReferenceView:root];
  UIAttachmentBehavior *rail = [UIAttachmentBehavior slidingAttachmentWithItem:a attachmentAnchor:a.center axisOfTranslation:CGVectorMake(0, 2)];
  CHECK(rail.attachedBehaviorType == UIAttachmentBehaviorTypeAnchor && UIFloatRangeIsInfinite(rail.attachmentRange));
  CGPoint from = a.center;
  rail.attachmentRange = UIFloatRangeMake(-50, 120);
  UIPushBehavior *side = [[UIPushBehavior alloc] initWithItems:@[ a ] mode:UIPushBehaviorModeContinuous];
  side.pushDirection = CGVectorMake(3, 0); [side setTargetOffsetFromCenter:UIOffsetMake(0, 20) forItem:a];
  __block CGFloat off = 0, turned = 0;
  rail.action = ^{ off = MAX(off, fabs(a.center.x - from.x)); turned = MAX(turned, fabs(atan2(a.transform.b, a.transform.a))); };
  [m addBehavior:rail]; [m addBehavior:side]; [m addBehavior:[[UIGravityBehavior alloc] initWithItems:@[ a ]]];
  SIMHostAdvance(0.3);
  CHECK(a.center.y > from.y + 20);  // it falls along the rail
  SIMHostAdvance(2);
  CHECK(off < 2 && turned < 0.05);
  NEAR(a.center.y, from.y + 120, 2);
  [m removeAllBehaviors];
}
static double InkOf(UIImage *i) {  // the sum of all opacity, in pixels
  UIImage *d = [[[UIGraphicsImageRenderer alloc] initWithSize:i.size] imageWithActions:^(UIGraphicsImageRendererContext *c) { [i drawInRect:CGRectMake(0, 0, i.size.width, i.size.height)]; }];
  size_t w = CGImageGetWidth(d.CGImage), h = CGImageGetHeight(d.CGImage);
  NSMutableData *px = [NSMutableData dataWithLength:w * h * 4];
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(px.mutableBytes, w, h, 8, w * 4, rgb, kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(c, CGRectMake(0, 0, w, h), d.CGImage);
  CGContextRelease(c); CGColorSpaceRelease(rgb);
  const uint8_t *b = px.bytes; double all = 0;
  for (size_t x = 0; x < w * h; x++) all += b[x * 4 + 3] / 255.0;
  return all;
}
static void TestSymbolValues(void) {
  UIImageSymbolConfiguration *big = [UIImageSymbolConfiguration configurationWithPointSize:40];
  UIImage *plain = [UIImage systemImageNamed:@"wifi" withConfiguration:big];
  UIImage *none = [UIImage systemImageNamed:@"wifi" variableValue:0 withConfiguration:big], *half = [UIImage systemImageNamed:@"wifi" variableValue:0.5 withConfiguration:big];
  UIImage *full = [UIImage systemImageNamed:@"wifi" variableValue:1 withConfiguration:big];
  double p = InkOf(plain);
  CHECK(p > 100 && fabs(InkOf(full) - p) < p * 0.01);
  CHECK(InkOf(none) < InkOf(half) * 0.9 && InkOf(half) < p * 0.95);
  CHECK(fabs(InkOf([UIImage systemImageNamed:@"star" variableValue:0.2 withConfiguration:big]) - InkOf([UIImage systemImageNamed:@"star" withConfiguration:big])) < 1);
  CHECK(![UIImage imageNamed:@"no such picture" inBundle:nil variableValue:0.5 withConfiguration:nil]);
  // The value stays when the size changes, and images compare by what they show.
  UIImage *small = [UIImage systemImageNamed:@"wifi" variableValue:0.5 withConfiguration:nil];
  CHECK(fabs(InkOf([small imageByApplyingSymbolConfiguration:big]) - InkOf(half)) < 1);
  CHECK([[small imageByApplyingSymbolConfiguration:big] isEqual:half] && [half hash] == [plain hash]);
  CHECK([[UIImageSymbolConfiguration configurationWithPointSize:40] isEqual:big] && ![[UIImageSymbolConfiguration configurationWithPointSize:41] isEqual:big]);
  CHECK(![half isEqual:plain] && ![half isEqual:none] && ![full isEqual:plain] && ![small isEqual:half]);
  CHECK([[UIImage systemImageNamed:@"star"] isEqual:[UIImage systemImageNamed:@"star"]] && ![[UIImage systemImageNamed:@"star"] isEqual:[UIImage systemImageNamed:@"heart"]]);
  CHECK(![[half imageWithTintColor:UIColor.redColor] isEqual:half] && [[half imageWithTintColor:UIColor.redColor] isEqual:[half imageWithTintColor:UIColor.redColor]]);
}
static void TestTextPlaceholder(void) {
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(0, 100, 300, 200)];
  v.font = [UIFont systemFontOfSize:17];
  [FreshRoot() addSubview:v];
  v.text = @"before after";
  v.selectedRange = NSMakeRange(7, 0);
  UITextPlaceholder *p = [v insertTextPlaceholderWithSize:CGSizeMake(80, 30)];
  SIMHostAdvance(0.05);
  CHECK(v.text.length == 13 && v.selectedRange.location == 8 && p.rects.count == 1);
  NEAR(p.rects.firstObject.rect.size.width, 80, 1);
  CHECK(p.rects.firstObject.rect.size.height >= 30);
  [v insertText:@"new "];
  [v removeTextPlaceholder:p];
  CHECK([v.text isEqual:@"before new after"] && v.selectedRange.location == 11 && p.rects.count == 0);
  [v removeTextPlaceholder:p];
  CHECK(v.text.length == 16 && UITextAlignmentCenter == NSTextAlignmentCenter);
  [v.undoManager undo];
  CHECK([v.text isEqual:@"before after"] && v.selectedRange.location == 7);  // without the placeholder
  [v.undoManager redo];
  CHECK([v.text isEqual:@"before new after"]);
}
// Margins take in the bars only where a view lies under them, also in the first layout.
static void TestMarginsAfterMoving(void) {
  UIViewController *c = [UIViewController new];
  UIWindow *was = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = c;
  [w makeKeyAndVisible];
  UIView *in = [UIView new], *space = [UIView new];
  UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[ in ]], *page = [[UIStackView alloc] initWithArrangedSubviews:@[ space, card ]];
  page.axis = card.axis = UILayoutConstraintAxisVertical;
  card.layoutMarginsRelativeArrangement = YES;
  card.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(12, 14, 13, 14);
  page.translatesAutoresizingMaskIntoConstraints = NO;
  [c.view addSubview:page];
  [NSLayoutConstraint activateConstraints:@[ [page.topAnchor constraintEqualToAnchor:c.view.topAnchor], [page.leadingAnchor constraintEqualToAnchor:c.view.leadingAnchor], [page.trailingAnchor constraintEqualToAnchor:c.view.trailingAnchor],
    [space.heightAnchor constraintEqualToConstant:200], [in.heightAnchor constraintEqualToConstant:50] ]];
  [w layoutIfNeeded];
  CHECK(card.frame.origin.y == 200 && in.frame.origin.y == 12 && card.bounds.size.height == 75);
  CHECK(c.view.safeAreaInsets.top > 20 && c.view.safeAreaInsets.bottom > 10);
  // Moved up under the status bar, it keeps clear of that.
  space.hidden = YES;
  [w layoutIfNeeded];
  CHECK(card.frame.origin.y == 0);
  NEAR(in.frame.origin.y, 12 + c.view.safeAreaInsets.top, 0.4);
  w.hidden = YES;
  [was makeKeyAndVisible];
}
static void TestLayerHits(void) {
  CALayer *root = [CALayer layer], *a = [CALayer layer], *b = [CALayer layer], *deep = [CALayer layer];
  root.frame = CGRectMake(10, 10, 200, 200); a.frame = CGRectMake(20, 20, 100, 100); b.frame = CGRectMake(60, 60, 100, 100); deep.frame = CGRectMake(90, 90, 40, 40);
  [FreshRoot().layer addSublayer:root];
  [root addSublayer:a]; [root addSublayer:b]; [a addSublayer:deep];
  CHECK([root hitTest:CGPointMake(35, 35)] == a && [root hitTest:CGPointMake(75, 75)] == b && [root hitTest:CGPointMake(15, 15)] == root && ![root hitTest:CGPointMake(5, 5)]);
  a.zPosition = 1;
  CHECK([root hitTest:CGPointMake(75, 75)] == a && [root hitTest:CGPointMake(125, 125)] == deep);
  CHECK([root hitTest:CGPointMake(145, 145)] == deep);  // outside of its superlayer
  a.masksToBounds = YES;
  CHECK([root hitTest:CGPointMake(145, 145)] == b);
  a.hidden = YES;
  CHECK([root hitTest:CGPointMake(35, 35)] == root);
  a.hidden = NO;
  // Where a moving layer is now, not where it ends.
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 300, 40, 40)];
  [FreshRoot() addSubview:v];
  SIMHostAdvance(0.05);
  [UIView animateWithDuration:1 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{ v.frame = CGRectMake(200, 300, 40, 40); } completion:nil];
  SIMHostAdvance(0.5);
  CALayer *moved = [CALayer new], *inner = [CALayer new];
  moved.frame = CGRectMake(0, 0, 100, 100); inner.frame = CGRectMake(0, 0, 10, 10);
  moved.sublayerTransform = CATransform3DMakeTranslation(50, 0, 0);
  [moved addSublayer:inner];
  CHECK([moved hitTest:CGPointMake(55, 5)] == inner && [moved hitTest:CGPointMake(5, 5)] == moved);
  CHECK([moved.presentationLayer hitTest:CGPointMake(55, 5)].modelLayer == inner && [moved.presentationLayer hitTest:CGPointMake(5, 5)].modelLayer == moved);
  CHECK([v.layer.presentationLayer hitTest:CGPointMake(120, 320)] && ![v.layer.presentationLayer hitTest:CGPointMake(220, 320)] && [v.layer hitTest:CGPointMake(220, 320)] == v.layer);
  SIMHostAdvance(1);
  CHECK(![UIImage systemImageNamed:@"star"].isHighDynamicRange);
}
static void TestTemplateDrawing(void) {
  CGSize s = CGSizeMake(10, 10);
  UIImage *green = [[[UIGraphicsImageRenderer alloc] initWithSize:s] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.greenColor setFill]; UIRectFill(CGRectMake(0, 0, 10, 10)); }];
  UIImage *mark = [green imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
  UIImage *drawn = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 10)] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [mark drawInRect:CGRectMake(0, 0, 10, 10)];
    CGContextSaveGState(c.CGContext); [UIColor.redColor setFill]; [mark drawInRect:CGRectMake(10, 0, 10, 10)]; CGContextRestoreGState(c.CGContext);
    [mark drawInRect:CGRectMake(20, 0, 10, 10)]; [UIColor.redColor setFill]; [green drawInRect:CGRectMake(30, 0, 10, 10)];
  }];
  int k = drawn.scale;
  CHECK(PixelAt(drawn, 5 * k, 5 * k, 1) < 0.01 && PixelAt(drawn, 5 * k, 5 * k, 3) > 0.99, "a template is black at first");
  CHECK(PixelAt(drawn, 15 * k, 5 * k, 0) > 0.9 && PixelAt(drawn, 15 * k, 5 * k, 1) < 0.1, "a template takes the fill color");
  CHECK(PixelAt(drawn, 25 * k, 5 * k, 0) < 0.01, "and the one before after the state is restored");
  CHECK(PixelAt(drawn, 35 * k, 5 * k, 1) > 0.9, "other images keep their colors");
}
static void TestEmptyImage(void) {
  UIImage *none = [UIImage new];
  UIImage *red = [none imageWithTintColor:UIColor.redColor];
  CHECK(red && CGSizeEqualToSize(red.size, CGSizeZero) && [none imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]);
  CHECK([none resizableImageWithCapInsets:UIEdgeInsetsMake(1, 1, 1, 1)] && [none imageWithAlignmentRectInsets:UIEdgeInsetsZero] && [none imageFlippedForRightToLeftLayoutDirection]);
  UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4, 4)];
  CHECK([r imageWithActions:^(UIGraphicsImageRendererContext *c) { [red drawInRect:CGRectMake(0, 0, 4, 4)]; }].size.width == 4);
  UIImageView *v = [[UIImageView alloc] initWithImage:red];
  [FreshRoot() addSubview:v];
  SIMHostAdvance(0.1);
}
// Fonts that iOS has and this machine doesn't keep the name they were asked for.
static void TestFontNames(void) {
  UIFont *g = [UIFont fontWithName:@"Georgia" size:18];
  CHECK([g.fontName isEqual:@"Georgia"]);
  CHECK([[g fontWithSize:20].fontName isEqual:@"Georgia"] && [g fontWithSize:20].pointSize == 20);
  CHECK([[UIFont fontWithDescriptor:g.fontDescriptor size:0].fontName isEqual:@"Georgia"]);
  CHECK([[UIFontDescriptor fontDescriptorWithName:@"Georgia" size:9].postscriptName isEqual:@"Georgia"]);
  UIFont *bold = [UIFont fontWithDescriptor:[g.fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitBold] size:0];
  CHECK((bold.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold) && ![bold.fontName isEqual:@"Georgia"]);
  UIFont *other = [UIFont fontWithDescriptor:[g.fontDescriptor fontDescriptorWithFamily:@"Menlo"] size:0];
  CHECK(![other.fontName isEqual:@"Georgia"]);
}
static void TestWeeks(void) {
  UICalendarView *v = [[UICalendarView alloc] initWithFrame:CGRectMake(0, 0, 320, 400)];
  NSCalendar *c = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
  c.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; c.firstWeekday = 2; c.minimumDaysInFirstWeek = 4;
  v.calendar = c; v.timeZone = c.timeZone;
  Weeks *w = [Weeks new];
  UICalendarSelectionWeekOfYear *s = [[UICalendarSelectionWeekOfYear alloc] initWithDelegate:w];
  v.selectionBehavior = s;
  NSDate *(^day)(NSInteger, NSInteger, NSInteger) = ^NSDate *(NSInteger y, NSInteger m, NSInteger d) { NSDateComponents *p = [NSDateComponents new]; p.year = y; p.month = m; p.day = d; return [c dateFromComponents:p]; };
  [v simTap:day(2025, 12, 30)];  // week 1 of 2026 runs from 29 December to 4 January
  CHECK(w->calls == 1 && w->got.weekOfYear == 1 && w->got.yearForWeekOfYear == 2026, "%@", w->got);
  CHECK([v simFind:day(2025, 12, 29)] && [v simFind:day(2026, 1, 4)] && ![v simFind:day(2025, 12, 28)] && ![v simFind:day(2026, 1, 5)]);
  [v simTap:day(2026, 1, 2)];
  CHECK(w->calls == 1 && ![v simCan:day(2026, 1, 6)] && [v simCan:day(2026, 1, 13)]);
  s.selectedWeekOfYear = nil;
  CHECK(![v simFind:day(2026, 1, 1)]);
}
// The usual way to make a picture as wide as its text.
@interface WidePicture : NSTextAttachment { @public CGRect line; NSUInteger index; __weak NSTextContainer *box; void (^meanwhile)(void); } @end
@implementation WidePicture
- (CGRect)attachmentBoundsForTextContainer:(NSTextContainer *)c proposedLineFragment:(CGRect)r glyphPosition:(CGPoint)p characterIndex:(NSUInteger)i {
  line = r; index = i; box = c;
  if (meanwhile) meanwhile();
  return CGRectMake(0, 0, r.size.width - 2 * c.lineFragmentPadding, (r.size.width - 2 * c.lineFragmentPadding) / 2);
}
@end
static void TestWidePictures(void) {
  WidePicture *a = [WidePicture new];
  a.image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(400, 200)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.redColor setFill]; [c fillRect:CGRectMake(0, 0, 400, 200)]; }];
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:@"ab\n" attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:17]}];
  [s appendAttributedString:[NSAttributedString attributedStringWithAttachment:a]];
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 0, 210, 400)];
  t.attributedText = s;
  [t layoutIfNeeded];
  CGRect r = [t.layoutManager boundingRectForGlyphRange:NSMakeRange(3, 1) inTextContainer:t.textContainer];
  CHECK(a->line.size.width == 210 && a->index == 3 && a->box == t.textContainer && fabs(r.size.width - 200) < 0.5 && r.size.height >= 100, "%@ %@ %lu", NSStringFromCGRect(a->line), NSStringFromCGRect(r), (unsigned long)a->index);
  t.frame = CGRectMake(0, 0, 110, 400);
  [t layoutIfNeeded];
  r = [t.layoutManager boundingRectForGlyphRange:NSMakeRange(3, 1) inTextContainer:t.textContainer];
  CHECK(fabs(r.size.width - 100) < 0.5, "%@", NSStringFromCGRect(r));
  UILabel *l = [UILabel new];
  l.numberOfLines = 0; l.attributedText = s;
  CGSize z = [l sizeThatFits:CGSizeMake(120, 1000)];
  CHECK(a->line.size.width == 120 && z.height > 75 && z.height < 95 && z.width <= 120.5, "%@", NSStringFromCGSize(z));
  t.textContainer.exclusionPaths = @[ [UIBezierPath bezierPathWithRect:CGRectMake(80, 0, 30, 10)] ];  // lines one by one
  [t.layoutManager ensureLayoutForTextContainer:t.textContainer];
  CHECK(a->index == 3 && a->box == t.textContainer, "%lu", (unsigned long)a->index);
  // Measuring other text on the way changes nothing for the pictures after it, and that text counts from its own start.
  WidePicture *b = [WidePicture new], *inner = [WidePicture new];
  b.image = inner.image = a.image;
  [s appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n"]];
  [s appendAttributedString:[NSAttributedString attributedStringWithAttachment:b]];
  a->meanwhile = ^{
    UILabel *other = [UILabel new];
    other.attributedText = [NSAttributedString attributedStringWithAttachment:inner];
    [other sizeThatFits:CGSizeMake(50, 50)];
    NSTextStorage *x = [[NSTextStorage alloc] initWithString:@"other text"];
    NSLayoutManager *m = [NSLayoutManager new];
    NSTextContainer *k = [[NSTextContainer alloc] initWithSize:CGSizeMake(40, 100)];
    [m addTextContainer:k]; [x addLayoutManager:m]; [m ensureLayoutForTextContainer:k];
  };
  t.attributedText = s;
  [t.layoutManager ensureLayoutForTextContainer:t.textContainer];
  CHECK(a->index == 3 && b->index == 5 && b->box == t.textContainer && inner->index == 0 && !inner->box, "%lu %lu %lu", (unsigned long)a->index, (unsigned long)b->index, (unsigned long)inner->index);
}
static void TestRareNames(void) {
  UIMutableApplicationShortcutItem *m = [[UIMutableApplicationShortcutItem alloc] initWithType:@"new" localizedTitle:@"New"];
  UIApplicationShortcutItem *was = [m copy];
  m.localizedTitle = @"Newer"; m.targetContentIdentifier = @"x";
  CHECK([was.localizedTitle isEqual:@"New"] && ![was isKindOfClass:[UIMutableApplicationShortcutItem class]] && ![was isEqual:m] && [[[m mutableCopy] copy] isEqual:m]);
  __block id from = nil;
  UIAction *a = [UIAction actionWithTitle:@"A" image:nil identifier:nil handler:^(UIAction *x) { from = x.sender; }];
  a.discoverabilityTitle = @"Do A";
  [(id<UIMenuLeaf>)a performWithSender:@"me" target:nil];
  CHECK([from isEqual:@"me"] && [[(UIAction *)[a copy] discoverabilityTitle] isEqual:@"Do A"]);
  Runs *r = [Runs new];
  UICommand *c = [UICommand commandWithTitle:@"Go" image:nil action:@selector(go:) propertyList:nil];
  [c performWithSender:a target:r];
  CHECK(r->got == a && c.sender == a);
  [c performWithSender:nil target:r];
  CHECK(r->got == c);
  CHECK([[UILargeContentViewerInteraction alloc] initWithDelegate:nil].delegate == nil && [UIImageView new].accessibilityIdentifier == nil && !((UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject).sizeRestrictions);
}
@interface Paged : UIPrintPageRenderer { @public NSMutableArray *seen; } @end
@implementation Paged
- (void)drawHeaderForPageAtIndex:(NSInteger)i inRect:(CGRect)r { [seen addObject:[NSString stringWithFormat:@"h%ld %g", (long)i, r.size.height]]; }
- (void)drawFooterForPageAtIndex:(NSInteger)i inRect:(CGRect)r { [seen addObject:[NSString stringWithFormat:@"f%ld %g", (long)i, r.origin.y]]; }
@end
static CGFloat Ink(UIImage *i, CGRect r) {  // the share of dark pixels
  size_t w = CGImageGetWidth(i.CGImage), h = CGImageGetHeight(i.CGImage), n = 0, all = 0;
  NSMutableData *d = [NSMutableData dataWithLength:w * h * 4];
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(d.mutableBytes, w, h, 8, w * 4, s, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(c, CGRectMake(0, 0, w, h), i.CGImage);
  CGContextRelease(c); CGColorSpaceRelease(s);
  const uint8_t *b = d.bytes;
  for (size_t y = (size_t)r.origin.y; y < (size_t)CGRectGetMaxY(r); y++) for (size_t x = (size_t)r.origin.x; x < (size_t)CGRectGetMaxX(r); x++, all++) { const uint8_t *q = b + (y * w + x) * 4; if (q[3] > 128 && q[0] + q[1] + q[2] < 380) n++; }
  return (CGFloat)n / all;
}
static UIImage *PrintedPage(UIPrintPageRenderer *p, NSInteger i) {
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new]; f.scale = 1;
  return [[[UIGraphicsImageRenderer alloc] initWithSize:p.paperRect.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.whiteColor setFill]; [c fillRect:p.paperRect]; [p drawPageAtIndex:i inRect:p.printableRect]; }];
}
static void TestPrinting(void) {
  NSMutableString *html = [NSMutableString stringWithString:@"<h1>Bill</h1>"];
  for (int i = 1; i <= 120; i++) [html appendFormat:@"<p>Line %d</p>", i];
  UIMarkupTextPrintFormatter *m = [[UIMarkupTextPrintFormatter alloc] initWithMarkupText:html];
  CHECK(m.pageCount == 0 && CGRectIsEmpty([m rectForPageAtIndex:0]));
  Paged *p = [Paged new]; p->seen = [NSMutableArray new];
  [p addPrintFormatter:m startingAtPageAtIndex:0];
  CHECK(m.printPageRenderer == p && p.numberOfPages == 0);
  [p setValue:[NSValue valueWithCGRect:CGRectMake(0, 0, 595, 842)] forKey:@"paperRect"];
  [p setValue:[NSValue valueWithCGRect:CGRectMake(20, 20, 555, 802)] forKey:@"printableRect"];
  NSInteger n = p.numberOfPages;
  CHECK(n >= 3 && n <= 6, "%ld pages", (long)n);
  CGFloat full = [m rectForPageAtIndex:0].size.height, last = [m rectForPageAtIndex:n - 1].size.height;
  CHECK(full == 802 && last > 0 && last < 802 && CGRectIsEmpty([m rectForPageAtIndex:n]));
  UIImage *one = PrintedPage(p, 0), *end = PrintedPage(p, n - 1), *past = PrintedPage(p, n);
  CHECK(Ink(one, CGRectMake(20, 20, 200, 60)) > 0.01 && Ink(one, CGRectMake(0, 0, 595, 19)) == 0 && Ink(one, CGRectMake(20, 740, 100, 80)) > 0.005);
  CHECK(Ink(end, CGRectMake(20, 20, 100, last)) > 0.005 && Ink(past, CGRectMake(0, 0, 595, 842)) == 0 && !p->seen.count);
  p.headerHeight = 40; p.footerHeight = 30;
  m.contentInsets = UIEdgeInsetsMake(100, 10, 0, 10);
  CHECK(CGRectEqualToRect([m rectForPageAtIndex:0], CGRectMake(30, 160, 535, 632)) && CGRectEqualToRect([m rectForPageAtIndex:1], CGRectMake(30, 60, 535, 732)));
  PrintedPage(p, 1);
  CHECK([p->seen isEqual:(@[ @"h1 40", @"f1 792" ])], "%@", p->seen);
  UISimpleTextPrintFormatter *t = [[UISimpleTextPrintFormatter alloc] initWithText:@"After"];
  [p addPrintFormatter:t startingAtPageAtIndex:p.numberOfPages];
  CHECK(t.pageCount == 1 && p.numberOfPages == t.startPage + 1 && [[p printFormattersForPageAtIndex:t.startPage] isEqual:@[ t ]]);
  [t removeFromPrintPageRenderer];
  CHECK(!t.printPageRenderer && p.printFormatters.count == 1);

  // A tall view is cut into pages, and made smaller to fit the width.
  UIView *tall = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 1110, 2000)], *mark = [[UIView alloc] initWithFrame:CGRectMake(0, 1900, 1110, 100)];
  tall.backgroundColor = UIColor.whiteColor; mark.backgroundColor = UIColor.blackColor; [tall addSubview:mark];
  Paged *q = [Paged new];
  [q setValue:[NSValue valueWithCGRect:CGRectMake(0, 0, 595, 842)] forKey:@"paperRect"];
  [q setValue:[NSValue valueWithCGRect:CGRectMake(20, 20, 555, 802)] forKey:@"printableRect"];
  UIViewPrintFormatter *v = tall.viewPrintFormatter;
  [q addPrintFormatter:v startingAtPageAtIndex:0];
  CHECK(v.view == tall && q.numberOfPages == 2);
  UIImage *two = PrintedPage(q, 1);  // 950 to 1000 of 1000, less the first 802
  CHECK(Ink(two, CGRectMake(30, 172, 500, 40)) > 0.99 && Ink(two, CGRectMake(30, 20, 500, 140)) == 0 && Ink(two, CGRectMake(30, 222, 500, 40)) == 0);
  CHECK([UIPrintInfo printInfoWithDictionary:(@{@"jobName" : @"J", @"orientation" : @1})].orientation == UIPrintInfoOrientationLandscape);
  // The panel, and the file that Print writes
  UIPrintInteractionController *c = [UIPrintInteractionController new];
  UIWindow *before = UIApplication.sharedApplication.keyWindow, *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  NSString *folder = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
  setenv("SIM_PRINTER", folder.UTF8String, 1);
  __block int yes = 0, no = 0;
  UIPrintInteractionCompletionHandler done = ^(UIPrintInteractionController *x, BOOL ok, NSError *e) { if (ok && !e) yes++; else no++; };
  CHECK(UIPrintInteractionController.printingAvailable && ![c presentAnimated:NO completionHandler:nil]);  // nothing to print
  c.printInfo = [UIPrintInfo printInfoWithDictionary:(@{@"jobName" : @"Two/pages"})];
  c.printPageRenderer = q;
  for (int i = 0; i < 3; i++) {  // Cancel, then Print twice
    CHECK([c presentAnimated:NO completionHandler:done]);
    UINavigationController *n = (id)w.rootViewController.presentedViewController;
    CHECK([n isKindOfClass:UINavigationController.class]);
    UINavigationItem *bar = n.topViewController.navigationItem;
    UIBarButtonItem *b = i ? bar.rightBarButtonItem : bar.leftBarButtonItem;
    [UIApplication.sharedApplication sendAction:b.action to:b.target from:b forEvent:nil];
    for (int k = 0; k < 90; k++) SIMHostAdvance(1 / 60.0);
    CHECK(!w.rootViewController.presentedViewController, "%d", i);
  }
  CHECK(yes == 2 && no == 1, "%d %d", yes, no);
  NSData *file = [NSData dataWithContentsOfFile:[folder stringByAppendingPathComponent:@"Two-pages.pdf"]];
  CHECK(file.length > 500 && !memcmp(file.bytes, "%PDF", 4) && [NSFileManager.defaultManager fileExistsAtPath:[folder stringByAppendingPathComponent:@"Two-pages 2.pdf"]]);
  CHECK([UIPrintInteractionController canPrintData:file] && ![UIPrintInteractionController canPrintData:[@"text" dataUsingEncoding:NSUTF8StringEncoding]]);
  unsetenv("SIM_PRINTER");
  w.hidden = YES;
  [before makeKeyWindow];
}
static void TestDocuments(void) {
  NSURL *u = [NSURL fileURLWithPath:[Scratch() stringByAppendingPathComponent:@"simnote.txt"]];
  [NSFileManager.defaultManager removeItemAtPath:u.path error:NULL];
  Notes *d = [[Notes alloc] initWithFileURL:u];
  CHECK(d.documentState == UIDocumentStateClosed && [d.localizedName isEqualToString:@"simnote"] && [d.fileType isEqualToString:@"public.plain-text"]);
  BOOL opened = Finishes(^(void (^done)(BOOL)) { [d openWithCompletionHandler:done]; });
  CHECK(!opened && d->errors == 1);
  d->text = @"one";
  BOOL made = Finishes(^(void (^done)(BOOL)) { [d saveToURL:u forSaveOperation:UIDocumentSaveForCreating completionHandler:done]; });
  CHECK(made && d.documentState == UIDocumentStateNormal);
  [d change:@"two"];
  SIMHostAdvance(0.05);
  if (d.undoManager.groupingLevel) [d.undoManager endUndoGrouping];
  CHECK(d.hasUnsavedChanges);
  BOOL closed = Finishes(^(void (^done)(BOOL)) { [d closeWithCompletionHandler:done]; });
  CHECK(closed && !d.hasUnsavedChanges && d.documentState == UIDocumentStateClosed);
  Notes *n = [[Notes alloc] initWithFileURL:u];
  opened = Finishes(^(void (^done)(BOOL)) { [n openWithCompletionHandler:done]; });
  CHECK(opened && [n->text isEqualToString:@"two"] && n.fileModificationDate);

  // What counts as unsaved: any state but the one in the file
  [n updateChangeCount:UIDocumentChangeDone];
  id first = [n changeCountTokenForSaveOperation:UIDocumentSaveForOverwriting], again = [n changeCountTokenForSaveOperation:UIDocumentSaveForOverwriting];
  [n updateChangeCountWithToken:first forSaveOperation:UIDocumentSaveForOverwriting];
  [n updateChangeCountWithToken:again forSaveOperation:UIDocumentSaveForOverwriting];
  CHECK(!n.hasUnsavedChanges);
  [n updateChangeCount:UIDocumentChangeDone];
  CHECK(n.hasUnsavedChanges);
  [n updateChangeCount:UIDocumentChangeCleared];
  [n updateChangeCount:UIDocumentChangeUndone];
  CHECK(n.hasUnsavedChanges);
  [n updateChangeCount:UIDocumentChangeRedone];
  CHECK(!n.hasUnsavedChanges);
  [n updateChangeCount:UIDocumentChangeUndone];
  [n updateChangeCount:UIDocumentChangeDone];  // another change in place of the saved one
  CHECK(n.hasUnsavedChanges);
  [n updateChangeCount:UIDocumentChangeCleared];

  // Keys, and undo in texts
  UIWindow *w = FreshRoot().window;
  KeyPage *p = [KeyPage new];
  p->log = [NSMutableArray new];
  [w.undoManager removeAllActions];  // of texts in the tests before
  w.rootViewController = p;
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(20, 100, 300, 100)];
  [p.view addSubview:t];
  SIMHostAdvance(0.1);
  SIMHostKey(@"shift+a"); SIMHostKey(@"cmd+s"); SIMHostType(@"j"); SIMHostKey(@"up");
  CHECK([[p->log componentsJoinedByString:@" "] isEqualToString:([NSString stringWithFormat:@"4A up save save 82%@ up", UIKeyInputUpArrow])]);
  [t becomeFirstResponder];
  SIMHostType(@"One two");
  SIMHostAdvance(0.05);
  SIMHostKey(@"delete"); SIMHostAdvance(0.05); SIMHostKey(@"delete");
  CHECK([t.text isEqualToString:@"One t"] && t.undoManager == w.undoManager);
  SIMHostKey(@"cmd+z");
  CHECK([t.text isEqualToString:@"One tw"]);
  SIMHostKey(@"cmd+z"); SIMHostKey(@"cmd+z");
  CHECK(t.text.length == 0 && !w.undoManager.canUndo);
  SIMHostKey(@"cmd+shift+z");
  CHECK([t.text isEqualToString:@"One two"]);
  // Typing on after a save is a step of its own.
  SIMHostType(@"a"); SIMHostAdvance(0.05);
  [n updateChangeCount:UIDocumentChangeCleared];
  SIMHostType(@"b"); SIMHostAdvance(0.05);
  SIMHostKey(@"cmd+z");
  CHECK([t.text isEqualToString:@"One twoa"], "%@", t.text);
  t.text = @"New";
  CHECK(!w.undoManager.canUndo && !w.undoManager.canRedo);
  SIMHostAdvance(0.05);
  SIMHostKey(@"cmd+a"); SIMHostType(@"x");
  CHECK([t.text isEqualToString:@"X"]);
  SIMHostKey(@"cmd+z");
  CHECK([t.text isEqualToString:@"New"]);
  [t resignFirstResponder];
}
@interface MenuButton : UIButton @property(nonatomic) int shown, ended; @end
@implementation MenuButton
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { [super contextMenuInteraction:i willDisplayMenuForConfiguration:c animator:a]; _shown++; }
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { [a addCompletion:^{ self.ended++; }]; }
@end
@interface MenuControl : UIControl @end
@implementation MenuControl
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  UIContextMenuConfiguration *c = [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *s) {
    __block id from = nil; UIAction *asked = [UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *a) { from = a.sender; }];
    [asked performWithSender:@"me" target:nil]; CHECK([from isEqual:@"me"]);
    NSMutableArray *heard = NSMutableArray.new; [[UICommand commandWithTitle:@"" image:nil action:@selector(addObject:) propertyList:nil] performWithSender:@"you" target:heard]; CHECK([heard isEqual:@[ @"you" ]]);
    UIAction *one = [UIAction actionWithTitle:@"One" image:nil identifier:nil handler:^(UIAction *a) {}], *two = [UIAction actionWithTitle:@"Two" image:nil identifier:nil handler:^(UIAction *a) {}];
    one.accessibilityIdentifier = @"first-row";
    return [UIMenu menuWithTitle:@"" children:@[ one, two ]];
  }];
  c.preferredMenuElementOrder = UIContextMenuConfigurationElementOrderPriority;
  return c;
}
@end
static void TestControlMenus(void) {
  UIView *root = FreshRoot();
  MenuButton *b = [MenuButton buttonWithType:UIButtonTypeSystem];
  [b setTitle:@"Open" forState:UIControlStateNormal];
  b.frame = CGRectMake(50, 200, 100, 44);
  [root addSubview:b];
  CHECK(!b.contextMenuInteraction && !b.contextMenuInteractionEnabled);
  UINavigationBar *bar = [UINavigationBar new];
  UINavigationItem *item = [[UINavigationItem alloc] initWithTitle:@"Title"];
  item.prompt = @"Above";
  CHECK(bar.intrinsicContentSize.height == 44);
  bar.items = @[ item ];
  CHECK(bar.intrinsicContentSize.height == 78 && [bar sizeThatFits:CGSizeMake(300, 0)].height == 78);
  b.menu = [UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"Pick" image:nil identifier:nil handler:^(UIAction *a) {}] ]];
  CHECK(b.contextMenuInteraction.view == b);
  b.showsMenuAsPrimaryAction = YES;
  CHECK(b.contextMenuInteractionEnabled && b.contextMenuInteraction);
  SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(100, 222)); SIMHostAdvance(0.6);
  CHECK(b.shown == 1 && b.ended == 0 && SIMHostFindElement(@"Pick"));
  [b.contextMenuInteraction dismissMenu]; SIMHostAdvance(0.8);
  CHECK(b.shown == 1 && b.ended == 1 && !SIMHostFindElement(@"Pick"), "%d %d", b.shown, b.ended);
  b.contextMenuInteractionEnabled = NO;
  SIMHostTap(CGPointMake(100, 222)); SIMHostAdvance(0.6);
  CHECK(b.shown == 1 && !b.contextMenuInteraction);
  MenuControl *c = [[MenuControl alloc] initWithFrame:CGRectMake(50, 700, 200, 50)];
  c.backgroundColor = UIColor.systemGreenColor;
  [root addSubview:c];
  c.contextMenuInteractionEnabled = YES;
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, 720)); SIMHostAdvance(0.9);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(100, 720)); SIMHostAdvance(0.6);
  CHECK(SIMHostFindElement(@"first-row") && Center(@"One").y > Center(@"Two").y);
  [c.contextMenuInteraction dismissMenu]; SIMHostAdvance(0.6);
  __block int dark = 0, bright = 0;
  UIWindowScene *scene = gWindow.windowScene;
  id r = [scene registerForTraitChanges:@[ UITraitUserInterfaceStyle.class ] withHandler:^(id s, UITraitCollection *old) { dark += old.userInterfaceStyle == UIUserInterfaceStyleLight && s == scene; }];
  SIMHostSetDarkMode(YES); SIMHostSetDarkMode(NO);
  [scene unregisterForTraitChanges:r];
  SIMHostSetDarkMode(YES); SIMHostSetDarkMode(NO);
  CHECK(dark == 1, "%d", dark);
  CHECK([scene conformsToProtocol:@protocol(UITraitEnvironment)] && [UIScreen.mainScreen conformsToProtocol:@protocol(UITraitEnvironment)]);
  // One look for the whole app, from its Info.plist
  __block NSString *look = @"Dark", *phone = nil, *pad = nil;
  Method info = class_getInstanceMethod(NSBundle.class, @selector(objectForInfoDictionaryKey:));
  IMP before = method_setImplementation(info, imp_implementationWithBlock(^id(NSBundle *b, NSString *key) { return [key isEqual:@"UIUserInterfaceStyle"] ? look : [key isEqual:@"UIUserInterfaceStyle~iphone"] ? phone : [key isEqual:@"UIUserInterfaceStyle~ipad"] ? pad : nil; }));
  SIMHostSetDarkMode(NO);
  CHECK(gWindow.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark && UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  look = @"Light"; SIMHostSetDarkMode(YES);
  CHECK(gWindow.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight);
  // A key for iPhones goes before the plain one, and one for iPads says nothing here.
  phone = @"Dark"; SIMHostSetDarkMode(NO);
  CHECK(gWindow.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  phone = nil; pad = @"Dark"; SIMHostSetDarkMode(YES);
  CHECK(gWindow.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight);
  pad = nil;
  look = @"Automatic"; SIMHostSetDarkMode(YES);
  CHECK(gWindow.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
  method_setImplementation(info, before);
  SIMHostSetDarkMode(NO);
  id o = [NSNotificationCenter.defaultCenter addObserverForName:UIScreenBrightnessDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) { bright++; }];
  CGFloat was = UIScreen.mainScreen.brightness;
  UIScreen.mainScreen.brightness = 0.9; UIScreen.mainScreen.brightness = 0.9; UIScreen.mainScreen.brightness = was;
  [NSNotificationCenter.defaultCenter removeObserver:o];
  CHECK(bright == 2, "%d", bright);
}

// Previews registered the older way open when held.
@interface PeekPage : UIViewController @property(nonatomic, copy) void (^picked)(void); @end
@implementation PeekPage
- (NSArray<id<UIPreviewActionItem>> *)previewActionItems {
  void (^p)(void) = _picked;
  return @[ [UIPreviewAction actionWithTitle:@"Keep" style:UIPreviewActionStyleDefault handler:^(UIPreviewAction *a, UIViewController *v) { p(); }],
            [UIPreviewActionGroup actionGroupWithTitle:@"More" style:UIPreviewActionStyleDefault actions:@[]] ];
}
@end
@interface PeekSource : NSObject <UIViewControllerPreviewingDelegate> @property(nonatomic) int kept, opened; @property(nonatomic) CGRect part;
@end
@implementation PeekSource
- (UIViewController *)previewingContext:(id<UIViewControllerPreviewing>)c viewControllerForLocation:(CGPoint)p {
  if (p.y > 50) return nil;
  if (self.part.size.width) c.sourceRect = self.part;
  PeekPage *v = [PeekPage new];
  v.view.backgroundColor = UIColor.systemYellowColor;
  v.preferredContentSize = CGSizeMake(300, 200);
  v.picked = ^{ self.kept++; };
  return v;
}
- (void)previewingContext:(id<UIViewControllerPreviewing>)c commitViewController:(UIViewController *)v { if ([v isKindOfClass:[PeekPage class]]) _opened++; }
@end
static void TestPeeking(NSString *dir) {
  UIView *root = FreshRoot();
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(50, 500, 200, 100)];
  v.backgroundColor = UIColor.systemGreenColor;
  [root addSubview:v];
  PeekSource *s = [PeekSource new];
  UIViewController *c = [UIViewController new];
  id<UIViewControllerPreviewing> p = [c registerForPreviewingWithDelegate:s sourceView:v];
  void (^hold)(CGFloat) = ^(CGFloat y) {
    SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, y)); SIMHostAdvance(0.9);
    SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(100, y)); SIMHostAdvance(0.6);
  };
  hold(520);
  WriteOutput(dir, @"peek");
  CHECK(SIMHostFindElement(@"Keep") != nil);
  if (SIMHostFindElement(@"Keep")) SIMHostTap(Center(@"Keep"));
  SIMHostAdvance(0.8);
  CHECK(s.kept == 1);
  hold(520);
  SIMHostTap(CGPointMake(160, 560)); SIMHostAdvance(1);
  CHECK(s.opened == 1, "%d", s.opened);
  hold(580);
  CHECK(!SIMHostFindElement(@"Keep"));
  [c unregisterForPreviewingWithContext:p];
  hold(520);
  CHECK(!SIMHostFindElement(@"Keep"));
  // One row of a larger view is lifted, not all of it.
  UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, 20, 200, 30)];
  row.backgroundColor = UIColor.redColor;
  [v addSubview:row];
  s.part = row.frame;
  p = [c registerForPreviewingWithDelegate:s sourceView:v];
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, 530)); SIMHostAdvance(0.4);
  CHECK(v.transform.a == 1 && row.transform.a > 1, "%g %g", v.transform.a, row.transform.a);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(100, 530)); SIMHostAdvance(0.6);
  [c unregisterForPreviewingWithContext:p];
  __block int errors = 0;
  [UIApplication.sharedApplication activateSceneSessionForRequest:[UISceneSessionActivationRequest request] errorHandler:^(NSError *e) { errors++; }];
  SIMHostAdvance(0.1);
  CHECK(errors == 1);
}

// A page whose title opens a menu, and is renamed in place.
@interface TitlePage : UIViewController <UINavigationItemRenameDelegate>
@property(nonatomic) NSMutableArray *log;
@end
@implementation TitlePage
- (void)navigationItem:(UINavigationItem *)i didEndRenamingWithTitle:(NSString *)t { [_log addObject:t]; }
- (BOOL)navigationItem:(UINavigationItem *)i shouldEndRenamingWithTitle:(NSString *)t { return t.length > 0; }
- (NSString *)navigationItem:(UINavigationItem *)i willBeginRenamingWithSuggestedTitle:(NSString *)t selectedRange:(inout NSRange *)r { *r = NSMakeRange(0, 4); return t; }
- (void)duplicate:(id)sender { [_log addObject:@"duplicate"]; }
@end
static void TestTitleMenu(NSString *dir) {
  FreshRoot();
  UIViewController *was = gWindow.rootViewController;
  TitlePage *p = [TitlePage new];
  p.log = [NSMutableArray new];
  p.view.backgroundColor = UIColor.systemBackgroundColor;
  p.title = @"Trip notes";
  p.navigationItem.renameDelegate = p;
  p.navigationItem.titleMenuProvider = ^UIMenu *(NSArray<UIMenuElement *> *suggested) {
    return [UIMenu menuWithTitle:@"" children:[suggested arrayByAddingObject:[UIAction actionWithTitle:@"Archive" image:nil identifier:nil handler:^(UIAction *a) { [p.log addObject:@"archive"]; }]]];
  };
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:p];
  gWindow.rootViewController = n;
  SIMHostAdvance(0.1);
  CGPoint title = CGPointMake(gWindow.bounds.size.width / 2, CGRectGetMidY([n.navigationBar convertRect:n.navigationBar.bounds toView:nil]));
  SIMHostTap(title); SIMHostAdvance(0.6);
  WriteOutput(dir, @"title-menu");
  CHECK(SIMHostFindElement(@"Rename") && SIMHostFindElement(@"Duplicate") && SIMHostFindElement(@"Archive") && !SIMHostFindElement(@"Print"));
  SIMHostTap(Center(@"Duplicate")); SIMHostAdvance(0.6);
  CHECK([p.log.lastObject isEqual:@"duplicate"]);
  SIMHostTap(title); SIMHostAdvance(0.6);
  SIMHostTap(Center(@"Rename")); SIMHostAdvance(0.6);
  WriteOutput(dir, @"title-rename");
  SIMHostType(@"Road"); SIMHostAdvance(0.1);
  SIMHostKey(@"return"); SIMHostAdvance(0.6);
  CHECK([p.navigationItem.title isEqual:@"Road notes"], "%@", p.navigationItem.title);
  CHECK([p.log.lastObject isEqual:@"Road notes"]);
  n.navigationBar.prefersLargeTitles = YES;
  p.navigationItem.documentProperties = [[UIDocumentProperties alloc] initWithURL:[NSURL fileURLWithPath:@"/tmp/Road.txt"]];
  SIMHostAdvance(0.3);
  WriteOutput(dir, @"title-large");
  SIMHostTap(CGPointMake(60, CGRectGetMaxY([n.navigationBar convertRect:n.navigationBar.bounds toView:nil]) - 25)); SIMHostAdvance(0.6);
  WriteOutput(dir, @"title-document");
  CHECK(SIMHostFindElement(@"Archive") != nil);
  SIMHostTap(Center(@"Archive")); SIMHostAdvance(0.6);
  CHECK([p.log.lastObject isEqual:@"archive"]);
  gWindow.rootViewController = was;
  SIMHostAdvance(0.1);
}

static void TestTicksAndBadges(NSString *dir) {
  UIView *root = FreshRoot();
  UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(40, 200, 300, 33)];
  UISliderTrackConfiguration *c = [UISliderTrackConfiguration configurationWithNumberOfTicks:5];
  c.allowsTickValuesOnly = YES; c.neutralValue = 0.5; c.maximumEnabledValue = 0.8;
  s.trackConfiguration = c;
  s.value = 0.5;
  [root addSubview:s];
  UISlider *named = [[UISlider alloc] initWithFrame:CGRectMake(40, 280, 300, 33)];
  named.trackConfiguration = [UISliderTrackConfiguration configurationWithTicks:@[ [UISliderTick tickWithPosition:0 title:@"Slow" image:nil], [UISliderTick tickWithPosition:1 title:@"Fast" image:nil] ]];
  named.sliderStyle = UISliderStyleThumbless;
  named.value = 0.3;
  [root addSubview:named];
  UINavigationBar *bar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 60, 393, 44)];
  UINavigationItem *item = [[UINavigationItem alloc] initWithTitle:@"Badges"];
  UIBarButtonItem *a = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"bell"] style:UIBarButtonItemStylePlain target:nil action:nil];
  UIBarButtonItem *b = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"tray"] style:UIBarButtonItemStylePlain target:nil action:nil];
  item.rightBarButtonItems = @[ a, b ];
  bar.items = @[ item ];
  [root addSubview:bar];
  SIMHostAdvance(0.1);
  a.badge = [UIBarButtonItemBadge badgeWithCount:12];
  b.badge = [UIBarButtonItemBadge indicatorBadge];
  SIMHostAdvance(0.1);
  WriteOutput(dir, @"ticks-badges");
  SIMHostSwipe(CGPointMake(190, 216), CGPointMake(255, 216), 0.3);
  NEAR(s.value, 0.75, 0.001);
  SIMHostSwipe(CGPointMake(259, 216), CGPointMake(380, 216), 0.3);
  NEAR(s.value, 0.75, 0.001);
  SIMHostSwipe(CGPointMake(259, 216), CGPointMake(200, 216), 0.3);
  NEAR(s.value, 0.5, 0.001);
  SIMHostSwipe(CGPointMake(100, 296), CGPointMake(160, 296), 0.3);
  CHECK(named.value > 0.45 && named.value < 0.6);
}
@interface TileView : UIView { @public int drawn; CGFloat scale; CGRect last; }
@end
@implementation TileView
+ (Class)layerClass { return [CATiledLayer class]; }
- (void)drawRect:(CGRect)r {
  drawn++; last = r; scale = CGContextGetCTM(UIGraphicsGetCurrentContext()).a;
  [[UIColor colorWithHue:fmod((r.origin.x + 3 * r.origin.y) / 900, 1) saturation:0.4 brightness:0.95 alpha:1] setFill];
  UIRectFill(r);
  [[NSString stringWithFormat:@"%g,%g", r.origin.x, r.origin.y] drawAtPoint:CGPointMake(r.origin.x + 4, r.origin.y + 4) withAttributes:@{NSFontAttributeName : [UIFont systemFontOfSize:12]}];
}
@end
@interface Zoomed : NSObject <UIScrollViewDelegate> { @public UIView *page; }
@end
@implementation Zoomed
- (UIView *)viewForZoomingInScrollView:(UIScrollView *)s { return page; }
@end
@interface TestBubble : UIPopoverBackgroundView
@end
@implementation TestBubble { UIPopoverArrowDirection _way; CGFloat _off; }
+ (CGFloat)arrowBase { return 30; }
+ (CGFloat)arrowHeight { return 20; }
+ (UIEdgeInsets)contentViewInsets { return UIEdgeInsetsMake(5, 6, 7, 8); }
- (UIPopoverArrowDirection)arrowDirection { return _way; }
- (void)setArrowDirection:(UIPopoverArrowDirection)d { _way = d; }
- (CGFloat)arrowOffset { return _off; }
- (void)setArrowOffset:(CGFloat)o { _off = o; }
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) self.backgroundColor = UIColor.orangeColor; return self; }
@end
@interface TestBubbleHost : UIViewController <UIPopoverPresentationControllerDelegate>
@end
@implementation TestBubbleHost
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)c { return UIModalPresentationNone; }
@end
static void TestPromptAndBubble(NSString *dir) {
  UIWindow *w = UIApplication.sharedApplication.keyWindow;
  UIViewController *was = w.rootViewController;
  TestBubbleHost *page = [TestBubbleHost new];
  page.view.backgroundColor = UIColor.whiteColor;
  page.title = @"Inbox";
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  w.rootViewController = n;
  SIMHostAdvance(0.2);
  CGFloat plain = n.navigationBar.bounds.size.height, safe = page.view.safeAreaInsets.top;
  page.navigationItem.prompt = @"Choose a message to forward";
  SIMHostAdvance(0.2);
  CHECK(n.navigationBar.bounds.size.height == plain + 34);  // 78 for 44 on iOS 18.0
  CHECK(fabs(page.view.safeAreaInsets.top - safe - 34) < 0.01);
  NSDictionary *line = SIMHostFindElement(@"Choose a message to forward");
  CHECK(line != nil);
  CHECK(Center(@"Choose a message to forward").y < Center(@"Inbox").y);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"prompt.png"]);
  page.navigationItem.prompt = nil;
  SIMHostAdvance(0.2);
  CHECK(n.navigationBar.bounds.size.height == plain);
  CHECK(SIMHostFindElement(@"Choose a message to forward") == nil);

  UIViewController *inside = [UIViewController new];
  inside.view.backgroundColor = UIColor.cyanColor;
  inside.preferredContentSize = CGSizeMake(200, 100);
  inside.modalPresentationStyle = UIModalPresentationPopover;
  UIPopoverPresentationController *p = inside.popoverPresentationController;
  p.delegate = page; p.sourceView = page.view; p.sourceRect = CGRectMake(40, 300, 40, 40);
  p.permittedArrowDirections = UIPopoverArrowDirectionUp;
  p.popoverBackgroundViewClass = TestBubble.class;
  [page presentViewController:inside animated:YES completion:nil];
  SIMHostAdvance(0.6);
  TestBubble *b = nil;
  for (UIView *v in inside.view.superview.subviews) if ([v isKindOfClass:TestBubble.class]) b = (id)v;
  CHECK(b != nil);
  CHECK(b.arrowDirection == UIPopoverArrowDirectionUp);
  CGRect all = [b convertRect:b.bounds toView:nil], in = [inside.view convertRect:inside.view.bounds toView:nil];
  CHECK(CGSizeEqualToSize(in.size, CGSizeMake(200, 100)));
  CHECK(in.origin.x == all.origin.x + 6 && in.origin.y == all.origin.y + 25);
  CHECK(all.size.width == 214 && all.size.height == 132);
  CHECK(fabs(CGRectGetMidX(all) + b.arrowOffset - 60) < 1);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"own-bubble.png"]);
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.3);
  w.rootViewController = was;
  SIMHostAdvance(0.1);
}
extern UIWindow *SIMBannerWindow(void);
extern void SIMShowBanner(NSString *identifier, NSString *title, NSString *subtitle, NSString *body, NSDictionary *details, void (^answer)(NSString *identifier, NSString *action, NSString *text));
static void TestBanners(NSString *dir) {
  UIView *root = FreshRoot();
  root.backgroundColor = UIColor.systemTealColor;
  __block NSString *tapped = nil;
  void (^answer)(NSString *, NSString *, NSString *) = ^(NSString *i, NSString *action, NSString *text) { tapped = action ? [NSString stringWithFormat:@"%@ %@ %@", i, action, text] : i; };
  UIWindow *key = UIApplication.sharedApplication.keyWindow;
  NSUInteger windows = UIApplication.sharedApplication.windows.count;
  SIMShowBanner(@"a", @"Tea is ready", @"", @"It has been steeping for four minutes, so it is time to take the leaves out.", nil, answer);
  SIMHostAdvance(1);
  NSDictionary *e = SIMHostFindElement(@"NotificationShortLookView");
  CHECK(e != nil);
  CGRect f = CGRectMake([e[@"frame"][0] doubleValue], [e[@"frame"][1] doubleValue], [e[@"frame"][2] doubleValue], [e[@"frame"][3] doubleValue]);
  CHECK(CGRectGetMinX(f) >= 8 && CGRectGetMinY(f) >= 20 && f.size.height > 70);
  CHECK([e[@"label"] rangeOfString:@"Tea is ready"].length > 0);
  CHECK(UIApplication.sharedApplication.keyWindow == key);
  CHECK(UIApplication.sharedApplication.windows.count == windows);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"banner.png"]);
  // Below the banner the app still gets its touches; a tap on the banner answers and takes it away.
  __block int taps = 0;
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem primaryAction:[UIAction actionWithTitle:@"Under" image:nil identifier:nil handler:^(UIAction *a) { taps++; }]];
  b.frame = CGRectMake(100, 400, 120, 44);
  [root addSubview:b];
  SIMHostAdvance(0.1);
  SIMHostTap(CGPointMake(160, 422));
  CHECK(taps == 1);
  CHECK(tapped == nil);
  SIMHostTap(CGPointMake(CGRectGetMidX(f), CGRectGetMidY(f)));
  CHECK([tapped isEqual:@"a"]);
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"NotificationShortLookView") == nil);
  // One leaves by itself, and one leaves when it is swiped up.
  SIMShowBanner(@"b", @"", @"Kitchen", @"Done", nil, answer);
  SIMHostAdvance(5);
  CHECK(SIMHostFindElement(@"NotificationShortLookView") != nil);
  SIMHostAdvance(2);
  CHECK(SIMHostFindElement(@"NotificationShortLookView") == nil);
  SIMShowBanner(@"c", @"Swipe me", @"", @"Up", nil, answer);
  SIMHostAdvance(1);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(196, 90));
  for (int i = 1; i <= 6; i++) { SIMHostAdvance(1 / 60.0); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(196, 90 - 10 * i)); }
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(196, 30));
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"NotificationShortLookView") == nil);
  CHECK([tapped isEqual:@"a"]);

  // With a picture and actions: a hold opens it.
  NSString *file = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"banner-%d.png", getpid()]];
  UIImage *tea = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 150)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.systemOrangeColor setFill]; [c fillRect:CGRectMake(0, 0, 300, 150)]; }];
  [UIImagePNGRepresentation(tea) writeToFile:file atomically:YES];
  NSDictionary *more = @{ @"picture": file, @"actions": @[
    @{ @"id": @"snooze", @"title": @"One More Minute", @"icon": @"clock", @"systemIcon": @YES },
    @{ @"id": @"reply", @"title": @"Reply", @"textButton": @"Send", @"placeholder": @"Message" },
    @{ @"id": @"stop", @"title": @"Stop", @"destructive": @YES } ] };
  SIMShowBanner(@"d", @"Tea is ready", @"", @"Take the leaves out.", more, answer);
  SIMHostAdvance(1);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"banner-picture.png"]);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(196, 90));
  SIMHostAdvance(0.8);
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(196, 90));
  SIMHostAdvance(8);  // it doesn't leave while it is open
  CHECK(SIMHostFindElement(@"Stop") && SIMHostFindElement(@"Reply"));
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"banner-open.png"]);
  SIMHostTap(Center(@"One More Minute"));
  SIMHostAdvance(1);
  CHECK([tapped isEqual:@"d snooze (null)"], "%s", tapped.UTF8String);
  CHECK(!SIMHostFindElement(@"Stop"));
  // Pulling it down opens it too, and typing answers with the text.
  SIMShowBanner(@"e", @"Sam", @"", @"Tea?", more, answer);
  SIMHostAdvance(1);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(196, 90));
  for (int i = 1; i <= 15; i++) { SIMHostAdvance(1 / 60.0); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(196, 90 + 10 * i)); }
  SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(196, 240));
  SIMHostAdvance(1);
  SIMHostTap(Center(@"Reply"));
  SIMHostAdvance(1);
  CHECK(SIMBannerWindow().windowLevel < 10000);  // under the keyboard
  SIMHostType(@"yes");
  SIMHostTap(Center(@"Send"));
  SIMHostAdvance(1);
  CHECK([tapped hasPrefix:@"e reply "] && [tapped.lowercaseString hasSuffix:@"yes"], "%s", tapped.UTF8String);
  CHECK(!SIMHostFindElement(@"Stop") && !SIMHostFindElement(@"Send"));
  // A tap beside it closes it without an answer.
  SIMShowBanner(@"f", @"Sam", @"", @"Tea?", @{ @"actions": more[@"actions"] }, answer);
  SIMHostAdvance(1);
  SIMHostTouch(UITouchPhaseBegan, 0, CGPointMake(196, 90)); SIMHostAdvance(0.8); SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(196, 90));
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(196, 700));
  SIMHostAdvance(1);
  CHECK(!SIMHostFindElement(@"Stop") && !SIMHostFindElement(@"NotificationShortLookView") && [tapped hasPrefix:@"e "]);
  SIMHostTap(CGPointMake(160, 422));
  CHECK(taps == 2);
  [NSFileManager.defaultManager removeItemAtPath:file error:NULL];
}
extern void SIMShowQuestion(NSString *, NSString *, NSString *, NSString *, void (^)(BOOL));
static void TestQuestions(NSString *dir) {
  UIView *root = FreshRoot();
  root.backgroundColor = UIColor.whiteColor;
  UIApplication *app = UIApplication.sharedApplication;
  UIWindow *key = app.keyWindow;
  NSUInteger windows = app.windows.count;
  NSMutableString *log = [NSMutableString new];
  id a = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [log appendString:@"off "]; }];
  id b = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [log appendString:@"on "]; }];
  NSString *message = @"Notifications may include alerts, sounds, and icon badges. These can be configured in Settings.";
  SIMShowQuestion(@"“NoticesUIKit” Would Like to Send You Notifications", message, @"Don’t Allow", @"Allow", ^(BOOL yes) { [log appendFormat:@"first %d ", yes]; });
  SIMShowQuestion(@"Second", @"", @"No", @"Yes", ^(BOOL yes) { [log appendFormat:@"second %d ", yes]; });
  SIMHostAdvance(1);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"question.png"]);
  CHECK(app.keyWindow == key);
  CHECK(app.windows.count == windows);
  CHECK(app.applicationState == UIApplicationStateInactive);
  CHECK(SIMHostFindElement(@"Second") == nil);
  SIMHostTap(Center(@"Allow"));
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Second") != nil);
  SIMHostTap(Center(@"No"));
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Second") == nil);
  CHECK(app.applicationState == UIApplicationStateActive);
  CHECK([log isEqual:@"off first 1 on second 0 "]);
  [NSNotificationCenter.defaultCenter removeObserver:a];
  [NSNotificationCenter.defaultCenter removeObserver:b];
}
extern void SIMShowReview(void (^)(NSInteger));
static void TestReview(NSString *dir) {
  FreshRoot().backgroundColor = UIColor.whiteColor;
  UIApplication *app = UIApplication.sharedApplication;
  __block NSInteger stars = -1;
  SIMShowReview(^(NSInteger n) { stars = n; });
  SIMShowReview(^(NSInteger n) { stars = 9; });  // one is enough
  SIMHostAdvance(1);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"review.png"]);
  CHECK(app.applicationState == UIApplicationStateInactive);
  SIMHostTap(Center(@"Not Now"));
  SIMHostAdvance(1);
  CHECK(stars == 0);
  CHECK(app.applicationState == UIApplicationStateActive);
  SIMShowReview(^(NSInteger n) { stars = n; });
  SIMHostAdvance(1);
  SIMHostTap(Center(@"4 stars"));
  SIMHostAdvance(0.5);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"review-stars.png"]);
  CHECK(SIMHostFindElement(@"Not Now") == nil);
  SIMHostTap(Center(@"Submit"));
  SIMHostAdvance(0.5);
  CHECK(SIMHostFindElement(@"4 stars") == nil);
  SIMHostTap(Center(@"OK"));
  SIMHostAdvance(1);
  CHECK(stars == 4);
  // A question waits behind it.
  __block BOOL allowed = NO;
  SIMShowReview(^(NSInteger n) {});
  SIMShowQuestion(@"May I?", @"", @"No", @"Yes", ^(BOOL yes) { allowed = yes; });
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"May I?") == nil);
  SIMHostTap(Center(@"Not Now"));
  SIMHostAdvance(1);
  SIMHostTap(Center(@"Yes"));
  SIMHostAdvance(1);
  CHECK(allowed);
}
static int gLocal;
@interface LocalDelegate : NSObject <UIApplicationDelegate>
@end
@implementation LocalDelegate
- (void)application:(UIApplication *)a didReceiveLocalNotification:(UILocalNotification *)n { gLocal++; }
@end
static void TestTextExtras(void) {
  UIView *root = FreshRoot();
  UIColor *red = UIColor.redColor;
  for (int k = 0; k < 2; k++) {
    UIView<UITextInput> *t = k ? (id)[UITextView new] : (id)[UITextField new];
    t.frame = CGRectMake(20, 100, 300, 60);
    [root addSubview:t];
    [t becomeFirstResponder];
    [t insertText:@"ab"];
    NSAttributedString *mark = [[NSAttributedString alloc] initWithString:@"cde" attributes:@{ NSForegroundColorAttributeName : red }];
    [t setAttributedMarkedText:mark selectedRange:NSMakeRange(1, 0)];
    CHECK([[t textInRange:t.markedTextRange] isEqual:@"cde"]);
    NSDictionary *inside = [t textStylingAtPosition:[t positionFromPosition:t.beginningOfDocument offset:3] inDirection:UITextStorageDirectionForward];
    NSDictionary *before = [t textStylingAtPosition:[t positionFromPosition:t.beginningOfDocument offset:2] inDirection:UITextStorageDirectionBackward];
    CHECK([inside[NSForegroundColorAttributeName] isEqual:red]);
    CHECK(inside[NSFontAttributeName] != nil);
    CHECK(![before[NSForegroundColorAttributeName] isEqual:red]);
    CHECK(t.textInputView == t);
    [t unmarkText];
    if (!k) {
      UITextField *f = (UITextField *)t;
      f.typingAttributes = @{ NSForegroundColorAttributeName : red, NSFontAttributeName : f.font };
      [f insertText:@"Z"];
      NSUInteger z = [f.text rangeOfString:@"Z"].location;
      CHECK([[f.attributedText attribute:NSForegroundColorAttributeName atIndex:z effectiveRange:NULL] isEqual:red]);
      [f resignFirstResponder];
      CHECK(f.typingAttributes == nil);
    }
    [t removeFromSuperview];
  }
  // Attributes put right.
  NSTextAttachment *a = [NSTextAttachment new];
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:@"x\uFFFCy\nsecond" attributes:@{ NSAttachmentAttributeName : a }];
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.firstLineHeadIndent = 7;
  [s addAttribute:NSParagraphStyleAttributeName value:p range:NSMakeRange(0, 1)];
  [s fixAttributesInRange:NSMakeRange(0, s.length)];
  CHECK([s attribute:NSAttachmentAttributeName atIndex:0 effectiveRange:NULL] == nil);
  CHECK([s attribute:NSAttachmentAttributeName atIndex:1 effectiveRange:NULL] == a);
  CHECK([s attribute:NSAttachmentAttributeName atIndex:6 effectiveRange:NULL] == nil);
  CHECK([s attribute:NSParagraphStyleAttributeName atIndex:2 effectiveRange:NULL] != nil);
  CHECK([s attribute:NSParagraphStyleAttributeName atIndex:5 effectiveRange:NULL] == nil);
  // An attachment in an archive.
  NSTextAttachment *full = [[NSTextAttachment alloc] initWithData:[@"abc" dataUsingEncoding:NSUTF8StringEncoding] ofType:@"public.text"];
  full.bounds = CGRectMake(1, -2, 30, 40);
  full = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:full]];
  CHECK(full.contents.length == 3 && [full.fileType isEqual:@"public.text"] && CGRectEqualToRect(full.bounds, CGRectMake(1, -2, 30, 40)));
  // Styles in an archive: one that can be changed and one that can't.
  NSMutableParagraphStyle *kept = [NSMutableParagraphStyle new];
  kept.headIndent = 12; kept.alignment = NSTextAlignmentRight; kept.usesDefaultHyphenation = YES;
  kept.tabStops = @[ [[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentCenter location:50 options:@{}] ];
  kept.textLists = @[ [[NSTextList alloc] initWithMarkerFormat:NSTextListMarkerDisc options:0 startingItemNumber:3] ];
  for (NSParagraphStyle *p in @[ kept, [kept copy], [NSParagraphStyle defaultParagraphStyle] ]) {
    NSParagraphStyle *again = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:p]];
    CHECK([again isEqual:p] && [again class] == [p class]);
  }
  NSShadow *drop = [NSShadow new]; drop.shadowOffset = CGSizeMake(2, 3); drop.shadowBlurRadius = 4; drop.shadowColor = UIColor.redColor;
  drop = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:drop]];
  CHECK(drop.shadowOffset.height == 3 && drop.shadowBlurRadius == 4 && [drop.shadowColor isEqual:UIColor.redColor]);
  // Undo with a block.
  NSUndoManager *u = [NSUndoManager new];
  NSMutableArray *list = [@[ @"one" ] mutableCopy];
  [u registerUndoWithTarget:list handler:^(NSMutableArray *l) { [l removeAllObjects]; }];
  [u undo];
  CHECK(list.count == 0);
  // A gesture that hears of pencils only.
  __block int taps = 0;
  UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(20, 300, 100, 100)];
  UITapGestureRecognizer *g = [UITapGestureRecognizer new];
  [pad addGestureRecognizer:g];
  [root addSubview:pad];
  UIButton *under = [UIButton buttonWithType:UIButtonTypeSystem primaryAction:[UIAction actionWithHandler:^(UIAction *x) { taps++; }]];
  under.frame = pad.bounds;
  [pad addSubview:under];
  SIMHostAdvance(0.1);
  g.allowedTouchTypes = @[ @(UITouchTypePencil) ];
  SIMHostTap(CGPointMake(70, 350));
  CHECK(taps == 1);
  // The old notifications.
  UIApplication *app = UIApplication.sharedApplication;
  id<UIApplicationDelegate> was = app.delegate;
  LocalDelegate *d = [LocalDelegate new];
  app.delegate = d;
  UILocalNotification *n = [UILocalNotification new];
  n.alertBody = @"Tea";
  n.fireDate = [NSDate dateWithTimeIntervalSinceNow:3600];
  [app scheduleLocalNotification:n];
  CHECK(app.scheduledLocalNotifications.count == 1);
  CHECK([app.scheduledLocalNotifications[0] isEqual:n]);
  [app cancelLocalNotification:n];
  CHECK(app.scheduledLocalNotifications.count == 0);
  n.fireDate = [NSDate dateWithTimeIntervalSinceNow:0.05];
  [app scheduleLocalNotification:n];
  [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
  CHECK(gLocal == 1);
  CHECK(app.scheduledLocalNotifications.count == 0);
  app.delegate = was;
  CHECK([[UIMenu menuWithTitle:@"T" subtitle:@"S" image:nil identifier:nil options:0 children:@[]].subtitle isEqual:@"S"]);
}
static uint32_t PixelOf(CGImageRef i, size_t x, size_t y) {
  uint32_t v = 0;
  if (CGImageGetBitsPerComponent(i) != 8) {  // its own data has other numbers, so look at how it is drawn
    size_t w = CGImageGetWidth(i), h = CGImageGetHeight(i);
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(NULL, w, h, 8, w * 4, rgb, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(c, CGRectMake(0, 0, w, h), i);
    memcpy(&v, (const char *)CGBitmapContextGetData(c) + y * CGBitmapContextGetBytesPerRow(c) + x * 4, 4);
    CGContextRelease(c); CGColorSpaceRelease(rgb);
    return v;
  }
  NSData *d = CGDataProviderCopyNSData(CGImageGetDataProvider(i));
  memcpy(&v, (const char *)d.bytes + (y * CGImageGetWidth(i) + x) * 4, 4);
  return v;
}
static void TestCorners(void) {
  UIView *root = gWindow.rootViewController.view;
  UIView *card = Block(root, 100, 200, 100), *in = Block(card, 25, 25, 30);
  card.cornerConfiguration = [UICornerConfiguration configurationWithUniformRadius:[UICornerRadius fixedRadius:24]];
  in.cornerConfiguration = [UICornerConfiguration configurationWithUniformRadius:[UICornerRadius containerConcentricRadiusWithMinimum:4]];
  SIMHostAdvance(0.05);
  NEAR(card.layer.cornerRadius, 24, 0.01);
  NEAR([in effectiveRadiusForCorner:UIRectCornerTopLeft], 14, 0.01);
  NEAR([in effectiveRadiusForCorner:UIRectCornerBottomRight], 4, 0.01);
  CHECK(in.layer.maskedCorners == 15);
  in.center = CGPointMake(20, 20);  // 5 from both sides
  SIMHostAdvance(0.05);
  NEAR(in.layer.cornerRadius, 15, 0.01);  // 24 - 5, but no more than half its size
  // A plain view between the two moves, and takes it along.
  UIView *between = [[UIView alloc] initWithFrame:card.bounds];
  [card addSubview:between]; [between addSubview:in];
  in.center = CGPointMake(25, 25);
  SIMHostAdvance(0.05);
  NEAR(in.layer.cornerRadius, 14, 0.01);
  between.center = CGPointMake(56, 56);
  SIMHostAdvance(0.05);
  NEAR(in.layer.cornerRadius, 8, 0.01);
  in.cornerConfiguration = nil;
  CHECK(in.layer.cornerRadius == 0 && [in.cornerConfiguration isEqual:[UICornerConfiguration configurationWithUniformRadius:[UICornerRadius fixedRadius:0]]]);
  // Near the corner of the screen
  UIView *low = Block(root, 58, root.bounds.size.height - 58, 100);
  low.cornerConfiguration = [UICornerConfiguration configurationWithUniformRadius:[UICornerRadius containerConcentricRadius]];
  SIMHostAdvance(0.05);
  CGFloat near = [low effectiveRadiusForCorner:UIRectCornerBottomLeft];
  CHECK(near == (UIScreen.mainScreen.bounds.size.width == 402 ? 50 : 47), "%g", near);
  CHECK([low effectiveRadiusForCorner:UIRectCornerTopRight] == 0);
  [card removeFromSuperview]; [low removeFromSuperview];
}
static void TestVibrancy(void) {
  UIView *root = FreshRoot();
  root.backgroundColor = UIColor.blueColor;
  UIBlurEffect *dark = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
  UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:[UIVibrancyEffect effectForBlurEffect:dark]];
  v.frame = CGRectMake(100, 100, 100, 100);
  Block(v.contentView, 50, 50, 40).backgroundColor = UIColor.redColor;
  [root addSubview:v];
  uint32_t (^at)(int, int) = ^(int x, int y) {
    SIMHostAdvance(0.05);
    UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new]; f.scale = 1;
    UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithSize:root.bounds.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) { [root.layer renderInContext:c.CGContext]; }];
    return PixelOf(i.CGImage, (size_t)x, (size_t)y) & 0xFFFFFF;
  };
  CHECK(at(150, 150) == 0xFFFFFF && at(110, 110) == 0xFF0000, "%06x %06x", at(150, 150), at(110, 110));
  v.effect = [UIVibrancyEffect effectForBlurEffect:dark style:UIVibrancyEffectStyleSecondaryLabel];
  uint32_t faint = at(150, 150);
  CHECK((faint & 0xFF) > 100 && (faint & 0xFF) < 180, "%06x", faint);  // part white, over blue
  v.effect = nil;
  CHECK((at(150, 150) & 0xFF) == 0xFF && at(150, 150) != 0xFFFFFF);
}
static void TestDrawingExtras(void) {
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB(), gray = CGColorSpaceCreateDeviceGray();
  uint32_t red[4] = {0xff0000ff, 0xff0000ff, 0xff0000ff, 0xff0000ff};
  uint8_t half[4] = {255, 0, 128, 255};
  CGDataProviderRef p = CGDataProviderCreateWithNSData([NSData dataWithBytes:red length:16]), q = CGDataProviderCreateWithNSData([NSData dataWithBytes:half length:4]);
  CGImageRef picture = CGImageCreate(2, 2, 8, 32, 8, rgb, kCGImageAlphaPremultipliedLast, p, NULL, false, kCGRenderingIntentDefault);
  CGImageRef shade = CGImageCreate(2, 2, 8, 8, 2, gray, kCGImageAlphaNone, q, NULL, false, kCGRenderingIntentDefault);
  // 16 and 32 bits for each component are shown with 8. More than white is white.
  float light[8] = {4, 0.5f, 0, 1, 0.25f, 0, 0, 0.5f};
  uint16_t halves[4] = {0x3c00, 0x3800, 0, 0}, word = __builtin_bswap16(0x8080);
  CGDataProviderRef lp = CGDataProviderCreateWithNSData([NSData dataWithBytes:light length:32]), hp = CGDataProviderCreateWithNSData([NSData dataWithBytes:halves length:8]), wp = CGDataProviderCreateWithNSData([NSData dataWithBytes:&word length:2]);
  CGImageRef li = CGImageCreate(2, 1, 32, 128, 32, rgb, kCGBitmapFloatComponents | kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedLast, lp, NULL, false, kCGRenderingIntentDefault);
  CGImageRef hi = CGImageCreate(1, 1, 16, 64, 8, rgb, kCGBitmapFloatComponents | kCGBitmapByteOrder16Little | kCGImageAlphaNoneSkipLast, hp, NULL, false, kCGRenderingIntentDefault);
  CGImageRef wi = CGImageCreate(1, 1, 16, 16, 2, gray, kCGImageAlphaNone, wp, NULL, false, kCGRenderingIntentDefault);
  CHECK(PixelOf(li, 0, 0) == 0xFF0080FF, "%08x", PixelOf(li, 0, 0));
  CHECK(PixelOf(li, 1, 0) >> 24 == 0x80, "%08x", PixelOf(li, 1, 0));
  CHECK(PixelOf(hi, 0, 0) == 0xFF0080FF, "%08x", PixelOf(hi, 0, 0));
  CHECK(PixelOf(wi, 0, 0) == 0xFF808080, "%08x", PixelOf(wi, 0, 0));
  CHECK(CGImageCreate(2, 1, 32, 128, 16, rgb, kCGBitmapFloatComponents | kCGImageAlphaPremultipliedLast, lp, NULL, false, kCGRenderingIntentDefault) == NULL);
  CGImageRelease(li); CGImageRelease(hi); CGImageRelease(wi); CGDataProviderRelease(lp); CGDataProviderRelease(hp); CGDataProviderRelease(wp);
  CGImageRef mask = CGImageMaskCreate(2, 2, 8, 8, 2, q, NULL, false);
  CHECK(CGImageIsMask(mask));
  CHECK(!CGImageIsMask(picture));
  CGImageRef a = CGImageCreateWithMask(picture, shade), b = CGImageCreateWithMask(picture, mask);
  // White of a gray image shows; a mask paints where it is 0.
  CHECK(PixelOf(a, 0, 0) == 0xff0000ff);
  CHECK(PixelOf(a, 1, 0) == 0);
  CHECK(PixelOf(a, 0, 1) >> 24 == 128);
  CHECK(PixelOf(b, 0, 0) == 0);
  CHECK(PixelOf(b, 1, 0) == 0xff0000ff);
  // Drawing a mask fills its part with the fill colour, and tiles cover the clip.
  CGContextRef c = CGBitmapContextCreate(NULL, 8, 8, 8, 32, rgb, kCGImageAlphaPremultipliedLast);
  CGContextSetRGBFillColor(c, 0, 1, 0, 1);
  CGContextDrawImage(c, CGRectMake(0, 0, 8, 8), mask);
  CGImageRef drawn = CGBitmapContextCreateImage(c);
  CHECK(PixelOf(drawn, 7, 0) == 0xff00ff00);
  CHECK(PixelOf(drawn, 0, 0) == 0);
  CGContextClearRect(c, CGRectMake(0, 0, 8, 8));
  CGContextClipToRect(c, CGRectMake(1, 1, 6, 6));
  CGContextDrawTiledImage(c, CGRectMake(3, 3, 2, 2), picture);
  CGImageRef tiled = CGBitmapContextCreateImage(c);
  CHECK(PixelOf(tiled, 1, 1) == 0xff0000ff);
  CHECK(PixelOf(tiled, 6, 6) == 0xff0000ff);
  CHECK(PixelOf(tiled, 0, 0) == 0);
  CHECK(PixelOf(tiled, 7, 3) == 0);
  // Files.
  UIImage *u = [UIImage imageWithCGImage:picture];
  CGDataProviderRef png = CGDataProviderCreateWithNSData(UIImagePNGRepresentation(u)), jpg = CGDataProviderCreateWithNSData(UIImageJPEGRepresentation(u, 1));
  CGImageRef x = CGImageCreateWithPNGDataProvider(png, NULL, false, kCGRenderingIntentDefault), y = CGImageCreateWithJPEGDataProvider(jpg, NULL, false, kCGRenderingIntentDefault);
  CHECK(x && PixelOf(x, 1, 1) == 0xff0000ff);
  CHECK(y && CGImageGetWidth(y) == 2);
  CHECK(CGImageCreateWithPNGDataProvider(jpg, NULL, false, kCGRenderingIntentDefault) == NULL);
  CGImageRelease(x); CGImageRelease(y); CGImageRelease(drawn); CGImageRelease(tiled); CGImageRelease(a); CGImageRelease(b); CGImageRelease(mask); CGImageRelease(shade); CGImageRelease(picture);
  CGDataProviderRelease(p); CGDataProviderRelease(q); CGDataProviderRelease(png); CGDataProviderRelease(jpg); CGContextRelease(c);
  CGColorSpaceRelease(rgb); CGColorSpaceRelease(gray);
  // A blur that changes.
  UIView *root = FreshRoot(), *v = [[UIView alloc] initWithFrame:CGRectMake(100, 100, 100, 100)];
  v.backgroundColor = UIColor.redColor;
  [root addSubview:v];
  id blur = [NSClassFromString(@"CAFilter") performSelector:NSSelectorFromString(@"filterWithType:") withObject:@"gaussianBlur"];
  [blur setValue:@0 forKey:@"inputRadius"];
  v.layer.filters = @[ blur ];
  [v.layer setValue:@12 forKeyPath:@"filters.gaussianBlur.inputRadius"];
  CHECK([[v.layer valueForKeyPath:@"filters.gaussianBlur.inputRadius"] doubleValue] == 12);
  double r = 0;
  sr_layer_get(v.layer.srLayer, SR_BLUR_RADIUS, &r, 1);
  CHECK(r == 12);
  CABasicAnimation *an = [CABasicAnimation animationWithKeyPath:@"filters.gaussianBlur.inputRadius"];
  an.fromValue = @0; an.toValue = @20; an.duration = 1;
  [v.layer addAnimation:an forKey:@"blur"];
  SIMHostAdvance(0.5);
  sr_layer_get_presentation(v.layer.srLayer, SR_BLUR_RADIUS, CACurrentMediaTime(), &r, 1);
  CHECK(r > 2 && r < 18);
  // Corners of a glass view.
  UIVisualEffectView *e = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleRegular]];
  e.frame = CGRectMake(20, 300, 100, 100);
  e.cornerConfiguration = [UICornerConfiguration configurationWithTopLeftRadius:[UICornerRadius fixedRadius:20] topRightRadius:nil bottomLeftRadius:nil bottomRightRadius:[UICornerRadius fixedRadius:20]];
  [root addSubview:e];
  SIMHostAdvance(0.1);
  CHECK(e.layer.cornerRadius == 20);
  CHECK(e.layer.maskedCorners == (kCALayerMinXMinYCorner | kCALayerMaxXMaxYCorner));
  root.layer.geometryFlipped = YES;
  CHECK(e.layer.contentsAreFlipped);
  root.layer.geometryFlipped = NO;
  // Shapes in a flipped layer stand on its bottom.
  CALayer *bars = [CALayer layer];
  bars.frame = CGRectMake(20, 420, 100, 100);
  bars.geometryFlipped = YES;
  CAShapeLayer *beam = [CAShapeLayer layer];
  beam.frame = CGRectMake(0, 0, 100, 100);
  beam.path = [UIBezierPath bezierPathWithRect:CGRectMake(0, 0, 100, 20)].CGPath;
  beam.fillColor = UIColor.redColor.CGColor;
  [bars addSublayer:beam];
  [root.layer addSublayer:bars];
  CHECK([beam convertPoint:CGPointMake(50, 10) toLayer:root.layer].y == 510 && CATransform3DIsIdentity(bars.sublayerTransform));
  [bars addSublayer:[CATextLayer layer]];
  CHECK([beam convertPoint:CGPointMake(50, 10) toLayer:root.layer].y == 430);  // not with texts in it, which would be upside down
  [bars removeFromSuperlayer];
}
static void TestLayerKinds(NSString *dir) {
  UIView *root = FreshRoot();
  NSArray *modes = @[ kCATruncationNone, kCATruncationEnd, kCATruncationMiddle, kCATruncationStart ];
  for (int i = 0; i < 4; i++) {
    CATextLayer *t = [CATextLayer layer];
    t.frame = CGRectMake(20, 60 + 30 * i, 200, 26);
    t.string = @"A line that does not fit in here"; t.fontSize = 18; t.foregroundColor = UIColor.blackColor.CGColor;
    t.truncationMode = modes[i]; t.contentsScale = 3;
    [root.layer addSublayer:t];
  }
  CATextLayer *wrap = [CATextLayer layer];
  wrap.frame = CGRectMake(240, 60, 130, 110);
  wrap.string = @"Several centred lines in bold"; wrap.font = (__bridge const void *)[UIFont boldSystemFontOfSize:1]; wrap.fontSize = 20; wrap.wrapped = YES;
  wrap.alignmentMode = kCAAlignmentCenter; wrap.foregroundColor = UIColor.redColor.CGColor;
  [root.layer addSublayer:wrap];
  CATextLayer *middle = [CATextLayer layer];
  middle.frame = CGRectMake(20, 180, 200, 26);
  middle.string = @"Hi"; middle.fontSize = 18; middle.alignmentMode = kCAAlignmentCenter; middle.foregroundColor = UIColor.blackColor.CGColor;
  [root.layer addSublayer:middle];
  UIImage *shown = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 26)] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.whiteColor setFill]; [c fillRect:CGRectMake(0, 0, 200, 26)];
    [middle renderInContext:c.CGContext];
  }];
  CGFloat k = shown.scale;
  CHECK(Ink(shown, CGRectMake(0, 0, 80 * k, 26 * k)) == 0 && Ink(shown, CGRectMake(80 * k, 0, 40 * k, 26 * k)) > 0 && Ink(shown, CGRectMake(120 * k, 0, 80 * k, 26 * k)) == 0);
  CGSize s = [wrap preferredFrameSize];
  CHECK(s.width <= 130 && s.height > 40 && s.height < 110);

  CAScrollLayer *view = [CAScrollLayer layer];
  view.frame = CGRectMake(20, 190, 150, 60);
  CALayer *inside = [CALayer layer];
  inside.frame = CGRectMake(0, 0, 400, 400); inside.backgroundColor = UIColor.orangeColor.CGColor;
  CALayer *mark = [CALayer layer];
  mark.frame = CGRectMake(300, 100, 20, 20); mark.backgroundColor = UIColor.blackColor.CGColor;
  [inside addSublayer:mark]; [view addSublayer:inside]; [root.layer addSublayer:view];
  [mark scrollRectToVisible:mark.bounds];
  CHECK(CGPointEqualToPoint(view.bounds.origin, CGPointMake(170, 60)));
  CHECK(CGRectEqualToRect(inside.visibleRect, CGRectMake(170, 60, 150, 60)));

  UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 300, 393, 400)];
  TileView *tiles = [[TileView alloc] initWithFrame:CGRectMake(0, 0, 4000, 4000)];
  CATiledLayer *l = (CATiledLayer *)tiles.layer;
  l.tileSize = CGSizeMake(300, 300); l.levelsOfDetail = 3; l.levelsOfDetailBias = 1;
  Zoomed *z = [Zoomed new];
  z->page = tiles;
  scroll.delegate = z; scroll.maximumZoomScale = 4; scroll.minimumZoomScale = 0.1; scroll.contentSize = tiles.bounds.size;
  [scroll addSubview:tiles]; [root addSubview:scroll];
  SIMHostAdvance(0.1);
  int first = tiles->drawn;
  CHECK(first >= 16 && first <= 25 && fabs(tiles->last.size.width - 100) < 0.01 && fabs(tiles->scale - 3) < 0.01);
  scroll.contentOffset = CGPointMake(1000, 1000);
  SIMHostAdvance(0.1);
  CHECK(tiles->drawn > first && tiles->drawn <= 2 * first + 11);
  WriteOutput(dir, @"layer-kinds");
  scroll.zoomScale = 2;
  SIMHostAdvance(0.1);
  CHECK(fabs(tiles->scale - 6) < 0.01 && fabs(tiles->last.size.width - 50) < 0.01);
  scroll.zoomScale = 0.3;
  SIMHostAdvance(0.1);
  CHECK(fabs(tiles->scale - 1.5) < 0.01 && fabs(tiles->last.size.width - 200) < 0.01);
}
static void TestListMarkers(NSString *dir) {
  UIView *root = FreshRoot();
  root.backgroundColor = UIColor.whiteColor;
  NSTextList *dots = [[NSTextList alloc] initWithMarkerFormat:NSTextListMarkerDisc options:0], *numbers = [[NSTextList alloc] initWithMarkerFormat:@"{decimal}." options:0 startingItemNumber:9];
  NSMutableAttributedString *s = [NSMutableAttributedString new];
  void (^add)(NSString *, NSArray *) = ^(NSString *t, NSArray *lists) {
    NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
    p.textLists = lists;
    [s appendAttributedString:[[NSAttributedString alloc] initWithString:t attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:17], NSParagraphStyleAttributeName : p}]];
  };
  add(@"Shopping\n", @[]);
  add(@"Bread\n", @[ dots ]);
  add(@"Cheese, the soft kind that is sold at the market on Saturdays\n", @[ dots ]);
  add(@"Nine\n", @[ dots, numbers ]);
  add(@"Ten\n", @[ dots, numbers ]);
  add(@"Milk\n", @[ dots ]);
  add(@"Done", @[]);
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(20, 60, 340, 300)];
  v.attributedText = s;
  [root addSubview:v];
  SIMHostAdvance(0.1);
  CGFloat (^x)(NSString *) = ^(NSString *t) { return [v caretRectForPosition:[v positionFromPosition:v.beginningOfDocument offset:(NSInteger)[v.text rangeOfString:t].location]].origin.x; };
  CGFloat plain = x(@"Shopping");
  CHECK(fabs(x(@"Bread") - plain - 36) < 1);
  CHECK(fabs(x(@"Ten") - plain - 72) < 1);
  CHECK(fabs(x(@"Done") - plain) < 1);
  // The app's text stays as it was.
  CHECK([[v.textStorage attribute:NSParagraphStyleAttributeName atIndex:10 effectiveRange:NULL] headIndent] == 0);
  CHECK([v.text isEqualToString:s.string]);
  NSDictionary *marks = [v.layoutManager valueForKey:@"markers"];
  NSMutableArray *said = [NSMutableArray new];
  for (NSNumber *k in [marks.allKeys sortedArrayUsingSelector:@selector(compare:)]) [said addObject:[marks[k] string]];
  CHECK([[said componentsJoinedByString:@" "] isEqualToString:@"\u2022 \u2022 9. 10. \u2022"]);
  SIMHostWritePNG([dir stringByAppendingPathComponent:@"list-markers.png"]);
}
static void TestTextLists(void) {
  NSString *(^mark)(NSString *, NSInteger) = ^(NSString *f, NSInteger n) { return [[[NSTextList alloc] initWithMarkerFormat:f options:0] markerForItemNumber:n]; };
  CHECK([mark(NSTextListMarkerDisc, 3) isEqualToString:@"\u2022"] && [mark(@"{decimal}.", 12) isEqualToString:@"12."] && [mark(NSTextListMarkerUppercaseRoman, 1994) isEqualToString:@"MCMXCIV"]);
  CHECK([mark(NSTextListMarkerLowercaseAlpha, 26) isEqualToString:@"z"] && [mark(NSTextListMarkerLowercaseAlpha, 28) isEqualToString:@"ab"] && [mark(@"-", 2) isEqualToString:@"-"]);
  NSTextList *l = [[NSTextList alloc] initWithMarkerFormat:NSTextListMarkerDecimal options:0];
  CHECK(l.ordered && ![[NSTextList alloc] initWithMarkerFormat:NSTextListMarkerSquare options:0].ordered);
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  CHECK(p.textLists.count == 0);
  p.textLists = @[ l ];
  CHECK([[p copy] isEqual:p] && ![p isEqual:[NSParagraphStyle defaultParagraphStyle]] && [[p copy] textLists].firstObject == l);
  CHECK([NSParagraphStyle defaultWritingDirectionForLanguage:@"ar"] == NSWritingDirectionRightToLeft && [NSParagraphStyle defaultWritingDirectionForLanguage:@"he-IL"] == NSWritingDirectionRightToLeft);
  CHECK([NSParagraphStyle defaultWritingDirectionForLanguage:@"de"] == NSWritingDirectionLeftToRight && [NSParagraphStyle defaultWritingDirectionForLanguage:nil] == NSWritingDirectionLeftToRight);
}
// The smaller classes around the app: files, status bar, frame link, keyboards of the app's own.
@interface PlainPage : UIViewController
@end
@implementation PlainPage
- (BOOL)prefersStatusBarHidden { return YES; }
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }
@end
@interface OwnKeys : UIInputViewController { @public int came, went; }
@end
@implementation OwnKeys
- (void)viewDidLoad { [super viewDidLoad]; self.view.frame = CGRectMake(0, 0, 393, 200); }
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; came++; }
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; went++; }
@end
@interface OwnField : UITextField
@property(nonatomic, strong) OwnKeys *keys;
@end
@implementation OwnField
- (UIInputViewController *)inputViewController { return _keys; }
@end
static void TestServices(NSString *dir) {
  UIView *root = FreshRoot();
  NSDataAsset *seed = [[NSDataAsset alloc] initWithName:@"seed"];
  CHECK([[[NSString alloc] initWithData:seed.data encoding:NSUTF8StringEncoding] containsString:@"items"]);
  CHECK([seed.typeIdentifier isEqual:@"public.json"] && [seed.name isEqual:@"seed"]);
  CHECK([[NSDataAsset alloc] initWithName:@"nothing"] == nil);

  UIStatusBarManager *bar = gWindow.windowScene.statusBarManager;
  UIViewController *was = gWindow.rootViewController;
  NEAR(bar.statusBarFrame.size.height, 54, 0.1);  // the safe area is 59
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
  gWindow.rootViewController = n;
  CHECK(!bar.statusBarHidden && bar.statusBarStyle == UIStatusBarStyleDefault);
  gWindow.rootViewController = [PlainPage new];
  CHECK(bar.statusBarHidden && bar.statusBarStyle == UIStatusBarStyleLightContent && CGRectIsEmpty(bar.statusBarFrame));
  gWindow.rootViewController = was;

  UIView *v = Block(root, 20, 100, 50);
  __block int ticks = 0;
  UIUpdateLink *link = [UIUpdateLink updateLinkForView:v actionHandler:^(UIUpdateLink *l, UIUpdateInfo *i) { ticks++; }];
  link.enabled = YES;
  SIMHostAdvance(0.5);
  CHECK(ticks >= 28 && ticks <= 32);
  NSMutableArray *order = [NSMutableArray new];
  [link addActionToPhase:UIUpdateActionPhase.afterCATransactionCommit handler:^(UIUpdateLink *l, UIUpdateInfo *i) { [order addObject:@"after"]; }];
  [link addActionToPhase:UIUpdateActionPhase.afterUpdateScheduled handler:^(UIUpdateLink *l, UIUpdateInfo *i) { [order addObject:@"first"]; }];
  SIMHostAdvance(1 / 60.0);
  CHECK(order.count >= 2 && [order[0] isEqual:@"first"] && [order[1] isEqual:@"after"]);
  [v removeFromSuperview];
  int before = ticks;
  SIMHostAdvance(0.2);
  CHECK(ticks == before);
  link.enabled = NO;
  __weak UIUpdateLink *gone;
  @autoreleasepool { UIUpdateLink *l = [UIUpdateLink updateLinkForView:root actionHandler:^(UIUpdateLink *l, UIUpdateInfo *i) {}]; l.enabled = YES; gone = l; }
  SIMHostAdvance(0.1);
  CHECK(gone == nil);

  // A part of an animation that plays three times; the whole ends after it.
  UIView *w = Block(root, 20, 200, 50);
  __block double ended = 0;
  SIMHostAdvance(0.1);
  double start = CACurrentMediaTime();
  [UIView animateWithDuration:0.2 animations:^{ [UIView modifyAnimationsWithRepeatCount:3 autoreverses:NO animations:^{ w.alpha = 0; }]; } completion:^(BOOL f) { ended = CACurrentMediaTime(); }];
  SIMHostAdvance(0.3);
  CHECK(!ended);
  NEAR([w.layer.presentationLayer opacity], 0.5, 0.1);
  SIMHostAdvance(0.5);
  NEAR(ended - start, 0.6, 0.05);

  CHECK(!w.needsUpdateConstraints);
  [w setNeedsUpdateConstraints];
  CHECK(w.needsUpdateConstraints);

  // The app's own keyboard edits the field.
  OwnField *f = [[OwnField alloc] initWithFrame:CGRectMake(20, 300, 300, 40)];
  f.keys = [OwnKeys new];
  [root addSubview:f];
  [f becomeFirstResponder];
  SIMHostAdvance(1);
  CHECK(f.keys.view.window != nil && f.keys->came == 1);
  NEAR([f.keys.view convertRect:f.keys.view.bounds toView:nil].origin.y, 852 - 34 - 200, 1);
  id<UITextDocumentProxy> doc = f.keys.textDocumentProxy;
  [doc insertText:@"hello there"];
  [doc adjustTextPositionByCharacterOffset:-6];
  CHECK([doc.documentContextBeforeInput isEqual:@"hello"] && [doc.documentContextAfterInput isEqual:@" there"]);
  [doc deleteBackward];
  CHECK([f.text isEqual:@"hell there"]);
  CHECK(doc.keyboardType == UIKeyboardTypeDefault);
  [f.keys dismissKeyboard];
  SIMHostAdvance(1);
  CHECK(!f.isFirstResponder && f.keys->went == 1);

  // Tokens before the text of a search field.
  UISearchTextField *s = [[UISearchTextField alloc] initWithFrame:CGRectMake(20, 360, 350, 36)];
  [root addSubview:s];
  s.tokens = @[ [UISearchToken tokenWithIcon:[UIImage systemImageNamed:@"photo"] text:@"Photos"], [UISearchToken tokenWithIcon:nil text:@"2024"] ];
  CGRect plain = [[UISearchTextField new] textRectForBounds:s.bounds];
  CHECK([s textRectForBounds:s.bounds].origin.x > plain.origin.x + 100);
  [s becomeFirstResponder];
  [s insertText:@"a"];
  SIMHostAdvance(1);
  WriteOutput(dir, @"search-tokens");
  [s deleteBackward];
  CHECK(s.tokens.count == 2);
  [s deleteBackward];
  CHECK(s.tokens.count == 1);
  [s insertText:@"cat dog"];
  [s replaceTextualPortionOfRange:[s textRangeFromPosition:s.beginningOfDocument toPosition:[s positionFromPosition:s.beginningOfDocument offset:4]] withToken:[UISearchToken tokenWithIcon:nil text:@"Cat"] atIndex:1];
  CHECK(s.tokens.count == 2 && [s.text isEqual:@"dog"]);
  [s resignFirstResponder];
  SIMHostAdvance(1);

  // A page control whose current dot fills, then moves on.
  UIPageControl *p = [[UIPageControl alloc] initWithFrame:CGRectMake(20, 420, 200, 26)];
  p.numberOfPages = 3;
  p.backgroundColor = UIColor.darkGrayColor;
  CGFloat width = p.intrinsicContentSize.width;
  UIPageControlTimerProgress *t = [[UIPageControlTimerProgress alloc] initWithPreferredDuration:1];
  p.progress = t;
  CHECK(p.intrinsicContentSize.width > width);
  [root addSubview:p];
  [t resumeTimer];
  SIMHostAdvance(0.6);
  NEAR(t.currentProgress, 0.57, 0.06);
  WriteOutput(dir, @"page-progress");
  SIMHostAdvance(0.8);
  CHECK(p.currentPage == 1);
  SIMHostAdvance(3);
  CHECK(p.currentPage == 2 && !t.isRunning);
  // Sliding along the dots, a tap, waiting for the app, and upright.
  p.progress = nil;
  p.numberOfPages = 5;
  p.currentPage = 0;
  SIMHostAdvance(0.1);
  CGPoint first = [p convertPoint:CGPointMake(100 - 36, 13) toView:nil];
  SIMHostTouch(UITouchPhaseBegan, 1, first); SIMHostAdvance(0.05);
  SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(first.x + 40, first.y)); SIMHostAdvance(0.05);
  CHECK(p.interactionState == UIPageControlInteractionStateContinuous && p.currentPage == 2, "%ld", (long)p.currentPage);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(first.x + 40, first.y)); SIMHostAdvance(0.05);
  CHECK(p.interactionState == UIPageControlInteractionStateNone && p.currentPage == 2);
  p.defersCurrentPageDisplay = YES;
  SIMHostTap(CGPointMake(first.x + 80, first.y));
  CHECK(p.currentPage == 3);
  [p updateCurrentPageDisplay];
  p.backgroundStyle = UIPageControlBackgroundStyleProminent;
  [p setIndicatorImage:[UIImage systemImageNamed:@"heart.fill"] forPage:0];
  CHECK([p indicatorImageForPage:0] && ![p indicatorImageForPage:1]);
  p.direction = UIPageControlDirectionTopToBottom;
  CHECK(p.intrinsicContentSize.height > p.intrinsicContentSize.width);
  // Sizes measured on iOS 18. With many pages, eight dots move along.
  UIPageControl *many = [[UIPageControl alloc] initWithFrame:CGRectMake(0, 0, 200, 26)];
  many.numberOfPages = 5;
  NEAR(many.intrinsicContentSize.width, 108.33, 0.01); NEAR(many.intrinsicContentSize.height, 25.67, 0.01);
  many.numberOfPages = 20;
  NEAR(many.intrinsicContentSize.width, 161.33, 0.01);
  many.currentPage = 10;
  [many layoutIfNeeded];
  NSMutableString *seen = [NSMutableString new];
  for (UIView *d in many.subviews) [seen appendString:d.alpha == 0 ? @"-" : d.transform.a == 1 ? @"O" : d.transform.a > 0.6 ? @"o" : @"."];
  CHECK([seen isEqual:@"-----.oOOOOo.-------"], "%@", seen);

  CHECK(![UIReferenceLibraryViewController dictionaryHasDefinitionForTerm:@"tree"]);
  CHECK([[UITextChecker new] rangeOfMisspelledWordInString:@"teh" range:NSMakeRange(0, 3) startingAt:0 wrap:NO language:@"en"].location == NSNotFound);
  NSLayoutConstraint *c = [w.widthAnchor constraintEqualToConstant:50];
  [root.keyboardLayoutGuide setConstraints:@[ c ] activeWhenNearEdge:NSDirectionalRectEdgeBottom];
  CHECK(c.active);
  [root.keyboardLayoutGuide setConstraints:@[] activeWhenNearEdge:NSDirectionalRectEdgeBottom];
  CHECK(!c.active);
}
// Pages that grow out of a view, and can be pulled back into it.
@interface ZoomPage : UIViewController
@property(nonatomic) UIColor *color;
@end
@implementation ZoomPage
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = _color;
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 200, 393, 400)];
  t.text = [@"" stringByPaddingToLength:3000 withString:@"Some words to scroll. " startingAtIndex:0];
  t.editable = t.selectable = NO;
  [self.view addSubview:t];
}
@end
static void Pull(CGPoint a, CGPoint b, int steps) {
  if (steps > 10) SIMHostTouch(UITouchPhaseBegan, 1, a);  // else the finger is down already
  for (int i = 1; i <= steps; i++) { SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(a.x + (b.x - a.x) * i / steps, a.y + (b.y - a.y) * i / steps)); SIMHostAdvance(1 / 60.0); }
}
static void TestZoomPages(NSString *dir) {
  UIViewController *was = gWindow.rootViewController, *first = [UIViewController new];
  first.view.backgroundColor = UIColor.systemBackgroundColor;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:first];
  first.title = @"Cards";
  gWindow.rootViewController = n;
  UIView *tile = Block(first.view, 120, 300, 120);
  tile.backgroundColor = UIColor.systemOrangeColor;
  tile.layer.cornerRadius = 16;
  SIMHostAdvance(0.2);
  ZoomPage *page = [ZoomPage new];
  page.color = UIColor.systemYellowColor;
  page.preferredTransition = [UIViewControllerTransition zoomWithOptions:nil sourceViewProvider:^UIView *(UIZoomTransitionSourceViewProviderContext *c) { CHECK(c.zoomedViewController == page && c.sourceViewController == first); return tile; }];
  [n pushViewController:page animated:YES];
  SIMHostAdvance(0.08);
  UIView *card = page.view.superview;
  CGFloat w = card.layer.presentationLayer.bounds.size.width;
  CHECK(w > 120 && w < 393 && tile.alpha == 0);
  WriteOutput(dir, @"zoom-push");
  SIMHostAdvance(1);
  CHECK(n.topViewController == page && page.view.window && tile.alpha == 1 && CGRectEqualToRect([page.view convertRect:page.view.bounds toView:nil], gWindow.bounds));
  // The text scrolls up as ever, and a pull down from its top takes the page.
  UITextView *t = (UITextView *)page.view.subviews.lastObject;
  Pull(CGPointMake(200, 500), CGPointMake(200, 300), 12);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(200, 300));
  SIMHostAdvance(2);
  CHECK(t.contentOffset.y > 100 && n.topViewController == page);
  t.contentOffset = CGPointZero;
  Pull(CGPointMake(200, 300), CGPointMake(230, 420), 12);
  CHECK(page.view.superview != nil && page.view.superview.frame.size.width < 380);
  WriteOutput(dir, @"zoom-pull");
  // Pushed back up it stays.
  Pull(CGPointMake(230, 420), CGPointMake(200, 310), 10);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(200, 310));
  SIMHostAdvance(1);
  CHECK(n.topViewController == page && n.viewControllers.count == 2 && CGAffineTransformIsIdentity(page.view.transform));
  Pull(CGPointMake(200, 300), CGPointMake(220, 560), 12);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(220, 560));
  SIMHostAdvance(1);
  CHECK(n.topViewController == first && tile.alpha == 1 && first.view.window && !page.view.window);
  // The same page presented, then pulled to the side.
  [first presentViewController:page animated:YES completion:nil];
  SIMHostAdvance(1);
  CHECK(first.presentedViewController == nil ? n.presentedViewController == page : first.presentedViewController == page);
  NEAR([page.view convertPoint:CGPointZero toView:nil].y, 0, 0.1);
  Pull(CGPointMake(100, 700), CGPointMake(330, 710), 12);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(330, 710));
  SIMHostAdvance(1);
  CHECK(n.presentedViewController == nil && first.view.window && tile.alpha == 1);
  gWindow.rootViewController = was;
  SIMHostAdvance(0.1);
}
// More pages than places, and tabs in groups.
@interface TabWatcher : NSObject <UITabBarControllerDelegate>
@property(nonatomic, strong) UIViewController *last;
@end
@implementation TabWatcher
- (void)tabBarController:(UITabBarController *)t didSelectViewController:(UIViewController *)c { _last = c; }
@end
// A page that changes a constraint while it is laid out, and then has a subview laid out at once.
@interface RestlessPage : UIViewController
@property int layouts, depth, deepest;
@property UIView *bar;
@property NSLayoutConstraint *width;
@end
@implementation RestlessPage
- (void)viewDidLoad {
  [super viewDidLoad];
  self.bar = [UIView new]; self.bar.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:self.bar];
  [NSLayoutConstraint activateConstraints:@[ [self.bar.heightAnchor constraintEqualToConstant:50], [self.bar.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor], [self.bar.topAnchor constraintEqualToAnchor:self.view.topAnchor] ]];
}
- (void)viewWillLayoutSubviews {
  [super viewWillLayoutSubviews];
  if (++self.layouts > 50) return;
  self.width.active = NO;
  self.width = [self.bar.widthAnchor constraintEqualToConstant:200 + self.layouts];
  self.width.active = YES;
  [self.view setNeedsLayout];
  [self.bar setNeedsLayout];
  self.depth++;
  self.deepest = MAX(self.deepest, self.depth);
  [self.bar layoutIfNeeded];
  self.depth--;
}
@end
static void TestRestlessPage(void) {
  RestlessPage *p = [RestlessPage new];
  p.view.frame = CGRectMake(0, 0, 400, 800);
  [p.view layoutIfNeeded];
  CHECK(p.layouts > 0 && p.deepest == 1 && p.bar.frame.size.width > 200);
}
static void TestMoreTabs(NSString *dir) {
  UIViewController *was = gWindow.rootViewController;
  UITabBarController *t = [UITabBarController new];
  TabWatcher *w = [TabWatcher new];
  t.delegate = w;
  NSMutableArray<UIViewController *> *pages = [NSMutableArray new];
  NSArray *names = @[ @"One", @"Two", @"Three", @"Four", @"Five", @"Six", @"Seven" ];
  for (NSString *n in names) {
    UIViewController *c = [UIViewController new];
    c.title = n;
    c.view.backgroundColor = UIColor.systemBackgroundColor;
    UIViewController *page = [n isEqualToString:@"Six"] ? [[UINavigationController alloc] initWithRootViewController:c] : c;
    page.tabBarItem = [[UITabBarItem alloc] initWithTitle:n image:[UIImage systemImageNamed:@"star.fill"] tag:0];
    [pages addObject:page];
  }
  t.viewControllers = pages;
  gWindow.rootViewController = t;
  SIMHostAdvance(0.3);
  CHECK(t.tabBar.items.count == 5 && [t.tabBar.items.lastObject.title isEqualToString:@"More"]);
  CHECK(t.selectedIndex == 0);
  CGFloat y = 852 - 34 - 25;
  SIMHostTap(CGPointMake(353, y));
  SIMHostAdvance(0.5);
  CHECK(w.last == t.moreNavigationController && t.selectedViewController == t.moreNavigationController && t.selectedIndex == NSNotFound);
  CHECK(SIMHostFindElement(@"Five") && SIMHostFindElement(@"Seven"));
  WriteOutput(dir, @"more-tab");
  // A plain page, and back.
  t.selectedIndex = 4;
  SIMHostAdvance(0.5);
  CHECK(pages[4].view.window && t.selectedViewController == pages[4] && t.tabBar.selectedItem == t.tabBar.items.lastObject);
  [t.moreNavigationController popViewControllerAnimated:YES];
  SIMHostAdvance(1);
  CHECK(!pages[4].view.window && t.selectedIndex == NSNotFound && pages[4].tabBarController == t);
  // A page with its own navigation controller lends its pages.
  t.selectedIndex = 5;
  SIMHostAdvance(0.5);
  UINavigationController *six = (UINavigationController *)pages[5];
  CHECK(t.moreNavigationController.viewControllers.count == 2 && [t.moreNavigationController.topViewController.title isEqualToString:@"Six"]);
  SIMHostTap(CGPointMake(40, y));
  SIMHostAdvance(0.5);
  CHECK(t.selectedIndex == 0 && pages[0].view.window && six.viewControllers.count == 1);
  // The tab returns to that page, and a second tap leads to the list.
  SIMHostTap(CGPointMake(353, y));
  SIMHostAdvance(0.5);
  CHECK(t.selectedIndex == 5 && [t.moreNavigationController.topViewController.title isEqualToString:@"Six"]);
  SIMHostTap(CGPointMake(353, y));
  SIMHostAdvance(1);
  CHECK(t.selectedIndex == NSNotFound && t.moreNavigationController.viewControllers.count == 1 && six.viewControllers.count == 1);
  // Edit opens the page for arranging the tabs. Dragged to the bar, a tab changes places with the one that is there.
  SIMHostTap(CGPointMake(361, 75));
  SIMHostAdvance(0.6);
  CHECK(SIMHostFindElement(@"Configure") && !SIMHostFindElement(@"Edit"));
  WriteOutput(dir, @"more-tab-configure");
  CGRect seven = FrameOf(@"Seven");
  SIMHostSwipe(CGPointMake(CGRectGetMidX(seven), CGRectGetMidY(seven)), CGPointMake(197, y), 0.4);
  SIMHostAdvance(0.3);
  CHECK([t.tabBar.items[2].title isEqualToString:@"Seven"] && t.viewControllers[2] == pages[2]);
  SIMHostTap(CGPointMake(361, 75));
  SIMHostAdvance(0.6);
  CHECK(!SIMHostFindElement(@"Configure") && t.viewControllers[2] == pages[6] && t.viewControllers[6] == pages[2]);
  CHECK(SIMHostFindElement(@"Three") && t.selectedViewController == t.moreNavigationController);
  t.viewControllers = pages;
  SIMHostAdvance(0.3);
  SIMHostTap(CGPointMake(40, y));
  SIMHostAdvance(0.5);
  // A new item for a page behind the list leaves the bar as it is.
  pages[6].tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Last" image:nil tag:0];
  CHECK(t.tabBar.items.count == 5 && [t.tabBar.items.lastObject.title isEqualToString:@"More"]);
  t.viewControllers = [pages subarrayWithRange:NSMakeRange(0, 5)];
  CHECK(t.tabBar.items.count == 5 && [t.tabBar.items.lastObject.title isEqualToString:@"Five"]);

  // Groups.
  UITabBarController *g = [UITabBarController new];
  UITab *(^tab)(NSString *) = ^(NSString *n) {
    return [[UITab alloc] initWithTitle:n image:[UIImage systemImageNamed:@"star.fill"] identifier:n viewControllerProvider:^UIViewController *(UITab *x) { UIViewController *c = [UIViewController new]; c.title = x.title; return c; }];
  };
  UITab *a = tab(@"a"), *b = tab(@"b"), *home = tab(@"home"), *extra = tab(@"extra");
  UITabGroup *lib = [[UITabGroup alloc] initWithTitle:@"Library" image:nil identifier:@"library" children:@[ a, b ] viewControllerProvider:nil];
  g.tabs = @[ home, lib, extra ];
  gWindow.rootViewController = g;
  SIMHostAdvance(0.3);
  CHECK(g.tabBar.items.count == 3 && [g.tabBar.items[1].title isEqualToString:@"Library"]);
  CHECK(a.parent == lib && [g tabForIdentifier:@"b"] == b && g.selectedTab == home);
  g.selectedTab = b;
  SIMHostAdvance(0.3);
  CHECK(lib.selectedChild == b && g.selectedTab == b && b.viewController.view.window != nil);
  CHECK([g.tabBar.items[1].title isEqualToString:@"Library"] && g.tabBar.selectedItem == g.tabBar.items[1]);
  extra.hidden = YES;
  CHECK(g.tabBar.items.count == 2 && g.selectedTab == b);
  extra.hidden = NO;
  g.compactTabIdentifiers = @[ @"extra", @"home" ];
  CHECK(g.tabBar.items.count == 2 && [g.tabBar.items[0].title isEqualToString:@"extra"]);
  gWindow.rootViewController = was;
  SIMHostAdvance(0.3);
}

// Finding in a text view, the paste button, the font list and the letters beside a grid.
@interface LetterGrid : NSObject <UICollectionViewDataSource, UIFontPickerViewControllerDelegate>
@property(nonatomic) NSInteger picks, cancels;
@end
@implementation LetterGrid
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return 26; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 6; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *v = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  v.backgroundColor = UIColor.systemTealColor;
  return v;
}
- (NSArray *)indexTitlesForCollectionView:(UICollectionView *)c { NSMutableArray *a = [NSMutableArray new]; for (int i = 0; i < 26; i++) [a addObject:[NSString stringWithFormat:@"%c", 'A' + i]]; return a; }
- (NSIndexPath *)collectionView:(UICollectionView *)c indexPathForIndexTitle:(NSString *)t atIndex:(NSInteger)i { return [NSIndexPath indexPathForItem:0 inSection:i]; }
- (void)fontPickerViewControllerDidPickFont:(UIFontPickerViewController *)c { _picks++; }
- (void)fontPickerViewControllerDidCancel:(UIFontPickerViewController *)c { _cancels++; }
@end
static void TestFinding(NSString *dir) {
  UIViewController *was = gWindow.rootViewController, *c = [UIViewController new];
  c.view.backgroundColor = UIColor.systemBackgroundColor;
  gWindow.rootViewController = c;
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(0, 60, 393, 400)];
  t.font = [UIFont systemFontOfSize:17];
  NSMutableString *text = [NSMutableString stringWithString:@"The cat sat on the mat. Cats concatenate.\n"];
  for (int i = 0; i < 40; i++) [text appendString:@"Nothing to see here.\n"];
  [text appendString:@"One last cat."];
  t.text = text;
  [c.view addSubview:t];
  SIMHostAdvance(0.2);
  CHECK(!t.findInteraction);
  t.findInteractionEnabled = YES;
  UIFindInteraction *f = t.findInteraction;
  f.searchText = @"cat";
  [f presentFindNavigatorShowingReplace:NO];
  SIMHostAdvance(0.8);
  CHECK(f.findNavigatorVisible && f.activeFindSession.resultCount == 4 && f.activeFindSession.highlightedResultIndex == 0);
  CHECK(SIMHostFindElement(@"Find") && SIMHostFindElement(@"Done"));
  WriteOutput(dir, @"find");
  [f findPrevious];
  SIMHostAdvance(0.3);
  CHECK(f.activeFindSession.highlightedResultIndex == 3 && t.contentOffset.y > 300);
  [f findNext];
  SIMHostAdvance(0.3);
  CHECK(f.activeFindSession.highlightedResultIndex == 0 && t.contentOffset.y < 10);
  SIMHostType(@"s");
  SIMHostAdvance(0.3);
  CHECK(f.activeFindSession.resultCount == 1 && [f.searchText isEqualToString:@"cats"]);
  f.searchText = @"cat";
  [f presentFindNavigatorShowingReplace:YES];
  f.replacementText = @"dog";
  SIMHostAdvance(0.5);
  WriteOutput(dir, @"find-replace");
  CHECK(SIMHostFindElement(@"Replace") && SIMHostFindElement(@"All"));
  [f.activeFindSession performSingleReplacementWithSearchQuery:@"cat" replacementString:@"dog" options:nil];
  CHECK([t.text hasPrefix:@"The dog sat on the mat. Cats"] && f.activeFindSession.resultCount == 3);
  [f.activeFindSession replaceAllInstancesOfSearchQuery:@"cat" withReplacementString:@"dog" options:nil];
  CHECK([t.text hasPrefix:@"The dog sat on the mat. dogs condogenate."] && [t.text hasSuffix:@"One last dog."] && f.activeFindSession.resultCount == 0);
  [f dismissFindNavigator];
  SIMHostAdvance(0.8);
  CHECK(!f.findNavigatorVisible && !f.activeFindSession && !SIMHostFindElement(@"Find"));
  t.text = @"";

  UIPasteControlConfiguration *pc = [UIPasteControlConfiguration new];
  pc.baseBackgroundColor = UIColor.systemRedColor;
  UIPasteControl *p = [[UIPasteControl alloc] initWithConfiguration:pc];
  UIPasteboard.generalPasteboard.items = @[];
  p.target = t;
  CGSize z = p.intrinsicContentSize;
  p.frame = CGRectMake(100, 500, z.width, z.height);
  [c.view addSubview:p];
  [t becomeFirstResponder];
  SIMHostAdvance(0.6);
  SIMHostTap(p.center);
  SIMHostAdvance(0.2);
  CHECK(t.text.length == 0);
  UIPasteboard.generalPasteboard.string = @"pasted";
  SIMHostAdvance(0.2);
  WriteOutput(dir, @"paste-control");
  p.frame = CGRectMake(100, 300, z.width, z.height);
  SIMHostAdvance(0.1);
  SIMHostTap(p.center);
  SIMHostAdvance(0.2);
  CHECK([t.text isEqualToString:@"pasted"]);
  [t resignFirstResponder];
  [p removeFromSuperview];
  [t removeFromSuperview];
  SIMHostAdvance(0.6);

  LetterGrid *g = [LetterGrid new];
  UICollectionViewFlowLayout *l = [UICollectionViewFlowLayout new];
  l.itemSize = CGSizeMake(100, 100);
  l.sectionInset = UIEdgeInsetsMake(10, 10, 10, 20);
  UICollectionView *cv = [[UICollectionView alloc] initWithFrame:c.view.bounds collectionViewLayout:l];
  [cv registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"];
  cv.dataSource = g;
  [c.view addSubview:cv];
  SIMHostAdvance(0.3);
  WriteOutput(dir, @"grid-index");
  SIMHostTap(CGPointMake(386, 852 / 2.0 + 30));
  SIMHostAdvance(0.2);
  CHECK(cv.contentOffset.y > 1500 && cv.contentOffset.y < 4500);
  [cv removeFromSuperview];

  UIFontPickerViewController *fp = [UIFontPickerViewController new];
  fp.delegate = g;
  [c presentViewController:fp animated:YES completion:nil];
  SIMHostAdvance(1);
  WriteOutput(dir, @"font-picker");
  SIMHostTap(CGPointMake(120, 280));
  SIMHostAdvance(1);
  CHECK(g.picks == 1 && fp.selectedFontDescriptor && !c.presentedViewController);
  gWindow.rootViewController = was;
  SIMHostAdvance(0.3);
}

// A view that lays out its own text, one line of ten-point-wide letters, with positions of its own.
@interface OwnPosition : UITextPosition
@property(nonatomic) NSInteger i;
@end
@implementation OwnPosition
@end
@interface OwnRange : UITextRange
@property(nonatomic) NSInteger a, b;
@end
static OwnPosition *At(NSInteger i) { OwnPosition *p = [OwnPosition new]; p.i = i; return p; }
@implementation OwnRange
- (UITextPosition *)start { return At(_a); }
- (UITextPosition *)end { return At(_b); }
- (BOOL)isEmpty { return _a == _b; }
@end
static OwnRange *Span(NSInteger a, NSInteger b) { OwnRange *r = [OwnRange new]; r.a = MIN(a, b); r.b = MAX(a, b); return r; }
@interface OwnRect : UITextSelectionRect { @public CGRect at; }
@end
@implementation OwnRect
- (CGRect)rect { return at; }
@end
@interface OwnText : UIView <UITextInput>
@property(nonatomic, strong) NSMutableString *text;
@end
@implementation OwnText { UITextInputStringTokenizer *_tokenizer; }
@synthesize selectedTextRange = _selectedTextRange, markedTextStyle, inputDelegate;
- (BOOL)canBecomeFirstResponder { return YES; }
- (BOOL)hasText { return _text.length > 0; }
- (void)insertText:(NSString *)t { OwnRange *r = (OwnRange *)self.selectedTextRange; [_text replaceCharactersInRange:NSMakeRange(r.a, r.b - r.a) withString:t]; self.selectedTextRange = Span(r.a + t.length, r.a + t.length); }
- (void)deleteBackward {}
- (UITextPosition *)beginningOfDocument { return At(0); }
- (UITextPosition *)endOfDocument { return At(_text.length); }
- (NSString *)textInRange:(UITextRange *)r { OwnRange *o = (OwnRange *)r; return [_text substringWithRange:NSMakeRange(o.a, o.b - o.a)]; }
- (void)replaceRange:(UITextRange *)r withText:(NSString *)t {}
- (UITextRange *)textRangeFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return Span([(OwnPosition *)a i], [(OwnPosition *)b i]); }
- (UITextPosition *)positionFromPosition:(UITextPosition *)p offset:(NSInteger)o { NSInteger i = [(OwnPosition *)p i] + o; return i < 0 || i > (NSInteger)_text.length ? nil : At(i); }
- (UITextPosition *)positionFromPosition:(UITextPosition *)p inDirection:(UITextLayoutDirection)d offset:(NSInteger)o { return [self positionFromPosition:p offset:d == UITextLayoutDirectionLeft ? -o : o]; }
- (NSComparisonResult)comparePosition:(UITextPosition *)a toPosition:(UITextPosition *)b { NSInteger x = [(OwnPosition *)a i], y = [(OwnPosition *)b i]; return x < y ? NSOrderedAscending : x > y ? NSOrderedDescending : NSOrderedSame; }
- (NSInteger)offsetFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return [(OwnPosition *)b i] - [(OwnPosition *)a i]; }
- (UITextRange *)markedTextRange { return nil; }
- (void)setMarkedText:(NSString *)t selectedRange:(NSRange)r {}
- (void)unmarkText {}
- (CGRect)caretRectForPosition:(UITextPosition *)p { return CGRectMake([(OwnPosition *)p i] * 10, 0, 2, 20); }
- (CGRect)firstRectForRange:(UITextRange *)r { OwnRange *o = (OwnRange *)r; return CGRectMake(o.a * 10, 0, (o.b - o.a) * 10, 20); }
- (NSArray *)selectionRectsForRange:(UITextRange *)r { OwnRect *o = [OwnRect new]; o->at = [self firstRectForRange:r]; return @[ o ]; }
- (UITextPosition *)closestPositionToPoint:(CGPoint)p { return At(MAX(0, MIN((NSInteger)_text.length, (NSInteger)round(p.x / 10)))); }
- (UITextPosition *)closestPositionToPoint:(CGPoint)p withinRange:(UITextRange *)r { return [self closestPositionToPoint:p]; }
- (UITextRange *)characterRangeAtPoint:(CGPoint)p { return nil; }
- (id<UITextInputTokenizer>)tokenizer { if (!_tokenizer) _tokenizer = [[UITextInputStringTokenizer alloc] initWithTextInput:self]; return _tokenizer; }
@end
@interface DocumentPage : UIViewController <UIViewControllerTransitioningDelegate>
@property(nonatomic) UIDocumentBrowserTransitionController *move;
@end
@implementation DocumentPage
- (id<UIViewControllerAnimatedTransitioning>)animationControllerForPresentedController:(UIViewController *)a presentingController:(UIViewController *)b sourceController:(UIViewController *)c { return _move; }
- (id<UIViewControllerAnimatedTransitioning>)animationControllerForDismissedController:(UIViewController *)a { return _move; }
@end
@interface BrowserWatcher : NSObject <UIDocumentBrowserViewControllerDelegate, UITextInteractionDelegate>
@property(nonatomic) NSURL *picked, *made, *landed;
@property(nonatomic) NSInteger begun, ended;
@end
@implementation BrowserWatcher
- (void)documentBrowser:(UIDocumentBrowserViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)u { _picked = u.firstObject; }
- (void)documentBrowser:(UIDocumentBrowserViewController *)c didRequestDocumentCreationWithHandler:(void (^)(NSURL *, UIDocumentBrowserImportMode))h { h(_made, UIDocumentBrowserImportModeMove); }
- (void)documentBrowser:(UIDocumentBrowserViewController *)c didImportDocumentAtURL:(NSURL *)a toDestinationURL:(NSURL *)b { _landed = b; }
- (void)interactionWillBegin:(UITextInteraction *)i { _begun++; }
- (void)interactionDidEnd:(UITextInteraction *)i { _ended++; }
@end
static void TestOwnText(NSString *dir) {
  UIViewController *was = gWindow.rootViewController, *c = [UIViewController new];
  c.view.backgroundColor = UIColor.systemBackgroundColor;
  gWindow.rootViewController = c;
  BrowserWatcher *w = [BrowserWatcher new];
  OwnText *t = [[OwnText alloc] initWithFrame:CGRectMake(40, 200, 300, 20)];
  t.text = [@"hello brave world" mutableCopy];
  [c.view addSubview:t];
  UITextInteraction *i = [UITextInteraction textInteractionForMode:UITextInteractionModeEditable];
  i.textInput = t;
  i.delegate = w;
  [t addInteraction:i];
  SIMHostAdvance(0.3);
  CHECK(t.subviews.count == 0 && i.gesturesForFailureRequirements.count > 0);
  SIMHostTap(CGPointMake(40 + 71, 210));
  SIMHostAdvance(0.8);
  OwnRange *r = (OwnRange *)t.selectedTextRange;
  CHECK(t.isFirstResponder && r.a == 7 && r.b == 7 && w.begun == 1 && w.ended == 1);
  CHECK(t.subviews.count == 1);
  NEAR(t.subviews.firstObject.frame.origin.x, 70, 0.1);
  SIMHostType(@"xy");
  SIMHostAdvance(0.3);
  CHECK([t.text isEqualToString:@"hello bxyrave world"]);
  NEAR(t.subviews.firstObject.frame.origin.x, 90, 0.1);
  SIMHostTap(CGPointMake(40 + 81, 210));
  SIMHostTap(CGPointMake(40 + 81, 210));
  SIMHostAdvance(0.5);
  r = (OwnRange *)t.selectedTextRange;
  CHECK(r.a == 6 && r.b == 13 && t.subviews.count == 1);
  NEAR(t.subviews.firstObject.subviews.firstObject.frame.size.width, 70, 0.1);
  WriteOutput(dir, @"own-text");
  // Its end is dragged to the end of the text, and back past the start.
  UITextSelectionDisplayInteraction *shown = nil;
  for (id one in t.interactions) if ([one isKindOfClass:[UITextSelectionDisplayInteraction class]]) shown = one;
  CHECK(shown.handleViews.count == 2 && shown.handleViews[1].window && shown.handleViews[0].direction == NSDirectionalRectEdgeTop);
  void (^drag)(CGFloat) = ^(CGFloat by) {
    CGPoint from = shown.handleViews[1].center;
    SIMHostTouch(UITouchPhaseBegan, 0, from);
    for (int k = 1; k <= 10; k++) { SIMHostAdvance(1 / 60.0); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(from.x + by * k / 10, from.y)); }
    SIMHostTouch(UITouchPhaseEnded, 0, CGPointMake(from.x + by, from.y));
    SIMHostAdvance(0.1);
  };
  drag(-30);
  r = (OwnRange *)t.selectedTextRange;
  CHECK(r.a == 6 && r.b == 10, "%ld %ld", (long)r.a, (long)r.b);
  drag(-200);
  r = (OwnRange *)t.selectedTextRange;
  CHECK(r.a == 6 && r.b == 7, "%ld %ld", (long)r.a, (long)r.b);
  UIView *handle = shown.handleViews[0];
  [t removeInteraction:i];
  CHECK(!handle.superview);
  [t resignFirstResponder];
  [t removeFromSuperview];
  SIMHostAdvance(0.8);

  NSFileManager *m = NSFileManager.defaultManager;
  w.made = [NSURL fileURLWithPath:[Scratch() stringByAppendingPathComponent:@"Fresh note.txt"]];
  [@"hi" writeToURL:w.made atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  UIDocumentBrowserViewController *b = [[UIDocumentBrowserViewController alloc] initForOpeningContentTypes:nil];
  b.delegate = w;
  gWindow.rootViewController = b;
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(365, 81));
  SIMHostAdvance(0.5);
  CHECK(w.landed && [m fileExistsAtPath:w.landed.path] && ![m fileExistsAtPath:w.made.path] && SIMHostFindElement(@"Fresh note"));
  WriteOutput(dir, @"document-browser");
  // Opens out of its row, and closes again.
  NSURL *note = w.landed;
  UIDocumentBrowserTransitionController *move = [b transitionControllerForDocumentAtURL:note];
  move.loadingProgress = [NSProgress progressWithTotalUnitCount:10];
  SIMHostAdvance(0.2);
  CHECK(move.loadingProgress);
  move.loadingProgress.completedUnitCount = 10;
  move.loadingProgress = nil;
  DocumentPage *page = [DocumentPage new];
  page.move = move;
  page.modalPresentationStyle = UIModalPresentationFullScreen;
  page.transitioningDelegate = page;
  page.view.backgroundColor = UIColor.redColor;
  [b presentViewController:page animated:YES completion:nil];
  SIMHostAdvance(0.01);
  SIMHostAdvance(0.19);
  CGFloat half = page.view.superview.layer.presentationLayer.opacity;  // the page and its shadow move
  CHECK(half > 0.05 && half < 0.95);
  SIMHostAdvance(0.5);
  CHECK(b.presentedViewController == page && page.view.window && page.view.alpha == 1 && CGRectEqualToRect(page.view.frame, gWindow.bounds));
  [page dismissViewControllerAnimated:YES completion:nil];
  SIMHostAdvance(0.7);
  CHECK(!b.presentedViewController && !page.view.window && b.view.window);
  __block NSURL *second = nil;
  [b importDocumentAtURL:note nextToDocumentAtURL:note mode:UIDocumentBrowserImportModeCopy completionHandler:^(NSURL *u, NSError *e) { second = u; }];
  CHECK([second.lastPathComponent hasPrefix:@"Fresh note "] && [m fileExistsAtPath:second.path]);
  [m removeItemAtURL:second error:NULL];
  __block NSArray *given = nil;
  UIDocumentBrowserAction *act = [[UIDocumentBrowserAction alloc] initWithIdentifier:@"x" localizedTitle:@"Print it" availability:UIDocumentBrowserActionAvailabilityMenu handler:^(NSArray *u) { given = u; }];
  b.customActions = @[ act ];
  [b revealDocumentAtURL:note importIfNeeded:NO completion:nil];
  SIMHostAdvance(0.1);
  id<UITableViewDelegate> rows = (id)b;
  CHECK([rows tableView:(id)gWindow contextMenuConfigurationForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0] point:CGPointZero]);
  CHECK(b.allowedContentTypes.count == 0 && [b.localizedCreateDocumentActionTitle isEqual:@"Create Document"]);
  [m removeItemAtURL:note error:NULL];
  UIView *v = [UIView new];
  v.hoverStyle = [UIHoverStyle styleWithShape:UIShape.capsuleShape];
  CHECK(v.hoverStyle.shape && v.hoverStyle.enabled);
  gWindow.rootViewController = was;
  SIMHostAdvance(0.3);
}

// An animation of a name that only the app knows moves nothing, and still ends.
@interface EndWatcher : NSObject <CAAnimationDelegate>
@property(nonatomic) int begun, ended, finished;
@end
@implementation EndWatcher
- (void)animationDidStart:(CAAnimation *)a { _begun++; }
- (void)animationDidStop:(CAAnimation *)a finished:(BOOL)f { _ended++; _finished += f; }
@end
static void TestOwnAnimationName(void) {
  UIView *v = Block(gWindow.rootViewController.view, 100, 100, 50);
  EndWatcher *w = [EndWatcher new];
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"myOwnThing"];
  a.fromValue = @0; a.toValue = @1; a.duration = 0.4; a.delegate = w;
  [v.layer addAnimation:a forKey:@"own"];
  SIMHostAdvance(0.2);
  CHECK(w.begun == 1 && w.ended == 0 && [v.layer animationForKey:@"own"] && v.layer.presentationLayer.opacity == 1);
  SIMHostAdvance(0.4);
  CHECK(w.ended == 1 && w.finished == 1 && ![v.layer animationForKey:@"own"]);
  [v.layer addAnimation:a forKey:@"own"];
  SIMHostAdvance(0.1);
  [v.layer removeAnimationForKey:@"own"];
  SIMHostAdvance(0.1);
  CHECK(w.ended == 2 && w.finished == 1);
  [v removeFromSuperview];
}

// PDF files: pages of their own sizes, colours, a link and a destination. pdftoppm and pdfinfo can check the file by hand.
static void TestPDF(NSString *dir) {
  UIGraphicsPDFRendererFormat *f = [UIGraphicsPDFRendererFormat new];
  f.documentInfo = @{@"kCGPDFContextTitle" : @"Café plan", @"kCGPDFContextAuthor" : @"A"};
  UIGraphicsPDFRenderer *r = [[UIGraphicsPDFRenderer alloc] initWithBounds:CGRectMake(0, 0, 200, 300) format:f];
  CGContextRef before = UIGraphicsGetCurrentContext();
  __block CGRect second = CGRectZero;
  NSData *d = [r PDFDataWithActions:^(UIGraphicsPDFRendererContext *c) {
    [c beginPage];
    [UIColor.redColor setFill];
    [c fillRect:CGRectMake(0, 0, 100, 50)];
    [@"Hello" drawAtPoint:CGPointMake(20, 100) withAttributes:@{NSFontAttributeName : [UIFont systemFontOfSize:30]}];
    [c setURL:[NSURL URLWithString:@"https://example.com/a?b=(1)"] forRect:CGRectMake(20, 100, 80, 40)];
    [c setDestinationWithName:@"end" forRect:CGRectMake(0, 0, 100, 50)];
    [c beginPageWithBounds:CGRectMake(10, 10, 400, 100) pageInfo:@{}];
    second = c.pdfContextBounds;
    [UIColor.blueColor setFill];
    [c fillRect:CGRectMake(10, 10, 40, 40)];
    [c addDestinationWithName:@"end" atPoint:CGPointMake(10, 60)];
  }];
  CHECK(UIGraphicsGetCurrentContext() == before && CGRectEqualToRect(second, CGRectMake(10, 10, 400, 100)));
  NSString *text = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
  CHECK([text hasPrefix:@"%PDF-1."] && [text containsString:@"%%EOF"] && [text containsString:@"/Count 2"] && [text containsString:@"/FlateDecode"]);
  CHECK([text containsString:@"/MediaBox [0 0 200 300]"] && [text containsString:@"/MediaBox [0 0 400 100]"]);
  CHECK([text containsString:@"/Rect [20 160 100 200]"] && [text containsString:@"/XYZ 0 50 0"]);
  CHECK([text containsString:@"/ToUnicode"] && ![text containsString:@"/Subtype /Image"]);  // real text and shapes
  [d writeToFile:[dir stringByAppendingPathComponent:@"pages.pdf"] atomically:YES];
  // The functions, with the default page size.
  NSMutableData *m = [NSMutableData new];
  UIGraphicsBeginPDFContextToData(m, CGRectZero, nil);
  UIGraphicsBeginPDFPageWithInfo(CGRectMake(0, 0, 50, 50), nil);
  UIRectFill(CGRectMake(0, 0, 10, 10));
  UIGraphicsBeginPDFPage();
  CHECK(CGRectEqualToRect(UIGraphicsGetPDFContextBounds(), CGRectMake(0, 0, 612, 792)));
  UIGraphicsEndPDFContext();
  CHECK(m.length > 500 && UIGraphicsGetCurrentContext() == before);
  UIGraphicsEndPDFContext();
}

// TextKit 2: ranges, paragraphs, fragments, lines, segments, moves of the selection, and views in the text.
@interface TK2Fragment : NSTextLayoutFragment
@end
@implementation TK2Fragment
@end
@interface TK2Provider : NSTextAttachmentViewProvider
@end
@implementation TK2Provider
- (void)loadView { UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 30)]; v.backgroundColor = UIColor.greenColor; self.view = v; }
@end
@interface TK2Delegate : NSObject <NSTextLayoutManagerDelegate, NSTextContentStorageDelegate, NSTextViewportLayoutControllerDelegate>
@property(nonatomic) int surfaces;
@property(nonatomic) BOOL red;
@end
@implementation TK2Delegate
- (NSTextLayoutFragment *)textLayoutManager:(NSTextLayoutManager *)m textLayoutFragmentForLocation:(id<NSTextLocation>)l inTextElement:(NSTextElement *)e { return [[TK2Fragment alloc] initWithTextElement:e range:e.elementRange]; }
- (NSTextParagraph *)textContentStorage:(NSTextContentStorage *)s textParagraphWithRange:(NSRange)r {
  if (!_red || r.location) return nil;
  NSMutableAttributedString *t = [[s.textStorage attributedSubstringFromRange:r] mutableCopy];
  [t addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:40] range:NSMakeRange(0, r.length)];
  return [[NSTextParagraph alloc] initWithAttributedString:t];
}
- (CGRect)viewportBoundsForTextViewportLayoutController:(NSTextViewportLayoutController *)c { return CGRectMake(0, 0, 200, 25); }
- (void)textViewportLayoutController:(NSTextViewportLayoutController *)c configureRenderingSurfaceForTextLayoutFragment:(NSTextLayoutFragment *)f { _surfaces++; }
@end
static void TestTextKit2(NSString *dir) {
  NSTextContentStorage *content = [NSTextContentStorage new];
  NSTextLayoutManager *m = [NSTextLayoutManager new];
  NSTextContainer *box = [[NSTextContainer alloc] initWithSize:CGSizeMake(200, 0)];
  m.textContainer = box;
  [content addTextLayoutManager:m];
  CHECK(m.textContentManager == content && box.textLayoutManager == m && content.primaryTextLayoutManager == m);
  NSDictionary *font = @{NSFontAttributeName : [UIFont systemFontOfSize:17]};
  content.attributedString = [[NSAttributedString alloc] initWithString:@"One two.\nThis paragraph is long enough to need several lines here.\nLast" attributes:font];
  NSUInteger n = content.textStorage.length;
  CHECK([content offsetFromLocation:content.documentRange.location toLocation:content.documentRange.endLocation] == (NSInteger)n);
  NSMutableArray<NSTextLayoutFragment *> *all = [NSMutableArray new];
  [m enumerateTextLayoutFragmentsFromLocation:nil options:NSTextLayoutFragmentEnumerationOptionsEnsuresLayout usingBlock:^(NSTextLayoutFragment *f) { [all addObject:f]; return YES; }];
  CHECK(all.count == 3 && all[0].textLineFragments.count == 1 && all[1].textLineFragments.count >= 2 && all[2].textLineFragments.count == 1);
  NEAR(CGRectGetMaxY(all[0].layoutFragmentFrame), all[1].layoutFragmentFrame.origin.y, 0.01);
  NEAR(all[1].textLineFragments[1].typographicBounds.origin.y, CGRectGetMaxY(all[1].textLineFragments[0].typographicBounds), 1);
  NEAR(all[0].layoutFragmentFrame.origin.x, 5, 0.01);
  NEAR(m.usageBoundsForTextContainer.size.height, CGRectGetMaxY(all[2].layoutFragmentFrame), 0.01);
  NSTextParagraph *first = (NSTextParagraph *)all[0].textElement;
  CHECK([first.attributedString.string isEqualToString:@"One two.\n"] && [content offsetFromLocation:first.paragraphContentRange.location toLocation:first.paragraphContentRange.endLocation] == 8);
  CHECK([m textLayoutFragmentForPosition:CGPointMake(10, all[1].layoutFragmentFrame.origin.y + 3)] == all[1]);
  NSTextLineFragment *line = all[1].textLineFragments[1];
  NSInteger start = (NSInteger)line.characterRange.location;
  NEAR([line locationForCharacterAtIndex:start].x, 0, 0.01);
  CGPoint third = [line locationForCharacterAtIndex:start + 3];
  CHECK(third.x > 5 && [line characterIndexForPoint:CGPointMake(third.x + 1, 5)] == start + 3);
  // Segments: one for each line that a range touches.
  id<NSTextLocation> doc = content.documentRange.location;
  NSTextRange *(^range)(NSInteger, NSInteger) = ^(NSInteger a, NSInteger b) { return [[NSTextRange alloc] initWithLocation:[content locationFromLocation:doc withOffset:a] endLocation:[content locationFromLocation:doc withOffset:b]]; };
  CHECK(range(5, 2) == nil && [range(2, 5) containsLocation:range(4, 4).location] && ![range(2, 5) containsLocation:range(5, 5).location]);
  CHECK([[range(2, 5) textRangeByIntersectingWithTextRange:range(4, 9)] isEqual:range(4, 5)] && [[range(2, 5) textRangeByFormingUnionWithTextRange:range(4, 9)] isEqual:range(2, 9)]);
  __block int segments = 0;
  __block CGRect wide = CGRectZero;
  [m enumerateTextSegmentsInRange:range(4, 12) type:NSTextLayoutManagerSegmentTypeSelection options:0 usingBlock:^(NSTextRange *r, CGRect f, CGFloat base, NSTextContainer *c) { if (!segments++) wide = f; return YES; }];
  CHECK(segments == 2);
  NEAR(CGRectGetMaxX(wide), 195, 0.01);
  // The selection moves by characters, words, lines and paragraphs.
  NSTextSelectionNavigation *go = m.textSelectionNavigation;
  NSTextSelection *at = [[NSTextSelection alloc] initWithLocation:doc affinity:NSTextSelectionAffinityDownstream];
  NSTextSelection *(^move)(NSTextSelection *, NSTextSelectionNavigationDirection, NSTextSelectionNavigationDestination, BOOL) = ^(NSTextSelection *s, NSTextSelectionNavigationDirection d, NSTextSelectionNavigationDestination to, BOOL e) { return [go destinationSelectionForTextSelection:s direction:d destination:to extending:e confined:NO]; };
  at = move(at, NSTextSelectionNavigationDirectionForward, NSTextSelectionNavigationDestinationWord, YES);
  CHECK([at.textRanges[0] isEqual:range(0, 3)]);
  at = move(at, NSTextSelectionNavigationDirectionForward, NSTextSelectionNavigationDestinationCharacter, NO);
  CHECK([at.textRanges[0] isEqual:range(3, 3)]);
  at = move(at, NSTextSelectionNavigationDirectionForward, NSTextSelectionNavigationDestinationLine, NO);
  CHECK([at.textRanges[0] isEqual:range(8, 8)]);
  at = move(at, NSTextSelectionNavigationDirectionBackward, NSTextSelectionNavigationDestinationCharacter, YES);
  at = move(at, NSTextSelectionNavigationDirectionBackward, NSTextSelectionNavigationDestinationCharacter, YES);
  CHECK([at.textRanges[0] isEqual:range(6, 8)]);
  at = move(at, NSTextSelectionNavigationDirectionForward, NSTextSelectionNavigationDestinationCharacter, YES);
  CHECK([at.textRanges[0] isEqual:range(7, 8)]);
  at = move([[NSTextSelection alloc] initWithLocation:doc affinity:NSTextSelectionAffinityDownstream], NSTextSelectionNavigationDirectionDown, NSTextSelectionNavigationDestinationCharacter, NO);
  CHECK([at.textRanges[0] isEqual:range(9, 9)]);
  CHECK(([[go deletionRangesForTextSelection:at direction:NSTextSelectionNavigationDirectionBackward destination:NSTextSelectionNavigationDestinationCharacter allowsDecomposition:NO] isEqual:@[ range(8, 9) ]]));
  NSTextSelection *word = [go textSelectionForSelectionGranularity:NSTextSelectionGranularityWord enclosingPoint:CGPointMake(50, 5) inContainerAtLocation:doc];
  CHECK([word.textRanges[0] isEqual:range(4, 7)]);
  // Delegates: another class of fragment, another look for a paragraph, and only what is in the viewport.
  TK2Delegate *d = [TK2Delegate new];
  m.delegate = d; content.delegate = d; d.red = YES;
  m.textViewportLayoutController.delegate = d;
  double was = m.usageBoundsForTextContainer.size.height;
  __block int edits = 0;
  [content performEditingTransactionUsingBlock:^{ edits++; CHECK(content.hasEditingTransaction); [content.textStorage replaceCharactersInRange:NSMakeRange(n, 0) withString:@"!"]; }];
  CHECK(edits == 1 && m.usageBoundsForTextContainer.size.height > was + 15 && [[m textLayoutFragmentForLocation:doc] isKindOfClass:TK2Fragment.class]);
  [m.textViewportLayoutController layoutViewport];
  CHECK(d.surfaces == 1 && [m.textViewportLayoutController.viewportRange isEqual:range(0, 9)]);
  d.red = NO;
  [m invalidateLayoutForRange:content.documentRange];
  // Drawing, with a colour that only this layout has, and an attachment that is a view.
  [NSTextAttachment registerTextAttachmentViewProviderClass:TK2Provider.class forFileType:@"test.box"];
  NSTextAttachment *a = [[NSTextAttachment alloc] initWithData:nil ofType:@"test.box"];
  [content performEditingTransactionUsingBlock:^{ [content.textStorage appendAttributedString:[NSAttributedString attributedStringWithAttachment:a]]; }];
  [m addRenderingAttribute:NSForegroundColorAttributeName value:UIColor.redColor forTextRange:range(4, 7)];
  CHECK(![content.textStorage attribute:NSForegroundColorAttributeName atIndex:4 effectiveRange:NULL]);
  NSTextLayoutFragment *last = [m textLayoutFragmentForLocation:range((NSInteger)n + 1, (NSInteger)n + 1).location];
  CHECK(last.textAttachmentViewProviders.count == 1 && last.textAttachmentViewProviders[0].view.bounds.size.width == 40);
  CGRect place = [last frameForTextAttachmentAtLocation:range((NSInteger)n + 1, (NSInteger)n + 1).location];
  CHECK(place.size.width == 40 && place.size.height == 30 && place.origin.x > 20);
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new];
  f.scale = 2;
  UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 160) format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    [UIColor.whiteColor setFill]; [c fillRect:CGRectMake(0, 0, 200, 160)];
    [m enumerateTextLayoutFragmentsFromLocation:nil options:0 usingBlock:^(NSTextLayoutFragment *x) {
      [x drawAtPoint:x.layoutFragmentFrame.origin inContext:c.CGContext];
      return YES;
    }];
    [UIColor.greenColor setFill]; [c fillRect:CGRectOffset(place, last.layoutFragmentFrame.origin.x, last.layoutFragmentFrame.origin.y)];
  }];
  [UIImagePNGRepresentation(i) writeToFile:[dir stringByAppendingPathComponent:@"textkit2.png"] atomically:YES];
  // A text view shows the same kind of attachment, and takes the view away with it.
  UITextView *v = [[UITextView alloc] initWithFrame:CGRectMake(20, 100, 300, 200)];
  NSMutableAttributedString *t = [[NSMutableAttributedString alloc] initWithString:@"A box: " attributes:font];
  [t appendAttributedString:[NSAttributedString attributedStringWithAttachment:a]];
  v.attributedText = t;
  [gWindow.rootViewController.view addSubview:v];
  SIMHostAdvance(0.1);
  UIView *(^green)(void) = ^UIView * { for (UIView *x in v.subviews) if ([x.backgroundColor isEqual:UIColor.greenColor]) return x; return nil; };
  CHECK(green() && green().frame.size.width == 40 && green().frame.origin.x > 40 && v.contentSize.height > 45);
  double x = green().frame.origin.x;
  WriteOutput(dir, @"textkit2-view");
  [v.textStorage replaceCharactersInRange:NSMakeRange(0, 2) withString:@""];
  SIMHostAdvance(0.1);
  CHECK(green().frame.origin.x < x - 5);
  v.text = @"None";
  SIMHostAdvance(0.1);
  CHECK(!green());
  [v removeFromSuperview];
}

// Right to left: the direction itself, then whole screens to look at.
@interface Shelf : NSObject <UICollectionViewDataSource>
@end
@implementation Shelf
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return 6; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *c = [v dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:p];
  c.backgroundColor = UIColor.systemBlueColor;
  return c;
}
@end
static void TestRightToLeft(NSString *dir) {
  SIMHostSetRightToLeft(YES);
  UIView *root = FreshRoot();
  UIView *box = [[UIView alloc] initWithFrame:CGRectMake(50, 100, 200, 100)];
  [root addSubview:box];
  UIView *a = [UIView new], *b = [UIView new];
  for (UIView *v in @[ a, b ]) { v.translatesAutoresizingMaskIntoConstraints = NO; [box addSubview:v]; }
  [NSLayoutConstraint activateConstraints:@[
    [a.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:10], [a.widthAnchor constraintEqualToConstant:30], [a.heightAnchor constraintEqualToConstant:20], [a.topAnchor constraintEqualToAnchor:box.topAnchor],
    [b.leadingAnchor constraintEqualToAnchor:a.trailingAnchor constant:8], [b.trailingAnchor constraintLessThanOrEqualToAnchor:box.trailingAnchor], [b.widthAnchor constraintEqualToConstant:40], [b.heightAnchor constraintEqualToConstant:20], [b.leftAnchor constraintGreaterThanOrEqualToAnchor:box.leftAnchor], [b.topAnchor constraintEqualToAnchor:box.topAnchor],
  ]];
  SIMHostAdvance(0.1);
  CHECK(CGRectEqualToRect(a.frame, CGRectMake(160, 0, 30, 20)) && CGRectEqualToRect(b.frame, CGRectMake(112, 0, 40, 20)), "%@ %@", NSStringFromCGRect(a.frame), NSStringFromCGRect(b.frame));
  box.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
  SIMHostAdvance(0.1);
  CHECK(a.frame.origin.x == 10 && b.frame.origin.x == 48);
  box.semanticContentAttribute = UISemanticContentAttributeUnspecified;
  UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ [UILabel new], [UILabel new] ]];
  ((UILabel *)stack.arrangedSubviews[0]).text = @"One"; ((UILabel *)stack.arrangedSubviews[1]).text = @"Two";
  stack.frame = CGRectMake(50, 300, 200, 30); [root addSubview:stack];
  SIMHostAdvance(0.1);
  CHECK(stack.arrangedSubviews[0].frame.origin.x > stack.arrangedSubviews[1].frame.origin.x);
  box.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(1, 2, 3, 4);
  CHECK(box.layoutMargins.right == 2 && box.layoutMargins.left == 4 && box.directionalLayoutMargins.leading == 2);
  // Controls follow the finger from the right.
  UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(50, 350, 200, 34)];
  slider.value = 0.25; [root addSubview:slider];
  UISegmentedControl *parts = [[UISegmentedControl alloc] initWithItems:@[ @"A", @"B", @"C" ]];
  parts.frame = CGRectMake(50, 400, 210, 32); parts.selectedSegmentIndex = 1; [root addSubview:parts];
  UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(50, 450, 200, 30)];
  field.placeholder = @"Name"; [root addSubview:field];
  UICollectionViewCompositionalLayout *shelf = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger i, id e) {
    NSCollectionLayoutSize *all = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]];
    NSCollectionLayoutSize *one = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:80] heightDimension:[NSCollectionLayoutDimension absoluteDimension:40]];
    NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:one subitems:@[ [NSCollectionLayoutItem itemWithLayoutSize:all] ]];
    NSCollectionLayoutSection *s = [NSCollectionLayoutSection sectionWithGroup:g];
    s.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
    return s;
  }];
  UICollectionView *grid = [[UICollectionView alloc] initWithFrame:CGRectMake(50, 500, 200, 60) collectionViewLayout:shelf];
  Shelf *shelfItems = [Shelf new];
  grid.dataSource = shelfItems; [grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"c"]; [root addSubview:grid];
  SIMHostAdvance(0.2);
  CGFloat thumb = 250 - 13.5 - 0.25 * (200 - 27);
  SIMHostSwipe(CGPointMake(thumb, 367), CGPointMake(thumb - 60, 367), 0.4); SIMHostAdvance(0.3);
  CHECK(slider.value > 0.5 && slider.value < 0.75, "%f", slider.value);
  SIMHostTap(CGPointMake(80, 416)); SIMHostAdvance(0.4);
  CHECK(parts.selectedSegmentIndex == 2, "%ld", (long)parts.selectedSegmentIndex);
  UIView *first = [grid cellForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  NEAR([first convertRect:first.bounds toView:root].origin.x, 170, 0.5);
  SIMHostSwipe(CGPointMake(100, 520), CGPointMake(200, 520), 0.5); SIMHostAdvance(1);
  UIView *third = [grid cellForItemAtIndexPath:[NSIndexPath indexPathForItem:3 inSection:0]];
  CHECK(third && [third convertRect:third.bounds toView:root].origin.x > 50, "%@", third);
  NSString *out = [dir stringByAppendingPathComponent:@"rtl"];
  [NSFileManager.defaultManager createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:NULL];
  UIViewController *(^nav)(UIViewController *) = ^UIViewController *(UIViewController *v) { return [[UINavigationController alloc] initWithRootViewController:v]; };
  gWindow.rootViewController = nav([ContactList new]); SIMHostAdvance(0.5);
  WriteOutput(out, @"contacts");
  SIMHostTap(CGPointMake(200, 300)); SIMHostAdvance(0.12); WriteOutput(out, @"contacts-push"); SIMHostAdvance(1);
  WriteOutput(out, @"contact");
  UINavigationController *bar = (UINavigationController *)gWindow.rootViewController;
  CHECK(bar.viewControllers.count == 2);
  SIMHostSwipe(CGPointMake(gWindow.bounds.size.width - 4, 500), CGPointMake(60, 500), 0.4); SIMHostAdvance(1);
  CHECK(bar.viewControllers.count == 1, "swiped back from the right");
  gWindow.rootViewController = nav([SettingsList new]); SIMHostAdvance(0.5);
  WriteOutput(out, @"settings");
  gWindow.rootViewController = nav([TextViewController new]); SIMHostAdvance(0.5);
  WriteOutput(out, @"text");
  NSString *file = [NSBundle.mainBundle.executablePath.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"products.json"];
  gWindow.rootViewController = [[StoreTabs alloc] initWithFile:file]; SIMHostAdvance(0.8);
  WriteOutput(out, @"store");
  gWindow.rootViewController = [[CalendarPage alloc] initWithPage:@"inline"]; SIMHostAdvance(0.5);
  WriteOutput(out, @"calendar");
  // The Cancel button moves to the left, and the field makes room for it there.
  UISearchBar *seeker = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 100, 390, 56)];
  [FreshRoot() addSubview:seeker];
  seeker.showsCancelButton = YES; SIMHostAdvance(0.5);
  UITextField *inner = seeker.searchTextField;
  CGRect at = [inner convertRect:inner.bounds toView:seeker];
  CHECK(fabs(CGRectGetMaxX(at) - 382) < 0.5 && at.origin.x > 60, "%@", NSStringFromCGRect(at));
  SIMHostSetRightToLeft(NO);
  FreshRoot();
}
static void TestSmallServices(void) {
  UIView *root = FreshRoot();
  Dragger *d = [Dragger new];
  UIView *a = Block(root, 100, 200, 80);
  a.userInteractionEnabled = YES; [a addInteraction:[[UIDragInteraction alloc] initWithDelegate:d]];
  __block int pressed = 0, opened = 0;
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  b.frame = CGRectMake(200, 480, 160, 60); [b setTitle:@"Folder" forState:UIControlStateNormal];
  [b addAction:[UIAction actionWithHandler:^(UIAction *x) { pressed++; }] forControlEvents:UIControlEventTouchUpInside];
  b.springLoaded = YES; [root addSubview:b];
  CHECK(b.springLoaded && b.interactions.count == 1);
  UIView *c = Block(root, 100, 600, 80);
  c.userInteractionEnabled = YES;
  __block CGPoint where = CGPointZero;
  [c addInteraction:[[UISpringLoadedInteraction alloc] initWithActivationHandler:^(UISpringLoadedInteraction *i, id<UISpringLoadedInteractionContext> x) { opened++; where = [x locationInView:i.view]; }]];
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(100, 200)); SIMHostAdvance(0.8);
  SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(200, 400)); SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(280, 510)); SIMHostAdvance(0.5);
  CHECK(pressed == 0);  // not yet
  SIMHostAdvance(1.5);
  CHECK(pressed == 1, "%d", pressed);  // and only once
  SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(110, 600)); SIMHostAdvance(1.5);
  CHECK(opened == 1 && where.x == 50 && pressed == 1, "%d %f", opened, where.x);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(110, 600)); SIMHostAdvance(0.6);
  b.springLoaded = NO;
  CHECK(!b.interactions.count);
  UIActivityItemsConfiguration *k = [[UIActivityItemsConfiguration alloc] initWithSimItems:@[ @"Text" ]];
  k.metadataProvider = ^id(UIActivityItemsConfigurationMetadataKey key) { return [key isEqual:UIActivityItemsConfigurationMetadataKeyTitle] ? @"Mine" : nil; };
  root.activityItemsConfiguration = k;
  UIActivityViewController *v = [[UIActivityViewController alloc] initWithActivityItemsConfiguration:root.activityItemsConfiguration];
  CHECK([v.title isEqual:@"Mine"] && k.supportedInteractions.count == 2);
  CHECK(CGSizeEqualToSize(UIScreen.mainScreen.currentMode.size, UIScreen.mainScreen.nativeBounds.size) && UIScreen.mainScreen.availableModes.count == 1);
  UIEventAttributionView *over = [[UIEventAttributionView alloc] initWithFrame:b.frame];
  [root addSubview:over];
  CHECK([root hitTest:b.center withEvent:nil] == b);
}
static void TestTextDragging(NSString *dir) {
  UIView *root = FreshRoot();
  UITextView *t = [[UITextView alloc] initWithFrame:CGRectMake(20, 120, 340, 120)];
  t.font = [UIFont systemFontOfSize:20]; t.text = @"wonderful days and nights"; [root addSubview:t];
  UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(20, 300, 340, 40)];
  f.borderStyle = UITextBorderStyleRoundedRect; f.text = @"Hello"; [root addSubview:f];
  SIMHostAdvance(0.2);
  [t becomeFirstResponder]; SIMHostAdvance(0.6);
  t.selectedRange = NSMakeRange(0, 15); SIMHostAdvance(0.2);
  CGPoint (^at)(NSInteger) = ^CGPoint(NSInteger i) { CGRect r = [t caretRectForPosition:[t positionFromPosition:t.beginningOfDocument offset:i]]; return [t convertPoint:CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r)) toView:nil]; };
  CHECK(t.textDragInteraction.enabled && !t.textDragActive && t.textDropInteraction.view == t);
  // Within the view it moves.
  __weak UITextView *wt = t;
  Carried(at(7), at(19), ^{ CHECK(wt.textDragActive && wt.textDropActive); WriteOutput(dir, @"text-drag"); });
  CHECK([t.text isEqual:@"and wonderful days nights"], "%@", t.text);
  CHECK(NSEqualRanges(t.selectedRange, NSMakeRange(4, 15)) && !t.textDragActive);
  // Into another it is copied.
  CGRect box = [f convertRect:f.bounds toView:nil];
  Carried(at(11), CGPointMake(CGRectGetMaxX(box) - 20, CGRectGetMidY(box)), nil);
  CHECK([f.text isEqual:@"Hellowonderful days "] && [t.text isEqual:@"and wonderful days nights"], "%@ | %@", f.text, t.text);
  CHECK(f.isFirstResponder);
  // Not into itself, not when it is off, and not into text that can't be edited.
  [t becomeFirstResponder]; t.selectedRange = NSMakeRange(0, 19); SIMHostAdvance(0.5);
  Carried(at(9), at(14), nil);
  CHECK([t.text isEqual:@"and wonderful days nights"], "%@", t.text);
  f.enabled = NO;
  Carried(at(9), CGPointMake(CGRectGetMaxX(box) - 20, CGRectGetMidY(box)), nil);
  CHECK([f.text isEqual:@"Hellowonderful days "], "%@", f.text);
  [root removeFromSuperview];
  FreshRoot();
}
static void TestSearch(NSString *dir) {
  RowsSource *rows = [RowsSource new];
  ScopeHeard *heard = [ScopeHeard new];
  UITableViewController *page = RowsPage(@"Fruit", rows), *results = RowsPage(@"Results", rows);
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  n.navigationBar.prefersLargeTitles = YES;
  UISearchController *find = [[UISearchController alloc] initWithSearchResultsController:results];
  find.searchResultsUpdater = heard; find.searchBar.delegate = heard;
  find.searchBar.scopeButtonTitles = @[ @"All", @"Red" ];
  page.navigationItem.searchController = find;
  gWindow.rootViewController = n; SIMHostAdvance(0.5);
  CGFloat title = CGRectGetMaxY(n.navigationBar.frame);
  CHECK(find.searchBar.alpha < 0.01 && !SIMHostFindElement(@"Search"));
  WriteOutput(dir, @"search-folded");
  // A small pull shows it, and it stays.
  SIMHostSwipe(CGPointMake(200, 400), CGPointMake(200, 460), 0.4); SIMHostAdvance(1.5);
  NEAR(CGRectGetMaxY(n.navigationBar.frame), title + 52, 0.5);
  NEAR(find.searchBar.alpha, 1, 0.01);
  WriteOutput(dir, @"search-open");
  // Scrolling folds the field first, then the title.
  SIMHostSwipe(CGPointMake(200, 500), CGPointMake(200, 440), 1); SIMHostAdvance(1.5);
  NEAR(CGRectGetMaxY(n.navigationBar.frame), title, 0.5);
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 300), 0.3); SIMHostAdvance(2);
  CHECK(CGRectGetMaxY(n.navigationBar.frame) < title - 40);
  page.tableView.contentOffset = CGPointMake(0, -page.tableView.adjustedContentInset.top - [[page.tableView valueForKey:@"simTopSlack"] doubleValue]); SIMHostAdvance(0.3);
  // Searching dims the page until there is text, then shows the results.
  SIMHostTap(CGPointMake(200, CGRectGetMidY([find.searchBar convertRect:find.searchBar.bounds toView:nil]))); SIMHostAdvance(1);
  CHECK(find.active && !find.searchBar.showsScopeBar && !results.viewIfLoaded.window);  // the scopes wait for text
  WriteOutput(dir, @"search-dimmed");
  SIMHostType(@"p"); SIMHostType(@"x"); SIMHostAdvance(0.5);
  CHECK([find.searchBar.text caseInsensitiveCompare:@"p"] == NSOrderedSame, "%@", find.searchBar.text);
  CHECK(results.view.window && heard.updates > 1);
  CHECK(find.searchBar.showsScopeBar);
  CGFloat under = CGRectGetMaxY(n.navigationBar.frame);
  NEAR(results.tableView.adjustedContentInset.top, under, 0.5);
  WriteOutput(dir, @"search-results");
  SIMHostTap(Center(@"Red")); SIMHostAdvance(0.5);
  CHECK(heard.scope == 1 && find.searchBar.selectedScopeButtonIndex == 1);
  SIMHostTap(Center(@"Cancel")); SIMHostAdvance(1);
  CHECK(!find.active && !results.view.window && !find.searchBar.showsScopeBar);
  NEAR(CGRectGetMaxY(n.navigationBar.frame), title + 52, 0.5);
  // A tap on the dimmed page ends the search.
  find.active = YES; SIMHostAdvance(1);
  SIMHostTap(CGPointMake(200, 500)); SIMHostAdvance(1);
  CHECK(!find.active);
  find.scopeBarActivation = UISearchControllerScopeBarActivationOnSearchActivation;
  find.active = YES; SIMHostAdvance(1);
  CHECK(find.searchBar.showsScopeBar && find.automaticallyShowsScopeBar);
  find.active = NO; SIMHostAdvance(1);
  CHECK(!find.searchBar.showsScopeBar);
  // Suggestions lie over the results until one is chosen.
  find.active = YES;
  UISearchSuggestionItem *pear = [UISearchSuggestionItem suggestionWithLocalizedSuggestion:@"Pears" descriptionString:@"A fruit" iconImage:[UIImage systemImageNamed:@"leaf"]];
  pear.representedObject = @7;
  find.searchSuggestions = @[ pear, [[UISearchSuggestionItem alloc] initWithLocalizedSuggestion:@"Plums"] ];
  SIMHostAdvance(1);
  CHECK(SIMHostFindElement(@"Pears") && SIMHostFindElement(@"Plums"));
  WriteOutput(dir, @"search-suggestions");
  SIMHostTap(Center(@"Pears")); SIMHostAdvance(1);
  CHECK(!find.searchSuggestions && !SIMHostFindElement(@"Plums") && find.active);
  CHECK([[heard.chosen representedObject] isEqual:@7]);
  find.searchSuggestions = @[ pear ]; SIMHostAdvance(0.5);
  SIMHostType(@"p"); SIMHostAdvance(0.5);
  CHECK(!find.searchSuggestions && !SIMHostFindElement(@"Pears") && results.view.window);
  find.ignoresSearchSuggestionsForSearchBarPlacementStacked = YES;
  find.searchSuggestions = @[ pear ]; SIMHostAdvance(0.5);
  CHECK(!SIMHostFindElement(@"Pears"));
  find.active = NO; SIMHostAdvance(1);
  CHECK(!find.searchSuggestions);
  find.automaticallyShowsScopeBar = NO;
  CHECK(find.scopeBarActivation == UISearchControllerScopeBarActivationManual);
  page.navigationItem.hidesSearchBarWhenScrolling = NO; SIMHostAdvance(0.3);
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 300), 0.3); SIMHostAdvance(2);
  CHECK(find.searchBar.alpha == 1 && SIMHostFindElement(@"Search"));
  // A bar on its own.
  UIView *r = FreshRoot();
  UISearchBar *bar = [UISearchBar new];
  bar.delegate = heard; bar.prompt = @"Find a city"; bar.scopeButtonTitles = @[ @"A", @"B", @"C" ]; bar.showsScopeBar = YES; bar.showsBookmarkButton = YES;
  bar.keyboardType = UIKeyboardTypeEmailAddress; bar.barTintColor = UIColor.systemYellowColor;
  bar.frame = CGRectMake(0, 100, r.bounds.size.width, [bar sizeThatFits:r.bounds.size].height);
  [r addSubview:bar]; SIMHostAdvance(0.2);
  const BOOL now = SIMSystemVersion() >= 26;
  NEAR(bar.bounds.size.height, now ? 129 : 118, 0.1);
  CHECK(bar.searchTextField.keyboardType == UIKeyboardTypeEmailAddress);
  SIMHostTap(Center(@"Bookmarks")); SIMHostTap(Center(@"C")); SIMHostAdvance(0.3);
  CHECK(heard.books == 1 && heard.scope == 2);
  bar.text = @"Oslo"; SIMHostAdvance(0.1);
  CHECK(SIMHostFindElement(@"Bookmarks"));
  WriteOutput(dir, @"search-bar");
}
// Search bars outside of a navigation bar on iOS 27.
static void TestLoneSearchBars(NSString *dir) {
  UIView *r;
  // The same as page search-bars of test app 14, to compare with Apple's pictures.
  r = FreshRoot();
  r.backgroundColor = UIColor.systemBackgroundColor;
  UIView *band = [[UIView alloc] initWithFrame:CGRectMake(0, 420, 402, 400)];
  band.backgroundColor = UIColor.systemTealColor;
  [r addSubview:band];
  UISearchBar *(^add)(CGFloat, NSString *, BOOL, NSString *) = ^(CGFloat y, NSString *name, BOOL minimal, NSString *typed) {
    UISearchBar *b = [UISearchBar new];
    b.placeholder = name; b.searchBarStyle = minimal ? UISearchBarStyleMinimal : UISearchBarStyleDefault;
    if (typed) { b.text = typed; b.showsCancelButton = YES; }
    b.accessibilityIdentifier = name;
    b.frame = CGRectMake(0, y, 402, [b sizeThatFits:CGSizeMake(402, 0)].height);
    [r addSubview:b];
    return b;
  };
  UISearchBar *plain = add(80, @"Default", NO, nil);
  add(150, @"Minimal", YES, nil);
  UISearchBar *cancel = add(220, @"Cancel", NO, @"typed");
  UISearchBar *scopes = add(290, @"Scopes", NO, nil);
  scopes.scopeButtonTitles = @[ @"All", @"Some" ]; scopes.showsScopeBar = YES;
  scopes.frame = CGRectMake(0, 290, 402, [scopes sizeThatFits:CGSizeMake(402, 0)].height);
  add(440, @"Default on teal", NO, nil); add(510, @"Minimal on teal", YES, nil); add(580, @"Cancel on teal", YES, @"typed");
  SIMHostAdvance(0.3);
  Both(dir, @"search-bars");
  NEAR(plain.bounds.size.height, 64, 0.1); NEAR(scopes.bounds.size.height, 111, 0.1);
  CGRect f = [plain.searchTextField convertRect:plain.searchTextField.bounds toView:r];
  NEAR(CGRectGetMidY(f), 112, 0.1); NEAR(f.origin.x, 8, 0.1); NEAR(f.size.width, 386, 0.1);
  NEAR(cancel.searchTextField.bounds.size.width, 331, 0.1);
  CancelHeard *ch = [CancelHeard new];
  cancel.delegate = ch;
  SIMHostTap(CGPointMake(372, 252)); SIMHostAdvance(0.2);
  CHECK(ch.count == 0);  // only while someone types
  SIMHostTap(CGPointMake(150, 252)); SIMHostAdvance(0.5);
  CHECK(cancel.searchTextField.editing);
  SIMHostTap(CGPointMake(372, 252)); SIMHostAdvance(0.2);
  CHECK(ch.count == 1);
  [cancel resignFirstResponder];
  SIMHostTap(CGPointMake(300, 377)); SIMHostAdvance(0.4);
  CHECK(scopes.selectedScopeButtonIndex == 1);
  // The clear button stays after typing, in the bookmark's place.
  plain.showsBookmarkButton = YES; SIMHostAdvance(0.1);
  CHECK(SIMHostFindElement(@"Bookmarks"));
  plain.text = @"Oslo"; SIMHostAdvance(0.1);
  CHECK(!SIMHostFindElement(@"Bookmarks"));
}
static UIImage *Dot(CGFloat w, CGFloat h, UIColor *c) {
  return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(w, h)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [c setFill]; [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, w, h)] fill]; }];
}
@interface IconOnTop : UIButton
@end
@implementation IconOnTop
- (CGRect)imageRectForContentRect:(CGRect)r { return CGRectMake(20, 0, 40, 40); }
- (CGRect)titleRectForContentRect:(CGRect)r { return CGRectMake(0, 50, r.size.width, 20); }
@end
static void TestBarMembers(NSString *dir) {
  UIView *r = FreshRoot();
  UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(20, 100, 300, 34)];
  s.minimumValueImage = [UIImage systemImageNamed:@"speaker"]; s.maximumValueImage = [UIImage systemImageNamed:@"speaker.wave.3"];
  [s setThumbImage:Dot(20, 20, UIColor.redColor) forState:UIControlStateNormal];
  [s setMinimumTrackImage:Dot(8, 8, UIColor.greenColor) forState:UIControlStateNormal];
  [r addSubview:s]; s.value = 0.5; SIMHostAdvance(0.1);
  CGRect track = [s trackRectForBounds:s.bounds];
  CHECK(track.origin.x > 20 && CGRectGetMaxX(track) < 280);
  CGRect thumb = [s thumbRectForBounds:s.bounds trackRect:track value:0.5];
  NEAR(CGRectGetMidX(thumb), CGRectGetMidX(track), 0.5); NEAR(thumb.size.width, 20, 0.1);
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(20 + CGRectGetMidX(thumb), 117));
  for (int i = 1; i <= 10; i++) { SIMHostTouch(UITouchPhaseMoved, 1, CGPointMake(20 + CGRectGetMidX(thumb) + 6 * i, 117)); SIMHostAdvance(0.016); }
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(80 + CGRectGetMidX(thumb), 117));
  NEAR(s.value, 0.5 + 60 / (track.size.width - 18), 0.02);
  UISegmentedControl *g = [[UISegmentedControl alloc] initWithItems:@[ @"One", @"A longer one", @"3" ]];
  g.frame = CGRectMake(20, 160, 300, 32);
  g.apportionsSegmentWidthsByContent = YES; g.selectedSegmentIndex = 1;
  [g setTitleTextAttributes:@{NSForegroundColorAttributeName : UIColor.systemRedColor} forState:UIControlStateSelected];
  [r addSubview:g];
  UISegmentedControl *h = [[UISegmentedControl alloc] initWithItems:@[ @"One", @"Two" ]];
  CHECK(!h.backgroundColor && [h.subviews[0] isKindOfClass:[UIImageView class]] && [h.subviews[1] isKindOfClass:[UIImageView class]] && h.subviews[0].backgroundColor, "the gray of segments can be hidden");
  h.frame = CGRectMake(20, 210, 300, 32);
  [h setWidth:80 forSegmentAtIndex:0]; [h setImage:[UIImage systemImageNamed:@"star"] forSegmentAtIndex:1]; h.selectedSegmentIndex = 0;
  [r addSubview:h];
  SIMHostAdvance(0.2);
  UIView *one = [LabelWith(g, @"One") superview], *longer = [LabelWith(g, @"A longer one") superview];
  CHECK(longer.frame.size.width > one.frame.size.width + 30);
  CHECK([LabelWith(g, @"A longer one").textColor isEqual:UIColor.systemRedColor] && ![LabelWith(g, @"One").textColor isEqual:UIColor.systemRedColor]);
  NEAR([LabelWith(h, @"One") superview].frame.size.width, 80, 1);
  CHECK([h imageForSegmentAtIndex:1] && ![h titleForSegmentAtIndex:1]);
  WriteOutput(dir, @"sliders-segments");
  IconOnTop *top = [IconOnTop buttonWithType:UIButtonTypeCustom];
  [top setTitle:@"Under" forState:UIControlStateNormal]; [top setImage:[UIImage systemImageNamed:@"star"] forState:UIControlStateNormal];
  top.frame = CGRectMake(20, 260, 80, 80); [r addSubview:top]; SIMHostAdvance(0.1);
  CHECK(top.imageView.frame.origin.y == 0 && top.titleLabel.frame.origin.y == 50 && top.titleLabel.frame.size.width == 80);
  // Back buttons and groups.
  RowsSource *rows = [RowsSource new];
  UIViewController *a = [UIViewController new], *b = RowsPage(@"Second", rows);
  a.title = @"First";
  a.navigationItem.backButtonDisplayMode = UINavigationItemBackButtonDisplayModeMinimal;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:a];
  gWindow.rootViewController = n;
  [n pushViewController:b animated:NO]; SIMHostAdvance(0.3);
  CHECK(!SIMHostFindElement(@"First") && SIMHostFindElement(@"Back"));
  a.navigationItem.backButtonDisplayMode = UINavigationItemBackButtonDisplayModeDefault; SIMHostAdvance(0.2);
  CHECK(SIMHostFindElement(@"First") != nil);
  __block int backs = 0;
  b.navigationItem.backAction = [UIAction actionWithHandler:^(UIAction *x) { backs++; }]; SIMHostAdvance(0.2);
  SIMHostTap(Center(@"First")); SIMHostAdvance(1);
  CHECK(backs == 1 && n.topViewController == b);
  UIBarButtonItem *p = [[UIBarButtonItem alloc] initWithTitle:@"P" style:UIBarButtonItemStylePlain target:nil action:NULL], *q = [[UIBarButtonItem alloc] initWithTitle:@"Q" style:UIBarButtonItemStylePlain target:nil action:NULL];
  b.navigationItem.trailingItemGroups = @[ [UIBarButtonItemGroup fixedGroupWithRepresentativeItem:nil items:@[ p, q ]] ]; SIMHostAdvance(0.2);
  CHECK(Center(@"P").x < Center(@"Q").x && [b.navigationItem.rightBarButtonItems isEqual:(@[ q, p ])] && b.navigationItem.trailingItemGroups.count == 1);
  n.hidesBarsOnSwipe = YES;
  SIMHostSwipe(CGPointMake(200, 600), CGPointMake(200, 300), 0.3); SIMHostAdvance(1);
  CHECK(n.navigationBarHidden);
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 500), 0.3); SIMHostAdvance(1);
  CHECK(!n.navigationBarHidden);
  FreshRoot();
}
static UILabel *FindLabel(UIView *v, NSString *text) {
  if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqual:text]) return (UILabel *)v;
  for (UIView *s in v.subviews) { UILabel *l = FindLabel(s, text); if (l) return l; }
  return nil;
}
// The bar at the bottom of a page. The places are Apple's, from test app 14.
static void TestNewToolbar(NSString *dir) {
  UIViewController *page = [UIViewController new];
  page.view.backgroundColor = UIColor.systemOrangeColor;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  UIBarButtonItem *(^symbol)(NSString *, NSString *) = ^(NSString *s, NSString *name) {
    UIBarButtonItem *b = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:s] style:UIBarButtonItemStylePlain target:nil action:nil];
    b.accessibilityLabel = name;
    return b;
  };
  UIBarButtonItem *(^text)(NSString *, UIBarButtonItemStyle) = ^(NSString *s, UIBarButtonItemStyle style) { return [[UIBarButtonItem alloc] initWithTitle:s style:style target:nil action:nil]; };
  NSArray *plain = @[ symbol(@"heart", @"Like"), symbol(@"square.and.arrow.up", @"Share"), UIBarButtonItem.flexibleSpaceItem, text(@"Select", UIBarButtonItemStylePlain), [UIBarButtonItem fixedSpaceItemOfWidth:0], symbol(@"square.and.pencil", @"New") ];
  page.toolbarItems = plain;
  n.toolbarHidden = NO;
  gWindow.rootViewController = n; SIMHostAdvance(0.5);
  CGRect (^place)(NSString *) = ^CGRect(NSString *l) { NSArray *f = SIMHostFindElement(l)[@"frame"]; return f ? CGRectMake([f[0] doubleValue], [f[1] doubleValue], [f[2] doubleValue], [f[3] doubleValue]) : CGRectNull; };
  CHECK(place(@"Like").origin.x == 28 && place(@"Like").origin.y == 798 && fabs(CGRectGetMaxX(place(@"Share")) - 135.7) < 1.5, "%@ %@", NSStringFromCGRect(place(@"Like")), NSStringFromCGRect(place(@"Share")));
  CHECK(CGRectEqualToRect(place(@"New"), CGRectMake(326, 798, 48, 48)) && fabs(CGRectGetMaxX(place(@"Select")) - 314) < 0.01 && fabs(place(@"Select").size.width - 81.3) < 1, "%@ %@", NSStringFromCGRect(place(@"New")), NSStringFromCGRect(place(@"Select")));
  WriteOutput(dir, @"toolbar-glass");
  UILabel *status = [UILabel new];
  status.text = @"2 selected";
  [page setToolbarItems:@[ symbol(@"trash", @"Delete"), UIBarButtonItem.flexibleSpaceItem, [[UIBarButtonItem alloc] initWithCustomView:status], UIBarButtonItem.flexibleSpaceItem, text(@"Done", UIBarButtonItemStyleDone) ] animated:YES];
  for (int i = 0; i < 4; i++) { SIMHostAdvance(0.05); WriteOutput(dir, [NSString stringWithFormat:@"toolbar-glass-%d", i]); }
  SIMHostAdvance(1);
  CHECK(CGRectEqualToRect(place(@"Delete"), CGRectMake(28, 798, 48, 48)) && fabs(CGRectGetMaxX(place(@"Done")) - 374) < 0.01 && fabs(CGRectGetMidX(place(@"2 selected")) - 201) < 0.5, "%@ %@ %@", NSStringFromCGRect(place(@"Delete")), NSStringFromCGRect(place(@"Done")), NSStringFromCGRect(place(@"2 selected")));
  CHECK(CGRectIsNull(place(@"Like")) && CGRectIsNull(place(@"Select")));
  WriteOutput(dir, @"toolbar-glass-done");
  // The search field between two buttons of the toolbar, and a subtitle under the title.
  page.navigationItem.title = @"Unread"; page.navigationItem.subtitle = @"12 articles";
  UISearchController *find = page.navigationItem.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
  page.toolbarItems = @[ symbol(@"trash", @"Delete"), UIBarButtonItem.flexibleSpaceItem, page.navigationItem.searchBarPlacementBarButtonItem, UIBarButtonItem.flexibleSpaceItem, symbol(@"heart", @"Like") ];
  SIMHostAdvance(0.5);
  CGRect field = [find.searchBar convertRect:find.searchBar.bounds toView:nil], title = [FindLabel(n.navigationBar, @"Unread") convertRect:FindLabel(n.navigationBar, @"Unread").bounds toView:nil], under = place(@"12 articles");
  CHECK(CGRectEqualToRect(field, CGRectMake(88, 798, 226, 48)) && place(@"Like").origin.x == 326, "%@ %@", NSStringFromCGRect(field), NSStringFromCGRect(place(@"Like")));
  CHECK(fabs(CGRectGetMinY(under) - CGRectGetMaxY(title)) < 0.01 && fabs(CGRectGetMidX(under) - CGRectGetMidX(title)) < 0.5 && fabs((title.origin.y + CGRectGetMaxY(under)) / 2 - 84) < 1, "%@ %@", NSStringFromCGRect(title), NSStringFromCGRect(under));
  WriteOutput(dir, @"toolbar-glass-search");
  SIMHostSetHardwareKeyboard(NO);
  find.active = YES; SIMHostAdvance(1);
  field = [find.searchBar convertRect:find.searchBar.bounds toView:nil];
  CHECK(field.size.width > 300 && CGRectGetMaxY(field) < 798, "%@", NSStringFromCGRect(field));
  find.active = NO; SIMHostAdvance(1);
  SIMHostSetHardwareKeyboard(YES);
  page.toolbarItems = @[ [[UIBarButtonItem alloc] initWithTitle:@"Select" style:0 target:nil action:nil] ];
  SIMHostAdvance(1);
  CHECK(fabs(CGRectGetMidX(place(@"Select")) - 201) < 0.5, "%@", NSStringFromCGRect(place(@"Select")));
  FreshRoot();
  // An app's own views share glass with symbols and with each other. Numbers from Apple's pictures of test app 14-glass-uikit, page own-views.
  UIBarButtonItem *(^own)(CGFloat, UIColor *) = ^(CGFloat wide, UIColor *c) { UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, wide, 30)]; v.backgroundColor = c; return [[UIBarButtonItem alloc] initWithCustomView:v]; };
  UIViewController *views = [UIViewController new];
  views.toolbarItems = @[ own(30, UIColor.systemOrangeColor), symbol(@"plus", @"Plus"), UIBarButtonItem.flexibleSpaceItem, own(30, UIColor.systemPinkColor), own(40, UIColor.redColor) ];
  UILabel *wide = [UILabel new];
  wide.text = @"A long text at the leading side"; wide.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
  views.navigationItem.title = @"Own";
  views.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:wide];
  views.navigationItem.rightBarButtonItem = own(60, UIColor.systemOrangeColor);
  UINavigationController *holder = [[UINavigationController alloc] initWithRootViewController:views];
  holder.toolbarHidden = NO;
  gWindow.rootViewController = holder; SIMHostAdvance(0.5);
  CGRect (^at)(UIBarButtonItem *) = ^(UIBarButtonItem *i) { return [i.customView convertRect:i.customView.bounds toView:nil]; };
  CHECK(at(views.toolbarItems[0]).origin.x == 37 && at(views.toolbarItems[3]).origin.x == 281 && at(views.toolbarItems[4]).origin.x == 329, "%@ %@", NSStringFromCGRect(at(views.toolbarItems[0])), NSStringFromCGRect(at(views.toolbarItems[3])));
  CHECK(fabs(CGRectGetMaxX(place(@"Plus")) - 129.33) < 0.5, "%@", NSStringFromCGRect(place(@"Plus")));
  CHECK(wide.bounds.size.width >= 240 && CGRectGetMinX([wide convertRect:wide.bounds toView:nil]) == 20, "%@", NSStringFromCGRect(wide.bounds));
  CHECK(SIMGlassBlend(views.toolbarItems[0].customView, UIColor.systemOrangeColor) != SR_BLEND_NORMAL);
  WriteOutput(dir, @"toolbar-glass-own");
  // A button can ask for glass of its own.
  UIBarButtonItem *one = symbol(@"heart", @"One"), *two = symbol(@"square.and.arrow.up", @"Two");
  UIViewController *last = [UIViewController new];
  last.navigationItem.rightBarButtonItems = @[ two, one ];
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:last]; SIMHostAdvance(0.5);
  CGFloat shared = CGRectGetMinX(place(@"Two")) - CGRectGetMaxX(place(@"One"));
  CHECK(one.sharesBackground && !one.hidesSharedBackground, "defaults");
  one.sharesBackground = NO;
  last.navigationItem.rightBarButtonItems = @[ two, one ]; SIMHostAdvance(0.5);
  CGFloat alone = CGRectGetMinX(place(@"Two")) - CGRectGetMaxX(place(@"One"));
  CHECK(alone > shared + 5, "%g %g", shared, alone);
  FreshRoot();
}
// A menu on glass falls out of its button as a drop, and goes back. Compared by hand with the recordings of 09-menus-uikit.
static void TestMenuDrop(void) {
  UIView *root = FreshRoot();
  UIButton *b = [UIButton systemButtonWithPrimaryAction:nil];
  [b setTitle:@"Open" forState:UIControlStateNormal];
  b.frame = CGRectMake(16, 176, 84, 34);
  b.menu = [UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"One" image:nil identifier:nil handler:^(UIAction *a) {}], [UIAction actionWithTitle:@"Two" image:nil identifier:nil handler:^(UIAction *a) {}], [UIAction actionWithTitle:@"Three" image:nil identifier:nil handler:^(UIAction *a) {}] ]];
  b.showsMenuAsPrimaryAction = YES;
  [root addSubview:b]; SIMHostAdvance(0.1);
  __block UIView *card;
  __block __weak void (^again)(UIView *);
  void (^find)(UIView *) = ^(UIView *v) { if ([NSStringFromClass(v.class) isEqual:@"_UIContextMenuView"]) card = v; for (UIView *s in v.subviews) again(s); };
  again = find;
  SIMHostTap(CGPointMake(58, 193)); find(root.window);
  CHECK(card && card.frame.size.width < 125, "%g", card.frame.size.width);
  SIMHostAdvance(0.12);
  CGRect on = card.frame;
  SIMHostAdvance(1);
  CGRect open = card.frame;
  CHECK(on.size.width < open.size.width - 5 && CGRectGetMidY(on) > CGRectGetMidY(open) - 5, "%g %g", CGRectGetMidY(on), CGRectGetMidY(open));
  NEAR(open.size.width, 250, 1.5);
  NEAR(open.origin.y, 176, 1);
  CHECK(b.alpha == 0);
  // Closing in the middle of opening goes on from there, and leaves only the button.
  SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
  CHECK(b.alpha == 1 && !card.superview.superview);
  SIMHostTap(CGPointMake(58, 193)); SIMHostAdvance(0.1); SIMHostTap(CGPointMake(200, 760)); SIMHostAdvance(1);
  CHECK(b.alpha == 1 && !SIMHostFindElement(@"One"));
  FreshRoot();
}
// The glass edit menu. The places are Apple's, from test app 12.
static void TestNewEditMenu(NSString *dir) {
  UIView *root = FreshRoot();
  Bubble *b = [[Bubble alloc] initWithFrame:CGRectMake(50, 300, 200, 40)];
  [root addSubview:b];
  [b becomeFirstResponder];
  UIEditMenuInteraction *i = [[UIEditMenuInteraction alloc] initWithDelegate:b];
  [b addInteraction:i];
  [i presentEditMenuWithConfiguration:[UIEditMenuConfiguration configurationWithIdentifier:nil sourcePoint:CGPointMake(100, 0)]]; SIMHostAdvance(0.5);
  NSArray *copy = SIMHostFindElement(@"Copy")[@"frame"], *next = SIMHostFindElement(@"Next Page")[@"frame"];
  CHECK(copy && [copy[3] doubleValue] == 44 && [next[2] doubleValue] == 36 && [next[3] doubleValue] == 36 && [next[1] doubleValue] == [copy[1] doubleValue] + 4, "%@ %@", copy, next);
  WriteOutput(dir, @"edit-menu-glass");
  for (int n = 0; n < 6 && !SIMHostFindElement(@"Action 5"); n++) { SIMHostTap(Center(@"Next Page")); SIMHostAdvance(0.2); }
  CHECK(SIMHostFindElement(@"Action 5") && SIMHostFindElement(@"Previous Page") && !SIMHostFindElement(@"Next Page"));
  SIMHostTap(Center(@"Action 5")); SIMHostAdvance(0.5);
  CHECK(!SIMHostFindElement(@"Previous Page"));
  FreshRoot();
}
// The iOS 27 look of search, in a tab and without tabs. The places are Apple's, from test app 14.
@interface RoomMaker : UIViewController { @public int _told; CGFloat _height; } @end
@implementation RoomMaker
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c { [super preferredContentSizeDidChangeForChildContentContainer:c]; _told++; _height = c.preferredContentSize.height; }
@end
static void TestNewSearch(NSString *dir) {
  RoomMaker *room = [RoomMaker new]; UIViewController *guest = [UIViewController new];
  guest.preferredContentSize = CGSizeMake(0, 50); [room addChildViewController:guest];
  guest.preferredContentSize = CGSizeMake(0, 157); guest.preferredContentSize = CGSizeMake(0, 157);
  CHECK(room->_told == 1 && room->_height == 157, "%d %g", room->_told, room->_height);
  UISearchController *(^search)(UIViewController *) = ^(UIViewController *c) {
    UIScrollView *s = [[UIScrollView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    s.contentSize = CGSizeMake(402, 3000);
    c.view = s;
    return c.navigationItem.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
  };
  CGRect (^place)(UISearchController *) = ^(UISearchController *c) { return CGRectIntegral([c.searchBar convertRect:c.searchBar.bounds toView:nil]); };
  UIViewController *page = [UIViewController new], *alone = [UIViewController new];
  UISearchController *find = search(page);
  UITabBarController *tabs = [UITabBarController new];
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:page];
  UISearchTab *tab = [[UISearchTab alloc] initWithViewControllerProvider:^(UITab *t) { return n; }];
  tabs.tabs = @[ [[UITab alloc] initWithTitle:@"One" image:nil identifier:@"one" viewControllerProvider:^(UITab *t) { return [UIViewController new]; }], tab ];
  gWindow.rootViewController = tabs; SIMHostAdvance(0.5);
  SIMHostTap(Center(@"Search")); SIMHostAdvance(1);
  CHECK(!find.active);
  find.active = YES; SIMHostAdvance(1);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(0, 62, 402, 44)), "%@", NSStringFromCGRect(place(find)));
  CHECK(!SIMHostFindElement(@"Cancel"));
  SIMHostTap(Center(@"Close")); SIMHostAdvance(1);
  CHECK(!find.active);
  // Pulling down shows the field under the title, and scrolling folds it away.
  SIMHostSwipe(CGPointMake(200, 300), CGPointMake(200, 400), 0.4); SIMHostAdvance(1.5);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(0, 116, 402, 44)), "%@", NSStringFromCGRect(place(find)));
  SIMHostTap(CGPointMake(300, 119)); SIMHostAdvance(1);
  CHECK(find.active);  // the edge of the capsule counts too
  find.active = NO; SIMHostAdvance(1);

  // A search tab that starts a search by itself has its own button, and turns the tab bar into the field.
  tab.automaticallyActivatesSearch = YES;
  tabs.selectedIndex = 0; SIMHostAdvance(1);
  CHECK(fabs(Center(@"Search").x - 350) < 1 && fabs(Center(@"Search").y - 822) < 1 && fabs(Center(@"One").x - 72) < 1, "%@", NSStringFromCGPoint(Center(@"Search")));
  WriteOutput(dir, @"search-button");
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  CHECK(find.active && tabs.selectedIndex == 1);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(88, 798, 286, 48)), "%@", NSStringFromCGRect(place(find)));
  CHECK(fabs(Center(@"One").x - 52) < 1);
  WriteOutput(dir, @"search-in-tab-bar");
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  CHECK(!find.active && tabs.selectedIndex == 0 && fabs(Center(@"One").x - 72) < 1);
  SIMHostSetHardwareKeyboard(NO);
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(8, 490, 386, 48)), "%@", NSStringFromCGRect(place(find)));
  SIMHostTap(Center(@"close")); SIMHostAdvance(1.5);
  CHECK(!find.active && tabs.selectedIndex == 0 && fabs(Center(@"Search").x - 350) < 1);
  SIMHostSetHardwareKeyboard(YES);
  // The round button of the last tab goes back too, and a page without a search leaves the bar alone.
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  SIMHostTap(CGPointMake(52, 822)); SIMHostAdvance(1.5);
  CHECK(!find.active && tabs.selectedIndex == 0);
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  [n pushViewController:[UIViewController new] animated:YES]; SIMHostAdvance(1.5);
  CHECK(tabs.selectedIndex == 1 && fabs(Center(@"One").x - 72) < 1);
  [n popViewControllerAnimated:YES]; SIMHostAdvance(1.5);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(88, 798, 286, 48)), "%@", NSStringFromCGRect(place(find)));
  // Everything changes sides from right to left.
  SIMHostTap(CGPointMake(52, 822)); SIMHostAdvance(1.5);
  SIMHostSetRightToLeft(YES); [tabs.tabBar setNeedsLayout]; SIMHostAdvance(0.5);
  CHECK(fabs(Center(@"Search").x - 52) < 1 && fabs(Center(@"One").x - 330) < 1, "%g %g", Center(@"Search").x, Center(@"One").x);
  WriteOutput(dir, @"search-button-rtl");
  SIMHostTap(CGPointMake(52, 822)); SIMHostAdvance(1.5);
  CHECK(find.active && tabs.selectedIndex == 1 && fabs(Center(@"One").x - 350) < 1, "%g", Center(@"One").x);
  WriteOutput(dir, @"search-in-tab-bar-rtl");
  SIMHostTap(CGPointMake(350, 822)); SIMHostAdvance(1.5);
  CHECK(!find.active && tabs.selectedIndex == 0);
  SIMHostSetRightToLeft(NO); [tabs.tabBar setNeedsLayout]; SIMHostAdvance(0.5);

  find = search(alone);
  gWindow.rootViewController = [[UINavigationController alloc] initWithRootViewController:alone]; SIMHostAdvance(0.5);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(28, 798, 346, 48)), "%@", NSStringFromCGRect(place(find)));
  // A page can keep the field at the top.
  alone.navigationItem.searchBarPlacementAllowsToolbarIntegration = NO; SIMHostAdvance(0.5);
  CHECK(!alone.navigationItem.searchBarPlacementAllowsToolbarIntegration && place(find).origin.y < 200, "%@", NSStringFromCGRect(place(find)));
  alone.navigationItem.searchBarPlacementAllowsToolbarIntegration = YES; SIMHostAdvance(0.5);
  alone.navigationItem.preferredSearchBarPlacement = UINavigationItemSearchBarPlacementStacked; SIMHostAdvance(0.5);
  CHECK(place(find).origin.y < 200, "%@", NSStringFromCGRect(place(find)));
  alone.navigationItem.preferredSearchBarPlacement = UINavigationItemSearchBarPlacementAutomatic; SIMHostAdvance(0.5);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(28, 798, 346, 48)), "%@", NSStringFromCGRect(place(find)));
  UITapGestureRecognizer *typed = [UITapGestureRecognizer new]; typed.allowedTouchTypes = @[ @(UITouchTypePencil) ]; typed.allowedPressTypes = @[ @4 ];
  CHECK([typed.allowedTouchTypes isEqual:@[ @(UITouchTypePencil) ]] && [typed.allowedPressTypes isEqual:@[ @4 ]]);
  SIMHostSetHardwareKeyboard(NO);
  SIMHostTap(CGPointMake(180, 822)); SIMHostAdvance(1);
  CGRect f = [find.searchBar convertRect:find.searchBar.bounds toView:nil];
  CHECK(find.active && f.origin.x == 8 && CGRectGetMaxY(f) < 600, "%@", NSStringFromCGRect(f));
  WriteOutput(dir, @"search-over-keyboard");
  // The keyboard of iOS 27.2: 328 points high, its keys in areas without gaps.
  CHECK(fabs(Center(@"more").x - 54) < 0.1 && Center(@"more").y == 786, "%@", NSStringFromCGPoint(Center(@"more")));
  CHECK(fabs(Center(@"shift").x - 30.33) < 0.1 && Center(@"shift").y == 732, "%@", NSStringFromCGPoint(Center(@"shift")));
  // Nothing to search for yet.
  SIMHostTap(CGPointMake(350, 786)); SIMHostAdvance(1);
  CHECK(find.active && CGRectGetMaxY([find.searchBar convertRect:find.searchBar.bounds toView:nil]) < 600);
  SIMHostTap(Center(@"close")); SIMHostAdvance(1);
  CHECK(!find.active);
  CHECK(CGRectEqualToRect(place(find), CGRectMake(28, 798, 346, 48)), "%@", NSStringFromCGRect(place(find)));
  SIMHostSetHardwareKeyboard(YES);
  FreshRoot();
}
// Columns that are plain pages.
static void TestPlainColumns(void) {
  UISplitViewController *split = [[UISplitViewController alloc] initWithStyle:UISplitViewControllerStyleTripleColumn];
  UIViewController *feeds = [UIViewController new], *list = [UIViewController new], *article = [UIViewController new];
  [split setViewController:feeds forColumn:UISplitViewControllerColumnPrimary];
  [split setViewController:list forColumn:UISplitViewControllerColumnSupplementary];
  [split setViewController:article forColumn:UISplitViewControllerColumnSecondary];
  UINavigationController *n = feeds.navigationController;
  CHECK(n && list.navigationController && article.navigationController && [split viewControllerForColumn:UISplitViewControllerColumnPrimary] == feeds);
  gWindow.rootViewController = split; SIMHostAdvance(0.5);
  CHECK(feeds.navigationController == n && article.navigationController == n && n.topViewController == article && n.viewControllers.count == 3);
  [split showColumn:UISplitViewControllerColumnPrimary]; SIMHostAdvance(1);
  CHECK(n.topViewController == feeds);
  [split showColumn:UISplitViewControllerColumnSupplementary]; SIMHostAdvance(1);
  CHECK(n.topViewController == list && list.view.window);
  FreshRoot();
}
@interface LateView : UIView @end
@implementation LateView
- (void)layoutSubviews { self.subviews[0].frame = self.bounds; }
@end
// A view that was never on screen is laid out before its layer is drawn into a picture.
static void TestDrawnUnseen(void) {
  LateView *v = [[LateView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)]; UIView *in = [UIView new]; in.backgroundColor = UIColor.redColor; [v addSubview:in];
  (void)[[[UIGraphicsImageRenderer alloc] initWithSize:v.bounds.size] imageWithActions:^(UIGraphicsImageRendererContext *c) { [v.layer renderInContext:c.CGContext]; }];
  CHECK(CGRectEqualToRect(in.frame, v.bounds));
}
static void TestBundles(NSString *dir) {
  NSString *folder = [dir stringByAppendingPathComponent:@"Some.bundle"], *language = [folder stringByAppendingPathComponent:@"en.lproj"];
  [NSFileManager.defaultManager createDirectoryAtPath:language withIntermediateDirectories:YES attributes:nil error:NULL];
  [@"page" writeToFile:[folder stringByAppendingPathComponent:@"page.html"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  [[NSPropertyListSerialization dataWithPropertyList:@{@"hello": @"Good day"} format:NSPropertyListXMLFormat_v1_0 options:0 error:NULL]
      writeToFile:[language stringByAppendingPathComponent:@"Table.strings"] atomically:YES];
  [@"\"bye\" = \"Farewell\";" writeToFile:[language stringByAppendingPathComponent:@"Plain.strings"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  [NSFileManager.defaultManager createDirectoryAtPath:[folder stringByAppendingPathComponent:@"art/deep"] withIntermediateDirectories:YES attributes:nil error:NULL];
  [@"ship" writeToFile:[folder stringByAppendingPathComponent:@"art/deep/ship.scn"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  NSBundle *b = [NSBundle bundleWithPath:folder];  // it remembers which files there are
  CHECK([b pathForResource:@"page" ofType:@".html"].length > 0);
  CHECK([[b URLForResource:@"page" withExtension:@".html"] isEqual:[b URLForResource:@"page" withExtension:@"html"]]);
  CHECK([b pathsForResourcesOfType:@".html" inDirectory:nil].count == 1);
  CHECK([[b pathForResource:@"art/deep/ship.scn" ofType:nil] hasSuffix:@"/art/deep/ship.scn"] && [b pathForResource:@"art/deep/ship" ofType:@"scn"].length > 0);
  CHECK([b pathForResource:@"deep/ship" ofType:@"scn" inDirectory:@"art"].length > 0 && [b URLForResource:@"art/deep/ship" withExtension:@"scn"] && ![b pathForResource:@"art/ship" ofType:@"scn"]);
  CHECK([[b localizedStringForKey:@"hello" value:nil table:@"Table"] isEqual:@"Good day"]);
  CHECK([[b localizedStringForKey:@"bye" value:nil table:@"Plain"] isEqual:@"Farewell"]);
}
static void TestOwnSymbols(void) {
  NSString *d = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"own-symbols-%d.bundle", getpid()]], *assets = [d stringByAppendingPathComponent:@"Assets.simassets"];
  [NSFileManager.defaultManager createDirectoryAtPath:assets withIntermediateDirectories:YES attributes:nil error:NULL];
  [@"{\"version\": 1, \"images\": {\"flower\": {\"renditions\": [{\"file\": \"flower.png\"}]},"
    "\"next\": {\"renditions\": [{\"file\": \"dot.png\", \"traits\": {\"direction\": \"left-to-right\"}}]},"
    "\"both\": {\"renditions\": [{\"file\": \"far.png\", \"traits\": {\"direction\": \"right-to-left\"}}, {\"file\": \"dot2.png\", \"traits\": {\"direction\": \"left-to-right\"}}]}}, \"symbols\": {\"flavors/box\": {\"renditions\": [{\"file\": \"box.svg\"}]}}}" writeToFile:[assets stringByAppendingPathComponent:@"index.json"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  // A square of 100 with a smaller one of the second colour in it, 10 from the margins and 20 below the baseline
  [@"<svg><g\n id=\"Guides\"><line id=\"Baseline-M\" x1=\"0\" x2=\"900\" y1=\"500\" y2=\"500\"/><line id=\"left-margin-Regular-M\" x1=\"190\" x2=\"190\" y1=\"0\" y2=\"9\"/>"
   "<line id=\"right-margin-Regular-M\" x1=\"310\" x2=\"310\" y1=\"0\" y2=\"9\"/></g><g id=\"Symbols\"><g id=\"Regular-M\" transform=\"matrix(1 0 0 1 190 500)\">"
   "<path class=\"hierarchical-0:primary\" d=\"M10-80h100v100H10Z\"/><path class=\"hierarchical-1:secondary\" d=\"M40-50l40 0 0 40-40 0z\"/></g></g></svg>"
      writeToFile:[assets stringByAppendingPathComponent:@"box.svg"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  NSBundle *b = [NSBundle bundleWithPath:d];
  UIImage *i = [UIImage imageNamed:@"flavors/box" inBundle:b withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:50]];
  CHECK(i.isSymbolImage); CHECK(fabs(i.size.width - 60) < 0.01 && fabs(i.size.height - 56) < 0.4); CHECK(fabs(i.baselineOffsetFromBottom - 13) < 0.4);
  CHECK(fabs([UIImage imageNamed:@"flavors/box" inBundle:b compatibleWithTraitCollection:nil].size.width - 20.4) < 0.4);
  UIImage *two = [i imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPaletteColors:@[ UIColor.redColor, UIColor.blueColor ]]];
  CHECK(two.size.width == i.size.width && two.renderingMode == UIImageRenderingModeAlwaysOriginal);
  UIImageView *v = [[UIImageView alloc] initWithImage:two];
  UIImage *shot = [[[UIGraphicsImageRenderer alloc] initWithSize:v.bounds.size] imageWithActions:^(UIGraphicsImageRendererContext *c) { [v.layer renderInContext:c.CGContext]; }];
  NSData *data = CGDataProviderCopyNSData(CGImageGetDataProvider(shot.CGImage));
  const uint8_t *p = data.bytes; size_t row = CGImageGetBytesPerRow(shot.CGImage); double k = shot.scale;
#define PIXEL(x, y) (p + (size_t)((y) * k) * row + (size_t)((x) * k) * 4)
  CHECK(PIXEL(2, 28)[3] == 0); CHECK(PIXEL(10, 28)[3] == 255 && PIXEL(10, 28)[0] != PIXEL(30, 28)[0] && PIXEL(30, 28)[3] == 255);
  CHECK(![UIImage imageNamed:@"flavors/other" inBundle:b withConfiguration:nil]);
  NSData *dot = UIImagePNGRepresentation(shot);
  for (NSString *n in @[ @"dot.png", @"dot2.png" ]) [dot writeToFile:[assets stringByAppendingPathComponent:n] atomically:YES];
  UIImage *next = [UIImage imageNamed:@"next" inBundle:b withConfiguration:nil], *both = [UIImage imageNamed:@"both" inBundle:b withConfiguration:nil];
  CHECK(next && next.flipsForRightToLeftLayoutDirection, "a picture with one direction is mirrored for the other");
  CHECK(both && !both.flipsForRightToLeftLayoutDirection, "one with both isn't");
  [UIImagePNGRepresentation(shot) writeToFile:[assets stringByAppendingPathComponent:@"flower.png"] atomically:YES];
  CHECK([UIImage imageNamed:@"flower.jpg" inBundle:b withConfiguration:nil] && ![UIImage imageNamed:@"tree.jpg" inBundle:b withConfiguration:nil]);
  [NSFileManager.defaultManager removeItemAtPath:d error:NULL];
}
// The first column of a split view can start as an empty navigation controller that gets its page later.
static void TestStackInBar(void) {
  UILabel *l = [UILabel new]; l.text = @"Large"; l.font = [UIFont systemFontOfSize:14];
  UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ l, [UISwitch new] ]]; stack.spacing = 4;
  UIViewController *page = [UIViewController new];
  page.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:stack];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
  w.rootViewController = [[UINavigationController alloc] initWithRootViewController:page]; [w makeKeyAndVisible];
  SIMHostAdvance(0.05);
  CHECK(l.bounds.size.width > 30 && fabs(stack.bounds.size.width - l.bounds.size.width - 4 - stack.arrangedSubviews[1].bounds.size.width) < 3, "%g", stack.bounds.size.width);
  w.hidden = YES;
}
static void TestMovingAnimatedLayers(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  CALayer *a = [CALayer layer], *b = [CALayer layer], *c = [CALayer layer];
  [w.layer addSublayer:a]; [w.layer addSublayer:b]; [a addSublayer:c]; [w makeKeyAndVisible];
  CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"]; fade.fromValue = @0; fade.toValue = @1; fade.duration = 5;
  [a addAnimation:fade forKey:@"fade"]; [c addAnimation:fade forKey:@"fade"];
  SIMHostAdvance(0.02);
  [w.layer addSublayer:a];  // to the front
  CHECK([a animationForKey:@"fade"] && [c animationForKey:@"fade"] && w.layer.sublayers.lastObject == a);
  [b addSublayer:c];
  CHECK([c animationForKey:@"fade"] && c.superlayer == b && !a.sublayers.count);
  [c removeFromSuperlayer];
  SIMHostAdvance(0.02);
  CHECK(![c animationForKey:@"fade"]);
  // Animations that are meant to stay come back with their layer: a paused one, as Lottie's pictures, one that has ended, and one without an end.
  UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 50, 50)]; [w addSubview:row];
  CALayer *paused = [CALayer layer], *ended = [CALayer layer], *turning = [CALayer layer];
  for (CALayer *l in @[ paused, ended, turning ]) [row.layer addSublayer:l];
  fade.removedOnCompletion = NO; fade.fillMode = kCAFillModeBoth;
  paused.speed = 0; [paused addAnimation:fade forKey:@"stay"]; paused.timeOffset = 2.5;
  fade.duration = 0.05; [ended addAnimation:fade forKey:@"stay"]; ended.opacity = 0;
  fade.repeatCount = INFINITY; [turning addAnimation:fade forKey:@"stay"];
  fade.removedOnCompletion = YES; [turning addAnimation:fade forKey:@"passes"];
  SIMHostAdvance(0.1);
  NEAR(paused.presentationLayer.opacity, 0.5, 0.01);
  for (int i = 0; i < 2; i++) { [row removeFromSuperview]; SIMHostAdvance(0.1); [w addSubview:row]; SIMHostAdvance(0.05); }
  NEAR(paused.presentationLayer.opacity, 0.5, 0.01); NEAR(ended.presentationLayer.opacity, 1, 0.01);
  CHECK([paused animationForKey:@"stay"] && [ended animationForKey:@"stay"] && [turning.animationKeys isEqual:@[ @"stay" ]], "%@", turning.animationKeys);
  w.hidden = YES;
}
static void TestGraphicsValuesByName(void) {
  CAShapeLayer *l = [CAShapeLayer layer];
  l.fillColor = NULL;
  CHECK([l valueForKey:@"fillColor"] == nil);
  CGPathRef box = CGPathCreateWithRect(CGRectMake(0, 0, 5, 6), NULL);
  [l setValue:(__bridge id)UIColor.redColor.CGColor forKeyPath:@"fillColor"];
  [l setValue:(__bridge id)box forKey:@"path"];
  CHECK(CGColorEqualToColor(l.fillColor, UIColor.redColor.CGColor) && [l valueForKey:@"fillColor"] == (__bridge id)l.fillColor);
  CHECK(CGPathGetBoundingBox(l.path).size.height == 6);
  [l setValue:nil forKey:@"path"];
  CHECK(l.path == NULL);
  [l setValue:@"mine" forKey:@"note"];
  CHECK([[l valueForKey:@"note"] isEqual:@"mine"]);
  CGPathRelease(box);
}
// A property of the app's own that the layer draws from, animated by hand, by an action and inside a group.
@interface GaugeLayer : CALayer @property(nonatomic) CGFloat level; @property(nonatomic) CGPoint tip; @end
@implementation GaugeLayer
@dynamic level, tip;
+ (BOOL)needsDisplayForKey:(NSString *)k { return [k isEqual:@"level"] || [super needsDisplayForKey:k]; }
- (id<CAAction>)actionForKey:(NSString *)k {
  if (![k isEqual:@"level"]) return [super actionForKey:k];
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:k];
  a.fromValue = @(((GaugeLayer *)self.presentationLayer).level); a.duration = 1; a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
  return a;
}
- (void)drawInContext:(CGContextRef)c { CGContextSetRGBFillColor(c, 0, 0, 0, 1); CGContextFillRect(c, CGRectMake(0, 0, self.level, 100)); }
@end
static void TestOwnLayerProperties(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  GaugeLayer *l = [GaugeLayer layer]; l.frame = CGRectMake(0, 0, 200, 100); [w.layer addSublayer:l]; [w makeKeyAndVisible];
  SIMHostAdvance(0.02);
  UIImage *(^shot)(void) = ^{ return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 200)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [w drawViewHierarchyInRect:w.bounds afterScreenUpdates:NO]; }]; };
  l.level = 100;
  CHECK(l.level == 100 && l.animationKeys.count == 1);
  SIMHostAdvance(0.5);
  CGFloat half = ((GaugeLayer *)l.presentationLayer).level;
  CHECK(half > 40 && half < 60, "halfway: %f", half);
  UIImage *i = shot();
  int px = i.scale;
  CHECK(PixelAt(i, 30 * px, 50 * px, 3) > 0.9 && PixelAt(i, 80 * px, 50 * px, 3) < 0.1, "drawn halfway: %f %f", PixelAt(i, 30 * px, 50 * px, 3), PixelAt(i, 80 * px, 50 * px, 3));
  SIMHostAdvance(0.7); SIMHostAdvance(0.02);
  CHECK(!l.animationKeys && ((GaugeLayer *)l.presentationLayer).level == 100);
  i = shot();
  CHECK(PixelAt(i, 80 * px, 50 * px, 3) > 0.9, "drawn at the end");
  CABasicAnimation *tip = [CABasicAnimation animationWithKeyPath:@"tip"];
  tip.fromValue = [NSValue valueWithCGPoint:CGPointMake(0, 10)]; tip.toValue = [NSValue valueWithCGPoint:CGPointMake(100, 30)]; tip.duration = 1;
  CAAnimationGroup *g = [CAAnimationGroup animation]; g.animations = @[tip]; g.duration = 2; g.timeOffset = 0.5; g.speed = 0;
  [l addAnimation:g forKey:@"g"];
  CGPoint at = ((GaugeLayer *)l.presentationLayer).tip;
  NEAR(at.x, 50, 0.5); NEAR(at.y, 20, 0.5);
  [l removeAllAnimations];
  CHECK(CGPointEqualToPoint(((GaugeLayer *)l.presentationLayer).tip, CGPointZero));
  w.hidden = YES;
}
// Groups in groups that start partway, as Lottie makes them, with a shape that changes and names from Swift.
static void TestNestedAnimationGroups(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  CAShapeLayer *l = [CAShapeLayer layer]; [w.layer addSublayer:l]; [w makeKeyAndVisible];
  CGPathRef thin = CGPathCreateWithRect(CGRectMake(0, 0, 10, 100), NULL), wide = CGPathCreateWithRect(CGRectMake(0, 0, 110, 100), NULL);
  CABasicAnimation *path = [CABasicAnimation animationWithKeyPath:@"path"];
  path.fromValue = (__bridge id)thin; path.toValue = (__bridge id)wide; path.duration = 10; path.timeOffset = 5;
  CAKeyframeAnimation *up = [CAKeyframeAnimation animationWithKeyPath:@"position.x"], *down = [CAKeyframeAnimation animationWithKeyPath:@"position.x"];
  up.values = @[@0, @40]; up.duration = 1; down.values = @[@40, @20]; down.duration = 9; down.beginTime = 1;
  CAAnimationGroup *moves = [CAAnimationGroup animation]; moves.animations = @[up, down]; moves.duration = 10;
  CAKeyframeAnimation *gone = [CAKeyframeAnimation animationWithKeyPath:@"isHidden"];
  gone.values = @[@NO, @YES]; gone.keyTimes = @[@0, @0.55]; gone.calculationMode = kCAAnimationDiscrete; gone.duration = 10;
  CAAnimationGroup *all = [CAAnimationGroup animation];
  all.animations = @[path, moves, gone]; all.duration = 10; all.fillMode = kCAFillModeBoth; all.removedOnCompletion = NO;
  [l addAnimation:all forKey:@"all"];
  SIMHostAdvance(0.02);
  UIImage *(^shot)(void) = ^{ return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 200)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [w drawViewHierarchyInRect:w.bounds afterScreenUpdates:NO]; }]; };
  UIImage *i = shot();
  int px = i.scale;
  CHECK(PixelAt(i, 50 * px, 50 * px, 3) > 0.9 && PixelAt(i, 75 * px, 50 * px, 3) < 0.1, "a path that starts halfway: %f %f", PixelAt(i, 50 * px, 50 * px, 3), PixelAt(i, 75 * px, 50 * px, 3));
  SIMHostAdvance(1);
  NEAR(((CALayer *)l.presentationLayer).position.x, 40, 0.5);
  SIMHostAdvance(4.0);
  CHECK(!((CALayer *)l.presentationLayer).hidden);
  NEAR(((CALayer *)l.presentationLayer).position.x, 31.1, 0.5);
  SIMHostAdvance(1);
  CHECK(((CALayer *)l.presentationLayer).hidden);
  // Places are asked for in the tree as it is shown, also of what lies inside something that moves.
  CALayer *mid = [CALayer layer], *leaf = [CALayer layer]; [w.layer addSublayer:mid]; [mid addSublayer:leaf];
  mid.frame = CGRectMake(100, 0, 50, 50); leaf.frame = CGRectMake(5, 7, 10, 10);
  CABasicAnimation *slide = [CABasicAnimation animationWithKeyPath:@"position.x"]; slide.fromValue = @25; slide.toValue = @125; slide.duration = 2;
  [mid addAnimation:slide forKey:@"slide"]; SIMHostAdvance(0.02);
  CALayer *seenLeaf = leaf.presentationLayer; CGFloat at = ((CALayer *)mid.presentationLayer).position.x - 25;
  NEAR([(CALayer *)w.layer.presentationLayer convertRect:seenLeaf.bounds fromLayer:seenLeaf].origin.x, at + 5, 0.1);
  NEAR([seenLeaf convertPoint:CGPointZero toLayer:w.layer].x, at + 5, 0.1);
  NEAR([leaf convertPoint:CGPointZero toLayer:w.layer].x, 105, 0.01);
  CGPathRelease(thin); CGPathRelease(wide);
  w.hidden = YES;
}
@interface SizedDrawer : CALayer @property int drawn; @property CGSize maskSize; @end
@implementation SizedDrawer
- (void)display { self.drawn++; self.maskSize = self.mask.bounds.size; }
@end
@interface FillingLayer : CALayer @end
@implementation FillingLayer
- (void)layoutSublayers { [super layoutSublayers]; if (self.superlayer) self.bounds = self.superlayer.bounds; }
@end
// What Lottie needs: sizes when a layer is asked to draw, also of masks, and the last picture after the end.
static void TestLottieLayers(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
  [w makeKeyAndVisible];
  SizedDrawer *l = [SizedDrawer layer]; FillingLayer *mask = [FillingLayer layer];
  l.mask = mask; CHECK(mask.superlayer == l);
  [w.layer addSublayer:l]; [l setNeedsDisplay]; SIMHostAdvance(0.05);
  CHECK(l.drawn == 0 && l.needsDisplay, "a layer without a size draws");
  l.frame = CGRectMake(0, 0, 60, 40); [mask setNeedsLayout]; SIMHostAdvance(0.05);
  CHECK(l.drawn == 1 && !l.needsDisplay && l.maskSize.width == 60 && l.maskSize.height == 40, "%d %f", l.drawn, l.maskSize.width);
  l.mask = nil; CHECK(!mask.superlayer);
  for (int inGroup = 0; inGroup < 2; inGroup++) {
    CALayer *shown = [CALayer layer]; [w.layer addSublayer:shown];
    CAKeyframeAnimation *seen = [CAKeyframeAnimation animationWithKeyPath:@"hidden"];
    seen.values = @[@YES, @NO, @YES]; seen.keyTimes = @[@0, @0, @1, @1]; seen.calculationMode = kCAAnimationDiscrete; seen.duration = 0.1 * 3;
    CABasicAnimation *moved = [CABasicAnimation animationWithKeyPath:@"position.x"]; moved.fromValue = @0; moved.toValue = @50; moved.duration = 0.3;
    CAAnimation *a = seen;
    if (inGroup) { CAAnimationGroup *g = [CAAnimationGroup animation]; g.animations = @[seen, moved]; a = g; g.duration = 0.30000000000000016; }
    a.fillMode = kCAFillModeBoth; a.removedOnCompletion = NO;
    [shown addAnimation:a forKey:@"a"]; SIMHostAdvance(0.15);
    CHECK(!((CALayer *)shown.presentationLayer).hidden);
    SIMHostAdvance(0.5);
    CHECK(!((CALayer *)shown.presentationLayer).hidden, "hidden after its end, in a group: %d", inGroup);
    if (inGroup) NEAR(((CALayer *)shown.presentationLayer).position.x, 50, 0.01);
  }
  // A new constraint that only a weak variable holds
  UIView *v = [UIView new]; [w addSubview:v]; v.translatesAutoresizingMaskIntoConstraints = NO;
  __weak NSLayoutConstraint *weak = [v.leadingAnchor constraintEqualToAnchor:w.leadingAnchor constant:7];
  weak.active = YES; CHECK(weak.isActive, "a constraint in a weak variable is gone");
  w.hidden = YES;
}
static void TestEmptySplitColumn(void) {
  UISplitViewController *split = [[UISplitViewController alloc] initWithStyle:UISplitViewControllerStyleDoubleColumn];
  UINavigationController *nav = [UINavigationController new];
  [split setViewController:nav forColumn:UISplitViewControllerColumnPrimary];
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
  w.rootViewController = split; [w makeKeyAndVisible]; SIMHostAdvance(0.1);
  CHECK(nav.viewControllers.count == 0 && [nav.view isDescendantOfView:split.view]);
  UIViewController *page = [UIViewController new];
  nav.viewControllers = @[page]; SIMHostAdvance(0.1);
  CHECK(nav.topViewController == page && [page.view isDescendantOfView:nav.view]);
  CHECK(split.primaryColumnWidth == 0 && split.minimumInspectorColumnWidth == UISplitViewControllerAutomaticDimension);
  w.hidden = YES;
}
@interface ConstraintsController : UIViewController @end
@implementation ConstraintsController { @public int _updates; }
- (void)updateViewConstraints { _updates++; [super updateViewConstraints]; }
@end
// The heights that storyboards write into every table: titles in grouped tables get the place they need, and plain sections without a title none.
@interface TitledTable : NSObject <UITableViewDataSource> { @public NSString *_title; } @end
@implementation TitledTable
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 2; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return _title; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { return [UITableViewCell new]; }
@end
static void TestStoryboardHeights(void) {
  UIView *root = FreshRoot();
  TitledTable *source = [TitledTable new];
  UITableView *plain = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) style:UITableViewStylePlain];
  plain.sectionHeaderHeight = plain.sectionFooterHeight = 28; plain.dataSource = source; [root addSubview:plain]; [plain layoutIfNeeded];
  CHECK([plain rectForHeaderInSection:0].size.height == 0 && [plain rectForFooterInSection:0].size.height == 0);
  source->_title = @"Data";
  UITableView *grouped = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 300, 400) style:UITableViewStyleGrouped];
  grouped.sectionHeaderHeight = grouped.sectionFooterHeight = 10; grouped.dataSource = source; [root addSubview:grouped]; [grouped layoutIfNeeded];
  CHECK([grouped rectForHeaderInSection:1].size.height > 25 && [grouped rectForFooterInSection:0].size.height == 10);
  // Fixed rows: one without a height of its own has the table's.
  NSDictionary *node = @{@"version" : @1, @"placeholders" : @{}, @"objects" : @[ @{@"class" : @"UITableView", @"id" : @"t", @"properties" : @{@"rowHeight" : @66, @"frame" : @{@"$rect" : @[ @0, @0, @300, @400 ]}},
    @"sections" : @[ @{@"cells" : @[ @{@"class" : @"UITableViewCell", @"id" : @"a", @"rowHeight" : @50}, @{@"class" : @"UITableViewCell", @"id" : @"b"} ]} ]} ]};
  UITableView *fixed = [[UINib nibWithData:[NSJSONSerialization dataWithJSONObject:node options:0 error:NULL] bundle:nil] instantiateWithOwner:nil options:nil].firstObject;
  NSArray *heights = fixed.simStaticSections.firstObject[@"heights"];
  CHECK([heights isEqual:(@[ @50, @66 ])], "%s", heights.description.UTF8String);
  ConstraintsController *c = [ConstraintsController new];
  [root addSubview:c.view]; SIMHostAdvance(0.1);
  CHECK(c->_updates == 1);
  [c.view setNeedsUpdateConstraints]; SIMHostAdvance(0.1);
  CHECK(c->_updates == 2);
}
static void TestLayerContents(void) {
  UIView *root = FreshRoot(), *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
  [root addSubview:v];
  UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(10, 10)];
  __block size_t width = 0, row = 0; __block void *data = NULL;
  UIImage *image = [r imageWithActions:^(UIGraphicsImageRendererContext *c) {
    width = CGBitmapContextGetWidth(c.CGContext); row = CGBitmapContextGetBytesPerRow(c.CGContext); data = CGBitmapContextGetData(c.CGContext);
    [UIColor.redColor setFill]; [c fillRect:CGRectMake(0, 0, 10, 10)];
  }];
  CHECK(width == 10 * UIScreen.mainScreen.scale && row >= width * 4 && data);
  CHECK(CGRectEqualToRect(v.layer.contentsRect, CGRectMake(0, 0, 1, 1)) && CGRectEqualToRect(v.layer.contentsCenter, CGRectMake(0, 0, 1, 1)));
  v.layer.contents = (__bridge id)image.CGImage;
  v.layer.contentsCenter = CGRectMake(0.4, 0.4, 0.2, 0.2);
  CHECK(CGRectEqualToRect(v.layer.contentsCenter, CGRectMake(0.4, 0.4, 0.2, 0.2)));
  // Filters, made by name because no header has them.
  id blur = [NSClassFromString(@"CAFilter") performSelector:@selector(filterWithType:) withObject:@"gaussianBlur"];
  [blur setValue:@6 forKey:@"inputRadius"];
  v.layer.filters = @[blur];
  NEAR(Read(v, SR_BLUR_RADIUS), 6, 0);
  v.layer.filters = nil;
  NEAR(Read(v, SR_BLUR_RADIUS), 0, 0);
  // Colour filters: each works on what the one before it gave.
  id (^filter)(NSString *) = ^id(NSString *type) { return [NSClassFromString(@"CAFilter") performSelector:@selector(filterWithType:) withObject:type]; };
  double m[20];
  v.layer.filters = @[ filter(@"luminanceToAlpha") ];
  sr_layer_get(v.layer.srLayer, SR_COLOR_MATRIX, m, 20);
  NEAR(m[15] + m[16] + m[17], 1, 1e-6); NEAR(m[0], 0, 0); NEAR(m[18], 0, 0);
  v.layer.filters = @[ filter(@"colorInvert"), filter(@"luminanceToAlpha") ];
  sr_layer_get(v.layer.srLayer, SR_COLOR_MATRIX, m, 20);
  NEAR(m[15] + m[16] + m[17], -1, 1e-6); NEAR(m[19], 1, 1e-6);
  v.layer.filters = @[ filter(@"colorInvert"), filter(@"colorInvert") ];
  sr_layer_get(v.layer.srLayer, SR_COLOR_MATRIX, m, 20);
  NEAR(m[0], 1, 0); NEAR(m[4], 0, 0);
  v.layer.filters = nil;
  // A portal shows a view again, even one that is faded out, and its touches go there.
  UIView *shownView = [[UIView alloc] initWithFrame:CGRectMake(100, 100, 10, 10)], *copy = [NSClassFromString(@"_UIPortalView") new];
  shownView.backgroundColor = UIColor.redColor; shownView.alpha = 0;
  copy.frame = CGRectMake(20, 20, 30, 30);
  [root addSubview:shownView]; [root addSubview:copy];
  UIImage *(^shot)(void) = ^{ return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(120, 120)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [root.layer renderInContext:c.CGContext]; }]; };
  [copy setValue:shownView forKey:@"sourceView"];
  int px = UIScreen.mainScreen.scale;
  UIImage *shown = shot();
  NEAR(PixelAt(shown, 25 * px, 25 * px, 0), 1, 0.02); NEAR(PixelAt(shown, 25 * px, 25 * px, 1), 0, 0.02);
  [copy setValue:@YES forKey:@"matchesPosition"];
  shown = shot();
  NEAR(PixelAt(shown, 105 * px, 105 * px, 0), 1, 0.02); NEAR(PixelAt(shown, 105 * px, 105 * px, 1), 0, 0.02);
  CHECK([copy hitTest:CGPointMake(5, 5) withEvent:nil] == nil);
  [copy setValue:nil forKey:@"sourceView"];
  // The radius of a corner grows with the context's scale.
  CGMutablePathRef corner = CGPathCreateMutable();
  CGAffineTransform three = CGAffineTransformMakeScale(3, 3);
  CGPathMoveToPoint(corner, &three, 0, 16);
  CGPathAddArcToPoint(corner, &three, 0, 0, 16, 0, 16);
  NEAR(CGPathGetCurrentPoint(corner).x, 48, 0.01); NEAR(CGPathGetCurrentPoint(corner).y, 0, 0.01);
  CGPathRelease(corner);
  // A sublayer that a backdrop's filter takes as its input isn't drawn.
  CALayer *backdrop = [NSClassFromString(@"CABackdropLayer") layer];
  id variable = [NSClassFromString(@"CAFilter") performSelector:@selector(filterWithType:) withObject:@"variableBlur"];
  [variable setValue:@"source" forKey:@"inputSourceSublayerName"];
  backdrop.filters = @[variable];
  UIView *source = [UIView new], *other = [UIView new];
  source.layer.name = @"source";
  [backdrop addSublayer:source.layer]; [backdrop addSublayer:other.layer];
  NEAR(Read(source, SR_HIDDEN), 1, 0); NEAR(Read(other, SR_HIDDEN), 0, 0);
  backdrop.filters = nil;
  NEAR(Read(source, SR_HIDDEN), 0, 0);
  [variable setValue:@8 forKey:@"inputRadius"]; [backdrop setValue:@0.5 forKey:@"scale"]; backdrop.filters = @[variable];
  NEAR(Read(other, SR_HIDDEN), 0, 0); double wide = 0; sr_layer_get(backdrop.srLayer, SR_BACKDROP_BLUR_RADIUS, &wide, 1); NEAR(wide, 16, 0);
  [backdrop setValue:@1 forKey:@"scale"]; sr_layer_get(backdrop.srLayer, SR_BACKDROP_BLUR_RADIUS, &wide, 1); NEAR(wide, 8, 0);
  backdrop.filters = nil;
  // A scroll view's own layers don't show up among the sublayers, so an index from there fits insertSubview:atIndex:.
  UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  scroll.contentSize = CGSizeMake(100, 900); [scroll layoutIfNeeded]; [scroll flashScrollIndicators];
  // Its bars are views that apps can ask for, but not subviews.
  UIView *bar = [scroll valueForKey:@"_verticalScrollIndicator"];
  NEAR(CGRectGetMaxX(bar.frame), 94 + 3, 0.001); NEAR(bar.alpha, 1, 0); CHECK(scroll.subviews.count == 0);
  bar.transform = CGAffineTransformMakeScale(-1, 1); scroll.contentOffset = CGPointMake(0, 400);
  NEAR(CGRectGetMaxX(bar.frame), 97, 0.001); CHECK(bar.frame.origin.y > 400);
  CHECK([[scroll valueForKey:@"_horizontalScrollIndicator"] isKindOfClass:UIView.class]);
  UIView *one = [UIView new], *two = [UIView new], *between = [UIView new];
  [scroll addSubview:one]; [scroll addSubview:two];
  CHECK(scroll.layer.sublayers.count == 2 && [scroll.layer.sublayers indexOfObjectIdenticalTo:two.layer] == 1);
  [scroll insertSubview:between atIndex:1];
  NSArray *order = @[ one, between, two ]; CHECK([scroll.subviews isEqual:order] && scroll.layer.sublayers[1] == between.layer);
  CALayer *bare = [CALayer layer]; [scroll.layer insertSublayer:bare atIndex:1];
  CHECK(scroll.layer.sublayers[1] == bare && scroll.layer.sublayers[2] == between.layer);
  // Fonts of iOS that other fonts stand in for are found by their exact names.
  UIFont *menlo = [UIFont fontWithName:@"Menlo-Bold" size:14];
  CHECK([[menlo fontWithSize:20].fontName isEqual:@"Menlo-Bold"] && [[menlo fontWithSize:14] isEqual:menlo]);
  UIFontDescriptor *slanted = [menlo.fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitItalic];
  CHECK(![[UIFont fontWithDescriptor:slanted size:0].fontName isEqual:@"Menlo-Bold"] && !([UIFont fontWithDescriptor:slanted size:0].fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold));
  CHECK([[UIFont fontWithDescriptor:[UIFontDescriptor fontDescriptorWithFontAttributes:menlo.fontDescriptor.fontAttributes] size:0] isEqual:menlo]);
  CHECK([menlo.fontName isEqual:@"Menlo-Bold"] && [@"iiii" sizeWithAttributes:@{NSFontAttributeName : menlo}].width == [@"WWWW" sizeWithAttributes:@{NSFontAttributeName : menlo}].width);
  CHECK([UIFont fontWithName:@"HelveticaNeue-Light" size:14] && [UIFont fontWithName:@"TimesNewRomanPSMT" size:14] && ![UIFont fontWithName:@"NoSuchFont-Bold" size:14]);
  // A variable blur is as wide as the alpha of a named sublayer says: stripes stay sharp on the left and go grey on the right.
  UIView *stripes = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 40)];
  for (int i = 0; i < 50; i += 2) { UIView *s = [[UIView alloc] initWithFrame:CGRectMake(2 * i, 0, 2, 40)]; s.backgroundColor = UIColor.blackColor; [stripes addSubview:s]; }
  UIImageView *half = [[UIImageView alloc] initWithFrame:CGRectMake(50, 0, 50, 40)];
  half.layer.name = @"source";
  [variable setValue:@8 forKey:@"inputRadius"];
  stripes.layer.filters = @[variable];
  [stripes addSubview:half];
  half.image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4, 4)] imageWithActions:^(UIGraphicsImageRendererContext *x) { [UIColor.whiteColor setFill]; UIRectFill(CGRectMake(0, 0, 4, 4)); }];
  UIImage *part = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(100, 40)] imageWithActions:^(UIGraphicsImageRendererContext *x) { UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 40)]; [page addSubview:stripes]; [page.layer renderInContext:x.CGContext]; }];
  const int per = UIScreen.mainScreen.scale;
  NEAR(PixelAt(part, 21 * per, 20 * per, 3), 1, 0.05); NEAR(PixelAt(part, 23 * per, 20 * per, 3), 0, 0.05);
  NEAR(PixelAt(part, 77 * per, 20 * per, 3), 0.5, 0.08); NEAR(PixelAt(part, 79 * per, 20 * per, 3), 0.5, 0.08);
  // Inverted, then without colour: the order counts behind a layer too
  id grey = filter(@"colorSaturate"); [grey setValue:@0 forKey:@"inputAmount"];
  backdrop.filters = @[ grey ];
  NEAR(Read(other, SR_BACKDROP_SATURATION), 1, 0);
  double sat = 1; sr_layer_get(backdrop.srLayer, SR_BACKDROP_SATURATION, &sat, 1); NEAR(sat, 0, 0);
  backdrop.filters = @[ filter(@"colorInvert"), grey ];
  sr_layer_get(backdrop.srLayer, SR_BACKDROP_SATURATION, &sat, 1); NEAR(sat, 1, 0);
  sr_layer_get(backdrop.srLayer, SR_BACKDROP_COLOR_MATRIX, m, 20); NEAR(m[0], -0.2126, 1e-6); NEAR(m[4], 1, 1e-6);
  // A white view with a vibrant matrix only changes what is behind it, by its alpha: here to half as bright, then half of that.
  id vibrant = filter(@"vibrantColorMatrix");
  float dim[20] = {0.5f, 0, 0, 0, 0, 0, 0.5f, 0, 0, 0, 0, 0, 0.5f, 0, 0, 0, 0, 0, 1, 0};
  [vibrant setValue:[NSValue value:dim withObjCType:@encode(float[20])] forKey:@"inputColorMatrix"];
  UIImage *(^lit)(CGFloat) = ^(CGFloat alpha) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 40)] imageWithActions:^(UIGraphicsImageRendererContext *x) {
      UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)], *white = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 20, 40)];
      page.backgroundColor = UIColor.redColor; white.backgroundColor = UIColor.whiteColor; white.alpha = alpha; white.layer.filters = @[ vibrant ];
      [page addSubview:white];
      [page.layer renderInContext:x.CGContext];
    }];
  };
  const double red = PixelAt(lit(1), 30 * per, 20 * per, 0);
  NEAR(PixelAt(lit(1), 10 * per, 20 * per, 0), red / 2, 0.02); NEAR(PixelAt(lit(1), 10 * per, 20 * per, 1), 0.115, 0.13);
  NEAR(PixelAt(lit(0.5), 10 * per, 20 * per, 0), red * 0.75, 0.02);
  // A blend filter that is turned off does nothing.
  id cut = filter(@"destOut");
  other.layer.compositingFilter = cut; NEAR(Read(other, SR_BLEND_MODE), SR_BLEND_CUT_SIBLINGS, 0);
  cut = filter(@"destOut"); [cut setValue:@NO forKey:@"enabled"];
  other.layer.compositingFilter = cut; NEAR(Read(other, SR_BLEND_MODE), SR_BLEND_NORMAL, 0);
  // Filters also move in a group with a curve of its own.
  v.layer.filters = @[blur];
  CABasicAnimation *sharpen = [CABasicAnimation animationWithKeyPath:@"filters.gaussianBlur.inputRadius"];
  sharpen.fromValue = @0; sharpen.toValue = @40; sharpen.duration = 0.5;
  CAAnimationGroup *both = [CAAnimationGroup animation];
  both.animations = @[sharpen]; both.duration = 1; both.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
  [v.layer addAnimation:both forKey:@"both"];
  SIMHostAdvance(0.3);
  double radius = 0; sr_layer_get_presentation(v.layer.srLayer, SR_BLUR_RADIUS, CACurrentMediaTime(), &radius, 1);
  CHECK(radius > 1 && radius < 39 && fabs(radius - 6) > 0.01, "%f", radius);
  [v.layer removeAllAnimations];
  // A picture of scale 1 keeps its size in points; one tinted with a clear colour can't be seen.
  UIGraphicsImageRendererFormat *plain = [UIGraphicsImageRendererFormat new]; plain.scale = 1;
  UIImage *dot = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(30, 30) format:plain] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.redColor setFill]; [c fillRect:CGRectMake(0, 0, 30, 30)]; }];
  UIImageView *middle = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 60, 60)];
  middle.contentMode = UIViewContentModeCenter; middle.image = dot;
  for (UIView *s in root.subviews) [s removeFromSuperview];
  [root addSubview:middle];
  shown = shot();
  NEAR(PixelAt(shown, 17 * px, 30 * px, 3), 1, 0.02); NEAR(PixelAt(shown, 43 * px, 30 * px, 3), 1, 0.02); NEAR(PixelAt(shown, 12 * px, 30 * px, 1), PixelAt(shown, 100 * px, 100 * px, 1), 0.02);
  middle.image = [dot imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
  [middle.layer setValue:(id)UIColor.clearColor.CGColor forKey:@"contentsMultiplyColor"];
  shown = shot();
  for (int k = 0; k < 4; k++) NEAR(PixelAt(shown, 30 * px, 30 * px, k), PixelAt(shown, 100 * px, 100 * px, k), 0.02);
  // The caret of an empty, right-aligned text view beside an excluded area
  UITextView *beside = [[UITextView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
  beside.textContainerInset = UIEdgeInsetsZero; beside.textAlignment = NSTextAlignmentRight;
  const CGFloat before = [beside caretRectForPosition:beside.beginningOfDocument].origin.x;
  beside.textContainer.exclusionPaths = @[ [UIBezierPath bezierPathWithRect:CGRectMake(0, 0, 50, 100)] ];
  NEAR([beside caretRectForPosition:beside.beginningOfDocument].origin.x, before, 0.5);
}
// An iPhone 16 on its side: content keeps clear of the sides, which backgrounds run under.
@interface SidewaysTable : UITableViewController <UISearchResultsUpdating> @end
@implementation SidewaysTable
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 20; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return @"Section"; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
  c.textLabel.text = @"Row"; c.detailTextLabel.text = @"Value"; c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
  return c;
}
- (void)updateSearchResultsForSearchController:(UISearchController *)s {}
@end
static void TestSideways(NSString *dir) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 852, 393)];
  for (int grouped = 0; grouped < 2; grouped++) {
    SidewaysTable *t = [[SidewaysTable alloc] initWithStyle:grouped ? UITableViewStyleInsetGrouped : UITableViewStylePlain];
    t.title = @"Sideways";
    t.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Add" style:UIBarButtonItemStylePlain target:nil action:NULL];
    UISearchController *sc = [[UISearchController alloc] initWithSearchResultsController:nil];
    t.navigationItem.searchController = sc; t.navigationItem.hidesSearchBarWhenScrolling = NO;
    UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:t];
    n.navigationBar.prefersLargeTitles = YES;
    w.rootViewController = n;
    [w makeKeyAndVisible];
    SIMHostAdvance(0.5);
    UITableViewCell *c = [t.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
    CGRect f = [c.contentView convertRect:c.contentView.bounds toView:nil], s = [sc.searchBar convertRect:sc.searchBar.bounds toView:nil], h = [((UITableViewHeaderFooterView *)[t.tableView headerViewForSection:0]).contentView convertRect:CGRectMake(0, 0, 1, 1) toView:nil];
    CHECK(AtAbout(f.origin.x, grouped ? 79 : 59));
    CHECK(CGRectGetMaxX(f) < 793);
    CHECK(AtAbout(c.frame.size.width, grouped ? 694 : 852));
    CHECK(AtAbout(h.origin.x, 59));
    CHECK(AtAbout(s.origin.x, 59) && AtAbout(s.size.width, 734));
    CHECK(AtAbout(n.navigationBar.bounds.size.height, 44 + 52));
    CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:grouped ? @"sideways-grouped.png" : @"sideways-plain.png"]));
  }
  w.hidden = YES;
}

static UIInterfaceOrientationMask gTurns = UIInterfaceOrientationMaskAllButUpsideDown;
static int gAsked = -1;
static void Asked(BOOL landscape) { gAsked = landscape; }
@interface AppDelegate (Turning)
@end
@implementation AppDelegate (Turning)
- (UIInterfaceOrientationMask)application:(UIApplication *)a supportedInterfaceOrientationsForWindow:(UIWindow *)w { return gTurns; }
@end
@interface TurningTable : UITableViewController
@property(nonatomic) CGSize told;
@property(nonatomic) UIInterfaceOrientationMask only;
@property(nonatomic) NSMutableArray<NSString *> *steps;
@end
@implementation TurningTable
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 30; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)i { UITableViewCell *c = [UITableViewCell new]; c.textLabel.text = @"Row"; return c; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return _only ?: UIInterfaceOrientationMaskAllButUpsideDown; }
- (void)note:(NSString *)what {  // which way the scene, the screen, the view and the traits are: | upright, - sideways
  UIWindowScene *scene = (UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject;
  CGSize all = UIScreen.mainScreen.bounds.size, own = self.view.bounds.size;
  [self.steps addObject:[NSString stringWithFormat:@"%@ %@%@%@%@", what, UIInterfaceOrientationIsLandscape(scene.interfaceOrientation) ? @"-" : @"|", all.width > all.height ? @"-" : @"|", own.width > own.height ? @"-" : @"|", self.traitCollection.verticalSizeClass == UIUserInterfaceSizeClassCompact ? @"-" : @"|"]];
}
- (void)willTransitionToTraitCollection:(UITraitCollection *)n withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c {
  [super willTransitionToTraitCollection:n withTransitionCoordinator:c];
  [self note:n.verticalSizeClass == UIUserInterfaceSizeClassCompact ? @"to compact" : @"to regular"];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; if (old && old.verticalSizeClass != self.traitCollection.verticalSizeClass) [self note:@"traits"]; }
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; if (![self.steps.lastObject hasPrefix:@"layout"]) [self note:@"layout"]; }
- (void)viewWillTransitionToSize:(CGSize)s withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c {
  [super viewWillTransitionToSize:s withTransitionCoordinator:c]; _told = s;
  [self note:@"size"];
  [c animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> _) { [self note:@"beside"]; } completion:^(id<UIViewControllerTransitionCoordinatorContext> _) { [self note:@"end"]; }];
}
@end
extern UIWindow *SIMKeyboardWindow(void);
#pragma mark Windows of an iPad
static const SIMDevice gPad = {834, 1210, 2, {24, 0, 25, 0}};
@interface WindowPage : UIViewController @property(nonatomic) int widths, appears; @end
@implementation WindowPage
- (void)traitCollectionDidChange:(UITraitCollection *)old { _widths += old && old.horizontalSizeClass != self.traitCollection.horizontalSizeClass; }
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; _appears++; }
@end
static void Window(CGFloat width) {
  SIMDevice d = gPad;
  d.width = width; d.screen = width < 834 ? CGSizeMake(834, 1210) : CGSizeZero;
  CHECK(!SIMHostTurn(d, YES));
  SIMHostAdvance(0.1);
}
// An app gets a narrower part of the screen, and all of it again.
static UIView *Labelled(UIView *v, NSString *n, Class c) {
  if ([v.accessibilityLabel isEqual:n] && [v isKindOfClass:c] && !v.hidden) return v;
  for (UIView *s in v.subviews) { UIView *f = Labelled(s, n, c); if (f) return f; }
  return nil;
}
@interface SidebarOwner : NSObject <UITabBarControllerSidebarDelegate, UITabBarControllerDelegate>
@property(nonatomic) NSMutableArray<NSString *> *seen;
@end
@implementation SidebarOwner
- (void)tabBarController:(UITabBarController *)t sidebarAvailabilityDidChange:(UITabBarControllerSidebar *)s { [_seen addObject:s.available ? @"there" : @"gone"]; }
- (void)tabBarController:(UITabBarController *)t sidebarVisibilityWillChange:(UITabBarControllerSidebar *)s animator:(id<UITabBarControllerSidebarAnimating>)a {
  [a addAnimations:^{ [self->_seen addObject:s.hidden ? @"closing" : @"opening"]; }];
  [a addCompletion:^{ [self->_seen addObject:@"done"]; }];
}
- (UITabSidebarItem *)tabBarController:(UITabBarController *)t sidebar:(UITabBarControllerSidebar *)s itemForRequest:(UITabSidebarItemRequest *)r {
  UITabSidebarItem *i = [UITabSidebarItem itemFromRequest:r];
  if (![r.tab.identifier isEqual:@"own"]) return i;
  UIListContentConfiguration *c = i.defaultContentConfiguration;
  c.text = @"Changed"; c.secondaryText = @"Two lines";
  i.contentConfiguration = c;
  return i;
}
@end
static void TestTabSidebar(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UITab *(^tab)(NSString *, UITabPlacement) = ^(NSString *n, UITabPlacement p) {
    UITab *t = [[UITab alloc] initWithTitle:n.capitalizedString image:[UIImage systemImageNamed:@"star"] identifier:n viewControllerProvider:^UIViewController *(UITab *_) { return [UIViewController new]; }];
    t.preferredPlacement = p;
    return t;
  };
  UITab *home = tab(@"home", UITabPlacementAutomatic), *pinned = tab(@"pinned", UITabPlacementPinned), *fixed = tab(@"fixed", UITabPlacementFixed), *only = tab(@"only", UITabPlacementSidebarOnly), *own = tab(@"own", UITabPlacementOptional);
  __block int added = 0;
  UITabGroup *group = [[UITabGroup alloc] initWithTitle:@"Group" image:nil identifier:@"group" children:@[ tab(@"a", 0), tab(@"b", 0) ] viewControllerProvider:^UIViewController *(UITab *_) { return [UIViewController new]; }];
  group.displayOrderIdentifiers = @[ @"b" ];
  group.sidebarActions = @[ [UIAction actionWithTitle:@"Add" image:nil identifier:nil handler:^(UIAction *_) { added++; }] ];
  group.sidebarDestination = YES;
  UITabGroup *closed = [[UITabGroup alloc] initWithTitle:@"Closed" image:nil identifier:@"closed" children:@[ tab(@"c", 0) ] viewControllerProvider:nil];
  closed.collapsedByDefault = YES;
  UITabGroup *in = [[UITabGroup alloc] initWithTitle:@"Inline" image:nil identifier:@"inline" children:@[ tab(@"d", 0) ] viewControllerProvider:nil];
  in.sidebarAppearance = UITabGroupSidebarAppearanceInline;
  CHECK([group.displayOrder[0].identifier isEqual:@"b"] && group.displayOrder.count == 2);
  UITabBarController *t = [[UITabBarController alloc] initWithTabs:@[ home, pinned, fixed, only, own, group, closed, in ]];
  t.mode = UITabBarControllerModeTabSidebar;
  SidebarOwner *owner = [SidebarOwner new];
  owner.seen = [NSMutableArray new];
  t.sidebar.delegate = owner;
  UIListContentConfiguration *top = [UIListContentConfiguration sidebarHeaderConfiguration];
  top.text = @"Above";
  t.sidebar.headerContentConfiguration = top;
  UILabel *bottom = [UILabel new];
  bottom.text = @"Bottom"; bottom.accessibilityLabel = @"Bottom";
  t.sidebar.bottomBarView = bottom;
  CHECK(!t.sidebar.available);
  w.rootViewController = t;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  CHECK(t.sidebar.available && t.sidebar.hidden && [owner.seen isEqual:@[ @"there" ]]);
  // Told what to do only now
  t.mode = UITabBarControllerModeTabBar;
  CHECK(!t.sidebar.available && !Labelled(t.view, @"Toggle sidebar", UIButton.class));
  t.mode = UITabBarControllerModeTabSidebar;
  CHECK(t.sidebar.available && Labelled(t.view, @"Toggle sidebar", UIButton.class) && t.sidebar.hidden);
  [owner.seen setArray:@[ @"there" ]];
  SIMHostAdvance(0.1);
  Class bar = NSClassFromString(@"_UITopTab"), row = NSClassFromString(@"_UITabSidebarRow"), head = NSClassFromString(@"_UITabSidebarHeader"), act = NSClassFromString(@"_UITabSidebarAction");
  CGFloat (^at)(NSString *) = ^(NSString *n) { UIView *v = Labelled(t.view, n, bar); return v ? v.frame.origin.x : -1; };
  CHECK(at(@"Fixed") > 0 && at(@"Fixed") < at(@"Home") && at(@"Home") < at(@"Group") && at(@"Group") < at(@"Pinned") && at(@"Only") < 0 && at(@"Own") < 0);
  CHECK(Labelled(t.view, @"Pinned", bar).bounds.size.width < 50 && home.hasVisiblePlacement);
  t.sidebar.hidden = NO;
  SIMHostAdvance(1);
  CHECK([owner.seen isEqual:(@[ @"there", @"opening", @"done" ])], "%s", [owner.seen componentsJoinedByString:@" "].UTF8String);
  { UIView *e = Labelled(t.view, @"Hide Sidebar", UIButton.class); CHECK([e convertRect:e.bounds toView:w].origin.y >= w.safeAreaInsets.top); }
  UIView *b = Labelled(t.view, @"B", row), *a = Labelled(t.view, @"A", row), *add = Labelled(t.view, @"Add", act);
  CHECK(b && a && b.frame.origin.y < a.frame.origin.y && add.frame.origin.y > a.frame.origin.y);
  // The same rows after another layout, new ones when a tab changes or the app asks
  [t.view setNeedsLayout]; [t.view layoutIfNeeded];
  CHECK(Labelled(t.view, @"B", row) == b);
  only.badgeValue = @"3";
  SIMHostAdvance(0.1);
  CHECK(Labelled(t.view, @"Only, 3", row));
  only.badgeValue = nil;
  SIMHostAdvance(0.1);
  CHECK(Labelled(t.view, @"Only", row));
  b = Labelled(t.view, @"B", row); [t.sidebar reconfigureItemForTab:only]; CHECK(Labelled(t.view, @"B", row) != b);
  SIMHostAdvance(0.1);
  add = Labelled(t.view, @"Add", act);
  CHECK(!Labelled(t.view, @"C", row) && Labelled(t.view, @"D", row) && !Labelled(t.view, @"Inline", head) && Labelled(t.view, @"Closed", head));
  UIView *mine = Labelled(t.view, @"Own", NSClassFromString(@"_UITabSidebarOwnRow"));
  CHECK(mine.bounds.size.height > 44 && !Labelled(t.view, @"Own", row), "%g", mine.bounds.size.height);
  CHECK(Labelled(t.view, @"Home", row).frame.origin.y > 20 && CGRectGetMaxY([bottom convertRect:bottom.bounds toView:w]) == w.bounds.size.height - w.safeAreaInsets.bottom);
  [(UIControl *)add sendActionsForControlEvents:UIControlEventTouchUpInside];
  CHECK(added == 1);
  [(UIControl *)Labelled(t.view, @"Closed", head) sendActionsForControlEvents:UIControlEventTouchUpInside];
  CHECK(Labelled(t.view, @"C", row));
  // The bar has the tab that is shown, whatever its placement.
  [(UIControl *)Labelled(t.view, @"Only", row) sendActionsForControlEvents:UIControlEventTouchUpInside];
  SIMHostAdvance(1);
  CHECK(t.selectedTab == only && at(@"Only") > 0 && t.sidebar.hidden);
  t.selectedTab = group.children[0];
  [(UIControl *)Labelled(t.view, @"Group", head) sendActionsForControlEvents:UIControlEventTouchUpInside];
  CHECK(t.selectedTab == group && (at(@"Only") < 0) == (SIMSystemVersion() < 26));  // iOS 27.2 keeps it
  [t performBatchUpdates:^{ home.hidden = YES; fixed.hidden = YES; CHECK(at(@"Home") >= 0); }];
  CHECK(at(@"Home") < 0 && at(@"Fixed") < 0);
  // Names that don't fit are on pages with arrows, and the chosen one is in view.
  NSMutableArray *many = [NSMutableArray new];
  for (int i = 0; i < 12; i++) [many addObject:tab([NSString stringWithFormat:@"number %d", i], 0)];
  [many addObject:pinned];
  t.tabs = many;
  t.selectedTab = many[11];
  SIMHostAdvance(0.1);
  UIView *(^see)(NSString *) = ^(NSString *n) { return Labelled(t.view, n, [n hasSuffix:@"Page"] ? UIButton.class : bar); };  // nil if it is hidden
  CHECK(see(@"Number 11") && !see(@"Number 0") && see(@"Previous Page") && !see(@"Next Page") && see(@"Pinned").frame.origin.x >= CGRectGetMaxX(see(@"Number 11").frame));
  for (int i = 0; i < 12 && see(@"Previous Page"); i++) { [(UIButton *)see(@"Previous Page") sendActionsForControlEvents:UIControlEventTouchUpInside]; SIMHostAdvance(0.1); }
  CHECK(!see(@"Number 11") && see(@"Number 0") && !see(@"Previous Page") && see(@"Next Page").frame.origin.x >= CGRectGetMaxX(see(@"Pinned").frame));
  // Beside the page, also upright
  t.sidebar.preferredLayout = UITabBarControllerSidebarLayoutTile;
  t.sidebar.preferredPlacement = UITabBarControllerSidebarPlacementSidebar;
  SIMHostAdvance(0.1);
  CHECK(!t.sidebar.hidden && t.selectedViewController.view.safeAreaInsets.left >= 280, "%g", t.selectedViewController.view.safeAreaInsets.left);
  [t.sidebar scrollToTab:many[11] animated:NO];
  w.hidden = YES;
}
// Two buttons with the same top and the same baseline, as in many storyboards: the height of one is also that of the other.
static void TestButtonBaselines(void) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 300)];
  UIButton *a = [UIButton buttonWithType:UIButtonTypeSystem], *b = [UIButton buttonWithType:UIButtonTypeSystem];
  UILabel *beside = [UILabel new];
  beside.text = @"Beside"; beside.font = a.titleLabel.font;
  [a setTitle:@"Change Filter" forState:UIControlStateNormal]; [b setTitle:@"Save" forState:UIControlStateNormal];
  for (UIView *x in @[ a, b, beside ]) { x.translatesAutoresizingMaskIntoConstraints = NO; [v addSubview:x]; }
  [NSLayoutConstraint activateConstraints:@[
    [a.lastBaselineAnchor constraintEqualToAnchor:b.firstBaselineAnchor], [a.topAnchor constraintEqualToAnchor:b.topAnchor], [a.heightAnchor constraintEqualToConstant:44],
    [a.topAnchor constraintEqualToAnchor:v.topAnchor constant:20], [a.leadingAnchor constraintEqualToAnchor:v.leadingAnchor], [b.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
    [beside.firstBaselineAnchor constraintEqualToAnchor:a.firstBaselineAnchor], [beside.centerXAnchor constraintEqualToAnchor:v.centerXAnchor],
  ]];
  [v layoutIfNeeded];
  CHECK(a.frame.size.height == 44 && b.frame.size.height == 44 && a.frame.origin.y == 20);
  CHECK(a.viewForLastBaselineLayout == a.titleLabel && fabs(CGRectGetMidY(beside.frame) - CGRectGetMidY(a.frame)) <= 0.5);
}
// A panel that opens: its table gets more rows while a property animator lays everything out.
@interface GrowingRows : NSObject <UITableViewDataSource>
@end
@implementation GrowingRows
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 100; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:p];
  CGRect f = c.contentView.frame;
  c.contentView.frame = CGRectOffset(f, 0, 30); c.contentView.frame = f;
  CHECK(UIView.inheritedAnimationDuration == 0);
  c.frame = CGRectMake(0, 0, 320, 44);
  c.textLabel.text = [NSString stringWithFormat:@"Cell %d", (int)p.row];
  return c;
}
@end
static void TestRowsInAnOpeningPanel(void) {
  UIView *root = FreshRoot();
  UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(0, 600, 320, 10)];
  UITableView *t = [[UITableView alloc] initWithFrame:panel.bounds style:UITableViewStylePlain];
  t.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  GrowingRows *rows = [GrowingRows new];
  [t registerClass:[UITableViewCell class] forCellReuseIdentifier:@"Cell"];
  t.dataSource = rows;
  [panel addSubview:t];
  [root addSubview:panel];
  SIMHostAdvance(0.1);
  UIViewPropertyAnimator *a = [[UIViewPropertyAnimator alloc] initWithDuration:0.4 timingParameters:[UISpringTimingParameters new]];
  [a addAnimations:^{ panel.frame = CGRectMake(0, 300, 320, 250); [root layoutIfNeeded]; }];
  [a startAnimation];
  for (int k = 0; k < 2; k++) {
    SIMHostAdvance(k ? 3 : 0.1);
    for (int i = 1; i < 4; i++) {
      UITableViewCell *c = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]], *before = [t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:i - 1 inSection:0]];
      CHECK(c && before);
      NEAR(ShownAt(c.layer, @"position.y") - ShownAt(before.layer, @"position.y"), before.bounds.size.height, 0.5);
    }
  }
  [UIView animateWithDuration:0.2 animations:^{ panel.frame = CGRectMake(0, 0, 320, 600); [root layoutIfNeeded]; }];
  SIMHostAdvance(1);
  CHECK([t cellForRowAtIndexPath:[NSIndexPath indexPathForRow:9 inSection:0]] != nil);
}
// An iPad takes its own pictures and colors from the asset catalog, then those for any device, and an iPhone's last.
static void TestAssetsForAPad(void) {
  NSDictionary *phone = @{@"file" : @"phone", @"traits" : @{@"idiom" : @"iphone"}}, *pad = @{@"file" : @"pad", @"traits" : @{@"idiom" : @"ipad"}};
  NSDictionary *any = @{@"file" : @"any", @"traits" : @{}}, *dark = @{@"file" : @"dark", @"traits" : @{@"idiom" : @"ipad", @"luminosity" : @"dark"}};
  NSDictionary *wide = @{@"file" : @"wide", @"traits" : @{@"idiom" : @"ipad", @"widthClass" : @"regular"}};
  NSString *(^pick)(NSArray *) = ^(NSArray *all) { return SIMPickAsset(all, UITraitCollection.currentTraitCollection, 2)[@"file"]; };
  CHECK([pick(@[ phone, any, pad ]) isEqual:@"pad"]);
  CHECK([pick(@[ phone, any ]) isEqual:@"any"]);
  CHECK([pick(@[ phone, dark ]) isEqual:@"phone"]);
  CHECK([pick(@[ pad, wide, phone ]) isEqual:@"wide"]);
}
static UIView *Spoken(UIView *v, NSString *label) {
  if (v.hidden || v.alpha == 0) return nil;
  if (v.isAccessibilityElement && [v.accessibilityLabel isEqual:label]) return v;
  for (UIView *s in v.subviews) { UIView *f = Spoken(s, label); if (f) return f; }
  return nil;
}
static void TestSharingOnAPad(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIViewController *page = [UIViewController new];
  w.rootViewController = [[UINavigationController alloc] initWithRootViewController:page];
  page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAction target:nil action:NULL];
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[ @"Hello" ] applicationActivities:nil];
  CHECK(share.popoverPresentationController != nil);
  share.popoverPresentationController.barButtonItem = page.navigationItem.rightBarButtonItem;
  [page presentViewController:share animated:NO completion:nil];
  SIMHostAdvance(0.1);
  CGRect f = [share.view convertRect:share.view.bounds toView:nil];
  if (SIMSystemVersion() < 26) CHECK(fabs(f.origin.y - 64) < 1.5 || fabs(f.origin.y - 77) < 1.5);  // it points at the symbol, not at the whole button
  CHECK(f.size.width >= 375 && f.size.width < 400 && CGRectGetMaxX(f) > 780 && f.origin.y < 120 && (SIMSystemVersion() >= 26 ? f.size.height == 359 : f.size.height == 569));  // on iOS 18 with its arrow
  // Closed by a tap outside, so without a button for it. Places from Apple's pictures of page share, test app 24.
  UIControl *copy = (UIControl *)Spoken(share.view, @"Copy");
  CGRect at = [copy convertRect:copy.bounds toView:copy.superview];
  CHECK(copy && !Spoken(share.view, @"Close") && (SIMSystemVersion() >= 26 ? fabs(CGRectGetMidX(at) - 58.5) < 0.6 && at.origin.y == 241.5 : at.origin.x == 16 && at.origin.y == 200 && at.size.width == 343 && at.size.height == 50));
  __block UIActivityType chosen = nil;
  share.completionWithItemsHandler = ^(UIActivityType t, BOOL done, NSArray *r, NSError *x) { if (done) chosen = t; };
  [copy sendActionsForControlEvents:UIControlEventTouchUpInside];
  SIMHostAdvance(1);
  CHECK([chosen isEqual:UIActivityTypeCopyToPasteboard] && [UIPasteboard.generalPasteboard.string isEqual:@"Hello"] && !page.presentedViewController);
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.1);
  UIAlertController *choices = [UIAlertController alertControllerWithTitle:@"Pick" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
  [choices addAction:[UIAlertAction actionWithTitle:@"One" style:UIAlertActionStyleDefault handler:nil]];
  [page presentViewController:choices animated:NO completion:nil];
  choices.popoverPresentationController.sourceView = page.view;  // iOS looks only when this code has returned
  SIMHostAdvance(0.1);
  CHECK(page.presentedViewController == choices && choices.view.bounds.size.width < 400);
  [page dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.1);
}
// An editor's page: title first, groups in the middle, search at the end of the bar and a toolbar. Numbers from Apple's pictures of page bars, test app 24.
static void TestEditorBarsOnAPad(void) {
  const BOOL glass = SIMSystemVersion() >= 26;
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  const CGFloat wide = w.bounds.size.width, tall = w.bounds.size.height;
  UIViewController *p = [UIViewController new];
  p.title = @"Bars";
  p.navigationItem.style = UINavigationItemStyleEditor;
  p.navigationItem.customizationIdentifier = @"bars";
  NSMutableArray *groups = [NSMutableArray new];
  for (NSString *n in @[ @"bold", @"italic", @"underline" ]) [groups addObject:[[[UIBarButtonItem alloc] initWithTitle:n image:[UIImage systemImageNamed:n] target:nil action:nil menu:nil] creatingFixedGroup]];
  p.navigationItem.centerItemGroups = groups;
  p.navigationItem.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
  UIView *own = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 60, 30)];
  p.toolbarItems = @[ [[UIBarButtonItem alloc] initWithCustomView:own] , [UIBarButtonItem flexibleSpaceItem] ];
  UINavigationController *c = [[UINavigationController alloc] initWithRootViewController:p];
  c.toolbarHidden = NO;
  w.rootViewController = c;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  [w layoutIfNeeded];
  UISearchBar *s = p.navigationItem.searchController.searchBar;
  CGRect f = [s.searchTextField convertRect:s.searchTextField.bounds toView:nil], bar = [c.toolbar convertRect:c.toolbar.bounds toView:nil];
  CHECK(fabs(f.size.width - 240) < 1 && CGRectGetMinY(f) < 60 && fabs(CGRectGetMaxX(f) - (wide - (glass ? 10 : 20))) < 1);
  CHECK([[[c.navigationBar simAccessibilityChildren] valueForKey:@"accessibilityLabel"] containsObject:@"More"] == !glass);
  if (glass) CHECK(CGRectGetMaxY(bar) == tall - 20 && bar.size.height == 44 && p.view.safeAreaInsets.bottom == 74);
  w.hidden = YES;
}
// The bar of a page shares its row with an iPad's tabs. Numbers from Apple's pictures of test app 24, page tabs-bars.
// A button with only a symbol says what Apple's says.
static void TestSpokenButtons(void) {
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
  CHECK([b.accessibilityLabel isEqual:@"Close"]);
  [b setTitle:@"Stop" forState:UIControlStateNormal];
  CHECK([b.accessibilityLabel isEqual:@"Stop"]);
  b.accessibilityLabel = @"Mine";
  CHECK([b.accessibilityLabel isEqual:@"Mine"]);
  UIButtonConfiguration *c = [UIButtonConfiguration plainButtonConfiguration];
  c.image = [UIImage systemImageNamed:@"xmark"];
  CHECK([[UIButton buttonWithConfiguration:c primaryAction:nil].accessibilityLabel isEqual:@"Close"]);
}
static void TestBarsBesideTabs(void) {
  const BOOL glass = SIMSystemVersion() >= 26, wide = UIScreen.mainScreen.bounds.size.width > 1000;
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UITabBarController *t = [UITabBarController new];
  NSMutableArray *pages = [NSMutableArray new];
  for (NSString *n in @[ @"Home", @"Library", @"Radio", @"Albums", @"Songs" ]) {
    UIViewController *p = [UIViewController new];
    p.title = [n stringByAppendingString:@" page"];
    UINavigationController *c = [[UINavigationController alloc] initWithRootViewController:p];
    c.tabBarItem = [[UITabBarItem alloc] initWithTitle:n image:nil tag:0];
    [pages addObject:c];
  }
  t.viewControllers = pages;
  w.rootViewController = t;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  UINavigationController *c = pages[0];
  UIViewController *first = c.topViewController;
  CGFloat (^top)(void) = ^{ [w layoutIfNeeded]; return c.topViewController.view.safeAreaInsets.top; };
  // The small title of a first page doesn't show, that of the next one has a row below the tabs.
  const CGFloat plain = top();
  CHECK(!Spoken(c.navigationBar, @"Home page"));
  UIViewController *next = [UIViewController new];
  next.title = @"Next page";
  [c pushViewController:next animated:NO];
  SIMHostAdvance(0.1);
  CHECK(fabs(top() - plain - (glass ? 54 : 40.5)) < 0.6 && Spoken(c.navigationBar, @"Next page"));
  [c popViewControllerAnimated:NO];
  // So does a view in the middle of the bar.
  UISegmentedControl *parts = [[UISegmentedControl alloc] initWithItems:@[ @"Income", @"Spending" ]];
  first.navigationItem.titleView = parts;
  SIMHostAdvance(0.1);
  CGRect f = [parts convertRect:parts.bounds toView:nil];
  CHECK(fabs(top() - plain - (glass ? 54 : 40.5)) < 0.6 && fabs(CGRectGetMidY(f) - plain - (glass ? 22 : 13.5)) < 1 && fabs(CGRectGetMidX(f) - w.bounds.size.width / 2) < 1 && f.size.height == (glass ? 48 : 31));
  first.navigationItem.titleView = nil;
  SIMHostAdvance(0.1);
  CHECK(top() == plain);
  // Buttons without room.
  __block NSString *last = nil;
  UIBarButtonItem *(^button)(NSString *) = ^(NSString *n) { return [[UIBarButtonItem alloc] initWithPrimaryAction:[UIAction actionWithTitle:@"" image:[UIImage systemImageNamed:n] identifier:nil handler:^(UIAction *a) { last = n; }]]; };
  NSMutableArray *lefts = [NSMutableArray new], *rights = [NSMutableArray new];
  for (NSString *n in @[ @"folder", @"tray", @"doc", @"book", @"bell", @"tag" ]) [lefts addObject:button(n)];
  for (NSString *n in @[ @"plus", @"trash", @"pencil", @"flag", @"star", @"heart" ]) [rights addObject:button(n)];
  first.navigationItem.leftBarButtonItems = lefts;
  first.navigationItem.rightBarButtonItems = rights;
  SIMHostAdvance(0.1);
  UINavigationBar *bar = c.navigationBar;
  CHECK((Spoken(bar, @"move") != nil) == (wide || !glass) && (Spoken(bar, @"tag") != nil) == wide);
  CHECK(Spoken(bar, @"love") && Spoken(bar, @"favorite") && (Spoken(bar, @"trash") != nil) == wide);
  UIControl *more = (UIControl *)Spoken(bar, @"More");
  CHECK((more != nil) == (glass && !wide));
  if (more) {
    [more beginTrackingWithTouch:nil withEvent:nil];
    SIMHostAdvance(0.6);
    CHECK(Spoken(w, @"flag") && Spoken(w, @"add"));
    [more cancelTrackingWithEvent:nil];
  }
  // The first of several is exchanged, and the others stay.
  first.navigationItem.rightBarButtonItem = button(@"photo");
  CHECK(first.navigationItem.rightBarButtonItems.count == 6 && first.navigationItem.rightBarButtonItems[1] == rights[1]);
  first.navigationItem.rightBarButtonItem = nil;
  CHECK(!first.navigationItem.rightBarButtonItems.count);
  // Search is only its symbol until it is used.
  UISearchController *s = [[UISearchController alloc] initWithSearchResultsController:nil];
  first.navigationItem.leftBarButtonItems = nil;
  first.navigationItem.rightBarButtonItems = @[ button(@"plus") ];
  first.navigationItem.searchController = s;
  SIMHostAdvance(0.1);
  UIControl *symbol = (UIControl *)Spoken(bar, @"Search");
  CHECK(s.searchBar.hidden == !wide && Spoken(bar, @"add"));
  if (!wide) {
    CHECK(symbol != nil);
    [symbol sendActionsForControlEvents:UIControlEventTouchUpInside];
    SIMHostAdvance(0.6);
    CHECK(s.active && !s.searchBar.hidden && (Spoken(bar, @"add") != nil) == !glass && bar.simTabsAway && !Spoken(t.view, @"Radio"));
    CGRect field = [s.searchBar convertRect:s.searchBar.bounds toView:nil];
    CHECK(field.origin.x > w.bounds.size.width / 2 && CGRectGetMaxX(field) <= w.bounds.size.width + 16);
    s.active = NO;
    SIMHostAdvance(0.6);
    CHECK(s.searchBar.hidden && Spoken(bar, @"add") && Spoken(bar, @"Search") && !bar.simTabsAway && Spoken(t.view, @"Radio"));
  }
  // Buttons in the middle of an editor page are in a menu, and its title shows.
  first.navigationItem.searchController = nil;
  first.navigationItem.style = UINavigationItemStyleEditor;
  first.navigationItem.centerItemGroups = @[ [button(@"flag") creatingFixedGroup] ];
  SIMHostAdvance(0.1);
  CHECK(!Spoken(bar, @"flag") && Spoken(bar, @"More") && Spoken(bar, @"Home page"));
  w.hidden = YES;
}
@interface ColumnWatcher : NSObject <UISplitViewControllerDelegate>
@property NSMutableArray<NSString *> *told;
@end
@implementation ColumnWatcher
- (void)splitViewController:(UISplitViewController *)s willShowColumn:(UISplitViewControllerColumn)c { [self.told addObject:[NSString stringWithFormat:@"will show %ld", (long)c]]; }
- (void)splitViewController:(UISplitViewController *)s didShowColumn:(UISplitViewControllerColumn)c { [self.told addObject:[NSString stringWithFormat:@"shown %ld", (long)c]]; }
- (void)splitViewController:(UISplitViewController *)s willHideColumn:(UISplitViewControllerColumn)c { [self.told addObject:[NSString stringWithFormat:@"will hide %ld", (long)c]]; }
- (void)splitViewController:(UISplitViewController *)s didHideColumn:(UISplitViewControllerColumn)c { [self.told addObject:[NSString stringWithFormat:@"hidden %ld", (long)c]]; }
@end
static void TestInspector(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  CGFloat W = w.bounds.size.width;
  UISplitViewController *s = [[UISplitViewController alloc] initWithStyle:UISplitViewControllerStyleDoubleColumn];
  ColumnWatcher *told = [ColumnWatcher new];
  told.told = [NSMutableArray new];
  s.delegate = told;
  UIViewController *list = [UIViewController new], *page = [UIViewController new], *side = [UIViewController new];
  [s setViewController:list forColumn:UISplitViewControllerColumnPrimary];
  [s setViewController:page forColumn:UISplitViewControllerColumnSecondary];
  [s setViewController:side forColumn:UISplitViewControllerColumnInspector];
  w.rootViewController = s;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  CGRect (^at)(UIViewController *) = ^(UIViewController *c) { return [c.view convertRect:c.view.bounds toView:w]; };
  CHECK([s isShowingColumn:UISplitViewControllerColumnPrimary] && ![s isShowingColumn:UISplitViewControllerColumnInspector] && page.view.safeAreaInsets.right == 0);
  [s showColumn:UISplitViewControllerColumnInspector];
  SIMHostAdvance(1);
  CHECK([s isShowingColumn:UISplitViewControllerColumnInspector] && CGRectEqualToRect(at(side), CGRectMake(W - 280, 0, 280, w.bounds.size.height)), "%s", NSStringFromCGRect(at(side)).UTF8String);
  CHECK(page.view.safeAreaInsets.right == 280 && side.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassCompact && side.parentViewController == s);
  s.minimumInspectorColumnWidth = s.maximumInspectorColumnWidth = 250;
  SIMHostAdvance(0.1);
  CHECK(at(side).size.width == 250);
  [s hideColumn:UISplitViewControllerColumnPrimary];
  [s hideColumn:UISplitViewControllerColumnInspector];
  SIMHostAdvance(1);
  CHECK(![s isShowingColumn:UISplitViewControllerColumnPrimary] && page.view.safeAreaInsets.right == 0 && at(side).origin.x == W);
  CHECK([told.told isEqual:(@[ @"will show 4", @"shown 4", @"will hide 0", @"will hide 4", @"hidden 4", @"hidden 0" ])], "%s", [told.told componentsJoinedByString:@", "].UTF8String);
  // In a narrow window it closes, and comes back as a sheet when the app shows it.
  [s showColumn:UISplitViewControllerColumnInspector];
  SIMHostAdvance(1);
  Window(504);
  SIMHostAdvance(1);
  CHECK(s.collapsed && ![s isShowingColumn:UISplitViewControllerColumnInspector] && !side.presentingViewController);
  [s showColumn:UISplitViewControllerColumnInspector];
  SIMHostAdvance(1);
  CHECK(side.presentingViewController && [s isShowingColumn:UISplitViewControllerColumnInspector]);
  [s hideColumn:UISplitViewControllerColumnInspector];
  SIMHostAdvance(1);
  CHECK(!side.presentingViewController);
  Window(W);
  w.hidden = YES;
}
// The app's own view at the bottom, under tabs that are at the top. Measured on an 11-inch iPad with iOS 27.2.
static void TestAccessoryOnAPad(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  CGSize z = w.bounds.size;
  UITabBarController *t = [UITabBarController new];
  t.tabs = @[ [[UITab alloc] initWithTitle:@"One" image:nil identifier:@"one" viewControllerProvider:^(UITab *_) { return [UIViewController new]; }] ];
  t.mode = UITabBarControllerModeTabSidebar;
  UIView *player = [UIView new];
  t.bottomAccessory = [[UITabAccessory alloc] initWithContentView:player];
  w.rootViewController = t;
  [w makeKeyAndVisible];
  t.sidebar.hidden = YES;
  SIMHostAdvance(1);
  CGFloat up = w.safeAreaInsets.bottom + 64;
  CHECK(Near([player convertRect:player.bounds toView:nil], 20, z.height - up, z.width - 40, 64));
  CHECK(t.viewControllers[0].view.safeAreaInsets.bottom == up && player.traitCollection.tabAccessoryEnvironment == UITabAccessoryEnvironmentRegular);
  t.sidebar.hidden = NO;
  SIMHostAdvance(1);
  CHECK(Near([player convertRect:player.bounds toView:nil], 300, z.height - up, z.width - 320, 64));
  w.hidden = YES;
}
// A card in the middle of an iPad has no safe area below. Its tab bar keeps the distance to the edge that it has to the sides.
static void TestTabsInACard(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  w.rootViewController = [UIViewController new];
  [w makeKeyAndVisible];
  UITabBarController *tabs = [UITabBarController new];
  UIViewController *a = [UIViewController new], *b = [UIViewController new];
  a.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"A" image:nil tag:0];
  b.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"B" image:nil tag:1];
  tabs.viewControllers = @[ a, b ];
  tabs.modalPresentationStyle = UIModalPresentationFormSheet;
  [w.rootViewController presentViewController:tabs animated:NO completion:nil];
  SIMHostAdvance(0.5);
  CGFloat high = SIMSystemVersion() >= 26 ? 83 : 49;
  CHECK(tabs.view.bounds.size.width < 834 && tabs.tabBar.superview && tabs.tabBar.bounds.size.height == high);
  CHECK(CGRectGetMaxY(tabs.tabBar.frame) == tabs.view.bounds.size.height && a.view.safeAreaInsets.bottom == high);
  [w.rootViewController dismissViewControllerAnimated:NO completion:nil];
  w.hidden = YES;
}
static void TestPadWindows(void) {
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UISplitViewController *s = [[UISplitViewController alloc] initWithStyle:UISplitViewControllerStyleDoubleColumn];
  WindowPage *list = [WindowPage new], *detail = [WindowPage new], *more = [WindowPage new];
  [s setViewController:list forColumn:UISplitViewControllerColumnPrimary];
  [s setViewController:detail forColumn:UISplitViewControllerColumnSecondary];
  w.rootViewController = s;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  [detail.navigationController pushViewController:more animated:NO];
  UINavigationController *own = detail.navigationController;
  CHECK(!s.collapsed && own != list.navigationController && detail.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular);
  s.preferredDisplayMode = UISplitViewControllerDisplayModeOneBesideSecondary;  // the button hasn't been used yet
  s.minimumPrimaryColumnWidth = s.maximumPrimaryColumnWidth = 300;
  CHECK(s.primaryColumnWidth == 300 && s.supplementaryColumnWidth == 0);
  s.minimumPrimaryColumnWidth = s.maximumPrimaryColumnWidth = UISplitViewControllerAutomaticDimension;
  CHECK(s.displayMode == UISplitViewControllerDisplayModeOneBesideSecondary && [list.view convertRect:list.view.bounds toView:nil].origin.x == 0);
  s.preferredDisplayMode = UISplitViewControllerDisplayModeSecondaryOnly;
  CHECK([list.view convertRect:list.view.bounds toView:nil].origin.x < 0);
  s.preferredDisplayMode = UISplitViewControllerDisplayModeAutomatic;
  Window(504);
  CHECK(w.bounds.size.width == 504 && UIScreen.mainScreen.bounds.size.width == 834 && UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad);
  CHECK(more.widths == 1);  // the page on top hears of it once
  CHECK(s.collapsed && s.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassCompact && s.traitCollection.verticalSizeClass == UIUserInterfaceSizeClassRegular);
  CHECK([list.navigationController.viewControllers isEqual:(@[ list, detail, more ])]);
  Window(700);  // wide enough for columns
  if (SIMSystemVersion() >= 26) CHECK([list.view convertRect:list.view.bounds toView:nil].origin.x < 0);  // but the list waits for its button
  CHECK(!s.collapsed && detail.navigationController == own && [own.viewControllers isEqual:(@[ detail, more ])] && [list.navigationController.viewControllers isEqual:@[ list ]]);
  Window(834);
  CHECK(w.bounds.size.width == 834 && detail.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular);

  // Tabs go to the bottom, and an open popover becomes a sheet. The page in it doesn't hear of that.
  UITabBarController *t = [UITabBarController new];
  WindowPage *home = [WindowPage new], *note = [WindowPage new];
  home.tabBarItem.title = @"Home";
  t.viewControllers = @[ home, [WindowPage new] ];
  w.rootViewController = t;
  SIMHostAdvance(0.1);
  CHECK(t.tabBar.hidden);
  home.tabBarItem.badgeValue = @"7";
  BOOL badge = NO;
  NSMutableArray<UIView *> *all = [NSMutableArray arrayWithObject:t.view];
  for (NSUInteger i = 0; i < all.count; i++) { [all addObjectsFromArray:all[i].subviews]; UILabel *l = (UILabel *)all[i]; badge |= [l isKindOfClass:UILabel.class] && [l.text isEqual:@"7"] && ![l isDescendantOfView:t.tabBar]; }
  CHECK(badge);
  note.modalPresentationStyle = UIModalPresentationPopover;
  note.preferredContentSize = CGSizeMake(200, 80);
  note.popoverPresentationController.sourceView = home.view;
  note.popoverPresentationController.sourceRect = CGRectMake(100, 300, 10, 10);
  [home presentViewController:note animated:NO completion:nil];
  SIMHostAdvance(0.1);
  CHECK(note.view.bounds.size.width < 300 && note.appears == 1);
  note.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
  CHECK(note.view.superview.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark && home.view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight, "a dark page has a dark bubble");
  note.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
  CHECK(note.view.superview.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight);
  Window(504);
  CHECK(!t.tabBar.hidden && note.view.bounds.size.width == 504 && note.presentingViewController == t && note.appears == 1 && note.view.alpha == 1);
  Window(834);
  CHECK(t.tabBar.hidden && note.view.bounds.size.width < 300 && note.appears == 1);
  [t dismissViewControllerAnimated:NO completion:nil];

  // Alerts stay in the middle, the system's questions too, also if the window changed since the last one.
  UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Stays centered" message:nil preferredStyle:UIAlertControllerStyleAlert];
  [alert addAction:[UIAlertAction actionWithTitle:@"Fine" style:UIAlertActionStyleDefault handler:nil]];
  [home presentViewController:alert animated:NO completion:nil];
  SIMHostAdvance(0.5);
  CHECK(fabs(Center(@"Fine").x - 417) < 1);
  Window(504);
  CHECK(fabs(Center(@"Fine").x - 252) < 1);
  [t dismissViewControllerAnimated:NO completion:nil];
  for (int i = 0; i < 2; i++) {
    SIMShowQuestion(@"May I?", nil, @"No", @"Yes", ^(BOOL yes) {});
    SIMHostAdvance(0.5);
    CHECK(fabs((Center(@"No").x + Center(@"Yes").x) / 2 - (i ? 417 : 252)) < 1);
    SIMHostTap(Center(@"Yes")); SIMHostAdvance(0.5);
    Window(834);
  }

  // A wide popover's button has no room beside it: above, if it fits.
  WindowPage *above = [WindowPage new];
  above.modalPresentationStyle = UIModalPresentationPopover;
  above.preferredContentSize = CGSizeMake(200, 80);
  above.popoverPresentationController.sourceView = home.view;
  above.popoverPresentationController.sourceRect = CGRectMake(16, 400, 802, 44);
  [home presentViewController:above animated:NO completion:nil];
  SIMHostAdvance(0.1);
  CHECK(above.popoverPresentationController.arrowDirection == UIPopoverArrowDirectionDown);
  [t dismissViewControllerAnimated:NO completion:nil];

  // Under tabs at the top, a title that repeats its tab is left out. Another gets a row of its own.
  WindowPage *shop = [WindowPage new], *mug = [WindowPage new];
  shop.title = @"Shop"; mug.title = @"Mug";
  mug.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
  UINavigationController *store = [[UINavigationController alloc] initWithRootViewController:shop];
  store.navigationBar.prefersLargeTitles = YES;
  store.tabBarItem.title = @"Shop";
  t.viewControllers = @[ store, home ];
  t.selectedIndex = 0;
  SIMHostAdvance(0.1);
  if (SIMSystemVersion() < 26) {
    CHECK(store.navigationBar.bounds.size.height == 64);
    [store pushViewController:mug animated:NO];
    SIMHostAdvance(0.1);
    CHECK(store.navigationBar.bounds.size.height == 104.5);
    [store popViewControllerAnimated:NO];
    SIMHostAdvance(0.1);
    CHECK(store.navigationBar.bounds.size.height == 64);
  } else {
    // iOS 27.2 keeps a large title.
    CHECK(store.navigationBar.bounds.size.height == 106);
    [store pushViewController:mug animated:NO];
    SIMHostAdvance(0.1);
    CHECK(store.navigationBar.bounds.size.height == 108);
    mug.title = @"Shop";
    SIMHostAdvance(0.1);
    CHECK(store.navigationBar.bounds.size.height == 54);
    [store popViewControllerAnimated:NO];
    SIMHostAdvance(0.1);
  }
  // The search tab is last at the bottom too, wherever the app has it. A page's margins are a wide window's.
  UISearchTab *look = [[UISearchTab alloc] initWithViewControllerProvider:^UIViewController *(UITab *_) { return [WindowPage new]; }];
  UITab *first = [[UITab alloc] initWithTitle:@"First" image:nil identifier:@"first" viewControllerProvider:^UIViewController *(UITab *_) { return [WindowPage new]; }];
  UITabBarController *found = [UITabBarController new];
  found.tabs = @[ look, first ];
  w.rootViewController = found;
  Window(504);
  CHECK(found.viewControllers.count == 2 && found.viewControllers.lastObject == look.viewController && found.selectedViewController.view.layoutMargins.left == 20);
  Window(834);

  // Grids are laid out again for the new width.
  NSCollectionLayoutItem *half = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:0.5] heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]]];
  NSCollectionLayoutGroup *row = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:[NSCollectionLayoutDimension absoluteDimension:50]] subitems:@[ half ]];
  UICollectionViewLayout *grid = [[UICollectionViewCompositionalLayout alloc] initWithSection:[NSCollectionLayoutSection sectionWithGroup:row]];
  UICollectionViewController *cells = [[UICollectionViewController alloc] initWithCollectionViewLayout:grid];
  [cells.collectionView registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];
  UICollectionViewDiffableDataSource *source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:cells.collectionView cellProvider:^(UICollectionView *v, NSIndexPath *p, id _) { return [v dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:p]; }];
  NSDiffableDataSourceSnapshot *some = [NSDiffableDataSourceSnapshot new];
  [some appendSectionsWithIdentifiers:@[ @0 ]];
  [some appendItemsWithIdentifiers:@[ @1, @2, @3 ]];
  [source applySnapshot:some animatingDifferences:NO];
  w.rootViewController = cells;
  SIMHostAdvance(0.1);
  NSIndexPath *second = [NSIndexPath indexPathForItem:1 inSection:0];
  CHECK(CGRectEqualToRect([cells.collectionView cellForItemAtIndexPath:second].frame, CGRectMake(417, 0, 417, 50)));
  Window(504);
  CHECK(CGRectEqualToRect([cells.collectionView cellForItemAtIndexPath:second].frame, CGRectMake(252, 0, 252, 50)));
  Window(834);
  w.hidden = YES;
}

static void TestTurning(NSString *dir) {
  SIMDevice up = SIMDeviceIPhone17, side = {874, 402, 3, {20, 62, 20, 62}};
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  TurningTable *t = [TurningTable new];
  t.title = @"Turning";
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:t];
  n.navigationBar.prefersLargeTitles = YES;
  w.rootViewController = n;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  CGFloat tall = n.navigationBar.bounds.size.height;
  __block int turned = 0;
  // How older apps turn the screen. It does nothing since iOS 16.
  CGRect held = UIScreen.mainScreen.bounds;
  [UIDevice.currentDevice setValue:@3 forKey:@"orientation"];
  CHECK(CGRectEqualToRect(held, UIScreen.mainScreen.bounds));
  [UIDevice.currentDevice beginGeneratingDeviceOrientationNotifications];
  id seen = [NSNotificationCenter.defaultCenter addObserverForName:UIDeviceOrientationDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *_) { turned++; [t note:@"device"]; }];
  t.steps = [NSMutableArray new];
  CHECK(!SIMHostTurn(side, NO));
  // The order of iOS 18.0 and 27.2: the scene is ahead, then the screen, then the traits, and the size of the views.
  NSString *steps = [t.steps componentsJoinedByString:@", "];
  CHECK([steps hasPrefix:@"device -|||, to compact --||, size --||, traits ----, layout ----, beside ----"] && [steps hasSuffix:@"end ----"], "%s", steps.UTF8String);
  t.steps = nil;
  CHECK(w.bounds.size.width == 874 && t.view.bounds.size.width == 874 && t.told.width == 874);
  CHECK(((UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject).interfaceOrientation == UIInterfaceOrientationLandscapeRight && UIDevice.currentDevice.orientation == UIDeviceOrientationLandscapeLeft);
  SIMHostAdvance(0.1);
  CHECK([SIMHostStatusBar() isEqual:@"hidden"]);
  CHECK(t.traitCollection.verticalSizeClass == UIUserInterfaceSizeClassCompact && n.navigationBar.bounds.size.height < tall && w.safeAreaInsets.left == 62);
  CHECK(!SIMHostTurn(up, NO));
  // Back at the top, with the large title.
  CHECK(w.bounds.size.width == 402 && n.navigationBar.bounds.size.height == tall && turned == 2);
  SIMHostAdvance(0.1);
  CHECK([SIMHostStatusBar() isEqual:@"dark"]);
  // Sent away by the app: the device is held sideways, the screen stays.
  gTurns = UIInterfaceOrientationMaskPortrait;
  CHECK(SIMHostTurn(side, NO) != nil && w.bounds.size.width == 402 && UIDevice.currentDevice.orientation == UIDeviceOrientationLandscapeLeft);
  gTurns = UIInterfaceOrientationMaskAllButUpsideDown;
  [UIViewController attemptRotationToDeviceOrientation];
  CHECK(gAsked < 0);  // nobody listens
  SIMAskToTurn = Asked;
  [UIViewController attemptRotationToDeviceOrientation];
  CHECK(gAsked == 1);
  CHECK(!SIMHostTurn(up, NO));
  // A full screen page that only runs sideways, and back.
  TurningTable *film = [TurningTable new];
  film.only = UIInterfaceOrientationMaskLandscape;
  film.modalPresentationStyle = UIModalPresentationFullScreen;
  gAsked = -1;
  [n presentViewController:film animated:YES completion:nil];
  SIMHostAdvance(1);
  CHECK(gAsked == 1);
  CHECK(!SIMHostTurn(side, YES) && film.view.bounds.size.width == 874);
  gAsked = -1;
  [n dismissViewControllerAnimated:YES completion:nil];
  SIMHostAdvance(1);
  CHECK(gAsked == 0);
  CHECK(!SIMHostTurn(up, YES) && t.view.bounds.size.width == 402);
  // A sheet follows too.
  TurningTable *sheet = [TurningTable new];
  [n presentViewController:sheet animated:NO completion:nil];
  SIMHostAdvance(0.5);
  CGRect before = [sheet.view convertRect:sheet.view.bounds toView:nil];
  CHECK(!SIMHostTurn(side, NO));
  SIMHostAdvance(0.1);
  CGRect now = [sheet.view convertRect:sheet.view.bounds toView:nil];
  CHECK(AtAbout(CGRectGetMidX(now), 437) && CGRectGetMaxY(now) >= 401 && now.origin.y >= 0 && now.origin.y < 60, "%s", NSStringFromCGRect(now).UTF8String);
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"turned-sheet.png"]));
  CHECK(!SIMHostTurn(up, NO));
  SIMHostAdvance(0.1);
  CHECK(CGRectEqualToRect([sheet.view convertRect:sheet.view.bounds toView:nil], before));
  [n dismissViewControllerAnimated:NO completion:nil];
  SIMHostAdvance(0.1);
  // The keyboard, a banner and an open menu.
  UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(20, 200, 200, 40)];
  [t.view addSubview:field];
  [field becomeFirstResponder];
  SIMShowBanner(@"t", @"Turning", @"", @"This one is centered.", nil, ^(NSString *i, NSString *action, NSString *text) {});
  SIMHostAdvance(1);
  UIWindow *keys = SIMKeyboardWindow();
  CGRect tallKeys = keys.subviews[0].frame;
  __block CGRect said = CGRectZero;
  id moved = [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardDidChangeFrameNotification object:nil queue:nil usingBlock:^(NSNotification *x) { said = [x.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue]; }];
  CHECK(!SIMHostTurn(side, NO));
  SIMHostAdvance(0.1);
  CGRect low = keys.subviews[0].frame, b = SIMBannerWindow().subviews.lastObject.frame;
  CHECK(low.size.width == 874 && CGRectGetMaxY(low) == 402 && low.size.height < 240, "%s", NSStringFromCGRect(low).UTF8String);
  CHECK(CGRectEqualToRect(said, low));
  CHECK(AtAbout(CGRectGetMidX(b), 437), "%s", NSStringFromCGRect(b).UTF8String);
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"turned-keyboard.png"]));
  CHECK(!SIMHostTurn(up, NO));
  SIMHostAdvance(0.1);
  CHECK(CGRectEqualToRect(keys.subviews[0].frame, tallKeys), "%s", NSStringFromCGRect(keys.subviews[0].frame).UTF8String);
  [NSNotificationCenter.defaultCenter removeObserver:moved];
  [field resignFirstResponder];
  [field removeFromSuperview];
  UIButton *menu = [UIButton buttonWithType:UIButtonTypeSystem];
  [menu setTitle:@"Menu" forState:UIControlStateNormal];
  menu.frame = CGRectMake(20, 200, 100, 40);
  menu.menu = [UIMenu menuWithChildren:@[ [UIAction actionWithTitle:@"One" image:nil identifier:nil handler:^(UIAction *a) {}] ]];
  menu.showsMenuAsPrimaryAction = YES;
  [t.view addSubview:menu];
  SIMHostAdvance(1);
  CGPoint at = [menu convertPoint:CGPointMake(50, 20) toView:nil];
  UIView *hit = [w hitTest:at withEvent:nil];
  CHECK(hit == menu, "%@ %s", hit, NSStringFromCGPoint(at).UTF8String);
  SIMHostTap(at);
  SIMHostAdvance(0.6);
  Class card = NSClassFromString(@"_UIContextMenuContainerView");
  BOOL (^open)(void) = ^{ for (UIView *v in w.subviews) if ([v isKindOfClass:card]) return YES; return NO; };
  CHECK(open());
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"turned-menu.png"]));
  CHECK(!SIMHostTurn(side, NO));
  [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  SIMHostAdvance(0.5);
  CHECK(!open());
  CHECK(!SIMHostTurn(up, NO));
  [menu removeFromSuperview];
  SIMHostAdvance(0.1);
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"turned-back.png"]));
  SIMAskToTurn = NULL;
  [NSNotificationCenter.defaultCenter removeObserver:seen];
  w.hidden = YES;
}

// How much of a view is covered, from what is on the screen: white under a black symbol.
static double Covered(UIView *v) {
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"uikit-symbol-effects-%d.png", getpid()]];  // tests run side by side
  SIMHostWritePNG(path);
  UIImage *i = [UIImage imageWithContentsOfFile:path];
  [NSFileManager.defaultManager removeItemAtPath:path error:NULL];
  CGRect r = [v convertRect:CGRectInset(v.bounds, -30, -30) toView:nil];
  double sum = 0;
  size_t w = CGImageGetWidth(i.CGImage), h = CGImageGetHeight(i.CGImage);
  NSMutableData *d = [NSMutableData dataWithLength:w * h * 4];
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(d.mutableBytes, w, h, 8, w * 4, rgb, kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(c, CGRectMake(0, 0, w, h), i.CGImage);
  const uint8_t *p = d.bytes;
  for (int y = CGRectGetMinY(r) * 3; y < CGRectGetMaxY(r) * 3; y++) for (int x = CGRectGetMinX(r) * 3; x < CGRectGetMaxX(r) * 3; x++) sum += 1 - p[(y * w + x) * 4 + 1] / 255.0;
  CGContextRelease(c);
  return sum / 9;
}
static void TestSymbolEffects(void) {
  UIViewController *host = [UIViewController new];
  host.view.backgroundColor = UIColor.whiteColor;
  gWindow.rootViewController = host;
  UIImage *square = [UIImage systemImageNamed:@"square.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:52]];
  if (!square) return;
  UIImageView *v = [[UIImageView alloc] initWithImage:square];
  v.tintColor = UIColor.blackColor;
  v.center = CGPointMake(200, 400);
  [host.view addSubview:v];
  SIMHostAdvance(0.1);
  double rest = Covered(v);
  CHECK(rest > 500);
  __block int done = 0, finished = 0;
  void (^count)(UISymbolEffectCompletionContext *) = ^(UISymbolEffectCompletionContext *c) { done++; finished += c.finished; CHECK(c.sender == v); };
  NSSymbolEffectOptions *plain = [NSSymbolEffectOptions options];
  // A bounce grows, ends, and leaves the view as it was.
  [v addSymbolEffect:[NSSymbolBounceEffect effect] options:plain animated:YES completion:count];
  SIMHostAdvance(0.2);
  CHECK(Covered(v) > rest * 1.4, "%g %g", Covered(v), rest);
  CHECK(!done);
  SIMHostAdvance(0.8);
  NEAR(Covered(v), rest, rest * 0.01);
  CHECK(done == 1 && finished == 1 && v.layer.contents);
  // Without animation there is nothing to see of it.
  __block int skipped = 0;
  [v addSymbolEffect:[NSSymbolPulseEffect effect] options:plain animated:NO completion:^(UISymbolEffectCompletionContext *c) { skipped++; }];
  SIMHostAdvance(1);
  NEAR(Covered(v), rest, rest * 0.01);
  CHECK(skipped == 1);
  // Gone until it appears.
  [v addSymbolEffect:[NSSymbolDisappearEffect effect] options:plain animated:YES completion:count];
  SIMHostAdvance(0.5);
  NEAR(Covered(v), 0, 1);
  CHECK(done == 2);
  [v addSymbolEffect:[NSSymbolAppearEffect effect]];
  SIMHostAdvance(0.5);
  NEAR(Covered(v), rest, rest * 0.01);
  [v addSymbolEffect:[NSSymbolDrawOffEffect effect] options:plain animated:NO];
  SIMHostAdvance(0.05);
  NEAR(Covered(v), 0, 1);
  [v removeAllSymbolEffectsWithOptions:plain animated:NO];
  NEAR(Covered(v), rest, rest * 0.01);
  // Scaled until it is removed.
  [v addSymbolEffect:[NSSymbolScaleEffect scaleUpEffect]];
  SIMHostAdvance(3);
  NEAR(Covered(v), rest * 1.5625, rest * 0.01);
  [v removeSymbolEffectOfType:[NSSymbolScaleEffect effect] options:plain animated:YES completion:count];
  SIMHostAdvance(0.5);
  NEAR(Covered(v), rest, rest * 0.01);
  CHECK(done == 3);
  // Goes on until it is removed, and then ends its round.
  [v addSymbolEffect:[NSSymbolPulseEffect effect]];
  SIMHostAdvance(5);
  NEAR(Covered(v), rest * 0.3, rest * 0.02);
  [v removeAllSymbolEffects];
  SIMHostAdvance(0.5);
  CHECK(Covered(v) < rest * 0.8);
  SIMHostAdvance(1);
  NEAR(Covered(v), rest, rest * 0.01);
  // The new image is there at once for the app, and on the screen after the old one has shrunk.
  UIImage *circle = [UIImage systemImageNamed:@"circle.fill" withConfiguration:square.configuration];
  [v setSymbolImage:circle withContentTransition:[NSSymbolReplaceContentTransition transition] options:plain completion:count];
  CHECK(v.image == circle);
  SIMHostAdvance(0.2);
  CHECK(Covered(v) < rest * 0.5);
  SIMHostAdvance(0.6);
  double round = Covered(v);
  CHECK(done == 4 && round > rest * 0.7);
  v.image = square; v.image = circle;
  NEAR(Covered(v), round, round * 0.01);
  // Pictures that aren't symbols stay as they are.
  v.image = [UIImage imageNamed:@"Pattern"];
  [v addSymbolEffect:[NSSymbolBounceEffect effect] options:plain animated:YES completion:count];
  CHECK(done == 5 && finished == 4);
  // Values are compared by what they ask for.
  CHECK([[[NSSymbolBounceEffect effect] effectWithWholeSymbol] isEqual:[[NSSymbolBounceEffect effect] effectWithWholeSymbol]]);
  CHECK(![[NSSymbolBounceEffect effect] isEqual:[NSSymbolBounceEffect bounceDownEffect]]);
}

// An app without a launch screen on iOS 18: 320 x 480 points, scaled to the screen's width, as measured on an iPhone 16.
static void TestSmallWindow(NSString *dir) {
  CHECK(UIScreen.mainScreen.bounds.size.width == 320 && UIScreen.mainScreen.bounds.size.height == 480);
  CHECK(UIScreen.mainScreen.nativeBounds.size.width == 960 && UIScreen.mainScreen.nativeScale == 3);
  UIWindow *w = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIViewController *page = [UIViewController new];
  page.view.backgroundColor = [UIColor colorWithRed:1 green:0.8 blue:0 alpha:1];
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  b.frame = CGRectMake(100, 200, 120, 44);
  [b setTitle:@"Play" forState:UIControlStateNormal];
  __block int taps = 0;
  [b addAction:[UIAction actionWithHandler:^(UIAction *a) { taps++; }] forControlEvents:UIControlEventTouchUpInside];
  [page.view addSubview:b];
  w.rootViewController = page;
  [w makeKeyAndVisible];
  SIMHostAdvance(0.1);
  UIEdgeInsets e = page.view.safeAreaInsets;
  CHECK(e.top == 20 && e.bottom == 0 && e.left == 0);
  // Trees and touches are in the points of the device's screen.
  NSArray<NSNumber *> *f = SIMHostFindElement(@"Play")[@"frame"];
  CGFloat k = 393 / 320.0, top = (852 - 480 * k) / 2;
  CHECK(fabs(f[0].doubleValue - 100 * k) < 0.01 && fabs(f[1].doubleValue - (top + 200 * k)) < 0.01 && fabs(f[2].doubleValue - 120 * k) < 0.01);
  CHECK([SIMHostAccessibilityTree()[@"frame"][3] doubleValue] == 852);
  SIMHostTap(CGPointMake(160 * k, top + 222 * k));
  CHECK(taps == 1);
  SIMHostTap(CGPointMake(160, 60));  // on the black
  CHECK(taps == 1);
  CHECK([SIMHostStatusBar() isEqual:@"light"]);
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:@"small-window.png"]));
}

int main(int argc, char **argv) {
  @autoreleasepool {
    NSString *dir = argc > 1 ? @(argv[1]) : @"/tmp/uikit-out";
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    gLog = [NSMutableArray new];
    // Started once more by itself, to check the launch argument.
    if (argc > 2 && !strcmp(argv[2], "-AppleLanguages")) return ![NSLocale.preferredLanguages.firstObject isEqual:@"fr"];
    CHECK(system([NSString stringWithFormat:@"'%s' /tmp -AppleLanguages '(fr)'", argv[0]].UTF8String) == 0);
    // And as in a download, where the folder that GNUstep was built for doesn't exist.
    if (argc > 2 && !strcmp(argv[2], "moved"))
      return ![NSLocale.preferredLanguages.firstObject isEqual:@"en"] || ![NSBundle bundleForLibrary:@"gnustep-base"];
    [@"GNUSTEP_SYSTEM_LIBRARY=/tmp/not-there\nGNUSTEP_LOCAL_LIBRARY=/tmp/not-there\nGNUSTEP_NETWORK_LIBRARY=/tmp/not-there\n"
        writeToFile:[dir stringByAppendingPathComponent:@"moved.conf"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    CHECK(system([NSString stringWithFormat:@"GNUSTEP_CONFIG_FILE='%@/moved.conf' '%s' /tmp moved", dir, argv[0]].UTF8String) == 0);
    if (argc > 2 && !strcmp(argv[2], "windows")) {
      SIMHostSetDevice(gPad);
      SIMHostLaunch(nil);
      TestSharingOnAPad(); TestBarsBesideTabs(); TestEditorBarsOnAPad(); TestTabsInACard(); TestPadWindows(); TestRowsInAnOpeningPanel(); TestAssetsForAPad();
      TestTabSidebar();
      if (SIMSystemVersion() >= 26) { TestInspector(); TestAccessoryOnAPad(); }
      printf("%d checks of an iPad's windows, %d failed\n", gChecks, gFailures);
      return gFailures ? 1 : 0;
    }
    if (argc > 2 && !strcmp(argv[2], "first")) { SIMStartApp(nil, @"FirstDelegate"); return gFirstLayouts ? 0 : 1; }
    if (argc > 2 && !strcmp(argv[2], "small")) {
      SIMHostSmallWindow = YES;
      SIMHostSetDevice(SIMDeviceIPhone16);
      SIMHostLaunch(nil);
      TestSmallWindow(dir);
      printf("%d checks in a small window, %d failed\n", gChecks, gFailures);
      return gFailures > 0;
    }
    if (argc > 2 && !strcmp(argv[2], "sideways")) {
      SIMHostSetDevice((SIMDevice){852, 393, 3, {0, 59, 21, 59}});
      LaunchForTests();
      TestSideways(dir);
      printf("%d checks sideways, %d failed\n", gChecks, gFailures);
      return gFailures > 0;
    }
    if (argc > 2 && !strcmp(argv[2], "turning")) {
      LaunchForTests();
      TestTurning(dir);
      printf("%d checks while turning, %d failed\n", gChecks, gFailures);
      return gFailures > 0;
    }
    if (argc > 2 && !strcmp(argv[2], "iphone16")) {
      SIMHostSetDevice(SIMDeviceIPhone16);
      SIMHostSetHardwareKeyboard(YES);
      LaunchForTests();
      if (argc > 3) {  // one test alone, while working on it
        gWindow = UIApplication.sharedApplication.keyWindow ?: gWindow;
        if (!strcmp(argv[3], "title")) TestTitleMenu(dir);
        if (!strcmp(argv[3], "narrow")) { TestNarrowTables(); TestWrappedButtons(); TestFixedPaths(); TestScrollViewInMovedCard(); TestContentUnderBars(); TestBarBeforeLayout(); }
        if (!strcmp(argv[3], "hole")) TestScaledHole(dir);
        if (!strcmp(argv[3], "centers")) TestCrowdedCenters();
        if (!strcmp(argv[3], "reload")) TestReloadKeepsViews();
        if (!strcmp(argv[3], "fields")) TestReleasedFields();
        if (!strcmp(argv[3], "peek")) TestPeeking(dir);
        if (!strcmp(argv[3], "controlmenus")) TestControlMenus();
        if (!strcmp(argv[3], "tables")) TestTableMembers(dir);
        if (!strcmp(argv[3], "names")) TestNamesAgain(dir);
        if (!strcmp(argv[3], "files")) TestImageFiles();
        if (!strcmp(argv[3], "traits")) TestTraits();
        if (!strcmp(argv[3], "physics")) TestDynamics();
        if (!strcmp(argv[3], "pages")) TestPages(dir);
        if (!strcmp(argv[3], "services")) TestServices(dir);
        if (!strcmp(argv[3], "zoom")) TestZoomPages(dir);
        if (!strcmp(argv[3], "pdf")) TestPDF(dir);
        if (!strcmp(argv[3], "formats")) TestDocumentFormats();
        if (!strcmp(argv[3], "textdrag")) TestTextDragging(dir);
        if (!strcmp(argv[3], "small")) TestSmallServices();
        if (!strcmp(argv[3], "solid")) TestSolidBars();
        if (!strcmp(argv[3], "rtl")) TestRightToLeft(dir);
        if (!strcmp(argv[3], "textkit2")) TestTextKit2(dir);
        if (!strcmp(argv[3], "ownname")) TestOwnAnimationName();
        if (!strcmp(argv[3], "owntext")) TestOwnText(dir);
        if (!strcmp(argv[3], "finding")) TestFinding(dir);
        if (!strcmp(argv[3], "moretabs")) { TestRestlessPage(); TestMoreTabs(dir); }
        if (!strcmp(argv[3], "drag")) TestDragging(dir);
        if (!strcmp(argv[3], "states")) TestCellStates(dir);
        if (!strcmp(argv[3], "places")) TestPlaceholders(dir);
        if (!strcmp(argv[3], "links")) TestTextItems(dir);
        if (!strcmp(argv[3], "lines")) TestSeparators(dir);
        if (!strcmp(argv[3], "documents")) TestDocuments();
        if (!strcmp(argv[3], "rare")) TestRareNames();
        if (!strcmp(argv[3], "printing")) TestPrinting();
        if (!strcmp(argv[3], "ticks")) TestTicksAndBadges(dir);
        if (!strcmp(argv[3], "kinds")) TestLayerKinds(dir);
        if (!strcmp(argv[3], "banners")) { TestBanners(dir); TestQuestions(dir); TestReview(dir); TestPromptAndBubble(dir); }
        if (!strcmp(argv[3], "lists")) { TestTextLists(); TestListMarkers(dir); }
        if (!strcmp(argv[3], "lists")) TestListEditing(dir);
        if (!strcmp(argv[3], "statusbar")) TestStatusBar(dir);
        if (!strcmp(argv[3], "grids")) TestCollectionMembers(dir);
        printf("%d checks, %d failed\n", gChecks, gFailures);
        return gFailures != 0;
      }
      TestHello(dir);
      TestCanvas(dir);
      TestContacts(dir);
      TestSettings(dir);
      TestTextSizes(dir);
      TestTasks(dir);
      TestStore(dir); TestLiquidLens(dir);
      TestReplacedAnimations();
      TestTransformKeyPaths();
      TestOrderActions();
      TestFreshAnimations();
      TestManyPicks(); TestKnobMenus(); TestSmallMembers(); TestBackground(); TestTerminal(); TestAccessoryPages(); TestLinks();
      TestMotion(dir); TestMenus(dir); TestSheets(dir); TestGrids(dir); TestConstraintInWeakOutlet(); TestLabelSettingsByName(); TestLabelsKeepTheirText(); TestSizesForOwnLayouts(); TestMemberNames(); TestMissedMembers(); TestBarImageInsets(); TestBarsAndCommands(); TestTextMembers(); TestTabTransitions(); TestAdaptAndStorage(); TestHugeOrder(); TestSubtitles(dir); TestSmallLooks(); TestOldAnimations(); TestLayoutManager(); TestZoom(); TestMenuAboveKeyboard(); TestSmallNames(); TestMaskMoves(); TestShrinkingLines();
      TestArrangement();
      TestBaselines(); TestLayoutEdges(); TestDocumentFormats(); TestOutlinedText(); TestCellStates(dir);
    TestNarrowTables(); TestWrappedButtons(); TestFixedPaths(); TestScrollViewInMovedCard(); TestContentUnderBars(); TestBarBeforeLayout();
    TestCommonNames();
    TestGeometryText();
    TestOwnViewsBesideLabels(); TestAnchorsInReusedRows(); TestLateAlertActions(); TestOwnBars(); TestBarButtonWithoutTarget(); TestWideSymbolInBar(); TestBarHiddenByApp(); TestInsetBeforeFirstLayout(); TestTurnedCells(); TestOwnDealloc(); TestBarRegions(); TestDynamicRangeNames(); TestRestlessLayout(); TestAskedForConstraints(); TestOwnViewsInBars(); TestLabelValuesByKey(); TestSegmentWidths(); TestLayoutOrder(); TestCrowdedCenters(); TestReloadKeepsViews(); TestReleasedWindows(); TestReleasedFields(); TestDeepPage(); TestConstraintsInLayout(); TestMeasuringDuringLayout(); TestMaskLeavesTree(); TestKeptPaths(); TestSizesWhilePreparing(); TestFontMatrix(); TestWheelSettles(); TestScrollDistance(); TestCustomPresentation(); TestCalendar(dir); TestTextProbe(dir); TestTextView(dir);
      TestPresenting(dir); TestKeyboard(dir); TestOldNames(); TestEditMenu(); TestTableEditing(dir); TestLiveContents(dir); TestTransitions(); TestLabelSecondPass(); TestSideMenu(); TestSideMenuGivenUp(); TestConformances(); TestAppearanceOrder(); TestPresentationMotion(); TestPushMotion(getenv("PUSH_PICTURES")); TestDelayedAfterRunning(); TestEmptyFieldKeepsSide(); TestMarginsWithSafeArea(); if (!SIMIsPad()) TestNarrowSplit(); TestAcross(); TestPinnedHeader(); TestBarAppearance(dir); TestRefresh(dir); TestPrimaryActions(); TestGuideFrames(); TestPages(dir); TestAppearing(dir); TestSearch(dir); TestLayerContents(); TestBarMembers(dir); TestTableMembers(dir);
      TestKeyboardOfKeyWindow(); TestOldLinks(); TestCovered();
      TestNextPageWhileOneLeaves();
    TestCollectionMembers(dir);
    TestNamesAgain(dir);
    TestRightToLeft(dir);
    TestTextDragging(dir); TestSmallServices(); TestSolidBars();
    TestPDF(dir);
    TestTextKit2(dir);
    TestOwnAnimationName();
    TestTraits(); TestImageFiles(); TestListEditing(dir);
    TestDynamics();
    TestDragging(dir);
    TestPlaceholders(dir);
    TestTextItems(dir);
    TestTimeZone();
    TestContainerOfTheApp();
    TestMovedCaret();
    TestLooseCoordinateSpaces();
    TestInsetKeepsPossibleOffset();
    TestInnerPanGoesFirst();
    TestDrawingState();
    TestSeparators(dir);
    TestRareNames();
    TestFontNames();
    TestTemplateDrawing(); TestEmptyImage();
    TestLayerHits();
    TestMarginsAfterMoving();
    TestTextPlaceholder();
    TestSymbolValues();
    TestOlderNames();
    TestSliding();
    TestWeeks();
    TestWidePictures();
    TestPrinting();
    TestDocuments();
    TestTicksAndBadges(dir);
    TestTitleMenu(dir);
    TestPeeking(dir);
    TestControlMenus();
    TestLayerKinds(dir);
    TestOfferedElements(); TestSmallLeniencies(); TestLayoutComesToRest(); TestStatusBar(dir);
    TestTextExtras(); TestCorners(); TestVibrancy(); TestDrawingExtras(); TestBanners(dir); TestQuestions(dir); TestReview(dir); TestPromptAndBubble(dir);
    TestTextLists();
    TestListMarkers(dir);
    CHECK(system([NSString stringWithFormat:@"'%s' '%@' sideways", argv[0], dir].UTF8String) == 0);  // by itself, because the screen is set once
    CHECK(system([NSString stringWithFormat:@"'%s' '%@' first", argv[0], dir].UTF8String) == 0);
    CHECK(system([NSString stringWithFormat:@"'%s' '%@' windows", argv[0], dir].UTF8String) == 0);
    TestRestlessPage();
    TestMoreTabs(dir);
    TestFinding(dir);
    TestOwnText(dir);
    TestServices(dir);
    TestZoomPages(dir);
    TestTextInput(); TestMoreNames(dir);
      printf("%d checks, %d failed\n", gChecks, gFailures);
      return gFailures != 0;
    }
    SIMHostSetHardwareKeyboard(YES);
    LaunchForTests();
    TestHello(dir);
    TestGeometry();
    TestOrder();
    TestLabel();
    TestControlsAndGestures(); TestProxyTarget(); TestCellSetUp(); TestButtonTitleTied(); TestKeptMargins(); TestToolbarInsteadOfTabs(); TestSafeAreaTold();
    TestSidewaysPages();
    TestScroll(dir);
    TestAnimation();
    TestAutoLayout(dir); TestButtonBaselines(); TestSpokenButtons(); TestSolvedAlone(); TestLooseColumn(); TestReplicator();
    TestStacksAndScroll(dir);
    TestCanvas(dir);
    TestSameText();
  TestDarkMode();
    TestImages();
    TestNavigation();
    TestContacts(dir);
    TestTable();
    TestTextField();
    TestSettings(dir);
    TestTextSizes(dir);
    TestTasks(dir);
    TestStore(dir); TestLiquidLens(dir);
    TestMotion(dir); TestMenus(dir); TestSheets(dir); TestGrids(dir); TestScrollDistance(); TestCustomPresentation(); TestCalendar(dir); TestTextProbe(dir); TestTextView(dir);
    TestCoreAnimation();
    TestAnimator();
    TestPods();
    TestKeys(); TestBarItemAppearance();
    TestPresenting(dir); TestNextPageWhileOneLeaves();
    TestControls();
    TestFlow();
    TestFontFeatures(); TestTallText(); TestButtons();
    TestEffects();
    TestDrawnUnseen(); TestBundles(dir); TestPlainColumns();
    TestLayerContents(); TestSymbolEffects(); TestOwnSymbols(); TestNestedAnimationGroups(); TestLottieLayers(); TestOwnLayerProperties(); TestGraphicsValuesByName(); TestMovingAnimatedLayers(); TestStackInBar(); TestEmptySplitColumn(); TestStoryboardHeights();
    TestGlass(dir);
    if (SIMSystemVersion() > 26) { TestOwnViewsOnGlass(); TestSegmentsInBar(); TestVeilsOfSwiftUIBars(); TestFirstBarLook(); }
    TestPinnedHeader(); TestNewSearch(dir); TestLoneSearchBars(dir); TestNewEditMenu(dir); TestMenuDrop(); TestNewToolbar(dir); TestSubtitles(dir); TestBarImageInsets(); TestBarsAndCommands(); TestTextMembers(); TestTabTransitions(); TestAdaptAndStorage();
    TestManyPicks(); TestKnobMenus(); TestSmallMembers(); TestBackground(); TestTerminal(); TestAccessoryPages(); TestLinks();
    TestCalendar([dir stringByAppendingPathComponent:@"new"]);
    printf("%d checks, %d failed\n", gChecks, gFailures);
  }
  return gFailures != 0;
}
