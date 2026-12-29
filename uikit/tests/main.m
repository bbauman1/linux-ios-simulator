// Headless UIKit tests. Usage: uikit_tests [output folder for screenshots]
#import <SIMHost.h>
#include <sys/stat.h>

static int gFailures, gChecks;
#define CHECK(cond, ...) do { gChecks++; if (!(cond)) { gFailures++; \
  fprintf(stderr, "FAIL %s:%d %s  %s\n", __func__, __LINE__, #cond, [NSString stringWithFormat:@"" __VA_ARGS__].UTF8String); } } while (0)
#define NEAR(a, b, tol) CHECK(fabs((double)(a) - (double)(b)) <= (tol), "got %g, want %g", (double)(a), (double)(b))

static NSMutableArray<NSString *> *gLog;
static void Log(NSString *s) { [gLog addObject:s]; }
static UIWindow *gWindow;

// The same screen as test-apps/01-hello-uikit, line for line, in Objective-C.
@interface HelloViewController : UIViewController
@end
@implementation HelloViewController { UIView *_square; UILabel *_title, *_countLabel; UIButton *_button; int _count; }
- (void)viewDidLoad {
  [super viewDidLoad];
  Log(@"viewDidLoad");
  self.view.backgroundColor = UIColor.whiteColor;
  _square = [UIView new];
  _square.backgroundColor = [UIColor colorWithRed:0.20 green:0.40 blue:0.90 alpha:1];
  _square.layer.cornerRadius = 24;
  _square.isAccessibilityElement = YES;
  _square.accessibilityIdentifier = @"square";
  _square.accessibilityLabel = @"Blue square";
  _title = [UILabel new];
  _title.text = @"Hello, world";
  _title.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
  _title.textColor = UIColor.blackColor;
  _title.textAlignment = NSTextAlignmentCenter;
  _title.accessibilityIdentifier = @"title";
  _countLabel = [UILabel new];
  _countLabel.font = [UIFont systemFontOfSize:17];
  _countLabel.textColor = [UIColor colorWithWhite:0.4 alpha:1];
  _countLabel.textAlignment = NSTextAlignmentCenter;
  _countLabel.accessibilityIdentifier = @"count";
  _button = [UIButton buttonWithType:UIButtonTypeCustom];
  [_button setTitle:@"Tap me" forState:UIControlStateNormal];
  [_button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
  _button.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
  _button.backgroundColor = _square.backgroundColor;
  _button.layer.cornerRadius = 12;
  _button.accessibilityIdentifier = @"tapButton";
  __weak HelloViewController *me = self;
  [_button addAction:[UIAction actionWithHandler:^(UIAction *a) {
    HelloViewController *s = me;
    if (s) { s->_count++; [s updateCount]; }
  }] forControlEvents:UIControlEventTouchUpInside];
  for (UIView *v in @[ _square, _title, _countLabel, _button ]) [self.view addSubview:v];
  [self updateCount];
}
- (void)viewWillAppear:(BOOL)a { Log(@"viewWillAppear"); }
- (void)viewDidAppear:(BOOL)a { Log(@"viewDidAppear"); }
- (void)viewDidLayoutSubviews {
  CGFloat w = self.view.bounds.size.width;
  _square.frame = CGRectMake((w - 120) / 2, 200, 120, 120);
  _title.frame = CGRectMake(20, 352, w - 40, 41);
  _countLabel.frame = CGRectMake(20, 405, w - 40, 21);
  _button.frame = CGRectMake((w - 200) / 2, 458, 200, 50);
}
- (void)updateCount { _countLabel.text = _count == 1 ? @"Tapped 1 time" : [NSString stringWithFormat:@"Tapped %d times", _count]; }
@end

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)o {
  Log(@"willConnect");
  self.window = gWindow = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)s];
  self.window.rootViewController = [HelloViewController new];
  [self.window makeKeyAndVisible];
}
@end
@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
- (UISceneConfiguration *)application:(UIApplication *)a configurationForConnectingSceneSession:(UISceneSession *)s options:(UISceneConnectionOptions *)o {
  UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:nil sessionRole:s.role];
  c.delegateClass = [SceneDelegate class];
  return c;
}
@end

static UIView *FreshRoot(void) {
  UIViewController *vc = [UIViewController new];
  vc.view.backgroundColor = UIColor.whiteColor;
  gWindow.rootViewController = vc;
  SIMHostAdvance(0);
  return vc.view;
}
static CGPoint Center(NSString *ident) {
  NSArray *f = SIMHostFindElement(ident)[@"frame"];
  return CGPointMake([f[0] doubleValue] + [f[2] doubleValue] / 2, [f[1] doubleValue] + [f[3] doubleValue] / 2);
}
static void WriteOutput(NSString *dir, NSString *name) {
  CHECK(SIMHostWritePNG([dir stringByAppendingPathComponent:[name stringByAppendingString:@".png"]]));
  NSData *j = [NSJSONSerialization dataWithJSONObject:SIMHostAccessibilityTree() options:NSJSONWritingPrettyPrinted error:NULL];
  [j writeToFile:[dir stringByAppendingPathComponent:[name stringByAppendingString:@".json"]] atomically:YES];
}

static void TestHello(NSString *dir) {
  CHECK(([gLog isEqualToArray:@[ @"willConnect", @"viewDidLoad", @"viewWillAppear", @"viewDidAppear" ]]), "%@", gLog);
  WriteOutput(dir, @"initial");
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 0 times"]);
  SIMHostTap(Center(@"tapButton"));
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 1 time"]);
  WriteOutput(dir, @"tapped-once");
  SIMHostTap(Center(@"tapButton"));
  SIMHostTap(Center(@"tapButton"));
  CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Tapped 3 times"]);
  WriteOutput(dir, @"tapped-three-times");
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

@interface Probe : UIControl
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
- (void)longPress:(UIGestureRecognizer *)g { if (g.state == UIGestureRecognizerStateBegan) _longs++; }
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

int main(int argc, char **argv) {
  @autoreleasepool {
    NSString *dir = argc > 1 ? @(argv[1]) : @"/tmp/uikit-out";
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    gLog = [NSMutableArray new];
    SIMHostLaunch(@"AppDelegate");
    TestHello(dir);
    TestGeometry();
    TestOrder();
    TestLabel();
    TestControlsAndGestures();
    TestScroll(dir);
    TestAnimation();
    printf("%d checks, %d failed\n", gChecks, gFailures);
  }
  return gFailures != 0;
}
