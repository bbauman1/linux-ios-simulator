#pragma once
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
/// A picture that stands in text like an emoji. It is kept, but not drawn, and it has no description, because its data isn't read.
@interface NSAdaptiveImageGlyph : NSObject <NSCopying, NSSecureCoding>
- (instancetype)initWithImageContent:(NSData *)imageContent NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nonatomic, readonly) NSData *imageContent;
@property(nonatomic, readonly) NSString *contentIdentifier;
@property(nonatomic, readonly) NSString *contentDescription;
@end
UIKIT_EXTERN NSAttributedStringKey const NSAdaptiveImageGlyphAttributeName;
@interface NSMutableAttributedString (NSAttributedStringAttributeFixing)
/// Gives each paragraph one style and takes attachments off characters that aren't theirs. Fonts are chosen when the text is drawn.
- (void)fixAttributesInRange:(NSRange)range;
@end
@interface NSUndoManager (SIMBlocks)
/// Swift has its own, whose block gets the target with its type.
- (void)registerUndoWithTarget:(id)target handler:(void (^)(id target))undoHandler NS_SWIFT_UNAVAILABLE("Swift has its own");
@end
NS_ASSUME_NONNULL_END
