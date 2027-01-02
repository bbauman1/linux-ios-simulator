#import "UIKitPrivate.h"
#import "SIMSolver.h"

extern void SIMAddToPool(id) __asm__("objc_retainAutorelease");
// As on iOS, a new constraint lives until the turn ends, also when only a weak outlet gets it. The runtime gives a returned object that is on
// top of the pool to the caller instead, so something else goes on top.
static void KeepForTurn(id object) { SIMAddToPool(object); SIMAddToPool(NSNull.null); }

#pragma mark Expressions

// A linear expression over solver variables. Real constraints touch a handful
// of variables; nesting in fixed-frame views adds only constants.
typedef struct { int n; SIMTerm t[8]; double c; } Expr;
static Expr Constant(double c) { Expr e = {0}; e.c = c; return e; }
static Expr Variable(int32_t v) { Expr e = {0}; e.n = 1; e.t[0] = (SIMTerm){v, 1}; return e; }
static Expr Plus(Expr a, Expr b, double k) {
  a.c += b.c * k;
  for (int i = 0; i < b.n; i++) {
    int j = 0;
    while (j < a.n && a.t[j].var != b.t[i].var) j++;
    if (j == a.n) { NSCAssert(a.n < 8, @"Layout expression too long"); a.t[a.n++] = (SIMTerm){b.t[i].var, 0}; }
    a.t[j].coef += b.t[i].coef * k;
  }
  return a;
}
typedef struct { Expr x, y, w, h; } Box;  // in the layout root's coordinates

typedef NS_ENUM(int, GuideKind) { GuidePlain, GuideOffset, GuideSafeArea, GuideMargins, GuideScrollContent, GuideScrollFrame, GuideTop, GuideBottom, GuideKeyboard, GuideReadable };
@interface UILayoutGuide ()
@property(nonatomic) GuideKind simKind;
@property(nonatomic, weak) UIView *owningView;
@property(nonatomic) CGRect layoutFrame;
@end

@interface UIView (SIMGuideFrames)
- (CGRect)simGuideFrame:(GuideKind)kind or:(CGRect)solved;
@end

@interface NSLayoutConstraint () {
  SIM_SWIFT_HALF
 @public
  __weak UIView *_holder;
}
@property(nonatomic, weak) id firstItem, secondItem;
@property(nonatomic) NSLayoutAttribute firstAttribute, secondAttribute;
@property(nonatomic) NSLayoutRelation relation;
@property(nonatomic) CGFloat multiplier;
@end

static UIView *ViewOf(id item) { return [item isKindOfClass:[UILayoutGuide class]] ? ((UILayoutGuide *)item).owningView : item; }
static UIView *TopOf(UIView *v) { for (UIView *p; (p = v.simLayoutSuperview);) v = p; return v; }
// Whether the view, which has no constraints of its own, grows with a superview that has some.
static BOOL Grows(UIView *v) {
  UIViewAutoresizing m = v.autoresizingMask;
  if (!(m & (UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight))) return NO;
  SIMLayoutState *up = v.simLayoutSuperview.simLayoutIfLoaded;
  return up && !up->_translates;
}
// A view with a frame of its own is solved alone with all that is in it, up to the next such views, unless constraints reach into it
// from outside. So a new cell doesn't have the whole window solved again.
BOOL SIMSolveWhole;  // for a test: always the whole window
/// A list gives its cells their frames, and the keyboard a bar above it, also when their own code has switched its translatesAutoresizingMaskIntoConstraints off.
static BOOL IsPlaced(UIView *v) {
  UIView *list = v.superview;
  return list.simPlacesSubviews || ([v isKindOfClass:[UICollectionReusableView class]] && [list isKindOfClass:[UICollectionView class]]) || ([v isKindOfClass:[UITableViewCell class]] && [list isKindOfClass:[UITableView class]]);
}
static BOOL IsRoot(UIView *v) {
  if (!v.simLayoutSuperview) return YES;
  if (SIMSolveWhole) return NO;
  SIMLayoutState *s = v.simLayoutIfLoaded;
  return (!s || ((s->_translates || IsPlaced(v)) && !s->_crossed)) && !Grows(v);
}
static UIView *RootOf(UIView *v) { while (!IsRoot(v)) v = v.simLayoutSuperview; return v; }
static BOOL UsesLayout(UIView *v) {
  if (v.simLayoutIfLoaded) return YES;
  if ([v.class requiresConstraintBasedLayout]) return YES;
  for (UIView *c in v.subviews) if (UsesLayout(c)) return YES;
  return NO;
}
static void MarkRoot(UIView *r) {
  r.simLayout->_dirty = YES;
  UIView *top = r;
  for (UIView *v = r; v; v = v.simLayoutSuperview) { v.simWaits = YES; top = v; }
  top.simLayout->_changes++;
  top.simInsetsMoved = YES;
  [top.layer setNeedsLayout];
  [r.simLayoutSuperview simPartChanged:r];
}

#pragma mark Per-view state

@implementation SIMLayoutState
- (instancetype)init {
  if ((self = [super init])) {
    _constraints = [NSMutableArray new];
    _guides = [NSMutableArray new];
    _hugging[0] = _hugging[1] = UILayoutPriorityDefaultLow;
    _compression[0] = _compression[1] = UILayoutPriorityDefaultHigh;
    _translates = YES;
  }
  return self;
}
@end

#pragma mark Solving

@interface SIMLayoutPass : NSObject
@end
@implementation SIMLayoutPass {
  SIMSolver *_solver;
  NSMapTable *_boxes;    // view or guide -> NSValue of Box *
  NSMapTable *_content;  // scroll view -> Box * of its content area
  NSMutableIndexSet *_tied;  // the variables that a constraint of the app's speaks of
  NSMutableArray<NSMutableData *> *_storage;
  NSHashTable<UIView *> *_named;  // the views that a constraint mentions
  NSHashTable *_placed[2];  // the views and guides that a constraint gives a place, along each axis
  UIView *_root;
 @public
  NSMapTable<UIView *, NSValue *> *_safe, *_margins;  // the insets that this pass took views to have
}
- (instancetype)initWithRoot:(UIView *)root at:(CGPoint)at width:(Expr *)w height:(Expr *)h solver:(SIMSolver *)s {
  if ((self = [super init])) {
    _solver = s;
    _root = root;
    _boxes = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory capacity:32];
    _tied = [NSMutableIndexSet new];
    _content = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory capacity:4];
    _safe = [NSMapTable strongToStrongObjectsMapTable];
    _margins = [NSMapTable strongToStrongObjectsMapTable];
    Box b = {Constant(at.x), Constant(at.y), *w, *h};
    [self store:b for:root in:_boxes];
  }
  return self;
}
- (Box)store:(Box)b for:(id)key in:(NSMapTable *)t { [t setObject:[NSData dataWithBytes:&b length:sizeof b] forKey:key]; return b; }
- (void)add:(Expr)e rel:(SIMRelation)r priority:(double)p { SIMSolverAdd(_solver, e.t, e.n, e.c, r, p); }
- (Box)freeBox {
  Box b = {Variable(SIMSolverNewVariable(_solver)), Variable(SIMSolverNewVariable(_solver)),
           Variable(SIMSolverNewVariable(_solver)), Variable(SIMSolverNewVariable(_solver))};
  [self add:b.w rel:SIM_GE priority:1000];
  [self add:b.h rel:SIM_GE priority:1000];
  return b;
}
// With the superview's margins, a view is also as far in as those, where it reaches into them.
// A class with its own answer keeps it: cells that move aside to show buttons give the margins from before.
static BOOL OwnMargins(UIView *v) { return [v methodForSelector:@selector(layoutMargins)] != [UIView instanceMethodForSelector:@selector(layoutMargins)]; }
static UIEdgeInsets MarginsOf(UIView *v) { return OwnMargins(v) ? v.layoutMargins : v.simEffectiveMargins; }
static UIEdgeInsets MarginsIn(UIView *v, UIEdgeInsets s, BOOL up, CGRect f, CGRect b, UIEdgeInsets o) {
  UIEdgeInsets m = v.simOwnMargins;
  m = UIEdgeInsetsMake(m.top + s.top, m.left + s.left, m.bottom + s.bottom, m.right + s.right);
  if (!up) return m;
  return UIEdgeInsetsMake(MAX(m.top, o.top - (CGRectGetMinY(f) - CGRectGetMinY(b))), MAX(m.left, o.left - (CGRectGetMinX(f) - CGRectGetMinX(b))),
                          MAX(m.bottom, o.bottom - (CGRectGetMaxY(b) - CGRectGetMaxY(f))), MAX(m.right, o.right - (CGRectGetMaxX(b) - CGRectGetMaxX(f))));
}
static Box Inset(Box b, UIEdgeInsets i) {
  b.x.c += i.left; b.y.c += i.top; b.w.c -= i.left + i.right; b.h.c -= i.top + i.bottom;
  return b;
}
static Box Outset(Box b, UIEdgeInsets i) { return Inset(b, UIEdgeInsetsMake(-i.top, -i.left, -i.bottom, -i.right)); }
// Insets follow from where a view lies, which only the solution tells. So a pass starts from where views are, and another one
// follows if they end up with other insets.
- (UIEdgeInsets)safe:(UIView *)v {
  NSValue *n = [_safe objectForKey:v];
  if (!n) [_safe setObject:n = [NSValue valueWithUIEdgeInsets:v.safeAreaInsets] forKey:v];
  return n.UIEdgeInsetsValue;
}
- (UIEdgeInsets)margins:(UIView *)v {
  NSValue *n = [_margins objectForKey:v];
  if (!n) [_margins setObject:n = [NSValue valueWithUIEdgeInsets:MarginsOf(v)] forKey:v];
  return n.UIEdgeInsetsValue;
}
- (CGRect)placeOf:(UIView *)v {  // in its superview
  if (v == _root || ![self solves:v]) {
    CGPoint c = v.center, k = v.layer.anchorPoint;
    CGSize z = v.bounds.size;
    return CGRectMake(c.x - k.x * z.width, c.y - k.y * z.height, z.width, z.height);
  }
  CGRect f = [self frameOf:v], p = [self frameOf:v.simLayoutSuperview];
  return CGRectOffset(f, -p.origin.x, -p.origin.y);
}
- (CGRect)insideOf:(UIView *)v { return (CGRect){v.bounds.origin, [self placeOf:v].size}; }
- (UIEdgeInsets)solvedSafe:(UIView *)v {
  // A class with its own answer keeps it, as the one that holds a UIKit view between SwiftUI's bars.
  if (v == _root || [v methodForSelector:@selector(safeAreaInsets)] != [UIView instanceMethodForSelector:@selector(safeAreaInsets)]) return v.safeAreaInsets;
  return [v simSafeAreaAt:[self placeOf:v] in:[self insideOf:v.simLayoutSuperview] with:[self solvedSafe:v.simLayoutSuperview]];
}
- (UIEdgeInsets)solvedMargins:(UIView *)v {
  if (v == _root || OwnMargins(v)) return MarginsOf(v);
  UIEdgeInsets s = v.insetsLayoutMarginsFromSafeArea ? [self solvedSafe:v] : UIEdgeInsetsZero;
  return MarginsIn(v, s, v.preservesSuperviewLayoutMargins, [self placeOf:v], [self insideOf:v.simLayoutSuperview], v.preservesSuperviewLayoutMargins ? [self solvedMargins:v.simLayoutSuperview] : UIEdgeInsetsZero);
}
static BOOL Moved(NSMapTable<UIView *, NSValue *> *t, UIEdgeInsets (^now)(UIView *)) {
  BOOL moved = NO;
  for (UIView *v in t.keyEnumerator.allObjects) {
    UIEdgeInsets a = [t objectForKey:v].UIEdgeInsetsValue, b = now(v);
    if (fabs(a.top - b.top) < 0.1 && fabs(a.left - b.left) < 0.1 && fabs(a.bottom - b.bottom) < 0.1 && fabs(a.right - b.right) < 0.1) continue;
    [t setObject:[NSValue valueWithUIEdgeInsets:b] forKey:v];
    moved = YES;
  }
  return moved;
}
- (BOOL)insetsMoved {
  if (!_root.window) return NO;
  BOOL a = Moved(_safe, ^(UIView *v) { return [self solvedSafe:v]; }), b = Moved(_margins, ^(UIView *v) { return [self solvedMargins:v]; });
  return a || b;
}
// Only one flexible part takes all of the change. With several, the view keeps its place until its superview is resized.
static void Stretch(Expr *at, Expr *size, Expr whole, CGFloat now, BOOL before, BOOL inside, BOOL after) {
  if (!!before + !!inside + !!after != 1 || after || !whole.n) return;
  Expr *e = inside ? size : at;
  *e = Plus(*e, whole, 1);
  e->c -= now;
}
- (Box)box:(id)item {
  Box b;
  NSData *have = [_boxes objectForKey:item];
  if (have) { [have getBytes:&b length:sizeof b]; return b; }
  if ([item isKindOfClass:[UILayoutGuide class]]) {
    UILayoutGuide *g = item;
    UIView *v = g.owningView;
    switch (g.simKind) {
      case GuidePlain: case GuideOffset: b = [self freeBox]; break;
      case GuideSafeArea: b = Inset([self box:v], [self safe:v]); break;
      case GuideMargins: b = Inset([self box:v], [self margins:v]); break;
      case GuideReadable: {
        UIEdgeInsets i = [self margins:v];
        CGFloat more = MAX(0, (v.bounds.size.width - i.left - i.right - SIMReadableWidth()) / 2);
        i.left += more; i.right += more;
        b = Inset([self box:v], i);
        break;
      }
      case GuideKeyboard: {
        CGFloat up = SIMKeyboardOverlap(v), h = MAX(up, ((UIKeyboardLayoutGuide *)g).usesBottomSafeArea ? [self safe:v].bottom : 0);
        b = [self box:v]; b.y = Plus(Plus(b.y, b.h, 1), Constant(h), -1); b.h = Constant(h);
        break;
      }
      case GuideTop: b = [self box:v]; b.h = Constant([self safe:v].top); break;
      case GuideBottom: b = [self box:v]; b.y = Plus(Plus(b.y, b.h, 1), Constant([self safe:v].bottom), -1); b.h = Constant([self safe:v].bottom); break;
      case GuideScrollFrame: b = [self box:v]; break;
      case GuideScrollContent: b = [self content:v]; break;
    }
    return [self store:b for:item in:_boxes];
  }
  UIView *v = item;
  if (![self solves:v]) {
    Box p = Outset([self box:v.simLayoutSuperview], v.simLayoutSuperview == _root ? UIEdgeInsetsZero : v.simLayoutSuperview.alignmentRectInsets);
    CGRect f = v.frame;
    b = (Box){Plus(p.x, Constant(f.origin.x), 1), Plus(p.y, Constant(f.origin.y), 1), Constant(f.size.width), Constant(f.size.height)};
    // A view that stretches with its superview passes on what its own contents ask for, as the content of an effect view does.
    // One that keeps its distance to the far edge moves along.
    if (v.simLayoutSuperview.autoresizesSubviews) {
      UIViewAutoresizing m = v.autoresizingMask;
      CGSize z = v.simLayoutSuperview.bounds.size;
      Stretch(&b.x, &b.w, p.w, z.width, m & UIViewAutoresizingFlexibleLeftMargin, m & UIViewAutoresizingFlexibleWidth, m & UIViewAutoresizingFlexibleRightMargin);
      Stretch(&b.y, &b.h, p.h, z.height, m & UIViewAutoresizingFlexibleTopMargin, m & UIViewAutoresizingFlexibleHeight, m & UIViewAutoresizingFlexibleBottomMargin);
    }
    b = Inset(b, v.alignmentRectInsets);
  } else {
    b = [self freeBox];
    CGSize s = v.simLayoutIntrinsicSize;
    [self fit:b.w to:s.width view:v axis:UILayoutConstraintAxisHorizontal];
    [self fit:b.h to:s.height view:v axis:UILayoutConstraintAxisVertical];
    // Where no constraint gives a place, a view lies at its superview's corner.
    if (v.simLayoutSuperview) {
      Box p = Outset([self box:v.simLayoutSuperview], v.simLayoutSuperview == _root ? UIEdgeInsetsZero : v.simLayoutSuperview.alignmentRectInsets);
      if (![_placed[0] containsObject:v]) [self add:Plus(b.x, p.x, -1) rel:SIM_EQ priority:0.01];
      if (![_placed[1] containsObject:v]) [self add:Plus(b.y, p.y, -1) rel:SIM_EQ priority:0.01];
    }
  }
  return [self store:b for:v in:_boxes];
}
- (void)places:(id)item by:(NSLayoutAttribute)a {
  if (!item || a == NSLayoutAttributeNotAnAttribute || a == NSLayoutAttributeWidth || a == NSLayoutAttributeHeight) return;
  BOOL up = a == NSLayoutAttributeTop || a == NSLayoutAttributeBottom || a == NSLayoutAttributeCenterY || a == NSLayoutAttributeTopMargin || a == NSLayoutAttributeBottomMargin ||
            a == NSLayoutAttributeCenterYWithinMargins || a == NSLayoutAttributeFirstBaseline || a == NSLayoutAttributeLastBaseline;
  [_placed[up] addObject:item];
}
/// With no constraint and no size of its own, a view keeps the frame it was given.
- (BOOL)solves:(UIView *)v {
  if (v.translatesAutoresizingMaskIntoConstraints) return NO;
  if ([_named containsObject:v]) return YES;
  CGSize s = v.simLayoutIntrinsicSize;
  return s.width >= 0 || s.height >= 0;
}
- (void)fit:(Expr)e to:(CGFloat)size view:(UIView *)v axis:(UILayoutConstraintAxis)axis {
  if (size < 0) return;  // UIViewNoIntrinsicMetric
  e.c -= size;
  UILayoutPriority hug = [v contentHuggingPriorityForAxis:axis];
  // A label for several lines that has no text yet takes the width that others ask for just as strongly.
  if (axis == UILayoutConstraintAxisHorizontal && size == 0 && v.simWrapsText && hug > 1) hug -= 0.5;
  [self add:e rel:SIM_LE priority:hug];
  UILayoutPriority keep = [v contentCompressionResistancePriorityForAxis:axis];
  // Text that can wrap gives way to required widths, even when its own is required too.
  if (axis == UILayoutConstraintAxisHorizontal && v.simWrapsText) keep = MIN(keep, UILayoutPriorityRequired - 1);
  [self add:e rel:SIM_GE priority:keep];
}
// A scroll view's content starts at its own corner; the scroll offset doesn't take part.
- (Box)content:(UIView *)v {
  Box b;
  NSData *have = [_content objectForKey:v];
  if (have) { [have getBytes:&b length:sizeof b]; return b; }
  Box f = [self box:v];
  b = (Box){f.x, f.y, Variable(SIMSolverNewVariable(_solver)), Variable(SIMSolverNewVariable(_solver))};
  [self add:b.w rel:SIM_GE priority:1000];
  [self add:b.h rel:SIM_GE priority:1000];
  return [self store:b for:v in:_content];
}
// How far the scroll views around a view have moved it past something outside of them, which stays where it is.
static CGPoint Floating(UIView *v, UIView *outside) {
  CGPoint at = CGPointZero;
  UIView *up = v.simLayoutSuperview;
  if (!outside || outside == v || outside == up || outside.simLayoutSuperview == up || outside.simLayoutSuperview == v) return at;
  for (; up && up != outside; up = up.simLayoutSuperview) {
    if (![up isKindOfClass:[UIScrollView class]]) continue;
    if ([outside isDescendantOfView:up]) break;
    ((UIScrollView *)up).simHasPinned = YES;
    CGPoint o = ((UIScrollView *)up).contentOffset;
    at.x += o.x; at.y += o.y;
  }
  return up ? at : CGPointZero;
}
- (Expr)attribute:(NSLayoutAttribute)a of:(id)item other:(id)other flipped:(BOOL)flip {
  if (a == NSLayoutAttributeNotAnAttribute || !item) return Constant(0);
  BOOL size = a == NSLayoutAttributeWidth || a == NSLayoutAttributeHeight;
  // From its own subviews, a scroll view's edges mean its content's edges. Its center stays that of its frame.
  UIView *o = ViewOf(other);
  BOOL inside = [item isKindOfClass:[UIScrollView class]] && o && (o != item || other != item) && [o isDescendantOfView:item];
  BOOL center = a == NSLayoutAttributeCenterX || a == NSLayoutAttributeCenterY || a == NSLayoutAttributeCenterXWithinMargins || a == NSLayoutAttributeCenterYWithinMargins;
  Box b = inside && !size && !center ? [self content:item] : [self box:item];
  // What stays in place while the content moves, such as the safe area, is somewhere else in the content after each step.
  if ([item isKindOfClass:[UILayoutGuide class]] && !size && o) {
    UILayoutGuide *g = item;
    UIScrollView *s = (id)g.owningView;
    if (g.simKind != GuidePlain && g.simKind != GuideScrollContent && [s isKindOfClass:[UIScrollView class]] && o != s && [o isDescendantOfView:s]) {
      s.simHasPinned = YES;
      CGPoint at = s.contentOffset;
      b.x.c += at.x; b.y.c += at.y;
    }
  }
  if (!size && o) {
    CGPoint at = Floating(o, ViewOf(item));
    b.x.c += at.x; b.y.c += at.y;
  }
  if (a >= NSLayoutAttributeLeftMargin && [item isKindOfClass:[UIView class]]) b = Inset(b, [self margins:item]);
  UIView *v = [item isKindOfClass:[UIView class]] ? item : nil;
  if (flip) switch (a) {
    case NSLayoutAttributeLeading: case NSLayoutAttributeLeadingMargin: return Plus(Constant(0), Plus(b.x, b.w, 1), -1);
    case NSLayoutAttributeTrailing: case NSLayoutAttributeTrailingMargin: return Plus(Constant(0), b.x, -1);
    case NSLayoutAttributeCenterX: case NSLayoutAttributeCenterXWithinMargins: return Plus(Constant(0), Plus(b.x, b.w, 0.5), -1);
    default: break;
  }
  switch (a) {
    case NSLayoutAttributeLeft: case NSLayoutAttributeLeading: case NSLayoutAttributeLeftMargin: case NSLayoutAttributeLeadingMargin: return b.x;
    case NSLayoutAttributeRight: case NSLayoutAttributeTrailing: case NSLayoutAttributeRightMargin: case NSLayoutAttributeTrailingMargin: return Plus(b.x, b.w, 1);
    case NSLayoutAttributeTop: case NSLayoutAttributeTopMargin: return b.y;
    case NSLayoutAttributeBottom: case NSLayoutAttributeBottomMargin: return Plus(b.y, b.h, 1);
    case NSLayoutAttributeWidth: return b.w;
    case NSLayoutAttributeHeight: return b.h;
    case NSLayoutAttributeCenterX: case NSLayoutAttributeCenterXWithinMargins: return Plus(b.x, b.w, 0.5);
    case NSLayoutAttributeCenterY: case NSLayoutAttributeCenterYWithinMargins: return Plus(b.y, b.h, 0.5);
    case NSLayoutAttributeFirstBaseline: case NSLayoutAttributeLastBaseline: {
      // Counted from the center, a baseline stays right when the height is still to be found.
      CGFloat below = 0;
      if ([v simBaseline:&below last:a == NSLayoutAttributeLastBaseline]) return Plus(Plus(b.y, b.h, 0.5), Constant(below), 1);
      if (a == NSLayoutAttributeFirstBaseline) return Plus(b.y, Constant(v ? v.simFirstBaseline : 0), 1);
      return Plus(Plus(b.y, b.h, 1), Constant(v ? v.simLastBaseline : 0), -1);
    }
    case NSLayoutAttributeNotAnAttribute: break;
  }
  return Constant(0);
}
static BOOL Upright(NSLayoutAttribute a) {
  switch (a) {
    case NSLayoutAttributeTop: case NSLayoutAttributeBottom: case NSLayoutAttributeHeight: case NSLayoutAttributeCenterY: case NSLayoutAttributeLastBaseline: case NSLayoutAttributeFirstBaseline:
    case NSLayoutAttributeTopMargin: case NSLayoutAttributeBottomMargin: case NSLayoutAttributeCenterYWithinMargins: return YES;
    default: return NO;
  }
}
static int Rivals(NSLayoutConstraint *c, NSArray<NSLayoutConstraint *> *all, NSMutableString *to, int before) {
  int n = 0;
  for (NSLayoutConstraint *o in all) {
    if (o == c || o.priority < 1000 || Upright(o.firstAttribute) != Upright(c.firstAttribute)) continue;
    if (o.firstItem != c.firstItem && (!c.secondItem || o.firstItem != c.secondItem) && (!o.secondItem || (o.secondItem != c.firstItem && o.secondItem != c.secondItem))) continue;
    if (before + n >= 8) break;
    [to appendFormat:@"\n    %@ %@", before + n ? @"   " : @"with", o];
    n++;
  }
  return n;
}
// Says once for each constraint that it doesn't fit, with the required ones along the same axis that have to do with its views.
static void Complain(NSLayoutConstraint *c) {
  static NSMutableSet *said;
  if (!said) said = [NSMutableSet new];
  NSString *what = c.description;
  if ([said containsObject:what] || said.count > 500) return;
  [said addObject:what];
  NSMutableString *s = [NSMutableString stringWithFormat:@"[UIKit] Unable to simultaneously satisfy constraints. Ignoring %@", what];
  int others = 0;
  for (UIView *v = c->_holder; v; v = v.simLayoutSuperview) {
    SIMLayoutState *state = v.simLayoutIfLoaded;
    if (state) others += Rivals(c, state->_constraints, s, others);
  }
  for (id item in @[ c.firstItem ?: NSNull.null, c.secondItem ?: NSNull.null ]) {
    UIView *v = item == NSNull.null ? nil : ViewOf(item);
    SIMLayoutState *state = v && v != c->_holder && ![c->_holder isDescendantOfView:v] ? v.simLayoutIfLoaded : nil;
    if (state) others += Rivals(c, state->_constraints, s, others);
  }
  fprintf(stderr, "%s\n", s.UTF8String);
}
static BOOL Directional(NSLayoutAttribute a) { return a == NSLayoutAttributeLeading || a == NSLayoutAttributeTrailing || a == NSLayoutAttributeLeadingMargin || a == NSLayoutAttributeTrailingMargin; }
- (void)addConstraint:(NSLayoutConstraint *)c {
  if (!c.firstItem || (c.secondAttribute != NSLayoutAttributeNotAnAttribute && !c.secondItem)) return;
  // From right to left, places count from the right: the leading edge of one is the constant before the leading edge of the other.
  BOOL flip = (Directional(c.firstAttribute) || Directional(c.secondAttribute)) && c->_holder.simRTL;
  Expr e = [self attribute:c.firstAttribute of:c.firstItem other:c.secondItem flipped:flip];
  e = Plus(e, [self attribute:c.secondAttribute of:c.secondItem other:c.firstItem flipped:flip], -c.multiplier);
  e.c -= c.constant;
  for (int i = 0; i < e.n; i++) if (e.t[i].coef != 0) [_tied addIndex:(NSUInteger)e.t[i].var];
  if (!SIMSolverAdd(_solver, e.t, e.n, e.c, (SIMRelation)c.relation, c.priority))
    Complain(c);
}
- (double)value:(Expr)e {
  double v = e.c;
  for (int i = 0; i < e.n; i++) v += e.t[i].coef * SIMSolverValue(_solver, e.t[i].var);
  return v;
}
- (CGRect)rect:(Box)b { return CGRectMake([self value:b.x], [self value:b.y], [self value:b.w], [self value:b.h]); }

static void Collect(UIView *v, NSMutableArray *constraints, NSMutableArray<UIView *> *views) {
  SIMLayoutState *s = v.simLayoutIfLoaded;
  if (s) { [views addObject:v]; [constraints addObjectsFromArray:s->_constraints]; }
  for (UIView *c in v.subviews) if (!IsRoot(c)) Collect(c, constraints, views);
}
/// Returns the views taking part, with everything added and solved.
- (NSArray<UIView *> *)run {
  NSMutableArray *cs = [NSMutableArray new], *views = [NSMutableArray new];
  Collect(_root, cs, views);
  _placed[0] = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
  _placed[1] = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
  for (NSLayoutConstraint *c in cs) {
    [self places:c.firstItem by:c.firstAttribute];
    [self places:c.secondItem by:c.secondAttribute];
  }
  _named = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
  for (NSLayoutConstraint *c in cs) for (UIView *v in @[ ViewOf(c.firstItem) ?: _root, ViewOf(c.secondItem) ?: _root ]) [_named addObject:v];
  // Required ones first, so that the solver can say which one doesn't fit.
  for (int required = 1; required >= 0; required--)
    for (NSLayoutConstraint *c in cs) if ((c.priority >= 1000) == required) [self addConstraint:c];
  for (UIView *v in views) if (!v.translatesAutoresizingMaskIntoConstraints && v != _root) [self box:v];
  SIMSolverSolve(_solver);
  return views;
}
- (CGRect)rectOf:(id)item { return [self rect:[self box:item]]; }
- (CGRect)frameOf:(UIView *)v { return [self rect:v == _root ? [self box:v] : Outset([self box:v], v.alignmentRectInsets)]; }
- (BOOL)contentSize:(CGSize *)out of:(UIView *)v {
  NSData *d = [_content objectForKey:v];
  if (!d) return NO;
  Box b;
  [d getBytes:&b length:sizeof b];
  // Constraints to the left and top alone say nothing about the size: the app's own stays, along each axis.
  BOOL w = [_tied containsIndex:(NSUInteger)b.w.t[0].var], h = [_tied containsIndex:(NSUInteger)b.h.t[0].var];
  if (w) out->width = [self value:b.w];
  if (h) out->height = [self value:b.h];
  return w || h;
}
@end

// Halfway goes up, also where the sums before it have lost their last digit.
static CGFloat Pixel(CGFloat v) { CGFloat s = UIScreen.mainScreen.scale; return floor(v * s + 0.5 + 1e-6) / s; }

// Insets that a solution depends on.
@interface SIMReadInsets : NSObject { @public __weak UIView *_view; BOOL _margins; UIEdgeInsets _used, _seen; }
@end
@implementation SIMReadInsets
- (UIEdgeInsets)now { UIView *v = _view; return !v ? _seen : _margins ? MarginsOf(v) : v.safeAreaInsets; }
@end
@interface UIView ()
- (void)simSolve;
@end
@implementation UIView (SIMLayoutEngine)
- (BOOL)simPlacesSubviews { return NO; }
- (SIMLayoutState *)simLayout {
  if (!self.simLayoutIfLoaded) {
    SIMLayoutState *state = [SIMLayoutState new];
    // Measured on iOS 18.0 and 27.2: these keep their own height, and the first five their width too. So they don't fill a SwiftUI page that wraps one.
    static NSArray<Class> *own; static dispatch_once_t once;
    dispatch_once(&once, ^{
      own = @[UISwitch.class, UIStepper.class, UIActivityIndicatorView.class, UIPickerView.class, UIColorWell.class,
              UIPageControl.class, UISlider.class, UIProgressView.class, UISegmentedControl.class, UISearchBar.class, UIToolbar.class, UINavigationBar.class, UITabBar.class];
    });
    for (NSUInteger i = 0; i < own.count; i++) {
      if (![self isKindOfClass:own[i]]) continue;
      state->_hugging[1] = UILayoutPriorityDefaultHigh;
      if (i < 5) state->_hugging[0] = UILayoutPriorityDefaultHigh;
      break;
    }
    self.simLayoutIfLoaded = state;
  }
  return self.simLayoutIfLoaded;
}
- (void)simPartChanged:(UIView *)part {}
- (void)simMarkLayoutDirty {
  UIView *r = RootOf(self), *up = self.simLayoutSuperview;
  MarkRoot(r);
  SIMLayoutState *s = self.simLayoutIfLoaded;
  if (r == self && up && s && s->_used) MarkRoot(RootOf(up));  // constraints outside may name it too
}
- (void)simLayoutJoined:(UIView *)v {
  if (!UsesLayout(v)) return;
  if (!IsRoot(v)) { [self simMarkLayoutDirty]; return; }
  // What was solved before still holds, wherever the view is now. Only its insets may be others.
  SIMLayoutState *s = v.simLayoutIfLoaded;
  if (!s || !s->_alone || s->_dirty) { MarkRoot(v); }
  UIView *top = self;
  for (UIView *p = self; p; p = p.simLayoutSuperview) { if (v.simWaits) p.simWaits = YES; if (v.simReads) p.simReads = YES; top = p; }
  if (v.simReads) top.simInsetsMoved = YES;
  if (v.simReads || v.simWaits) [top.layer setNeedsLayout];
}
- (void)simLayoutMaskChanged {
  SIMLayoutState *up = self.simLayoutSuperview.simLayoutIfLoaded;
  if (!up || up->_translates || !UsesLayout(self)) return;
  MarkRoot(RootOf(self.simLayoutSuperview));
  if (IsRoot(self)) MarkRoot(self);
}
- (NSUInteger)simLayoutChanges { return TopOf(self).simLayout->_changes; }
- (UIEdgeInsets)simEffectiveMargins {
  UIView *up = self.preservesSuperviewLayoutMargins ? self.simLayoutSuperview : nil;
  // A view that wasn't placed yet lies at the top left corner, under the status bar, only by chance.
  BOOL safe = self.insetsLayoutMarginsFromSafeArea && !CGSizeEqualToSize(self.bounds.size, CGSizeZero);
  return MarginsIn(self, safe ? self.safeAreaInsets : UIEdgeInsetsZero, up != nil, self.frame, up.bounds, up ? MarginsOf(up) : UIEdgeInsetsZero);
}
- (CGSize)simLayoutIntrinsicSize { return self.intrinsicContentSize; }
- (CGFloat)simFirstBaseline { UIView *v = self.viewForFirstBaselineLayout; return !v || v == self || ![v isDescendantOfView:self] ? 0 : CGRectGetMinY([self convertRect:v.bounds fromView:v]) + v.simFirstBaseline; }
- (CGFloat)simLastBaseline { UIView *v = self.viewForLastBaselineLayout; return !v || v == self || ![v isDescendantOfView:self] ? 0 : self.bounds.size.height - CGRectGetMaxY([self convertRect:v.bounds fromView:v]) + v.simLastBaseline; }
- (BOOL)simBaseline:(CGFloat *)below last:(BOOL)last { return NO; }
- (BOOL)simSetLayoutWidth:(CGFloat)w { return NO; }
- (CGFloat)simGivenWidth { return 0; }
- (BOOL)simWrapsText { return NO; }

static void UpdateConstraints(UIView *v) {
  for (UIView *c in v.subviews) if (!IsRoot(c)) UpdateConstraints(c);
  // Every view is asked once, without having to ask for it: many make or choose their constraints there.
  SIMLayoutState *s = v.simLayoutIfLoaded;
  if (!(s && s->_wasAsked) && [v methodForSelector:@selector(updateConstraints)] != [UIView instanceMethodForSelector:@selector(updateConstraints)]) {
    s = v.simLayout; s->_wasAsked = YES; s->_needsUpdate = YES;
  }
  [v updateConstraintsIfNeeded];
}
static BOOL Near(UIEdgeInsets a, UIEdgeInsets b) { return fabs(a.top - b.top) < 0.1 && fabs(a.left - b.left) < 0.1 && fabs(a.bottom - b.bottom) < 0.1 && fabs(a.right - b.right) < 0.1; }
static void Read(NSMapTable<UIView *, NSValue *> *used, BOOL margins, NSMutableArray<SIMReadInsets *> *into) {
  for (UIView *v in used) {
    SIMReadInsets *r = [SIMReadInsets new];
    r->_view = v; r->_margins = margins; r->_used = [used objectForKey:v].UIEdgeInsetsValue; r->_seen = r.now;
    [into addObject:r];
  }
}
static void LookAtInsets(UIView *v) {
  if (!v.simReads) return;
  SIMLayoutState *s = v.simLayoutIfLoaded;
  BOOL changed = NO;
  if (s) for (SIMReadInsets *r in s->_read) {
    UIEdgeInsets now = r.now;
    if (Near(now, r->_seen)) continue;
    r->_seen = now;
    changed |= !Near(now, r->_used);  // the solution may have known it before the views moved
  }
  if (changed && IsRoot(v)) MarkRoot(v);
  for (UIView *c in v.subviews) LookAtInsets(c);
}
static void SolveInside(UIView *v) {
  if (!v.simWaits) return;
  v.simWaits = NO;
  SIMLayoutState *s = v.simLayoutIfLoaded;
  if (s && s->_dirty) { if (IsRoot(v)) [v simSolve]; else s->_dirty = NO; }
  for (UIView *c in v.subviews) SolveInside(c);
}
/// Solves what changed in the window. Each view then moves its own
/// subviews in layoutSubviews, so animating layoutIfNeeded works.
- (void)simSolveIfNeeded {
  UIView *top = TopOf(self);
  for (int i = 0; i < 4 && (top.simWaits || top.simInsetsMoved); i++) {
    if (top.simInsetsMoved) { top.simInsetsMoved = NO; if (top.window) LookAtInsets(top); }
    SolveInside(top);
  }
}
// Edges round to whole pixels of the window, so how far a root lies between two pixels counts.
static CGPoint OffPixel(UIView *root) {
  CGPoint at = CGPointZero;
  for (UIView *v = root, *up; (up = v.simLayoutSuperview); v = up) { CGPoint o = v.frame.origin; at.x += o.x; at.y += o.y; }
  at.x -= Pixel(at.x); at.y -= Pixel(at.y);
  return CGPointMake(fabs(at.x) < 1e-6 ? 0 : at.x, fabs(at.y) < 1e-6 ? 0 : at.y);
}
- (void)simInsetsMayMove { TopOf(self).simInsetsMoved = YES; }
- (void)simLookAtPlace {
  SIMLayoutState *s = self.simLayoutIfLoaded;
  if (!s || !s->_alone || s->_dirty || !self.simLayoutSuperview) return;
  CGPoint now = OffPixel(self);
  if ((fabs(now.x - s->_between.x) > 1e-3 || fabs(now.y - s->_between.y) > 1e-3) && IsRoot(self)) MarkRoot(self);
}
- (void)simSolve {
  UIView *root = self;
  SIMLayoutState *rs = root.simLayout;
  UpdateConstraints(root);
  BOOL moved = NO;
  CGPoint at = rs->_between = OffPixel(root);
  // Again when a label that wraps learns its width, or a view with margins leaves the bars' area.
  NSMapTable *safe = nil, *margins = nil;
  for (int round = 0; round < 4; round++) {
    rs->_dirty = NO;
    SIMSolver *solver = SIMSolverCreate();
    Expr w = Constant(root.bounds.size.width), h = Constant(root.bounds.size.height);
    SIMLayoutPass *pass = [[SIMLayoutPass alloc] initWithRoot:root at:at width:&w height:&h solver:solver];
    if (safe) { pass->_safe = safe; pass->_margins = margins; }
    NSArray<UIView *> *views = [pass run];
    BOOL again = NO;
    for (UIView *v in views)
      if (!v.translatesAutoresizingMaskIntoConstraints) again |= [v simSetLayoutWidth:[pass rectOf:v].size.width];
    again |= [pass insetsMoved];
    safe = pass->_safe; margins = pass->_margins;
    for (UIView *v in views) v.simLayout->_alone = v == root;
    if (!again || round == 3)
      for (UIView *v in views) {
        SIMLayoutState *s = v.simLayout;
        CGRect mine = [pass frameOf:v];
        for (UILayoutGuide *g in s->_guides) { CGRect f = [pass rectOf:g]; g.layoutFrame = CGRectOffset(f, -mine.origin.x, -mine.origin.y); }
        CGSize content = [v isKindOfClass:[UIScrollView class]] ? ((UIScrollView *)v).contentSize : CGSizeZero;
        if ([v isKindOfClass:[UIScrollView class]] && [pass contentSize:&content of:v]) ((UIScrollView *)v).contentSize = content;
        if (v == root || ![pass solves:v]) { s->_hasSolved = NO; continue; }
        // Round edges, not sizes, so neighbours still touch.
        CGRect p = [pass frameOf:v.simLayoutSuperview];
        CGFloat x0 = Pixel(mine.origin.x) - Pixel(p.origin.x), y0 = Pixel(mine.origin.y) - Pixel(p.origin.y);
        CGFloat x1 = Pixel(CGRectGetMaxX(mine)) - Pixel(p.origin.x), y1 = Pixel(CGRectGetMaxY(mine)) - Pixel(p.origin.y);
        s->_solved = CGRectMake(x0, y0, MAX(0, x1 - x0), MAX(0, y1 - y0));
        s->_hasSolved = YES;
        if (![v simIsAt:s->_solved]) { moved = YES; [v.simLayoutSuperview.layer setNeedsLayout]; }
      }
    SIMSolverFree(solver);
    if (!again) break;
  }
  rs->_alone = YES;
  NSMutableArray *read = safe.count || margins.count ? [NSMutableArray new] : nil;
  if (read) { Read(safe, NO, read); Read(margins, YES, read); }
  rs->_read = read;
  if (read) for (UIView *v = root; v; v = v.simLayoutSuperview) v.simReads = YES;
  if (moved) TopOf(root).simInsetsMoved = YES;
}
- (BOOL)simIsAt:(CGRect)f {
  CGSize s = self.bounds.size;
  CGPoint a = self.layer.anchorPoint, c = self.center;
  return fabs(s.width - f.size.width) < 1e-6 && fabs(s.height - f.size.height) < 1e-6 &&
         fabs(c.x - (f.origin.x + a.x * f.size.width)) < 1e-6 && fabs(c.y - (f.origin.y + a.y * f.size.height)) < 1e-6;
}
- (void)simApplySolvedFrames {
  for (UIView *v in self.subviews) {
    SIMLayoutState *s = v.simLayoutIfLoaded;
    if (!s || !s->_hasSolved || s->_translates || [v simIsAt:s->_solved]) continue;
    // Through bounds and center, so a transform on the view is left alone.
    CGRect b = v.bounds, f = s->_solved;
    CGPoint a = v.layer.anchorPoint;
    b.size = f.size;
    v.bounds = b;
    v.center = CGPointMake(f.origin.x + a.x * f.size.width, f.origin.y + a.y * f.size.height);
  }
}
// Constraints that reach outside a view being removed go with it.
- (void)simDropOutsideConstraints {
  for (UIView *p = self.simLayoutSuperview; p; p = p.simLayoutSuperview) {
    SIMLayoutState *s = p.simLayoutIfLoaded;
    for (NSLayoutConstraint *c in s ? [s->_constraints copy] : @[]) {
      UIView *a = ViewOf(c.firstItem), *b = ViewOf(c.secondItem);
      if ((a && [a isDescendantOfView:self]) || (b && [b isDescendantOfView:self])) c.active = NO;
    }
  }
}
@end

#pragma mark Constraint

@implementation NSLayoutConstraint
+ (instancetype)constraintWithItem:(id)a attribute:(NSLayoutAttribute)aa relatedBy:(NSLayoutRelation)r toItem:(id)b attribute:(NSLayoutAttribute)ba multiplier:(CGFloat)m constant:(CGFloat)c {
  NSLayoutConstraint *n = [self new];
  n.firstItem = a; n.firstAttribute = aa; n.relation = r; n.secondItem = b;
  n.secondAttribute = b ? ba : NSLayoutAttributeNotAnAttribute;
  n.multiplier = m;
  n->_constant = c;
  KeepForTurn(n);
  return n;
}
- (instancetype)init { if ((self = [super init])) { _priority = UILayoutPriorityRequired; _multiplier = 1; } return self; }
+ (void)activateConstraints:(NSArray *)cs { for (NSLayoutConstraint *c in cs) c.active = YES; }
+ (void)deactivateConstraints:(NSArray *)cs { for (NSLayoutConstraint *c in cs) c.active = NO; }
- (void)setConstant:(CGFloat)c { if (c == _constant) return; _constant = c; [_holder simMarkLayoutDirty]; }
- (void)setPriority:(UILayoutPriority)p { if (p == _priority) return; _priority = p; [_holder simMarkLayoutDirty]; }
- (BOOL)isActive { return _holder != nil; }
- (void)setActive:(BOOL)on {
  if (on == self.isActive) return;
  if (!on) { [_holder removeConstraint:self]; return; }
  UIView *a = ViewOf(self.firstItem), *b = ViewOf(self.secondItem), *common = a;
  if (b) while (common && ![b isDescendantOfView:common]) common = common.superview;
  if (!common) [NSException raise:NSGenericException format:@"Unable to activate constraint with anchors %@ and %@ because they have no common ancestor", self.firstItem, self.secondItem];
  [common addConstraint:self];
}
- (NSString *)description {
  static NSString *const names[] = {@"-", @"left", @"right", @"top", @"bottom", @"leading", @"trailing", @"width", @"height", @"centerX", @"centerY", @"lastBaseline", @"firstBaseline"};
  NSString *(^name)(NSLayoutAttribute) = ^(NSLayoutAttribute x) { return x < 13 ? names[x] : @"margin"; };
  NSString *(^item)(id) = ^(id x) { NSString *said = [x isKindOfClass:[UIView class]] ? ((UIView *)x).accessibilityIdentifier : ((UILayoutGuide *)x).identifier;
    return [NSString stringWithFormat:@"%@:%p%@", NSStringFromClass([x class]), x, said.length ? [NSString stringWithFormat:@" '%@'", said] : @""]; };
  NSString *rhs = self.secondItem ? [NSString stringWithFormat:@"%g*%@.%@ + ", self.multiplier, item(self.secondItem), name(self.secondAttribute)] : @"";
  return [NSString stringWithFormat:@"<NSLayoutConstraint %@ %@.%@ %@ %@%g @%g>", self.identifier ?: @"", item(self.firstItem), name(self.firstAttribute),
                                    self.relation == 0 ? @"==" : self.relation < 0 ? @"<=" : @">=", rhs, self.constant, self.priority];
}
@end

#pragma mark Anchors

@interface NSLayoutAnchor () {
 @public
  __strong id _item;
  NSLayoutAttribute _attribute;
}
@end
/// The anchors of a view that somebody still holds: asking twice gives the same one, which SnapKit counts on.
@interface SIMAnchors : NSObject {
 @public
  __weak NSLayoutAnchor *_held[NSLayoutAttributeCenterYWithinMargins + 1];
}
@end
@implementation SIMAnchors
@end
static id Anchor(Class c, id item, NSLayoutAttribute a) {
  static char key;
  SIMAnchors *all = objc_getAssociatedObject(item, &key);
  if (!all) objc_setAssociatedObject(item, &key, all = [SIMAnchors new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  NSLayoutAnchor *x = all->_held[a];
  if (!x) x = [c new], x->_item = item, x->_attribute = a, all->_held[a] = x;
  return x;
}
static id AnchorOf(id item, NSLayoutAttribute a) {
  if (!item || a == NSLayoutAttributeNotAnAttribute) return nil;
  if (a == NSLayoutAttributeWidth || a == NSLayoutAttributeHeight) return Anchor([NSLayoutDimension class], item, a);
  return Anchor(Upright(a) ? [NSLayoutYAxisAnchor class] : [NSLayoutXAxisAnchor class], item, a);
}
@implementation NSLayoutConstraint (SIMAnchors)
- (NSLayoutAnchor *)firstAnchor { return AnchorOf(self.firstItem, self.firstAttribute); }
- (NSLayoutAnchor *)secondAnchor { return AnchorOf(self.secondItem, self.secondAttribute); }
@end
// The distance is the size of a guide between the two.
static NSLayoutDimension *Between(NSLayoutAnchor *a, NSLayoutAnchor *b, BOOL side) {
  UIView *v = ViewOf(a->_item), *w = ViewOf(b->_item), *up = v;
  while (up && ![w isDescendantOfView:up]) up = up.superview;
  if (!up) [NSException raise:NSGenericException format:@"The views of the two anchors have no parent in common"];
  UILayoutGuide *g = [UILayoutGuide new];
  g.simKind = GuideOffset;
  [up addLayoutGuide:g];
  NSLayoutAnchor *from = side ? (NSLayoutAnchor *)g.leftAnchor : (NSLayoutAnchor *)g.topAnchor, *to = side ? (NSLayoutAnchor *)g.rightAnchor : (NSLayoutAnchor *)g.bottomAnchor;
  [NSLayoutConstraint activateConstraints:@[ [NSLayoutConstraint constraintWithItem:g attribute:from->_attribute relatedBy:NSLayoutRelationEqual toItem:a->_item attribute:a->_attribute multiplier:1 constant:0],
                                             [NSLayoutConstraint constraintWithItem:g attribute:to->_attribute relatedBy:NSLayoutRelationEqual toItem:b->_item attribute:b->_attribute multiplier:1 constant:0] ]];
  return side ? g.widthAnchor : g.heightAnchor;
}
@implementation NSLayoutAnchor
- (id)item { return _item; }
- (NSString *)name { return [NSString stringWithFormat:@"%@.%d", [_item class], (int)_attribute]; }
- (NSLayoutConstraint *)to:(NSLayoutAnchor *)o rel:(NSLayoutRelation)r m:(CGFloat)m c:(CGFloat)c {
  return [NSLayoutConstraint constraintWithItem:_item attribute:_attribute relatedBy:r toItem:o ? o->_item : nil
                                      attribute:o ? o->_attribute : NSLayoutAttributeNotAnAttribute multiplier:m constant:c];
}
- (NSLayoutConstraint *)constraintEqualToAnchor:(NSLayoutAnchor *)a { return [self to:a rel:NSLayoutRelationEqual m:1 c:0]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToAnchor:(NSLayoutAnchor *)a { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:1 c:0]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToAnchor:(NSLayoutAnchor *)a { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:1 c:0]; }
- (NSLayoutConstraint *)constraintEqualToAnchor:(NSLayoutAnchor *)a constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationEqual m:1 c:c]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToAnchor:(NSLayoutAnchor *)a constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:1 c:c]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToAnchor:(NSLayoutAnchor *)a constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:1 c:c]; }
@end
@implementation NSLayoutXAxisAnchor
- (NSLayoutDimension *)anchorWithOffsetToAnchor:(NSLayoutXAxisAnchor *)o { return Between(self, o, YES); }
- (NSLayoutConstraint *)constraintEqualToSystemSpacingAfterAnchor:(NSLayoutXAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationEqual m:1 c:8 * m]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToSystemSpacingAfterAnchor:(NSLayoutXAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:1 c:8 * m]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToSystemSpacingAfterAnchor:(NSLayoutXAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:1 c:8 * m]; }
@end
@implementation NSLayoutYAxisAnchor
- (NSLayoutDimension *)anchorWithOffsetToAnchor:(NSLayoutYAxisAnchor *)o { return Between(self, o, NO); }
- (NSLayoutConstraint *)constraintEqualToSystemSpacingBelowAnchor:(NSLayoutYAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationEqual m:1 c:8 * m]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToSystemSpacingBelowAnchor:(NSLayoutYAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:1 c:8 * m]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToSystemSpacingBelowAnchor:(NSLayoutYAxisAnchor *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:1 c:8 * m]; }
@end
@implementation NSLayoutDimension
- (NSLayoutConstraint *)constraintEqualToConstant:(CGFloat)c { return [self to:nil rel:NSLayoutRelationEqual m:1 c:c]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToConstant:(CGFloat)c { return [self to:nil rel:NSLayoutRelationGreaterThanOrEqual m:1 c:c]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToConstant:(CGFloat)c { return [self to:nil rel:NSLayoutRelationLessThanOrEqual m:1 c:c]; }
- (NSLayoutConstraint *)constraintEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationEqual m:m c:0]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:m c:0]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:m c:0]; }
- (NSLayoutConstraint *)constraintEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationEqual m:m c:c]; }
- (NSLayoutConstraint *)constraintGreaterThanOrEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationGreaterThanOrEqual m:m c:c]; }
- (NSLayoutConstraint *)constraintLessThanOrEqualToAnchor:(NSLayoutDimension *)a multiplier:(CGFloat)m constant:(CGFloat)c { return [self to:a rel:NSLayoutRelationLessThanOrEqual m:m c:c]; }
@end

#define X(name, attr) - (NSLayoutXAxisAnchor *)name { return Anchor([NSLayoutXAxisAnchor class], self, attr); }
#define Y(name, attr) - (NSLayoutYAxisAnchor *)name { return Anchor([NSLayoutYAxisAnchor class], self, attr); }
#define D(name, attr) - (NSLayoutDimension *)name { return Anchor([NSLayoutDimension class], self, attr); }
#define ANCHORS \
  X(leadingAnchor, NSLayoutAttributeLeading) X(trailingAnchor, NSLayoutAttributeTrailing) X(leftAnchor, NSLayoutAttributeLeft) \
  X(rightAnchor, NSLayoutAttributeRight) X(centerXAnchor, NSLayoutAttributeCenterX) Y(topAnchor, NSLayoutAttributeTop) \
  Y(bottomAnchor, NSLayoutAttributeBottom) Y(centerYAnchor, NSLayoutAttributeCenterY) D(widthAnchor, NSLayoutAttributeWidth) D(heightAnchor, NSLayoutAttributeHeight)

@implementation UILayoutGuide { SIM_SWIFT_HALF }
// The view's own guides follow its size and insets right away, also in the first viewWillLayoutSubviews.
- (CGRect)layoutFrame { UIView *v = _owningView; return v ? [v simGuideFrame:_simKind or:_layoutFrame] : _layoutFrame; }
- (instancetype)init { if ((self = [super init])) _identifier = @""; return self; }
ANCHORS
@end

// The one tracking guide is the keyboard's, which never floats: it touches every edge but the top, always.
@implementation UITrackingLayoutGuide { NSMutableDictionary<NSNumber *, NSArray *> *_near, *_away; }
static BOOL AtEdge(NSDirectionalRectEdge e) { return !(e & NSDirectionalRectEdgeTop); }
- (void)simSet:(NSArray<NSLayoutConstraint *> *)c in:(NSMutableDictionary *)d edge:(NSDirectionalRectEdge)e on:(BOOL)on {
  for (NSLayoutConstraint *old in d[@(e)]) if (![c containsObject:old]) old.active = NO;
  d[@(e)] = [c copy];
  for (NSLayoutConstraint *n in c) n.active = on;
}
- (void)setConstraints:(NSArray *)c activeWhenNearEdge:(NSDirectionalRectEdge)e { if (!_near) _near = [NSMutableDictionary new]; [self simSet:c in:_near edge:e on:AtEdge(e)]; }
- (void)setConstraints:(NSArray *)c activeWhenAwayFromEdge:(NSDirectionalRectEdge)e { if (!_away) _away = [NSMutableDictionary new]; [self simSet:c in:_away edge:e on:!AtEdge(e)]; }
- (NSArray *)constraintsActiveWhenNearEdge:(NSDirectionalRectEdge)e { return _near[@(e)] ?: @[]; }
- (NSArray *)constraintsActiveWhenAwayFromEdge:(NSDirectionalRectEdge)e { return _away[@(e)] ?: @[]; }
- (void)removeAllTrackedConstraints {
  for (NSDictionary *d in @[ _near ?: @{}, _away ?: @{} ]) for (NSArray *a in d.allValues) for (NSLayoutConstraint *c in a) c.active = NO;
  _near = _away = nil;
}
@end
@implementation UIKeyboardLayoutGuide
- (instancetype)init { if ((self = [super init])) _usesBottomSafeArea = YES; return self; }
- (void)setUsesBottomSafeArea:(BOOL)u { _usesBottomSafeArea = u; [self.owningView setNeedsLayout]; }
@end

#pragma mark UIView

const CGSize UILayoutFittingCompressedSize = {0, 0}, UILayoutFittingExpandedSize = {10000, 10000};

@implementation UIView (UIViewAutoLayout)
ANCHORS
Y(firstBaselineAnchor, NSLayoutAttributeFirstBaseline)
Y(lastBaselineAnchor, NSLayoutAttributeLastBaseline)
- (UIEdgeInsets)alignmentRectInsets { return UIEdgeInsetsZero; }
- (BOOL)translatesAutoresizingMaskIntoConstraints { SIMLayoutState *s = self.simLayoutIfLoaded; return !s || s->_translates; }
- (void)setTranslatesAutoresizingMaskIntoConstraints:(BOOL)t {
  SIMLayoutState *s = self.simLayout;
  if (t != s->_translates) MarkRoot(RootOf(self));  // before and after, because this can make it one that is solved alone
  s->_translates = t;
  [self simMarkLayoutDirty];
  if (t) for (UIView *c in self.subviews) if (IsRoot(c) && c.simLayoutIfLoaded) MarkRoot(c);
}
- (NSArray *)constraints { SIMLayoutState *s = self.simLayoutIfLoaded; return s ? [s->_constraints copy] : @[]; }
- (void)addConstraint:(NSLayoutConstraint *)c {
  if (c->_holder == self) return;
  [c->_holder removeConstraint:c];
  [self.simLayout->_constraints addObject:c];
  c->_holder = self;
  for (id item in @[ c.firstItem ?: self, c.secondItem ?: self ]) {
    UIView *v = ViewOf(item);
    v.simLayout->_used = YES;
    // The views between are no longer solved alone. For a guide, that includes the view that has it.
    if (v != self) for (UIView *p = item == v ? v.simLayoutSuperview : v; p && p != self; p = p.simLayoutSuperview) p.simLayout->_crossed = YES;
  }
  [self simMarkLayoutDirty];
}
- (BOOL)hasAmbiguousLayout { return NO; }
- (void)exerciseAmbiguityInLayout {}
- (NSArray *)constraintsAffectingLayoutForAxis:(UILayoutConstraintAxis)axis {
  NSMutableArray *found = [NSMutableArray new];
  for (UIView *v = self; v; v = v.simLayoutSuperview) for (NSLayoutConstraint *c in v.constraints) {
    if (!c.active || (c.firstItem != self && c.secondItem != self)) continue;
    NSLayoutAttribute a = c.firstItem == self ? c.firstAttribute : c.secondAttribute;
    BOOL up = a == NSLayoutAttributeTop || a == NSLayoutAttributeBottom || a == NSLayoutAttributeHeight || a == NSLayoutAttributeCenterY || a == NSLayoutAttributeFirstBaseline || a == NSLayoutAttributeLastBaseline
        || a == NSLayoutAttributeTopMargin || a == NSLayoutAttributeBottomMargin || a == NSLayoutAttributeCenterYWithinMargins;
    if (up == (axis == UILayoutConstraintAxisVertical)) [found addObject:c];
  }
  return found;
}
- (void)addConstraints:(NSArray *)cs { for (id c in cs) [self addConstraint:c]; }
- (void)removeConstraint:(NSLayoutConstraint *)c {
  if (c->_holder != self) return;
  NSLayoutConstraint *keep = c;
  keep->_holder = nil;
  [self.simLayout->_constraints removeObjectIdenticalTo:keep];
  [self simMarkLayoutDirty];
}
- (void)removeConstraints:(NSArray *)cs { for (id c in cs) [self removeConstraint:c]; }
- (UILayoutPriority)contentHuggingPriorityForAxis:(UILayoutConstraintAxis)a { return self.simLayout->_hugging[a]; }
- (void)setContentHuggingPriority:(UILayoutPriority)p forAxis:(UILayoutConstraintAxis)a { self.simLayout->_hugging[a] = p; [self simMarkLayoutDirty]; }
- (UILayoutPriority)contentCompressionResistancePriorityForAxis:(UILayoutConstraintAxis)a { return self.simLayout->_compression[a]; }
- (void)setContentCompressionResistancePriority:(UILayoutPriority)p forAxis:(UILayoutConstraintAxis)a { self.simLayout->_compression[a] = p; [self simMarkLayoutDirty]; }
- (void)updateConstraints {}
- (void)setNeedsUpdateConstraints { self.simLayout->_needsUpdate = YES; [self simMarkLayoutDirty]; }
- (BOOL)needsUpdateConstraints { SIMLayoutState *s = self.simLayoutIfLoaded; return s && s->_needsUpdate; }
- (void)updateConstraintsIfNeeded {
  SIMLayoutState *s = self.simLayoutIfLoaded;
  if (!s || !s->_needsUpdate) return;
  s->_needsUpdate = NO;
  UIViewController *c = self.simViewController;
  __weak UIView *weak = self;
  void (^again)(void) = ^{ [weak setNeedsUpdateConstraints]; };
  if (c) SIMTrackModel(c, @selector(updateViewConstraints), ^{ [c updateViewConstraints]; }, again);
  else SIMTrackModel(self, @selector(updateConstraints), ^{ [self updateConstraints]; }, again);
}
- (NSArray *)layoutGuides {
  return [self.simLayout->_guides filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(UILayoutGuide *g, id b) { return g.simKind == GuidePlain; }]];
}
- (void)addLayoutGuide:(UILayoutGuide *)g { [g.owningView removeLayoutGuide:g]; g.owningView = self; [self.simLayout->_guides addObject:g]; [self simMarkLayoutDirty]; }
- (void)removeLayoutGuide:(UILayoutGuide *)g { if (g.owningView == self) { g.owningView = nil; [self.simLayout->_guides removeObjectIdenticalTo:g]; [self simMarkLayoutDirty]; } }
- (UILayoutGuide *)simGuide:(GuideKind)k name:(NSString *)name {
  SIMLayoutState *s = self.simLayout;
  for (UILayoutGuide *g in s->_guides) if (g.simKind == k) return g;
  UILayoutGuide *g = k == GuideKeyboard ? [UIKeyboardLayoutGuide new] : [UILayoutGuide new];
  g.simKind = k; g.identifier = name; g.owningView = self;
  [s->_guides addObject:g];
  return g;
}
@end
@implementation UIView (SIMGuideFrames)
- (CGRect)simGuideFrame:(GuideKind)k or:(CGRect)solved {
  UIEdgeInsets i;
  switch (k) {
    case GuideSafeArea: i = self.safeAreaInsets; break;
    case GuideMargins: case GuideReadable: i = MarginsOf(self); break;
    default: return solved;
  }
  CGRect b = self.bounds;
  if (k == GuideReadable) { CGFloat more = MAX(0, (b.size.width - i.left - i.right - SIMReadableWidth()) / 2); i.left += more; i.right += more; }
  return CGRectMake(b.origin.x + i.left, b.origin.y + i.top, MAX(0, b.size.width - i.left - i.right), MAX(0, b.size.height - i.top - i.bottom));
}
@end
@implementation UIView (SIMGuides)
- (UILayoutGuide *)safeAreaLayoutGuide { return [self simGuide:GuideSafeArea name:@"UIViewSafeAreaLayoutGuide"]; }
- (UIKeyboardLayoutGuide *)keyboardLayoutGuide { SIMFollowKeyboard(self); return (UIKeyboardLayoutGuide *)[self simGuide:GuideKeyboard name:@"UIKeyboardLayoutGuide"]; }
- (UILayoutGuide *)layoutMarginsGuide { return [self simGuide:GuideMargins name:@"UIViewLayoutMarginsGuide"]; }
- (UILayoutGuide *)readableContentGuide { return [self simGuide:GuideReadable name:@"UIViewReadableContentGuide"]; }
@end
@implementation UILayoutGuide (UILayoutSupport)
- (CGFloat)length { return self.simKind == GuideBottom ? self.owningView.safeAreaInsets.bottom : self.owningView.safeAreaInsets.top; }
@end
@implementation UIViewController (UILayoutSupport)
- (id<UILayoutSupport>)topLayoutGuide { return [self.view simGuide:GuideTop name:@"_UIViewControllerTop"]; }
- (id<UILayoutSupport>)bottomLayoutGuide { return [self.view simGuide:GuideBottom name:@"_UIViewControllerBottom"]; }
@end
@implementation UIScrollView (SIMGuides)
- (UILayoutGuide *)contentLayoutGuide { return [self simGuide:GuideScrollContent name:@"UIScrollView-contentLayoutGuide"]; }
- (UILayoutGuide *)frameLayoutGuide { return [self simGuide:GuideScrollFrame name:@"UIScrollView-frameLayoutGuide"]; }
@end

@implementation UIView (UIConstraintBasedLayoutFittingSize)
- (CGSize)systemLayoutSizeFittingSize:(CGSize)t {
  return [self systemLayoutSizeFittingSize:t withHorizontalFittingPriority:UILayoutPriorityFittingSizeLevel verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
}
- (CGSize)systemLayoutSizeFittingSize:(CGSize)t withHorizontalFittingPriority:(UILayoutPriority)hp verticalFittingPriority:(UILayoutPriority)vp {
  UpdateConstraints(self);
  CGSize out = CGSizeZero;
  NSMapTable<UIView *, NSNumber *> *before = [NSMapTable strongToStrongObjectsMapTable];
  for (int round = 0; round < 3; round++) {
    SIMSolver *s = SIMSolverCreate();
    Expr w = Variable(SIMSolverNewVariable(s)), h = Variable(SIMSolverNewVariable(s));
    SIMLayoutPass *p = [[SIMLayoutPass alloc] initWithRoot:self at:CGPointZero width:&w height:&h solver:s];
    [p add:w rel:SIM_GE priority:1000];
    [p add:h rel:SIM_GE priority:1000];
    Expr we = w, he = h;
    we.c = -t.width; he.c = -t.height;
    [p add:we rel:SIM_EQ priority:hp];
    [p add:he rel:SIM_EQ priority:vp];
    CGSize own = self.simLayoutIntrinsicSize;
    [p fit:w to:own.width view:self axis:UILayoutConstraintAxisHorizontal];
    [p fit:h to:own.height view:self axis:UILayoutConstraintAxisVertical];
    BOOL again = NO;
    for (UIView *v in [p run]) {
      if (v.translatesAutoresizingMaskIntoConstraints) continue;
      CGFloat had = v.simGivenWidth;
      again |= [v simSetLayoutWidth:[p rectOf:v].size.width];
      if (v.simGivenWidth != had && ![before objectForKey:v]) [before setObject:@(had) forKey:v];
    }
    out = CGSizeMake(SIMCeilToPixel([p value:w]), SIMCeilToPixel([p value:h]));
    SIMSolverFree(s);
    if (!again) break;
  }
  // This was a trial, so texts get their real widths back. Nothing asks for a layout: a view may measure
  // another one in its intrinsicContentSize, in the middle of a layout, which would then never end.
  for (UIView *v in before) [v simSetLayoutWidth:[before objectForKey:v].doubleValue];
  return out;
}
@end

#pragma mark Stack view

const CGFloat UIStackViewSpacingUseDefault = FLT_MAX, UIStackViewSpacingUseSystem = FLT_MIN;
@implementation UIStackView {
  NSMutableArray<UIView *> *_arranged;
  NSMutableArray<NSLayoutConstraint *> *_mine;
  NSMutableArray<UILayoutGuide *> *_gaps;
  NSMapTable<UIView *, NSNumber *> *_custom;
  NSArray<NSNumber *> *_hiddenBefore;
}
- (instancetype)initWithCoder:(NSCoder *)c { return [super initWithCoder:c]; }  // never nil, as Swift apps expect
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _arranged = [NSMutableArray new]; _mine = [NSMutableArray new]; _gaps = [NSMutableArray new];
    _custom = [NSMapTable weakToStrongObjectsMapTable];
  }
  return self;
}
- (instancetype)initWithArrangedSubviews:(NSArray *)vs {
  if ((self = [self initWithFrame:CGRectZero])) for (UIView *v in vs) [self addArrangedSubview:v];
  return self;
}
- (NSArray *)arrangedSubviews { return [_arranged copy]; }
- (void)addArrangedSubview:(UIView *)v { [self insertArrangedSubview:v atIndex:_arranged.count]; }
- (void)insertArrangedSubview:(UIView *)v atIndex:(NSUInteger)i {
  NSUInteger at = [_arranged indexOfObjectIdenticalTo:v];
  if (at != NSNotFound) { [_arranged removeObjectAtIndex:at]; i = MIN(i, _arranged.count); }
  [_arranged insertObject:v atIndex:i];
  if (v.superview != self) [self addSubview:v];
  v.translatesAutoresizingMaskIntoConstraints = NO;
  [self setNeedsUpdateConstraints];
}
- (void)removeArrangedSubview:(UIView *)v { [_arranged removeObjectIdenticalTo:v]; [self setNeedsUpdateConstraints]; }
- (void)willRemoveSubview:(UIView *)v { [super willRemoveSubview:v]; if ([_arranged indexOfObjectIdenticalTo:v] != NSNotFound) [self removeArrangedSubview:v]; }
- (void)setAxis:(UILayoutConstraintAxis)a { _axis = a; [self setNeedsUpdateConstraints]; }
- (void)setDistribution:(UIStackViewDistribution)d { _distribution = d; [self setNeedsUpdateConstraints]; }
- (void)setAlignment:(UIStackViewAlignment)a { _alignment = a; [self setNeedsUpdateConstraints]; }
- (void)setBaselineRelativeArrangement:(BOOL)b { _baselineRelativeArrangement = b; [self setNeedsUpdateConstraints]; }
- (void)setSpacing:(CGFloat)s { _spacing = s; [self setNeedsUpdateConstraints]; }
- (void)setLayoutMarginsRelativeArrangement:(BOOL)m { _layoutMarginsRelativeArrangement = m; [self setNeedsUpdateConstraints]; }
- (void)setCustomSpacing:(CGFloat)s afterView:(UIView *)v { [_custom setObject:@(s) forKey:v]; [self setNeedsUpdateConstraints]; }
- (CGFloat)customSpacingAfterView:(UIView *)v { NSNumber *n = [_custom objectForKey:v]; return n ? n.doubleValue : UIStackViewSpacingUseDefault; }
- (void)simSubviewHiddenChanged { [self setNeedsUpdateConstraints]; }

- (void)add:(id)a attr:(NSLayoutAttribute)aa rel:(NSLayoutRelation)r to:(id)b attr:(NSLayoutAttribute)ba m:(CGFloat)m c:(CGFloat)c priority:(UILayoutPriority)p {
  NSLayoutConstraint *n = [NSLayoutConstraint constraintWithItem:a attribute:aa relatedBy:r toItem:b attribute:ba multiplier:m constant:c];
  n.priority = p;
  n.identifier = @"UISV";
  n.active = YES;
  [_mine addObject:n];
}
- (void)updateConstraints {
  [NSLayoutConstraint deactivateConstraints:_mine];
  [_mine removeAllObjects];
  for (UILayoutGuide *g in _gaps) [self removeLayoutGuide:g];
  [_gaps removeAllObjects];
  BOOL col = _axis == UILayoutConstraintAxisVertical;
  NSLayoutAttribute start = col ? NSLayoutAttributeTop : NSLayoutAttributeLeading, end = col ? NSLayoutAttributeBottom : NSLayoutAttributeTrailing;
  NSLayoutAttribute size = col ? NSLayoutAttributeHeight : NSLayoutAttributeWidth, mid = col ? NSLayoutAttributeCenterY : NSLayoutAttributeCenterX;
  NSLayoutAttribute cs = col ? NSLayoutAttributeLeading : NSLayoutAttributeTop, ce = col ? NSLayoutAttributeTrailing : NSLayoutAttributeBottom;
  NSLayoutAttribute cm = col ? NSLayoutAttributeCenterX : NSLayoutAttributeCenterY;
  const NSLayoutRelation eq = NSLayoutRelationEqual, ge = NSLayoutRelationGreaterThanOrEqual, le = NSLayoutRelationLessThanOrEqual;
  id box = _layoutMarginsRelativeArrangement ? (id)self.layoutMarginsGuide : self;
  NSMutableArray<UIView *> *vs = [NSMutableArray new];
  for (UIView *v in _arranged) {
    if (!v.hidden) { [vs addObject:v]; continue; }
    // Hidden views give up their space.
    [self add:v attr:size rel:eq to:nil attr:0 m:1 c:0 priority:999];
    [self add:v attr:start rel:eq to:box attr:start m:1 c:0 priority:999];
    [self add:v attr:cs rel:eq to:box attr:cs m:1 c:0 priority:999];
  }
  CGFloat total = 0;
  for (UIView *v in vs) { CGSize s = v.intrinsicContentSize; total += MAX(0, col ? s.height : s.width); }
  UILayoutGuide *firstGap = nil;
  for (NSUInteger i = 0; i < vs.count; i++) {
    UIView *v = vs[i];
    if (i == 0) [self add:v attr:start rel:eq to:box attr:start m:1 c:0 priority:1000];
    if (i == vs.count - 1) [self add:box attr:end rel:eq to:v attr:end m:1 c:0 priority:1000];
    if (i + 1 < vs.count) {
      UIView *next = vs[i + 1];
      CGFloat custom = [self customSpacingAfterView:v], gap = custom >= FLT_MAX ? _spacing : custom;
      if (gap == UIStackViewSpacingUseSystem) gap = 8;
      if (_distribution == UIStackViewDistributionEqualSpacing || _distribution == UIStackViewDistributionEqualCentering) {
        BOOL centers = _distribution == UIStackViewDistributionEqualCentering;
        UILayoutGuide *g = [UILayoutGuide new];
        [self addLayoutGuide:g];
        [_gaps addObject:g];
        [self add:g attr:start rel:eq to:v attr:centers ? mid : end m:1 c:0 priority:1000];
        [self add:next attr:centers ? mid : start rel:eq to:g attr:end m:1 c:0 priority:1000];
        [self add:next attr:start rel:ge to:v attr:end m:1 c:gap priority:1000];
        if (firstGap) [self add:g attr:size rel:eq to:firstGap attr:size m:1 c:0 priority:centers ? 149 : 1000];
        else firstGap = g;
      } else {
        if (col && _baselineRelativeArrangement) [self add:next attr:NSLayoutAttributeFirstBaseline rel:eq to:v attr:NSLayoutAttributeLastBaseline m:1 c:gap priority:1000];
        else [self add:next attr:start rel:eq to:v attr:end m:1 c:gap priority:1000];
      }
    }
    if (_distribution == UIStackViewDistributionFillEqually && i > 0) [self add:v attr:size rel:eq to:vs[0] attr:size m:1 c:0 priority:1000];
    if (_distribution == UIStackViewDistributionFillProportionally && i > 0 && total > 0) {
      CGSize a = v.intrinsicContentSize, b = vs[0].intrinsicContentSize;
      CGFloat mine = col ? a.height : a.width, first = col ? b.height : b.width;
      if (mine > 0 && first > 0) [self add:v attr:size rel:eq to:vs[0] attr:size m:mine / first c:0 priority:999];
    }
    // Across the axis: stay inside, then align.
    [self add:v attr:cs rel:_alignment == UIStackViewAlignmentFill || _alignment == UIStackViewAlignmentLeading ? eq : ge to:box attr:cs m:1 c:0 priority:1000];
    [self add:v attr:ce rel:_alignment == UIStackViewAlignmentFill || _alignment == UIStackViewAlignmentTrailing ? eq : le to:box attr:ce m:1 c:0 priority:1000];
    if (_alignment == UIStackViewAlignmentCenter) [self add:v attr:cm rel:eq to:box attr:cm m:1 c:0 priority:1000];
    if (!col && i > 0 && (_alignment == UIStackViewAlignmentFirstBaseline || _alignment == UIStackViewAlignmentLastBaseline)) {
      NSLayoutAttribute b = _alignment == UIStackViewAlignmentFirstBaseline ? NSLayoutAttributeFirstBaseline : NSLayoutAttributeLastBaseline;
      [self add:v attr:b rel:eq to:vs[0] attr:b m:1 c:0 priority:1000];
    }
  }
  // Without outside constraints, hug the content.
  [self add:self attr:col ? NSLayoutAttributeWidth : NSLayoutAttributeHeight rel:eq to:nil attr:0 m:1 c:0 priority:49];
  [self add:self attr:size rel:eq to:nil attr:0 m:1 c:0 priority:49];
  [super updateConstraints];
}
- (void)simMarginsChanged { [self simMarkLayoutDirty]; }
@end
