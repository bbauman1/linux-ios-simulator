#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
NS_ASSUME_NONNULL_BEGIN
// An Objective-C class that Swift subclasses.
@interface LegacyStore : NSObject { int _saves; }
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) int saves;
- (instancetype)initWithName:(NSString *)name;
- (BOOL)saveValue:(NSString *)value error:(NSError **)error;
- (NSArray<NSString *> *)items;
- (void)fetchWithCompletion:(void (^)(NSString *result, NSInteger count))completion;
@property (nonatomic, strong, nullable) dispatch_queue_t queue;
@property (nonatomic, copy, nullable) dispatch_queue_t (^makeQueue)(NSInteger number);
- (dispatch_queue_t)same:(dispatch_queue_t)queue;
- (void)saveInGroup:(dispatch_group_t)group;
- (NSString *)describe;   // calls -name on self, which Swift may override
@end
// An Objective-C function that uses Swift classes through the generated header.
int runObjCSide(void);
NSUInteger hashOf(NSObject *o);   // clang and Swift write its types differently
#ifndef LEGACY_IN_C  // GNUstep's own headers, which Legacy.m uses, lack them
// Core Foundation's types stay objects in Swift, so an NSString goes in as on Apple's systems.
static inline CFIndex lengthOf(CFStringRef text) { return (CFIndex)((NSString *)text).length; }
static inline CFStringRef sameText(CFStringRef text) { return text; }
static inline CFIndex countOf(CFArrayRef list, CFDictionaryRef _Nullable more) { return (CFIndex)(((NSArray *)list).count + ((NSDictionary *)more).count); }
#endif
typedef NSString *LegacyName;
static inline LegacyName sameName(LegacyName name) { return name; }
NS_ASSUME_NONNULL_END
