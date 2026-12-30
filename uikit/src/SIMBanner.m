// Notification banners. The system draws them, not the app, so they have their own window above everything.
// Measured on iOS 18.0; the iOS 27 look is a guess.
#import <dlfcn.h>
#import "UIKitPrivate.h"

static const CGFloat kIcon = 38, kPad = 14, kAbove = 37.0 / 3, kGap = 12.5, kEnd = 16, kSide = 8;
static const NSTimeInterval kStay = 6;

@interface _UIBannerWindow : UIWindow
@end
@interface UIView (SIMBannerPlace)
- (void)simPlaceBanner;
@end
@implementation _UIBannerWindow
// Also after the device has turned.
- (void)layoutSubviews { [super layoutSubviews]; for (UIView *v in self.subviews) [v simPlaceBanner]; }
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self ? nil : v; }
@end

static _UIBannerWindow *gBanners;
UIWindow *SIMBannerWindow(void) { return gBanners; }

@interface _UIBannerView : UIView <SIMFrameClient, UIGestureRecognizerDelegate> {
  UIView *_back, *_shadow;
  CAShapeLayer *_hole;
  UIImageView *_icon;
  UILabel *_title, *_subtitle, *_body, *_when;
  UIPanGestureRecognizer *_pan;
  NSTimeInterval _until;
  void (^_answer)(NSString *);
}
@property(nonatomic, copy) NSString *identifier;
@property(nonatomic) BOOL leaving;
@end

static UILabel *Line(NSString *text, UIFont *font, UIColor *color, NSInteger lines) {
  UILabel *l = [UILabel new];
  l.text = text; l.font = font; l.textColor = color; l.numberOfLines = lines;
  return l;
}

@implementation _UIBannerView
- (instancetype)initWithIdentifier:(NSString *)i title:(NSString *)title subtitle:(NSString *)subtitle body:(NSString *)body answer:(void (^)(NSString *))answer {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  _identifier = [i copy]; _answer = [answer copy];
  BOOL glass = SIMSystemVersion() >= 26;
  if (glass) {
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
    g.radius = 26;
    _back = g;
  } else {
    _back = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    _back.layer.cornerRadius = 24; _back.layer.cornerCurve = kCACornerCurveContinuous; _back.clipsToBounds = YES;
    // The material would show a shadow under it, and a shadow on this view would hide the app from the material.
    _shadow = [UIView new];
    _shadow.userInteractionEnabled = NO;
    _shadow.layer.shadowOpacity = 0.15; _shadow.layer.shadowRadius = 12; _shadow.layer.shadowOffset = CGSizeMake(0, 4);
    _hole = [CAShapeLayer layer];
    _hole.fillRule = kCAFillRuleEvenOdd;
    _shadow.layer.mask = _hole;
    [self addSubview:_shadow];
  }
  _back.userInteractionEnabled = NO;
  _icon = [[UIImageView alloc] initWithImage:SIMAppIcon()];
  _icon.layer.cornerRadius = kIcon * 0.2237; _icon.layer.cornerCurve = kCACornerCurveContinuous; _icon.clipsToBounds = YES;
  if (!_icon.image) _icon.backgroundColor = UIColor.systemGray3Color;
  // Without a title, iOS puts the app's name there.
  NSBundle *b = NSBundle.mainBundle;
  NSString *app = [b objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: [b objectForInfoDictionaryKey:@"CFBundleName"] ?: NSProcessInfo.processInfo.processName;
  UIFont *text = [UIFont systemFontOfSize:15], *bold = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
  _title = Line(title.length ? title : app, bold, UIColor.labelColor, 1);
  _subtitle = Line(subtitle, bold, UIColor.labelColor, 1);
  _body = Line(body, text, UIColor.labelColor, 4);
  for (UILabel *l in @[ _title, _subtitle, _body ]) l.alpha = 0.9;
  _when = Line(@"now", [UIFont systemFontOfSize:13], UIColor.secondaryLabelColor, 1);
  for (UIView *v in @[ _back, _icon, _title, _subtitle, _body, _when ]) [self addSubview:v];
  [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)]];
  _pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragged)];
  [self addGestureRecognizer:_pan];
  self.isAccessibilityElement = YES;
  self.accessibilityIdentifier = @"NotificationShortLookView";
  NSMutableArray *said = [NSMutableArray arrayWithObjects:app.uppercaseString, @"now", nil];
  for (NSString *s in @[ title ?: @"", subtitle ?: @"", body ?: @"" ]) if (s.length) [said addObject:s];
  self.accessibilityLabel = [said componentsJoinedByString:@", "];
  return self;
}
- (CGFloat)textWidth { return self.bounds.size.width - kPad - kIcon - kGap - kEnd; }
- (CGFloat)heightFor:(CGFloat)width {
  CGFloat w = width - kPad - kIcon - kGap - kEnd, h = 0;
  for (UILabel *l in @[ _title, _subtitle, _body ]) if (l.text.length) h += ceil([l sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)].height);
  return MAX(kIcon, h) + kAbove * 2;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = self.bounds.size;
  BOOL flip = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  CGRect (^put)(CGFloat, CGFloat, CGFloat, CGFloat) = ^(CGFloat x, CGFloat y, CGFloat w, CGFloat h) { return CGRectMake(flip ? s.width - x - w : x, y, w, h); };
  _back.frame = _shadow.frame = self.bounds;
  if (_shadow) {
    UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:_back.layer.cornerRadius];
    _shadow.layer.shadowPath = shape.CGPath;
    UIBezierPath *around = [UIBezierPath bezierPathWithRect:CGRectInset(self.bounds, -60, -60)];
    [around appendPath:shape];
    _hole.frame = self.bounds;
    _hole.path = around.CGPath;
  }
  _icon.frame = put(kPad, (s.height - kIcon) / 2, kIcon, kIcon);
  CGFloat x = kPad + kIcon + kGap, w = self.textWidth, total = [self heightFor:s.width] - kAbove * 2, used = 0;
  for (UILabel *l in @[ _title, _subtitle, _body ]) if (l.text.length) used += ceil([l sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)].height);
  CGFloat y = kAbove - 1 + (total - used) / 2;
  CGSize when = [_when sizeThatFits:CGSizeMake(w, 40)];
  for (UILabel *l in @[ _title, _subtitle, _body ]) {
    l.hidden = !l.text.length;
    if (l.hidden) continue;
    CGFloat h = ceil([l sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)].height);
    l.frame = put(x, y, l == _title ? w - ceil(when.width) - 8 : w, h);
    if (l == _title) _when.frame = put(s.width - kEnd - ceil(when.width), y + 1 + (h - ceil(when.height)) / 2, ceil(when.width), ceil(when.height));
    y += h;
  }
}
- (void)simPlaceBanner {
  CGFloat screen = UIScreen.mainScreen.bounds.size.width, width = MIN(screen - kSide * 2, 382 + kSide * 2), high = [self heightFor:width];
  self.bounds = CGRectMake(0, 0, width, high);
  self.center = CGPointMake(screen / 2, MAX(SIMScreenSafeArea().top - 3, 8) + high / 2);
}
- (void)arrive {
  [self simPlaceBanner];
  self.transform = CGAffineTransformMakeTranslation(0, -CGRectGetMaxY(self.frame) - 20);
  _until = SIMNow() + kStay;
  SIMAddFrameClient(self);
  [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction
                   animations:^{ self.transform = CGAffineTransformIdentity; } completion:nil];
}
- (void)leave {
  if (_leaving) return;
  _leaving = YES;
  self.userInteractionEnabled = NO;
  [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
    self.transform = CGAffineTransformMakeTranslation(0, -CGRectGetMaxY(self.bounds) - self.center.y);
  } completion:^(BOOL done) {
    [self removeFromSuperview];
    if (!gBanners.subviews.count) gBanners.hidden = YES;
  }];
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (_leaving) return NO;
  if (_pan.state == UIGestureRecognizerStateBegan || _pan.state == UIGestureRecognizerStateChanged) { _until = MAX(_until, now + 1); return YES; }
  if (now < _until) return YES;
  [self leave];
  return NO;
}
// A banner waits by itself: nothing in the app has to.
- (BOOL)simNeverSettles { return YES; }
- (void)tapped {
  [self leave];
  if (_answer) _answer(_identifier);
}
- (void)dragged {
  CGFloat y = [_pan translationInView:gBanners].y;
  if (_pan.state == UIGestureRecognizerStateChanged) { self.transform = CGAffineTransformMakeTranslation(0, y < 0 ? y : y / 4); return; }
  if (_pan.state != UIGestureRecognizerStateEnded && _pan.state != UIGestureRecognizerStateCancelled) return;
  if (y < -20 || [_pan velocityInView:gBanners].y < -200) { [self leave]; return; }
  [UIView animateWithDuration:0.3 animations:^{ self.transform = CGAffineTransformIdentity; }];
}
@end

void SIMShowBanner(NSString *identifier, NSString *title, NSString *subtitle, NSString *body, void (^answer)(NSString *)) {
  if (!gBanners) {
    gBanners = [[_UIBannerWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    gBanners.windowLevel = 20000;
  }
  gBanners.windowScene = UIApplication.sharedApplication.keyWindow.windowScene;
  gBanners.hidden = NO;
  // A new one takes the place of the one before.
  for (_UIBannerView *old in [gBanners.subviews copy]) [old leave];
  _UIBannerView *v = [[_UIBannerView alloc] initWithIdentifier:identifier title:title subtitle:subtitle body:body answer:answer];
  [gBanners addSubview:v];
  [v arrive];
}

static void (*gAnswer)(const char *, const char *);
static void Show(const char *identifier, const char *title, const char *subtitle, const char *body) {
  SIMShowBanner(@(identifier), @(title), @(subtitle), @(body), ^(NSString *i) { if (gAnswer) gAnswer(i.UTF8String, NULL); });
}

#pragma mark Questions
// The system's questions, such as the one for notifications. They are the system's too: the app becomes inactive while one is open.
@interface _UIQuestionWindow : UIWindow
@end
@implementation _UIQuestionWindow
@end
static _UIQuestionWindow *gQuestions;
UIWindow *SIMQuestionWindow(void) { return gQuestions; }
static NSMutableArray<void (^)(void)> *gNextQuestions;
void SIMShowQuestion(NSString *title, NSString *message, NSString *refuse, NSString *allow, void (^answer)(BOOL)) {
  if (gQuestions && !gQuestions.hidden) {  // one after the other
    if (!gNextQuestions) gNextQuestions = [NSMutableArray new];
    [gNextQuestions addObject:^{ SIMShowQuestion(title, message, refuse, allow, answer); }];
    return;
  }
  if (!gQuestions) {
    gQuestions = [[_UIQuestionWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    gQuestions.windowLevel = 19000;
    gQuestions.rootViewController = [UIViewController new];
  }
  UIApplication *app = UIApplication.sharedApplication;
  gQuestions.windowScene = app.keyWindow.windowScene;
  gQuestions.hidden = NO;
  [app simSetActive:NO];
  UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
  void (^done)(BOOL) = ^(BOOL yes) {
    gQuestions.hidden = YES;
    void (^next)(void) = gNextQuestions.firstObject;
    if (next) [gNextQuestions removeObjectAtIndex:0]; else [app simSetActive:YES];
    answer(yes);
    if (next) next();
  };
  [a addAction:[UIAlertAction actionWithTitle:refuse style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(NO); }]];
  [a addAction:[UIAlertAction actionWithTitle:allow style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(YES); }]];
  [gQuestions.rootViewController presentViewController:a animated:YES completion:nil];
}
static void (*gAnswerQuestion)(const char *, int);
static void Ask(const char *identifier, const char *title, const char *message, const char *refuse, const char *allow) {
  NSString *i = @(identifier);
  SIMShowQuestion(@(title), @(message), @(refuse), @(allow), ^(BOOL yes) { if (gAnswerQuestion) gAnswerQuestion(i.UTF8String, yes); });
}
void SIMListenForBanners(void) {
  void (*questions)(void (*)(const char *, const char *, const char *, const char *, const char *)) = dlsym(RTLD_DEFAULT, "tapsim_on_question");
  gAnswerQuestion = dlsym(RTLD_DEFAULT, "tapsim_answer_question");
  if (questions && gAnswerQuestion) questions(Ask);
  void (*watch)(void (*)(const char *, const char *, const char *, const char *)) = dlsym(RTLD_DEFAULT, "tapsim_on_banner");
  gAnswer = dlsym(RTLD_DEFAULT, "tapsim_answer_banner");
  if (watch) watch(Show);
}
