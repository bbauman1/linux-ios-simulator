#import "SIMSwipe.h"

static UIFont *TitleFont(void) { return [UIFont systemFontOfSize:15 weight:UIFontWeightMedium]; }

@implementation UISwipeActionPullView
- (instancetype)initWithActions:(NSArray<UIContextualAction *> *)actions perform:(void (^)(UIContextualAction *, UIView *))perform {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  self.clipsToBounds = YES;
  // The first action sits at the edge.
  for (UIContextualAction *x in actions) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.backgroundColor = x.backgroundColor;
    [b setTitle:x.title forState:UIControlStateNormal];
    b.titleLabel.font = TitleFont();
    b.accessibilityLabel = x.title;
    if (x.image) {
      [b setTitle:nil forState:UIControlStateNormal];
      UIImageView *i = [[UIImageView alloc] initWithImage:x.image];
      i.tintColor = UIColor.whiteColor;
      i.contentMode = UIViewContentModeCenter;
      i.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
      i.frame = b.bounds;
      [b addSubview:i];
    }
    __weak UIButton *source = b;
    [b addAction:[UIAction actionWithHandler:^(UIAction *z) { perform(x, source); }] forControlEvents:UIControlEventTouchUpInside];
    [self insertSubview:b atIndex:0];
  }
  return self;
}
- (void)simPlaceIn:(CGRect)b swipe:(CGFloat)d {
  CGFloat s = fabs(d);
  self.frame = CGRectMake(d < 0 ? 0 : b.size.width - s, 0, s, b.size.height);
  NSArray<UIView *> *views = self.subviews;  // last action first
  CGFloat each = s / MAX(1, views.count);
  [views enumerateObjectsUsingBlock:^(UIView *v, NSUInteger i, BOOL *stop) { v.frame = CGRectMake((d < 0 ? views.count - 1 - i : i) * each, 0, each, b.size.height); }];
  [self simMirrorParts:views];
}
@end

@implementation SIMSwipeController {
  __weak UIScrollView<SIMSwipeOwner> *_owner;
  CGFloat _width, _start, _side;  // 1 for the trailing side, -1 for the leading one
  BOOL _full;
}
- (instancetype)initWithOwner:(UIScrollView<SIMSwipeOwner> *)o {
  if ((self = [super init])) {
    _owner = o;
    _pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panned:)];
    [o addGestureRecognizer:_pan];
  }
  return self;
}
- (BOOL)shouldBegin {
  CGPoint v = [_pan velocityInView:nil];
  v.x = [_owner simTrailing:v.x];
  if (fabs(v.x) <= fabs(v.y)) return NO;
  if (_open) return YES;
  UIView<SIMSwipeCell> *c = [_owner simSwipeCellAt:[_pan locationInView:_owner]];
  UISwipeActionsConfiguration *k = c ? [_owner simSwipeActionsFor:c leading:v.x > 0] : nil;
  if (!k.actions.count) return NO;
  [self take:c with:k];
  _side = v.x > 0 ? -1 : 1;
  return YES;
}
- (void)take:(UIView<SIMSwipeCell> *)c with:(UISwipeActionsConfiguration *)k {
  c.simActions = k.actions;
  [self setOpen:c];
  _full = k.performsFirstActionWithFullSwipe;
  CGFloat each = 74;  // measured on iOS 18 for "Delete"
  for (UIContextualAction *x in k.actions) if (!x.image && x.title) each = MAX(each, ceil([x.title sizeWithAttributes:@{NSFontAttributeName : TitleFont()}].width) + 12);
  _width = each * k.actions.count;
  _side = 1;
}
- (void)openCell:(UIView<SIMSwipeCell> *)c with:(UISwipeActionsConfiguration *)k {
  if (_open) [self close];
  if (!k.actions.count) return;
  [self take:c with:k];
  CGFloat to = _width;
  [UIView animateWithDuration:0.25 animations:^{ c.simSwipe = to; }];
}
- (void)panned:(UIPanGestureRecognizer *)g {
  if (!_open) return;
  if (g.state == UIGestureRecognizerStateBegan) _start = _open.simSwipe;
  CGFloat x = MAX(0, _side * (_start - [_owner simTrailing:[g translationInView:nil].x])), w = _open.bounds.size.width;
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) { _open.simSwipe = _side * x; return; }
  if (g.state != UIGestureRecognizerStateEnded) { [self close]; return; }
  CGFloat v = _side * [_owner simTrailing:[g velocityInView:nil].x];
  if (_full && x > w * 0.55) { [self perform:_open.simActions.firstObject from:_open]; return; }
  if (v > 200 || (x < _width / 2 && v > -200)) { [self close]; return; }
  UIView<SIMSwipeCell> *c = _open;
  CGFloat to = _side * _width;
  [UIView animateWithDuration:0.25 animations:^{ c.simSwipe = to; }];
}
- (void)close {
  UIView<SIMSwipeCell> *c = _open;
  [self setOpen:nil];
  [UIView animateWithDuration:0.25 animations:^{ c.simSwipe = 0; } completion:^(BOOL f) { if (c.simSwipe == 0) c.simActions = nil; }];
}
- (void)setOpen:(UIView<SIMSwipeCell> *)c {
  UIView *was = _open;
  if (c == was) return;
  _open = c;
  if (![_owner respondsToSelector:@selector(simSwiped:open:)]) return;
  if (was) [_owner simSwiped:was open:NO];
  if (c) [_owner simSwiped:c open:YES];
}
- (void)forget:(UIView *)c { if (c == _open) [self setOpen:nil]; }
- (void)perform:(UIContextualAction *)a from:(UIView *)source {
  UIView<SIMSwipeCell> *c = _open;
  if (a.style == UIContextualActionStyleDestructive) [UIView animateWithDuration:0.2 animations:^{ c.simSwipe = self->_side * c.bounds.size.width; }];
  __weak SIMSwipeController *me = self;
  a.simHandler(a, source, ^(BOOL ok) {
    SIMSwipeController *s = me;
    // Still shown: the row was not deleted.
    if (s && c && s->_open == c && [s->_owner simShowsCell:c]) [s close];
  });
}
@end
