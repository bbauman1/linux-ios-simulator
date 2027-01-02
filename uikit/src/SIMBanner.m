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
static void OpenQuestions(void) {
  UIApplication *app = UIApplication.sharedApplication;
  if (!gQuestions) {
    gQuestions = [[_UIQuestionWindow alloc] initWithFrame:SIMWindowBounds()];
    gQuestions.windowLevel = 19000;
    gQuestions.tintColor = UIColor.systemBlueColor;  // not the app's accent color
    gQuestions.rootViewController = [UIViewController new];
  }
  gQuestions.frame = SIMWindowBounds();  // it may have changed since the last question
  gQuestions.windowScene = app.keyWindow.windowScene;
  gQuestions.hidden = NO;
  [app simSetActive:NO];
}
static void CloseQuestion(UIApplication *app, void (^answer)(void)) {
  gQuestions.hidden = YES;
  void (^next)(void) = gNextQuestions.firstObject;
  if (next) [gNextQuestions removeObjectAtIndex:0]; else [app simSetActive:YES];
  answer();
  if (next) next();
}
void SIMShowQuestion(NSString *title, NSString *message, NSString *refuse, NSString *allow, void (^answer)(BOOL)) {
  if (gQuestions && !gQuestions.hidden) {  // one after the other
    if (!gNextQuestions) gNextQuestions = [NSMutableArray new];
    [gNextQuestions addObject:^{ SIMShowQuestion(title, message, refuse, allow, answer); }];
    return;
  }
  OpenQuestions();
  UIApplication *app = UIApplication.sharedApplication;
  UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
  a.simIsSystems = YES;  // the app may be in Arabic, the questions are in English
  void (^done)(BOOL) = ^(BOOL yes) {
    CloseQuestion(app, ^{ answer(yes); });
  };
  UIAlertAction *no = [UIAlertAction actionWithTitle:refuse style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(NO); }];
  // More than one way to allow it, on lines of their own, come before the refusal.
  NSArray<NSString *> *ways = [allow componentsSeparatedByString:@"\n"];
  if (ways.count == 1) [a addAction:no];
  if (allow.length) for (NSString *way in ways) [a addAction:[UIAlertAction actionWithTitle:way style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(YES); }]];
  if (ways.count > 1) [a addAction:no];
  [gQuestions.rootViewController presentViewController:a animated:YES completion:nil];
}
static void (*gAnswerQuestion)(const char *, int);
static void Ask(const char *identifier, const char *title, const char *message, const char *refuse, const char *allow) {
  NSString *i = @(identifier);
  SIMShowQuestion(@(title), @(message), @(refuse), @(allow), ^(BOOL yes) { if (gAnswerQuestion) gAnswerQuestion(i.UTF8String, yes); });
}
#pragma mark The rating card
// What StoreKit shows when an app asks for a review. During development iOS shows it every time. From memory of iOS 18; the iOS 27 look follows its alerts.
@interface _UIReviewCard : UIView
@end
@implementation _UIReviewCard {
  UIView *_back, *_rows[2], *_split;
  UIImageView *_icon;
  UILabel *_title, *_message;
  NSMutableArray<UIButton *> *_stars, *_buttons;
  NSInteger _rating;
  BOOL _sent, _glass;
  void (^_done)(NSInteger);
}
- (instancetype)initWithApp:(NSString *)app done:(void (^)(NSInteger))done {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  _done = [done copy];
  _glass = SIMSystemVersion() >= 26;
  if (_glass) {
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
    g.radius = 34;
    _back = g;
  } else {
    _back = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    _back.layer.cornerRadius = 14; _back.layer.cornerCurve = kCACornerCurveContinuous; _back.clipsToBounds = YES;
  }
  _back.userInteractionEnabled = NO;
  _icon = [[UIImageView alloc] initWithImage:SIMAppIcon()];
  _icon.layer.cornerCurve = kCACornerCurveContinuous; _icon.clipsToBounds = YES;
  _icon.backgroundColor = _icon.image ? UIColor.blackColor : UIColor.systemGray3Color;
  _title = Line([NSString stringWithFormat:@"Enjoying %@?", app], [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold], UIColor.labelColor, 0);
  _message = Line(@"Tap a star to rate it on the\nApp Store.", [UIFont systemFontOfSize:_glass ? 15 : 13], _glass ? UIColor.secondaryLabelColor : UIColor.labelColor, 0);
  _title.textAlignment = _message.textAlignment = _glass ? NSTextAlignmentNatural : NSTextAlignmentCenter;
  for (UIView *v in @[ _back, _icon, _title, _message ]) [self addSubview:v];
  for (int i = 0; i < 2; i++) { _rows[i] = [UIView new]; _rows[i].backgroundColor = UIColor.separatorColor; _rows[i].hidden = _glass; [self addSubview:_rows[i]]; }
  _split = [UIView new]; _split.backgroundColor = UIColor.separatorColor; [self addSubview:_split];
  _stars = [NSMutableArray new]; _buttons = [NSMutableArray new];
  __weak _UIReviewCard *me = self;
  for (NSInteger i = 1; i <= 5; i++) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.accessibilityLabel = i == 1 ? @"1 star" : [NSString stringWithFormat:@"%ld stars", (long)i];
    [b addAction:[UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *x) { [me rate:i]; }] forControlEvents:UIControlEventTouchUpInside];
    [_stars addObject:b]; [self addSubview:b];
  }
  [self rate:0];
  return self;
}
- (void)rate:(NSInteger)n {
  _rating = n;
  UIImageSymbolConfiguration *size = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightRegular];
  [_stars enumerateObjectsUsingBlock:^(UIButton *b, NSUInteger i, BOOL *stop) {
    [b setImage:[UIImage systemImageNamed:(NSInteger)i < n ? @"star.fill" : @"star" withConfiguration:size] forState:UIControlStateNormal];
    b.selected = (NSInteger)i < n;
  }];
  [self show:n ? @[ @"Cancel", @"Submit" ] : @[ @"Not Now" ]];
}
- (void)show:(NSArray<NSString *> *)names {
  for (UIButton *b in _buttons) [b removeFromSuperview];
  [_buttons removeAllObjects];
  __weak _UIReviewCard *me = self;
  for (NSString *name in names) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    BOOL main = [name isEqual:@"Submit"] || [name isEqual:@"OK"];
    [b setTitle:name forState:UIControlStateNormal];
    [b setTitleColor:_glass ? UIColor.labelColor : self.tintColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:17 weight:_glass ? UIFontWeightMedium : main ? UIFontWeightSemibold : UIFontWeightRegular];
    if (_glass) { b.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.12]; b.layer.cornerRadius = 24; }
    [b addAction:[UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *x) { [me pressed:name]; }] forControlEvents:UIControlEventTouchUpInside];
    [_buttons addObject:b]; [self addSubview:b];
  }
  [self setNeedsLayout];
  [self.superview setNeedsLayout];
}
- (void)pressed:(NSString *)name {
  if ([name isEqual:@"Submit"]) {
    _sent = YES;
    _title.text = @"Thanks for your feedback.";
    _message.text = @"Your rating stays in this simulator.";
    for (UIButton *b in _stars) b.hidden = YES;
    [self show:@[ @"OK" ]];
    return;
  }
  if (_done) _done(_sent ? _rating : 0);
  _done = nil;
}
- (void)tintColorDidChange { [super tintColorDidChange]; if (!_glass) for (UIButton *b in _buttons) [b setTitleColor:self.tintColor forState:UIControlStateNormal]; }
- (CGSize)sizeThatFits:(CGSize)s { CGFloat w = _glass ? 320 : 270; return CGSizeMake(w, [self placeIn:w]); }
- (void)layoutSubviews { [super layoutSubviews]; [self placeIn:self.bounds.size.width]; _back.frame = self.bounds; }
- (CGFloat)placeIn:(CGFloat)w {
  CGFloat px = 1 / UIScreen.mainScreen.scale, m = _glass ? 30 : 16, y = _glass ? 24 : 20, icon = 60;
  _icon.frame = CGRectMake(_glass ? m : (w - icon) / 2, y, icon, icon);
  _icon.layer.cornerRadius = icon * 0.2237;
  y += icon + 12;
  CGFloat t = ceil([_title sizeThatFits:CGSizeMake(w - 2 * m, 0)].height), s = ceil([_message sizeThatFits:CGSizeMake(w - 2 * m, 0)].height);
  _title.frame = CGRectMake(m, y, w - 2 * m, t);
  y += t + (_glass ? 7 : 11 / 3.0);
  _message.frame = CGRectMake(m, y, w - 2 * m, s);
  y += s + (_glass ? (_sent ? 61 / 3.0 : 12) : 62 / 3.0);
  _rows[0].frame = CGRectMake(0, y, w, px);
  if (!_sent) {
    y += px;
    CGFloat side = 42, x = (w - side * 5) / 2;
    for (UIButton *b in _stars) { b.frame = CGRectMake(x, y, side, 44); x += side; }
    y += 44 + (_glass ? 12 : 0);
  }
  _rows[1].frame = CGRectMake(0, y, w, px);
  NSUInteger n = _buttons.count;
  _split.hidden = _glass || n < 2;
  if (_glass) {
    CGFloat each = n < 2 ? w - 32 : 140;
    for (NSUInteger i = 0; i < n; i++) _buttons[i].frame = CGRectMake(16 + 148 * i, y, each, 48);
    return y + 64;
  }
  y += px;
  for (NSUInteger i = 0; i < n; i++) _buttons[i].frame = CGRectMake(w / n * i, y, w / n, 44);
  _split.frame = CGRectMake(w / 2, y, px, 44);
  return y + 44;
}
- (NSString *)simAccessibilityRole { return @"sheet"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _title.text; }
- (NSArray *)simAccessibilityChildren { NSMutableArray *a = [NSMutableArray arrayWithObjects:_title, _message, nil]; if (!_sent) [a addObjectsFromArray:_stars]; [a addObjectsFromArray:_buttons]; return a; }
@end
@interface _UIReviewPage : UIViewController
@end
@implementation _UIReviewPage { @public UIView *_dim; _UIReviewCard *_card; }
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGRect b = self.view.bounds;
  UIEdgeInsets safe = self.view.window ? self.view.window.safeAreaInsets : SIMScreenSafeArea();
  CGSize s = [_card sizeThatFits:CGSizeZero];
  _dim.frame = b;
  _card.bounds = CGRectMake(0, 0, s.width, s.height);
  _card.center = CGPointMake(b.size.width / 2, (safe.top + b.size.height - safe.bottom) / 2);
}
@end
static _UIReviewPage *gReview;
void SIMShowReview(void (^answer)(NSInteger stars)) {
  if (gReview) return;  // asked again while it is open
  if (gQuestions && !gQuestions.hidden) {
    [gNextQuestions = gNextQuestions ?: [NSMutableArray new] addObject:^{ SIMShowReview(answer); }];
    return;
  }
  UIApplication *app = UIApplication.sharedApplication;
  OpenQuestions();
  gReview = [_UIReviewPage new];
  UIViewController *before = gQuestions.rootViewController;
  NSBundle *b = NSBundle.mainBundle;
  NSString *name = [b objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: [b objectForInfoDictionaryKey:@"CFBundleName"] ?: NSProcessInfo.processInfo.processName;
  _UIReviewPage *page = gReview;
  page->_dim = [UIView new];
  page->_dim.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) { return [UIColor colorWithWhite:0 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.48 : 0.2]; }];
  page->_card = [[_UIReviewCard alloc] initWithApp:name done:^(NSInteger stars) {
    page.view.userInteractionEnabled = NO;
    [UIView animateWithDuration:0.25 animations:^{ page.view.alpha = 0; } completion:^(BOOL done) {
      gReview = nil;
      gQuestions.rootViewController = before;
      CloseQuestion(app, ^{ answer(stars); });
    }];
  }];
  [page.view addSubview:page->_dim];
  [page.view addSubview:page->_card];
  gQuestions.rootViewController = page;
  [page.view layoutIfNeeded];
  page.view.alpha = 0;
  page->_card.transform = CGAffineTransformMakeScale(1.2, 1.2);
  [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:^{ page.view.alpha = 1; page->_card.transform = CGAffineTransformIdentity; } completion:nil];
}
static void (*gAnswerReview)(int);
static void Review(void) { SIMShowReview(^(NSInteger stars) { if (gAnswerReview) gAnswerReview((int)stars); }); }
void SIMListenForBanners(void) {
  void (*questions)(void (*)(const char *, const char *, const char *, const char *, const char *)) = dlsym(RTLD_DEFAULT, "tapsim_on_question");
  gAnswerQuestion = dlsym(RTLD_DEFAULT, "tapsim_answer_question");
  if (questions && gAnswerQuestion) questions(Ask);
  void (*reviews)(void (*)(void)) = dlsym(RTLD_DEFAULT, "tapsim_on_review");
  gAnswerReview = dlsym(RTLD_DEFAULT, "tapsim_answer_review");
  if (reviews) reviews(Review);
  void (*watch)(void (*)(const char *, const char *, const char *, const char *)) = dlsym(RTLD_DEFAULT, "tapsim_on_banner");
  gAnswer = dlsym(RTLD_DEFAULT, "tapsim_answer_banner");
  gAnswerText = dlsym(RTLD_DEFAULT, "tapsim_answer_banner_text");
  gDetails = dlsym(RTLD_DEFAULT, "tapsim_banner_details");
  if (watch) watch(Show);
}
