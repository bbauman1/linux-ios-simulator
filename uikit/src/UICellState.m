// The states of cells and headers, and the backgrounds that follow them.
#import "UIKitPrivate.h"

@implementation UIViewConfigurationState { NSMutableDictionary *_own; }
@synthesize traitCollection = _traitCollection;
- (instancetype)initWithTraitCollection:(UITraitCollection *)t { if ((self = [super init])) _traitCollection = t; return self; }
- (UITraitCollection *)traitCollection { return _traitCollection ?: UITraitCollection.currentTraitCollection; }
- (id)copyWithZone:(NSZone *)z {
  UIViewConfigurationState *s = [[UIViewConfigurationState alloc] initWithTraitCollection:_traitCollection];
  s.disabled = _disabled; s.highlighted = _highlighted; s.selected = _selected; s.focused = _focused; s.pinned = _pinned;
  s->_own = [_own mutableCopy];
  return s;
}
- (id)customStateForKey:(UIConfigurationStateCustomKey)k { return _own[k]; }
- (void)setCustomState:(id)v forKey:(UIConfigurationStateCustomKey)k { if (!_own) _own = [NSMutableDictionary new]; _own[k] = v; }
@end
@implementation UICellConfigurationState { NSMutableDictionary *_own; }
@synthesize traitCollection = _traitCollection;
- (instancetype)initWithTraitCollection:(UITraitCollection *)t { if ((self = [super init])) _traitCollection = t; return self; }
- (UITraitCollection *)traitCollection { return _traitCollection ?: UITraitCollection.currentTraitCollection; }
- (id)copyWithZone:(NSZone *)z {
  UICellConfigurationState *s = [[UICellConfigurationState alloc] initWithTraitCollection:_traitCollection];
  s.disabled = _disabled; s.highlighted = _highlighted; s.selected = _selected; s.focused = _focused; s.editing = _editing; s.swiped = _swiped;
  s.pinned = _pinned; s.expanded = _expanded; s.reordering = _reordering; s.cellDragState = _cellDragState; s.cellDropState = _cellDropState;
  s->_own = [_own mutableCopy];
  return s;
}
- (id)customStateForKey:(UIConfigurationStateCustomKey)k { return _own[k]; }
- (void)setCustomState:(id)v forKey:(UIConfigurationStateCustomKey)k { if (!_own) _own = [NSMutableDictionary new]; _own[k] = v; }
@end

// The unavailable page has a state of its own kind, which cells don't have.
id SIMUpdatedContent(id c, id state) {
  return c && ![c isKindOfClass:[UIContentUnavailableConfiguration class]] && [c respondsToSelector:@selector(updatedConfigurationForState:)] ? [c updatedConfigurationForState:state] : c;
}

@implementation UIShadowProperties
- (instancetype)init { if ((self = [super init])) { _color = UIColor.blackColor; _radius = 3; _offset = CGSizeMake(0, -3); } return self; }
- (id)copyWithZone:(NSZone *)z {
  UIShadowProperties *p = [UIShadowProperties new];
  p.color = _color; p.opacity = _opacity; p.radius = _radius; p.offset = _offset; p.path = _path;
  return p;
}
@end
@implementation UIBackgroundConfiguration { UIShadowProperties *_shadowProperties;
  UIImageView *_picture; UIVisualEffectView *_effect;
  UIColor *_usual;  // the list's own colour, as long as the app hasn't chosen one
  BOOL _followsList;  // it depends on the list that the cell is in
}
- (UIView *)simContent {
  if (_customView) return _customView;
  if (_image) {
    if (!_picture) { _picture = [UIImageView new]; _picture.clipsToBounds = YES; }
    _picture.image = _image; _picture.contentMode = _imageContentMode;
    return _picture;
  }
  if (!_visualEffect) return nil;
  if (!_effect) _effect = [[UIVisualEffectView alloc] initWithEffect:_visualEffect];
  if (_effect.effect != _visualEffect) _effect.effect = _visualEffect;
  return _effect;
}
static UIBackgroundConfiguration *Usual(Class c, UIColor *color) { UIBackgroundConfiguration *b = [c new]; b->_usual = b->_backgroundColor = color; return b; }
+ (instancetype)clearConfiguration { return [self new]; }
+ (instancetype)listPlainCellConfiguration { return Usual(self, UIColor.systemBackgroundColor); }
+ (instancetype)listGroupedCellConfiguration { return Usual(self, UIColor.secondarySystemGroupedBackgroundColor); }
+ (instancetype)listSidebarCellConfiguration { UIBackgroundConfiguration *b = Usual(self, UIColor.clearColor); b.cornerRadius = 10; return b; }
+ (instancetype)listAccompaniedSidebarCellConfiguration { return [self listSidebarCellConfiguration]; }
+ (instancetype)listSidebarHeaderConfiguration { return [self new]; }
+ (instancetype)listCellConfiguration { UIBackgroundConfiguration *c = [self listPlainCellConfiguration]; c->_followsList = YES; return c; }
- (UIBackgroundConfiguration *)simInGroups:(BOOL)grouped {
  if (!_followsList || !_usual || !grouped) return self;
  UIBackgroundConfiguration *c = [self copy];
  c->_usual = UIColor.secondarySystemGroupedBackgroundColor;
  if (_backgroundColor == _usual) c->_backgroundColor = c->_usual;
  return c;
}
+ (instancetype)listHeaderConfiguration { return [self new]; }
+ (instancetype)listFooterConfiguration { return [self new]; }
+ (instancetype)listPlainHeaderFooterConfiguration { return [self new]; }
+ (instancetype)listGroupedHeaderFooterConfiguration { return [self new]; }
- (void)setBackgroundColor:(UIColor *)c { _backgroundColor = c; _usual = nil; }
- (UIShadowProperties *)shadowProperties { return _shadowProperties ?: (_shadowProperties = [UIShadowProperties new]); }
- (UIBackgroundConfiguration *)simUpdatedWhenOn:(BOOL)on {
  if (!_usual) return self;
  UIBackgroundConfiguration *c = [self copy];
  c->_backgroundColor = on ? UIColor.systemGray4Color : _usual;
  return c;
}
- (instancetype)updatedConfigurationForState:(id)s { return (id)[self simUpdatedWhenOn:[s isSelected] || [s isHighlighted]]; }
- (UIColor *)resolvedBackgroundColorForTintColor:(UIColor *)t { UIColor *c = _backgroundColor ?: t; return _backgroundColorTransformer ? _backgroundColorTransformer(c) : c; }
- (UIColor *)resolvedStrokeColorForTintColor:(UIColor *)t { UIColor *c = _strokeColor ?: t; return _strokeColorTransformer ? _strokeColorTransformer(c) : c; }
- (id)copyWithZone:(NSZone *)z {
  UIBackgroundConfiguration *c = [UIBackgroundConfiguration new];
  c->_picture = _picture; c->_effect = _effect;  // one view for all copies, so that an update doesn't replace it
  c.image = _image; c.imageContentMode = _imageContentMode; c.visualEffect = _visualEffect;
  c.customView = _customView; c.cornerRadius = _cornerRadius; c.backgroundInsets = _backgroundInsets; c.edgesAddingLayoutMarginsToBackgroundInsets = _edgesAddingLayoutMarginsToBackgroundInsets; c.backgroundColor = _backgroundColor;
  c.strokeColor = _strokeColor; c.strokeWidth = _strokeWidth; c.strokeOutset = _strokeOutset;
  c.backgroundColorTransformer = _backgroundColorTransformer; c.strokeColorTransformer = _strokeColorTransformer;
  c->_usual = _usual; c->_followsList = _followsList; c->_shadowProperties = [_shadowProperties copy];
  return c;
}
@end

@interface SIMPlate : UIView
@property(nonatomic) CALayer *line;
@end
@implementation SIMPlate
@end
UIView *SIMInstallBackground(UIView *old, UIBackgroundConfiguration *c, UIView *into) {
  if (!c) { [old removeFromSuperview]; return nil; }
  SIMPlate *p = (SIMPlate *)old ?: [SIMPlate new];
  if (!old) { p.userInteractionEnabled = NO; [into insertSubview:p atIndex:0]; }
  UIView *held = c.simContent;
  for (UIView *v in p.subviews) if (v != held) [v removeFromSuperview];
  if (held && held.superview != p) [p addSubview:held];
  UITraitCollection *t = into.traitCollection;
  p.backgroundColor = c.backgroundColor || c.backgroundColorTransformer ? [c resolvedBackgroundColorForTintColor:into.tintColor] : nil;
  p.layer.cornerRadius = held.layer.cornerRadius = c.cornerRadius;
  if (held && c.cornerRadius > 0) held.clipsToBounds = YES;
  UIShadowProperties *shadow = c.shadowProperties;
  p.layer.shadowOpacity = shadow.opacity; p.layer.shadowRadius = shadow.radius; p.layer.shadowOffset = shadow.offset;
  p.layer.shadowColor = [shadow.color resolvedColorWithTraitCollection:t].CGColor; p.layer.shadowPath = shadow.path.CGPath;
  UIColor *line = c.strokeWidth > 0 ? [[c resolvedStrokeColorForTintColor:into.tintColor] resolvedColorWithTraitCollection:t] : nil;
  BOOL apart = line && c.strokeOutset != 0;  // a line that isn't at the edge has a layer of its own
  p.layer.borderWidth = line && !apart ? c.strokeWidth : 0;
  p.layer.borderColor = line.CGColor;
  if (apart && !p.line) { p.line = [CALayer layer]; p.line.simFollowsViews = YES; [p.layer addSublayer:p.line]; }
  if (!apart) { [p.line removeFromSuperlayer]; p.line = nil; }
  p.line.borderWidth = c.strokeWidth; p.line.borderColor = line.CGColor;
  return p;
}
void SIMPlaceBackground(UIView *plate, UIBackgroundConfiguration *c, CGRect r) {
  if (!plate) return;
  NSDirectionalEdgeInsets i = c.backgroundInsets, m = plate.superview.directionalLayoutMargins;
  NSDirectionalRectEdge from = c.edgesAddingLayoutMarginsToBackgroundInsets;
  if (from & NSDirectionalRectEdgeTop) i.top += m.top;
  if (from & NSDirectionalRectEdgeLeading) i.leading += m.leading;
  if (from & NSDirectionalRectEdgeBottom) i.bottom += m.bottom;
  if (from & NSDirectionalRectEdgeTrailing) i.trailing += m.trailing;
  plate.frame = UIEdgeInsetsInsetRect(r, UIEdgeInsetsMake(i.top, i.leading, i.bottom, i.trailing));
  c.simContent.frame = plate.bounds;
  CALayer *l = ((SIMPlate *)plate).line;
  l.frame = CGRectInset(plate.bounds, -c.strokeOutset, -c.strokeOutset);
  l.cornerRadius = c.cornerRadius > 0 ? MAX(0, c.cornerRadius + c.strokeOutset) : 0;
}
