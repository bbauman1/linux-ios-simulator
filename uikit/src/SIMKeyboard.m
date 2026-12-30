// The on-screen keyboard. It lives in its own window and follows the first responder, which it looks at once per frame.
#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"
UIColor *SIMKeyboardColor(void) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
      return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:43 / 255.0 alpha:1] : [UIColor colorWithRed:209 / 255.0 green:212 / 255.0 blue:217 / 255.0 alpha:1]; }];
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
static BOOL Low(void) { CGSize s = UIScreen.mainScreen.bounds.size; return !SIMIsPad() && s.width > s.height; }
static const CGFloat kSquash = 0.7;
#define kKeysFull (Glass() ? 216.0 : 233.0)
#define kKeysHeight (Low() ? 163.0 : kKeysFull)
#define kBelow (Low() ? 8.0 : Glass() ? 68.0 : 58.0)
#define kSuggestions (Low() ? 38.0 : Glass() ? 44.0 : 45.0)
// On glass, measured on iOS 27.2: a key is 2 points from the left of its area and 4 from the right, and the rows begin here.
static const CGFloat kEdge = 14 / 3.0, kKeyCorner = 8;

typedef NS_ENUM(int, KeyKind) { KeyText, KeyShift, KeyDelete, KeyPage, KeyReturn, KeyPlain };  // plain: emoji and dictation, which do nothing
typedef NS_ENUM(int, Page) { PageLetters, PageNumbers, PageSymbols, PagePhone };

@interface _UIKBKey : UIView
@property(nonatomic) KeyKind kind;
@property(nonatomic, copy) NSString *title, *insert, *detail, *symbol;
@property(nonatomic) CGRect face;  // empty when only the symbol shows
@property(nonatomic) CGFloat baseline, size;  // the baseline is below the face's top
@property(nonatomic) UIFontWeight weight;
@property(nonatomic) BOOL function, down, lit, blue, off, pale;
@property(nonatomic) Page page;
@end
@implementation _UIKBKey
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setDown:(BOOL)d { if (d != _down) { _down = d; [self setNeedsDisplay]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark, glass = Glass();
  UIColor *ink = dark ? UIColor.whiteColor : UIColor.blackColor;
#define GREY(v) [UIColor colorWithWhite:(v) / 255.0 alpha:1]
  UIColor *letter = dark ? GREY(107) : UIColor.whiteColor, *other = dark ? GREY(70) : [UIColor colorWithRed:171 / 255.0 green:177 / 255.0 blue:186 / 255.0 alpha:1];
  UIColor *fill = _function != _down ? other : letter;
  if (_lit) { fill = dark ? GREY(213) : UIColor.whiteColor; ink = UIColor.blackColor; }
  if (_blue && !_down) { fill = _off ? other : [UIColor colorWithRed:0 green:122 / 255.0 blue:1 alpha:1]; ink = UIColor.whiteColor; }
  if (_pale) ink = [UIColor colorWithRed:80 / 255.0 green:85 / 255.0 blue:92 / 255.0 alpha:1];
  if (_off) ink = [ink colorWithAlphaComponent:0.35];
  if (glass) {
    // The plates under the keys are one view, see _plates. How a pressed key looks is a guess, no capture shows one.
    ink = dark || (_blue && !_off) ? UIColor.whiteColor : UIColor.blackColor;
    fill = _down ? [UIColor colorWithWhite:dark alpha:dark ? 0.2 : 0.12] : nil;
    if (_blue) fill = [UIColor colorWithRed:0 green:122 / 255.0 blue:1 alpha:_down ? 0.7 : 1];
    if (_off) { ink = [ink colorWithAlphaComponent:0.1]; fill = [UIColor colorWithWhite:dark alpha:dark ? 0.4 : 0.153]; }
    if (fill && !CGRectIsEmpty(_face)) { [fill setFill]; [[UIBezierPath bezierPathWithRoundedRect:_face cornerRadius:kKeyCorner] fill]; }
  } else if (!CGRectIsEmpty(_face)) {
    [[UIColor colorWithWhite:0 alpha:0.35] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(_face, 0, 1) cornerRadius:5] fill];
    [fill setFill];
    [[UIBezierPath bezierPathWithRoundedRect:_face cornerRadius:5] fill];
  }
  CGRect f = CGRectIsEmpty(_face) ? self.bounds : _face;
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

// The larger letter over a key that is held. Its size is from memory of iOS: no capture shows one.
@interface _UIKBKeyPopup : UIView
@property(nonatomic, strong) _UIKBKey *key;
@end
@implementation _UIKBKeyPopup { CGRect _face; }
- (BOOL)isAccessibilityElement { return NO; }
- (void)simOver:(_UIKBKey *)k width:(CGFloat)w {
  _key = k;
  CGRect f = CGRectOffset(k.face, k.frame.origin.x, k.frame.origin.y);
  CGFloat side = 13, x = MAX(2, MIN(f.origin.x - side, w - 2 - f.size.width - 2 * side));
  self.frame = CGRectMake(x - 4, f.origin.y - 62, f.size.width + 2 * side + 8, f.size.height + 70);
  _face = CGRectOffset(f, -self.frame.origin.x, -self.frame.origin.y);
  self.backgroundColor = UIColor.clearColor; self.opaque = NO; self.userInteractionEnabled = NO;
  [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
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
static BOOL IsPad(UIKeyboardType t) { return t == UIKeyboardTypeNumberPad || t == UIKeyboardTypePhonePad || t == UIKeyboardTypeDecimalPad || t == UIKeyboardTypeASCIICapableNumberPad; }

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
    _page = _type == UIKeyboardTypeNumbersAndPunctuation ? PageNumbers : PageLetters;
    [self simStop];
  }
  NSString *before = self.simBefore;
  if (![before isEqualToString:_context]) {
    _context = [before copy];
    UITextAutocapitalizationType cap = Trait(client, @selector(autocapitalizationType)) ? client.autocapitalizationType : UITextAutocapitalizationTypeSentences;
    if (_shift != 2) _shift = !Secure(client) && [SIMCapitalizeTyped(@"a", before, cap) isEqualToString:@"A"];
  }
  BOOL off = Trait(client, @selector(enablesReturnKeyAutomatically)) && client.enablesReturnKeyAutomatically && !client.hasText;
  NSString *look = [NSString stringWithFormat:@"%g %d %d %d %d %d %d", self.bounds.size.width, (int)_type, (int)_page, _shift, (int)TRAIT(client, returnKeyType), off, Secure(client)];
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
- (void)simBuild:(BOOL)off {
  BOOL glass = Glass();
  CGFloat w = self.bounds.size.width - 2 * self.simSide, p = glass ? (w - 7) / 10 : w / 10, side = glass ? 51 + 1 / 3.0 : 50.33, start = glass ? kEdge : 0, high = glass ? kRow : 46, end = glass ? w - 7 / 3.0 : w;
  NSMutableArray<_UIKBKey *> *all = [NSMutableArray new];
  _keys.frame = CGRectMake(0, 0, self.bounds.size.width, kKeysHeight);
  _plates.frame = _keys.frame;
  BOOL pad = IsPad(_type), secure = Secure(_client);
  if (pad) {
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
  if (!pad && !secure) {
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
  if (IsPad(_type) || Secure(_client)) [held removeAllObjects];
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
  if (_shift == 1) { _shift = 0; _context = nil; }
  // Back to the letters, as Apple's does after a space or an apostrophe.
  if ((space || [s isEqualToString:@"'"]) && _page != PageLetters && _type != UIKeyboardTypeNumbersAndPunctuation) _page = PageLetters;
}
@end

#pragma mark Suggestion bar

@interface _UIKBSuggestions : UIView
@property(nonatomic) BOOL passwords;
@end
@implementation _UIKBSuggestions
- (void)setPasswords:(BOOL)p { if (p != _passwords) { _passwords = p; [self setNeedsDisplay]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self setNeedsDisplay]; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (void)drawRect:(CGRect)r {
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  CGFloat w = self.bounds.size.width, top = Glass() ? 14 : 13, high = Glass() ? 23.67 : 24.67;
  if (Glass()) [[UIColor colorWithWhite:dark alpha:dark ? 0.076 : 0.066] setFill];
  else [(dark ? GREY(70) : [UIColor colorWithRed:188 / 255.0 green:191 / 255.0 blue:195 / 255.0 alpha:1]) setFill];
  if (!_passwords) for (int i = 1; i < 3; i++) UIRectFill(CGRectMake(Glass() ? w * i / 3 - 1 : round(w * i / 3), top, 1, high));
  else for (int i = 0; i < 2; i++) UIRectFill(CGRectMake(i ? w - 31 : 30, top, 1, high));
  if (!_passwords) return;
  UIColor *ink = Glass() ? (dark ? GREY(162) : GREY(74)) : dark ? UIColor.whiteColor : UIColor.blackColor;
  UIImage *key = [[UIImage systemImageNamed:@"key.fill"] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:Glass() ? 21 : 16]];
  NSDictionary *a = @{NSFontAttributeName : [UIFont systemFontOfSize:Glass() ? 17 : 16], NSForegroundColorAttributeName : ink};
  CGSize t = [@"Passwords" sizeWithAttributes:a];
  CGFloat all = key.size.width + 6 + t.width, x = (w - all) / 2, mid = 25;
  CGContextRef g = UIGraphicsGetCurrentContext();
  CGContextSaveGState(g);
  CGContextTranslateCTM(g, x + key.size.width / 2, mid);
  if (Glass()) CGContextRotateCTM(g, -M_PI_4);
  [[key imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(-key.size.width / 2, -key.size.height / 2, key.size.width, key.size.height)];
  CGContextRestoreGState(g);
  [@"Passwords" drawAtPoint:CGPointMake(x + key.size.width + 6, mid - t.height / 2) withAttributes:a];
}
@end

#pragma mark Window

@interface UITextEffectsWindow : UIWindow
@end
@interface _UIKBHost : UIView { @public UIView *_accessory, *_input, *_back; _UIKBSuggestions *_bar; _UIKBKeyboard *_keyboard; }
@end
@implementation _UIKBHost
@end
@implementation UITextEffectsWindow
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self ? nil : v; }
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
  return MAX(0, MIN(f.size.height, CGRectGetMaxY(f) - (UIScreen.mainScreen.bounds.size.height - gHeight)));
}
void SIMFollowKeyboard(id view) {
  if (!gFollowers) gFollowers = [NSHashTable weakObjectsHashTable];
  [gFollowers addObject:view];
}
static BOOL Hardware(void) {
  if (!gAsked) { gAsked = YES; const char *e = getenv("SIM_HARDWARE_KEYBOARD"); if (e && atoi(e)) gHardware = YES; }
  return gHardware;
}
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
  if (h <= 0) h = [v systemLayoutSizeFittingSize:CGSizeMake(UIScreen.mainScreen.bounds.size.width, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
  return h > 0 ? h : fallback;
}
// The height that the constraints inside a bar ask for. It is asked every frame, so it is worked out only when something changed.
static CGFloat FittingHeight(UIView *v) {
  static __weak UIView *last, *lastWindow; static NSUInteger changes; static CGFloat width, height;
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
  return HeightOf(v, 44);
}
static void Swap(UIView *__strong *slot, UIView *v) {
  if (*slot == v && (!v || v.superview == gHost)) return;
  if ((*slot).superview == gHost) [*slot removeFromSuperview];
  *slot = v;
  if (v) [gHost addSubview:v];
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
  BOOL keys = types && !input && !Hardware();
  CGSize screen = UIScreen.mainScreen.bounds.size;
  CGFloat safe = SIMScreenSafeArea().bottom, below = safe > 0 ? kBelow : 0;
  if (!gWindow && (keys || input || accessory)) {
    gWindow = [[UITextEffectsWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    gWindow.windowLevel = 10000;
    gHost = [_UIKBHost new];
    gHost->_back = Glass() ? [[SIMGlassView alloc] initWithKind:SR_GLASS_KEYBOARD] : [UIView new];
    [gHost addSubview:gHost->_back];
    [gWindow addSubview:gHost];
  }
  if (!gWindow) return;
  if (gWindow.windowScene != UIApplication.sharedApplication.keyWindow.windowScene) gWindow.windowScene = UIApplication.sharedApplication.keyWindow.windowScene;
  UIKeyboardAppearance look = keys ? TRAIT(r, keyboardAppearance) : 0;
  UIUserInterfaceStyle style = look == UIKeyboardAppearanceDark ? UIUserInterfaceStyleDark : look == UIKeyboardAppearanceLight ? UIUserInterfaceStyleLight : UIUserInterfaceStyleUnspecified;

  CGFloat accessoryHeight = accessory ? HeightOfBar(accessory) : 0, inputHeight = 0;
  // Apps hide the keyboard but keep the caret with an empty view: only a view that may stretch gets the usual height.
  if (input) inputHeight = HeightOf(input, input.autoresizingMask & UIViewAutoresizingFlexibleHeight ? kKeysHeight : 0);
  const BOOL empty = input && inputHeight <= 0;
  UIKeyboardType type = keys ? TRAIT(r, keyboardType) : 0;
  BOOL secure = keys && Secure(r), passwords = secure || type == UIKeyboardTypeEmailAddress;
  // On glass the rounded corners need some room above the keys where there are no suggestions.
  CGFloat room = keys && Glass() ? (IsPad(type) ? 18 : 17) : 0;
  BOOL bar = keys && !IsPad(type) && (passwords || TRAIT(r, autocorrectionType) != UITextAutocorrectionTypeNo);
  CGFloat height = accessoryHeight + (empty ? (accessory ? safe : 0) : input ? inputHeight + safe : keys ? kKeysHeight + below + (bar ? kSuggestions : room) : accessory ? safe : 0);
  if (height > 0) [UIView performWithoutAnimation:^{
    if (gHeight <= 0) gHost.frame = CGRectMake(0, screen.height, screen.width, height);
    else if (gHost.frame.size.height != height) gHost.frame = CGRectMake(0, screen.height - gHeight, screen.width, MAX(height, gHeight));
    if (gWindow.overrideUserInterfaceStyle != style) gWindow.overrideUserInterfaceStyle = style;
    gHost->_back.frame = CGRectMake(0, accessoryHeight, screen.width, MAX(height, gHeight) - accessoryHeight);
    if (Glass()) {
      SIMGlassView *glass = (SIMGlassView *)gHost->_back;
      glass.radius = 28; glass.bottomRadius = safe > 0 ? 62.5 : 0.01;
      glass.hidden = !keys && (!input || empty);
    } else gHost->_back.backgroundColor = !keys && (!input || empty) ? UIColor.clearColor : SIMKeyboardColor();
    if (keys && !gHost->_keyboard) { gHost->_keyboard = [_UIKBKeyboard new]; gHost->_bar = [_UIKBSuggestions new]; [gHost addSubview:gHost->_bar]; [gHost addSubview:gHost->_keyboard]; }
    Swap(&gHost->_accessory, accessory);
    Swap(&gHost->_input, input);
    accessory.frame = CGRectMake(0, 0, screen.width, accessoryHeight);
    input.frame = CGRectMake(0, accessoryHeight, screen.width, inputHeight);
    gHost->_keyboard.hidden = !keys; gHost->_bar.hidden = !bar;
    gHost->_bar.passwords = passwords;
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
