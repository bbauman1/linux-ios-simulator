// "Nothing here" pages. Sizes and spacing are measured on iOS 18.
#import "UIKitPrivate.h"
#import <UIKit/UIContentUnavailableConfiguration.h>
#import <objc/runtime.h>

@implementation UIContentUnavailableButtonProperties
- (instancetype)init { if ((self = [super init])) _enabled = YES; return self; }
- (id)copyWithZone:(NSZone *)z {
  UIContentUnavailableButtonProperties *p = [UIContentUnavailableButtonProperties new];
  p.primaryAction = _primaryAction; p.menu = _menu; p.enabled = _enabled; p.role = _role;
  return p;
}
@end
@implementation UIContentUnavailableConfigurationState
- (instancetype)initWithTraitCollection:(UITraitCollection *)t { if ((self = [super init])) _traitCollection = t; return self; }
- (id)copyWithZone:(NSZone *)z {
  UIContentUnavailableConfigurationState *s = [[UIContentUnavailableConfigurationState alloc] initWithTraitCollection:_traitCollection];
  s.searchText = _searchText;
  return s;
}
@end

@implementation UIContentUnavailableConfiguration { @public BOOL _loading, _search; }
- (instancetype)init {
  if (!(self = [super init])) return nil;
  _imageProperties = [UIListContentImageProperties new];
  _imageProperties.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:48];
  _imageProperties.tintColor = UIColor.secondaryLabelColor;
  _textProperties = [UIListContentTextProperties new];
  UIFontDescriptor *bold = [[UIFont preferredFontForTextStyle:UIFontTextStyleTitle2].fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitBold];
  _textProperties.font = [UIFont fontWithDescriptor:bold size:0];
  _textProperties.color = UIColor.labelColor;
  _secondaryTextProperties = [UIListContentTextProperties new];
  _secondaryTextProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  _secondaryTextProperties.color = UIColor.secondaryLabelColor;
  _button = [UIButtonConfiguration plainButtonConfiguration];
  _secondaryButton = [UIButtonConfiguration plainButtonConfiguration];
  _buttonProperties = [UIContentUnavailableButtonProperties new];
  _secondaryButtonProperties = [UIContentUnavailableButtonProperties new];
  _background = [UIBackgroundConfiguration clearConfiguration];
  _directionalLayoutMargins = NSDirectionalEdgeInsetsMake(20, 32, 20, 32);
  _imageToTextPadding = 15; _textToSecondaryTextPadding = 3; _textToButtonPadding = 20; _buttonToSecondaryButtonPadding = 8;
  return self;
}
+ (instancetype)emptyConfiguration { return [self new]; }
+ (instancetype)loadingConfiguration {
  UIContentUnavailableConfiguration *c = [self new];
  c->_loading = YES;
  c.text = @"Loading…";
  c.imageToTextPadding = 14;
  c.textProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  c.textProperties.color = UIColor.secondaryLabelColor;
  return c;
}
+ (instancetype)searchConfiguration {
  UIContentUnavailableConfiguration *c = [self new];
  c->_search = YES;
  c.image = [UIImage systemImageNamed:@"magnifyingglass"];
  c.text = @"No Results";
  c.secondaryText = @"Check the spelling or try a new search.";
  return c;
}
- (instancetype)updatedConfigurationForState:(UIContentUnavailableConfigurationState *)s {
  UIContentUnavailableConfiguration *c = [self copy];
  // Only the system's own words change.
  if (_search && s.searchText.length && ([_text isEqual:@"No Results"] || [_text hasPrefix:@"No Results for “"])) c.text = [NSString stringWithFormat:@"No Results for “%@”", s.searchText];
  return c;
}
- (id)copyWithZone:(NSZone *)z {
  UIContentUnavailableConfiguration *c = [[self class] new];
  c->_loading = _loading; c->_search = _search;
  c->_image = _image; c->_imageProperties = [_imageProperties copy];
  c->_text = _text; c->_secondaryText = _secondaryText; c->_attributedText = _attributedText; c->_secondaryAttributedText = _secondaryAttributedText;
  c->_textProperties = [_textProperties copy]; c->_secondaryTextProperties = [_secondaryTextProperties copy];
  c->_button = [_button copy]; c->_secondaryButton = [_secondaryButton copy];
  c->_buttonProperties = [_buttonProperties copy]; c->_secondaryButtonProperties = [_secondaryButtonProperties copy];
  c->_alignment = _alignment; c->_directionalLayoutMargins = _directionalLayoutMargins; c->_background = [_background copy];
  c->_imageToTextPadding = _imageToTextPadding; c->_textToSecondaryTextPadding = _textToSecondaryTextPadding;
  c->_textToButtonPadding = _textToButtonPadding; c->_buttonToSecondaryButtonPadding = _buttonToSecondaryButtonPadding;
  return c;
}
- (UIView<UIContentView> *)makeContentView { return [[UIContentUnavailableView alloc] initWithConfiguration:self]; }
@end

@implementation UIContentUnavailableView { UIContentUnavailableConfiguration *_c; UIStackView *_stack; UIView *_back; }
@synthesize scrollEnabled = _scrollEnabled;
- (instancetype)initWithConfiguration:(UIContentUnavailableConfiguration *)c {
  if ((self = [super initWithFrame:CGRectZero])) self.configuration = c;
  return self;
}
- (id<UIContentConfiguration>)configuration { return [_c copy]; }
- (void)setConfiguration:(id<UIContentConfiguration>)c {
  if (![(id)c isKindOfClass:[UIContentUnavailableConfiguration class]]) [NSException raise:NSInvalidArgumentException format:@"%@ can't show %@", self.class, c];
  _c = [(id)c copy];
  [self build];
}
static UILabel *Line(NSString *s, NSAttributedString *a, UIListContentTextProperties *p, NSTextAlignment align) {
  if (!s.length && !a.length) return nil;
  UILabel *l = [UILabel new];
  l.font = p.font; l.textColor = p.color; l.numberOfLines = p.numberOfLines; l.lineBreakMode = p.lineBreakMode;
  if (a.length) l.attributedText = a; else l.text = s;
  l.textAlignment = align;
  l.adjustsFontForContentSizeCategory = YES;
  return l;
}
static UIButton *Press(UIButtonConfiguration *c, UIContentUnavailableButtonProperties *p) {
  if (!c.title.length && !c.attributedTitle.length && !c.image && !p.primaryAction.title.length) return nil;
  UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:p.primaryAction];
  b.enabled = p.enabled; b.role = p.role;
  if (p.menu) { b.menu = p.menu; b.showsMenuAsPrimaryAction = !p.primaryAction; }
  return b;
}
- (void)build {
  [_stack removeFromSuperview]; [_back removeFromSuperview];
  BOOL center = _c.alignment == UIContentUnavailableAlignmentCenter;
  NSTextAlignment align = center ? NSTextAlignmentCenter : NSTextAlignmentNatural;
  _back = [UIView new];
  _back.backgroundColor = _c.background.backgroundColor;
  _back.layer.cornerRadius = _c.background.cornerRadius;
  _back.userInteractionEnabled = NO;
  [self addSubview:_back];
  UIView *top = nil;
  if (_c->_loading) { UIActivityIndicatorView *s = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium]; [s startAnimating]; top = s;
    [s.widthAnchor constraintEqualToConstant:97.0 / 3].active = [s.heightAnchor constraintEqualToConstant:97.0 / 3].active = YES; }
  else if (_c.image) {
    UIListContentImageProperties *p = _c.imageProperties;
    UIImageView *v = [[UIImageView alloc] initWithImage:_c.image];
    v.contentMode = UIViewContentModeScaleAspectFit;
    v.preferredSymbolConfiguration = p.preferredSymbolConfiguration;
    v.tintColor = p.tintColor;
    if (p.cornerRadius > 0) { v.layer.cornerRadius = p.cornerRadius; v.clipsToBounds = YES; }
    if (p.maximumSize.width > 0) [v.widthAnchor constraintLessThanOrEqualToConstant:p.maximumSize.width].active = YES;
    if (p.maximumSize.height > 0) [v.heightAnchor constraintLessThanOrEqualToConstant:p.maximumSize.height].active = YES;
    top = v;
  }
  UILabel *a = Line(_c.text, _c.attributedText, _c.textProperties, align), *b = Line(_c.secondaryText, _c.secondaryAttributedText, _c.secondaryTextProperties, align);
  UIButton *x = Press(_c.button, _c.buttonProperties), *y = Press(_c.secondaryButton, _c.secondaryButtonProperties);
  _stack = [UIStackView new];
  _stack.axis = UILayoutConstraintAxisVertical;
  _stack.alignment = center ? UIStackViewAlignmentCenter : UIStackViewAlignmentLeading;
  if (top) { [_stack addArrangedSubview:top]; [_stack setCustomSpacing:_c.imageToTextPadding afterView:top]; }
  if (a) { [_stack addArrangedSubview:a]; [_stack setCustomSpacing:b ? _c.textToSecondaryTextPadding : _c.textToButtonPadding afterView:a]; }
  if (b) { [_stack addArrangedSubview:b]; [_stack setCustomSpacing:_c.textToButtonPadding afterView:b]; }
  if (x) { [_stack addArrangedSubview:x]; [_stack setCustomSpacing:_c.buttonToSecondaryButtonPadding afterView:x]; }
  if (y) [_stack addArrangedSubview:y];
  _stack.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:_stack];
  NSDirectionalEdgeInsets m = _c.directionalLayoutMargins;
  UILayoutGuide *g = self.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[
    [_stack.centerYAnchor constraintEqualToAnchor:g.centerYAnchor constant:x || y ? 3.5 : 0],
    [_stack.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:m.leading],
    [_stack.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-m.trailing],
  ]];
}
- (void)layoutSubviews { [super layoutSubviews]; _back.frame = self.bounds; }
// Touches between the words and buttons go to what lies behind, such as a list to pull down.
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return [v isKindOfClass:[UIControl class]] ? v : nil; }
@end

@interface SIMUnavailable : NSObject { @public id<UIContentConfiguration> _set; UIView<UIContentView> *_view; BOOL _asked; }
@end
@implementation SIMUnavailable
@end
@implementation UIViewController (UIContentUnavailable)
- (SIMUnavailable *)simUnavailable:(BOOL)make {
  static char key;
  SIMUnavailable *u = objc_getAssociatedObject(self, &key);
  if (!u && make) objc_setAssociatedObject(self, &key, u = [SIMUnavailable new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return u;
}
- (id<UIContentConfiguration>)contentUnavailableConfiguration { SIMUnavailable *u = [self simUnavailable:NO]; return u ? [(id)u->_set copy] : nil; }
- (void)setContentUnavailableConfiguration:(id<UIContentConfiguration>)c {
  SIMUnavailable *u = [self simUnavailable:YES];
  u->_set = [(id)c copy];
  id<UIContentConfiguration> now = u->_set;
  if ([(id)now isKindOfClass:[UIContentUnavailableConfiguration class]]) now = [(UIContentUnavailableConfiguration *)now updatedConfigurationForState:self.contentUnavailableConfigurationState];
  BOOL same = now && [(id)u->_view.configuration isKindOfClass:[(id)now class]];
  if (same) u->_view.configuration = now;
  else { [u->_view removeFromSuperview]; u->_view = [now makeContentView]; }
  [self.viewIfLoaded setNeedsLayout];
}
- (UIContentUnavailableConfigurationState *)contentUnavailableConfigurationState {
  UIContentUnavailableConfigurationState *s = [[UIContentUnavailableConfigurationState alloc] initWithTraitCollection:self.traitCollection];
  s.searchText = self.navigationItem.searchController.searchBar.text;
  return s;
}
- (void)setNeedsUpdateContentUnavailableConfiguration { [self simUnavailable:YES]->_asked = NO; [self.viewIfLoaded setNeedsLayout]; }
- (void)updateContentUnavailableConfigurationUsingState:(UIContentUnavailableConfigurationState *)s {}
- (void)simPlaceUnavailable {
  static IMP plain;
  if (!plain) plain = [UIViewController instanceMethodForSelector:@selector(updateContentUnavailableConfigurationUsingState:)];
  if ([self methodForSelector:@selector(updateContentUnavailableConfigurationUsingState:)] != plain) {
    SIMUnavailable *u = [self simUnavailable:YES];
    if (!u->_asked) { u->_asked = YES; [self updateContentUnavailableConfigurationUsingState:self.contentUnavailableConfigurationState]; }
  }
  SIMUnavailable *has = [self simUnavailable:NO];
  if (!has || !has->_view) return;
  UIView *v = has->_view, *in = self.viewIfLoaded;
  if (v.superview != in || in.subviews.lastObject != v) [in addSubview:v];
  if (!CGRectEqualToRect(v.frame, in.bounds)) v.frame = in.bounds;
  [v layoutIfNeeded];
}
@end
