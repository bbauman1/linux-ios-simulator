#import <objc/runtime.h>
#import "UIKitPrivate.h"

static BOOL SIMSizesItself(UILabel *l) {
  SEL size = @selector(intrinsicContentSize);
  return class_getMethodImplementation(object_getClass(l), size) != class_getMethodImplementation([UILabel class], size);
}

@implementation UILabel { NSAttributedString *_attributed; NSString *_text; UIFont *_font; UIColor *_textColor; CGFloat _layoutWidth; BOOL _drawsShadow, _onGlass; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.userInteractionEnabled = NO;
    self.opaque = NO;
    _numberOfLines = 1;
    _shadowOffset = CGSizeMake(0, -1);
    _enabled = YES;
    _lineBreakMode = NSLineBreakByTruncatingTail;
    _lineBreakStrategy = NSLineBreakStrategyStandard;
    _textAlignment = NSTextAlignmentNatural;
  }
  return self;
}
- (void)setAdjustsFontSizeToFitWidth:(BOOL)a { _adjustsFontSizeToFitWidth = a; [self setNeedsDisplay]; }
// From before iOS 6, and still asked for by key: MarqueeLabel copies it from one label to another.
- (CGFloat)minimumFontSize { return _minimumScaleFactor * self.font.pointSize; }
- (void)setMinimumFontSize:(CGFloat)f { self.minimumScaleFactor = f <= 0 || self.font.pointSize <= 0 ? 0 : MIN(1, f / self.font.pointSize); }
- (BOOL)adjustsLetterSpacingToFitWidth { return self.allowsDefaultTighteningForTruncation; }
- (void)setAdjustsLetterSpacingToFitWidth:(BOOL)a { self.allowsDefaultTighteningForTruncation = a; }
- (void)setMinimumScaleFactor:(CGFloat)f { _minimumScaleFactor = f; [self setNeedsDisplay]; }
- (void)setBaselineAdjustment:(UIBaselineAdjustment)b { _baselineAdjustment = b; [self setNeedsDisplay]; }
- (void)simChanged { [self invalidateIntrinsicContentSize]; [self setNeedsDisplay]; }
- (NSString *)text { return _attributed ? _attributed.string : _text; }
// The same again changes nothing, or a label that gets its text in layoutSubviews would ask for another layout each time.
- (void)setText:(NSString *)t { if (!_attributed && (t == _text || [t isEqualToString:_text])) return; _text = [t copy]; _attributed = nil; [self simPaintColors]; [self simChanged]; }
- (NSAttributedString *)attributedText { return _attributed ?: (_text ? [self simStyled] : nil); }
- (void)setAttributedText:(NSAttributedString *)a { if (a && [a isEqualToAttributedString:_attributed]) return; _attributed = [a copy]; _text = nil; [self simPaintColors]; [self simChanged]; }
- (UIFont *)font { return _font ?: (_font = [UIFont systemFontOfSize:UIFont.labelFontSize]); }
- (void)setFont:(UIFont *)f { if (f && [f isEqual:_font]) return; _font = f; [self simChanged]; }
- (void)simTextSizeChanged {
  if (!_adjustsFontForContentSizeCategory) return;
  if (_font) self.font = [_font simFontIn:self.traitCollection];
  if (_attributed) {
    NSMutableAttributedString *s = [_attributed mutableCopy];
    for (NSRange r = {0, 0}; NSMaxRange(r) < _attributed.length;) {
      UIFont *f = [_attributed attributesAtIndex:NSMaxRange(r) effectiveRange:&r][NSFontAttributeName];
      if (f) [s addAttribute:NSFontAttributeName value:[f simFontIn:self.traitCollection] range:r];
    }
    self.attributedText = s;
  }
}
- (UIColor *)textColor { return _textColor ?: UIColor.labelColor; }
- (void)setTextColor:(UIColor *)c { if (c && c == _textColor) return; _textColor = c; [self simPaintColors]; [self setNeedsDisplay]; }
- (void)simPaintColors {
  SrBlendMode mode = _attributed ? SR_BLEND_NORMAL : SIMGlassBlend(self, _textColor);
  if (mode == SR_BLEND_NORMAL && !_onGlass) return;
  _onGlass = mode != SR_BLEND_NORMAL;
  [self.layer simSet:SR_BLEND_MODE number:mode];
}
- (void)setShadowColor:(UIColor *)c { _shadowColor = c; [self setNeedsDisplay]; }
- (void)setShadowOffset:(CGSize)s { _shadowOffset = s; [self setNeedsDisplay]; }
- (void)setHighlighted:(BOOL)h { _highlighted = h; [self setNeedsDisplay]; }
- (void)setHighlightedTextColor:(UIColor *)c { _highlightedTextColor = c; [self setNeedsDisplay]; }
- (void)setEnabled:(BOOL)e { _enabled = e; [self setNeedsDisplay]; }
- (void)setTextAlignment:(NSTextAlignment)a { if (a == _textAlignment) return; _textAlignment = a; [self setNeedsDisplay]; }
- (void)setLineBreakMode:(NSLineBreakMode)m { if (m == _lineBreakMode) return; _lineBreakMode = m; [self simChanged]; }
- (void)setNumberOfLines:(NSInteger)n { if (n == _numberOfLines) return; _numberOfLines = n; [self simChanged]; }
- (void)setPreferredMaxLayoutWidth:(CGFloat)w { if (w == _preferredMaxLayoutWidth) return; _preferredMaxLayoutWidth = w; [self simChanged]; }

// The text with the label's font and colour wherever a run has none.
- (NSAttributedString *)simStyled {
  UIColor *color = _drawsShadow ? _shadowColor : _highlighted && _highlightedTextColor ? _highlightedTextColor : self.textColor;
  if (!_enabled) color = [color colorWithAlphaComponent:CGColorGetAlpha(color.CGColor) * 0.4];
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:self.text ?: @""
      attributes:@{NSFontAttributeName : self.font, NSForegroundColorAttributeName : color}];
  if (_attributed)
    for (NSUInteger i = 0; i < _attributed.length;) {
      NSRange r;
      NSDictionary *d = [_attributed attributesAtIndex:i effectiveRange:&r];
      if (d.count) [s addAttributes:d range:r];
      i = NSMaxRange(r);
    }
  if (_drawsShadow) [s addAttribute:NSForegroundColorAttributeName value:color range:NSMakeRange(0, s.length)];
  return s;
}
- (void)setLineBreakStrategy:(NSLineBreakStrategy)s { if (s == _lineBreakStrategy) return; _lineBreakStrategy = s; [self simChanged]; }
// The place of the space at which a text of two lines breaks earlier, so that its last word isn't alone. Not when the first line
// gets much shorter than the last one. The same rule and limit as SwiftUI's Text, measured on iOS 18.0 and 27.2.
static NSInteger EarlierBreak(NSString *t, SrTextLayout *l, BOOL flipped) {
  SrTextLine above, last;
  if (sr_text_layout_line_count(l) != 2 || !sr_text_layout_line(l, 0, &above) || !sr_text_layout_line(l, 1, &last)) return NSNotFound;
  const NSInteger first = above.range.location, start = last.range.location, end = MIN(start + (NSInteger)last.range.length, (NSInteger)t.length);
  if (start <= first || start >= end || end != (NSInteger)t.length || [t characterAtIndex:start - 1] != ' ') return NSNotFound;
  if ([[t substringWithRange:NSMakeRange(start, end - start)] rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) return NSNotFound;
  NSInteger place = start - 1;
  while (place > first && [t characterAtIndex:place] == ' ') place--;
  while (place > first && [t characterAtIndex:place] != ' ') place--;
  if (place <= first) return NSNotFound;
  double (^width)(NSInteger) = ^double(NSInteger i) { double x = sr_text_layout_caret(l, i).origin.x; return flipped ? above.rect.origin.x + above.rect.size.width - x : x - above.rect.origin.x; };
  const double left = width(place);
  return left >= (width(start - 1) - left + last.rect.size.width) * 0.58 ? place : NSNotFound;
}
- (SrTextLayout *)simLayout:(CGSize)limit lines:(NSInteger)n {
  NSAttributedString *s = [self simStyled];
  SrTextLayout *l = SIMCreateTextLayout(s, limit, n, _textAlignment, _lineBreakMode);
  if (limit.width <= 0 || n == 1 || _lineBreakMode == NSLineBreakByCharWrapping || _lineBreakMode == NSLineBreakByClipping) return l;
  // A paragraph style of the app's own decides for itself.
  NSParagraphStyle *own = s.length ? [s attribute:NSParagraphStyleAttributeName atIndex:0 effectiveRange:NULL] : nil;
  if (!((own ? own.lineBreakStrategy : _lineBreakStrategy) & NSLineBreakStrategyPushOut) || sr_text_layout_is_truncated(l)) return l;
  const NSInteger place = EarlierBreak(s.string, l, self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft);
  if (place == NSNotFound) return l;
  NSMutableAttributedString *moved = [s mutableCopy];
  [moved replaceCharactersInRange:NSMakeRange(place, 1) withString:@"\u2028"];
  SrTextLayout *new = SIMCreateTextLayout(moved, limit, n, _textAlignment, _lineBreakMode);
  const BOOL good = sr_text_layout_line_count(new) == 2;
  sr_release(good ? l : new);
  return good ? new : l;
}
- (CGSize)simSize:(CGSize)limit lines:(NSInteger)n {
  if (!self.text.length) return CGSizeZero;
  SrTextLayout *l = [self simLayout:limit lines:n];
  SrSize s = sr_text_layout_size(l);
  if (!sr_text_layout_is_truncated(l)) s.width = MAX(s.width, SIMTextWidth(l, self.text, limit.width, NO));
  // Wrapped attributed text also counts the space at which a line breaks, as measured on iOS 18.
  if (_attributed && n != 1 && limit.width > 0) s.width = MAX(s.width, MIN(limit.width, sr_text_layout_width_with_spaces(l)));
  sr_release(l);
  return CGSizeMake(SIMCeilToPixel(s.width), SIMCeilToPixel(s.height));
}
- (CGSize)sizeThatFits:(CGSize)s {
  // One line reports its full width, whatever was offered.
  return [self simSize:CGSizeMake(_numberOfLines == 1 ? 0 : s.width, 0) lines:_numberOfLines];
}
- (CGSize)intrinsicContentSize {
  return [self simSize:CGSizeMake(_numberOfLines == 1 ? 0 : _preferredMaxLayoutWidth, 0) lines:_numberOfLines];
}
// Auto Layout: always offer the full unwrapped width, with the height that the
// width from the last solve needs.
- (CGSize)simLayoutIntrinsicSize {
  if (_numberOfLines != 1 && _preferredMaxLayoutWidth <= 0 && _layoutWidth > 0 && SIMSizesItself(self)) {
    // A subclass is asked again and finds the width in preferredMaxLayoutWidth, as on iOS.
    CGSize free = self.intrinsicContentSize;
    _preferredMaxLayoutWidth = _layoutWidth;
    CGSize s = self.intrinsicContentSize;
    _preferredMaxLayoutWidth = 0;
    return CGSizeMake(s.width < 0 ? s.width : free.width, s.height);
  }
  if (_numberOfLines == 1 || _preferredMaxLayoutWidth > 0 || _layoutWidth <= 0) return self.intrinsicContentSize;
  CGSize free = self.intrinsicContentSize;
  if (_layoutWidth >= free.width) return free;
  return CGSizeMake(free.width, [self simSize:CGSizeMake(_layoutWidth, 0) lines:_numberOfLines].height);
}
- (BOOL)simWrapsText { return _numberOfLines != 1 && _preferredMaxLayoutWidth <= 0; }
- (CGFloat)simGivenWidth { return _layoutWidth; }
- (BOOL)simSetLayoutWidth:(CGFloat)w {
  if (_numberOfLines == 1 || _preferredMaxLayoutWidth > 0 || fabs(w - _layoutWidth) < 0.01) return NO;
  CGFloat before = self.simLayoutIntrinsicSize.height;
  _layoutWidth = w;
  return self.simLayoutIntrinsicSize.height != before;
}
- (CGFloat)simFirstBaseline { return self.font.ascender; }
- (CGFloat)simLastBaseline { return -self.font.descender; }
// Half of the room that is left, or that is missing. Halves of a pixel go down.
- (CGFloat)simInset:(CGFloat)room { CGFloat k = UIScreen.mainScreen.scale; return round(room / 2 * k + 1e-6) / k; }
- (CGRect)textRectForBounds:(CGRect)b limitedToNumberOfLines:(NSInteger)n {
  CGSize s = [self simSize:b.size lines:n];
  CGFloat x = b.origin.x, slack = b.size.width - s.width;
  if (_textAlignment == NSTextAlignmentCenter) x += slack / 2;
  if (_textAlignment == NSTextAlignmentRight) x += slack;
  // Text taller than the bounds is centered there too, and its rectangle ends with them (measured).
  if (b.size.height > 0 && s.height > b.size.height) return CGRectMake(x, b.origin.y + [self simInset:b.size.height - s.height], s.width, b.size.height);
  return CGRectMake(x, b.origin.y, s.width, s.height);
}
- (BOOL)simRedrawsOnResize { return YES; }
- (void)drawRect:(CGRect)r { [self drawTextInRect:self.bounds]; }
- (void)simDrawShadow:(CGRect)r {
  _drawsShadow = YES;
  [self drawTextInRect:CGRectOffset(r, _shadowOffset.width, _shadowOffset.height)];
  _drawsShadow = NO;
}
static NSAttributedString *Scaled(NSAttributedString *styled, CGFloat k) {
  NSMutableAttributedString *t = [styled mutableCopy];
  for (NSUInteger i = 0; i < t.length;) {
    NSRange run;
    UIFont *f = [t attributesAtIndex:i effectiveRange:&run][NSFontAttributeName];
    [t addAttribute:NSFontAttributeName value:[f fontWithSize:f.pointSize * k] range:run];
    i = NSMaxRange(run);
  }
  return t;
}
// Text over several lines shrinks too, in quarters of a point, until all of it fits and no word is broken (measured on iOS 18.0 and 27.2).
- (CGFloat)simShrinkFor:(CGSize)room lines:(NSInteger)n {
  CGFloat size = self.font.pointSize;
  if (!_adjustsFontSizeToFitWidth || n == 1 || room.width <= 0 || room.height <= 0 || size <= 0 || !self.text.length) return 1;
  NSAttributedString *styled = [self simStyled];
  BOOL (^fits)(NSAttributedString *) = ^BOOL(NSAttributedString *t) {
    SrTextLayout *l = SIMCreateTextLayout(t, CGSizeMake(room.width, 0), 0, self->_textAlignment, NSLineBreakByWordWrapping);
    BOOL yes = sr_text_layout_min_width(l) <= room.width + 0.01 && sr_text_layout_size(l).height <= room.height + 0.01 && (n <= 0 || sr_text_layout_line_count(l) <= n);
    sr_release(l);
    return yes;
  };
  if (fits(styled)) return 1;
  CGFloat least = _minimumScaleFactor > 0 ? _minimumScaleFactor : 0.05;
  NSInteger low = (NSInteger)ceil(size * least * 4), high = (NSInteger)ceil(size * 4) - 1;  // low is taken when nothing fits
  while (low < high) {
    NSInteger middle = (low + high + 1) / 2;
    if (fits(Scaled(styled, middle / 4.0 / size))) low = middle; else high = middle - 1;
  }
  return MIN(1, low / 4.0 / size);
}
- (void)drawTextInRect:(CGRect)r {
  if (!self.text.length || CGRectIsEmpty(r)) return;
  if (_shadowColor && !_drawsShadow) [self simDrawShadow:r];
  SrTextLayout *l = nil;
  CGFloat k = 1, full = 0;
  if (_adjustsFontSizeToFitWidth && _numberOfLines == 1) {
    CGSize s = [self simSize:CGSizeZero lines:1];
    if (s.width > r.size.width) { k = MAX(_minimumScaleFactor > 0 ? _minimumScaleFactor : 0.05, r.size.width / s.width * 0.998); full = s.height; }
  }
  if (k < 1) {
    // Smaller letters stand further apart, so the first guess can still be too wide.
    CGFloat least = _minimumScaleFactor > 0 ? _minimumScaleFactor : 0.05;
    NSAttributedString *styled = [self simStyled];
    for (int tries = 0;; tries++) {
      NSAttributedString *t = Scaled(styled, k);
      SrTextLayout *free = SIMCreateTextLayout(t, CGSizeZero, 1, _textAlignment, _lineBreakMode);
      CGFloat width = sr_text_layout_size(free).width;
      sr_release(free);
      if (width <= r.size.width || k <= least || tries == 4) { l = SIMCreateTextLayout(t, r.size, 1, _textAlignment, _lineBreakMode); break; }
      k = MAX(least, k * r.size.width / width * 0.998);
    }
  } else {
    CGFloat small = [self simShrinkFor:r.size lines:_numberOfLines];
    l = small < 1 ? SIMCreateTextLayout(Scaled([self simStyled], small), r.size, _numberOfLines, _textAlignment, _lineBreakMode) : [self simLayout:r.size lines:_numberOfLines];
  }
  CGFloat h = sr_text_layout_size(l).height;
  CGFloat y = r.origin.y + [self simInset:r.size.height - h];
  if (k < 1 && _baselineAdjustment == UIBaselineAdjustmentAlignBaselines) y = r.origin.y + (r.size.height - full) / 2 + self.font.ascender * (1 - k);
  if (k < 1 && _baselineAdjustment == UIBaselineAdjustmentNone) y = r.origin.y + (r.size.height - full) / 2;
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextSaveGState(c);
  CGContextClipToRect(c, r);
  sr_context_draw_text(SIMContext(c), l, sr_point(r.origin.x, y));
  CGContextRestoreGState(c);
  sr_release(l);
}
- (NSString *)simAccessibilityRole { return @"staticText"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: self.text; }
- (void)dealloc {}  // its own, for apps that swap it
@end
