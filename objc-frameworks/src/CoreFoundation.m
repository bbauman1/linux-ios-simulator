// Built without ARC: these functions are the retain counting.
#include <ctype.h>
#include <unicode/utrans.h>
#import <SIMFoundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#include <stdatomic.h>

const CFAllocatorRef kCFAllocatorDefault = NULL, kCFAllocatorSystemDefault = NULL, kCFAllocatorMalloc = NULL;
static struct { Class isa; CFAllocatorContext context; } nullAllocator;  // laid out like SIMAllocator; only told apart from the others, never sent a message
const CFAllocatorRef kCFAllocatorNull = (CFAllocatorRef)&nullAllocator;
// Constants to apps, but filled in at load. As `const` they would be in read-only memory.
id simCFNull __asm__("kCFNull"), simCFTrue __asm__("kCFBooleanTrue"), simCFFalse __asm__("kCFBooleanFalse");
const CFTimeInterval kCFAbsoluteTimeIntervalSince1970 = 978307200.0, kCFAbsoluteTimeIntervalSince1904 = 3061152000.0;
const CFRunLoopMode kCFRunLoopDefaultMode = (CFRunLoopMode)@"kCFRunLoopDefaultMode", kCFRunLoopCommonModes = (CFRunLoopMode)@"kCFRunLoopCommonModes";
static const void *RetainMember(CFAllocatorRef a, const void *o) { return CFRetain(o); }
static const void *CopyMember(CFAllocatorRef a, const void *o) { return [(id)o copy]; }
static void ReleaseMember(CFAllocatorRef a, const void *o) { CFRelease(o); }
const CFArrayCallBacks kCFTypeArrayCallBacks = {0, RetainMember, ReleaseMember, CFCopyDescription, CFEqual};
const CFSetCallBacks kCFTypeSetCallBacks = {0, RetainMember, ReleaseMember, CFCopyDescription, CFEqual, CFHash};
const CFDictionaryKeyCallBacks kCFTypeDictionaryKeyCallBacks = {0, RetainMember, ReleaseMember, CFCopyDescription, CFEqual, CFHash},
  kCFCopyStringDictionaryKeyCallBacks = {0, CopyMember, ReleaseMember, CFCopyDescription, CFEqual, CFHash};
const CFDictionaryValueCallBacks kCFTypeDictionaryValueCallBacks = {0, RetainMember, ReleaseMember, CFCopyDescription, CFEqual};

@interface SIMAllocator : NSObject { @public CFAllocatorContext _c; } @end
@implementation SIMAllocator @end
CFAllocatorRef CFAllocatorCreate(CFAllocatorRef a, CFAllocatorContext *c) { SIMAllocator *o = [SIMAllocator new]; if (c) o->_c = *c; return (CFAllocatorRef)o; }
void CFAllocatorGetContext(CFAllocatorRef a, CFAllocatorContext *c) { *c = a && a != kCFAllocatorNull ? ((SIMAllocator *)a)->_c : (CFAllocatorContext){0}; }
/// For functions that take over memory. Objects here keep a copy, so it can go at once.
static void GiveBack(const void *p, CFAllocatorRef a) {
  if (!p || a == kCFAllocatorNull) return;
  CFAllocatorContext c; CFAllocatorGetContext(a, &c);
  if (c.deallocate) c.deallocate((void *)p, c.info); else if (!a) free((void *)p);
}

CFTypeRef CFRetain(CFTypeRef o) { return [(id)o retain]; }
void CFRelease(CFTypeRef o) { [(id)o release]; }
CFTypeRef CFAutorelease(CFTypeRef o) { return [(id)o autorelease]; }
CFIndex CFGetRetainCount(CFTypeRef o) { return [(id)o retainCount]; }
Boolean CFEqual(CFTypeRef a, CFTypeRef b) { return a == b || [(id)a isEqual:(id)b]; }
CFHashCode CFHash(CFTypeRef o) { return [(id)o hash]; }
CFStringRef CFCopyDescription(CFTypeRef o) { return (CFStringRef)[[(id)o description] copy]; }
enum { TypeOther = 1, TypeString, TypeData, TypeArray, TypeDictionary, TypeNumber, TypeBoolean, TypeUUID = 38 };
@interface NSObject (SIMTypeID)
- (unsigned long)sim_cfTypeID;  // Core Graphics objects have it (uikit/src/SIMBridge.h)
@end
CFTypeID CFGetTypeID(CFTypeRef ref) {
  id o = (id)ref;
  if (o == (id)kCFBooleanTrue || o == (id)kCFBooleanFalse) return TypeBoolean;
  Class classes[] = {NSString.class, NSData.class, NSArray.class, NSDictionary.class, NSNumber.class};
  for (int i = 0; i < 5; i++) if ([o isKindOfClass:classes[i]]) return TypeString + i;
  if ([o isKindOfClass:NSUUID.class]) return TypeUUID;
  return [o respondsToSelector:@selector(sim_cfTypeID)] ? [o sim_cfTypeID] : TypeOther;
}
CFTypeID CFStringGetTypeID(void) { return TypeString; }
CFTypeID CFDataGetTypeID(void) { return TypeData; }
CFTypeID CFArrayGetTypeID(void) { return TypeArray; }
CFTypeID CFDictionaryGetTypeID(void) { return TypeDictionary; }
CFTypeID CFNumberGetTypeID(void) { return TypeNumber; }
CFTypeID CFBooleanGetTypeID(void) { return TypeBoolean; }
CFTypeID CFUUIDGetTypeID(void) { return TypeUUID; }
CFAbsoluteTime CFAbsoluteTimeGetCurrent(void) { return NSDate.timeIntervalSinceReferenceDate; }

#pragma mark Strings and data

unsigned long CFStringConvertEncodingToNSStringEncoding(CFStringEncoding e) {
  switch (e) {
    case kCFStringEncodingMacRoman: return NSMacOSRomanStringEncoding;
    case kCFStringEncodingWindowsLatin1: return NSWindowsCP1252StringEncoding;
    case kCFStringEncodingISOLatin1: return NSISOLatin1StringEncoding;
    case kCFStringEncodingASCII: return NSASCIIStringEncoding;
    case kCFStringEncodingUTF16: return NSUTF16StringEncoding;
    case kCFStringEncodingUTF16BE: return NSUTF16BigEndianStringEncoding;
    case kCFStringEncodingUTF16LE: return NSUTF16LittleEndianStringEncoding;
    case kCFStringEncodingUTF32: return NSUTF32StringEncoding;
    case kCFStringEncodingUTF32BE: return NSUTF32BigEndianStringEncoding;
    case kCFStringEncodingUTF32LE: return NSUTF32LittleEndianStringEncoding;
    case kCFStringEncodingUTF8: return NSUTF8StringEncoding;
    case kCFStringEncodingNextStepLatin: return NSNEXTSTEPStringEncoding;
    case kCFStringEncodingNonLossyASCII: return NSNonLossyASCIIStringEncoding;
    case kCFStringEncodingISOLatin2: return NSISOLatin2StringEncoding;
    case kCFStringEncodingWindowsLatin2: return NSWindowsCP1250StringEncoding;
    case kCFStringEncodingWindowsCyrillic: return NSWindowsCP1251StringEncoding;
    case kCFStringEncodingWindowsGreek: return NSWindowsCP1253StringEncoding;
    case kCFStringEncodingWindowsLatin5: return NSWindowsCP1254StringEncoding;
    case kCFStringEncodingEUC_JP: return NSJapaneseEUCStringEncoding;
    case kCFStringEncodingShiftJIS: return NSShiftJISStringEncoding;
    case kCFStringEncodingISO_2022_JP: return NSISO2022JPStringEncoding;
    case kCFStringEncodingInvalidId: return kCFStringEncodingInvalidId;
    default: return 0x80000000UL | e;  // Foundation has no number of its own for the others.
  }
}
CFStringEncoding CFStringConvertNSStringEncodingToEncoding(unsigned long n) {
  static const CFStringEncoding all[] = {kCFStringEncodingUTF8, kCFStringEncodingMacRoman, kCFStringEncodingWindowsLatin1, kCFStringEncodingISOLatin1,
    kCFStringEncodingASCII, kCFStringEncodingUTF16, kCFStringEncodingUTF16BE, kCFStringEncodingUTF16LE, kCFStringEncodingUTF32, kCFStringEncodingUTF32BE, kCFStringEncodingUTF32LE,
    kCFStringEncodingNextStepLatin, kCFStringEncodingNonLossyASCII, kCFStringEncodingISOLatin2, kCFStringEncodingWindowsLatin2, kCFStringEncodingWindowsCyrillic,
    kCFStringEncodingWindowsGreek, kCFStringEncodingWindowsLatin5, kCFStringEncodingEUC_JP, kCFStringEncodingShiftJIS, kCFStringEncodingISO_2022_JP};
  for (size_t i = 0; i < sizeof all / sizeof *all; i++) if (CFStringConvertEncodingToNSStringEncoding(all[i]) == n) return all[i];
  if (n & 0x80000000UL && n <= 0xffffffffUL) return (CFStringEncoding)n & 0x7fffffff;
  return kCFStringEncodingInvalidId;
}
CFStringRef CFStringCreateWithBytes(CFAllocatorRef a, const UInt8 *b, CFIndex n, CFStringEncoding e, Boolean bom) {
  return (CFStringRef)[[NSString alloc] initWithBytes:b length:n encoding:CFStringConvertEncodingToNSStringEncoding(e)];
}
CFStringRef CFStringCreateWithCString(CFAllocatorRef a, const char *s, CFStringEncoding e) { return s ? CFStringCreateWithBytes(a, (const UInt8 *)s, strlen(s), e, false) : NULL; }
CFStringRef CFStringCreateCopy(CFAllocatorRef a, CFStringRef s) { return (CFStringRef)[(NSString *)s copy]; }
CFStringRef CFStringCreateWithCharacters(CFAllocatorRef a, const UniChar *c, CFIndex n) { return (CFStringRef)[[NSString alloc] initWithCharacters:c length:n]; }
CFStringRef CFStringCreateWithCharactersNoCopy(CFAllocatorRef a, const UniChar *c, CFIndex n, CFAllocatorRef release) {
  CFStringRef s = CFStringCreateWithCharacters(a, c, n);
  if (s) GiveBack(c, release);
  return s;
}
CFStringRef CFStringCreateWithSubstring(CFAllocatorRef a, CFStringRef s, CFRange r) { return (CFStringRef)[[(NSString *)s substringWithRange:NSMakeRange(r.location, r.length)] copy]; }
const UniChar *CFStringGetCharactersPtr(CFStringRef s) { return NULL; }
void CFStringGetCharacters(CFStringRef s, CFRange r, UniChar *out) { [(NSString *)s getCharacters:out range:NSMakeRange(r.location, r.length)]; }
Boolean CFStringHasPrefix(CFStringRef s, CFStringRef p) { return ![(NSString *)p length] || [(NSString *)s hasPrefix:(NSString *)p]; }
Boolean CFStringHasSuffix(CFStringRef s, CFStringRef p) { return ![(NSString *)p length] || [(NSString *)s hasSuffix:(NSString *)p]; }
CFTypeRef CFMakeCollectable(CFTypeRef o) { return o; }
CFStringRef CFStringCreateWithBytesNoCopy(CFAllocatorRef a, const UInt8 *b, CFIndex n, CFStringEncoding e, Boolean bom, CFAllocatorRef by) {
  CFStringRef s = CFStringCreateWithBytes(a, b, n, e, bom);
  if (s) GiveBack(b, by);
  return s;
}
CFStringRef CFStringCreateWithCStringNoCopy(CFAllocatorRef a, const char *s, CFStringEncoding e, CFAllocatorRef by) {
  return s ? CFStringCreateWithBytesNoCopy(a, (const UInt8 *)s, strlen(s), e, false, by) : NULL;
}
CFStringRef CFStringCreateWithFormat(CFAllocatorRef a, CFDictionaryRef options, CFStringRef format, ...) {
  va_list v; va_start(v, format);
  CFStringRef s = (CFStringRef)[[NSString alloc] initWithFormat:(NSString *)format arguments:v];
  va_end(v);
  return s;
}
CFStringRef __CFStringMakeConstantString(const char *s) {
  static NSMutableDictionary *all;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ all = [NSMutableDictionary new]; });
  @autoreleasepool {
    NSString *text = [NSString stringWithUTF8String:s];
    @synchronized(all) {
      NSString *known = all[text];
      if (!known) all[text] = known = text;
      return (CFStringRef)known;
    }
  }
}
CFIndex CFStringGetMaximumSizeForEncoding(CFIndex n, CFStringEncoding e) {
  switch (e) {
    case kCFStringEncodingMacRoman: case kCFStringEncodingWindowsLatin1: case kCFStringEncodingISOLatin1: case kCFStringEncodingASCII: case kCFStringEncodingNextStepLatin: return n;
    case kCFStringEncodingUTF16: return n * 2 + 2;  // with a mark for the byte order
    case kCFStringEncodingUTF16BE: case kCFStringEncodingUTF16LE: return n * 2;
    case kCFStringEncodingUTF8: return n * 3;
    default: return n * 4 + 4;
  }
}
CFRange CFStringFind(CFStringRef s, CFStringRef what, CFStringCompareFlags f) {
  NSRange r = [(NSString *)s rangeOfString:(NSString *)what options:(NSStringCompareOptions)f];
  return r.location == NSNotFound ? CFRangeMake(kCFNotFound, 0) : CFRangeMake(r.location, r.length);
}
CFIndex CFStringGetLength(CFStringRef s) { return [(NSString *)s length]; }
UniChar CFStringGetCharacterAtIndex(CFStringRef s, CFIndex i) { return [(NSString *)s characterAtIndex:i]; }
Boolean CFStringGetCString(CFStringRef s, char *out, CFIndex size, CFStringEncoding e) {
  return [(NSString *)s getCString:out maxLength:size encoding:CFStringConvertEncodingToNSStringEncoding(e)];
}
CFIndex CFStringGetBytes(CFStringRef s, CFRange range, CFStringEncoding e, UInt8 loss, Boolean external, UInt8 *buffer, CFIndex size, CFIndex *used) {
  NSStringEncoding encoding = CFStringConvertEncodingToNSStringEncoding(e);
  if (encoding == NSUTF16StringEncoding && !external) encoding = NSUTF16LittleEndianStringEncoding;  // without a mark for the byte order
  CFIndex done = 0, bytes = 0, end = range.location + range.length;
  @autoreleasepool {
    NSData *all = [[(NSString *)s substringWithRange:NSMakeRange(range.location, range.length)] dataUsingEncoding:encoding allowLossyConversion:NO];
    if (all && (!buffer || (CFIndex)[all length] <= size)) {
      if (buffer) memcpy(buffer, [all bytes], [all length]);
      bytes = [all length]; done = range.length;
    }
    // Whole characters at a time, so that a pair or an accent isn't torn
    while (range.location + done < end) {
      NSRange one = [(NSString *)s rangeOfComposedCharacterSequenceAtIndex:range.location + done];
      CFIndex stop = MIN((CFIndex)NSMaxRange(one), end), from = range.location + done;
      NSData *data = [[(NSString *)s substringWithRange:NSMakeRange(from, stop - from)] dataUsingEncoding:encoding allowLossyConversion:NO];
      if (!data) {
        if (!loss) break;
        data = [NSData dataWithBytes:&loss length:1];
      }
      CFIndex length = [data length];
      if (buffer) {
        if (bytes + length > size) break;
        memcpy(buffer + bytes, [data bytes], length);
      }
      bytes += length; done = stop - range.location;
    }
  }
  if (used) *used = bytes;
  return done;
}
CFComparisonResult CFStringCompare(CFStringRef a, CFStringRef b, CFStringCompareFlags f) { return (CFComparisonResult)[(NSString *)a compare:(NSString *)b options:(NSStringCompareOptions)f]; }

CFDataRef CFDataCreate(CFAllocatorRef a, const UInt8 *b, CFIndex n) { return (CFDataRef)[[NSData alloc] initWithBytes:b length:n]; }
CFDataRef CFDataCreateWithBytesNoCopy(CFAllocatorRef a, const UInt8 *b, CFIndex n, CFAllocatorRef release) {
  if (release == kCFAllocatorNull) return (CFDataRef)[[NSData alloc] initWithBytesNoCopy:(void *)b length:n freeWhenDone:NO];
  CFAllocatorContext c; CFAllocatorGetContext(release, &c);
  if (!c.deallocate) return (CFDataRef)[[NSData alloc] initWithBytesNoCopy:(void *)b length:n freeWhenDone:YES];
  CFDataRef d = CFDataCreate(a, b, n); c.deallocate((void *)b, c.info); return d;
}
CFMutableDataRef CFDataCreateMutable(CFAllocatorRef a, CFIndex n) { return (CFMutableDataRef)[[NSMutableData alloc] init]; }
CFIndex CFDataGetLength(CFDataRef d) { return [(NSData *)d length]; }
const UInt8 *CFDataGetBytePtr(CFDataRef d) { return [(NSData *)d bytes]; }
void CFDataGetBytes(CFDataRef d, CFRange r, UInt8 *to) { [(NSData *)d getBytes:to range:NSMakeRange(r.location, r.length)]; }
UInt8 *CFDataGetMutableBytePtr(CFMutableDataRef d) { return [(NSMutableData *)d mutableBytes]; }
void CFDataSetLength(CFMutableDataRef d, CFIndex n) { ((NSMutableData *)d).length = n; }
void CFDataAppendBytes(CFMutableDataRef d, const UInt8 *b, CFIndex n) { [(NSMutableData *)d appendBytes:b length:n]; }

CFAllocatorRef CFAllocatorGetDefault(void) { return kCFAllocatorDefault; }
CFIndex CFErrorGetCode(CFErrorRef e) { return ((NSError *)e).code; }
CFStringRef CFErrorCopyDescription(CFErrorRef e) { return (CFStringRef)[[(NSError *)e localizedDescription] copy]; }

#pragma mark Collections

CFArrayRef CFArrayCreate(CFAllocatorRef a, const void **v, CFIndex n, const CFArrayCallBacks *c) {
  NSArray *x = [[NSArray alloc] initWithObjects:(const id *)v count:n];
  // The array has retained its members. If the callback is to do that, or to take over the caller's reference, undo ours.
  if (c && c->retain && c->retain != RetainMember) for (CFIndex i = 0; i < n; i++) CFRelease(c->retain(a, v[i]));
  return (CFArrayRef)x;
}
CFMutableArrayRef CFArrayCreateMutable(CFAllocatorRef a, CFIndex n, const CFArrayCallBacks *c) { return (CFMutableArrayRef)[[NSMutableArray alloc] init]; }
CFIndex CFArrayGetCount(CFArrayRef x) { return [(NSArray *)x count]; }
const void *CFArrayGetValueAtIndex(CFArrayRef x, CFIndex i) { return [(NSArray *)x objectAtIndex:i]; }
void CFArrayAppendValue(CFMutableArrayRef x, const void *v) { [(NSMutableArray *)x addObject:(id)v]; }
// The two kinds of set answer to the same names.
CFMutableSetRef CFSetCreateMutable(CFAllocatorRef a, CFIndex n, const CFSetCallBacks *c) {
  return (CFMutableSetRef)(c && c->retain ? (id)[[NSMutableSet alloc] init] : (id)[[NSHashTable alloc] initWithOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality capacity:0]);
}
CFIndex CFSetGetCount(CFSetRef s) { return [(NSSet *)s count]; }
Boolean CFSetContainsValue(CFSetRef s, const void *v) { return [(NSSet *)s containsObject:(id)v]; }
void CFSetAddValue(CFMutableSetRef s, const void *v) { [(NSMutableSet *)s addObject:(id)v]; }
void CFSetRemoveValue(CFMutableSetRef s, const void *v) { [(NSMutableSet *)s removeObject:(id)v]; }
void CFSetRemoveAllValues(CFMutableSetRef s) { [(NSMutableSet *)s removeAllObjects]; }
// NSDictionary copies its keys. A CFDictionary keeps the very objects, or without callbacks just the pointers.
@interface SIMCFDictionary : NSMutableDictionary { NSMapTable *_table; } @end
@implementation SIMCFDictionary
- (instancetype)initWithKeys:(const CFDictionaryKeyCallBacks *)k values:(const CFDictionaryValueCallBacks *)v {
  if (!(self = [super init])) return nil;
  NSPointerFunctionsOptions keys = k && k->retain ? NSPointerFunctionsStrongMemory : NSPointerFunctionsOpaqueMemory;
  // Only the usual comparison asks the objects. Any other is taken to compare pointers, which is what they are used for.
  keys |= k && k->equal == CFEqual ? NSPointerFunctionsObjectPersonality : k && k->retain ? NSPointerFunctionsObjectPointerPersonality : NSPointerFunctionsOpaquePersonality;
  NSPointerFunctionsOptions values = v && v->retain ? NSPointerFunctionsStrongMemory : NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality;
  _table = [[NSMapTable alloc] initWithKeyOptions:keys valueOptions:values capacity:0];
  return self;
}
- (void)dealloc { [_table release]; [super dealloc]; }
- (NSUInteger)count { return _table.count; }
- (id)objectForKey:(id)k { return k ? [_table objectForKey:k] : nil; }
- (NSEnumerator *)keyEnumerator { return [_table keyEnumerator]; }
- (NSEnumerator *)objectEnumerator { return [_table objectEnumerator]; }
- (void)setObject:(id)o forKey:(id)k { [_table setObject:o forKey:k]; }
- (void)removeObjectForKey:(id)k { [_table removeObjectForKey:k]; }
- (void)removeAllObjects { [_table removeAllObjects]; }
@end
CFDictionaryRef CFDictionaryCreate(CFAllocatorRef a, const void **k, const void **v, CFIndex n, const CFDictionaryKeyCallBacks *kc, const CFDictionaryValueCallBacks *vc) {
  if (kc && kc->retain == CopyMember) return (CFDictionaryRef)[[NSDictionary alloc] initWithObjects:(const id *)v forKeys:(const id *)k count:n];
  SIMCFDictionary *d = [[SIMCFDictionary alloc] initWithKeys:kc values:vc];
  for (CFIndex i = 0; i < n; i++) if (![d objectForKey:(id)k[i]]) [d setObject:(id)v[i] forKey:(id)k[i]];
  return (CFDictionaryRef)d;
}
CFMutableDictionaryRef CFDictionaryCreateMutable(CFAllocatorRef a, CFIndex n, const CFDictionaryKeyCallBacks *k, const CFDictionaryValueCallBacks *v) {
  return (CFMutableDictionaryRef)(k && k->retain == CopyMember ? [[NSMutableDictionary alloc] init] : [[SIMCFDictionary alloc] initWithKeys:k values:v]);
}
CFIndex CFDictionaryGetCount(CFDictionaryRef d) { return [(NSDictionary *)d count]; }
const void *CFDictionaryGetValue(CFDictionaryRef d, const void *k) { return [(NSDictionary *)d objectForKey:(id)k]; }
Boolean CFDictionaryContainsKey(CFDictionaryRef d, const void *k) { return CFDictionaryGetValue(d, k) != NULL; }
void CFDictionarySetValue(CFMutableDictionaryRef d, const void *k, const void *v) { [(NSMutableDictionary *)d setObject:(id)v forKey:(id)k]; }
void CFDictionaryAddValue(CFMutableDictionaryRef d, const void *k, const void *v) { if (!CFDictionaryContainsKey(d, k)) CFDictionarySetValue(d, k, v); }
void CFDictionaryRemoveValue(CFMutableDictionaryRef d, const void *k) { [(NSMutableDictionary *)d removeObjectForKey:(id)k]; }

#pragma mark Numbers

#define EACH_NUMBER(X) X(SInt8, int8_t, Char, char) X(Char, char, Char, char) X(SInt16, int16_t, Short, short) X(Short, short, Short, short) \
  X(SInt32, int32_t, Int, int) X(Int, int, Int, int) X(SInt64, int64_t, LongLong, longLong) X(Long, long, Long, long) X(LongLong, long long, LongLong, longLong) \
  X(CFIndex, CFIndex, Long, long) X(NSInteger, NSInteger, Integer, integer) X(Float32, float, Float, float) X(Float, float, Float, float) \
  X(Float64, double, Double, double) X(Double, double, Double, double) X(CGFloat, CGFloat, Double, double)
CFNumberRef CFNumberCreate(CFAllocatorRef a, CFNumberType t, const void *v) {
  switch (t) {
#define X(name, type, with, get) case kCFNumber##name##Type: return (CFNumberRef)[[NSNumber alloc] initWith##with:*(const type *)v];
    EACH_NUMBER(X)
#undef X
  }
  return NULL;
}
Boolean CFNumberGetValue(CFNumberRef n, CFNumberType t, void *v) {
  switch (t) {
#define X(name, type, with, get) case kCFNumber##name##Type: *(type *)v = [(NSNumber *)n get##Value]; return true;
    EACH_NUMBER(X)
#undef X
  }
  return false;
}
Boolean CFBooleanGetValue(CFBooleanRef b) { return [(NSNumber *)b boolValue]; }

#pragma mark Attributed strings and UUIDs

CFAttributedStringRef CFAttributedStringCreate(CFAllocatorRef a, CFStringRef s, CFDictionaryRef attributes) {
  return (CFAttributedStringRef)[[NSAttributedString alloc] initWithString:(NSString *)s attributes:(NSDictionary *)attributes];
}
CFIndex CFAttributedStringGetLength(CFAttributedStringRef s) { return [(NSAttributedString *)s length]; }
CFUUIDRef CFUUIDCreate(CFAllocatorRef a) { return (CFUUIDRef)[NSUUID.UUID retain]; }
CFStringRef CFUUIDCreateString(CFAllocatorRef a, CFUUIDRef u) { return (CFStringRef)[[(NSUUID *)u UUIDString] copy]; }

#pragma mark Run loops

@interface SIMRunLoopObserver : NSObject { @public CFOptionFlags _activities; bool _repeats, _invalid; CFIndex _order; void (^_block)(CFRunLoopObserverRef, CFRunLoopActivity); }
@end
@implementation SIMRunLoopObserver
- (void)dealloc { [_block release]; [super dealloc]; }
@end
static char observersKey;
static NSMutableArray *Observers(NSRunLoop *r, bool make) {
  NSMutableArray *a = objc_getAssociatedObject(r, &observersKey);
  if (!a && make) objc_setAssociatedObject(r, &observersKey, a = [NSMutableArray array], OBJC_ASSOCIATION_RETAIN);
  return a;
}
static void Notify(NSRunLoop *r, CFRunLoopActivity activity) {
  NSMutableArray *all = Observers(r, false);
  if (!all) return;
  NSArray *now;
  @synchronized(all) { now = [all copy]; }  // kept here, because an observer may drain the pool
  for (SIMRunLoopObserver *o in now) {
    if (o->_invalid || !(o->_activities & activity)) continue;
    if (!o->_repeats) CFRunLoopObserverInvalidate((CFRunLoopObserverRef)o);
    o->_block((CFRunLoopObserverRef)o, activity);
    if (o->_invalid) @synchronized(all) { [all removeObjectIdenticalTo:o]; }
  }
  [now release];
}
/// Whether a block came in through CFRunLoopPerformBlock while the others ran
static bool BlocksWait(NSRunLoop *r) {
  NSMutableArray *all = Observers(r, false);
  if (all) @synchronized(all) { for (SIMRunLoopObserver *o in all) if (!o->_invalid && !o->_repeats && o->_activities == kCFRunLoopBeforeSources) return true; }
  return false;
}
static char LoopThread;  // the thread of a run loop, for CFRunLoopWakeUp
static void NoteThread(NSRunLoop *r) {
  if (!objc_getAssociatedObject(r, &LoopThread)) objc_setAssociatedObject(r, &LoopThread, NSThread.currentThread, OBJC_ASSOCIATION_RETAIN);
}
static _Thread_local bool handledSource;
static BOOL (*runMode)(id, SEL, NSString *, NSDate *);
static BOOL RunMode(NSRunLoop *self, SEL _cmd, NSString *mode, NSDate *date) {
  NoteThread(self);
  Notify(self, kCFRunLoopEntry);
  Notify(self, kCFRunLoopBeforeTimers);
  handledSource = false;
  Notify(self, kCFRunLoopBeforeSources);
  bool handled = handledSource || BlocksWait(self);  // then this turn is over, so it only looks at what else is ready
  Notify(self, kCFRunLoopBeforeWaiting);
  BOOL ran = runMode(self, _cmd, mode, handled ? nil : date) || handled;
  Notify(self, kCFRunLoopAfterWaiting);
  Notify(self, kCFRunLoopExit);
  return ran;
}
__attribute__((constructor)) static void Setup(void) {
  @autoreleasepool {
    simCFNull = [NSNull.null retain];
    simCFTrue = [[NSNumber alloc] initWithBool:YES];
    simCFFalse = [[NSNumber alloc] initWithBool:NO];
    Method m = class_getInstanceMethod(NSRunLoop.class, @selector(runMode:beforeDate:));
    runMode = (void *)method_setImplementation(m, (IMP)RunMode);
  }
}
CFRunLoopRef CFRunLoopGetMain(void) { return (CFRunLoopRef)NSRunLoop.mainRunLoop; }
CFRunLoopRef CFRunLoopGetCurrent(void) { NSRunLoop *r = NSRunLoop.currentRunLoop; NoteThread(r); return (CFRunLoopRef)r; }
CFRunLoopMode CFRunLoopCopyCurrentMode(CFRunLoopRef r) { return (CFRunLoopMode)[[(NSRunLoop *)r currentMode] copy]; }
CFRunLoopObserverRef CFRunLoopObserverCreateWithHandler(CFAllocatorRef a, CFOptionFlags activities, Boolean repeats, CFIndex order, void (^block)(CFRunLoopObserverRef, CFRunLoopActivity)) {
  SIMRunLoopObserver *o = [SIMRunLoopObserver new];
  o->_activities = activities; o->_repeats = repeats; o->_order = order; o->_block = [block copy];
  return (CFRunLoopObserverRef)o;
}
CFRunLoopObserverRef CFRunLoopObserverCreate(CFAllocatorRef a, CFOptionFlags activities, Boolean repeats, CFIndex order, CFRunLoopObserverCallBack call, CFRunLoopObserverContext *context) {
  void *info = context ? context->info : NULL;
  if (context && context->retain) context->retain(info);  // given back only when the process ends
  return CFRunLoopObserverCreateWithHandler(a, activities, repeats, order, ^(CFRunLoopObserverRef o, CFRunLoopActivity activity) { call(o, activity, info); });
}
void CFRunLoopAddObserver(CFRunLoopRef r, CFRunLoopObserverRef ref, CFRunLoopMode mode) {
  SIMRunLoopObserver *o = (SIMRunLoopObserver *)ref;
  NSMutableArray *all = Observers((NSRunLoop *)r, true);
  @synchronized(all) {
    if ([all indexOfObjectIdenticalTo:o] != NSNotFound) return;
    NSUInteger i = 0;
    while (i < all.count && ((SIMRunLoopObserver *)all[i])->_order <= o->_order) i++;
    [all insertObject:o atIndex:i];
  }
}
void CFRunLoopRemoveObserver(CFRunLoopRef r, CFRunLoopObserverRef o, CFRunLoopMode mode) {
  NSMutableArray *all = Observers((NSRunLoop *)r, false);
  if (all) @synchronized(all) { [all removeObjectIdenticalTo:(id)o]; }
}
void CFRunLoopObserverInvalidate(CFRunLoopObserverRef o) { ((SIMRunLoopObserver *)o)->_invalid = true; }
Boolean CFRunLoopObserverIsValid(CFRunLoopObserverRef o) { return !((SIMRunLoopObserver *)o)->_invalid; }
const double kCFCoreFoundationVersionNumber = 3208;
// A source is an observer that acts only when it has been signalled.
@interface SIMRunLoopSource : NSObject { @public SIMRunLoopObserver *_observer; CFRunLoopSourceContext _c; _Atomic(bool) _signalled; NSMutableArray *_loops; }
@end
@implementation SIMRunLoopSource
- (void)dealloc { [_observer release]; [_loops release]; if (_c.release) _c.release(_c.info); [super dealloc]; }
@end
CFRunLoopSourceRef CFRunLoopSourceCreate(CFAllocatorRef a, CFIndex order, CFRunLoopSourceContext *context) {
  SIMRunLoopSource *s = [SIMRunLoopSource new];
  s->_c = *context;
  if (s->_c.retain) s->_c.info = (void *)s->_c.retain(s->_c.info);
  __block SIMRunLoopSource *weak = s;  // the run loop keeps the source, see CFRunLoopAddSource
  s->_observer = (SIMRunLoopObserver *)CFRunLoopObserverCreateWithHandler(a, kCFRunLoopBeforeSources, true, order, ^(CFRunLoopObserverRef o, CFRunLoopActivity activity) {
    SIMRunLoopSource *me = [weak retain];
    if (atomic_exchange(&me->_signalled, false) && me->_c.perform) { me->_c.perform(me->_c.info); handledSource = true; }
    [me release];
  });
  return (CFRunLoopSourceRef)s;
}
void CFRunLoopAddSource(CFRunLoopRef r, CFRunLoopSourceRef ref, CFRunLoopMode mode) {
  SIMRunLoopSource *s = (SIMRunLoopSource *)ref;
  if (s->_observer->_invalid || CFRunLoopContainsSource(r, ref, mode)) return;
  @autoreleasepool {  // plain C has none of its own
  objc_setAssociatedObject((id)r, s, s, OBJC_ASSOCIATION_RETAIN);
  @synchronized(s) { if (!s->_loops) s->_loops = [NSMutableArray new]; [s->_loops addObject:@[(id)r, (id)mode]]; }
  CFRunLoopAddObserver(r, (CFRunLoopObserverRef)s->_observer, mode);
  if (s->_c.schedule) s->_c.schedule(s->_c.info, r, mode);
  }
}
void CFRunLoopRemoveSource(CFRunLoopRef r, CFRunLoopSourceRef ref, CFRunLoopMode mode) {
  SIMRunLoopSource *s = (SIMRunLoopSource *)ref;
  if (!CFRunLoopContainsSource(r, ref, mode)) return;
  [s retain];
  @autoreleasepool {
  @synchronized(s) { for (NSUInteger i = s->_loops.count; i--;) if (s->_loops[i][0] == (id)r) [s->_loops removeObjectAtIndex:i]; }
  CFRunLoopRemoveObserver(r, (CFRunLoopObserverRef)s->_observer, mode);
  if (s->_c.cancel) s->_c.cancel(s->_c.info, r, mode);
  objc_setAssociatedObject((id)r, s, nil, OBJC_ASSOCIATION_RETAIN);
  }
  [s release];
}
Boolean CFRunLoopContainsSource(CFRunLoopRef r, CFRunLoopSourceRef s, CFRunLoopMode mode) {
  NSMutableArray *all = Observers((NSRunLoop *)r, false);
  if (!all) return false;
  @synchronized(all) { return [all indexOfObjectIdenticalTo:((SIMRunLoopSource *)s)->_observer] != NSNotFound; }
}
void CFRunLoopSourceSignal(CFRunLoopSourceRef s) { atomic_store(&((SIMRunLoopSource *)s)->_signalled, true); }
/// Takes it out of its run loops too, which then let go of it.
void CFRunLoopSourceInvalidate(CFRunLoopSourceRef ref) {
  SIMRunLoopSource *s = [(SIMRunLoopSource *)ref retain];
  s->_observer->_invalid = true;
  NSArray *loops;
  @synchronized(s) { loops = [s->_loops copy]; }
  for (NSArray *l in loops) CFRunLoopRemoveSource((CFRunLoopRef)l[0], ref, (CFRunLoopMode)l[1]);
  [loops release]; [s release];
}
Boolean CFRunLoopSourceIsValid(CFRunLoopSourceRef s) { return !((SIMRunLoopSource *)s)->_observer->_invalid; }
@interface NSObject (SIMRunLoopWake) - (void)simNothing; @end
@implementation NSObject (SIMRunLoopWake) - (void)simNothing {} @end
void CFRunLoopWakeUp(CFRunLoopRef r) {
  NSThread *t = r == CFRunLoopGetMain() ? NSThread.mainThread : objc_getAssociatedObject((id)r, &LoopThread);
  if (t && !t.isFinished) [(id)NSNull.null performSelector:@selector(simNothing) onThread:t withObject:nil waitUntilDone:NO];
}
static char Stopped;  // on a run loop that was told to stop
CFRunLoopRunResult CFRunLoopRunInMode(CFRunLoopMode mode, double seconds, Boolean once) {
  NSRunLoop *r = NSRunLoop.currentRunLoop; NoteThread(r); NSDate *end = [NSDate dateWithTimeIntervalSinceNow:seconds]; NSString *m = CFEqual(mode, kCFRunLoopDefaultMode) ? NSDefaultRunLoopMode : (NSString *)mode;
  do {
    @autoreleasepool { handledSource = false; if (![r runMode:m beforeDate:end]) return kCFRunLoopRunFinished; }
    if (objc_getAssociatedObject(r, &Stopped)) { objc_setAssociatedObject(r, &Stopped, nil, OBJC_ASSOCIATION_RETAIN); return kCFRunLoopRunStopped; }
    if (once && handledSource) return kCFRunLoopRunHandledSource;
  } while (end.timeIntervalSinceNow > 0);
  return kCFRunLoopRunTimedOut;
}
void CFRunLoopRun(void) { while (CFRunLoopRunInMode(kCFRunLoopDefaultMode, 1e9, false) == kCFRunLoopRunTimedOut) {} }
void CFRunLoopStop(CFRunLoopRef r) { objc_setAssociatedObject((id)r, &Stopped, @YES, OBJC_ASSOCIATION_RETAIN); CFRunLoopWakeUp(r); }
void CFRunLoopPerformBlock(CFRunLoopRef r, CFTypeRef mode, void (^block)(void)) {
  // Runs on the next turn, whatever the mode.
  CFRunLoopObserverRef o = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopBeforeSources, false, 0, ^(CFRunLoopObserverRef x, CFRunLoopActivity a) { block(); });
  CFRunLoopAddObserver(r, o, kCFRunLoopCommonModes);
  CFRelease(o);
}
@interface SIMTimerTarget : NSObject { @public CFRunLoopTimerCallBack _call; CFRunLoopTimerContext _context; void (^_block)(CFRunLoopTimerRef); } @end
@implementation SIMTimerTarget
- (void)fire:(NSTimer *)t { if (_block) _block((CFRunLoopTimerRef)t); else _call((CFRunLoopTimerRef)t, _context.info); }
- (void)dealloc { if (_context.release) _context.release(_context.info); [_block release]; [super dealloc]; }
@end
static CFRunLoopTimerRef Timer(SIMTimerTarget *target, CFAbsoluteTime at, CFTimeInterval interval) {
  NSTimer *t = [[NSTimer alloc] initWithFireDate:[NSDate dateWithTimeIntervalSinceReferenceDate:at] interval:interval target:target selector:@selector(fire:) userInfo:nil repeats:interval > 0];
  [target release]; return (CFRunLoopTimerRef)t;
}
CFRunLoopTimerRef CFRunLoopTimerCreate(CFAllocatorRef a, CFAbsoluteTime at, CFTimeInterval interval, CFOptionFlags flags, CFIndex order, CFRunLoopTimerCallBack call, CFRunLoopTimerContext *context) {
  SIMTimerTarget *target = [SIMTimerTarget new]; target->_call = call;
  if (context) { target->_context = *context; if (context->retain) target->_context.info = (void *)context->retain(context->info); }
  return Timer(target, at, interval);
}
CFRunLoopTimerRef CFRunLoopTimerCreateWithHandler(CFAllocatorRef a, CFAbsoluteTime at, CFTimeInterval interval, CFOptionFlags flags, CFIndex order, void (^block)(CFRunLoopTimerRef)) {
  SIMTimerTarget *target = [SIMTimerTarget new]; target->_block = [block copy]; return Timer(target, at, interval);
}
void CFRunLoopTimerInvalidate(CFRunLoopTimerRef t) { [(NSTimer *)t invalidate]; }
Boolean CFRunLoopTimerIsValid(CFRunLoopTimerRef t) { return [(NSTimer *)t isValid]; }
CFAbsoluteTime CFRunLoopTimerGetNextFireDate(CFRunLoopTimerRef t) { return [(NSTimer *)t fireDate].timeIntervalSinceReferenceDate; }
void CFRunLoopTimerSetNextFireDate(CFRunLoopTimerRef t, CFAbsoluteTime at) { [(NSTimer *)t setFireDate:[NSDate dateWithTimeIntervalSinceReferenceDate:at]]; }
CFTimeInterval CFRunLoopTimerGetInterval(CFRunLoopTimerRef t) { return [(NSTimer *)t timeInterval]; }
Boolean CFRunLoopTimerDoesRepeat(CFRunLoopTimerRef t) { return [(NSTimer *)t timeInterval] > 0; }
void CFRunLoopAddTimer(CFRunLoopRef r, CFRunLoopTimerRef timer, CFRunLoopMode mode) {
  if (!r || !timer) return;
  NSRunLoop *loop = (__bridge NSRunLoop *)r;
  NSTimer *t = (__bridge NSTimer *)timer;
  // GNUstep has its own names for these two.
  NSString *m = CFEqual(mode, kCFRunLoopCommonModes) ? NSRunLoopCommonModes : CFEqual(mode, kCFRunLoopDefaultMode) ? NSDefaultRunLoopMode : (__bridge NSString *)mode;
  if (loop == NSRunLoop.currentRunLoop) { [loop addTimer:t forMode:m]; return; }
  CFRunLoopPerformBlock(r, kCFRunLoopCommonModes, ^{ [loop addTimer:t forMode:m]; });
  CFRunLoopWakeUp(r);
}

#pragma mark Bundles
const CFStringRef kCFBundleVersionKey = (CFStringRef) @"CFBundleVersion", kCFBundleNameKey = (CFStringRef) @"CFBundleName", kCFBundleIdentifierKey = (CFStringRef) @"CFBundleIdentifier",
    kCFBundleExecutableKey = (CFStringRef) @"CFBundleExecutable";
CFBundleRef CFBundleGetMainBundle(void) { return (CFBundleRef)[NSBundle mainBundle]; }
CFBundleRef CFBundleGetBundleWithIdentifier(CFStringRef i) { return i ? (CFBundleRef)[NSBundle bundleWithIdentifier:(NSString *)i] : NULL; }
CFStringRef CFBundleGetIdentifier(CFBundleRef b) { return (CFStringRef)[(NSBundle *)b bundleIdentifier]; }
CFTypeRef CFBundleGetValueForInfoDictionaryKey(CFBundleRef b, CFStringRef key) { return (CFTypeRef)[(NSBundle *)b objectForInfoDictionaryKey:(NSString *)key]; }
CFDictionaryRef CFBundleGetInfoDictionary(CFBundleRef b) { return (CFDictionaryRef)[(NSBundle *)b infoDictionary]; }
CFURLRef CFBundleCopyResourceURL(CFBundleRef b, CFStringRef name, CFStringRef type, CFStringRef folder) {
  NSString *path = [(NSBundle *)b pathForResource:(NSString *)name ofType:(NSString *)type inDirectory:(NSString *)folder];
  return path ? (CFURLRef)[[NSURL alloc] initFileURLWithPath:path] : NULL;
}
const char *CFStringGetCStringPtr(CFStringRef s, CFStringEncoding e) { return e == kCFStringEncodingUTF8 || (e == kCFStringEncodingASCII && [(NSString *)s canBeConvertedToEncoding:NSASCIIStringEncoding]) ? [(NSString *)s UTF8String] : NULL; }

#pragma mark Transforms
// Each name is the ICU transform it stands for.
const CFStringRef kCFStringTransformStripCombiningMarks = (CFStringRef) @"NFD; [:Mn:] Remove; NFC";
const CFStringRef kCFStringTransformStripDiacritics = (CFStringRef) @"NFD; [:Diacritic:] Remove; NFC";
const CFStringRef kCFStringTransformToLatin = (CFStringRef) @"Any-Latin";
const CFStringRef kCFStringTransformFullwidthHalfwidth = (CFStringRef) @"Fullwidth-Halfwidth";
const CFStringRef kCFStringTransformLatinKatakana = (CFStringRef) @"Latin-Katakana";
const CFStringRef kCFStringTransformLatinHiragana = (CFStringRef) @"Latin-Hiragana";
const CFStringRef kCFStringTransformHiraganaKatakana = (CFStringRef) @"Hiragana-Katakana";
const CFStringRef kCFStringTransformMandarinLatin = (CFStringRef) @"Han-Latin";
const CFStringRef kCFStringTransformLatinHangul = (CFStringRef) @"Latin-Hangul";
const CFStringRef kCFStringTransformLatinArabic = (CFStringRef) @"Latin-Arabic";
const CFStringRef kCFStringTransformLatinHebrew = (CFStringRef) @"Latin-Hebrew";
const CFStringRef kCFStringTransformLatinThai = (CFStringRef) @"Latin-Thai";
const CFStringRef kCFStringTransformLatinCyrillic = (CFStringRef) @"Latin-Cyrillic";
const CFStringRef kCFStringTransformLatinGreek = (CFStringRef) @"Latin-Greek";
const CFStringRef kCFStringTransformToXMLHex = (CFStringRef) @"Any-Hex/XML";
const CFStringRef kCFStringTransformToUnicodeName = (CFStringRef) @"Any-Name";
Boolean CFStringTransform(CFMutableStringRef string, CFRange *range, CFStringRef transform, Boolean reverse) {
  NSMutableString *s = (NSMutableString *)string;
  if (!s || !transform) return false;
  NSRange r = range ? NSMakeRange(range->location, range->length) : NSMakeRange(0, s.length);
  NSString *name = (NSString *)transform;
  UChar id[256];
  if (name.length >= 256 || NSMaxRange(r) > s.length) return false;
  [name getCharacters:id range:NSMakeRange(0, name.length)];
  UErrorCode e = U_ZERO_ERROR;
  UTransliterator *t = utrans_openU(id, (int32_t)name.length, reverse ? UTRANS_REVERSE : UTRANS_FORWARD, NULL, 0, NULL, &e);
  if (U_FAILURE(e)) return false;
  int32_t length = (int32_t)r.length, room = length * 4 + 64, end;
  UChar *text = NULL;
  for (;;) {
    UChar *more = realloc(text, room * sizeof(UChar));
    if (more) text = more;
    else { free(text); utrans_close(t); return false; }
    [s getCharacters:text range:r];
    int32_t n = length;
    end = length, e = U_ZERO_ERROR;
    utrans_transUChars(t, text, &n, room, 0, &end, &e);
    if (e != U_BUFFER_OVERFLOW_ERROR || room > 1 << 28) break;
    room = MAX(room * 2, n + 1);
  }
  utrans_close(t);
  if (U_SUCCESS(e)) {
    [s replaceCharactersInRange:r withString:[NSString stringWithCharacters:text length:end]];
    if (range) range->length = end;
  }
  free(text);
  return U_SUCCESS(e);
}

#pragma mark What Foundation has on Apple's systems and GNUstep's lacks

@implementation NSData (SIMFoundation)
- (id)initWithBase64Encoding:(NSString *)s { return [self initWithBase64EncodedString:s options:NSDataBase64DecodingIgnoreUnknownCharacters]; }
- (NSString *)base64Encoding { return [self base64EncodedStringWithOptions:0]; }
@end
@implementation NSData (SIMFoundationURL)
- (id)initWithContentsOfURL:(NSURL *)u options:(NSDataReadingOptions)o error:(NSError **)e {
  if ((self = [self initWithContentsOfURL:u])) return self;
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:u ? [NSDictionary dictionaryWithObject:u forKey:NSURLErrorKey] : nil];
  return nil;
}
- (id)initWithContentsOfFile:(NSString *)p options:(NSDataReadingOptions)o error:(NSError **)e {
  if ((self = [self initWithContentsOfFile:p])) return self;
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:p ? [NSDictionary dictionaryWithObject:p forKey:NSFilePathErrorKey] : nil];
  return nil;
}
+ (id)dataWithContentsOfFile:(NSString *)p options:(NSDataReadingOptions)o error:(NSError **)e { return [[[self alloc] initWithContentsOfFile:p options:o error:e] autorelease]; }
+ (id)dataWithContentsOfURL:(NSURL *)u options:(NSDataReadingOptions)o error:(NSError **)e { return [[[self alloc] initWithContentsOfURL:u options:o error:e] autorelease]; }
@end
@interface SIMLinkResult : NSTextCheckingResult {
@public
  NSRange found;
  NSURL *link;
  NSString *number;  // set for a phone number
}
@end
@implementation SIMLinkResult
- (void)dealloc { [link release]; [number release]; [super dealloc]; }
- (NSRange)range { return found; }
- (NSUInteger)numberOfRanges { return 1; }
- (NSRange)rangeAtIndex:(NSUInteger)i { return i ? NSMakeRange(NSNotFound, 0) : found; }
- (NSTextCheckingType)resultType { return number ? NSTextCheckingTypePhoneNumber : NSTextCheckingTypeLink; }
- (NSString *)phoneNumber { return number; }
- (NSURL *)URL { return link; }
- (NSTextCheckingResult *)resultByAdjustingRangesWithOffset:(NSInteger)o {
  SIMLinkResult *l = [[SIMLinkResult new] autorelease];
  l->found = NSMakeRange(found.location + o, found.length), l->link = [link retain], l->number = [number retain];
  return l;
}
@end
@implementation NSTextCheckingResult (SIMFoundation)
+ (NSTextCheckingResult *)linkCheckingResultWithRange:(NSRange)r URL:(NSURL *)u {
  SIMLinkResult *l = [[SIMLinkResult new] autorelease];
  l->found = r, l->link = [u retain];
  return l;
}
+ (NSTextCheckingResult *)phoneNumberCheckingResultWithRange:(NSRange)r phoneNumber:(NSString *)n {
  SIMLinkResult *l = [[SIMLinkResult new] autorelease];
  l->found = r, l->number = [n copy];
  return l;
}
@end
@implementation NSDataDetector {
  NSTextCheckingTypes _types;
}
+ (NSDataDetector *)dataDetectorWithTypes:(NSTextCheckingTypes)t error:(NSError **)e { return [[[self alloc] initWithTypes:t error:e] autorelease]; }
- (instancetype)initWithTypes:(NSTextCheckingTypes)t error:(NSError **)e {
  NSMutableArray *forms = [NSMutableArray array];
  if (t & NSTextCheckingTypeLink) [forms addObject:@"(?:[a-z][a-z0-9+.-]*://|www\\.)[^\\s<>\"]*[^\\s<>\".,;:!?')\\]]|\\b(?:[a-z0-9-]+\\.)+(?:com|org|net|io|dev|app|me|edu|gov)\\b(?:/[^\\s<>\"]*[^\\s<>\".,;:!?')\\]])?"];
  if (t & NSTextCheckingTypePhoneNumber) [forms addObject:@"(?<![\\w.])\\+?\\(?\\d[\\d ().-]{5,16}\\d(?![\\w])"];
  if (!forms.count) [forms addObject:@"(?!)"];
  if ((self = [super initWithPattern:[forms componentsJoinedByString:@"|"] options:NSRegularExpressionCaseInsensitive error:e])) _types = t;
  return self;
}
- (NSTextCheckingTypes)checkingTypes { return _types; }
- (NSArray *)matchesInString:(NSString *)s options:(NSMatchingOptions)o range:(NSRange)r {
  NSMutableArray *out = [NSMutableArray array];
  for (NSTextCheckingResult *m in [super matchesInString:s options:o range:r]) {
    NSString *text = [s substringWithRange:m.range];
    unichar first = [text characterAtIndex:0];
    if (_types & NSTextCheckingTypePhoneNumber && [text rangeOfCharacterFromSet:NSCharacterSet.letterCharacterSet].location == NSNotFound && (first == '+' || first == '(' || isdigit(first))) {
      [out addObject:[NSTextCheckingResult phoneNumberCheckingResultWithRange:m.range phoneNumber:text]];
      continue;
    }
    NSURL *u = [NSURL URLWithString:[text rangeOfString:@"://"].location == NSNotFound ? [@"http://" stringByAppendingString:text] : text];
    if (u) [out addObject:[NSTextCheckingResult linkCheckingResultWithRange:m.range URL:u]];
  }
  return out;
}
- (NSUInteger)numberOfMatchesInString:(NSString *)s options:(NSMatchingOptions)o range:(NSRange)r { return [self matchesInString:s options:o range:r].count; }
- (NSTextCheckingResult *)firstMatchInString:(NSString *)s options:(NSMatchingOptions)o range:(NSRange)r {
  NSArray *all = [self matchesInString:s options:o range:r];
  return all.count ? [all objectAtIndex:0] : nil;
}
- (NSRange)rangeOfFirstMatchInString:(NSString *)s options:(NSMatchingOptions)o range:(NSRange)r {
  NSTextCheckingResult *m = [self firstMatchInString:s options:o range:r];
  return m ? m.range : NSMakeRange(NSNotFound, 0);
}
- (void)enumerateMatchesInString:(NSString *)s options:(NSMatchingOptions)o range:(NSRange)r usingBlock:(GSRegexBlock)block {
  BOOL stop = NO;
  for (NSTextCheckingResult *m in [self matchesInString:s options:o range:r]) {
    block(m, 0, &stop);
    if (stop) break;
  }
}
@end
NSString *const NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope = @"NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope";
// GNUstep's own drops the ending of the name.
@implementation NSURLResponse (SIMFoundation)
- (NSString *)suggestedFilename {
  NSString *name = nil;
  if ([self isKindOfClass:[NSHTTPURLResponse class]]) {
    NSDictionary *headers = [(NSHTTPURLResponse *)self allHeaderFields];
    for (NSString *k in headers) {
      if ([k caseInsensitiveCompare:@"Content-Disposition"] != NSOrderedSame) continue;
      NSString *v = [headers objectForKey:k];
      NSRange r = [v rangeOfString:@"filename=" options:NSCaseInsensitiveSearch];
      if (!r.length) continue;
      v = [v substringFromIndex:NSMaxRange(r)];
      if ([v hasPrefix:@"\""]) { v = [v substringFromIndex:1]; r = [v rangeOfString:@"\""]; } else r = [v rangeOfString:@";"];
      name = [[(r.length ? [v substringToIndex:r.location] : v) stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet] lastPathComponent];
    }
  }
  if (!name.length) name = self.URL.path.lastPathComponent;
  if (!name.length || [name isEqual:@"/"]) name = self.URL.host;
  if (!name.length) name = @"Unknown";
  if (name.pathExtension.length && ![name isEqual:self.URL.host]) return name;
  NSString *end = [@{ @"text/html" : @"html", @"text/plain" : @"txt", @"text/css" : @"css", @"text/csv" : @"csv", @"application/json" : @"json", @"application/xml" : @"xml", @"application/pdf" : @"pdf", @"application/zip" : @"zip",
                      @"image/png" : @"png", @"image/jpeg" : @"jpeg", @"image/gif" : @"gif", @"image/webp" : @"webp", @"image/svg+xml" : @"svg", @"audio/mpeg" : @"mp3", @"video/mp4" : @"mp4" } objectForKey:self.MIMEType.lowercaseString ?: @""];
  return end ? [name stringByAppendingPathExtension:end] : name;
}
@end
@implementation NSFileCoordinator (SIMFoundation)
- (instancetype)initWithFilePresenter:(id<NSFilePresenter>)p { return [self init]; }
@end
@implementation NSURL (SIMFoundationResources)
// Backups and iCloud, which most of these are about, don't exist here.
- (BOOL)setResourceValue:(id)v forKey:(NSString *)k error:(NSError **)e { return self.isFileURL && [NSFileManager.defaultManager fileExistsAtPath:self.path]; }
- (NSDictionary *)resourceValuesForKeys:(NSArray *)keys error:(NSError **)e {
  NSMutableDictionary *out = [NSMutableDictionary dictionary];
  for (NSString *k in keys) {
    id v = nil;
    if ([self getResourceValue:&v forKey:k error:NULL] && v) [out setObject:v forKey:k];
  }
  return out;
}
@end
@implementation NSURL (SIMFoundation)
- (BOOL)startAccessingSecurityScopedResource { return self.isFileURL; }
- (void)stopAccessingSecurityScopedResource {}
- (NSData *)bookmarkDataWithOptions:(NSUInteger)o includingResourceValuesForKeys:(NSArray *)k relativeToURL:(NSURL *)u error:(NSError **)e {
  if (self.isFileURL && [NSFileManager.defaultManager fileExistsAtPath:self.path]) return [self.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:nil];
  return nil;
}
+ (instancetype)URLByResolvingBookmarkData:(NSData *)d options:(NSUInteger)o relativeToURL:(NSURL *)u bookmarkDataIsStale:(BOOL *)stale error:(NSError **)e {
  if (stale) *stale = NO;
  NSString *s = [[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] autorelease];
  NSURL *found = s.length ? [self URLWithString:s] : nil;
  if (found.isFileURL && [NSFileManager.defaultManager fileExistsAtPath:found.path]) return found;
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:nil];
  return nil;
}
@end

CFStringRef CFURLCopyPath(CFURLRef url) {
  NSString *s = ((NSURL *)url).relativeString;
  NSRange end = [s rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"?#"]], colon = [s rangeOfString:@":"];
  if (end.length) s = [s substringToIndex:end.location];
  // A colon after the first slash belongs to the path.
  if (colon.length && colon.location < s.length && [s rangeOfString:@"/"].location > colon.location) s = [s substringFromIndex:colon.location + 1];
  if ([s hasPrefix:@"//"]) { NSRange slash = [s rangeOfString:@"/" options:0 range:NSMakeRange(2, s.length - 2)]; s = slash.length ? [s substringFromIndex:slash.location] : @""; }
  return s.length ? (CFStringRef)[s copy] : NULL;
}
CFStringRef CFURLCopyQueryString(CFURLRef url, CFStringRef leave) {
  NSString *s = ((NSURL *)url).relativeString;
  NSRange hash = [s rangeOfString:@"#"]; if (hash.length) s = [s substringToIndex:hash.location];
  NSRange mark = [s rangeOfString:@"?"]; if (!mark.length) return NULL;
  s = [s substringFromIndex:mark.location + 1];
  return CFURLCreateStringByReplacingPercentEscapes(NULL, (CFStringRef)s, leave);
}
// `leave` names characters that stay as they are, and `escape` legal ones to escape all the same. Only UTF-8 is written.
CFStringRef CFURLCreateStringByAddingPercentEscapes(CFAllocatorRef a, CFStringRef string, CFStringRef leave, CFStringRef escape, CFStringEncoding encoding) {
  if (!string) return NULL;
  static const char legal[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!*'();:@&=+$,/?";
  NSMutableCharacterSet *keep = [[NSMutableCharacterSet new] autorelease];
  [keep addCharactersInString:[NSString stringWithUTF8String:legal]];
  if (escape) [keep removeCharactersInString:(NSString *)escape];
  if (leave) [keep addCharactersInString:(NSString *)leave];
  NSMutableString *out = [NSMutableString new];
  NSString *in = (NSString *)string;
  for (NSUInteger i = 0; i < in.length;) {
    NSRange r = [in rangeOfComposedCharacterSequenceAtIndex:i];
    NSString *c = [in substringWithRange:r];
    if (r.length == 1 && [keep characterIsMember:[c characterAtIndex:0]]) [out appendString:c];
    else for (const unsigned char *b = (const unsigned char *)c.UTF8String; b && *b; b++) [out appendFormat:@"%%%02X", *b];
    i = NSMaxRange(r);
  }
  return (CFStringRef)out;
}
// An escape for a character in `leave` stays. NULL there means that none is replaced, as in Apple's version.
CFStringRef CFURLCreateStringByReplacingPercentEscapes(CFAllocatorRef a, CFStringRef string, CFStringRef leave) {
  if (!string) return NULL;
  if (!leave) return (CFStringRef)[(NSString *)string copy];
  const char *in = ((NSString *)string).UTF8String;
  NSMutableData *out = [NSMutableData data];
  NSString *kept = (NSString *)leave;
  for (; *in; in++) {
    unsigned v;
    if (*in == '%' && isxdigit(in[1]) && isxdigit(in[2]) && sscanf(in + 1, "%2x", &v) == 1 && (v > 127 || [kept rangeOfString:[NSString stringWithFormat:@"%c", (char)v]].location == NSNotFound)) {
      unsigned char c = v;
      [out appendBytes:&c length:1];
      in += 2;
    } else [out appendBytes:in length:1];
  }
  return (CFStringRef)[[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
}
CFStringRef CFURLCreateStringByReplacingPercentEscapesUsingEncoding(CFAllocatorRef a, CFStringRef s, CFStringRef leave, CFStringEncoding e) { return CFURLCreateStringByReplacingPercentEscapes(a, s, leave); }
@implementation NSThread (SIMFoundation)
// Every thread runs at the same priority here.
- (void)setThreadPriority:(double)p {}
- (double)threadPriority { return 0.5; }
@end

#pragma mark Names of encodings
static const struct { const char *name; CFStringEncoding encoding; } SIMCharSets[] = {  // the first name of each is the one that is written
  {"utf-8", kCFStringEncodingUTF8}, {"utf8", kCFStringEncodingUTF8}, {"us-ascii", kCFStringEncodingASCII}, {"ascii", kCFStringEncodingASCII},
  {"iso-8859-1", kCFStringEncodingISOLatin1}, {"latin1", kCFStringEncodingISOLatin1}, {"iso-8859-2", kCFStringEncodingISOLatin2}, {"utf-16", kCFStringEncodingUTF16},
  {"utf-16be", kCFStringEncodingUTF16BE}, {"utf-16le", kCFStringEncodingUTF16LE}, {"utf-32", kCFStringEncodingUTF32}, {"utf-32be", kCFStringEncodingUTF32BE},
  {"utf-32le", kCFStringEncodingUTF32LE}, {"macintosh", kCFStringEncodingMacRoman}, {"windows-1250", kCFStringEncodingWindowsLatin2},
  {"windows-1251", kCFStringEncodingWindowsCyrillic}, {"windows-1252", kCFStringEncodingWindowsLatin1}, {"windows-1253", kCFStringEncodingWindowsGreek},
  {"windows-1254", kCFStringEncodingWindowsLatin5}, {"euc-jp", kCFStringEncodingEUC_JP}, {"shift_jis", kCFStringEncodingShiftJIS}, {"iso-2022-jp", kCFStringEncodingISO_2022_JP}};
CFStringEncoding CFStringConvertIANACharSetNameToEncoding(CFStringRef name) {
  const char *asked = [(NSString *)name UTF8String];
  for (size_t i = 0; asked && i < sizeof SIMCharSets / sizeof *SIMCharSets; i++) if (!strcasecmp(asked, SIMCharSets[i].name)) return SIMCharSets[i].encoding;
  return kCFStringEncodingInvalidId;
}
CFStringRef CFStringConvertEncodingToIANACharSetName(CFStringEncoding e) {
  for (size_t i = 0; i < sizeof SIMCharSets / sizeof *SIMCharSets; i++) if (SIMCharSets[i].encoding == e) return (CFStringRef)[NSString stringWithUTF8String:SIMCharSets[i].name];
  return NULL;
}

