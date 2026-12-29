#import "UIKitPrivate.h"
#import <UIKit/UIStringDrawing.h>

extern SrColor SIMLastFillColor(void);
static UIColor *Fill(void) { SrColor c = SIMLastFillColor(); return c.a > 0 ? [UIColor colorWithRed:c.r green:c.g blue:c.b alpha:c.a] : nil; }
static NSDictionary *With(UIFont *f, NSLineBreakMode m, NSTextAlignment a) {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.lineBreakMode = m; p.alignment = a;
  // These draw in the context's own colour.
  UIColor *ink = UIGraphicsGetCurrentContext() ? Fill() : nil;
  NSMutableDictionary *d = [@{NSFontAttributeName : f, NSParagraphStyleAttributeName : p} mutableCopy];
  if (ink) d[NSForegroundColorAttributeName] = ink;
  return d;
}
static CGSize Up(CGSize s) { return CGSizeMake(ceil(s.width), ceil(s.height)); }
@implementation NSString (UIStringDrawing)
- (CGSize)sizeWithFont:(UIFont *)f { return f ? Up([self sizeWithAttributes:@{NSFontAttributeName : f}]) : CGSizeZero; }
- (CGSize)sizeWithFont:(UIFont *)f forWidth:(CGFloat)w lineBreakMode:(NSLineBreakMode)m { CGSize s = [self sizeWithFont:f]; s.width = MIN(s.width, w); return s; }
- (CGSize)sizeWithFont:(UIFont *)f constrainedToSize:(CGSize)s { return [self sizeWithFont:f constrainedToSize:s lineBreakMode:NSLineBreakByWordWrapping]; }
- (CGSize)sizeWithFont:(UIFont *)f constrainedToSize:(CGSize)s lineBreakMode:(NSLineBreakMode)m {
  if (!f || !self.length) return CGSizeZero;
  // Only the modes that wrap make more than one line of a paragraph here; with the others the text has one line of the given width.
  CGSize r = [self boundingRectWithSize:s options:NSStringDrawingUsesLineFragmentOrigin attributes:With(f, m == NSLineBreakByCharWrapping ? m : NSLineBreakByWordWrapping, NSTextAlignmentLeft) context:nil].size;
  return CGSizeMake(MIN(ceil(r.width), s.width), MIN(ceil(r.height), s.height));
}
- (CGSize)drawAtPoint:(CGPoint)p withFont:(UIFont *)f { [self drawAtPoint:p withAttributes:With(f, NSLineBreakByWordWrapping, NSTextAlignmentLeft)]; return [self sizeWithFont:f]; }
- (CGSize)drawInRect:(CGRect)r withFont:(UIFont *)f { return [self drawInRect:r withFont:f lineBreakMode:NSLineBreakByWordWrapping alignment:NSTextAlignmentLeft]; }
- (CGSize)drawInRect:(CGRect)r withFont:(UIFont *)f lineBreakMode:(NSLineBreakMode)m { return [self drawInRect:r withFont:f lineBreakMode:m alignment:NSTextAlignmentLeft]; }
- (CGSize)drawInRect:(CGRect)r withFont:(UIFont *)f lineBreakMode:(NSLineBreakMode)m alignment:(NSTextAlignment)a {
  [self drawInRect:r withAttributes:With(f, m, a)];
  return [self sizeWithFont:f constrainedToSize:r.size lineBreakMode:m];
}
@end

@implementation NSCoder (UIGeometryKeyedCoding)
#define CODE(type, name, key, n) \
  - (void)encode##name:(type)v forKey:(NSString *)k { NSMutableArray *a = [NSMutableArray new]; const CGFloat *p = (const CGFloat *)&v; for (int i = 0; i < n; i++) [a addObject:@(p[i])]; [self encodeObject:a forKey:k]; } \
  - (type)decode##key:(NSString *)k { type v; memset(&v, 0, sizeof v); NSArray *a = [self decodeObjectForKey:k]; CGFloat *p = (CGFloat *)&v; if ([a isKindOfClass:[NSArray class]] && a.count == n) for (int i = 0; i < n; i++) p[i] = [a[i] doubleValue]; return v; }
CODE(CGPoint, CGPoint, CGPointForKey, 2) CODE(CGSize, CGSize, CGSizeForKey, 2) CODE(CGRect, CGRect, CGRectForKey, 4) CODE(CGAffineTransform, CGAffineTransform, CGAffineTransformForKey, 6) CODE(UIEdgeInsets, UIEdgeInsets, UIEdgeInsetsForKey, 4)
@end
