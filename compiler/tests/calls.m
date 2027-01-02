// Calls and their pushes, which frameworks/ has in Swift, from Objective-C
#import <CallKit/CallKit.h>
#import <PushKit/PushKit.h>
static int failed = 0;
static void check(BOOL ok, const char *what) { if (!ok) { failed++; printf("FAIL %s\n", what); } }
@interface Phone : NSObject <CXProviderDelegate, PKPushRegistryDelegate>
@property (nonatomic, copy) NSString *called;
@property (nonatomic) BOOL began;
@end
@implementation Phone
- (void)providerDidReset:(CXProvider *)provider {}
- (void)providerDidBegin:(CXProvider *)provider { self.began = YES; }
- (void)provider:(CXProvider *)provider performStartCallAction:(CXStartCallAction *)action { self.called = action.handle.value; [action fulfill]; }
- (void)pushRegistry:(PKPushRegistry *)registry didUpdatePushCredentials:(PKPushCredentials *)credentials forType:(PKPushType)type {}
@end
int main(void) { @autoreleasepool {
  CXProviderConfiguration *about = [[CXProviderConfiguration alloc] init]; about.supportsVideo = YES; about.maximumCallGroups = 1; about.supportedHandleTypes = [NSSet setWithObject:@(CXHandleTypeGeneric)];
  CXProvider *provider = [[CXProvider alloc] initWithConfiguration:about]; Phone *phone = [[Phone alloc] init]; dispatch_queue_t queue = dispatch_get_global_queue(0, 0);
  [provider setDelegate:phone queue:queue];
  CXCallController *calls = [[CXCallController alloc] initWithQueue:queue]; NSUUID *call = [NSUUID UUID];
  CXStartCallAction *start = [[CXStartCallAction alloc] initWithCallUUID:call handle:[[CXHandle alloc] initWithType:CXHandleTypeGeneric value:@"Ada"]];
  __block NSError *problem = nil; [calls requestTransaction:[[CXTransaction alloc] initWithAction:start] completion:^(NSError *error) { problem = error; }];
  for (int i = 0; i < 100 && !start.isComplete; i++) [NSThread sleepForTimeInterval:0.02];
  check(phone.began && [phone.called isEqualToString:@"Ada"] && start.isComplete && !problem, "a call that starts");
  check(calls.callObserver.calls.count == 1 && calls.callObserver.calls.firstObject.isOutgoing && [calls.callObserver.calls.firstObject.UUID isEqual:call], "the call");
  CXSetHeldCallAction *hold = [[CXSetHeldCallAction alloc] initWithCallUUID:call onHold:YES]; [calls requestTransactionWithAction:hold completion:^(NSError *error) {}];
  for (int i = 0; i < 100 && !hold.isComplete; i++) [NSThread sleepForTimeInterval:0.02];
  check(hold.isComplete && !calls.callObserver.calls.firstObject.isOnHold, "holding it fails, as the app has no method for that");
  PKPushRegistry *push = [[PKPushRegistry alloc] initWithQueue:nil]; push.delegate = phone; push.desiredPushTypes = [NSSet setWithObject:PKPushTypeVoIP]; check(push.desiredPushTypes.count == 1, "pushes");
  printf(failed ? "calls: %d failed\n" : "calls: ok\n", failed);
} return failed != 0; }
