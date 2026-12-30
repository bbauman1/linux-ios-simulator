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
/// The row of dots under pages. The dots are all the same size however many there are.
@interface UIPageControl : UIControl
@property(nonatomic) NSInteger numberOfPages, currentPage;
@property(nonatomic) BOOL hidesForSinglePage;
@property(nullable, nonatomic, strong) UIColor *pageIndicatorTintColor, *currentPageIndicatorTintColor;
@property(nullable, nonatomic, strong) UIPageControlProgress *progress;
- (CGSize)sizeForNumberOfPages:(NSInteger)pageCount;
@end
NS_ASSUME_NONNULL_END
