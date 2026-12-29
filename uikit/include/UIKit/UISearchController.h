#pragma once
#import <UIKit/UITextField.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
@class UISearchBar, UISearchController;
@interface UISearchTextField : UITextField
@end
@protocol UISearchBarDelegate <NSObject>
@optional
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar;
- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar;
- (BOOL)searchBarShouldEndEditing:(UISearchBar *)searchBar;
- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar;
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText;
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar;
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar;
@end
@interface UISearchBar : UIView
@property(nullable, nonatomic, weak) id<UISearchBarDelegate> delegate;
@property(nullable, nonatomic, copy) NSString *text, *placeholder;
@property(nonatomic) BOOL showsCancelButton;
- (void)setShowsCancelButton:(BOOL)shows animated:(BOOL)animated;
@property(nonatomic, readonly) UISearchTextField *searchTextField;
@end
@protocol UISearchResultsUpdating <NSObject>
- (void)updateSearchResultsForSearchController:(UISearchController *)searchController;
@end
@protocol UISearchControllerDelegate <NSObject>
@optional
- (void)willPresentSearchController:(UISearchController *)searchController;
- (void)didPresentSearchController:(UISearchController *)searchController;
- (void)willDismissSearchController:(UISearchController *)searchController;
- (void)didDismissSearchController:(UISearchController *)searchController;
@end
/// Results are shown by the controller being searched; a separate results
/// controller is not displayed yet.
@interface UISearchController : UIViewController
- (instancetype)initWithSearchResultsController:(nullable UIViewController *)controller;
@property(nullable, nonatomic, weak) id<UISearchResultsUpdating> searchResultsUpdater;
@property(nullable, nonatomic, weak) id<UISearchControllerDelegate> delegate;
@property(nonatomic, getter=isActive) BOOL active;
@property(nonatomic) BOOL obscuresBackgroundDuringPresentation, hidesNavigationBarDuringPresentation;
@property(nullable, nonatomic, readonly, strong) UIViewController *searchResultsController;
@property(nonatomic, readonly, strong) UISearchBar *searchBar;
@end
@interface UINavigationItem (UISearchController)
@property(nullable, nonatomic, strong) UISearchController *searchController;
/// Stored only: the search bar always stays in view.
@property(nonatomic) BOOL hidesSearchBarWhenScrolling;
@end
NS_ASSUME_NONNULL_END
