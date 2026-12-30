#import <UIKit/UIKit.h>
#import "UIKitPrivate.h"

@interface _UITextHighlightView : UIView
@property(nonatomic, copy) NSArray<UITextSelectionRect *> *rects;
@end
@implementation _UITextHighlightView
- (void)setRects:(NSArray *)r {
  _rects = [r copy];
  for (UIView *v in self.subviews) [v removeFromSuperview];
  for (UITextSelectionRect *s in r) {
    UIView *v = [[UIView alloc] initWithFrame:s.rect];
    v.backgroundColor = SIMSelectionColor(self);
    v.userInteractionEnabled = NO;
    [self addSubview:v];
  }
}
@end
@implementation UITextSelectionDisplayInteraction { __weak UIView *_view; BOOL _waiting; }
- (instancetype)initWithTextInput:(UIView<UITextInput> *)t delegate:(id<UITextSelectionDisplayInteractionDelegate>)d {
  if ((self = [super init])) {
    _textInput = t; _delegate = d;
    _cursorView = [UIView new];
    _cursorView.layer.cornerRadius = 1;
    _cursorView.userInteractionEnabled = NO;
    _highlightView = [_UITextHighlightView new];
    _highlightView.userInteractionEnabled = NO;
    _UITextHandle *a = [_UITextHandle new], *b = [_UITextHandle new];
    a.start = YES;
    _handleViews = @[ a, b ];
  }
  return self;
}
- (void)dealloc { for (UIView *h in _handleViews) [h removeFromSuperview]; }
- (void)setHandleViews:(NSArray *)v { for (UIView *h in _handleViews) [h removeFromSuperview]; _handleViews = [v copy]; [self setNeedsSelectionUpdate]; }
// Also when nothing but the text's place on the screen changed.
- (void)simPlaceHandles {
  UIView *v = _view;
  UIView<UITextInput> *t = _textInput;
  UITextRange *r = t.selectedTextRange;
  BOOL on = v.window && t && r && !r.empty && _activated;
  for (NSUInteger i = 0; i < _handleViews.count; i++) {
    UIView<UITextSelectionHandleView> *h = _handleViews[i];
    if (!on || i > 1) { [h removeFromSuperview]; continue; }
    CGRect c = [t caretRectForPosition:i ? r.end : r.start];
    [UIView performWithoutAnimation:^{
      if ([h isKindOfClass:[_UITextHandle class]]) {
        if (h.superview != v.window) [v.window addSubview:h];
        UIView *clip = v;  // the text may be in a scroll view that moved it away
        while (clip && !clip.clipsToBounds) clip = clip.superview;
        h.hidden = clip && !CGRectContainsPoint(CGRectInset(clip.bounds, -4, -4), [t convertPoint:CGPointMake(c.origin.x, CGRectGetMidY(c)) toView:clip]);
        CGRect at = [t convertRect:c toView:nil];
        at.size.width = 2;
        [(_UITextHandle *)h simShow:at color:v.tintColor];
      } else {
        if (h.superview != v) [v addSubview:h];
        h.frame = [h preferredFrameForRect:t == v ? c : [t convertRect:c toView:v]];
      }
    }];
  }
}
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v { if (!v) { for (UIView *h in _handleViews) [h removeFromSuperview]; [_cursorView removeFromSuperview]; [_highlightView removeFromSuperview]; } }
- (void)didMoveToView:(UIView *)v { _view = v; [self setNeedsSelectionUpdate]; }
- (void)setCursorView:(UIView *)v { [_cursorView removeFromSuperview]; _cursorView = v; [self setNeedsSelectionUpdate]; }
- (void)setHighlightView:(UIView *)v { [_highlightView removeFromSuperview]; _highlightView = v; [self setNeedsSelectionUpdate]; }
- (void)setActivated:(BOOL)a { if (a != _activated) { _activated = a; [self setNeedsSelectionUpdate]; } }
- (void)setNeedsSelectionUpdate {
  if (_waiting) return;
  _waiting = YES;
  dispatch_async(dispatch_get_main_queue(), ^{ if (self->_waiting) [self layoutManagedSubviews]; });
}
- (void)layoutManagedSubviews {
  _waiting = NO;
  UIView *v = _view;
  UIView<UITextInput> *t = _textInput;
  UITextRange *r = t.selectedTextRange;
  BOOL on = v && t && r && _activated;
  [self simPlaceHandles];
  [UIView performWithoutAnimation:^{
    if (!on || !r.empty) [self->_cursorView removeFromSuperview];
    else {
      if (self->_cursorView.superview != v) [v addSubview:self->_cursorView];
      if (!self->_cursorView.backgroundColor) self->_cursorView.backgroundColor = v.tintColor;
      CGRect c = [t caretRectForPosition:r.start];
      if (c.size.width <= 0) c.size.width = 2;
      self->_cursorView.frame = t == v ? c : [t convertRect:c toView:v];
    }
    if (!on || r.empty) { [self->_highlightView removeFromSuperview]; return; }
    UIView *below = [self->_delegate respondsToSelector:@selector(selectionContainerViewBelowTextForSelectionDisplayInteraction:)] ? [self->_delegate selectionContainerViewBelowTextForSelectionDisplayInteraction:self] : nil;
    UIView *in = below ?: v;
    if (self->_highlightView.superview != in) { if (below) [in addSubview:self->_highlightView]; else [in insertSubview:self->_highlightView atIndex:0]; }
    self->_highlightView.frame = [t convertRect:t.bounds toView:in];
    self->_highlightView.bounds = t.bounds;
    if ([self->_highlightView isKindOfClass:[_UITextHighlightView class]]) ((_UITextHighlightView *)self->_highlightView).rects = [t selectionRectsForRange:r];
  }];
}
@end

@interface UITextSelectionDisplayInteraction (SIMHandles)
- (void)simPlaceHandles;
@end
@interface UITextInteraction ()
- (BOOL)simFrame;
@end
// The frame clock keeps its clients, so this stands between.
@interface _UITextInteractionTick : NSObject <SIMFrameClient>
@property(nonatomic, weak) UITextInteraction *owner;
@end
@implementation _UITextInteractionTick
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)t { return [_owner simFrame]; }
@end
@implementation UITextInteraction { __weak UIView *_view; NSArray<UIGestureRecognizer *> *_gestures; UITextSelectionDisplayInteraction *_display; BOOL _framing; UITextRange *_seen; BOOL _was; __weak SIMEditMenu *_menu; UITextPosition *_other; CGPoint _grip; }
+ (instancetype)textInteractionForMode:(UITextInteractionMode)m {
  UITextInteraction *i = [self new];
  i->_textInteractionMode = m;
  return i;
}
- (UIView *)view { return _view; }
- (NSArray *)gesturesForFailureRequirements { return _gestures ?: @[]; }
- (void)willMoveToView:(UIView *)v {
  for (UIGestureRecognizer *g in _gestures) [_view removeGestureRecognizer:g];
  _gestures = nil;
  if (_display) [_view removeInteraction:_display];
  _display = nil;
}
- (void)didMoveToView:(UIView *)v {
  _view = v;
  if (!v) return;
  NSMutableArray *a = [NSMutableArray new];
  for (NSUInteger n = 1; n <= 3; n++) {
    UITapGestureRecognizer *t = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(simTapped:)];
    t.numberOfTapsRequired = n;
    [a addObject:t];
  }
  [a addObject:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simHeld:)]];
  _gestures = a;
  for (UIGestureRecognizer *g in a) { g.delegate = (id)self; [v addGestureRecognizer:g]; }
  [self simDisplay];
}
- (void)setTextInput:(UIResponder<UITextInput> *)t { _textInput = t; [self simDisplay]; }
- (void)simDisplay {
  UIView *v = _view, *t = (UIView *)_textInput;
  if (_display) [v removeInteraction:_display];
  _display = nil;
  if (!v || ![t isKindOfClass:[UIView class]]) return;
  // An input that shows its selection by itself keeps doing so.
  for (id i in v.interactions) if ([i isKindOfClass:[UITextSelectionDisplayInteraction class]]) return;
  _display = [[UITextSelectionDisplayInteraction alloc] initWithTextInput:(UIView<UITextInput> *)t delegate:nil];
  __weak UITextInteraction *me = self;
  for (_UITextHandle *h in _display.handleViews) h.moved = ^(_UITextHandle *one, UITouch *t) { [me simDrag:one by:t]; };
  [v addInteraction:_display];
  [self simWatch];
}
- (void)simDrag:(_UITextHandle *)h by:(UITouch *)g {
  UIView<UITextInput> *t = (UIView<UITextInput> *)_textInput;
  UITextRange *r = t.selectedTextRange;
  CGPoint p = [g locationInView:t];
  if (g.phase == UITouchPhaseBegan) {
    CGRect c = [t caretRectForPosition:h.start ? r.start : r.end];
    _other = h.start ? r.end : r.start;
    _grip = CGPointMake(c.origin.x - p.x, CGRectGetMidY(c) - p.y);
    [_menu close];
    [self simBegin];
  }
  if (g.phase == UITouchPhaseMoved && _other) {
    UITextPosition *at = [t closestPositionToPoint:CGPointMake(p.x + _grip.x, p.y + _grip.y)];
    // One character always stays selected, and the ends don't cross.
    NSComparisonResult o = at ? [t comparePosition:at toPosition:_other] : NSOrderedSame;
    if (o != (h.start ? NSOrderedAscending : NSOrderedDescending)) at = [t positionFromPosition:_other offset:h.start ? -1 : 1];
    if (at) t.selectedTextRange = h.start ? [t textRangeFromPosition:at toPosition:_other] : [t textRangeFromPosition:_other toPosition:at];
    [_display layoutManagedSubviews];
  }
  if (g.phase == UITouchPhaseEnded || g.phase == UITouchPhaseCancelled) { _other = nil; if (g.phase == UITouchPhaseEnded) [self simShowMenu]; [self simEnd]; }
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)a shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)b { return [_gestures containsObject:b] && [a isKindOfClass:[UITapGestureRecognizer class]] && [b isKindOfClass:[UITapGestureRecognizer class]]; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  if (!_textInput) return NO;
  id<UITextInteractionDelegate> d = _delegate;
  return ![d respondsToSelector:@selector(interactionShouldBegin:atPoint:)] || [d interactionShouldBegin:self atPoint:[g locationInView:_view]];
}
- (void)simBegin { if ([_delegate respondsToSelector:@selector(interactionWillBegin:)]) [_delegate interactionWillBegin:self]; }
- (void)simEnd { [_display layoutManagedSubviews]; [self simWatch]; if ([_delegate respondsToSelector:@selector(interactionDidEnd:)]) [_delegate interactionDidEnd:self]; }
- (UITextPosition *)simPositionOf:(UIGestureRecognizer *)g { UIView *t = (UIView *)_textInput; return [_textInput closestPositionToPoint:[g locationInView:[t isKindOfClass:[UIView class]] ? t : _view]]; }
- (void)simTapped:(UITapGestureRecognizer *)g {
  UIResponder<UITextInput> *t = _textInput;
  if (g.state != UIGestureRecognizerStateEnded) return;
  if (g.numberOfTapsRequired == 1 && _textInteractionMode == UITextInteractionModeNonEditable) { if (t.selectedTextRange && !t.selectedTextRange.empty) t.selectedTextRange = nil; [_display layoutManagedSubviews]; return; }
  [self simBegin];
  if (!t.isFirstResponder) [t becomeFirstResponder];
  UITextPosition *p = [self simPositionOf:g];
  UITextRange *was = t.selectedTextRange;
  if (p && g.numberOfTapsRequired == 1) {
    BOOL same = was.empty && [t comparePosition:was.start toPosition:p] == NSOrderedSame && _was;
    t.selectedTextRange = [t textRangeFromPosition:p toPosition:p];
    if (same) [self simShowMenu];
  } else if (p) {
    UITextGranularity k = g.numberOfTapsRequired == 2 ? UITextGranularityWord : UITextGranularityParagraph;
    UITextRange *r = [t.tokenizer rangeEnclosingPosition:p withGranularity:k inDirection:UITextStorageDirectionForward] ?: [t.tokenizer rangeEnclosingPosition:p withGranularity:k inDirection:UITextStorageDirectionBackward];
    if (r) { t.selectedTextRange = r; [self simShowMenu]; }
  }
  _was = YES;
  [self simEnd];
}
- (void)simHeld:(UILongPressGestureRecognizer *)g {
  UIResponder<UITextInput> *t = _textInput;
  if (g.state == UIGestureRecognizerStateBegan) { [self simBegin]; if (!t.isFirstResponder) [t becomeFirstResponder]; }
  UITextPosition *p = [self simPositionOf:g];
  if (p && (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged)) {
    if (_textInteractionMode == UITextInteractionModeEditable) t.selectedTextRange = [t textRangeFromPosition:p toPosition:p];
    else if (g.state == UIGestureRecognizerStateBegan) { UITextRange *r = [t.tokenizer rangeEnclosingPosition:p withGranularity:UITextGranularityWord inDirection:UITextStorageDirectionForward]; if (r) t.selectedTextRange = r; }
    [_display layoutManagedSubviews];
  }
  if (g.state == UIGestureRecognizerStateEnded) { [self simShowMenu]; [self simEnd]; }
}
- (void)simShowMenu {
  UIView<UITextInput> *t = (UIView<UITextInput> *)_textInput;
  UITextRange *r = t.selectedTextRange;
  if (!r || ![t isKindOfClass:[UIView class]] || !t.window) return;
  _seen = r;
  CGRect at = r.empty ? [t caretRectForPosition:r.start] : [t firstRectForRange:r];
  _menu = [SIMEditMenu showElements:[SIMEditMenu standardActionsFor:t] at:[t convertRect:at toView:nil] in:t arrow:UIEditMenuArrowDirectionAutomatic closed:nil];
}
// While the input is in use, typing moves the caret without telling anyone.
- (void)simWatch { if (!_framing) { _framing = YES; _UITextInteractionTick *t = [_UITextInteractionTick new]; t.owner = self; SIMAddFrameClient(t); } }
- (BOOL)simFrame {
  UIResponder<UITextInput> *t = _textInput;
  if (!_view || !_display) { _framing = NO; return NO; }
  UITextRange *r = t.selectedTextRange;
  BOOL on = _view.window && r && (t.isFirstResponder || (_textInteractionMode == UITextInteractionModeNonEditable && !r.empty));
  if (!t.isFirstResponder) _was = NO;
  BOOL same = _seen && r && [t comparePosition:_seen.start toPosition:r.start] == NSOrderedSame && [t comparePosition:_seen.end toPosition:r.end] == NSOrderedSame;
  if (on == _display.activated && (!on || same)) { if (on) [_display simPlaceHandles]; return YES; }
  if (!same) [_menu close];
  _seen = r;
  _display.activated = on;
  [_display layoutManagedSubviews];
  return YES;
}
@end
@implementation UITextLoupeSession
+ (instancetype)beginLoupeSessionAtPoint:(CGPoint)p fromSelectionWidgetView:(UIView *)w inView:(UIView *)v { return nil; }
- (void)moveToPoint:(CGPoint)p withCaretRect:(CGRect)r trackingCaret:(BOOL)t {}
- (void)invalidate {}
@end
