// TextKit 1. One glyph stands for one UTF-16 unit, so glyph ranges and character ranges are the same.
#pragma once
#import <UIKit/NSText.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@class NSLayoutManager, NSTextContainer, NSTextStorage;
enum { NSAttachmentCharacter = 0xFFFC };

@interface NSTextAttachment : NSObject
- (instancetype)initWithData:(nullable NSData *)contentData ofType:(nullable NSString *)uti;
+ (NSTextAttachment *)textAttachmentWithImage:(UIImage *)image;
@property(nullable, nonatomic, copy) NSData *contents;
@property(nullable, nonatomic, copy) NSString *fileType;
@property(nullable, nonatomic, strong) UIImage *image;
/// Zero: the image's own size, on the baseline.
@property(nonatomic) CGRect bounds;
@property(nonatomic) CGFloat lineLayoutPadding;
@property(nullable, nonatomic, copy) NSString *accessibilityLabel;
/// Subclasses may say where they go and what they show. Views that lay out text pass no container and an empty line.
- (CGRect)attachmentBoundsForTextContainer:(nullable NSTextContainer *)textContainer proposedLineFragment:(CGRect)lineFrag glyphPosition:(CGPoint)position characterIndex:(NSUInteger)charIndex;
- (nullable UIImage *)imageForBounds:(CGRect)imageBounds textContainer:(nullable NSTextContainer *)textContainer characterIndex:(NSUInteger)charIndex;
@end
@interface NSTextAttachment (NSTextAttachmentForObjectiveC) <NSSecureCoding>
@end
@interface NSAttributedString (NSAttributedStringAttachmentConveniences)
+ (NSAttributedString *)attributedStringWithAttachment:(NSTextAttachment *)attachment;
@end

typedef NS_OPTIONS(NSUInteger, NSTextStorageEditActions) { NSTextStorageEditedAttributes = 1 << 0, NSTextStorageEditedCharacters = 1 << 1 } NS_SWIFT_NAME(NSTextStorage.EditActions);
@protocol NSTextStorageDelegate <NSObject>
@optional
- (void)textStorage:(NSTextStorage *)textStorage willProcessEditing:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
- (void)textStorage:(NSTextStorage *)textStorage didProcessEditing:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
@end
UIKIT_EXTERN NSNotificationName const NSTextStorageWillProcessEditingNotification, NSTextStorageDidProcessEditingNotification;
@interface NSTextStorage : NSMutableAttributedString
/// The four that a storage of an app's own replaces. They are inherited, and named here so that Swift can override them.
@property(readonly, copy) NSString *string;
- (NSDictionary<NSAttributedStringKey, id> *)attributesAtIndex:(NSUInteger)location effectiveRange:(nullable NSRange *)range;
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)str;
- (void)setAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attrs range:(NSRange)range;
@property(nonatomic, readonly, copy) NSArray<NSLayoutManager *> *layoutManagers;
- (void)addLayoutManager:(NSLayoutManager *)aLayoutManager;
- (void)removeLayoutManager:(NSLayoutManager *)aLayoutManager;
@property(nonatomic, readonly) NSTextStorageEditActions editedMask;
@property(nonatomic, readonly) NSRange editedRange;
@property(nonatomic, readonly) NSInteger changeInLength;
@property(nullable, nonatomic, weak) id<NSTextStorageDelegate> delegate;
- (void)edited:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
- (void)processEditing;
/// Always NO, so the two below have nothing to do.
@property(nonatomic, readonly) BOOL fixesAttributesLazily;
- (void)invalidateAttributesInRange:(NSRange)range NS_SWIFT_NAME(invalidateAttributes(in:));
- (void)ensureAttributesAreFixedInRange:(NSRange)range NS_SWIFT_NAME(ensureAttributesAreFixed(in:));
@end

@class UIBezierPath;
@interface NSTextContainer : NSObject
- (instancetype)initWithSize:(CGSize)size;
@property(nullable, nonatomic, readonly, weak) NSLayoutManager *layoutManager;
@property(nonatomic) CGSize size;
@property(nonatomic) CGFloat lineFragmentPadding;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) NSUInteger maximumNumberOfLines;
@property(nonatomic) BOOL widthTracksTextView, heightTracksTextView;
/// Areas that text goes around. Each takes everything between its leftmost and rightmost point beside a line.
@property(nonatomic, copy) NSArray<UIBezierPath *> *exclusionPaths;
@property(nonatomic, readonly, getter=isSimpleRectangularTextContainer) BOOL simpleRectangularTextContainer;
- (CGRect)lineFragmentRectForProposedRect:(CGRect)proposedRect atIndex:(NSUInteger)characterIndex writingDirection:(NSWritingDirection)baseWritingDirection remainingRect:(nullable CGRect *)remainingRect;
- (void)replaceLayoutManager:(NSLayoutManager *)newLayoutManager;
@end

typedef NS_OPTIONS(NSInteger, NSGlyphProperty) {
  NSGlyphPropertyNull = 1 << 0,  // not shown
  NSGlyphPropertyControlCharacter = 1 << 1,
  NSGlyphPropertyElastic = 1 << 2,
  NSGlyphPropertyNonBaseCharacter = 1 << 3,
};
typedef NS_OPTIONS(NSInteger, NSControlCharacterAction) {
  NSControlCharacterActionZeroAdvancement = 1 << 0,
  NSControlCharacterActionWhitespace = 1 << 1,  // as wide as the delegate says
  NSControlCharacterActionHorizontalTab = 1 << 2,
  NSControlCharacterActionLineBreak = 1 << 3,
  NSControlCharacterActionParagraphBreak = 1 << 4,
  NSControlCharacterActionContainerBreak = 1 << 5,
};
@protocol NSLayoutManagerDelegate <NSObject>
@optional
/// Call setGlyphs:… for the range and return its length, or return 0 to change nothing. Properties take effect; other glyphs in place of the font's own don't yet.
- (NSUInteger)layoutManager:(NSLayoutManager *)layoutManager shouldGenerateGlyphs:(const CGGlyph *)glyphs properties:(const NSGlyphProperty *)props characterIndexes:(const NSUInteger *)charIndexes font:(UIFont *)aFont forGlyphRange:(NSRange)glyphRange;
- (CGFloat)layoutManager:(NSLayoutManager *)layoutManager lineSpacingAfterGlyphAtIndex:(NSUInteger)glyphIndex withProposedLineFragmentRect:(CGRect)rect;
- (CGFloat)layoutManager:(NSLayoutManager *)layoutManager paragraphSpacingBeforeGlyphAtIndex:(NSUInteger)glyphIndex withProposedLineFragmentRect:(CGRect)rect;
- (CGFloat)layoutManager:(NSLayoutManager *)layoutManager paragraphSpacingAfterGlyphAtIndex:(NSUInteger)glyphIndex withProposedLineFragmentRect:(CGRect)rect;
- (NSControlCharacterAction)layoutManager:(NSLayoutManager *)layoutManager shouldUseAction:(NSControlCharacterAction)action forControlCharacterAtIndex:(NSUInteger)charIndex;
- (CGRect)layoutManager:(NSLayoutManager *)layoutManager boundingBoxForControlGlyphAtIndex:(NSUInteger)glyphIndex forTextContainer:(NSTextContainer *)textContainer proposedLineFragment:(CGRect)proposedRect glyphPosition:(CGPoint)glyphPosition characterIndex:(NSUInteger)charIndex;
- (BOOL)layoutManager:(NSLayoutManager *)layoutManager shouldSetLineFragmentRect:(inout CGRect *)lineFragmentRect lineFragmentUsedRect:(inout CGRect *)lineFragmentUsedRect baselineOffset:(inout CGFloat *)baselineOffset inTextContainer:(NSTextContainer *)textContainer forGlyphRange:(NSRange)glyphRange;
- (void)layoutManagerDidInvalidateLayout:(NSLayoutManager *)sender;
- (void)layoutManager:(NSLayoutManager *)layoutManager didCompleteLayoutForTextContainer:(nullable NSTextContainer *)textContainer atEnd:(BOOL)layoutFinishedFlag;
@end

/// Text that doesn't fit a container goes on in the next one.
@interface NSLayoutManager : NSObject
@property(nullable, nonatomic, weak) NSTextStorage *textStorage;
@property(nullable, nonatomic, weak) id<NSLayoutManagerDelegate> delegate;
- (void)replaceTextStorage:(NSTextStorage *)newTextStorage;
@property(nonatomic, readonly) NSArray<NSTextContainer *> *textContainers;
- (void)addTextContainer:(NSTextContainer *)container;
- (void)insertTextContainer:(NSTextContainer *)container atIndex:(NSUInteger)index;
- (void)textContainerChangedGeometry:(NSTextContainer *)container;
- (void)removeTextContainerAtIndex:(NSUInteger)index;
@property(nonatomic) BOOL usesFontLeading, allowsNonContiguousLayout, showsInvisibleCharacters, showsControlCharacters, usesDefaultHyphenation, limitsLayoutForSuspiciousContents;
/// Kept and not used: a paragraph style's factor is what hyphenates.
@property(nonatomic) float hyphenationFactor;
@property(nonatomic, readonly) BOOL hasNonContiguousLayout;
@property(nonatomic, readonly) NSUInteger firstUnlaidCharacterIndex, firstUnlaidGlyphIndex;
/// Subclasses may override this to learn of edits.
- (void)processEditingForTextStorage:(NSTextStorage *)textStorage edited:(NSTextStorageEditActions)editMask range:(NSRange)newCharRange changeInLength:(NSInteger)delta invalidatedRange:(NSRange)invalidatedCharRange;
- (void)invalidateGlyphsForCharacterRange:(NSRange)charRange changeInLength:(NSInteger)delta actualCharacterRange:(nullable NSRange *)actualCharRange;
- (void)invalidateDisplayForGlyphRange:(NSRange)glyphRange;
- (void)ensureGlyphsForCharacterRange:(NSRange)charRange;
- (void)ensureGlyphsForGlyphRange:(NSRange)glyphRange;
- (void)ensureLayoutForCharacterRange:(NSRange)charRange;
- (void)ensureLayoutForGlyphRange:(NSRange)glyphRange;
- (void)ensureLayoutForBoundingRect:(CGRect)bounds inTextContainer:(NSTextContainer *)container;
- (void)setGlyphs:(const CGGlyph *)glyphs properties:(const NSGlyphProperty *)props characterIndexes:(const NSUInteger *)charIndexes font:(UIFont *)aFont forGlyphRange:(NSRange)glyphRange;
- (CGGlyph)CGGlyphAtIndex:(NSUInteger)glyphIndex isValidIndex:(nullable BOOL *)isValidIndex;
- (CGGlyph)CGGlyphAtIndex:(NSUInteger)glyphIndex;
- (BOOL)isValidGlyphIndex:(NSUInteger)glyphIndex;
/// Subclasses may hide glyphs.
- (BOOL)notShownAttributeForGlyphAtIndex:(NSUInteger)glyphIndex NS_SWIFT_NAME(notShownAttribute(forGlyphAt:));
- (NSGlyphProperty)propertyForGlyphAtIndex:(NSUInteger)glyphIndex;
- (NSUInteger)getGlyphsInRange:(NSRange)glyphRange glyphs:(nullable CGGlyph *)glyphBuffer properties:(nullable NSGlyphProperty *)props characterIndexes:(nullable NSUInteger *)charIndexBuffer bidiLevels:(nullable unsigned char *)bidiLevelBuffer;
- (nullable NSTextContainer *)textContainerForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange;
- (nullable NSTextContainer *)textContainerForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange withoutAdditionalLayout:(BOOL)flag;
- (CGRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange withoutAdditionalLayout:(BOOL)flag;
- (CGRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange withoutAdditionalLayout:(BOOL)flag;
/// The empty line after a final newline, or in empty text.
@property(nonatomic, readonly) CGRect extraLineFragmentRect, extraLineFragmentUsedRect;
@property(nullable, nonatomic, readonly) NSTextContainer *extraLineFragmentTextContainer;
- (CGSize)attachmentSizeForGlyphAtIndex:(NSUInteger)glyphIndex NS_SWIFT_NAME(attachmentSize(forGlyphAt:));
/// What the ellipsis of the line hides, or NSNotFound.
- (NSRange)truncatedGlyphRangeInLineFragmentForGlyphAtIndex:(NSUInteger)glyphIndex NS_SWIFT_NAME(truncatedGlyphRange(inLineFragmentForGlyphAt:));
- (NSRange)glyphRangeForBoundingRect:(CGRect)bounds inTextContainer:(NSTextContainer *)container;
- (NSRange)glyphRangeForBoundingRectWithoutAdditionalLayout:(CGRect)bounds inTextContainer:(NSTextContainer *)container;
- (CGFloat)fractionOfDistanceThroughGlyphForPoint:(CGPoint)point inTextContainer:(NSTextContainer *)container;
/// Override this to draw the glyphs. Positions are in the context's own coordinates, on the baseline.
- (void)showCGGlyphs:(const CGGlyph *)glyphs positions:(const CGPoint *)positions count:(NSInteger)glyphCount font:(UIFont *)font textMatrix:(CGAffineTransform)textMatrix attributes:(NSDictionary<NSAttributedStringKey, id> *)attributes inContext:(CGContextRef)CGContext;
- (void)showCGGlyphs:(const CGGlyph *)glyphs positions:(const CGPoint *)positions count:(NSUInteger)glyphCount font:(UIFont *)font matrix:(CGAffineTransform)textMatrix attributes:(NSDictionary<NSAttributedStringKey, id> *)attributes inContext:(CGContextRef)graphicsContext;
@property(nonatomic, readonly) NSUInteger numberOfGlyphs;
- (void)ensureLayoutForTextContainer:(NSTextContainer *)container;
- (void)invalidateLayoutForCharacterRange:(NSRange)charRange actualCharacterRange:(nullable NSRange *)actualCharRange;
- (void)invalidateDisplayForCharacterRange:(NSRange)charRange;
- (NSRange)glyphRangeForTextContainer:(NSTextContainer *)container;
- (NSRange)glyphRangeForCharacterRange:(NSRange)charRange actualCharacterRange:(nullable NSRange *)actualCharRange;
- (NSRange)characterRangeForGlyphRange:(NSRange)glyphRange actualGlyphRange:(nullable NSRange *)actualGlyphRange;
- (NSUInteger)glyphIndexForCharacterAtIndex:(NSUInteger)charIndex;
- (NSUInteger)characterIndexForGlyphAtIndex:(NSUInteger)glyphIndex;
- (CGRect)usedRectForTextContainer:(NSTextContainer *)container;
- (CGRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange;
- (CGRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)glyphIndex effectiveRange:(nullable NSRange *)effectiveGlyphRange;
- (CGPoint)locationForGlyphAtIndex:(NSUInteger)glyphIndex;
- (CGRect)boundingRectForGlyphRange:(NSRange)glyphRange inTextContainer:(NSTextContainer *)container;
- (NSUInteger)glyphIndexForPoint:(CGPoint)point inTextContainer:(NSTextContainer *)container;
- (NSUInteger)glyphIndexForPoint:(CGPoint)point inTextContainer:(NSTextContainer *)container fractionOfDistanceThroughGlyph:(nullable CGFloat *)partialFraction;
- (NSUInteger)characterIndexForPoint:(CGPoint)point inTextContainer:(NSTextContainer *)container fractionOfDistanceBetweenInsertionPoints:(nullable CGFloat *)partialFraction;
- (void)enumerateLineFragmentsForGlyphRange:(NSRange)glyphRange usingBlock:(void (^)(CGRect rect, CGRect usedRect, NSTextContainer *textContainer, NSRange glyphRange, BOOL *stop))block;
- (void)enumerateEnclosingRectsForGlyphRange:(NSRange)glyphRange withinSelectedGlyphRange:(NSRange)selectedRange inTextContainer:(NSTextContainer *)textContainer usingBlock:(void (^)(CGRect rect, BOOL *stop))block;
/// Backgrounds are drawn together with the glyphs; override this to draw something behind them.
- (void)drawBackgroundForGlyphRange:(NSRange)glyphsToShow atPoint:(CGPoint)origin;
- (void)drawGlyphsForGlyphRange:(NSRange)glyphsToShow atPoint:(CGPoint)origin;
@end
NS_ASSUME_NONNULL_END
