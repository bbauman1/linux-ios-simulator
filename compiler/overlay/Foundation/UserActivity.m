#import <Foundation/Foundation.h>
#import <objc/runtime.h>

NSString *const NSUserActivityTypeBrowsingWeb = @"NSUserActivityTypeBrowsingWeb";

@interface SIMActivityDelegate : NSObject { @public __weak id object; }
@end
@implementation SIMActivityDelegate
@end

static __weak NSUserActivity *current;
// A selector with types, such as _cmd, is another pointer than one without, so all of these name theirs.
#define COPIED(type, get, set) \
  - (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, OBJC_ASSOCIATION_COPY); }
#define FLAG(get, set, normally) \
  - (BOOL)get { NSNumber *v = objc_getAssociatedObject(self, @selector(get)); return v ? v.boolValue : normally; } \
  - (void)set:(BOOL)v { objc_setAssociatedObject(self, @selector(get), @(v), OBJC_ASSOCIATION_RETAIN); }

@implementation NSUserActivity (Values)
- (instancetype)initWithActivityType:(NSString *)type {
  // "init" stays GNUstep's, which gives an activity its type below.
  if ((self = [self init])) objc_setAssociatedObject(self, @selector(activityType), type, OBJC_ASSOCIATION_COPY);
  return self;
}
- (NSString *)activityType {
  return objc_getAssociatedObject(self, @selector(activityType)) ?: [[NSBundle.mainBundle objectForInfoDictionaryKey:@"NSUserActivityTypes"] firstObject] ?: @"";
}
COPIED(NSString *, title, setTitle)
COPIED(NSString *, targetContentIdentifier, setTargetContentIdentifier)
COPIED(NSString *, persistentIdentifier, setPersistentIdentifier)
COPIED(NSDictionary *, userInfo, setUserInfo)
COPIED(NSSet *, requiredUserInfoKeys, setRequiredUserInfoKeys)
COPIED(NSURL *, referrerURL, setReferrerURL)
COPIED(NSDate *, expirationDate, setExpirationDate)
- (NSSet *)keywords { return objc_getAssociatedObject(self, @selector(keywords)) ?: [NSSet set]; }
- (void)setKeywords:(NSSet *)v { objc_setAssociatedObject(self, @selector(keywords), v, OBJC_ASSOCIATION_COPY); }
- (NSURL *)webpageURL { return objc_getAssociatedObject(self, @selector(webpageURL)); }
- (void)setWebpageURL:(NSURL *)v {
  if (v && ![@[ @"http", @"https" ] containsObject:v.scheme.lowercaseString ?: @""])
    [NSException raise:NSInvalidArgumentException format:@"webpageURL has to be an http or https address, not %@", v];
  objc_setAssociatedObject(self, @selector(webpageURL), v, OBJC_ASSOCIATION_COPY);
}
FLAG(needsSave, setNeedsSave, NO)
FLAG(supportsContinuationStreams, setSupportsContinuationStreams, NO)
FLAG(isEligibleForHandoff, setEligibleForHandoff, YES)
FLAG(isEligibleForSearch, setEligibleForSearch, NO)
FLAG(isEligibleForPublicIndexing, setEligibleForPublicIndexing, NO)
FLAG(isEligibleForPrediction, setEligibleForPrediction, NO)
- (id<NSUserActivityDelegate>)delegate { SIMActivityDelegate *d = objc_getAssociatedObject(self, @selector(delegate)); return d ? d->object : nil; }
- (void)setDelegate:(id<NSUserActivityDelegate>)v {
  SIMActivityDelegate *d = [SIMActivityDelegate new]; d->object = v;
  objc_setAssociatedObject(self, @selector(delegate), d, OBJC_ASSOCIATION_RETAIN);
}
- (void)addUserInfoEntriesFromDictionary:(NSDictionary *)more {
  NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:self.userInfo ?: @{}]; [all addEntriesFromDictionary:more]; self.userInfo = all;
}
- (void)becomeCurrent {
  if (self.needsSave) {
    if ([self.delegate respondsToSelector:@selector(userActivityWillSave:)]) [self.delegate userActivityWillSave:self];
    self.needsSave = NO;
  }
  @synchronized(NSUserActivity.class) { current = self; }
}
- (void)resignCurrent { @synchronized(NSUserActivity.class) { if (current == self) current = nil; } }
- (void)invalidate { [self resignCurrent]; }
+ (void)deleteAllSavedUserActivitiesWithCompletionHandler:(void (^)(void))handler { handler(); }
+ (void)deleteSavedUserActivitiesWithPersistentIdentifiers:(NSArray *)identifiers completionHandler:(void (^)(void))handler { handler(); }
@end
