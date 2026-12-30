// Drag and drop within the app. One drag runs at a time, and SIMDragging is it: it lifts what the drag interaction names, carries
// pictures of it above the window, and tells the drop interactions under the finger.
#import "UIKitPrivate.h"
#import "UICollectionViewPrivate.h"
#import <UIKit/UIDragInteraction.h>

@implementation UIDragPreviewParameters
- (instancetype)initWithTextLineRects:(NSArray<NSValue *> *)r {
  if ((self = [super init])) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    for (NSValue *v in r) [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectInset(v.CGRectValue, -4, -2) cornerRadius:4]];
    self.visiblePath = p;
  }
  return self;
}
- (id)copyWithZone:(NSZone *)z { UIDragPreviewParameters *p = [UIDragPreviewParameters new]; p.visiblePath = self.visiblePath; p.shadowPath = self.shadowPath; p.backgroundColor = self.backgroundColor; return p; }
@end
@implementation UIDragPreviewTarget
@end
@implementation UIDragPreview
- (instancetype)initWithView:(UIView *)v { return [self initWithView:v parameters:[UIDragPreviewParameters new]]; }
- (instancetype)initWithView:(UIView *)v parameters:(UIDragPreviewParameters *)p { if ((self = [super init])) { _view = v; _parameters = [p copy]; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UITargetedDragPreview
- (UITargetedDragPreview *)retargetedPreviewWithTarget:(UIDragPreviewTarget *)t { return [[UITargetedDragPreview alloc] initWithView:self.view parameters:self.parameters target:t]; }
@end
@implementation UIDragItem
- (instancetype)initWithItemProvider:(id)p { if ((self = [super init])) _itemProvider = p; return self; }
@end
@implementation UIDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)o { if ((self = [super init])) _operation = o; return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UITableViewDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)o intent:(UITableViewDropIntent)i { if ((self = [super initWithDropOperation:o])) _intent = i; return self; }
@end
@implementation UICollectionViewDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)o intent:(UICollectionViewDropIntent)i { if ((self = [super initWithDropOperation:o])) _intent = i; return self; }
@end

// Collects what a delegate adds to an animation.
@interface SIMDragAnimator : NSObject <UIDragAnimating> { @public NSMutableArray *_animations, *_completions; }
@end
@implementation SIMDragAnimator
- (instancetype)init { if ((self = [super init])) { _animations = [NSMutableArray new]; _completions = [NSMutableArray new]; } return self; }
- (void)addAnimations:(void (^)(void))a { [_animations addObject:[a copy]]; }
- (void)addCompletion:(void (^)(UIViewAnimatingPosition))c { [_completions addObject:[c copy]]; }
- (void)animate { for (void (^a)(void) in _animations) a(); }
- (void)finish:(UIViewAnimatingPosition)p { NSArray *c = _completions; _completions = [NSMutableArray new]; for (void (^x)(UIViewAnimatingPosition) in c) x(p); }
@end

@interface SIMDragSession : NSObject <UIDragSession> { @public CGPoint at; __weak UIWindow *window; BOOL moves, stays; __weak UIView *source; }
@property(nonatomic) NSArray<UIDragItem *> *items;
@end
@implementation SIMDragSession
@synthesize localContext = _localContext;
- (CGPoint)locationInView:(UIView *)v { return [window convertPoint:at toView:v]; }
- (BOOL)allowsMoveOperation { return moves; }
- (BOOL)isRestrictedToDraggingApplication { return stays; }
@end
@interface SIMDropSession : NSObject <UIDropSession> { @public SIMDragSession *drag; }
@end
@implementation SIMDropSession
@synthesize progressIndicatorStyle = _progressIndicatorStyle;
- (instancetype)init { if ((self = [super init])) _progressIndicatorStyle = UIDropSessionProgressIndicatorStyleDefault; return self; }
- (NSArray *)items { return drag.items; }
- (CGPoint)locationInView:(UIView *)v { return [drag locationInView:v]; }
- (BOOL)allowsMoveOperation { return drag->moves; }
- (BOOL)isRestrictedToDraggingApplication { return drag->stays; }
- (id<UIDragSession>)localDragSession { return drag; }
@end

// The picture of one item.
@interface SIMDragCard : UIView { @public UIDragItem *item; UITargetedDragPreview *lifted; CGPoint home, grip; CGSize size; SIMDragAnimator *ending; UIDragPreviewTarget *landing; UIDragInteraction *from; CALayer *wide; }
- (void)simShadow:(BOOL)on;
@property(nonatomic, readonly) CGFloat simLift;
@end
@implementation SIMDragCard
// Measured on iOS 18 with a table row: it grows by 12 points. The limit is for small views, which were not measured.
- (CGFloat)simLift { return MIN(1.1, 1 + 12 / MAX(1, MAX(size.width, size.height))); }
// Two shadows, one narrow and one wide.
- (void)simShadow:(BOOL)on { self.layer.shadowOpacity = on ? 0.18 : 0; wide.shadowOpacity = on ? 0.19 : 0; }
- (void)show:(UIView *)v parameters:(UIPreviewParameters *)p {
  for (UIView *old in self.subviews) [old removeFromSuperview];
  BOOL own = !v.window;
  UIView *copy = own ? v : [v snapshotViewAfterScreenUpdates:YES];
  if (own && !v.bounds.size.width) [v sizeToFit];
  size = copy.bounds.size;
  self.bounds = (CGRect){CGPointZero, size};
  copy.transform = CGAffineTransformIdentity; copy.center = CGPointMake(size.width / 2, size.height / 2);
  if (p.visiblePath) {
    CAShapeLayer *m = [CAShapeLayer layer];
    m.path = p.visiblePath.CGPath; copy.layer.mask = m;
  }
  if (p.backgroundColor && !p.visiblePath) copy.backgroundColor = p.backgroundColor;
  [self addSubview:copy];
  CGPathRef s = (p.shadowPath ?: p.visiblePath).CGPath;
  UIBezierPath *all = [UIBezierPath bezierPathWithRect:self.bounds];
  self.layer.shadowPath = s ?: all.CGPath;  // without one, the wide shadow would cast a shadow too
  self.layer.shadowColor = UIColor.blackColor.CGColor; self.layer.shadowOffset = CGSizeMake(0, 1); self.layer.shadowRadius = 3;
  if (!wide) { wide = [CALayer layer]; wide.simFollowsViews = YES; wide.shadowColor = UIColor.blackColor.CGColor; wide.shadowOffset = CGSizeZero; wide.shadowRadius = 25; }
  wide.frame = self.bounds;
  wide.shadowPath = self.layer.shadowPath;
  [self.layer insertSublayer:wide atIndex:0];
}
@end

@protocol SIMDragAsking
- (BOOL)simDragInteraction:(UIDragInteraction *)interaction beginsAt:(CGPoint)point;
- (void)simDragInteractionStayed:(UIDragInteraction *)interaction;
@end
@interface UIDragInteraction () <UIGestureRecognizerDelegate>
@end
@interface SIMDragging : NSObject <SIMFrameClient>
+ (SIMDragging *)current;
- (instancetype)initFrom:(UIDragInteraction *)i at:(CGPoint)p window:(UIWindow *)w;
- (void)moveTo:(CGPoint)p;
- (void)endDropping:(BOOL)drop;
- (void)addFrom:(UIDragInteraction *)i at:(CGPoint)at;
- (UIView *)cardFor:(UIDragItem *)i;
- (id<UIDragAnimating>)land:(UIDragItem *)i on:(UIDragPreviewTarget *)t;
@property(nonatomic, readonly) SIMDragSession *session;
@property(nonatomic, readonly) BOOL moving;
@end
static SIMDragging *gDragging;
static NSString *const kDragBadge = @"SIMDragBadge";

@implementation SIMDragging {
  UISpringLoadedInteraction *_spring;
  UIDragInteraction *_from;
  id<UIDragInteractionDelegate> _delegate;
  SIMDropSession *_drop;
  UIView *_carrier, *_badge;
  NSMutableArray<SIMDragCard *> *_cards;
  UIDropInteraction *_over;
  UIDropProposal *_proposal;
  CGPoint _start;
  NSTimeInterval _last;
  BOOL _done;
}
+ (SIMDragging *)current { return gDragging; }
- (instancetype)initFrom:(UIDragInteraction *)i at:(CGPoint)p window:(UIWindow *)w {
  if (gDragging || !w || !(self = [super init])) return nil;
  _from = i; _delegate = i.delegate; _start = p;
  _session = [SIMDragSession new];
  _session->at = p; _session->window = w; _session->source = i.view; _session->moves = YES;
  _session.items = [_delegate dragInteraction:i itemsForBeginningSession:_session] ?: @[];
  if (!_session.items.count) return nil;
  if ([_delegate respondsToSelector:@selector(dragInteraction:sessionAllowsMoveOperation:)]) _session->moves = [_delegate dragInteraction:i sessionAllowsMoveOperation:_session];
  if ([_delegate respondsToSelector:@selector(dragInteraction:sessionIsRestrictedToDraggingApplication:)]) _session->stays = [_delegate dragInteraction:i sessionIsRestrictedToDraggingApplication:_session];
  _drop = [SIMDropSession new];
  _drop->drag = _session;
  _carrier = [[UIView alloc] initWithFrame:w.bounds];
  _carrier.userInteractionEnabled = NO;
  _carrier.accessibilityElementsHidden = YES;
  _cards = [NSMutableArray new];
  [UIView performWithoutAnimation:^{
    for (UIDragItem *item in self->_session.items) [self addCard:item from:i at:p];
  }];
  [w addSubview:_carrier];
  SIMDragAnimator *a = [SIMDragAnimator new];
  if ([_delegate respondsToSelector:@selector(dragInteraction:willAnimateLiftWithAnimator:session:)]) [_delegate dragInteraction:i willAnimateLiftWithAnimator:a session:_session];
  [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseOut animations:^{
    for (SIMDragCard *c in self->_cards) { c.transform = CGAffineTransformMakeScale(c.simLift, c.simLift); [c simShadow:YES]; }
    [a animate];
  } completion:^(BOOL f) { [a finish:self->_moving || self->_done == NO ? UIViewAnimatingPositionEnd : UIViewAnimatingPositionStart]; }];
  gDragging = self;
  return self;
}
- (SIMDragCard *)addCard:(UIDragItem *)item from:(UIDragInteraction *)i at:(CGPoint)p {
  UITargetedDragPreview *v = nil;
  if ([i.delegate respondsToSelector:@selector(dragInteraction:previewForLiftingItem:session:)]) {
    v = [i.delegate dragInteraction:i previewForLiftingItem:item session:_session];
    if (!v && _cards.count) return nil;  // no picture for this one
  }
  if (!v) { if (_cards.count && i == _from) return nil; v = [[UITargetedDragPreview alloc] initWithView:i.view]; }
  SIMDragCard *c = [SIMDragCard new];
  c->item = item; c->lifted = v; c->from = i;
  [c show:v.view parameters:v.parameters];
  c->home = [v.target.container convertPoint:v.target.center toView:nil];
  c->grip = CGPointMake(c->home.x - p.x, c->home.y - p.y);
  c.center = c->home;
  [_cards addObject:c];
  [_carrier insertSubview:c atIndex:0];
  return c;
}
// Another finger tapped something that can come along.
- (void)addFrom:(UIDragInteraction *)i at:(CGPoint)at {
  id<UIDragInteractionDelegate> d = i.delegate;
  if (_done || !_moving || ![d respondsToSelector:@selector(dragInteraction:itemsForAddingToSession:withTouchAtPoint:)]) return;
  NSArray<UIDragItem *> *more = [d dragInteraction:i itemsForAddingToSession:_session withTouchAtPoint:at];
  if (!more.count) return;
  if ([d respondsToSelector:@selector(dragInteraction:session:willAddItems:forInteraction:)]) [d dragInteraction:i session:_session willAddItems:more forInteraction:i];
  _session.items = [_session.items arrayByAddingObjectsFromArray:more];
  CGPoint p = _session->at;
  for (UIDragItem *item in more) {
    __block SIMDragCard *c = nil;
    [UIView performWithoutAnimation:^{ c = [self addCard:item from:i at:p]; }];
    if (!c) continue;
    CGFloat n = 6 * (CGFloat)_cards.count;
    c->grip = CGPointMake(_cards[0]->grip.x + n, _cards[0]->grip.y + n);
    [c simShadow:YES]; c.alpha = 0.8;
    [UIView animateWithDuration:0.3 animations:^{ c.center = CGPointMake(p.x + c->grip.x, p.y + c->grip.y); }];
  }
  [self look];
}
- (void)begin {
  _moving = YES;
  if ([_delegate respondsToSelector:@selector(dragInteraction:sessionWillBegin:)]) [_delegate dragInteraction:_from sessionWillBegin:_session];
  [UIView animateWithDuration:0.05 animations:^{
    int n = 0;
    for (SIMDragCard *c in self->_cards) {
      UIDragPreview *p = c->item.previewProvider ? c->item.previewProvider() : nil;
      if (p) { [UIView performWithoutAnimation:^{ [c show:p.view parameters:p.parameters]; }]; c->grip = CGPointZero; }
      if (n++) c->grip = CGPointMake(self->_cards[0]->grip.x + 6 * n, self->_cards[0]->grip.y + 6 * n);  // the others gather behind the first
      // The finger stays over the same spot of the picture.
      c.transform = CGAffineTransformMakeScale(c.simLift, c.simLift);
      if (n == 1) c->grip = CGPointMake(c->grip.x * c.simLift, c->grip.y * c.simLift);
      c.alpha = 0.8;  // what lies below shows through
    }
  }];
  _last = 0;
  SIMAddFrameClient(self);
}
- (void)moveTo:(CGPoint)p {
  if (_done) return;
  if (!_moving) { if (hypot(p.x - _start.x, p.y - _start.y) < 10) return; [self begin]; }
  _session->at = p;
  [UIView animateWithDuration:0.06 animations:^{ for (SIMDragCard *c in self->_cards) c.center = CGPointMake(p.x + c->grip.x, p.y + c->grip.y); }];
  if ([_delegate respondsToSelector:@selector(dragInteraction:sessionDidMove:)]) [_delegate dragInteraction:_from sessionDidMove:_session];
  [self look];
}
// Finds who is under the finger and asks what would happen there.
- (void)look {
  UIDropInteraction *found = nil;
  for (UIView *v = [_session->window hitTest:_session->at withEvent:nil]; v && !found; v = v.superview)
    for (id<UIInteraction> i in v.interactions.reverseObjectEnumerator) {
      if (![i isKindOfClass:[UIDropInteraction class]]) continue;
      UIDropInteraction *d = (UIDropInteraction *)i;
      if (d != _over && [d.delegate respondsToSelector:@selector(dropInteraction:canHandleSession:)] && ![d.delegate dropInteraction:d canHandleSession:_drop]) continue;
      found = d;
      break;
    }
  if (found != _over) {
    UIDropInteraction *old = _over;
    _over = found; _proposal = nil;
    if ([old.delegate respondsToSelector:@selector(dropInteraction:sessionDidExit:)]) [old.delegate dropInteraction:old sessionDidExit:_drop];
    if ([found.delegate respondsToSelector:@selector(dropInteraction:sessionDidEnter:)]) [found.delegate dropInteraction:found sessionDidEnter:_drop];
  }
  if ([found.delegate respondsToSelector:@selector(dropInteraction:sessionDidUpdate:)]) _proposal = [found.delegate dropInteraction:found sessionDidUpdate:_drop];
  [self showBadge];
}
- (UIDropOperation)operation {
  UIDropOperation o = _over ? _proposal.operation : UIDropOperationCancel;
  return o == UIDropOperationMove && !_session->moves ? UIDropOperationCancel : o;
}
// A plus for a copy, a sign for what is not allowed, and how many there are.
- (void)showBadge {
  UIDropOperation o = self.operation;
  NSInteger n = (NSInteger)_session.items.count;
  NSString *want = o == UIDropOperationForbidden ? @"nosign" : n > 1 ? [NSString stringWithFormat:@"%ld", (long)n] : o == UIDropOperationCopy ? @"plus" : nil;
  if (want == _badge.accessibilityIdentifier || [want isEqual:_badge.accessibilityIdentifier]) return;
  SIMDragCard *c = _cards.firstObject;
  [_badge removeFromSuperview]; _badge = nil;
  if (!want || !c) return;
  [UIView performWithoutAnimation:^{
    UIView *b;
    if (n > 1 && o != UIDropOperationForbidden) {
      UILabel *l = [UILabel new];
      l.text = want; l.textColor = UIColor.whiteColor; l.textAlignment = NSTextAlignmentCenter; l.font = [UIFont systemFontOfSize:15];
      b = l;
    } else {
      UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:want withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightBold]]];
      i.contentMode = UIViewContentModeCenter; i.tintColor = UIColor.whiteColor;
      b = i;
    }
    b.backgroundColor = o == UIDropOperationForbidden ? UIColor.systemGrayColor : n > 1 ? UIColor.systemRedColor : UIColor.systemGreenColor;
    b.frame = CGRectMake(MIN(c->size.width - 13, self->_carrier.bounds.size.width - 34 - (c.center.x - c->size.width / 2)), -13, 26, 26);  // a wide row would hide it
    b.layer.cornerRadius = 13; b.clipsToBounds = YES;
    b.accessibilityIdentifier = want;
    [c addSubview:self->_badge = b];
  }];
}
- (UIView *)cardFor:(UIDragItem *)i { for (SIMDragCard *c in _cards) if (c->item == i) return c; return nil; }
- (id<UIDragAnimating>)land:(UIDragItem *)i on:(UIDragPreviewTarget *)t {
  SIMDragCard *c = (SIMDragCard *)[self cardFor:i];
  SIMDragAnimator *a = [SIMDragAnimator new];
  if (c && !c->ending) { c->ending = a; c->landing = t; }
  else dispatch_async(dispatch_get_main_queue(), ^{ [UIView animateWithDuration:0.25 animations:^{ [a animate]; } completion:^(BOOL f) { [a finish:UIViewAnimatingPositionEnd]; }]; });
  return a;
}
static UIDragPreviewTarget *TargetOf(UITargetedDragPreview *p) {
  UIPreviewTarget *t = p.target;
  return !t || [t isKindOfClass:[UIDragPreviewTarget class]] ? (UIDragPreviewTarget *)t : [[UIDragPreviewTarget alloc] initWithContainer:t.container center:t.center];
}
- (void)endDropping:(BOOL)drop {
  if (_done) return;
  _done = YES;
  [_spring simLeave]; _spring = nil;
  UIDropInteraction *over = _over;
  id<UIDropInteractionDelegate> to = over.delegate;
  UIDropOperation o = drop && _moving ? self.operation : UIDropOperationCancel;
  BOOL works = o == UIDropOperationCopy || o == UIDropOperationMove;
  if (!works) o = UIDropOperationCancel;
  if (_moving && [_delegate respondsToSelector:@selector(dragInteraction:session:willEndWithOperation:)]) [_delegate dragInteraction:_from session:_session willEndWithOperation:o];
  if (works && [to respondsToSelector:@selector(dropInteraction:performDrop:)]) [to dropInteraction:over performDrop:_drop];
  else if (!works && [to respondsToSelector:@selector(dropInteraction:sessionDidExit:)]) [to dropInteraction:over sessionDidExit:_drop];
  _badge.hidden = YES;
  for (SIMDragCard *c in _cards) {
    UITargetedDragPreview *now = [[UITargetedDragPreview alloc] initWithView:c->lifted.view parameters:c->lifted.parameters target:[[UIDragPreviewTarget alloc] initWithContainer:works ? _carrier : c->lifted.target.container center:works ? c.center : c->lifted.target.center]];
    if (works && !c->ending) {
      c->ending = [SIMDragAnimator new];
      UITargetedDragPreview *p = now;
      if ([to respondsToSelector:@selector(dropInteraction:previewForDroppingItem:withDefault:)]) p = [to dropInteraction:over previewForDroppingItem:c->item withDefault:now];
      c->landing = TargetOf(p);
      if ([to respondsToSelector:@selector(dropInteraction:item:willAnimateDropWithAnimator:)]) [to dropInteraction:over item:c->item willAnimateDropWithAnimator:c->ending];
    } else if (!works) {
      c->ending = [SIMDragAnimator new];
      UITargetedDragPreview *p = now;
      if (_moving && [c->from.delegate respondsToSelector:@selector(dragInteraction:previewForCancellingItem:withDefault:)]) p = [c->from.delegate dragInteraction:c->from previewForCancellingItem:c->item withDefault:now];
      c->landing = TargetOf(p);
      if (_moving && [c->from.delegate respondsToSelector:@selector(dragInteraction:item:willAnimateCancelWithAnimator:)]) [c->from.delegate dragInteraction:c->from item:c->item willAnimateCancelWithAnimator:c->ending];
    }
  }
  [UIView animateWithDuration:_moving ? 0.3 : 0.2 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction animations:^{
    for (SIMDragCard *c in self->_cards) {
      UIDragPreviewTarget *t = c->landing;
      if (t) { c.alpha = 1; c.center = t.container == self->_carrier ? t.center : [t.container convertPoint:t.center toView:nil]; c.transform = t.transform; }
      else { c.transform = CGAffineTransformMakeScale(0.1, 0.1); c.alpha = 0; }  // nowhere to go
      if (works && t.container == self->_carrier) c.alpha = 0;
      [c simShadow:NO];
      [c->ending animate];
    }
  } completion:^(BOOL f) {
    [self->_carrier removeFromSuperview];
    if (gDragging == self) gDragging = nil;
    for (SIMDragCard *c in self->_cards) [c->ending finish:UIViewAnimatingPositionEnd];
    if (works && [to respondsToSelector:@selector(dropInteraction:concludeDrop:)]) [to dropInteraction:over concludeDrop:self->_drop];
    if (!self->_moving) { if (drop && [self->_delegate respondsToSelector:@selector(simDragInteractionStayed:)]) [(id<SIMDragAsking>)self->_delegate simDragInteractionStayed:self->_from]; return; }
    if (works && [self->_delegate respondsToSelector:@selector(dragInteraction:sessionDidTransferItems:)]) [self->_delegate dragInteraction:self->_from sessionDidTransferItems:self->_session];
    if ([to respondsToSelector:@selector(dropInteraction:sessionDidEnd:)]) [to dropInteraction:over sessionDidEnd:self->_drop];
    if ([self->_delegate respondsToSelector:@selector(dragInteraction:session:didEndWithOperation:)]) [self->_delegate dragInteraction:self->_from session:self->_session didEndWithOperation:o];
  }];
}
// Held over something that is spring loaded, that opens.
- (void)springAt:(NSTimeInterval)now {
  UISpringLoadedInteraction *found = nil;
  for (UIView *v = [_session->window hitTest:_session->at withEvent:nil]; v && !found; v = v.superview)
    for (id i in v.interactions) if ([i isKindOfClass:[UISpringLoadedInteraction class]]) found = i;
  if (_spring != found) [_spring simLeave];
  _spring = found;
  [found simHeldAt:_session->at time:now];
}
// Held near an edge of a scroll view, its content moves along.
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (_done) return NO;
  double dt = _last > 0 ? MIN(0.05, now - _last) : 0;
  _last = now;
  [self springAt:now];
  for (UIView *v = [_session->window hitTest:_session->at withEvent:nil]; v; v = v.superview) {
    UIScrollView *s = (UIScrollView *)v;
    if (![v isKindOfClass:[UIScrollView class]] || !s.scrollEnabled) continue;
    UIEdgeInsets i = s.adjustedContentInset;
    CGRect b = s.bounds;
    CGPoint p = [_session locationInView:s], o = b.origin;
    p.x -= o.x; p.y -= o.y;
#define PUSH(at, off, size, before, after, content) if (content > size - before - after) { CGFloat over = MIN(0, at - before - 50) + MAX(0, at - (size - after - 50)); off = MAX(-before, MIN(MAX(-before, content + after - size), off + MAX(-50, MIN(50, over)) * 10 * dt)); }
    PUSH(p.y, o.y, b.size.height, i.top, i.bottom, s.contentSize.height)
    PUSH(p.x, o.x, b.size.width, i.left, i.right, s.contentSize.width)
#undef PUSH
    if (CGPointEqualToPoint(o, b.origin)) continue;
    s.contentOffset = o;
    [self look];
    break;
  }
  return YES;
}
- (BOOL)simNeverSettles { return YES; }
@end

#pragma mark Interactions

@implementation UIDragInteraction { __weak UIView *_view; UILongPressGestureRecognizer *_press; UITapGestureRecognizer *_tap; SIMDragging *_dragging; CGPoint _at; }
+ (BOOL)isEnabledByDefault { return YES; }
- (instancetype)initWithDelegate:(id<UIDragInteractionDelegate>)d { if ((self = [super init])) { _delegate = d; _enabled = YES; } return self; }
- (UIView *)view { return _view; }
- (void)setEnabled:(BOOL)e { _enabled = e; _press.enabled = e; }
- (void)willMoveToView:(UIView *)v { if (_press) { [_dragging endDropping:NO]; [_view removeGestureRecognizer:_press]; [_view removeGestureRecognizer:_tap]; _press = nil; _tap = nil; } }
- (void)didMoveToView:(UIView *)v {
  _view = v;
  if (!v) return;
  _press = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simPressed:)];
  _press.minimumPressDuration = 0.325;  // before a held menu opens
  _press.delegate = self; _press.enabled = _enabled;
  [v addGestureRecognizer:_press];
  _tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(simTapped:)];
  _tap.delegate = self;
  [v addGestureRecognizer:_tap];
}
- (void)simTapped:(UITapGestureRecognizer *)g { [SIMDragging.current addFrom:self at:[g locationInView:_view]]; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  if (g == _tap) return _enabled && SIMDragging.current.moving;
  id<SIMDragAsking> d = (id)_delegate;
  return ![(id)d respondsToSelector:@selector(simDragInteraction:beginsAt:)] || [d simDragInteraction:self beginsAt:[g locationInView:_view]];
}
// A menu may open for the same press; the drag starts if the finger then moves.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t { return g != _tap || (_enabled && SIMDragging.current.moving); }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)o { return g == _tap ? [o isKindOfClass:[UILongPressGestureRecognizer class]] : [NSStringFromClass(o.class) isEqual:@"SIMMenuPress"] || (_allowsSimultaneousRecognitionDuringLift && !_dragging.moving); }
- (UIContextMenuInteraction *)simMenu {
  for (UIView *v = _view; v; v = v.superview) for (id i in v.interactions) if ([i isKindOfClass:[UIContextMenuInteraction class]] && ((UIContextMenuInteraction *)i).menuAppearance != UIContextMenuInteractionAppearanceUnknown) return i;
  return nil;
}
- (void)simPressed:(UIGestureRecognizer *)g {
  CGPoint p = [g locationInView:nil];
  if (g.state == UIGestureRecognizerStateBegan) { _at = p; if (![self simMenu]) _dragging = [[SIMDragging alloc] initFrom:self at:p window:_view.window]; }
  else if (g.state == UIGestureRecognizerStateChanged) {
    if (!_dragging && _view.window && hypot(p.x - _at.x, p.y - _at.y) >= 10) {
      UIContextMenuInteraction *m = [self simMenu];
      if (m && (_dragging = [[SIMDragging alloc] initFrom:self at:_at window:_view.window])) [m dismissMenu];
    }
    [_dragging moveTo:p];
  } else { [_dragging moveTo:p]; [_dragging endDropping:g.state == UIGestureRecognizerStateEnded]; _dragging = nil; }
}
@end
@implementation UIDropInteraction { __weak UIView *_view; }
- (instancetype)initWithDelegate:(id<UIDropInteractionDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end

#pragma mark Lists

// Where an item of this list came from.
static NSIndexPath *SourceOf(id<UIDropSession> s, UIView *list, UIDragItem *item) {
  return s.localDragSession && objc_getAssociatedObject(item, "simList") == list ? objc_getAssociatedObject(item, "simPath") : nil;
}
// Items can join from other lists, so each knows its own.
static void SetSource(NSArray<UIDragItem *> *items, UIView *list, NSIndexPath *p) {
  for (UIDragItem *x in items) {
    objc_setAssociatedObject(x, "simPath", x == items.firstObject ? p : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(x, "simList", list, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
}
@interface SIMDropItem : NSObject <UITableViewDropItem, UICollectionViewDropItem>
@property(nonatomic) UIDragItem *dragItem;
@property(nonatomic) NSIndexPath *sourceIndexPath;
@property(nonatomic) CGSize previewSize;
@end
@implementation SIMDropItem
@end
@interface SIMDropCoordinator : NSObject <UITableViewDropCoordinator, UICollectionViewDropCoordinator>
@property(nonatomic) NSArray *items;
@property(nonatomic) NSIndexPath *destinationIndexPath;
@property(nonatomic) id proposal;
@property(nonatomic) id<UIDropSession> session;
@property(nonatomic, weak) UIScrollView *list;
@end
@implementation SIMDropCoordinator
- (CGRect)frameAt:(NSIndexPath *)p {  // the app doesn't count placeholders
  UIScrollView *l = _list;
  return [self shownFrameAt:[(UITableView *)l presentationIndexPathForDataSourceIndexPath:p]];
}
- (CGRect)shownFrameAt:(NSIndexPath *)p {
  UIScrollView *l = _list;
  [l layoutIfNeeded];
  if ([l isKindOfClass:[UITableView class]]) return [(UITableView *)l rectForRowAtIndexPath:p];
  return [((UICollectionView *)l).collectionViewLayout layoutAttributesForItemAtIndexPath:p].frame;
}
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i in:(CGRect)r scaled:(BOOL)scaled {
  if (CGRectIsEmpty(r)) return [SIMDragging.current land:i on:nil];
  CGSize s = [SIMDragging.current cardFor:i].bounds.size;
  CGFloat k = scaled && s.width > 0 && s.height > 0 ? MIN(1, MIN(r.size.width / s.width, r.size.height / s.height)) : 1;
  return [self dropItem:i toTarget:[[UIDragPreviewTarget alloc] initWithContainer:_list center:CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r)) transform:CGAffineTransformMakeScale(k, k)]];
}
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i toRowAtIndexPath:(NSIndexPath *)p { return [self dropItem:i in:[self frameAt:p] scaled:NO]; }
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i toItemAtIndexPath:(NSIndexPath *)p { return [self dropItem:i in:[self frameAt:p] scaled:NO]; }
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i intoItemAtIndexPath:(NSIndexPath *)p rect:(CGRect)r { CGRect f = [self frameAt:p]; return [self dropItem:i in:CGRectOffset(r, f.origin.x, f.origin.y) scaled:YES]; }
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i intoRowAtIndexPath:(NSIndexPath *)p rect:(CGRect)r { return [self dropItem:i intoItemAtIndexPath:p rect:r]; }
- (id)dropItem:(UIDragItem *)i toPlaceholder:(id)p {
  UIScrollView *l = _list;
  BOOL table = [l isKindOfClass:[UITableView class]];
  // A diffable data source tells the list what to show by itself, so there is no place to hold.
  id source = table ? (id)((UITableView *)l).dataSource : ((UICollectionView *)l).dataSource;
  BOOL alone = [source isKindOfClass:[UITableViewDiffableDataSource class]] || [source isKindOfClass:[UICollectionViewDiffableDataSource class]];
  SIMPlaceholders *k = table ? ((UITableView *)l).simPlaceholders : ((UICollectionView *)l).simPlaceholders;
  if (!k && !alone) { k = [[SIMPlaceholders alloc] initWithList:l]; if (table) ((UITableView *)l).simPlaceholders = k; else ((UICollectionView *)l).simPlaceholders = k; }
  return SIMDropPlaceholder(l, k, i, p, ^(NSIndexPath *shown, UIDragPreviewParameters *(^look)(id)) { return shown ? [self dropItem:i in:[self shownFrameAt:shown] scaled:NO] : [self dropItem:i toTarget:nil]; });
}
- (id<UIDragAnimating>)dropItem:(UIDragItem *)i toTarget:(UIDragPreviewTarget *)t { return [SIMDragging.current land:i on:t]; }
@end

// Speaks for a table or collection view, and asks its own delegates.
@interface SIMListDrags : NSObject <UIDragInteractionDelegate, UIDropInteractionDelegate> { @public
  __weak UIScrollView *list; BOOL table, off, dragging, dropping; __weak id drag, drop;
  UIDragInteraction *dragger; UIDropInteraction *dropper;
  NSIndexPath *to; id proposal; BOOL gap; UIView *line; UIView *lit; UICollectionViewReorderingCadence cadence;
}
@end
@implementation SIMListDrags
+ (SIMListDrags *)of:(UIScrollView *)l make:(BOOL)make {
  SIMListDrags *d = objc_getAssociatedObject(l, @selector(of:make:));
  if (!d && make) {
    d = [SIMListDrags new];
    d->list = l; d->table = [l isKindOfClass:[UITableView class]];
    objc_setAssociatedObject(l, @selector(of:make:), d, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  return d;
}
- (void)install {
  UIScrollView *l = list;
  if (!dragger && drag) [l addInteraction:dragger = [[UIDragInteraction alloc] initWithDelegate:self]];
  if (!dropper && (drag || drop)) [l addInteraction:dropper = [[UIDropInteraction alloc] initWithDelegate:self]];
  dragger.enabled = !off && drag;
}
#define T ((UITableView *)list)
#define C ((UICollectionView *)list)
- (NSIndexPath *)pathAt:(CGPoint)p { return table ? [T indexPathForRowAtPoint:p] : [C indexPathForItemAtPoint:p]; }
- (UIView *)cellAt:(NSIndexPath *)p { return !p ? nil : table ? [T cellForRowAtIndexPath:p] : [C cellForItemAtIndexPath:p]; }
- (NSInteger)countIn:(NSInteger)s { return table ? [T numberOfRowsInSection:s] : [C numberOfItemsInSection:s]; }
- (CGRect)rectAt:(NSIndexPath *)p { return table ? [T rectForRowAtIndexPath:p] : [C.collectionViewLayout layoutAttributesForItemAtIndexPath:p].frame; }
// Calls the list's form of a method.
#define ASK(who, name) (table ? [who respondsToSelector:@selector(tableView:name)] : [who respondsToSelector:@selector(collectionView:name)])

- (NSArray *)dragInteraction:(UIDragInteraction *)i itemsForBeginningSession:(id<UIDragSession>)s {
  NSIndexPath *p = [self pathAt:[s locationInView:list]];
  if (!p || !drag) return @[];
  NSArray *a = table ? [drag tableView:T itemsForBeginningDragSession:s atIndexPath:p] : [drag collectionView:C itemsForBeginningDragSession:s atIndexPath:p];
  SetSource(a, list, p);
  return a;
}
- (NSArray *)dragInteraction:(UIDragInteraction *)i itemsForAddingToSession:(id<UIDragSession>)s withTouchAtPoint:(CGPoint)at {
  NSIndexPath *p = [self pathAt:at];
  if (!p || !(table ? [drag respondsToSelector:@selector(tableView:itemsForAddingToDragSession:atIndexPath:point:)] : [drag respondsToSelector:@selector(collectionView:itemsForAddingToDragSession:atIndexPath:point:)])) return @[];
  for (UIDragItem *x in s.items) if (objc_getAssociatedObject(x, "simList") == list && [objc_getAssociatedObject(x, "simPath") isEqual:p]) return @[];  // it is in there already
  NSArray *a = table ? [drag tableView:T itemsForAddingToDragSession:s atIndexPath:p point:at] : [drag collectionView:C itemsForAddingToDragSession:s atIndexPath:p point:at];
  SetSource(a, list, p);
  return a;
}
- (UITargetedDragPreview *)dragInteraction:(UIDragInteraction *)i previewForLiftingItem:(UIDragItem *)x session:(id<UIDragSession>)s {
  NSIndexPath *p = objc_getAssociatedObject(x, "simPath");
  UIView *c = [self cellAt:p];
  if (!c) return nil;
  [(UITableViewCell *)c setHighlighted:NO];  // the press must not be in the picture
  UIDragPreviewParameters *q = nil;
  if (table && [drag respondsToSelector:@selector(tableView:dragPreviewParametersForRowAtIndexPath:)]) q = [drag tableView:T dragPreviewParametersForRowAtIndexPath:p];
  if (!table && [drag respondsToSelector:@selector(collectionView:dragPreviewParametersForItemAtIndexPath:)]) q = [drag collectionView:C dragPreviewParametersForItemAtIndexPath:p];
  return [[UITargetedDragPreview alloc] initWithView:c parameters:q ?: [UIDragPreviewParameters new]];
}
- (void)dragInteraction:(UIDragInteraction *)i sessionWillBegin:(id<UIDragSession>)s {
  dragging = YES;
  if (!ASK(drag, dragSessionWillBegin:)) return;
  if (table) [drag tableView:T dragSessionWillBegin:s]; else [drag collectionView:C dragSessionWillBegin:s];
}
- (BOOL)dragInteraction:(UIDragInteraction *)i sessionAllowsMoveOperation:(id<UIDragSession>)s { return !ASK(drag, dragSessionAllowsMoveOperation:) || (table ? [drag tableView:T dragSessionAllowsMoveOperation:s] : [drag collectionView:C dragSessionAllowsMoveOperation:s]); }
- (BOOL)dragInteraction:(UIDragInteraction *)i sessionIsRestrictedToDraggingApplication:(id<UIDragSession>)s { return ASK(drag, dragSessionIsRestrictedToDraggingApplication:) && (table ? [drag tableView:T dragSessionIsRestrictedToDraggingApplication:s] : [drag collectionView:C dragSessionIsRestrictedToDraggingApplication:s]); }
- (void)dragInteraction:(UIDragInteraction *)i session:(id<UIDragSession>)s didEndWithOperation:(UIDropOperation)o {
  dragging = NO;
  if (!ASK(drag, dragSessionDidEnd:)) return;
  if (table) [drag tableView:T dragSessionDidEnd:s]; else [drag collectionView:C dragSessionDidEnd:s];
}

// Without a drop delegate, an item can still be moved if the data source moves items.
- (BOOL)movesAlone:(id<UIDropSession>)s {
  if (drop) return NO;
  id d = table ? (id)T.dataSource : (id)C.dataSource;
  NSIndexPath *p = SourceOf(s, list, s.items.firstObject);
  if (!p || s.items.count != 1) return NO;
  if (table) return [d respondsToSelector:@selector(tableView:moveRowAtIndexPath:toIndexPath:)] && (![d respondsToSelector:@selector(tableView:canMoveRowAtIndexPath:)] || [d tableView:T canMoveRowAtIndexPath:p]);
  return [d respondsToSelector:@selector(collectionView:moveItemAtIndexPath:toIndexPath:)] && (![d respondsToSelector:@selector(collectionView:canMoveItemAtIndexPath:)] || [d collectionView:C canMoveItemAtIndexPath:p]);
}
- (BOOL)dropInteraction:(UIDropInteraction *)i canHandleSession:(id<UIDropSession>)s {
  if (!drop) return [self movesAlone:s];
  return !ASK(drop, canHandleDropSession:) || (table ? [drop tableView:T canHandleDropSession:s] : [drop collectionView:C canHandleDropSession:s]);
}
- (void)dropInteraction:(UIDropInteraction *)i sessionDidEnter:(id<UIDropSession>)s {
  dropping = YES; proposal = nil; to = nil;
  if (!ASK(drop, dropSessionDidEnter:)) return;
  if (table) [drop tableView:T dropSessionDidEnter:s]; else [drop collectionView:C dropSessionDidEnter:s];
}
// Between which items the point is.
- (NSIndexPath *)placeAt:(CGPoint)p {
  NSIndexPath *hit = [self pathAt:p];
  BOOL into = proposal && (table ? ((UITableViewDropProposal *)proposal).intent == UITableViewDropIntentInsertIntoDestinationIndexPath : ((UICollectionViewDropProposal *)proposal).intent != UICollectionViewDropIntentInsertAtDestinationIndexPath);
  if (hit) {
    if (into) return hit;
    CGRect r = [self rectAt:hit];
    BOOL row = table || r.size.width > list.bounds.size.width * 0.6;
    return (row ? p.y > CGRectGetMidY(r) : p.x > CGRectGetMidX(r)) ? [NSIndexPath indexPathForItem:hit.item + 1 inSection:hit.section] : hit;
  }
  NSInteger n = table ? T.numberOfSections : C.numberOfSections;
  for (NSInteger s = n - 1; s >= 0; s--) {  // under the last item of a section means after it
    NSInteger k = [self countIn:s];
    if (k && p.y > CGRectGetMinY([self rectAt:[NSIndexPath indexPathForItem:k - 1 inSection:s]])) return into ? nil : [NSIndexPath indexPathForItem:k inSection:s];
  }
  return nil;
}
- (UIDropProposal *)dropInteraction:(UIDropInteraction *)i sessionDidUpdate:(id<UIDropSession>)s {
  CGPoint p = [s locationInView:list];
  NSIndexPath *from = s.items.count == 1 ? SourceOf(s, list, s.items[0]) : nil;
  to = gap ? (table ? [T simGapTo:p] : [C simGapTo:p]) : [self placeAt:p];
  BOOL copies = ((UIDropProposal *)proposal).operation == UIDropOperationCopy;  // then the item itself stays where it is
  if (!gap && !copies && from && to && to.section == from.section && to.item > from.item && ![self isInto]) to = [NSIndexPath indexPathForItem:to.item - 1 inSection:to.section];
  if (!drop) proposal = table ? [[UITableViewDropProposal alloc] initWithDropOperation:UIDropOperationMove intent:UITableViewDropIntentInsertAtDestinationIndexPath] : (id)[[UICollectionViewDropProposal alloc] initWithDropOperation:UIDropOperationMove intent:UICollectionViewDropIntentInsertAtDestinationIndexPath];
  else if (table) proposal = [drop respondsToSelector:@selector(tableView:dropSessionDidUpdate:withDestinationIndexPath:)] ? [drop tableView:T dropSessionDidUpdate:s withDestinationIndexPath:to] : [[UITableViewDropProposal alloc] initWithDropOperation:s.localDragSession && from ? UIDropOperationMove : UIDropOperationCopy intent:UITableViewDropIntentUnspecified];
  else proposal = [drop respondsToSelector:@selector(collectionView:dropSessionDidUpdate:withDestinationIndexPath:)] ? [drop collectionView:C dropSessionDidUpdate:s withDestinationIndexPath:to] : [[UICollectionViewDropProposal alloc] initWithDropOperation:from ? UIDropOperationMove : UIDropOperationCopy intent:UICollectionViewDropIntentUnspecified];
  UIDropOperation o = ((UIDropProposal *)proposal).operation;
  BOOL at = [self isAt], works = o == UIDropOperationCopy || o == UIDropOperationMove;
  BOOL open = at && o == UIDropOperationMove && from;
  if (open && !gap) { gap = table ? [T simGapFrom:from] : [C simGapFrom:from]; if (gap) to = table ? [T simGapTo:p] : [C simGapTo:p]; }
  else if (!open && gap) [self closeGap:YES];
  [self mark:works && !gap ? to : nil at:at];
  return proposal;
}
- (BOOL)isAt { return !proposal ? NO : table ? ((UITableViewDropProposal *)proposal).intent == UITableViewDropIntentInsertAtDestinationIndexPath || ((UITableViewDropProposal *)proposal).intent == UITableViewDropIntentAutomatic : ((UICollectionViewDropProposal *)proposal).intent == UICollectionViewDropIntentInsertAtDestinationIndexPath; }
- (BOOL)isInto { return !proposal ? NO : table ? ((UITableViewDropProposal *)proposal).intent == UITableViewDropIntentInsertIntoDestinationIndexPath : ((UICollectionViewDropProposal *)proposal).intent == UICollectionViewDropIntentInsertIntoDestinationIndexPath; }
- (void)closeGap:(BOOL)animated {
  if (!gap) return;
  gap = NO;
  void (^close)(void) = ^{ if (self->table) [(UITableView *)self->list simGapClose]; else [(UICollectionView *)self->list simGapClose]; };
  if (animated) close(); else [UIView performWithoutAnimation:close];
}
// A line where something from elsewhere would go, or a highlight on the item that would take it.
- (void)mark:(NSIndexPath *)p at:(BOOL)at {
  UIView *cell = p && [self isInto] ? [self cellAt:p] : nil;
  if (cell != lit) { [(UITableViewCell *)lit setHighlighted:NO]; [(UITableViewCell *)cell setHighlighted:YES]; lit = cell; }
  if (!p || !at) { [line removeFromSuperview]; line = nil; return; }
  BOOL end = p.item >= [self countIn:p.section];
  if (end && !p.item) { [line removeFromSuperview]; line = nil; return; }
  CGRect r = [self rectAt:end ? [NSIndexPath indexPathForItem:p.item - 1 inSection:p.section] : p];
  BOOL row = table || r.size.width > list.bounds.size.width * 0.6;
  if (!line) { line = [UIView new]; line.userInteractionEnabled = NO; line.backgroundColor = list.tintColor; line.layer.zPosition = 3; [list addSubview:line]; }
  line.frame = row ? CGRectMake(r.origin.x, (end ? CGRectGetMaxY(r) : r.origin.y) - 1, r.size.width, 2) : CGRectMake((end ? CGRectGetMaxX(r) + 3 : r.origin.x - 5), r.origin.y, 2, r.size.height);
}
- (void)dropInteraction:(UIDropInteraction *)i sessionDidExit:(id<UIDropSession>)s {
  dropping = NO;
  [self closeGap:YES]; [self mark:nil at:NO];
  if (!ASK(drop, dropSessionDidExit:)) return;
  if (table) [drop tableView:T dropSessionDidExit:s]; else [drop collectionView:C dropSessionDidExit:s];
}
- (void)dropInteraction:(UIDropInteraction *)i performDrop:(id<UIDropSession>)s {
  dropping = NO;
  [self closeGap:NO]; [self mark:nil at:NO];
  SIMDropCoordinator *k = [SIMDropCoordinator new];
  NSMutableArray *a = [NSMutableArray new];
  for (UIDragItem *x in s.items) { SIMDropItem *d = [SIMDropItem new]; d.dragItem = x; d.sourceIndexPath = SourceOf(s, list, x); d.previewSize = [SIMDragging.current cardFor:x].bounds.size; [a addObject:d]; }
  k.items = a; k.destinationIndexPath = to; k.proposal = proposal; k.session = s; k.list = list;
  // A table whose data source moves rows does that itself, also with a drop delegate.
  NSIndexPath *own = a.count == 1 ? [a.firstObject sourceIndexPath] : nil;
  BOOL moves = table && own && to && [(UIDropProposal *)proposal operation] == UIDropOperationMove && [(id)proposal intent] == UITableViewDropIntentInsertAtDestinationIndexPath
      && to.row < [T numberOfRowsInSection:to.section] + (to.section != own.section)
      && ASK(T.dataSource, moveRowAtIndexPath:toIndexPath:) && (!ASK(T.dataSource, canMoveRowAtIndexPath:) || [T.dataSource tableView:T canMoveRowAtIndexPath:own]);
  if (!drop || moves) {
    NSIndexPath *from = [a.firstObject sourceIndexPath];
    if (!from || !to) return;
    if (![from isEqual:to]) {
      if (table) { [T.dataSource tableView:T moveRowAtIndexPath:from toIndexPath:to]; [T moveRowAtIndexPath:from toIndexPath:to]; }
      else { [C.dataSource collectionView:C moveItemAtIndexPath:from toIndexPath:to]; if (![C.dataSource isKindOfClass:[UICollectionViewDiffableDataSource class]]) [C moveItemAtIndexPath:from toIndexPath:to]; }
    }
    [k dropItem:s.items[0] toItemAtIndexPath:to];
  } else if (table) [drop tableView:T performDropWithCoordinator:k];
  else [drop collectionView:C performDropWithCoordinator:k];
}
- (void)dropInteraction:(UIDropInteraction *)i sessionDidEnd:(id<UIDropSession>)s {
  if (!ASK(drop, dropSessionDidEnd:)) return;
  if (table) [drop tableView:T dropSessionDidEnd:s]; else [drop collectionView:C dropSessionDidEnd:s];
}
@end

#define LIST(Class, Kind) @implementation Class (UIDragAndDrop) \
- (id<Class##DragDelegate>)dragDelegate { SIMListDrags *d = [SIMListDrags of:self make:NO]; return d ? d->drag : nil; } \
- (void)setDragDelegate:(id<Class##DragDelegate>)x { SIMListDrags *d = [SIMListDrags of:self make:YES]; d->drag = x; [d install]; } \
- (id<Class##DropDelegate>)dropDelegate { SIMListDrags *d = [SIMListDrags of:self make:NO]; return d ? d->drop : nil; } \
- (void)setDropDelegate:(id<Class##DropDelegate>)x { SIMListDrags *d = [SIMListDrags of:self make:YES]; d->drop = x; [d install]; } \
- (BOOL)dragInteractionEnabled { SIMListDrags *d = [SIMListDrags of:self make:NO]; return !d || !d->off; } \
- (void)setDragInteractionEnabled:(BOOL)e { SIMListDrags *d = [SIMListDrags of:self make:YES]; d->off = !e; [d install]; } \
- (BOOL)hasActiveDrag { SIMListDrags *d = [SIMListDrags of:self make:NO]; return d && d->dragging; } \
- (BOOL)hasActiveDrop { SIMListDrags *d = [SIMListDrags of:self make:NO]; return d && d->dropping; }
LIST(UITableView, row)
@end
LIST(UICollectionView, item)
- (UICollectionViewReorderingCadence)reorderingCadence { SIMListDrags *d = [SIMListDrags of:self make:NO]; return d ? d->cadence : 0; }
- (void)setReorderingCadence:(UICollectionViewReorderingCadence)c { [SIMListDrags of:self make:YES]->cadence = c; }
@end
