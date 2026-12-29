// Hand-builds the metadata Swift would emit for
//   class Button: NSObject { var taps: Int; @objc func tap(_:); @objc class func kind() }
// and one subclass, then uses them from ordinary Objective-C.
#import <Foundation/Foundation.h>
#include "../runtime/SwiftClassAdapter.h"
@protocol ButtonAPI - (void)tap:(id)s; - (long)taps; - (void)setTaps:(long)t; + (long)kind; @end
static size_t tapsOffset = 8, extraOffset = 16;
static int destroyed, failures;
#define CHECK(x) do { int ok = !!(x); printf("%s %s\n", ok ? "ok  " : "FAIL", #x); failures += !ok; } while (0)
static long *field(id s, size_t o) { return (long *)((char *)(__bridge void *)s + o); }
static void tap(id s, SEL c, id sender) { (*field(s, tapsOffset))++; }
static long taps(id s, SEL c) { return *field(s, tapsOffset); }
static void setTaps(id s, SEL c, long t) { *field(s, tapsOffset) = t; }
static long kind(id s, SEL c) { return 7; }
static void subTap(id s, SEL c, id sender) {
  struct objc_super sup = {s, class_getSuperclass(object_getClass(s))};
  ((void (*)(id, SEL, id))objc_msg_lookup_super(&sup, c))(s, c, sender);
  *field(s, extraOffset) = 99;
}
static void destruct(id s, SEL c) { destroyed++; }
#define ML(N) struct { uint32_t e, n; apple_method m[N]; }
static ML(4) bM = {24, 4, {{"tap:", "v24@0:8@16", (IMP)tap}, {"taps", "q16@0:8", (IMP)taps},
                           {"setTaps:", "v24@0:8q16", (IMP)setTaps}, {".cxx_destruct", "v16@0:8", (IMP)destruct}}};
static ML(1) bC = {24, 1, {{"kind", "q16@0:8", (IMP)kind}}}, sM = {24, 1, {{"tap:", "v24@0:8@16", (IMP)subTap}}};
#define IL struct { uint32_t e, n; apple_ivar i[1]; }
static IL bI = {32, 1, {{&tapsOffset, "taps", "q", 3, 8}}}, sI = {32, 1, {{&extraOffset, "extra", "q", 3, 8}}};
// One protocol Clang also defines, and one that only Swift knows, inheriting from it.
@protocol Known - (void)known; @end
static ML(1) pM = {24, 1, {{"swiftOnly", "v16@0:8", 0}}};
static apple_protocol known = {0, "Known"};
static struct { uintptr_t n; const apple_protocol *p[1]; } inherits = {1, {&known}};
static apple_protocol onlySwift = {0, "_TtP4Demo4Only_", (void *)&inherits, (void *)&pM};
static struct { uintptr_t n; const apple_protocol *p[1]; } bP = {1, {&onlySwift}};
static long doubled(id s, SEL c) { return *field(s, tapsOffset) * 2; }
static long kindAgain(id s, SEL c) { return 8; }
static ML(1) catM = {24, 1, {{"doubled", "q16@0:8", (IMP)doubled}}}, catC = {24, 1, {{"kind", "q16@0:8", (IMP)kindAgain}}};
@protocol Doubled - (long)doubled; @end
static apple_class_ro bRO = {0, 8, 16, 0, 0, "_TtC4Demo6Button", (void *)&bM, (void *)&bP, (void *)&bI},
  bMRO = {1, 40, 40, 0, 0, "_TtC4Demo6Button", (void *)&bC},
  sRO = {0, 16, 24, 0, 0, "_TtC4Demo3Sub", (void *)&sM, 0, (void *)&sI}, sMRO = {1, 40, 40, 0, 0, "_TtC4Demo3Sub"};
// Swift's own fields: flags, address point, size, alignment, class size, class address point, description.
struct full { swift_gs_class c; uint32_t flags, addressPoint, size; uint16_t align, reserved; uint32_t classSize, classAddressPoint; void *swiftFields[5]; };
static struct full B, S; static swift_gs_class BM, SM;
@interface Watcher : NSObject @property int hits; @end
@implementation Watcher
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { self.hits++; }
@end
int main(void) { @autoreleasepool {
  BM.data = (uintptr_t)&bMRO; SM.data = (uintptr_t)&sMRO;
  B.c.isa = &BM; B.c.superclass = (__bridge void *)[NSObject class]; B.c.data = (uintptr_t)&bRO | 2;
  S.c.isa = &SM; S.c.superclass = &B.c; S.c.data = (uintptr_t)&sRO | 2;
  B.swiftFields[0] = S.swiftFields[0] = (void *)0x5157;
  B.c.objc2[2] = S.c.objc2[2] = (void *)(1ul << 30);
  B.classSize = S.classSize = sizeof(struct full);
  swift_gs_class *list[] = {&S.c, &B.c}; // subclass first, on purpose
  swift_gnustep_registerClasses(list, 2);
  Class b = NSClassFromString(@"_TtC4Demo6Button"), s = NSClassFromString(@"_TtC4Demo3Sub");
  CHECK((__bridge void *)b == &B); CHECK((__bridge void *)s == &S);
  @autoreleasepool {
    id<ButtonAPI> x = [[b alloc] init], y = [[s alloc] init];
    [x tap:nil]; CHECK([x taps] == 1);
    [y tap:nil]; CHECK([y taps] == 1); CHECK(*field(y, extraOffset) == 99);
    CHECK([(Class<ButtonAPI>)s kind] == 7);
    CHECK([(id)y isKindOfClass:b]); CHECK([(id)y respondsToSelector:@selector(tap:)]);
    CHECK([[(id)x description] hasPrefix:@"<_TtC4Demo6Button"]);
    Watcher *w = [Watcher new];
    [(id)x addObserver:w forKeyPath:@"taps" options:0 context:0];
    [x setTaps:5]; CHECK(w.hits == 1); CHECK([x taps] == 5);
    CHECK([[(id)x valueForKey:@"taps"] longValue] == 5);
    [(id)x removeObserver:w forKeyPath:@"taps"];
    __weak id weak = x; CHECK(weak != nil); x = nil; CHECK(weak == nil);
  }
  Class<ButtonAPI> sub = (Class<ButtonAPI>)s;
  CHECK([(id)s conformsToProtocol:@protocol(Known)]);
  CHECK(class_conformsToProtocol(b, objc_getProtocol("_TtP4Demo4Only_")));
  CHECK(class_conformsToProtocol(b, (__bridge Protocol *)(void *)&onlySwift)); // Swift's own record works, too
  CHECK(protocol_getMethodDescription(objc_getProtocol("_TtP4Demo4Only_"), sel_registerName("swiftOnly"), YES, YES).types);
  @autoreleasepool {
    id<ButtonAPI, Doubled> z = [[b alloc] init]; [z setTaps:21];
    CHECK(![(id)z respondsToSelector:@selector(doubled)]); CHECK([sub kind] == 7);
    const apple_category cat = {"Demo", b, (void *)&catM, (void *)&catC, 0}, *cats[] = {&cat};
    swift_gnustep_registerImage(0, 0, 0, cats, cats + 1);
    CHECK([z doubled] == 42); CHECK([sub kind] == 8); // the category's method replaces the class's
  }
  CHECK(destroyed == 3);
  CHECK(class_getInstanceSize(s) == 24);
  CHECK(((uintptr_t)B.c.data & 2) && B.swiftFields[0] == (void *)0x5157);
  printf("%d failures\n", failures); return failures != 0;
} }
