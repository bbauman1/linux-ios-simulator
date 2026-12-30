#import <Foundation/Foundation.h>
#import <objc/runtime.h>

@implementation NSURLSessionTaskTransactionMetrics
- (instancetype)init { if ((self = [super init])) _request = [NSURLRequest new]; return self; }
@end
@implementation NSURLSessionTaskMetrics
- (instancetype)init { if ((self = [super init])) _transactionMetrics = @[]; return self; }
@end

static NSError *Unreadable(NSString *why) {
  return [NSError errorWithDomain:NSCocoaErrorDomain code:4864 userInfo:@{NSLocalizedDescriptionKey: why ?: @"The data couldn’t be read because it isn’t in the correct format."}];
}
NSString *const NSKeyedArchiveRootObjectKey = @"root";
@implementation NSKeyedUnarchiver (AppleNames)
- (instancetype)initForReadingFromData:(NSData *)data error:(NSError **)error {
  @try { self = [self initForReadingWithData:data]; }
  @catch (NSException *e) { self = nil; if (error) *error = Unreadable(e.reason); return nil; }
  if (!self && error) *error = Unreadable(nil);
  self.requiresSecureCoding = YES;
  return self;
}
@end
@implementation NSCoder (AppleNames)
- (id)decodeTopLevelObjectForKey:(NSString *)key error:(NSError **)error {
  @try { return [self decodeObjectForKey:key]; }
  @catch (NSException *e) { if (error) *error = Unreadable(e.reason); return nil; }
}
@end
@implementation NSOperationQueue (AppleNames)
- (void)addBarrierBlock:(void (^)(void))barrier {
  NSOperation *o = [NSBlockOperation blockOperationWithBlock:barrier];
  @synchronized (self) {
    for (NSOperation *before in self.operations) [o addDependency:before];
    [self addOperation:o];
  }
}
@end
@implementation NSMutableURLRequest (AppleNames)
- (BOOL)HTTPShouldUsePipelining { return NO; }
- (void)setHTTPShouldUsePipelining:(BOOL)on {}
@end
#define KEPT(type, get, set, first) \
  - (type)get { NSNumber *n = objc_getAssociatedObject(self, @selector(get)); return n ? (type)n.integerValue : first; } \
  - (void)set:(type)value { objc_setAssociatedObject(self, @selector(get), @(value), OBJC_ASSOCIATION_RETAIN); }
@implementation NSURLSessionConfiguration (AppleNames)
KEPT(BOOL, allowsCellularAccess, setAllowsCellularAccess, YES)
KEPT(BOOL, allowsExpensiveNetworkAccess, setAllowsExpensiveNetworkAccess, YES)
KEPT(BOOL, allowsConstrainedNetworkAccess, setAllowsConstrainedNetworkAccess, YES)
KEPT(BOOL, waitsForConnectivity, setWaitsForConnectivity, NO)
KEPT(BOOL, sessionSendsLaunchEvents, setSessionSendsLaunchEvents, NO)
KEPT(BOOL, shouldUseExtendedBackgroundIdleMode, setShouldUseExtendedBackgroundIdleMode, NO)
KEPT(BOOL, isDiscretionary, setDiscretionary, NO)
KEPT(NSURLRequestNetworkServiceType, networkServiceType, setNetworkServiceType, 0)
- (NSInteger)simNetworkServiceType { return self.networkServiceType; }
- (void)setSimNetworkServiceType:(NSInteger)type { self.networkServiceType = type; }
- (NSString *)sharedContainerIdentifier { return objc_getAssociatedObject(self, @selector(sharedContainerIdentifier)); }
- (void)setSharedContainerIdentifier:(NSString *)name { objc_setAssociatedObject(self, @selector(sharedContainerIdentifier), name, OBJC_ASSOCIATION_COPY); }
// GNUstep only has the getter.
- (void)setProtocolClasses:(NSArray *)classes {
  Ivar i = class_getInstanceVariable(NSURLSessionConfiguration.class, "_protocolClasses");
  void **at = (void **)((char *)(__bridge void *)self + ivar_getOffset(i)), *old = *at;
  *at = (__bridge_retained void *)[classes copy];
  if (old) (void)(__bridge_transfer id)old;
}
@end
@implementation NSURLProtectionSpace (AppleNames)
- (SecTrustRef)serverTrust { return NULL; }
@end
@implementation NSURLCredential (AppleNames)
+ (NSURLCredential *)credentialForTrust:(SecTrustRef)trust { return [NSURLCredential credentialWithUser:@"" password:@"" persistence:NSURLCredentialPersistenceNone]; }
@end
@implementation NSOutputStream (AppleNames)
- (instancetype)initWithURL:(NSURL *)url append:(BOOL)append { return url.isFileURL ? [self initToFileAtPath:url.path append:append] : nil; }
@end
@implementation NSURLSessionDownloadTask (AppleNames)
- (void)cancelByProducingResumeData:(void (^)(NSData *))done { [self cancel]; done(nil); }
@end

// GNUstep's queues have threads of their own. One with an underlying queue hands its operations to that instead.
static char Underlying, Running, Quality;
static void Swap(Class c, SEL a, SEL b) { method_exchangeImplementations(class_getInstanceMethod(c, a), class_getInstanceMethod(c, b)); }
@implementation NSOperationQueue (AppleUnderlyingQueue)
+ (void)load {
  Swap(self, @selector(addOperation:), @selector(sim_addOperation:));
  Swap(self, @selector(addOperations:waitUntilFinished:), @selector(sim_addOperations:waitUntilFinished:));
  Swap(self, @selector(addOperationWithBlock:), @selector(sim_addOperationWithBlock:));
  Swap(self, @selector(waitUntilAllOperationsAreFinished), @selector(sim_waitUntilAllOperationsAreFinished));
}
- (NSInteger)simQualityOfService { NSNumber *n = objc_getAssociatedObject(self, &Quality); return n ? n.integerValue : -1; }
- (void)setSimQualityOfService:(NSInteger)n { objc_setAssociatedObject(self, &Quality, @(n), OBJC_ASSOCIATION_RETAIN); }
- (id)simUnderlyingQueue { return objc_getAssociatedObject(self, &Underlying); }
- (void)setSimUnderlyingQueue:(id)queue {
  objc_setAssociatedObject(self, &Running, queue ? dispatch_group_create() : nil, OBJC_ASSOCIATION_RETAIN);
  objc_setAssociatedObject(self, &Underlying, queue, OBJC_ASSOCIATION_RETAIN);
}
- (void)sim_addOperation:(NSOperation *)o {
  dispatch_queue_t queue = self.simUnderlyingQueue;
  if (!queue || self.isSuspended) return [self sim_addOperation:o];
  dispatch_group_async(objc_getAssociatedObject(self, &Running), queue, ^{
    for (NSOperation *before in o.dependencies) [before waitUntilFinished];
    if (!o.isFinished && !o.isExecuting) [o start];
  });
}
- (void)sim_addOperationWithBlock:(void (^)(void))block {
  if (!self.simUnderlyingQueue) return [self sim_addOperationWithBlock:block];
  [self addOperation:[NSBlockOperation blockOperationWithBlock:block]];
}
- (void)sim_addOperations:(NSArray *)all waitUntilFinished:(BOOL)wait {
  if (!self.simUnderlyingQueue) return [self sim_addOperations:all waitUntilFinished:wait];
  for (NSOperation *o in all) [self addOperation:o];
  if (wait) for (NSOperation *o in all) [o waitUntilFinished];
}
- (void)sim_waitUntilAllOperationsAreFinished {
  dispatch_group_t running = objc_getAssociatedObject(self, &Running);
  if (running) dispatch_group_wait(running, DISPATCH_TIME_FOREVER);
  [self sim_waitUntilAllOperationsAreFinished];
}
@end
