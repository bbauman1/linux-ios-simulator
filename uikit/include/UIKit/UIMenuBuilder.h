#pragma once
// The app's main menu. An iPhone has no menu bar, so this only collects the key commands that apps put there.
#import <UIKit/UIKeyCommand.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIMenuSystem : NSObject
@property(class, nonatomic, readonly) UIMenuSystem *mainSystem, *contextSystem;
- (void)setNeedsRebuild;
- (void)setNeedsRevalidate;
@end
@protocol UIMenuBuilder;
@class UIMainMenuSystemConfiguration;
/// The menu bar of an iPad.
@interface UIMainMenuSystem : UIMenuSystem
@property(class, nonatomic, readonly) UIMainMenuSystem *sharedSystem NS_SWIFT_NAME(shared);
/// The handler takes the place of `buildMenuWithBuilder:` of the app and its delegate. nil gives it back to them.
- (void)setBuildConfiguration:(UIMainMenuSystemConfiguration *)configuration buildHandler:(void (^_Nullable)(id<UIMenuBuilder> builder))buildHandler NS_SWIFT_NAME(setBuildConfiguration(_:buildHandler:));
@end
typedef NS_ENUM(NSInteger, UIMenuSystemElementGroupPreference) { UIMenuSystemElementGroupPreferenceAutomatic, UIMenuSystemElementGroupPreferenceRemoved, UIMenuSystemElementGroupPreferenceIncluded } NS_SWIFT_NAME(UIMenuSystem.ElementGroupPreference);
/// Which groups of entries the system adds. Kept: there is no menu bar, and only the app's own entries are collected.
NS_SWIFT_NAME(UIMainMenuSystem.Configuration) @interface UIMainMenuSystemConfiguration : NSObject <NSCopying>
@property(nonatomic) UIMenuSystemElementGroupPreference newScenePreference, documentPreference, printingPreference, toolbarPreference, sidebarPreference, inspectorPreference, textFormattingPreference;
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
- (nullable UICommand *)commandForAction:(SEL)action propertyList:(nullable id)propertyList NS_SWIFT_NAME(command(for:propertyList:));
- (void)replaceActionForIdentifier:(UIActionIdentifier)replacedIdentifier withElements:(NSArray<UIMenuElement *> *)replacementElements NS_SWIFT_NAME(replace(action:with:));
- (void)replaceCommandForAction:(SEL)replacedAction propertyList:(nullable id)replacedPropertyList withElements:(NSArray<UIMenuElement *> *)replacementElements NS_SWIFT_NAME(replace(command:propertyList:with:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements beforeMenuForIdentifier:(UIMenuIdentifier)siblingIdentifier NS_SWIFT_NAME(insertElements(_:beforeMenu:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements afterMenuForIdentifier:(UIMenuIdentifier)siblingIdentifier NS_SWIFT_NAME(insertElements(_:afterMenu:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements beforeActionForIdentifier:(UIActionIdentifier)siblingIdentifier NS_SWIFT_NAME(insertElements(_:beforeAction:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements afterActionForIdentifier:(UIActionIdentifier)siblingIdentifier NS_SWIFT_NAME(insertElements(_:afterAction:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements beforeCommandForAction:(SEL)siblingAction propertyList:(nullable id)siblingPropertyList NS_SWIFT_NAME(insertElements(_:beforeCommand:propertyList:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements afterCommandForAction:(SEL)siblingAction propertyList:(nullable id)siblingPropertyList NS_SWIFT_NAME(insertElements(_:afterCommand:propertyList:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements atStartOfMenuForIdentifier:(UIMenuIdentifier)parentIdentifier NS_SWIFT_NAME(insertElements(_:atStartOfMenu:));
- (void)insertElements:(NSArray<UIMenuElement *> *)insertedElements atEndOfMenuForIdentifier:(UIMenuIdentifier)parentIdentifier NS_SWIFT_NAME(insertElements(_:atEndOfMenu:));
- (void)removeActionForIdentifier:(UIActionIdentifier)removedIdentifier NS_SWIFT_NAME(remove(action:));
- (void)removeCommandForAction:(SEL)removedAction propertyList:(nullable id)removedPropertyList NS_SWIFT_NAME(remove(command:propertyList:));
@end
/// Whether a group of elements is there before the app changes the menu.
typedef NS_ENUM(NSInteger, UIMenuSystemElementGroupPreference) { UIMenuSystemElementGroupPreferenceAutomatic, UIMenuSystemElementGroupPreferenceIncluded, UIMenuSystemElementGroupPreferenceRemoved };
typedef NS_ENUM(NSInteger, UIMenuSystemFindElementGroupConfigurationStyle) {
  UIMenuSystemFindElementGroupConfigurationStyleAutomatic, UIMenuSystemFindElementGroupConfigurationStyleSearch,
  UIMenuSystemFindElementGroupConfigurationStyleNonEditableText, UIMenuSystemFindElementGroupConfigurationStyleEditableText,
};
@interface UIMenuSystemFindElementGroupConfiguration : NSObject <NSCopying>
@property(nonatomic) UIMenuSystemFindElementGroupConfigurationStyle style;
@end
@interface UIMainMenuSystemConfiguration : NSObject <NSCopying>
@property(nonatomic) UIMenuSystemElementGroupPreference newScenePreference, documentPreference, printingPreference, findingPreference, toolbarPreference, sidebarPreference, inspectorPreference, textFormattingPreference;
@property(nonatomic, readonly) UIMenuSystemFindElementGroupConfiguration *findingConfiguration;
@end
/// The main system, with a say in what it starts with. The handler is asked instead of buildMenuWithBuilder:.
@interface UIMainMenuSystem : UIMenuSystem
@property(class, nonatomic, readonly) UIMainMenuSystem *sharedSystem;
- (void)setBuildConfiguration:(UIMainMenuSystemConfiguration *)configuration buildHandler:(void (^_Nullable)(id<UIMenuBuilder> builder))buildHandler;
@end
NS_ASSUME_NONNULL_END
