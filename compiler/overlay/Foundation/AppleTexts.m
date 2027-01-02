// What GNUstep says, finds or keeps differently from iOS: texts of errors, languages of bundles, property lists, searches and arrays of weak pointers.
#import <Foundation/Foundation.h>
#include <objc/runtime.h>

#pragma mark Texts of errors

// What errors say on iOS, from frameworks/Sources/FoundationAdditions/ErrorTexts.swift. GNUstep says "NSCocoaErrorDomain 260".
extern NSString *SIMErrorText(NSError *error, int kind);
@implementation NSError (SIMTexts)
- (NSString *)sim_localizedDescription { return SIMErrorText(self, 0); }
- (NSString *)sim_localizedFailureReason { return SIMErrorText(self, 1); }
- (NSString *)sim_localizedRecoverySuggestion { return SIMErrorText(self, 2); }
- (NSString *)sim_description { return SIMErrorText(self, 3); }
@end

#pragma mark Languages of a bundle

// GNUstep compares whole names, so "en-US" doesn't find en.lproj. The rule is in FoundationAdditions/Localization.swift.
extern NSArray *SIMBundleLanguages(NSBundle *bundle);
extern NSArray *SIMMatchingLanguages(NSArray *available, NSArray *wanted);
@implementation NSBundle (SIMLanguages)
- (NSArray *)sim_preferredLocalizations { return SIMBundleLanguages(self); }
+ (NSArray *)sim_preferredLocalizationsFromArray:(NSArray *)all { return all ? SIMMatchingLanguages(all, nil) : @[]; }
+ (NSArray *)sim_preferredLocalizationsFromArray:(NSArray *)all forPreferences:(NSArray *)wanted { return all ? SIMMatchingLanguages(all, wanted) : @[]; }
@end

/// UIKit uses these classes before this library is loaded. A category doesn't replace methods of a class that is in use.
__attribute__((constructor)) static void TakeOver(void) {
  SEL texts[] = {@selector(localizedDescription), @selector(localizedFailureReason), @selector(localizedRecoverySuggestion), @selector(description)};
  SEL bundles[] = {@selector(preferredLocalizations)}, lists[] = {@selector(preferredLocalizationsFromArray:), @selector(preferredLocalizationsFromArray:forPreferences:)};
  struct { Class in; SEL *names; int count; } all[] = {{NSError.class, texts, 4}, {NSBundle.class, bundles, 1}, {object_getClass(NSBundle.class), lists, 2}};
  for (int i = 0; i < 3; i++) for (int k = 0; k < all[i].count; k++) {
    Method ours = class_getInstanceMethod(all[i].in, sel_registerName([@"sim_" stringByAppendingString:NSStringFromSelector(all[i].names[k])].UTF8String));
    class_replaceMethod(all[i].in, all[i].names[k], method_getImplementation(ours), method_getTypeEncoding(ours));
  }
}

#pragma mark Property lists that say why they can't be read

extern NSData *SIMReadData(NSURL *url, NSUInteger options, NSError **error);  // in Errors.swift
static id ListAt(NSURL *url, Class kind, NSError **error) {
  NSData *data = SIMReadData(url, 0, error);
  id list = data ? [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:error] : nil;
  if (!list || [list isKindOfClass:kind]) return list;
  if (error) *error = [NSError errorWithDomain:NSCocoaErrorDomain code:3840 userInfo:@{NSURLErrorKey: url}];
  return nil;
}
static BOOL WriteList(id list, NSURL *url, NSError **error) {
  NSData *data = [NSPropertyListSerialization dataWithPropertyList:list format:NSPropertyListXMLFormat_v1_0 options:0 error:error];
  return data && [data writeToURL:url options:NSDataWritingAtomic error:error];
}
@implementation NSDictionary (SIMListErrors)
+ (instancetype)dictionaryWithContentsOfURL:(NSURL *)url error:(NSError **)error { return [[self alloc] initWithContentsOfURL:url error:error]; }
- (instancetype)initWithContentsOfURL:(NSURL *)url error:(NSError **)error { NSDictionary *list = ListAt(url, NSDictionary.class, error); return list ? [self initWithDictionary:list] : nil; }
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return WriteList(self, url, error); }
@end
@implementation NSArray (SIMListErrors)
+ (instancetype)arrayWithContentsOfURL:(NSURL *)url error:(NSError **)error { return [[self alloc] initWithContentsOfURL:url error:error]; }
- (instancetype)initWithContentsOfURL:(NSURL *)url error:(NSError **)error { NSArray *list = ListAt(url, NSArray.class, error); return list ? [self initWithArray:list] : nil; }
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return WriteList(self, url, error); }
@end

// For CFGetTypeID, as CFReadStreamGetTypeID and CFWriteStreamGetTypeID in CFSockets.swift say
@implementation NSInputStream (SIMType)
- (unsigned long)sim_cfTypeID { return 55; }
@end
@implementation NSOutputStream (SIMType)
- (unsigned long)sim_cfTypeID { return 56; }
@end

// GNUstep's search for files stops the app with "should be overridden by subclass". There is no iCloud here, so a search ends without results.
@implementation NSMetadataQuery (SIMSearch)
- (BOOL)startQuery {
  if (!self.predicate) return NO;
  [NSNotificationCenter.defaultCenter postNotificationName:NSMetadataQueryDidStartGatheringNotification object:self];
  [NSOperationQueue.mainQueue addOperationWithBlock:^{ [NSNotificationCenter.defaultCenter postNotificationName:NSMetadataQueryDidFinishGatheringNotification object:self]; }];
  return YES;
}
- (void)stopQuery {}
- (void)enableUpdates {}
- (void)disableUpdates {}
- (NSUInteger)resultCount { return 0; }
- (NSArray *)results { return @[]; }
@end

#pragma mark Arrays of weak pointers

// GNUstep's compact forgets the pointers in front of the first nil: one object and a nil leave nothing. With a nil at the start it does what it should.
__attribute__((constructor)) static void KeepPointers(void) {
  Class type = NSClassFromString(@"NSConcretePointerArray");
  Method method = class_getInstanceMethod(type, @selector(compact));
  if (!method) return;
  void (*compact)(id, SEL) = (void (*)(id, SEL))method_getImplementation(method);
  method_setImplementation(method, imp_implementationWithBlock(^(NSPointerArray *all) {
    [all insertPointer:NULL atIndex:0];
    compact(all, @selector(compact));
  }));
}
