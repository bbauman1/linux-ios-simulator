#pragma once
// Looking for words in a text, with a bar above the keyboard.
#import <UIKit/UIView.h>
#import <UIKit/UIMenu.h>
#import <UIKit/UITextInput.h>
#import <UIKit/UITextView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIFindInteraction, UIFindSession, UITextSearchOptions;
typedef NS_ENUM(NSInteger, UITextSearchMatchMethod) { UITextSearchMatchMethodContains, UITextSearchMatchMethodStartsWith, UITextSearchMatchMethodFullWord };
typedef NS_ENUM(NSInteger, UITextSearchFoundTextStyle) { UITextSearchFoundTextStyleNormal, UITextSearchFoundTextStyleFound, UITextSearchFoundTextStyleHighlighted };
/// One of the documents that a view shows. A text view has a single one, nil.
typedef id<NSCopying> UITextSearchDocumentIdentifier;

@interface UITextSearchOptions : NSObject
@property(nonatomic, readonly) UITextSearchMatchMethod wordMatchMethod;
@property(nonatomic, readonly) NSStringCompareOptions stringCompareOptions;
@end
/// Collects what a search finds. May be called from any thread.
// Swift has its own forms of these two, with a type for the documents: uikit-bridge/Sources/UIKit/TextSearching.swift.
NS_SWIFT_NAME(SIMTextSearchAggregator) @protocol UITextSearchAggregator <NSObject>
@property(nonatomic, readonly, copy) NSOrderedSet<UITextRange *> *allFoundRanges;
- (void)foundRange:(UITextRange *)range forSearchString:(NSString *)string inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(foundRange(_:searchString:document:));
- (void)invalidateFoundRange:(UITextRange *)range inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(invalidateFoundRange(_:document:));
- (void)finishedSearching;
- (void)invalidate;
@end
NS_SWIFT_NAME(SIMTextSearching) @protocol UITextSearching <NSObject>
@property(nullable, nonatomic, readonly) UITextRange *selectedTextRange;
- (NSComparisonResult)compareFoundRange:(UITextRange *)foundRange toRange:(UITextRange *)toRange inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(compare(_:toRange:document:));
- (void)performTextSearchWithQueryString:(NSString *)string usingOptions:(UITextSearchOptions *)options resultAggregator:(id<UITextSearchAggregator>)aggregator NS_SWIFT_NAME(performTextSearch(queryString:options:resultAggregator:));
- (void)decorateFoundTextRange:(UITextRange *)range inDocument:(nullable UITextSearchDocumentIdentifier)document usingStyle:(UITextSearchFoundTextStyle)style NS_SWIFT_NAME(decorate(foundTextRange:document:usingStyle:));
- (void)clearAllDecoratedFoundText;
@optional
@property(nonatomic, readonly) BOOL supportsTextReplacement;
- (BOOL)shouldReplaceFoundTextInRange:(UITextRange *)range withText:(NSString *)replacementText inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(shouldReplace(foundTextRange:withText:document:));
- (void)replaceFoundTextInRange:(UITextRange *)range withText:(NSString *)replacementText inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(replace(foundTextRange:withText:document:));
- (void)replaceAllOccurrencesOfQueryString:(NSString *)queryString usingOptions:(UITextSearchOptions *)options withText:(NSString *)replacementText NS_SWIFT_NAME(replaceAll(queryString:options:withText:));
- (void)willHighlightFoundTextRange:(UITextRange *)range inDocument:(nullable UITextSearchDocumentIdentifier)document NS_SWIFT_NAME(willHighlight(foundTextRange:document:));
- (void)scrollRangeToVisible:(UITextRange *)range inDocument:(nullable UITextSearchDocumentIdentifier)document;
@property(nullable, nonatomic, readonly) UITextSearchDocumentIdentifier selectedTextSearchDocument NS_SWIFT_NAME(simSelectedDocument);
- (NSComparisonResult)compareOrderFromDocument:(UITextSearchDocumentIdentifier)fromDocument toDocument:(UITextSearchDocumentIdentifier)toDocument NS_SWIFT_NAME(compare(document:toDocument:));
@end

typedef NS_ENUM(NSInteger, UIFindSessionSearchResultDisplayStyle) { UIFindSessionSearchResultDisplayStyleCurrentAndTotal, UIFindSessionSearchResultDisplayStyleTotal, UIFindSessionSearchResultDisplayStyleNone };
/// A search as the bar sees it. Subclass it to search in something that isn't text.
@interface UIFindSession : NSObject
@property(nonatomic, readonly) NSInteger resultCount, highlightedResultIndex;
@property(nonatomic) UIFindSessionSearchResultDisplayStyle searchResultDisplayStyle;
@property(nonatomic, readonly) BOOL supportsReplacement, allowsReplacementForCurrentlyHighlightedResult;
- (void)performSearchWithQuery:(NSString *)query options:(nullable UITextSearchOptions *)options NS_SWIFT_NAME(performSearch(query:options:));
- (void)performSingleReplacementWithSearchQuery:(NSString *)searchQuery replacementString:(NSString *)replacementString options:(nullable UITextSearchOptions *)options NS_SWIFT_NAME(performSingleReplacement(query:replacementString:options:));
- (void)replaceAllInstancesOfSearchQuery:(NSString *)searchQuery withReplacementString:(NSString *)replacementString options:(nullable UITextSearchOptions *)options NS_SWIFT_NAME(replaceAll(searchQuery:replacementString:options:));
- (void)highlightNextResultInDirection:(UITextStorageDirection)direction;
- (void)invalidateFoundResults;
@end
@interface UITextSearchingFindSession : UIFindSession
- (instancetype)initWithSearchableObject:(id<UITextSearching>)searchableObject NS_SWIFT_NAME(init(simSearched:));
@property(nullable, nonatomic, readonly, weak) id<UITextSearching> searchableObject NS_SWIFT_NAME(simSearched);
/// Kept as long as the session: what stands between it and a Swift object that it searches in.
@property(nullable, nonatomic, strong) id<UITextSearching> simKept;
+ (NSArray<UITextRange *> *)simRangesOf:(id<UITextSearchAggregator>)aggregator NS_SWIFT_NAME(simRanges(of:));
@end

@protocol UIFindInteractionDelegate <NSObject>
- (nullable UIFindSession *)findInteraction:(UIFindInteraction *)interaction sessionForView:(UIView *)view;
@optional
- (void)findInteraction:(UIFindInteraction *)interaction didBeginFindSession:(UIFindSession *)session;
- (void)findInteraction:(UIFindInteraction *)interaction didEndFindSession:(UIFindSession *)session;
@end
@interface UIFindInteraction : NSObject <UIInteraction>
- (instancetype)initWithSessionDelegate:(id<UIFindInteractionDelegate>)sessionDelegate;
@property(nullable, nonatomic, readonly, weak) id<UIFindInteractionDelegate> delegate;
@property(nonatomic, readonly, getter=isFindNavigatorVisible) BOOL findNavigatorVisible;
@property(nullable, nonatomic, readonly) UIFindSession *activeFindSession;
@property(nullable, nonatomic, copy) NSString *searchText, *replacementText;
/// Items put before the ones of the magnifying glass's menu.
@property(nullable, nonatomic, copy) UIMenu *_Nullable (^optionsMenuProvider)(NSArray<UIMenuElement *> *defaultOptions);
- (void)presentFindNavigatorShowingReplace:(BOOL)showingReplace NS_SWIFT_NAME(presentFindNavigator(showingReplace:));
- (void)dismissFindNavigator;
- (void)findNext;
- (void)findPrevious;
- (void)updateResultCount;
@end
@interface UITextView (UIFindInteraction) <UITextSearching>
/// Nil until it is turned on.
@property(nullable, nonatomic, readonly) UIFindInteraction *findInteraction;
@property(nonatomic, getter=isFindInteractionEnabled) BOOL findInteractionEnabled;
@end
NS_ASSUME_NONNULL_END
