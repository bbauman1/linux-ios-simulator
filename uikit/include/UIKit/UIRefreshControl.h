#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UIScrollView.h>
#import <UIKit/UITableView.h>
NS_ASSUME_NONNULL_BEGIN
/// Pull to refresh: sends valueChanged once the content is pulled far enough, and keeps its room until `endRefreshing`.
@interface UIRefreshControl : UIControl
- (instancetype)init;
@property(nonatomic, readonly, getter=isRefreshing) BOOL refreshing;
@property(nullable, nonatomic, strong) NSAttributedString *attributedTitle;
/// Sends no event and does not scroll.
- (void)beginRefreshing;
- (void)endRefreshing;
@end
@interface UIScrollView (UIRefreshControl)
@property(nullable, nonatomic, strong) UIRefreshControl *refreshControl;
@end
@interface UITableViewController (UIRefreshControl)
/// The table's.
@property(nullable, nonatomic, strong) UIRefreshControl *refreshControl;
@end
NS_ASSUME_NONNULL_END
