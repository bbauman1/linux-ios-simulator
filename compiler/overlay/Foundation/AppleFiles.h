// Names for files and data that Apple's Foundation has for Objective-C and GNUstep's lacks. Swift has its own forms of most.
#pragma once
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#pragma clang assume_nonnull begin
#ifndef __swift__
/// Files aren't encrypted here, so these only go along with a file's other attributes.
typedef NSString *NSFileProtectionType;
FOUNDATION_EXPORT NSString *const NSFileProtectionKey;
FOUNDATION_EXPORT NSFileProtectionType const NSFileProtectionNone, NSFileProtectionComplete, NSFileProtectionCompleteUnlessOpen,
    NSFileProtectionCompleteUntilFirstUserAuthentication;
@interface NSData (AppleFiles)
/// Data is always in one piece here.
- (void)enumerateByteRangesUsingBlock:(void (NS_NOESCAPE ^)(const void *bytes, NSRange byteRange, BOOL *stop))block;
@end
#endif
#pragma clang assume_nonnull end
