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
NS_ASSUME_NONNULL_END
