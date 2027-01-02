// The on-screen keyboard. It lives in its own window and follows the first responder, which it looks at once per frame.
#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"
UIColor *SIMKeyboardColor(void) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
      return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:43 / 255.0 alpha:1] : SIMIsPad() ? [UIColor colorWithRed:208 / 255.0 green:211 / 255.0 blue:218 / 255.0 alpha:1] : [UIColor colorWithRed:209 / 255.0 green:212 / 255.0 blue:217 / 255.0 alpha:1]; }];
}

#define NOTE(n) NSNotificationName const UIKeyboard##n##Notification = @"UIKeyboard" #n "Notification";
NOTE(WillShow) NOTE(DidShow) NOTE(WillHide) NOTE(DidHide) NOTE(WillChangeFrame) NOTE(DidChangeFrame)
NSString *const UIKeyboardCenterBeginUserInfoKey = @"UIKeyboardCenterBeginUserInfoKey", *const UIKeyboardCenterEndUserInfoKey = @"UIKeyboardCenterEndUserInfoKey", *const UIKeyboardBoundsUserInfoKey = @"UIKeyboardBoundsUserInfoKey";
NSString *const UIKeyboardFrameBeginUserInfoKey = @"UIKeyboardFrameBeginUserInfoKey", *const UIKeyboardFrameEndUserInfoKey = @"UIKeyboardFrameEndUserInfoKey";
NSString *const UIKeyboardAnimationDurationUserInfoKey = @"UIKeyboardAnimationDurationUserInfoKey", *const UIKeyboardAnimationCurveUserInfoKey = @"UIKeyboardAnimationCurveUserInfoKey";
NSString *const UIKeyboardIsLocalUserInfoKey = @"UIKeyboardIsLocalUserInfoKey";

// Measured on iOS 18.0, in points: four rows of 54, then the globe row above the home indicator.
static const CGFloat kRow = 54;
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
// Sideways on a phone the rows are lower, and the keys stay clear of the notch. A guess, no capture shows it.
static BOOL Low(void) { CGSize s = SIMWindowBounds().size; return !SIMOnPad() && s.width > s.height; }
static const CGFloat kSquash = 0.7;
#define kKeysFull (Glass() ? 216.0 : 233.0)
// The keyboard of an iPad, measured on an 11-inch one with iOS 18.0, held upright and on its side.
typedef struct {
  CGFloat width, height;
  CGFloat edges[4][13];  // where the keys of each row begin, and where the last one ends
  CGFloat tops[4], heights[4], gap, below;
  // Text sizes, and how far below the top of a key its text stands.
  CGFloat letter, hint, name, mark, letterLine, hintLine, markLines[2];
  CGFloat inset, foot, iconFoot;  // from the corner of a key to its name and to its icon
  CGFloat side;                   // room at both sides of the suggestions
  // The lowest row of other kinds: where the two signs and the last key begin for email and Twitter, and all keys for links.
  CGFloat email[3], twitter[3], url[10];
} PadLook;
static const PadLook kPadLooks[4] = {
  {834, 285, {{5, 74.5, 142.5, 211.5, 279, 348, 416, 485, 553, 621.5, 689.5, 758.5, 829}, {5, 102, 170, 238, 305.5, 373.5, 441.5, 509.5, 577.5, 645, 713, 829}, {5, 127.5, 194.5, 261.5, 328, 395, 462, 529, 596, 663, 729.5, 829}, {5, 74.5, 144, 213.5, 621, 725, 829}},
   {7, 73, 137, 201}, {62, 60, 60, 60}, 5, 4, 22, 14, 15, 20, 47, 20, {25.5, 44}, 7, 8.5, 5, 185, {586, 655.5, 725}, {586, 655.5, 725}, {5, 110, 214.5, 284.5, 354.5, 424.5, 494, 601, 724.5, 829}},
  {1210, 373, {{7, 125.5, 221.5, 317.5, 413, 509, 605, 701, 797, 892.5, 988.5, 1084.5, 1203}, {7, 159, 255, 351, 447, 542.5, 638.5, 734.5, 830.5, 926.5, 1022, 1203}, {7, 202.5, 299, 394, 490.5, 586, 682.5, 778, 874, 969.5, 1065, 1203}, {7, 105, 202.5, 300.5, 932, 1067.5, 1203}},
   {10, 96, 182, 268}, {79, 79, 79, 79}, 7, 3.5, 27, 18, 19, 29, 59.5, 25, {35.5, 57}, 10, 13.5, 9.5, 222, {872, 969.5, 1067.5}, {872, 969.5, 1067.5}, {7, 159, 311, 413, 513.5, 615.5, 717.5, 869, 1051, 1203}},
  // The same on iOS 27.2, where the special keys have icons.
  {834, 285, {{4, 86.5, 152.5, 219, 285, 351, 417, 483, 549, 615, 681.5, 747.5, 830}, {4, 106.5, 172.5, 238.5, 304.5, 370.5, 437, 503, 569, 635, 701, 830}, {4, 136, 202, 268.5, 334.5, 400.5, 466.5, 532.5, 598.5, 665, 731, 830}, {4, 73.5, 143.5, 213, 632, 731, 830}},
   {7, 71.5, 136, 201}, {64.5, 64.5, 64.5, 64.5}, 5, 8, 22, 14, 15, 20, 47, 20, {25.5, 44}, 7, 8.5, 5, 185, {586, 656, 725.5}, {593, 663, 732.5}, {4, 108.5, 213, 291.5, 370.5, 449, 527.5, 632, 731, 830}},
  {1210, 373, {{8, 127.5, 223, 318.5, 414, 509.5, 605, 700.5, 796, 891.5, 987, 1082.5, 1202}, {8, 156, 251.5, 347, 442.5, 538, 633.5, 729, 824.5, 920, 1015.5, 1202}, {8, 199, 294.5, 390, 485.5, 581, 676.5, 772, 867.5, 963, 1058.5, 1202}, {8, 103.5, 199, 295, 930.5, 1066, 1202}},
   {10, 96, 181.5, 267.5}, {86, 85.5, 86, 85.5}, 7, 11, 27, 18, 19, 29, 59.5, 25, {35.5, 57}, 10, 13.5, 9.5, 222, {867.5, 963, 1058.5}, {867.5, 963, 1058.5}, {8, 151.5, 295, 418, 541, 664, 787, 930.5, 1066, 1202}}};
static const PadLook *Pad(void) { return &kPadLooks[(Glass() ? 2 : 0) + (SIMWindowBounds().size.width > 1040)]; }
#define kKeysHeight (SIMIsPad() ? Pad()->height : Low() ? 163.0 : kKeysFull)
#define kBelow (SIMIsPad() ? 0.0 : Low() ? 8.0 : Glass() ? 68.0 : 58.0)
#define kSuggestions (SIMIsPad() ? 55.0 : Low() ? 38.0 : Glass() ? 44.0 : 45.0)
// On glass, measured on iOS 27.2: a key is 2 points from the left of its area and 4 from the right, and the rows begin here.
static const CGFloat kEdge = 14 / 3.0;
#define kKeyCorner (SIMIsPad() ? 10.0 : 8.0)

typedef NS_ENUM(int, KeyKind) { KeyText, KeyShift, KeyDelete, KeyPage, KeyReturn, KeyPlain, KeyHide, KeyLock, KeyTab };  // plain: emoji and dictation, which do nothing
typedef NS_ENUM(int, Page) { PageLetters, PageNumbers, PageSymbols, PagePhone };

@interface _UIKBKey : UIView
@property(nonatomic) KeyKind kind;
@property(nonatomic, copy) NSString *title, *insert, *detail, *symbol;
@property(nonatomic) CGRect face;  // empty when only the symbol shows
@property(nonatomic) CGFloat baseline, size;  // the baseline is below the face's top
@property(nonatomic) UIFontWeight weight;
@property(nonatomic) BOOL function, down, lit, blue, off, pale;
@property(nonatomic) Page page;
// On an iPad: the sign above the letter, and the lower corner that a special key's text is in, -1 for the left one.
@property(nonatomic, copy) NSString *hint, *other, *sign;  // the last two: a key with two signs, the one with shift first
@property(nonatomic) int corner;
- (void)simDrawPad:(CGRect)f ink:(UIColor *)ink dark:(BOOL)dark;
@end
@implementation _UIKBKey
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setDown:(BOOL)d { if (d != _down) { _down = d; [self setNeedsDisplay]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark, glass = Glass();
  UIColor *ink = dark ? UIColor.whiteColor : UIColor.blackColor;
#define GREY(v) [UIColor colorWithWhite:(v) / 255.0 alpha:1]
  UIColor *letter = dark ? GREY(107) : UIColor.whiteColor, *other = dark ? GREY(70) : SIMIsPad() ? [UIColor colorWithRed:169 / 255.0 green:175 / 255.0 blue:188 / 255.0 alpha:1] : [UIColor colorWithRed:171 / 255.0 green:177 / 255.0 blue:186 / 255.0 alpha:1];
  UIColor *fill = _function != _down ? other : letter;
  if (_lit) { fill = dark ? GREY(213) : UIColor.whiteColor; ink = UIColor.blackColor; }
  if (_blue && !_down) { fill = _off ? other : [UIColor colorWithRed:0 green:122 / 255.0 blue:1 alpha:1]; ink = UIColor.whiteColor; }
  if (_pale && SIMIsPad()) ink = [ink colorWithAlphaComponent:0.32];
  else if (_pale) ink = [UIColor colorWithRed:80 / 255.0 green:85 / 255.0 blue:92 / 255.0 alpha:1];
  if (_off) ink = [ink colorWithAlphaComponent:0.35];
  if (glass) {
    // The plates under the keys are one view, see _plates. Pressed keys were measured on iOS 27.2 in light mode: the space bar is darker than a key with a bubble.
    ink = [dark || (_blue && !_off) ? UIColor.whiteColor : UIColor.blackColor colorWithAlphaComponent:_pale ? 0.12 : 1];
    fill = _down ? [UIColor colorWithWhite:dark alpha:dark ? 0.2 : _kind == KeyText && _title.length == 1 ? 0.12 : 0.28] : nil;
    if (_blue) fill = [UIColor colorWithRed:0 green:122 / 255.0 blue:1 alpha:_down ? 0.7 : 1];
    if (_off) { ink = [ink colorWithAlphaComponent:0.1]; fill = [UIColor colorWithWhite:dark alpha:dark ? 0.4 : 0.153]; }
    if (fill && !CGRectIsEmpty(_face)) { [fill setFill]; [[UIBezierPath bezierPathWithRoundedRect:_face cornerRadius:kKeyCorner] fill]; }
  } else if (!CGRectIsEmpty(_face)) {
    CGFloat corner = SIMIsPad() ? 6 : 5;
    [[UIColor colorWithWhite:0 alpha:0.35] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(_face, 0, 1) cornerRadius:corner] fill];
    [fill setFill];
    [[UIBezierPath bezierPathWithRoundedRect:_face cornerRadius:corner] fill];
  }
  CGRect f = CGRectIsEmpty(_face) ? self.bounds : _face;
  if (SIMIsPad()) return [self simDrawPad:f ink:ink dark:dark];
  if (_symbol) {
    UIImage *i = [[UIImage systemImageNamed:_symbol] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:_size weight:UIImageSymbolWeightRegular]];
    [[i imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(CGRectGetMidX(f) - i.size.width / 2, CGRectGetMidY(f) - i.size.height / 2, i.size.width, i.size.height)];
    return;
  }
  UIFont *font = [UIFont systemFontOfSize:_size weight:_weight];
  NSDictionary *a = @{NSFontAttributeName : font, NSForegroundColorAttributeName : ink};
  CGFloat w = [_title sizeWithAttributes:a].width;
  [_title drawAtPoint:CGPointMake(CGRectGetMidX(f) - w / 2, f.origin.y + _baseline - font.ascender) withAttributes:a];
  if (_detail) {
    UIFont *small = [UIFont systemFontOfSize:glass ? 9.5 : 10 weight:glass ? UIFontWeightMedium : UIFontWeightBold];
    a = @{NSFontAttributeName : small, NSForegroundColorAttributeName : ink, NSKernAttributeName : @2};
    w = [_detail sizeWithAttributes:a].width - 2;
    [_detail drawAtPoint:CGPointMake(CGRectGetMidX(f) - w / 2, f.origin.y + (glass ? 42 - small.ascender : 29.5)) withAttributes:a];
  }
}
// How large Apple draws what a key writes, against a capital of iOS 18.0. `small`: with another sign above it.
static CGFloat PadSize(NSString *s, BOOL small) {
  unichar c = s.length ? [s characterAtIndex:0] : 0;
  if (s.length > 1) return 0.85;  // .com
  if (c >= 'a' && c <= 'z') return Glass() ? 1 : 1.13;
  if (c >= 'A' && c <= 'Z') return Glass() ? 0.96 : 1.02;
  if (c >= '0' && c <= '9') return Glass() ? 0.98 : 1.09;
  return small ? (Glass() ? 0.92 : 0.88) : 1.09;
}
- (void)simDrawPad:(CGRect)f ink:(UIColor *)ink dark:(BOOL)dark {
  const PadLook *look = Pad();
  if (self.symbol) {
    UIImage *i = [[UIImage systemImageNamed:self.symbol] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightRegular]];
    CGFloat x = self.corner < 0 ? CGRectGetMinX(f) + look->inset : CGRectGetMaxX(f) - look->inset - i.size.width;
    [[i imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(x, CGRectGetMaxY(f) - look->iconFoot - i.size.height, i.size.width, i.size.height)];
    return;
  }
  // `line` is where the text stands, below the top of the key.
  void (^draw)(NSString *, CGFloat, CGFloat, UIColor *) = ^(NSString *s, CGFloat size, CGFloat line, UIColor *color) {
    UIFont *font = [UIFont systemFontOfSize:size];
    NSDictionary *a = @{NSFontAttributeName : font, NSForegroundColorAttributeName : color};
    CGFloat w = [s sizeWithAttributes:a].width, x = self.corner < 0 ? CGRectGetMinX(f) + look->inset : self.corner > 0 ? CGRectGetMaxX(f) - look->inset - w : CGRectGetMidX(f) - w / 2;
    [s drawAtPoint:CGPointMake(x, f.origin.y + line - font.ascender) withAttributes:a];
  };
  if (self.corner) draw(self.title, self.size, f.size.height - look->foot, ink);
  else if (self.other) { draw(self.other, look->mark, look->markLines[0], ink); draw(self.sign, look->mark, look->markLines[1], ink); }
  else if (self.hint.length) {
    draw(self.hint, look->hint, look->hintLine, dark ? [UIColor colorWithRed:160 / 255.0 green:160 / 255.0 blue:165 / 255.0 alpha:1] : [UIColor colorWithWhite:191 / 255.0 alpha:1]);
    draw(self.title, look->letter * PadSize(self.title, YES), look->letterLine - (Glass() ? 0.5 : look->width > 1040 ? 0 : 1.5), ink);
  } else { CGFloat size = look->letter * PadSize(self.title, NO); draw(self.title, size, f.size.height / 2 + size * 0.35, ink); }
}
@end

// The keys on glass, in one piece because each piece needs a drawing layer of its own.
@interface _UIKBPlates : UIView
@property(nonatomic, copy) NSArray<_UIKBKey *> *keys;
@end
@implementation _UIKBPlates
- (BOOL)isAccessibilityElement { return NO; }
- (void)setKeys:(NSArray *)k { _keys = [k copy]; [self simLook]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simLook]; }
- (void)simLook {
  sr_layer_set_number(self.layer.srLayer, SR_BLEND_MODE, self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? SR_BLEND_NORMAL : SR_BLEND_PLUS_LIGHTER);
  [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)r {
  [(self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:0.72 alpha:0.245] : [UIColor colorWithWhite:0.19 alpha:1]) setFill];
  for (_UIKBKey *k in _keys) if (!CGRectIsEmpty(k.face) && !k.blue && !k.off) [[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(k.face, k.frame.origin.x, k.frame.origin.y) cornerRadius:kKeyCorner] fill];
}
@end

// The larger letter over a key that is held. On glass a bubble of its own, measured on iOS 27.2: 57 x 65 points, 4 above the key.
// Before that one piece with the key, whose size is from memory of iOS: no capture shows it.
@interface _UIKBKeyPopup : UIView
@property(nonatomic, strong) _UIKBKey *key;
@end
static const CGFloat kAir = 16;  // room for the shadow
@implementation _UIKBKeyPopup { CGRect _face; }
- (BOOL)isAccessibilityElement { return NO; }
- (void)simOver:(_UIKBKey *)k width:(CGFloat)w {
  _key = k;
  CGRect f = CGRectOffset(k.face, k.frame.origin.x, k.frame.origin.y);
  if (Glass()) {
    CGFloat x = MAX(2, MIN(CGRectGetMidX(f) - 28.5, w - 2 - 57));
    self.frame = CGRectMake(x - kAir, f.origin.y - 69 - kAir, 57 + 2 * kAir, 65 + 2 * kAir);
    self.backgroundColor = UIColor.clearColor; self.opaque = NO; self.userInteractionEnabled = NO;
    [self setNeedsDisplay];
    return;
  }
  CGFloat side = 13, x = MAX(2, MIN(f.origin.x - side, w - 2 - f.size.width - 2 * side));
  self.frame = CGRectMake(x - 4, f.origin.y - 62, f.size.width + 2 * side + 8, f.size.height + 70);
  _face = CGRectOffset(f, -self.frame.origin.x, -self.frame.origin.y);
  self.backgroundColor = UIColor.clearColor; self.opaque = NO; self.userInteractionEnabled = NO;
  [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  if (Glass()) {
    CGRect b = CGRectInset(self.bounds, kAir, kAir);
    CGContextRef g = UIGraphicsGetCurrentContext();
    CGContextSaveGState(g);
    CGContextSetShadowWithColor(g, CGSizeMake(0, 2), 10, [UIColor colorWithWhite:0 alpha:0.14].CGColor);
    [(dark ? GREY(107) : [UIColor colorWithRed:246 / 255.0 green:249 / 255.0 blue:247 / 255.0 alpha:1]) setFill];
    [[UIBezierPath bezierPathWithRoundedRect:b cornerRadius:13] fill];
    CGContextRestoreGState(g);
    UIFont *font = [UIFont systemFontOfSize:_key.size * 1.66];
    NSDictionary *t = @{NSFontAttributeName : font, NSForegroundColorAttributeName : dark ? UIColor.whiteColor : UIColor.blackColor};
    [_key.title drawAtPoint:CGPointMake(CGRectGetMidX(b) - [_key.title sizeWithAttributes:t].width / 2, b.origin.y + 46 - font.ascender) withAttributes:t];
    return;
  }
  CGRect top = CGRectMake(4, 4, self.bounds.size.width - 8, 52);
  CGFloat a = CGRectGetMinX(_face), b = CGRectGetMaxX(_face), y = CGRectGetMaxY(top), z = _face.origin.y + 8, bottom = CGRectGetMaxY(_face), q = 10, c = Glass() ? kKeyCorner : 5;
  UIBezierPath *p = [UIBezierPath bezierPath];
  [p moveToPoint:CGPointMake(4, 4 + q)];
  [p addQuadCurveToPoint:CGPointMake(4 + q, 4) controlPoint:CGPointMake(4, 4)];
  [p addLineToPoint:CGPointMake(CGRectGetMaxX(top) - q, 4)];
  [p addQuadCurveToPoint:CGPointMake(CGRectGetMaxX(top), 4 + q) controlPoint:CGPointMake(CGRectGetMaxX(top), 4)];
  [p addLineToPoint:CGPointMake(CGRectGetMaxX(top), y - 6)];
  [p addCurveToPoint:CGPointMake(b, z) controlPoint1:CGPointMake(CGRectGetMaxX(top), y + 4) controlPoint2:CGPointMake(b, y)];
  [p addLineToPoint:CGPointMake(b, bottom - c)];
  [p addQuadCurveToPoint:CGPointMake(b - c, bottom) controlPoint:CGPointMake(b, bottom)];
  [p addLineToPoint:CGPointMake(a + c, bottom)];
  [p addQuadCurveToPoint:CGPointMake(a, bottom - c) controlPoint:CGPointMake(a, bottom)];
  [p addLineToPoint:CGPointMake(a, z)];
  [p addCurveToPoint:CGPointMake(4, y - 6) controlPoint1:CGPointMake(a, y) controlPoint2:CGPointMake(4, y + 4)];
  [p closePath];
  CGContextRef g = UIGraphicsGetCurrentContext();
  CGContextSaveGState(g);
  CGContextSetShadowWithColor(g, CGSizeMake(0, 1), 3, [UIColor colorWithWhite:0 alpha:0.35].CGColor);
  [(dark ? GREY(107) : UIColor.whiteColor) setFill];
  [p fill];
  CGContextRestoreGState(g);
  UIFont *font = [UIFont systemFontOfSize:_key.size * 1.5 weight:UIFontWeightLight];
  NSDictionary *t = @{NSFontAttributeName : font, NSForegroundColorAttributeName : dark ? UIColor.whiteColor : UIColor.blackColor};
  CGFloat w = [_key.title sizeWithAttributes:t].width;
  [_key.title drawAtPoint:CGPointMake(CGRectGetMidX(top) - w / 2, CGRectGetMidY(top) - font.lineHeight / 2) withAttributes:t];
}
@end

static id Trait(id client, SEL s) { return [client respondsToSelector:s] ? client : nil; }
#define TRAIT(c, name) (Trait(c, @selector(name)) ? [(id<UITextInputTraits>)(c) name] : 0)
static BOOL Secure(id c) { return Trait(c, @selector(isSecureTextEntry)) && [(id<UITextInputTraits>)c isSecureTextEntry]; }
static BOOL Digits(UIKeyboardType t) { return t == UIKeyboardTypeNumberPad || t == UIKeyboardTypePhonePad || t == UIKeyboardTypeDecimalPad || t == UIKeyboardTypeASCIICapableNumberPad; }

// A pad of digits. An iPad shows the page of numbers instead.
static BOOL IsPad(UIKeyboardType t) { return !SIMIsPad() && Digits(t); }

@interface _UIKBKeyboard : UIView <SIMFrameClient>
- (void)simShow:(id<UIKeyInput>)client;
@end
@implementation _UIKBKeyboard {
  __weak id<UIKeyInput> _client;
  UIView *_keys;  // the group in accessibility trees
  _UIKBPlates *_plates;
  NSArray<_UIKBKey *> *_all;
  NSMapTable<UITouch *, _UIKBKey *> *_touches;
  NSTimeInterval _nextDelete;  // 0 when delete isn't held
  Page _page;
  int _shift;  // 1 for one letter, 2 locked
  BOOL _byHand;  // a capital at the start of a sentence doesn't change the keys with two signs
  NSString *_built, *_context;
  NSMapTable<_UIKBKey *, _UIKBKeyPopup *> *_popups;
  NSTimeInterval _shiftTime, _spaceTime;
  UIKeyboardType _type;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _touches = [NSMapTable strongToStrongObjectsMapTable];
    _popups = [NSMapTable strongToStrongObjectsMapTable];
    self.multipleTouchEnabled = YES;
    _keys = [UIView new];
    _keys.accessibilityIdentifier = @"UIKeyboardLayoutStar Preview";
    if (Glass()) { _plates = [_UIKBPlates new]; _plates.backgroundColor = UIColor.clearColor; _plates.opaque = NO; _plates.userInteractionEnabled = NO; [self addSubview:_plates]; }
    [self addSubview:_keys];
  }
  return self;
}
- (NSString *)simBefore {
  id c = _client;
  return [c respondsToSelector:@selector(simBeforeCaret)] ? [c simBeforeCaret] : @"";
}
- (void)simForget { _client = nil; }
- (void)simShow:(id<UIKeyInput>)client {
  BOOL new = client != _client;
  _client = client;
  if (new) {
    _built = nil; _context = nil; _shift = 0;
    _type = TRAIT(client, keyboardType);
    _page = _type == UIKeyboardTypeNumbersAndPunctuation || (SIMIsPad() && Digits(_type)) ? PageNumbers : PageLetters;
    [self simStop];
  }
  NSString *before = self.simBefore;
  if (![before isEqualToString:_context]) {
    _context = [before copy];
    UITextAutocapitalizationType cap = Secure(client) ? UITextAutocapitalizationTypeNone : Trait(client, @selector(autocapitalizationType)) ? client.autocapitalizationType : UITextAutocapitalizationTypeSentences;
    if (_shift != 2) _byHand = NO;
    if (_shift != 2) _shift = !Secure(client) && [SIMCapitalizeTyped(@"a", before, cap) isEqualToString:@"A"];
  }
  BOOL off = Trait(client, @selector(enablesReturnKeyAutomatically)) && client.enablesReturnKeyAutomatically && !client.hasText;
  NSString *look = [NSString stringWithFormat:@"%g %d %d %d %d %d %d %d", self.bounds.size.width, _byHand, (int)_type, (int)_page, _shift, (int)TRAIT(client, returnKeyType), off, Secure(client)];
  if ([look isEqualToString:_built]) return;
  _built = look;
  [self simBuild:off];
}

#pragma mark Keys
- (CGFloat)simSide { UIEdgeInsets e = SIMScreenSafeArea(); return Low() ? MAX(e.left, e.right) + 16 : 0; }
- (_UIKBKey *)simKey:(KeyKind)k title:(NSString *)t frame:(CGRect)f {
  _UIKBKey *key = [[_UIKBKey alloc] initWithFrame:f];
  key.kind = k; key.title = key.insert = t; key.accessibilityLabel = t;
  key.function = k != KeyText;
  key.size = 16; key.baseline = 27; key.weight = UIFontWeightRegular;
  key.face = CGRectMake(3, 1, f.size.width - 6, 42);
  if (Glass()) { key.size = 18; key.baseline = 27; key.face = CGRectMake(2, 1, f.size.width - 6, 43); }
  key.userInteractionEnabled = NO;
  return key;
}
- (NSArray<_UIKBKey *> *)simLetters:(NSString *)s row:(int)row width:(CGFloat)w x:(CGFloat)x {
  NSMutableArray *out = [NSMutableArray new];
  NSArray<NSString *> *all = [s componentsSeparatedByString:@" "];
  CGFloat width = self.bounds.size.width - 2 * self.simSide;
  BOOL glass = Glass();
  if (x < 0 || glass) x = (glass ? kEdge + (width - 7 - w * all.count) / 2 : (width - w * all.count) / 2);
  for (NSString *c in all) {
    BOOL up = _shift && _page == PageLetters;
    NSString *t = up ? c.uppercaseString : c;
    _UIKBKey *k = [self simKey:KeyText title:t frame:CGRectMake(x, 7 + kRow * row, w, glass ? kRow : 46)];
    BOOL small = _page == PageLetters && !up;
    k.size = small ? 25 : 22.5; k.weight = small ? -0.2 : UIFontWeightRegular; k.baseline = small ? 26.67 : 29.33;
    if (glass) { k.size = small ? 24 : 22; k.weight = UIFontWeightRegular; k.baseline = 28; }
    [out addObject:k];
    x += w;
  }
  return out;
}
static NSString *ReturnTitle(UIReturnKeyType t) {
  switch (t) {
    case UIReturnKeyGo: return @"go";
    case UIReturnKeyJoin: return @"join";
    case UIReturnKeyNext: return @"next";
    case UIReturnKeyRoute: return @"route";
    case UIReturnKeyGoogle: case UIReturnKeyYahoo: case UIReturnKeySearch: return @"search";
    case UIReturnKeySend: return @"send";
    case UIReturnKeyDone: return @"done";
    case UIReturnKeyEmergencyCall: return @"SOS";
    case UIReturnKeyContinue: return @"continue";
    default: return @"return";
  }
}
static NSString *ReturnSymbol(UIReturnKeyType t) {
  switch (t) {
    case UIReturnKeyGo: case UIReturnKeyJoin: case UIReturnKeyRoute: return @"arrow.right";
    case UIReturnKeyNext: case UIReturnKeyContinue: return @"chevron.right";
    case UIReturnKeyGoogle: case UIReturnKeyYahoo: case UIReturnKeySearch: return @"magnifyingglass";
    case UIReturnKeySend: return @"arrow.up";
    case UIReturnKeyDone: return @"checkmark";
    case UIReturnKeyEmergencyCall: return nil;
    default: return @"return";
  }
}
// From one edge of the row to another, on an iPad as wide as the measured one.
- (_UIKBKey *)simPadKey:(KeyKind)k title:(NSString *)t row:(int)row from:(CGFloat)a to:(CGFloat)b {
  const PadLook *look = Pad();
  CGFloat scale = self.bounds.size.width / look->width;
  _UIKBKey *key = [self simKey:k title:t frame:CGRectMake(a * scale, look->tops[row], (b - a) * scale, look->heights[row])];
  key.face = CGRectMake(look->gap, 1, key.bounds.size.width - 2 * look->gap, look->heights[row] - 1 - look->below);
  key.size = k == KeyText ? look->letter : look->name;
  return key;
}
// Keys that write something. `hints` has what a key writes on another page, above its letter.
- (void)simPadLetters:(NSString *)s hints:(NSString *)hints row:(int)row to:(NSMutableArray *)all {
  const CGFloat *edges = Pad()->edges[row];
  for (NSUInteger i = 0; i < s.length; i++) {
    _UIKBKey *k = [self simPadKey:KeyText title:[s substringWithRange:NSMakeRange(i, 1)] row:row from:edges[i + 1] to:edges[i + 2]];
    if (i < hints.length) k.hint = [hints substringWithRange:NSMakeRange(i, 1)];
    [all addObject:k];
  }
}
- (void)simBuildPad:(NSMutableArray<_UIKBKey *> *)all off:(BOOL)off {
  BOOL letters = _page == PageLetters, numbers = _page == PageNumbers, secure = Secure(_client);
  const PadLook *look = Pad();
  _UIKBKey * (^special)(KeyKind, NSString *, NSString *, int, int) = ^(KeyKind kind, NSString *title, NSString *symbol, int row, int at) {
    _UIKBKey *k = [self simPadKey:kind title:title row:row from:look->edges[row][at] to:look->edges[row][at + 1]];
    k.symbol = symbol; k.corner = at < 3 ? -1 : 1;
    [all addObject:k];
    return k;
  };
  NSString *(^cased)(NSString *) = ^(NSString *s) { return self->_shift ? s.uppercaseString : s; };
  BOOL email = _type == UIKeyboardTypeEmailAddress, url = _type == UIKeyboardTypeURL, twitter = _type == UIKeyboardTypeTwitter, icons = Glass();
  // The last two keys of the third row, with two signs of the same size.
  void (^pair)(void) = ^{
    for (int i = 0; i < 2; i++) {
      NSString *sign = i ? @"." : @",", *other = i ? @"?" : @"!";
      BOOL up = letters && self->_shift == 1 && self->_byHand;
      _UIKBKey *k = [self simPadKey:KeyText title:up ? other : sign row:2 from:look->edges[2][8 + i] to:look->edges[2][9 + i]];
      if (!up) { k.sign = sign; k.other = other; }
      [all addObject:k];
    }
  };
  if (letters) {
    [self simPadLetters:cased(@"qwertyuiop") hints:@"1234567890" row:0 to:all];
    [self simPadLetters:cased(@"asdfghjkl") hints:@"@#$&*()'\"" row:1 to:all];
    if (email || url) [self simPadLetters:[cased(@"zxcvbnm") stringByAppendingString:email ? @"@." : @",."] hints:email ? @"%-+=/;:,?" : @"%-+=/;:!?" row:2 to:all];
    else { [self simPadLetters:cased(@"zxcvbnm") hints:@"%-+=/;:" row:2 to:all]; pair(); }
  } else {
    [self simPadLetters:@"1234567890" hints:nil row:0 to:all];
    [self simPadLetters:numbers ? @"@#$&*()'\"" : @"€£¥_^[]{}" hints:numbers ? @"€£¥_^[]{}" : nil row:1 to:all];
    [self simPadLetters:numbers ? @"%-+=/;:" : @"§|~…\\<>!?" hints:numbers ? @"§|~…\\<>" : nil row:2 to:all];
    if (numbers) pair();
  }
  special(KeyTab, @"tab", icons ? @"arrow.right.to.line" : nil, 0, 0);
  special(KeyDelete, @"delete", icons ? @"delete.left" : nil, 0, 11).accessibilityIdentifier = @"delete";
  if (letters) {
    _UIKBKey *lock = special(KeyLock, @"caps lock", icons ? (_shift == 2 ? @"capslock.fill" : @"capslock") : nil, 1, 0);
    lock.lit = _shift == 2; lock.accessibilityLabel = @"Caps Lock"; lock.accessibilityIdentifier = @"caps-lock";
  } else {
    // The app's own undo is not known here.
    _UIKBKey *undo = special(KeyPlain, numbers ? @"undo" : @"redo", icons ? (numbers ? @"arrow.uturn.backward" : @"arrow.uturn.forward") : nil, 1, 0);
    undo.pale = YES; undo.accessibilityLabel = numbers ? @"Undo" : @"Redo";
  }
  UIReturnKeyType rt = TRAIT(_client, returnKeyType);
  if (_type == UIKeyboardTypeWebSearch && rt == UIReturnKeyDefault) rt = UIReturnKeyGo;
  _UIKBKey *ret = special(KeyReturn, ReturnTitle(rt), icons ? ReturnSymbol(rt) : nil, 1, 10);
  ret.blue = rt != UIReturnKeyDefault && rt != UIReturnKeyNext && rt != UIReturnKeyContinue; ret.off = off;
  ret.accessibilityIdentifier = rt == UIReturnKeyDefault ? @"Return" : ReturnTitle(rt).capitalizedString;
  for (int i = 0; i < 2; i++) {
    _UIKBKey *k = special(letters ? KeyShift : KeyPage, letters ? @"shift" : numbers ? @"#+=" : @"123", icons && letters ? (_shift == 1 ? @"shift.fill" : @"shift") : nil, 2, i * 10);
    if (letters) k.lit = _shift == 1; else { k.page = numbers ? PageSymbols : PageNumbers; k.accessibilityLabel = numbers ? @"symbols" : @"numbers"; }
    if (i != icons) k.accessibilityIdentifier = @"shift";
  }
  // The lowest row. Which keys it has depends on what the text is for.
  __block CGFloat x = look->edges[3][0];
  const CGFloat *edges = look->edges[3];
  _UIKBKey * (^add)(KeyKind, NSString *, NSString *, CGFloat, int) = ^(KeyKind kind, NSString *title, NSString *symbol, CGFloat to, int corner) {
    _UIKBKey *k = [self simPadKey:kind title:title row:3 from:x to:to];
    k.symbol = symbol; k.corner = corner; x = to;
    [all addObject:k];
    return k;
  };
  void (^more)(CGFloat, int) = ^(CGFloat to, int corner) {
    _UIKBKey *k = add(KeyPage, letters ? @".?123" : @"ABC", nil, to, corner);
    k.page = letters ? PageNumbers : PageLetters; k.accessibilityLabel = letters ? @"numbers" : @"letters"; k.accessibilityIdentifier = @"more";
  };
  void (^mic)(CGFloat, int) = ^(CGFloat to, int corner) { add(KeyPlain, @"Dictate", @"mic", to, corner).accessibilityIdentifier = @"dictation"; };
  void (^space)(CGFloat) = ^(CGFloat to) { _UIKBKey *k = add(KeyText, @"space", nil, to, 0); k.title = @""; k.insert = @" "; };
  void (^smile)(CGFloat) = ^(CGFloat to) { add(KeyPlain, @"Emoji", @"face.smiling", to, -1); };
  NSString *hide = @"keyboard.chevron.compact.down";
  CGFloat end = edges[6];
  if (url && letters) {
    const CGFloat *u = look->url;
    smile(u[1]); more(u[2], -1);
    NSArray *signs = @[ @":", @"/", @"_", @"-", @".com" ];
    for (int i = 0; i < 5; i++) add(KeyText, signs[i], nil, u[3 + i], 0);
    more(u[8], 1); add(KeyHide, @"Hide keyboard", hide, end, 1);
    return;
  }
  if (secure || Digits(_type)) { more(edges[2], -1); }
  else if (_type == UIKeyboardTypeNumbersAndPunctuation) { more(edges[1], -1); mic(edges[icons ? 3 : 2], -1); }
  else {
    smile(edges[1]); more(edges[2], -1);
    if (!url && (!email || icons)) mic(edges[3], email && !letters ? 1 : -1);
  }
  if ((email || twitter) && letters) {
    const CGFloat *at = email ? look->email : look->twitter;
    space(at[0]); add(KeyText, email ? @"_" : @"@", nil, at[1], 0); add(KeyText, email ? @"-" : @"#", nil, at[2], 0);
  } else if (email || twitter) space(edges[5]);
  else { space(edges[4]); more(edges[5], 1); }
  add(KeyHide, @"Hide keyboard", hide, end, 1);
}
- (void)simBuild:(BOOL)off {
  BOOL glass = Glass();
  CGFloat w = self.bounds.size.width - 2 * self.simSide, p = glass ? (w - 7) / 10 : w / 10, side = glass ? 51 + 1 / 3.0 : 50.33, start = glass ? kEdge : 0, high = glass ? kRow : 46, end = glass ? w - 7 / 3.0 : w;
  NSMutableArray<_UIKBKey *> *all = [NSMutableArray new];
  _keys.frame = CGRectMake(0, 0, self.bounds.size.width, kKeysHeight);
  _plates.frame = _keys.frame;
  BOOL pad = IsPad(_type), secure = Secure(_client);
  if (SIMIsPad()) [self simBuildPad:all off:off];
  else if (pad) {
    NSArray *digits = @[ @"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9" ];
    NSArray *under = @[ @"", @"ABC", @"DEF", @"GHI", @"JKL", @"MNO", @"PQRS", @"TUV", @"WXYZ" ];
    NSArray *phone = @[ @"*", @"+", @"#" ];
    BOOL signs = _page == PagePhone;
    CGFloat column = (w - 24) / 3 + 6;
    for (int i = 0; i < 12; i++) {
      CGRect f = CGRectMake(3 + column * (i % 3), kRow * (i / 3), column, kRow), face = CGRectMake(3, 6, column - 6, 46);
      if (glass) { CGFloat step = (w - kEdge) / 3; f = CGRectMake(kEdge + step * (i % 3), 6 + kRow * (i / 3), step, kRow); face = CGRectMake(0, 0, step - 6, 48); }
      _UIKBKey *k = nil;
      if (i < 9 && signs && i > 2) continue;
      if (i < 9) { k = [self simKey:KeyText title:signs ? phone[i] : digits[i] frame:f]; k.detail = signs || ![under[i] length] ? nil : under[i]; }
      else if (i == 10) k = [self simKey:KeyText title:@"0" frame:f];
      else if (i == 11) { k = [self simKey:KeyDelete title:@"Delete" frame:f]; k.symbol = @"delete.left"; k.size = glass ? 24 : 21; face = CGRectZero; k.accessibilityIdentifier = @"delete"; }
      else if (_type == UIKeyboardTypeDecimalPad) { k = [self simKey:KeyText title:[NSLocale.currentLocale objectForKey:NSLocaleDecimalSeparator] ?: @"." frame:f]; k.baseline = 34; face = CGRectZero; }
      else if (_type == UIKeyboardTypePhonePad) { k = [self simKey:KeyPage title:signs ? @"123" : @"+*#" frame:f]; k.page = signs ? PageLetters : PagePhone; k.baseline = 33; face = CGRectZero; }
      if (!k) continue;
      if (k.kind == KeyText) { k.size = 25; k.baseline = i == 10 ? 30 : i == 9 ? 33.33 : signs ? 32 : 24.67; }
      if (glass) { if (k.kind == KeyText) { k.size = i == 9 ? 18 : 22; k.baseline = i == 9 ? 29.33 : 26.67; } if (CGRectIsEmpty(face)) k.frame = CGRectMake(f.origin.x, f.origin.y, f.size.width - 6, 50); }
      k.face = face;
      [all addObject:k];
    }
  } else {
    if (_page == PageLetters) {
      [all addObjectsFromArray:[self simLetters:@"q w e r t y u i o p" row:0 width:p x:0]];
      [all addObjectsFromArray:[self simLetters:@"a s d f g h j k l" row:1 width:p x:-1]];
    } else {
      BOOL n = _page == PageNumbers;
      [all addObjectsFromArray:[self simLetters:n ? @"1 2 3 4 5 6 7 8 9 0" : @"[ ] { } # % ^ * + =" row:0 width:p x:0]];
      [all addObjectsFromArray:[self simLetters:n ? @"- / : ; ( ) $ & @ \"" : @"_ \\ | ~ < > € £ ¥ •" row:1 width:p x:0]];
    }
    CGFloat y = 7 + 2 * kRow;
    _UIKBKey *left = [self simKey:_page == PageLetters ? KeyShift : KeyPage title:_page == PageLetters ? @"shift" : _page == PageNumbers ? @"#+=" : @"123" frame:CGRectMake(start, y, side, high)];
    if (!glass) left.face = CGRectMake(3, 1, side - 5.67, 42);
    if (_page == PageLetters) {
      left.symbol = _shift == 2 ? @"capslock.fill" : _shift ? @"shift.fill" : @"shift"; left.lit = _shift != 0; left.size = 21;
      left.accessibilityIdentifier = @"shift";
    } else left.page = _page == PageNumbers ? PageSymbols : PageNumbers;
    [all addObject:left];
    if (_page == PageLetters) [all addObjectsFromArray:[self simLetters:@"z x c v b n m" row:2 width:p x:-1]];
    else [all addObjectsFromArray:[self simLetters:@". , ? ! '" row:2 width:(w - 2 * (side + 8.34)) / 5 x:-1]];
    _UIKBKey *delete = [self simKey:KeyDelete title:@"delete" frame:CGRectMake(glass ? w - 54 : w - side, y, side, high)];
    delete.symbol = @"delete.left"; delete.size = 20;
    if (!glass) delete.face = CGRectMake(2.67, 1, side - 5.67, 42);
    delete.accessibilityIdentifier = @"delete";
    [all addObject:delete];

    y += kRow;
    CGFloat edge = 98.67, back = glass ? 99 : 98;
    _UIKBKey *page = [self simKey:KeyPage title:_page != PageLetters ? @"ABC" : secure ? @".?123" : @"123" frame:CGRectMake(start, y, edge, high)];
    page.page = _page == PageLetters ? PageNumbers : PageLetters;
    if (!glass) { page.face = CGRectMake(3, 1, edge - 6, 42); page.baseline = 26.67; }
    page.accessibilityLabel = _page == PageLetters ? @"numbers" : @"letters"; page.accessibilityIdentifier = @"more";
    [all addObject:page];
    UIReturnKeyType rt = TRAIT(_client, returnKeyType);
    _UIKBKey *ret = [self simKey:KeyReturn title:ReturnTitle(rt) frame:CGRectMake(end - back, y, back, high)];
    ret.blue = rt != UIReturnKeyDefault && rt != UIReturnKeyNext; ret.off = off;
    if (glass) { ret.symbol = ReturnSymbol(rt); ret.size = [ret.symbol isEqualToString:@"chevron.right"] || [ret.symbol isEqualToString:@"checkmark"] ? 18 : [ret.symbol isEqualToString:@"return"] ? 24 : 20; }
    else { ret.face = CGRectMake(3, 1, back - 6, 42); ret.baseline = 26.67; }
    ret.accessibilityIdentifier = rt == UIReturnKeyDefault ? @"Return" : [ReturnTitle(rt).capitalizedString stringByAppendingString:@":"];
    // What some keyboards have beside the space key.
    NSArray<NSString *> *extra = _page != PageLetters ? @[] : _type == UIKeyboardTypeEmailAddress ? @[ @"@", @"." ] : _type == UIKeyboardTypeURL ? @[ @".", @"/", @".com" ] : _type == UIKeyboardTypeTwitter ? @[ @"@", @"#" ] : _type == UIKeyboardTypeWebSearch ? @[ @"." ] : @[];
    CGFloat x = glass ? start + edge : 97.33, stop = end - back;
    if (_type != UIKeyboardTypeURL || _page != PageLetters) {
      CGFloat to = stop - (glass ? 49.33 * extra.count : 49 * extra.count + (extra.count ? 1 : 0));
      _UIKBKey *space = [self simKey:KeyText title:@"space" frame:CGRectMake(x, y, to - x, high)];
      space.insert = @" "; space.baseline = 25.33;
      if (glass) space.title = @"";
      [all addObject:space];
      x = to;
    }
    CGFloat each = extra.count ? (stop - x) / extra.count : 0;
    for (NSString *e in extra) {
      _UIKBKey *k = [self simKey:KeyText title:e frame:CGRectMake(x, y, each, high)];
      if (glass && [e isEqualToString:@"@"]) k.size = 20;
      if (e.length == 1 && !glass) { k.size = [e isEqualToString:@"."] ? 17 : 20.5; k.baseline = [e isEqualToString:@"."] ? 25.67 : 26; }
      [all addObject:k];
      x += each;
    }
    [all addObject:ret];
  }
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  if (Low()) for (_UIKBKey *k in all) {
    CGRect f = k.frame, face = k.face;
    k.frame = CGRectMake(f.origin.x + self.simSide, f.origin.y * kSquash, f.size.width, f.size.height * kSquash);
    CGFloat high = CGRectIsEmpty(face) ? 42 : face.size.height;
    k.baseline -= high * (1 - kSquash) / 2 + (CGRectIsEmpty(face) ? 0 : face.origin.y * (1 - kSquash));
    if (k.size > 20) { k.size -= 2; k.baseline -= 1; }
    if (!CGRectIsEmpty(face)) k.face = CGRectMake(face.origin.x, face.origin.y * kSquash, face.size.width, high * kSquash);
  }
  _plates.keys = all;
  if (!SIMIsPad() && !pad && !secure) {
    CGFloat strip = Low() ? kKeysHeight - 46 : glass ? kKeysHeight + 1 : kKeysHeight - 9;
    w = self.bounds.size.width;
    _UIKBKey *emoji = [self simKey:KeyPlain title:@"Emoji" frame:CGRectMake(14.5, strip, 56, 54)];
    emoji.symbol = glass && dark ? @"face.smiling.fill" : @"face.smiling"; emoji.size = 26; emoji.pale = !dark && !glass; emoji.face = CGRectZero;
    [all addObject:emoji];
    if (glass || (_type != UIKeyboardTypeEmailAddress && _type != UIKeyboardTypeURL)) {
      _UIKBKey *mic = [self simKey:KeyPlain title:@"Dictate" frame:CGRectMake(w - 70.67, strip, 56, 54)];
      mic.symbol = dark ? @"mic.fill" : @"mic"; mic.size = 27; mic.pale = !dark && !glass; mic.face = CGRectZero; mic.accessibilityIdentifier = @"dictation";
      [all addObject:mic];
    }
  }
  // A finger that is down keeps its key, by place.
  for (UITouch *t in _touches.keyEnumerator.allObjects) {
    _UIKBKey *was = [_touches objectForKey:t], *now = nil;
    for (_UIKBKey *k in all) if (k.kind == was.kind && CGRectEqualToRect(k.frame, was.frame)) now = k;
    if (now) { now.down = was.down; [_touches setObject:now forKey:t]; } else [_touches removeObjectForKey:t];
  }
  [UIView performWithoutAnimation:^{
    for (UIView *v in self->_all) [v removeFromSuperview];
    for (_UIKBKey *k in all) { k.backgroundColor = UIColor.clearColor; [k.kind == KeyPlain ? self : self->_keys addSubview:k]; }
  }];
  _all = all;
  [self simUpdatePopups];
}
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; _built = nil; }

#pragma mark Touches
// Every held key that types a letter gets one, except in passwords, on number pads and where the letter is covered up already.
- (void)simUpdatePopups {
  NSMutableArray *held = [NSMutableArray new];
  for (_UIKBKey *k in _touches.objectEnumerator) if (k.down && k.kind == KeyText && k.title.length == 1 && !CGRectIsEmpty(k.face)) [held addObject:k];
  if (SIMIsPad() || IsPad(_type) || Secure(_client)) [held removeAllObjects];
  for (_UIKBKey *k in _popups.keyEnumerator.allObjects) if (![held containsObject:k]) { [[_popups objectForKey:k] removeFromSuperview]; [_popups removeObjectForKey:k]; }
  for (_UIKBKey *k in held) {
    if ([_popups objectForKey:k]) continue;
    _UIKBKeyPopup *p = [_UIKBKeyPopup new];
    [p simOver:k width:self.bounds.size.width];
    [self addSubview:p];
    [_popups setObject:p forKey:k];
  }
}
- (_UIKBKey *)simKeyAt:(CGPoint)p {
  _UIKBKey *best = nil;
  CGFloat near = 30;
  for (_UIKBKey *k in _all) {
    CGRect f = k.frame;
    CGFloat dx = MAX(0, MAX(f.origin.x - p.x, p.x - CGRectGetMaxX(f))), dy = MAX(0, MAX(f.origin.y - p.y, p.y - CGRectGetMaxY(f))), d = hypot(dx, dy);
    if (d < near) { near = d; best = k; }
  }
  return best;
}
- (void)touchesBegan:(NSSet *)ts withEvent:(UIEvent *)e {
  // The next finger settles the one before it.
  for (UITouch *t in _touches.keyEnumerator.allObjects) if (![ts containsObject:t]) [self simLift:t];
  for (UITouch *t in ts) {
    _UIKBKey *k = [self simKeyAt:[t locationInView:self]];
    if (!k || k.off) continue;
    k.down = k.kind != KeyShift;
    [_touches setObject:k forKey:t];
    if (k.kind == KeyShift) {
      NSTimeInterval now = t.timestamp;
      _shift = _shift == 2 ? 0 : now - _shiftTime < 0.35 ? 2 : !_shift;
      _shiftTime = now;
      _byHand = _shift != 0;
      [self simShow:_client];
    } else if (k.kind == KeyDelete) {
      [self simStop];
      [self simDelete];
      _nextDelete = SIMNow() + 0.5;
      SIMAddFrameClient(self);
    }
  }
  [self simUpdatePopups];
}
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_nextDelete) return NO;
  if (now >= _nextDelete) { [self simDelete]; _nextDelete = now + 0.1; }
  return YES;
}
- (void)simStop { _nextDelete = 0; }
- (void)simDelete { [_client deleteBackward]; }
- (void)touchesMoved:(NSSet *)ts withEvent:(UIEvent *)e {
  for (UITouch *t in ts) {
    _UIKBKey *was = [_touches objectForKey:t], *k = [self simKeyAt:[t locationInView:self]];
    // Sliding reaches other keys that type, as on Apple's.
    if (!was || k == was || was.kind != KeyText || k.kind != KeyText) continue;
    was.down = NO; k.down = YES;
    [_touches setObject:k forKey:t];
  }
  [self simUpdatePopups];
}
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e { for (UITouch *t in ts) [self simLift:t]; }
- (void)touchesCancelled:(NSSet *)ts withEvent:(UIEvent *)e {
  for (UITouch *t in ts) { [_touches objectForKey:t].down = NO; [_touches removeObjectForKey:t]; }
  [self simUpdatePopups];
  [self simStop];
}
- (void)simLift:(UITouch *)t {
  _UIKBKey *k = [_touches objectForKey:t];
  if (!k) return;
  k.down = NO;
  [_touches removeObjectForKey:t];
  [self simUpdatePopups];
  id<UIKeyInput> c = _client;
  switch (k.kind) {
    case KeyText: [self simType:k.insert at:t.timestamp]; break;
    case KeyReturn:
      if ([(id)c respondsToSelector:@selector(simKey:)]) [(id)c simKey:@"return"]; else [c insertText:@"\n"];
      if (_page != PageLetters && _type != UIKeyboardTypeNumbersAndPunctuation) _page = PageLetters;
      break;
    case KeyPage: _page = k.page; break;
    case KeyDelete: [self simStop]; break;
    case KeyHide: [(UIResponder *)c resignFirstResponder]; return;
    case KeyLock: _shift = _shift == 2 ? 0 : 2; _byHand = NO; break;
    case KeyTab: [self simType:@"\t" at:t.timestamp]; break;
    case KeyShift: case KeyPlain: break;
  }
  if (_client) [self simShow:_client];
}
- (void)simType:(NSString *)s at:(NSTimeInterval)now {
  id<UIKeyInput> c = _client;
  NSString *before = self.simBefore;
  BOOL space = [s isEqualToString:@" "];
  // Two quick spaces after a word end the sentence.
  if (space && now - _spaceTime < 0.7 && before.length > 1 && [before hasSuffix:@" "] && !Secure(c) && _page == PageLetters && _type == UIKeyboardTypeDefault &&
      [NSCharacterSet.alphanumericCharacterSet characterIsMember:[before characterAtIndex:before.length - 2]]) {
    [c deleteBackward];
    [c insertText:@". "];
    _spaceTime = 0;
  } else {
    [c insertText:s];
    _spaceTime = space ? now : 0;
  }
  if (_shift == 1) { _shift = 0; _byHand = NO; _context = nil; }
  // Back to the letters, as Apple's does after a space or an apostrophe.
  if ((space || [s isEqualToString:@"'"]) && _page != PageLetters && _type != UIKeyboardTypeNumbersAndPunctuation) _page = PageLetters;
}
@end

#pragma mark Suggestion bar

/// Predictive Text in the Settings app: SIM_PREDICTIVE_TEXT=0 turns it off, and the keyboard is lower then.
static BOOL Predicts(void) { static int on = -1; if (on < 0) { const char *e = getenv("SIM_PREDICTIVE_TEXT"); on = !e || atoi(e) != 0; } return on; }

@interface _UIKBSuggestions : UIView
@property(nonatomic) BOOL small;  // in the bar below
@property(nonatomic) BOOL passwords, empty;
@end
@implementation _UIKBSuggestions
- (void)setEmpty:(BOOL)e { if (e != _empty) { _empty = e; [self setNeedsDisplay]; } }
- (void)setPasswords:(BOOL)p { if (p != _passwords) { _passwords = p; [self setNeedsDisplay]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self setNeedsDisplay]; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  CGFloat w = self.bounds.size.width, top = Glass() ? 14 : 13, high = Glass() ? 23.67 : 24.67;
  if (Glass()) [[UIColor colorWithWhite:dark alpha:dark ? 0.076 : 0.066] setFill];
  else [(dark ? GREY(70) : [UIColor colorWithRed:188 / 255.0 green:191 / 255.0 blue:195 / 255.0 alpha:1]) setFill];
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextSaveGState(c);
  if (SIMIsPad()) {
    if (!_small) {
      if (!Glass()) {
      NSArray *names = @[ @"arrow.uturn.backward", @"arrow.uturn.forward", @"doc.on.clipboard" ];
      for (NSUInteger n = 0; n < names.count; n++) {
        UIImage *i = [[UIImage systemImageNamed:names[n]] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:20]];
        // The app's own undo is not known here.
        UIColor *ink = n == 2 ? UIColor.labelColor : [UIColor.labelColor colorWithAlphaComponent:0.44];
        [[i imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(35 + 45 * n - i.size.width / 2, (self.bounds.size.height - i.size.height) / 2, i.size.width, i.size.height)];
      }
      }
      w -= 2 * Pad()->side; top = Glass() ? 16 : 11; high = Glass() ? 29 : 34.5;
      CGContextTranslateCTM(c, Pad()->side, 0);
      if (!Glass()) [[UIColor colorWithRed:188 / 255.0 green:191 / 255.0 blue:195 / 255.0 alpha:dark ? 0.2 : 1] setFill];
    } else top = (self.bounds.size.height - high) / 2;
  }
  if (_empty) {} else if (!_passwords) for (int i = 1; i < 3; i++) UIRectFill(CGRectMake(Glass() ? w * i / 3 - 1 : round(w * i / 3), top, 1, high));
  else for (int i = 0; i < 2; i++) UIRectFill(CGRectMake(i ? w - 31 : 30, top, 1, high));
  if (!_passwords) { CGContextRestoreGState(c); return; }
  UIColor *ink = Glass() ? (dark ? GREY(162) : GREY(74)) : dark ? UIColor.whiteColor : UIColor.blackColor;
  UIImage *key = [[UIImage systemImageNamed:@"key.fill"] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:Glass() ? 21 : 16]];
  NSDictionary *a = @{NSFontAttributeName : [UIFont systemFontOfSize:Glass() ? 17 : 16], NSForegroundColorAttributeName : ink};
  CGSize t = [@"Passwords" sizeWithAttributes:a];
  CGFloat all = key.size.width + 6 + t.width, x = (w - all) / 2, mid = SIMIsPad() ? self.bounds.size.height / 2 : 25;
  CGContextRef g = UIGraphicsGetCurrentContext();
  CGContextSaveGState(g);
  CGContextTranslateCTM(g, x + key.size.width / 2, mid);
  if (Glass()) CGContextRotateCTM(g, -M_PI_4);
  [[key imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(-key.size.width / 2, -key.size.height / 2, key.size.width, key.size.height)];
  CGContextRestoreGState(g);
  [@"Passwords" drawAtPoint:CGPointMake(x + key.size.width + 6, mid - t.height / 2) withAttributes:a];
  CGContextRestoreGState(c);
}
@end

// What an iPad shows while someone types on a keyboard of their own. Measured on iOS 18.0.
@interface _UIKBTypingBar : UIView
@property(nonatomic, readonly) _UIKBSuggestions *words;
@end
@implementation _UIKBTypingBar 
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.layer.cornerRadius = 11;
    self.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? GREY(45) : [UIColor colorWithRed:245 / 255.0 green:245 / 255.0 blue:247 / 255.0 alpha:1]; }];
    self.layer.shadowOpacity = 0.15; self.layer.shadowRadius = 12; self.layer.shadowOffset = CGSizeMake(0, 2);
    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:11].CGPath;
    _words = [[_UIKBSuggestions alloc] initWithFrame:CGRectMake(60.5, 3.5, 375, 42.5)];
    _words.small = YES; _words.layer.cornerRadius = 10; _words.clipsToBounds = YES;
    _words.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? GREY(59) : [UIColor colorWithRed:228 / 255.0 green:228 / 255.0 blue:230 / 255.0 alpha:1]; }];
    [self addSubview:_words];
    // Its menu would show the keyboard, which is the simulator's choice here.
    for (int i = 0; i < 2; i++) {
      UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
      [b setImage:[[UIImage systemImageNamed:i ? @"mic" : @"keyboard"] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:20]] forState:UIControlStateNormal];
      b.tintColor = UIColor.labelColor;
      b.frame = CGRectMake(i ? 445.5 : 14.5, 1.5, 36, 47);
      b.accessibilityLabel = i ? @"Dictation" : @"Keyboard"; b.accessibilityIdentifier = i ? @"assistantDictation" : @"Keyboard";
      [self addSubview:b];
    }
  }
  return self;
}
@end

#pragma mark Window

@interface UITextEffectsWindow : UIWindow
@end
@interface _UIKBHost : UIView { @public UIView *_accessory, *_input, *_back; _UIKBSuggestions *_bar; _UIKBKeyboard *_keyboard; _UIKBTypingBar *_typing; }
@end
@implementation _UIKBHost
- (BOOL)simPlacesSubviews { return YES; }
@end
@implementation UITextEffectsWindow
// One that is sliding away takes no more touches.
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = SIMKeyboardHeight() > 0 ? [super hitTest:p withEvent:e] : nil; return v == self ? nil : v; }
@end

static UITextEffectsWindow *gWindow;
static _UIKBHost *gHost;
static CGFloat gHeight;       // what is shown now, from the bottom of the screen
static BOOL gHardware, gAsked;
static NSUInteger gChange;    // the newest showing or hiding
static NSHashTable *gFollowers;

UIWindow *SIMKeyboardWindow(void) { return gWindow; }
CGFloat SIMKeyboardHeight(void) { return gHeight; }
CGFloat SIMKeyboardOverlap(UIView *v) {
  if (gHeight <= 0 || !v.window || v.window == gWindow) return 0;
  CGRect f = [v convertRect:v.bounds toView:nil];
  return MAX(0, MIN(f.size.height, CGRectGetMaxY(f) - (SIMWindowBounds().size.height - gHeight)));
}
void SIMFollowKeyboard(id view) {
  if (!gFollowers) gFollowers = [NSHashTable weakObjectsHashTable];
  [gFollowers addObject:view];
}
static BOOL Hardware(void) {
  if (!gAsked) { gAsked = YES; const char *e = getenv("SIM_HARDWARE_KEYBOARD"); if (e && atoi(e)) gHardware = YES; }
  return gHardware;
}
BOOL SIMHardwareKeyboard(void) { return Hardware(); }
void SIMHostSetHardwareKeyboard(BOOL on) { gAsked = YES; gHardware = on; }
void SIMToggleKeyboard(void) { SIMHostSetHardwareKeyboard(!Hardware()); }

static void Post(NSNotificationName n, CGRect from, CGRect to, NSTimeInterval d) {
  [NSNotificationCenter.defaultCenter postNotificationName:n object:nil userInfo:@{
    UIKeyboardFrameBeginUserInfoKey : [NSValue valueWithCGRect:from], UIKeyboardFrameEndUserInfoKey : [NSValue valueWithCGRect:to],
    UIKeyboardCenterBeginUserInfoKey : [NSValue valueWithCGPoint:CGPointMake(CGRectGetMidX(from), CGRectGetMidY(from))], UIKeyboardCenterEndUserInfoKey : [NSValue valueWithCGPoint:CGPointMake(CGRectGetMidX(to), CGRectGetMidY(to))],
    UIKeyboardBoundsUserInfoKey : [NSValue valueWithCGRect:(CGRect){CGPointZero, to.size}],
    UIKeyboardAnimationDurationUserInfoKey : @(d), UIKeyboardAnimationCurveUserInfoKey : @7, UIKeyboardIsLocalUserInfoKey : @YES }];
}
static CGFloat HeightOf(UIView *v, CGFloat fallback) {
  if (v.bounds.size.height > 0) return v.bounds.size.height;
  CGFloat h = v.intrinsicContentSize.height;
  if (h <= 0) h = [v systemLayoutSizeFittingSize:CGSizeMake(SIMWindowBounds().size.width, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
  return h > 0 ? h : fallback;
}
// The height that the constraints inside a bar ask for. It is asked every frame, so it is worked out only when something changed.
static CGFloat FittingHeight(UIView *v) {
  static __weak UIView *last; static __weak UIView *lastWindow; static NSUInteger changes; static CGFloat width, height;
  CGFloat w = UIScreen.mainScreen.bounds.size.width;
  if (last == v && lastWindow == v.window && changes == v.simLayoutChanges && width == w) return height;
  height = [v systemLayoutSizeFittingSize:CGSizeMake(w, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
  last = v; lastWindow = v.window; width = w; changes = v.simLayoutChanges;
  return height;
}
// A bar with a flexible height, or one laid out by constraints, is as high as its contents want at any time. Others keep their frame.
static CGFloat HeightOfBar(UIView *v) {
  if (v.autoresizingMask & UIViewAutoresizingFlexibleHeight || !v.translatesAutoresizingMaskIntoConstraints) {
    // The bar's own size can be too small, as when it was worked out before the views inside had one.
    CGFloat h = v.intrinsicContentSize.height;
    if (v.constraints.count) h = MAX(h, FittingHeight(v));
    if (h > 0) return h;
  }
  // Apps follow the keyboard with an empty bar, which takes no room.
  return HeightOf(v, v.autoresizingMask & UIViewAutoresizingFlexibleHeight ? 44 : 0);
}
static void Swap(UIView *__strong *slot, UIView *v) {
  if (*slot == v && (!v || v.superview == gHost)) return;
  if ((*slot).superview == gHost) [*slot removeFromSuperview];
  *slot = v;
  if (!v) return;
  [gHost addSubview:v];
  if (v.translatesAutoresizingMaskIntoConstraints || slot != &gHost->_accessory) return;
  // A bar that leaves its place to constraints is as wide as the keyboard. Its height is its own.
  NSLayoutConstraint *end = [v.trailingAnchor constraintEqualToAnchor:gHost.trailingAnchor];
  end.priority = 999;
  [NSLayoutConstraint activateConstraints:@[[v.topAnchor constraintEqualToAnchor:gHost.topAnchor], [v.leadingAnchor constraintEqualToAnchor:gHost.leadingAnchor], end]];
}

void SIMReloadKeyboard(void) {
  if (!gHost) return;  // It comes with the next frame
  [gHost->_keyboard simForget];
  SIMUpdateKeyboard();
}

static void Follow(void) {
  for (id v in gFollowers.allObjects) {
    if ([v respondsToSelector:@selector(simKeyboardChanged)]) [v simKeyboardChanged];
    else { [v simMarkLayoutDirty]; [v setNeedsLayout]; UIView *top = [v window] ?: v; [top layoutIfNeeded]; }
  }
}
// Whose bar is shown. A text view inside the bar has the focus in between; the page gets it back afterwards, so the bar stays.
static __weak UIResponder *gBarOwner;
static BOOL InBar(UIResponder *r) { return gBarOwner && gHost->_accessory && [r isKindOfClass:[UIView class]] && [(UIView *)r isDescendantOfView:gHost->_accessory]; }
void SIMDropBarOf(UIResponder *owner) {
  if (!gHost || gBarOwner != owner) return;
  UIResponder *r = UIApplication.sharedApplication.simFirstResponder;
  BOOL inside = InBar(r);
  gBarOwner = nil;
  if (inside) [r resignFirstResponder];
}
// Called every frame: the first responder may have changed, or its text.
void SIMUpdateKeyboard(void) {
  UIResponder *r = UIApplication.sharedApplication.simFirstResponder;
  static BOOL typedInBar;
  if (!r && typedInBar && gBarOwner.canBecomeFirstResponder) { [gBarOwner becomeFirstResponder]; r = UIApplication.sharedApplication.simFirstResponder; }
  typedInBar = r && gHost && InBar(r);
  UIWindow *aside = UIApplication.sharedApplication.simSetAside;
  if (aside && [r isKindOfClass:[UIView class]] && ((UIView *)r).window == aside) r = nil;
  if (!r && !gHeight) return;
  static UIInputViewController *shown;
  UIInputViewController *keysOwner = r.inputView ? nil : r.inputViewController;
  if (keysOwner != shown) {
    UIInputViewController *old = shown;
    shown = keysOwner;
    if (old) { [old beginAppearanceTransition:NO animated:YES]; [old endAppearanceTransition]; }
    if (keysOwner) { (void)keysOwner.view; [keysOwner beginAppearanceTransition:YES animated:YES]; [keysOwner endAppearanceTransition]; }
  }
  UIView *input = r.inputView ?: keysOwner.view, *accessory = nil;
  for (UIResponder *n = r; n && !accessory; n = n.nextResponder) if ((accessory = n.inputAccessoryView ?: n.inputAccessoryViewController.view)) gBarOwner = n;
  if (!accessory && typedInBar) accessory = gHost->_accessory;
  BOOL types = [r conformsToProtocol:@protocol(UIKeyInput)] && (![r respondsToSelector:@selector(simWantsKeyboard)] || [(id)r simWantsKeyboard]);
  if ([r respondsToSelector:@selector(simWantsKeyboard)] && !types) input = nil;
  BOOL keys = types && !input && !Hardware(), typing = types && !input && !keys && SIMIsPad() && !Glass();
  CGSize screen = SIMWindowBounds().size;
  CGFloat safe = SIMScreenSafeArea().bottom, below = safe > 0 ? kBelow : 0;
  if (!gWindow && (keys || typing || input || accessory)) {
    gWindow = [[UITextEffectsWindow alloc] initWithFrame:SIMWindowBounds()];
    gWindow.windowLevel = 10000;
    gHost = [_UIKBHost new];
    gHost->_back = Glass() ? [[SIMGlassView alloc] initWithKind:SR_GLASS_KEYBOARD] : [UIView new];
    [gHost addSubview:gHost->_back];
    [gWindow addSubview:gHost];
  }
  if (!gWindow) return;
  if (gWindow.windowScene != UIApplication.sharedApplication.keyWindow.windowScene) gWindow.windowScene = UIApplication.sharedApplication.keyWindow.windowScene;
  UIKeyboardAppearance look = keys ? TRAIT(r, keyboardAppearance) : 0;
  UIUserInterfaceStyle style = look == UIKeyboardAppearanceDark ? UIUserInterfaceStyleDark : look == UIKeyboardAppearanceLight ? UIUserInterfaceStyleLight
    // Without a wish, the keys look like the field, which may be in a part of the app with a look of its own.
    : keys && [r isKindOfClass:[UIView class]] ? ((UIView *)r).traitCollection.userInterfaceStyle : UIUserInterfaceStyleUnspecified;

  CGFloat accessoryHeight = accessory ? HeightOfBar(accessory) : 0, inputHeight = 0;
  // Apps hide the keyboard but keep the caret with an empty view: only a view that may stretch gets the usual height.
  if (input) inputHeight = HeightOf(input, input.autoresizingMask & UIViewAutoresizingFlexibleHeight ? kKeysHeight : 0);
  const BOOL empty = input && inputHeight <= 0;
  UIKeyboardType type = keys ? TRAIT(r, keyboardType) : 0;
  BOOL secure = (keys || typing) && Secure(r), passwords = secure || (!SIMIsPad() && type == UIKeyboardTypeEmailAddress);
  // On glass the rounded corners need some room above the keys where there are no suggestions.
  CGFloat room = keys && Glass() ? (IsPad(type) ? 18 : 17) : 0;
  BOOL bar = keys && !IsPad(type) && (SIMIsPad() || passwords || (Predicts() && TRAIT(r, autocorrectionType) != UITextAutocorrectionTypeNo));
  CGFloat height = accessoryHeight + (empty ? (accessory ? safe : 0) : input ? inputHeight + safe : keys ? kKeysHeight + below + (bar ? kSuggestions : room) : typing ? 69 : accessory ? safe : 0);
  if (height > 0) [UIView performWithoutAnimation:^{
    if (gHeight <= 0) gHost.frame = CGRectMake(0, screen.height, screen.width, height);
    else if (gHost.frame.size.height != height) gHost.frame = CGRectMake(0, screen.height - gHeight, screen.width, MAX(height, gHeight));
    if (gWindow.overrideUserInterfaceStyle != style) gWindow.overrideUserInterfaceStyle = style;
    gHost->_back.frame = CGRectMake(0, accessoryHeight, screen.width, MAX(height, gHeight) - accessoryHeight);
    if (Glass()) {
      SIMGlassView *glass = (SIMGlassView *)gHost->_back;
      glass.radius = 28; glass.bottomRadius = safe <= 0 ? 0.01 : SIMIsPad() ? 28 : 62.5;
      glass.hidden = !keys && (!input || empty);
    } else gHost->_back.backgroundColor = !keys && (!input || empty) ? UIColor.clearColor : SIMKeyboardColor();
    if (keys && !gHost->_keyboard) { gHost->_keyboard = [_UIKBKeyboard new]; gHost->_bar = [_UIKBSuggestions new]; [gHost addSubview:gHost->_bar]; [gHost addSubview:gHost->_keyboard]; }
    Swap(&gHost->_accessory, accessory);
    Swap(&gHost->_input, input);
    accessory.frame = CGRectMake(0, 0, screen.width, accessoryHeight);
    input.frame = CGRectMake(0, accessoryHeight, screen.width, inputHeight);
    if (typing && !gHost->_typing) { gHost->_typing = [[_UIKBTypingBar alloc] initWithFrame:CGRectMake(0, 0, 496, 49.5)]; [gHost addSubview:gHost->_typing]; }
    gHost->_typing.hidden = !typing;
    gHost->_typing.words.passwords = passwords;
    gHost->_typing.frame = CGRectMake((screen.width - 496) / 2, accessoryHeight - 4, 496, 49.5);
    gHost->_keyboard.hidden = !keys; gHost->_bar.hidden = !bar;
    gHost->_bar.passwords = passwords;
    gHost->_bar.empty = SIMIsPad() && Digits(type) && !secure;
    gHost->_bar.backgroundColor = UIColor.clearColor;
    gHost->_bar.frame = CGRectMake(0, accessoryHeight, screen.width, kSuggestions);
    if (keys) {
      gHost->_keyboard.frame = CGRectMake(0, accessoryHeight + (bar ? kSuggestions : room), screen.width, kKeysHeight + below);
      [gHost->_keyboard simShow:(id<UIKeyInput>)r];
    }
  }];
  static CGSize was;
  BOOL turned = !CGSizeEqualToSize(screen, was);
  was = screen;
  if (turned && gHeight > 0 && height > 0) {
    // After the device has turned, the keyboard is just there again.
    CGRect from = gHost.frame, to = CGRectMake(0, screen.height - height, screen.width, height);
    gHeight = height;
    ++gChange;
    Post(UIKeyboardWillChangeFrameNotification, from, to, 0);
    Post(UIKeyboardWillShowNotification, from, to, 0);
    [UIView performWithoutAnimation:^{
      [gHost.layer removeAllAnimations];
      gHost.frame = to;
      gHost->_back.frame = CGRectMake(0, accessoryHeight, screen.width, height - accessoryHeight);
      Follow();
    }];
    Post(UIKeyboardDidShowNotification, from, to, 0);
    Post(UIKeyboardDidChangeFrameNotification, from, to, 0);
    return;
  }
  if (height == gHeight) return;

  CGFloat old = gHeight;
  CGRect from = CGRectMake(0, screen.height - old, screen.width, old > 0 ? old : height), to = CGRectMake(0, screen.height - height, screen.width, height > 0 ? height : old);
  NSUInteger change = ++gChange;
  gWindow.hidden = NO;
  gHeight = height;
  NSTimeInterval d = 0.25;
  Post(UIKeyboardWillChangeFrameNotification, from, to, d);
  Post(height > 0 ? UIKeyboardWillShowNotification : UIKeyboardWillHideNotification, from, to, d);
  SIMAnimationState *s = [SIMAnimationState new];
  s.spring = YES; s.stiffness = 333; s.damping = 36.5;  // Fitted to a recording of iOS 18.0
  [UIView simAnimate:s duration:0.5 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
    gHost.frame = to;
    Follow();
  } completion:^(BOOL f) {
    if (change != gChange) return;
    if (height <= 0) { gWindow.hidden = YES; Swap(&gHost->_accessory, nil); Swap(&gHost->_input, nil); }
    Post(height > 0 ? UIKeyboardDidShowNotification : UIKeyboardDidHideNotification, from, to, d);
    Post(UIKeyboardDidChangeFrameNotification, from, to, d);
  }];
}
