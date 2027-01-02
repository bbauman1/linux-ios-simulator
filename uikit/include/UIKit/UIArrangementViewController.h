#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIPointerInteraction.h>
NS_ASSUME_NONNULL_BEGIN
// Two pages that share a container by its shape, new in iOS 27.1. No device here folds, so the forms for a folded screen never show.
// Swift has structs of the same names, in uikit-bridge/Sources/UIKit/Arrangement.swift.
typedef NS_ENUM(NSInteger, UIArrangementViewControllerViewPlacement) {
  UIArrangementViewControllerViewPlacementNone, UIArrangementViewControllerViewPlacementPrimary, UIArrangementViewControllerViewPlacementSecondary
} NS_SWIFT_NAME(_UIArrangementPlacement);

NS_SWIFT_NAME(_UIArrangement)
@interface UIArrangement : NSObject <NSCopying>
@end

/// A length in points, a share of the container from 0 to 1, or the size that the page asks for.
NS_SWIFT_NAME(_UISplitDimension)
@interface UISplitArrangementDimension : NSObject <NSCopying>
+ (instancetype)automaticDimension;
+ (instancetype)intrinsicDimension;
+ (instancetype)absoluteDimension:(CGFloat)absoluteValue NS_SWIFT_NAME(absolute(_:));
+ (instancetype)fractionalDimension:(CGFloat)fraction NS_SWIFT_NAME(fractional(_:));
@end
NS_SWIFT_NAME(_UISplitDimensionRange)
@interface UISplitArrangementDimensionRange : NSObject <NSCopying>
- (instancetype)init;
@property(nonatomic, copy) UISplitArrangementDimension *minimum, *preferred, *maximum;
@end
NS_SWIFT_NAME(_UISplitViewProperties)
@interface UISplitArrangementViewProperties : NSObject <NSCopying>
- (instancetype)init;
@property(nonatomic, copy) UISplitArrangementDimensionRange *width, *height;
/// The page with the higher one gets its wish where both can't.
@property(nonatomic) CGFloat layoutPriority;
@end
/// Beside each other where there is more width than height, and one above the other elsewhere.
NS_SWIFT_NAME(_UISplitArrangement)
@interface UISplitArrangement : UIArrangement
+ (instancetype)splitArrangement;
/// Along the other axis only the primary page shows.
@property(nonatomic) UIAxis axes;
@property(nonatomic, copy, readonly) UISplitArrangementViewProperties *defaultViewProperties;
- (void)setViewProperties:(UISplitArrangementViewProperties *)viewProperties forPlacement:(UIArrangementViewControllerViewPlacement)placement NS_SWIFT_NAME(setViewProperties(_:for:));
@end
NS_SWIFT_NAME(_UIOverlayViewProperties)
@interface UIOverlayArrangementViewProperties : NSObject <NSCopying>
- (instancetype)init;
/// For a folded screen. Kept.
@property(nonatomic) NSDirectionalRectEdge edge;
@end
/// The primary page on top of the secondary one.
NS_SWIFT_NAME(_UIOverlayArrangement)
@interface UIOverlayArrangement : UIArrangement
+ (instancetype)overlayArrangement;
@property(nonatomic) UIAxis axes;
@property(nonatomic, copy, readonly) UIOverlayArrangementViewProperties *defaultViewProperties;
- (void)setViewProperties:(UIOverlayArrangementViewProperties *)viewProperties forPlacement:(UIArrangementViewControllerViewPlacement)placement NS_SWIFT_NAME(setViewProperties(_:for:));
@end

NS_SWIFT_NAME(_UIArrangementViewState)
@interface UIArrangementViewState : NSObject <NSCopying>
@property(nonatomic, readonly, getter=isHidden) BOOL hidden;
@property(nonatomic, readonly) UIAxis splitAxis;
@property(nonatomic, readonly) NSInteger zIndex;
@end

/// Starts as a split.
@interface UIArrangementViewController : UIViewController
- (void)updateArrangement:(UIArrangement *)arrangement NS_SWIFT_NAME(_update(_:));
- (void)updateArrangement:(UIArrangement *)arrangement animated:(BOOL)animated NS_SWIFT_NAME(_update(_:animated:));
- (void)setViewController:(nullable UIViewController *)viewController forPlacement:(UIArrangementViewControllerViewPlacement)placement NS_SWIFT_NAME(_set(_:for:));
- (void)setViewController:(nullable UIViewController *)viewController forPlacement:(UIArrangementViewControllerViewPlacement)placement animated:(BOOL)animated NS_SWIFT_NAME(_set(_:for:animated:));
- (nullable UIViewController *)viewControllerForPlacement:(UIArrangementViewControllerViewPlacement)placement NS_SWIFT_NAME(_page(for:));
- (UIArrangementViewControllerViewPlacement)placementForViewController:(UIViewController *)viewController NS_SWIFT_NAME(_placement(for:));
- (nullable UIArrangementViewState *)stateForPlacement:(UIArrangementViewControllerViewPlacement)placement NS_SWIFT_NAME(_state(for:));
@end
NS_ASSUME_NONNULL_END
