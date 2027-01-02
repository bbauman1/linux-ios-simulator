// The hinge of a folding iPhone, and what its fold and its bar at the side take of a view. The sizes come from pictures of a catalog app by others
// (iPhone-Duo-by-Examples), and the angles at which the status changes are guesses. Nothing is measured on Apple's simulator yet.
#import "UIKitPrivate.h"

@implementation UIHinge
- (instancetype)initWithSimDegrees:(CGFloat)d {
  if ((self = [super init])) { _angle = d * M_PI / 180; _status = !SIMIsOpen() ? UIHingeStatusClosed : d < 170 ? UIHingeStatusPartiallyOpen : UIHingeStatusFullyOpen; }
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIHinge class]] && _angle == [o angle] && _status == [(UIHinge *)o status]; }
- (NSUInteger)hash { return (NSUInteger)(_angle * 1000) ^ _status; }
@end
@implementation UIHingeInteractionUpdate
- (instancetype)initWithSimHinge:(UIHinge *)h { if ((self = [super init])) _hinge = h; return self; }
@end

static NSHashTable<UIHingeInteraction *> *gInteractions;
@implementation UIHingeInteraction { void (^_handler)(UIHingeInteraction *, UIHingeInteractionUpdate *); UIHinge *_told; }
@synthesize view = _view;
- (instancetype)initWithUpdateHandler:(void (^)(UIHingeInteraction *, UIHingeInteractionUpdate *))h {
  if ((self = [super init])) {
    _handler = [h copy]; _enabled = YES;
    if (!gInteractions) gInteractions = [NSHashTable weakObjectsHashTable];
    [gInteractions addObject:self];
  }
  return self;
}
/// Tells the app if the hinge, or whether the view belongs to a window, is other than it heard last.
- (void)simTell {
  if (!_enabled) return;
  UIHinge *now = _view.window && SIMHinge() >= 0 ? [[UIHinge alloc] initWithSimDegrees:SIMHinge()] : nil;
  if (now == _told || [now isEqual:_told]) return;
  _told = now;
  _handler(self, [[UIHingeInteractionUpdate alloc] initWithSimHinge:now]);
}
- (void)setEnabled:(BOOL)e { _enabled = e; [self simTell]; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end
static void Tell(void) { for (UIHingeInteraction *i in gInteractions.allObjects) [i simTell]; }
/// Once a frame, for views that came to a window or left it.
void SIMHingeFrame(void) { if (gInteractions.count) Tell(); }
void SIMHingeMoved(void) {
  Tell();
  // UIKit lays views out again that read their regions. We don't keep which did.
  for (UIWindow *w in UIApplication.sharedApplication.windows) {
    NSMutableArray<UIView *> *views = [NSMutableArray arrayWithObject:w];
    while (views.count) { UIView *v = views.lastObject; [views removeLastObject]; [v setNeedsUpdateConstraints]; [v setNeedsLayout]; [views addObjectsFromArray:v.subviews]; }
  }
  [NSNotificationCenter.defaultCenter postNotificationName:@"UISimHingeMoved" object:nil];
}

@implementation UIViewReservedRegion
- (instancetype)initWithSimFrame:(CGRect)f margins:(UIEdgeInsets)m active:(BOOL)a { if ((self = [super init])) { _frame = f; _margins = m; _active = a; } return self; }
@end
@implementation UIView (UIReservedRegions)
- (NSArray *)reservedRegionsWithKind:(UIViewReservedRegionKind)k { return [self simReservedRegionsWithKind:k inactive:NO]; }
// The camera inside is missing, because we don't know its place.
- (NSArray *)simReservedRegionsWithKind:(UIViewReservedRegionKind)k inactive:(BOOL)inactive {
  if (!SIMIsOpen() || !self.window) return @[];
  CGSize s = SIMWindowBounds().size;
  BOOL divides = k == UIViewReservedRegionKindDivision, upright = s.width > s.height, active = !divides || SIMHinge() < 170;
  if (!active && !inactive) return @[];
  if (!divides && !SIMHasVerticalBar()) return @[];
  // 20 points on each side of the line where it folds, and the clock and the signals at the top of the bar (its height is a guess).
  CGRect r = !divides ? CGRectMake(s.width - 84, 0, 84, 112) : upright ? CGRectMake(s.width / 2 - 20, 0, 40, s.height) : CGRectMake(0, s.height / 2 - 20, s.width, 40);
  r = [self convertRect:r fromView:nil];
  if (!CGRectIntersectsRect(r, self.bounds)) return @[];
  UIEdgeInsets m = !divides ? UIEdgeInsetsZero : upright ? UIEdgeInsetsMake(0, 20, 0, 20) : UIEdgeInsetsMake(20, 0, 20, 0);
  return @[ [[UIViewReservedRegion alloc] initWithSimFrame:r margins:m active:active] ];
}
@end
