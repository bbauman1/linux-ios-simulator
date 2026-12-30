#pragma once
#import <UIKit/UIKitDefines.h>
#import <UIKit/UIApplication.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIApplicationShortcutIconType) {
  UIApplicationShortcutIconTypeCompose, UIApplicationShortcutIconTypePlay, UIApplicationShortcutIconTypePause, UIApplicationShortcutIconTypeAdd,
  UIApplicationShortcutIconTypeLocation, UIApplicationShortcutIconTypeSearch, UIApplicationShortcutIconTypeShare, UIApplicationShortcutIconTypeProhibit,
  UIApplicationShortcutIconTypeContact, UIApplicationShortcutIconTypeHome, UIApplicationShortcutIconTypeMarkLocation, UIApplicationShortcutIconTypeFavorite,
  UIApplicationShortcutIconTypeLove, UIApplicationShortcutIconTypeCloud, UIApplicationShortcutIconTypeInvitation, UIApplicationShortcutIconTypeConfirmation,
  UIApplicationShortcutIconTypeMail, UIApplicationShortcutIconTypeMessage, UIApplicationShortcutIconTypeDate, UIApplicationShortcutIconTypeTime,
  UIApplicationShortcutIconTypeCapturePhoto, UIApplicationShortcutIconTypeCaptureVideo, UIApplicationShortcutIconTypeTask, UIApplicationShortcutIconTypeTaskCompleted,
  UIApplicationShortcutIconTypeAlarm, UIApplicationShortcutIconTypeBookmark, UIApplicationShortcutIconTypeShuffle, UIApplicationShortcutIconTypeAudio, UIApplicationShortcutIconTypeUpdate,
};
/// The actions of the app's icon on the Home Screen. There is no Home Screen here, so they are kept but never chosen.
@interface UIApplicationShortcutIcon : NSObject <NSCopying>
+ (instancetype)iconWithType:(UIApplicationShortcutIconType)type;
+ (instancetype)iconWithTemplateImageName:(NSString *)name;
+ (instancetype)iconWithSystemImageName:(NSString *)name;
@end
@interface UIApplicationShortcutItem : NSObject <NSCopying, NSMutableCopying>
- (instancetype)initWithType:(NSString *)type localizedTitle:(NSString *)title localizedSubtitle:(nullable NSString *)subtitle icon:(nullable UIApplicationShortcutIcon *)icon userInfo:(nullable NSDictionary<NSString *, id> *)userInfo;
- (instancetype)initWithType:(NSString *)type localizedTitle:(NSString *)title;
@property(nonatomic, copy, readonly) NSString *type, *localizedTitle;
@property(nullable, nonatomic, copy, readonly) NSString *localizedSubtitle;
@property(nullable, nonatomic, copy, readonly) UIApplicationShortcutIcon *icon;
@property(nullable, nonatomic, copy, readonly) NSDictionary<NSString *, id> *userInfo;
@property(nullable, nonatomic, copy, readonly) id targetContentIdentifier;
@end
@interface UIMutableApplicationShortcutItem : UIApplicationShortcutItem
@property(nonatomic, copy) NSString *type, *localizedTitle;
@property(nullable, nonatomic, copy) NSString *localizedSubtitle;
@property(nullable, nonatomic, copy) UIApplicationShortcutIcon *icon;
@property(nullable, nonatomic, copy) NSDictionary<NSString *, id> *userInfo;
@property(nullable, nonatomic, copy) id targetContentIdentifier;
@end
@interface UIApplication (UIShortcutItems)
@property(nullable, nonatomic, copy) NSArray<UIApplicationShortcutItem *> *shortcutItems;
@end
NS_ASSUME_NONNULL_END
