#import <objc/runtime.h>
#import "UIKitPrivate.h"

@interface UISearchToken () { @package UIImage *_icon; NSString *_text; }
@end
@implementation UISearchToken
+ (UISearchToken *)tokenWithIcon:(UIImage *)i text:(NSString *)t { UISearchToken *k = [[self alloc] simInit]; k->_icon = i; k->_text = [t copy]; return k; }
- (instancetype)simInit { return [super init]; }
@end
@interface _UISearchTokenView : UIView
@end
@implementation _UISearchTokenView { UIImageView *_icon; UILabel *_label; }
- (instancetype)initWithToken:(UISearchToken *)t font:(UIFont *)f {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  self.userInteractionEnabled = NO;
  self.layer.cornerRadius = 4;
  self.layer.cornerCurve = kCACornerCurveContinuous;
  self.isAccessibilityElement = YES;
  self.accessibilityLabel = t->_text;
  CGFloat x = 4, h = 73.0 / 3;  // measured on iOS 18, like the rest here
  if (t->_icon) {
    _icon = [[UIImageView alloc] initWithImage:t->_icon];
    _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13];
    _icon.tintColor = UIColor.whiteColor;
    _icon.contentMode = UIViewContentModeScaleAspectFit;
    _icon.frame = CGRectMake(4.5, 5.5, 13.4, 13.4);
    x = 23;
    [self addSubview:_icon];
  }
  _label = [UILabel new];
  _label.text = t->_text;
  _label.font = f;
  _label.textColor = UIColor.whiteColor;
  CGSize s = [_label sizeThatFits:CGSizeMake(200, h)];
  _label.frame = CGRectMake(x, (h - s.height) / 2, MIN(200, s.width), s.height);
  [self addSubview:_label];
  self.bounds = CGRectMake(0, 0, ceil(CGRectGetMaxX(_label.frame) + 3.5), h);
  return self;
}
- (CGRect)simAccessibilityRect { return CGRectMake(-5.0 / 3, 2, self.bounds.size.width + 3, 61.0 / 3); }
@end
@interface UITextField (SIMSearch)
- (BOOL)simShowsClear;
- (void)simClear;
@end
@interface UISearchTextField ()
@property(nonatomic) BOOL simFloats;  // in a capsule of iOS 27, at the bottom of the screen or in the navigation bar
@property(nonatomic) BOOL simBlends;  // the placeholder, with the glass below it
@property(nonatomic) BOOL simAlone;  // in a bar of its own on iOS 27, which shows the clear button also while nobody types
@property(nonatomic) CGFloat simLead, simTail;  // where the text starts there, and how far before the end the clear button does
@end
@implementation UISearchTextField { NSArray<UISearchToken *> *_tokens; NSMutableArray<_UISearchTokenView *> *_chips; UIColor *_chipColor; }
- (NSArray *)tokens { return _tokens ?: @[]; }
- (void)setTokens:(NSArray *)t {
  _tokens = [t copy];
  for (UIView *v in _chips) [v removeFromSuperview];
  _chips = [NSMutableArray new];
  for (UISearchToken *k in _tokens) {
    _UISearchTokenView *v = [[_UISearchTokenView alloc] initWithToken:k font:[UIFont systemFontOfSize:17]];
    v.backgroundColor = self.tokenBackgroundColor;
    [_chips addObject:v];
    [self addSubview:v];
  }
  [self setNeedsLayout];
  for (UIView *v in self.subviews) [v setNeedsDisplay];
}
- (void)insertToken:(UISearchToken *)t atIndex:(NSInteger)i { NSMutableArray *a = [self.tokens mutableCopy]; [a insertObject:t atIndex:(NSUInteger)i]; self.tokens = a; }
- (void)removeTokenAtIndex:(NSInteger)i { NSMutableArray *a = [self.tokens mutableCopy]; [a removeObjectAtIndex:(NSUInteger)i]; self.tokens = a; }
- (void)replaceTextualPortionOfRange:(UITextRange *)r withToken:(UISearchToken *)t atIndex:(NSUInteger)i { [self replaceRange:r withText:@""]; [self insertToken:t atIndex:(NSInteger)i]; }
- (UITextRange *)textualRange { return [self textRangeFromPosition:self.beginningOfDocument toPosition:self.endOfDocument]; }
- (UIColor *)tokenBackgroundColor { return _chipColor ?: UIColor.systemGrayColor; }
- (void)setTokenBackgroundColor:(UIColor *)c { _chipColor = c; for (UIView *v in _chips) v.backgroundColor = self.tokenBackgroundColor; }
- (CGFloat)simChipsWidth { CGFloat w = 0; for (UIView *v in _chips) w += v.bounds.size.width + 3; return w ? w + 1.5 : 0; }
- (void)deleteBackward {
  UITextRange *s = self.selectedTextRange;
  if (_tokens.count && _allowsDeletingTokens && s.isEmpty && [self offsetFromPosition:self.beginningOfDocument toPosition:s.start] == 0) {
    [self removeTokenAtIndex:(NSInteger)_tokens.count - 1];
    [self sendActionsForControlEvents:UIControlEventEditingChanged];
    return;
  }
  [super deleteBackward];
}
- (BOOL)simShowsClear { return [super simShowsClear] || (_simAlone && self.text.length && self.clearButtonMode == UITextFieldViewModeWhileEditing) || (_tokens.count && self.editing); }
- (void)simClear { if (_tokens.count) self.tokens = @[]; [super simClear]; }
- (UITextPosition *)positionOfTokenAtIndex:(NSInteger)i { return self.beginningOfDocument; }
- (NSArray *)tokensInRange:(UITextRange *)r { return [self offsetFromPosition:self.beginningOfDocument toPosition:r.start] == 0 ? self.tokens : @[]; }
- (void)drawPlaceholderInRect:(CGRect)r { if (!_tokens.count) [super drawPlaceholderInRect:r]; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"]];
    i.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17];
    i.tintColor = UIColor.secondaryLabelColor;
    i.contentMode = UIViewContentModeCenter;
    i.isAccessibilityElement = YES;
    i.accessibilityLabel = @"Search";
    i.accessibilityIdentifier = @"magnifyingglass";
    i.bounds = CGRectMake(0, 0, 61.0 / 3, 56.0 / 3);
    self.leftView = i;
    self.leftViewMode = UITextFieldViewModeAlways;
    _allowsDeletingTokens = _allowsCopyingTokens = YES;
    self.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.placeholder = @"Search";
    self.returnKeyType = UIReturnKeySearch;
    self.enablesReturnKeyAutomatically = YES;
    self.backgroundColor = UIColor.tertiarySystemFillColor;
    self.layer.cornerRadius = 10;
    self.layer.cornerCurve = kCACornerCurveContinuous;
  }
  return self;
}
- (void)setSimFloats:(BOOL)f {
  if (f == _simFloats) return;
  _simFloats = f;
  self.backgroundColor = f ? nil : UIColor.tertiarySystemFillColor;
  self.leftView.tintColor = f ? UIColor.labelColor : UIColor.secondaryLabelColor;
  ((UIImageView *)self.leftView).preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:f ? UIImageSymbolWeightMedium : UIImageSymbolWeightRegular];
  self.font = [UIFont systemFontOfSize:17 weight:f ? UIFontWeightMedium : UIFontWeightRegular];
  [self setNeedsLayout];
}
- (void)setSimAlone:(BOOL)a {
  if (a == _simAlone) return;
  _simAlone = a;
  ((UIImageView *)self.leftView).preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:a ? UIImageSymbolWeightSemibold : UIImageSymbolWeightMedium];
  [self setNeedsLayout];
}
- (void)setSimBlends:(BOOL)b { if (b != _simBlends) { _simBlends = b; [self.simEditor setNeedsDisplay]; [self setNeedsLayout]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self setNeedsLayout]; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUISearchTextField]; }]; }
- (void)simPlaceUISearchTextField {
  [super layoutSubviews];
  BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  sr_layer_set_number(self.simEditor.layer.srLayer, SR_BLEND_MODE, !_simBlends || self.text.length ? SR_BLEND_NORMAL : dark ? SR_BLEND_GLASS_LABEL_DARK : SR_BLEND_GLASS_LABEL_LIGHT);
  CGRect r = [self textRectForBounds:self.bounds];
  CGFloat x = r.origin.x - [self simChipsWidth] + 1.5;
  for (UIView *v in _chips) { v.frame = CGRectMake(x, r.origin.y + (r.size.height - v.bounds.size.height) / 2, v.bounds.size.width, v.bounds.size.height); x += v.bounds.size.width + 3; }
}

- (UIColor *)simClearColor { return _simFloats ? UIColor.labelColor : UIColor.secondaryLabelColor; }
- (UIColor *)simPlaceholderColor { return _simBlends ? UIColor.labelColor : UIColor.secondaryLabelColor; }
- (CGRect)leftViewRectForBounds:(CGRect)b { CGSize s = self.leftView.bounds.size; return CGRectMake(b.origin.x + (_simFloats ? 12 : 6), b.origin.y + (_simFloats ? 4 : 25.0 / 3), s.width, s.height); }
- (CGRect)clearButtonRectForBounds:(CGRect)b {
  if (_simFloats) return CGRectMake(CGRectGetMaxX(b) - _simTail, b.origin.y + 11.0 / 3, 20, 20);
  return CGRectMake(CGRectGetMaxX(b) - 76.0 / 3, b.origin.y + 26.0 / 3, 59.0 / 3, 19);
}
- (CGRect)textRectForBounds:(CGRect)b {
  CGFloat r = ((self.text.length || _tokens.count) && self.editing) || (_simAlone && [self simShowsClear]) ? 30 : 6;
  CGFloat l = (_simFloats ? _simLead : 31.5) + [self simChipsWidth];
  if (_simFloats) r += 8;
  return CGRectMake(b.origin.x + l, b.origin.y, MAX(0, b.size.width - l - r), b.size.height);
}
@end

@interface UISearchBar () <UITextFieldDelegate>
@property(nonatomic, copy) void (^simEvent)(int);  // 0 began, 1 text changed, 2 cancel
@property(nonatomic) BOOL simInBar, simOfController;
@end
@implementation UISearchBar { NSMutableDictionary<NSNumber *, NSDictionary *> *_scopeLooks; NSMutableDictionary<NSNumber *, UIImage *> *_scopeBacks, *_scopeLines; NSMutableDictionary<NSNumber *, NSValue *> *_iconMoves; UIButton *_cancel; SIMGlassView *_glass, *_round; UIButton *_close, *_book; UISegmentedControl *_scope; UILabel *_line; UIImageView *_behind; UIView *_gray, *_inside, *_wall, *_top, *_bottom; SIMGlassView *_scopeGlass; NSMutableDictionary *_icons; }
@synthesize inputAccessoryView = _inputAccessoryView;
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _simButton = CGRectNull;
    _searchTextField = [UISearchTextField new];
    _searchTextField.delegate = self;
    [_searchTextField addTarget:self action:@selector(simEdited) forControlEvents:UIControlEventEditingChanged];
    _inside = [UIView new];  // cuts the text off at the end of the glass while the field grows
    [self addSubview:_inside];
    [_inside addSubview:_searchTextField];
    if (SIMSystemVersion() >= 26) [self simUpdateGlass];
  }
  return self;
}
// In a navigation bar or at the bottom of the screen on iOS 27. Measured on iOS 27.2 with test apps 03 and 14.
// Gray until someone searches, because no content gets below a field that folds away.
- (BOOL)simIsNew { return _simFloats || SIMSystemVersion() >= 26; }
// By itself in a page: a taller bar with glass in it, measured with page search-bars of test app 14.
- (BOOL)simIsAlone { return !_simFloats && !_simInBar && SIMSystemVersion() >= 26; }
- (void)setSimInBar:(BOOL)b { _simInBar = b; [self simUpdateGlass]; }
// A search controller's bar that an app puts above a table's rows has room on all sides, as one made by the app.
- (void)didMoveToSuperview {
  [super didMoveToSuperview];
  BOOL in = ![self.superview isKindOfClass:[UIScrollView class]];
  if (_simOfController && in != _simInBar) { self.simInBar = in; [self setNeedsLayout]; }
}
- (void)setSimFoldsAway:(BOOL)f { if (f != _simFoldsAway) { _simFoldsAway = f; [self setNeedsLayout]; } }
- (void)setSimFloats:(BOOL)f { if (f != _simFloats) { _simFloats = f; [self simUpdateGlass]; } }
- (void)setSimNoClose:(BOOL)n { if (n != _simNoClose) { _simNoClose = n; [self setNeedsLayout]; } }
- (void)setSimTight:(BOOL)t { if (t != _simTight) { _simTight = t; [self setNeedsLayout]; } }
- (void)setSimButton:(CGRect)r { _simButton = r; [self setNeedsLayout]; }
- (void)simUpdateGlass {
  BOOL f = self.simIsNew;
  if (f && !_glass) {
    _gray = [UIView new];
    _gray.backgroundColor = UIColor.tertiarySystemFillColor;
    _gray.layer.cornerRadius = 22;
    _gray.layer.cornerCurve = kCACornerCurveContinuous;
    _gray.userInteractionEnabled = NO;
    _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _round = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _close = [UIButton buttonWithType:UIButtonTypeCustom];
    _close.tintColor = UIColor.labelColor;
        [_close addTarget:self action:@selector(simCancel) forControlEvents:UIControlEventTouchUpInside];
    [self insertSubview:_glass atIndex:0];
    [self insertSubview:_round atIndex:0];
    [self insertSubview:_gray atIndex:0];
    [self addSubview:_close];
  }
  _glass.hidden = !f;
  if (f) [_close setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:self.simIsAlone ? 17 : 19 weight:UIImageSymbolWeightMedium]] forState:UIControlStateNormal];
  _close.accessibilityLabel = _simFloats ? @"close" : @"Close";  // as on iOS 27.2
  _searchTextField.simFloats = f;
  _searchTextField.simLead = _simFloats ? 41 + 1.0 / 3 : 40;
  _searchTextField.simAlone = self.simIsAlone;
  _searchTextField.simTail = self.simIsAlone ? 103.0 / 3 : 100.0 / 3;
  if (self.simIsAlone && !_wall) {
    _wall = [UIView new]; _top = [UIView new]; _bottom = [UIView new];
    for (UIView *v in @[ _wall, _top, _bottom ]) { v.userInteractionEnabled = NO; [self insertSubview:v atIndex:0]; }
    _top.backgroundColor = _bottom.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
      return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithRed:84 / 255.0 green:84 / 255.0 blue:88 / 255.0 alpha:0.476] : [UIColor colorWithRed:60 / 255.0 green:60 / 255.0 blue:67 / 255.0 alpha:0.117];
    }];
  }
  [self simUpdateWall];
  [self simShowClose];
  [self setNeedsLayout];
}
- (void)simUpdateWall {
  _wall.hidden = !self.simIsAlone || _searchBarStyle == UISearchBarStyleMinimal || _backgroundImage;
  _top.hidden = _bottom.hidden = _wall.hidden;
  _wall.backgroundColor = _barTintColor ?: [UIColor.systemBackgroundColor colorWithAlphaComponent:0.961];
}
- (void)setSearchBarStyle:(UISearchBarStyle)s { _searchBarStyle = s; [self simUpdateWall]; }
- (BOOL)isSecureTextEntry { return _searchTextField.secureTextEntry; }
- (void)setSecureTextEntry:(BOOL)v { _searchTextField.secureTextEntry = v; }
- (UITextAutocapitalizationType)autocapitalizationType { return _searchTextField.autocapitalizationType; }
- (void)setAutocapitalizationType:(UITextAutocapitalizationType)v { _searchTextField.autocapitalizationType = v; }
- (UITextAutocorrectionType)autocorrectionType { return _searchTextField.autocorrectionType; }
- (void)setAutocorrectionType:(UITextAutocorrectionType)v { _searchTextField.autocorrectionType = v; }
- (UITextSpellCheckingType)spellCheckingType { return _searchTextField.spellCheckingType; }
- (void)setSpellCheckingType:(UITextSpellCheckingType)v { _searchTextField.spellCheckingType = v; }
- (UITextInlinePredictionType)inlinePredictionType { return _searchTextField.inlinePredictionType; }
- (void)setInlinePredictionType:(UITextInlinePredictionType)v { _searchTextField.inlinePredictionType = v; }
- (UITextMathExpressionCompletionType)mathExpressionCompletionType { return _searchTextField.mathExpressionCompletionType; }
- (void)setMathExpressionCompletionType:(UITextMathExpressionCompletionType)v { _searchTextField.mathExpressionCompletionType = v; }
- (UIWritingToolsBehavior)writingToolsBehavior { return _searchTextField.writingToolsBehavior; }
- (void)setWritingToolsBehavior:(UIWritingToolsBehavior)v { _searchTextField.writingToolsBehavior = v; }
- (UITextSmartQuotesType)smartQuotesType { return _searchTextField.smartQuotesType; }
- (void)setSmartQuotesType:(UITextSmartQuotesType)v { _searchTextField.smartQuotesType = v; }
- (UITextSmartDashesType)smartDashesType { return _searchTextField.smartDashesType; }
- (void)setSmartDashesType:(UITextSmartDashesType)v { _searchTextField.smartDashesType = v; }
- (UITextSmartInsertDeleteType)smartInsertDeleteType { return _searchTextField.smartInsertDeleteType; }
- (void)setSmartInsertDeleteType:(UITextSmartInsertDeleteType)v { _searchTextField.smartInsertDeleteType = v; }
- (UIKeyboardType)keyboardType { return _searchTextField.keyboardType; }
- (void)setKeyboardType:(UIKeyboardType)v { _searchTextField.keyboardType = v; }
- (UIKeyboardAppearance)keyboardAppearance { return _searchTextField.keyboardAppearance; }
- (void)setKeyboardAppearance:(UIKeyboardAppearance)v { _searchTextField.keyboardAppearance = v; }
- (UIReturnKeyType)returnKeyType { return _searchTextField.returnKeyType; }
- (void)setReturnKeyType:(UIReturnKeyType)v { _searchTextField.returnKeyType = v; }
- (BOOL)enablesReturnKeyAutomatically { return _searchTextField.enablesReturnKeyAutomatically; }
- (void)setEnablesReturnKeyAutomatically:(BOOL)v { _searchTextField.enablesReturnKeyAutomatically = v; }
- (UITextContentType)textContentType { return _searchTextField.textContentType; }
- (void)setTextContentType:(UITextContentType)v { _searchTextField.textContentType = v; }
- (void)setInputAccessoryView:(UIView *)v { _inputAccessoryView = v; _searchTextField.inputAccessoryView = v; }
- (UIBarPosition)barPosition { return [_delegate respondsToSelector:@selector(positionForBar:)] ? [(id<UIBarPositioningDelegate>)_delegate positionForBar:self] : UIBarPositionAny; }
- (BOOL)isEnabled { return _searchTextField.enabled; }
- (void)setEnabled:(BOOL)e { _searchTextField.enabled = e; _scope.enabled = e; }
- (void)setBarTintColor:(UIColor *)c { _barTintColor = c; if (SIMSystemVersion() < 26) self.backgroundColor = _simInBar ? nil : c; [self simUpdateWall]; }
- (void)setBackgroundImage:(UIImage *)i {
  _backgroundImage = i;
  if (i && !_behind) { _behind = [UIImageView new]; [self insertSubview:_behind atIndex:0]; }
  _behind.image = i;
  [self simUpdateWall];
  [self setNeedsLayout];
}
- (void)setPrompt:(NSString *)p {
  _prompt = [p copy];
  if (p && !_line) { _line = [UILabel new]; _line.font = [UIFont systemFontOfSize:13]; _line.textAlignment = NSTextAlignmentCenter; [self addSubview:_line]; }
  _line.text = p;
  [self simResized];
}
- (void)simResized { [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; if (_simEvent) _simEvent(3); }
- (void)setScopeBarButtonTitleTextAttributes:(NSDictionary *)a forState:(UIControlState)s { if (!_scopeLooks) _scopeLooks = [NSMutableDictionary new]; _scopeLooks[@(s)] = [a copy]; [_scope setTitleTextAttributes:a forState:s]; }
- (NSDictionary *)scopeBarButtonTitleTextAttributesForState:(UIControlState)s { return _scopeLooks[@(s)]; }
- (void)setScopeBarButtonBackgroundImage:(UIImage *)i forState:(UIControlState)s { if (!_scopeBacks) _scopeBacks = [NSMutableDictionary new]; _scopeBacks[@(s)] = i; [_scope setBackgroundImage:i forState:s barMetrics:UIBarMetricsDefault]; }
- (void)setScopeBarButtonDividerImage:(UIImage *)i forLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r { if (!_scopeLines) _scopeLines = [NSMutableDictionary new]; _scopeLines[@(l << 16 | r)] = i; [_scope setDividerImage:i forLeftSegmentState:l rightSegmentState:r barMetrics:UIBarMetricsDefault]; }
- (UIImage *)scopeBarButtonDividerImageForLeftSegmentState:(UIControlState)l rightSegmentState:(UIControlState)r { return _scopeLines[@(l << 16 | r)]; }
- (UIImage *)scopeBarButtonBackgroundImageForState:(UIControlState)s { return _scopeBacks[@(s)]; }
- (void)setSearchFieldBackgroundImage:(UIImage *)i forState:(UIControlState)s {
  if (s == UIControlStateNormal) { _searchTextField.background = i; if (i) _searchTextField.backgroundColor = UIColor.clearColor; } else if (s == UIControlStateDisabled) _searchTextField.disabledBackground = i;
}
- (UIImage *)searchFieldBackgroundImageForState:(UIControlState)s { return s == UIControlStateNormal ? _searchTextField.background : s == UIControlStateDisabled ? _searchTextField.disabledBackground : nil; }
- (void)setPositionAdjustment:(UIOffset)o forSearchBarIcon:(UISearchBarIcon)i { if (!_iconMoves) _iconMoves = [NSMutableDictionary new]; _iconMoves[@(i)] = [NSValue valueWithUIOffset:o]; }
- (UIOffset)positionAdjustmentForSearchBarIcon:(UISearchBarIcon)i { return [_iconMoves[@(i)] UIOffsetValue]; }
- (CGFloat)simScopeHeight { return _showsScopeBar && _scopeButtonTitles.count ? self.simIsAlone ? 47 : 44 : 0; }
- (void)setScopeButtonTitles:(NSArray *)t {
  _scopeButtonTitles = [t copy];
  [_scope removeFromSuperview]; _scope = nil;
  if (t.count) {
    _scope = [[UISegmentedControl alloc] initWithItems:t];
    _selectedScopeButtonIndex = MIN(_selectedScopeButtonIndex, (NSInteger)t.count - 1);
    _scope.selectedSegmentIndex = _selectedScopeButtonIndex;
    for (NSNumber *s in _scopeLooks) [_scope setTitleTextAttributes:_scopeLooks[s] forState:s.unsignedIntegerValue];
    for (NSNumber *k in _scopeLines) [_scope setDividerImage:_scopeLines[k] forLeftSegmentState:k.unsignedIntegerValue >> 16 rightSegmentState:k.unsignedIntegerValue & 0xffff barMetrics:UIBarMetricsDefault];
    for (NSNumber *s in _scopeBacks) [_scope setBackgroundImage:_scopeBacks[s] forState:s.unsignedIntegerValue barMetrics:UIBarMetricsDefault];
    _scope.hidden = !_showsScopeBar;
    [_scope addTarget:self action:@selector(simScoped) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_scope];
    if (SIMSystemVersion() >= 26 && !_scopeGlass) {
      _scopeGlass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
      [self insertSubview:_scopeGlass belowSubview:_scope];
    }
  }
  [self simResized];
}
- (void)setSelectedScopeButtonIndex:(NSInteger)i { _selectedScopeButtonIndex = i; _scope.selectedSegmentIndex = i; }
- (void)simScoped {
  _selectedScopeButtonIndex = _scope.selectedSegmentIndex;
  if ([_delegate respondsToSelector:@selector(searchBar:selectedScopeButtonIndexDidChange:)]) [_delegate searchBar:self selectedScopeButtonIndexDidChange:_selectedScopeButtonIndex];
  if (_simEvent) _simEvent(1);
}
- (void)setShowsScopeBar:(BOOL)s { [self setShowsScopeBar:s animated:NO]; }
- (void)setShowsScopeBar:(BOOL)s animated:(BOOL)a {
  if (s == _showsScopeBar) return;
  _showsScopeBar = s;
  _scope.hidden = NO;
  _scope.alpha = s ? 0 : 1;
  [UIView animateWithDuration:a ? 0.25 : 0 animations:^{ self->_scope.alpha = s ? 1 : 0; [self simResized]; [self layoutIfNeeded]; } completion:^(BOOL f) { self->_scope.hidden = !self->_showsScopeBar; }];
}
- (void)setShowsBookmarkButton:(BOOL)s { _showsBookmarkButton = s; [self simUpdateBook]; }
// Its place belongs to the clear button while that shows, which on iOS 27 also is after typing.
- (void)simHideBook { _book.hidden = !_showsBookmarkButton || (self.text.length && (_searchTextField.editing || self.simIsAlone)); }
- (void)simUpdateBook {
  if (_showsBookmarkButton && !_book) {
    _book = [UIButton buttonWithType:UIButtonTypeSystem];
    _book.tintColor = UIColor.secondaryLabelColor;
    _book.accessibilityLabel = @"Bookmarks";
    [_book addTarget:self action:@selector(simBookmark) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_book];
  }
  [_book setImage:[self imageForSearchBarIcon:UISearchBarIconBookmark state:UIControlStateNormal] ?: [UIImage systemImageNamed:@"book"] forState:UIControlStateNormal];
  [self simHideBook];
  [self setNeedsLayout];
}
- (void)simBookmark { if ([_delegate respondsToSelector:@selector(searchBarBookmarkButtonClicked:)]) [_delegate searchBarBookmarkButtonClicked:self]; }
- (UIImage *)imageForSearchBarIcon:(UISearchBarIcon)i state:(UIControlState)s { return _icons[@(i * 1000 + (NSInteger)s)]; }
- (void)setImage:(UIImage *)m forSearchBarIcon:(UISearchBarIcon)i state:(UIControlState)s {
  if (!_icons) _icons = [NSMutableDictionary new];
  _icons[@(i * 1000 + (NSInteger)s)] = m;
  if (i == UISearchBarIconSearch && s == UIControlStateNormal) ((UIImageView *)_searchTextField.leftView).image = m ?: [UIImage systemImageNamed:@"magnifyingglass"];
  if (i == UISearchBarIconBookmark) [self simUpdateBook];
}
- (void)simShowClose { _round.alpha = _close.alpha = self.simIsNew && _showsCancelButton && !_simNoClose && CGRectIsNull(_simButton) ? 1 : 0; }
- (NSString *)text { return _searchTextField.text; }
- (void)setText:(NSString *)t { _searchTextField.text = t; [self simHideBook]; }
- (NSString *)placeholder { return _searchTextField.placeholder; }
- (void)setPlaceholder:(NSString *)p { _searchTextField.placeholder = p; }
- (void)setShowsCancelButton:(BOOL)s { [self setShowsCancelButton:s animated:NO]; }
- (void)setShowsCancelButton:(BOOL)s animated:(BOOL)a {
  if (s == _showsCancelButton) return;
  _showsCancelButton = s;
  if (s && !_cancel && !self.simIsNew) {
    _cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    _cancel.titleLabel.font = [UIFont systemFontOfSize:17];
    [_cancel setTitle:@"Cancel" forState:UIControlStateNormal];
    [_cancel addTarget:self action:@selector(simCancel) forControlEvents:UIControlEventTouchUpInside];
    _cancel.alpha = 0;
    [self addSubview:_cancel];
    [UIView performWithoutAnimation:^{ self->_cancel.frame = CGRectMake(self.bounds.size.width, self->_searchTextField.frame.origin.y + 2, 53, 30); [self->_cancel layoutIfNeeded]; }];
  }
  [UIView animateWithDuration:a ? 0.25 : 0 animations:^{ self->_cancel.alpha = s ? 1 : 0; [self simShowClose]; [self setNeedsLayout]; [self layoutIfNeeded]; }];
}
- (CGFloat)simTall { return (_prompt ? 18 : 0) + (self.simIsAlone ? 64 : 56) + self.simScopeHeight; }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, [self simTall]); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, [self simTall]); }
// The whole capsule starts a search, not only the text.
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
  UIView *v = [super hitTest:p withEvent:e];
  return (v == self || v == _inside) && self.simIsNew && CGRectContainsPoint(_glass.frame, p) ? _searchTextField : v;
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUISearchBar]; }]; }
- (void)simPlaceUISearchBar {
  [super layoutSubviews];
  const BOOL alone = self.simIsAlone;
  [self simHideBook];
  _scope.simOnGlass = alone;
  _scopeGlass.hidden = !alone || !self.simScopeHeight;
  if (alone) {
    const CGFloat m = 8, h = 44, w = self.bounds.size.width, px = 1 / UIScreen.mainScreen.scale, above = _prompt ? 18 : 0;
    const CGFloat y = above + MAX(0, MIN(10, (self.bounds.size.height - above - self.simScopeHeight - h) / 2));
    const CGRect f = CGRectMake(m, y, MAX(0, w - 2 * m - (_showsCancelButton ? h + 11 : 0)), h);
    _wall.frame = CGRectMake(0, px, w, MAX(0, self.bounds.size.height - 2 * px));
    _top.frame = CGRectMake(0, 0, w, px);
    _bottom.frame = CGRectMake(0, self.bounds.size.height - px, w, px);
    _bottom.hidden = _wall.hidden || self.simScopeHeight > 0;
    _behind.frame = self.bounds;
    _line.frame = CGRectMake(m, 6, w - 2 * m, 18);
    _gray.alpha = 0;
    _glass.alpha = 1;
    _glass.frame = _inside.frame = f;
    _inside.clipsToBounds = NO;
    _searchTextField.simBlends = YES;
    _searchTextField.frame = CGRectMake(0, h / 2 - 14, f.size.width, 28);
    _searchTextField.alpha = _searchTextField.simEditor.alpha = 1;
    _round.frame = CGRectMake(w - m - h, y, h, h);
    _close.frame = CGRectInset(_round.frame, 5, 5);
    // Off until someone types, as Cancel is on every version
    _close.userInteractionEnabled = _searchTextField.editing;
    _close.tintColor = _searchTextField.editing ? UIColor.labelColor : UIColor.tertiaryLabelColor;
    [self simShowClose];
    _book.frame = CGRectMake(CGRectGetMaxX(f) - 38, y, 30, h);
    _scope.frame = CGRectMake(m, y + 61, w - 2 * m, 32);
    _scopeGlass.frame = _scope.frame;
    return;
  }
  _close.userInteractionEnabled = YES;
  _close.tintColor = UIColor.labelColor;
  _wall.hidden = _top.hidden = _bottom.hidden = YES;
  if (self.simIsNew) {
    // The bar is lower than its field while that folds away, and higher with a scope bar.
    CGFloat m = _simFloats ? 0 : 16, w = self.bounds.size.width, h = _simFloats ? 48 : 44, shown = MIN(h, self.bounds.size.height);
    BOOL gray = _simFoldsAway && !_simFloats && !_showsCancelButton;
    const BOOL close = _showsCancelButton && !_simNoClose;
    CGRect f = CGRectMake(m, 0, w - 2 * m - (close ? h + (_simTight ? 8 : _simFloats ? 12 : 11) : 0), h);
    CGRect to = f;
    BOOL button = !CGRectIsNull(_simButton);
    if (button) f = _simButton;
    _glass.frame = f;
    _glass.alpha = gray ? 0 : 1;
    _gray.alpha = gray ? 1 : 0;
    _gray.frame = CGRectMake(m, 0, f.size.width, shown);
    _gray.layer.cornerRadius = shown / 2;
    _searchTextField.simBlends = !gray;
    // As a button, the field keeps its size, so that its magnifier lies in the middle and its text beyond the glass.
    if (button) to = CGRectMake(CGRectGetMidX(f) - 12 - 61.0 / 6, CGRectGetMidY(f) - h / 2, to.size.width, h);
    CGRect field = CGRectOffset(CGRectInset(to, 0, h / 2 - 14), -f.origin.x, (shown - h) / 2);
    if (self.simRTL) field.origin.x = f.size.width - CGRectGetMaxX(field);
    _inside.frame = CGRectMake(f.origin.x, 0, f.size.width, MAX(h, CGRectGetMaxY(f)));
    _inside.clipsToBounds = !gray;
    _searchTextField.frame = field;
    _searchTextField.simEditor.alpha = button ? 0 : 1;
    _searchTextField.alpha = gray ? MAX(0, 1 - (h - shown) / 9) : 1;
    // The close button comes out of the field's end.
    _round.frame = button ? CGRectMake(CGRectGetMaxX(f) - h, CGRectGetMidY(f) - h / 2, h, h) : CGRectMake(w - m - h, 0, h, h);
    _round.alpha = _close.alpha = close && !button ? 1 : 0;
    _scope.frame = CGRectMake(16, h + 8, MAX(0, w - 32), 32);
    _close.frame = CGRectInset(_round.frame, 5, 5);
    _cancel.alpha = 0;
    return;
  }
  CGFloat w = self.bounds.size.width, m = _simInBar ? 16 : 8, y = _simInBar ? 0 : 10 + (_prompt ? 18 : 0), c = ceil(_cancel.titleLabel.intrinsicContentSize.width);
  _inside.frame = self.bounds;
  _inside.clipsToBounds = NO;
  const CGRect field = CGRectMake(m, y, MAX(0, w - 2 * m - (_showsCancelButton ? c + 11 : 0)), _simInBar ? MIN(36, self.bounds.size.height) : 36);
  // Only the bar's own subviews are mirrored for it, and the field lies one deeper.
  _searchTextField.frame = self.simRTL ? CGRectMake(w - CGRectGetMaxX(field), field.origin.y, field.size.width, field.size.height) : field;
  _behind.frame = self.bounds;
  _line.frame = CGRectMake(m, 6, w - 2 * m, 18);
  _scope.frame = CGRectMake(m, y + 36 + (_simInBar ? 10 : 8), MAX(0, w - 2 * m), 32);
  _book.frame = CGRectMake(CGRectGetMaxX(field) - 34, y, 30, 36);
  if (_cancel) _cancel.frame = CGRectMake(_showsCancelButton ? w - m - c : w, y + 2, c, 30);
}
- (NSArray *)simAccessibilityChildren {
  if (self.alpha < 0.01) return @[];
  if (self.simIsNew) {
    NSMutableArray *a = [NSMutableArray arrayWithObject:_searchTextField];
    if (self.simIsAlone && _line.text.length) [a insertObject:_line atIndex:0];
    if (self.simIsAlone && _book && !_book.hidden) [a addObject:_book];
    if (_showsCancelButton && !_simNoClose) [a addObject:_close];
    if (self.simScopeHeight) [a addObject:_scope];
    return a;
  }
  NSMutableArray *a = [NSMutableArray arrayWithObject:_searchTextField];
  if (_line.text.length) [a insertObject:_line atIndex:0];
  if (_book && !_book.hidden) [a addObject:_book];
  if (_cancel) [a addObject:_cancel];
  if (self.simScopeHeight) [a addObject:_scope];
  return a;
}

#define ASK(sel) ([_delegate respondsToSelector:@selector(sel)])
- (BOOL)textFieldShouldBeginEditing:(UITextField *)t { return !ASK(searchBarShouldBeginEditing:) || [_delegate searchBarShouldBeginEditing:self]; }
- (BOOL)textField:(UITextField *)t shouldChangeCharactersInRange:(NSRange)r replacementString:(NSString *)s { return !ASK(searchBar:shouldChangeTextInRange:replacementText:) || [_delegate searchBar:self shouldChangeTextInRange:r replacementText:s]; }
- (void)textFieldDidBeginEditing:(UITextField *)t { [self simUpdateBook]; [self setNeedsLayout]; if (_simEvent) _simEvent(0); if (ASK(searchBarTextDidBeginEditing:)) [_delegate searchBarTextDidBeginEditing:self]; }
- (BOOL)textFieldShouldEndEditing:(UITextField *)t { return !ASK(searchBarShouldEndEditing:) || [_delegate searchBarShouldEndEditing:self]; }
- (void)textFieldDidEndEditing:(UITextField *)t { [self simUpdateBook]; [self setNeedsLayout]; if (ASK(searchBarTextDidEndEditing:)) [_delegate searchBarTextDidEndEditing:self]; if (_simNoClose && !self.text.length) [self simCancel]; }
- (BOOL)textFieldShouldReturn:(UITextField *)t {
  if (ASK(searchBarSearchButtonClicked:)) [_delegate searchBarSearchButtonClicked:self];
  if (_simEvent) [t resignFirstResponder];
  return YES;
}
- (void)simEdited { [self simUpdateBook]; if (ASK(searchBar:textDidChange:)) [_delegate searchBar:self textDidChange:self.text]; if (_simEvent) _simEvent(1); }
- (void)simCancel { if (ASK(searchBarCancelButtonClicked:)) [_delegate searchBarCancelButtonClicked:self]; if (_simEvent) _simEvent(2); }
- (BOOL)becomeFirstResponder { return [_searchTextField becomeFirstResponder]; }
- (BOOL)resignFirstResponder { return [_searchTextField resignFirstResponder]; }
@end

@implementation UISearchSuggestionItem { NSAttributedString *_attributed; }
@synthesize localizedSuggestion = _localizedSuggestion, localizedDescription = _localizedDescription, iconImage = _iconImage, representedObject = _representedObject;
- (instancetype)initText:(NSString *)t attributed:(NSAttributedString *)a description:(NSString *)d icon:(UIImage *)i {
  if ((self = [super init])) { _localizedSuggestion = [t copy]; _attributed = [a copy]; _localizedDescription = [d copy]; _iconImage = i; }
  return self;
}
- (NSAttributedString *)localizedAttributedSuggestion { return _attributed ?: _localizedSuggestion ? [[NSAttributedString alloc] initWithString:_localizedSuggestion] : nil; }
- (instancetype)initWithLocalizedSuggestion:(NSString *)s { return [self initText:s attributed:nil description:nil icon:nil]; }
- (instancetype)initWithLocalizedSuggestion:(NSString *)s localizedDescription:(NSString *)d { return [self initText:s attributed:nil description:d icon:nil]; }
- (instancetype)initWithLocalizedSuggestion:(NSString *)s localizedDescription:(NSString *)d iconImage:(UIImage *)i { return [self initText:s attributed:nil description:d icon:i]; }
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)s { return [self initText:s.string attributed:s description:nil icon:nil]; }
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)s localizedDescription:(NSString *)d { return [self initText:s.string attributed:s description:d icon:nil]; }
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)s localizedDescription:(NSString *)d iconImage:(UIImage *)i { return [self initText:s.string attributed:s description:d icon:i]; }
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)s { return [[self alloc] initWithLocalizedSuggestion:s]; }
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)s descriptionString:(NSString *)d { return [[self alloc] initWithLocalizedSuggestion:s localizedDescription:d]; }
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)s descriptionString:(NSString *)d iconImage:(UIImage *)i { return [[self alloc] initWithLocalizedSuggestion:s localizedDescription:d iconImage:i]; }
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)s { return [[self alloc] initWithLocalizedAttributedSuggestion:s]; }
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)s descriptionString:(NSString *)d { return [[self alloc] initWithLocalizedAttributedSuggestion:s localizedDescription:d]; }
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)s descriptionString:(NSString *)d iconImage:(UIImage *)i { return [[self alloc] initWithLocalizedAttributedSuggestion:s localizedDescription:d iconImage:i]; }
@end

// The list of suggestions. Its look is from memory of iOS, not measured.
@interface _UISearchSuggestionsController : UITableViewController
@property(nonatomic, copy) NSArray<id<UISearchSuggestion>> *suggestions;
@property(nonatomic, copy) void (^chosen)(id<UISearchSuggestion>);
@end
@implementation _UISearchSuggestionsController
- (void)setSuggestions:(NSArray *)s { _suggestions = [s copy]; if (self.viewLoaded) [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_suggestions.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"s"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"s"];
  id<UISearchSuggestion> s = _suggestions[(NSUInteger)p.row];
  UIListContentConfiguration *l = [UIListContentConfiguration cellConfiguration];
  NSAttributedString *a = [s respondsToSelector:@selector(localizedAttributedSuggestion)] ? s.localizedAttributedSuggestion : nil;
  if (a && s.localizedSuggestion.length == 0) l.attributedText = a;
  else if (a.length && [a attributesAtIndex:0 effectiveRange:NULL].count) l.attributedText = a;
  else l.text = s.localizedSuggestion;
  l.image = s.iconImage;
  c.contentConfiguration = l;
  c.accessibilityHint = s.localizedDescription;
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  [t deselectRowAtIndexPath:p animated:NO];
  if (_chosen) _chosen(_suggestions[(NSUInteger)p.row]);
}
@end

@implementation UISearchController { _UISearchSuggestionsController *_list; }
- (void)setSearchSuggestions:(NSArray *)s { _searchSuggestions = [s copy]; [self simSuggest]; }
- (void)setIgnoresSearchSuggestionsForSearchBarPlacementStacked:(BOOL)i { _ignoresSearchSuggestionsForSearchBarPlacementStacked = i; [self simSuggest]; }
- (void)simSuggest { _list.suggestions = _searchSuggestions; [_simNav simUpdateResults:self]; }
// The list, if it is to be on screen.
- (UIViewController *)simSuggestions {
  if (!_active || !_searchSuggestions.count || _ignoresSearchSuggestionsForSearchBarPlacementStacked) return nil;
  if (!_list) {
    _list = [[_UISearchSuggestionsController alloc] initWithStyle:UITableViewStylePlain];
    __weak UISearchController *me = self;
    _list.chosen = ^(id<UISearchSuggestion> s) {
      UISearchController *c = me;
      c.searchSuggestions = nil;
      UISearchTextField *f = c.searchBar.searchTextField;
      id<UISearchTextFieldDelegate> d = (id)f.delegate;
      if ([d respondsToSelector:@selector(searchTextField:didSelectSuggestion:)]) [d searchTextField:f didSelectSuggestion:s];
      id<UISearchResultsUpdating> u = c.searchResultsUpdater;
      if ([u respondsToSelector:@selector(updateSearchResultsForSearchController:selectingSearchSuggestion:)]) [u updateSearchResultsForSearchController:c selectingSearchSuggestion:s];
    };
    _list.suggestions = _searchSuggestions;
    [self addChildViewController:_list];
    [_list didMoveToParentViewController:self];
  }
  return _list;
}
- (BOOL)dimsBackgroundDuringPresentation { return _obscuresBackgroundDuringPresentation; }
- (void)setDimsBackgroundDuringPresentation:(BOOL)d { _obscuresBackgroundDuringPresentation = d; }
- (instancetype)initWithSearchResultsController:(UIViewController *)c {
  if ((self = [self initWithNibName:nil bundle:nil])) {
    _searchResultsController = c;
    _obscuresBackgroundDuringPresentation = c != nil;
    if (c) { [self addChildViewController:c]; [c didMoveToParentViewController:self]; }
  }
  return self;
}
// Swift's UISearchController() comes here directly.
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) {
    _hidesNavigationBarDuringPresentation = _automaticallyShowsCancelButton = _automaticallyShowsSearchResultsController = YES;
    _searchBar = [UISearchBar new];
    // It has a size from the start: apps make it a table's header without sizeToFit.
    _searchBar.frame = CGRectMake(0, 0, UIScreen.mainScreen.bounds.size.width, [_searchBar sizeThatFits:UIScreen.mainScreen.bounds.size].height);
    _searchBar.simInBar = _searchBar.simOfController = YES;
    __weak UISearchController *me = self;
    _searchBar.simEvent = ^(int e) {
      if (e == 0) me.active = YES;
      if (e == 1) { me.searchSuggestions = nil; [me simUpdateScope]; [me.searchResultsUpdater updateSearchResultsForSearchController:me]; [me.simNav simUpdateResults:me]; }
      if (e == 3) [me.simNav.viewIfLoaded setNeedsLayout];
      if (e == 2) { me.active = NO; if (me.simClosed) me.simClosed(); }
    };
  }
  return self;
}
- (void)setShowsSearchResultsController:(BOOL)s { _showsSearchResultsController = s; _automaticallyShowsSearchResultsController = NO; [_simNav simUpdateResults:self]; }
- (BOOL)automaticallyShowsScopeBar { return _scopeBarActivation != UISearchControllerScopeBarActivationManual; }
- (void)setAutomaticallyShowsScopeBar:(BOOL)a { _scopeBarActivation = a ? UISearchControllerScopeBarActivationAutomatic : UISearchControllerScopeBarActivationManual; }
// The scopes come with the first letter, and stay until the search ends.
- (void)simUpdateScope {
  if (_scopeBarActivation == UISearchControllerScopeBarActivationManual || !_searchBar.scopeButtonTitles.count) return;
  BOOL now = _active && (_scopeBarActivation == UISearchControllerScopeBarActivationOnSearchActivation || _searchBar.text.length > 0);
  if (now != _searchBar.showsScopeBar && (now || !_active)) { [_searchBar setShowsScopeBar:now animated:YES]; [_simNav simSearchChanged:self]; }
}
- (void)setActive:(BOOL)on {
  if (on == _active) return;
  _active = on;
  id<UISearchControllerDelegate> d = _delegate;
  if (on) { if ([d respondsToSelector:@selector(willPresentSearchController:)]) [d willPresentSearchController:self]; if ([d respondsToSelector:@selector(presentSearchController:)]) [d presentSearchController:self]; [_searchBar.searchTextField becomeFirstResponder]; }
  else {
    if ([d respondsToSelector:@selector(willDismissSearchController:)]) [d willDismissSearchController:self];
    self.searchSuggestions = nil;
    _searchBar.text = nil;
    [_searchBar.searchTextField resignFirstResponder];
  }
  if (_automaticallyShowsCancelButton) [_searchBar setShowsCancelButton:on animated:YES];
  [self simUpdateScope];
  [_simNav simSearchChanged:self];
  [_searchResultsUpdater updateSearchResultsForSearchController:self];
  if (on) { if ([d respondsToSelector:@selector(didPresentSearchController:)]) [d didPresentSearchController:self]; }
  else if ([d respondsToSelector:@selector(didDismissSearchController:)]) [d didDismissSearchController:self];
}
@end

@implementation UINavigationItem (UISearchController)
- (UISearchController *)searchController { return objc_getAssociatedObject(self, @selector(searchController)); }
- (void)setSearchController:(UISearchController *)c {
  objc_setAssociatedObject(self, @selector(searchController), c, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [self simChanged];
}
- (BOOL)searchBarPlacementAllowsToolbarIntegration { return ![objc_getAssociatedObject(self, @selector(searchBarPlacementAllowsToolbarIntegration)) isEqual:@NO]; }
- (void)setSearchBarPlacementAllowsToolbarIntegration:(BOOL)a { objc_setAssociatedObject(self, @selector(searchBarPlacementAllowsToolbarIntegration), @(a), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self simChanged]; }
- (BOOL)searchBarPlacementAllowsExternalIntegration { return [objc_getAssociatedObject(self, @selector(searchBarPlacementAllowsExternalIntegration)) boolValue]; }
- (void)setSearchBarPlacementAllowsExternalIntegration:(BOOL)a { objc_setAssociatedObject(self, @selector(searchBarPlacementAllowsExternalIntegration), @(a), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)hidesSearchBarWhenScrolling { return ![objc_getAssociatedObject(self, @selector(hidesSearchBarWhenScrolling)) isEqual:@NO]; }
- (void)setHidesSearchBarWhenScrolling:(BOOL)h { objc_setAssociatedObject(self, @selector(hidesSearchBarWhenScrolling), @(h), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self simChanged]; }
@end
