// What GNUstep says or finds differently from iOS: texts of errors, languages of bundles, property lists and searches.
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <objc/message.h>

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

@implementation NSString (AppleBytes)
- (BOOL)getBytes:(void *)buffer maxLength:(NSUInteger)most usedLength:(NSUInteger *)used encoding:(NSStringEncoding)encoding options:(NSStringEncodingConversionOptions)options
           range:(NSRange)range remainingRange:(NSRange *)leftover {
  NSData *all = [[self substringWithRange:range] dataUsingEncoding:encoding allowLossyConversion:options & NSStringEncodingConversionAllowLossy];
  NSUInteger done = range.length, size = all.length;
  const uint8_t *bytes = all.bytes;
  // GNUstep starts UTF-16 and UTF-32 with a mark for the byte order, this method doesn't.
  if (encoding == NSUTF16StringEncoding && size >= 2 && (bytes[0] ^ bytes[1]) == 1 && bytes[0] >= 0xfe) { bytes += 2; size -= 2; }
  if (encoding == NSUTF32StringEncoding && size >= 4 && *(const uint32_t *)bytes == 0xfeff) { bytes += 4; size -= 4; }
  BOOL fits = all != nil;
  if (!all || size > most) {
    fits = NO; done = size = 0; bytes = NULL;
    NSMutableData *some = [NSMutableData data];
    while (done < range.length) {
      NSRange one = [self rangeOfComposedCharacterSequenceAtIndex:range.location + done];
      if (NSMaxRange(one) > NSMaxRange(range)) break;
      NSUInteger n = 0;
      uint8_t small[256];
      if (![self getBytes:small maxLength:sizeof small usedLength:&n encoding:encoding options:options range:one remainingRange:NULL] || some.length + n > most) break;
      [some appendBytes:small length:n]; done = NSMaxRange(one) - range.location;
    }
    all = some; bytes = some.bytes; size = some.length;
  }
  if (buffer && size) memcpy(buffer, bytes, size);
  if (used) *used = size;
  if (leftover) *leftover = NSMakeRange(range.location + done, range.length - done);
  return fits || done > 0;
}
@end

@interface SIMConditionalExpression : NSExpression { @public NSPredicate *_test; NSExpression *_yes, *_no; } @end
@interface NSPredicate (GNUstep) - (NSPredicate *)predicateWithSubstitutionVariables:(NSDictionary *)variables; @end
@interface NSExpression (GNUstep) - (NSExpression *)_expressionWithSubstitutionVariables:(NSDictionary *)variables; @end
@implementation SIMConditionalExpression
- (NSPredicate *)predicate { return _test; }
- (NSExpression *)trueExpression { return _yes; }
- (NSExpression *)falseExpression { return _no; }
- (id)expressionValueWithObject:(id)object context:(NSMutableDictionary *)context {
  return [[_test evaluateWithObject:object substitutionVariables:context] ? _yes : _no expressionValueWithObject:object context:context];
}
- (NSExpression *)_expressionWithSubstitutionVariables:(NSDictionary *)v {
  return [NSExpression expressionForConditional:[_test predicateWithSubstitutionVariables:v] trueExpression:[_yes _expressionWithSubstitutionVariables:v]
                                falseExpression:[_no _expressionWithSubstitutionVariables:v]];
}
- (NSString *)description { return [NSString stringWithFormat:@"TERNARY(%@, %@, %@)", _test, _yes, _no]; }
- (id)copyWithZone:(NSZone *)zone { return self; }
- (BOOL)isEqual:(id)other {
  SIMConditionalExpression *o = other;
  return o == self || ([o isKindOfClass:SIMConditionalExpression.class] && [o->_test isEqual:_test] && [o->_yes isEqual:_yes] && [o->_no isEqual:_no]);
}
- (NSUInteger)hash { return _test.hash ^ _yes.hash; }
@end
@implementation NSExpression (AppleConditional)
+ (NSExpression *)expressionForConditional:(NSPredicate *)test trueExpression:(NSExpression *)yes falseExpression:(NSExpression *)no {
  SIMConditionalExpression *e = [[SIMConditionalExpression alloc] initWithExpressionType:NSConditionalExpressionType];
  e->_test = test; e->_yes = yes; e->_no = no;
  return e;
}
- (NSExpression *)trueExpression { [NSException raise:NSInvalidArgumentException format:@"%@ isn't a conditional expression", self]; return nil; }
- (NSExpression *)falseExpression { return self.trueExpression; }
@end

static char patternKey, optionsKey;
@implementation NSRegularExpression (AppleIvars)
- (NSString *)sim_pattern { return objc_getAssociatedObject(self, &patternKey) ?: self.pattern; }
- (NSRegularExpressionOptions)sim_options { NSNumber *n = objc_getAssociatedObject(self, &optionsKey); return n ? n.unsignedIntegerValue : self.options; }
/// Keeps the object: GNUstep's initializer only fills it in.
- (void)sim_make {
  NSString *pattern = self.sim_pattern;
  if (pattern) (void)((id (*)(id, SEL, id, NSUInteger, id *))objc_msgSend)(self, @selector(initWithPattern:options:error:), pattern, self.sim_options, NULL);
}
- (void)setSim_pattern:(NSString *)p { objc_setAssociatedObject(self, &patternKey, p, OBJC_ASSOCIATION_COPY); [self sim_make]; }
- (void)setSim_options:(NSRegularExpressionOptions)o { objc_setAssociatedObject(self, &optionsKey, @(o), OBJC_ASSOCIATION_RETAIN); [self sim_make]; }
@end

#pragma mark Searches that leave out accents

/// The text without accents, without the difference of wide characters, or in small letters, as `o` asks, and the place in `s` that each of its units comes from.
static NSString *Folded(NSString *s, NSStringCompareOptions o, NSMutableData *places) {
  NSMutableString *all = [NSMutableString string];
  NSUInteger n = s.length;
  for (NSUInteger i = 0; i < n;) {
    NSRange r = [s rangeOfComposedCharacterSequenceAtIndex:i];
    NSString *one = [s substringWithRange:r];
    if (r.length > 1 || [one characterAtIndex:0] >= 0x80) {
      if (o & NSWidthInsensitiveSearch) one = one.precomposedStringWithCompatibilityMapping;
      if (o & NSDiacriticInsensitiveSearch) {
        static NSCharacterSet *marks;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ marks = NSCharacterSet.nonBaseCharacterSet; });
        NSString *parts = one.decomposedStringWithCanonicalMapping;
        NSMutableString *left = [NSMutableString string];
        for (NSUInteger k = 0; k < parts.length; k++) {
          unichar c = [parts characterAtIndex:k];
          // A mark alone stays, and so do the parts of an emoji.
          if (!left.length || c == 0x200d || (c & 0xfff0) == 0xfe00 || ![marks characterIsMember:c]) [left appendFormat:@"%C", c];
        }
        one = left;
      }
    }
    if (o & NSCaseInsensitiveSearch) one = one.lowercaseString;
    for (NSUInteger k = 0; k < one.length; k++) [places appendBytes:&i length:sizeof i];
    [all appendString:one];
    i = NSMaxRange(r);
  }
  [places appendBytes:&n length:sizeof n];
  return all;
}
static NSRange Find(NSString *s, NSString *what, NSStringCompareOptions o, NSRange range) {
  NSMutableData *places = [NSMutableData data];
  NSString *text = Folded([s substringWithRange:range], o, places);
  what = Folded(what, o, [NSMutableData data]);
  const NSUInteger *at = places.bytes;
  NSStringCompareOptions rest = (o & (NSBackwardsSearch | NSAnchoredSearch)) | NSLiteralSearch;
  NSRange left = NSMakeRange(0, text.length);
  while (true) {
    NSRange r = [text rangeOfString:what options:rest range:left];
    if (r.location == NSNotFound || !r.length) return NSMakeRange(NSNotFound, 0);
    NSUInteger end = NSMaxRange(r);
    // Only whole characters count.
    if ((!r.location || at[r.location - 1] != at[r.location]) && at[end - 1] != at[end]) return NSMakeRange(range.location + at[r.location], at[end] - at[r.location]);
    if (o & NSAnchoredSearch) return NSMakeRange(NSNotFound, 0);
    left = o & NSBackwardsSearch ? NSMakeRange(0, end - 1) : NSMakeRange(r.location + 1, text.length - r.location - 1);
  }
}
/// GNUstep finds nothing at all when a search leaves out accents or widths.
__attribute__((constructor)) static void SearchWithoutAccents(void) {
  SEL name = @selector(rangeOfString:options:range:locale:);
  Class all[] = {NSString.class, NSClassFromString(@"GSString"), NSClassFromString(@"GSCString"), NSClassFromString(@"GSUnicodeString"), NSClassFromString(@"GSMutableString"), NSClassFromString(@"NSConstantString")};
  typedef NSRange (*Search)(NSString *, SEL, NSString *, NSStringCompareOptions, NSRange, id);
  for (size_t i = 0; i < sizeof all / sizeof *all; i++) {
    unsigned count = 0;
    Method *own = class_copyMethodList(all[i], &count);
    for (unsigned k = 0; k < count; k++) {
      if (!sel_isEqual(method_getName(own[k]), name)) continue;
      Search search = (Search)method_getImplementation(own[k]);
      method_setImplementation(own[k], imp_implementationWithBlock(^NSRange(NSString *s, NSString *what, NSStringCompareOptions o, NSRange range, id locale) {
        if (!(o & (NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch)) || o & NSRegularExpressionSearch || !what || NSMaxRange(range) > s.length) return search(s, name, what, o, range, locale);
        return Find(s, what, o, range);
      }));
    }
    free(own);
  }
}
