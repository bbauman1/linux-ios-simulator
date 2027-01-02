#import "UIKitPrivate.h"

// Sizes and colours measured on iOS 18.0, and on 27.2 where Now() is used.
static BOOL Now(void) { return SIMSystemVersion() >= 26; }
static UIView *Plain(UIView *into, CGFloat radius, UIColor *c) {
  UIView *v = [UIView new];
  v.userInteractionEnabled = NO;
  v.layer.cornerRadius = radius;
  v.backgroundColor = c;
  [into addSubview:v];
  return v;
}
static UIColor *Pair(UIColor *light, UIColor *dark) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light; }];
}
static void Shadow(UIView *v, CGFloat alpha, CGFloat radius, CGFloat y) { v.layer.shadowOpacity = alpha; v.layer.shadowRadius = radius; v.layer.shadowOffset = CGSizeMake(0, y); }

NSString *SIMFirstText(UIView *v) {
  if ([v isKindOfClass:[UILabel class]] && ((UILabel *)v).text.length) return ((UILabel *)v).text;
  for (UIView *s in v.subviews) { NSString *t = SIMFirstText(s); if (t) return t; }
  return nil;
}

// The white handle of a switch, a slider or a segmented control. On iOS 27 it turns into a larger clear lens under a finger.
// Measured with controls-light.mp4 of test-apps/14-glass-uikit.
@interface _UILensHandle : UIView
@property(nonatomic) BOOL lifted;
@end
@implementation _UILensHandle { @package UIView *_plain; SIMGlassView *_lens; CGSize _reach; }
- (instancetype)initWithReach:(CGSize)r radius:(CGFloat)radius {
  if ((self = [super initWithFrame:CGRectZero])) {
    _reach = r;
    self.userInteractionEnabled = NO;
    _plain = Plain(self, radius, UIColor.whiteColor);
    _plain.layer.cornerCurve = kCACornerCurveContinuous;
    if (!Now()) return self;
    _lens = [[SIMGlassView alloc] initWithKind:SR_GLASS_LENS];
    _lens.alpha = 0;
    [self addSubview:_lens];
  }
  return self;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect r = _lifted ? CGRectInset(self.bounds, -_reach.width, -_reach.height) : self.bounds;
  _plain.frame = _lens.frame = r;
  if (Now()) _plain.layer.cornerRadius = r.size.height / 2;
  [_lens layoutIfNeeded];
}
- (void)setLifted:(BOOL)l {
  if (l == _lifted || !Now()) return;
  _lifted = l;
  [self setNeedsLayout];
  [UIView animateWithSpringDuration:0.25 bounce:0 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
    [self layoutIfNeeded];
    self->_plain.alpha = l ? 0 : 1;
    self->_lens.alpha = l ? 1 : 0;
  } completion:nil];
}
@end

#pragma mark Switch

@implementation UISwitch { UIView *_track; _UILensHandle *_knob; }
- (UISwitchStyle)style { return UISwitchStyleSliding; }
- (CGSize)simSize { return Now() ? CGSizeMake(63, 28) : CGSizeMake(51, 31); }
- (instancetype)initWithFrame:(CGRect)f {
  CGSize s = [self simSize];
  if ((self = [super initWithFrame:CGRectMake(f.origin.x, f.origin.y, s.width, s.height)])) {
    _track = Plain(self, s.height / 2, nil);
    _knob = [[_UILensHandle alloc] initWithReach:CGSizeMake(10.5, 7) radius:(s.height - 4) / 2];
    [self addSubview:_knob];
    if (!Now()) Shadow(_knob->_plain, 0.15, 4, 3);
    [self simUpdate];
  }
  return self;
}
- (void)setFrame:(CGRect)f { f.size = [self simSize]; [super setFrame:f]; }
- (void)setBounds:(CGRect)b { b.size = [self simSize]; [super setBounds:b]; }
- (void)simUpdate {
  UIColor *off = Pair([UIColor colorWithRed:120 / 255.0 green:120 / 255.0 blue:128 / 255.0 alpha:0.16], [UIColor colorWithRed:120 / 255.0 green:120 / 255.0 blue:128 / 255.0 alpha:0.32]);
  if (Now()) off = UIColor.tertiaryLabelColor;
  _track.backgroundColor = _on ? _onTintColor ?: UIColor.systemGreenColor : off;
  _knob->_plain.backgroundColor = _thumbTintColor ?: UIColor.whiteColor;
  self.alpha = self.enabled ? 1 : 0.5;
  CGSize s = [self simSize];
  _track.frame = CGRectMake(0, 0, s.width, s.height);
  CGFloat w = Now() ? 37 : 27;
  _knob.frame = CGRectMake(_on != self.simRTL ? s.width - 2 - w : 2, 2, w, s.height - 4);
}
- (void)setOn:(BOOL)on { [self setOn:on animated:NO]; }
- (void)setOn:(BOOL)on animated:(BOOL)a { _on = on; if (a && self.window) [UIView animateWithDuration:0.25 animations:^{ [self simUpdate]; }]; else [self simUpdate]; }
- (void)setOnTintColor:(UIColor *)c { _onTintColor = c; [self simUpdate]; }
- (void)setThumbTintColor:(UIColor *)c { _thumbTintColor = c; [self simUpdate]; }
- (void)simStateChanged { [super simStateChanged]; self.alpha = self.enabled ? 1 : 0.5; _knob.lifted = self.highlighted; }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  BOOL flip = self.touchInside && self.enabled;
  [super touchesEnded:t withEvent:e];
  if (!flip) return;
  [self setOn:!_on animated:YES];
  [self simValueChanged];
}
- (UIEdgeInsets)alignmentRectInsets { return UIEdgeInsetsMake(0, 0, 0, 2); }
- (CGSize)intrinsicContentSize { CGSize s = [self simSize]; return CGSizeMake(s.width - 2, s.height); }
- (CGSize)sizeThatFits:(CGSize)z { return [self simSize]; }
- (NSString *)simAccessibilityRole { return @"checkBox"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
// Named after the row it is in.
- (NSString *)accessibilityLabel {
  if (super.accessibilityLabel) return super.accessibilityLabel;
  UIView *c = self.superview;
  while (c && ![c isKindOfClass:[UITableViewCell class]]) c = c.superview;
  return c ? SIMFirstText(((UITableViewCell *)c).contentView) : nil;
}
- (NSString *)accessibilityValue { return _on ? @"1" : @"0"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

#pragma mark Slider

@implementation UISliderTick
+ (instancetype)tickWithPosition:(float)p title:(NSString *)t image:(UIImage *)i { UISliderTick *k = [self new]; k->_position = p; k.title = t; k.image = i; return k; }
- (id)copyWithZone:(NSZone *)z { return [UISliderTick tickWithPosition:_position title:_title image:_image]; }
- (BOOL)isEqual:(UISliderTick *)o { return [o isKindOfClass:[UISliderTick class]] && o.position == _position && (o.title == _title || [o.title isEqual:_title]) && (o.image == _image || [o.image isEqual:_image]); }
- (NSUInteger)hash { return (NSUInteger)(_position * 1000); }
@end
@implementation UISliderTrackConfiguration
- (instancetype)init { if ((self = [super init])) { _ticks = @[]; _minimumEnabledValue = -INFINITY; _maximumEnabledValue = INFINITY; _neutralValue = -INFINITY; } return self; }
+ (instancetype)configurationWithTicks:(NSArray *)t { UISliderTrackConfiguration *c = [self new]; c->_ticks = [t copy]; return c; }
+ (instancetype)configurationWithNumberOfTicks:(NSInteger)n {
  NSMutableArray *a = [NSMutableArray new];
  for (NSInteger i = 0; i < n; i++) [a addObject:[UISliderTick tickWithPosition:n > 1 ? (float)i / (n - 1) : 0 title:nil image:nil]];
  return [self configurationWithTicks:a];
}
- (id)copyWithZone:(NSZone *)z {
  UISliderTrackConfiguration *c = [UISliderTrackConfiguration configurationWithTicks:_ticks];
  c.allowsTickValuesOnly = _allowsTickValuesOnly; c.neutralValue = _neutralValue; c.minimumEnabledValue = _minimumEnabledValue; c.maximumEnabledValue = _maximumEnabledValue;
  return c;
}
- (BOOL)isEqual:(UISliderTrackConfiguration *)o {
  return [o isKindOfClass:[UISliderTrackConfiguration class]] && o.allowsTickValuesOnly == _allowsTickValuesOnly && o.neutralValue == _neutralValue && o.minimumEnabledValue == _minimumEnabledValue && o.maximumEnabledValue == _maximumEnabledValue && [o.ticks isEqual:_ticks];
}
- (NSUInteger)hash { return _ticks.count; }
@end
@implementation UISlider { NSMutableArray<UIView *> *_marks; UIView *_low, *_high; _UILensHandle *_thumb; CGFloat _grab; NSMutableDictionary<NSNumber *, UIImage *> *_images; UIImageView *_picture, *_lowPicture, *_highPicture, *_least, *_most; }
- (UIBehavioralStyle)behavioralStyle { return UIBehavioralStylePad; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _maximumValue = 1;
    _continuous = YES;
    CGFloat t = Now() ? 6 : 4;
    _high = Plain(self, t / 2, nil);
    _low = Plain(self, t / 2, nil);
    _thumb = [[_UILensHandle alloc] initWithReach:CGSizeMake(10.5, 7) radius:Now() ? 12 : 13.5];
    [self addSubview:_thumb];
    Shadow(_thumb->_plain, 0.13, Now() ? 5 : 6, Now() ? 0 : 3);
    [self tintColorDidChange];
  }
  return self;
}
- (void)tintColorDidChange {
  [super tintColorDidChange];
  _low.backgroundColor = _minimumTrackTintColor ?: self.tintColor;
  _high.backgroundColor = _maximumTrackTintColor ?: Now() ? Pair([UIColor colorWithWhite:0 alpha:0.1], [UIColor colorWithWhite:1 alpha:0.1]) : UIColor.systemFillColor;
  _thumb->_plain.backgroundColor = _thumbTintColor ?: UIColor.whiteColor;
}
- (void)setMinimumTrackTintColor:(UIColor *)c { _minimumTrackTintColor = c; [self tintColorDidChange]; }
- (void)setMaximumTrackTintColor:(UIColor *)c { _maximumTrackTintColor = c; [self tintColorDidChange]; }
- (void)setSliderStyle:(UISliderStyle)s { _sliderStyle = s; _thumb.hidden = s == UISliderStyleThumbless || self.currentThumbImage; [self setNeedsLayout]; }
- (void)setTrackConfiguration:(UISliderTrackConfiguration *)c {
  _trackConfiguration = [c copy];
  [_marks makeObjectsPerformSelector:@selector(removeFromSuperview)];
  _marks = [NSMutableArray new];
  for (UISliderTick *t in c.ticks) {
    UIView *m;
    if (t.image) { m = [[UIImageView alloc] initWithImage:t.image]; m.tintColor = UIColor.secondaryLabelColor; }
    else if (t.title.length) { UILabel *l = [UILabel new]; l.text = t.title; l.font = [UIFont systemFontOfSize:11]; l.textColor = UIColor.secondaryLabelColor; [l sizeToFit]; m = l; }
    else { m = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 3)]; m.layer.cornerRadius = 1.5; m.backgroundColor = UIColor.tertiaryLabelColor; }
    m.isAccessibilityElement = NO;
    m.userInteractionEnabled = NO;
    [self insertSubview:m belowSubview:_high];
    [_marks addObject:m];
  }
  if (c) self.value = [self simReachable:_value];
  [self setNeedsLayout];
}
// The nearest value that a finger can choose.
- (float)simReachable:(float)v {
  UISliderTrackConfiguration *c = _trackConfiguration;
  if (!c) return v;
  float low = MAX(_minimumValue, c.minimumEnabledValue), high = MIN(_maximumValue, c.maximumEnabledValue);
  v = MAX(low, MIN(high, v));
  if (!c.allowsTickValuesOnly) return v;
  float best = v, far = INFINITY;
  for (UISliderTick *t in c.ticks) {
    float at = _minimumValue + t.position * (_maximumValue - _minimumValue);
    if (at < low - 1e-6f || at > high + 1e-6f) continue;
    if (fabsf(at - v) < far) { far = fabsf(at - v); best = at; }
  }
  return best;
}
- (void)setThumbTintColor:(UIColor *)c { _thumbTintColor = c; [self tintColorDidChange]; }
- (void)setValue:(float)v { _value = MAX(_minimumValue, MIN(_maximumValue, v)); [self setNeedsLayout]; }
- (void)setValue:(float)v animated:(BOOL)a {
  self.value = v;
  if (a) [UIView animateWithDuration:0.25 animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }];
}
- (void)setMinimumValue:(float)v { _minimumValue = v; _maximumValue = MAX(v, _maximumValue); self.value = _value; }
- (void)setMaximumValue:(float)v { _maximumValue = v; _minimumValue = MIN(v, _minimumValue); self.value = _value; }
// 1000, 2000 and 3000 plus the state for the thumb and the two tracks. Other states fall back to the normal one.
- (UIImage *)simImage:(NSInteger)kind for:(UIControlState)s { return _images[@(kind + (NSInteger)s)]; }
- (UIImage *)simCurrent:(NSInteger)kind {
  UIControlState s = !self.enabled ? UIControlStateDisabled : self.tracking || self.highlighted ? UIControlStateHighlighted : UIControlStateNormal;
  return [self simImage:kind for:s] ?: [self simImage:kind for:UIControlStateNormal];
}
- (void)simSet:(UIImage *)i kind:(NSInteger)kind for:(UIControlState)s {
  if (!_images) _images = [NSMutableDictionary new];
  _images[@(kind + (NSInteger)s)] = i;
  [self simShowImages];
}
- (UIImageView *)simShow:(UIImage *)i in:(UIImageView *)v above:(UIView *)plain {
  if (i && !v) { v = [UIImageView new]; [self insertSubview:v aboveSubview:plain]; }
  v.image = i;
  v.hidden = !i;
  return v;
}
- (void)simShowImages {
  _picture = [self simShow:self.currentThumbImage in:_picture above:_thumb];
  _lowPicture = [self simShow:self.currentMinimumTrackImage in:_lowPicture above:_low];
  _highPicture = [self simShow:self.currentMaximumTrackImage in:_highPicture above:_high];
  _thumb.hidden = self.currentThumbImage != nil || _sliderStyle == UISliderStyleThumbless;
  _low.hidden = self.currentMinimumTrackImage != nil;
  _high.hidden = self.currentMaximumTrackImage != nil;
  [self setNeedsLayout];
}
- (void)setEnabled:(BOOL)e { [super setEnabled:e]; self.alpha = e ? 1 : 0.5; if (_images) [self simShowImages]; }
- (void)setThumbImage:(UIImage *)i forState:(UIControlState)s { [self simSet:i kind:1000 for:s]; }
- (void)setMinimumTrackImage:(UIImage *)i forState:(UIControlState)s { [self simSet:i kind:2000 for:s]; }
- (void)setMaximumTrackImage:(UIImage *)i forState:(UIControlState)s { [self simSet:i kind:3000 for:s]; }
- (UIImage *)thumbImageForState:(UIControlState)s { return [self simImage:1000 for:s]; }
- (UIImage *)minimumTrackImageForState:(UIControlState)s { return [self simImage:2000 for:s]; }
- (UIImage *)maximumTrackImageForState:(UIControlState)s { return [self simImage:3000 for:s]; }
- (UIImage *)currentThumbImage { return [self simCurrent:1000]; }
- (UIImage *)currentMinimumTrackImage { return [self simCurrent:2000]; }
- (UIImage *)currentMaximumTrackImage { return [self simCurrent:3000]; }
- (void)setMinimumValueImage:(UIImage *)i { _minimumValueImage = i; _least = [self simShow:i in:_least above:_high]; [self setNeedsLayout]; }
- (void)setMaximumValueImage:(UIImage *)i { _maximumValueImage = i; _most = [self simShow:i in:_most above:_high]; [self setNeedsLayout]; }
- (CGRect)minimumValueImageRectForBounds:(CGRect)b { CGSize s = _minimumValueImage.size; return CGRectMake(b.origin.x, CGRectGetMidY(b) - s.height / 2, s.width, s.height); }
- (CGRect)maximumValueImageRectForBounds:(CGRect)b { CGSize s = _maximumValueImage.size; return CGRectMake(CGRectGetMaxX(b) - s.width, CGRectGetMidY(b) - s.height / 2, s.width, s.height); }
// The gap beside the images is from memory.
- (CGRect)trackRectForBounds:(CGRect)b {
  CGFloat t = Now() ? 6 : 4, in = Now() ? 0 : 1, l = in, r = in;
  if (_minimumValueImage) l += CGRectGetMaxX([self minimumValueImageRectForBounds:b]) - b.origin.x + 14;
  if (_maximumValueImage) r += CGRectGetMaxX(b) - [self maximumValueImageRectForBounds:b].origin.x + 14;
  return CGRectMake(b.origin.x + l, CGRectGetMidY(b) + in - t / 2, MAX(0, b.size.width - l - r), t);
}
- (CGRect)thumbRectForBounds:(CGRect)b trackRect:(CGRect)t value:(float)v {
  CGSize k = [self simThumb];
  CGFloat in = Now() ? 0 : 1, f = _maximumValue > _minimumValue ? (v - _minimumValue) / (_maximumValue - _minimumValue) : 0;
  return CGRectMake(t.origin.x - in + (t.size.width + 2 * in - k.width) * f, CGRectGetMidY(b) - k.height / 2, k.width, k.height);
}
- (CGSize)simThumb { if (self.currentThumbImage) return self.currentThumbImage.size; return Now() ? CGSizeMake(37, 24) : CGSizeMake(27, 27); }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUISlider]; }]; }
- (void)simPlaceUISlider {
  [super layoutSubviews];
  CGRect b = self.bounds, t = [self trackRectForBounds:b], k = [self thumbRectForBounds:b trackRect:t value:_value];
  _thumb.frame = _picture.frame = k;
  _high.frame = t;
  _low.frame = CGRectMake(t.origin.x, t.origin.y, MAX(0, CGRectGetMidX(k) - t.origin.x), t.size.height);
  float zero = _trackConfiguration.neutralValue;
  if (_trackConfiguration && zero > _minimumValue) {
    // The color runs from the neutral value to the thumb.
    CGFloat from = CGRectGetMidX([self thumbRectForBounds:b trackRect:t value:MIN(zero, _maximumValue)]), to = CGRectGetMidX(k);
    _low.frame = CGRectMake(MIN(from, to), t.origin.y, fabs(to - from), t.size.height);
  }
  // The marks are under the track. Dots are measured on iOS 27.2; titles and images are from memory.
  [_marks enumerateObjectsUsingBlock:^(UIView *m, NSUInteger i, BOOL *stop) {
    float at = self->_minimumValue + self->_trackConfiguration.ticks[i].position * (self->_maximumValue - self->_minimumValue);
    m.center = CGPointMake(CGRectGetMidX([self thumbRectForBounds:b trackRect:t value:at]), CGRectGetMaxY(t) + (self->_trackConfiguration.ticks[i].image || self->_trackConfiguration.ticks[i].title.length ? 6 : 4) + m.bounds.size.height / 2);
  }];
  _low.layer.cornerRadius = _high.layer.cornerRadius = t.size.height / 2;
  // Track images keep their own height.
  CGFloat mid = CGRectGetMidY(t), l = _lowPicture.image.size.height, r = _highPicture.image.size.height;
  _lowPicture.frame = CGRectMake(t.origin.x, mid - l / 2, _low.frame.size.width, l);
  _highPicture.frame = CGRectMake(t.origin.x, mid - r / 2, t.size.width, r);
  _least.frame = [self minimumValueImageRectForBounds:b];
  _most.frame = [self maximumValueImageRectForBounds:b];
}
// On iOS 18 it takes 33 points in a row of a stack view, but only 30 in a column or by itself. All measured.
- (UIEdgeInsets)alignmentRectInsets { UIView *s = self.superview; return !Now() && !([s isKindOfClass:[UIStackView class]] && ((UIStackView *)s).axis == UILayoutConstraintAxisHorizontal) ? UIEdgeInsetsMake(5.0 / 3, 0, 4.0 / 3, 0) : UIEdgeInsetsZero; }
- (CGSize)intrinsicContentSize { UIEdgeInsets i = self.alignmentRectInsets; return CGSizeMake(UIViewNoIntrinsicMetric, (Now() ? 34 : 33) - i.top - i.bottom); }
- (void)didMoveToSuperview { [super didMoveToSuperview]; [self invalidateIntrinsicContentSize]; }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, Now() ? 34 : 33); }
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  CGPoint p = [t locationInView:self];
  if (_sliderStyle != UISliderStyleThumbless && !CGRectContainsPoint(CGRectInset(_thumb.frame, -12, -12), p)) return NO;
  _grab = p.x - CGRectGetMidX(_thumb.frame);
  _thumb.lifted = YES;
  return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  CGRect track = [self trackRectForBounds:self.bounds];
  CGFloat from = CGRectGetMidX([self thumbRectForBounds:self.bounds trackRect:track value:_minimumValue]), to = CGRectGetMidX([self thumbRectForBounds:self.bounds trackRect:track value:_maximumValue]);
  CGFloat f = to > from ? ([self simAcross:[t locationInView:self].x - _grab] - from) / (to - from) : 0;
  float was = _value;
  self.value = [self simReachable:_minimumValue + (float)MAX(0, MIN(1, f)) * (_maximumValue - _minimumValue)];
  if (_continuous && was != _value) [self simValueChanged];
  return YES;
}
- (void)cancelTrackingWithEvent:(UIEvent *)e { [super cancelTrackingWithEvent:e]; _thumb.lifted = NO; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { _thumb.lifted = NO; if (!_continuous) [self simValueChanged]; }
// The page doesn't scroll while the thumb is held.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { return g.view == self || !self.tracking; }
- (CGRect)simAccessibilityRect { CGRect b = self.bounds; return Now() ? b : CGRectMake(-2, 5.0 / 3, b.size.width + 4, 31); }
- (NSString *)simAccessibilityRole { return @"slider"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"%g", _value]; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

#pragma mark Stepper

@interface _UIStepperButton : UIControl
@property(nonatomic) UIImageView *glyph;
@end
@implementation _UIStepperButton
- (void)layoutSubviews { [super layoutSubviews]; _glyph.frame = self.bounds; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSArray *)simAccessibilityChildren { return @[]; }
- (void)simStateChanged {
  [super simStateChanged];
  _glyph.tintColor = self.enabled ? UIColor.labelColor : Now() ? UIColor.tertiaryLabelColor : [UIColor.labelColor colorWithAlphaComponent:0.5];
  self.backgroundColor = self.highlighted ? UIColor.tertiarySystemFillColor : nil;
}
@end
@implementation UIStepper { _UIStepperButton *_minus, *_plus; UIView *_line; NSTimer *_repeat; NSMutableDictionary<NSNumber *, UIImage *> *_ups, *_downs, *_behinds, *_dividers; UIImageView *_behind, *_divider; UIColor *_usual; }
- (void)setIncrementImage:(UIImage *)i forState:(UIControlState)s { if (!_ups) _ups = [NSMutableDictionary new]; _ups[@(s)] = i; [self simUpdate]; }
- (void)setDecrementImage:(UIImage *)i forState:(UIControlState)s { if (!_downs) _downs = [NSMutableDictionary new]; _downs[@(s)] = i; [self simUpdate]; }
- (void)setBackgroundImage:(UIImage *)i forState:(UIControlState)s { if (!_behinds) _behinds = [NSMutableDictionary new]; _behinds[@(s)] = i; [self simUpdate]; }
- (UIImage *)backgroundImageForState:(UIControlState)s { return _behinds[@(s)] ?: s ? _behinds[@0] : nil; }
- (void)setDividerImage:(UIImage *)i forLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r { if (!_dividers) _dividers = [NSMutableDictionary new]; _dividers[@(l << 32 | r)] = i; [self simUpdate]; }
- (UIImage *)dividerImageForLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r { return _dividers[@(l << 32 | r)] ?: _dividers[@0]; }
- (void)simShowPictures {
  UIImage *behind = [self backgroundImageForState:self.state], *divider = _dividers[@0];
  if (behind && !_behind) { _behind = [UIImageView new]; [self insertSubview:_behind atIndex:0]; _usual = self.backgroundColor; self.backgroundColor = nil; }
  if (!behind && _behind) { [_behind removeFromSuperview]; _behind = nil; self.backgroundColor = _usual; }
  _behind.image = behind; _behind.frame = CGRectMake(0, 0, 94, 32);
  if (divider && !_divider) { _divider = [UIImageView new]; [self addSubview:_divider]; }
  _divider.image = divider; _divider.frame = CGRectMake(47 - divider.size.width / 2, 0, divider.size.width, 32);
  _line.hidden = divider != nil;
}
- (UIImage *)incrementImageForState:(UIControlState)s { return _ups[@(s)] ?: s ? _ups[@0] : nil; }
- (UIImage *)decrementImageForState:(UIControlState)s { return _downs[@(s)] ?: s ? _downs[@0] : nil; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:CGRectMake(f.origin.x, f.origin.y, 94, 32)])) {
    _maximumValue = 100; _stepValue = 1; _continuous = _autorepeat = YES;
    self.backgroundColor = Now() ? Pair([UIColor colorWithRed:60 / 255.0 green:60 / 255.0 blue:67 / 255.0 alpha:0.08], [UIColor colorWithRed:235 / 255.0 green:235 / 255.0 blue:245 / 255.0 alpha:0.08]) : UIColor.tertiarySystemFillColor;
    self.layer.cornerRadius = Now() ? 16 : 8;
    self.clipsToBounds = YES;
    for (int i = 0; i < 2; i++) {
      _UIStepperButton *b = [_UIStepperButton new];
      b.glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:i ? @"plus" : @"minus"]];
      b.glyph.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:Now() ? 15 : 17 weight:Now() ? UIImageSymbolWeightBold : UIImageSymbolWeightRegular];
      b.glyph.contentMode = UIViewContentModeCenter;
      [b addSubview:b.glyph];
      b.accessibilityLabel = i ? @"Increment" : @"Decrement";
      b.accessibilityIdentifier = i ? @"add" : @"remove";  // their labels in UI tests on iOS 18
      [b addTarget:self action:i ? @selector(simUp) : @selector(simDown) forControlEvents:UIControlEventTouchDown];
      [b addTarget:self action:@selector(simStopRepeat) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
      [self addSubview:b];
      if (i) _plus = b; else _minus = b;
    }
    _line = Plain(self, 0, Now() ? UIColor.separatorColor : UIColor.systemFillColor);
    [self simUpdate];
  }
  return self;
}
- (void)setFrame:(CGRect)f { f.size = CGSizeMake(94, 32); [super setFrame:f]; }
- (void)setAccessibilityIdentifier:(NSString *)i {
  [super setAccessibilityIdentifier:i];
  _minus.accessibilityIdentifier = i ? [i stringByAppendingString:@"-Decrement"] : nil;
  _plus.accessibilityIdentifier = i ? [i stringByAppendingString:@"-Increment"] : nil;
}
// All of it fades when it is off, and the sides keep the looks of their limits.
- (void)simUpdate { self.alpha = self.enabled ? 1 : 0.5; _minus.enabled = (_wraps || _value > _minimumValue); _plus.enabled = (_wraps || _value < _maximumValue); [_minus simStateChanged]; [_plus simStateChanged];
  if (_ups) _plus.glyph.image = [self incrementImageForState:_plus.state] ?: [UIImage systemImageNamed:@"plus"];
  if (_behinds || _dividers) [self simShowPictures];
  if (_downs) _minus.glyph.image = [self decrementImageForState:_minus.state] ?: [UIImage systemImageNamed:@"minus"];
}
- (void)simStateChanged { [super simStateChanged]; [self simUpdate]; }
- (void)setValue:(double)v { _value = MAX(_minimumValue, MIN(_maximumValue, v)); [self simUpdate]; }
- (void)setMinimumValue:(double)v { _minimumValue = v; _maximumValue = MAX(v, _maximumValue); self.value = _value; }
- (void)setMaximumValue:(double)v { _maximumValue = v; _minimumValue = MIN(v, _minimumValue); self.value = _value; }
- (void)setWraps:(BOOL)w { _wraps = w; [self simUpdate]; }
- (void)simStep:(double)d {
  double v = _value + d, was = _value;
  if (_wraps) { if (v > _maximumValue) v = _minimumValue; if (v < _minimumValue) v = _maximumValue; }
  self.value = v;
  if (was != _value && _continuous) [self simValueChanged];
}
- (void)simHold:(double)d {
  [self simStep:d];
  if (!_autorepeat) return;
  __weak UIStepper *me = self;
  [_repeat invalidate];
  _repeat = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) { if (!me) [t invalidate]; [me simStep:d]; }];
}
- (void)simUp { [self simHold:_stepValue]; }
- (void)simDown { [self simHold:-_stepValue]; }
- (void)simStopRepeat { [_repeat invalidate]; _repeat = nil; if (!_continuous) [self simValueChanged]; }
- (void)dealloc { [_repeat invalidate]; }
- (CGSize)intrinsicContentSize { return CGSizeMake(94, 32); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(94, 32); }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIStepper]; }]; }
- (void)simPlaceUIStepper {
  [super layoutSubviews];
  _minus.frame = CGRectMake(0, 0, Now() ? 47 : 46.5, 32);
  _plus.frame = CGRectMake(Now() ? 47 : 47.5, 0, Now() ? 47 : 46.5, 32);
  _line.frame = CGRectMake(46.5, Now() ? 4 : 7, 1, Now() ? 24 : 18);
}
- (NSArray *)simAccessibilityChildren { return @[ _minus, _plus ]; }
@end

#pragma mark Segments

@interface UISegment : UIView
@property(nonatomic) CGFloat width;  // 0 shares what is left
@property(nonatomic) CGSize shift;
@property(nonatomic) UIOffset move;  // from the kind of segment
@property(nonatomic, weak) UISegmentedControl *owner;
@property(nonatomic) UILabel *label;
@property(nonatomic) UIImageView *image;
@property(nonatomic) UIImage *picture;  // as it was given
@property(nonatomic) BOOL on, off;  // off: disabled
@property(nonatomic) UIAction *action;
@end
@implementation UISegment
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = _label.intrinsicContentSize, b = self.bounds.size;
  CGFloat k = UIScreen.mainScreen.scale, w = MIN(s.width, MAX(0, b.width - 12));  // a shortened title stays 6 points from the edges
  _label.frame = CGRectMake(round((b.width - w) / 2 * k) / k, round((b.height - s.height) / 2 * k) / k, w, s.height);
  _image.frame = self.bounds;
  if (_move.horizontal || _move.vertical) { _label.frame = CGRectOffset(_label.frame, _move.horizontal, _move.vertical); _image.frame = CGRectOffset(_image.frame, _move.horizontal, _move.vertical); }
  if (_shift.width || _shift.height) { _label.frame = CGRectOffset(_label.frame, _shift.width, _shift.height); _image.frame = CGRectOffset(_image.frame, _shift.width, _shift.height); }
}
- (UIFont *)simFont:(BOOL)on { return [UIFont systemFontOfSize:_owner.simOnGlass ? 15 : 13 weight:_owner.simOnGlass ? UIFontWeightRegular : on ? UIFontWeightSemibold : Now() ? UIFontWeightMedium : UIFontWeightRegular]; }
- (void)simUpdate {
  _label.font = [self simFont:_on];
  _label.textColor = _image.tintColor = _off ? UIColor.tertiaryLabelColor : UIColor.labelColor;
  NSMutableDictionary *a = [NSMutableDictionary dictionaryWithDictionary:[_owner titleTextAttributesForState:UIControlStateNormal] ?: @{}];
  if (_on || _off) [a addEntriesFromDictionary:[_owner titleTextAttributesForState:_off ? UIControlStateDisabled : UIControlStateSelected] ?: @{}];
  if (a[NSFontAttributeName]) _label.font = a[NSFontAttributeName];
  if (a[NSForegroundColorAttributeName]) _label.textColor = _image.tintColor = a[NSForegroundColorAttributeName];
  [self setNeedsLayout];
}
- (NSString *)simAccessibilityRole { return @"radioButton"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: _label.text; }
- (NSString *)accessibilityValue { return _on ? @"1" : @"0"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end
@implementation UISegmentedControl { NSMutableArray<UIImageView *> *_troughs; UIOffset _moves[5]; NSMutableDictionary<NSNumber *, UIImage *> *_dividers; NSMutableArray<UISegment *> *_segments; NSMutableArray<UIView *> *_lines; _UILensHandle *_pill; NSInteger _pressed; CGFloat _dragFrom, _dragged, _grabbed; BOOL _dragging; NSMutableDictionary *_attributes, *_backs; UIImageView *_back, *_front; BOOL _noLines; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _segments = [NSMutableArray new]; _lines = [NSMutableArray new];
    _selectedSegmentIndex = _pressed = UISegmentedControlNoSegment;
    _troughs = [NSMutableArray new];
    self.layer.cornerRadius = Now() ? 16 : 9;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    _pill = [[_UILensHandle alloc] initWithReach:CGSizeMake(9, 5) radius:Now() ? 14 : 7];
    [self addSubview:_pill];
    if (!Now()) Shadow(_pill->_plain, 0.12, 4, 3);
    _pill.hidden = YES;
    self.selectedSegmentTintColor = nil;
  }
  return self;
}
- (instancetype)initWithItems:(NSArray *)items {
  if ((self = [self initWithFrame:CGRectZero])) {
    for (id i in items) if ([i isKindOfClass:[UIImage class]]) [self insertSegmentWithImage:i atIndex:_segments.count animated:NO]; else [self insertSegmentWithTitle:i atIndex:_segments.count animated:NO];
    self.bounds = (CGRect){CGPointZero, self.intrinsicContentSize};
  }
  return self;
}
- (instancetype)initWithFrame:(CGRect)f actions:(NSArray<UIAction *> *)as {
  if ((self = [self initWithFrame:f])) for (UIAction *a in as) {
    if (a.image) [self insertSegmentWithImage:a.image atIndex:_segments.count animated:NO]; else [self insertSegmentWithTitle:a.title atIndex:_segments.count animated:NO];
    _segments.lastObject.action = a;
  }
  return self;
}
- (void)setSimOnGlass:(BOOL)g {
  if (g == _simOnGlass) return;
  _simOnGlass = g;
  [self simFillTrough];
  self.selectedSegmentTintColor = _selectedSegmentTintColor;
  for (UISegment *s in _segments) [s simUpdate];
  [self setNeedsLayout];
}
- (void)setSelectedSegmentTintColor:(UIColor *)c {
  _selectedSegmentTintColor = c;
  _pill->_plain.backgroundColor = c ?: Pair(UIColor.whiteColor, [UIColor colorWithRed:0.85 green:0.85 blue:0.89 alpha:1 / 3.0]);
}
- (NSUInteger)numberOfSegments { return _segments.count; }
// As on iOS, an image view for each segment comes first among the subviews, and apps hide those to lose the gray. Here the first
// one is gray from end to end. backgroundColor is the app's alone.
- (void)simFillTrough {
  while (_troughs.count > _segments.count) { [_troughs.lastObject removeFromSuperview]; [_troughs removeLastObject]; }
  while (_troughs.count < _segments.count) {
    UIImageView *v = [UIImageView new];
    v.layer.cornerCurve = kCACornerCurveContinuous;
    [self insertSubview:v atIndex:_troughs.count];
    [_troughs addObject:v];
  }
  _troughs.firstObject.backgroundColor = _simOnGlass || _back.image ? nil : UIColor.tertiarySystemFillColor;
}
- (void)simInsertSegment:(UISegment *)s at:(NSUInteger)i {
  s.userInteractionEnabled = NO;
  s.owner = self;
  [_segments insertObject:s atIndex:MIN(i, _segments.count)];
  [self simFillTrough];
  [self addSubview:s];
  if (_selectedSegmentIndex >= (NSInteger)i) _selectedSegmentIndex++;
  if (_segments.count > 1) { UIView *l = Plain(self, 0.5, UIColor.systemFillColor); [_lines addObject:l]; }
  [s simUpdate];
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)insertSegmentWithTitle:(NSString *)t atIndex:(NSUInteger)i animated:(BOOL)a {
  UISegment *s = [UISegment new];
  s.label = [UILabel new];
  s.label.text = t;
  [s addSubview:s.label];
  [self simInsertSegment:s at:i];
}
- (void)insertSegmentWithImage:(UIImage *)m atIndex:(NSUInteger)i animated:(BOOL)a {
  UISegment *s = [UISegment new];
  s.picture = m;
  s.image = [[UIImageView alloc] initWithImage:SIMTinted(m)];
  s.image.contentMode = UIViewContentModeCenter;
  s.accessibilityLabel = m.accessibilityLabel;
  [s addSubview:s.image];
  [self simInsertSegment:s at:i];
}
- (void)removeSegmentAtIndex:(NSUInteger)i animated:(BOOL)a {
  if (i >= _segments.count) return;
  [_segments[i] removeFromSuperview];
  [_segments removeObjectAtIndex:i];
  [self simFillTrough];
  [_lines.lastObject removeFromSuperview];
  if (_lines.count) [_lines removeLastObject];
  if (_selectedSegmentIndex == (NSInteger)i) _selectedSegmentIndex = UISegmentedControlNoSegment; else if (_selectedSegmentIndex > (NSInteger)i) _selectedSegmentIndex--;
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)removeAllSegments { while (_segments.count) [self removeSegmentAtIndex:0 animated:NO]; }
- (void)setTitle:(NSString *)t forSegmentAtIndex:(NSUInteger)i {
  if (!_segments[i].label) { UISegment *s = _segments[i]; [s.image removeFromSuperview]; s.image = nil; s.picture = nil; s.label = [UILabel new]; [s addSubview:s.label]; [s simUpdate]; }
  _segments[i].label.text = t; [_segments[i] setNeedsLayout]; [self invalidateIntrinsicContentSize]; }
- (void)setImage:(UIImage *)m forSegmentAtIndex:(NSUInteger)i {
  UISegment *s = _segments[i];
  [s.label removeFromSuperview]; s.label = nil;
  if (!s.image) { s.image = [UIImageView new]; s.image.contentMode = UIViewContentModeCenter; [s addSubview:s.image]; }
  s.picture = m; s.image.image = SIMTinted(m);
  s.accessibilityLabel = m.accessibilityLabel;
  [s simUpdate];
  [self invalidateIntrinsicContentSize];
}
- (UIImage *)imageForSegmentAtIndex:(NSUInteger)i { return _segments[i].picture; }
- (void)setWidth:(CGFloat)w forSegmentAtIndex:(NSUInteger)i { _segments[i].width = w; [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; }
- (void)setContentOffset:(CGSize)o forSegmentAtIndex:(NSUInteger)i { _segments[i].shift = o; [_segments[i] setNeedsLayout]; }
- (CGSize)contentOffsetForSegmentAtIndex:(NSUInteger)i { return _segments[i].shift; }
- (CGFloat)widthForSegmentAtIndex:(NSUInteger)i { return _segments[i].width; }
- (void)setApportionsSegmentWidthsByContent:(BOOL)a { _apportionsSegmentWidthsByContent = a; [self setNeedsLayout]; }
- (void)insertSegmentWithAction:(UIAction *)a atIndex:(NSUInteger)i animated:(BOOL)animated {
  if (a.image) [self insertSegmentWithImage:a.image atIndex:i animated:animated]; else [self insertSegmentWithTitle:a.title atIndex:i animated:animated];
  _segments[MIN(i, _segments.count - 1)].action = a;
}
- (void)setAction:(UIAction *)a forSegmentAtIndex:(NSUInteger)i {
  if (a.image) [self setImage:a.image forSegmentAtIndex:i]; else [self setTitle:a.title forSegmentAtIndex:i];
  _segments[i].action = a;
}
- (UIAction *)actionForSegmentAtIndex:(NSUInteger)i { return _segments[i].action; }
- (NSInteger)segmentIndexForActionIdentifier:(NSString *)n {
  for (NSUInteger i = 0; i < _segments.count; i++) if ([_segments[i].action.identifier isEqual:n]) return (NSInteger)i;
  return UISegmentedControlNoSegment;
}
- (void)setTitleTextAttributes:(NSDictionary *)a forState:(UIControlState)s {
  if (!_attributes) _attributes = [NSMutableDictionary new];
  _attributes[@(s)] = [a copy];
  for (UISegment *g in _segments) [g simUpdate];
  [self invalidateIntrinsicContentSize];
}
- (NSDictionary *)titleTextAttributesForState:(UIControlState)s { return _attributes[@(s)]; }
- (void)setBackgroundImage:(UIImage *)m forState:(UIControlState)s barMetrics:(UIBarMetrics)metrics {
  if (metrics != UIBarMetricsDefault) return;
  if (!_backs) _backs = [NSMutableDictionary new];
  _backs[@(s)] = m;
  if (s == UIControlStateNormal) {
    if (m && !_back) { _back = [UIImageView new]; [self insertSubview:_back atIndex:_troughs.count]; }
    _back.image = m;
    [self simFillTrough];
  } else if (s == UIControlStateSelected) {
    if (m && !_front) { _front = [UIImageView new]; [self insertSubview:_front aboveSubview:_pill]; }
    _front.image = m;
  }
  [self setNeedsLayout];
}
- (UIImage *)backgroundImageForState:(UIControlState)s barMetrics:(UIBarMetrics)m { return _backs[@(s)]; }
- (void)setContentPositionAdjustment:(UIOffset)o forSegmentType:(UISegmentedControlSegment)t barMetrics:(UIBarMetrics)m { if (m == UIBarMetricsDefault && t >= 0 && t < 5) { _moves[t] = o; [self setNeedsLayout]; } }
- (UIOffset)contentPositionAdjustmentForSegmentType:(UISegmentedControlSegment)t barMetrics:(UIBarMetrics)m { return t >= 0 && t < 5 ? _moves[t] : UIOffsetZero; }
- (UIOffset)simMoveOf:(NSUInteger)i {
  NSUInteger n = _segments.count;
  UIOffset o = _moves[n == 1 ? UISegmentedControlSegmentAlone : i == 0 ? UISegmentedControlSegmentLeft : i == n - 1 ? UISegmentedControlSegmentRight : UISegmentedControlSegmentCenter];
  return o.horizontal || o.vertical ? o : _moves[UISegmentedControlSegmentAny];
}
- (UIImage *)dividerImageForLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r barMetrics:(UIBarMetrics)m { return _dividers[@(l << 16 | r)]; }
- (void)setDividerImage:(UIImage *)m forLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r barMetrics:(UIBarMetrics)metrics { if (!_dividers) _dividers = [NSMutableDictionary new]; _dividers[@(l << 16 | r)] = m; _noLines = m && m.size.width * m.size.height <= 1; [self setNeedsLayout]; }
- (NSString *)titleForSegmentAtIndex:(NSUInteger)i { return _segments[i].label.text; }
- (void)setEnabled:(BOOL)e { [super setEnabled:e]; self.alpha = e ? 1 : 0.5; }
- (void)setEnabled:(BOOL)e forSegmentAtIndex:(NSUInteger)i { _segments[i].off = !e; [_segments[i] simUpdate]; }
- (BOOL)isEnabledForSegmentAtIndex:(NSUInteger)i { return !_segments[i].off; }
- (void)setSelectedSegmentIndex:(NSInteger)i {
  if (!_segments.count) return;  // The Blue Alliance does this at its start with pages that have no segments
  if (i >= (NSInteger)_segments.count) [NSException raise:NSRangeException format:@"segment %d is out of range", (int)i];
  _selectedSegmentIndex = i;
  [self setNeedsLayout];
}
// Whole points per segment, with a 1 point line between them on iOS 18.
// Fitted to the frames in test-apps/18-details-swiftui, page "segments", on iOS 18.0 and 27.2: the title in medium weight and 18 1/3 points,
// rounded up. Choosing a segment changes no width.
- (CGFloat)simContent:(UISegment *)s {
  CGFloat least = Now() ? 32 : 0;
  if (!s.label) return MAX(ceil(s.image.intrinsicContentSize.width - 1e-6) + 18, least);
  UIFont *f = [self titleTextAttributesForState:UIControlStateNormal][NSFontAttributeName] ?: [UIFont systemFontOfSize:[s simFont:NO].pointSize weight:_simOnGlass ? UIFontWeightRegular : UIFontWeightMedium];
  if (_simOnGlass) return ceil([s.label.text ?: @"" sizeWithAttributes:@{NSFontAttributeName : f}].width) + 17;  // in the bar of an iPad with iOS 27.2
  return MAX(ceil([s.label.text ?: @"" sizeWithAttributes:@{NSFontAttributeName : f}].width + 55 / 3.0 - 1e-6), least);
}
- (CGRect)simRect:(NSInteger)i {
  NSInteger n = (NSInteger)_segments.count;
  BOOL set = _apportionsSegmentWidthsByContent;
  for (UISegment *s in _segments) set |= s.width > 0;
  if (set) {
    CGFloat gap = Now() ? 0 : 1, left = self.bounds.size.width - gap * (n - 1), wants = 0, x = 0;
    for (UISegment *s in _segments) if (s.width > 0) left -= s.width; else wants += _apportionsSegmentWidthsByContent ? [self simContent:s] : 1;
    for (NSInteger k = 0;; k++) {
      UISegment *s = _segments[k];
      CGFloat w = s.width > 0 ? s.width : MAX(0, left) * (_apportionsSegmentWidthsByContent ? [self simContent:s] : 1) / wants;
      if (k == i) return CGRectMake(round(x), 0, round(x + w) - round(x), self.bounds.size.height);
      x += w + gap;
    }
  }
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height, gap = Now() ? 0 : 1, each = (w - gap * (n - 1)) / n;
  BOOL turned = self.simRTL;
  if (turned) i = n - 1 - i;  // the widths belong to the places, not to the segments
  CGFloat a = Now() ? each * i : floor(each * i) + gap * i, b = i == n - 1 ? w : Now() ? each * (i + 1) : floor(each * (i + 1)) + gap * i;
  if (turned) return CGRectMake(w - b, 0, b - a, h);
  return CGRectMake(a, 0, b - a, h);
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUISegmentedControl]; }]; }
- (void)simPlaceUISegmentedControl {
  [super layoutSubviews];
  if (!_segments.count) { _pill.hidden = YES; return; }
  _troughs.firstObject.frame = self.bounds;
  _troughs.firstObject.layer.cornerRadius = Now() ? self.bounds.size.height / 2 : 9;
  for (NSInteger i = 0; i < (NSInteger)_segments.count; i++) {
    UISegment *s = _segments[i];
    CGRect r = [self simRect:i];
    s.frame = r;
    UIOffset move = [self simMoveOf:i];
    if (!UIOffsetEqualToOffset(move, s.move)) { s.move = move; [s setNeedsLayout]; }
    BOOL on = i == _selectedSegmentIndex;
    if (on != s.on) { s.on = on; [s simUpdate]; }
    if (i == 0) continue;
    UIView *l = _lines[i - 1];
    l.frame = CGRectMake(r.origin.x - 1, (r.size.height - 18) / 2, 1, 18);
    l.alpha = Now() || _noLines || i == _selectedSegmentIndex || i - 1 == _selectedSegmentIndex ? 0 : 1;
  }
  NSInteger at = _pressed >= 0 ? _pressed : _selectedSegmentIndex;
  BOOL show = at >= 0;
  const CGFloat edge = _simOnGlass ? 4 : 2;
  SIMBlendOnGlass(_pill->_plain, _simOnGlass && !_selectedSegmentTintColor, YES);
  if (show) {
    CGRect to = CGRectInset([self simRect:at], edge, edge);
    if (_dragging) to.origin.x = MIN(MAX(_dragFrom + _dragged, edge), self.bounds.size.width - edge - to.size.width);
    if (_pill.hidden) [UIView performWithoutAnimation:^{ self->_pill.frame = to; }]; else _pill.frame = to;
  }
  _pill.hidden = !show;
  _back.frame = self.bounds;
  _front.hidden = !show;
  if (_front.image) { _pill.hidden = YES; if (show) _front.frame = [self simRect:at]; }
}
- (CGSize)intrinsicContentSize {
  CGFloat widest = 0, set = 0;
  NSUInteger equal = 0, n = _segments.count;
  for (UISegment *s in _segments) {
    if (s.width > 0) set += s.width;
    else if (_apportionsSegmentWidthsByContent) set += [self simContent:s];
    else { equal++; widest = MAX(widest, [self simContent:s]); }
  }
  return CGSizeMake(set + widest * equal + (Now() || !n ? 0 : n - 1), _simOnGlass ? 48 : 31);
}
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(self.intrinsicContentSize.width, _simOnGlass ? 48 : 32); }
- (UIEdgeInsets)alignmentRectInsets { return UIEdgeInsetsMake(0, 0, _simOnGlass ? 0 : 1, 0); }
- (CGPoint)simTouch:(NSSet *)ts { CGPoint p = [[ts anyObject] locationInView:self]; p.x = [self simAcross:p.x]; return p; }
- (NSInteger)simAt:(CGPoint)p {
  for (NSInteger i = 0; i < (NSInteger)_segments.count; i++) if (p.x < CGRectGetMaxX([self simRect:i])) return i;
  return (NSInteger)_segments.count - 1;
}
// On iOS 27 the selection moves to a touched segment at once, as a lens, and follows a finger that started on it.
- (void)simSlide { [UIView animateWithSpringDuration:_dragging ? 0.12 : 0.25 bounce:0 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; } completion:nil]; }
- (void)touchesBegan:(NSSet *)ts withEvent:(UIEvent *)e {
  [super touchesBegan:ts withEvent:e];
  if (!Now() || _momentary) return;
  NSInteger i = [self simAt:[self simTouch:ts]];
  if (i < 0 || _segments[i].off) return;
  _pressed = i;
  _dragFrom = [self simTouch:ts].x;
  _pill.lifted = YES;
  [self simSlide];
}
- (void)touchesMoved:(NSSet *)ts withEvent:(UIEvent *)e {
  [super touchesMoved:ts withEvent:e];
  if (_pressed < 0) return;
  CGFloat x = [self simTouch:ts].x;
  if (!_dragging && fabs(x - _dragFrom) < 3) return;
  if (!_dragging) { _dragging = YES; _grabbed = x; _dragFrom = [self simRect:_pressed].origin.x + 2; }
  _dragged = x - _grabbed;
  [self simSlide];
}
- (void)touchesCancelled:(NSSet *)ts withEvent:(UIEvent *)e { [super touchesCancelled:ts withEvent:e]; if (_pressed >= 0) [self simDrop]; }
- (void)simDrop { _pressed = UISegmentedControlNoSegment; _dragging = NO; _pill.lifted = NO; [self simSlide]; }
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e {
  if (_pressed >= 0) {
    NSInteger to = _dragging ? [self simAt:CGPointMake([self simAcross:CGRectGetMidX(_pill.frame)], 0)] : self.touchInside ? _pressed : _selectedSegmentIndex;
    [super touchesEnded:ts withEvent:e];
    BOOL changed = to != _selectedSegmentIndex && to >= 0 && !_segments[to].off;
    if (changed) _selectedSegmentIndex = to;
    [self simDrop];
    if (changed) [self simChosen:to];
    return;
  }
  BOOL inside = self.touchInside;
  NSInteger i = [self simAt:[self simTouch:ts]];
  [super touchesEnded:ts withEvent:e];
  if (!inside || i < 0 || _segments[i].off || (i == _selectedSegmentIndex && !_momentary)) return;
  if (_momentary) { _selectedSegmentIndex = i; [self simChosen:i]; _selectedSegmentIndex = UISegmentedControlNoSegment; return; }
  [UIView animateWithDuration:0.25 animations:^{ self.selectedSegmentIndex = i; [self layoutIfNeeded]; }];
  [self simChosen:i];
}
- (void)simChosen:(NSInteger)i { [_segments[i].action simPerformFrom:self]; [self simValueChanged]; }
- (NSString *)simAccessibilityRole { return @"tabGroup"; }
- (NSArray *)simAccessibilityChildren { return [_segments copy]; }
@end

#pragma mark Progress

@implementation UIProgressView { UIImageView *_track, *_fill; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    for (int i = 0; i < 2; i++) {
      UIImageView *v = [UIImageView new];
      v.layer.cornerRadius = 2; v.userInteractionEnabled = NO; v.isAccessibilityElement = NO;
      [self addSubview:v];
      if (i) _fill = v; else _track = v;
    }
    [self tintColorDidChange];
  }
  return self;
}
- (instancetype)initWithProgressViewStyle:(UIProgressViewStyle)s { if ((self = [self initWithFrame:CGRectMake(0, 0, 150, 4)])) self.progressViewStyle = s; return self; }
- (void)tintColorDidChange {
  [super tintColorDidChange];
  _track.backgroundColor = _trackImage ? nil : _trackTintColor ?: Now() ? Pair([UIColor colorWithWhite:0 alpha:0.1], [UIColor colorWithWhite:1 alpha:0.1]) : UIColor.systemFillColor;
  _fill.backgroundColor = _progressImage ? nil : _progressTintColor ?: self.tintColor;
}
- (void)setProgressImage:(UIImage *)i { _progressImage = i; [self simShowImages]; }
- (void)setTrackImage:(UIImage *)i { _trackImage = i; [self simShowImages]; }
- (void)simShowImages {
  _fill.image = _progressImage; _track.image = _trackImage;
  _fill.layer.cornerRadius = _progressImage ? 0 : 2; _track.layer.cornerRadius = _trackImage ? 0 : 2;
  [self tintColorDidChange];
}
- (void)setProgressTintColor:(UIColor *)c { _progressTintColor = c; [self tintColorDidChange]; }
- (void)setTrackTintColor:(UIColor *)c { _trackTintColor = c; [self tintColorDidChange]; }
- (void)setObservedProgress:(NSProgress *)p {
  if (p == _observedProgress) return;
  [_observedProgress removeObserver:self forKeyPath:@"fractionCompleted"];
  _observedProgress = p;
  [p addObserver:self forKeyPath:@"fractionCompleted" options:NSKeyValueObservingOptionInitial context:&_observedProgress];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)o change:(NSDictionary *)change context:(void *)context {
  if (context != &_observedProgress) { [super observeValueForKeyPath:path ofObject:o change:change context:context]; return; }
  double done = [o fractionCompleted];
  if (NSThread.isMainThread) self.progress = done;
  else dispatch_async(dispatch_get_main_queue(), ^{ if (o == self->_observedProgress) self.progress = done; });
}
- (void)dealloc { [_observedProgress removeObserver:self forKeyPath:@"fractionCompleted"]; }
- (void)setProgress:(float)p { [self setProgress:p animated:NO]; }
- (void)setProgress:(float)p animated:(BOOL)a {
  _progress = MAX(0, MIN(1, p));
  [self setNeedsLayout];
  if (a && self.window) [UIView animateWithDuration:0.25 animations:^{ [self layoutIfNeeded]; }];
}
// The one for bars is thinner, and what follows it is a point closer (iOS 18).
- (BOOL)simThin { return _progressViewStyle == UIProgressViewStyleBar && !Now(); }
- (UIEdgeInsets)alignmentRectInsets { return UIEdgeInsetsMake(0, 0, self.simThin ? 1 : 0, 0); }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, self.simThin ? 5.0 / 3 : 4); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, self.simThin ? 8.0 / 3 : 4); }
- (void)setProgressViewStyle:(UIProgressViewStyle)s { _progressViewStyle = s; _track.hidden = self.simThin; [self invalidateIntrinsicContentSize]; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIProgressView]; }]; }
- (void)simPlaceUIProgressView {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _track.frame = b;
  _fill.frame = CGRectMake(0, 0, b.size.width * _progress, b.size.height);
}
- (CGRect)simAccessibilityRect { CGRect b = self.bounds; return CGRectMake(0, -10, b.size.width, b.size.height + 20); }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: @"Progress"; }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"%d%%", (int)roundf(_progress * 100)]; }
@end

void SIMDrawSpokes(CGContextRef c, CGFloat inner, CGFloat outer, CGFloat width, UIColor *color, double turned, const CGFloat alphas[8]) {
  CGContextSetLineWidth(c, width);
  CGContextSetLineCap(c, kCGLineCapRound);
  CGFloat own = 1;
  if (![color getRed:NULL green:NULL blue:NULL alpha:&own]) own = 1;
  for (int i = 0; i < 8; i++) {
    if (alphas[i] <= 0) continue;
    double a = i * M_PI / 4 + turned;
    [[color colorWithAlphaComponent:own * alphas[i]] setStroke];
    CGContextMoveToPoint(c, sin(a) * (inner + width / 2), -cos(a) * (inner + width / 2));
    CGContextAddLineToPoint(c, sin(a) * (outer - width / 2), -cos(a) * (outer - width / 2));
    CGContextStrokePath(c);
  }
}
@interface UIActivityIndicatorView () <SIMFrameClient>
@end
// Measured on iOS 18: the newest spoke fades until the next one lights up, down to what the oldest four show.
static const CGFloat kNewest = 0.876, kOldest = 0.283, kFade = 0.1475;
@implementation UIActivityIndicatorView { int _turn; }  // in quarters of a spoke
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _activityIndicatorViewStyle = UIActivityIndicatorViewStyleMedium; _hidesWhenStopped = YES; self.opaque = NO; self.hidden = YES; }
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)c { return [super initWithCoder:c]; }
- (instancetype)initWithActivityIndicatorStyle:(UIActivityIndicatorViewStyle)s {
  if ((self = [self initWithFrame:CGRectZero])) { _activityIndicatorViewStyle = s; [self sizeToFit]; }
  return self;
}
- (UIColor *)color { return _color ?: UIColor.systemGrayColor; }
- (void)setHidesWhenStopped:(BOOL)h { _hidesWhenStopped = h; self.hidden = h && !_animating; }
- (void)startAnimating { _animating = YES; self.hidden = NO; SIMAddFrameClient(self); }
- (void)didMoveToWindow { [super didMoveToWindow]; if (_animating && self.window) SIMAddFrameClient(self); }
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_animating || !self.window) return NO;
  int t = (int)(now * 32) & 31;
  if (t != _turn) { _turn = t; [self setNeedsDisplay]; }
  return YES;
}
- (void)stopAnimating { _animating = NO; if (_hidesWhenStopped) self.hidden = YES; }
- (BOOL)simLarge { return _activityIndicatorViewStyle == UIActivityIndicatorViewStyleLarge || _activityIndicatorViewStyle == UIActivityIndicatorViewStyleWhiteLarge; }
- (CGSize)intrinsicContentSize { CGFloat d = self.simLarge ? 37 : 20; return CGSizeMake(d, d); }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)drawRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGFloat side = self.intrinsicContentSize.width, R = side / 2, off = 0;
  if (side == 37) { R = 17.5; off = -1; }  // the large one's picture is a little smaller, and not in the middle
  CGFloat alphas[8];
  int newest = _animating ? _turn / 4 : 6;
  for (int i = 0; i < 8; i++) alphas[i] = MAX(kOldest, kNewest - kFade * ((newest - i + 8) % 8 + (_animating ? _turn % 4 / 4.0 : 0)));
  CGContextTranslateCTM(c, CGRectGetMidX(self.bounds) + off, CGRectGetMidY(self.bounds) + off);
  SIMDrawSpokes(c, 0.33 * R, R, 0.25 * R, self.color, 0, alphas);
}
@end

