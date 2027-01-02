@protocol UNUserNotificationCenterDelegate;
#ifndef __swift__  // Swift has its own.
@protocol UNUserNotificationCenterDelegate <NSObject>
@optional
- (void)userNotificationCenter:(nonnull UNUserNotificationCenter *)center willPresentNotification:(nonnull UNNotification *)notification withCompletionHandler:(nonnull void (^)(UNNotificationPresentationOptions options))completionHandler;
- (void)userNotificationCenter:(nonnull UNUserNotificationCenter *)center didReceiveNotificationResponse:(nonnull UNNotificationResponse *)response withCompletionHandler:(nonnull void (^)(void))completionHandler;
- (void)userNotificationCenter:(nonnull UNUserNotificationCenter *)center openSettingsForNotification:(nullable UNNotification *)notification;
@end
#endif
