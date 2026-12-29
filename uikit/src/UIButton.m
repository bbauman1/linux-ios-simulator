#import "UIKitPrivate.h"
#import "SIMNib.h"

@implementation UIButton {
  NSMutableDictionary<NSNumber *, NSString *> *_titles;
  NSMutableDictionary<NSNumber *, UIColor *> *_colors;
  UILabel *_label;
}
+ (instancetype)buttonWithType:(UIButtonType)t { UIButton *b = [[self alloc] initWithFrame:CGRectZero]; b->_buttonType = t; [b simUpdate]; return b; }
- (instancetype)initWithCoder:(NSCoder *)coder {
  if ((self = [super initWithCoder:coder])) { _buttonType = [SIMNibCreationValue(coder, @"buttonType") integerValue]; [self simUpdate]; }
  return self;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _titles = [NSMutableDictionary new];
    _colors = [NSMutableDictionary new];
    _label = [UILabel new];
    _label.lineBreakMode = NSLineBreakByTruncatingMiddle;
    _label.font = [UIFont systemFontOfSize:15];
  }
  return self;
}
- (UILabel *)titleLabel { return _label; }
- (void)setTitle:(NSString *)t forState:(UIControlState)s { _titles[@(s)] = t; [self simUpdate]; [self invalidateIntrinsicContentSize]; }
- (void)setTitleColor:(UIColor *)c forState:(UIControlState)s { _colors[@(s)] = c; [self simUpdate]; }
- (NSString *)titleForState:(UIControlState)s { return _titles[@(s)]; }
- (UIColor *)titleColorForState:(UIControlState)s { return _colors[@(s)]; }
- (NSString *)currentTitle { return _titles[@(self.state)] ?: _titles[@0]; }
- (UIColor *)currentTitleColor {
  UIColor *c = _colors[@(self.state)] ?: _colors[@0];
  if (c) return c;
  if (_buttonType == UIButtonTypeCustom) return UIColor.whiteColor;
  return self.enabled ? self.tintColor : UIColor.tertiaryLabelColor;
}
- (void)setMenu:(UIMenu *)m { _menu = m; [self simPick:nil]; }
- (void)setChangesSelectionAsPrimaryAction:(BOOL)c { _changesSelectionAsPrimaryAction = c; [self simPick:nil]; }
// One item is always on: the picked one, else the one that was, else the first.
- (void)simPick:(UIAction *)a {
  if (!_changesSelectionAsPrimaryAction || !_menu) return;
  NSArray<UIAction *> *as = _menu.simActions;
  if (!a) for (UIAction *b in as) if (b.state == UIMenuElementStateOn) { a = b; break; }
  if (!a) a = as.firstObject;
  if (!a) return;
  for (UIAction *b in as) b.state = b == a ? UIMenuElementStateOn : UIMenuElementStateOff;
  [self setTitle:a.title forState:UIControlStateNormal];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  if (_menu && self.showsMenuAsPrimaryAction) {
    __weak UIButton *me = self;
    SIMShowMenu(_menu, self, ^(UIAction *a) { [me simPick:a]; [a simPerformFrom:me]; });
  }
  return YES;
}
- (void)setContentEdgeInsets:(UIEdgeInsets)i { _contentEdgeInsets = i; [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; }
- (void)tintColorDidChange { [self simUpdate]; }
- (void)simStateChanged { [super simStateChanged]; [self simUpdate]; }
- (void)simUpdate {
  NSString *t = self.currentTitle;
  if (t != _label.text && ![t isEqualToString:_label.text]) _label.text = t;
  _label.textColor = self.currentTitleColor;
  // A system button dims its title while pressed, unless it has a colour for that state.
  BOOL dim = _buttonType == UIButtonTypeSystem && self.highlighted && !_colors[@(UIControlStateHighlighted)];
  _label.alpha = dim ? 0.2 : 1;
  if (t.length && !_label.superview) [self addSubview:_label];
  [self setNeedsLayout];
}
- (CGSize)intrinsicContentSize {
  CGSize s = self.currentTitle.length ? _label.intrinsicContentSize : CGSizeZero;
  UIEdgeInsets i = _contentEdgeInsets;
  // With no insets of its own, a titled button keeps 6 points above and below.
  if (UIEdgeInsetsEqualToEdgeInsets(i, UIEdgeInsetsZero)) i.top = i.bottom = 6;
  return CGSizeMake(MAX(30, s.width) + i.left + i.right, s.height + i.top + i.bottom);
}
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect r = UIEdgeInsetsInsetRect(self.bounds, _contentEdgeInsets);
  CGSize s = _label.intrinsicContentSize;
  s.width = MIN(s.width, MAX(0, r.size.width));
  s.height = ceil(s.height);  // whole points, as measured on iOS 18 and 27
  CGFloat x = r.origin.x, slack = r.size.width - s.width;
  switch (self.contentHorizontalAlignment) {
    case UIControlContentHorizontalAlignmentLeft: case UIControlContentHorizontalAlignmentLeading: break;
    case UIControlContentHorizontalAlignmentRight: case UIControlContentHorizontalAlignmentTrailing: x += slack; break;
    case UIControlContentHorizontalAlignmentFill: s.width = r.size.width; break;
    case UIControlContentHorizontalAlignmentCenter: x += slack / 2; break;
  }
  CGFloat scale = UIScreen.mainScreen.scale;
  CGFloat y = r.origin.y + (r.size.height - s.height) / 2;
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentTop) y = r.origin.y;
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentBottom) y = CGRectGetMaxY(r) - s.height;
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentFill) { y = r.origin.y; s.height = r.size.height; }
  _label.frame = CGRectMake(round(x * scale) / scale, round(y * scale) / scale, s.width, s.height);
}
- (BOOL)simPrimaryOnTap { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: self.currentTitle; }
@end
