#import "UIKitPrivate.h"

NSNotificationName const UITextFieldTextDidBeginEditingNotification = @"UITextFieldTextDidBeginEditingNotification";
NSNotificationName const UITextFieldTextDidEndEditingNotification = @"UITextFieldTextDidEndEditingNotification";
NSNotificationName const UITextFieldTextDidChangeNotification = @"UITextFieldTextDidChangeNotification";

#define CONTENT(n, v) UITextContentType const UITextContentType##n = @v;
CONTENT(Name, "name") CONTENT(NamePrefix, "name-prefix") CONTENT(GivenName, "given-name") CONTENT(MiddleName, "middle-name")
CONTENT(FamilyName, "family-name") CONTENT(NameSuffix, "name-suffix") CONTENT(Nickname, "nickname") CONTENT(JobTitle, "organization-title")
CONTENT(OrganizationName, "organization") CONTENT(Location, "location") CONTENT(FullStreetAddress, "street-address") CONTENT(StreetAddressLine1, "address-line1")
CONTENT(StreetAddressLine2, "address-line2") CONTENT(AddressCity, "address-level2") CONTENT(AddressState, "address-level1") CONTENT(AddressCityAndState, "address-level1+2")
CONTENT(Sublocality, "address-level3") CONTENT(CountryName, "country-name") CONTENT(PostalCode, "postal-code") CONTENT(TelephoneNumber, "tel")
CONTENT(EmailAddress, "email") CONTENT(URL, "url") CONTENT(CreditCardNumber, "cc-number") CONTENT(CreditCardName, "cc-name")
CONTENT(CreditCardGivenName, "cc-given-name") CONTENT(CreditCardMiddleName, "cc-middle-name") CONTENT(CreditCardFamilyName, "cc-family-name") CONTENT(CreditCardSecurityCode, "cc-csc")
CONTENT(CreditCardExpiration, "cc-exp") CONTENT(CreditCardExpirationMonth, "cc-exp-month") CONTENT(CreditCardExpirationYear, "cc-exp-year") CONTENT(CreditCardType, "cc-type")
CONTENT(Username, "username") CONTENT(Password, "password") CONTENT(NewPassword, "new-password") CONTENT(OneTimeCode, "one-time-code")
CONTENT(DateTime, "DateTime") CONTENT(FlightNumber, "FlightNumber") CONTENT(ShipmentTrackingNumber, "ShipmentTrackingNumber") CONTENT(Birthdate, "bday")
CONTENT(BirthdateDay, "bday-day") CONTENT(BirthdateMonth, "bday-month") CONTENT(BirthdateYear, "bday-year") CONTENT(CellularEID, "CellularEID")
CONTENT(CellularIMEI, "CellularIMEI")

@implementation UITextPosition
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UITextPosition class]] && ((UITextPosition *)o)->_at == _at; }
- (NSUInteger)hash { return (NSUInteger)_at; }
@end
UITextPosition *SIMPosition(NSInteger i) { UITextPosition *p = [UITextPosition new]; p->_at = i; return p; }
@implementation UITextSelectionRect
- (CGRect)rect { return CGRectZero; }
- (NSWritingDirection)writingDirection { return NSWritingDirectionLeftToRight; }
- (BOOL)containsStart { return NO; }
- (BOOL)containsEnd { return NO; }
- (BOOL)isVertical { return NO; }
@end
@implementation SIMSelectionRect
@synthesize rect = _rect, containsStart = _containsStart, containsEnd = _containsEnd;
@end
NSArray *SIMSelectionRects(NSArray<NSValue *> *rects) {
  NSMutableArray *a = [NSMutableArray new];
  for (NSValue *v in rects) {
    SIMSelectionRect *s = [SIMSelectionRect new];
    s.rect = v.CGRectValue; s.containsStart = !a.count; s.containsEnd = a.count + 1 == rects.count;
    [a addObject:s];
  }
  return a;
}
@implementation UITextInputStringTokenizer { __weak UIResponder<UITextInput> *_input; }
- (instancetype)initWithTextInput:(UIResponder<UITextInput> *)i { if ((self = [super init])) _input = i; return self; }
static BOOL Back(UITextDirection d) { return d == UITextStorageDirectionBackward || d == UITextLayoutDirectionLeft || d == UITextLayoutDirectionUp; }
- (NSInteger)simAt:(UITextPosition *)p { return [_input offsetFromPosition:_input.beginningOfDocument toPosition:p]; }
- (UITextPosition *)simPosition:(NSInteger)i { return [_input positionFromPosition:_input.beginningOfDocument offset:i]; }
- (NSString *)simText { return [_input textInRange:[_input textRangeFromPosition:_input.beginningOfDocument toPosition:_input.endOfDocument]] ?: @""; }
// The units, in order. Words leave out the spaces and marks between them.
- (NSArray<NSValue *> *)simUnits:(UITextGranularity)g of:(NSString *)s {
  NSMutableArray *a = [NSMutableArray new];
  if (g == UITextGranularityDocument) return s.length ? @[ [NSValue valueWithRange:NSMakeRange(0, s.length)] ] : a;
  if (g == UITextGranularityWord) {
    NSCharacterSet *in = NSCharacterSet.alphanumericCharacterSet;
    for (NSUInteger i = 0; i < s.length;) {
      NSUInteger from = i;
      while (i < s.length && ([in characterIsMember:[s characterAtIndex:i]] || ([s characterAtIndex:i] & 0xF800) == 0xD800 || (i > from && i + 1 < s.length && ([s characterAtIndex:i] == '\'' || [s characterAtIndex:i] == 0x2019) && [in characterIsMember:[s characterAtIndex:i + 1]]))) i++;
      if (i > from) [a addObject:[NSValue valueWithRange:NSMakeRange(from, i - from)]]; else i++;
    }
    return a;
  }
  for (NSUInteger i = 0, from = 0; i < s.length;) {
    NSRange r = g == UITextGranularityCharacter ? [s rangeOfComposedCharacterSequenceAtIndex:i] : [s paragraphRangeForRange:NSMakeRange(i, 0)];
    if (g == UITextGranularitySentence) {
      NSUInteger j = i, end = NSMaxRange(r);
      while (j < end && !([@".!?" rangeOfString:[s substringWithRange:NSMakeRange(j, 1)]].length && (j + 1 == end || [NSCharacterSet.whitespaceAndNewlineCharacterSet characterIsMember:[s characterAtIndex:j + 1]]))) j++;
      if (j < end) j++;
      while (j < end && [NSCharacterSet.whitespaceAndNewlineCharacterSet characterIsMember:[s characterAtIndex:j]]) j++;
      r = NSMakeRange(from, j - from);
    }
    if (!r.length) break;
    [a addObject:[NSValue valueWithRange:r]];
    i = from = NSMaxRange(r);
  }
  return a;
}
- (UITextRange *)rangeEnclosingPosition:(UITextPosition *)p withGranularity:(UITextGranularity)g inDirection:(UITextDirection)d {
  NSUInteger at = (NSUInteger)[self simAt:p];
  for (NSValue *v in [self simUnits:g of:[self simText]]) {
    NSRange r = v.rangeValue;
    if (Back(d) ? at > r.location && at <= NSMaxRange(r) : at >= r.location && at < NSMaxRange(r)) return [_input textRangeFromPosition:[self simPosition:(NSInteger)r.location] toPosition:[self simPosition:(NSInteger)NSMaxRange(r)]];
  }
  return nil;
}
- (BOOL)isPosition:(UITextPosition *)p withinTextUnit:(UITextGranularity)g inDirection:(UITextDirection)d { return [self rangeEnclosingPosition:p withGranularity:g inDirection:d] != nil; }
// Forward finds ends, backward finds starts.
- (BOOL)isPosition:(UITextPosition *)p atBoundary:(UITextGranularity)g inDirection:(UITextDirection)d {
  NSUInteger at = (NSUInteger)[self simAt:p];
  for (NSValue *v in [self simUnits:g of:[self simText]]) if (at == (Back(d) ? v.rangeValue.location : NSMaxRange(v.rangeValue))) return YES;
  return NO;
}
- (UITextPosition *)positionFromPosition:(UITextPosition *)p toBoundary:(UITextGranularity)g inDirection:(UITextDirection)d {
  NSInteger at = [self simAt:p], found = -1;
  for (NSValue *v in [self simUnits:g of:[self simText]]) {
    NSInteger from = (NSInteger)v.rangeValue.location, to = (NSInteger)NSMaxRange(v.rangeValue);
    if (Back(d)) { if (from < at) found = from; } else if (to > at) { found = to; break; }
  }
  return found < 0 ? nil : [self simPosition:found];
}
@end
@implementation UITextRange
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEmpty { return _simRange.length == 0; }
- (UITextPosition *)start { return SIMPosition((NSInteger)_simRange.location); }
- (UITextPosition *)end { return SIMPosition((NSInteger)NSMaxRange(_simRange)); }
@end
UITextRange *SIMTextRange(NSRange r) { UITextRange *x = [UITextRange new]; x.simRange = r; return x; }

NSString *SIMCapitalizeTyped(NSString *typed, NSString *before, UITextAutocapitalizationType t) {
  if (!typed.length || t == UITextAutocapitalizationTypeNone) return typed;
  if (t == UITextAutocapitalizationTypeAllCharacters) return typed.uppercaseString;
  NSCharacterSet *space = NSCharacterSet.whitespaceAndNewlineCharacterSet;
  BOOL gap = !before.length || [space characterIsMember:[before characterAtIndex:before.length - 1]];
  if (gap && t == UITextAutocapitalizationTypeSentences) {
    NSString *b = [before stringByTrimmingCharactersInSet:space];
    unichar last = b.length ? [b characterAtIndex:b.length - 1] : 0;
    gap = !last || last == '.' || last == '!' || last == '?' || [before hasSuffix:@"\n"];
  }
  if (!gap) return typed;
  NSRange first = [typed rangeOfComposedCharacterSequenceAtIndex:0];
  return [[typed substringWithRange:first].uppercaseString stringByAppendingString:[typed substringFromIndex:NSMaxRange(first)]];
}

/// Draws the text. Apps find it by this name as the first subview, and put what screenshots must not show into it.
@interface _UITextLayoutCanvasView : UIView
@property(nonatomic, weak) UITextField *field;
@end
@interface UITextField ()
- (void)simDraw:(CGRect)r;
- (void)simPress:(CGPoint)p count:(NSUInteger)n;
@end
@implementation _UITextLayoutCanvasView
- (BOOL)simRedrawsOnResize { return YES; }
- (void)drawRect:(CGRect)r { [_field simDraw:self.bounds]; }
@end

@interface _UITextFieldClearButton : UIButton
@end
@implementation _UITextFieldClearButton
- (NSArray *)simAccessibilityChildren { return @[]; }
- (void)layoutSubviews { [super layoutSubviews]; self.subviews.firstObject.frame = self.bounds; }
@end
@implementation UITextField {
  UIView *_shade;
  NSMutableAttributedString *_shown;
  NSMutableDictionary *_attributes;
  NSRange _selection, _marked;
  NSDictionary *_typing;  // set by the app while editing
  SIMTextUndo *_undo;
  _UITextLayoutCanvasView *_editor;
  UIView *_caret;
  UIButton *_clear;
  CGFloat _scroll;  // how far the text has moved left to keep the caret in view
  BOOL _editing;
  UIImageView *_behind;
  SIMTextSelection *_marks;
  BOOL _leftward;  // typed from left to right in an app that goes from right to left
}
@synthesize markedTextStyle = _markedTextStyle, inputView = _inputView, inputAccessoryView = _inputAccessoryView;
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _shown = [NSMutableAttributedString new];
    _attributes = [@{NSFontAttributeName : [UIFont systemFontOfSize:17]} mutableCopy];
    _textAlignment = NSTextAlignmentNatural;
    _autocapitalizationType = UITextAutocapitalizationTypeSentences;
    _leftViewMode = _rightViewMode = UITextFieldViewModeNever;
    self.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    _editor = [_UITextLayoutCanvasView new];
    _editor.field = self;
    _editor.userInteractionEnabled = NO;
    _editor.clipsToBounds = YES;
    [self addSubview:_editor];
    _caret = [UIView new];
    _caret.userInteractionEnabled = NO;
    _caret.layer.cornerRadius = 1;
    _caret.hidden = YES;
    [self addSubview:_caret];
    _marks = [[SIMTextSelection alloc] initWithView:self];
  }
  return self;
}
- (void)simChanged { [_editor setNeedsDisplay]; [self setNeedsLayout]; [self invalidateIntrinsicContentSize]; }

#pragma mark Text
- (NSString *)text { return _shown.string; }
- (void)setText:(NSString *)t { [_undo forget]; _leftward = NO; [self simSetString:t ?: @"" selection:NSMakeRange(t.length, 0)]; }
- (void)simSetString:(NSString *)t selection:(NSRange)s {
  _shown = [[NSMutableAttributedString alloc] initWithString:t attributes:_attributes];
  _selection = s;
  [self simChanged];
}
- (NSAttributedString *)attributedText { return [_shown copy]; }
- (void)setAttributedText:(NSAttributedString *)a { [_undo forget]; _shown = [a mutableCopy] ?: [NSMutableAttributedString new]; _selection = NSMakeRange(_shown.length, 0); [self simChanged]; }
- (void)simAttribute:(NSString *)k value:(id)v {
  _attributes[k] = v;
  if (_shown.length) { if (v) [_shown addAttribute:k value:v range:NSMakeRange(0, _shown.length)]; else [_shown removeAttribute:k range:NSMakeRange(0, _shown.length)]; }
  [self simChanged];
}
- (UIFont *)font { return _attributes[NSFontAttributeName]; }
- (void)simTextSizeChanged { [super simTextSizeChanged]; if (_adjustsFontForContentSizeCategory && self.font.simForSize) self.font = [self.font simFontIn:self.traitCollection]; }
- (void)setFont:(UIFont *)f { [self simAttribute:NSFontAttributeName value:f ?: [UIFont systemFontOfSize:17]]; }
- (UIColor *)textColor { return _attributes[NSForegroundColorAttributeName] ?: UIColor.labelColor; }
- (void)setTextColor:(UIColor *)c { [self simAttribute:NSForegroundColorAttributeName value:c]; }
- (NSDictionary *)defaultTextAttributes { return [_attributes copy]; }
- (void)setDefaultTextAttributes:(NSDictionary *)d {
  _attributes = [d mutableCopy];
  if (!_attributes[NSFontAttributeName]) _attributes[NSFontAttributeName] = [UIFont systemFontOfSize:17];
  [self simSetString:self.text selection:_selection];
}
- (void)setTextAlignment:(NSTextAlignment)a { _textAlignment = a; [self simChanged]; }
- (void)setPlaceholder:(NSString *)p { _placeholder = [p copy]; _attributedPlaceholder = nil; [self simChanged]; }
- (void)setAttributedPlaceholder:(NSAttributedString *)a { _attributedPlaceholder = [a copy]; _placeholder = a.string; [self simChanged]; }
- (void)setSecureTextEntry:(BOOL)s { _secureTextEntry = s; [self simChanged]; }
- (void)setBorderStyle:(UITextBorderStyle)s {
  if (s == _borderStyle && !_simInAlert) return;  // IBAnimatable sets it in each layoutSubviews
  _borderStyle = s;
  [self simShowBackground];
  if (_simInAlert && SIMSystemVersion() >= 26) {  // a grey capsule
    self.layer.cornerRadius = 24;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 0;
    self.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.12];
    [self simChanged];
    return;
  }
  self.layer.cornerRadius = s == UITextBorderStyleRoundedRect ? (_simInAlert ? 7 : 5) : 0;
  self.layer.cornerCurve = _simInAlert ? kCACornerCurveContinuous : kCACornerCurveCircular;
  self.layer.borderWidth = s == UITextBorderStyleNone ? 0 : s == UITextBorderStyleRoundedRect ? 1 / UIScreen.mainScreen.scale : 1;
  [self simBorderColor];
  [self simChanged];
}
- (void)setBackground:(UIImage *)i { _background = i; [self simShowBackground]; }
- (void)setDisabledBackground:(UIImage *)i { _disabledBackground = i; [self simShowBackground]; }
- (void)simShowBackground {
  UIImage *i = _borderStyle == UITextBorderStyleRoundedRect ? nil : !self.enabled && _disabledBackground ? _disabledBackground : _background;
  if (i && !_behind) {
    _behind = [[UIImageView alloc] initWithFrame:self.bounds];
    _behind.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self insertSubview:_behind atIndex:0];
  }
  _behind.image = i;
  _behind.hidden = !i;
}
- (void)simBorderColor {
  if (_borderStyle == UITextBorderStyleNone) return;
  BOOL inAlert = _simInAlert;
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  self.layer.borderColor = (dark ? [UIColor colorWithWhite:1 alpha:_simInAlert ? 0.31 : 0.2] : [UIColor colorWithWhite:0 alpha:_simInAlert ? 0.26 : 0.2]).CGColor;
  if (_borderStyle == UITextBorderStyleRoundedRect && !self.backgroundColor)
    self.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? (inAlert ? [UIColor colorWithRed:28 / 255.0 green:28 / 255.0 blue:30 / 255.0 alpha:1] : UIColor.blackColor) : UIColor.whiteColor; }];  // also in a sheet
}
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simBorderColor]; [_editor setNeedsDisplay]; }
- (void)tintColorDidChange { [super tintColorDidChange]; _caret.backgroundColor = SIMCaretColor(self); }
- (void)setEnabled:(BOOL)e {
  [super setEnabled:e];
  [self simShowBackground];
  if (!e) [self resignFirstResponder];
  // Only a trace of gray shows that it is off (iOS 18).
  if (!e && !_shade && SIMSystemVersion() < 26) {
    _shade = [[UIView alloc] initWithFrame:self.bounds];
    _shade.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.02];
    _shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _shade.userInteractionEnabled = NO;
    [self insertSubview:_shade atIndex:0];
  }
  _shade.layer.cornerRadius = self.layer.cornerRadius;
  _shade.hidden = e || _borderStyle != UITextBorderStyleRoundedRect;
}

- (NSAttributedString *)simVisible {
  if (!_shown.length) {
    if (_attributedPlaceholder) {
      NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithString:_attributedPlaceholder.string attributes:@{NSFontAttributeName : self.font, NSForegroundColorAttributeName : self.simPlaceholderColor}];
      for (NSUInteger i = 0; i < a.length;) { NSRange r; NSDictionary *d = [_attributedPlaceholder attributesAtIndex:i effectiveRange:&r]; [a addAttributes:d range:r]; i = NSMaxRange(r); }
      return a;
    }
    return [[NSAttributedString alloc] initWithString:_placeholder ?: @"" attributes:@{NSFontAttributeName : self.font, NSForegroundColorAttributeName : self.simPlaceholderColor}];
  }
  NSMutableAttributedString *a = [_shown mutableCopy];
  if (_secureTextEntry) a = [[NSMutableAttributedString alloc] initWithString:[@"" stringByPaddingToLength:_shown.length withString:@"\u2022" startingAtIndex:0] attributes:_attributes];
  for (NSUInteger i = 0; i < a.length;) {
    NSRange r;
    if (![a attribute:NSForegroundColorAttributeName atIndex:i effectiveRange:&r]) [a addAttribute:NSForegroundColorAttributeName value:UIColor.labelColor range:r];
    i = MAX(i + 1, NSMaxRange(r));
  }
  return a;
}
- (UIView *)simEditor { return _editor; }
- (UIColor *)simPlaceholderColor { return UIColor.placeholderTextColor; }
- (UIColor *)simClearColor { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 1 : 0 alpha:0.2]; }]; }
- (SrTextLayout *)simLayoutText { return SIMCreateTextLayout([self simVisible], CGSizeZero, 1, NSTextAlignmentLeft, NSLineBreakByClipping); }

#pragma mark Layout
- (BOOL)simShows:(UITextFieldViewMode)m { return m == UITextFieldViewModeAlways || (m == UITextFieldViewModeWhileEditing && _editing) || (m == UITextFieldViewModeUnlessEditing && !_editing); }
- (BOOL)simShowsClear { return _shown.length && [self simShows:_clearButtonMode]; }
- (CGFloat)simInset { return _borderStyle == UITextBorderStyleRoundedRect ? (_simInAlert && SIMSystemVersion() >= 26 ? 15 : 7) : _borderStyle == UITextBorderStyleNone ? 0 : 2; }
- (CGRect)borderRectForBounds:(CGRect)b { return b; }
- (CGRect)textRectForBounds:(CGRect)b {
  CGFloat i = self.simInset, l = i, r = i;
  if (_leftView && [self simShows:_leftViewMode]) l = CGRectGetMaxX([self leftViewRectForBounds:b]) - b.origin.x + (i ? 4 : 0);
  if ([self simShowsClear]) r = CGRectGetMaxX(b) - CGRectGetMinX([self clearButtonRectForBounds:b]) + 4;
  else if (_rightView && [self simShows:_rightViewMode]) r = CGRectGetMaxX(b) - CGRectGetMinX([self rightViewRectForBounds:b]) + (i ? 4 : 0);
  return CGRectMake(b.origin.x + l, b.origin.y, MAX(0, b.size.width - l - r), b.size.height);
}
- (CGRect)editingRectForBounds:(CGRect)b { return [self textRectForBounds:b]; }
- (CGRect)placeholderRectForBounds:(CGRect)b { return _editing ? [self editingRectForBounds:b] : [self textRectForBounds:b]; }
- (CGRect)clearButtonRectForBounds:(CGRect)b { return CGRectMake(CGRectGetMaxX(b) - (_borderStyle == UITextBorderStyleRoundedRect ? 5.33 : self.simInset) - 19.67, b.origin.y + (b.size.height - 19) / 2 + 0.5, 19.67, 19); }
// A side view that was never given a size gets the one that its content or its constraints ask for, as since iOS 13.
static CGSize simSideSize(UIView *v) { CGSize s = v.bounds.size; return s.width > 0 || s.height > 0 || !v ? s : [v systemLayoutSizeFittingSize:UILayoutFittingCompressedSize]; }
- (CGRect)leftViewRectForBounds:(CGRect)b { CGSize s = simSideSize(_leftView); return CGRectMake(b.origin.x + self.simInset, b.origin.y + (b.size.height - s.height) / 2, s.width, s.height); }
- (CGRect)rightViewRectForBounds:(CGRect)b { CGSize s = simSideSize(_rightView); return CGRectMake(CGRectGetMaxX(b) - self.simInset - s.width, b.origin.y + (b.size.height - s.height) / 2, s.width, s.height); }
- (void)setLeftView:(UIView *)v { [_leftView removeFromSuperview]; _leftView = v; [self setNeedsLayout]; }
- (void)setRightView:(UIView *)v { [_rightView removeFromSuperview]; _rightView = v; [self setNeedsLayout]; }
- (void)setLeftViewMode:(UITextFieldViewMode)m { if (m == _leftViewMode) return; _leftViewMode = m; [self setNeedsLayout]; }
- (void)setRightViewMode:(UITextFieldViewMode)m { if (m == _rightViewMode) return; _rightViewMode = m; [self setNeedsLayout]; }
- (void)setClearButtonMode:(UITextFieldViewMode)m { if (m == _clearButtonMode) return; _clearButtonMode = m; [self setNeedsLayout]; }
- (CGSize)intrinsicContentSize {
  SrTextLayout *l = [self simLayoutText];
  CGFloat w = ceil(SIMTextWidth(l, _shown.string, 0, NO)), i = self.simInset;
  sr_release(l);
  // Measured on iOS 18.0 with 17 and 33 points: 22 and 41.33, and on an iPad 22 and 41.
  CGFloat scale = UIScreen.mainScreen.scale, h = floor((SIMCeilToPixel(self.font.lineHeight) + 5.0 / 3) * scale + 0.01) / scale;
  if (SIMSystemVersion() >= 26) h = MAX(22, ceil(self.font.lineHeight));  // on iOS 27.2: 22 and 40
  if (_borderStyle == UITextBorderStyleRoundedRect) h = MAX(34, h + 12);
  if (_borderStyle == UITextBorderStyleRoundedRect) w += 14;  // measured with a placeholder on iOS 18.0 and 27.2
  return CGSizeMake(w + 2 * i + (_leftView && [self simShows:_leftViewMode] ? _leftView.bounds.size.width : 0), h);
}
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
// The text keeps to the middle of the field.
- (BOOL)simBaseline:(CGFloat *)below last:(BOOL)last {
  UIFont *f = self.font;
  *below = (f.ascender + f.descender) / 2;
  return YES;
}
- (void)simPlace:(UIView *)v on:(BOOL)on at:(CGRect)f {
  if (!on || !v) { [v removeFromSuperview]; return; }
  if (v.superview != self) [self addSubview:v];
  v.frame = f;
}
- (void)layoutSubviews {
  [self simMirrored:^{ [self simPlaceUITextField]; }];
  [self simPlaceCaret];
  [_marks update];
}
- (void)simPlaceUITextField {
  [super layoutSubviews];
  CGRect b = self.bounds;
  [self simPlace:_leftView on:[self simShows:_leftViewMode] at:[self leftViewRectForBounds:b]];
  BOOL clear = [self simShowsClear];
  if (clear && !_clear) {
    _clear = [_UITextFieldClearButton buttonWithType:UIButtonTypeCustom];
    UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"xmark.circle.fill"]];
    i.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17];
    i.contentMode = UIViewContentModeCenter;
    [_clear addSubview:i];
    _clear.accessibilityLabel = @"Clear text";
    [_clear addTarget:self action:@selector(simClear) forControlEvents:UIControlEventTouchUpInside];
  }
  _clear.subviews.firstObject.tintColor = self.simClearColor;
  [self simPlace:_clear on:clear at:[self clearButtonRectForBounds:b]];
  [self simPlace:_rightView on:!clear && [self simShows:_rightViewMode] at:[self rightViewRectForBounds:b]];
  CGRect r = _editing ? [self editingRectForBounds:b] : _shown.length ? [self textRectForBounds:b] : [self placeholderRectForBounds:b];
  _editor.frame = r;
}
// Where the laid out line starts inside the editor.
- (NSTextAlignment)simAlign { return _textAlignment == NSTextAlignmentNatural && self.simRTL && !_leftward ? NSTextAlignmentRight : _textAlignment; }
// Typed with the English keyboard, text runs from left to right in any app. Digits and passwords stay where the app has them.
- (BOOL)simTypesLeftward { return !_secureTextEntry && !SIMKeyboardIsNumeric(_keyboardType) && ![self isKindOfClass:[UISearchTextField class]]; }
- (CGPoint)simOrigin:(SrTextLayout *)l in:(CGRect)r {
  SrSize s = sr_text_layout_size(l);
  CGFloat slack = r.size.width - s.width, k = UIScreen.mainScreen.scale, x = 0;
  if (slack > 0) x = self.simAlign == NSTextAlignmentCenter ? slack / 2 : self.simAlign == NSTextAlignmentRight ? slack : 0;
  return CGPointMake(x - (slack > 0 ? 0 : _scroll), round((r.size.height - s.height) / 2 * k) / k);
}
- (void)simPlaceCaret {
  BOOL on = _editing && _selection.length == 0;
  _caret.hidden = !on;
  _caret.backgroundColor = SIMCaretColor(self);
  SrTextLayout *l = [self simLayoutText];
  CGRect r = _editor.frame;
  double x = _shown.length ? sr_text_layout_caret(l, (int64_t)NSMaxRange(_selection)).origin.x : 0;
  CGFloat was = _scroll, over = SIMTextWidth(l, _shown.string, 0, NO) + 2 - r.size.width;
  if (!_editing || over <= 0) _scroll = 0;
  else _scroll = MAX(0, MIN(over, MAX(x + 2 - r.size.width, MIN(_scroll, x))));
  if (was != _scroll) [_editor setNeedsDisplay];
  CGPoint o = [self simOrigin:l in:r];
  sr_release(l);
  if (!_shown.length) o.x = self.simAlign == NSTextAlignmentCenter ? r.size.width / 2 : self.simAlign == NSTextAlignmentRight ? r.size.width - 2 : 0;
  CGFloat h = round(self.font.lineHeight) + 1;
  [UIView performWithoutAnimation:^{ self->_caret.frame = CGRectMake(r.origin.x + o.x + x, r.origin.y + (r.size.height - h) / 2, 2, h); }];
}
- (void)simDraw:(CGRect)r { if (_shown.length) [self simDrawText:r]; else [self drawPlaceholderInRect:r]; }
- (void)drawPlaceholderInRect:(CGRect)r { [self simDrawText:r]; }
- (void)simDrawText:(CGRect)r {
  SrTextLayout *l = [self simLayoutText];
  CGPoint o = [self simOrigin:l in:r];
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (_editing && _selection.length) {
    SrRect box[8];
    int64_t a = (int64_t)_selection.location, b = (int64_t)NSMaxRange(_selection);
    int32_t n = sr_text_layout_rects(l, (SrRange){a, b - a}, box, 8);
    [SIMSelectionColor(self) setFill];
    for (int32_t i = 0; i < MIN(n, 8); i++) CGContextFillRect(c, CGRectMake(box[i].origin.x + o.x, box[i].origin.y + o.y, box[i].size.width, box[i].size.height));
  }
  sr_context_draw_text(SIMContext(c), l, sr_point(o.x, o.y));
  sr_release(l);
}

#pragma mark Editing
- (BOOL)isEditing { return _editing; }
- (BOOL)canBecomeFirstResponder { return self.enabled && self.window; }
- (BOOL)becomeFirstResponder {
  if (_editing) return YES;
  id<UITextFieldDelegate> d = _delegate;
  if (!self.window && self.enabled) return [self simFocusInWindow];
  if (!self.canBecomeFirstResponder) return NO;
  if ([d respondsToSelector:@selector(textFieldShouldBeginEditing:)] && ![d textFieldShouldBeginEditing:self]) return NO;
  if (![super becomeFirstResponder]) return NO;
  _editing = YES;
  if (!_shown.length) _leftward = self.simTypesLeftward;
  if (_clearsOnBeginEditing && _shown.length) [self simSetString:@"" selection:NSMakeRange(0, 0)];
  [self simChanged];
  if ([d respondsToSelector:@selector(textFieldDidBeginEditing:)]) [d textFieldDidBeginEditing:self];
  [self sendActionsForControlEvents:UIControlEventEditingDidBegin];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextFieldTextDidBeginEditingNotification object:self];
  return YES;
}
- (BOOL)resignFirstResponder {
  if (!_editing) return [super resignFirstResponder];
  id<UITextFieldDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(textFieldShouldEndEditing:)] && ![d textFieldShouldEndEditing:self] && self.window) return NO;
  if (![super resignFirstResponder]) return NO;
  _editing = NO;
  _typing = nil;
  if (!_shown.length && SIMHardwareKeyboard()) _leftward = NO;  // with the keyboard on screen, an empty field keeps its side afterwards
  [self simChanged];
  if ([d respondsToSelector:@selector(textFieldDidEndEditing:reason:)]) [d textFieldDidEndEditing:self reason:UITextFieldDidEndEditingReasonCommitted];
  else if ([d respondsToSelector:@selector(textFieldDidEndEditing:)]) [d textFieldDidEndEditing:self];
  [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextFieldTextDidEndEditingNotification object:self];
  return YES;
}
- (void)willMoveToWindow:(UIWindow *)w { [super willMoveToWindow:w]; if (!w && _editing) [self resignFirstResponder]; }
- (BOOL)hasText { return _shown.length > 0; }
- (SIMTextDrag *)simTextDrag { return _marks.drags; }
- (NSDictionary *)typingAttributes { return _editing ? [_typing ?: _attributes copy] : nil; }
- (void)setTypingAttributes:(NSDictionary *)a { if (_editing) _typing = [a copy]; }
- (BOOL)simReplace:(NSRange)r with:(NSString *)s { return [self simReplace:r with:s looks:nil]; }
// `looks` is laid over the attributes that typed text has.
- (BOOL)simReplace:(NSRange)r with:(NSString *)s looks:(NSAttributedString *)looks {
  _marked = NSMakeRange(0, 0);
  if (_clearsOnInsertion && _editing && s.length) { _clearsOnInsertion = NO; r = NSMakeRange(0, _shown.length); }
  BOOL whole = _editing && r.length == _shown.length && s.length;
  if (![self shouldChangeTextInRange:SIMTextRange(r) replacementText:s]) return NO;
  if (!_undo) _undo = [[SIMTextUndo alloc] initWithText:(id)self];
  [_undo willReplace:r with:s];
  [_shown replaceCharactersInRange:r withAttributedString:SIMStyled(s, _typing ?: _attributes, looks)];
  _selection = NSMakeRange(r.location + s.length, 0);
  if (whole) _leftward = self.simTypesLeftward;
  [self simChanged];
  [self simEdited];
  return YES;
}
- (NSAttributedString *)simUndoText { return _shown; }
- (NSRange)simUndoSelection { return _selection; }
- (void)simSetUndoText:(NSAttributedString *)t selection:(NSRange)s { _shown = [t mutableCopy]; _marked = NSMakeRange(0, 0); _selection = s; [self simChanged]; [self simEdited]; }
- (void)simEdited {
  if ([_delegate respondsToSelector:@selector(textFieldDidChangeSelection:)]) [_delegate textFieldDidChangeSelection:self];
  [self sendActionsForControlEvents:UIControlEventEditingChanged];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextFieldTextDidChangeNotification object:self];
}
- (void)insertText:(NSString *)t {
  if (_marked.length) { NSRange r = _marked; _marked = NSMakeRange(0, 0); _selection = r; }
  if ([t isEqualToString:@"\n"]) { [self simReturn]; return; }
  [self simReplace:_selection with:[t stringByReplacingOccurrencesOfString:@"\n" withString:@" "]];
}
- (void)simType:(NSString *)t { [self insertText:SIMCapitalizeTyped(t, [_shown.string substringToIndex:_selection.location], _secureTextEntry ? UITextAutocapitalizationTypeNone : _autocapitalizationType)]; }
- (void)deleteBackward {
  NSRange r = _selection;
  if (!r.length) { if (!r.location) return; r = [_shown.string rangeOfComposedCharacterSequenceAtIndex:r.location - 1]; }
  [self simReplace:r with:@""];
}
- (UITextRange *)markedTextRange { return _marked.length ? SIMTextRange(_marked) : nil; }
- (NSDictionary *)textStylingAtPosition:(UITextPosition *)p inDirection:(UITextStorageDirection)d { return SIMStyling(_shown, _attributes, p, d); }
- (UIView *)textInputView { return self; }
- (void)setMarkedText:(NSString *)t selectedRange:(NSRange)r { [self simMark:t looks:nil selectedRange:r]; }
- (void)setAttributedMarkedText:(NSAttributedString *)t selectedRange:(NSRange)r { [self simMark:t.string looks:t selectedRange:r]; }
- (void)simMark:(NSString *)t looks:(NSAttributedString *)looks selectedRange:(NSRange)r {
  NSRange old = _marked.length ? _marked : _selection;
  _marked = NSMakeRange(0, 0);
  if (![self simReplace:old with:t ?: @"" looks:looks]) return;
  _marked = NSMakeRange(old.location, t.length);
  [self simSelect:NSMakeRange(old.location + MIN(r.location, t.length), MIN(r.length, t.length - MIN(r.location, t.length)))];
}
- (void)unmarkText { _marked = NSMakeRange(0, 0); }
- (BOOL)simWantsKeyboard { return _editing; }
- (NSString *)simBeforeCaret { NSUInteger at = _selection.location, n = MIN(at, 60u); return [_shown.string substringWithRange:NSMakeRange(at - n, n)]; }
- (void)simReturn {
  id<UITextFieldDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(textFieldShouldReturn:)] && ![d textFieldShouldReturn:self]) return;
  BOOL ends = NO;
  for (id t in self.allTargets) if ([self actionsForTarget:t == NSNull.null ? nil : t forControlEvent:UIControlEventEditingDidEndOnExit]) ends = YES;
  [self sendActionsForControlEvents:UIControlEventEditingDidEndOnExit];
  [self sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
  if (ends) [self resignFirstResponder];
}
- (void)simKey:(NSString *)k {
  NSUInteger n = _shown.length;
  if ([k isEqualToString:@"return"]) [self simReturn];
  else if ([k isEqualToString:@"delete"] || [k isEqualToString:@"backspace"]) [self deleteBackward];
  else if ([k isEqualToString:@"left"]) [self simSelect:NSMakeRange(_selection.length || !_selection.location ? _selection.location : [_shown.string rangeOfComposedCharacterSequenceAtIndex:_selection.location - 1].location, 0)];
  else if ([k isEqualToString:@"right"]) [self simSelect:NSMakeRange(_selection.length || NSMaxRange(_selection) >= n ? NSMaxRange(_selection) : NSMaxRange([_shown.string rangeOfComposedCharacterSequenceAtIndex:_selection.location]), 0)];
  else if ([k isEqualToString:@"up"] || [k isEqualToString:@"home"]) [self simSelect:NSMakeRange(0, 0)];
  else if ([k isEqualToString:@"copy"]) [self copy:nil];
  else if ([k isEqualToString:@"cut"]) [self cut:nil];
  else if ([k isEqualToString:@"paste"]) [self paste:nil];
  else if ([k isEqualToString:@"selectAll"]) [self selectAll:nil];
  else if ([k isEqualToString:@"down"] || [k isEqualToString:@"end"]) [self simSelect:NSMakeRange(n, 0)];
}
- (void)simSelect:(NSRange)r {
  if (NSEqualRanges(r, _selection)) return;
  _selection = r;
  [self simChanged];
  if ([_delegate respondsToSelector:@selector(textFieldDidChangeSelection:)]) [_delegate textFieldDidChangeSelection:self];
}
- (void)simClear {
  id<UITextFieldDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(textFieldShouldClear:)] && ![d textFieldShouldClear:self]) return;
  [self simSetString:@"" selection:NSMakeRange(0, 0)];
  [self simEdited];
}
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e {
  UITouch *t = ts.anyObject;
  BOOL inside = self.touchInside;
  [super touchesEnded:ts withEvent:e];
  BOOL was = _editing;
  NSRange before = _selection;
  if (inside && [self becomeFirstResponder]) [self simPress:[t locationInView:_editor] count:t.tapCount];
  if (inside && _editing) { if (t.tapCount > 1 && _selection.length) [_marks showMenu]; else [_marks tapped:was && NSEqualRanges(before, _selection)]; }
}
- (void)simPress:(CGPoint)p count:(NSUInteger)n {
  if (!_shown.length) return;
  SrTextLayout *l = [self simLayoutText];
  CGPoint o = [self simOrigin:l in:_editor.bounds];
  int64_t at = sr_text_layout_index_at(l, sr_point(p.x - o.x, p.y - o.y));
  SrRange w = sr_text_layout_word_at(l, at);
  sr_release(l);
  if (n >= 3) [self simSelect:NSMakeRange(0, _shown.length)];
  else if (n == 2) [self simSelect:NSMakeRange((NSUInteger)w.location, (NSUInteger)w.length)];
  else [self simSelect:NSMakeRange((NSUInteger)at, 0)];
}

#pragma mark Positions
- (UITextRange *)selectedTextRange { return _editing ? SIMTextRange(_selection) : nil; }
- (void)setSelectedTextRange:(UITextRange *)r { if (r) [self simSelect:r.simRange]; }
- (UITextPosition *)beginningOfDocument { return SIMPosition(0); }
- (UITextPosition *)endOfDocument { return SIMPosition((NSInteger)_shown.length); }
- (UITextPosition *)positionFromPosition:(UITextPosition *)p offset:(NSInteger)o { NSInteger i = p->_at + o; return i < 0 || i > (NSInteger)_shown.length ? nil : SIMPosition(i); }
- (UITextRange *)textRangeFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return SIMTextRange(NSMakeRange((NSUInteger)MIN(a->_at, b->_at), (NSUInteger)labs(a->_at - b->_at))); }
- (NSInteger)offsetFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return b->_at - a->_at; }
#include "SIMTextPositions.inc"
- (NSString *)textInRange:(UITextRange *)r { return NSMaxRange(r.simRange) <= _shown.length ? [_shown.string substringWithRange:r.simRange] : nil; }
- (void)replaceRange:(UITextRange *)r withText:(NSString *)t { [self simReplace:r.simRange with:t]; }
- (NSComparisonResult)comparePosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return a->_at < b->_at ? NSOrderedAscending : a->_at > b->_at ? NSOrderedDescending : NSOrderedSame; }
- (CGRect)caretRectForPosition:(UITextPosition *)p {
  SrTextLayout *l = [self simLayoutText];
  CGPoint o = [self simOrigin:l in:_editor.bounds];
  double x = _shown.length ? sr_text_layout_caret(l, p->_at).origin.x : 0;
  sr_release(l);
  CGFloat h = round(self.font.lineHeight) + 1;
  return CGRectMake(_editor.frame.origin.x + o.x + x, _editor.frame.origin.y + (_editor.frame.size.height - h) / 2, 2, h);
}
- (CGRect)firstRectForRange:(UITextRange *)r {
  CGRect a = [self caretRectForPosition:r.start], b = [self caretRectForPosition:r.end];
  return CGRectMake(a.origin.x, a.origin.y, b.origin.x - a.origin.x, a.size.height);
}
- (NSArray *)selectionRectsForRange:(UITextRange *)r { return r.empty ? @[] : SIMSelectionRects(@[ [NSValue valueWithCGRect:[self firstRectForRange:r]] ]); }
- (UITextPosition *)closestPositionToPoint:(CGPoint)p {
  SrTextLayout *l = [self simLayoutText];
  CGPoint o = [self simOrigin:l in:_editor.bounds];
  int64_t at = _shown.length ? sr_text_layout_index_at(l, sr_point(p.x - _editor.frame.origin.x - o.x, p.y - _editor.frame.origin.y - o.y)) : 0;
  sr_release(l);
  return SIMPosition(at);
}
- (void)copy:(id)s { if (_selection.length && !_secureTextEntry) UIPasteboard.generalPasteboard.string = [_shown.string substringWithRange:_selection]; }
- (void)cut:(id)s { if (_selection.length && !_secureTextEntry) { [self copy:s]; [self deleteBackward]; } }
- (void)paste:(id)s { NSString *t = UIPasteboard.generalPasteboard.string; if (t.length) [self insertText:t]; }
- (BOOL)canPerformAction:(SEL)a withSender:(id)s {
  if (sel_isEqual(a, @selector(copy:)) || sel_isEqual(a, @selector(cut:))) return _selection.length > 0 && !_secureTextEntry;
  if (sel_isEqual(a, @selector(paste:))) return UIPasteboard.generalPasteboard.hasStrings;
  if (sel_isEqual(a, @selector(selectAll:))) return _shown.length > _selection.length;
  if (sel_isEqual(a, @selector(select:))) return _shown.length && !_selection.length;
  return [super canPerformAction:a withSender:s];
}
- (void)selectAll:(id)s { [self simSelect:NSMakeRange(0, _shown.length)]; if ([s isKindOfClass:[UICommand class]]) [_marks showMenu]; }
- (void)select:(id)s { [self simSelect:[self simWordRangeAt:_selection.location]]; if ([s isKindOfClass:[UICommand class]]) [_marks showMenu]; }
- (NSRange)simWordRangeAt:(NSUInteger)i {
  if (!_shown.length) return NSMakeRange(0, 0);
  SrTextLayout *l = [self simLayoutText];
  SrRange w = sr_text_layout_word_at(l, (int64_t)MIN(i, _shown.length - 1));
  sr_release(l);
  return NSMakeRange((NSUInteger)w.location, (NSUInteger)w.length);
}
// The newer forms of these are for several ranges, of which there is only ever one here.
- (BOOL)shouldChangeTextInRange:(UITextRange *)r replacementText:(NSString *)s {
  id<UITextFieldDelegate> d = _delegate;
  if (SIMSystemVersion() >= 26 && [d respondsToSelector:@selector(textField:shouldChangeCharactersInRanges:replacementString:)]) return [d textField:self shouldChangeCharactersInRanges:@[ [NSValue valueWithRange:r.simRange] ] replacementString:s];
  return ![d respondsToSelector:@selector(textField:shouldChangeCharactersInRange:replacementString:)] || [d textField:self shouldChangeCharactersInRange:r.simRange replacementString:s];
}
- (UIMenu *)editMenuForTextRange:(UITextRange *)r suggestedActions:(NSArray *)a { return nil; }
- (UIMenu *)simEditMenuFor:(NSRange)r suggested:(NSArray *)a {
  id<UITextFieldDelegate> d = _delegate;
  if (SIMSystemVersion() >= 26 && [d respondsToSelector:@selector(textField:editMenuForCharactersInRanges:suggestedActions:)]) return [d textField:self editMenuForCharactersInRanges:@[ [NSValue valueWithRange:r] ] suggestedActions:a];
  if ([d respondsToSelector:@selector(textField:editMenuForCharactersInRange:suggestedActions:)]) return [d textField:self editMenuForCharactersInRange:r suggestedActions:a];
  return [self editMenuForTextRange:SIMTextRange(r) suggestedActions:a];
}
- (void)willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { if ([_delegate respondsToSelector:@selector(textField:willPresentEditMenuWithAnimator:)]) [_delegate textField:self willPresentEditMenuWithAnimator:a]; }
- (void)willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { if ([_delegate respondsToSelector:@selector(textField:willDismissEditMenuWithAnimator:)]) [_delegate textField:self willDismissEditMenuWithAnimator:a]; }
- (NSAttributedString *)attributedTextInRange:(UITextRange *)r { return [_shown attributedSubstringFromRange:NSIntersectionRange(r.simRange, NSMakeRange(0, _shown.length))]; }
- (void)replaceRange:(UITextRange *)r withAttributedText:(NSAttributedString *)t { [self simReplace:NSIntersectionRange(r.simRange, NSMakeRange(0, _shown.length)) with:t.string looks:t]; }
- (void)insertAttributedText:(NSAttributedString *)t { [self simReplace:_selection with:t.string looks:t]; }
- (UITextPosition *)positionWithinRange:(UITextRange *)r atCharacterOffset:(NSInteger)o { return o >= 0 && (NSUInteger)o <= r.simRange.length ? SIMPosition((NSInteger)r.simRange.location + o) : nil; }
- (NSInteger)characterOffsetOfPosition:(UITextPosition *)p withinRange:(UITextRange *)r { return p->_at - (NSInteger)r.simRange.location; }
- (id)interactionState { return @{ @"selection" : NSStringFromRange(_selection), @"editing" : @(self.isFirstResponder) }; }
- (void)setInteractionState:(id)s {
  if (![s isKindOfClass:[NSDictionary class]] || !s[@"selection"]) return;
  if ([s[@"editing"] boolValue]) [self becomeFirstResponder];
  NSRange r = NSRangeFromString(s[@"selection"]);
  if (NSMaxRange(r) <= _shown.length) self.selectedTextRange = SIMTextRange(r);
}

- (NSString *)simAccessibilityRole { return @"textField"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityValue {
  if (super.accessibilityValue) return super.accessibilityValue;
  return !_shown.length ? _placeholder : _secureTextEntry ? [self simVisible].string : self.text;
}
- (NSArray *)simAccessibilityChildren {
  NSMutableArray *a = [NSMutableArray new];
  for (UIView *v in @[ _leftView ?: self, _clear ?: self, _rightView ?: self ]) if (v != self && v.superview == self) [a addObject:v];
  return a;
}
- (void)dealloc {}  // its own, for apps that swap it
@end
