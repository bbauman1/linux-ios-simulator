#pragma once
// The app's main menu. An iPhone has no menu bar, so this only collects the key commands that apps put there.
#import <UIKit/UIKeyCommand.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIMenuSystem : NSObject
@property(class, nonatomic, readonly) UIMenuSystem *mainSystem, *contextSystem;
- (void)setNeedsRebuild;
- (void)setNeedsRevalidate;
@end
@protocol UIMenuBuilder <NSObject>
@property(nonatomic, readonly) UIMenuSystem *system;
- (nullable UIMenu *)menuForIdentifier:(UIMenuIdentifier)identifier;
- (nullable UIAction *)actionForIdentifier:(UIActionIdentifier)identifier;
- (void)replaceMenuForIdentifier:(UIMenuIdentifier)replacedIdentifier withMenu:(UIMenu *)replacementMenu;
- (void)replaceChildrenOfMenuForIdentifier:(UIMenuIdentifier)parentIdentifier fromChildrenBlock:(NSArray<UIMenuElement *> * (NS_NOESCAPE ^)(NSArray<UIMenuElement *> *children))childrenBlock;
- (void)insertSiblingMenu:(UIMenu *)siblingMenu beforeMenuForIdentifier:(UIMenuIdentifier)siblingIdentifier;
- (void)insertSiblingMenu:(UIMenu *)siblingMenu afterMenuForIdentifier:(UIMenuIdentifier)siblingIdentifier;
- (void)insertChildMenu:(UIMenu *)childMenu atStartOfMenuForIdentifier:(UIMenuIdentifier)parentIdentifier;
- (void)insertChildMenu:(UIMenu *)childMenu atEndOfMenuForIdentifier:(UIMenuIdentifier)parentIdentifier;
- (void)removeMenuForIdentifier:(UIMenuIdentifier)removedIdentifier;
@end
UIKIT_EXTERN UIMenuIdentifier const UIMenuApplication, UIMenuFile, UIMenuEdit, UIMenuView, UIMenuWindow, UIMenuHelp, UIMenuFormat;
UIKIT_EXTERN UIMenuIdentifier const UIMenuAbout, UIMenuPreferences, UIMenuServices, UIMenuHide, UIMenuQuit, UIMenuNewScene, UIMenuOpen, UIMenuOpenRecent, UIMenuClose, UIMenuPrint, UIMenuDocument;
UIKIT_EXTERN UIMenuIdentifier const UIMenuUndoRedo, UIMenuStandardEdit, UIMenuFind, UIMenuReplace, UIMenuShare, UIMenuTextStyle, UIMenuSpelling, UIMenuSubstitutions, UIMenuTransformations, UIMenuSpeech, UIMenuLookup, UIMenuLearn;
UIKIT_EXTERN UIMenuIdentifier const UIMenuFont, UIMenuTextSize, UIMenuTextColor, UIMenuAlignment, UIMenuToolbar, UIMenuSidebar, UIMenuFullscreen, UIMenuMinimizeAndZoom, UIMenuBringAllToFront, UIMenuRoot;
NS_ASSUME_NONNULL_END
