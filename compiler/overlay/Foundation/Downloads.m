// Downloads that stop and go on later. GNUstep's tasks lose what they have when they are cancelled, throw when they are asked to resume,
// and tell their delegate that a download finished even if it failed.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

@interface NSURLSession (SIMDownloads)
- (dispatch_queue_t)_workQueue;
@end
@interface NSURLSessionTask (SIMDownloads)
- (NSMutableDictionary *)_taskData;  // "tempFileLocation" and "tempFileHandle" are what it writes
- (NSInteger)_properties;
- (void)_setProperties:(NSInteger)properties;
- (void)_setResponse:(NSURLResponse *)response;
- (NSFileHandle *)_createTemporaryFileHandleWithError:(NSError **)error;
- (void)_updateCountOfBytesWritten:(int64_t)count;
- (NSURLSession *)_session;
@end

static NSString *const url = @"NSURLSessionDownloadURL", *const bytes = @"NSURLSessionResumeBytesReceived", *const tag = @"NSURLSessionResumeEntityTag",
  *const date = @"NSURLSessionResumeServerDownloadDate", *const file = @"NSURLSessionResumeInfoTempFileName", *const headers = @"TapsimHeaders";
static char offsetKey, doneKey;

static NSString *Header(NSHTTPURLResponse *r, NSString *name) {
  for (NSString *key in r.allHeaderFields) if ([key caseInsensitiveCompare:name] == NSOrderedSame) return r.allHeaderFields[key];
  return nil;
}
/// What is needed to go on, or nil if the server couldn't say whether its file is still the same.
static NSData *Resumable(NSURLSessionDownloadTask *task) {
  NSURL *at = [task _taskData][@"tempFileLocation"]; NSHTTPURLResponse *r = (id)task.response; NSURLRequest *request = task.originalRequest;
  if (!at || ![r isKindOfClass:NSHTTPURLResponse.class] || (r.statusCode != 200 && r.statusCode != 206)) return nil;
  if (request.HTTPMethod && ![request.HTTPMethod isEqual:@"GET"]) return nil;
  if ([Header(r, @"Accept-Ranges") isEqual:@"none"]) return nil;
  NSString *entity = Header(r, @"ETag"), *changed = Header(r, @"Last-Modified");
  if ([entity hasPrefix:@"W/"]) entity = nil;
  unsigned long long size = [[NSFileManager.defaultManager attributesOfItemAtPath:at.path error:NULL] fileSize];
  if (!size || (!entity && !changed)) return nil;
  NSMutableDictionary *kept = [request.allHTTPHeaderFields mutableCopy] ?: [NSMutableDictionary new];
  for (NSString *key in kept.allKeys) if ([@[@"range", @"if-range"] containsObject:key.lowercaseString]) [kept removeObjectForKey:key];
  NSMutableDictionary *d = [@{url: request.URL.absoluteString, bytes: @(size), file: at.lastPathComponent, headers: kept, @"NSURLSessionResumeInfoVersion": @2} mutableCopy];
  if (entity) d[tag] = entity;
  if (changed) d[date] = changed;
  return [NSPropertyListSerialization dataWithPropertyList:d format:NSPropertyListXMLFormat_v1_0 options:0 error:NULL];
}
static NSURLSessionDownloadTask *Resumed(NSData *data, NSURLSessionDownloadTask *(^start)(NSURLRequest *)) {
  NSDictionary *d = data ? [NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:NULL] : nil;
  NSURL *from = [d isKindOfClass:NSDictionary.class] && [d[url] isKindOfClass:NSString.class] ? [NSURL URLWithString:d[url]] : nil;
  if (!from) return start([NSURLRequest requestWithURL:[NSURL URLWithString:@"resume://nothing"]]);  // ends with "unsupported URL", as Apple's
  NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:from];
  for (NSString *key in d[headers]) [request setValue:d[headers][key] forHTTPHeaderField:key];
  // The part moves, so that the same data used twice doesn't write into one file
  NSFileManager *files = NSFileManager.defaultManager; unsigned long long size = [d[bytes] unsignedLongLongValue];
  NSString *dir = NSTemporaryDirectory(), *part = [dir stringByAppendingPathComponent:[d[file] lastPathComponent]], *mine = [dir stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
  NSString *same = d[tag] ?: d[date]; NSFileHandle *handle = nil;
  if (size && same && [[files attributesOfItemAtPath:part error:NULL] fileSize] >= size && [files moveItemAtPath:part toPath:mine error:NULL])
    handle = [NSFileHandle fileHandleForWritingAtPath:mine];
  if (!handle) return start(request);  // from the beginning
  [handle truncateFileAtOffset:size];
  [request setValue:[NSString stringWithFormat:@"bytes=%llu-", size] forHTTPHeaderField:@"Range"];
  [request setValue:same forHTTPHeaderField:@"If-Range"];
  NSURLSessionDownloadTask *task = start(request); NSMutableDictionary *t = [task _taskData];
  t[@"tempFileLocation"] = [NSURL fileURLWithPath:mine]; t[@"tempFileHandle"] = handle;
  [task _updateCountOfBytesWritten:(int64_t)size];
  objc_setAssociatedObject(task, &offsetKey, @(size), OBJC_ASSOCIATION_RETAIN);
  return task;
}

@implementation NSURLSessionDownloadTask (SIMDownloads)
- (void)cancelByProducingResumeData:(void (^)(NSData *))done {
  @synchronized (self) { objc_setAssociatedObject(self, &doneKey, done, OBJC_ASSOCIATION_COPY); }
  if (self.state == NSURLSessionTaskStateCompleted) [self _stoppedWith:nil];
  else [self cancel];
}
- (void)_stoppedWith:(NSData *)data {
  void (^done)(NSData *);
  @synchronized (self) { done = objc_getAssociatedObject(self, &doneKey); objc_setAssociatedObject(self, &doneKey, nil, OBJC_ASSOCIATION_COPY); }
  if (done) [[self _session].delegateQueue addOperationWithBlock:^{ done(data); }];
}
- (int64_t)_offset { return [objc_getAssociatedObject(self, &offsetKey) longLongValue]; }
- (int64_t)countOfBytesReceived { return [super countOfBytesReceived] + self._offset; }
- (int64_t)countOfBytesExpectedToReceive { int64_t n = [super countOfBytesExpectedToReceive]; return n > 0 ? n + self._offset : n; }
- (void)_setResponse:(NSURLResponse *)response {
  [super _setResponse:response];
  int64_t offset = self._offset; NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
  if (!offset || (status >= 300 && status < 400)) return;
  if (status != 206) {  // The file has changed, or the server sends all of it anyway
    [[self _taskData][@"tempFileHandle"] truncateFileAtOffset:0];
    [self _updateCountOfBytesWritten:-offset];
    objc_setAssociatedObject(self, &offsetKey, nil, OBJC_ASSOCIATION_RETAIN);
    return;
  }
  NSURLSession *session = [self _session]; id<NSURLSessionDownloadDelegate> to = (id)(self.delegate ?: (id)session.delegate);
  if (([self _properties] & 1 << 2) && [to respondsToSelector:@selector(URLSession:downloadTask:didResumeAtOffset:expectedTotalBytes:)]) {
    int64_t total = [[Header((id)response, @"Content-Range") componentsSeparatedByString:@"/"].lastObject longLongValue] ?: -1;
    [session.delegateQueue addOperationWithBlock:^{ [to URLSession:session downloadTask:self didResumeAtOffset:offset expectedTotalBytes:total]; }];
  }
}
+ (void)load {
  Method end = class_getInstanceMethod(NSURLSessionTask.class, NSSelectorFromString(@"_transferFinishedWithCode:"));
  void (*endNow)(id, SEL, int) = (void *)method_getImplementation(end); SEL name = method_getName(end);
  method_setImplementation(end, imp_implementationWithBlock(^(NSURLSessionTask *task, int code) {
    if ([task isKindOfClass:NSURLSessionDownloadTask.class]) {
      NSMutableDictionary *t = [task _taskData]; NSData *rest = nil;
      if (code) {
        NSURL *at = t[@"tempFileLocation"];
        rest = Resumable((id)task);
        if (!rest && at) [NSFileManager.defaultManager removeItemAtURL:at error:NULL];
        // Broken off: partial file, or nothing more arrived
        if (rest && !t[@"loaderError"] && (code == 18 || code == 56 || code == 28))
          t[@"loaderError"] = [NSError errorWithDomain:NSURLErrorDomain code:code == 28 ? NSURLErrorTimedOut : NSURLErrorNetworkConnectionLost userInfo:@{
            NSLocalizedDescriptionKey: code == 28 ? @"The request timed out." : @"The network connection was lost.", NSURLErrorFailingURLErrorKey: task.currentRequest.URL,
            NSURLSessionDownloadTaskResumeData: rest}];
        // Nothing has finished, so neither the delegate nor the completion handler gets a file
        [t[@"tempFileHandle"] closeFile]; [t removeObjectForKey:@"tempFileHandle"]; [t removeObjectForKey:@"tempFileLocation"];
        if (!([task _properties] & 1 << 3)) [task _setProperties:[task _properties] & ~(1 << 1)];
      } else if (!t[@"tempFileLocation"]) [task _createTemporaryFileHandleWithError:NULL];  // an empty one
      [(NSURLSessionDownloadTask *)task _stoppedWith:rest];
    }
    endNow(task, name, code);
  }));
  // Both throw
  method_setImplementation(class_getInstanceMethod(NSURLSession.class, @selector(downloadTaskWithResumeData:)),
      imp_implementationWithBlock(^(NSURLSession *me, NSData *data) { return Resumed(data, ^(NSURLRequest *r) { return [me downloadTaskWithRequest:r]; }); }));
  method_setImplementation(class_getInstanceMethod(NSURLSession.class, @selector(downloadTaskWithResumeData:completionHandler:)),
      imp_implementationWithBlock(^(NSURLSession *me, NSData *data, GSNSURLSessionDownloadCompletionHandler done) {
        return Resumed(data, ^(NSURLRequest *r) { return [me downloadTaskWithRequest:r completionHandler:done]; }); }));
}
@end
