#pragma once
#import <UIKit/NSText.h>
// Attributed strings from HTML, RTF and plain text, and back. Swift has its own names for these in the bridge's Documents code.
NS_ASSUME_NONNULL_BEGIN
typedef NSString *NSAttributedStringDocumentType NS_TYPED_EXTENSIBLE_ENUM NS_SWIFT_NAME(NSAttributedString.DocumentType);
typedef NSString *NSAttributedStringDocumentAttributeKey NS_TYPED_EXTENSIBLE_ENUM NS_SWIFT_NAME(NSAttributedString.DocumentAttributeKey);
typedef NSString *NSAttributedStringDocumentReadingOptionKey NS_TYPED_EXTENSIBLE_ENUM NS_SWIFT_NAME(NSAttributedString.DocumentReadingOptionKey);
/// RTFD, with pictures beside the text, is neither read nor written.
UIKIT_EXTERN NSAttributedStringDocumentType const NSPlainTextDocumentType NS_SWIFT_NAME(plain);
UIKIT_EXTERN NSAttributedStringDocumentType const NSRTFTextDocumentType NS_SWIFT_NAME(rtf);
UIKIT_EXTERN NSAttributedStringDocumentType const NSRTFDTextDocumentType NS_SWIFT_NAME(rtfd);
UIKIT_EXTERN NSAttributedStringDocumentType const NSHTMLTextDocumentType NS_SWIFT_NAME(html);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSDocumentTypeDocumentAttribute NS_SWIFT_NAME(documentType);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSCharacterEncodingDocumentAttribute NS_SWIFT_NAME(characterEncoding);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSDefaultAttributesDocumentAttribute NS_SWIFT_NAME(defaultAttributes);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSPaperSizeDocumentAttribute NS_SWIFT_NAME(paperSize);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSPaperMarginDocumentAttribute NS_SWIFT_NAME(paperMargin);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSViewSizeDocumentAttribute NS_SWIFT_NAME(viewSize);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSViewZoomDocumentAttribute NS_SWIFT_NAME(viewZoom);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSViewModeDocumentAttribute NS_SWIFT_NAME(viewMode);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSReadOnlyDocumentAttribute NS_SWIFT_NAME(readOnly);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSBackgroundColorDocumentAttribute NS_SWIFT_NAME(backgroundColor);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSHyphenationFactorDocumentAttribute NS_SWIFT_NAME(hyphenationFactor);
UIKIT_EXTERN NSAttributedStringDocumentAttributeKey const NSDefaultTabIntervalDocumentAttribute NS_SWIFT_NAME(defaultTabInterval);
UIKIT_EXTERN NSAttributedStringDocumentReadingOptionKey const NSDocumentTypeDocumentOption NS_SWIFT_NAME(documentType);
UIKIT_EXTERN NSAttributedStringDocumentReadingOptionKey const NSDefaultAttributesDocumentOption NS_SWIFT_NAME(defaultAttributes);
UIKIT_EXTERN NSAttributedStringDocumentReadingOptionKey const NSCharacterEncodingDocumentOption NS_SWIFT_NAME(characterEncoding);
@interface NSAttributedString (NSAttributedStringDocumentFormats)
/// Without a type the first characters decide. HTML without an encoding is read as Windows Latin 1, as iOS does, unless the page names one.
- (nullable instancetype)initWithData:(NSData *)data options:(NSDictionary<NSAttributedStringDocumentReadingOptionKey, id> *)options documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> *_Nullable *_Nullable)documentAttributes error:(NSError **)error;
- (nullable instancetype)initWithURL:(NSURL *)url options:(NSDictionary<NSAttributedStringDocumentReadingOptionKey, id> *)options documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> *_Nullable *_Nullable)documentAttributes error:(NSError **)error;
- (nullable NSData *)dataFromRange:(NSRange)range documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> *)documentAttributes error:(NSError **)error;
@end
@interface NSMutableAttributedString (NSMutableAttributedStringDocumentFormats)
- (BOOL)readFromData:(NSData *)data options:(NSDictionary<NSAttributedStringDocumentReadingOptionKey, id> *)options documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> *_Nullable *_Nullable)documentAttributes error:(NSError **)error;
- (BOOL)readFromURL:(NSURL *)url options:(NSDictionary<NSAttributedStringDocumentReadingOptionKey, id> *)options documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> *_Nullable *_Nullable)documentAttributes error:(NSError **)error;
@end
NS_ASSUME_NONNULL_END
