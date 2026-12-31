#import <Foundation/Foundation.h>
#undef dispatch_source_create
#import <objc/runtime.h>
#include <errno.h>
#include <sys/inotify.h>
#include <sys/stat.h>
#include <unistd.h>

NSString *const NSFileProtectionKey = @"NSFileProtectionKey";
NSFileProtectionType const NSFileProtectionNone = @"NSFileProtectionNone", NSFileProtectionComplete = @"NSFileProtectionComplete",
    NSFileProtectionCompleteUnlessOpen = @"NSFileProtectionCompleteUnlessOpen",
    NSFileProtectionCompleteUntilFirstUserAuthentication = @"NSFileProtectionCompleteUntilFirstUserAuthentication";

// Apps, frameworks and resource bundles for iOS are flat: the resources lie beside Info.plist. GNUstep always names a folder Resources in them.
@implementation NSBundle (AppleFiles)
- (NSString *)resourcePath {
  NSString *path = self.bundlePath; NSFileManager *files = NSFileManager.defaultManager; BOOL folder = NO;
  if ([files fileExistsAtPath:[path stringByAppendingPathComponent:@"Info.plist"]]) return path;
  for (NSString *place in @[@"Versions/Current/Resources", @"Contents/Resources", @"Resources"]) {
    NSString *deeper = [path stringByAppendingPathComponent:place];
    if ([files fileExistsAtPath:deeper isDirectory:&folder] && folder) return deeper;
  }
  return path;
}
@end
// Files of texts, "key" = "text"; without braces, are property lists too. GNUstep reads those only through NSString.
@implementation NSPropertyListSerialization (AppleFiles)
+ (id)simPropertyListWithData:(NSData *)data options:(NSPropertyListReadOptions)options format:(NSPropertyListFormat *)format error:(NSError **)error {
  NSError *problem = nil;
  id list = [self simPropertyListWithData:data options:options format:format error:&problem];  // GNUstep's own
  if (!list && data.length && memcmp(data.bytes, "bplist", MIN(data.length, 6)) && memcmp(data.bytes, "<", 1)) {
    const unsigned char *b = data.bytes;
    BOOL wide = data.length > 1 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF));
    NSString *text = [[NSString alloc] initWithData:data encoding:wide ? NSUnicodeStringEncoding : NSUTF8StringEncoding];
    @try { list = [text propertyListFromStringsFileFormat]; } @catch (NSException *e) { list = nil; }
    if (list && format) *format = NSPropertyListOpenStepFormat;
  }
  if (!list && error) *error = problem;
  return list;
}
@end
__attribute__((constructor)) static void readFilesOfTexts(void) {
  Class c = object_getClass(NSClassFromString(@"NSPropertyListSerialization"));
  method_exchangeImplementations(class_getInstanceMethod(c, @selector(propertyListWithData:options:format:error:)), class_getInstanceMethod(c, @selector(simPropertyListWithData:options:format:error:)));
}
@implementation NSData (AppleFiles)
- (void)enumerateByteRangesUsingBlock:(void (NS_NOESCAPE ^)(const void *, NSRange, BOOL *))block {
  BOOL stop = NO;
  if (self.length) block(self.bytes, NSMakeRange(0, self.length), &stop);
}
@end

@implementation NSFileHandle (AppleFiles)
static BOOL Try(NSError **error, void (NS_NOESCAPE ^work)(void)) {
  @try { errno = 0; work(); return YES; }
  @catch (NSException *e) {
    int code = errno ?: EIO;
    if (error) *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:code userInfo:e.reason ? @{NSLocalizedDescriptionKey: e.reason} : nil];
    return NO;
  }
}
- (NSData *)readDataToEndOfFileAndReturnError:(NSError **)error { __block NSData *d; Try(error, ^{ d = [self readDataToEndOfFile]; }); return d; }
- (NSData *)readDataUpToLength:(NSUInteger)length error:(NSError **)error { __block NSData *d; Try(error, ^{ d = [self readDataOfLength:length]; }); return d; }
- (BOOL)writeData:(NSData *)data error:(NSError **)error { return Try(error, ^{ [self writeData:data]; }); }
- (BOOL)synchronizeAndReturnError:(NSError **)error { return Try(error, ^{ [self synchronizeFile]; }); }
- (BOOL)closeAndReturnError:(NSError **)error { return Try(error, ^{ [self closeFile]; }); }
@end

const char SIMFileSource = 0;
dispatch_source_t SIMSourceCreate(dispatch_source_type_t type, uintptr_t handle, uintptr_t mask, dispatch_queue_t queue) {
  if (type != DISPATCH_SOURCE_TYPE_VNODE) return dispatch_source_create(type, handle, mask, queue);
  int events = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
  if (events < 0) return nil;
  // Linux names the file, not the descriptor, but /proc has a link from one to the other.
  char path[64]; snprintf(path, sizeof path, "/proc/self/fd/%d", (int)handle);
  if (inotify_add_watch(events, path, IN_MODIFY | IN_ATTRIB | IN_MOVE_SELF | IN_DELETE_SELF | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO) < 0) { close(events); return nil; }
  // The app gets a source that collects flags. Another one reads the events and passes them on.
  dispatch_source_t result = dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_OR, 0, 0, queue);
  dispatch_source_t reader = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, (uintptr_t)events, 0, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0));
  dispatch_source_set_event_handler(reader, ^{
    _Alignas(struct inotify_event) char buffer[4096]; uintptr_t found = 0;
    for (ssize_t n; (n = read(events, buffer, sizeof buffer)) > 0;) {
      for (char *at = buffer; at < buffer + n; at += sizeof(struct inotify_event) + ((struct inotify_event *)at)->len) {
        uint32_t kind = ((struct inotify_event *)at)->mask; struct stat info;
        if (kind & (IN_MODIFY | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO)) found |= DISPATCH_VNODE_WRITE | DISPATCH_VNODE_EXTEND;
        if (kind & IN_ATTRIB) found |= fstat((int)handle, &info) == 0 && info.st_nlink == 0 ? DISPATCH_VNODE_DELETE : DISPATCH_VNODE_ATTRIB;
        if (kind & IN_MOVE_SELF) found |= DISPATCH_VNODE_RENAME;
        if (kind & IN_DELETE_SELF) found |= DISPATCH_VNODE_DELETE;
      }
    }
    if (dispatch_source_testcancel(result)) dispatch_source_cancel(reader);
    else if (found & mask) dispatch_source_merge_data(result, found & mask);
  });
  // Nothing tells when an app cancels its source, so the readers of cancelled ones end when the next one is made.
  static NSMutableArray *kept;
  @synchronized ([NSFileHandle class]) {
    if (!kept) kept = [NSMutableArray new];
    for (NSUInteger i = kept.count; i-- > 0;) if (dispatch_source_testcancel(kept[i][0])) { dispatch_source_cancel(kept[i][1]); [kept removeObjectAtIndex:i]; }
    [kept addObject:@[result, reader]];
  }
  dispatch_source_set_cancel_handler(reader, ^{ close(events); });
  dispatch_resume(reader);
  return result;
}

/// Setting up a class sets up subclasses that it uses, and those look ready to other threads while the class itself is not:
/// NSMutableArray gave nil while NSArray was being set up. So the basic classes are set up here, before there are other threads.
__attribute__((constructor)) static void SetUpBasicClasses(void) {
  @autoreleasepool {
    static const char *const names[] = {"NSObject", "NSString", "NSMutableString", "NSArray", "NSMutableArray", "NSDictionary", "NSMutableDictionary", "NSSet", "NSMutableSet", "NSOrderedSet",
      "NSMutableOrderedSet", "NSCountedSet", "NSData", "NSMutableData", "NSNumber", "NSDecimalNumber", "NSValue", "NSNull", "NSDate", "NSURL", "NSError", "NSCharacterSet", "NSMutableCharacterSet", "NSIndexSet",
      "NSMutableIndexSet", "NSAttributedString", "NSMutableAttributedString", "NSMapTable", "NSHashTable", "NSLock", "NSRecursiveLock", "NSCondition", "NSThread", "NSRunLoop", "NSProcessInfo", "NSOperation",
      "NSOperationQueue", "NSNotificationCenter", "NSTimeZone", "NSLocale", "NSCalendar", "NSScanner", "NSFileManager", "NSUserDefaults"};
    for (size_t i = 0; i < sizeof names / sizeof *names; i++) [objc_getClass(names[i]) class];
  }
}
