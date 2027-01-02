#pragma once
#import <UIKit/UIScrollView.h>
#import <UIKit/UILabel.h>
#import <UIKit/UIImageView.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UIContentConfiguration.h>
#import <UIKit/UIContextMenuInteraction.h>
NS_ASSUME_NONNULL_BEGIN
@class UINib, UITableViewRowAction, UIVisualEffect, UIBackgroundConfiguration, UICellConfigurationState, UIViewConfigurationState;
@interface NSIndexPath (UIKitAdditions)
+ (instancetype)indexPathForRow:(NSInteger)row inSection:(NSInteger)section NS_SWIFT_NAME(init(row:section:));
+ (instancetype)indexPathForItem:(NSInteger)item inSection:(NSInteger)section NS_SWIFT_NAME(init(item:section:));
@property(nonatomic, readonly) NSInteger section, row, item;
@end

typedef NS_ENUM(NSInteger, UITableViewStyle) { UITableViewStylePlain, UITableViewStyleGrouped, UITableViewStyleInsetGrouped };
typedef NS_ENUM(NSInteger, UITableViewCellStyle) { UITableViewCellStyleDefault, UITableViewCellStyleValue1, UITableViewCellStyleValue2, UITableViewCellStyleSubtitle };
typedef NS_ENUM(NSInteger, UITableViewCellSelectionStyle) {
  UITableViewCellSelectionStyleNone, UITableViewCellSelectionStyleBlue, UITableViewCellSelectionStyleGray, UITableViewCellSelectionStyleDefault,
};
typedef NS_ENUM(NSInteger, UITableViewCellAccessoryType) {
  UITableViewCellAccessoryNone, UITableViewCellAccessoryDisclosureIndicator, UITableViewCellAccessoryDetailDisclosureButton,
  UITableViewCellAccessoryCheckmark, UITableViewCellAccessoryDetailButton,
};
typedef NS_ENUM(NSInteger, UITableViewCellEditingStyle) { UITableViewCellEditingStyleNone, UITableViewCellEditingStyleDelete, UITableViewCellEditingStyleInsert };
typedef NS_ENUM(NSInteger, UITableViewCellSeparatorStyle) { UITableViewCellSeparatorStyleNone, UITableViewCellSeparatorStyleSingleLine, UITableViewCellSeparatorStyleSingleLineEtched };
typedef NS_ENUM(NSInteger, UITableViewScrollPosition) {
  UITableViewScrollPositionNone, UITableViewScrollPositionTop, UITableViewScrollPositionMiddle, UITableViewScrollPositionBottom,
};
/// Rows fade in and out whichever animation is asked for; None changes at once.
typedef NS_ENUM(NSInteger, UITableViewRowAnimation) {
  UITableViewRowAnimationFade, UITableViewRowAnimationRight, UITableViewRowAnimationLeft, UITableViewRowAnimationTop,
  UITableViewRowAnimationBottom, UITableViewRowAnimationNone, UITableViewRowAnimationMiddle, UITableViewRowAnimationAutomatic = 100,
};
UIKIT_EXTERN const CGFloat UITableViewAutomaticDimension;

typedef NS_OPTIONS(NSUInteger, UITableViewCellStateMask) { UITableViewCellStateDefaultMask = 0, UITableViewCellStateShowingEditControlMask = 1 << 0, UITableViewCellStateShowingDeleteConfirmationMask = 1 << 1 };
typedef NS_ENUM(NSInteger, UITableViewCellFocusStyle) { UITableViewCellFocusStyleDefault, UITableViewCellFocusStyleCustom };
typedef NS_ENUM(NSInteger, UITableViewCellDragState) { UITableViewCellDragStateNone, UITableViewCellDragStateLifting, UITableViewCellDragStateDragging };
@interface UITableViewCell : UIView
/// Behind a row picked while several can be, in place of `selectedBackgroundView`.
@property(nullable, nonatomic, strong) UIView *multipleSelectionBackgroundView;
@property(nonatomic, readonly) BOOL showingDeleteConfirmation;
/// Around editing, and around the buttons that a swipe shows.
- (void)willTransitionToState:(UITableViewCellStateMask)state NS_SWIFT_NAME(willTransition(to:));
- (void)didTransitionToState:(UITableViewCellStateMask)state NS_SWIFT_NAME(didTransition(to:));
/// Kept, but nothing uses them: there is no focus on a phone, and nothing calls `dragStateDidChange:` yet.
@property(nonatomic) UITableViewCellFocusStyle focusStyle;
@property(nonatomic) BOOL userInteractionEnabledWhileDragging;
- (void)dragStateDidChange:(UITableViewCellDragState)dragState;
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(nullable NSString *)identifier NS_DESIGNATED_INITIALIZER;
@property(nonatomic, readonly, strong) UIView *contentView;
@property(nullable, nonatomic, readonly, strong) UILabel *textLabel, *detailTextLabel;
@property(nullable, nonatomic, readonly, strong) UIImageView *imageView;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentConfiguration;
- (UIListContentConfiguration *)defaultContentConfiguration;
/// Takes the place of backgroundColor, backgroundView and the gray of a selected cell.
@property(nullable, nonatomic, copy) UIBackgroundConfiguration *backgroundConfiguration;
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration;
/// On at first: a configuration is updated for the cell's state by itself.
@property(nonatomic) BOOL automaticallyUpdatesContentConfiguration, automaticallyUpdatesBackgroundConfiguration;
@property(nonatomic, readonly) UICellConfigurationState *configurationState;
@property(nullable, nonatomic, copy) void (^configurationUpdateHandler)(__kindof UITableViewCell *cell, UICellConfigurationState *state);
/// The update comes before the next layout.
- (void)setNeedsUpdateConfiguration;
- (void)updateConfigurationUsingState:(UICellConfigurationState *)state;
@property(nullable, nonatomic, strong) UIView *backgroundView, *selectedBackgroundView, *accessoryView;
@property(nullable, nonatomic, readonly, copy) NSString *reuseIdentifier;
- (void)prepareForReuse;
@property(nonatomic) UITableViewCellSelectionStyle selectionStyle;
@property(nonatomic) UITableViewCellAccessoryType accessoryType;
@property(nonatomic) UIEdgeInsets separatorInset;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
- (void)setSelected:(BOOL)selected animated:(BOOL)animated;
- (void)setHighlighted:(BOOL)highlighted animated:(BOOL)animated;
/// Set by the table: the delete, insert or selection control, and the reorder handle.
@property(nonatomic, getter=isEditing) BOOL editing;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
@property(nonatomic, readonly) UITableViewCellEditingStyle editingStyle;
@property(nonatomic) BOOL showsReorderControl, shouldIndentWhileEditing;
@property(nonatomic) NSInteger indentationLevel;
@property(nonatomic) CGFloat indentationWidth;
@property(nonatomic) UITableViewCellAccessoryType editingAccessoryType;
@property(nullable, nonatomic, strong) UIView *editingAccessoryView;
@end
@interface UITableViewHeaderFooterView : UIView
- (instancetype)initWithReuseIdentifier:(nullable NSString *)identifier;
@property(nonatomic, readonly, strong) UIView *contentView;
@property(nullable, nonatomic, readonly, strong) UILabel *textLabel;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentConfiguration;
- (UIListContentConfiguration *)defaultContentConfiguration;
@property(nullable, nonatomic, copy) UIBackgroundConfiguration *backgroundConfiguration;
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration;
@property(nullable, nonatomic, strong) UIView *backgroundView;
@property(nonatomic) BOOL automaticallyUpdatesContentConfiguration, automaticallyUpdatesBackgroundConfiguration;
@property(nonatomic, readonly) UIViewConfigurationState *configurationState;
@property(nullable, nonatomic, copy) void (^configurationUpdateHandler)(__kindof UITableViewHeaderFooterView *headerFooterView, UIViewConfigurationState *state);
- (void)setNeedsUpdateConfiguration;
- (void)updateConfigurationUsingState:(UIViewConfigurationState *)state;
@property(nullable, nonatomic, readonly, copy) NSString *reuseIdentifier;
- (void)prepareForReuse;
@end

typedef NS_ENUM(NSInteger, UIContextualActionStyle) { UIContextualActionStyleNormal, UIContextualActionStyleDestructive };
@class UIContextualAction;
typedef void (^UIContextualActionHandler)(UIContextualAction *action, UIView *sourceView, void (^completion)(BOOL performed)) NS_SWIFT_NAME(UIContextualAction.Handler);
@interface UIContextualAction : NSObject
+ (instancetype)contextualActionWithStyle:(UIContextualActionStyle)style title:(nullable NSString *)title handler:(UIContextualActionHandler)handler;
@property(nonatomic, readonly) UIContextualActionStyle style;
@property(nullable, nonatomic, copy) NSString *title;
@property(null_resettable, nonatomic, copy) UIColor *backgroundColor;
@property(nullable, nonatomic, copy) UIImage *image;
@end
@interface UISwipeActionsConfiguration : NSObject
+ (instancetype)configurationWithActions:(NSArray<UIContextualAction *> *)actions;
@property(nonatomic, readonly, copy) NSArray<UIContextualAction *> *actions;
@property(nonatomic) BOOL performsFirstActionWithFullSwipe;
@end

typedef NS_ENUM(NSInteger, UITableViewRowActionStyle) { UITableViewRowActionStyleDefault, UITableViewRowActionStyleDestructive = UITableViewRowActionStyleDefault, UITableViewRowActionStyleNormal };
@interface UITableViewRowAction : NSObject <NSCopying>
+ (instancetype)rowActionWithStyle:(UITableViewRowActionStyle)style title:(nullable NSString *)title handler:(void (^)(UITableViewRowAction *action, NSIndexPath *indexPath))handler;
@property(nonatomic, readonly) UITableViewRowActionStyle style;
@property(nullable, nonatomic, copy) NSString *title;
@property(nullable, nonatomic, copy) UIColor *backgroundColor;
@property(nullable, nonatomic, copy) UIVisualEffect *backgroundEffect;
@end

@class UITableView;
@protocol UITableViewDataSource <NSObject>
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
@optional
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (nullable NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section;
- (nullable NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section;
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to;
/// The letters down the side, for plain tables.
- (nullable NSArray<NSString *> *)sectionIndexTitlesForTableView:(UITableView *)tableView;
- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index;
@end
/// Hears about rows a screen before they are shown.
@protocol UITableViewDataSourcePrefetching <NSObject>
- (void)tableView:(UITableView *)tableView prefetchRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
@optional
- (void)tableView:(UITableView *)tableView cancelPrefetchingForRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
@end
@class UIFocusAnimationCoordinator, UITableViewFocusUpdateContext;
@protocol UITableViewDelegate <UIScrollViewDelegate>
@optional
/// Focus is moved with a keyboard or a remote control. Nothing here moves it, so these aren't called.
- (BOOL)tableView:(UITableView *)tableView canFocusRowAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(tableView(_:canFocusRowAt:));
- (BOOL)tableView:(UITableView *)tableView selectionFollowsFocusForRowAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(tableView(_:selectionFollowsFocusForRowAt:));
- (BOOL)tableView:(UITableView *)tableView shouldUpdateFocusInContext:(UITableViewFocusUpdateContext *)context NS_SWIFT_NAME(tableView(_:shouldUpdateFocusIn:));
- (void)tableView:(UITableView *)tableView didUpdateFocusInContext:(UITableViewFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator NS_SWIFT_NAME(tableView(_:didUpdateFocusIn:with:));
/// The menus of before iOS 13. Nothing opens one, as on iOS for apps that have the newer menus.
- (BOOL)tableView:(UITableView *)tableView shouldShowMenuForRowAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(tableView(_:shouldShowMenuForRowAt:));
- (BOOL)tableView:(UITableView *)tableView canPerformAction:(SEL)action forRowAtIndexPath:(NSIndexPath *)indexPath withSender:(nullable id)sender NS_SWIFT_NAME(tableView(_:canPerformAction:forRowAt:withSender:));
- (void)tableView:(UITableView *)tableView performAction:(SEL)action forRowAtIndexPath:(NSIndexPath *)indexPath withSender:(nullable id)sender NS_SWIFT_NAME(tableView(_:performAction:forRowAt:withSender:));
- (nullable NSIndexPath *)indexPathForPreferredFocusedViewInTableView:(UITableView *)tableView NS_SWIFT_NAME(indexPathForPreferredFocusedView(in:));
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForRowAtIndexPath:(NSIndexPath *)indexPath;
/// Headers and footers are measured at once, so these two are never asked.
- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForHeaderInSection:(NSInteger)section;
- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForFooterInSection:(NSInteger)section;
- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section;
- (void)tableView:(UITableView *)tableView willDisplayFooterView:(UIView *)view forSection:(NSInteger)section;
- (void)tableView:(UITableView *)tableView didEndDisplayingHeaderView:(UIView *)view forSection:(NSInteger)section;
- (void)tableView:(UITableView *)tableView didEndDisplayingFooterView:(UIView *)view forSection:(NSInteger)section;
- (void)tableView:(UITableView *)tableView didHighlightRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView didUnhighlightRowAtIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)tableView:(UITableView *)tableView willDeselectRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)tableView:(UITableView *)tableView indentationLevelForRowAtIndexPath:(NSIndexPath *)indexPath;
/// The older way to give swipe actions.
- (nullable NSArray<UITableViewRowAction *> *)tableView:(UITableView *)tableView editActionsForRowAtIndexPath:(NSIndexPath *)indexPath;
/// A row was swiped open, or closed again.
- (void)tableView:(UITableView *)tableView willBeginEditingRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView didEndEditingRowAtIndexPath:(nullable NSIndexPath *)indexPath;
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section;
- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section;
- (nullable UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section;
- (nullable UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section;
- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)tableView:(UITableView *)tableView willSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
/// The menu that opens when a row is held.
- (nullable UIContextMenuConfiguration *)tableView:(UITableView *)tableView contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath point:(CGPoint)point;
- (nullable UITargetedPreview *)tableView:(UITableView *)tableView previewForHighlightingContextMenuWithConfiguration:(UIContextMenuConfiguration *)configuration NS_SWIFT_NAME(tableView(_:previewForHighlightingContextMenuWithConfiguration:));
- (void)tableView:(UITableView *)tableView willDisplayContextMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator NS_SWIFT_NAME(tableView(_:willDisplayContextMenu:animator:));
- (void)tableView:(UITableView *)tableView willEndContextMenuInteractionWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator NS_SWIFT_NAME(tableView(_:willEndContextMenuInteraction:animator:));
/// A tap on a row that is not being edited, after the row was selected.
- (BOOL)tableView:(UITableView *)tableView canPerformPrimaryActionForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView performPrimaryActionForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)tableView:(UITableView *)tableView didDeselectRowAtIndexPath:(NSIndexPath *)indexPath;
/// Whether two fingers that move over the list, or one over the circles while it is edited, select rows. Usually the app starts
/// editing in the second method. The list doesn't scroll by itself meanwhile.
- (BOOL)tableView:(UITableView *)tableView shouldBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(tableView(_:shouldBeginMultipleSelectionInteractionAt:));
- (void)tableView:(UITableView *)tableView didBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(tableView(_:didBeginMultipleSelectionInteractionAt:));
- (void)tableViewDidEndMultipleSelectionInteraction:(UITableView *)tableView NS_SWIFT_NAME(tableViewDidEndMultipleSelectionInteraction(_:));
- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath;
- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)tableView:(UITableView *)tableView shouldIndentWhileEditingRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)from toProposedIndexPath:(NSIndexPath *)proposed;
- (nullable NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UISwipeActionsConfiguration *)tableView:(UITableView *)tableView leadingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath;
@end

typedef NS_ENUM(NSInteger, UITableViewSeparatorInsetReference) { UITableViewSeparatorInsetFromCellEdges, UITableViewSeparatorInsetFromAutomaticInsets };
typedef NS_ENUM(NSInteger, UITableViewSelfSizingInvalidation) { UITableViewSelfSizingInvalidationDisabled, UITableViewSelfSizingInvalidationEnabled, UITableViewSelfSizingInvalidationEnabledIncludingConstraints };
/// Shows a magnifying glass in the index.
UIKIT_EXTERN NSString *const UITableViewIndexSearch;
UIKIT_EXTERN NSNotificationName const UITableViewSelectionDidChangeNotification;

@interface UITableView : UIScrollView
/// Nil while the delegate has no menus.
@property(nullable, nonatomic, readonly, strong) UIContextMenuInteraction *contextMenuInteraction;
- (instancetype)initWithFrame:(CGRect)frame style:(UITableViewStyle)style NS_DESIGNATED_INITIALIZER;
#ifdef __swift__
- (instancetype)initWithFrame:(CGRect)frame;  // a convenience here, so that a subclass writes its own without `override`
#endif
@property(nonatomic, readonly) UITableViewStyle style;
@property(nullable, nonatomic, weak) id<UITableViewDataSource> dataSource;
@property(nullable, nonatomic, weak) id<UITableViewDelegate> delegate;
@property(nonatomic) CGFloat rowHeight, sectionHeaderHeight, sectionFooterHeight, estimatedRowHeight, sectionHeaderTopPadding;
@property(nullable, nonatomic, strong) UIView *tableHeaderView, *tableFooterView, *backgroundView;
@property(nonatomic) UITableViewCellSeparatorStyle separatorStyle;
@property(null_resettable, nonatomic, strong) UIColor *separatorColor;
@property(nonatomic) UIEdgeInsets separatorInset;
@property(nonatomic) BOOL allowsSelection, allowsMultipleSelection, allowsSelectionDuringEditing, allowsMultipleSelectionDuringEditing;
@property(nonatomic, getter=isEditing) BOOL editing;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
- (void)registerNib:(nullable UINib *)nib forCellReuseIdentifier:(NSString *)identifier;
- (void)registerClass:(nullable Class)cellClass forCellReuseIdentifier:(NSString *)identifier;
@property(nullable, nonatomic, weak) id<UITableViewDataSourcePrefetching> prefetchDataSource;
@property(nonatomic, getter=isPrefetchingEnabled) BOOL prefetchingEnabled;
/// The index bar. The last two colours are behind it, at rest and while touched.
@property(nonatomic) NSInteger sectionIndexMinimumDisplayRowCount;
@property(nullable, nonatomic, strong) UIColor *sectionIndexColor, *sectionIndexBackgroundColor, *sectionIndexTrackingBackgroundColor;
- (void)reloadSectionIndexTitles;
/// Kept, but without effect here.
@property(nonatomic) CGFloat estimatedSectionHeaderHeight, estimatedSectionFooterHeight, fillerRowHeight;
@property(nonatomic) BOOL cellLayoutMarginsFollowReadableWidth, insetsContentViewsToSafeArea, selectionFollowsFocus, allowsFocus, allowsFocusDuringEditing, remembersLastFocusedIndexPath;
@property(nonatomic) UITableViewSeparatorInsetReference separatorInsetReference;
@property(nonatomic) UITableViewSelfSizingInvalidation selfSizingInvalidation;
@property(nullable, nonatomic, copy) UIVisualEffect *separatorEffect;
@property(nonatomic, readonly) BOOL hasUncommittedUpdates;
- (void)registerNib:(nullable UINib *)nib forHeaderFooterViewReuseIdentifier:(NSString *)identifier;
- (void)registerClass:(nullable Class)viewClass forHeaderFooterViewReuseIdentifier:(NSString *)identifier;
- (nullable __kindof UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)identifier;
- (__kindof UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)identifier forIndexPath:(NSIndexPath *)indexPath;
- (nullable __kindof UITableViewHeaderFooterView *)dequeueReusableHeaderFooterViewWithIdentifier:(NSString *)identifier;
- (void)reloadData;
@property(nonatomic, readonly) NSInteger numberOfSections;
- (NSInteger)numberOfRowsInSection:(NSInteger)section;
- (CGRect)rectForRowAtIndexPath:(NSIndexPath *)indexPath;
- (CGRect)rectForSection:(NSInteger)section;
- (CGRect)rectForHeaderInSection:(NSInteger)section;
- (CGRect)rectForFooterInSection:(NSInteger)section;
- (nullable NSArray<NSIndexPath *> *)indexPathsForRowsInRect:(CGRect)rect;
- (nullable NSIndexPath *)indexPathForRowAtPoint:(CGPoint)point;
- (nullable NSIndexPath *)indexPathForCell:(UITableViewCell *)cell;
- (nullable __kindof UITableViewCell *)cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UITableViewHeaderFooterView *)headerViewForSection:(NSInteger)section;
- (nullable UITableViewHeaderFooterView *)footerViewForSection:(NSInteger)section;
- (void)scrollToNearestSelectedRowAtScrollPosition:(UITableViewScrollPosition)position animated:(BOOL)animated;
@property(nonatomic, readonly) NSArray<__kindof UITableViewCell *> *visibleCells;
@property(nullable, nonatomic, readonly) NSArray<NSIndexPath *> *indexPathsForVisibleRows;
- (void)scrollToRowAtIndexPath:(NSIndexPath *)indexPath atScrollPosition:(UITableViewScrollPosition)position animated:(BOOL)animated;
@property(nullable, nonatomic, readonly) NSIndexPath *indexPathForSelectedRow;
@property(nullable, nonatomic, readonly) NSArray<NSIndexPath *> *indexPathsForSelectedRows;
- (void)selectRowAtIndexPath:(nullable NSIndexPath *)indexPath animated:(BOOL)animated scrollPosition:(UITableViewScrollPosition)position;
- (void)deselectRowAtIndexPath:(NSIndexPath *)indexPath animated:(BOOL)animated;
- (void)beginUpdates;
- (void)endUpdates;
- (void)performBatchUpdates:(void (NS_NOESCAPE ^_Nullable)(void))updates completion:(void (^_Nullable)(BOOL finished))completion;
- (void)insertSections:(NSIndexSet *)sections withRowAnimation:(UITableViewRowAnimation)animation;
- (void)deleteSections:(NSIndexSet *)sections withRowAnimation:(UITableViewRowAnimation)animation;
- (void)reloadSections:(NSIndexSet *)sections withRowAnimation:(UITableViewRowAnimation)animation;
- (void)moveSection:(NSInteger)section toSection:(NSInteger)newSection;
/// Fills rows again in place, keeping their cells.
- (void)reconfigureRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)insertRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation;
- (void)deleteRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation;
- (void)reloadRowsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation;
- (void)moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to;
@end

@interface UITableViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
- (instancetype)initWithStyle:(UITableViewStyle)style;
@property(null_resettable, nonatomic, strong) UITableView *tableView;
@property(nonatomic) BOOL clearsSelectionOnViewWillAppear;
@end
NS_ASSUME_NONNULL_END
