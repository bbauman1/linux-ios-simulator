#import "UIKitPrivate.h"
#import <objc/runtime.h>

// Core Animation writes the accessors of a layer's @dynamic properties itself. Their values are kept under the
// property's name, start from +defaultValueForKey:, and redraw the layer when +needsDisplayForKey: says so.
// -actionForKey: may answer a change with an animation.
@implementation CALayer (Dynamic)
// Reads "T@\"NSString\",C,D,N,SsetLabel:". libobjc2's own functions for it also find the letter inside type names.
static BOOL Has(objc_property_t p, char attribute) {
  int depth = 0;
  BOOL quoted = NO;
  for (const char *c = property_getAttributes(p); *c; c++) {
    if (*c == '"') quoted = !quoted;
    else if (!quoted && strchr("{[(", *c)) depth++;
    else if (!quoted && strchr("}])", *c)) depth--;
    else if (*c == ',' && !quoted && !depth && c[1] == attribute) return YES;
  }
  return NO;
}
static objc_property_t DynamicProperty(Class cls, NSString *sel, BOOL *sets) {
  for (Class c = cls; c && c != NSObject.class; c = class_getSuperclass(c)) {
    unsigned n = 0;
    objc_property_t *all = class_copyPropertyList(c, &n), found = NULL;
    for (unsigned i = 0; i < n && !found; i++) {
      if (!Has(all[i], 'D')) continue;
      NSString *name = @(property_getName(all[i]));
      char *g = property_copyAttributeValue(all[i], "G"), *s = property_copyAttributeValue(all[i], "S");
      NSString *getter = g ? @(g) : name;
      NSString *setter = s ? @(s) : [NSString stringWithFormat:@"set%@%@:", [name substringToIndex:1].uppercaseString, [name substringFromIndex:1]];
      free(g); free(s);
      if ([sel isEqual:getter]) { *sets = NO; found = all[i]; }
      else if ([sel isEqual:setter]) { *sets = YES; found = all[i]; }
    }
    free(all);
    if (found) return found;
  }
  return NULL;
}
static id Kept(CALayer *l, NSString *key) { return [l valueForUndefinedKey:key] ?: [[l class] defaultValueForKey:key]; }
static void Keep(CALayer *l, NSString *key, id value) {
  id<CAAction> action = l.simOnScreen && !CATransaction.disableActions ? [l actionForKey:key] : nil;
  [l setValue:value forUndefinedKey:key];
  [action runActionForKey:key object:l arguments:nil];
  if ([[l class] needsDisplayForKey:key]) [l setNeedsDisplay];
}
+ (BOOL)resolveInstanceMethod:(SEL)sel {
  BOOL sets = NO;
  objc_property_t p = DynamicProperty(self, NSStringFromSelector(sel), &sets);
  if (!p) return [super resolveInstanceMethod:sel];
  NSString *key = @(property_getName(p));
  char *type = property_copyAttributeValue(p, "T");
  BOOL copy = Has(p, 'C');
  id block = nil;
#define NUMBER(code, T, get) \
  if (type[0] == code) block = sets ? (id)^(CALayer *l, T v) { Keep(l, key, @(v)); } : (id)^T(CALayer *l) { return [Kept(l, key) get]; };
#define STRUCT(T) \
  if (!block && strcmp(type, @encode(T)) == 0) \
    block = sets ? (id)^(CALayer *l, T v) { Keep(l, key, [NSValue valueWithBytes:&v objCType:@encode(T)]); } \
                 : (id)^T(CALayer *l) { T v; memset(&v, 0, sizeof v); [(NSValue *)Kept(l, key) getValue:&v]; return v; };
  if (type[0] == '@') block = sets ? (id)^(CALayer *l, id v) { Keep(l, key, copy ? [v copy] : v); } : (id)^id(CALayer *l) { return Kept(l, key); };
    NUMBER('B', bool, boolValue) NUMBER('c', signed char, charValue) NUMBER('C', unsigned char, unsignedCharValue)
    NUMBER('s', short, shortValue) NUMBER('S', unsigned short, unsignedShortValue)
    NUMBER('i', int, intValue) NUMBER('I', unsigned, unsignedIntValue)
    NUMBER('l', long, longValue) NUMBER('L', unsigned long, unsignedLongValue)
    NUMBER('q', long long, longLongValue) NUMBER('Q', unsigned long long, unsignedLongLongValue)
    NUMBER('f', float, floatValue) NUMBER('d', double, doubleValue)
    STRUCT(CGPoint) STRUCT(CGSize) STRUCT(CGRect) STRUCT(CGAffineTransform) STRUCT(CATransform3D) STRUCT(UIEdgeInsets)
  BOOL done = NO;
  if (block) {
    NSString *types = sets ? [NSString stringWithFormat:@"v@:%s", type] : [NSString stringWithFormat:@"%s@:", type];
    // The caller's selector carries the encoding it will look for.
    const char *asked = sel_getType_np(sel);
    done = class_addMethod(self, sel, imp_implementationWithBlock(block), asked ?: types.UTF8String);
  }
  free(type);
  return done || [super resolveInstanceMethod:sel];
}
@end
