#import "UICollectionViewPrivate.h"
#import "SIMNib.h"

static BOOL Now(void) { return SIMSystemVersion() >= 26; }

@implementation UICellConfigurationState
@synthesize traitCollection = _traitCollection;
- (id)copyWithZone:(NSZone *)z {
  UICellConfigurationState *s = [UICellConfigurationState new];
  s->_traitCollection = _traitCollection; s.disabled = _disabled; s.highlighted = _highlighted; s.selected = _selected; s.focused = _focused; s.editing = _editing; s.swiped = _swiped;
  return s;
}
- (UITraitCollection *)traitCollection { return _traitCollection ?: UITraitCollection.currentTraitCollection; }
@end
@implementation UIBackgroundConfiguration
+ (instancetype)clearConfiguration { return [self new]; }
+ (instancetype)listPlainCellConfiguration { UIBackgroundConfiguration *c = [self new]; c.backgroundColor = UIColor.systemBackgroundColor; return c; }
+ (instancetype)listGroupedCellConfiguration { UIBackgroundConfiguration *c = [self new]; c.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor; return c; }
- (id)copyWithZone:(NSZone *)z {
  UIBackgroundConfiguration *c = [UIBackgroundConfiguration new];
  c.customView = _customView; c.cornerRadius = _cornerRadius; c.backgroundInsets = _backgroundInsets; c.backgroundColor = _backgroundColor; c.strokeColor = _strokeColor; c.strokeWidth = _strokeWidth;
  return c;
}
@end

@implementation UICollectionReusableView
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) _simReuse = [[c decodeObjectForKey:@"reuseIdentifier"] copy]; return self; }
- (NSString *)reuseIdentifier { return _simReuse; }
- (void)prepareForReuse {}
- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)a {}
- (UIView *)simFitted { return self; }
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)a {
  if (!a.simSelfWidth && !a.simSelfHeight) return a;
  UIView *v = [self simFitted];
  CGSize was = a.size, z;
  if (!a.simSelfWidth && [v isKindOfClass:[UIListContentView class]]) z = CGSizeMake(was.width, SIMFitHeight(v, was.width));
  else z = [v systemLayoutSizeFittingSize:CGSizeMake(a.simSelfWidth ? 0 : was.width, a.simSelfHeight ? 0 : was.height)
             withHorizontalFittingPriority:a.simSelfWidth ? UILayoutPriorityFittingSizeLevel : UILayoutPriorityRequired
                   verticalFittingPriority:a.simSelfHeight ? UILayoutPriorityFittingSizeLevel : UILayoutPriorityRequired];
  if (a.simSelfWidth && z.width > 0) was.width = SIMCeilToPixel(z.width);
  if (a.simSelfHeight && z.height > 0) was.height = SIMCeilToPixel(z.height);
  a = [a copy];
  a.size = was;
  return a;
}
- (NSString *)simAccessibilityRole { return [_simKind isEqual:UICollectionElementKindSectionHeader] ? @"heading" : [super simAccessibilityRole]; }
@end

@implementation UICollectionViewCell {
 @protected
  UIView<UIContentView> *_content;
  UIView *_plate;  // what backgroundConfiguration draws
}
- (void)simSetUp {
  _contentView = [[UIView alloc] initWithFrame:self.bounds];
  _contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self addSubview:_contentView];
}
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) [self simSetUp]; return self; }
- (void)prepareForReuse { [super prepareForReuse]; self.highlighted = NO; self.selected = NO; }
- (UIView *)simFitted { return _content ?: _contentView; }
- (void)setBackgroundView:(UIView *)v { [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) [self insertSubview:v atIndex:0]; [self setNeedsLayout]; }
- (void)setSelectedBackgroundView:(UIView *)v { [_selectedBackgroundView removeFromSuperview]; _selectedBackgroundView = v; if (v) [self insertSubview:v belowSubview:_contentView]; [self simShowState]; [self setNeedsLayout]; }
- (void)simShowState { _selectedBackgroundView.hidden = !(_selected || _highlighted); }
- (void)setSelected:(BOOL)s { if (s == _selected) return; _selected = s; [self simShowState]; [self setNeedsUpdateConfiguration]; }
- (void)setHighlighted:(BOOL)h { if (h == _highlighted) return; _highlighted = h; [self simShowState]; [self setNeedsUpdateConfiguration]; }
- (id<UIContentConfiguration>)contentConfiguration { return _content.configuration; }
- (void)setContentConfiguration:(id<UIContentConfiguration>)c {
  _content = SIMInstallContent(_content, c, _contentView);
  [self setNeedsLayout];
}
- (void)setBackgroundConfiguration:(UIBackgroundConfiguration *)c {
  _backgroundConfiguration = [c copy];
  if (!c) { [_plate removeFromSuperview]; _plate = nil; return; }
  if (!_plate) { _plate = [UIView new]; _plate.userInteractionEnabled = NO; [self insertSubview:_plate atIndex:0]; }
  for (UIView *v in _plate.subviews) if (v != c.customView) [v removeFromSuperview];
  if (c.customView && c.customView.superview != _plate) [_plate addSubview:c.customView];
  _plate.backgroundColor = c.backgroundColor;
  _plate.layer.cornerRadius = c.cornerRadius;
  _plate.layer.borderWidth = c.strokeWidth;
  _plate.layer.borderColor = [c.strokeColor resolvedColorWithTraitCollection:self.traitCollection].CGColor;
  [self setNeedsLayout];
}
- (UICellConfigurationState *)configurationState {
  UICellConfigurationState *s = [UICellConfigurationState new];
  s.selected = _selected; s.highlighted = _highlighted; s.editing = self.simCollection.editing;
  return s;
}
- (void)setConfigurationUpdateHandler:(void (^)(__kindof UICollectionViewCell *, UICellConfigurationState *))h { _configurationUpdateHandler = [h copy]; [self setNeedsUpdateConfiguration]; }
- (void)setNeedsUpdateConfiguration { [self updateConfigurationUsingState:self.configurationState]; }
- (void)updateConfigurationUsingState:(UICellConfigurationState *)s { if (_configurationUpdateHandler) _configurationUpdateHandler(self, s); }
- (void)layoutSubviews {
  [super layoutSubviews];
  _backgroundView.frame = _selectedBackgroundView.frame = self.bounds;
  NSDirectionalEdgeInsets i = _backgroundConfiguration.backgroundInsets;
  _plate.frame = UIEdgeInsetsInsetRect(self.bounds, UIEdgeInsetsMake(i.top, i.leading, i.bottom, i.trailing));
  _backgroundConfiguration.customView.frame = _plate.bounds;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:UITouchPhaseBegan]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:[self pointInside:[[t anyObject] locationInView:self] withEvent:e] ? UITouchPhaseEnded : UITouchPhaseCancelled]; }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:UITouchPhaseCancelled]; }
@end

#pragma mark List cell
@implementation UICellAccessory
@end
@implementation UICellAccessoryDisclosureIndicator
@end
@implementation UICellAccessoryCheckmark
@end
@implementation UICellAccessoryLabel
- (instancetype)initWithText:(NSString *)t { if ((self = [super init])) { _text = [t copy]; _font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; } return self; }
@end
@implementation UICellAccessoryCustomView
- (instancetype)initWithCustomView:(UIView *)v { if ((self = [super init])) _customView = v; return self; }
@end

@interface UICollectionViewListCell () <SIMSwipeCell>
@end
@implementation UICellAccessoryOutlineDisclosure
@end
// The arrow sits a little off the point it turns around.
static CGAffineTransform Turn(BOOL open) { return CGAffineTransformTranslate(CGAffineTransformMakeRotation(open ? M_PI_2 : 0), 0.83, 0); }
/// The arrow of a branch, in a square that is easy to hit.
@interface SIMOutlineArrow : UIControl
@property(nonatomic, readonly) UIImageView *arrow;
@end
@implementation SIMOutlineArrow
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 44, 44)])) {
    _arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.forward"]];
    _arrow.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightBold];
    [_arrow sizeToFit];
    _arrow.center = CGPointMake(22, 22);
    _arrow.accessibilityLabel = @"Forward";
    [self addSubview:_arrow];
  }
  return self;
}
@end
@implementation UICollectionViewListCell {
  UIView *_back, *_line;
  NSMutableArray<UIView *> *_extras;
  UISwipeActionPullView *_pull;
  SIMOutlineArrow *_arrow;
  UICellAccessoryOutlineDisclosure *_outline;
  NSInteger _level;
  BOOL _open;
}
@synthesize simSwipe = _simSwipe, simActions = _simActions;
- (void)simSetUp {
  _back = [[UIView alloc] initWithFrame:self.bounds];
  _back.userInteractionEnabled = NO;
  [self addSubview:_back];
  [super simSetUp];
  self.contentView.autoresizingMask = UIViewAutoresizingNone;
  CGFloat v = Now() ? 15 : 11;
  self.contentView.layoutMargins = UIEdgeInsetsMake(v, 16, v, 16);
  _line = [UIView new];
  _line.backgroundColor = UIColor.separatorColor;
  [self addSubview:_line];
  _accessories = @[];
  _extras = [NSMutableArray new];
  _indentationWidth = 10;
  self.clipsToBounds = YES;
}
- (void)prepareForReuse { [super prepareForReuse]; self.simSwipe = 0; self.simActions = nil; }
- (UIListContentConfiguration *)defaultContentConfiguration {
  SIMListRow r = self.simRow;
  UIListContentConfiguration *c = !r.header && !r.footer ? [UIListContentConfiguration cellConfiguration]
      : r.footer ? [UIListContentConfiguration groupedFooterConfiguration]
      : r.look == UICollectionLayoutListAppearancePlain ? [UIListContentConfiguration plainHeaderConfiguration] : [UIListContentConfiguration groupedHeaderConfiguration];
  NSDirectionalEdgeInsets m = c.directionalLayoutMargins;
  m.leading = m.trailing = r.on && r.look == UICollectionLayoutListAppearanceInsetGrouped && !Now() ? 20 : 16;
  if ((r.header || r.footer) && r.look == UICollectionLayoutListAppearanceInsetGrouped && !Now()) m.leading = m.trailing = 36;
  c.directionalLayoutMargins = m;
  return c;
}
- (BOOL)simTapToggles { return _outline && (_outline.style == UICellAccessoryOutlineDisclosureStyleHeader || (_outline.style == UICellAccessoryOutlineDisclosureStyleAutomatic && self.simRow.header)); }
- (void)simToggle {
  if (_outline.actionHandler) { _outline.actionHandler(); return; }
  id d = self.simCollection.dataSource;
  if ([d isKindOfClass:[UICollectionViewDiffableDataSource class]]) [d simToggleAt:[self.simCollection indexPathForCell:self]];
}
// The tree sets the level unless the app chose another.
- (void)simShowLevel:(NSInteger)l open:(BOOL)open {
  if (_indentationLevel == _level) self.indentationLevel = l;
  _level = l;
  if (open == _open) return;
  _open = open;
  _arrow.arrow.transform = Turn(open);
}
- (UIAccessibilityTraits)accessibilityTraits { return super.accessibilityTraits | (self.simTapToggles ? UIAccessibilityTraitButton : 0); }
- (void)setIndentationLevel:(NSInteger)l { _indentationLevel = l; [self setNeedsLayout]; }
- (void)setAccessories:(NSArray *)a animated:(BOOL)animated { self.accessories = a; }
- (void)setAccessories:(NSArray<UICellAccessory *> *)a {
  _accessories = [a copy];
  for (UIView *v in _extras) [v removeFromSuperview];
  [_extras removeAllObjects];
  _arrow = nil; _outline = nil;
  for (UICellAccessory *x in a) {
    UIView *v;
    if ([x isKindOfClass:[UICellAccessoryLabel class]]) {
      UILabel *l = [UILabel new];
      l.text = ((UICellAccessoryLabel *)x).text; l.font = ((UICellAccessoryLabel *)x).font; l.textColor = x.tintColor ?: UIColor.secondaryLabelColor;
      v = l;
    } else if ([x isKindOfClass:[UICellAccessoryCustomView class]]) v = ((UICellAccessoryCustomView *)x).customView;
    else if ([x isKindOfClass:[UICellAccessoryOutlineDisclosure class]]) {
      _outline = (UICellAccessoryOutlineDisclosure *)x;
      _arrow = [SIMOutlineArrow new];
      if (x.tintColor) _arrow.tintColor = x.tintColor;
      _arrow.arrow.transform = Turn(_open);
      _arrow.userInteractionEnabled = !self.simTapToggles;
      [_arrow addTarget:self action:@selector(simToggle) forControlEvents:UIControlEventTouchUpInside];
      v = _arrow;
    } else {
      BOOL check = [x isKindOfClass:[UICellAccessoryCheckmark class]];
      UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:check ? @"checkmark" : @"chevron.right"]];
      i.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:check ? 17 : 14 weight:UIImageSymbolWeightSemibold];
      i.tintColor = x.tintColor ?: check ? nil : UIColor.tertiaryLabelColor;
      i.accessibilityLabel = check ? @"checkmark" : @"chevron";
      v = i;
    }
    if (CGSizeEqualToSize(v.bounds.size, CGSizeZero)) [v sizeToFit];
    [_extras addObject:v];
    [self addSubview:v];
  }
  [self setNeedsLayout];
}
- (CGFloat)simContentWidth:(CGFloat)w {
  for (UIView *v in _extras) w -= v == _arrow ? 35 : v.bounds.size.width + 10;
  return _extras.count ? w - 10 : w;
}
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)a {
  if (!a.simSelfHeight || a.simSelfWidth) return [super preferredLayoutAttributesFittingAttributes:a];
  SIMListRow r = a.simRow;
  CGFloat in = _indentationLevel * _indentationWidth, h = SIMFitHeight([self simFitted], [self simContentWidth:a.size.width] - in);
  h = SIMCeilToPixel(MAX(h, r.on && !r.header && !r.footer ? (Now() ? 52 : 44) : 0));
  a = [a copy];
  if (h > 0) a.size = CGSizeMake(a.size.width, h);
  return a;
}
- (void)simShowState {
  [super simShowState];
  SIMListRow r = self.simRow;
  UIColor *base = r.header || r.footer ? nil : r.look == UICollectionLayoutListAppearanceGrouped || r.look == UICollectionLayoutListAppearanceInsetGrouped ? UIColor.secondarySystemGroupedBackgroundColor : nil;
  BOOL on = self.selected || self.highlighted;
  _back.hidden = self.backgroundConfiguration != nil;
  _back.backgroundColor = on ? UIColor.systemGray4Color : base;
}
- (void)setSimRow:(SIMListRow)r {
  [super setSimRow:r];
  _line.hidden = !r.separator;
  BOOL round = r.look == UICollectionLayoutListAppearanceInsetGrouped && !r.header && !r.footer && (r.first || r.last);
  self.layer.cornerRadius = round ? (Now() ? 26 : 10) : 0;
  self.layer.cornerCurve = kCACornerCurveContinuous;
  self.layer.maskedCorners = (r.first ? kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner : 0) | (r.last ? kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner : 0);
  [self simShowState];
  [self setNeedsLayout];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  CGFloat k = UIScreen.mainScreen.scale, in = _indentationLevel * _indentationWidth, dx = -_simSwipe;
#define PX(v) (round((v) * k) / k)
  _back.frame = CGRectOffset(b, dx, 0);
  self.contentView.frame = CGRectMake(dx + in, 0, [self simContentWidth:b.size.width] - in, b.size.height);
  CGFloat x = b.size.width - 20 + dx;
  for (UIView *v in _extras.reverseObjectEnumerator) {
    CGSize s = v.bounds.size;
    if (v == _arrow) { v.frame = CGRectMake(PX(x - 29), PX((b.size.height - 44) / 2), 44, 44); x -= 35; continue; }
    v.frame = CGRectMake(PX(x - s.width), PX((b.size.height - s.height) / 2), s.width, s.height);
    x -= s.width + 10;
  }
  CGFloat left = ([_content isKindOfClass:[UIListContentView class]] ? ((UIListContentView *)_content).simTextLeading : 16) + in, t = Now() ? 1 : 1 / k;
  _line.frame = CGRectMake(left + dx, b.size.height - t, MAX(0, b.size.width - left - (Now() ? 16 : 0)), t);
  [_pull simPlaceIn:b swipe:_simSwipe];
#undef PX
}
- (void)setSimActions:(NSArray<UIContextualAction *> *)a {
  _simActions = [a copy];
  [_pull removeFromSuperview];
  _pull = nil;
  if (!a.count) return;
  __weak UICollectionViewListCell *me = self;
  _pull = [[UISwipeActionPullView alloc] initWithActions:a perform:^(UIContextualAction *x, UIView *source) { [me.simCollection simPerform:x from:source]; }];
  [self insertSubview:_pull atIndex:0];
}
- (void)setSimSwipe:(CGFloat)s { _simSwipe = s; [self setNeedsLayout]; [self layoutIfNeeded]; }

// Read as one element that says all of its text.
- (NSString *)joined {
  id c = _content.configuration;
  if (![c isKindOfClass:[UIListContentConfiguration class]]) return nil;
  UIListContentConfiguration *l = c;
  NSMutableArray *a = [NSMutableArray new];
  NSString *t = l.text ?: l.attributedText.string, *s = l.secondaryText ?: l.secondaryAttributedText.string;
  if (t.length) [a addObject:t];
  if (s.length) [a addObject:s];
  return a.count ? [a componentsJoinedByString:@", "] : nil;
}
- (BOOL)isAccessibilityElement { return [self joined] != nil; }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: [self joined]; }
- (NSString *)accessibilityValue {
  if (super.accessibilityValue) return super.accessibilityValue;
  for (UICellAccessory *a in _accessories) if ([a isKindOfClass:[UICellAccessoryLabel class]]) return ((UICellAccessoryLabel *)a).text;
  return nil;
}
- (NSArray *)simAccessibilityChildren {
  NSMutableArray *a = [NSMutableArray new];
  if ([_content isKindOfClass:[UIListContentView class]]) { for (UIView *v in _content.subviews) if (![v isKindOfClass:[UIImageView class]]) [a addObject:v]; }
  else [a addObjectsFromArray:self.contentView.subviews];
  for (UIView *v in _extras) [a insertObject:v atIndex:MIN(1, a.count)];
  if (_pull) [a addObjectsFromArray:_pull.subviews];
  if ([self isMemberOfClass:[UICollectionViewListCell class]]) return a;
  // Many apps add their views to the cell itself
  for (UIView *v in self.subviews)
    if (v.isAccessibilityElement && v != self.contentView && v != self.backgroundView && v != self.selectedBackgroundView && v != _plate && v != _pull && ![a containsObject:v]) [a addObject:v];
  return a;
}
@end
