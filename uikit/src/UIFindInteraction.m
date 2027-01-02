#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "UIKitPrivate.h"


@interface UITextSearchOptions ()
@property(nonatomic) UITextSearchMatchMethod wordMatchMethod;
@property(nonatomic) NSStringCompareOptions stringCompareOptions;
@end
@implementation UITextSearchOptions
- (instancetype)init { if ((self = [super init])) _stringCompareOptions = NSCaseInsensitiveSearch; return self; }
@end

#pragma mark Sessions
@interface UIFindSession ()
@property(nonatomic, copy) void (^simChanged)(void);
@end
@implementation UIFindSession
- (NSInteger)resultCount { return 0; }
- (NSInteger)highlightedResultIndex { return NSNotFound; }
- (BOOL)supportsReplacement { return NO; }
- (BOOL)allowsReplacementForCurrentlyHighlightedResult { return self.supportsReplacement; }
- (void)performSearchWithQuery:(NSString *)q options:(UITextSearchOptions *)o {}
- (void)performSingleReplacementWithSearchQuery:(NSString *)q replacementString:(NSString *)r options:(UITextSearchOptions *)o {}
- (void)replaceAllInstancesOfSearchQuery:(NSString *)q withReplacementString:(NSString *)r options:(UITextSearchOptions *)o {}
- (void)highlightNextResultInDirection:(UITextStorageDirection)d {}
- (void)invalidateFoundResults {}
@end

@interface SIMFound : NSObject { @public UITextRange *range; UITextSearchDocumentIdentifier document; }
@end
@implementation SIMFound
@end
@interface SIMFinds : NSObject <UITextSearchAggregator>
@property(nonatomic, copy) void (^changed)(void);
- (NSArray<SIMFound *> *)sortedFor:(id<UITextSearching>)object;
@end
@implementation SIMFinds { NSMutableArray<SIMFound *> *_all; BOOL _dead, _done; }
- (instancetype)init { if ((self = [super init])) _all = [NSMutableArray new]; return self; }
- (NSOrderedSet *)allFoundRanges {
  NSMutableOrderedSet *s = [NSMutableOrderedSet new];
  @synchronized(self) { for (SIMFound *f in _all) [s addObject:f->range]; }
  return s;
}
- (void)foundRange:(UITextRange *)r forSearchString:(NSString *)q inDocument:(UITextSearchDocumentIdentifier)d {
  SIMFound *f = [SIMFound new];
  f->range = r; f->document = d;
  BOOL late;
  @synchronized(self) { if (_dead) return; [_all addObject:f]; late = _done; }
  if (late) [self tell];
}
- (void)invalidateFoundRange:(UITextRange *)r inDocument:(UITextSearchDocumentIdentifier)d {
  @synchronized(self) { for (SIMFound *f in [_all copy]) if (f->range == r) [_all removeObjectIdenticalTo:f]; }
  [self tell];
}
- (void)finishedSearching { @synchronized(self) { _done = YES; } [self tell]; }
- (void)invalidate { @synchronized(self) { _dead = YES; [_all removeAllObjects]; } }
- (void)tell {
  @synchronized(self) { if (_dead) return; }
  if (NSThread.isMainThread) _changed(); else dispatch_async(dispatch_get_main_queue(), ^{ @synchronized(self) { if (self->_dead) return; } self->_changed(); });
}
- (NSArray *)sortedFor:(id<UITextSearching>)o {
  NSArray *a;
  @synchronized(self) { a = [_all copy]; }
  return [a sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(SIMFound *x, SIMFound *y) {
    if (x->document != y->document && ![(id)x->document isEqual:(id)y->document]) {
      if (!x->document || !y->document) return x->document ? NSOrderedDescending : NSOrderedAscending;
      return [o respondsToSelector:@selector(compareOrderFromDocument:toDocument:)] ? [o compareOrderFromDocument:x->document toDocument:y->document] : NSOrderedSame;
    }
    return [o compareFoundRange:x->range toRange:y->range inDocument:x->document];
  }];
}
@end

@implementation UITextSearchingFindSession { SIMFinds *_finds; NSArray<SIMFound *> *_found; NSInteger _at; BOOL _fresh; }
- (instancetype)initWithSearchableObject:(id<UITextSearching>)o { if ((self = [super init])) { _searchableObject = o; _at = NSNotFound; } return self; }
+ (NSArray *)simRangesOf:(id<UITextSearchAggregator>)a { return a.allFoundRanges.array; }
- (NSInteger)resultCount { return (NSInteger)_found.count; }
- (NSInteger)highlightedResultIndex { return _at; }
- (BOOL)supportsReplacement { return [_searchableObject respondsToSelector:@selector(supportsTextReplacement)] && _searchableObject.supportsTextReplacement; }
- (BOOL)allowsReplacementForCurrentlyHighlightedResult {
  if (!self.supportsReplacement || _at == NSNotFound) return NO;
  SIMFound *f = _found[(NSUInteger)_at];
  return ![_searchableObject respondsToSelector:@selector(shouldReplaceFoundTextInRange:withText:inDocument:)] || [_searchableObject shouldReplaceFoundTextInRange:f->range withText:@"" inDocument:f->document];
}
- (void)performSearchWithQuery:(NSString *)q options:(UITextSearchOptions *)o {
  [self invalidateFoundResults];
  if (!q.length) { if (self.simChanged) self.simChanged(); return; }
  _finds = [SIMFinds new];
  _fresh = YES;
  __weak UITextSearchingFindSession *me = self;
  _finds.changed = ^{ [me simFound]; };
  [_searchableObject performTextSearchWithQueryString:q usingOptions:o ?: [UITextSearchOptions new] resultAggregator:_finds];
}
- (void)simFound {
  id<UITextSearching> s = _searchableObject;
  SIMFound *was = _at != NSNotFound ? _found[(NSUInteger)_at] : nil;
  _found = [_finds sortedFor:s];
  NSUInteger kept = was ? [_found indexOfObjectIdenticalTo:was] : NSNotFound;
  [s clearAllDecoratedFoundText];
  for (SIMFound *f in _found) [s decorateFoundTextRange:f->range inDocument:f->document usingStyle:UITextSearchFoundTextStyleFound];
  _at = kept != NSNotFound ? (NSInteger)kept : NSNotFound;
  if (_at == NSNotFound && _found.count) {
    // The first one after the caret, or else the first of all.
    _at = 0;
    UITextRange *sel = s.selectedTextRange;
    if (_fresh && sel) for (NSUInteger i = 0; i < _found.count; i++) if (!_found[i]->document && [s compareFoundRange:_found[i]->range toRange:sel inDocument:nil] != NSOrderedAscending) { _at = (NSInteger)i; break; }
  }
  _fresh = NO;
  [self simMark:UITextSearchFoundTextStyleHighlighted];
  if (self.simChanged) self.simChanged();
}
- (void)simMark:(UITextSearchFoundTextStyle)style {
  if (_at == NSNotFound) return;
  id<UITextSearching> s = _searchableObject;
  SIMFound *f = _found[(NSUInteger)_at];
  BOOL on = style == UITextSearchFoundTextStyleHighlighted;
  if (on && [s respondsToSelector:@selector(willHighlightFoundTextRange:inDocument:)]) [s willHighlightFoundTextRange:f->range inDocument:f->document];
  [s decorateFoundTextRange:f->range inDocument:f->document usingStyle:style];
  if (on && [s respondsToSelector:@selector(scrollRangeToVisible:inDocument:)]) [s scrollRangeToVisible:f->range inDocument:f->document];
}
- (void)highlightNextResultInDirection:(UITextStorageDirection)d {
  NSInteger n = (NSInteger)_found.count;
  if (!n) return;
  [self simMark:UITextSearchFoundTextStyleFound];
  _at = _at == NSNotFound ? 0 : (_at + (d == UITextStorageDirectionForward ? 1 : n - 1)) % n;
  [self simMark:UITextSearchFoundTextStyleHighlighted];
  if (self.simChanged) self.simChanged();
}
- (void)performSingleReplacementWithSearchQuery:(NSString *)q replacementString:(NSString *)r options:(UITextSearchOptions *)o {
  if (!self.allowsReplacementForCurrentlyHighlightedResult || ![_searchableObject respondsToSelector:@selector(replaceFoundTextInRange:withText:inDocument:)]) return;
  SIMFound *f = _found[(NSUInteger)_at];
  NSInteger at = _at;
  [_searchableObject replaceFoundTextInRange:f->range withText:r inDocument:f->document];
  [self performSearchWithQuery:q options:o];
  if (_found.count && _at != at) { [self simMark:UITextSearchFoundTextStyleFound]; _at = at % (NSInteger)_found.count; [self simMark:UITextSearchFoundTextStyleHighlighted]; if (self.simChanged) self.simChanged(); }
}
- (void)replaceAllInstancesOfSearchQuery:(NSString *)q withReplacementString:(NSString *)r options:(UITextSearchOptions *)o {
  if (!self.supportsReplacement || ![_searchableObject respondsToSelector:@selector(replaceAllOccurrencesOfQueryString:usingOptions:withText:)]) return;
  [_searchableObject replaceAllOccurrencesOfQueryString:q usingOptions:o ?: [UITextSearchOptions new] withText:r];
  [self performSearchWithQuery:q options:o];
}
- (void)invalidateFoundResults {
  [_finds invalidate];
  _finds = nil; _found = nil; _at = NSNotFound;
  [_searchableObject clearAllDecoratedFoundText];
}
@end

#pragma mark Bar
// From memory of iOS: a field with the count in it, arrows and Done, on the keyboard. A second row replaces.
@interface _UIFindBar : UIView <UITextFieldDelegate>
@property(nonatomic, weak) UIFindInteraction *owner;
@property(nonatomic, readonly) UITextField *field, *replacement;
@property(nonatomic, readonly) UILabel *count;
@property(nonatomic) BOOL replacing;
- (void)update;
@end
@interface UIFindInteraction ()
@property(nonatomic, readonly) UITextSearchOptions *simOptions;
- (void)simQuery:(NSString *)q;
- (void)simReplaceAll:(BOOL)all;
- (UIMenu *)simMenu;
@end
@implementation _UIFindBar { UIButton *_glass, *_up, *_down, *_done, *_one, *_all; UIView *_line; }
- (UIButton *)button:(NSString *)symbol title:(NSString *)title label:(NSString *)label action:(void (^)(_UIFindBar *))what {
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  if (symbol) [b setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
  if (title) { [b setTitle:title forState:UIControlStateNormal]; b.titleLabel.font = [UIFont systemFontOfSize:17]; }
  b.accessibilityLabel = label;
  __weak _UIFindBar *me = self;
  [b addAction:[UIAction actionWithHandler:^(UIAction *a) { _UIFindBar *s = me; if (s) what(s); }] forControlEvents:UIControlEventTouchUpInside];
  [self addSubview:b];
  return b;
}
- (UITextField *)input:(NSString *)placeholder {
  UITextField *f = [UITextField new];
  f.placeholder = placeholder;
  f.font = [UIFont systemFontOfSize:17];
  f.backgroundColor = UIColor.tertiarySystemFillColor;
  f.layer.cornerRadius = 10;
  f.autocorrectionType = UITextAutocorrectionTypeNo;
  f.autocapitalizationType = UITextAutocapitalizationTypeNone;
  f.returnKeyType = UIReturnKeySearch;
  f.delegate = self;
  UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 34, 36)];
  f.leftView = pad;
  f.leftViewMode = UITextFieldViewModeAlways;
  [self addSubview:f];
  return f;
}
- (instancetype)initWithFrame:(CGRect)r {
  if ((self = [super initWithFrame:r])) {
    self.backgroundColor = UIColor.secondarySystemBackgroundColor;
    _line = [UIView new];
    _line.backgroundColor = UIColor.separatorColor;
    [self addSubview:_line];
    _field = [self input:@"Find"];
    _field.accessibilityLabel = @"Find";
    [_field addTarget:self action:@selector(typed) forControlEvents:UIControlEventEditingChanged];
    _replacement = [self input:@"Replace"];
    _replacement.leftView.frame = CGRectMake(0, 0, 10, 36);
    _replacement.accessibilityLabel = @"Replace";
    _count = [UILabel new];
    _count.font = [UIFont systemFontOfSize:15];
    _count.textColor = UIColor.secondaryLabelColor;
    _count.textAlignment = NSTextAlignmentRight;
    [self addSubview:_count];
    _glass = [self button:@"magnifyingglass" title:nil label:@"Find options" action:^(_UIFindBar *b) {}];
    _glass.tintColor = UIColor.secondaryLabelColor;
    _glass.showsMenuAsPrimaryAction = YES;
    _up = [self button:@"chevron.up" title:nil label:@"Previous" action:^(_UIFindBar *b) { [b.owner findPrevious]; }];
    _down = [self button:@"chevron.down" title:nil label:@"Next" action:^(_UIFindBar *b) { [b.owner findNext]; }];
    _done = [self button:nil title:@"Done" label:nil action:^(_UIFindBar *b) { [b.owner dismissFindNavigator]; }];
    _done.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _one = [self button:nil title:@"Replace" label:nil action:^(_UIFindBar *b) { [b.owner simReplaceAll:NO]; }];
    _all = [self button:nil title:@"All" label:nil action:^(_UIFindBar *b) { [b.owner simReplaceAll:YES]; }];
  }
  return self;
}
- (void)setReplacing:(BOOL)r { _replacing = r; _replacement.hidden = _one.hidden = _all.hidden = !r; [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, _replacing ? 96 : 52); }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIFindBar]; }]; }
- (void)simPlaceUIFindBar {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = 36, y = 8;
  _line.frame = CGRectMake(0, 0, w, 1 / UIScreen.mainScreen.scale);
  CGFloat done = [_done sizeThatFits:CGSizeZero].width, x = w - 16 - done;
  _done.frame = CGRectMake(x, y, done, h);
  _down.frame = CGRectMake(x - 44, y, 36, h);
  _up.frame = CGRectMake(x - 84, y, 36, h);
  _field.frame = CGRectMake(16, y, x - 84 - 8 - 16, h);
  _glass.frame = CGRectMake(16, y, 34, h);
  CGFloat c = ceil([_count sizeThatFits:CGSizeZero].width);
  _count.frame = CGRectMake(CGRectGetMaxX(_field.frame) - c - 10, y, c, h);
  if (!_replacing) return;
  y += 44;
  CGFloat all = [_all sizeThatFits:CGSizeZero].width, one = [_one sizeThatFits:CGSizeZero].width;
  _all.frame = CGRectMake(w - 16 - all, y, all, h);
  _one.frame = CGRectMake(w - 32 - all - one, y, one, h);
  _replacement.frame = CGRectMake(16, y, w - 32 - all - one - 12 - 16, h);
}
- (void)typed { [_owner simQuery:_field.text]; }
- (BOOL)textFieldShouldReturn:(UITextField *)f { if (f == _field) [_owner findNext]; else [_owner simReplaceAll:NO]; return NO; }
- (void)update {
  UIFindSession *s = _owner.activeFindSession;
  NSInteger n = s.resultCount, at = s.highlightedResultIndex;
  NSString *t = @"";
  if (_field.text.length && s.searchResultDisplayStyle != UIFindSessionSearchResultDisplayStyleNone)
    t = !n ? @"Not found" : s.searchResultDisplayStyle == UIFindSessionSearchResultDisplayStyleTotal || at == NSNotFound ? [NSString stringWithFormat:@"%ld", (long)n] : [NSString stringWithFormat:@"%ld of %ld", (long)at + 1, (long)n];
  _count.text = t;
  _up.enabled = _down.enabled = n > 0;
  _one.enabled = s.allowsReplacementForCurrentlyHighlightedResult;
  _all.enabled = n > 0 && s.supportsReplacement;
  _glass.menu = [_owner simMenu];
  [self setNeedsLayout];
}
@end

@implementation UIFindInteraction { __weak UIView *_view; _UIFindBar *_bar; __weak UIResponder *_before; }
@synthesize simOptions = _simOptions, replacementText = _replacementText;
- (instancetype)initWithSessionDelegate:(id<UIFindInteractionDelegate>)d { if ((self = [super init])) { _delegate = d; _simOptions = [UITextSearchOptions new]; } return self; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v { if (v != _view) [self dismissFindNavigator]; }
- (void)didMoveToView:(UIView *)v { _view = v; }
- (BOOL)isFindNavigatorVisible { return _bar != nil; }
- (void)setSearchText:(NSString *)t { _searchText = [t copy]; if (_bar) { _bar.field.text = t; [self simSearch]; } }
- (NSString *)replacementText { return _bar ? _bar.replacement.text : _replacementText; }
- (void)setReplacementText:(NSString *)t { _replacementText = [t copy]; _bar.replacement.text = t; }
- (void)presentFindNavigatorShowingReplace:(BOOL)replace {
  UIView *v = _view;
  if (!v.window) return;
  if (!_bar) {
    UIFindSession *s = [_delegate findInteraction:self sessionForView:v];
    if (!s) return;
    _activeFindSession = s;
    __weak UIFindInteraction *me = self;
    s.simChanged = ^{ [me updateResultCount]; };
    _before = UIApplication.sharedApplication.simFirstResponder;
    _bar = [_UIFindBar new];
    _bar.owner = self;
    _bar.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *page = v.simViewController.view ?: v.window;
    while (page.superview && page.superview != v.window) page = page.superview;
    [page addSubview:_bar];
    [NSLayoutConstraint activateConstraints:@[ [_bar.leadingAnchor constraintEqualToAnchor:page.leadingAnchor], [_bar.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
      [_bar.bottomAnchor constraintEqualToAnchor:page.keyboardLayoutGuide.topAnchor] ]];
    _bar.field.text = _searchText;
    _bar.replacement.text = _replacementText;
    if ([_delegate respondsToSelector:@selector(findInteraction:didBeginFindSession:)]) [_delegate findInteraction:self didBeginFindSession:s];
  }
  _bar.replacing = replace && _activeFindSession.supportsReplacement;
  [_bar.field becomeFirstResponder];
  [self simSearch];
}
- (void)dismissFindNavigator {
  if (!_bar) return;
  _UIFindBar *b = _bar;
  UIFindSession *s = _activeFindSession;
  _replacementText = [b.replacement.text copy];
  _bar = nil; _activeFindSession = nil;
  [b.field resignFirstResponder];
  [b.replacement resignFirstResponder];
  [b removeFromSuperview];
  s.simChanged = nil;
  [s invalidateFoundResults];
  [_before becomeFirstResponder];
  if ([_delegate respondsToSelector:@selector(findInteraction:didEndFindSession:)]) [_delegate findInteraction:self didEndFindSession:s];
}
- (void)simQuery:(NSString *)q { _searchText = [q copy]; [self simSearch]; }
- (void)simSearch { [_activeFindSession performSearchWithQuery:_searchText ?: @"" options:_simOptions]; [_bar update]; }
- (void)simReplaceAll:(BOOL)all {
  NSString *to = _bar.replacement.text ?: @"";
  if (!_searchText.length) return;
  if (all) [_activeFindSession replaceAllInstancesOfSearchQuery:_searchText withReplacementString:to options:_simOptions];
  else [_activeFindSession performSingleReplacementWithSearchQuery:_searchText replacementString:to options:_simOptions];
  [_bar update];
}
- (void)findNext { [_activeFindSession highlightNextResultInDirection:UITextStorageDirectionForward]; [_bar update]; }
- (void)findPrevious { [_activeFindSession highlightNextResultInDirection:UITextStorageDirectionBackward]; [_bar update]; }
- (void)updateResultCount { [_bar update]; }
- (UIMenu *)simMenu {
  __weak UIFindInteraction *me = self;
  UIAction *(^item)(NSString *, BOOL, void (^)(UIFindInteraction *)) = ^(NSString *t, BOOL on, void (^what)(UIFindInteraction *)) {
    UIAction *a = [UIAction actionWithTitle:t image:nil identifier:nil handler:^(UIAction *x) { UIFindInteraction *s = me; if (s) { what(s); [s simSearch]; } }];
    a.state = on ? UIMenuElementStateOn : UIMenuElementStateOff;
    return a;
  };
  UITextSearchOptions *o = _simOptions;
  NSMutableArray<UIMenuElement *> *a = [@[ item(@"Match Case", !(o.stringCompareOptions & NSCaseInsensitiveSearch), ^(UIFindInteraction *s) { s.simOptions.stringCompareOptions ^= NSCaseInsensitiveSearch; }),
    item(@"Whole Words", o.wordMatchMethod == UITextSearchMatchMethodFullWord, ^(UIFindInteraction *s) { s.simOptions.wordMatchMethod = s.simOptions.wordMatchMethod == UITextSearchMatchMethodFullWord ? UITextSearchMatchMethodContains : UITextSearchMatchMethodFullWord; }) ] mutableCopy];
  if (_activeFindSession.supportsReplacement) {
    UIAction *r = [UIAction actionWithTitle:_bar.replacing ? @"Find" : @"Find and Replace" image:nil identifier:nil handler:^(UIAction *x) { UIFindInteraction *s = me; if (s) { s->_bar.replacing = !s->_bar.replacing; [s->_bar update]; } }];
    [a addObject:r];
  }
  return (_optionsMenuProvider ? _optionsMenuProvider(a) : nil) ?: [UIMenu menuWithTitle:@"" children:a];
}
@end

#pragma mark Text views
@interface SIMTextFind : NSObject <UIFindInteractionDelegate> { @public UIFindInteraction *interaction; NSMutableDictionary<NSValue *, NSArray<UIView *> *> *marks; }
@property(nonatomic, weak) UITextView *owner;
@end
@implementation SIMTextFind
- (UIFindSession *)findInteraction:(UIFindInteraction *)i sessionForView:(UIView *)v { return _owner ? [[UITextSearchingFindSession alloc] initWithSearchableObject:_owner] : nil; }
@end
@implementation UITextView (UIFindInteraction)
static char kFind;
- (SIMTextFind *)simFind { return objc_getAssociatedObject(self, &kFind); }
- (UIFindInteraction *)findInteraction { return self.simFind ? self.simFind->interaction : nil; }
- (BOOL)isFindInteractionEnabled { return self.simFind != nil; }
- (void)setFindInteractionEnabled:(BOOL)on {
  SIMTextFind *f = self.simFind;
  if (on == (f != nil)) return;
  if (on) {
    f = [SIMTextFind new];
    f.owner = self;
    f->interaction = [[UIFindInteraction alloc] initWithSessionDelegate:f];
    [self addInteraction:f->interaction];
  } else { [f->interaction dismissFindNavigator]; [self removeInteraction:f->interaction]; f = nil; }
  objc_setAssociatedObject(self, &kFind, f, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray<NSValue *> *)simFind:(NSString *)q options:(UITextSearchOptions *)o {
  NSMutableArray *a = [NSMutableArray new];
  NSString *t = self.textStorage.string;
  NSCharacterSet *letters = NSCharacterSet.alphanumericCharacterSet;
  NSUInteger n = t.length, at = 0;
  while (q.length && at < n) {
    NSRange r = [t rangeOfString:q options:o.stringCompareOptions & ~(NSBackwardsSearch | NSAnchoredSearch) range:NSMakeRange(at, n - at)];
    if (r.location == NSNotFound || !r.length) break;
    BOOL starts = !r.location || ![letters characterIsMember:[t characterAtIndex:r.location - 1]], ends = NSMaxRange(r) >= n || ![letters characterIsMember:[t characterAtIndex:NSMaxRange(r)]];
    if (o.wordMatchMethod == UITextSearchMatchMethodContains || (starts && (ends || o.wordMatchMethod == UITextSearchMatchMethodStartsWith))) [a addObject:[NSValue valueWithRange:r]];
    at = NSMaxRange(r);
  }
  return a;
}
- (NSComparisonResult)compareFoundRange:(UITextRange *)a toRange:(UITextRange *)b inDocument:(UITextSearchDocumentIdentifier)d { return [self comparePosition:a.start toPosition:b.start]; }
- (void)performTextSearchWithQueryString:(NSString *)q usingOptions:(UITextSearchOptions *)o resultAggregator:(id<UITextSearchAggregator>)to {
  for (NSValue *v in [self simFind:q options:o]) [to foundRange:SIMTextRange(v.rangeValue) forSearchString:q inDocument:nil];
  [to finishedSearching];
}
// Colours lie under the text.
- (void)decorateFoundTextRange:(UITextRange *)r inDocument:(UITextSearchDocumentIdentifier)d usingStyle:(UITextSearchFoundTextStyle)style {
  SIMTextFind *f = self.simFind;
  if (!f) { self.findInteractionEnabled = YES; f = self.simFind; }
  if (!f->marks) f->marks = [NSMutableDictionary new];
  NSValue *key = [NSValue valueWithRange:r.simRange];
  for (UIView *v in f->marks[key]) [v removeFromSuperview];
  f->marks[key] = nil;
  if (style == UITextSearchFoundTextStyleNormal) return;
  NSMutableArray *a = [NSMutableArray new];
  for (UITextSelectionRect *s in [self selectionRectsForRange:r]) {
    UIView *v = [[UIView alloc] initWithFrame:CGRectInset(s.rect, -1, 0)];
    v.userInteractionEnabled = NO;
    v.layer.cornerRadius = 3;
    v.backgroundColor = style == UITextSearchFoundTextStyleHighlighted ? UIColor.systemYellowColor : [UIColor.systemYellowColor colorWithAlphaComponent:0.35];
    [self insertSubview:v atIndex:0];
    [a addObject:v];
  }
  f->marks[key] = a;
}
- (void)clearAllDecoratedFoundText {
  SIMTextFind *f = self.simFind;
  if (!f) return;
  for (NSArray *a in f->marks.allValues) for (UIView *v in a) [v removeFromSuperview];
  [f->marks removeAllObjects];
}
- (BOOL)supportsTextReplacement { return self.editable; }
- (void)scrollRangeToVisible:(UITextRange *)r inDocument:(UITextSearchDocumentIdentifier)d { [self scrollRangeToVisible:r.simRange]; }
- (void)replaceFoundTextInRange:(UITextRange *)r withText:(NSString *)t inDocument:(UITextSearchDocumentIdentifier)d { [self replaceRange:r withText:t]; }
- (void)replaceAllOccurrencesOfQueryString:(NSString *)q usingOptions:(UITextSearchOptions *)o withText:(NSString *)t {
  for (NSValue *v in [self simFind:q options:o].reverseObjectEnumerator) [self replaceRange:SIMTextRange(v.rangeValue) withText:t];
}
@end
