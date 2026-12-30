#import "UIKitPrivate.h"
#import <UIKit/UILocalNotification.h>
NSString *const UILocalNotificationDefaultSoundName = @"UILocalNotificationDefaultSoundName";
@implementation UILocalNotification
- (instancetype)init { if ((self = [super init])) _hasAction = YES; return self; }
static NSArray *Keys(void) { return @[ @"fireDate", @"timeZone", @"repeatInterval", @"repeatCalendar", @"alertBody", @"alertAction", @"alertLaunchImage", @"alertTitle", @"soundName", @"category", @"hasAction", @"applicationIconBadgeNumber", @"userInfo" ]; }
- (id)copyWithZone:(NSZone *)z { UILocalNotification *n = [UILocalNotification new]; for (NSString *k in Keys()) [n setValue:[self valueForKey:k] forKey:k]; return n; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [self init])) for (NSString *k in Keys()) { id v = [c decodeObjectForKey:k]; if (v) [self setValue:v forKey:k]; } return self; }
- (void)encodeWithCoder:(NSCoder *)c { for (NSString *k in Keys()) { id v = [self valueForKey:k]; if (v) [c encodeObject:v forKey:k]; } }
- (BOOL)isEqual:(UILocalNotification *)o {
  if (![o isKindOfClass:[UILocalNotification class]]) return NO;
  for (NSString *k in Keys()) { id a = [self valueForKey:k], b = [o valueForKey:k]; if (a != b && ![a isEqual:b]) return NO; }
  return YES;
}
- (NSUInteger)hash { return _alertBody.hash ^ _fireDate.hash; }
- (NSDate *)simNextAfter:(NSDate *)d {
  if (!_repeatInterval || !d) return nil;
  NSDateComponents *c = [NSDateComponents new];
  switch (_repeatInterval) {
    case NSCalendarUnitYear: c.year = 1; break;
    case NSCalendarUnitMonth: c.month = 1; break;
    case NSCalendarUnitDay: case NSCalendarUnitWeekday: c.day = 1; break;
    case NSCalendarUnitHour: c.hour = 1; break;
    case NSCalendarUnitMinute: c.minute = 1; break;
    default: c.day = 7;
  }
  NSDate *n = d;
  while (n.timeIntervalSinceNow <= 0) n = [(_repeatCalendar ?: NSCalendar.currentCalendar) dateByAddingComponents:c toDate:n options:0];
  return n;
}
@end

// Each waiting notification with its timer.
static NSMutableArray<NSArray *> *gWaiting;
@implementation UIApplication (UILocalNotifications)
- (void)presentLocalNotificationNow:(UILocalNotification *)n {
  id<UIApplicationDelegate> d = self.delegate;
  if (n.applicationIconBadgeNumber > 0) self.applicationIconBadgeNumber = n.applicationIconBadgeNumber;
  if ([d respondsToSelector:@selector(application:didReceiveLocalNotification:)]) [d application:self didReceiveLocalNotification:[n copy]];
}
- (void)scheduleLocalNotification:(UILocalNotification *)n {
  n = [n copy];
  if (!n.fireDate) { [self presentLocalNotificationNow:n]; return; }
  if (!gWaiting) gWaiting = [NSMutableArray new];
  [self simWait:n until:n.fireDate.timeIntervalSinceNow > 0 || !n.repeatInterval ? n.fireDate : [n simNextAfter:n.fireDate]];
}
- (void)simWait:(UILocalNotification *)n until:(NSDate *)at {
  NSTimer *t = [NSTimer timerWithTimeInterval:MAX(0, at.timeIntervalSinceNow) target:self selector:@selector(simFire:) userInfo:@[ n, at ] repeats:NO];
  [gWaiting addObject:@[ n, t ]];
  [NSRunLoop.mainRunLoop addTimer:t forMode:NSRunLoopCommonModes];
}
- (void)simFire:(NSTimer *)t {
  UILocalNotification *n = t.userInfo[0];
  NSDate *next = [n simNextAfter:t.userInfo[1]];
  for (NSArray *w in [gWaiting copy]) if (w[1] == t) [gWaiting removeObjectIdenticalTo:w];
  if (next) [self simWait:n until:next];
  [self presentLocalNotificationNow:n];
}
- (void)cancelLocalNotification:(UILocalNotification *)n { for (NSArray *w in [gWaiting copy]) if ([w[0] isEqual:n]) { [w[1] invalidate]; [gWaiting removeObjectIdenticalTo:w]; } }
- (void)cancelAllLocalNotifications { for (NSArray *w in gWaiting) [w[1] invalidate]; [gWaiting removeAllObjects]; }
- (NSArray *)scheduledLocalNotifications { NSMutableArray *a = [NSMutableArray new]; for (NSArray *w in gWaiting) [a addObject:[w[0] copy]]; return a; }
- (void)setScheduledLocalNotifications:(NSArray *)a { [self cancelAllLocalNotifications]; for (UILocalNotification *n in a) [self scheduleLocalNotification:n]; }
@end
