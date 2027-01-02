// A weak pointer is cleared when its object dies, also if the object got a
// class of its own first, by an associated object or an observer.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#define PLAIN(n) @interface n : NSObject @property int value; @end @implementation n @end
PLAIN(A) PLAIN(B) PLAIN(C) PLAIN(D)
@interface Watcher : NSObject @end
@implementation Watcher
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x {}
@end
static char key; static int failures;
static void check(BOOL ok, const char *what) { printf("%s %s\n", ok ? "ok" : "FAIL", what); if (!ok) failures++; }
int main(void) {
  __weak id a, b, c, d;
  @autoreleasepool { A *o = [A new]; objc_setAssociatedObject(o, &key, @"x", OBJC_ASSOCIATION_RETAIN); a = o; }
  check(a == nil, "associated object, then weak");
  @autoreleasepool { B *o = [B new]; b = o; objc_setAssociatedObject(o, &key, @"x", OBJC_ASSOCIATION_RETAIN); }
  check(b == nil, "weak, then associated object");
  @autoreleasepool {
    C *o = [C new]; Watcher *w = [Watcher new];
    [o addObserver:w forKeyPath:@"value" options:0 context:0]; c = o; [o removeObserver:w forKeyPath:@"value"];
  }
  check(c == nil, "observer, then weak");
  @autoreleasepool {
    D *o = [D new]; Watcher *w = [Watcher new];
    objc_setAssociatedObject(o, &key, @"x", OBJC_ASSOCIATION_RETAIN);
    [o addObserver:w forKeyPath:@"value" options:0 context:0]; d = o; [o removeObserver:w forKeyPath:@"value"];
  }
  check(d == nil, "associated object and observer, then weak");
  return failures != 0;
}
