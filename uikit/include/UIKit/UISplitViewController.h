#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UISplitViewControllerStyle) { UISplitViewControllerStyleUnspecified, UISplitViewControllerStyleDoubleColumn, UISplitViewControllerStyleTripleColumn };
typedef NS_ENUM(NSInteger, UISplitViewControllerColumn) { UISplitViewControllerColumnPrimary, UISplitViewControllerColumnSupplementary, UISplitViewControllerColumnSecondary, UISplitViewControllerColumnCompact, UISplitViewControllerColumnInspector };
typedef NS_ENUM(NSInteger, UISplitViewControllerDisplayMode) {
  UISplitViewControllerDisplayModeAutomatic, UISplitViewControllerDisplayModeSecondaryOnly, UISplitViewControllerDisplayModeOneBesideSecondary,
  UISplitViewControllerDisplayModeOneOverSecondary, UISplitViewControllerDisplayModeTwoBesideSecondary, UISplitViewControllerDisplayModeTwoOverSecondary,
  UISplitViewControllerDisplayModeTwoDisplaceSecondary,
  UISplitViewControllerDisplayModePrimaryHidden = 1, UISplitViewControllerDisplayModeAllVisible = 2, UISplitViewControllerDisplayModePrimaryOverlay = 3,  // before iOS 14
};
typedef NS_ENUM(NSInteger, UISplitViewControllerSplitBehavior) {
  UISplitViewControllerSplitBehaviorAutomatic, UISplitViewControllerSplitBehaviorTile, UISplitViewControllerSplitBehaviorOverlay, UISplitViewControllerSplitBehaviorDisplace,
};
typedef NS_ENUM(NSInteger, UISplitViewControllerPrimaryEdge) { UISplitViewControllerPrimaryEdgeLeading, UISplitViewControllerPrimaryEdgeTrailing };
typedef NS_ENUM(NSInteger, UISplitViewControllerBackgroundStyle) { UISplitViewControllerBackgroundStyleNone, UISplitViewControllerBackgroundStyleSidebar };
typedef NS_ENUM(NSInteger, UISplitViewControllerDisplayModeButtonVisibility) {
  UISplitViewControllerDisplayModeButtonVisibilityAutomatic, UISplitViewControllerDisplayModeButtonVisibilityNever, UISplitViewControllerDisplayModeButtonVisibilityAlways,
};
typedef NS_ENUM(NSInteger, UISplitViewControllerLayoutEnvironment) {
  UISplitViewControllerLayoutEnvironmentNone, UISplitViewControllerLayoutEnvironmentExpanded, UISplitViewControllerLayoutEnvironmentCollapsed,
};
UIKIT_EXTERN const CGFloat UISplitViewControllerAutomaticDimension;
@class UISplitViewController;
@protocol UISplitViewControllerDelegate <NSObject>
@optional
- (UISplitViewControllerColumn)splitViewController:(UISplitViewController *)svc topColumnForCollapsingToProposedTopColumn:(UISplitViewControllerColumn)proposedTopColumn;
- (void)splitViewControllerDidCollapse:(UISplitViewController *)svc;
- (void)splitViewControllerDidExpand:(UISplitViewController *)svc;
- (void)splitViewController:(UISplitViewController *)svc willChangeToDisplayMode:(UISplitViewControllerDisplayMode)displayMode;
/// Only asked and told in a wide window, and for the column on the right also in a narrow one.
- (UISplitViewControllerDisplayMode)splitViewController:(UISplitViewController *)svc displayModeForExpandingToProposedDisplayMode:(UISplitViewControllerDisplayMode)proposedDisplayMode;
- (void)splitViewController:(UISplitViewController *)svc willShowColumn:(UISplitViewControllerColumn)column;
- (void)splitViewController:(UISplitViewController *)svc didShowColumn:(UISplitViewControllerColumn)column;
- (void)splitViewController:(UISplitViewController *)svc willHideColumn:(UISplitViewControllerColumn)column;
- (void)splitViewController:(UISplitViewController *)svc didHideColumn:(UISplitViewControllerColumn)column;
- (BOOL)splitViewController:(UISplitViewController *)splitViewController collapseSecondaryViewController:(UIViewController *)secondaryViewController ontoPrimaryViewController:(UIViewController *)primaryViewController;
- (BOOL)splitViewController:(UISplitViewController *)splitViewController showViewController:(UIViewController *)vc sender:(nullable id)sender;
- (BOOL)splitViewController:(UISplitViewController *)splitViewController showDetailViewController:(UIViewController *)vc sender:(nullable id)sender;
@end
/// In a narrow window, such as an iPhone's, the columns are the pages of one navigation controller, and widths, display modes
/// and behaviors have no effect. In a wide one they are beside each other or over the last one.
@interface UISplitViewController : UIViewController
- (instancetype)initWithStyle:(UISplitViewControllerStyle)style;
@property(nonatomic, readonly) UISplitViewControllerStyle style;
@property(nullable, nonatomic, weak) id<UISplitViewControllerDelegate> delegate;
@property(nonatomic, copy) NSArray<__kindof UIViewController *> *viewControllers;
@property(nonatomic, readonly, getter=isCollapsed) BOOL collapsed;
@property(nonatomic) UISplitViewControllerDisplayMode preferredDisplayMode;
@property(nonatomic, readonly) UISplitViewControllerDisplayMode displayMode;
/// Shows and hides the first columns. Shows nothing and does nothing on an iPhone, where the columns are pages.
@property(nonatomic, readonly) UIBarButtonItem *displayModeButtonItem;
@property(nonatomic) UISplitViewControllerSplitBehavior preferredSplitBehavior;
@property(nonatomic, readonly) UISplitViewControllerSplitBehavior splitBehavior;
@property(nonatomic) UISplitViewControllerPrimaryEdge primaryEdge;
@property(nonatomic) UISplitViewControllerBackgroundStyle primaryBackgroundStyle;
@property(nonatomic) UISplitViewControllerDisplayModeButtonVisibility displayModeButtonVisibility;
@property(nonatomic) BOOL presentsWithGesture, showsSecondaryOnlyButton;
@property(nonatomic) CGFloat preferredPrimaryColumnWidthFraction, preferredPrimaryColumnWidth, minimumPrimaryColumnWidth, maximumPrimaryColumnWidth;
/// Kept: the last column always gets the room that is left.
@property(nonatomic) CGFloat preferredSecondaryColumnWidth, preferredSecondaryColumnWidthFraction, minimumSecondaryColumnWidth;
@property(nonatomic) CGFloat preferredSupplementaryColumnWidthFraction, preferredSupplementaryColumnWidth, minimumSupplementaryColumnWidth, maximumSupplementaryColumnWidth;
/// The column on the right, from iOS 26 on. In a narrow window it is a sheet.
@property(nonatomic) CGFloat preferredInspectorColumnWidthFraction, preferredInspectorColumnWidth, minimumInspectorColumnWidth, maximumInspectorColumnWidth;
/// What the columns got. A column that is hidden has the width that it would have, and without columns it is 0.
@property(nonatomic, readonly) CGFloat primaryColumnWidth, supplementaryColumnWidth;
- (void)setViewController:(nullable UIViewController *)vc forColumn:(UISplitViewControllerColumn)column;
- (nullable __kindof UIViewController *)viewControllerForColumn:(UISplitViewControllerColumn)column;
- (void)showColumn:(UISplitViewControllerColumn)column;
- (void)hideColumn:(UISplitViewControllerColumn)column;
- (BOOL)isShowingColumn:(UISplitViewControllerColumn)column NS_SWIFT_NAME(isShowing(_:));
@end
@interface UIViewController (UISplitViewController)
@property(nullable, nonatomic, readonly) UISplitViewController *splitViewController;
@end
NS_ASSUME_NONNULL_END
