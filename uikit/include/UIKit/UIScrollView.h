#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIGestureRecognizer.h>
#import <UIKit/NSLayoutConstraint.h>
NS_ASSUME_NONNULL_BEGIN
typedef CGFloat UIScrollViewDecelerationRate NS_TYPED_ENUM;
UIKIT_EXTERN const UIScrollViewDecelerationRate UIScrollViewDecelerationRateNormal, UIScrollViewDecelerationRateFast;
typedef NS_ENUM(NSInteger, UIScrollViewContentInsetAdjustmentBehavior) {
  UIScrollViewContentInsetAdjustmentAutomatic, UIScrollViewContentInsetAdjustmentScrollableAxes,
  UIScrollViewContentInsetAdjustmentNever, UIScrollViewContentInsetAdjustmentAlways,
};
typedef NS_ENUM(NSInteger, UIScrollViewIndicatorStyle) { UIScrollViewIndicatorStyleDefault, UIScrollViewIndicatorStyleBlack, UIScrollViewIndicatorStyleWhite };
typedef NS_ENUM(NSInteger, UIScrollViewIndexDisplayMode) { UIScrollViewIndexDisplayModeAutomatic, UIScrollViewIndexDisplayModeAlwaysHidden };
typedef NS_ENUM(NSInteger, UIScrollViewKeyboardDismissMode) {
  UIScrollViewKeyboardDismissModeNone, UIScrollViewKeyboardDismissModeOnDrag, UIScrollViewKeyboardDismissModeInteractive,
  UIScrollViewKeyboardDismissModeOnDragWithAccessory, UIScrollViewKeyboardDismissModeInteractiveWithAccessory,
};
@class UIScrollView;
@interface UIScrollEdgeEffectStyle : NSObject
@property(class, nonatomic, readonly) UIScrollEdgeEffectStyle *automaticStyle, *softStyle, *hardStyle;
@end
@interface UIScrollEdgeEffect : NSObject
@property(null_resettable, nonatomic, copy) UIScrollEdgeEffectStyle *style;
@property(nonatomic, getter=isHidden) BOOL hidden;
@end
@protocol UIScrollViewDelegate <NSObject>
@optional
- (void)scrollViewDidScroll:(UIScrollView *)scrollView;
- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView;
- (void)scrollViewWillEndDragging:(UIScrollView *)scrollView withVelocity:(CGPoint)velocity targetContentOffset:(inout CGPoint *)targetContentOffset;
- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate;
- (void)scrollViewWillBeginDecelerating:(UIScrollView *)scrollView;
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView;
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView;
- (nullable UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView;
- (void)scrollViewDidZoom:(UIScrollView *)scrollView;
- (void)scrollViewWillBeginZooming:(UIScrollView *)scrollView withView:(nullable UIView *)view;
- (void)scrollViewDidEndZooming:(UIScrollView *)scrollView withView:(nullable UIView *)view atScale:(CGFloat)scale;
- (BOOL)scrollViewShouldScrollToTop:(UIScrollView *)scrollView NS_SWIFT_NAME(scrollViewShouldScrollToTop(_:));
- (void)scrollViewDidScrollToTop:(UIScrollView *)scrollView NS_SWIFT_NAME(scrollViewDidScrollToTop(_:));
- (void)scrollViewDidChangeAdjustedContentInset:(UIScrollView *)scrollView;
@end
/// For VoiceOver, so never asked.
@protocol UIScrollViewAccessibilityDelegate <UIScrollViewDelegate>
@optional
- (nullable NSString *)accessibilityScrollStatusForScrollView:(UIScrollView *)scrollView;
- (nullable NSAttributedString *)accessibilityAttributedScrollStatusForScrollView:(UIScrollView *)scrollView;
@end
@interface UIScrollView : UIView
@property(nonatomic) CGPoint contentOffset;
@property(nonatomic) CGSize contentSize;
/// As large as the view, whatever its insets.
@property(nonatomic, readonly) CGSize visibleSize;
@property(nonatomic) UIEdgeInsets contentInset;
@property(nonatomic, readonly) UIEdgeInsets adjustedContentInset;
@property(nonatomic) UIScrollViewContentInsetAdjustmentBehavior contentInsetAdjustmentBehavior;
@property(nullable, nonatomic, weak) id<UIScrollViewDelegate> delegate;
@property(nonatomic, getter=isScrollEnabled) BOOL scrollEnabled;
@property(nonatomic, getter=isPagingEnabled) BOOL pagingEnabled;
@property(nonatomic, getter=isDirectionalLockEnabled) BOOL directionalLockEnabled;
@property(nonatomic) BOOL bounces, alwaysBounceVertical, alwaysBounceHorizontal;
/// YES at first. `bounces` turns both directions off.
@property(nonatomic) BOOL bouncesVertically, bouncesHorizontally;
/// Kept for the app: at its end, a scroll view here never hands the finger to the one around it.
@property(nonatomic) BOOL transfersVerticalScrollingToParent, transfersHorizontalScrollingToParent;
/// During setContentOffset:animated: and setZoomScale:animated:.
@property(nonatomic, readonly, getter=isScrollAnimating) BOOL scrollAnimating;
@property(nonatomic, readonly, getter=isZoomAnimating) BOOL zoomAnimating;
/// Ends momentum and animations where the content is now.
- (void)stopScrollingAndZooming;
- (void)withScrollIndicatorsShownForContentOffsetChanges:(void (^)(void))changes NS_SWIFT_NAME(withScrollIndicatorsShown(forContentOffsetChanges:));
@property(nonatomic) BOOL showsVerticalScrollIndicator, showsHorizontalScrollIndicator;
@property(nonatomic) UIScrollViewDecelerationRate decelerationRate;
@property(nonatomic, readonly, getter=isTracking) BOOL tracking;
@property(nonatomic, readonly, getter=isDragging) BOOL dragging;
@property(nonatomic, readonly, getter=isDecelerating) BOOL decelerating;
@property(nonatomic, readonly) UIPanGestureRecognizer *panGestureRecognizer;
@property(nonatomic, readonly, strong) UILayoutGuide *contentLayoutGuide, *frameLayoutGuide;
/// Kept, but not followed: there is no status bar to tap, and views hear of touches at once.
/// For Apple TV. Kept, without an effect here.
@property(nonatomic) UIScrollViewIndexDisplayMode indexDisplayMode;
@property(nonatomic) BOOL scrollsToTop, delaysContentTouches, canCancelContentTouches;
- (BOOL)touchesShouldBegin:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event inContentView:(UIView *)view NS_SWIFT_NAME(touchesShouldBegin(_:with:in:));
- (BOOL)touchesShouldCancelInContentView:(UIView *)view NS_SWIFT_NAME(touchesShouldCancel(in:));
- (void)setContentOffset:(CGPoint)offset animated:(BOOL)animated;
- (void)scrollRectToVisible:(CGRect)rect animated:(BOOL)animated;
/// The delegate's viewForZoomingInScrollView: is scaled by a transform, and contentSize follows it.
@property(nonatomic) CGFloat minimumZoomScale, maximumZoomScale, zoomScale;
@property(nonatomic) BOOL bouncesZoom;
@property(nonatomic, readonly, getter=isZooming) BOOL zooming;
@property(nonatomic, readonly, getter=isZoomBouncing) BOOL zoomBouncing;
@property(nullable, nonatomic, readonly) UIPinchGestureRecognizer *pinchGestureRecognizer;
- (void)setZoomScale:(CGFloat)scale animated:(BOOL)animated;
- (void)zoomToRect:(CGRect)rect animated:(BOOL)animated;
@property(nonatomic) UIScrollViewIndicatorStyle indicatorStyle;
/// Added to the adjusted content inset.
@property(nonatomic) UIEdgeInsets scrollIndicatorInsets, verticalScrollIndicatorInsets, horizontalScrollIndicatorInsets;
@property(nonatomic) BOOL automaticallyAdjustsScrollIndicatorInsets;
- (void)flashScrollIndicators;
- (void)adjustedContentInsetDidChange;
/// The interactive modes close the keyboard as soon as a drag begins, like onDrag.
@property(nonatomic) UIScrollViewKeyboardDismissMode keyboardDismissMode;
/// Kept for the app; arrow keys don't scroll.
@property(nonatomic) BOOL allowsKeyboardScrolling;
/// Kept for the app; content fades at the bars by itself, or not at all.
@property(nonatomic, readonly) UIScrollEdgeEffect *topEdgeEffect, *leftEdgeEffect, *bottomEdgeEffect, *rightEdgeEffect;
@end
NS_ASSUME_NONNULL_END
