#pragma once
#import <UIKit/UIControl.h>
NS_ASSUME_NONNULL_BEGIN
/// Fills the current dot, which grows into a bar, as a page's time runs.
@class UIPageControlProgress;
@protocol UIPageControlProgressDelegate <NSObject>
@optional
- (float)pageControlProgress:(UIPageControlProgress *)progress initialProgressForPage:(NSInteger)page;
- (void)pageControlProgressVisibilityDidChange:(UIPageControlProgress *)progress;
@end
@interface UIPageControlProgress : NSObject
@property(nullable, nonatomic, weak) id<UIPageControlProgressDelegate> delegate;
@property(nonatomic) float currentProgress;
@property(nonatomic, readonly, getter=isProgressVisible) BOOL progressVisible;
@end
@class UIPageControlTimerProgress;
@protocol UIPageControlTimerProgressDelegate <UIPageControlProgressDelegate>
@optional
- (void)pageControlTimerProgressDidChange:(UIPageControlTimerProgress *)progress;
- (BOOL)pageControlTimerProgress:(UIPageControlTimerProgress *)progress shouldAdvanceToPage:(NSInteger)page;
@end
/// Moves on to the next page by itself.
@interface UIPageControlTimerProgress : UIPageControlProgress
- (instancetype)initWithPreferredDuration:(NSTimeInterval)preferredDuration;
@property(nullable, nonatomic, weak) id<UIPageControlTimerProgressDelegate> delegate;
@property(nonatomic) BOOL resetsToInitialPageAfterEnd;
@property(nonatomic, readonly, getter=isRunning) BOOL running;
@property(nonatomic) NSTimeInterval preferredDuration;
- (void)setDuration:(NSTimeInterval)duration forPage:(NSInteger)page;
- (NSTimeInterval)durationForPage:(NSInteger)page;
- (void)resumeTimer;
- (void)pauseTimer;
@end
typedef NS_ENUM(NSInteger, UIPageControlBackgroundStyle) { UIPageControlBackgroundStyleAutomatic, UIPageControlBackgroundStyleProminent, UIPageControlBackgroundStyleMinimal } NS_SWIFT_NAME(UIPageControl.BackgroundStyle);
typedef NS_ENUM(NSInteger, UIPageControlInteractionState) { UIPageControlInteractionStateNone, UIPageControlInteractionStateDiscrete, UIPageControlInteractionStateContinuous } NS_SWIFT_NAME(UIPageControl.InteractionState);
typedef NS_ENUM(NSInteger, UIPageControlDirection) {
  UIPageControlDirectionNatural, UIPageControlDirectionLeftToRight, UIPageControlDirectionRightToLeft, UIPageControlDirectionTopToBottom, UIPageControlDirectionBottomToTop
} NS_SWIFT_NAME(UIPageControl.Direction);
/// The row of dots under pages. The dots are all the same size however many there are.
@interface UIPageControl : UIControl
@property(nonatomic) NSInteger numberOfPages, currentPage;
@property(nonatomic) BOOL hidesForSinglePage;
@property(nullable, nonatomic, strong) UIColor *pageIndicatorTintColor, *currentPageIndicatorTintColor;
@property(nullable, nonatomic, strong) UIPageControlProgress *progress;
@property(nonatomic) UIPageControlBackgroundStyle backgroundStyle;
@property(nonatomic) UIPageControlDirection direction;
/// How the finger last changed the page.
@property(nonatomic, readonly) UIPageControlInteractionState interactionState;
/// Whether sliding a finger along the dots runs through the pages. YES at first.
@property(nonatomic) BOOL allowsContinuousInteraction;
/// Whether the dots wait for updateCurrentPageDisplay after a tap.
@property(nonatomic) BOOL defersCurrentPageDisplay;
- (void)updateCurrentPageDisplay;
@property(nullable, nonatomic, strong) UIImage *preferredIndicatorImage, *preferredCurrentPageIndicatorImage;
- (nullable UIImage *)indicatorImageForPage:(NSInteger)page;
- (void)setIndicatorImage:(nullable UIImage *)image forPage:(NSInteger)page;
- (nullable UIImage *)currentPageIndicatorImageForPage:(NSInteger)page;
- (void)setCurrentPageIndicatorImage:(nullable UIImage *)image forPage:(NSInteger)page;
- (CGSize)sizeForNumberOfPages:(NSInteger)pageCount NS_SWIFT_NAME(size(forNumberOfPages:));
@end
NS_ASSUME_NONNULL_END
