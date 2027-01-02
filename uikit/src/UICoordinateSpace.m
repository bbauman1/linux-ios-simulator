#import "UIKitPrivate.h"

// A view's space, or nil for the screen's.
static UIView *ViewOf(id<UICoordinateSpace> s) { return [(id)s isKindOfClass:UIView.class] ? (UIView *)s : nil; }
static CGRect Convert(CGRect r, UIView *from, UIView *to) {
  if (from == to) return r;
  // Swift picks these methods over convertRect:toView: for two plain views, also for ones that aren't in a window yet.
  if (from && to && from.window == to.window) return [from convertRect:r toView:to];
  if (from) r = UIAccessibilityConvertFrameToScreenCoordinates(r, from);
  if (!to) return r;
  UIWindow *w = [to isKindOfClass:UIWindow.class] ? (UIWindow *)to : to.window;
  return w ? [to convertRect:[w convertRect:r fromView:nil] fromView:w] : r;
}
static CGPoint ConvertPoint(CGPoint p, UIView *from, UIView *to) { return Convert((CGRect){p, CGSizeZero}, from, to).origin; }

#define SPACE(me) \
  - (CGPoint)convertPoint:(CGPoint)p toCoordinateSpace:(id<UICoordinateSpace>)s { return ConvertPoint(p, me, ViewOf(s)); } \
  - (CGPoint)convertPoint:(CGPoint)p fromCoordinateSpace:(id<UICoordinateSpace>)s { return ConvertPoint(p, ViewOf(s), me); } \
  - (CGRect)convertRect:(CGRect)r toCoordinateSpace:(id<UICoordinateSpace>)s { return Convert(r, me, ViewOf(s)); } \
  - (CGRect)convertRect:(CGRect)r fromCoordinateSpace:(id<UICoordinateSpace>)s { return Convert(r, ViewOf(s), me); }
@implementation UIView (UICoordinateSpace)
SPACE(self)
- (id<UICoordinateSpace>)coordinateSpace { return self; }
- (NSArray *)focusItemsInRect:(CGRect)r { return @[]; }
@end
@implementation UIScreen (UICoordinateSpace)
SPACE(nil)
- (id<UICoordinateSpace>)coordinateSpace { return self; }
- (id<UICoordinateSpace>)fixedCoordinateSpace { return self; }
@end
@implementation UIWindow (UIWindowConversion)
- (CGPoint)convertPoint:(CGPoint)p toWindow:(UIWindow *)w { return ConvertPoint(p, self, w); }
- (CGPoint)convertPoint:(CGPoint)p fromWindow:(UIWindow *)w { return ConvertPoint(p, w, self); }
- (CGRect)convertRect:(CGRect)r toWindow:(UIWindow *)w { return Convert(r, self, w); }
- (CGRect)convertRect:(CGRect)r fromWindow:(UIWindow *)w { return Convert(r, w, self); }
@end
@implementation UIWindowScene (UICoordinateSpace)
- (id<UICoordinateSpace>)coordinateSpace { return self.screen.coordinateSpace; }
@end
