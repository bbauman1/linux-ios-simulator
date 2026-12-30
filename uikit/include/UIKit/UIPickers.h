#pragma once
// Pickers for files. There are none, so each shows an empty page that can only be cancelled.
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, UIDocumentPickerMode) { UIDocumentPickerModeImport, UIDocumentPickerModeOpen, UIDocumentPickerModeExportToService, UIDocumentPickerModeMoveToService };
@class UIDocumentPickerViewController;
@protocol UIDocumentPickerDelegate <NSObject>
@optional
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls;
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller;
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentAtURL:(NSURL *)url;
@end
@class UTType;
@interface UIDocumentPickerViewController : UIViewController
- (instancetype)initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes;
- (instancetype)initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes asCopy:(BOOL)asCopy;
- (instancetype)initWithDocumentTypes:(NSArray<NSString *> *)allowedUTIs inMode:(UIDocumentPickerMode)mode;
- (instancetype)initWithURL:(NSURL *)url inMode:(UIDocumentPickerMode)mode;
- (instancetype)initWithURLs:(NSArray<NSURL *> *)urls inMode:(UIDocumentPickerMode)mode;
- (instancetype)initForExportingURLs:(NSArray<NSURL *> *)urls asCopy:(BOOL)asCopy;
- (instancetype)initForExportingURLs:(NSArray<NSURL *> *)urls;
@property(nullable, nonatomic, weak) id<UIDocumentPickerDelegate> delegate;
@property(nonatomic, readonly) UIDocumentPickerMode documentPickerMode;
@property(nonatomic) BOOL allowsMultipleSelection, shouldShowFileExtensions;
@property(nullable, nonatomic, copy) NSURL *directoryURL;
@end

@class UIDocumentInteractionController;
@protocol UIDocumentInteractionControllerDelegate <NSObject>
@optional
- (UIViewController *)documentInteractionControllerViewControllerForPreview:(UIDocumentInteractionController *)controller NS_SWIFT_NAME(documentInteractionControllerViewControllerForPreview(_:));
- (CGRect)documentInteractionControllerRectForPreview:(UIDocumentInteractionController *)controller NS_SWIFT_NAME(documentInteractionControllerRectForPreview(_:));
- (nullable UIView *)documentInteractionControllerViewForPreview:(UIDocumentInteractionController *)controller NS_SWIFT_NAME(documentInteractionControllerViewForPreview(_:));
- (void)documentInteractionControllerWillBeginPreview:(UIDocumentInteractionController *)controller;
- (void)documentInteractionControllerDidEndPreview:(UIDocumentInteractionController *)controller;
- (void)documentInteractionControllerDidDismissOpenInMenu:(UIDocumentInteractionController *)controller NS_SWIFT_NAME(documentInteractionControllerDidDismissOpenInMenu(_:));
- (void)documentInteractionControllerDidDismissOptionsMenu:(UIDocumentInteractionController *)controller;
- (void)documentInteractionController:(UIDocumentInteractionController *)controller willBeginSendingToApplication:(nullable NSString *)application;
- (void)documentInteractionController:(UIDocumentInteractionController *)controller didEndSendingToApplication:(nullable NSString *)application;
@end
/// There is no other app to open a document, so nothing is ever presented and every present method returns NO.
@interface UIDocumentInteractionController : NSObject
+ (UIDocumentInteractionController *)interactionControllerWithURL:(NSURL *)url;
@property(nullable, nonatomic, weak) id<UIDocumentInteractionControllerDelegate> delegate;
@property(nullable, nonatomic, copy) NSURL *URL;
@property(nullable, nonatomic, copy) NSString *UTI, *name;
@property(nonatomic, readonly) NSArray<UIImage *> *icons;
@property(nullable, nonatomic, strong) id annotation;
- (BOOL)presentPreviewAnimated:(BOOL)animated;
- (BOOL)presentOptionsMenuFromRect:(CGRect)rect inView:(UIView *)view animated:(BOOL)animated;
- (BOOL)presentOptionsMenuFromBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)animated;
- (BOOL)presentOpenInMenuFromRect:(CGRect)rect inView:(UIView *)view animated:(BOOL)animated;
- (BOOL)presentOpenInMenuFromBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)animated;
- (void)dismissPreviewAnimated:(BOOL)animated;
- (void)dismissMenuAnimated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
