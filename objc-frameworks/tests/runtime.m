// A class that counts its own references and frees its own memory, in the way Apple's runtime allows. Built without ARC.
#import <Foundation/Foundation.h>
#include <objc/objc-arc.h>
@interface Counted : NSObject {
@public
  _Atomic int count;
  char tail[0];
}
@end
static int gone, other;
@interface Note : NSObject
@end
@implementation Note
- (void)dealloc { other++; [super dealloc]; }
@end
@implementation Counted
+ (instancetype)make:(size_t)extra { Counted *c = class_createInstance(self, extra); c->count = 1; return c; }
- (id)retain { count++; return self; }
- (oneway void)release { if (--count == 0) [self dealloc]; }
- (NSUInteger)retainCount { return count; }
- (id)autorelease { [NSAutoreleasePool addObject:self]; return self; }
- (void)dealloc {
  objc_destructInstance(self);
  gone++;
  free(self);
  return;
  [super dealloc];
}
@end
int RunRuntimeTests(void) {
  int failed = 0;
  @autoreleasepool {
    Counted *c = [Counted make:100];
    memset(c->tail, 7, 100);
    Note *n = [Note new];
    static char key;
    objc_setAssociatedObject(c, &key, n, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [n release];
    NSArray *held = [[NSArray alloc] initWithObjects:c, nil];
    [c release];
    if (gone || c->tail[99] != 7) failed++;
    [held release];
    [[[Counted make:0] retain] autorelease];
    id weak = nil;
    Counted *w = [Counted make:0];
    objc_storeWeak(&weak, w);
    @autoreleasepool { if (objc_loadWeak(&weak) != w) failed++; }
    [w release];
    if (objc_loadWeak(&weak)) failed++;
  }
  if (gone != 2 || other != 1) failed++;
  id plain = class_createInstance([Note class], 0);
  [plain release];
  if (other != 2) failed++;
  return failed;
}
