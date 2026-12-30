#pragma once
#import <UIKit/UIApplication.h>
NS_ASSUME_NONNULL_BEGIN
@class UILocalNotification;
/// The way to schedule notifications before UserNotifications. While the app is open it hears of them itself, without a banner.
@interface UILocalNotification : NSObject <NSCopying, NSCoding>
@property(nullable, nonatomic, copy) NSDate *fireDate;
@property(nullable, nonatomic, copy) NSTimeZone *timeZone;
/// Zero: not repeated.
@property(nonatomic) NSCalendarUnit repeatInterval;
@property(nullable, nonatomic, copy) NSCalendar *repeatCalendar;
@property(nullable, nonatomic, copy) NSString *alertBody, *alertAction, *alertLaunchImage, *alertTitle, *soundName, *category;
@property(nonatomic) BOOL hasAction;
@property(nonatomic) NSInteger applicationIconBadgeNumber;
@property(nullable, nonatomic, copy) NSDictionary *userInfo;
@end
UIKIT_EXTERN NSString *const UILocalNotificationDefaultSoundName;
@interface UIApplication (UILocalNotifications)
- (void)presentLocalNotificationNow:(UILocalNotification *)notification;
- (void)scheduleLocalNotification:(UILocalNotification *)notification;
- (void)cancelLocalNotification:(UILocalNotification *)notification;
- (void)cancelAllLocalNotifications;
@property(nullable, nonatomic, copy) NSArray<UILocalNotification *> *scheduledLocalNotifications;
@end
NS_ASSUME_NONNULL_END
