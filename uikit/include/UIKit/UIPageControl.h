#pragma once
#import <UIKit/UIControl.h>
NS_ASSUME_NONNULL_BEGIN
/// The row of dots under pages. The dots are all the same size however many there are.
@interface UIPageControl : UIControl
@property(nonatomic) NSInteger numberOfPages, currentPage;
@property(nonatomic) BOOL hidesForSinglePage;
@property(nullable, nonatomic, strong) UIColor *pageIndicatorTintColor, *currentPageIndicatorTintColor;
- (CGSize)sizeForNumberOfPages:(NSInteger)pageCount;
@end
NS_ASSUME_NONNULL_END
