#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, NSTextAlignment) {
  NSTextAlignmentLeft = 0, NSTextAlignmentCenter = 1, NSTextAlignmentRight = 2,
  NSTextAlignmentJustified = 3, NSTextAlignmentNatural = 4,
};
typedef NS_ENUM(NSInteger, NSLineBreakMode) {
  NSLineBreakByWordWrapping, NSLineBreakByCharWrapping, NSLineBreakByClipping,
  NSLineBreakByTruncatingHead, NSLineBreakByTruncatingTail, NSLineBreakByTruncatingMiddle,
};
typedef NS_OPTIONS(NSInteger, NSUnderlineStyle) {
  NSUnderlineStyleNone = 0, NSUnderlineStyleSingle = 1, NSUnderlineStyleThick = 2, NSUnderlineStyleDouble = 9,
  NSUnderlineStylePatternSolid = 0,
  NSUnderlineStylePatternDot = 0x100, NSUnderlineStylePatternDash = 0x200, NSUnderlineStylePatternDashDot = 0x300, NSUnderlineStylePatternDashDotDot = 0x400,
  NSUnderlineStyleByWord = 0x8000,  // kept: the spaces are underlined too
};
#ifndef __swift__
// The older names.
enum {
  NSUnderlinePatternSolid = 0, NSUnderlinePatternDot = 0x100, NSUnderlinePatternDash = 0x200, NSUnderlinePatternDashDot = 0x300, NSUnderlinePatternDashDotDot = 0x400,
  NSUnderlineByWord = 0x8000,
};
#endif
typedef NS_ENUM(NSInteger, NSWritingDirection) { NSWritingDirectionNatural = -1, NSWritingDirectionLeftToRight = 0, NSWritingDirectionRightToLeft = 1 };
typedef NS_OPTIONS(NSUInteger, NSLineBreakStrategy) {
  NSLineBreakStrategyNone = 0, NSLineBreakStrategyPushOut = 1, NSLineBreakStrategyHangulWordPriority = 2, NSLineBreakStrategyStandard = 0xFFFF,
} NS_SWIFT_NAME(NSParagraphStyle.LineBreakStrategy);
UIKIT_EXTERN NSAttributedStringKey const NSFontAttributeName;             // UIFont
UIKIT_EXTERN NSAttributedStringKey const NSParagraphStyleAttributeName;   // NSParagraphStyle
UIKIT_EXTERN NSAttributedStringKey const NSForegroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSBackgroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSKernAttributeName;             // NSNumber
UIKIT_EXTERN NSAttributedStringKey const NSUnderlineStyleAttributeName;   // NSNumber
UIKIT_EXTERN NSAttributedStringKey const NSStrikethroughStyleAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSUnderlineColorAttributeName;   // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSStrikethroughColorAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSBaselineOffsetAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSShadowAttributeName;           // NSShadow
UIKIT_EXTERN NSAttributedStringKey const NSAttachmentAttributeName;       // NSTextAttachment
UIKIT_EXTERN NSAttributedStringKey const NSLinkAttributeName;             // NSURL or NSString
/// These are kept but not drawn.
UIKIT_EXTERN NSAttributedStringKey const NSLigatureAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSTrackingAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSStrokeColorAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSStrokeWidthAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSObliquenessAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSExpansionAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSTextEffectAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSWritingDirectionAttributeName;
@class UIColor;
@interface NSShadow : NSObject <NSCopying>
@property(nonatomic) CGSize shadowOffset;
@property(nonatomic) CGFloat shadowBlurRadius;
@property(nullable, nonatomic, strong) id shadowColor;  // UIColor
@end
typedef NSString *NSTextTabOptionKey NS_TYPED_ENUM NS_SWIFT_NAME(NSTextTab.OptionKey);
/// The characters that end a column, as an NSCharacterSet.
UIKIT_EXTERN NSTextTabOptionKey const NSTabColumnTerminatorsAttributeName NS_SWIFT_NAME(columnTerminators);
@interface NSTextTab : NSObject <NSCopying>
- (instancetype)initWithTextAlignment:(NSTextAlignment)alignment location:(CGFloat)location options:(NSDictionary<NSTextTabOptionKey, id> *)options;
@property(nonatomic, readonly) NSTextAlignment alignment;
@property(nonatomic, readonly) CGFloat location;
@property(nonatomic, readonly) NSDictionary<NSTextTabOptionKey, id> *options;
@end
typedef NSString *NSTextListMarkerFormat NS_TYPED_EXTENSIBLE_ENUM NS_SWIFT_NAME(NSTextList.MarkerFormat);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerBox NS_SWIFT_NAME(box);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerCheck NS_SWIFT_NAME(check);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerCircle NS_SWIFT_NAME(circle);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerDiamond NS_SWIFT_NAME(diamond);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerDisc NS_SWIFT_NAME(disc);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerHyphen NS_SWIFT_NAME(hyphen);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerSquare NS_SWIFT_NAME(square);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerLowercaseHexadecimal NS_SWIFT_NAME(lowercaseHexadecimal);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerUppercaseHexadecimal NS_SWIFT_NAME(uppercaseHexadecimal);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerOctal NS_SWIFT_NAME(octal);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerLowercaseAlpha NS_SWIFT_NAME(lowercaseAlpha);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerUppercaseAlpha NS_SWIFT_NAME(uppercaseAlpha);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerLowercaseLatin NS_SWIFT_NAME(lowercaseLatin);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerUppercaseLatin NS_SWIFT_NAME(uppercaseLatin);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerLowercaseRoman NS_SWIFT_NAME(lowercaseRoman);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerUppercaseRoman NS_SWIFT_NAME(uppercaseRoman);
UIKIT_EXTERN NSTextListMarkerFormat const NSTextListMarkerDecimal NS_SWIFT_NAME(decimal);
typedef NS_OPTIONS(NSUInteger, NSTextListOptions) { NSTextListPrependEnclosingMarker = 1 } NS_SWIFT_NAME(NSTextList.Options);
/// How the paragraphs of a list are marked. Markers are given to the app, not drawn.
@interface NSTextList : NSObject <NSCopying>
- (instancetype)initWithMarkerFormat:(NSTextListMarkerFormat)markerFormat options:(NSUInteger)options;
- (instancetype)initWithMarkerFormat:(NSTextListMarkerFormat)markerFormat options:(NSTextListOptions)options startingItemNumber:(NSInteger)startingItemNumber;
@property(readonly) NSTextListMarkerFormat markerFormat;
@property(readonly) NSTextListOptions listOptions;
@property NSInteger startingItemNumber;
@property(readonly, getter=isOrdered) BOOL ordered;
- (NSString *)markerForItemNumber:(NSInteger)itemNumber;
@end
@interface NSParagraphStyle : NSObject <NSCopying, NSMutableCopying> {
 @protected
  NSTextAlignment _alignment; NSLineBreakMode _lineBreakMode;
  CGFloat _lineSpacing, _paragraphSpacing, _lineHeightMultiple, _minimumLineHeight, _maximumLineHeight;
  CGFloat _paragraphSpacingBefore, _firstLineHeadIndent, _headIndent, _tailIndent, _defaultTabInterval;
  float _hyphenationFactor; BOOL _allowsDefaultTighteningForTruncation, _usesDefaultHyphenation;
  NSWritingDirection _baseWritingDirection; NSLineBreakStrategy _lineBreakStrategy; NSArray *_tabStops; NSArray *_textLists;
}
@property(class, nonatomic, readonly) NSParagraphStyle *defaultParagraphStyle;
/// How a language is written. Nil asks for the one the app runs in.
+ (NSWritingDirection)defaultWritingDirectionForLanguage:(nullable NSString *)languageName;
@property(nonatomic, readonly) NSTextAlignment alignment;
@property(nonatomic, readonly) NSLineBreakMode lineBreakMode;
@property(nonatomic, readonly) CGFloat lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight;
@property(nonatomic, readonly) CGFloat paragraphSpacingBefore, firstLineHeadIndent, headIndent, tailIndent, defaultTabInterval;
@property(nonatomic, readonly) NSWritingDirection baseWritingDirection;
@property(null_unspecified, nonatomic, readonly, copy) NSArray<NSTextTab *> *tabStops;  // like the mutable one's, or Swift can't override it
@property(nonatomic, readonly, copy) NSArray<NSTextList *> *textLists;
/// Kept, but words are not hyphenated.
@property(nonatomic, readonly) float hyphenationFactor;
@property(nonatomic, readonly) BOOL usesDefaultHyphenation, allowsDefaultTighteningForTruncation;
@property(nonatomic, readonly) NSLineBreakStrategy lineBreakStrategy;
@end
@interface NSMutableParagraphStyle : NSParagraphStyle
@property(nonatomic) NSTextAlignment alignment;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) CGFloat lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight;
@property(nonatomic) CGFloat paragraphSpacingBefore, firstLineHeadIndent, headIndent, tailIndent, defaultTabInterval;
@property(nonatomic) NSWritingDirection baseWritingDirection;
@property(null_resettable, nonatomic, copy) NSArray<NSTextTab *> *tabStops;
@property(nonatomic, copy) NSArray<NSTextList *> *textLists;
@property(nonatomic) float hyphenationFactor;
@property(nonatomic) BOOL usesDefaultHyphenation, allowsDefaultTighteningForTruncation;
@property(nonatomic) NSLineBreakStrategy lineBreakStrategy;
- (void)addTabStop:(NSTextTab *)tabStop;
- (void)setParagraphStyle:(NSParagraphStyle *)style;
@end

// For Swift, uikit-bridge/Sources/UIKit/Coding.swift has this
@interface NSShadow (NSTextForObjectiveC) <NSSecureCoding>
@end
@interface NSTextTab (NSTextForObjectiveC) <NSSecureCoding>
@end
@interface NSTextList (NSTextForObjectiveC) <NSSecureCoding>
@end
@interface NSParagraphStyle (NSTextForObjectiveC) <NSSecureCoding>
@end

typedef NS_OPTIONS(NSInteger, NSStringDrawingOptions) {
  NSStringDrawingUsesLineFragmentOrigin = 1 << 0, NSStringDrawingUsesFontLeading = 1 << 1, NSStringDrawingUsesDeviceMetrics = 1 << 3,
  NSStringDrawingTruncatesLastVisibleLine = 1 << 5,
};
@interface NSStringDrawingContext : NSObject
@property(nonatomic) CGFloat minimumScaleFactor;
@property(nonatomic, readonly) CGFloat actualScaleFactor;
@property(nonatomic, readonly) CGRect totalBounds;
@end
@interface NSString (NSStringDrawing)
- (CGSize)sizeWithAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes;
- (void)drawAtPoint:(CGPoint)point withAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes;
- (void)drawInRect:(CGRect)rect withAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes;
- (void)drawWithRect:(CGRect)rect options:(NSStringDrawingOptions)options attributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes context:(nullable NSStringDrawingContext *)context;
- (CGRect)boundingRectWithSize:(CGSize)size options:(NSStringDrawingOptions)options attributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes context:(nullable NSStringDrawingContext *)context;
@end
#ifndef SIM_FOUNDATION_ENUMERATES_ATTRIBUTES  // compiler/overlay/Foundation/AppleNames.h has these for code that only imports Foundation.
typedef NS_OPTIONS(NSUInteger, NSAttributedStringEnumerationOptions) {
  NSAttributedStringEnumerationReverse = 1 << 1, NSAttributedStringEnumerationLongestEffectiveRangeNotRequired = 1 << 20,
};
@interface NSAttributedString (SIMEnumeration)
/// The block may change the string's attributes, or its characters after the current range.
- (void)enumerateAttributesInRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(NSDictionary<NSAttributedStringKey, id> *attributes, NSRange range, BOOL *stop))block;
- (void)enumerateAttribute:(NSAttributedStringKey)name inRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(id _Nullable value, NSRange range, BOOL *stop))block;
@end
#endif
@interface NSAttributedString (NSStringDrawing)
- (CGSize)size;
- (void)drawAtPoint:(CGPoint)point;
- (void)drawInRect:(CGRect)rect;
- (void)drawWithRect:(CGRect)rect options:(NSStringDrawingOptions)options context:(nullable NSStringDrawingContext *)context;
- (CGRect)boundingRectWithSize:(CGSize)size options:(NSStringDrawingOptions)options context:(nullable NSStringDrawingContext *)context;
@end
// Older spellings, for Objective-C only.
typedef NSTextAlignment UITextAlignment;
#define UITextAlignmentLeft NSTextAlignmentLeft
#define UITextAlignmentCenter NSTextAlignmentCenter
#define UITextAlignmentRight NSTextAlignmentRight
typedef NSLineBreakMode UILineBreakMode;
#define UILineBreakModeWordWrap NSLineBreakByWordWrapping
#define UILineBreakModeCharacterWrap NSLineBreakByCharWrapping
#define UILineBreakModeClip NSLineBreakByClipping
#define UILineBreakModeHeadTruncation NSLineBreakByTruncatingHead
#define UILineBreakModeTailTruncation NSLineBreakByTruncatingTail
#define UILineBreakModeMiddleTruncation NSLineBreakByTruncatingMiddle
NS_ASSUME_NONNULL_END
