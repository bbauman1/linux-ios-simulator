#pragma once
#import <UIKit/UIImage.h>
#import <UIKit/UIApplication.h>
NS_ASSUME_NONNULL_BEGIN
/// Lasts as long as the app runs; other apps don't see it.
typedef NSString *UIPasteboardOption NS_TYPED_ENUM NS_SWIFT_NAME(UIPasteboard.OptionsKey);
/// When the items go away (a date), and whether they stay on this device (a number).
UIKIT_EXTERN UIPasteboardOption const UIPasteboardOptionExpirationDate, UIPasteboardOptionLocalOnly;
@interface UIPasteboard : NSObject
/// The options change nothing: items stay until others replace them, and never leave the device.
- (void)setItems:(NSArray<NSDictionary<NSString *, id> *> *)items options:(NSDictionary<UIPasteboardOption, id> *)options;
- (BOOL)containsPasteboardTypes:(NSArray<NSString *> *)pasteboardTypes NS_SWIFT_NAME(contains(pasteboardTypes:));
@property(class, nonatomic, readonly) UIPasteboard *generalPasteboard;
+ (nullable UIPasteboard *)pasteboardWithName:(NSString *)pasteboardName create:(BOOL)create;
+ (UIPasteboard *)pasteboardWithUniqueName;
@property(nonatomic, readonly) NSString *name;
@property(nonatomic, readonly) NSInteger changeCount, numberOfItems;
@property(nullable, nonatomic, copy) NSString *string;
@property(nullable, nonatomic, copy) NSArray<NSString *> *strings;
@property(nullable, nonatomic, copy) NSURL *URL;
@property(nullable, nonatomic, copy) UIImage *image;
@property(nullable, nonatomic, copy) UIColor *color;
@property(nonatomic, readonly) BOOL hasStrings, hasURLs, hasImages, hasColors;
/// Type identifiers to values, one dictionary for each item.
@property(nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *items;
- (void)setData:(NSData *)data forPasteboardType:(NSString *)pasteboardType;
- (void)setValue:(id)value forPasteboardType:(NSString *)pasteboardType;
- (nullable NSData *)dataForPasteboardType:(NSString *)pasteboardType;
- (nullable id)valueForPasteboardType:(NSString *)pasteboardType;
@end
UIKIT_EXTERN NSNotificationName const UIPasteboardChangedNotification;

typedef NSString *UIApplicationOpenExternalURLOptionsKey NS_TYPED_ENUM;
/// Opens the link only if an app claims it.
UIKIT_EXTERN UIApplicationOpenExternalURLOptionsKey const UIApplicationOpenURLOptionUniversalLinksOnly NS_SWIFT_NAME(UIApplicationOpenExternalURLOptionsKey.universalLinksOnly);
UIKIT_EXTERN NSString *const UIApplicationOpenSettingsURLString;
@interface UIApplication (UIOpenURL)
/// There is no other app to open it, so it is written to the log and kept for the host: SIMHostOpenedURLs().
- (void)openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenExternalURLOptionsKey, id> *)options completionHandler:(void (^_Nullable)(BOOL success))completion;
- (BOOL)canOpenURL:(NSURL *)url;
@end
UIKIT_EXTERN NSArray<NSURL *> *SIMHostOpenedURLs(void);
NS_ASSUME_NONNULL_END
