// Objective-C code that imports Foundation as a module, as many apps do.
#include <sys/mount.h>
@import Foundation;
#import <Foundation/Foundation.h>

#if !TARGET_OS_IPHONE || !TARGET_OS_SIMULATOR
#error This should look like the iOS simulator
#endif
typedef NSString *Kind NS_EXTENSIBLE_STRING_ENUM;
/// What logging libraries do with files. Returns what is wrong.
static const char *Files(void) {
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
  NSFileProtectionType none = NSFileProtectionNone; NSFileAttributeKey key = NSFileProtectionKey; Kind kind = @"kind";
  if (![NSFileManager.defaultManager createFileAtPath:path contents:nil attributes:@{key: none}] || !kind) return "file not made";
  NSFileHandle *file = [NSFileHandle fileHandleForWritingAtPath:path];
  dispatch_queue_t queue = dispatch_queue_create("files", NULL); dispatch_semaphore_t seen = dispatch_semaphore_create(0);
  dispatch_source_t source = dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE, (uintptr_t)file.fileDescriptor, DISPATCH_VNODE_RENAME, queue);
  dispatch_source_set_event_handler(source, ^{ if (dispatch_source_get_data(source) == DISPATCH_VNODE_RENAME) dispatch_semaphore_signal(seen); });
  dispatch_activate(source);
  NSError *error; NSData *data = [@"hello" dataUsingEncoding:NSUTF8StringEncoding]; __block NSUInteger total = 0;
  if (![file writeData:data error:&error] || ![file synchronizeAndReturnError:&error]) return "not written";
  [data enumerateByteRangesUsingBlock:^(const void * __nonnull bytes, NSRange range, BOOL * __nonnull __unused stop) { total += range.length; }];
  if (total != 5) return "byte ranges";
  if (rename(path.fileSystemRepresentation, [path stringByAppendingString:@"2"].fileSystemRepresentation)) return "not renamed";
  if (dispatch_semaphore_wait(seen, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC))) return "renaming not seen";
  dispatch_source_cancel(source);
  if (![file closeAndReturnError:&error] || [file writeData:data error:&error] || !error) return "no error from a closed file";
  struct statfs *all, one; int n = getmntinfo(&all, MNT_NOWAIT), root = 0;
  for (int i = 0; i < n; i++) root |= !strcmp(all[i].f_mntonname, "/") && all[i].f_bsize > 0;
  return !root || statfs("/", &one) || strcmp(one.f_mntonname, "/") ? "mounted file systems" : NULL;
}
/// Names that older apps and libraries use. Returns what is wrong.
static const char *Names(void) {
  if (NSFoundationVersionNumber <= NSFoundationVersionNumber_iOS_7_1) return "Foundation's version";
  NSOperationQueue *queue = [NSOperationQueue new]; queue.qualityOfService = NSOperationQualityOfServiceUtility;
  if (queue.qualityOfService != NSQualityOfServiceUtility) return "quality of service";
  NSLocale *us = [NSLocale localeWithLocaleIdentifier:@"en_US"];
  if (![us.currencyCode isEqual:@"USD"]) return "currency";
  NSKeyedArchiver *writer = [[NSKeyedArchiver alloc] initRequiringSecureCoding:YES];
  [writer encodeObject:@"tea" forKey:@"drink"];
  NSError *error; kern_return_t none = 0;
  NSKeyedUnarchiver *reader = [[NSKeyedUnarchiver alloc] initForReadingFromData:writer.encodedData error:&error];
  if (!writer.requiresSecureCoding || writer.error || reader.error || ![[reader decodeObjectForKey:@"drink"] isEqual:@"tea"]) return "archive";
  return none ? "kernel's answer" : NULL;
}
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
    const char *problem = Files();
    printf(problem ? "FAIL files: %s\n" : "ok files\n", problem);
    const char *wrong = Names();
    printf(wrong ? "FAIL names: %s\n" : "ok names\n", wrong);
    return ok && !problem && !wrong ? 0 : 1;
  }
}
