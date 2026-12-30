// The parts of Apple's runtime in compiler/overlay/Foundation/forwarding.S, used as RxCocoa does: a method of a class made
// while the program runs goes to -forwardInvocation:, which calls the original.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

id _objc_msgForward(id, SEL, ...);
void _objc_msgForward_stret(id, SEL, ...);
id objc_msgSendSuper(struct objc_super *, SEL, ...);
void objc_msgSendSuper_stret(struct objc_super *, SEL, ...);
typedef struct { double a, b, c, d; } Four;
@interface Shape : NSObject
@end
@implementation Shape
- (double)add:(double)a to:(int)b and:(NSString *)c { return a + b + c.length; }
- (Four)four:(double)x { return (Four){x, x + 1, x + 2, x + 3}; }
@end
static int failures = 0, forwarded = 0;
static void check(const char *name, BOOL ok) { printf("%s %s\n", ok ? "ok" : "FAILED", name); failures += !ok; }

static void forward(id self, SEL _cmd, NSInvocation *call) {
  forwarded++;
  call.selector = NSSelectorFromString([@"original_" stringByAppendingString:NSStringFromSelector(call.selector)]);
  [call invoke];
}
static double addMore(id self, SEL _cmd, double a, int b, NSString *c) {
  struct objc_super up = {self, class_getSuperclass(object_getClass(self))};
  return 100 + ((double (*)(struct objc_super *, SEL, double, int, NSString *))objc_msgSendSuper)(&up, _cmd, a, b, c);
}
static Four fourMore(id self, SEL _cmd, double x) {
  struct objc_super up = {self, class_getSuperclass(object_getClass(self))};
  return ((Four (*)(struct objc_super *, SEL, double))objc_msgSendSuper_stret)(&up, _cmd, x * 2);
}

int main(void) {
  @autoreleasepool {
    SEL add = @selector(add:to:and:), four = @selector(four:);
    Method addition = class_getInstanceMethod(Shape.class, add), fours = class_getInstanceMethod(Shape.class, four);
    Class above = objc_allocateClassPair(Shape.class, "ShapeAbove", 0);
    class_addMethod(above, add, (IMP)addMore, method_getTypeEncoding(addition));
    class_addMethod(above, four, (IMP)fourMore, method_getTypeEncoding(fours));
    objc_registerClassPair(above);
    Shape *shape = [Shape new];
    object_setClass(shape, above);
    check("super", [shape add:1.5 to:2 and:@"abc"] == 106.5);
    Four f = [shape four:2];
    check("super with a large result", f.a == 4 && f.d == 7);

    Class watched = objc_allocateClassPair(Shape.class, "ShapeWatched", 0);
    class_addMethod(watched, @selector(original_add:to:and:), method_getImplementation(addition), method_getTypeEncoding(addition));
    class_addMethod(watched, add, _objc_msgForward, method_getTypeEncoding(addition));
    class_addMethod(watched, @selector(original_four:), method_getImplementation(fours), method_getTypeEncoding(fours));
    class_addMethod(watched, four, (IMP)_objc_msgForward_stret, method_getTypeEncoding(fours));
    class_addMethod(watched, @selector(forwardInvocation:), (IMP)forward, "v@:@");
    objc_registerClassPair(watched);
    shape = [Shape new];
    object_setClass(shape, watched);
    check("forwarded", [shape add:1.5 to:2 and:@"abc"] == 6.5 && forwarded == 1);
    f = [shape four:2];
    check("forwarded with a large result", f.a == 2 && f.d == 5 && forwarded == 2);
  }
  return failures != 0;
}
