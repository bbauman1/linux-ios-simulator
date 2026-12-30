#import <Foundation/Foundation.h>

NSString *const NSFileProtectionKey = @"NSFileProtectionKey";
NSFileProtectionType const NSFileProtectionNone = @"NSFileProtectionNone", NSFileProtectionComplete = @"NSFileProtectionComplete",
    NSFileProtectionCompleteUnlessOpen = @"NSFileProtectionCompleteUnlessOpen",
    NSFileProtectionCompleteUntilFirstUserAuthentication = @"NSFileProtectionCompleteUntilFirstUserAuthentication";

@implementation NSData (AppleFiles)
- (void)enumerateByteRangesUsingBlock:(void (NS_NOESCAPE ^)(const void *, NSRange, BOOL *))block {
  BOOL stop = NO;
  if (self.length) block(self.bytes, NSMakeRange(0, self.length), &stop);
}
@end
