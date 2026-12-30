// Styled text that is typed or marked, fixing attributes, emoji-like pictures in text, and undoing with a block.
#import <objc/message.h>
#import "UIKitPrivate.h"
#import <UIKit/NSTextExtras.h>
#import <UIKit/NSTextStorage.h>

NSAttributedString *SIMStyled(NSString *s, NSDictionary *typing, NSAttributedString *looks) {
  NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithString:s attributes:typing];
  if ([looks.string isEqualToString:s])
    [looks enumerateAttributesInRange:NSMakeRange(0, s.length) options:0 usingBlock:^(NSDictionary *d, NSRange r, BOOL *stop) { [a addAttributes:d range:r]; }];
  return a;
}
NSDictionary *SIMStyling(NSAttributedString *text, NSDictionary *typing, UITextPosition *p, UITextStorageDirection d) {
  NSInteger at = p->_at - (d == UITextStorageDirectionBackward);
  NSInteger n = (NSInteger)text.length;
  if (!n) return typing;
  return [text attributesAtIndex:(NSUInteger)MAX(0, MIN(at, n - 1)) effectiveRange:NULL];
}

NSString *const NSAdaptiveImageGlyphAttributeName = @"NSAdaptiveImageGlyph";
@implementation NSAdaptiveImageGlyph
- (instancetype)initWithImageContent:(NSData *)d {
  if (!(self = [super init])) return nil;
  _imageContent = [d copy];
  // The same picture has to get the same name each time, also in the next launch.
  uint64_t h = 14695981039346656037ull;
  const uint8_t *b = d.bytes;
  for (NSUInteger i = 0; i < d.length; i++) h = (h ^ b[i]) * 1099511628211ull;
  _contentIdentifier = [NSString stringWithFormat:@"%016llx-%lu", (unsigned long long)h, (unsigned long)d.length];
  _contentDescription = @"";
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)c { return [self initWithImageContent:[c decodeObjectForKey:@"imageContent"] ?: [NSData data]]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_imageContent forKey:@"imageContent"]; }
+ (BOOL)supportsSecureCoding { return YES; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(NSAdaptiveImageGlyph *)o { return [o isKindOfClass:[NSAdaptiveImageGlyph class]] && [o.imageContent isEqual:_imageContent]; }
- (NSUInteger)hash { return _contentIdentifier.hash; }
@end

@implementation NSMutableAttributedString (NSAttributedStringAttributeFixing)
- (void)fixAttributesInRange:(NSRange)range {
  if (NSMaxRange(range) > self.length) [NSException raise:NSRangeException format:@"%@ is outside a text of %lu", NSStringFromRange(range), (unsigned long)self.length];
  // One paragraph has one paragraph style: that of its first character.
  NSString *s = self.string;
  for (NSUInteger i = range.location; i < NSMaxRange(range);) {
    NSRange p = [s paragraphRangeForRange:NSMakeRange(i, 0)];
    if (!p.length) break;
    id style = [self attribute:NSParagraphStyleAttributeName atIndex:p.location effectiveRange:NULL];
    NSRange same;
    [self attribute:NSParagraphStyleAttributeName atIndex:p.location longestEffectiveRange:&same inRange:p];
    if (!NSEqualRanges(same, p)) {
      if (style) [self addAttribute:NSParagraphStyleAttributeName value:style range:p]; else [self removeAttribute:NSParagraphStyleAttributeName range:p];
    }
    i = NSMaxRange(p);
  }
  // An attachment belongs to its own character and to nothing else.
  s = self.string;
  for (NSUInteger i = range.location; i < NSMaxRange(range);) {
    NSRange r;
    id a = [self attribute:NSAttachmentAttributeName atIndex:i longestEffectiveRange:&r inRange:range];
    if (a) for (NSUInteger k = r.location; k < NSMaxRange(r); k++) if ([s characterAtIndex:k] != NSAttachmentCharacter) [self removeAttribute:NSAttachmentAttributeName range:NSMakeRange(k, 1)];
    i = NSMaxRange(r);
  }
}
@end

@implementation NSObject (SIMUndoBlock)
- (void)simRunUndo:(void (^)(id))block { block(self); }
@end
@implementation NSUndoManager (SIMBlocks)
- (void)registerUndoWithTarget:(id)target handler:(void (^)(id))handler { [self registerUndoWithTarget:target selector:@selector(simRunUndo:) object:[handler copy]]; }
@end
