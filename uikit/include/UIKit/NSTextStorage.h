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
@end
@interface NSAttributedString (NSAttributedStringAttachmentConveniences)
+ (NSAttributedString *)attributedStringWithAttachment:(NSTextAttachment *)attachment;
@end

typedef NS_OPTIONS(NSUInteger, NSTextStorageEditActions) { NSTextStorageEditedAttributes = 1 << 0, NSTextStorageEditedCharacters = 1 << 1 };
@protocol NSTextStorageDelegate <NSObject>
@optional
- (void)textStorage:(NSTextStorage *)textStorage willProcessEditing:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
- (void)textStorage:(NSTextStorage *)textStorage didProcessEditing:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
@end
@interface NSTextStorage : NSMutableAttributedString
@property(nonatomic, readonly, copy) NSArray<NSLayoutManager *> *layoutManagers;
- (void)addLayoutManager:(NSLayoutManager *)aLayoutManager;
- (void)removeLayoutManager:(NSLayoutManager *)aLayoutManager;
@property(nonatomic, readonly) NSTextStorageEditActions editedMask;
@property(nonatomic, readonly) NSRange editedRange;
@property(nonatomic, readonly) NSInteger changeInLength;
@property(nullable, nonatomic, weak) id<NSTextStorageDelegate> delegate;
- (void)edited:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta;
- (void)processEditing;
@end

@interface NSTextContainer : NSObject
- (instancetype)initWithSize:(CGSize)size;
@property(nullable, nonatomic, readonly, weak) NSLayoutManager *layoutManager;
@property(nonatomic) CGSize size;
@property(nonatomic) CGFloat lineFragmentPadding;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) NSUInteger maximumNumberOfLines;
@property(nonatomic) BOOL widthTracksTextView, heightTracksTextView;
@end

/// Lays the text out in its first container only.
@interface NSLayoutManager : NSObject
@property(nullable, nonatomic, readonly, weak) NSTextStorage *textStorage;
@property(nonatomic, readonly) NSArray<NSTextContainer *> *textContainers;
- (void)addTextContainer:(NSTextContainer *)container;
- (void)removeTextContainerAtIndex:(NSUInteger)index;
@property(nonatomic) BOOL usesFontLeading, allowsNonContiguousLayout, showsInvisibleCharacters;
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
