#pragma once
#import <UIKit/UITextField.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
@class UISearchBar, UISearchController;
typedef NS_ENUM(NSInteger, UISearchBarIcon) { UISearchBarIconSearch, UISearchBarIconClear, UISearchBarIconBookmark, UISearchBarIconResultsList };
typedef NS_ENUM(NSUInteger, UISearchBarStyle) { UISearchBarStyleDefault, UISearchBarStyleProminent, UISearchBarStyleMinimal };
/// A chip before the text, for a filter the search is limited to.
@interface UISearchToken : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (UISearchToken *)tokenWithIcon:(nullable UIImage *)icon text:(NSString *)text;
@property(nullable, nonatomic, strong) id representedObject;
@end
@interface UISearchTextField : UITextField
@property(nonatomic, copy) NSArray<UISearchToken *> *tokens;
- (void)insertToken:(UISearchToken *)token atIndex:(NSInteger)tokenIndex;
- (void)removeTokenAtIndex:(NSInteger)tokenIndex;
/// Puts a token in place of some of the text.
- (void)replaceTextualPortionOfRange:(UITextRange *)textRange withToken:(UISearchToken *)token atIndex:(NSUInteger)tokenIndex;
/// The text, without the tokens before it.
@property(nonatomic, readonly) UITextRange *textualRange;
/// Tokens have no place among the letters here: all are at the start of the text.
- (UITextPosition *)positionOfTokenAtIndex:(NSInteger)tokenIndex NS_SWIFT_NAME(positionOfToken(at:));
- (NSArray<UISearchToken *> *)tokensInRange:(UITextRange *)textRange NS_SWIFT_NAME(tokens(in:));
@property(null_resettable, nonatomic, strong) UIColor *tokenBackgroundColor;
/// Deleting before the first letter takes the last token away.
@property(nonatomic) BOOL allowsDeletingTokens;
@property(nonatomic) BOOL allowsCopyingTokens;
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
/// How the choices under the field look, as on a segmented control. They count for choices set later too.
- (void)setScopeBarButtonTitleTextAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes forState:(UIControlState)state;
- (nullable NSDictionary<NSAttributedStringKey, id> *)scopeBarButtonTitleTextAttributesForState:(UIControlState)state;
- (void)setScopeBarButtonBackgroundImage:(nullable UIImage *)backgroundImage forState:(UIControlState)state;
- (nullable UIImage *)scopeBarButtonBackgroundImageForState:(UIControlState)state;
- (void)setScopeBarButtonDividerImage:(nullable UIImage *)dividerImage forLeftSegmentState:(UIControlState)leftState rightSegmentState:(UIControlState)rightState;
- (nullable UIImage *)scopeBarButtonDividerImageForLeftSegmentState:(UIControlState)leftState rightSegmentState:(UIControlState)rightState;
/// Kept: there is no dictation.
@property(nonatomic, getter=isLookToDictateEnabled) BOOL lookToDictateEnabled;
/// A picture in place of the field's own shape.
- (void)setSearchFieldBackgroundImage:(nullable UIImage *)backgroundImage forState:(UIControlState)state;
- (nullable UIImage *)searchFieldBackgroundImageForState:(UIControlState)state;
/// Kept only.
- (void)setPositionAdjustment:(UIOffset)adjustment forSearchBarIcon:(UISearchBarIcon)icon;
- (UIOffset)positionAdjustmentForSearchBarIcon:(UISearchBarIcon)icon;
@property(nullable, nonatomic, strong) UIImage *scopeBarBackgroundImage;
/// Kept for the app; they change nothing.
@property(nonatomic) UIBarStyle barStyle;
@property(nonatomic) UISearchBarStyle searchBarStyle;
@property(nonatomic, getter=isTranslucent) BOOL translucent;
@property(nonatomic) UIOffset searchFieldBackgroundPositionAdjustment, searchTextPositionAdjustment;
@property(nullable, nonatomic, strong) UIView *inputAccessoryView;
@end
/// Something to search for that the app proposes.
@protocol UISearchSuggestion <NSObject>
@property(nullable, nonatomic, readonly) NSString *localizedSuggestion;
@property(nullable, nonatomic, readonly) NSString *localizedDescription;
@property(nullable, nonatomic, readonly) UIImage *iconImage;
@property(nullable, nonatomic, strong) id representedObject;
@optional
@property(nullable, nonatomic, readonly) NSAttributedString *localizedAttributedSuggestion;
@end
@interface UISearchSuggestionItem : NSObject <UISearchSuggestion>
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)suggestion;
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)suggestion descriptionString:(nullable NSString *)description;
+ (instancetype)suggestionWithLocalizedSuggestion:(NSString *)suggestion descriptionString:(nullable NSString *)description iconImage:(nullable UIImage *)iconImage;
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion;
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion descriptionString:(nullable NSString *)description;
+ (instancetype)suggestionWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion descriptionString:(nullable NSString *)description iconImage:(nullable UIImage *)iconImage;
- (instancetype)initWithLocalizedSuggestion:(NSString *)suggestion;
- (instancetype)initWithLocalizedSuggestion:(NSString *)suggestion localizedDescription:(nullable NSString *)description;
- (instancetype)initWithLocalizedSuggestion:(NSString *)suggestion localizedDescription:(nullable NSString *)description iconImage:(nullable UIImage *)iconImage;
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion;
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion localizedDescription:(nullable NSString *)description;
- (instancetype)initWithLocalizedAttributedSuggestion:(NSAttributedString *)suggestion localizedDescription:(nullable NSString *)description iconImage:(nullable UIImage *)iconImage;
@property(nullable, nonatomic, readonly) NSString *localizedSuggestion;
@property(nullable, nonatomic, readonly) NSAttributedString *localizedAttributedSuggestion;
@property(nullable, nonatomic, readonly) NSString *localizedDescription;
@property(nullable, nonatomic, readonly) UIImage *iconImage;
@property(nullable, nonatomic, strong) id representedObject;
@end
@protocol UISearchResultsUpdating <NSObject>
- (void)updateSearchResultsForSearchController:(UISearchController *)searchController;
@optional
- (void)updateSearchResultsForSearchController:(UISearchController *)searchController selectingSearchSuggestion:(id<UISearchSuggestion>)searchSuggestion;
@end
@protocol UISearchControllerDelegate <NSObject>
@optional
- (void)willPresentSearchController:(UISearchController *)searchController NS_SWIFT_NAME(willPresentSearchController(_:));
/// Here the results always come under the navigation bar, whether the delegate implements this or not.
- (void)presentSearchController:(UISearchController *)searchController NS_SWIFT_NAME(presentSearchController(_:));
- (void)didPresentSearchController:(UISearchController *)searchController NS_SWIFT_NAME(didPresentSearchController(_:));
- (void)willDismissSearchController:(UISearchController *)searchController NS_SWIFT_NAME(willDismissSearchController(_:));
- (void)didDismissSearchController:(UISearchController *)searchController NS_SWIFT_NAME(didDismissSearchController(_:));
@end
/// When the scopes under the search field appear by themselves. Automatic is the same as with the first letter.
typedef NS_ENUM(NSInteger, UISearchControllerScopeBarActivation) {
  UISearchControllerScopeBarActivationAutomatic, UISearchControllerScopeBarActivationManual,
  UISearchControllerScopeBarActivationOnTextEntry, UISearchControllerScopeBarActivationOnSearchActivation
};
/// A results controller is laid over the page once there is text. Without one the page can stay dimmed, and a tap on it ends the search.
@interface UISearchController : UIViewController
- (instancetype)initWithSearchResultsController:(nullable UIViewController *)controller;
@property(nullable, nonatomic, weak) id<UISearchResultsUpdating> searchResultsUpdater;
@property(nullable, nonatomic, weak) id<UISearchControllerDelegate> delegate;
@property(nonatomic, getter=isActive) BOOL active;
/// Shows the results controller before there is text.
@property(nonatomic) BOOL showsSearchResultsController;
@property(nonatomic) BOOL automaticallyShowsSearchResultsController, automaticallyShowsCancelButton, automaticallyShowsScopeBar;
@property(nonatomic) UISearchControllerScopeBarActivation scopeBarActivation;
/// A list over the results. Choosing one, typing, another scope and the end of the search empty it.
@property(nullable, nonatomic, copy) NSArray<id<UISearchSuggestion>> *searchSuggestions;
@property(nonatomic) BOOL ignoresSearchSuggestionsForSearchBarPlacementStacked;
@property(nonatomic) BOOL dimsBackgroundDuringPresentation, obscuresBackgroundDuringPresentation, hidesNavigationBarDuringPresentation;
@property(nullable, nonatomic, readonly, strong) UIViewController *searchResultsController;
@property(nonatomic, readonly, strong) UISearchBar *searchBar;
@end
@interface UINavigationItem (UISearchController)
@property(nullable, nonatomic, strong) UISearchController *searchController;
/// YES, as on iOS, folds the field away on a page that scrolls. Pull down to see it.
@property(nonatomic) BOOL hidesSearchBarWhenScrolling;
/// Where the search field goes in a toolbar. The field takes all the room that the other buttons leave.
/// Kept for the app; they change nothing.
@property(nonatomic) BOOL searchBarPlacementAllowsToolbarIntegration, searchBarPlacementAllowsExternalIntegration;
@end
NS_ASSUME_NONNULL_END
