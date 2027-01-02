#import "SIMMenu.h"
#import "SIMNib.h"

#pragma mark Configuration

// Regular and large bordered buttons are measured on iOS 18.0; other sizes and
// the pressed and disabled looks follow published descriptions.
typedef NS_ENUM(int, Look) { Plain, Tinted, Gray, Filled, GlassLook, GlassProminent, GlassClear, GlassClearProminent };
@interface UIButtonConfiguration ()
@property(nonatomic) Look simLook;
@property(nonatomic) BOOL simOwnInsets;
@end
@implementation UIButtonConfiguration
@synthesize contentInsets = _contentInsets;
- (instancetype)init {
  if ((self = [super init])) { _background = [UIBackgroundConfiguration clearConfiguration]; _background.cornerRadius = 5.95; _imagePlacement = NSDirectionalRectEdgeLeading; _titlePadding = 1; _automaticallyUpdateForSelection = YES; }
  return self;
}
+ (instancetype)simLook:(Look)l { UIButtonConfiguration *c = [self new]; c.simLook = l; return c; }
+ (instancetype)plainButtonConfiguration { return [self simLook:Plain]; }
+ (instancetype)tintedButtonConfiguration { return [self simLook:Tinted]; }
+ (instancetype)grayButtonConfiguration { return [self simLook:Gray]; }
+ (instancetype)filledButtonConfiguration { return [self simLook:Filled]; }
+ (instancetype)borderlessButtonConfiguration { return [self simLook:Plain]; }
+ (instancetype)borderedButtonConfiguration { return [self simLook:Gray]; }
+ (instancetype)borderedTintedButtonConfiguration { return [self simLook:Tinted]; }
+ (instancetype)borderedProminentButtonConfiguration { return [self simLook:Filled]; }
+ (instancetype)glassButtonConfiguration { return [self simLook:GlassLook]; }
+ (instancetype)prominentGlassButtonConfiguration { return [self simLook:GlassProminent]; }
+ (instancetype)clearGlassButtonConfiguration { return [self simLook:GlassClear]; }
+ (instancetype)prominentClearGlassButtonConfiguration { return [self simLook:GlassClearProminent]; }
- (id)copyWithZone:(NSZone *)z {
  UIButtonConfiguration *c = [UIButtonConfiguration new];
  c->_simLook = _simLook; c->_background = [_background copy]; c->_cornerStyle = _cornerStyle; c->_buttonSize = _buttonSize;
  c->_baseForegroundColor = _baseForegroundColor; c->_baseBackgroundColor = _baseBackgroundColor;
  c->_image = _image; c->_imageColorTransformer = _imageColorTransformer; c->_preferredSymbolConfigurationForImage = _preferredSymbolConfigurationForImage;
  c->_showsActivityIndicator = _showsActivityIndicator;
  c->_title = _title; c->_subtitle = _subtitle; c->_attributedTitle = _attributedTitle; c->_attributedSubtitle = _attributedSubtitle;
  c->_titleTextAttributesTransformer = _titleTextAttributesTransformer; c->_subtitleTextAttributesTransformer = _subtitleTextAttributesTransformer;
  c->_contentInsets = _contentInsets; c->_simOwnInsets = _simOwnInsets;
  c->_imagePlacement = _imagePlacement; c->_imagePadding = _imagePadding; c->_titlePadding = _titlePadding; c->_titleAlignment = _titleAlignment; c->_titleLineBreakMode = _titleLineBreakMode; c->_subtitleLineBreakMode = _subtitleLineBreakMode;
  c->_automaticallyUpdateForSelection = _automaticallyUpdateForSelection; c->_indicator = _indicator;
  return c;
}
- (void)setTitle:(NSString *)t { _title = [t copy]; _attributedTitle = nil; }
- (void)setAttributedTitle:(NSAttributedString *)t { _attributedTitle = [t copy]; _title = t.string; }
- (void)setSubtitle:(NSString *)t { _subtitle = [t copy]; _attributedSubtitle = nil; }
- (void)setAttributedSubtitle:(NSAttributedString *)t { _attributedSubtitle = [t copy]; _subtitle = t.string; }
- (void)setContentInsets:(NSDirectionalEdgeInsets)i { _contentInsets = i; _simOwnInsets = YES; }
- (void)setDefaultContentInsets { _simOwnInsets = NO; }
- (NSDirectionalEdgeInsets)contentInsets {
  if (_simOwnInsets) return _contentInsets;
  switch (_buttonSize) {
    case UIButtonConfigurationSizeLarge: return NSDirectionalEdgeInsetsMake(15, 20, 15, 20);
    case UIButtonConfigurationSizeSmall: case UIButtonConfigurationSizeMini: return NSDirectionalEdgeInsetsMake(5, 10, 5, 10);
    default: return NSDirectionalEdgeInsetsMake(7, 12, 7, 12);
  }
}
- (CGFloat)simRadiusFor:(CGFloat)h {
  switch (_cornerStyle) {
    case UIButtonConfigurationCornerStyleFixed: return _background.cornerRadius;
    case UIButtonConfigurationCornerStyleSmall: return 4;
    case UIButtonConfigurationCornerStyleMedium: return 6;
    case UIButtonConfigurationCornerStyleLarge: return 9;
    case UIButtonConfigurationCornerStyleCapsule: return h / 2;
    case UIButtonConfigurationCornerStyleDynamic: break;
  }
  return SIMSystemVersion() >= 26 || _simLook >= GlassLook ? h / 2 : MIN(h, 60) * 0.1735;
}
@end

#pragma mark Button

/// A button's title may take several lines as soon as its label is told to wrap.
@interface UIButtonLabel : UILabel
@end
@implementation UIButtonLabel
- (void)setLineBreakMode:(NSLineBreakMode)m {
  [super setLineBreakMode:m];
  if (m == NSLineBreakByWordWrapping || m == NSLineBreakByCharWrapping) self.numberOfLines = 0;
}
@end

static const CGFloat kMarkRoom = 49.0 / 3;
@implementation UIButton { CGFloat _layoutWidth; NSMutableDictionary<NSNumber *, UIColor *> *_shadows; BOOL _menuOff; UIContextMenuInteraction *_stand; UIImageView *_mark; BOOL _marked; _UIContextMenuContainerView *_shownMenu; UILongPressGestureRecognizer *_hold;
  NSMutableDictionary<NSNumber *, NSString *> *_titles;
  NSMutableDictionary<NSNumber *, NSAttributedString *> *_rich;
  NSMutableDictionary<NSNumber *, UIColor *> *_colors;
  NSMutableDictionary<NSNumber *, UIImage *> *_images, *_backs;
  NSMutableDictionary<NSNumber *, UIImageSymbolConfiguration *> *_symbols;
  UILabel *_label, *_sub;
  UIImageView *_icon, *_backImage;
  UIView *_plate, *_custom;
  SIMGlassView *_glass;
  BOOL _grown;
  UIActivityIndicatorView *_spinner;
  BOOL _updating;
  CGRect _titleAt, _iconAt;  // where the last layout would put them by itself
}
+ (instancetype)buttonWithType:(UIButtonType)t {
  UIButton *b = [[self alloc] initWithFrame:CGRectZero];
  NSString *symbol = t == UIButtonTypeContactAdd ? @"plus.circle" : t == UIButtonTypeClose ? @"xmark" : t >= UIButtonTypeDetailDisclosure && t <= UIButtonTypeInfoDark ? @"info.circle" : nil;
  b->_buttonType = t;
  if (symbol) {
    [b setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    b.accessibilityLabel = t == UIButtonTypeContactAdd ? @"Add" : t == UIButtonTypeClose ? @"Close" : @"More Info";
  }
  [b simUpdate];
  return b;
}
+ (instancetype)buttonWithType:(UIButtonType)t primaryAction:(UIAction *)a { UIButton *b = [self buttonWithType:t]; [b simPrimary:a]; return b; }
+ (instancetype)systemButtonWithPrimaryAction:(UIAction *)a { return [self buttonWithType:UIButtonTypeSystem primaryAction:a]; }
+ (instancetype)systemButtonWithImage:(UIImage *)i target:(id)t action:(SEL)a {
  UIButton *b = [self buttonWithType:UIButtonTypeSystem];
  [b setImage:i forState:UIControlStateNormal];
  if (a) [b addTarget:t action:a forControlEvents:UIControlEventTouchUpInside];
  return b;
}
+ (instancetype)buttonWithConfiguration:(UIButtonConfiguration *)c primaryAction:(UIAction *)a {
  UIButton *b = [self buttonWithType:UIButtonTypeSystem];
  b.configuration = c;
  [b simPrimary:a];
  return b;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  if ((self = [super initWithCoder:coder])) { _buttonType = [SIMNibCreationValue(coder, @"buttonType") integerValue]; [self simUpdate]; }
  return self;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _titles = [NSMutableDictionary new]; _rich = [NSMutableDictionary new]; _colors = [NSMutableDictionary new];
    _images = [NSMutableDictionary new]; _backs = [NSMutableDictionary new]; _symbols = [NSMutableDictionary new];
    _automaticallyUpdatesConfiguration = _adjustsImageWhenHighlighted = _adjustsImageWhenDisabled = YES;
    _label = [UIButtonLabel new];
    _label.lineBreakMode = NSLineBreakByTruncatingMiddle;
    _label.shadowOffset = CGSizeZero;  // a label's own default is one point up
    _label.font = [UIFont systemFontOfSize:15];
  }
  return self;
}
// The action also gives the title and the image, where none is set.
- (void)simPrimary:(UIAction *)a {
  if (!a) return;
  if (_configuration) {
    UIButtonConfiguration *c = [_configuration copy];
    if (!c.title.length && a.title.length) c.title = a.title;
    if (!c.image) c.image = a.image;
    self.configuration = c;
  } else {
    if (a.title.length) [self setTitle:a.title forState:UIControlStateNormal];
    if (a.image) [self setImage:a.image forState:UIControlStateNormal];
  }
  [super simPrimary:a];
}
// Whoever asks for it may tie constraints to it, so it is in the button from then on, also without a title.
- (UILabel *)titleLabel {
  if (_label && !_label.superview) [UIView performWithoutAnimation:^{ [self addSubview:self->_label]; }];
  return _label;
}
- (UIImageView *)imageView {
  if (!_icon) { _icon = [UIImageView new]; _icon.isAccessibilityElement = NO; }
  return _icon;
}
- (void)simNew { [self simUpdate]; [self invalidateIntrinsicContentSize]; }
- (void)setTitle:(NSString *)t forState:(UIControlState)s { if (t && [_titles[@(s)] isEqualToString:t]) return; _titles[@(s)] = t; [self simNew]; }
- (void)setAttributedTitle:(NSAttributedString *)t forState:(UIControlState)s { _rich[@(s)] = t; [self simNew]; }
- (void)setTitleColor:(UIColor *)c forState:(UIControlState)s { _colors[@(s)] = c; [self simUpdate]; }
- (void)setImage:(UIImage *)i forState:(UIControlState)s { if (i && _images[@(s)] == i) return; _images[@(s)] = i; [self simNew]; }
- (void)setBackgroundImage:(UIImage *)i forState:(UIControlState)s { _backs[@(s)] = i; [self simNew]; }
- (UIImageSymbolConfiguration *)preferredSymbolConfigurationForImageInState:(UIControlState)s { return _symbols[@(s)]; }
- (UIImageSymbolConfiguration *)currentPreferredSymbolConfiguration { return _symbols[@(self.state)] ?: _symbols[@0]; }
- (UILabel *)subtitleLabel { return _configuration.subtitle.length ? _sub : nil; }
- (BOOL)isHeld { return _shownMenu != nil; }
- (BOOL)isHovered { return NO; }
- (void)setPreferredSymbolConfiguration:(UIImageSymbolConfiguration *)c forImageInState:(UIControlState)s { _symbols[@(s)] = c; [self simNew]; }
- (NSString *)titleForState:(UIControlState)s { return _titles[@(s)]; }
- (NSAttributedString *)attributedTitleForState:(UIControlState)s { return _rich[@(s)]; }
- (UIColor *)titleColorForState:(UIControlState)s { return _colors[@(s)]; }
- (UIImage *)imageForState:(UIControlState)s { return _images[@(s)]; }
- (UIImage *)backgroundImageForState:(UIControlState)s { return _backs[@(s)]; }
- (NSString *)currentTitle { return _configuration.title ?: _titles[@(self.state)] ?: _titles[@0]; }
- (NSAttributedString *)currentAttributedTitle { return _configuration ? _configuration.attributedTitle : _rich[@(self.state)] ?: _rich[@0]; }
- (UIImage *)currentImage { return _configuration.image ?: _images[@(self.state)] ?: _images[@0]; }
- (UIImage *)currentBackgroundImage { return _backs[@(self.state)] ?: _backs[@0]; }
- (void)setTitleShadowColor:(UIColor *)c forState:(UIControlState)s { if (!_shadows) _shadows = [NSMutableDictionary new]; _shadows[@(s)] = c; [self simUpdate]; }
- (UIColor *)titleShadowColorForState:(UIControlState)s { return _shadows[@(s)] ?: _shadows[@0]; }
- (UIColor *)currentTitleShadowColor { return [self titleShadowColorForState:self.state]; }
- (UIColor *)currentTitleColor {
  if (_configuration) return [self simForeground];
  UIColor *c = _colors[@(self.state)] ?: _colors[@0];
  if (c) return c;
  if (_buttonType == UIButtonTypeCustom) return UIColor.whiteColor;
  return self.enabled ? self.tintColor : UIColor.tertiaryLabelColor;
}
- (void)setConfiguration:(UIButtonConfiguration *)c {
  _configuration = [c copy];
  if (c.simLook < GlassLook) { [_glass removeFromSuperview]; _glass = nil; }
  if (!c) { [_plate removeFromSuperview]; [_sub removeFromSuperview]; [_spinner removeFromSuperview]; _plate = nil; _sub = nil; _spinner = nil; }
  if (_updating) return;  // the update that is running shows it
  [self setNeedsUpdateConfiguration];
}
- (void)setConfigurationUpdateHandler:(void (^)(__kindof UIButton *))h { _configurationUpdateHandler = [h copy]; [self setNeedsUpdateConfiguration]; }
- (void)updateConfiguration {}
- (void)setNeedsUpdateConfiguration {
  if (_updating) return;
  if (_configuration || _configurationUpdateHandler) {
    _updating = YES;
    // The model has its new value only after this call, and a button updates at once.
    __weak UIButton *weak = self;
    SIMTrackModelAlways(self, @selector(updateConfiguration), ^{ [self updateConfiguration]; if (self->_configurationUpdateHandler) self->_configurationUpdateHandler(self); },
                   ^{ dispatch_async(dispatch_get_main_queue(), ^{ [weak setNeedsUpdateConfiguration]; }); });
    _updating = NO;
  }
  [self simNew];
}

#pragma mark Menu
- (void)setMenu:(UIMenu *)m {
  _menu = [m copy];
  [self simPick:nil];
  if (_menu && _shownMenu) _shownMenu.menu = _menu;
  if (_menu && !_hold) { _hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simHeld:)]; [self addGestureRecognizer:_hold]; }
  [self simHoldNeeded];
}
- (void)setShowsMenuAsPrimaryAction:(BOOL)s { [super setShowsMenuAsPrimaryAction:s]; if (_configuration) [self simUpdate]; [self simHoldNeeded]; }
- (BOOL)simMenuOpen { return _shownMenu != nil; }
- (void)simHoldNeeded { _hold.enabled = _menu != nil && !self.showsMenuAsPrimaryAction && !_menuOff; }
// A button opens its menu itself; the interaction stands for it, and closes it.
- (UIContextMenuInteraction *)contextMenuInteraction {
  if (!_menu || _menuOff) return nil;
  if (!_stand) { _stand = [[UIContextMenuInteraction alloc] initWithDelegate:self]; [_stand simStandFor:self]; }
  return _stand;
}
- (BOOL)isContextMenuInteractionEnabled { return _menu && !_menuOff; }
- (void)setContextMenuInteractionEnabled:(BOOL)on { _menuOff = !on; [self simHoldNeeded]; }
// Holding a button whose tap does something else opens its menu.
- (void)simHeld:(UIGestureRecognizer *)g {
  CGPoint p = [g locationInView:nil];
  if (g.state == UIGestureRecognizerStateBegan) [self simOpenMenu];
  else if (g.state == UIGestureRecognizerStateChanged) [_shownMenu trackTo:p ended:NO];
  else if (g.state == UIGestureRecognizerStateEnded) [_shownMenu trackTo:p ended:YES];
}
- (void)simOpenMenu {
  if (_shownMenu || _menuOff) return;
  [self sendActionsForControlEvents:UIControlEventMenuActionTriggered];
  __weak UIButton *me = self;
  [self layoutIfNeeded];
  CGRect t = _label.superview == self ? _label.frame : CGRectZero;
  _shownMenu = SIMShowMenu(_menu, self, t, _preferredMenuElementOrder == UIContextMenuConfigurationElementOrderAutomatic ? !_changesSelectionAsPrimaryAction : _preferredMenuElementOrder == UIContextMenuConfigurationElementOrderPriority, ^(UIAction *a) { [me simPick:a]; [a simPerformFrom:me]; }, ^{ [me simMenuClosed]; });
  [self.contextMenuInteraction simOpened:_shownMenu];
  [UIView animateWithDuration:0.1 animations:^{ [self simUpdate]; }];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; if (_shownMenu) [self simUpdate]; }
- (void)simMenuClosed { _shownMenu = nil; [_stand simClosed]; [self simUpdate]; }
// Measured on iOS 18.0: while its menu is open, a button's colours are halfway to white. In the dark, see-through plates are too, and other colours a fifth of the way.
- (UIColor *)simFaded:(UIColor *)c {
  if (!_shownMenu) return c;
  UIColor *r = [c resolvedColorWithTraitCollection:self.traitCollection];
  CGFloat v[4];
  if (![r getRed:v green:v + 1 blue:v + 2 alpha:v + 3]) return c;
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  CGFloat k = dark && v[3] > 0.9 ? 0.2 : 0.5;
  for (int i = 0; i < 3; i++) v[i] += (1 - v[i]) * k;
  return [UIColor colorWithRed:v[0] green:v[1] blue:v[2] alpha:v[3]];
}
- (UIBehavioralStyle)behavioralStyle { return UIBehavioralStylePad; }
- (void)setChangesSelectionAsPrimaryAction:(BOOL)c { _changesSelectionAsPrimaryAction = c; [self simPick:nil]; if (_configuration) [self simUpdate]; }
// One item is always on: the picked one, else the one that was, else the first.
- (void)simPick:(UIAction *)a {
  if (!_changesSelectionAsPrimaryAction || !_menu) return;
  NSArray<UIAction *> *as = _menu.simActions;
  if (!a) for (UIAction *b in as) if (b.state == UIMenuElementStateOn) { a = b; break; }
  if (!a) a = as.firstObject;
  if (!a) return;
  for (UIAction *b in as) b.state = b == a ? UIMenuElementStateOn : UIMenuElementStateOff;
  if (_configuration) { UIButtonConfiguration *c = [_configuration copy]; c.title = a.title; self.configuration = c; }
  else [self setTitle:a.title forState:UIControlStateNormal];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  if (_menu && self.showsMenuAsPrimaryAction) {
    [self simOpenMenu];
    [_shownMenu trackTo:[t locationInView:nil] ended:NO];
  }
  return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [_shownMenu trackTo:[t locationInView:nil] ended:NO]; return [super continueTrackingWithTouch:t withEvent:e]; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  [_shownMenu trackTo:[t locationInView:nil] ended:YES];
  [super endTrackingWithTouch:t withEvent:e];
  if (_changesSelectionAsPrimaryAction && !_menu && self.touchInside) self.selected = !self.selected;
}

#pragma mark Looks
- (void)setContentEdgeInsets:(UIEdgeInsets)i { _contentEdgeInsets = i; [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; }
- (void)setTitleEdgeInsets:(UIEdgeInsets)i { _titleEdgeInsets = i; [self setNeedsLayout]; }
- (void)setImageEdgeInsets:(UIEdgeInsets)i { _imageEdgeInsets = i; [self setNeedsLayout]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simUpdate]; }
- (void)setRole:(UIButtonRole)r { _role = r; [self simUpdate]; }
- (UIColor *)simAccent { return _role == UIButtonRoleDestructive ? UIColor.systemRedColor : self.tintColor; }
- (void)simStateChanged {
  [super simStateChanged];
  if (_automaticallyUpdatesConfiguration && (_configuration || _configurationUpdateHandler)) [self setNeedsUpdateConfiguration]; else [self simUpdate];
}
// Behind an alert or a sheet, grey buttons look as if they were off. Measured on iOS 18.0; tinted ones are assumed to.
- (BOOL)simFaint { return !self.enabled || (self.tintAdjustmentMode == UIViewTintAdjustmentModeDimmed && (_configuration.simLook == Gray || _configuration.simLook == Tinted) && !_configuration.baseBackgroundColor); }
- (UIColor *)simForeground {
  UIButtonConfiguration *c = _configuration;
  if (self.simFaint && (!self.enabled || !c.baseForegroundColor)) return UIColor.tertiaryLabelColor;
  if (c.baseForegroundColor) return c.baseForegroundColor;
  if (c.simLook == GlassLook || c.simLook == GlassClear) return UIColor.labelColor;
  if (c.simLook > GlassLook) {
    // White, or black on a bright accent such as yellow. Measured on iOS 27.2 with blue, green, orange, pink and yellow.
    CGFloat r = 0, g = 0, b = 0;
    [[c.baseBackgroundColor ?: self.simAccent resolvedColorWithTraitCollection:self.traitCollection] getRed:&r green:&g blue:&b alpha:NULL];
    return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.765 ? UIColor.blackColor : UIColor.whiteColor;
  }
  return c.simLook == Filled || (self.selected && c.automaticallyUpdateForSelection && c.simLook != Plain) ? UIColor.whiteColor : c.simLook == Gray && SIMSystemVersion() >= 26 ? UIColor.labelColor : self.simAccent;
}
- (UIColor *)simFill {
  UIButtonConfiguration *c = _configuration;
  if (c.background.backgroundColor) return c.background.backgroundColor;
  if (c.simLook >= GlassLook) return UIColor.clearColor;
  BOOL on = self.selected && c.automaticallyUpdateForSelection;
  if (c.simLook == Plain) return on ? [(c.baseBackgroundColor ?: self.simAccent) colorWithAlphaComponent:0.18] : UIColor.clearColor;
  if (self.simFaint) return UIColor.tertiarySystemFillColor;
  UIColor *base = c.baseBackgroundColor ?: self.simAccent;
  if (c.simLook == Filled || on) return base;
  if (c.simLook == Tinted) return [base colorWithAlphaComponent:0.18];
  return c.baseBackgroundColor ?: UIColor.secondarySystemFillColor;
}
- (void)simTextSizeChanged { if (_configuration) { [self simUpdate]; [self invalidateIntrinsicContentSize]; } }
// What a configuration leaves out comes from the older setters.
- (NSString *)simTitle { return _configuration.title.length ? _configuration.title : self.currentAttributedTitle.string ?: self.currentTitle; }
- (NSAttributedString *)simRich { return _configuration.title.length ? _configuration.attributedTitle : self.currentAttributedTitle; }
- (UIImage *)simImage { return _configuration.image ?: self.currentImage; }
- (void)simPut:(UIView *)v { if (v.superview != self) [self addSubview:v]; }
- (NSAttributedString *)simText:(NSString *)t rich:(NSAttributedString *)rich font:(UIFont *)f color:(UIColor *)color transformer:(UIConfigurationTextAttributesTransformer)change {
  if (!t.length) return nil;
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithAttributedString:rich ?: [[NSAttributedString alloc] initWithString:t]];
  NSAttributedString *was = [s copy];
  for (NSRange r = {0, 0}; NSMaxRange(r) < was.length;) {
    NSDictionary *a = [was attributesAtIndex:NSMaxRange(r) effectiveRange:&r];
    NSMutableDictionary *m = [@{NSFontAttributeName : f, NSForegroundColorAttributeName : color} mutableCopy];
    [m addEntriesFromDictionary:a];
    [s setAttributes:change ? change(m) : m range:r];
  }
  return s;
}
// The tint of a disabled prominent button is gray, and lighter for lighter colors, as in SwiftUI's disabledOnGlass.
// Labels of prominent buttons in bars are black on light tints: measured on white and yellow, and white on orange. Where between them is a guess.
UIColor *SIMLabelOnTintInBar(UIColor *tint, UITraitCollection *t) {
  CGFloat r = 0, g = 0, b = 0, a = 1;
  [[tint resolvedColorWithTraitCollection:t] getRed:&r green:&g blue:&b alpha:&a];
  return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.765 ? UIColor.blackColor : UIColor.whiteColor;
}
UIColor *SIMOffOnGlass(UIColor *tint, UITraitCollection *t) {
  CGFloat r = 0, g = 0, b = 0, a = 1;
  [[tint resolvedColorWithTraitCollection:t] getRed:&r green:&g blue:&b alpha:&a];
  if (t.userInterfaceStyle == UIUserInterfaceStyleDark) return [UIColor colorWithWhite:MIN(0.03 + 0.98 * pow(MAX(0.17 * r + 0.72 * g + 0.11 * b, 0), 1.35), 1) alpha:0.348];
  return [UIColor colorWithWhite:MIN(MAX(1.3 * (0.16 * r + 0.69 * g + 0.15 * b), 0), 0.76) alpha:0.45];
}
// Lines of a configured title are 2 points closer than the text style asks for: 20 in body size. Measured on iOS 18.0 and 27.2.
static UIFont *SIMTight(UIFont *f) {
  UIFont *t = [UIFont systemFontOfSize:f.pointSize];
  t.simLineGap = f.simLineGap > 0 ? f.simLineGap - 2 : 0;
  return t;
}
- (void)simUpdateConfigured {
  UIButtonConfiguration *c = _configuration;
  if (!_plate) { _plate = [UIView new]; _plate.userInteractionEnabled = NO; _plate.layer.cornerCurve = kCACornerCurveContinuous; [self insertSubview:_plate atIndex:0]; }
  if (c.simLook >= GlassLook) {
    SrGlass kind = c.simLook == GlassClear || c.simLook == GlassClearProminent ? SR_GLASS_CLEAR : SR_GLASS_REGULAR;
    if (_glass.kind != kind) { [_glass removeFromSuperview]; _glass = nil; }
    if (!_glass) { _glass = [[SIMGlassView alloc] initWithKind:kind]; [self insertSubview:_glass atIndex:0]; }
    BOOL prominent = c.simLook == GlassProminent || c.simLook == GlassClearProminent;
    UIColor *tint = c.baseBackgroundColor ?: prominent ? self.simAccent : nil;
    _glass.glassTint = self.enabled ? tint : prominent ? SIMOffOnGlass(tint, self.traitCollection) : nil;
  }
  UIBackgroundConfiguration *b = c.background;
  UIView *custom = b.simContent;
  if (custom != _custom) { [_custom removeFromSuperview]; _custom = custom; if (custom) [_plate addSubview:custom]; }
  _plate.clipsToBounds = custom != nil;
  UIColor *fill = [self simFill];
  _plate.backgroundColor = [self simFaded:fill];
  _plate.layer.borderWidth = b.strokeWidth;
  _plate.layer.borderColor = [b.strokeColor ?: self.tintColor resolvedColorWithTraitCollection:self.traitCollection].CGColor;
  BOOL small = c.buttonSize == UIButtonConfigurationSizeSmall || c.buttonSize == UIButtonConfigurationSizeMini;
  UIFont *f = [UIFont preferredFontForTextStyle:small ? UIFontTextStyleSubheadline : UIFontTextStyleBody], *g = [UIFont preferredFontForTextStyle:small ? UIFontTextStyleCaption2 : UIFontTextStyleFootnote];
  f = SIMTight(f);
  UIColor *color = [self simForeground];
  if (_shownMenu) color = c.simLook == Filled ? [color colorWithAlphaComponent:0.44] : [self simFaded:color];
  _label.numberOfLines = c.titleLineBreakMode > NSLineBreakByCharWrapping ? 1 : 0;
  _label.lineBreakMode = c.titleLineBreakMode;
  _label.attributedText = [self simText:self.simTitle rich:self.simRich font:f color:color transformer:c.titleTextAttributesTransformer];
  if (self.simTitle.length) [self simPut:_label]; else [_label removeFromSuperview];
  if (c.subtitle.length) {
    if (!_sub) { _sub = [UILabel new]; _sub.isAccessibilityElement = NO; _sub.numberOfLines = 0; }
    _sub.attributedText = [self simText:c.subtitle rich:c.attributedSubtitle font:g color:color transformer:c.subtitleTextAttributesTransformer];
    _sub.numberOfLines = c.subtitleLineBreakMode > NSLineBreakByCharWrapping ? 1 : 0;
    _sub.lineBreakMode = c.subtitleLineBreakMode;
    [self simPut:_sub];
  } else { [_sub removeFromSuperview]; _sub = nil; }
  // By itself, a title without an image starts on the leading side (measured), which shows once it wraps or has a subtitle.
  NSTextAlignment side = c.titleAlignment == UIButtonConfigurationTitleAlignmentCenter || (c.titleAlignment == UIButtonConfigurationTitleAlignmentAutomatic && (self.simImage && c.imagePlacement & (NSDirectionalRectEdgeTop | NSDirectionalRectEdgeBottom))) ? NSTextAlignmentCenter
      : c.titleAlignment == UIButtonConfigurationTitleAlignmentTrailing || (c.titleAlignment == UIButtonConfigurationTitleAlignmentAutomatic && c.imagePlacement & NSDirectionalRectEdgeTrailing) ? NSTextAlignmentRight : NSTextAlignmentLeft;
  _label.textAlignment = _sub.textAlignment = side;
  if (c.showsActivityIndicator) {
    if (!_spinner) { _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium]; [_spinner startAnimating]; }
    _spinner.color = color;
    [self simPut:_spinner];
  } else { [_spinner removeFromSuperview]; _spinner = nil; }
  if (self.simImage && !c.showsActivityIndicator) {
    self.imageView.preferredSymbolConfiguration = c.preferredSymbolConfigurationForImage ?: c.simLook >= GlassLook ? [UIImageSymbolConfiguration configurationWithFont:f scale:UIImageSymbolScaleLarge] : [UIImageSymbolConfiguration configurationWithFont:f];
    _icon.image = self.simImage;
    _icon.tintColor = c.imageColorTransformer ? c.imageColorTransformer(color) : color;
    [self simPut:_icon];
  } else [_icon removeFromSuperview];
  // Measured on iOS 18.0: the pop-up mark takes 16.33 points after the title.
  UIButtonConfigurationIndicator k = c.indicator;
  if (k == UIButtonConfigurationIndicatorAutomatic) k = _menu && _changesSelectionAsPrimaryAction && self.showsMenuAsPrimaryAction ? UIButtonConfigurationIndicatorPopup : UIButtonConfigurationIndicatorNone;
  if (k != UIButtonConfigurationIndicatorNone) {
    if (!_mark) { _mark = [UIImageView new]; _mark.contentMode = UIViewContentModeCenter; _mark.isAccessibilityElement = NO; _mark.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightMedium]; }
    _mark.image = [UIImage systemImageNamed:k == UIButtonConfigurationIndicatorPopup ? @"chevron.up.chevron.down" : @"chevron.down"];
    _mark.tintColor = color;
    [self simPut:_mark];
  } else { [_mark removeFromSuperview]; _mark = nil; }
  // Pressed: the whole button fades a little, or grows and lights up on glass.
  BOOL down = self.highlighted && !_shownMenu, onGlass = c.simLook >= GlassLook && SIMSystemVersion() >= 26;
  CGFloat a = down && !onGlass ? (c.simLook == Plain ? 0.3 : c.simLook >= GlassLook ? 0.8 : 0.75) : 1;
  if (_grown != (down && onGlass)) { _grown = !_grown; SIMReactToTouch(self, _grown, [c simRadiusFor:_plate.bounds.size.height], c.simLook == GlassProminent || c.simLook == GlassClearProminent); }
  _plate.alpha = a;
  // The label of a plain glass button fades as well. Measured on iOS 27.2.
  if (down && onGlass && (c.simLook == GlassLook || c.simLook == GlassClear)) a = 0.75;
  _label.alpha = _sub.alpha = _icon.alpha = _mark.alpha = a;
  if (_marked != (_mark != nil)) { _marked = _mark != nil; [self invalidateIntrinsicContentSize]; }
}
- (void)simUpdate {
  [self setNeedsLayout];
  if (_configuration) { [self simUpdateConfigured]; return; }
  NSAttributedString *rich = self.currentAttributedTitle;
  NSString *t = self.currentTitle;
  UIColor *color = self.currentTitleColor;
  if (rich) _label.attributedText = [self simText:rich.string rich:rich font:_label.font color:color transformer:nil];
  else {
    if (t != _label.text && ![t isEqualToString:_label.text]) _label.text = t;
    _label.textColor = _buttonType == UIButtonTypeCustom ? [self simFaded:color] : color;
    if (_shadows) _label.shadowColor = self.currentTitleShadowColor;
  }
  // A system button dims its title while pressed, unless it has a colour for that state.
  BOOL dim = (_shownMenu ? SIMSystemVersion() < 26 : self.highlighted) && _buttonType != UIButtonTypeCustom && !_colors[@(UIControlStateHighlighted)];
  _label.alpha = dim ? 0.2 : 1;
  if ((t.length || rich.length) && !_label.superview) [self addSubview:_label];
  UIImage *i = self.currentImage, *back = self.currentBackgroundImage;
  if (i) {
    // A system button draws any image in its tint colour.
    if (_buttonType != UIButtonTypeCustom && i.renderingMode == UIImageRenderingModeAutomatic && !i.symbolImage) i = [i imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    self.imageView.preferredSymbolConfiguration = _symbols[@(self.state)] ?: _symbols[@0] ?: [UIImageSymbolConfiguration configurationWithFont:_label.font scale:UIImageSymbolScaleLarge];
    _icon.image = i;
    _icon.tintColor = self.enabled ? nil : UIColor.tertiaryLabelColor;
    _icon.alpha = self.highlighted && _adjustsImageWhenHighlighted ? (_buttonType == UIButtonTypeCustom ? 0.5 : 0.2) : !self.enabled && _adjustsImageWhenDisabled && _buttonType == UIButtonTypeCustom ? 0.5 : 1;
    [self simPut:_icon];
  } else [_icon removeFromSuperview];
  if (self.simIsClose) {
    if (!_plate) { _plate = [UIView new]; _plate.userInteractionEnabled = NO; }
    if (_plate.superview != self) [self insertSubview:_plate atIndex:0];
    _plate.backgroundColor = UIColor.tertiarySystemFillColor;
    _plate.layer.cornerRadius = self.simCloseSize / 2;
    if (!_symbols[@0]) _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightHeavy];
    _icon.tintColor = self.enabled ? UIColor.secondaryLabelColor : UIColor.tertiaryLabelColor;  // never the app's tint
  }
  if (back) {
    if (!_backImage) { _backImage = [UIImageView new]; _backImage.isAccessibilityElement = NO; }
    _backImage.image = back;
    if (_backImage.superview != self) [self insertSubview:_backImage atIndex:0];
  } else { [_backImage removeFromSuperview]; _backImage = nil; }
}

// The gray round button, unless the app gives it another look.
- (BOOL)simIsClose { return _buttonType == UIButtonTypeClose && !_configuration && !self.currentTitle.length && !self.currentAttributedTitle.length; }

// The circle fills the shorter side. Measured on iOS 18.0.
- (CGFloat)simCloseSize { return MIN(self.bounds.size.width, self.bounds.size.height); }

#pragma mark Layout
// Places image and text in `r`; with `apply` off, only measures.
- (CGSize)simArrange:(CGRect)r apply:(BOOL)apply {
  UIButtonConfiguration *c = _configuration;
  UIView *icon = _spinner ?: _icon.superview == self ? _icon : nil;
  CGSize i = icon ? icon.intrinsicContentSize : CGSizeZero;
  // Without a configuration, a button squeezes an image that is larger than itself.
  if (apply && !c) {
    i.width = MIN(i.width, MAX(0, r.size.width - _imageEdgeInsets.left - _imageEdgeInsets.right));
    i.height = MIN(i.height, MAX(0, r.size.height - _imageEdgeInsets.top - _imageEdgeInsets.bottom));
  }
  NSDirectionalRectEdge side = c ? c.imagePlacement : NSDirectionalRectEdgeLeading;
  BOOL above = side & (NSDirectionalRectEdgeTop | NSDirectionalRectEdgeBottom), after = side & (NSDirectionalRectEdgeTrailing | NSDirectionalRectEdgeBottom);
  BOOL text = _label.superview == self && (_label.text.length || _label.attributedText.length);
  CGFloat gap = icon && text ? c.imagePadding : 0, room = MAX(0, r.size.width - (above ? 0 : i.width + gap));
  CGSize t = text ? _label.intrinsicContentSize : CGSizeZero, u = _sub ? _sub.intrinsicContentSize : CGSizeZero;
  if ((c || _label.numberOfLines != 1) && t.width > room) t = [_label sizeThatFits:CGSizeMake(room, CGFLOAT_MAX)];
  if (c && u.width > room) u = [_sub sizeThatFits:CGSizeMake(room, CGFLOAT_MAX)];
  t.width = MIN(t.width, room); u.width = MIN(u.width, room);
  if (!c) t.height = ceil(t.height);  // whole points, as measured on iOS 18 and 27
  CGSize block = CGSizeMake(MAX(t.width, u.width), t.height + u.height + (_sub ? c.titlePadding : 0));
  CGSize all = above ? CGSizeMake(MAX(block.width, i.width), block.height + gap + i.height) : CGSizeMake(block.width + gap + i.width, MAX(block.height, i.height));
  if (!apply) return all;

  CGFloat x = r.origin.x, slack = r.size.width - all.width, y = r.origin.y + (r.size.height - all.height) / 2;
  switch (self.contentHorizontalAlignment) {
    case UIControlContentHorizontalAlignmentLeft: case UIControlContentHorizontalAlignmentLeading: break;
    case UIControlContentHorizontalAlignmentRight: case UIControlContentHorizontalAlignmentTrailing: x += slack; break;
    case UIControlContentHorizontalAlignmentFill: block.width += slack; all.width += slack; break;
    case UIControlContentHorizontalAlignmentCenter: x += slack / 2; break;
  }
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentTop) y = r.origin.y;
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentBottom) y = CGRectGetMaxY(r) - all.height;
  if (self.contentVerticalAlignment == UIControlContentVerticalAlignmentFill && !c && !icon) { y = r.origin.y; all.height = block.height = t.height = r.size.height; }
  CGFloat k = UIScreen.mainScreen.scale;
  CGPoint ip, tp;
  if (above) {
    ip = CGPointMake(x + (all.width - i.width) / 2, after ? y + block.height + gap : y);
    tp = CGPointMake(x + (all.width - block.width) / 2, after ? y : y + i.height + gap);
  } else {
    ip = CGPointMake(after ? x + all.width - i.width : x, y + (all.height - i.height) / 2);
    tp = CGPointMake(after ? x : x + all.width - block.width, y + (all.height - block.height) / 2);
  }
  UIEdgeInsets ie = c ? UIEdgeInsetsZero : _imageEdgeInsets, te = c ? UIEdgeInsetsZero : _titleEdgeInsets;
  ip.x += (ie.left - ie.right) / 2; ip.y += (ie.top - ie.bottom) / 2;
  tp.x += (te.left - te.right) / 2; tp.y += (te.top - te.bottom) / 2;
  icon.frame = CGRectMake(round(ip.x * k) / k, round(ip.y * k) / k, i.width, i.height);
  // Texts of one block share its width, so that their alignment works.
  _label.frame = CGRectMake(round(tp.x * k) / k, round(tp.y * k) / k, block.width, t.height);
  _sub.frame = CGRectMake(round(tp.x * k) / k, round((tp.y + t.height + c.titlePadding) * k) / k, block.width, u.height);
  return all;
}
- (CGSize)simSizeFor:(CGFloat)w {
  if (_configuration) {
    NSDirectionalEdgeInsets e = _configuration.contentInsets;
    if (_mark) e.trailing += kMarkRoom;
    CGSize s = [self simArrange:CGRectMake(0, 0, MAX(0, w - e.leading - e.trailing), 0) apply:NO];
    return CGSizeMake(SIMCeilToPixel(s.width + e.leading + e.trailing), SIMCeilToPixel(s.height + e.top + e.bottom));
  }
  BOOL text = _label.superview == self && _label.attributedText.length;
  CGSize s = [self simArrange:CGRectMake(0, 0, CGFLOAT_MAX, 0) apply:NO], b = self.currentBackgroundImage.size;
  UIEdgeInsets i = _contentEdgeInsets;
  // With no insets of its own, a titled button keeps 6 points above and below.
  if (text || !_icon.superview) { if (UIEdgeInsetsEqualToEdgeInsets(i, UIEdgeInsetsZero)) i.top = i.bottom = 6; s.width = MAX(30, s.width); }
  return CGSizeMake(MAX(b.width, s.width + i.left + i.right), MAX(b.height, s.height + i.top + i.bottom));
}
- (CGSize)intrinsicContentSize { return self.simIsClose ? CGSizeMake(30, 30) : [self simSizeFor:CGFLOAT_MAX]; }
- (CGSize)sizeThatFits:(CGSize)s { return self.simIsClose ? CGSizeMake(30, 30) : [self simSizeFor:s.width > 0 ? s.width : CGFLOAT_MAX]; }
// Auto Layout: a title of a configuration wraps, and the button grows with it, as a label does.
- (BOOL)simTitleWraps { return _configuration && !self.simIsClose && [self methodForSelector:@selector(intrinsicContentSize)] == [UIButton instanceMethodForSelector:@selector(intrinsicContentSize)]; }
- (CGSize)simLayoutIntrinsicSize {
  CGSize free = self.intrinsicContentSize;
  if (_layoutWidth <= 0 || _layoutWidth >= free.width || !self.simTitleWraps) return free;
  return CGSizeMake(free.width, MAX(free.height, [self simSizeFor:_layoutWidth].height));
}
- (CGFloat)simGivenWidth { return _layoutWidth; }
- (BOOL)simSetLayoutWidth:(CGFloat)w {
  if (!self.simTitleWraps || fabs(w - _layoutWidth) < 0.01) return NO;
  CGFloat before = self.simLayoutIntrinsicSize.height;
  _layoutWidth = w;
  return self.simLayoutIntrinsicSize.height != before;
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIButton]; }]; }
- (void)simPlaceUIButton {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _backImage.frame = [self backgroundRectForBounds:b];
  if (self.simIsClose) _plate.frame = CGRectMake((b.size.width - self.simCloseSize) / 2, (b.size.height - self.simCloseSize) / 2, self.simCloseSize, self.simCloseSize), _plate.layer.cornerRadius = self.simCloseSize / 2;
  if (_configuration) {
    NSDirectionalEdgeInsets i = _configuration.background.backgroundInsets, e = _configuration.contentInsets;
    _plate.frame = UIEdgeInsetsInsetRect(b, UIEdgeInsetsMake(i.top, i.leading, i.bottom, i.trailing));
    _plate.layer.cornerRadius = [_configuration simRadiusFor:_plate.bounds.size.height];
    _custom.frame = _plate.bounds;
    _glass.radius = _plate.layer.cornerRadius;
    _glass.frame = _plate.frame;
    if (_mark) {
      _mark.frame = CGRectMake(b.size.width - e.trailing - 11, 0, 11, b.size.height);
      e.trailing += kMarkRoom;
    }
    [self simArrange:UIEdgeInsetsInsetRect(b, UIEdgeInsetsMake(e.top, e.leading, e.bottom, e.trailing)) apply:YES];
  } else {
    CGRect in = [self contentRectForBounds:b];
    [self simArrange:in apply:YES];
    _titleAt = _label.frame; _iconAt = _icon.frame;
    CGRect t = [self titleRectForContentRect:in], i = [self imageRectForContentRect:in];
    if (_label && !CGRectEqualToRect(t, _titleAt)) _label.frame = t;
    if (_icon && !CGRectEqualToRect(i, _iconAt)) _icon.frame = i;
  }
}
- (UIView *)viewForFirstBaselineLayout { return _label.superview == self ? _label : self; }
- (UIView *)viewForLastBaselineLayout { return _sub.superview == self ? _sub : _label.superview == self ? _label : self; }
- (BOOL)simBaseline:(CGFloat *)below last:(BOOL)last {
  if (_label.superview != self || self.contentVerticalAlignment != UIControlContentVerticalAlignmentCenter) return NO;
  if (last ? self.viewForLastBaselineLayout != (_sub.superview == self ? _sub : _label) : self.viewForFirstBaselineLayout != _label) return NO;
  UIButtonConfiguration *c = _configuration;
  UIView *icon = _spinner ?: _icon.superview == self ? _icon : nil;
  NSDirectionalRectEdge side = c ? c.imagePlacement : NSDirectionalRectEdgeLeading;
  BOOL stacked = icon && side & (NSDirectionalRectEdgeTop | NSDirectionalRectEdgeBottom);
  NSDirectionalEdgeInsets e = c ? c.contentInsets : NSDirectionalEdgeInsetsMake(_contentEdgeInsets.top, _contentEdgeInsets.left, _contentEdgeInsets.bottom, _contentEdgeInsets.right);
  CGFloat w = self.bounds.size.width - e.leading - e.trailing - (_mark ? kMarkRoom : 0);
  CGSize i = icon ? icon.intrinsicContentSize : CGSizeZero;
  if (icon && !stacked) w -= i.width + (c ? c.imagePadding : 0);
  CGSize t = _label.intrinsicContentSize, u = _sub ? _sub.intrinsicContentSize : CGSizeZero;
  if ((c || _label.numberOfLines != 1) && w > 0 && t.width > w) t = [_label sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)];
  if (c && w > 0 && u.width > w) u = [_sub sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)];
  if (!c) t.height = ceil(t.height);
  CGFloat block = t.height + u.height + (_sub ? c.titlePadding : 0), y = (e.top - e.bottom) / 2 - block / 2;
  if (stacked) y += (side & NSDirectionalRectEdgeTop ? 1 : -1) * (i.height + c.imagePadding) / 2;
  if (!c) y += (_titleEdgeInsets.top - _titleEdgeInsets.bottom) / 2;
  // Counted from the first line, so that a title of one line has one baseline whatever its height is rounded to.
  const CGFloat line = _label.font.lineHeight, more = line > 0 ? MAX(0, round(t.height / line) - 1) * line : 0;
  *below = !last ? y + _label.simFirstBaseline : _sub ? y + block - _sub.simLastBaseline : y + _label.simFirstBaseline + more;
  return YES;
}
- (CGRect)backgroundRectForBounds:(CGRect)b { return b; }
- (CGRect)contentRectForBounds:(CGRect)b { return UIEdgeInsetsInsetRect(b, _contentEdgeInsets); }
- (CGRect)titleRectForContentRect:(CGRect)r { return _titleAt; }
- (CGRect)imageRectForContentRect:(CGRect)r { return _iconAt; }
- (BOOL)simPrimaryOnTap { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel {
  if (super.accessibilityLabel) return super.accessibilityLabel;
  NSString *t = _configuration ? self.simTitle : self.currentAttributedTitle.string ?: self.currentTitle;
  if (!t.length && !_configuration.subtitle.length) return SIMSpokenSymbol(_configuration.image ?: self.currentImage) ?: t;
  return _configuration.subtitle.length ? [NSString stringWithFormat:@"%@, %@", t ?: @"", _configuration.subtitle] : t;
}
- (void)dealloc {}  // its own, for apps that swap it
@end
