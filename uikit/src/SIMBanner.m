// Notification banners. The system draws them, not the app, so they have their own window above everything.
// Measured on iOS 18.0; the iOS 27 look is a guess.
#import <dlfcn.h>
#import "UIKitPrivate.h"

static const CGFloat kIcon = 38, kPad = 14, kAbove = 37.0 / 3, kGap = 12.5, kEnd = 16, kSide = 8, kPicture = 35;
static const NSTimeInterval kStay = 6;

@interface _UIBannerWindow : UIWindow
@end
@interface UIView (SIMBannerPlace)
- (void)simPlaceBanner;
@end
@implementation _UIBannerWindow
// Also after the device has turned.
- (void)layoutSubviews { [super layoutSubviews]; for (UIView *v in self.subviews) if ([v respondsToSelector:@selector(simPlaceBanner)]) [v simPlaceBanner]; }
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self ? nil : v; }
@end

static _UIBannerWindow *gBanners;
static const UIWindowLevel kLevel = 20000, kLevelAsking = 9000;  // an answer is typed under the keyboard, which is at 10000
UIWindow *SIMBannerWindow(void) { return gBanners; }

@interface _UIBannerView : UIView <SIMFrameClient, UIGestureRecognizerDelegate> {
  UIView *_back, *_shadow;
  CAShapeLayer *_hole;
  UIImageView *_icon;
  UILabel *_title, *_subtitle, *_body, *_when;
  UIPanGestureRecognizer *_pan;
  NSTimeInterval _until;
  void (^_answer)(NSString *, NSString *, NSString *);
  UIImageView *_picture;
  UIView *_more;  // behind this view while it is open: a dimmed page with the large picture and the actions
  UIImageView *_large;
  UIView *_list;
}
@property(nonatomic, copy) NSString *identifier;
@property(nonatomic, copy) NSArray<NSDictionary *> *actions;
@property(nonatomic) BOOL leaving;
@end

static UILabel *Line(NSString *text, UIFont *font, UIColor *color, NSInteger lines) {
  UILabel *l = [UILabel new];
  l.text = text; l.font = font; l.textColor = color; l.numberOfLines = lines;
  return l;
}

@implementation _UIBannerView
- (instancetype)initWithIdentifier:(NSString *)i title:(NSString *)title subtitle:(NSString *)subtitle body:(NSString *)body details:(NSDictionary *)details answer:(void (^)(NSString *, NSString *, NSString *))answer {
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
  // iOS puts black behind the clear parts of an icon.
  _icon.backgroundColor = _icon.image ? UIColor.blackColor : UIColor.systemGray3Color;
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
  _actions = details[@"actions"];
  UIImage *shown = details[@"picture"] ? [UIImage imageWithContentsOfFile:details[@"picture"]] : nil;
  if (shown) {
    _picture = [[UIImageView alloc] initWithImage:shown];
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    _picture.layer.cornerRadius = 6; _picture.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:_picture];
  }
  if (shown || _actions.count) {
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(held:)];
    [self addGestureRecognizer:hold];
  }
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
// The text ends before the small picture. Its size and place are from memory of iOS.
- (CGFloat)end { return _picture && !_more ? kEnd + kPicture + kGap : kEnd; }
- (CGFloat)textWidth { return self.bounds.size.width - kPad - kIcon - kGap - self.end; }
- (CGFloat)heightFor:(CGFloat)width {
  CGFloat w = width - kPad - kIcon - kGap - self.end, h = 0;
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
    if (l == _title) _when.frame = put(s.width - self.end - ceil(when.width), y + 1 + (h - ceil(when.height)) / 2, ceil(when.width), ceil(when.height));
    y += h;
  }
}
- (void)simPlaceMore {
  if (!_more) return;
  _more.frame = gBanners.bounds;
  CGFloat y = CGRectGetMaxY(self.frame) + 8, x = self.frame.origin.x, w = self.bounds.size.width, room = _more.bounds.size.height - y - SIMScreenSafeArea().bottom - 16 - 44 * (CGFloat)_actions.count;
  if (_large) {
    CGSize i = _large.image.size;
    CGFloat h = i.width > 0 ? MIN(w * i.height / i.width, MAX(80, room)) : 0;
    _large.frame = CGRectMake(x, y, w, h);
    y += h + 8;
  }
  _list.frame = CGRectMake(x, y, MIN(w, 250), 44 * (CGFloat)_actions.count);
  if (self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) _list.frame = CGRectOffset(_list.frame, w - _list.bounds.size.width, 0);
}
- (void)simPlaceBanner {
  CGFloat screen = SIMWindowBounds().size.width, width = MIN(screen - kSide * 2, 382 + kSide * 2), high = [self heightFor:width];
  self.bounds = CGRectMake(0, 0, width, high);
  self.center = CGPointMake(screen / 2, MAX(SIMScreenSafeArea().top - 3, 8) + high / 2);
  if (_picture) {
    BOOL flip = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    _picture.frame = CGRectMake(flip ? kEnd : width - kEnd - kPicture, (high - kPicture) / 2, kPicture, kPicture);
  }
  [self simPlaceMore];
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
  self.userInteractionEnabled = _more.userInteractionEnabled = NO;
  UIView *more = _more;
  [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
    self.transform = CGAffineTransformMakeTranslation(0, -CGRectGetMaxY(self.bounds) - self.center.y);
    more.alpha = 0;
  } completion:^(BOOL done) {
    [self removeFromSuperview];
    [more removeFromSuperview];
    if (!gBanners.subviews.count) gBanners.hidden = YES;
  }];
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (_leaving || _more) return NO;
  if (_pan.state == UIGestureRecognizerStateBegan || _pan.state == UIGestureRecognizerStateChanged) { _until = MAX(_until, now + 1); return YES; }
  if (now < _until) return YES;
  [self leave];
  return NO;
}
// A banner waits by itself: nothing in the app has to.
- (BOOL)simNeverSettles { return YES; }
- (void)tapped {
  [self leave];
  if (_answer) _answer(_identifier, nil, nil);
}
- (void)held:(UILongPressGestureRecognizer *)g { if (g.state == UIGestureRecognizerStateBegan) [self open]; }
// The banner stays, with its picture and its actions under it. From memory of iOS.
- (void)open {
  if (_more || _leaving || !(_actions.count || _picture)) return;
  _more = [[UIView alloc] initWithFrame:gBanners.bounds];
  _more.backgroundColor = [UIColor colorWithWhite:0 alpha:0.4];
  _more.accessibilityIdentifier = @"NotificationLongLookView";
  UITapGestureRecognizer *beside = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(leave)];
  beside.delegate = self;
  [_more addGestureRecognizer:beside];
  if (_picture) {
    _large = [[UIImageView alloc] initWithImage:_picture.image];
    _large.contentMode = UIViewContentModeScaleAspectFit;
    _large.clipsToBounds = YES;
    _large.layer.cornerRadius = 14; _large.layer.cornerCurve = kCACornerCurveContinuous;
    [_more addSubview:_large];
    _picture.hidden = YES;
  }
  _list = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
  _list.layer.cornerRadius = 12; _list.layer.cornerCurve = kCACornerCurveContinuous; _list.clipsToBounds = YES;
  UIView *rows = ((UIVisualEffectView *)_list).contentView;
  __weak _UIBannerView *banner = self;
  [_actions enumerateObjectsUsingBlock:^(NSDictionary *a, NSUInteger i, BOOL *stop) {
    BOOL danger = [a[@"destructive"] boolValue];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = CGRectMake(0, 44 * (CGFloat)i, 0, 44);
    b.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    b.titleLabel.font = [UIFont systemFontOfSize:17];
    b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    b.contentEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 16);
    [b setTitle:a[@"title"] forState:UIControlStateNormal];
    [b setTitleColor:danger ? UIColor.systemRedColor : UIColor.labelColor forState:UIControlStateNormal];
    [b addAction:[UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *x) { [banner pick:a]; }] forControlEvents:UIControlEventTouchUpInside];
    if (a[@"icon"]) {
      UIImageView *icon = [[UIImageView alloc] initWithImage:[a[@"systemIcon"] boolValue] ? [UIImage systemImageNamed:a[@"icon"]] : [UIImage imageNamed:a[@"icon"]]];
      icon.tintColor = danger ? UIColor.systemRedColor : UIColor.labelColor;
      icon.contentMode = UIViewContentModeCenter;
      icon.translatesAutoresizingMaskIntoConstraints = NO;
      [b addSubview:icon];
      [icon.centerXAnchor constraintEqualToAnchor:b.trailingAnchor constant:-26].active = YES;
      [icon.centerYAnchor constraintEqualToAnchor:b.centerYAnchor].active = YES;
    }
    if (i) {
      UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 44 * (CGFloat)i - 1 / UIScreen.mainScreen.scale, 0, 1 / UIScreen.mainScreen.scale)];
      line.backgroundColor = UIColor.separatorColor; line.autoresizingMask = UIViewAutoresizingFlexibleWidth;
      [rows addSubview:line];
    }
    [rows addSubview:b];
  }];
  [_more addSubview:_list];
  [gBanners insertSubview:_more belowSubview:self];
  [self setNeedsLayout];
  [self simPlaceBanner];
  _more.alpha = 0;
  _pan.enabled = NO;
  [UIView animateWithDuration:0.25 animations:^{ self.transform = CGAffineTransformIdentity; self->_more.alpha = 1; }];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t { return g.view != _more || t.view == _more; }
- (void)pick:(NSDictionary *)a {
  void (^answer)(NSString *, NSString *, NSString *) = _answer;
  NSString *i = _identifier;
  if (!a[@"textButton"]) { [self leave]; if (answer) answer(i, a[@"id"], nil); return; }
  // iOS has a field above the keyboard for this.
  UIAlertController *ask = [UIAlertController alertControllerWithTitle:a[@"title"] message:nil preferredStyle:UIAlertControllerStyleAlert];
  [ask addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = a[@"placeholder"]; }];
  __weak UIAlertController *asked = ask;
  __weak _UIBannerView *me = self;
  void (^end)(void) = ^{ gBanners.rootViewController = nil; gBanners.windowLevel = kLevel; [me leave]; };
  [ask addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x) { end(); }]];
  [ask addAction:[UIAlertAction actionWithTitle:a[@"textButton"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
    NSString *typed = asked.textFields.firstObject.text ?: @"";
    end();
    if (answer) answer(i, a[@"id"], typed);
  }]];
  UIViewController *page = [UIViewController new];
  page.view.userInteractionEnabled = NO;
  gBanners.windowLevel = kLevelAsking;
  gBanners.rootViewController = page;
  [page presentViewController:ask animated:YES completion:nil];
}
- (void)dragged {
  CGFloat y = [_pan translationInView:gBanners].y;
  if (_pan.state == UIGestureRecognizerStateChanged) { self.transform = CGAffineTransformMakeTranslation(0, y < 0 ? y : y / 4); return; }
  if (_pan.state != UIGestureRecognizerStateEnded && _pan.state != UIGestureRecognizerStateCancelled) return;
  if (y > 24 && (_actions.count || _picture)) { [self open]; return; }
  if (y < -20 || [_pan velocityInView:gBanners].y < -200) { [self leave]; return; }
  [UIView animateWithDuration:0.3 animations:^{ self.transform = CGAffineTransformIdentity; }];
}
@end

void SIMShowBanner(NSString *identifier, NSString *title, NSString *subtitle, NSString *body, NSDictionary *details, void (^answer)(NSString *, NSString *, NSString *)) {
  if (!gBanners) {
    gBanners = [[_UIBannerWindow alloc] initWithFrame:SIMWindowBounds()];
  }
  gBanners.frame = SIMWindowBounds();
  gBanners.windowScene = UIApplication.sharedApplication.keyWindow.windowScene;
  gBanners.windowLevel = kLevel;
  gBanners.hidden = NO;
  // A new one takes the place of the one before.
  for (UIView *old in [gBanners.subviews copy]) if ([old isKindOfClass:[_UIBannerView class]]) [(_UIBannerView *)old leave];
  _UIBannerView *v = [[_UIBannerView alloc] initWithIdentifier:identifier title:title subtitle:subtitle body:body details:details answer:answer];
  [gBanners addSubview:v];
  [v arrive];
}

static void (*gAnswer)(const char *, const char *);
static void (*gAnswerText)(const char *, const char *, const char *);
static char *(*gDetails)(const char *);
static void Show(const char *identifier, const char *title, const char *subtitle, const char *body) {
  char *more = gDetails ? gDetails(identifier) : NULL;
  NSDictionary *details = more ? [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:more length:strlen(more)] options:0 error:NULL] : nil;
  free(more);
  SIMShowBanner(@(identifier), @(title), @(subtitle), @(body), details, ^(NSString *i, NSString *action, NSString *text) {
    if (text && gAnswerText) gAnswerText(i.UTF8String, action.UTF8String, text.UTF8String);
    else if (gAnswer) gAnswer(i.UTF8String, action.UTF8String);
  });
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
    gQuestions = [[_UIQuestionWindow alloc] initWithFrame:SIMWindowBounds()];
    gQuestions.windowLevel = 19000;
    gQuestions.tintColor = UIColor.systemBlueColor;  // not the app's accent color
    gQuestions.rootViewController = [UIViewController new];
  }
  UIApplication *app = UIApplication.sharedApplication;
  gQuestions.frame = SIMWindowBounds();  // it may have changed since the last question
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
  UIAlertAction *no = [UIAlertAction actionWithTitle:refuse style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(NO); }];
  // More than one way to allow it, on lines of their own, come before the refusal.
  NSArray<NSString *> *ways = [allow componentsSeparatedByString:@"\n"];
  if (ways.count == 1) [a addAction:no];
  for (NSString *way in ways) [a addAction:[UIAlertAction actionWithTitle:way style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(YES); }]];
  if (ways.count > 1) [a addAction:no];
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
  gAnswerText = dlsym(RTLD_DEFAULT, "tapsim_answer_banner_text");
  gDetails = dlsym(RTLD_DEFAULT, "tapsim_banner_details");
  if (watch) watch(Show);
}
