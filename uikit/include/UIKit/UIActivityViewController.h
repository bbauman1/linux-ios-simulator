#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
typedef NSString *UIActivityType NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN UIActivityType const UIActivityTypePostToFacebook, UIActivityTypePostToTwitter, UIActivityTypePostToWeibo, UIActivityTypeMessage, UIActivityTypeMail,
    UIActivityTypePrint, UIActivityTypeCopyToPasteboard, UIActivityTypeAssignToContact, UIActivityTypeSaveToCameraRoll, UIActivityTypeAddToReadingList,
    UIActivityTypePostToFlickr, UIActivityTypePostToVimeo, UIActivityTypePostToTencentWeibo, UIActivityTypeAirDrop, UIActivityTypeOpenInIBooks,
    UIActivityTypeMarkupAsPDF, UIActivityTypeSharePlay, UIActivityTypeCollaborationInviteWithLink, UIActivityTypeCollaborationCopyLink, UIActivityTypeAddToHomeScreen;
typedef NS_ENUM(NSInteger, UIActivityCategory) { UIActivityCategoryAction, UIActivityCategoryShare };
typedef void (^UIActivityViewControllerCompletionWithItemsHandler)(UIActivityType _Nullable activityType, BOOL completed, NSArray *_Nullable returnedItems, NSError *_Nullable activityError);

/// Something the app itself can do with what is shared.
@interface UIActivity : NSObject
@property(class, nonatomic, readonly) UIActivityCategory activityCategory;
@property(nullable, nonatomic, readonly) UIActivityType activityType;
@property(nullable, nonatomic, readonly) NSString *activityTitle;
@property(nullable, nonatomic, readonly) UIImage *activityImage;
- (BOOL)canPerformWithActivityItems:(NSArray *)activityItems;
- (void)prepareWithActivityItems:(NSArray *)activityItems;
@property(nullable, nonatomic, readonly) UIViewController *activityViewController;
- (void)performActivity;
- (void)activityDidFinish:(BOOL)completed;
@end

@class UIActivityViewController;
@protocol UIActivityItemSource <NSObject>
- (id)activityViewControllerPlaceholderItem:(UIActivityViewController *)activityViewController;
- (nullable id)activityViewController:(UIActivityViewController *)activityViewController itemForActivityType:(nullable UIActivityType)activityType;
@optional
- (NSString *)activityViewController:(UIActivityViewController *)activityViewController subjectForActivityType:(nullable UIActivityType)activityType;
/// Not asked for: the share sheet shows what the placeholder is.
- (NSString *)activityViewController:(UIActivityViewController *)activityViewController dataTypeIdentifierForActivityType:(nullable UIActivityType)activityType;
- (nullable UIImage *)activityViewController:(UIActivityViewController *)activityViewController thumbnailImageForActivityType:(nullable UIActivityType)activityType suggestedSize:(CGSize)size;
@end

/// The share sheet: what is shared, Copy, Save Image, and the app's own activities. There are no other apps to share to.
@interface UIActivityViewController : UIViewController
- (instancetype)initWithActivityItems:(NSArray *)activityItems applicationActivities:(nullable NSArray<__kindof UIActivity *> *)applicationActivities;
@property(nullable, nonatomic, copy) UIActivityViewControllerCompletionWithItemsHandler completionWithItemsHandler;
#ifndef __swift__  // from before iOS 8
@property(nullable, nonatomic, copy) void (^completionHandler)(UIActivityType _Nullable activityType, BOOL completed);
#endif
@property(nullable, nonatomic, copy) NSArray<UIActivityType> *excludedActivityTypes;
@property(nonatomic) BOOL allowsProminentActivity;
@end
NS_ASSUME_NONNULL_END
