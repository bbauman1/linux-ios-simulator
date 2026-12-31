#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // dladdr
#endif
// Views follow the @Observable models that their methods read, as they do by themselves since iOS 26.
// Only Swift can see what is read, so the Swift module that sits on UIKit does the watching. Without it, the work just runs.
#import "UIKitPrivate.h"
#import <objc/runtime.h>
#include <dlfcn.h>

/// How many watches of one method are still waiting for a change.
@interface SIMOpenWatches : NSObject { @public _Atomic(int) count; } @end
@implementation SIMOpenWatches @end

@interface SIMModelWatch : NSObject { @public void (^changed)(void); SIMOpenWatches *open; } @end
@implementation SIMModelWatch
- (void)dealloc { if (open) open->count--; }
@end

static void Work(void *block) { ((__bridge void (^)(void))block)(); }
static void Changed(void *watch) {
  void (^changed)(void) = ((__bridge SIMModelWatch *)watch)->changed;
  if (NSThread.isMainThread) changed(); else dispatch_async(dispatch_get_main_queue(), changed);
}
static void Forget(void *watch) { (void)(__bridge_transfer id)watch; }

typedef void (*Tracker)(void (*work)(void *), void *block, void (*changed)(void *), void (*forget)(void *), void *watch);
static Tracker FindTracker(void) {
  static Tracker found; static dispatch_once_t once;
  dispatch_once(&once, ^{
    NSNumber *asked = [NSBundle.mainBundle objectForInfoDictionaryKey:@"UIObservationTrackingEnabled"];
    if (asked ? asked.boolValue : SIMSystemVersion() >= 26) found = (Tracker)dlsym(RTLD_DEFAULT, "SIMTrackModels");
  });
  return found;
}
/// UIKit's own methods read no models, and most views have only those.
static BOOL IsUIKits(IMP method) {
  static NSMapTable *known; static void *uikit;
  Dl_info info;
  if (!known) { known = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality valueOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality capacity:64]; dladdr((void *)IsUIKits, &info); uikit = info.dli_fbase; }
  void *answer = NSMapGet(known, (void *)method);
  if (!answer) { answer = dladdr((void *)method, &info) && info.dli_fbase == uikit ? (void *)1 : (void *)2; NSMapInsert(known, (void *)method, answer); }
  return answer == (void *)1;
}

void SIMTrackModelAlways(NSObject *owner, SEL method, void (^work)(void), void (^changed)(void)) {
  Tracker track = FindTracker();
  // A watch only ends with a change. A method that runs again and again without one needs no more of them.
  SIMOpenWatches *open = track ? objc_getAssociatedObject(owner, method) : nil;
  if (!track || (open && open->count >= 16)) { work(); return; }
  __weak SIMModelWatch *left;
  @autoreleasepool {
    SIMModelWatch *watch = [SIMModelWatch new];
    watch->changed = [changed copy];
    left = watch;
    track(Work, (__bridge void *)work, Changed, Forget, (__bridge_retained void *)watch);
  }
  SIMModelWatch *watch = left;
  if (!watch) return;  // it read no model
  if (!open) objc_setAssociatedObject(owner, method, open = [SIMOpenWatches new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  open->count++;
  watch->open = open;
}
void SIMTrackModel(NSObject *owner, SEL method, void (^work)(void), void (^changed)(void)) {
  if (!FindTracker() || IsUIKits([owner methodForSelector:method])) work(); else SIMTrackModelAlways(owner, method, work, changed);
}
