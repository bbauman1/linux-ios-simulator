#import "UIKitPrivate.h"

@implementation UIListContentTextProperties
- (UIColor *)resolvedColor { return _color; }
- (id)copyWithZone:(NSZone *)z {
  UIListContentTextProperties *p = [UIListContentTextProperties new];
  p.font = _font; p.color = _color; p.numberOfLines = _numberOfLines; p.alignment = _alignment; p.lineBreakMode = _lineBreakMode;
  p.adjustsFontSizeToFitWidth = _adjustsFontSizeToFitWidth; p.adjustsFontForContentSizeCategory = _adjustsFontForContentSizeCategory;
  p.allowsDefaultTighteningForTruncation = _allowsDefaultTighteningForTruncation; p.minimumScaleFactor = _minimumScaleFactor; p.transform = _transform;
  return p;
}
@end
@implementation UIListContentImageProperties
- (UIColor *)resolvedTintColorForTintColor:(UIColor *)t { return _tintColor ?: t; }
- (id)copyWithZone:(NSZone *)z {
  UIListContentImageProperties *p = [UIListContentImageProperties new];
  p.preferredSymbolConfiguration = _preferredSymbolConfiguration; p.tintColor = _tintColor; p.cornerRadius = _cornerRadius; p.maximumSize = _maximumSize; p.reservedLayoutSize = _reservedLayoutSize;
  return p;
}
@end

static UIListContentTextProperties *Text(UIFont *f, UIColor *c) {
  UIListContentTextProperties *p = [UIListContentTextProperties new];
  p.font = f; p.color = c; p.alignment = NSTextAlignmentNatural; p.lineBreakMode = NSLineBreakByTruncatingTail;
  return p;
}

// Fonts and spacing follow published descriptions; not measured yet.
@implementation UIListContentConfiguration
- (instancetype)init {
  if ((self = [super init])) {
    _textProperties = Text([UIFont preferredFontForTextStyle:UIFontTextStyleBody], UIColor.labelColor);
    // Measured on iOS 18.0 and 27.2.
    BOOL now = SIMSystemVersion() >= 26;
    _secondaryTextProperties = now ? Text([UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline], UIColor.secondaryLabelColor)
                                   : Text([UIFont preferredFontForTextStyle:UIFontTextStyleCaption1], UIColor.labelColor);
    _imageProperties = [UIListContentImageProperties new];
    CGFloat v = now ? 15 : 11, h = now ? 16 : 20;
    _directionalLayoutMargins = NSDirectionalEdgeInsetsMake(v, h, v, h);
    _imageToTextPadding = 16;
    _textToSecondaryTextHorizontalPadding = 8;
    _textToSecondaryTextVerticalPadding = now ? 4 : 3;
    _alpha = 1;
  }
  return self;
}
+ (instancetype)cellConfiguration { return [self new]; }
+ (instancetype)subtitleCellConfiguration {
  UIListContentConfiguration *c = [self new];
  c.secondaryTextProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];
  c.secondaryTextProperties.color = UIColor.labelColor;
  // Measured on iOS 18.0 and 27.2, in a table.
  BOOL now = SIMSystemVersion() >= 26;
  if (now) { c.secondaryTextProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline]; c.secondaryTextProperties.color = UIColor.secondaryLabelColor; }
  c.textToSecondaryTextVerticalPadding = 0;
  c.directionalLayoutMargins = now ? NSDirectionalEdgeInsetsMake(46.0 / 3, 20, 46.0 / 3, 20) : NSDirectionalEdgeInsetsMake(8, 20, 8, 20);
  return c;
}
+ (instancetype)valueCellConfiguration {
  UIListContentConfiguration *c = [self new];
  c.prefersSideBySideTextAndSecondaryText = YES;
  c.secondaryTextProperties.font = c.textProperties.font;
  c.secondaryTextProperties.color = UIColor.secondaryLabelColor;
  NSDirectionalEdgeInsets m = c.directionalLayoutMargins;
  m.leading = m.trailing = 20;
  c.directionalLayoutMargins = m;
  return c;
}
+ (instancetype)plainHeaderConfiguration {
  UIListContentConfiguration *c = [self new];
  c.textProperties.color = UIColor.secondaryLabelColor;
  if (SIMSystemVersion() < 26) {  // measured in a collection view
    c.textProperties.font = [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline].pointSize weight:UIFontWeightSemibold];
    c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(4, 20, 4, 20);
    return c;
  }
  c.textProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
  c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, c.directionalLayoutMargins.leading, 0, 16);
  return c;
}
+ (instancetype)groupedHeaderConfiguration {
  UIListContentConfiguration *c = [self new];
  BOOL now = SIMSystemVersion() >= 26;
  c.textProperties.font = [UIFont preferredFontForTextStyle:now ? UIFontTextStyleHeadline : UIFontTextStyleFootnote];
  c.textProperties.color = UIColor.secondaryLabelColor;
  c.directionalLayoutMargins = now ? NSDirectionalEdgeInsetsMake(12, 16, 17.0 / 3, 16) : NSDirectionalEdgeInsetsMake(17, 20, 6, 20);
  if (!now) c.textProperties.transform = UIListContentTextTransformUppercase;
  return c;
}
+ (instancetype)groupedFooterConfiguration {
  UIListContentConfiguration *c = [self groupedHeaderConfiguration];
  c.textProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
  c.textProperties.numberOfLines = 0;
  c.textProperties.transform = UIListContentTextTransformNone;
  c.directionalLayoutMargins = SIMSystemVersion() >= 26 ? NSDirectionalEdgeInsetsMake(8, 16, 8, 16) : NSDirectionalEdgeInsetsMake(6, 20, 12, 20);
  return c;
}
// The looks of sidebars are measured on an iPad with iOS 18.0 and 27.2, and otherwise from memory of iOS.
static BOOL PadSidebar(void) { return SIMIsPad(); }
static CGFloat SidebarSide(void) { return SIMSystemVersion() >= 26 ? 16 : 8; }
+ (instancetype)sidebarCellConfiguration {
  UIListContentConfiguration *c = [self new];
  if (!PadSidebar()) return c;
  c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(11, SidebarSide(), 11, SidebarSide()); c.imageToTextPadding = 11; c.imageProperties.reservedLayoutSize = CGSizeMake(28, 0);
  return c;
}
+ (instancetype)sidebarSubtitleCellConfiguration { return [self subtitleCellConfiguration]; }
+ (instancetype)accompaniedSidebarCellConfiguration { return [self new]; }
+ (instancetype)accompaniedSidebarSubtitleCellConfiguration { return [self subtitleCellConfiguration]; }
+ (instancetype)sidebarHeaderConfiguration {
  UIListContentConfiguration *c = [self new];
  if (PadSidebar()) { c.textProperties.color = SIMSidebarHeaderColor(); CGFloat side = SIMSystemVersion() >= 26 ? 16 : 24; c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(11.75, side, 11.75, side);
    if (SIMSystemVersion() >= 26) c.textProperties.font = [UIFont systemFontOfSize:c.textProperties.font.pointSize weight:UIFontWeightMedium];
    return c; }
  c.textProperties.font = [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleTitle3].pointSize weight:UIFontWeightSemibold];
  c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(20, 16, 6, 16);
  return c;
}
static UIListContentConfiguration *Large(UIListContentConfiguration *c, UIFontTextStyle style) {
  c.textProperties.font = [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:style].pointSize weight:UIFontWeightBold];
  c.textProperties.color = UIColor.labelColor;
  c.textProperties.transform = UIListContentTextTransformNone; return c;
}
+ (instancetype)headerConfiguration { return [self groupedHeaderConfiguration]; }
+ (instancetype)footerConfiguration { return [self groupedFooterConfiguration]; }
+ (instancetype)plainFooterConfiguration { return SIMSystemVersion() >= 26 ? [self groupedFooterConfiguration] : [self plainHeaderConfiguration]; }
+ (instancetype)prominentInsetGroupedHeaderConfiguration { return (id)Large([self groupedHeaderConfiguration], UIFontTextStyleTitle3); }
+ (instancetype)extraProminentInsetGroupedHeaderConfiguration { return (id)Large([self groupedHeaderConfiguration], UIFontTextStyleTitle2); }
- (id)copyWithZone:(NSZone *)z {
  UIListContentConfiguration *c = [UIListContentConfiguration new];
  c.image = _image; c.text = _text; c.secondaryText = _secondaryText;
  c.attributedText = _attributedText; c.secondaryAttributedText = _secondaryAttributedText;
  c->_textProperties = [_textProperties copy]; c->_secondaryTextProperties = [_secondaryTextProperties copy]; c->_imageProperties = [_imageProperties copy];
  c.prefersSideBySideTextAndSecondaryText = _prefersSideBySideTextAndSecondaryText; c.directionalLayoutMargins = _directionalLayoutMargins;
  c.imageToTextPadding = _imageToTextPadding; c.textToSecondaryTextHorizontalPadding = _textToSecondaryTextHorizontalPadding;
  c.textToSecondaryTextVerticalPadding = _textToSecondaryTextVerticalPadding;
  c.alpha = _alpha;
  return c;
}
- (UIView<UIContentView> *)makeContentView { return [[UIListContentView alloc] initWithConfiguration:self]; }
@end

@implementation UIListContentView { UILabel *_text, *_second; UIImageView *_image; UIListContentConfiguration *_config; }
- (instancetype)initWithConfiguration:(UIListContentConfiguration *)c {
  if ((self = [super initWithFrame:CGRectZero])) {
    _text = [UILabel new]; _second = [UILabel new]; _image = [UIImageView new];
    _image.contentMode = UIViewContentModeScaleAspectFit;
    self.configuration = c;
  }
  return self;
}
- (id<UIContentConfiguration>)configuration { return [_config copy]; }
static void Fill(UILabel *l, NSString *s, NSAttributedString *a, UIListContentTextProperties *p) {
  l.font = p.font; l.textColor = p.color; l.numberOfLines = p.numberOfLines; l.textAlignment = p.alignment; l.lineBreakMode = p.lineBreakMode;
  l.adjustsFontSizeToFitWidth = p.adjustsFontSizeToFitWidth; l.minimumScaleFactor = p.minimumScaleFactor;
  if (a) l.attributedText = a;
  else l.text = p.transform == UIListContentTextTransformUppercase ? s.uppercaseString : p.transform == UIListContentTextTransformLowercase ? s.lowercaseString : p.transform == UIListContentTextTransformCapitalized ? s.capitalizedString : s;
}
- (void)setConfiguration:(id<UIContentConfiguration>)c {
  if (![(id)c isKindOfClass:[UIListContentConfiguration class]]) return;
  _config = [(id)c copy];
  Fill(_text, _config.text, _config.attributedText, _config.textProperties);
  Fill(_second, _config.secondaryText, _config.secondaryAttributedText, _config.secondaryTextProperties);
  _image.preferredSymbolConfiguration = _config.imageProperties.preferredSymbolConfiguration ?: [UIImageSymbolConfiguration configurationWithTextStyle:UIFontTextStyleBody scale:UIImageSymbolScaleLarge];
  _image.image = _config.image;
  [self simColorPick];
  _image.layer.cornerRadius = _config.imageProperties.cornerRadius;
  _image.clipsToBounds = _config.imageProperties.cornerRadius > 0;
  for (UIView *v in @[ _image, _text, _second ]) {
    BOOL on = v == _image ? _config.image != nil : ((UILabel *)v).text.length > 0;
    v.alpha = _config.alpha;
    if (on && !v.superview) [self addSubview:v];
    if (!on) [v removeFromSuperview];
  }
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)simTextSizeChanged {
  _config.textProperties.font = [_config.textProperties.font simFontIn:self.traitCollection];
  _config.secondaryTextProperties.font = [_config.secondaryTextProperties.font simFontIn:self.traitCollection];
  self.configuration = _config;
}
- (CGSize)simImageSize {
  if (!_config.image) return CGSizeZero;
  CGSize s = _image.intrinsicContentSize, m = _config.imageProperties.maximumSize;
  CGFloat k = 1;
  if (m.width > 0) k = MIN(k, m.width / s.width);
  if (m.height > 0) k = MIN(k, m.height / s.height);
  return CGSizeMake(s.width * k, s.height * k);
}
// Works out every frame for a width; returns the height. With `apply`, places the views in the given height.
- (CGFloat)simLayoutWidth:(CGFloat)w height:(CGFloat)h apply:(BOOL)apply {
  NSDirectionalEdgeInsets m = _config.directionalLayoutMargins;
  CGSize i = [self simImageSize];
  CGFloat x = m.leading, right = w - m.trailing;
  BOOL symbol = _config.image.symbolImage;
  if (_config.image) x += [self simImageRoom:i.width] + _config.imageToTextPadding;
  CGFloat room = MAX(0, right - x);
  CGSize t = [_text sizeThatFits:CGSizeMake(room, 0)], s = [_second sizeThatFits:CGSizeMake(room, 0)];
  BOOL both = _text.text.length && _second.text.length;
  CGFloat gap = _config.textToSecondaryTextHorizontalPadding;
  BOOL side = both && !SIMAccessibilitySizes() && _config.prefersSideBySideTextAndSecondaryText && t.width + gap + s.width <= room;
  t.width = MIN(t.width, room); s.width = MIN(s.width, room);
  // Labels are whole pixels tall, but rows add up the exact line heights.
  CGFloat th = t.height, sh = s.height;
  if (!_config.attributedText && fabs(th - _text.font.lineHeight) < 0.4) th = _text.font.lineHeight;
  if (!_config.secondaryAttributedText && fabs(sh - _second.font.lineHeight) < 0.4) sh = _second.font.lineHeight;
  CGFloat block = side ? MAX(th, sh) : th + sh + (both ? _config.textToSecondaryTextVerticalPadding : 0);
  CGFloat total = MAX(block + m.top + m.bottom, i.height + (SIMSystemVersion() >= 26 && !symbol ? m.top + m.bottom : 8));
  if (!apply) return total;
  CGFloat scale = UIScreen.mainScreen.scale;
#define PX(v) (round((v) * scale) / scale)
  CGFloat mid = m.top + (h - m.top - m.bottom) / 2, y = mid - block / 2;
  _image.frame = CGRectMake(PX(m.leading + ([self simImageRoom:i.width] - i.width) / 2), PX(mid - i.height / 2), i.width, i.height);
  _text.frame = CGRectMake(x, side ? PX(mid - t.height / 2) : PX(y), _text.textAlignment == NSTextAlignmentNatural ? t.width : room, t.height);
  if (side) _second.frame = CGRectMake(right - s.width, PX(mid - s.height / 2), s.width, s.height);
  else _second.frame = CGRectMake(x, PX(y + (both ? th + _config.textToSecondaryTextVerticalPadding : 0)), _second.textAlignment == NSTextAlignmentNatural ? s.width : room, s.height);
#undef PX
  return total;
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIListContentView]; }]; }
- (void)simPlaceUIListContentView { [super layoutSubviews]; [self simLayoutWidth:self.bounds.size.width height:self.bounds.size.height apply:YES]; }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, [self simLayoutWidth:s.width height:0 apply:NO]); }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, SIMCeilToPixel([self simLayoutWidth:self.bounds.size.width ?: 1e4 height:0 apply:NO])); }
- (CGFloat)simImageRoom:(CGFloat)w { CGFloat r = _config.imageProperties.reservedLayoutSize.width; return r > 0 ? r : _config.image.symbolImage && (w < 32 || [self simImageSize].height < 30) ? 24 : w; }  // measured on iOS 18.0 and 27.2. Wide symbols of a text's size reach over it
- (void)setSimPicked:(BOOL)p { if (p == _simPicked) return; _simPicked = p; [self simColorPick]; }
- (void)simColorPick {
  UIColor *own = _config.imageProperties.tintColor, *white = SIMSystemVersion() >= 26 && _simPicked ? UIColor.whiteColor : nil;
  _image.tintColor = own || !_simPicked ? own : white ?: UIColor.labelColor;
  if (!_config.attributedText) _text.textColor = white ?: _config.textProperties.color;
  if (!_config.secondaryAttributedText) _second.textColor = white ?: _config.secondaryTextProperties.color;
}
- (CGFloat)simTextLeading { return _config.image ? _config.directionalLayoutMargins.leading + [self simImageRoom:[self simImageSize].width] + _config.imageToTextPadding : _config.directionalLayoutMargins.leading; }
@end
