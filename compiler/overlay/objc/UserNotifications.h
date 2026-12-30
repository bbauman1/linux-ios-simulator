// The sets of choices of UserNotifications. Swift takes them from here too.
#import <Foundation/Foundation.h>

typedef NS_OPTIONS(NSUInteger, UNAuthorizationOptions) {
  UNAuthorizationOptionBadge = 1, UNAuthorizationOptionSound = 2, UNAuthorizationOptionAlert = 4, UNAuthorizationOptionCarPlay = 8, UNAuthorizationOptionCriticalAlert = 16,
  UNAuthorizationOptionProvidesAppNotificationSettings = 32, UNAuthorizationOptionProvisional = 64, UNAuthorizationOptionAnnouncement = 128, UNAuthorizationOptionTimeSensitive = 256,
};
typedef NS_OPTIONS(NSUInteger, UNNotificationPresentationOptions) {
  UNNotificationPresentationOptionBadge = 1, UNNotificationPresentationOptionSound = 2, UNNotificationPresentationOptionAlert = 4, UNNotificationPresentationOptionList = 8, UNNotificationPresentationOptionBanner = 16,
};
typedef NS_OPTIONS(NSUInteger, UNNotificationActionOptions) {
  UNNotificationActionOptionAuthenticationRequired = 1, UNNotificationActionOptionDestructive = 2, UNNotificationActionOptionForeground = 4,
};
typedef NS_OPTIONS(NSUInteger, UNNotificationCategoryOptions) {
  UNNotificationCategoryOptionCustomDismissAction = 1, UNNotificationCategoryOptionAllowInCarPlay = 2, UNNotificationCategoryOptionHiddenPreviewsShowTitle = 4,
  UNNotificationCategoryOptionHiddenPreviewsShowSubtitle = 8, UNNotificationCategoryOptionAllowAnnouncement = 16,
};
