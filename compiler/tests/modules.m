// Objective-C code that imports Foundation as a module, as many apps do.
@import Foundation;
#import <Foundation/Foundation.h>
#if !TARGET_OS_IPHONE || !TARGET_OS_SIMULATOR
#error This should look like the iOS simulator
#endif
int main(void) {
  @autoreleasepool {
    SInt32 four = 4;
    OSStatus status = 0;
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    d[@"a"] = @(four);
    NSMutableArray *a = [@[@1] mutableCopy];
    a[0] = d[@"a"];
    BOOL ok = [a[0] intValue] == 4 && status == 0;
    puts(ok ? "ok module import, subscripts and MacTypes" : "FAIL module import");
    return ok ? 0 : 1;
  }
}
