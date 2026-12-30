#pragma once
#import <UIKit/UITextField.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
@class UISearchBar, UISearchController;
typedef NS_ENUM(NSInteger, UISearchBarIcon) { UISearchBarIconSearch, UISearchBarIconClear, UISearchBarIconBookmark, UISearchBarIconResultsList };
typedef NS_ENUM(NSUInteger, UISearchBarStyle) { UISearchBarStyleDefault, UISearchBarStyleProminent, UISearchBarStyleMinimal };
@interface UISearchTextField : UITextField
@end
@protocol UISearchBarDelegate <NSObject>
@optional
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar;
- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar;
- (BOOL)searchBarShouldEndEditing:(UISearchBar *)searchBar;
- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar;
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText;
- (BOOL)searchBar:(UISearchBar *)searchBar shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text;
- (void)searchBarBookmarkButtonClicked:(UISearchBar *)searchBar;
- (void)searchBarResultsListButtonClicked:(UISearchBar *)searchBar;
- (void)searchBar:(UISearchBar *)searchBar selectedScopeButtonIndexDidChange:(NSInteger)selectedScope;
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar;
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar;
@end
@interface UISearchBar : UIView <UITextInputTraits, UIBarPositioning>
@property(nullable, nonatomic, weak) id<UISearchBarDelegate> delegate;
@property(nullable, nonatomic, copy) NSString *text, *placeholder;
@property(nonatomic) BOOL showsCancelButton;
- (void)setShowsCancelButton:(BOOL)shows animated:(BOOL)animated;
@property(nonatomic, readonly) UISearchTextField *searchTextField;
/// A line of text above the field.
@property(nullable, nonatomic, copy) NSString *prompt;
/// Choices under the field.
@property(nullable, nonatomic, copy) NSArray<NSString *> *scopeButtonTitles;
@property(nonatomic) NSInteger selectedScopeButtonIndex;
@property(nonatomic) BOOL showsScopeBar;
- (void)setShowsScopeBar:(BOOL)shows animated:(BOOL)animated;
/// Shown at the end of an empty field. The results button is kept but not shown.
@property(nonatomic) BOOL showsBookmarkButton, showsSearchResultsButton;
@property(nonatomic, getter=isSearchResultsButtonSelected) BOOL searchResultsButtonSelected;
- (void)setImage:(nullable UIImage *)image forSearchBarIcon:(UISearchBarIcon)icon state:(UIControlState)state;
- (nullable UIImage *)imageForSearchBarIcon:(UISearchBarIcon)icon state:(UIControlState)state;
/// The colour behind a bar that is in no navigation bar.
@property(nullable, nonatomic, strong) UIColor *barTintColor;
@property(nullable, nonatomic, strong) UIImage *backgroundImage;
@property(nonatomic, getter=isEnabled) BOOL enabled;
/// Kept for the app; they change nothing.
@property(nonatomic) UIBarStyle barStyle;
@property(nonatomic) UISearchBarStyle searchBarStyle;
@property(nonatomic, getter=isTranslucent) BOOL translucent;
@property(nonatomic) UIOffset searchFieldBackgroundPositionAdjustment, searchTextPositionAdjustment;
@property(nullable, nonatomic, strong) UIView *inputAccessoryView;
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
/// A results controller is laid over the page once there is text. Without text the page is dimmed, and a tap on it ends the search.
@interface UISearchController : UIViewController
- (instancetype)initWithSearchResultsController:(nullable UIViewController *)controller;
@property(nullable, nonatomic, weak) id<UISearchResultsUpdating> searchResultsUpdater;
@property(nullable, nonatomic, weak) id<UISearchControllerDelegate> delegate;
@property(nonatomic, getter=isActive) BOOL active;
/// Shows the results controller before there is text.
@property(nonatomic) BOOL showsSearchResultsController;
@property(nonatomic) BOOL automaticallyShowsSearchResultsController, automaticallyShowsCancelButton, automaticallyShowsScopeBar;
@property(nonatomic) BOOL obscuresBackgroundDuringPresentation, hidesNavigationBarDuringPresentation;
@property(nullable, nonatomic, readonly, strong) UIViewController *searchResultsController;
@property(nonatomic, readonly, strong) UISearchBar *searchBar;
@end
@interface UINavigationItem (UISearchController)
@property(nullable, nonatomic, strong) UISearchController *searchController;
/// YES, as on iOS, folds the field away on a page that scrolls. Pull down to see it.
@property(nonatomic) BOOL hidesSearchBarWhenScrolling;
@end
NS_ASSUME_NONNULL_END
