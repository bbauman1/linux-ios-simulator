#import "UIKitPrivate.h"
#import "SIMTextItems.h"

NSNotificationName const UITextViewTextDidBeginEditingNotification = @"UITextViewTextDidBeginEditingNotification";
NSNotificationName const UITextViewTextDidChangeNotification = @"UITextViewTextDidChangeNotification";
NSNotificationName const UITextViewTextDidEndEditingNotification = @"UITextViewTextDidEndEditingNotification";

@interface _UITextCanvasView : UIView
@property(nonatomic, weak) UITextView *owner;
@end
@interface UITextView ()
- (void)simDrawText;
@end
@implementation _UITextCanvasView
- (BOOL)simRedrawsOnResize { return YES; }
- (void)drawRect:(CGRect)r { [_owner simDrawText]; }
@end

// Keeps the place of a placeholder in the text.
@interface SIMPlaceholderRoom : NSTextAttachment
@end
@implementation SIMPlaceholderRoom
@end
@interface UITextPlaceholder () { @package __weak UITextView *_text; NSTextAttachment *_room; }
@end
@interface UITextView (SIMPlaceholder)
- (NSRange)simRangeOfRoom:(NSTextAttachment *)room;
@end
@implementation UITextPlaceholder
- (NSArray *)rects {
  NSRange r = _text ? [_text simRangeOfRoom:_room] : NSMakeRange(NSNotFound, 0);
  return r.location == NSNotFound ? @[] : [_text selectionRectsForRange:SIMTextRange(r)];
}
@end
@implementation UITextView {
  NSTextStorage *_storage; NSTextContainer *_container;
  NSMutableDictionary *_typing;
  _UITextCanvasView *_canvas; UIView *_caret;
  NSRange _selection, _marked;
  BOOL _editing, _quiet;
  SIMTextSelection *_marks;
  SIMTextItems *_items;
  SIMTextUndo *_undo;
  NSMapTable<NSTextAttachment *, NSTextAttachmentViewProvider *> *_providers;  // of attachments that a view shows
  NSMutableDictionary<NSNumber *, NSArray *> *_rooms;                          // by index: the provider and the attachment that keeps its place
  CGFloat _upDownX, _layoutWidth;  // where up and down keep to; -1 when nothing is kept
}
- (BOOL)isWritingToolsActive { return NO; }
@synthesize markedTextStyle = _markedTextStyle, inputView = _inputView, inputAccessoryView = _inputAccessoryView;
@dynamic delegate;
+ (instancetype)textViewUsingTextLayoutManager:(BOOL)u { return [self new]; }
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f textContainer:nil]; }
- (instancetype)initWithCoder:(NSCoder *)c { return [super initWithCoder:c]; }
- (instancetype)initWithFrame:(CGRect)f textContainer:(NSTextContainer *)c {
  if ((self = [super initWithFrame:f])) {
    _quiet = YES;
    _container = c;
    if (!c.layoutManager) {
      NSLayoutManager *m = [NSLayoutManager new];
      m.simDrawsLists = YES;
      if (!c) _container = [[NSTextContainer alloc] initWithSize:CGSizeMake(f.size.width, CGFLOAT_MAX)];
      [m addTextContainer:_container];
      _storage = [NSTextStorage new];
      [_storage addLayoutManager:m];
    } else _storage = c.layoutManager.textStorage;
    _container.widthTracksTextView = YES;  // also one that the app made
    _container.simView = self;
    _layoutManager = _container.layoutManager;
    _typing = [@{NSFontAttributeName : [UIFont systemFontOfSize:12]} mutableCopy];
    _textAlignment = NSTextAlignmentNatural;
    _editable = _selectable = YES;
    _autocapitalizationType = UITextAutocapitalizationTypeSentences;
    _textContainerInset = UIEdgeInsetsMake(8, 0, 8, 0);
    _upDownX = -1;
    self.alwaysBounceVertical = YES;
    if (!self.backgroundColor) self.backgroundColor = UIColor.systemBackgroundColor;
    _canvas = [_UITextCanvasView new];
    _canvas.owner = self;
    _canvas.userInteractionEnabled = NO;
    [self addSubview:_canvas];
    _caret = [UIView new];
    _caret.userInteractionEnabled = NO;
    _caret.layer.cornerRadius = 1;
    _caret.hidden = YES;
    [self addSubview:_caret];
    _marks = [[SIMTextSelection alloc] initWithView:self];
    _items = [[SIMTextItems alloc] initWithView:self];
    _quiet = NO;
  }
  return self;
}
- (NSTextLayoutManager *)textLayoutManager { return nil; }
- (NSTextContainer *)textContainer { return _container; }
- (NSTextStorage *)textStorage { return _storage; }
- (void)simTextChanged {
  if (_quiet) return;
  _selection.location = MIN(_selection.location, _storage.length);
  _selection.length = MIN(_selection.length, _storage.length - _selection.location);
  [_canvas setNeedsDisplay];
  [self setNeedsLayout];
  if (!self.scrollEnabled) [self invalidateIntrinsicContentSize];
}

#pragma mark Text
- (NSString *)text { return [_storage.string copy]; }
- (void)setText:(NSString *)t {
  [_undo forget];
  [self simSetStorage:[[NSAttributedString alloc] initWithString:t ?: @"" attributes:_typing]];
}
- (NSAttributedString *)attributedText { return [[NSAttributedString alloc] initWithAttributedString:_storage]; }
- (void)setAttributedText:(NSAttributedString *)a {
  a = a ?: [NSAttributedString new];
  [_undo forget];
  if (a.length) { _typing = [[a attributesAtIndex:a.length - 1 effectiveRange:NULL] mutableCopy]; [_typing removeObjectForKey:NSAttachmentAttributeName]; [_typing removeObjectForKey:NSLinkAttributeName]; }
  if (!_typing[NSFontAttributeName]) _typing[NSFontAttributeName] = [UIFont systemFontOfSize:12];
  [self simSetStorage:a];
}
- (void)simSetStorage:(NSAttributedString *)a {
  [_storage replaceCharactersInRange:NSMakeRange(0, _storage.length) withAttributedString:a];
  _selection = NSMakeRange(a.length, 0);
  [self simTextChanged];
  [_items update];
}
- (void)simAttribute:(NSString *)k value:(id)v {
  if (v) _typing[k] = v; else [_typing removeObjectForKey:k];
  NSRange all = NSMakeRange(0, _storage.length);
  if (all.length) { if (v) [_storage addAttribute:k value:v range:all]; else [_storage removeAttribute:k range:all]; }
  [self simTextChanged];
}
- (UIFont *)font { return _storage.length ? [_storage attribute:NSFontAttributeName atIndex:0 effectiveRange:NULL] : _typing[NSFontAttributeName]; }
- (void)simTextSizeChanged { [super simTextSizeChanged]; if (_adjustsFontForContentSizeCategory && self.font.simForSize) self.font = [self.font simFontIn:self.traitCollection]; }
- (void)setFont:(UIFont *)f { [self simAttribute:NSFontAttributeName value:f ?: [UIFont systemFontOfSize:12]]; }
- (UIColor *)textColor { return (_storage.length ? [_storage attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL] : _typing[NSForegroundColorAttributeName]) ?: UIColor.labelColor; }
- (void)setTextColor:(UIColor *)c { [self simAttribute:NSForegroundColorAttributeName value:c]; }
- (void)setTextAlignment:(NSTextAlignment)a {
  _textAlignment = a;
  NSMutableParagraphStyle *p = [_typing[NSParagraphStyleAttributeName] ?: NSParagraphStyle.defaultParagraphStyle mutableCopy];
  p.alignment = a;
  _typing[NSParagraphStyleAttributeName] = [p copy];
  [_storage beginEditing];
  for (NSUInteger i = 0; i < _storage.length;) {
    NSRange r;
    NSParagraphStyle *old = [_storage attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:&r];
    p = [old ?: NSParagraphStyle.defaultParagraphStyle mutableCopy];
    p.alignment = a;
    [_storage addAttribute:NSParagraphStyleAttributeName value:[p copy] range:r];
    i = NSMaxRange(r);
  }
  [_storage endEditing];
  [self simTextChanged];
}
- (NSDictionary *)typingAttributes { return [_typing copy]; }
- (void)setTypingAttributes:(NSDictionary *)a { _typing = [a mutableCopy]; if (!_typing[NSFontAttributeName]) _typing[NSFontAttributeName] = [UIFont systemFontOfSize:12]; if (!_storage.length) [self simTextChanged]; }
- (NSDictionary *)linkTextAttributes { return _linkTextAttributes ?: @{NSForegroundColorAttributeName : self.tintColor}; }
- (void)simLooksChanged { [_layoutManager simStorageChanged]; }
- (CGFloat)simFirstBaseline { return _textContainerInset.top + self.font.ascender; }
- (CGFloat)simLastBaseline { return _textContainerInset.bottom - self.font.descender; }
- (void)setTextContainerInset:(UIEdgeInsets)i { _textContainerInset = i; [self simTextChanged]; }
- (void)setSecureTextEntry:(BOOL)s { _secureTextEntry = s; [self simLooksChanged]; }
- (void)tintColorDidChange { [super tintColorDidChange]; _caret.backgroundColor = SIMCaretColor(self); if (_layoutManager) [self simLooksChanged]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simLooksChanged]; }
- (void)setScrollEnabled:(BOOL)e { [super setScrollEnabled:e]; [self invalidateIntrinsicContentSize]; }
// Attachments that a view shows.
- (void)room:(NSMutableAttributedString *)s at:(NSUInteger)i {
  NSTextAttachment *a = [s attribute:NSAttachmentAttributeName atIndex:i effectiveRange:NULL];
  if (!a.usesTextAttachmentView || [s.string characterAtIndex:i] != NSAttachmentCharacter) return;
  if (!_providers) { _providers = [NSMapTable strongToStrongObjectsMapTable]; _rooms = [NSMutableDictionary new]; }
  NSTextAttachmentViewProvider *p = [_providers objectForKey:a];
  if (!p) {
    id<NSTextLocation> at = [[NSTextContentStorage new] locationFromLocation:nil withOffset:0];
    p = [a viewProviderForParentView:self location:at textContainer:_container];
    if (!p) return;
    [_providers setObject:p forKey:a];
  }
  NSTextAttachment *room = SIMRoomForView(p, [s attributesAtIndex:i effectiveRange:NULL], _container);
  [s addAttribute:NSAttachmentAttributeName value:room range:NSMakeRange(i, 1)];
  _rooms[@(i)] = @[ p, room, a ];
}
- (void)placeAttachmentViews {
  if (!_providers.count) return;
  NSMutableSet *used = [NSMutableSet new];
  for (NSNumber *i in _rooms) {
    NSTextAttachmentViewProvider *p = _rooms[i][0];
    CGRect r = [_layoutManager simAttachmentFrame:i.unsignedIntegerValue room:_rooms[i][1]];
    [used addObject:_rooms[i][2]];
    p.view.hidden = CGRectIsNull(r);
    if (CGRectIsNull(r)) continue;
    if (p.view.superview != self) [self insertSubview:p.view aboveSubview:_canvas];
    p.view.frame = CGRectOffset(r, _textContainerInset.left, _textContainerInset.top);
  }
  for (NSTextAttachment *a in _providers.keyEnumerator.allObjects) if (![used containsObject:a]) { [[_providers objectForKey:a].view removeFromSuperview]; [_providers removeObjectForKey:a]; }
}
// What is drawn: links in their colour, and the label colour wherever a run has none.
- (NSAttributedString *)simShown:(NSAttributedString *)s {
  [_rooms removeAllObjects];
  NSMutableAttributedString *a = [s mutableCopy];
  if (_secureTextEntry) [a replaceCharactersInRange:NSMakeRange(0, a.length) withString:[@"" stringByPaddingToLength:a.length withString:@"\u2022" startingAtIndex:0]];
  for (NSUInteger i = 0; i < a.length;) {
    NSRange r;
    NSDictionary *d = [a attributesAtIndex:i effectiveRange:&r];
    if (d[NSLinkAttributeName]) [a addAttributes:self.linkTextAttributes range:r];
    else if (!d[NSForegroundColorAttributeName]) [a addAttribute:NSForegroundColorAttributeName value:UIColor.labelColor range:r];
    if (!d[NSFontAttributeName]) [a addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:12] range:r];
    if (d[NSAttachmentAttributeName]) [self room:a at:r.location];
    i = NSMaxRange(r);
  }
  return a;
}

#pragma mark Layout
- (CGFloat)simTextHeight:(CGFloat)width used:(CGFloat *)used {
  if (_container.widthTracksTextView) _container.size = CGSizeMake(MAX(1, width - _textContainerInset.left - _textContainerInset.right), CGFLOAT_MAX);
  CGRect r = [_layoutManager usedRectForTextContainer:_container];
  if (used) *used = r.size.width;
  return r.size.height;
}
- (CGSize)simSizeFor:(CGFloat)width {
  CGFloat used, h;
  _quiet = YES;
  h = [self simTextHeight:width > 0 ? width : 1e7 used:&used];
  if (self.bounds.size.width > 0) [self simTextHeight:self.bounds.size.width used:NULL];
  _quiet = NO;
  UIEdgeInsets i = _textContainerInset;
  CGFloat w = SIMCeilToPixel(used + i.left + i.right);
  return CGSizeMake(width > 0 ? MIN(width, w) : w, SIMCeilToPixel(h + i.top + i.bottom));
}
- (CGSize)sizeThatFits:(CGSize)s { return [self simSizeFor:s.width < 1e6 ? s.width : 0]; }
- (CGSize)intrinsicContentSize { return self.scrollEnabled ? CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric) : [self simSizeFor:0]; }
- (CGSize)simLayoutIntrinsicSize {
  CGSize s = self.intrinsicContentSize;
  if (self.scrollEnabled || _layoutWidth <= 0 || _layoutWidth >= s.width) return s;
  return CGSizeMake(s.width, [self simSizeFor:_layoutWidth].height);
}
- (CGFloat)simGivenWidth { return _layoutWidth; }
- (BOOL)simSetLayoutWidth:(CGFloat)w {
  if (self.scrollEnabled || fabs(w - _layoutWidth) < 0.01) return NO;
  CGFloat before = self.simLayoutIntrinsicSize.height;
  _layoutWidth = w;
  return self.simLayoutIntrinsicSize.height != before;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize b = self.bounds.size;
  UIEdgeInsets i = _textContainerInset;
  CGSize was = _container.size;
  _quiet = YES;
  CGFloat h = [self simTextHeight:b.width used:NULL];
  _quiet = NO;
  if (!CGSizeEqualToSize(was, _container.size)) [_canvas setNeedsDisplay];
  CGSize content = CGSizeMake(b.width, SIMCeilToPixel(h + i.top + i.bottom));
  if (!CGSizeEqualToSize(content, self.contentSize)) self.contentSize = content;
  [UIView performWithoutAnimation:^{
    self->_canvas.frame = CGRectMake(i.left, i.top - 1, b.width - i.left - i.right, ceil(h) + 3);  // room for the selection around the first and last line
    self->_caret.hidden = !self->_editing || self->_selection.length;
    self->_caret.backgroundColor = SIMCaretColor(self);
    self->_caret.frame = [self caretRectForPosition:SIMPosition((NSInteger)self->_selection.location)];
  }];
  [self placeAttachmentViews];
  [_marks update];
}
- (NSArray *)selectedRanges { return @[ [NSValue valueWithRange:_selection] ]; }
- (void)setSelectedRanges:(NSArray<NSValue *> *)r { if (r.count) self.selectedRange = r[0].rangeValue; }
// Between words, the one that ends there or the next one.
- (NSRange)simWordRangeAt:(NSUInteger)i {
  NSString *s = _storage.string;
  const NSUInteger n = s.length;
  if (!n) return NSMakeRange(0, 0);
  NSCharacterSet *blank = NSCharacterSet.whitespaceAndNewlineCharacterSet;
  NSUInteger at = MIN(i, n - 1);
  if (i >= n || [blank characterIsMember:[s characterAtIndex:at]]) {
    NSUInteger k = MIN(i, n);
    while (k > 0 && [blank characterIsMember:[s characterAtIndex:k - 1]]) k--;
    if (k > 0) at = k - 1;
    else while (at < n - 1 && [blank characterIsMember:[s characterAtIndex:at]]) at++;
  }
  return [_layoutManager simWordAt:at];
}
// The newer forms of these are for several ranges, of which there is only ever one here.
- (BOOL)shouldChangeTextInRange:(UITextRange *)r replacementText:(NSString *)s {
  id<UITextViewDelegate> d = self.simDelegate;
  if (SIMSystemVersion() >= 26 && [d respondsToSelector:@selector(textView:shouldChangeTextInRanges:replacementText:)]) return [d textView:self shouldChangeTextInRanges:@[ [NSValue valueWithRange:r.simRange] ] replacementText:s];
  return ![d respondsToSelector:@selector(textView:shouldChangeTextInRange:replacementText:)] || [d textView:self shouldChangeTextInRange:r.simRange replacementText:s];
}
- (UIMenu *)editMenuForTextRange:(UITextRange *)r suggestedActions:(NSArray *)a { return nil; }
- (UIMenu *)simEditMenuFor:(NSRange)r suggested:(NSArray *)a {
  id<UITextViewDelegate> d = self.simDelegate;
  if (SIMSystemVersion() >= 26 && [d respondsToSelector:@selector(textView:editMenuForTextInRanges:suggestedActions:)]) return [d textView:self editMenuForTextInRanges:@[ [NSValue valueWithRange:r] ] suggestedActions:a];
  if ([d respondsToSelector:@selector(textView:editMenuForTextInRange:suggestedActions:)]) return [d textView:self editMenuForTextInRange:r suggestedActions:a];
  return [self editMenuForTextRange:SIMTextRange(r) suggestedActions:a];
}
- (void)willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { if ([self.simDelegate respondsToSelector:@selector(textView:willPresentEditMenuWithAnimator:)]) [self.simDelegate textView:self willPresentEditMenuWithAnimator:a]; }
- (void)willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)a { if ([self.simDelegate respondsToSelector:@selector(textView:willDismissEditMenuWithAnimator:)]) [self.simDelegate textView:self willDismissEditMenuWithAnimator:a]; }
- (NSAttributedString *)attributedTextInRange:(UITextRange *)r { return [_storage attributedSubstringFromRange:NSIntersectionRange(r.simRange, NSMakeRange(0, _storage.length))]; }
- (void)replaceRange:(UITextRange *)r withAttributedText:(NSAttributedString *)t { [self simReplace:NSIntersectionRange(r.simRange, NSMakeRange(0, _storage.length)) with:t.string looks:t]; }
- (void)insertAttributedText:(NSAttributedString *)t { [self simReplace:_selection with:t.string looks:t]; }
- (UITextPosition *)positionWithinRange:(UITextRange *)r atCharacterOffset:(NSInteger)o { return o >= 0 && (NSUInteger)o <= r.simRange.length ? SIMPosition((NSInteger)r.simRange.location + o) : nil; }
- (NSInteger)characterOffsetOfPosition:(UITextPosition *)p withinRange:(UITextRange *)r { return p->_at - (NSInteger)r.simRange.location; }
- (id)interactionState { return @{ @"selection" : NSStringFromRange(_selection), @"editing" : @(self.isFirstResponder) }; }
- (void)setInteractionState:(id)s {
  if (![s isKindOfClass:[NSDictionary class]] || !s[@"selection"]) return;
  if ([s[@"editing"] boolValue]) [self becomeFirstResponder];
  NSRange r = NSRangeFromString(s[@"selection"]);
  if (NSMaxRange(r) <= _storage.length) self.selectedTextRange = SIMTextRange(r);
}
- (void)simDrawText {
  CGContextTranslateCTM(UIGraphicsGetCurrentContext(), 0, 1);
  NSRange all = [_layoutManager glyphRangeForTextContainer:_container];
  if ((_editing || self.isFirstResponder) && _selection.length) {
    [SIMSelectionColor(self) setFill];
    CGFloat bottom = [_layoutManager usedRectForTextContainer:_container].size.height;
    [_layoutManager enumerateEnclosingRectsForGlyphRange:_selection withinSelectedGlyphRange:_selection inTextContainer:_container usingBlock:^(CGRect r, BOOL *stop) { r.origin.y -= 1; r.size.height += 1; if (CGRectGetMaxY(r) > bottom - 4) r.size.height = bottom + 1 - r.origin.y; CGContextFillRect(UIGraphicsGetCurrentContext(), r); }];
  }
  [_layoutManager drawBackgroundForGlyphRange:all atPoint:CGPointZero];
  [_layoutManager drawGlyphsForGlyphRange:all atPoint:CGPointZero];
}
- (void)scrollRangeToVisible:(NSRange)r {
  if (!self.scrollEnabled) return;
  [self layoutIfNeeded];
  CGRect a = [self caretRectForPosition:SIMPosition((NSInteger)MIN(r.location, _storage.length))], b = [self caretRectForPosition:SIMPosition((NSInteger)MIN(NSMaxRange(r), _storage.length))];
  CGRect all = CGRectUnion(a, b);
  all.origin.x = self.bounds.origin.x; all.size.width = 1;
  if (all.size.height > self.bounds.size.height) all = b;
  if (CGRectGetMinY(all) <= _textContainerInset.top) { all.size.height += all.origin.y; all.origin.y = 0; }
  if (CGRectGetMaxY(all) >= self.contentSize.height - _textContainerInset.bottom - 1) all.size.height = self.contentSize.height - all.origin.y;
  [self scrollRectToVisible:all animated:NO];
}

#pragma mark Editing
- (BOOL)canBecomeFirstResponder { return (_editable || _selectable) && self.window; }
- (BOOL)becomeFirstResponder {
  if (_editing) return YES;
  id<UITextViewDelegate> d = self.simDelegate;
  if (!self.window && (_editable || _selectable)) return [self simFocusInWindow];
  if (!self.canBecomeFirstResponder) return NO;
  if (!_editable) return [super becomeFirstResponder];
  if ([d respondsToSelector:@selector(textViewShouldBeginEditing:)] && ![d textViewShouldBeginEditing:self]) return NO;
  if (![super becomeFirstResponder]) return NO;
  _editing = YES;
  [self simTextChanged];
  if ([d respondsToSelector:@selector(textViewDidBeginEditing:)]) [d textViewDidBeginEditing:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidBeginEditingNotification object:self];
  return YES;
}
- (BOOL)resignFirstResponder {
  if (!_editing) { BOOL ok = [super resignFirstResponder]; if (_selection.length) [self simTextChanged]; return ok; }
  id<UITextViewDelegate> d = self.simDelegate;
  if ([d respondsToSelector:@selector(textViewShouldEndEditing:)] && ![d textViewShouldEndEditing:self] && self.window) return NO;
  if (![super resignFirstResponder]) return NO;
  _editing = NO;
  [self simTextChanged];
  if ([d respondsToSelector:@selector(textViewDidEndEditing:)]) [d textViewDidEndEditing:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidEndEditingNotification object:self];
  return YES;
}
- (void)setEditable:(BOOL)e { _editable = e; if (!e && _editing) [self resignFirstResponder]; [_items update]; }
- (BOOL)simHoldsItemAt:(CGPoint)p { return !_editable && [_items itemAt:p]; }
- (void)setSelectable:(BOOL)s { _selectable = s; [_items update]; }
- (void)willMoveToWindow:(UIWindow *)w { [super willMoveToWindow:w]; if (!w && _editing) [self resignFirstResponder]; }
- (BOOL)hasText { return _storage.length > 0; }
- (NSRange)selectedRange { return _selection; }
- (void)setSelectedRange:(NSRange)r {
  r.location = MIN(r.location, _storage.length);
  r.length = MIN(r.length, _storage.length - r.location);
  _upDownX = -1;
  if (NSEqualRanges(r, _selection)) return;
  _selection = r;
  [self simTextChanged];
  // New text looks like the text before it.
  if (_storage.length) { NSUInteger i = r.location ? r.location - 1 : 0; [self simTypeLike:i]; }
  if (_editing) [self scrollRangeToVisible:NSMakeRange(NSMaxRange(r), 0)];
  if ([self.simDelegate respondsToSelector:@selector(textViewDidChangeSelection:)]) [self.simDelegate textViewDidChangeSelection:self];
}
- (void)simTypeLike:(NSUInteger)i {
  NSMutableDictionary *d = [[_storage attributesAtIndex:i effectiveRange:NULL] mutableCopy];
  [d removeObjectForKey:NSAttachmentAttributeName]; [d removeObjectForKey:NSLinkAttributeName];
  if (!d[NSFontAttributeName]) d[NSFontAttributeName] = [UIFont systemFontOfSize:12];
  _typing = d;
}
- (SIMTextDrag *)simTextDrag { return _marks.drags; }
- (BOOL)simReplace:(NSRange)r with:(NSString *)s { return [self simReplace:r with:s looks:nil]; }
- (BOOL)simReplace:(NSRange)r with:(NSString *)s looks:(NSAttributedString *)looks {
  _marked = NSMakeRange(0, 0);
  id<UITextViewDelegate> d = self.simDelegate;
  if (![self shouldChangeTextInRange:SIMTextRange(r) replacementText:s]) return NO;
  if (_editing && self.simRTL && s.length && r.length == _storage.length && !SIMKeyboardIsNumeric(_keyboardType)) {
    // Typed with the English keyboard, the new text runs from left to right.
    NSMutableParagraphStyle *p = [_typing[NSParagraphStyleAttributeName] mutableCopy] ?: [NSMutableParagraphStyle new];
    if (p.baseWritingDirection == NSWritingDirectionNatural) { p.baseWritingDirection = NSWritingDirectionLeftToRight; _typing[NSParagraphStyleAttributeName] = p; }
  }
  if (!_undo) _undo = [[SIMTextUndo alloc] initWithText:(id)self];
  [_undo willReplace:r with:s];
  NSDictionary *typing = [_typing copy];
  [_storage replaceCharactersInRange:r withAttributedString:SIMStyled(s, typing, looks)];
  _selection = NSMakeRange(r.location + s.length, 0);
  _upDownX = -1;
  [self simTextChanged];
  [self scrollRangeToVisible:_selection];
  if ([d respondsToSelector:@selector(textViewDidChangeSelection:)]) [d textViewDidChangeSelection:self];
  if ([d respondsToSelector:@selector(textViewDidChange:)]) [d textViewDidChange:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidChangeNotification object:self];
  return YES;
}
// Placeholders come and go without the user, so undoing must not bring one back.
- (NSArray<NSValue *> *)simRooms {
  NSMutableArray *all = [NSMutableArray new];
  [_storage enumerateAttribute:NSAttachmentAttributeName inRange:NSMakeRange(0, _storage.length) options:0 usingBlock:^(id a, NSRange r, BOOL *stop) { if ([a isKindOfClass:[SIMPlaceholderRoom class]]) [all addObject:[NSValue valueWithRange:r]]; }];
  return all;
}
- (NSAttributedString *)simUndoText {
  NSArray<NSValue *> *rooms = self.simRooms;
  if (!rooms.count) return _storage;
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithAttributedString:_storage];
  for (NSValue *v in rooms.reverseObjectEnumerator) [s deleteCharactersInRange:v.rangeValue];
  return s;
}
- (NSRange)simUndoSelection {
  NSUInteger from = _selection.location, to = NSMaxRange(_selection), a = from, b = to;
  for (NSValue *v in self.simRooms) { if (v.rangeValue.location < from) a--; if (v.rangeValue.location < to) b--; }
  return NSMakeRange(a, b - a);
}
- (void)simSetUndoText:(NSAttributedString *)t selection:(NSRange)s {
  [_storage setAttributedString:t];
  _marked = NSMakeRange(0, 0);
  _selection = s;
  _upDownX = -1;
  [self simTextChanged];
  [self scrollRangeToVisible:s];
  id<UITextViewDelegate> d = self.simDelegate;
  if ([d respondsToSelector:@selector(textViewDidChangeSelection:)]) [d textViewDidChangeSelection:self];
  if ([d respondsToSelector:@selector(textViewDidChange:)]) [d textViewDidChange:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidChangeNotification object:self];
}
- (void)insertText:(NSString *)t { if (_marked.length) { _selection = _marked; _marked = NSMakeRange(0, 0); } [self simReplace:_selection with:t]; }
- (void)simType:(NSString *)t { if (_editing) [self insertText:SIMCapitalizeTyped(t, [_storage.string substringToIndex:_selection.location], _autocapitalizationType)]; }
- (UITextRange *)markedTextRange { return _marked.length ? SIMTextRange(_marked) : nil; }
- (NSDictionary *)textStylingAtPosition:(UITextPosition *)p inDirection:(UITextStorageDirection)d { return SIMStyling(_storage, _typing, p, d); }
- (UIView *)textInputView { return self; }
- (void)setMarkedText:(NSString *)t selectedRange:(NSRange)r { [self simMark:t looks:nil selectedRange:r]; }
- (void)setAttributedMarkedText:(NSAttributedString *)t selectedRange:(NSRange)r { [self simMark:t.string looks:t selectedRange:r]; }
- (void)simMark:(NSString *)t looks:(NSAttributedString *)looks selectedRange:(NSRange)r {
  NSRange old = _marked.length ? _marked : _selection;
  _marked = NSMakeRange(0, 0);
  if (![self simReplace:old with:t ?: @"" looks:looks]) return;
  _marked = NSMakeRange(old.location, t.length);
  self.selectedRange = NSMakeRange(old.location + MIN(r.location, t.length), MIN(r.length, t.length - MIN(r.location, t.length)));
}
- (void)unmarkText { _marked = NSMakeRange(0, 0); }
- (BOOL)simWantsKeyboard { return _editing; }
- (NSString *)simBeforeCaret { NSUInteger at = _selection.location, n = MIN(at, 60u); return [_storage.string substringWithRange:NSMakeRange(at - n, n)]; }
- (void)deleteBackward {
  NSRange r = _selection;
  if (!r.length) { if (!r.location) return; r = [_storage.string rangeOfComposedCharacterSequenceAtIndex:r.location - 1]; }
  [self simReplace:r with:@""];
}
- (void)simKey:(NSString *)k {
  NSString *s = _storage.string;
  NSUInteger a = _selection.location, b = NSMaxRange(_selection), n = s.length;
  if ([k isEqualToString:@"copy"]) { [self copy:nil]; return; }
  if ([k isEqualToString:@"selectAll"]) { [self selectAll:nil]; return; }
  if (!_editing) return;
  if ([k isEqualToString:@"return"]) [self insertText:@"\n"];
  else if ([k isEqualToString:@"delete"] || [k isEqualToString:@"backspace"]) [self deleteBackward];
  else if ([k isEqualToString:@"cut"]) [self cut:nil];
  else if ([k isEqualToString:@"paste"]) [self paste:nil];
  else if ([k isEqualToString:@"left"]) self.selectedRange = NSMakeRange(_selection.length || !a ? a : [s rangeOfComposedCharacterSequenceAtIndex:a - 1].location, 0);
  else if ([k isEqualToString:@"right"]) self.selectedRange = NSMakeRange(_selection.length || b >= n ? b : NSMaxRange([s rangeOfComposedCharacterSequenceAtIndex:b]), 0);
  else if ([k isEqualToString:@"home"]) self.selectedRange = NSMakeRange(0, 0);
  else if ([k isEqualToString:@"end"]) self.selectedRange = NSMakeRange(n, 0);
  else if ([k isEqualToString:@"up"] || [k isEqualToString:@"down"]) {
    BOOL up = [k isEqualToString:@"up"];
    CGRect c = [self caretRectForPosition:SIMPosition((NSInteger)(up ? a : b))];
    CGFloat x = _upDownX >= 0 ? _upDownX : c.origin.x, y = up ? c.origin.y - 2 : CGRectGetMaxY(c) + 2, top = _textContainerInset.top;
    BOOL out = up ? y < top : y > top + [_layoutManager usedRectForTextContainer:_container].size.height;
    self.selectedRange = NSMakeRange(out ? (up ? 0 : n) : (NSUInteger)((UITextPosition *)[self closestPositionToPoint:CGPointMake(x, y)])->_at, 0);
    _upDownX = x;
  }
}
// On Apple, a tap in the text is a gesture of the text view's own. It wins over one of the views around it, unless the app lets both happen.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  if (!_editable || g.view == self || ![self isDescendantOfView:g.view] || ![g isKindOfClass:[UITapGestureRecognizer class]]) return [super gestureRecognizerShouldBegin:g];
  return [self simTapsAlongWith:g];
}
/// Whether the app lets its tap and the one that places the cursor happen together. Then its tap doesn't take the touch away either.
- (BOOL)simTapsAlongWith:(UIGestureRecognizer *)g {
  id<UIGestureRecognizerDelegate> d = g.delegate;
  return _editable && [g isKindOfClass:[UITapGestureRecognizer class]] && [d respondsToSelector:@selector(gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:)] &&
         [d gestureRecognizer:g shouldRecognizeSimultaneouslyWithGestureRecognizer:self.panGestureRecognizer];
}
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e {
  UITouch *t = ts.anyObject;
  [super touchesEnded:ts withEvent:e];
  CGPoint p = [t locationInView:self];
  if (![self pointInside:p withEvent:e]) return;
  if (!_editable && t.tapCount == 1 && [_items tap:p]) return;
  if (!_editable && (!_selectable || t.tapCount < 2)) { if (_selection.length) self.selectedRange = NSMakeRange(_selection.location, 0); return; }
  BOOL was = self.isFirstResponder;
  NSRange before = _selection;
  if (![self becomeFirstResponder]) return;
  if (!_storage.length) { [_marks tapped:was]; return; }
  NSInteger at = [self closestPositionToPoint:p]->_at;
  if (t.tapCount >= 3) self.selectedRange = [_storage.string paragraphRangeForRange:NSMakeRange((NSUInteger)at, 0)];
  else if (t.tapCount == 2) self.selectedRange = [self simWordRangeAt:(NSUInteger)at];
  else self.selectedRange = NSMakeRange((NSUInteger)at, 0);
  if (t.tapCount > 1 && _selection.length) [_marks showMenu]; else [_marks tapped:was && NSEqualRanges(before, _selection)];
}
#pragma mark Positions
- (UITextRange *)selectedTextRange { return SIMTextRange(_selection); }
- (void)setSelectedTextRange:(UITextRange *)r { if (r) self.selectedRange = r.simRange; }
- (UITextPosition *)beginningOfDocument { return SIMPosition(0); }
- (UITextPosition *)endOfDocument { return SIMPosition((NSInteger)_storage.length); }
- (UITextPosition *)positionFromPosition:(UITextPosition *)p offset:(NSInteger)o { NSInteger i = p->_at + o; return i < 0 || i > (NSInteger)_storage.length ? nil : SIMPosition(i); }
- (UITextRange *)textRangeFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return SIMTextRange(NSMakeRange((NSUInteger)MIN(a->_at, b->_at), (NSUInteger)labs(a->_at - b->_at))); }
- (NSInteger)offsetFromPosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return b->_at - a->_at; }
- (NSComparisonResult)comparePosition:(UITextPosition *)a toPosition:(UITextPosition *)b { return a->_at < b->_at ? NSOrderedAscending : a->_at > b->_at ? NSOrderedDescending : NSOrderedSame; }
#include "SIMTextPositions.inc"
- (NSString *)textInRange:(UITextRange *)r { return NSMaxRange(r.simRange) <= _storage.length ? [_storage.string substringWithRange:r.simRange] : nil; }
- (id)insertDictationResultPlaceholder {
  if (_selection.length) [self simReplace:_selection with:@""];
  return [NSObject new];
}
- (void)removeDictationResultPlaceholder:(id)placeholder willInsertResult:(BOOL)will {}
- (void)replaceRange:(UITextRange *)r withText:(NSString *)t { [self simReplace:r.simRange with:t]; }
- (CGRect)caretRectForPosition:(UITextPosition *)p {
  CGFloat pad = _container.lineFragmentPadding, k = UIScreen.mainScreen.scale, h = [_typing[NSFontAttributeName] lineHeight] + [(UIFont *)_typing[NSFontAttributeName] simLineGap];
  CGFloat x = _textContainerInset.left + pad, y = _textContainerInset.top - 1;  // measured on iOS 18.0: a point above the line, and two thirds below
  if (!_storage.length) {
    const CGRect line = _layoutManager.extraLineFragmentRect;  // a container can move its lines, and make them shorter
    CGFloat room = (line.size.width > 2 * pad ? line.size.width : self.bounds.size.width - _textContainerInset.left - _textContainerInset.right) - 2 * pad;
    x += line.origin.x;
    if (_textAlignment == NSTextAlignmentCenter) x += room / 2; else if (_textAlignment == NSTextAlignmentRight) x += room - 2;
    return CGRectMake(x, y, 2, h + 5.0 / 3);
  }
  CGRect c = [_layoutManager simCaretAt:(NSUInteger)p->_at];
  return CGRectMake(round((_textContainerInset.left + c.origin.x) * k) / k, y + c.origin.y, 2, (c.size.height > 0 ? c.size.height + [(UIFont *)[_storage attribute:NSFontAttributeName atIndex:MIN((NSUInteger)p->_at, _storage.length - 1) effectiveRange:NULL] simLineGap] : h) + 5.0 / 3);
}
- (CGRect)firstRectForRange:(UITextRange *)r {
  __block CGRect first = CGRectNull;
  [_layoutManager enumerateEnclosingRectsForGlyphRange:r.simRange withinSelectedGlyphRange:r.simRange inTextContainer:_container usingBlock:^(CGRect b, BOOL *stop) { first = b; *stop = YES; }];
  return CGRectIsNull(first) ? [self caretRectForPosition:r.start] : CGRectOffset(first, _textContainerInset.left, _textContainerInset.top);
}
- (NSArray *)selectionRectsForRange:(UITextRange *)r {
  NSMutableArray *a = [NSMutableArray new];
  if (!r.empty) [_layoutManager enumerateEnclosingRectsForGlyphRange:r.simRange withinSelectedGlyphRange:r.simRange inTextContainer:_container usingBlock:^(CGRect b, BOOL *stop) { [a addObject:[NSValue valueWithCGRect:CGRectOffset(b, self->_textContainerInset.left, self->_textContainerInset.top)]]; }];
  return SIMSelectionRects(a);
}
// An empty attachment as large as asked for, which goes again without the delegate hearing of it.
- (UITextPlaceholder *)insertTextPlaceholderWithSize:(CGSize)size {
  UITextPlaceholder *p = [UITextPlaceholder new];
  p->_text = self;
  p->_room = [SIMPlaceholderRoom new];
  p->_room.image = [UIImage new];
  p->_room.bounds = (CGRect){CGPointZero, size};
  NSMutableAttributedString *s = [[NSAttributedString attributedStringWithAttachment:p->_room] mutableCopy];
  [s addAttributes:_typing ?: @{} range:NSMakeRange(0, 1)];
  [_storage replaceCharactersInRange:_selection withAttributedString:s];
  _selection = NSMakeRange(_selection.location + 1, 0);
  _marked = NSMakeRange(0, 0);
  [self simTextChanged];
  return p;
}
- (NSRange)simRangeOfRoom:(NSTextAttachment *)room {
  __block NSRange at = NSMakeRange(NSNotFound, 0);
  [_storage enumerateAttribute:NSAttachmentAttributeName inRange:NSMakeRange(0, _storage.length) options:0 usingBlock:^(id a, NSRange r, BOOL *stop) { if (a == room) { at = r; *stop = YES; } }];
  return at;
}
- (void)removeTextPlaceholder:(UITextPlaceholder *)p {
  NSRange r = [self simRangeOfRoom:p->_room];
  if (r.location == NSNotFound) return;
  [_storage replaceCharactersInRange:r withString:@""];
  if (_selection.location > r.location) _selection.location -= r.length;
  else _selection.length -= MIN(_selection.length, NSIntersectionRange(_selection, r).length);
  [self simTextChanged];
}
- (UITextPosition *)closestPositionToPoint:(CGPoint)p {
  if (!_storage.length) return SIMPosition(0);
  return SIMPosition((NSInteger)[_layoutManager simIndexAt:CGPointMake(p.x - _textContainerInset.left, p.y - _textContainerInset.top) in:_container]);
}
- (void)copy:(id)s { if (_selection.length && !_secureTextEntry) UIPasteboard.generalPasteboard.string = [_storage.string substringWithRange:_selection]; }
- (void)cut:(id)s { if (_selection.length && _editing && !_secureTextEntry) { [self copy:s]; [self deleteBackward]; } }
- (void)paste:(id)s { NSString *t = UIPasteboard.generalPasteboard.string; if (t.length && _editing) [self insertText:t]; }
- (void)selectAll:(id)s { self.selectedRange = NSMakeRange(0, _storage.length); if ([s isKindOfClass:[UICommand class]]) [_marks showMenu]; }
- (void)select:(id)s { self.selectedRange = [self simWordRangeAt:_selection.location]; if ([s isKindOfClass:[UICommand class]]) [_marks showMenu]; }
#pragma mark Styles
// Each part of the selection keeps the rest of its look. With nothing selected, it is for what is typed next.
- (void)simStyle:(NSString *)name with:(void (^)(NSMutableDictionary *))change {
  if (!_selection.length) { change(_typing); return; }
  if (!_undo) _undo = [[SIMTextUndo alloc] initWithText:(id)self];
  _undo.used = YES;
  [_undo keep:name];
  NSRange all = _selection;
  [_storage beginEditing];
  [_storage enumerateAttributesInRange:all options:0 usingBlock:^(NSDictionary *a, NSRange r, BOOL *stop) {
    NSMutableDictionary *b = [a mutableCopy];
    change(b);
    [self->_storage setAttributes:b range:r];
  }];
  [_storage endEditing];
  _selection = all;
  if ([(id)self.simDelegate respondsToSelector:@selector(textViewDidChange:)]) [(id)self.simDelegate textViewDidChange:self];
  [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidChangeNotification object:self];
}
- (NSDictionary *)simStyleNow { return _selection.length ? [_storage attributesAtIndex:_selection.location effectiveRange:NULL] : _typing; }
- (void)simToggle:(UIFontDescriptorSymbolicTraits)t name:(NSString *)name {
  BOOL on = !(((UIFont *)self.simStyleNow[NSFontAttributeName]).fontDescriptor.symbolicTraits & t);
  [self simStyle:name with:^(NSMutableDictionary *a) {
    UIFont *f = a[NSFontAttributeName] ?: [UIFont systemFontOfSize:12];
    UIFontDescriptorSymbolicTraits now = f.fontDescriptor.symbolicTraits;
    UIFontDescriptor *d = [f.fontDescriptor fontDescriptorWithSymbolicTraits:on ? now | t : now & ~t];
    if (d) a[NSFontAttributeName] = [UIFont fontWithDescriptor:d size:f.pointSize];
  }];
}
- (void)toggleBoldface:(id)s { [self simToggle:UIFontDescriptorTraitBold name:@"Bold"]; }
- (void)toggleItalics:(id)s { [self simToggle:UIFontDescriptorTraitItalic name:@"Italic"]; }
- (void)toggleUnderline:(id)s {
  BOOL on = ![self.simStyleNow[NSUnderlineStyleAttributeName] integerValue];
  [self simStyle:@"Underline" with:^(NSMutableDictionary *a) { if (on) a[NSUnderlineStyleAttributeName] = @(NSUnderlineStyleSingle); else [a removeObjectForKey:NSUnderlineStyleAttributeName]; }];
}
- (BOOL)canPerformAction:(SEL)a withSender:(id)s {
  if (sel_isEqual(a, @selector(toggleBoldface:)) || sel_isEqual(a, @selector(toggleItalics:)) || sel_isEqual(a, @selector(toggleUnderline:))) return _editing && self.allowsEditingTextAttributes;
  if (sel_isEqual(a, @selector(copy:))) return _selection.length > 0 && !_secureTextEntry;
  if (sel_isEqual(a, @selector(cut:))) return _editing && _selection.length > 0 && !_secureTextEntry;
  if (sel_isEqual(a, @selector(paste:))) return _editing && UIPasteboard.generalPasteboard.hasStrings;
  if (sel_isEqual(a, @selector(select:))) return _selectable && _storage.length && !_selection.length;
  if (sel_isEqual(a, @selector(selectAll:))) return _selectable && _storage.length > _selection.length;
  return [super canPerformAction:a withSender:s];
}

- (NSString *)simAccessibilityRole { return @"textView"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: _secureTextEntry ? [self simShown:_storage].string : self.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
- (void)dealloc {}  // its own, for apps that swap it
@end
