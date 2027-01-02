#import "UICollectionViewPrivate.h"
#import "SIMNib.h"

static BOOL Now(void) { return SIMSystemVersion() >= 26; }


@implementation UICollectionReusableView
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) _simReuse = [[c decodeObjectForKey:@"reuseIdentifier"] copy]; return self; }
- (NSString *)reuseIdentifier { return _simReuse; }
- (void)setBackgroundColor:(UIColor *)c { [super setBackgroundColor:c]; if (self.simPinned) SIMVeil(self, YES); }
- (void)prepareForReuse {}
- (void)willTransitionFromLayout:(UICollectionViewLayout *)a toLayout:(UICollectionViewLayout *)b {}
- (void)didTransitionFromLayout:(UICollectionViewLayout *)a toLayout:(UICollectionViewLayout *)b {}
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

// Grows with its cell. Apps can see that it has no autoresizing mask on iOS, and some check that.
@interface UIView (SIMAutoresizing)
- (void)simAutoresizeFrom:(CGSize)old to:(CGSize)now;
@end
@interface SIMCellContent : UIView @property(nonatomic) BOOL simStays; @end
@implementation SIMCellContent
- (void)simAutoresizeFrom:(CGSize)old to:(CGSize)now {
  if (_simStays || self.autoresizingMask) { [super simAutoresizeFrom:old to:now]; return; }
  CGRect f = self.frame;
  f.size = CGSizeMake(MAX(0, f.size.width + now.width - old.width), MAX(0, f.size.height + now.height - old.height));
  self.frame = f;
}
@end

@implementation UICollectionViewCell {
 @protected
  UIView<UIContentView> *_content;
  UIView *_plate;  // what backgroundConfiguration draws
  BOOL _stale, _rounded;
}
- (void)dragStateDidChange:(UICollectionViewCellDragState)s {}
- (void)simSetUp {
  _stale = _automaticallyUpdatesContentConfiguration = _automaticallyUpdatesBackgroundConfiguration = YES;
  _contentView = [[SIMCellContent alloc] initWithFrame:self.bounds];
  [self addSubview:_contentView];
}
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) [self simSetUp]; return self; }
- (void)prepareForReuse { [super prepareForReuse]; self.highlighted = NO; self.selected = NO; _stale = YES; }
- (UIView *)simFitted { [self simUpdateConfiguration]; return _content ?: _contentView; }
- (void)setBackgroundView:(UIView *)v { [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) [self insertSubview:v atIndex:0]; [self.layer setNeedsLayout]; }
- (void)setSelectedBackgroundView:(UIView *)v { [_selectedBackgroundView removeFromSuperview]; _selectedBackgroundView = v; if (v) [self insertSubview:v belowSubview:_contentView]; [self simShowState]; [self.layer setNeedsLayout]; }
// The list rounds its cells of every class, not only its own.
- (void)setSimRow:(SIMListRow)r {
  BOOL look = r.look != self.simRow.look || r.on != self.simRow.on;
  [super setSimRow:r];
  BOOL round = r.on && r.look == UICollectionLayoutListAppearanceInsetGrouped && !r.header && !r.footer && (r.first || r.last);
  if (round || _rounded) {
    self.layer.cornerRadius = round ? (Now() ? 26 : 10) : 0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.maskedCorners = (r.first ? kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner : 0) | (r.last ? kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner : 0);
    self.clipsToBounds = YES;
  }
  _rounded = round;
  if (look && _backgroundConfiguration) [self setNeedsUpdateConfiguration];
}
- (void)simShowState { _selectedBackgroundView.hidden = !(_selected || _highlighted); }
- (void)setSelected:(BOOL)s { if (s == _selected) return; _selected = s; [self simShowState]; [self setNeedsUpdateConfiguration]; }
- (void)setHighlighted:(BOOL)h { if (h == _highlighted) return; _highlighted = h; [self simShowState]; [self setNeedsUpdateConfiguration]; }
- (id<UIContentConfiguration>)contentConfiguration { return _content.configuration; }
- (void)setContentConfiguration:(id<UIContentConfiguration>)c {
  if (_automaticallyUpdatesContentConfiguration) c = SIMUpdatedContent(c, self.configurationState);
  _content = SIMInstallContent(_content, c, _contentView);
  [self.layer setNeedsLayout];
}
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration { return [UIBackgroundConfiguration listPlainCellConfiguration]; }
- (void)setBackgroundConfiguration:(UIBackgroundConfiguration *)c {
  SIMListRow r = self.simRow;
  c = [c simInGroups:r.on && (r.look == UICollectionLayoutListAppearanceGrouped || r.look == UICollectionLayoutListAppearanceInsetGrouped)];
  if (c && _automaticallyUpdatesBackgroundConfiguration) c = [c updatedConfigurationForState:self.configurationState];
  _backgroundConfiguration = c = [c copy];
  _plate = SIMInstallBackground(_plate, c, self);
  [self.layer setNeedsLayout];
}
- (UICellConfigurationState *)configurationState {
  UICellConfigurationState *s = [[UICellConfigurationState alloc] initWithTraitCollection:self.traitCollection];
  s.selected = _selected; s.highlighted = _highlighted; s.editing = self.simCollection.editing; s.disabled = !self.userInteractionEnabled;
  return s;
}
- (void)setConfigurationUpdateHandler:(void (^)(__kindof UICollectionViewCell *, UICellConfigurationState *))h { _configurationUpdateHandler = [h copy]; [self setNeedsUpdateConfiguration]; }
- (void)setNeedsUpdateConfiguration { _stale = YES; [self.layer setNeedsLayout]; }
- (void)simUpdateConfiguration {
  if (!_stale) return;
  _stale = NO;
  __weak typeof(self) weak = self;
  SIMTrackModelAlways(self, @selector(updateConfigurationUsingState:), ^{ [self updateConfigurationUsingState:self.configurationState]; }, ^{ [weak setNeedsUpdateConfiguration]; });
}
- (void)updateConfigurationUsingState:(UICellConfigurationState *)s {
  if (_content && _automaticallyUpdatesContentConfiguration) { id was = _content.configuration, now = SIMUpdatedContent(was, s); if (now != was) self.contentConfiguration = now; }
  if (_backgroundConfiguration && _automaticallyUpdatesBackgroundConfiguration) self.backgroundConfiguration = _backgroundConfiguration;
  if (_configurationUpdateHandler) _configurationUpdateHandler(self, s);
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUICollectionViewCell]; }]; }
- (void)simPlaceUICollectionViewCell {
  [self simUpdateConfiguration];
  [super layoutSubviews];
  // A storyboard's content view has no autoresizing, and fills the cell all the same.
  if (![self isKindOfClass:UICollectionViewListCell.class]) _contentView.frame = self.bounds;
  _backgroundView.frame = _selectedBackgroundView.frame = CGRectOffset(self.bounds, self.simShift, 0);
  SIMPlaceBackground(_plate, _backgroundConfiguration, CGRectOffset(self.bounds, self.simShift, 0));
}
/// How far a swipe has moved what the cell shows.
- (CGFloat)simShift { return 0; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:UITouchPhaseBegan]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:[self pointInside:[[t anyObject] locationInView:self] withEvent:e] ? UITouchPhaseEnded : UITouchPhaseCancelled]; }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self.simCollection simCell:self touch:UITouchPhaseCancelled]; }
@end

#pragma mark List cell
@implementation UICellAccessory
@end
#define EDITING(name) @implementation name \
- (instancetype)init { if ((self = [super init])) self.displayedState = UICellAccessoryDisplayedStateWhenEditing; return self; } \
@end
EDITING(UICellAccessoryDelete)
EDITING(UICellAccessoryInsert)
EDITING(UICellAccessoryMultiselect)
@implementation UICellAccessoryReorder
- (instancetype)init { if ((self = [super init])) { self.displayedState = UICellAccessoryDisplayedStateWhenEditing; _showsVerticalSeparator = YES; } return self; }
@end
@implementation UICellAccessoryDetail
@end
@implementation UICellAccessoryDisclosureIndicator
@end
@implementation UICellAccessoryCheckmark
@end
@implementation UICellAccessoryLabel
- (instancetype)initWithText:(NSString *)t { if ((self = [super init])) { _text = [t copy]; _font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; } return self; }
@end
@implementation UICellAccessoryCustomView
- (instancetype)initWithCustomView:(UIView *)v { if ((self = [super init])) { _customView = v; _placement = UICellAccessoryPlacementTrailing; } return self; }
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
// A symbol to tap or drag, in an area that is easy to hit.
@interface SIMAccessoryButton : UIControl
@property(nonatomic, readonly) UIImageView *image;
@property(nonatomic, copy) void (^tapped)(void);
@property(nonatomic, copy) void (^moved)(UITouch *touch);
- (void)show:(NSString *)symbol tint:(UIColor *)tint label:(NSString *)label;
@end
@implementation SIMAccessoryButton
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _image = [UIImageView new];
    _image.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:20];
    [self addSubview:_image];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
  }
  return self;
}
- (void)show:(NSString *)n tint:(UIColor *)t label:(NSString *)l { _image.image = [UIImage systemImageNamed:n]; _image.tintColor = t; [_image sizeToFit]; self.accessibilityLabel = l; [self.layer setNeedsLayout]; }
- (void)tap { if (_tapped) _tapped(); }
- (void)layoutSubviews { [super layoutSubviews]; _image.center = CGPointMake(self.bounds.size.width / 2, self.bounds.size.height / 2); }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (UIAccessibilityTraits)accessibilityTraits { return UIAccessibilityTraitButton; }
#define PASS(name) - (void)name:(NSSet *)t withEvent:(UIEvent *)e { if (_moved) _moved([t anyObject]); else [super name:t withEvent:e]; }
PASS(touchesBegan)
PASS(touchesMoved)
PASS(touchesEnded)
PASS(touchesCancelled)
@end
static const CGFloat kLead = 38, kGrip = 42;  // as in tables
@implementation UICollectionViewListCell {
  NSMutableArray<UIView *> *_leads;
  SIMAccessoryButton *_pick, *_grip;
  CGPoint _held;  // from the finger to the middle of the cell
  UIView *_back, *_line, *_topLine;
  SIMPanelShadow *_pickShade;
  UILayoutGuide *_separatorGuide; NSLayoutConstraint *_guideStart, *_guideEnd;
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
  ((SIMCellContent *)self.contentView).simStays = YES;
  CGFloat v = Now() ? 15 : 11;
  self.contentView.layoutMargins = UIEdgeInsetsMake(v, 16, v, 16);
  _line = [UIView new];
  _line.backgroundColor = UIColor.separatorColor;
  [self addSubview:_line];
  _accessories = @[];
  _extras = [NSMutableArray new];
  _leads = [NSMutableArray new];
  _indentationWidth = 10;
  self.clipsToBounds = YES;
}
- (void)prepareForReuse { [super prepareForReuse]; self.simSwipe = 0; self.simActions = nil; }
- (UIListContentConfiguration *)defaultContentConfiguration {
  SIMListRow r = self.simRow;
  if (r.look >= UICollectionLayoutListAppearanceSidebar && !r.footer) {
    if (!r.header) return [UIListContentConfiguration sidebarCellConfiguration];
    UIListContentConfiguration *h = [UIListContentConfiguration sidebarHeaderConfiguration];
    // The first item of a section has the section's own margins around it. A header beside the items doesn't.
    NSDirectionalEdgeInsets m = h.directionalLayoutMargins;
    if (r.on && SIMIsPad() && !Now()) { m.leading = m.trailing = 8; h.directionalLayoutMargins = m; }
    return h;
  }
  UIListContentConfiguration *c = !r.header && !r.footer ? [UIListContentConfiguration cellConfiguration]
      : r.footer ? r.look == UICollectionLayoutListAppearancePlain ? [UIListContentConfiguration plainFooterConfiguration] : [UIListContentConfiguration groupedFooterConfiguration]
      : r.look == UICollectionLayoutListAppearancePlain ? [UIListContentConfiguration plainHeaderConfiguration] : [UIListContentConfiguration groupedHeaderConfiguration];
  NSDirectionalEdgeInsets m = c.directionalLayoutMargins;
  m.leading = m.trailing = r.on && r.look < UICollectionLayoutListAppearanceSidebar && !Now() ? 20 : 16;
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
// Rows under the header of a sidebar start where other rows do (an app's picture from iOS 14).
- (CGFloat)simIndent { return MAX(0, _indentationLevel - (self.simRow.headed && _indentationLevel == _level ? 1 : 0)) * _indentationWidth; }
- (void)setIndentationLevel:(NSInteger)l { _indentationLevel = l; [self.layer setNeedsLayout]; }
- (void)setAccessories:(NSArray *)a animated:(BOOL)animated { self.accessories = a; }
- (void)setAccessories:(NSArray<UICellAccessory *> *)a {
  _accessories = [a copy];
  for (UIView *v in [_extras arrayByAddingObjectsFromArray:_leads]) [v removeFromSuperview];
  [_extras removeAllObjects]; [_leads removeAllObjects];
  _arrow = nil; _outline = nil; _pick = _grip = nil;
  BOOL editing = self.simCollection.editing;
  __weak UICollectionViewListCell *me = self;
  for (UICellAccessory *x in a) {
    if (x.displayedState != UICellAccessoryDisplayedStateAlways && editing != (x.displayedState == UICellAccessoryDisplayedStateWhenEditing)) continue;
    UIView *v;
    BOOL plus = [x isKindOfClass:[UICellAccessoryInsert class]], minus = [x isKindOfClass:[UICellAccessoryDelete class]], pick = [x isKindOfClass:[UICellAccessoryMultiselect class]];
    if (plus || minus || pick) {
      SIMAccessoryButton *b = [[SIMAccessoryButton alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
      if (pick) { _pick = b; b.userInteractionEnabled = NO; b.image.tintColor = x.tintColor; [self simShowPick]; }
      else [b show:plus ? @"plus.circle.fill" : @"minus.circle.fill" tint:x.tintColor ?: plus ? UIColor.systemGreenColor : UIColor.systemRedColor label:plus ? @"Insert" : @"Remove"];
      void (^act)(void) = plus ? ((UICellAccessoryInsert *)x).actionHandler : minus ? ((UICellAccessoryDelete *)x).actionHandler : nil;
      b.tapped = act ?: minus ? ^{ [me.simCollection simOpenActionsOf:me]; } : nil;
      b.hidden = x.hidden;
      [_leads addObject:b];
      [self addSubview:b];
      continue;
    }
    if ([x isKindOfClass:[UICellAccessoryReorder class]]) {
      _grip = [[SIMAccessoryButton alloc] initWithFrame:CGRectMake(0, 0, kGrip, 44)];
      [_grip show:@"line.3.horizontal" tint:x.tintColor ?: UIColor.tertiaryLabelColor label:@"Reorder"];
      _grip.moved = ^(UITouch *t) { [me simDrag:t]; };
      _grip.hidden = x.hidden;
      [self addSubview:_grip];
      continue;
    }
    if ([x isKindOfClass:[UICellAccessoryDetail class]]) {
      SIMAccessoryButton *b = [[SIMAccessoryButton alloc] initWithFrame:CGRectMake(0, 0, 24, 44)];
      [b show:@"info.circle" tint:x.tintColor label:@"More Info"];
      b.tapped = ((UICellAccessoryDetail *)x).actionHandler;
      v = b;
    } else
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
      UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:check ? @"checkmark" : @"chevron.forward"]];
      i.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:check ? 17 : 14 weight:UIImageSymbolWeightSemibold];
      i.tintColor = x.tintColor ?: check ? nil : UIColor.tertiaryLabelColor;
      i.accessibilityLabel = check ? @"checkmark" : @"chevron";
      v = i;
    }
    if (CGSizeEqualToSize(v.bounds.size, CGSizeZero)) [v sizeToFit];
    v.hidden = x.hidden;
    BOOL lead = [x isKindOfClass:[UICellAccessoryCustomView class]] && ((UICellAccessoryCustomView *)x).placement == UICellAccessoryPlacementLeading;
    [lead ? _leads : _extras addObject:v];
    [self addSubview:v];
  }
  [self.layer setNeedsLayout];
}
- (void)simShowPick {
  if (!_pick) return;
  UIColor *own = nil;
  for (UICellAccessory *x in _accessories) if ([x isKindOfClass:[UICellAccessoryMultiselect class]]) own = x.tintColor;
  [_pick show:self.selected ? @"checkmark.circle.fill" : @"circle" tint:self.selected ? own : UIColor.tertiaryLabelColor label:self.selected ? @"Selected" : @"Not selected"];
}
// What comes and goes with editing fades, and the content slides.
- (void)simEditingChanged {
  BOOL any = NO;
  for (UICellAccessory *x in _accessories) any |= x.displayedState != UICellAccessoryDisplayedStateAlways;
  if (!any) return;
  CGRect was = self.contentView.frame, line = _line.frame;
  NSArray *old = [_extras arrayByAddingObjectsFromArray:_leads];
  [UIView performWithoutAnimation:^{
    self.accessories = self->_accessories;
    [self layoutIfNeeded];
  }];
  CGRect is = self.contentView.frame, line2 = _line.frame;
  NSMutableArray<UIView *> *new = [[_extras arrayByAddingObjectsFromArray:_leads] mutableCopy];
  if (_grip) [new addObject:_grip];
  [new removeObjectsInArray:old];  // custom views stay
  [UIView performWithoutAnimation:^{ self.contentView.frame = was; self->_line.frame = line; for (UIView *v in new) v.alpha = 0; }];
  [UIView animateWithDuration:0.3 animations:^{ self.contentView.frame = is; self->_line.frame = line2; for (UIView *v in new) v.alpha = 1; }];
}
- (void)simDrag:(UITouch *)t {
  UICollectionView *c = self.simCollection;
  CGPoint q = [t locationInView:c];
  if (t.phase == UITouchPhaseBegan) {
    CGPoint m = [c convertPoint:self.center fromView:self.superview];
    _held = CGPointMake(m.x, m.y - q.y);  // rows only go up and down
    NSIndexPath *p = [c indexPathForCell:self];
    if (p) [c beginInteractiveMovementForItemAtIndexPath:p];
  } else if (t.phase == UITouchPhaseMoved) [c updateInteractiveMovementTargetPosition:CGPointMake(_held.x, q.y + _held.y)];
  else if (t.phase == UITouchPhaseEnded) [c endInteractiveMovement];
  else if (t.phase == UITouchPhaseCancelled) [c cancelInteractiveMovement];
}
- (CGFloat)simLead {
  CGFloat x = 0;
  for (UIView *v in _leads) x += [v isKindOfClass:[SIMAccessoryButton class]] ? kLead : v.bounds.size.width + 12;
  return x;
}
- (CGFloat)simContentWidth:(CGFloat)w {
  w -= [self simLead];
  for (UIView *v in _extras) w -= v == _arrow ? 35 : v.bounds.size.width + 10;
  if (_grip) w -= kGrip - 2;
  return _extras.count || _grip ? w - 10 : w;
}
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)a {
  if (!a.simSelfHeight || a.simSelfWidth) return [super preferredLayoutAttributesFittingAttributes:a];
  SIMListRow r = a.simRow;
  CGFloat in = MAX(0, _indentationLevel - (r.headed && _indentationLevel == _level ? 1 : 0)) * _indentationWidth, h = SIMFitHeight([self simFitted], [self simContentWidth:a.size.width] - in);
  h = SIMCeilToPixel(MAX(h, r.on && !r.header && !r.footer ? (Now() && !(SIMIsPad() && r.look == UICollectionLayoutListAppearanceSidebar) ? 52 : 44) : 0));
  a = [a copy];
  if (h > 0) a.size = CGSizeMake(a.size.width, h);
  return a;
}
// Measured on an iPad: with iOS 18.0 a light card with a shadow, and a black symbol. With iOS 27.2 a capsule in the tint color, and all in it white.
static BOOL PadSidebar(void) { return SIMIsPad(); }
- (void)simPickInSidebar:(BOOL)on {
  if (Now()) {
    _back.backgroundColor = on ? self.tintColor : nil;
    if ([_content isKindOfClass:[UIListContentView class]]) ((UIListContentView *)_content).simPicked = on;
    return;
  }
  BOOL floats = SIMInFloatingColumn(self);
  _back.backgroundColor = !on ? nil : floats ? [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:1 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.1 : 0.2]; }] : UIColor.secondarySystemGroupedBackgroundColor;
  if (on && !_pickShade) { [_pickShade = [SIMPanelShadow new] small]; [self insertSubview:_pickShade atIndex:0]; }
  _pickShade.hidden = !on;
  if ([_content isKindOfClass:[UIListContentView class]]) ((UIListContentView *)_content).simPicked = on;
  self.layer.masksToBounds = NO;
}
- (void)simShowState {
  [super simShowState];
  SIMListRow r = self.simRow;
  UIColor *base = r.header || r.footer ? nil : r.look == UICollectionLayoutListAppearanceGrouped || r.look == UICollectionLayoutListAppearanceInsetGrouped ? UIColor.secondarySystemGroupedBackgroundColor : nil;
  BOOL on = self.selected || self.highlighted;
  _back.hidden = self.backgroundConfiguration != nil;
  if (r.look == UICollectionLayoutListAppearanceSidebar) { if (!PadSidebar() || !Now()) _back.layer.cornerRadius = 10; _back.layer.cornerCurve = kCACornerCurveContinuous; }
  if (r.look == UICollectionLayoutListAppearanceSidebar && PadSidebar()) [self simPickInSidebar:on];
  else _back.backgroundColor = on ? UIColor.systemGray4Color : base;
  [self simShowPick];
}
- (void)setSimRow:(SIMListRow)r {
  [super setSimRow:r];
  UIListSeparatorConfiguration *q = self.simSeparator;
  _line.hidden = q.bottomSeparatorVisibility == UIListSeparatorVisibilityAutomatic ? !r.separator : q.bottomSeparatorVisibility == UIListSeparatorVisibilityHidden;
  _line.backgroundColor = q ? q.color : UIColor.separatorColor;
  BOOL top = q.topSeparatorVisibility == UIListSeparatorVisibilityVisible || (r.topSeparator && q.topSeparatorVisibility != UIListSeparatorVisibilityHidden);
  if (top && !_topLine) [self addSubview:_topLine = [UIView new]];
  _topLine.hidden = !top; _topLine.backgroundColor = _line.backgroundColor;
  [self simShowState];
  [self.layer setNeedsLayout];
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUICollectionViewListCell]; }]; }
- (void)simPlaceUICollectionViewListCell {
  [super layoutSubviews];
  CGRect b = self.bounds;
  CGFloat k = UIScreen.mainScreen.scale, in = [self simIndent], dx = -_simSwipe;
#define PX(v) (round((v) * k) / k)
  _back.frame = CGRectOffset(self.simRow.look == UICollectionLayoutListAppearanceSidebar ? CGRectInset(b, PadSidebar() ? 0 : 8, 0) : b, dx, 0);
  if (PadSidebar() && Now() && self.simRow.look == UICollectionLayoutListAppearanceSidebar) _back.layer.cornerRadius = MIN(22, b.size.height / 2);
  if (_pickShade) [_pickShade around:[UIBezierPath bezierPathWithRoundedRect:(CGRect){CGPointZero, _back.bounds.size} cornerRadius:10] in:_back.frame];
  CGFloat lead = [self simLead], at = dx;
  self.contentView.frame = CGRectMake(dx + lead + in, 0, [self simContentWidth:b.size.width] - in, b.size.height);
  for (UIView *v in _leads) {
    CGSize s = v.bounds.size;
    if ([v isKindOfClass:[SIMAccessoryButton class]]) { v.frame = CGRectMake(at + 9, 0, 44, b.size.height); at += kLead; }
    else { v.frame = CGRectMake(PX(at + 16), PX((b.size.height - s.height) / 2), s.width, s.height); at += s.width + 12; }
  }
  CGFloat x = b.size.width - 20 + dx, uneven = 0;
  // The arrow of a header is beside its text, which often is below the middle.
  if (self.simRow.header && [_content isKindOfClass:[UIListContentView class]]) {
    NSDirectionalEdgeInsets m = ((UIListContentConfiguration *)((UIListContentView *)_content).configuration).directionalLayoutMargins;
    uneven = m.top - m.bottom;
  }
  if (_grip) { _grip.frame = CGRectMake(b.size.width - kGrip - 8 + dx, 0, kGrip, b.size.height); x -= kGrip - 4; }
  for (UIView *v in _extras.reverseObjectEnumerator) {
    CGSize s = v.bounds.size;
    if (v == _arrow) { v.frame = CGRectMake(PX(x - 29), PX((b.size.height + uneven) / 2 - 22), 44, 44); x -= 35; continue; }
    v.frame = CGRectMake(PX(x - s.width), PX((b.size.height - s.height) / 2), s.width, s.height);
    x -= s.width + 10;
  }
  CGFloat left = ([_content isKindOfClass:[UIListContentView class]] ? ((UIListContentView *)_content).simTextLeading : 16) + in + lead, t = Now() ? 1 : 1 / k;
  CGFloat right = Now() ? 16 : 0;
  if (_separatorGuide) {
    _guideStart.constant = left; _guideEnd.constant = -right;
    CGRect g = _separatorGuide.layoutFrame;
    if (g.size.width > 0) { left = self.simRTL ? b.size.width - CGRectGetMaxX(g) : g.origin.x; right = MAX(0, b.size.width - left - g.size.width); }
  }
  UIListSeparatorConfiguration *q = self.simSeparator;
  // Measured on iOS 18.0: insets of which only one side is set count for nothing. The outer lines of a grouped list have none.
  const BOOL ends = self.simRow.look == UICollectionLayoutListAppearanceGrouped && !Now();
#define LINE(v, i, y, end) { BOOL own = q && i.leading != CGFLOAT_MAX && i.trailing != CGFLOAT_MAX; CGFloat a = own ? i.leading : end ? 0 : left, e = own ? i.trailing : end ? 0 : right; v.frame = CGRectMake(a + dx, y, MAX(0, b.size.width - a - e), t); }
  LINE(_line, q.bottomSeparatorInsets, b.size.height - t, (ends && self.simRow.last))
  if (_topLine) LINE(_topLine, q.topSeparatorInsets, 0, (ends && self.simRow.first))
#undef LINE
  [_pull simPlaceIn:b swipe:_simSwipe];
#undef PX
}
- (UILayoutGuide *)separatorLayoutGuide {
  if (_separatorGuide) return _separatorGuide;
  UILayoutGuide *g = _separatorGuide = [UILayoutGuide new];
  [self addLayoutGuide:g];
  _guideStart = [g.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16];
  _guideEnd = [g.trailingAnchor constraintEqualToAnchor:self.trailingAnchor];
  _guideStart.priority = _guideEnd.priority = 100;  // the app's own go first
  NSLayoutConstraint *low = [g.bottomAnchor constraintEqualToAnchor:self.bottomAnchor], *high = [g.heightAnchor constraintEqualToConstant:1];
  low.priority = high.priority = 100;
  [NSLayoutConstraint activateConstraints:@[ _guideStart, _guideEnd, low, high ]];
  return g;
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
- (CGFloat)simShift { return -_simSwipe; }
- (void)setSimSwipe:(CGFloat)s { _simSwipe = s; [self.layer setNeedsLayout]; [self layoutIfNeeded]; }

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
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, [self joined] != nil); }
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
  [a insertObjects:_leads atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, _leads.count)]];
  if (_grip) [a addObject:_grip];
  if (_pull) [a addObjectsFromArray:_pull.subviews];
  if ([self isMemberOfClass:[UICollectionViewListCell class]]) return a;
  // Many apps add their views to the cell itself
  for (UIView *v in self.subviews)
    if (v.isAccessibilityElement && v != self.contentView && v != self.backgroundView && v != self.selectedBackgroundView && v != _plate && v != _pull && ![a containsObject:v]) [a addObject:v];
  return a;
}
@end
