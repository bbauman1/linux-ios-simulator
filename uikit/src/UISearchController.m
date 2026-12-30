#import <objc/runtime.h>
#import "UIKitPrivate.h"

@interface UISearchTextField ()
@property(nonatomic) BOOL simFloats;  // in the glass capsule at the bottom of the screen
@end
@implementation UISearchTextField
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
    self.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.placeholder = @"Search";
    self.returnKeyType = UIReturnKeySearch;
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
- (UIColor *)simClearColor { return _simFloats ? UIColor.labelColor : UIColor.secondaryLabelColor; }
- (UIColor *)simPlaceholderColor { return UIColor.secondaryLabelColor; }
- (CGRect)leftViewRectForBounds:(CGRect)b { CGSize s = self.leftView.bounds.size; return CGRectMake(b.origin.x + (_simFloats ? 12 : 6), b.origin.y + (_simFloats ? 4 : 25.0 / 3), s.width, s.height); }
- (CGRect)clearButtonRectForBounds:(CGRect)b {
  if (_simFloats) return CGRectMake(CGRectGetMaxX(b) - 100.0 / 3, b.origin.y + 11.0 / 3, 20, 20);
  return CGRectMake(CGRectGetMaxX(b) - 76.0 / 3, b.origin.y + 26.0 / 3, 59.0 / 3, 19);
}
- (CGRect)textRectForBounds:(CGRect)b {
  CGFloat r = self.text.length && self.editing ? 30 : 6;
  CGFloat l = _simFloats ? 41 : 31.5;
  if (_simFloats) r += 8;
  return CGRectMake(b.origin.x + l, b.origin.y, MAX(0, b.size.width - l - r), b.size.height);
}
@end

@interface UISearchBar () <UITextFieldDelegate>
@property(nonatomic, copy) void (^simEvent)(int);  // 0 began, 1 text changed, 2 cancel
@property(nonatomic) BOOL simInBar;
@end
@implementation UISearchBar { UIButton *_cancel; SIMGlassView *_glass, *_round; UIButton *_close; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _searchTextField = [UISearchTextField new];
    _searchTextField.delegate = self;
    [_searchTextField addTarget:self action:@selector(simEdited) forControlEvents:UIControlEventEditingChanged];
    [self addSubview:_searchTextField];
  }
  return self;
}
// Measured on iOS 27.2 with test-apps/03-contacts-uikit.
- (void)setSimFloats:(BOOL)f {
  if (f == _simFloats) return;
  _simFloats = f;
  if (f && !_glass) {
    _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _round = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _close = [UIButton buttonWithType:UIButtonTypeCustom];
    [_close setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightMedium]] forState:UIControlStateNormal];
    _close.tintColor = UIColor.labelColor;
    _close.accessibilityLabel = @"close";
    [_close addTarget:self action:@selector(simCancel) forControlEvents:UIControlEventTouchUpInside];
    [self insertSubview:_glass atIndex:0];
    [self insertSubview:_round atIndex:0];
    [self addSubview:_close];
  }
  _glass.hidden = !f;
  _searchTextField.simFloats = f;
  [self simShowClose];
  [self setNeedsLayout];
}
- (void)simShowClose { _round.alpha = _close.alpha = _simFloats && _showsCancelButton ? 1 : 0; }
- (NSString *)text { return _searchTextField.text; }
- (void)setText:(NSString *)t { _searchTextField.text = t; }
- (NSString *)placeholder { return _searchTextField.placeholder; }
- (void)setPlaceholder:(NSString *)p { _searchTextField.placeholder = p; }
- (void)setShowsCancelButton:(BOOL)s { [self setShowsCancelButton:s animated:NO]; }
- (void)setShowsCancelButton:(BOOL)s animated:(BOOL)a {
  if (s == _showsCancelButton) return;
  _showsCancelButton = s;
  if (s && !_cancel && !_simFloats) {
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
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, 56); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, 56); }
- (void)layoutSubviews {
  [super layoutSubviews];
  if (_simFloats) {
    CGSize b = self.bounds.size;
    CGRect f = CGRectMake(0, 0, b.width - (_showsCancelButton ? b.height + 12 : 0), b.height);
    _glass.frame = f;
    _searchTextField.frame = CGRectInset(f, 0, 10);
    _round.frame = CGRectMake(b.width - b.height, 0, b.height, b.height);
    _close.frame = CGRectInset(_round.frame, 5, 5);
    _cancel.alpha = 0;
    return;
  }
  CGFloat w = self.bounds.size.width, m = _simInBar ? 16 : 8, y = _simInBar ? 0 : 10, c = ceil(_cancel.titleLabel.intrinsicContentSize.width);
  _searchTextField.frame = CGRectMake(m, y, MAX(0, w - 2 * m - (_showsCancelButton ? c + 11 : 0)), 36);
  if (_cancel) _cancel.frame = CGRectMake(_showsCancelButton ? w - m - c : w, y + 2, c, 30);
}
- (NSArray *)simAccessibilityChildren {
  if (_simFloats) return _showsCancelButton ? @[ _searchTextField, _close ] : @[ _searchTextField ];
  return _cancel ? @[ _searchTextField, _cancel ] : @[ _searchTextField ];
}

#define ASK(sel) ([_delegate respondsToSelector:@selector(sel)])
- (BOOL)textFieldShouldBeginEditing:(UITextField *)t { return !ASK(searchBarShouldBeginEditing:) || [_delegate searchBarShouldBeginEditing:self]; }
- (void)textFieldDidBeginEditing:(UITextField *)t { if (_simEvent) _simEvent(0); if (ASK(searchBarTextDidBeginEditing:)) [_delegate searchBarTextDidBeginEditing:self]; }
- (BOOL)textFieldShouldEndEditing:(UITextField *)t { return !ASK(searchBarShouldEndEditing:) || [_delegate searchBarShouldEndEditing:self]; }
- (void)textFieldDidEndEditing:(UITextField *)t { if (ASK(searchBarTextDidEndEditing:)) [_delegate searchBarTextDidEndEditing:self]; }
- (BOOL)textFieldShouldReturn:(UITextField *)t {
  if (ASK(searchBarSearchButtonClicked:)) [_delegate searchBarSearchButtonClicked:self];
  if (_simEvent) [t resignFirstResponder];
  return YES;
}
- (void)simEdited { if (ASK(searchBar:textDidChange:)) [_delegate searchBar:self textDidChange:self.text]; if (_simEvent) _simEvent(1); }
- (void)simCancel { if (ASK(searchBarCancelButtonClicked:)) [_delegate searchBarCancelButtonClicked:self]; if (_simEvent) _simEvent(2); }
- (BOOL)becomeFirstResponder { return [_searchTextField becomeFirstResponder]; }
- (BOOL)resignFirstResponder { return [_searchTextField resignFirstResponder]; }
@end

@implementation UISearchController
- (instancetype)init { return [self initWithSearchResultsController:nil]; }
- (instancetype)initWithSearchResultsController:(UIViewController *)c {
  if ((self = [super init])) {
    _searchResultsController = c;
    _obscuresBackgroundDuringPresentation = c != nil;
    _hidesNavigationBarDuringPresentation = YES;
    _searchBar = [UISearchBar new];
    _searchBar.simInBar = YES;
    __weak UISearchController *me = self;
    _searchBar.simEvent = ^(int e) {
      if (e == 0) me.active = YES;
      if (e == 1) [me.searchResultsUpdater updateSearchResultsForSearchController:me];
      if (e == 2) me.active = NO;
    };
  }
  return self;
}
- (void)setActive:(BOOL)on {
  if (on == _active) return;
  _active = on;
  id<UISearchControllerDelegate> d = _delegate;
  if (on) { if ([d respondsToSelector:@selector(willPresentSearchController:)]) [d willPresentSearchController:self]; [_searchBar.searchTextField becomeFirstResponder]; }
  else {
    if ([d respondsToSelector:@selector(willDismissSearchController:)]) [d willDismissSearchController:self];
    _searchBar.text = nil;
    [_searchBar.searchTextField resignFirstResponder];
  }
  [_searchBar setShowsCancelButton:on animated:YES];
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
- (BOOL)hidesSearchBarWhenScrolling { return ![objc_getAssociatedObject(self, @selector(hidesSearchBarWhenScrolling)) isEqual:@NO]; }
- (void)setHidesSearchBarWhenScrolling:(BOOL)h { objc_setAssociatedObject(self, @selector(hidesSearchBarWhenScrolling), @(h), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
