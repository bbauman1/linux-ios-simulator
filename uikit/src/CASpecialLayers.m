// CAReplicatorLayer and CATextLayer.
#import "UIKitPrivate.h"
#import "CALayerPrivate.h"

#pragma mark Copies

@implementation CAReplicatorLayer
- (NSInteger)instanceCount { return (NSInteger)[self simNumber:SR_REPLICATOR_COUNT]; }
- (void)setInstanceCount:(NSInteger)n { sr_layer_set_number(self.srLayer, SR_REPLICATOR_COUNT, n); }
- (CFTimeInterval)instanceDelay { return [self simNumber:SR_REPLICATOR_DELAY]; }
- (void)setInstanceDelay:(CFTimeInterval)d { sr_layer_set_number(self.srLayer, SR_REPLICATOR_DELAY, d); }
- (CATransform3D)instanceTransform { CATransform3D t; sr_layer_get(self.srLayer, SR_REPLICATOR_TRANSFORM, &t.m11, 16); return t; }
- (void)setInstanceTransform:(CATransform3D)t { [self simSet:SR_REPLICATOR_TRANSFORM values:&t.m11 count:16]; }
- (instancetype)init {
  if ((self = [super init])) _instanceColor = CGColorCreateSRGB(1, 1, 1, 1);
  return self;
}
- (void)dealloc { CGColorRelease(_instanceColor); }
- (void)setInstanceColor:(CGColorRef)c {
  CGColorRetain(c); CGColorRelease(_instanceColor); _instanceColor = c;
  if (c) [self simSet:SR_REPLICATOR_COLOR color:c];
  else { double white[4] = {1, 1, 1, 1}; [self simSet:SR_REPLICATOR_COLOR values:white count:4]; }
}
- (void)simSetOffset:(int)i to:(float)v {
  double o[4] = {0}; sr_layer_get(self.srLayer, SR_REPLICATOR_COLOR_OFFSET, o, 4);
  o[i] = v; [self simSet:SR_REPLICATOR_COLOR_OFFSET values:o count:4];
}
- (float)simOffset:(int)i { double o[4] = {0}; sr_layer_get(self.srLayer, SR_REPLICATOR_COLOR_OFFSET, o, 4); return o[i]; }
#define OFFSET(get, set, i) - (float)get { return [self simOffset:i]; } - (void)set:(float)v { [self simSetOffset:i to:v]; }
OFFSET(instanceRedOffset, setInstanceRedOffset, 0)
OFFSET(instanceGreenOffset, setInstanceGreenOffset, 1)
OFFSET(instanceBlueOffset, setInstanceBlueOffset, 2)
OFFSET(instanceAlphaOffset, setInstanceAlphaOffset, 3)
@end

#pragma mark Text

CATextLayerTruncationMode const kCATruncationNone = @"none", kCATruncationStart = @"start", kCATruncationEnd = @"end", kCATruncationMiddle = @"middle";
CATextLayerAlignmentMode const kCAAlignmentNatural = @"natural", kCAAlignmentLeft = @"left", kCAAlignmentRight = @"right", kCAAlignmentCenter = @"center", kCAAlignmentJustified = @"justified";

@implementation CATextLayer { id _font; }
@synthesize string = _string, fontSize = _fontSize, foregroundColor = _foregroundColor, wrapped = _wrapped, truncationMode = _truncationMode, alignmentMode = _alignmentMode;
@synthesize allowsFontSubpixelQuantization = _allowsFontSubpixelQuantization;
- (instancetype)init {
  if ((self = [super init])) {
    _font = @"Helvetica"; _fontSize = 36; _foregroundColor = CGColorCreateSRGB(1, 1, 1, 1);
    _truncationMode = kCATruncationNone; _alignmentMode = kCAAlignmentNatural;
    self.needsDisplayOnBoundsChange = YES;
  }
  return self;
}
- (void)dealloc { CGColorRelease(_foregroundColor); }
- (void)setString:(id)s { _string = [s copy]; [self setNeedsDisplay]; }
- (CFTypeRef)font { return (__bridge CFTypeRef)_font; }
- (void)setFont:(CFTypeRef)f { _font = (__bridge id)f; [self setNeedsDisplay]; }
- (id)simFont { return _font; }
- (void)setSimFont:(id)f { _font = f; [self setNeedsDisplay]; }
- (void)setFontSize:(CGFloat)s { _fontSize = s; [self setNeedsDisplay]; }
- (CGColorRef)foregroundColor { return _foregroundColor; }
- (void)setForegroundColor:(CGColorRef)c { CGColorRetain(c); CGColorRelease(_foregroundColor); _foregroundColor = c; [self setNeedsDisplay]; }
- (BOOL)isWrapped { return _wrapped; }
- (void)setWrapped:(BOOL)w { _wrapped = w; [self setNeedsDisplay]; }
- (void)setTruncationMode:(CATextLayerTruncationMode)m { _truncationMode = [m copy]; [self setNeedsDisplay]; }
- (void)setAlignmentMode:(CATextLayerAlignmentMode)m { _alignmentMode = [m copy]; [self setNeedsDisplay]; }
- (UIFont *)simDrawnFont {
  if ([_font isKindOfClass:[UIFont class]]) return [_font fontWithSize:_fontSize];
  if ([_font isKindOfClass:[NSString class]]) return [UIFont fontWithName:_font size:_fontSize] ?: [UIFont systemFontOfSize:_fontSize];
  return [UIFont systemFontOfSize:_fontSize];
}
- (NSAttributedString *)simText {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.alignment = [_alignmentMode isEqual:kCAAlignmentLeft] ? NSTextAlignmentLeft : [_alignmentMode isEqual:kCAAlignmentRight] ? NSTextAlignmentRight
    : [_alignmentMode isEqual:kCAAlignmentCenter] ? NSTextAlignmentCenter : [_alignmentMode isEqual:kCAAlignmentJustified] ? NSTextAlignmentJustified : NSTextAlignmentNatural;
  p.lineBreakMode = [_truncationMode isEqual:kCATruncationStart] ? NSLineBreakByTruncatingHead : [_truncationMode isEqual:kCATruncationEnd] ? NSLineBreakByTruncatingTail
    : [_truncationMode isEqual:kCATruncationMiddle] ? NSLineBreakByTruncatingMiddle : _wrapped ? NSLineBreakByWordWrapping : NSLineBreakByClipping;
  if (![_string isKindOfClass:[NSAttributedString class]]) {
    UIColor *c = _foregroundColor ? [UIColor colorWithCGColor:_foregroundColor] : UIColor.clearColor;
    return [[NSAttributedString alloc] initWithString:[_string description] ?: @"" attributes:@{NSFontAttributeName : [self simDrawnFont], NSForegroundColorAttributeName : c, NSParagraphStyleAttributeName : p}];
  }
  NSMutableAttributedString *s = [_string mutableCopy];
  [s enumerateAttribute:NSParagraphStyleAttributeName inRange:NSMakeRange(0, s.length) options:0 usingBlock:^(id own, NSRange r, BOOL *stop) {
    if (!own) [s addAttribute:NSParagraphStyleAttributeName value:p range:r];
  }];
  return s;
}
- (CGSize)preferredFrameSize {
  CGRect r = [[self simText] boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil];
  return CGSizeMake(ceil(r.size.width), ceil(r.size.height));
}
- (void)drawInContext:(CGContextRef)c {
  NSAttributedString *s = [self simText];
  if (!s.length) return;
  UIGraphicsPushContext(c);
  // Without wrapping, a line runs on past the layer's edge.
  CGRect b = self.bounds;
  [s drawWithRect:b options:NSStringDrawingUsesLineFragmentOrigin | (_wrapped ? NSStringDrawingTruncatesLastVisibleLine : 0) context:nil];
  UIGraphicsPopContext();
}
@end
