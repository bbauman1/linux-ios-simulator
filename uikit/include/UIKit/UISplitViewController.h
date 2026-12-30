#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UISplitViewControllerStyle) { UISplitViewControllerStyleUnspecified, UISplitViewControllerStyleDoubleColumn, UISplitViewControllerStyleTripleColumn };
typedef NS_ENUM(NSInteger, UISplitViewControllerColumn) { UISplitViewControllerColumnPrimary, UISplitViewControllerColumnSupplementary, UISplitViewControllerColumnSecondary, UISplitViewControllerColumnCompact, UISplitViewControllerColumnInspector };
typedef NS_ENUM(NSInteger, UISplitViewControllerBackgroundStyle) { UISplitViewControllerBackgroundStyleNone, UISplitViewControllerBackgroundStyleSidebar };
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
- (BOOL)splitViewController:(UISplitViewController *)splitViewController collapseSecondaryViewController:(UIViewController *)secondaryViewController ontoPrimaryViewController:(UIViewController *)primaryViewController;
- (BOOL)splitViewController:(UISplitViewController *)splitViewController showViewController:(UIViewController *)vc sender:(nullable id)sender;
- (BOOL)splitViewController:(UISplitViewController *)splitViewController showDetailViewController:(UIViewController *)vc sender:(nullable id)sender;
@end
/// Always collapsed, as on an iPhone: the columns are the pages of one navigation controller. Widths, display modes and
/// behaviors are kept, but have no effect.
@interface UISplitViewController : UIViewController
- (instancetype)initWithStyle:(UISplitViewControllerStyle)style;
@property(nonatomic, readonly) UISplitViewControllerStyle style;
@property(nonatomic) UISplitViewControllerBackgroundStyle primaryBackgroundStyle;
@property(nullable, nonatomic, weak) id<UISplitViewControllerDelegate> delegate;
@property(nonatomic, copy) NSArray<__kindof UIViewController *> *viewControllers;
@property(nonatomic, readonly, getter=isCollapsed) BOOL collapsed;
@property(nonatomic) UISplitViewControllerDisplayMode preferredDisplayMode;
@property(nonatomic, readonly) UISplitViewControllerDisplayMode displayMode;
/// Shows nothing and does nothing on an iPhone, where the columns are pages.
@property(nonatomic, readonly) UIBarButtonItem *displayModeButtonItem;
@property(nonatomic) UISplitViewControllerSplitBehavior preferredSplitBehavior;
@property(nonatomic, readonly) UISplitViewControllerSplitBehavior splitBehavior;
@property(nonatomic) UISplitViewControllerPrimaryEdge primaryEdge;
@property(nonatomic) UISplitViewControllerBackgroundStyle primaryBackgroundStyle;
@property(nonatomic) UISplitViewControllerDisplayModeButtonVisibility displayModeButtonVisibility;
@property(nonatomic) BOOL presentsWithGesture, showsSecondaryOnlyButton;
@property(nonatomic) CGFloat preferredPrimaryColumnWidthFraction, preferredPrimaryColumnWidth, minimumPrimaryColumnWidth, maximumPrimaryColumnWidth;
@property(nonatomic) CGFloat preferredSupplementaryColumnWidth, minimumSupplementaryColumnWidth, maximumSupplementaryColumnWidth;
- (void)setViewController:(nullable UIViewController *)vc forColumn:(UISplitViewControllerColumn)column;
- (nullable __kindof UIViewController *)viewControllerForColumn:(UISplitViewControllerColumn)column;
- (void)showColumn:(UISplitViewControllerColumn)column;
- (void)hideColumn:(UISplitViewControllerColumn)column;
@end
@interface UIViewController (UISplitViewController)
@property(nullable, nonatomic, readonly) UISplitViewController *splitViewController;
@end
NS_ASSUME_NONNULL_END
