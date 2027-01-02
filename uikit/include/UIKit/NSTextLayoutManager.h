// TextKit 2, on top of the TextKit 1 layout. Each paragraph is one layout fragment. All text is laid out at once,
// so usage bounds are exact and there are no estimates. Only NSTextContentStorage can hold the text.
#pragma once
#import <UIKit/NSTextStorage.h>
NS_ASSUME_NONNULL_BEGIN
@class NSTextLayoutManager, NSTextContentManager, NSTextContentStorage, NSTextLayoutFragment, NSTextLineFragment, NSTextElement, NSTextParagraph,
    NSTextSelection, NSTextSelectionNavigation, NSTextViewportLayoutController, NSTextAttachmentViewProvider;

@protocol NSTextLocation <NSObject>
- (NSComparisonResult)compare:(id<NSTextLocation>)location;
@end
@interface NSTextRange : NSObject
/// nil if the end is before the start. Without an end the range is empty.
- (nullable instancetype)initWithLocation:(id<NSTextLocation>)location endLocation:(nullable id<NSTextLocation>)endLocation;
- (instancetype)initWithLocation:(id<NSTextLocation>)location;
@property(nonatomic, readonly, getter=isEmpty) BOOL empty;
@property(nonatomic, readonly, strong) id<NSTextLocation> location;
@property(nonatomic, readonly, strong) id<NSTextLocation> endLocation;
- (BOOL)isEqualToTextRange:(NSTextRange *)textRange;
- (BOOL)containsLocation:(id<NSTextLocation>)location;
- (BOOL)containsRange:(NSTextRange *)textRange;
- (BOOL)intersectsWithTextRange:(NSTextRange *)textRange;
- (nullable instancetype)textRangeByIntersectingWithTextRange:(NSTextRange *)textRange;
- (instancetype)textRangeByFormingUnionWithTextRange:(NSTextRange *)textRange;
@end

@interface NSTextElement : NSObject
- (instancetype)initWithTextContentManager:(nullable NSTextContentManager *)textContentManager;
@property(nullable, nonatomic, weak) NSTextContentManager *textContentManager;
@property(nullable, nonatomic, strong) NSTextRange *elementRange;
@end
@interface NSTextParagraph : NSTextElement
- (instancetype)initWithAttributedString:(nullable NSAttributedString *)attributedString;
@property(nonatomic, readonly, strong) NSAttributedString *attributedString;
/// Without and with only the line break at the end. nil for a paragraph that is not in a document.
@property(nullable, nonatomic, readonly, strong) NSTextRange *paragraphContentRange;
@property(nullable, nonatomic, readonly, strong) NSTextRange *paragraphSeparatorRange;
@end

@class NSTextContentManager, NSTextLayoutFragment, NSTextLayoutManager, NSTextSelection, NSTextSelectionNavigation;
typedef NS_OPTIONS(NSUInteger, NSTextContentManagerEnumerationOptions) { NSTextContentManagerEnumerationOptionsNone = 0, NSTextContentManagerEnumerationOptionsReverse = 1 << 0 } NS_SWIFT_NAME(NSTextContentManager.EnumerationOptions);
@protocol NSTextContentManagerDelegate <NSObject>
@optional
/// NO hides the paragraph from enumeration. It is still laid out.
- (BOOL)textContentManager:(NSTextContentManager *)textContentManager shouldEnumerateTextElement:(NSTextElement *)textElement options:(NSTextContentManagerEnumerationOptions)options;
@end
@protocol NSTextContentStorageDelegate <NSTextContentManagerDelegate>
@optional
/// Another text to show for a paragraph. It has to be as long as the paragraph; one of another length is left out, with a log line.
- (nullable NSTextParagraph *)textContentStorage:(NSTextContentStorage *)textContentStorage textParagraphWithRange:(NSRange)range;
@end
/// What a document in TextKit 2 answers, whatever keeps its text
@protocol NSTextElementProvider <NSObject>
@property(nonatomic, readonly, strong) NSTextRange *documentRange;
- (nullable id<NSTextLocation>)enumerateTextElementsFromLocation:(nullable id<NSTextLocation>)textLocation options:(NSTextContentManagerEnumerationOptions)options usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextElement *element))block;
- (void)replaceContentsInRange:(NSTextRange *)range withTextElements:(nullable NSArray<NSTextElement *> *)textElements;
- (void)synchronizeToBackingStore:(void (^ _Nullable)(NSError *_Nullable error))completionHandler;
@optional
- (nullable id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)location withOffset:(NSInteger)offset;
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)from toLocation:(id<NSTextLocation>)to;
- (nullable NSTextRange *)adjustedRangeFromRange:(NSTextRange *)textRange forEditingTextSelection:(BOOL)forEditingTextSelection;
@end
@interface NSTextContentManager : NSObject <NSTextElementProvider>
@property(nullable, nonatomic, weak) id<NSTextContentManagerDelegate> delegate;
@property(nonatomic, readonly, copy) NSArray<NSTextLayoutManager *> *textLayoutManagers;
@property(nullable, nonatomic, strong) NSTextLayoutManager *primaryTextLayoutManager;
- (void)addTextLayoutManager:(NSTextLayoutManager *)textLayoutManager;
- (void)removeTextLayoutManager:(NSTextLayoutManager *)textLayoutManager;
@property(nonatomic, readonly, strong) NSTextRange *documentRange;
- (nullable id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)location withOffset:(NSInteger)offset;
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)from toLocation:(id<NSTextLocation>)to;
- (nullable id<NSTextLocation>)enumerateTextElementsFromLocation:(nullable id<NSTextLocation>)textLocation options:(NSTextContentManagerEnumerationOptions)options usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextElement *element))block;
- (NSArray<__kindof NSTextElement *> *)textElementsForRange:(NSTextRange *)range;
- (void)replaceContentsInRange:(NSTextRange *)range withTextElements:(nullable NSArray<NSTextElement *> *)textElements;
- (void)synchronizeToBackingStore:(void (^ _Nullable)(NSError *_Nullable error))completionHandler;
- (void)performEditingTransactionUsingBlock:(void (NS_NOESCAPE ^)(void))transaction;
@property(nonatomic, readonly) BOOL hasEditingTransaction;
@property(nonatomic) BOOL automaticallySynchronizesTextLayoutManagers, automaticallySynchronizesToBackingStore;
@end
@interface NSTextContentStorage : NSTextContentManager
@property(nullable, nonatomic, weak) id<NSTextContentStorageDelegate> delegate;
@property(nullable, nonatomic, copy) NSAttributedString *attributedString;
@property(nullable, nonatomic, strong) NSTextStorage *textStorage;
- (nullable NSAttributedString *)attributedStringForTextElement:(NSTextElement *)textElement;
- (nullable NSTextRange *)adjustedRangeFromRange:(NSTextRange *)textRange forEditingTextSelection:(BOOL)forEditingTextSelection;
@end

typedef NS_ENUM(NSInteger, NSTextLayoutFragmentState) { NSTextLayoutFragmentStateNone, NSTextLayoutFragmentStateEstimatedUsageBounds, NSTextLayoutFragmentStateCalculatedUsageBounds, NSTextLayoutFragmentStateLayoutAvailable } NS_SWIFT_NAME(NSTextLayoutFragment.State);
@class NSTextLayoutFragment;
typedef NS_OPTIONS(NSUInteger, NSTextLayoutFragmentEnumerationOptions) {
  NSTextLayoutFragmentEnumerationOptionsNone = 0, NSTextLayoutFragmentEnumerationOptionsReverse = 1 << 0, NSTextLayoutFragmentEnumerationOptionsEstimatesSize = 1 << 1,
  NSTextLayoutFragmentEnumerationOptionsEnsuresLayout = 1 << 2, NSTextLayoutFragmentEnumerationOptionsEnsuresExtraLineFragment = 1 << 3,
} NS_SWIFT_NAME(NSTextLayoutFragment.EnumerationOptions);
@interface NSTextLineFragment : NSObject
- (instancetype)initWithAttributedString:(NSAttributedString *)attributedString range:(NSRange)range;
/// The paragraph's text, and the part of it on this line.
@property(nonatomic, readonly, strong) NSAttributedString *attributedString;
@property(nonatomic, readonly) NSRange characterRange;
/// From the layout fragment's corner.
@property(nonatomic, readonly) CGRect typographicBounds;
/// From the corner of the typographic bounds.
@property(nonatomic, readonly) CGPoint glyphOrigin;
- (void)drawAtPoint:(CGPoint)point inContext:(CGContextRef)context;
- (CGPoint)locationForCharacterAtIndex:(NSInteger)index;
- (NSInteger)characterIndexForPoint:(CGPoint)point;
- (CGFloat)fractionOfDistanceThroughGlyphForPoint:(CGPoint)point;
@end
/// Subclass this and return it from the layout manager's delegate to draw something around a paragraph.
@interface NSTextLayoutFragment : NSObject
- (instancetype)initWithTextElement:(NSTextElement *)textElement range:(nullable NSTextRange *)rangeInElement;
@property(nullable, nonatomic, readonly, weak) NSTextLayoutManager *textLayoutManager;
@property(nullable, nonatomic, readonly, strong) NSTextElement *textElement;
@property(nonatomic, readonly, strong) NSTextRange *rangeInElement;
@property(nonatomic, readonly, copy) NSArray<NSTextLineFragment *> *textLineFragments;
- (nullable NSTextLineFragment *)textLineFragmentForVerticalOffset:(CGFloat)verticalOffset requiresExactMatch:(BOOL)requiresExactMatch;
- (nullable NSTextLineFragment *)textLineFragmentForTextLocation:(id<NSTextLocation>)textLocation isUpstreamAffinity:(BOOL)isUpstreamAffinity;
@property(nonatomic, readonly) NSTextLayoutFragmentState state;
@property(nonatomic, readonly) CGRect layoutFragmentFrame;
/// Where the fragment draws, from its own corner.
@property(nonatomic, readonly) CGRect renderingSurfaceBounds;
@property(nonatomic, readonly) CGFloat leadingPadding, trailingPadding, topMargin, bottomMargin;
- (void)invalidateLayout;
- (void)drawAtPoint:(CGPoint)point inContext:(CGContextRef)context;
@property(nonatomic, readonly, copy) NSArray<NSTextAttachmentViewProvider *> *textAttachmentViewProviders;
- (CGRect)frameForTextAttachmentAtLocation:(id<NSTextLocation>)location;
@end

typedef NS_ENUM(NSInteger, NSTextLayoutManagerSegmentType) { NSTextLayoutManagerSegmentTypeStandard, NSTextLayoutManagerSegmentTypeSelection, NSTextLayoutManagerSegmentTypeHighlight } NS_SWIFT_NAME(NSTextLayoutManager.SegmentType);
typedef NS_OPTIONS(NSUInteger, NSTextLayoutManagerSegmentOptions) {
  NSTextLayoutManagerSegmentOptionsNone = 0, NSTextLayoutManagerSegmentOptionsRangeNotRequired = 1 << 0, NSTextLayoutManagerSegmentOptionsMiddleFragmentsExcluded = 1 << 1,
  NSTextLayoutManagerSegmentOptionsHeadSegmentExtended = 1 << 2, NSTextLayoutManagerSegmentOptionsTailSegmentExtended = 1 << 3, NSTextLayoutManagerSegmentOptionsUpstreamAffinity = 1 << 4,
} NS_SWIFT_NAME(NSTextLayoutManager.SegmentOptions);
@protocol NSTextLayoutManagerDelegate <NSObject>
@optional
- (NSTextLayoutFragment *)textLayoutManager:(NSTextLayoutManager *)textLayoutManager textLayoutFragmentForLocation:(id<NSTextLocation>)location inTextElement:(NSTextElement *)textElement;
@end
@interface NSTextLayoutManager : NSObject
@property(nullable, nonatomic, weak) id<NSTextLayoutManagerDelegate> delegate;
@property(nonatomic) BOOL usesFontLeading, limitsLayoutForSuspiciousContents, usesHyphenation;
@property(nullable, nonatomic, readonly, weak) NSTextContentManager *textContentManager;
- (void)replaceTextContentManager:(NSTextContentManager *)textContentManager;
@property(nullable, nonatomic, strong) NSTextContainer *textContainer;
@property(nonatomic, readonly, strong) NSTextRange *documentRange;
@property(nonatomic, readonly) CGRect usageBoundsForTextContainer;
@property(nonatomic, readonly, strong) NSTextViewportLayoutController *textViewportLayoutController;
- (void)ensureLayoutForRange:(NSTextRange *)range;
- (void)ensureLayoutForBounds:(CGRect)bounds;
- (void)invalidateLayoutForRange:(NSTextRange *)range;
- (nullable NSTextLayoutFragment *)textLayoutFragmentForPosition:(CGPoint)position;
- (nullable NSTextLayoutFragment *)textLayoutFragmentForLocation:(id<NSTextLocation>)location;
- (nullable id<NSTextLocation>)enumerateTextLayoutFragmentsFromLocation:(nullable id<NSTextLocation>)location options:(NSTextLayoutFragmentEnumerationOptions)options usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextLayoutFragment *layoutFragment))block;
@property(nonatomic, strong) NSArray<NSTextSelection *> *textSelections;
@property(nonatomic, strong) NSTextSelectionNavigation *textSelectionNavigation;
/// Attributes that change how text looks and not its size, over those of the text itself.
- (void)setRenderingAttributes:(NSDictionary<NSAttributedStringKey, id> *)renderingAttributes forTextRange:(NSTextRange *)textRange;
- (void)addRenderingAttribute:(NSAttributedStringKey)renderingAttribute value:(nullable id)value forTextRange:(NSTextRange *)textRange;
- (void)removeRenderingAttribute:(NSAttributedStringKey)renderingAttribute forTextRange:(NSTextRange *)textRange;
- (void)invalidateRenderingAttributesForTextRange:(NSTextRange *)textRange;
- (void)enumerateTextSegmentsInRange:(NSTextRange *)textRange type:(NSTextLayoutManagerSegmentType)type options:(NSTextLayoutManagerSegmentOptions)options usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextRange *_Nullable textSegmentRange, CGRect textSegmentFrame, CGFloat baselinePosition, NSTextContainer *textContainer))block;
- (void)replaceContentsInRange:(NSTextRange *)range withTextElements:(NSArray<NSTextElement *> *)textElements;
- (void)replaceContentsInRange:(NSTextRange *)range withAttributedString:(NSAttributedString *)attributedString;
- (nullable id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)location withOffset:(NSInteger)offset;
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)from toLocation:(id<NSTextLocation>)to;
@end

@interface NSTextContainer (NSTextLayoutManager)
@property(nullable, nonatomic, readonly, weak) NSTextLayoutManager *textLayoutManager;
@end

@protocol NSTextViewportLayoutControllerDelegate <NSObject>
- (CGRect)viewportBoundsForTextViewportLayoutController:(NSTextViewportLayoutController *)textViewportLayoutController;
- (void)textViewportLayoutController:(NSTextViewportLayoutController *)textViewportLayoutController configureRenderingSurfaceForTextLayoutFragment:(NSTextLayoutFragment *)textLayoutFragment;
@optional
- (void)textViewportLayoutControllerWillLayout:(NSTextViewportLayoutController *)textViewportLayoutController;
- (void)textViewportLayoutControllerDidLayout:(NSTextViewportLayoutController *)textViewportLayoutController;
@end
@interface NSTextViewportLayoutController : NSObject
- (instancetype)initWithTextLayoutManager:(NSTextLayoutManager *)textLayoutManager;
@property(nullable, nonatomic, weak) id<NSTextViewportLayoutControllerDelegate> delegate;
@property(nullable, nonatomic, readonly, weak) NSTextLayoutManager *textLayoutManager;
@property(nonatomic, readonly) CGRect viewportBounds;
@property(nullable, nonatomic, readonly) NSTextRange *viewportRange;
/// Gives the delegate each fragment that touches the viewport, from the top.
- (void)layoutViewport;
- (CGFloat)relocateViewportToTextLocation:(id<NSTextLocation>)textLocation;
- (void)adjustViewportByVerticalOffset:(CGFloat)verticalOffset;
@end

typedef NS_ENUM(NSInteger, NSTextSelectionGranularity) { NSTextSelectionGranularityCharacter, NSTextSelectionGranularityWord, NSTextSelectionGranularityParagraph, NSTextSelectionGranularityLine, NSTextSelectionGranularitySentence } NS_SWIFT_NAME(NSTextSelection.Granularity);
typedef NS_ENUM(NSInteger, NSTextSelectionAffinity) { NSTextSelectionAffinityUpstream, NSTextSelectionAffinityDownstream } NS_SWIFT_NAME(NSTextSelection.Affinity);
@interface NSTextSelection : NSObject
- (instancetype)initWithRanges:(NSArray<NSTextRange *> *)textRanges affinity:(NSTextSelectionAffinity)affinity granularity:(NSTextSelectionGranularity)granularity;
- (instancetype)initWithRange:(NSTextRange *)range affinity:(NSTextSelectionAffinity)affinity granularity:(NSTextSelectionGranularity)granularity;
- (instancetype)initWithLocation:(id<NSTextLocation>)location affinity:(NSTextSelectionAffinity)affinity;
@property(nonatomic, readonly, copy) NSArray<NSTextRange *> *textRanges;
@property(nonatomic, readonly) NSTextSelectionGranularity granularity;
@property(nonatomic, readonly) NSTextSelectionAffinity affinity;
@property(nonatomic, readonly, getter=isTransient) BOOL transient;
@property(nonatomic) CGFloat anchorPositionOffset;
@property(nonatomic, getter=isLogical) BOOL logical;
@property(nullable, nonatomic, strong) id<NSTextLocation> secondarySelectionLocation;
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *typingAttributes;
- (NSTextSelection *)textSelectionWithTextRanges:(NSArray<NSTextRange *> *)textRanges;
@end
typedef NS_ENUM(NSInteger, NSTextSelectionNavigationDirection) {
  NSTextSelectionNavigationDirectionForward, NSTextSelectionNavigationDirectionBackward, NSTextSelectionNavigationDirectionRight, NSTextSelectionNavigationDirectionLeft,
  NSTextSelectionNavigationDirectionUp, NSTextSelectionNavigationDirectionDown,
} NS_SWIFT_NAME(NSTextSelectionNavigation.Direction);
typedef NS_ENUM(NSInteger, NSTextSelectionNavigationDestination) {
  NSTextSelectionNavigationDestinationCharacter, NSTextSelectionNavigationDestinationWord, NSTextSelectionNavigationDestinationLine, NSTextSelectionNavigationDestinationSentence,
  NSTextSelectionNavigationDestinationParagraph, NSTextSelectionNavigationDestinationContainer, NSTextSelectionNavigationDestinationDocument,
} NS_SWIFT_NAME(NSTextSelectionNavigation.Destination);
typedef NS_OPTIONS(NSUInteger, NSTextSelectionNavigationModifier) { NSTextSelectionNavigationModifierExtend = 1 << 0, NSTextSelectionNavigationModifierVisual = 1 << 1, NSTextSelectionNavigationModifierMultiple = 1 << 2 } NS_SWIFT_NAME(NSTextSelectionNavigation.Modifier);
typedef NS_ENUM(NSInteger, NSTextSelectionNavigationWritingDirection) { NSTextSelectionNavigationWritingDirectionLeftToRight, NSTextSelectionNavigationWritingDirectionRightToLeft } NS_SWIFT_NAME(NSTextSelectionNavigation.WritingDirection);
typedef NS_ENUM(NSInteger, NSTextSelectionNavigationLayoutOrientation) { NSTextSelectionNavigationLayoutOrientationHorizontal, NSTextSelectionNavigationLayoutOrientationVertical } NS_SWIFT_NAME(NSTextSelectionNavigation.LayoutOrientation);
/// What moving a selection asks about a text. The layout manager answers it.
@protocol NSTextSelectionDataSource <NSObject>
@property(nonatomic, readonly, strong) NSTextRange *documentRange;
- (void)enumerateSubstringsFromLocation:(id<NSTextLocation>)location options:(NSStringEnumerationOptions)options usingBlock:(void (NS_NOESCAPE ^)(NSString *_Nullable substring, NSTextRange *substringRange, NSTextRange *_Nullable enclosingRange, BOOL *stop))block;
- (nullable NSTextRange *)textRangeForSelectionGranularity:(NSTextSelectionGranularity)selectionGranularity enclosingLocation:(id<NSTextLocation>)location;
- (nullable id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)location withOffset:(NSInteger)offset;
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)from toLocation:(id<NSTextLocation>)to;
- (NSTextSelectionNavigationWritingDirection)baseWritingDirectionAtLocation:(id<NSTextLocation>)location;
/// Both edges of every character in the line with that place, from the container's left
- (void)enumerateCaretOffsetsInLineFragmentAtLocation:(id<NSTextLocation>)location usingBlock:(void (NS_NOESCAPE ^)(CGFloat caretOffset, id<NSTextLocation> location, BOOL leadingEdge, BOOL *stop))block;
- (nullable NSTextRange *)lineFragmentRangeForPoint:(CGPoint)point inContainerAtLocation:(id<NSTextLocation>)location;
@optional
- (void)enumerateContainerBoundariesFromLocation:(id<NSTextLocation>)location reverse:(BOOL)reverse usingBlock:(void (NS_NOESCAPE ^)(id<NSTextLocation> location, BOOL *stop))block;
- (NSTextSelectionNavigationLayoutOrientation)textLayoutOrientationAtLocation:(id<NSTextLocation>)location;
@end
@interface NSTextLayoutManager (NSTextSelectionDataSource) <NSTextSelectionDataSource>
@end
@interface NSTextSelectionNavigation : NSObject
/// Only a layout manager can be asked so far.
- (instancetype)initWithDataSource:(id<NSTextSelectionDataSource>)dataSource;
@property(nullable, nonatomic, readonly, weak) id<NSTextSelectionDataSource> textSelectionDataSource;
@property(nonatomic) BOOL allowsNonContiguousRanges, rotatesCoordinateSystemForLayoutOrientation;
- (void)flushLayoutCache;
/// Text runs from left to right here, so right is forward and left is backward.
- (nullable NSTextSelection *)destinationSelectionForTextSelection:(NSTextSelection *)textSelection direction:(NSTextSelectionNavigationDirection)direction destination:(NSTextSelectionNavigationDestination)destination extending:(BOOL)extending confined:(BOOL)confined;
- (NSArray<NSTextSelection *> *)textSelectionsInteractingAtPoint:(CGPoint)point inContainerAtLocation:(id<NSTextLocation>)containerLocation anchors:(NSArray<NSTextSelection *> *)anchors modifiers:(NSTextSelectionNavigationModifier)modifiers selecting:(BOOL)selecting bounds:(CGRect)bounds NS_SWIFT_NAME(textSelections(interactingAt:inContainerAt:anchors:modifiers:selecting:bounds:));
- (NSTextSelection *)textSelectionForSelectionGranularity:(NSTextSelectionGranularity)selectionGranularity enclosingTextSelection:(NSTextSelection *)textSelection NS_SWIFT_NAME(textSelection(for:enclosing:));
- (nullable NSTextSelection *)textSelectionForSelectionGranularity:(NSTextSelectionGranularity)selectionGranularity enclosingPoint:(CGPoint)point inContainerAtLocation:(id<NSTextLocation>)location NS_SWIFT_NAME(textSelection(for:enclosing:inContainerAt:));
- (NSArray<NSTextRange *> *)deletionRangesForTextSelection:(NSTextSelection *)textSelection direction:(NSTextSelectionNavigationDirection)direction destination:(NSTextSelectionNavigationDestination)destination allowsDecomposition:(BOOL)allowsDecomposition;
@end

/// Makes the view for an attachment. The class is found by the attachment's file type.
@interface NSTextAttachmentViewProvider : NSObject
- (instancetype)initWithTextAttachment:(NSTextAttachment *)textAttachment parentView:(nullable UIView *)parentView textLayoutManager:(nullable NSTextLayoutManager *)textLayoutManager location:(id<NSTextLocation>)location NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nullable, nonatomic, readonly, weak) NSTextAttachment *textAttachment;
@property(nullable, nonatomic, readonly, weak) NSTextLayoutManager *textLayoutManager;
@property(nonatomic, readonly, strong) id<NSTextLocation> location;
/// Made by loadView when it is first asked for.
@property(nullable, nonatomic, strong) UIView *view;
- (void)loadView;
@property(nonatomic) BOOL tracksTextAttachmentViewBounds;
- (CGRect)attachmentBoundsForAttributes:(NSDictionary<NSAttributedStringKey, id> *)attributes location:(id<NSTextLocation>)location textContainer:(nullable NSTextContainer *)textContainer proposedLineFragment:(CGRect)proposedLineFragment position:(CGPoint)position NS_SWIFT_NAME(attachmentBounds(for:location:textContainer:proposedLineFragment:position:));
@end
@interface NSTextAttachment (NSTextAttachmentViewProvider)
+ (void)registerTextAttachmentViewProviderClass:(Class)textAttachmentViewProviderClass forFileType:(NSString *)fileType NS_SWIFT_NAME(registerViewProviderClass(_:forFileType:));
+ (nullable Class)textAttachmentViewProviderClassForFileType:(NSString *)fileType;
- (CGRect)attachmentBoundsForAttributes:(NSDictionary<NSAttributedStringKey, id> *)attributes location:(id<NSTextLocation>)location textContainer:(nullable NSTextContainer *)textContainer proposedLineFragment:(CGRect)proposedLineFragment position:(CGPoint)position NS_SWIFT_NAME(attachmentBounds(for:location:textContainer:proposedLineFragment:position:));
- (nullable UIImage *)imageForBounds:(CGRect)bounds attributes:(NSDictionary<NSAttributedStringKey, id> *)attributes location:(id<NSTextLocation>)location textContainer:(nullable NSTextContainer *)textContainer NS_SWIFT_NAME(image(for:attributes:location:textContainer:));
@property(nonatomic) BOOL allowsTextAttachmentView;
@property(nonatomic, readonly) BOOL usesTextAttachmentView;
- (nullable NSTextAttachmentViewProvider *)viewProviderForParentView:(nullable UIView *)parentView location:(id<NSTextLocation>)location textContainer:(nullable NSTextContainer *)textContainer NS_SWIFT_NAME(viewProvider(for:location:textContainer:));
@end
NS_ASSUME_NONNULL_END
