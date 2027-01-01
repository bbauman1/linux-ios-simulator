#pragma once
// UIMenuElement, UIAction, UIMenu
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIContextMenuConfigurationElementOrder) { UIContextMenuConfigurationElementOrderAutomatic, UIContextMenuConfigurationElementOrderPriority, UIContextMenuConfigurationElementOrderFixed };
@class UIImage, UIAction;
typedef NS_ENUM(NSInteger, UIMenuElementState) { UIMenuElementStateOff, UIMenuElementStateOn, UIMenuElementStateMixed };
typedef NS_OPTIONS(NSUInteger, UIMenuElementAttributes) { UIMenuElementAttributesDisabled = 1 << 0, UIMenuElementAttributesDestructive = 1 << 1, UIMenuElementAttributesHidden = 1 << 2, UIMenuElementAttributesKeepsMenuPresented = 1 << 3 };
typedef NS_ENUM(NSInteger, UIMenuElementImageVisibility) { UIMenuElementImageVisibilityAutomatic, UIMenuElementImageVisibilityVisible, UIMenuElementImageVisibilityHidden } NS_SWIFT_NAME(UIMenuElement.ImageVisibility);
@interface UIMenuElement : NSObject <NSCopying>
/// Kept: images are always shown.
@property(nonatomic) UIMenuElementImageVisibility preferredImageVisibility;
@property(nonatomic, readonly) NSString *title;
@property(nullable, nonatomic, copy) NSString *subtitle;
@property(nullable, nonatomic, readonly) UIImage *image;
@property(nullable, nonatomic, copy) NSString *accessibilityIdentifier;
@end
typedef NSString *UIActionIdentifier NS_TYPED_EXTENSIBLE_ENUM;
typedef void (^UIActionHandler)(__kindof UIAction *action);
/// A menu item that does something, and can also be run from code. Without a target, a command goes up the responder chain.
@protocol UIMenuLeaf <NSObject>
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, copy) UIImage *image;
@property(nullable, nonatomic, copy) NSString *discoverabilityTitle;
@property(nonatomic) UIMenuElementAttributes attributes;
@property(nonatomic) UIMenuElementState state;
@property(nonatomic, readonly, nullable) id sender;
- (void)performWithSender:(nullable id)sender target:(nullable id)target NS_SWIFT_NAME(performWithSender(_:target:));
@end
@interface UIAction : UIMenuElement <UIMenuLeaf>
+ (instancetype)actionWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(nullable UIActionIdentifier)identifier handler:(UIActionHandler)handler;
+ (instancetype)actionWithHandler:(UIActionHandler)handler;
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, copy) UIImage *image;
@property(nullable, nonatomic, copy) NSString *discoverabilityTitle;
/// Shown in place of `image` while the state is on.
@property(nullable, nonatomic, copy) UIImage *selectedImage;
@property(nonatomic, readonly) UIActionIdentifier identifier;
@property(nonatomic) UIMenuElementAttributes attributes;
@property(nonatomic) UIMenuElementState state;
@property(nonatomic, readonly, nullable) id sender;
/// Runs the handler, with `sender` as the action's sender. The target is for commands.
- (void)performWithSender:(nullable id)sender target:(nullable id)target NS_SWIFT_NAME(performWithSender(_:target:));
@end
typedef NS_OPTIONS(NSUInteger, UIMenuOptions) { UIMenuOptionsDisplayInline = 1 << 0, UIMenuOptionsDestructive = 1 << 1, UIMenuOptionsSingleSelection = 1 << 5, UIMenuOptionsDisplayAsPalette = 1 << 7 };
typedef NSString *UIMenuIdentifier NS_TYPED_EXTENSIBLE_ENUM;
typedef NS_ENUM(NSInteger, UIMenuElementSize) { UIMenuElementSizeSmall, UIMenuElementSizeMedium, UIMenuElementSizeLarge, UIMenuElementSizeAutomatic = -1 };
@interface UIMenuDisplayPreferences : NSObject <NSCopying>
/// 0 leaves it to the system: two lines.
@property(nonatomic) NSInteger maximumNumberOfTitleLines;
@end
/// The menus of an app's menu bar; see UIMenuBuilder.
UIKIT_EXTERN UIMenuIdentifier const UIMenuApplication, UIMenuFile, UIMenuEdit, UIMenuView, UIMenuWindow, UIMenuHelp, UIMenuFormat;
UIKIT_EXTERN UIMenuIdentifier const UIMenuAbout, UIMenuPreferences, UIMenuServices, UIMenuHide, UIMenuQuit, UIMenuNewScene, UIMenuOpen, UIMenuOpenRecent, UIMenuClose, UIMenuPrint, UIMenuDocument;
UIKIT_EXTERN UIMenuIdentifier const UIMenuUndoRedo, UIMenuStandardEdit, UIMenuFind, UIMenuReplace, UIMenuShare, UIMenuTextStyle, UIMenuSpelling, UIMenuSubstitutions, UIMenuTransformations, UIMenuSpeech, UIMenuLookup, UIMenuLearn, UIMenuAutoFill;
UIKIT_EXTERN UIMenuIdentifier const UIMenuFont, UIMenuTextSize, UIMenuTextColor, UIMenuAlignment, UIMenuToolbar, UIMenuSidebar, UIMenuFullscreen, UIMenuMinimizeAndZoom, UIMenuBringAllToFront, UIMenuRoot;
/// Palettes are shown as ordinary rows for now.
@interface UIMenu : UIMenuElement
/// Kept, but every item is drawn as a full row.
@property(nonatomic) UIMenuElementSize preferredElementSize;
@property(nullable, nonatomic, copy) UIMenuDisplayPreferences *displayPreferences;
+ (instancetype)menuWithChildren:(NSArray<UIMenuElement *> *)children;
+ (instancetype)menuWithTitle:(NSString *)title children:(NSArray<UIMenuElement *> *)children;
+ (instancetype)menuWithTitle:(NSString *)title subtitle:(nullable NSString *)subtitle image:(nullable UIImage *)image identifier:(nullable UIMenuIdentifier)identifier options:(UIMenuOptions)options children:(NSArray<UIMenuElement *> *)children;
+ (instancetype)menuWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(nullable UIMenuIdentifier)identifier options:(UIMenuOptions)options children:(NSArray<UIMenuElement *> *)children;
@property(nonatomic, readonly) UIMenuIdentifier identifier;
@property(nonatomic, readonly) UIMenuOptions options;
@property(nonatomic, readonly) NSArray<UIMenuElement *> *children;
@property(nonatomic, readonly) NSArray<UIMenuElement *> *selectedElements;
- (UIMenu *)menuByReplacingChildren:(NSArray<UIMenuElement *> *)children;
@end
/// Elements that are made when the menu opens.
@interface UIDeferredMenuElement : UIMenuElement
+ (instancetype)elementWithProvider:(void (^)(void (^completion)(NSArray<UIMenuElement *> *elements)))elementProvider;
+ (instancetype)elementWithUncachedProvider:(void (^)(void (^completion)(NSArray<UIMenuElement *> *elements)))elementProvider;
@end
NS_ASSUME_NONNULL_END
