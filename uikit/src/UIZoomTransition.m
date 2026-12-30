#import <objc/runtime.h>
#import "UIZoomTransition.h"
#import "UIKitPrivate.h"

static const NSTimeInterval kZoom = 0.45;

@implementation UIZoomTransitionInteractionContext { @package CGPoint _at; CGVector _speed; BOOL _will; }
- (CGPoint)location { return _at; }
- (CGVector)velocity { return _speed; }
- (BOOL)willBegin { return _will; }
@end
@implementation UIZoomTransitionAlignmentRectContext { @package UIView *_source; UIViewController *_page; }
- (UIView *)sourceView { return _source; }
- (UIViewController *)zoomedViewController { return _page; }
@end
@implementation UIZoomTransitionSourceViewProviderContext { @package UIViewController *_from, *_page; }
- (UIViewController *)sourceViewController { return _from; }
- (UIViewController *)zoomedViewController { return _page; }
@end
@implementation UIZoomTransitionOptions
- (id)copyWithZone:(NSZone *)z {
  UIZoomTransitionOptions *o = [UIZoomTransitionOptions new];
  o.interactiveDismissShouldBegin = _interactiveDismissShouldBegin; o.alignmentRectProvider = _alignmentRectProvider;
  o.dimmingColor = _dimmingColor; o.dimmingVisualEffect = _dimmingVisualEffect;
  return o;
}
@end
@implementation UIViewControllerTransition { @package UIZoomTransitionOptions *_options; UIView *(^_provider)(UIZoomTransitionSourceViewProviderContext *); UIModalTransitionStyle _style; }
+ (instancetype)simStyle:(UIModalTransitionStyle)s { UIViewControllerTransition *t = [[self alloc] simInit]; t->_style = s; return t; }
- (instancetype)simInit { return [super init]; }
+ (instancetype)zoomWithOptions:(UIZoomTransitionOptions *)o sourceViewProvider:(UIView *(^)(UIZoomTransitionSourceViewProviderContext *))p {
  UIViewControllerTransition *t = [[self alloc] simInit];
  t->_options = [o copy]; t->_provider = [p copy];
  return t;
}
+ (instancetype)coverVerticalTransition { return [self simStyle:UIModalTransitionStyleCoverVertical]; }
+ (instancetype)flipHorizontalTransition { return [self simStyle:UIModalTransitionStyleFlipHorizontal]; }
+ (instancetype)crossDissolveTransition { return [self simStyle:UIModalTransitionStyleCrossDissolve]; }
+ (instancetype)partialCurlTransition { return [self simStyle:UIModalTransitionStylePartialCurl]; }
@end

@implementation SIMZoom {

  __weak UIViewController *_page;
  UIPanGestureRecognizer *_pan;
  id<UIViewControllerContextTransitioning> _context;
  UIView *_card, *_dim, *_picture, *_big;
  __weak UIView *_source;
  CGRect _small, _align;     // the source, and what of the page lies over it
  CGFloat _corner, _alpha;
  BOOL _opens;
  CGPoint _grip;             // where the finger holds the card, from its middle
}
+ (SIMZoom *)zoomFor:(UIViewController *)c {
  if (!c.preferredTransition || !c.preferredTransition->_provider) return nil;
  SIMZoom *z = objc_getAssociatedObject(c, _cmd);
  if (!z) { z = [SIMZoom new]; z->_page = c; objc_setAssociatedObject(c, _cmd, z, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
  return z;
}
- (id<UIViewControllerInteractiveTransitioning>)interactor { return _pulled ? self : nil; }
- (NSTimeInterval)transitionDuration:(id)c { return kZoom; }

// The page inside its card, both drawn at one scale. `at` is the card's rectangle in the container.
- (void)simPlace:(CGRect)at corner:(CGFloat)corner whole:(BOOL)whole {
  CGRect all = _card.superview.bounds, part = whole ? all : _align;
  CGFloat k = at.size.width / MAX(1, part.size.width);
  _card.frame = at;
  _card.layer.cornerRadius = corner;
  _big.transform = CGAffineTransformMakeScale(k, k);
  _big.center = CGPointMake((all.size.width / 2 - part.origin.x) * k, (all.size.height / 2 - part.origin.y) * k);
  _picture.frame = _card.bounds;
}
- (void)simClosed { [self simPlace:_small corner:_corner whole:NO]; _picture.alpha = 1; _dim.alpha = 0; }
- (void)simOpen { [self simPlace:_card.superview.bounds corner:0 whole:YES]; _picture.alpha = 0; _dim.alpha = 1; }

- (void)simSetUp:(id<UIViewControllerContextTransitioning>)x {
  UIViewController *page = _page, *from = [x viewControllerForKey:UITransitionContextFromViewControllerKey], *to = [x viewControllerForKey:UITransitionContextToViewControllerKey];
  UIViewControllerTransition *t = page.preferredTransition;
  UIView *all = x.containerView;
  _context = x;
  _opens = to == page;
  UIViewController *other = _opens ? from : to;
  if (!_opens) {
    UIView *under = [x viewForKey:UITransitionContextToViewKey];
    if (under) { under.frame = all.bounds; [all insertSubview:under atIndex:0]; [under layoutIfNeeded]; }
  }
  UIZoomTransitionSourceViewProviderContext *c = [UIZoomTransitionSourceViewProviderContext new];
  c->_from = [other isKindOfClass:UINavigationController.class] ? ((UINavigationController *)other).topViewController ?: other : other;
  c->_page = page;
  UIView *source = t->_provider(c);
  if (!source.window) source = nil;
  _source = source;
  CGRect b = all.bounds;
  _small = source ? [all convertRect:source.bounds fromView:source] : CGRectInset(b, b.size.width * 0.4, b.size.height * 0.4);
  if (_small.size.width < 1 || _small.size.height < 1) _small = CGRectInset(b, b.size.width * 0.4, b.size.height * 0.4);
  _corner = source.layer.cornerRadius;
  // The page's own part of the same shape, from the top, unless the app names one.
  _align = CGRectMake(0, 0, b.size.width, MIN(b.size.height, b.size.width * _small.size.height / _small.size.width));
  if (source && t->_options.alignmentRectProvider) {
    UIZoomTransitionAlignmentRectContext *a = [UIZoomTransitionAlignmentRectContext new];
    a->_source = source; a->_page = page;
    CGRect r = t->_options.alignmentRectProvider(a);
    if (!CGRectIsNull(r) && r.size.width > 0 && r.size.height > 0) _align = r;
  }
  _dim = [[UIView alloc] initWithFrame:b];
  _dim.backgroundColor = t->_options.dimmingColor ?: [UIColor colorWithWhite:0 alpha:0.2];
  _picture = source ? [source snapshotViewAfterScreenUpdates:YES] : [UIView new];
  _big = page.view;
  _card = [[UIView alloc] initWithFrame:b];
  _card.clipsToBounds = YES;
  _card.layer.cornerCurve = kCACornerCurveContinuous;
  _card.backgroundColor = _big.backgroundColor;
  [all addSubview:_dim];
  [all addSubview:_card];
  _big.transform = CGAffineTransformIdentity;
  _big.frame = b;
  [_card addSubview:_big];
  [_big layoutIfNeeded];
  [_card addSubview:_picture];
  _alpha = source.alpha;
  source.alpha = 0;
}
- (void)simFinish:(BOOL)done {
  id<UIViewControllerContextTransitioning> x = _context;
  if (!x) return;
  _source.alpha = _alpha;
  _big.transform = CGAffineTransformIdentity;
  _big.frame = x.containerView.bounds;
  BOOL stays = done == _opens;
  if (stays) [x.containerView addSubview:_big];
  [_card removeFromSuperview]; [_dim removeFromSuperview];
  _card = _dim = _picture = _big = nil; _context = nil; _pulled = NO;
  if (stays) [self simWatch];
  [x completeTransition:done];
}
- (void)simRun:(void (^)(void))change done:(BOOL)done {
  [UIView animateWithDuration:kZoom delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0 options:0 animations:change completion:^(BOOL f) { [self simFinish:done]; }];
}
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)x {
  [UIView performWithoutAnimation:^{ [self simSetUp:x]; if (self->_opens) [self simClosed]; else [self simOpen]; }];
  [self simRun:_opens ? ^{ [self simOpen]; } : ^{ [self simClosed]; } done:YES];
}

#pragma mark Pulling it back
- (void)simWatch {
  UIView *v = _page.view;
  if (_pan.view == v) return;
  _pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(simPull:)];
  _pan.delegate = self;
  [v addGestureRecognizer:_pan];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)o { return [o isKindOfClass:UIPanGestureRecognizer.class] && [o.view isKindOfClass:UIScrollView.class]; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  UIViewController *page = _page;
  CGPoint v = [_pan velocityInView:_pan.view], at = [_pan locationInView:_pan.view];
  BOOL down = v.y > fabs(v.x), side = v.x > fabs(v.y);
  BOOL can = (down || side) && !_context && (page.navigationController ? page.navigationController.topViewController == page && page.navigationController.viewControllers.count > 1 && !page.navigationItem.hidesBackButton : page.presentingViewController != nil && !page.presentedViewController);
  // A list that can still scroll back scrolls.
  for (UIView *s = [_pan.view hitTest:at withEvent:nil]; can && s && s != _pan.view.superview; s = s.superview) {
    UIScrollView *l = [s isKindOfClass:UIScrollView.class] ? (UIScrollView *)s : nil;
    if (!l.scrollEnabled) continue;
    if (down && l.contentOffset.y > -l.adjustedContentInset.top + 0.5) can = NO;
    if (side && l.contentOffset.x > -l.adjustedContentInset.left + 0.5) can = NO;
  }
  BOOL (^ask)(UIZoomTransitionInteractionContext *) = page.preferredTransition->_options.interactiveDismissShouldBegin;
  if (!ask || !(down || side) || _context) return can;
  UIZoomTransitionInteractionContext *c = [UIZoomTransitionInteractionContext new];
  c->_at = at; c->_speed = CGVectorMake(v.x, v.y); c->_will = can;
  return ask(c);
}
- (void)startInteractiveTransition:(id<UIViewControllerContextTransitioning>)x { [UIView performWithoutAnimation:^{ [self simSetUp:x]; [self simOpen]; }]; }
- (void)simPull:(UIPanGestureRecognizer *)g {
  UIViewController *page = _page;
  if (g.state == UIGestureRecognizerStateBegan) {
    _pulled = YES;
    if (page.navigationController) [page.navigationController popViewControllerAnimated:YES]; else [page dismissViewControllerAnimated:YES completion:nil];
    if (!_context) { _pulled = NO; return; }
    CGPoint at = [g locationInView:_card.superview];
    _grip = CGPointMake(at.x - CGRectGetMidX(_card.superview.bounds), at.y - CGRectGetMidY(_card.superview.bounds));
  }
  if (!_context || !_pulled) return;
  UIView *all = _card.superview;
  CGRect b = all.bounds;
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) {
    CGPoint d = [g translationInView:all];
    CGFloat far = MIN(1, hypot(d.x, d.y) / b.size.height * 1.6), k = 1 - 0.45 * far;
    CGPoint mid = CGPointMake(CGRectGetMidX(b) + d.x + _grip.x * (1 - k), CGRectGetMidY(b) + d.y + _grip.y * (1 - k));
    [UIView performWithoutAnimation:^{
      [self simPlace:CGRectMake(mid.x - b.size.width * k / 2, mid.y - b.size.height * k / 2, b.size.width * k, b.size.height * k) corner:MIN(40, 200 * far) whole:YES];
      self->_dim.alpha = 1 - 0.6 * far;
    }];
    [_context updateInteractiveTransition:far];
    return;
  }
  if (g.state != UIGestureRecognizerStateEnded && g.state != UIGestureRecognizerStateCancelled) return;
  CGPoint v = [g velocityInView:all], d = [g translationInView:all];
  BOOL leave = g.state == UIGestureRecognizerStateEnded && (d.x + d.y > 100 || v.x + v.y > 500) && v.x + v.y > -200;
  if (leave) [_context finishInteractiveTransition]; else [_context cancelInteractiveTransition];
  [self simRun:leave ? ^{ [self simClosed]; } : ^{ [self simOpen]; } done:leave];
}
@end

@implementation UIViewController (UIViewControllerTransition)
- (UIViewControllerTransition *)preferredTransition { return objc_getAssociatedObject(self, @selector(preferredTransition)); }
- (void)setPreferredTransition:(UIViewControllerTransition *)t {
  objc_setAssociatedObject(self, @selector(preferredTransition), t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  if (t && !t->_provider) self.modalTransitionStyle = t->_style;
}
@end
