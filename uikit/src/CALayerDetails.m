#import "UIKitPrivate.h"
#import <objc/runtime.h>
NSString *const kCAOnOrderIn = @"onOrderIn", *const kCAOnOrderOut = @"onOrderOut", *const kCATransition = @"transition";

bool CATransform3DIsIdentity(CATransform3D t) { return CATransform3DEqualToTransform(t, CATransform3DIdentity); }
bool CATransform3DEqualToTransform(CATransform3D a, CATransform3D b) {
  for (int i = 0; i < 16; i++) if ((&a.m11)[i] != (&b.m11)[i]) return false;
  return true;
}
CATransform3D CATransform3DInvert(CATransform3D t) {
  // Gauss-Jordan elimination with row swaps.
  double a[4][8] = {{0}};
  for (int r = 0; r < 4; r++) { for (int c = 0; c < 4; c++) a[r][c] = (&t.m11)[4 * r + c]; a[r][4 + r] = 1; }
  for (int c = 0; c < 4; c++) {
    int p = c;
    for (int r = c + 1; r < 4; r++) if (fabs(a[r][c]) > fabs(a[p][c])) p = r;
    if (fabs(a[p][c]) < 1e-12) return t;
    for (int k = 0; k < 8; k++) { double x = a[p][k]; a[p][k] = a[c][k]; a[c][k] = x; }
    for (int k = 7; k >= c; k--) a[c][k] /= a[c][c];
    for (int r = 0; r < 4; r++) if (r != c) for (int k = 7; k >= c; k--) a[r][k] -= a[r][c] * a[c][k];
  }
  CATransform3D out;
  for (int r = 0; r < 4; r++) for (int c = 0; c < 4; c++) (&out.m11)[4 * r + c] = a[r][4 + c];
  return out;
}

void SIMApplyFilters(CALayer *layer, NSArray *filters);  // CAFilter.m
@implementation CALayer (CALayerDefaults)
+ (id)defaultValueForKey:(NSString *)key {
  static NSDictionary *d; static dispatch_once_t once;
  dispatch_once(&once, ^{
    CGPoint middle = {0.5, 0.5}; CGSize shadow = {0, -3}; CATransform3D same = CATransform3DIdentity;
    NSValue *m = [NSValue valueWithBytes:&same objCType:@encode(CATransform3D)];
    d = @{ @"anchorPoint" : [NSValue valueWithBytes:&middle objCType:@encode(CGPoint)], @"shadowOffset" : [NSValue valueWithBytes:&shadow objCType:@encode(CGSize)],
           @"transform" : m, @"sublayerTransform" : m, @"opacity" : @1, @"contentsScale" : @1, @"rasterizationScale" : @1, @"shadowRadius" : @3, @"speed" : @1,
           @"contentsGravity" : @"resize", @"allowsGroupOpacity" : @YES };
  });
  return d[key];
}
+ (BOOL)needsDisplayForKey:(NSString *)key { return NO; }
#define KEPT(type, get, set, policy) \
  - (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, policy); }
KEPT(NSArray *, filters, simKeepFilters, OBJC_ASSOCIATION_COPY_NONATOMIC)
- (void)setFilters:(NSArray *)f { [self simKeepFilters:f]; SIMApplyFilters(self, f); }
- (CGFloat)anchorPointZ { return [objc_getAssociatedObject(self, @selector(anchorPointZ)) doubleValue]; }
- (void)setAnchorPointZ:(CGFloat)z { objc_setAssociatedObject(self, @selector(anchorPointZ), @(z), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isGeometryFlipped { return objc_getAssociatedObject(self, @selector(isGeometryFlipped)) != nil; }
- (void)setGeometryFlipped:(BOOL)f { objc_setAssociatedObject(self, @selector(isGeometryFlipped), f ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)contentsAreFlipped { BOOL f = NO; for (CALayer *l = self; l; l = l.superlayer) f ^= l.geometryFlipped; return f; }
/// The filter that "filters.<name>.<input>" speaks of.
- (id)simFilterAt:(NSString *)path input:(NSString **)input {
  NSArray *parts = [path componentsSeparatedByString:@"."];
  if (parts.count != 3 || ![parts[0] isEqual:@"filters"]) return nil;
  if (input) *input = parts[2];
  for (id f in self.filters) if ([[f valueForKey:@"name"] isEqual:parts[1]]) return f;
  return nil;
}
KEPT(NSArray *, backgroundFilters, setBackgroundFilters, OBJC_ASSOCIATION_COPY_NONATOMIC)
KEPT(id, compositingFilter, setCompositingFilter, OBJC_ASSOCIATION_RETAIN_NONATOMIC)
@end
