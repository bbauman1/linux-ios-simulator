// Clean-room Core Text, written from public documentation.
//
// The types are Objective-C objects underneath: a CTFont is a UIFont, a CTFontDescriptor a UIFontDescriptor and a
// CTParagraphStyle an NSParagraphStyle, so code can cast between them as on iOS.
#pragma once
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <CoreText/SFNTLayoutTypes.h>

#define CT_EXTERN CG_EXTERN
#ifndef CT_AVAILABLE
#define CT_AVAILABLE(...)
#endif

NS_ASSUME_NONNULL_BEGIN
#pragma clang arc_cf_code_audited begin

@class UIFont, UIFontDescriptor;
typedef const struct __attribute__((objc_bridge(UIFont))) __CTFont *CTFontRef;
typedef const struct __attribute__((objc_bridge(UIFontDescriptor))) __CTFontDescriptor *CTFontDescriptorRef;
typedef const struct SIM_BRIDGED __CTLine *CTLineRef;
typedef const struct SIM_BRIDGED __CTRun *CTRunRef;
typedef const struct SIM_BRIDGED __CTRunDelegate *CTRunDelegateRef;
typedef const struct SIM_BRIDGED __CTRubyAnnotation *CTRubyAnnotationRef;
typedef const struct SIM_BRIDGED __CTTypesetter *CTTypesetterRef;
typedef const struct SIM_BRIDGED __CTFramesetter *CTFramesetterRef;
typedef const struct SIM_BRIDGED __CTFrame *CTFrameRef;
typedef const struct SIM_BRIDGED __CTParagraphStyle *CTParagraphStyleRef;
typedef const struct SIM_BRIDGED __CTTextTab *CTTextTabRef;

#pragma mark String attributes
CT_EXTERN const CFStringRef kCTFontAttributeName, kCTForegroundColorAttributeName, kCTForegroundColorFromContextAttributeName,
    kCTBackgroundColorAttributeName, kCTKernAttributeName, kCTTrackingAttributeName, kCTLigatureAttributeName,
    kCTParagraphStyleAttributeName, kCTStrokeWidthAttributeName, kCTStrokeColorAttributeName, kCTUnderlineStyleAttributeName,
    kCTUnderlineColorAttributeName, kCTSuperscriptAttributeName, kCTBaselineOffsetAttributeName, kCTRunDelegateAttributeName,
    kCTLanguageAttributeName, kCTWritingDirectionAttributeName, kCTRubyAnnotationAttributeName;
typedef CF_OPTIONS(int32_t, CTUnderlineStyle) { kCTUnderlineStyleNone = 0, kCTUnderlineStyleSingle = 1, kCTUnderlineStyleThick = 2, kCTUnderlineStyleDouble = 9 };
typedef CF_OPTIONS(int32_t, CTUnderlineStyleModifiers) {
  kCTUnderlinePatternSolid = 0, kCTUnderlinePatternDot = 0x100, kCTUnderlinePatternDash = 0x200, kCTUnderlinePatternDashDot = 0x300, kCTUnderlinePatternDashDotDot = 0x400,
};

#pragma mark Fonts
typedef CF_OPTIONS(uint32_t, CTFontSymbolicTraits) {
  kCTFontTraitItalic = 1 << 0, kCTFontTraitBold = 1 << 1, kCTFontTraitExpanded = 1 << 5, kCTFontTraitCondensed = 1 << 6,
  kCTFontTraitMonoSpace = 1 << 10, kCTFontTraitVertical = 1 << 11, kCTFontTraitUIOptimized = 1 << 12, kCTFontTraitColorGlyphs = 1 << 13,
  kCTFontItalicTrait = kCTFontTraitItalic, kCTFontBoldTrait = kCTFontTraitBold, kCTFontMonoSpaceTrait = kCTFontTraitMonoSpace,
  kCTFontColorGlyphsTrait = kCTFontTraitColorGlyphs,
};
typedef CF_ENUM(uint32_t, CTFontOrientation) { kCTFontOrientationDefault = 0, kCTFontOrientationHorizontal = 1, kCTFontOrientationVertical = 2 };
typedef CF_ENUM(uint32_t, CTFontUIFontType) {
  kCTFontUIFontUser = 0, kCTFontUIFontUserFixedPitch = 1, kCTFontUIFontSystem = 2, kCTFontUIFontEmphasizedSystem = 3,
  kCTFontUIFontSmallSystem = 4, kCTFontUIFontSmallEmphasizedSystem = 5, kCTFontUIFontMiniSystem = 6, kCTFontUIFontMiniEmphasizedSystem = 7,
  kCTFontUIFontLabel = 10,
};
typedef CF_OPTIONS(CFOptionFlags, CTFontOptions) { kCTFontOptionsDefault = 0, kCTFontOptionsPreventAutoActivation = 1 << 0, kCTFontOptionsPreferSystemFont = 1 << 2 };
CT_EXTERN const CFStringRef kCTFontNameAttribute, kCTFontFamilyNameAttribute, kCTFontStyleNameAttribute, kCTFontSizeAttribute,
    kCTFontTraitsAttribute, kCTFontFeatureSettingsAttribute, kCTFontSymbolicTrait, kCTFontWeightTrait, kCTFontWidthTrait, kCTFontSlantTrait,
    kCTFontFeatureTypeIdentifierKey, kCTFontFeatureSelectorIdentifierKey, kCTFontOpenTypeFeatureTag, kCTFontOpenTypeFeatureValue,
    kCTFontFamilyNameKey, kCTFontFullNameKey, kCTFontPostScriptNameKey, kCTFontStyleNameKey;

/// An unknown name gives the system font, as Core Text always returns some font.
CT_EXTERN CTFontRef CTFontCreateWithName(CFStringRef name, CGFloat size, const CGAffineTransform *_Nullable matrix);
CT_EXTERN CTFontRef CTFontCreateWithNameAndOptions(CFStringRef name, CGFloat size, const CGAffineTransform *_Nullable matrix, CTFontOptions options);
CT_EXTERN CTFontRef CTFontCreateWithFontDescriptor(CTFontDescriptorRef descriptor, CGFloat size, const CGAffineTransform *_Nullable matrix);
CT_EXTERN CTFontRef CTFontCreateWithFontDescriptorAndOptions(CTFontDescriptorRef descriptor, CGFloat size, const CGAffineTransform *_Nullable matrix, CTFontOptions options);
CT_EXTERN CTFontRef _Nullable CTFontCreateUIFontForLanguage(CTFontUIFontType type, CGFloat size, CFStringRef _Nullable language);
CT_EXTERN CTFontRef CTFontCreateCopyWithAttributes(CTFontRef font, CGFloat size, const CGAffineTransform *_Nullable matrix, CTFontDescriptorRef _Nullable attributes);
CT_EXTERN CTFontRef _Nullable CTFontCreateCopyWithSymbolicTraits(CTFontRef font, CGFloat size, const CGAffineTransform *_Nullable matrix, CTFontSymbolicTraits value, CTFontSymbolicTraits mask);
/// The font that draws the range when `current` lacks its characters, or else `current`.
#ifndef __swift__  // Swift's Core Graphics has a class of its own.
/// A font file, or a font's name. It is here because Core Text registers it and draws with it.
typedef struct SIM_BRIDGED CGFont *CGFontRef;
/// NULL if the data isn't a TrueType or OpenType font.
CT_EXTERN CGFontRef _Nullable CGFontCreateWithDataProvider(CGDataProviderRef _Nullable provider);
CT_EXTERN CGFontRef _Nullable CGFontCreateWithFontName(CFStringRef _Nullable name);
CT_EXTERN CFStringRef _Nullable CGFontCopyPostScriptName(CGFontRef _Nullable font);
CT_EXTERN CGFontRef _Nullable CGFontRetain(CGFontRef _Nullable font) CF_RETURNS_RETAINED;
CT_EXTERN void CGFontRelease(CGFontRef _Nullable font);
/// Unlike on iOS, the font can also be found by its name from then on.
CT_EXTERN CTFontRef CTFontCreateWithGraphicsFont(CGFontRef font, CGFloat size, const CGAffineTransform *_Nullable matrix, CTFontDescriptorRef _Nullable attributes);
CT_EXTERN bool CTFontManagerRegisterGraphicsFont(CGFontRef font, CFErrorRef _Nullable *_Nullable error);
#endif
CT_EXTERN CTFontRef CTFontCreateForString(CTFontRef current, CFStringRef string, CFRange range);
CT_EXTERN CGFloat CTFontGetSize(CTFontRef font);
CT_EXTERN CGAffineTransform CTFontGetMatrix(CTFontRef font);
CT_EXTERN CTFontSymbolicTraits CTFontGetSymbolicTraits(CTFontRef font);
CT_EXTERN CFDictionaryRef CTFontCopyTraits(CTFontRef font);
CT_EXTERN CTFontDescriptorRef CTFontCopyFontDescriptor(CTFontRef font);
CT_EXTERN CFTypeRef _Nullable CTFontCopyAttribute(CTFontRef font, CFStringRef attribute);
CT_EXTERN CFStringRef CTFontCopyPostScriptName(CTFontRef font);
CT_EXTERN CFStringRef CTFontCopyFamilyName(CTFontRef font);
CT_EXTERN CFStringRef CTFontCopyFullName(CTFontRef font);
CT_EXTERN CFStringRef CTFontCopyDisplayName(CTFontRef font);
CT_EXTERN CFStringRef _Nullable CTFontCopyName(CTFontRef font, CFStringRef key);
CT_EXTERN CGFloat CTFontGetAscent(CTFontRef font);
CT_EXTERN CGFloat CTFontGetDescent(CTFontRef font);
CT_EXTERN CGFloat CTFontGetLeading(CTFontRef font);
CT_EXTERN CGFloat CTFontGetCapHeight(CTFontRef font);
CT_EXTERN CGFloat CTFontGetXHeight(CTFontRef font);
CT_EXTERN CGFloat CTFontGetUnderlinePosition(CTFontRef font);
CT_EXTERN CGFloat CTFontGetUnderlineThickness(CTFontRef font);
CT_EXTERN bool CTFontGetGlyphsForCharacters(CTFontRef font, const UniChar *characters, CGGlyph *glyphs, CFIndex count);
CT_EXTERN CGRect CTFontGetBoundingRectsForGlyphs(CTFontRef font, CTFontOrientation orientation, const CGGlyph *glyphs, CGRect *_Nullable rects, CFIndex count);
CT_EXTERN double CTFontGetAdvancesForGlyphs(CTFontRef font, CTFontOrientation orientation, const CGGlyph *glyphs, CGSize *_Nullable advances, CFIndex count);
CT_EXTERN CGPathRef _Nullable CTFontCreatePathForGlyph(CTFontRef font, CGGlyph glyph, const CGAffineTransform *_Nullable matrix);
CT_EXTERN void CTFontDrawGlyphs(CTFontRef font, const CGGlyph *glyphs, const CGPoint *positions, size_t count, CGContextRef context);

CT_EXTERN CTFontDescriptorRef CTFontDescriptorCreateWithNameAndSize(CFStringRef name, CGFloat size);
CT_EXTERN CTFontDescriptorRef CTFontDescriptorCreateWithAttributes(CFDictionaryRef attributes);
CT_EXTERN CTFontDescriptorRef CTFontDescriptorCreateCopyWithAttributes(CTFontDescriptorRef original, CFDictionaryRef attributes);
CT_EXTERN CFDictionaryRef CTFontDescriptorCopyAttributes(CTFontDescriptorRef descriptor);
CT_EXTERN CFTypeRef _Nullable CTFontDescriptorCopyAttribute(CTFontDescriptorRef descriptor, CFStringRef attribute);

typedef CF_ENUM(uint32_t, CTFontManagerScope) { kCTFontManagerScopeNone = 0, kCTFontManagerScopeProcess = 1, kCTFontManagerScopePersistent = 2, kCTFontManagerScopeSession = 3 };
CT_EXTERN bool CTFontManagerRegisterFontsForURL(CFURLRef url, CTFontManagerScope scope, CFErrorRef _Nullable *_Nullable error);

#pragma mark Paragraph styles
typedef CF_ENUM(uint8_t, CTTextAlignment) {
  kCTTextAlignmentLeft = 0, kCTTextAlignmentRight = 1, kCTTextAlignmentCenter = 2, kCTTextAlignmentJustified = 3, kCTTextAlignmentNatural = 4,
  kCTLeftTextAlignment = 0, kCTRightTextAlignment = 1, kCTCenterTextAlignment = 2, kCTJustifiedTextAlignment = 3, kCTNaturalTextAlignment = 4,
};
typedef CF_ENUM(uint8_t, CTLineBreakMode) {
  kCTLineBreakByWordWrapping = 0, kCTLineBreakByCharWrapping = 1, kCTLineBreakByClipping = 2, kCTLineBreakByTruncatingHead = 3,
  kCTLineBreakByTruncatingTail = 4, kCTLineBreakByTruncatingMiddle = 5,
};
typedef CF_ENUM(int8_t, CTWritingDirection) { kCTWritingDirectionNatural = -1, kCTWritingDirectionLeftToRight = 0, kCTWritingDirectionRightToLeft = 1 };
typedef CF_ENUM(uint32_t, CTParagraphStyleSpecifier) {
  kCTParagraphStyleSpecifierAlignment = 0, kCTParagraphStyleSpecifierFirstLineHeadIndent = 1, kCTParagraphStyleSpecifierHeadIndent = 2,
  kCTParagraphStyleSpecifierTailIndent = 3, kCTParagraphStyleSpecifierTabStops = 4, kCTParagraphStyleSpecifierDefaultTabInterval = 5,
  kCTParagraphStyleSpecifierLineBreakMode = 6, kCTParagraphStyleSpecifierLineHeightMultiple = 7, kCTParagraphStyleSpecifierMaximumLineHeight = 8,
  kCTParagraphStyleSpecifierMinimumLineHeight = 9, kCTParagraphStyleSpecifierLineSpacing = 10, kCTParagraphStyleSpecifierParagraphSpacing = 11,
  kCTParagraphStyleSpecifierParagraphSpacingBefore = 12, kCTParagraphStyleSpecifierBaseWritingDirection = 13,
  kCTParagraphStyleSpecifierMaximumLineSpacing = 14, kCTParagraphStyleSpecifierMinimumLineSpacing = 15,
  kCTParagraphStyleSpecifierLineSpacingAdjustment = 16, kCTParagraphStyleSpecifierLineBoundsOptions = 17, kCTParagraphStyleSpecifierCount,
};
typedef struct CTParagraphStyleSetting { CTParagraphStyleSpecifier spec; size_t valueSize; const void *value; } CTParagraphStyleSetting;
CT_EXTERN CTParagraphStyleRef CTParagraphStyleCreate(const CTParagraphStyleSetting *_Nullable settings, size_t count);
CT_EXTERN CTParagraphStyleRef CTParagraphStyleCreateCopy(CTParagraphStyleRef style);
CT_EXTERN bool CTParagraphStyleGetValueForSpecifier(CTParagraphStyleRef style, CTParagraphStyleSpecifier spec, size_t size, void *value);
CT_EXTERN CTTextTabRef CTTextTabCreate(CTTextAlignment alignment, double location, CFDictionaryRef _Nullable options);
CT_EXTERN CTTextAlignment CTTextTabGetAlignment(CTTextTabRef tab);
CT_EXTERN double CTTextTabGetLocation(CTTextTabRef tab);

#pragma mark Run delegates
typedef void (*CTRunDelegateDeallocateCallback)(void *refCon);
typedef CGFloat (*CTRunDelegateGetAscentCallback)(void *refCon);
typedef CGFloat (*CTRunDelegateGetDescentCallback)(void *refCon);
typedef CGFloat (*CTRunDelegateGetWidthCallback)(void *refCon);
typedef struct {
  CFIndex version;
  CTRunDelegateDeallocateCallback dealloc;
  CTRunDelegateGetAscentCallback getAscent;
  CTRunDelegateGetDescentCallback getDescent;
  CTRunDelegateGetWidthCallback getWidth;
} CTRunDelegateCallbacks;
enum { kCTRunDelegateVersion1 = 1, kCTRunDelegateCurrentVersion = kCTRunDelegateVersion1 };
CT_EXTERN CTRunDelegateRef _Nullable CTRunDelegateCreate(const CTRunDelegateCallbacks *callbacks, void *_Nullable refCon);
CT_EXTERN void *_Nullable CTRunDelegateGetRefCon(CTRunDelegateRef delegate);

#pragma mark Ruby: small text beside other text that says how to read it
typedef CF_ENUM(uint8_t, CTRubyAlignment) {
  kCTRubyAlignmentInvalid = (uint8_t)-1, kCTRubyAlignmentAuto = 0, kCTRubyAlignmentStart = 1, kCTRubyAlignmentCenter = 2, kCTRubyAlignmentEnd = 3,
  kCTRubyAlignmentDistributeLetter = 4, kCTRubyAlignmentDistributeSpace = 5, kCTRubyAlignmentLineEdge = 6,
};
typedef CF_ENUM(uint8_t, CTRubyOverhang) { kCTRubyOverhangInvalid = (uint8_t)-1, kCTRubyOverhangAuto = 0, kCTRubyOverhangStart = 1, kCTRubyOverhangEnd = 2, kCTRubyOverhangNone = 3 };
typedef CF_ENUM(uint8_t, CTRubyPosition) { kCTRubyPositionBefore = 0, kCTRubyPositionAfter = 1, kCTRubyPositionInterCharacter = 2, kCTRubyPositionInline = 3, kCTRubyPositionCount };
CT_EXTERN const CFStringRef kCTRubyAnnotationSizeFactorAttributeName, kCTRubyAnnotationScaleToFitAttributeName;
/// `text` has room for one string for each position before kCTRubyPositionCount.
CT_EXTERN CTRubyAnnotationRef CTRubyAnnotationCreate(CTRubyAlignment alignment, CTRubyOverhang overhang, CGFloat sizeFactor, CFStringRef _Nullable text[_Nonnull]);
CT_EXTERN CTRubyAnnotationRef CTRubyAnnotationCreateWithAttributes(CTRubyAlignment alignment, CTRubyOverhang overhang, CTRubyPosition position, CFStringRef string, CFDictionaryRef attributes);
CT_EXTERN CTRubyAnnotationRef CTRubyAnnotationCreateCopy(CTRubyAnnotationRef annotation);
CT_EXTERN CTRubyAlignment CTRubyAnnotationGetAlignment(CTRubyAnnotationRef annotation);
CT_EXTERN CTRubyOverhang CTRubyAnnotationGetOverhang(CTRubyAnnotationRef annotation);
CT_EXTERN CGFloat CTRubyAnnotationGetSizeFactor(CTRubyAnnotationRef annotation);
CT_EXTERN CFStringRef _Nullable CTRubyAnnotationGetTextForPosition(CTRubyAnnotationRef annotation, CTRubyPosition position);

#pragma mark Runs
typedef CF_OPTIONS(uint32_t, CTRunStatus) { kCTRunStatusNoStatus = 0, kCTRunStatusRightToLeft = 1 << 0, kCTRunStatusNonMonotonic = 1 << 1, kCTRunStatusHasNonIdentityMatrix = 1 << 2 };
CT_EXTERN CFIndex CTRunGetGlyphCount(CTRunRef run);
CT_EXTERN CFDictionaryRef CTRunGetAttributes(CTRunRef run);
CT_EXTERN CTRunStatus CTRunGetStatus(CTRunRef run);
/// Characters without a glyph of their own, such as newlines and those with a run delegate, have glyph 0xFFFF.
CT_EXTERN const CGGlyph *_Nullable CTRunGetGlyphsPtr(CTRunRef run);
CT_EXTERN void CTRunGetGlyphs(CTRunRef run, CFRange range, CGGlyph *buffer);
CT_EXTERN const CGPoint *_Nullable CTRunGetPositionsPtr(CTRunRef run);
CT_EXTERN void CTRunGetPositions(CTRunRef run, CFRange range, CGPoint *buffer);
CT_EXTERN const CGSize *_Nullable CTRunGetAdvancesPtr(CTRunRef run);
CT_EXTERN void CTRunGetAdvances(CTRunRef run, CFRange range, CGSize *buffer);
CT_EXTERN const CFIndex *_Nullable CTRunGetStringIndicesPtr(CTRunRef run);
CT_EXTERN void CTRunGetStringIndices(CTRunRef run, CFRange range, CFIndex *buffer);
CT_EXTERN CFRange CTRunGetStringRange(CTRunRef run);
CT_EXTERN double CTRunGetTypographicBounds(CTRunRef run, CFRange range, CGFloat *_Nullable ascent, CGFloat *_Nullable descent, CGFloat *_Nullable leading);
CT_EXTERN CGRect CTRunGetImageBounds(CTRunRef run, CGContextRef _Nullable context, CFRange range);
CT_EXTERN CGAffineTransform CTRunGetTextMatrix(CTRunRef run);
CT_EXTERN void CTRunDraw(CTRunRef run, CGContextRef context, CFRange range);

#pragma mark Lines
typedef CF_ENUM(uint32_t, CTLineTruncationType) { kCTLineTruncationStart = 0, kCTLineTruncationEnd = 1, kCTLineTruncationMiddle = 2 };
typedef CF_OPTIONS(CFOptionFlags, CTLineBoundsOptions) {
  kCTLineBoundsExcludeTypographicLeading = 1 << 0, kCTLineBoundsExcludeTypographicShifts = 1 << 1, kCTLineBoundsUseHangingPunctuation = 1 << 2,
  kCTLineBoundsUseGlyphPathBounds = 1 << 3, kCTLineBoundsUseOpticalBounds = 1 << 4, kCTLineBoundsIncludeLanguageExtents = 1 << 5,
};
CT_EXTERN CTLineRef CTLineCreateWithAttributedString(CFAttributedStringRef string);
CT_EXTERN CTLineRef _Nullable CTLineCreateTruncatedLine(CTLineRef line, double width, CTLineTruncationType type, CTLineRef _Nullable token);
CT_EXTERN CTLineRef _Nullable CTLineCreateJustifiedLine(CTLineRef line, CGFloat factor, double width);
CT_EXTERN CFIndex CTLineGetGlyphCount(CTLineRef line);
CT_EXTERN CFArrayRef CTLineGetGlyphRuns(CTLineRef line);
CT_EXTERN CFRange CTLineGetStringRange(CTLineRef line);
CT_EXTERN double CTLineGetPenOffsetForFlush(CTLineRef line, CGFloat flush, double width);
CT_EXTERN void CTLineDraw(CTLineRef line, CGContextRef context);
CT_EXTERN double CTLineGetTypographicBounds(CTLineRef line, CGFloat *_Nullable ascent, CGFloat *_Nullable descent, CGFloat *_Nullable leading);
CT_EXTERN CGRect CTLineGetBoundsWithOptions(CTLineRef line, CTLineBoundsOptions options);
CT_EXTERN double CTLineGetTrailingWhitespaceWidth(CTLineRef line);
CT_EXTERN CGRect CTLineGetImageBounds(CTLineRef line, CGContextRef _Nullable context);
CT_EXTERN CFIndex CTLineGetStringIndexForPosition(CTLineRef line, CGPoint position);
CT_EXTERN CGFloat CTLineGetOffsetForStringIndex(CTLineRef line, CFIndex index, CGFloat *_Nullable secondaryOffset);
#if __has_feature(blocks)
CT_EXTERN void CTLineEnumerateCaretOffsets(CTLineRef line, void (NS_NOESCAPE ^block)(double offset, CFIndex index, bool leadingEdge, bool *stop));
#endif

#pragma mark Typesetters
CT_EXTERN CTTypesetterRef CTTypesetterCreateWithAttributedString(CFAttributedStringRef string);
CT_EXTERN CTTypesetterRef _Nullable CTTypesetterCreateWithAttributedStringAndOptions(CFAttributedStringRef string, CFDictionaryRef _Nullable options);
CT_EXTERN CTLineRef CTTypesetterCreateLineWithOffset(CTTypesetterRef typesetter, CFRange range, double offset);
CT_EXTERN CTLineRef CTTypesetterCreateLine(CTTypesetterRef typesetter, CFRange range);
CT_EXTERN CFIndex CTTypesetterSuggestLineBreakWithOffset(CTTypesetterRef typesetter, CFIndex start, double width, double offset);
CT_EXTERN CFIndex CTTypesetterSuggestLineBreak(CTTypesetterRef typesetter, CFIndex start, double width);
CT_EXTERN CFIndex CTTypesetterSuggestClusterBreakWithOffset(CTTypesetterRef typesetter, CFIndex start, double width, double offset);
CT_EXTERN CFIndex CTTypesetterSuggestClusterBreak(CTTypesetterRef typesetter, CFIndex start, double width);

#pragma mark Frames
/// Text always fills the bounding box of the path, from the top down.
CT_EXTERN CTFramesetterRef CTFramesetterCreateWithAttributedString(CFAttributedStringRef string);
CT_EXTERN CTFramesetterRef CTFramesetterCreateWithTypesetter(CTTypesetterRef typesetter);
CT_EXTERN CTTypesetterRef CTFramesetterGetTypesetter(CTFramesetterRef framesetter);
CT_EXTERN CTFrameRef CTFramesetterCreateFrame(CTFramesetterRef framesetter, CFRange range, CGPathRef path, CFDictionaryRef _Nullable attributes);
CT_EXTERN CGSize CTFramesetterSuggestFrameSizeWithConstraints(CTFramesetterRef framesetter, CFRange range, CFDictionaryRef _Nullable attributes, CGSize constraints, CFRange *_Nullable fit);
CT_EXTERN CFRange CTFrameGetStringRange(CTFrameRef frame);
CT_EXTERN CFRange CTFrameGetVisibleStringRange(CTFrameRef frame);
CT_EXTERN CGPathRef CTFrameGetPath(CTFrameRef frame);
CT_EXTERN CFDictionaryRef _Nullable CTFrameGetFrameAttributes(CTFrameRef frame);
CT_EXTERN CFArrayRef CTFrameGetLines(CTFrameRef frame);
CT_EXTERN void CTFrameGetLineOrigins(CTFrameRef frame, CFRange range, CGPoint *origins);
CT_EXTERN void CTFrameDraw(CTFrameRef frame, CGContextRef context);

#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
