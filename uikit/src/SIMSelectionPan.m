#import "UIKitPrivate.h"
#import "SIMSelectionPan.h"

// Two fingers over a list, or one over the circles while it is edited, pick everything from the first row to the one under the
// finger. Rows that the finger leaves again go back to what they were. Held near the top or bottom,
// they scroll the list.
@implementation SIMSelectionPan {
  __weak UIScrollView<SIMSelectsMany> *_list;
  NSIndexPath *_first;
  NSMutableSet<NSIndexPath *> *_turned;
  CGPoint _start;  // where the fingers came down: the pan only begins some way further on
  NSTimeInterval _last;
  BOOL _picks, _asked, _may, _running;
}
- (instancetype)initWithList:(UIScrollView<SIMSelectsMany> *)list {
  if ((self = [super initWithTarget:self action:@selector(simMoved)])) _list = list;
  return self;
}
- (void)reset { [super reset]; _asked = NO; }
- (void)touchesBegan:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  [super touchesBegan:t withEvent:e];
  if (self.state == UIGestureRecognizerStatePossible) _start = [self locationInView:_list];
}
- (BOOL)decide {
  if (_asked) return _may;
  _asked = YES; _may = NO;
  CGPoint p = _start;
  if (self.numberOfTouches < 2 && !(_list.simPicksMany && [_list simOverCircle:p])) return NO;
  _first = [_list simPathAt:p];
  return _may = _first && [_list simAskBegin:_first];
}
- (void)simMoved {
  UIScrollView<SIMSelectsMany> *list = _list;
  if (self.state == UIGestureRecognizerStateBegan) {
    _running = YES;
    [list simBegan:_first];
    _turned = [NSMutableSet new];
    _picks = ![list simPicked:_first];
  }
  if (!_running) return;
  if (self.state == UIGestureRecognizerStateBegan || self.state == UIGestureRecognizerStateChanged) {
    NSIndexPath *now = [list simPathAt:[self locationInView:list]];
    if (now && list.simPicksMany) [self simReach:now];
  } else if (self.state >= UIGestureRecognizerStateEnded) {
    _running = NO; _first = nil; _turned = nil;
    [list simEnded];
  }
}
// As fast as a row that is dragged to the edge scrolls its list.
- (void)simTick:(NSTimeInterval)now {
  [super simTick:now];
  UIScrollView<SIMSelectsMany> *list = _list;
  if (!_running || !list.simPicksMany) { _last = 0; return; }
  CGFloat dt = _last > 0 ? MIN(0.05, now - _last) : 0, h = list.bounds.size.height, y = [self locationInView:list].y - list.bounds.origin.y;
  _last = now;
  UIEdgeInsets i = list.adjustedContentInset;
  CGFloat over = MIN(0, y - i.top - 50) + MAX(0, y - (h - i.bottom - 50));
  CGFloat most = MAX(-i.top, list.contentSize.height + i.bottom - h), was = list.contentOffset.y;
  CGFloat at = MAX(-i.top, MIN(most, was + MAX(-50, MIN(50, over)) * 10 * dt));
  if (at == was) return;
  list.contentOffset = CGPointMake(list.contentOffset.x, at);
  NSIndexPath *p = [list simPathAt:[self locationInView:list]];
  if (p) [self simReach:p];
}
- (void)simReach:(NSIndexPath *)now {
  UIScrollView<SIMSelectsMany> *list = _list;
  BOOL down = [_first compare:now] != NSOrderedDescending;
  NSIndexPath *a = down ? _first : now, *b = down ? now : _first;
  NSMutableOrderedSet<NSIndexPath *> *all = [NSMutableOrderedSet new];
  for (NSInteger s = a.section; s <= b.section; s++) {
    NSInteger last = s == b.section ? b.item : [list simCountIn:s] - 1;
    for (NSInteger i = s == a.section ? a.item : 0; i <= last; i++) [all addObject:[NSIndexPath indexPathForItem:i inSection:s]];
  }
  for (NSIndexPath *p in [_turned.allObjects sortedArrayUsingSelector:@selector(compare:)]) if (![all containsObject:p]) { [_turned removeObject:p]; if ([list simPicked:p] == _picks) [list simToggle:p]; }
  for (NSIndexPath *p in all) if (![_turned containsObject:p] && [list simPicked:p] != _picks) { [list simToggle:p]; if ([list simPicked:p] == _picks) [_turned addObject:p]; }
}
@end
