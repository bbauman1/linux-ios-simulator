#import "UIKitPrivate.h"
#import <UIKit/UITextDragging.h>
#import <objc/runtime.h>

@implementation UIDragItem (SIMText)
- (NSString *)simText { return objc_getAssociatedObject(self, @selector(simText)); }
- (void)setSimText:(NSString *)t { objc_setAssociatedObject(self, @selector(simText), t, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (void (^)(UIDragItem *))simTextAsker { return objc_getAssociatedObject(self, @selector(simTextAsker)); }
- (void)setSimTextAsker:(void (^)(UIDragItem *))a { objc_setAssociatedObject(self, @selector(simTextAsker), a, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (NSString *)simKnownText { return self.simText ?: [self.localObject isKindOfClass:[NSString class]] ? self.simText ?: self.localObject : [self.itemProvider isKindOfClass:[NSString class]] ? self.itemProvider : nil; }
- (BOOL)simHasText { return self.simKnownText || self.simTextAsker; }
- (void)simWhenText:(void (^)(NSString *))then {
  if (self.simKnownText || !self.simTextAsker) { then(self.simKnownText); return; }
  objc_setAssociatedObject(self, @selector(simWhenText:), then, OBJC_ASSOCIATION_COPY_NONATOMIC);
  self.simTextAsker(self);
}
- (void)simTextArrived {
  void (^then)(NSString *) = objc_getAssociatedObject(self, @selector(simWhenText:));
  objc_setAssociatedObject(self, @selector(simWhenText:), nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
  if (then) then(self.simText);
}
@end

@implementation UITextDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)o { return [super initWithDropOperation:o]; }
- (id)copyWithZone:(NSZone *)z {
  UITextDropProposal *p = [[UITextDropProposal alloc] initWithDropOperation:self.operation];
  p.dropAction = _dropAction; p.dropProgressMode = _dropProgressMode; p.useFastSameViewOperations = _useFastSameViewOperations; p.dropPerformer = _dropPerformer;
  return p;
}
@end

@interface SIMTextDragRequest : NSObject <UITextDragRequest>
@property(nonatomic) UITextRange *dragRange;
@property(nonatomic) NSArray *suggestedItems, *existingItems;
@property(nonatomic) id<UIDragSession> dragSession;
@end
@implementation SIMTextDragRequest
- (BOOL)isSelected { return YES; }
@end
@interface SIMTextDropRequest : NSObject <UITextDropRequest>
@property(nonatomic) UITextPosition *dropPosition;
@property(nonatomic) UITextDropProposal *suggestedProposal;
@property(nonatomic, getter=isSameView) BOOL sameView;
@property(nonatomic) id<UIDropSession> dropSession;
@end
@implementation SIMTextDropRequest
@end

@implementation SIMTextDrag {
  __weak UIView<UITextInput, UITextDraggable, UITextDroppable> *_view;
  NSRange _taken;
  UIView *_mark;
  UITextDropProposal *_proposal;
}
- (instancetype)initWithView:(UIView<UITextInput> *)v menu:(SIMTextSelection *)m {
  if ((self = [super init])) {
    _view = (id)v; _menu = m;
    [v addInteraction:_drag = [[UIDragInteraction alloc] initWithDelegate:self]];
    [v addInteraction:_drop = [[UIDropInteraction alloc] initWithDelegate:self]];
  }
  return self;
}
- (BOOL)secure { return [_view respondsToSelector:@selector(isSecureTextEntry)] && [_view isSecureTextEntry]; }
- (BOOL)selectionAt:(CGPoint)p {
  if (!_drag.enabled || self.secure || !_view.isFirstResponder || !_view.selectedTextRange || _view.selectedTextRange.empty) return NO;
  for (UITextSelectionRect *r in [_view selectionRectsForRange:_view.selectedTextRange]) if (CGRectContainsPoint(r.rect, p)) return YES;
  return NO;
}

#pragma mark Out
- (BOOL)simDragInteraction:(UIDragInteraction *)i beginsAt:(CGPoint)p { return [self selectionAt:p]; }
// Held and let go: the menu.
- (void)simDragInteractionStayed:(UIDragInteraction *)i { [_menu showMenu]; }
- (NSArray *)dragInteraction:(UIDragInteraction *)i itemsForBeginningSession:(id<UIDragSession>)s {
  UITextRange *r = _view.selectedTextRange;
  if (!r || r.empty) return @[];
  _taken = r.simRange;
  UIDragItem *item = [[UIDragItem alloc] initWithItemProvider:nil];
  item.simText = [_view textInRange:r];
  id<UITextDragDelegate> d = _dragDelegate;
  if (![d respondsToSelector:@selector(textDraggableView:itemsForDrag:)]) return @[ item ];
  SIMTextDragRequest *q = [SIMTextDragRequest new];
  q.dragRange = r; q.suggestedItems = @[ item ]; q.existingItems = @[]; q.dragSession = s;
  return [d textDraggableView:_view itemsForDrag:q];
}
- (UITargetedDragPreview *)dragInteraction:(UIDragInteraction *)i previewForLiftingItem:(UIDragItem *)item session:(id<UIDragSession>)s {
  if ([_dragDelegate respondsToSelector:@selector(textDraggableView:dragPreviewForLiftingItem:session:)]) {
    UITargetedDragPreview *p = [_dragDelegate textDraggableView:_view dragPreviewForLiftingItem:item session:s];
    if (p) return p;
  }
  CGRect all = CGRectNull;
  for (UITextSelectionRect *r in [_view selectionRectsForRange:SIMTextRange(_taken)]) if (r.rect.size.width > 0) all = CGRectUnion(all, r.rect);
  if (CGRectIsNull(all)) all = _view.bounds;
  NSMutableAttributedString *t = [[((UITextView *)_view).attributedText attributedSubstringFromRange:_taken] mutableCopy];
  if (_options & UITextDragOptionStripTextColorFromPreviews) [t addAttribute:NSForegroundColorAttributeName value:UIColor.labelColor range:NSMakeRange(0, t.length)];
  UILabel *l = [UILabel new];
  l.numberOfLines = 0; l.attributedText = t;
  UIView *card = [[UIView alloc] initWithFrame:CGRectInset(all, -8, -4)];
  card.backgroundColor = UIColor.systemBackgroundColor;
  card.layer.cornerRadius = 6;
  l.frame = CGRectMake(8, 4, all.size.width + 1, all.size.height);
  [card addSubview:l];
  UIDragPreviewParameters *look = [UIDragPreviewParameters new];
  look.backgroundColor = UIColor.systemBackgroundColor;
  return [[UITargetedDragPreview alloc] initWithView:card parameters:look target:[[UIDragPreviewTarget alloc] initWithContainer:_view center:card.center]];
}
- (void)dragInteraction:(UIDragInteraction *)i willAnimateLiftWithAnimator:(id<UIDragAnimating>)a session:(id<UIDragSession>)s {
  if ([_dragDelegate respondsToSelector:@selector(textDraggableView:willAnimateLiftWithAnimator:session:)]) [_dragDelegate textDraggableView:_view willAnimateLiftWithAnimator:a session:s];
}
- (void)dragInteraction:(UIDragInteraction *)i sessionWillBegin:(id<UIDragSession>)s {
  _dragging = YES;
  if ([_dragDelegate respondsToSelector:@selector(textDraggableView:dragSessionWillBegin:)]) [_dragDelegate textDraggableView:_view dragSessionWillBegin:s];
}
- (void)dragInteraction:(UIDragInteraction *)i session:(id<UIDragSession>)s didEndWithOperation:(UIDropOperation)o {
  _dragging = NO;
  if ([_dragDelegate respondsToSelector:@selector(textDraggableView:dragSessionDidEnd:withOperation:)]) [_dragDelegate textDraggableView:_view dragSessionDidEnd:s withOperation:o];
}

#pragma mark In
- (SIMTextDropRequest *)request:(id<UIDropSession>)s {
  SIMTextDropRequest *q = [SIMTextDropRequest new];
  q.dropSession = s; q.sameView = _dragging;
  q.dropPosition = [_view closestPositionToPoint:[s locationInView:_view]];
  NSInteger at = q.dropPosition->_at;
  BOOL text = NO;
  for (UIDragItem *i in s.items) text |= i.simHasText;
  BOOL inside = _dragging && at >= (NSInteger)_taken.location && at <= (NSInteger)NSMaxRange(_taken);  // it is there already
  q.suggestedProposal = [[UITextDropProposal alloc] initWithDropOperation:!text || inside ? UIDropOperationCancel : _dragging ? UIDropOperationMove : UIDropOperationCopy];
  q.suggestedProposal.useFastSameViewOperations = _dragging;
  return q;
}
- (BOOL)editableFor:(id<UIDropSession>)s {
  BOOL edits = [_view isKindOfClass:[UITextView class]] ? ((UITextView *)_view).editable : ((UITextField *)_view).enabled;
  if (edits) return YES;
  return [_dropDelegate respondsToSelector:@selector(textDroppableView:willBecomeEditableForDrop:)] && [_dropDelegate textDroppableView:_view willBecomeEditableForDrop:[self request:s]] != UITextDropEditabilityNo;
}
- (BOOL)dropInteraction:(UIDropInteraction *)i canHandleSession:(id<UIDropSession>)s {
  BOOL text = NO;
  for (UIDragItem *x in s.items) text |= x.simHasText;
  return (text || [_dropDelegate respondsToSelector:@selector(textDroppableView:proposalForDrop:)]) && [self editableFor:s];
}
- (void)dropInteraction:(UIDropInteraction *)i sessionDidEnter:(id<UIDropSession>)s {
  _dropping = YES;
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:dropSessionDidEnter:)]) [_dropDelegate textDroppableView:_view dropSessionDidEnter:s];
}
- (UIDropProposal *)dropInteraction:(UIDropInteraction *)i sessionDidUpdate:(id<UIDropSession>)s {
  SIMTextDropRequest *q = [self request:s];
  _proposal = q.suggestedProposal;
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:proposalForDrop:)]) _proposal = [_dropDelegate textDroppableView:_view proposalForDrop:q];
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:dropSessionDidUpdate:)]) [_dropDelegate textDroppableView:_view dropSessionDidUpdate:s];
  BOOL shows = (_proposal.operation == UIDropOperationCopy || _proposal.operation == UIDropOperationMove) && _proposal.dropAction == UITextDropActionInsert;
  if (!shows) { [_mark removeFromSuperview]; return _proposal; }
  [UIView performWithoutAnimation:^{
    if (!self->_mark) self->_mark = [UIView new];
    self->_mark.backgroundColor = SIMCaretColor(self->_view);
    self->_mark.frame = [self->_view caretRectForPosition:q.dropPosition];
    if (self->_mark.superview != self->_view) [self->_view addSubview:self->_mark];
  }];
  return _proposal;
}
- (void)left { [_mark removeFromSuperview]; _dropping = NO; }
- (void)dropInteraction:(UIDropInteraction *)i sessionDidExit:(id<UIDropSession>)s {
  [self left];
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:dropSessionDidExit:)]) [_dropDelegate textDroppableView:_view dropSessionDidExit:s];
}
- (void)dropInteraction:(UIDropInteraction *)i sessionDidEnd:(id<UIDropSession>)s {
  [self left];
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:dropSessionDidEnd:)]) [_dropDelegate textDroppableView:_view dropSessionDidEnd:s];
}
- (UITargetedDragPreview *)dropInteraction:(UIDropInteraction *)i previewForDroppingItem:(UIDragItem *)item withDefault:(UITargetedDragPreview *)p {
  if (![_dropDelegate respondsToSelector:@selector(textDroppableView:previewForDroppingAllItemsWithDefault:)]) return p;
  return [_dropDelegate textDroppableView:_view previewForDroppingAllItemsWithDefault:p] ?: p;
}
- (void)dropInteraction:(UIDropInteraction *)i performDrop:(id<UIDropSession>)s {
  SIMTextDropRequest *q = [self request:s];
  [_mark removeFromSuperview];
  if ([_dropDelegate respondsToSelector:@selector(textDroppableView:willPerformDrop:)]) [_dropDelegate textDroppableView:_view willPerformDrop:q];
  if (_proposal.dropPerformer == UITextDropPerformerDelegate) return;
  UITextDropAction action = _proposal.dropAction;
  NSRange from = _taken;
  BOOL moves = _dragging && _proposal.operation == UIDropOperationMove;
  NSArray<UIDragItem *> *items = s.items;
  NSMutableDictionary<NSNumber *, NSString *> *found = [NSMutableDictionary new];
  __block NSUInteger left = items.count;
  NSInteger at = q.dropPosition->_at;
  [items enumerateObjectsUsingBlock:^(UIDragItem *item, NSUInteger n, BOOL *stop) {
    [item simWhenText:^(NSString *t) {
      if (t) found[@(n)] = t;
      if (--left) return;
      NSMutableArray *all = [NSMutableArray new];
      for (NSNumber *k in [found.allKeys sortedArrayUsingSelector:@selector(compare:)]) [all addObject:found[k]];
      if (all.count) [self put:[all componentsJoinedByString:@"\n"] at:at action:action from:from moves:moves];
    }];
  }];
}
- (void)put:(NSString *)t at:(NSInteger)at action:(UITextDropAction)action from:(NSRange)from moves:(BOOL)moves {
  UIView<UITextInput> *v = _view;
  NSUInteger length = (NSUInteger)v.endOfDocument->_at;
  if ([v isKindOfClass:[UITextField class]]) t = [t stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
  NSRange r = action == UITextDropActionReplaceAll ? NSMakeRange(0, length) : action == UITextDropActionReplaceSelection ? v.selectedTextRange.simRange : NSMakeRange(MIN(length, (NSUInteger)at), 0);
  if (moves && action == UITextDropActionInsert && NSMaxRange(from) <= length) {
    if (![(id<SIMReplacing>)v simReplace:from with:@""]) return;
    if (r.location >= NSMaxRange(from)) r.location -= from.length;
  }
  [v becomeFirstResponder];
  if ([(id<SIMReplacing>)v simReplace:r with:t]) v.selectedTextRange = SIMTextRange(NSMakeRange(r.location, t.length));
}
@end

#define SAME(Class) \
@implementation Class (UITextDragging) \
- (id<UITextDragDelegate>)textDragDelegate { return self.simTextDrag.dragDelegate; } \
- (void)setTextDragDelegate:(id<UITextDragDelegate>)d { self.simTextDrag.dragDelegate = d; } \
- (UIDragInteraction *)textDragInteraction { return self.simTextDrag.drag; } \
- (BOOL)isTextDragActive { return self.simTextDrag.dragging; } \
- (UITextDragOptions)textDragOptions { return self.simTextDrag.options; } \
- (void)setTextDragOptions:(UITextDragOptions)o { self.simTextDrag.options = o; } \
- (id<UITextDropDelegate>)textDropDelegate { return self.simTextDrag.dropDelegate; } \
- (void)setTextDropDelegate:(id<UITextDropDelegate>)d { self.simTextDrag.dropDelegate = d; } \
- (UIDropInteraction *)textDropInteraction { return self.simTextDrag.drop; } \
- (BOOL)isTextDropActive { return self.simTextDrag.dropping; } \
@end
SAME(UITextView)
SAME(UITextField)
