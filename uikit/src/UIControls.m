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

static NSString *FirstText(UIView *v) {
  if ([v isKindOfClass:[UILabel class]] && ((UILabel *)v).text.length) return ((UILabel *)v).text;
  for (UIView *s in v.subviews) { NSString *t = FirstText(s); if (t) return t; }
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
- (void)simUpdate {
  UIColor *off = Pair([UIColor colorWithRed:120 / 255.0 green:120 / 255.0 blue:128 / 255.0 alpha:0.16], [UIColor colorWithRed:120 / 255.0 green:120 / 255.0 blue:128 / 255.0 alpha:0.32]);
  if (Now()) off = UIColor.tertiaryLabelColor;
  _track.backgroundColor = _on ? _onTintColor ?: UIColor.systemGreenColor : off;
  _knob->_plain.backgroundColor = _thumbTintColor ?: UIColor.whiteColor;
  self.alpha = self.enabled ? 1 : 0.5;
  CGSize s = [self simSize];
  _track.frame = CGRectMake(0, 0, s.width, s.height);
  CGFloat w = Now() ? 37 : 27;
  _knob.frame = CGRectMake(_on ? s.width - 2 - w : 2, 2, w, s.height - 4);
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
  [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (BOOL)simPrimaryOnTap { return YES; }
- (UIEdgeInsets)alignmentRectInsets { return UIEdgeInsetsMake(0, 0, 0, 2); }
- (CGSize)intrinsicContentSize { CGSize s = [self simSize]; return CGSizeMake(s.width - 2, s.height); }
- (CGSize)sizeThatFits:(CGSize)z { return [self simSize]; }
- (NSString *)simAccessibilityRole { return @"checkBox"; }
- (BOOL)isAccessibilityElement { return YES; }
// Named after the row it is in.
- (NSString *)accessibilityLabel {
  if (super.accessibilityLabel) return super.accessibilityLabel;
  UIView *c = self.superview;
  while (c && ![c isKindOfClass:[UITableViewCell class]]) c = c.superview;
  return c ? FirstText(((UITableViewCell *)c).contentView) : nil;
}
- (NSString *)accessibilityValue { return _on ? @"1" : @"0"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

#pragma mark Slider

@implementation UISlider { UIView *_low, *_high; _UILensHandle *_thumb; CGFloat _grab; }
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
- (void)setThumbTintColor:(UIColor *)c { _thumbTintColor = c; [self tintColorDidChange]; }
- (void)setValue:(float)v { _value = MAX(_minimumValue, MIN(_maximumValue, v)); [self setNeedsLayout]; }
- (void)setValue:(float)v animated:(BOOL)a {
  self.value = v;
  if (a) [UIView animateWithDuration:0.25 animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }];
}
- (void)setMinimumValue:(float)v { _minimumValue = v; _maximumValue = MAX(v, _maximumValue); self.value = _value; }
- (void)setMaximumValue:(float)v { _maximumValue = v; _minimumValue = MIN(v, _minimumValue); self.value = _value; }
- (CGSize)simThumb { return Now() ? CGSizeMake(37, 24) : CGSizeMake(27, 27); }
- (CGFloat)simFraction { return _maximumValue > _minimumValue ? (_value - _minimumValue) / (_maximumValue - _minimumValue) : 0; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height, t = Now() ? 6 : 4, in = Now() ? 0 : 1, mid = h / 2 + (Now() ? 0 : 1);
  CGSize k = [self simThumb];
  CGFloat x = (w - k.width) * [self simFraction];
  _thumb.frame = CGRectMake(x, (h - k.height) / 2, k.width, k.height);
  _high.frame = CGRectMake(in, mid - t / 2, MAX(0, w - 2 * in), t);
  _low.frame = CGRectMake(in, mid - t / 2, MAX(0, x + k.width / 2 - in), t);
}
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, Now() ? 34 : 33); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, Now() ? 34 : 33); }
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  CGPoint p = [t locationInView:self];
  if (!CGRectContainsPoint(CGRectInset(_thumb.frame, -12, -12), p)) return NO;
  _grab = p.x - CGRectGetMidX(_thumb.frame);
  _thumb.lifted = YES;
  return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  CGFloat k = [self simThumb].width, room = self.bounds.size.width - k;
  CGFloat f = room > 0 ? ([t locationInView:self].x - _grab - k / 2) / room : 0;
  float was = _value;
  self.value = _minimumValue + (float)MAX(0, MIN(1, f)) * (_maximumValue - _minimumValue);
  if (_continuous && was != _value) [self sendActionsForControlEvents:UIControlEventValueChanged];
  return YES;
}
- (void)cancelTrackingWithEvent:(UIEvent *)e { [super cancelTrackingWithEvent:e]; _thumb.lifted = NO; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { _thumb.lifted = NO; if (!_continuous) [self sendActionsForControlEvents:UIControlEventValueChanged]; }
// The page doesn't scroll while the thumb is held.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { return g.view == self || !self.tracking; }
- (CGRect)simAccessibilityRect { CGRect b = self.bounds; return Now() ? b : CGRectMake(-2, 5.0 / 3, b.size.width + 4, 31); }
- (NSString *)simAccessibilityRole { return @"slider"; }
- (BOOL)isAccessibilityElement { return YES; }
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
- (BOOL)isAccessibilityElement { return YES; }
- (NSArray *)simAccessibilityChildren { return @[]; }
- (void)simStateChanged {
  [super simStateChanged];
  _glyph.tintColor = self.enabled ? UIColor.labelColor : Now() ? UIColor.tertiaryLabelColor : UIColor.secondaryLabelColor;
  self.backgroundColor = self.highlighted ? UIColor.tertiarySystemFillColor : nil;
}
@end
@implementation UIStepper { _UIStepperButton *_minus, *_plus; UIView *_line; NSTimer *_repeat; }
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
- (void)simUpdate { _minus.enabled = self.enabled && (_wraps || _value > _minimumValue); _plus.enabled = self.enabled && (_wraps || _value < _maximumValue); [_minus simStateChanged]; [_plus simStateChanged]; }
- (void)simStateChanged { [super simStateChanged]; [self simUpdate]; }
- (void)setValue:(double)v { _value = MAX(_minimumValue, MIN(_maximumValue, v)); [self simUpdate]; }
- (void)setMinimumValue:(double)v { _minimumValue = v; _maximumValue = MAX(v, _maximumValue); self.value = _value; }
- (void)setMaximumValue:(double)v { _maximumValue = v; _minimumValue = MIN(v, _minimumValue); self.value = _value; }
- (void)setWraps:(BOOL)w { _wraps = w; [self simUpdate]; }
- (void)simStep:(double)d {
  double v = _value + d, was = _value;
  if (_wraps) { if (v > _maximumValue) v = _minimumValue; if (v < _minimumValue) v = _maximumValue; }
  self.value = v;
  if (was != _value && _continuous) [self sendActionsForControlEvents:UIControlEventValueChanged];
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
- (void)simStopRepeat { [_repeat invalidate]; _repeat = nil; if (!_continuous) [self sendActionsForControlEvents:UIControlEventValueChanged]; }
- (void)dealloc { [_repeat invalidate]; }
- (CGSize)intrinsicContentSize { return CGSizeMake(94, 32); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(94, 32); }
- (void)layoutSubviews {
  [super layoutSubviews];
  _minus.frame = CGRectMake(0, 0, Now() ? 47 : 46.5, 32);
  _plus.frame = CGRectMake(Now() ? 47 : 47.5, 0, Now() ? 47 : 46.5, 32);
  _line.frame = CGRectMake(46.5, Now() ? 4 : 7, 1, Now() ? 24 : 18);
}
- (NSArray *)simAccessibilityChildren { return @[ _minus, _plus ]; }
@end

#pragma mark Segments

@interface UISegment : UIView
@property(nonatomic) UILabel *label;
@property(nonatomic) UIImageView *image;
@property(nonatomic) BOOL on, off;  // off: disabled
@property(nonatomic) UIAction *action;
@end
@implementation UISegment
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = _label.intrinsicContentSize, b = self.bounds.size;
  CGFloat k = UIScreen.mainScreen.scale, w = MIN(s.width, b.width);
  _label.frame = CGRectMake(round((b.width - w) / 2 * k) / k, round((b.height - s.height) / 2 * k) / k, w, s.height);
  _image.frame = self.bounds;
}
- (void)simUpdate {
  _label.font = [UIFont systemFontOfSize:13 weight:_on && !Now() ? UIFontWeightSemibold : UIFontWeightMedium];
  _label.textColor = _image.tintColor = _off ? UIColor.tertiaryLabelColor : UIColor.labelColor;
  [self setNeedsLayout];
}
- (NSString *)simAccessibilityRole { return @"radioButton"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: _label.text; }
- (NSString *)accessibilityValue { return _on ? @"1" : @"0"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end
@implementation UISegmentedControl { NSMutableArray<UISegment *> *_segments; NSMutableArray<UIView *> *_lines; _UILensHandle *_pill; NSInteger _pressed; CGFloat _dragFrom, _dragged, _grabbed; BOOL _dragging; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _segments = [NSMutableArray new]; _lines = [NSMutableArray new];
    _selectedSegmentIndex = _pressed = UISegmentedControlNoSegment;
    self.backgroundColor = UIColor.tertiarySystemFillColor;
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
- (void)setSelectedSegmentTintColor:(UIColor *)c {
  _selectedSegmentTintColor = c;
  _pill->_plain.backgroundColor = c ?: Pair(UIColor.whiteColor, [UIColor colorWithRed:0.85 green:0.85 blue:0.89 alpha:1 / 3.0]);
  if (!c && !Now()) _pill->_plain.backgroundColor = Pair(UIColor.whiteColor, [UIColor colorWithRed:105 / 255.0 green:105 / 255.0 blue:112 / 255.0 alpha:1]);
}
- (NSUInteger)numberOfSegments { return _segments.count; }
- (void)simInsertSegment:(UISegment *)s at:(NSUInteger)i {
  s.userInteractionEnabled = NO;
  [_segments insertObject:s atIndex:MIN(i, _segments.count)];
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
  s.image = [[UIImageView alloc] initWithImage:m];
  s.image.contentMode = UIViewContentModeCenter;
  s.accessibilityLabel = m.accessibilityLabel;
  [s addSubview:s.image];
  [self simInsertSegment:s at:i];
}
- (void)removeSegmentAtIndex:(NSUInteger)i animated:(BOOL)a {
  if (i >= _segments.count) return;
  [_segments[i] removeFromSuperview];
  [_segments removeObjectAtIndex:i];
  [_lines.lastObject removeFromSuperview];
  if (_lines.count) [_lines removeLastObject];
  if (_selectedSegmentIndex == (NSInteger)i) _selectedSegmentIndex = UISegmentedControlNoSegment; else if (_selectedSegmentIndex > (NSInteger)i) _selectedSegmentIndex--;
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)removeAllSegments { while (_segments.count) [self removeSegmentAtIndex:0 animated:NO]; }
- (void)setTitle:(NSString *)t forSegmentAtIndex:(NSUInteger)i { _segments[i].label.text = t; [_segments[i] setNeedsLayout]; [self invalidateIntrinsicContentSize]; }
- (NSString *)titleForSegmentAtIndex:(NSUInteger)i { return _segments[i].label.text; }
- (void)setEnabled:(BOOL)e forSegmentAtIndex:(NSUInteger)i { _segments[i].off = !e; [_segments[i] simUpdate]; }
- (BOOL)isEnabledForSegmentAtIndex:(NSUInteger)i { return !_segments[i].off; }
- (void)setSelectedSegmentIndex:(NSInteger)i {
  if (i >= (NSInteger)_segments.count) [NSException raise:NSRangeException format:@"segment %d is out of range", (int)i];
  _selectedSegmentIndex = i;
  [self setNeedsLayout];
}
// Whole points per segment, with a 1 point line between them on iOS 18.
- (CGRect)simRect:(NSInteger)i {
  NSInteger n = (NSInteger)_segments.count;
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height, gap = Now() ? 0 : 1, each = (w - gap * (n - 1)) / n;
  CGFloat a = Now() ? each * i : floor(each * i) + gap * i, b = i == n - 1 ? w : Now() ? each * (i + 1) : floor(each * (i + 1)) + gap * i;
  return CGRectMake(a, 0, b - a, h);
}
- (void)layoutSubviews {
  [super layoutSubviews];
  if (!_segments.count) { _pill.hidden = YES; return; }
  for (NSInteger i = 0; i < (NSInteger)_segments.count; i++) {
    UISegment *s = _segments[i];
    CGRect r = [self simRect:i];
    s.frame = r;
    BOOL on = i == _selectedSegmentIndex;
    if (on != s.on) { s.on = on; [s simUpdate]; }
    if (i == 0) continue;
    UIView *l = _lines[i - 1];
    l.frame = CGRectMake(r.origin.x - 1, (r.size.height - 18) / 2, 1, 18);
    l.alpha = Now() || i == _selectedSegmentIndex || i - 1 == _selectedSegmentIndex ? 0 : 1;
  }
  NSInteger at = _pressed >= 0 ? _pressed : _selectedSegmentIndex;
  BOOL show = at >= 0;
  if (show) {
    CGRect to = CGRectInset([self simRect:at], 2, 2);
    if (_dragging) to.origin.x = MIN(MAX(_dragFrom + _dragged, 2), self.bounds.size.width - 2 - to.size.width);
    if (_pill.hidden) [UIView performWithoutAnimation:^{ self->_pill.frame = to; }]; else _pill.frame = to;
  }
  _pill.hidden = !show;
}
- (CGSize)intrinsicContentSize {
  CGFloat widest = 0;
  for (UISegment *s in _segments) widest = MAX(widest, s.label ? s.label.intrinsicContentSize.width : s.image.intrinsicContentSize.width);
  return CGSizeMake((ceil(widest) + 20) * _segments.count, Now() ? 32 : 31);
}
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(self.intrinsicContentSize.width, 32); }
- (UIEdgeInsets)alignmentRectInsets { return Now() ? UIEdgeInsetsZero : UIEdgeInsetsMake(0, 0, 1, 0); }
- (NSInteger)simAt:(CGPoint)p {
  for (NSInteger i = 0; i < (NSInteger)_segments.count; i++) if (p.x < CGRectGetMaxX([self simRect:i])) return i;
  return (NSInteger)_segments.count - 1;
}
// On iOS 27 the selection moves to a touched segment at once, as a lens, and follows a finger that started on it.
- (void)simSlide { [UIView animateWithSpringDuration:_dragging ? 0.12 : 0.25 bounce:0 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; } completion:nil]; }
- (void)touchesBegan:(NSSet *)ts withEvent:(UIEvent *)e {
  [super touchesBegan:ts withEvent:e];
  if (!Now() || _momentary) return;
  NSInteger i = [self simAt:[[ts anyObject] locationInView:self]];
  if (i < 0 || _segments[i].off) return;
  _pressed = i;
  _dragFrom = [[ts anyObject] locationInView:self].x;
  _pill.lifted = YES;
  [self simSlide];
}
- (void)touchesMoved:(NSSet *)ts withEvent:(UIEvent *)e {
  [super touchesMoved:ts withEvent:e];
  if (_pressed < 0) return;
  CGFloat x = [[ts anyObject] locationInView:self].x;
  if (!_dragging && fabs(x - _dragFrom) < 3) return;
  if (!_dragging) { _dragging = YES; _grabbed = x; _dragFrom = [self simRect:_pressed].origin.x + 2; }
  _dragged = x - _grabbed;
  [self simSlide];
}
- (void)touchesCancelled:(NSSet *)ts withEvent:(UIEvent *)e { [super touchesCancelled:ts withEvent:e]; if (_pressed >= 0) [self simDrop]; }
- (void)simDrop { _pressed = UISegmentedControlNoSegment; _dragging = NO; _pill.lifted = NO; [self simSlide]; }
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e {
  if (_pressed >= 0) {
    NSInteger to = _dragging ? [self simAt:CGPointMake(CGRectGetMidX(_pill.frame), 0)] : self.touchInside ? _pressed : _selectedSegmentIndex;
    [super touchesEnded:ts withEvent:e];
    BOOL changed = to != _selectedSegmentIndex && to >= 0 && !_segments[to].off;
    if (changed) _selectedSegmentIndex = to;
    [self simDrop];
    if (changed) [self simChosen:to];
    return;
  }
  BOOL inside = self.touchInside;
  NSInteger i = [self simAt:[[ts anyObject] locationInView:self]];
  [super touchesEnded:ts withEvent:e];
  if (!inside || i < 0 || _segments[i].off || (i == _selectedSegmentIndex && !_momentary)) return;
  if (_momentary) { _selectedSegmentIndex = i; [self simChosen:i]; _selectedSegmentIndex = UISegmentedControlNoSegment; return; }
  [UIView animateWithDuration:0.25 animations:^{ self.selectedSegmentIndex = i; [self layoutIfNeeded]; }];
  [self simChosen:i];
}
- (void)simChosen:(NSInteger)i { [_segments[i].action simPerformFrom:self]; [self sendActionsForControlEvents:UIControlEventValueChanged]; }
- (NSString *)simAccessibilityRole { return @"tabGroup"; }
- (NSArray *)simAccessibilityChildren { return [_segments copy]; }
@end

#pragma mark Progress

@implementation UIProgressView { UIView *_track, *_fill; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _track = Plain(self, 2, nil);
    _fill = Plain(self, 2, nil);
    [self tintColorDidChange];
  }
  return self;
}
- (instancetype)initWithProgressViewStyle:(UIProgressViewStyle)s { if ((self = [self initWithFrame:CGRectMake(0, 0, 150, 4)])) _progressViewStyle = s; return self; }
- (void)tintColorDidChange {
  [super tintColorDidChange];
  _track.backgroundColor = _trackTintColor ?: Now() ? Pair([UIColor colorWithWhite:0 alpha:0.1], [UIColor colorWithWhite:1 alpha:0.1]) : UIColor.systemFillColor;
  _fill.backgroundColor = _progressTintColor ?: self.tintColor;
}
- (void)setProgressTintColor:(UIColor *)c { _progressTintColor = c; [self tintColorDidChange]; }
- (void)setTrackTintColor:(UIColor *)c { _trackTintColor = c; [self tintColorDidChange]; }
- (void)setProgress:(float)p { [self setProgress:p animated:NO]; }
- (void)setProgress:(float)p animated:(BOOL)a {
  _progress = MAX(0, MIN(1, p));
  [self setNeedsLayout];
  if (a && self.window) [UIView animateWithDuration:0.25 animations:^{ [self layoutIfNeeded]; }];
}
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, 4); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, 4); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _track.frame = b;
  _fill.frame = CGRectMake(0, 0, b.size.width * _progress, b.size.height);
}
- (CGRect)simAccessibilityRect { CGRect b = self.bounds; return CGRectMake(0, (b.size.height - 24) / 2, b.size.width, 24); }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: @"Progress"; }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"%d%%", (int)roundf(_progress * 100)]; }
@end

void SIMDrawSpokes(CGContextRef c, CGFloat R, UIColor *color, int turn, int count, BOOL turning) {
  CGContextSetLineWidth(c, R * 0.22);
  CGContextSetLineCap(c, kCGLineCapRound);
  for (int i = 0; i < count; i++) {
    double a = i * M_PI / 4;
    [[color colorWithAlphaComponent:turning ? 0.25 + 0.75 * ((i - turn + 15) % 8) / 7.0 : 1] setStroke];
    CGContextMoveToPoint(c, sin(a) * R * 0.5, -cos(a) * R * 0.5);
    CGContextAddLineToPoint(c, sin(a) * R * 0.88, -cos(a) * R * 0.88);
    CGContextStrokePath(c);
  }
}
@interface UIActivityIndicatorView () <SIMFrameClient>
@end
@implementation UIActivityIndicatorView { int _turn; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _activityIndicatorViewStyle = UIActivityIndicatorViewStyleMedium; _hidesWhenStopped = YES; self.opaque = NO; self.hidden = YES; }
  return self;
}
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
  int t = (int)(now * 8) & 7;
  if (t != _turn) { _turn = t; [self setNeedsDisplay]; }
  return YES;
}
- (void)stopAnimating { _animating = NO; if (_hidesWhenStopped) self.hidden = YES; }
- (CGSize)intrinsicContentSize { CGFloat d = _activityIndicatorViewStyle == UIActivityIndicatorViewStyleLarge ? 37 : 20; return CGSizeMake(d, d); }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)drawRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGFloat R = MIN(self.bounds.size.width, self.bounds.size.height) / 2;
  CGContextTranslateCTM(c, CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
  SIMDrawSpokes(c, R, self.color, _animating ? _turn : 7, 8, YES);
}
@end

