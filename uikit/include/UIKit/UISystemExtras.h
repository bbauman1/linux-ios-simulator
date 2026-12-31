#pragma once
// Names that apps mention for iPads, pencils and other hardware or services that aren't here.
#import <UIKit/UIView.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UIFeedbackGenerator.h>
#import <UIKit/UIScene.h>
#import <UIKit/UIPickers.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN

/// Turns handwriting into text. There is no pencil, so its delegate isn't called.
@class UIScribbleInteraction;
@protocol UIScribbleInteractionDelegate <NSObject>
@optional
- (BOOL)scribbleInteraction:(UIScribbleInteraction *)interaction shouldBeginAtLocation:(CGPoint)location NS_SWIFT_NAME(scribbleInteraction(_:shouldBeginAt:));
- (BOOL)scribbleInteractionShouldDelayFocus:(UIScribbleInteraction *)interaction;
- (void)scribbleInteractionWillBeginWriting:(UIScribbleInteraction *)interaction;
- (void)scribbleInteractionDidFinishWriting:(UIScribbleInteraction *)interaction;
@end
@interface UIScribbleInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(id<UIScribbleInteractionDelegate>)delegate;
@property(nullable, nonatomic, weak, readonly) id<UIScribbleInteractionDelegate> delegate;
@property(nonatomic, readonly, getter=isHandlingWriting) BOOL handlingWriting;
@property(class, nonatomic, readonly, getter=isPencilInputExpected) BOOL pencilInputExpected;
@end

@interface UICanvasFeedbackGenerator : UIFeedbackGenerator
- (void)alignmentOccurredAtLocation:(CGPoint)location NS_SWIFT_NAME(alignmentOccurred(at:));
- (void)pathCompletedAtLocation:(CGPoint)location NS_SWIFT_NAME(pathCompleted(at:));
@end

/// Another app may not lock the device to this one here, so nothing is restricted.
typedef NS_ENUM(NSInteger, UIGuidedAccessRestrictionState) { UIGuidedAccessRestrictionStateAllow, UIGuidedAccessRestrictionStateDeny };
@protocol UIGuidedAccessRestrictionDelegate <NSObject>
@property(nullable, nonatomic, readonly) NSArray<NSString *> *guidedAccessRestrictionIdentifiers;
- (void)guidedAccessRestrictionWithIdentifier:(NSString *)restrictionIdentifier didChangeState:(UIGuidedAccessRestrictionState)newRestrictionState;
- (nullable NSString *)textForGuidedAccessRestrictionWithIdentifier:(NSString *)restrictionIdentifier;
@end
UIKIT_EXTERN UIGuidedAccessRestrictionState UIGuidedAccessRestrictionStateForIdentifier(NSString *restrictionIdentifier);

/// Which scene of an app takes an activity. There is one scene, so it takes all.
@interface UISceneActivationConditions : NSObject
@property(nonatomic, copy) NSPredicate *canActivateForTargetContentIdentifierPredicate, *prefersToActivateForTargetContentIdentifierPredicate;
@end
@interface UIScene (UISceneActivationConditions)
@property(nonatomic, strong) UISceneActivationConditions *activationConditions;
@end

/// Fills the space around its content, under a sidebar, with the content's mirror image. On a phone there is no such space: it shows the content.
@interface UIBackgroundExtensionView : UIView
@property(nullable, nonatomic, strong) UIView *contentView;
@property(nonatomic) BOOL automaticallyPlacesContentView;
@end

/// Marks views that lie over the edge of a scroll view, for the soft edge of the iOS 27 look. Kept, without an effect of its own.
@interface UIScrollEdgeElementContainerInteraction : NSObject <UIInteraction>
@property(nullable, nonatomic, weak) UIScrollView *scrollView;
@property(nonatomic) UIRectEdge edge;
@end

/// Selects with a pointer that is dragged across items. The simulator has fingers only, so it never begins.
typedef NS_ENUM(NSInteger, UIBandSelectionInteractionState) { UIBandSelectionInteractionStatePossible, UIBandSelectionInteractionStateBegan, UIBandSelectionInteractionStateSelecting, UIBandSelectionInteractionStateEnded };
@interface UIBandSelectionInteraction : NSObject <UIInteraction>
- (instancetype)initWithSelectionHandler:(void (^)(UIBandSelectionInteraction *interaction))selectionHandler NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic, readonly) UIBandSelectionInteractionState state;
@property(nonatomic, readonly) CGRect selectionRect;
@property(nonatomic, readonly) UIKeyModifierFlags initialModifierFlags;
@property(nullable, nonatomic, copy) BOOL (^shouldBeginHandler)(UIBandSelectionInteraction *interaction, CGPoint point);
@end

/// Lists the files that apps share, like the document picker. Creating a document calls the delegate.
@class UIDocumentBrowserViewController;
typedef NS_ENUM(NSUInteger, UIDocumentBrowserImportMode) { UIDocumentBrowserImportModeNone, UIDocumentBrowserImportModeCopy, UIDocumentBrowserImportModeMove };
@protocol UIDocumentBrowserViewControllerDelegate <NSObject>
@optional
- (void)documentBrowser:(UIDocumentBrowserViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)documentURLs;
- (void)documentBrowser:(UIDocumentBrowserViewController *)controller didRequestDocumentCreationWithHandler:(void (^)(NSURL *_Nullable urlToImport, UIDocumentBrowserImportMode importMode))importHandler;
- (void)documentBrowser:(UIDocumentBrowserViewController *)controller didImportDocumentAtURL:(NSURL *)sourceURL toDestinationURL:(NSURL *)destinationURL;
- (void)documentBrowser:(UIDocumentBrowserViewController *)controller failedToImportDocumentAtURL:(NSURL *)documentURL error:(nullable NSError *)error;
@end
@interface UIDocumentBrowserViewController : UIViewController
/// Lists files of every type. In Swift the types are identifiers, as strings.
- (instancetype)initForOpeningContentTypes:(nullable NSArray<NSString *> *)contentTypeIdentifiers NS_SWIFT_NAME(init(forOpeningFilesWithContentTypes:));
@property(nullable, nonatomic, weak) id<UIDocumentBrowserViewControllerDelegate> delegate;
@property(nonatomic) BOOL allowsDocumentCreation, allowsPickingMultipleItems, shouldShowFileExtensions;
- (void)renameDocumentAtURL:(NSURL *)documentURL proposedName:(NSString *)proposedName completionHandler:(void (^)(NSURL *_Nullable finalURL, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(renameDocument(at:proposedName:completionHandler:));
@property(nonatomic, copy) NSArray<UIBarButtonItem *> *additionalLeadingNavigationBarButtonItems, *additionalTrailingNavigationBarButtonItems;
- (void)revealDocumentAtURL:(NSURL *)url importIfNeeded:(BOOL)importIfNeeded completion:(void (^_Nullable)(NSURL *_Nullable revealedDocumentURL, NSError *_Nullable error))completion;
@end
NS_ASSUME_NONNULL_END
