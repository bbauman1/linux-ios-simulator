#pragma once
#import <UIKit/UIFocusEnvironment.h>
#import <UIKit/UIResponder.h>
#import <UIKit/UIGeometry.h>
#import <UIKit/UITraitCollection.h>
NS_ASSUME_NONNULL_BEGIN
@class UIColor, UIWindow, UIViewController, UIGestureRecognizer, UIView;
/// Behaviour that a view takes on, such as a menu that opens when it is held.
@protocol UIInteraction <NSObject>
@property(nonatomic, readonly, weak, nullable) UIView *view;
- (void)willMoveToView:(nullable UIView *)view;
- (void)didMoveToView:(nullable UIView *)view;
@end
typedef NS_ENUM(NSInteger, UIViewContentMode) {
  UIViewContentModeScaleToFill, UIViewContentModeScaleAspectFit, UIViewContentModeScaleAspectFill, UIViewContentModeRedraw,
  UIViewContentModeCenter, UIViewContentModeTop, UIViewContentModeBottom, UIViewContentModeLeft, UIViewContentModeRight,
  UIViewContentModeTopLeft, UIViewContentModeTopRight, UIViewContentModeBottomLeft, UIViewContentModeBottomRight,
};
typedef NS_OPTIONS(NSUInteger, UIViewAutoresizing) {
  UIViewAutoresizingNone = 0,
  UIViewAutoresizingFlexibleLeftMargin = 1 << 0, UIViewAutoresizingFlexibleWidth = 1 << 1,
  UIViewAutoresizingFlexibleRightMargin = 1 << 2, UIViewAutoresizingFlexibleTopMargin = 1 << 3,
  UIViewAutoresizingFlexibleHeight = 1 << 4, UIViewAutoresizingFlexibleBottomMargin = 1 << 5,
};
typedef NS_ENUM(NSInteger, UIViewAnimationCurve) {
  UIViewAnimationCurveEaseInOut, UIViewAnimationCurveEaseIn, UIViewAnimationCurveEaseOut, UIViewAnimationCurveLinear,
};
typedef NS_ENUM(NSInteger, UIViewAnimationTransition) {
  UIViewAnimationTransitionNone, UIViewAnimationTransitionFlipFromLeft, UIViewAnimationTransitionFlipFromRight, UIViewAnimationTransitionCurlUp, UIViewAnimationTransitionCurlDown,
};
typedef NS_OPTIONS(NSUInteger, UIViewAnimationOptions) {
  UIViewAnimationOptionLayoutSubviews = 1 << 0, UIViewAnimationOptionAllowUserInteraction = 1 << 1,
  UIViewAnimationOptionBeginFromCurrentState = 1 << 2, UIViewAnimationOptionRepeat = 1 << 3,
  UIViewAnimationOptionAutoreverse = 1 << 4,
  UIViewAnimationOptionCurveEaseInOut = 0 << 16, UIViewAnimationOptionCurveEaseIn = 1 << 16,
  UIViewAnimationOptionCurveEaseOut = 2 << 16, UIViewAnimationOptionCurveLinear = 3 << 16,
  UIViewAnimationOptionOverrideInheritedDuration = 1 << 5, UIViewAnimationOptionOverrideInheritedCurve = 1 << 6,
  UIViewAnimationOptionAllowAnimatedContent = 1 << 7, UIViewAnimationOptionShowHideTransitionViews = 1 << 8,
  UIViewAnimationOptionOverrideInheritedOptions = 1 << 9,
  UIViewAnimationOptionTransitionNone = 0 << 20, UIViewAnimationOptionTransitionFlipFromLeft = 1 << 20, UIViewAnimationOptionTransitionFlipFromRight = 2 << 20,
  UIViewAnimationOptionTransitionCurlUp = 3 << 20, UIViewAnimationOptionTransitionCurlDown = 4 << 20, UIViewAnimationOptionTransitionCrossDissolve = 5 << 20,
  UIViewAnimationOptionTransitionFlipFromTop = 6 << 20, UIViewAnimationOptionTransitionFlipFromBottom = 7 << 20,
  // How often the screen may be drawn. Here it is always as often as it can.
  UIViewAnimationOptionPreferredFramesPerSecondDefault = 0 << 24, UIViewAnimationOptionPreferredFramesPerSecond60 = 3 << 24, UIViewAnimationOptionPreferredFramesPerSecond30 = 7 << 24,
};
typedef NS_OPTIONS(NSUInteger, UIViewKeyframeAnimationOptions) {
  UIViewKeyframeAnimationOptionLayoutSubviews = 1 << 0, UIViewKeyframeAnimationOptionAllowUserInteraction = 1 << 1,
  UIViewKeyframeAnimationOptionBeginFromCurrentState = 1 << 2, UIViewKeyframeAnimationOptionRepeat = 1 << 3, UIViewKeyframeAnimationOptionAutoreverse = 1 << 4,
  UIViewKeyframeAnimationOptionOverrideInheritedDuration = 1 << 5, UIViewKeyframeAnimationOptionOverrideInheritedOptions = 1 << 9,
  UIViewKeyframeAnimationOptionCalculationModeLinear = 0 << 10, UIViewKeyframeAnimationOptionCalculationModeDiscrete = 1 << 10,
  UIViewKeyframeAnimationOptionCalculationModePaced = 2 << 10, UIViewKeyframeAnimationOptionCalculationModeCubic = 3 << 10,
  UIViewKeyframeAnimationOptionCalculationModeCubicPaced = 4 << 10,
};
UIKIT_EXTERN const CGFloat UIViewNoIntrinsicMetric;

typedef NS_ENUM(NSInteger, UIViewTintAdjustmentMode) { UIViewTintAdjustmentModeAutomatic, UIViewTintAdjustmentModeNormal, UIViewTintAdjustmentModeDimmed };
typedef NS_ENUM(NSInteger, UISemanticContentAttribute) {
  UISemanticContentAttributeUnspecified, UISemanticContentAttributePlayback, UISemanticContentAttributeSpatial,
  UISemanticContentAttributeForceLeftToRight, UISemanticContentAttributeForceRightToLeft,
};
/// What a popover can point at: views, bar button items and tabs.
@class UIView;
@protocol UIPopoverPresentationControllerSourceItem <NSObject>
#ifndef __swift__  // frame(in:) there
@optional
/// Null if it isn't on the screen.
- (CGRect)frameInView:(UIView *)referenceView;
#endif
@end
@interface UIView : UIResponder <UIPopoverPresentationControllerSourceItem, NSCoding, CALayerDelegate, UITraitEnvironment, UIFocusEnvironment>
/// Where it is on the screen, for Swift's frame(in:). Null if it isn't there.
- (CGRect)simPlaceIn:(UIView *)view NS_SWIFT_NAME(_place(in:));
@property(nonatomic) UIUserInterfaceStyle overrideUserInterfaceStyle;
@property(class, nonatomic, readonly) Class layerClass;
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
@property(nonatomic, readonly, strong) CALayer *layer;
@property(nonatomic) NSInteger tag;
@property(nonatomic, getter=isUserInteractionEnabled) BOOL userInteractionEnabled;

/// Kept for the app to read. Only views that arrange themselves follow it.
@property(nonatomic) UISemanticContentAttribute semanticContentAttribute;
@property(nonatomic, readonly) UIEdgeInsets safeAreaInsets;
- (void)safeAreaInsetsDidChange;
/// Called when layoutMargins is set, not when the safe area moves.
- (void)layoutMarginsDidChange;
- (CGSize)sizeThatFits:(CGSize)size;
- (void)sizeToFit;
@property(nonatomic, readonly) CGSize intrinsicContentSize;
- (void)invalidateIntrinsicContentSize;

- (void)addSubview:(UIView *)view;
- (void)insertSubview:(UIView *)view atIndex:(NSInteger)index;
- (void)insertSubview:(UIView *)view belowSubview:(UIView *)sibling;
- (void)insertSubview:(UIView *)view aboveSubview:(UIView *)sibling;
- (void)exchangeSubviewAtIndex:(NSInteger)i withSubviewAtIndex:(NSInteger)j;
- (void)bringSubviewToFront:(UIView *)view;
- (void)sendSubviewToBack:(UIView *)view;
- (void)removeFromSuperview;
- (BOOL)isDescendantOfView:(UIView *)view;
- (nullable __kindof UIView *)viewWithTag:(NSInteger)tag;
- (void)didAddSubview:(UIView *)subview;
- (void)willRemoveSubview:(UIView *)subview;
- (void)willMoveToSuperview:(nullable UIView *)newSuperview;
- (void)didMoveToSuperview;
- (void)willMoveToWindow:(nullable UIWindow *)newWindow;
- (void)didMoveToWindow;

/// Closes the keyboard if it belongs to this view or one inside it.
- (BOOL)endEditing:(BOOL)force;
- (void)addInteraction:(id<UIInteraction>)interaction;
- (void)removeInteraction:(id<UIInteraction>)interaction;
@property(nonatomic, copy) NSArray<id<UIInteraction>> *interactions;
- (nullable UIView *)hitTest:(CGPoint)point withEvent:(nullable UIEvent *)event;
- (BOOL)pointInside:(CGPoint)point withEvent:(nullable UIEvent *)event;
- (CGPoint)convertPoint:(CGPoint)point toView:(nullable UIView *)view;
- (CGPoint)convertPoint:(CGPoint)point fromView:(nullable UIView *)view;
- (CGRect)convertRect:(CGRect)rect toView:(nullable UIView *)view;
- (CGRect)convertRect:(CGRect)rect fromView:(nullable UIView *)view;

- (void)setNeedsLayout;
- (void)layoutIfNeeded;
- (void)layoutSubviews;
/// For subclasses, to set colors and texts. Runs before layout, once at first and then after `setNeedsUpdateProperties`.
/// It doesn't follow observed objects by itself yet.
- (void)updateProperties;
- (void)setNeedsUpdateProperties;
- (void)updatePropertiesIfNeeded;
/// Traits are always up to date, so this does nothing.
- (void)updateTraitsIfNeeded;
/// For views that lay themselves out with constraints. Nothing asks: constraints work without it.
@property(class, nonatomic, readonly) BOOL requiresConstraintBasedLayout;
/// The frame without `alignmentRectInsets`, and back. Layout itself goes by the insets.
- (CGRect)alignmentRectForFrame:(CGRect)frame;
- (CGRect)frameForAlignmentRect:(CGRect)alignmentRect;
/// The view inside this one whose text the baselines follow. This view itself unless a subclass says otherwise.
@property(nonatomic, readonly, strong) UIView *viewForFirstBaselineLayout NS_SWIFT_NAME(forFirstBaselineLayout);
/// Older; nothing asks for it.
- (UIView *)viewForBaselineLayout NS_SWIFT_NAME(forBaselineLayout());
@property(nonatomic, readonly, strong) UIView *viewForLastBaselineLayout NS_SWIFT_NAME(forLastBaselineLayout);
- (void)drawRect:(CGRect)rect;
- (void)setNeedsDisplay;
- (void)setNeedsDisplayInRect:(CGRect)rect;
- (void)tintColorDidChange;

@property(nullable, nonatomic, copy) NSArray<__kindof UIGestureRecognizer *> *gestureRecognizers;
- (void)addGestureRecognizer:(UIGestureRecognizer *)g;
- (void)removeGestureRecognizer:(UIGestureRecognizer *)g;
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g;

@property(class, nonatomic, readonly) BOOL areAnimationsEnabled;
/// How long the animation block that is running takes, or 0.
@property(class, nonatomic, readonly) NSTimeInterval inheritedAnimationDuration;
+ (void)setAnimationsEnabled:(BOOL)enabled;
/// Inside an animation block: plays these changes a number of times. The outer block completes after them.
+ (void)modifyAnimationsWithRepeatCount:(CGFloat)count autoreverses:(BOOL)autoreverses animations:(void (NS_NOESCAPE ^)(void))animations;
+ (void)performWithoutAnimation:(void (NS_NOESCAPE ^)(void))actions;
+ (void)animateWithDuration:(NSTimeInterval)duration animations:(void (^)(void))animations;
+ (void)animateWithDuration:(NSTimeInterval)duration animations:(void (^)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)animateWithDuration:(NSTimeInterval)duration delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)options animations:(void (^)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)animateWithDuration:(NSTimeInterval)duration delay:(NSTimeInterval)delay usingSpringWithDamping:(CGFloat)dampingRatio initialSpringVelocity:(CGFloat)velocity options:(UIViewAnimationOptions)options animations:(void (^)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
@end

// As Apple has it: a subclass that declares one of these again gets a property of its own, `_backgroundColor` and all, only because they are in categories.
@interface UIView (UIViewGeometry)
@property(nonatomic) CGRect frame;
@property(nonatomic) CGRect bounds;
@property(nonatomic) CGPoint center;
@property(nonatomic) CGAffineTransform transform;
@property(nonatomic) CATransform3D transform3D;
/// The point of the view that `center` places and transforms turn around, (0.5, 0.5) unless set.
@property(nonatomic) CGPoint anchorPoint;
@property(nonatomic) CGFloat contentScaleFactor;
@property(nonatomic, getter=isMultipleTouchEnabled) BOOL multipleTouchEnabled;
@property(nonatomic, getter=isExclusiveTouch) BOOL exclusiveTouch;
@property(nonatomic) BOOL autoresizesSubviews;
@property(nonatomic) UIViewAutoresizing autoresizingMask;
@end
@interface UIView (UIViewHierarchy)
@property(nonatomic, readonly, nullable) UIView *superview;
@property(nonatomic, readonly, copy) NSArray<__kindof UIView *> *subviews;
@property(nonatomic, readonly, nullable) UIWindow *window;
@property(nonatomic) UIEdgeInsets layoutMargins;
@property(nonatomic) NSDirectionalEdgeInsets directionalLayoutMargins;
/// Kept, but not followed yet: margins never include the parent's.
@property(nonatomic) BOOL preservesSuperviewLayoutMargins;
/// Kept, but not followed yet: margins always start inside the safe area.
@property(nonatomic) BOOL insetsLayoutMarginsFromSafeArea;
@end
@interface UIView (UIViewRendering)
/// Shows only where this view, placed in the same coordinates, isn't clear.
@property(nullable, nonatomic, strong) UIView *maskView NS_SWIFT_NAME(mask);
@property(nonatomic) BOOL clipsToBounds;
@property(nonatomic, copy, nullable) UIColor *backgroundColor;
@property(nonatomic) CGFloat alpha;
@property(nonatomic, getter=isOpaque) BOOL opaque;
/// Kept, but not followed: every drawing starts on a clear surface.
@property(nonatomic) BOOL clearsContextBeforeDrawing;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic) UIViewContentMode contentMode;
@property(null_resettable, nonatomic, strong) UIColor *tintColor;
@property(nonatomic) UIViewTintAdjustmentMode tintAdjustmentMode;
@end

/// The way before blocks. What changes between begin and commit animates with the settings made since begin.
@interface UIView (UIViewAnimation)
+ (void)beginAnimations:(nullable NSString *)animationID context:(nullable void *)context;
+ (void)commitAnimations;
/// Kept until the animation ends.
+ (void)setAnimationDelegate:(nullable id)delegate;
/// -animationWillStart:(NSString *)animationID context:(void *)context
+ (void)setAnimationWillStartSelector:(nullable SEL)selector;
/// -animationDidStop:(NSString *)animationID finished:(NSNumber *)finished context:(void *)context
+ (void)setAnimationDidStopSelector:(nullable SEL)selector;
+ (void)setAnimationDuration:(NSTimeInterval)duration;
+ (void)setAnimationDelay:(NSTimeInterval)delay;
+ (void)setAnimationStartDate:(NSDate *)startDate;
+ (void)setAnimationCurve:(UIViewAnimationCurve)curve;
+ (void)setAnimationRepeatCount:(float)repeatCount;
+ (void)setAnimationRepeatAutoreverses:(BOOL)repeatAutoreverses;
+ (void)setAnimationBeginsFromCurrentState:(BOOL)fromCurrentState;
/// Curls fade.
+ (void)setAnimationTransition:(UIViewAnimationTransition)transition forView:(UIView *)view cache:(BOOL)cache;
@end

@interface UIView (UIViewMoreAnimations)
+ (void)animateWithSpringDuration:(NSTimeInterval)duration bounce:(CGFloat)bounce initialSpringVelocity:(CGFloat)velocity delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)options animations:(void (NS_NOESCAPE ^)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)transitionWithView:(UIView *)view duration:(NSTimeInterval)duration options:(UIViewAnimationOptions)options animations:(void (^_Nullable)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)transitionFromView:(UIView *)fromView toView:(UIView *)toView duration:(NSTimeInterval)duration options:(UIViewAnimationOptions)options completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)animateKeyframesWithDuration:(NSTimeInterval)duration delay:(NSTimeInterval)delay options:(UIViewKeyframeAnimationOptions)options animations:(void (NS_NOESCAPE ^)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
+ (void)addKeyframeWithRelativeStartTime:(double)frameStartTime relativeDuration:(double)frameDuration animations:(void (NS_NOESCAPE ^)(void))animations;

- (nullable UIView *)snapshotViewAfterScreenUpdates:(BOOL)afterUpdates;
/// The insets are not applied when the snapshot is resized.
- (nullable UIView *)resizableSnapshotViewFromRect:(CGRect)rect afterScreenUpdates:(BOOL)afterUpdates withCapInsets:(UIEdgeInsets)capInsets;
- (BOOL)drawViewHierarchyInRect:(CGRect)rect afterScreenUpdates:(BOOL)afterUpdates;
@end

typedef NS_ENUM(NSInteger, UIAccessibilityExpandedStatus) { UIAccessibilityExpandedStatusUnsupported, UIAccessibilityExpandedStatusExpanded, UIAccessibilityExpandedStatusCollapsed };
typedef uint64_t UIAccessibilityTraits NS_TYPED_ENUM;
UIKIT_EXTERN const UIAccessibilityTraits UIAccessibilityTraitNone, UIAccessibilityTraitButton, UIAccessibilityTraitLink, UIAccessibilityTraitHeader,
    UIAccessibilityTraitSearchField, UIAccessibilityTraitImage, UIAccessibilityTraitSelected, UIAccessibilityTraitPlaysSound, UIAccessibilityTraitKeyboardKey,
    UIAccessibilityTraitStaticText, UIAccessibilityTraitSummaryElement, UIAccessibilityTraitNotEnabled, UIAccessibilityTraitUpdatesFrequently,
    UIAccessibilityTraitStartsMediaSession, UIAccessibilityTraitAdjustable, UIAccessibilityTraitAllowsDirectInteraction, UIAccessibilityTraitCausesPageTurn, UIAccessibilityTraitTabBar,
    UIAccessibilityTraitToggleButton, UIAccessibilityTraitSupportsZoom;
/// Only what a UI test looks for has one: views, bar items, actions, menu items and images. An app's page can have its own property of this name.
@protocol UIAccessibilityIdentification <NSObject>
@property(nullable, nonatomic, copy) NSString *accessibilityIdentifier;
@end
@interface NSObject (UIAccessibility)
@property(nonatomic) BOOL isAccessibilityElement;
@property(nullable, nonatomic, copy) NSString *accessibilityLabel;
@property(nullable, nonatomic, copy) NSString *accessibilityValue;
@property(nullable, nonatomic, copy) NSString *accessibilityHint;
@property(nonatomic) UIAccessibilityTraits accessibilityTraits;
@property(nonatomic) BOOL accessibilityViewIsModal;
/// Whether something that folds is open.
@property(nonatomic) UIAccessibilityExpandedStatus accessibilityExpandedStatus;
@end

UIKIT_EXTERN CGContextRef _Nullable UIGraphicsGetCurrentContext(void) __attribute__((cf_returns_not_retained));
UIKIT_EXTERN void UIGraphicsPushContext(CGContextRef context);
UIKIT_EXTERN void UIGraphicsPopContext(void);
/// Parts of a view that a fold or a camera takes; there are none here.
#ifndef __swift__  // Swift's are structs: ReservedRegions.swift
@interface UIViewReservedRegionKind : NSObject
@property(class, nonatomic, readonly) UIViewReservedRegionKind *occlusionRegionKind, *divisionRegionKind;
@end
typedef NS_OPTIONS(NSUInteger, UIViewReservedRegionQueryOptions) { UIViewReservedRegionQueryOptionsIncludeInactive = 1 << 0 };
@interface UIViewReservedRegion : NSObject
@property(nonatomic, readonly) UIViewReservedRegionKind *kind;
@property(nonatomic, readonly) CGRect frame;
@property(nonatomic, readonly) UIEdgeInsets margins;
@property(nonatomic, readonly, getter=isActive) BOOL active;
@end
@interface UIView (UIReservedRegions)
- (NSArray<UIViewReservedRegion *> *)reservedRegionsOfKind:(UIViewReservedRegionKind *)kind;
- (NSArray<UIViewReservedRegion *> *)reservedRegionsOfKind:(UIViewReservedRegionKind *)kind options:(UIViewReservedRegionQueryOptions)options;
@end
#endif
NS_ASSUME_NONNULL_END
