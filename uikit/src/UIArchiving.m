#import <UIKit/UIKit.h>

// Colors and fonts in archives. The keys are those of uikit-bridge/Sources/UIKit/Coding.swift, so each can read what the other wrote.
@implementation UIColor (UIColorForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c {
  for (NSString *mode in @[ @"light", @"dark" ]) {
    CGFloat v[4] = {0};
    UIUserInterfaceStyle style = [mode isEqual:@"dark"] ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
    [[self resolvedColorWithTraitCollection:[UITraitCollection traitCollectionWithUserInterfaceStyle:style]] getRed:v green:v + 1 blue:v + 2 alpha:v + 3];
    for (int i = 0; i < 4; i++) [c encodeDouble:v[i] forKey:[NSString stringWithFormat:@"%@.%c", mode, "rgba"[i]]];
  }
}
- (instancetype)initWithCoder:(NSCoder *)c {
  if (![c containsValueForKey:@"light.r"]) return nil;
  UIColor *colors[2];
  for (int k = 0; k < 2; k++) {
    CGFloat v[4];
    for (int i = 0; i < 4; i++) v[i] = [c decodeDoubleForKey:[NSString stringWithFormat:@"%@.%c", k ? @"dark" : @"light", "rgba"[i]]];
    colors[k] = [UIColor colorWithRed:v[0] green:v[1] blue:v[2] alpha:v[3]];
  }
  UIColor *light = colors[0], *dark = colors[1];
  return (id)([light isEqual:dark] ? light : [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light; }]);
}
@end

@implementation UIFont (UIFontForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c {
  UIFontDescriptor *d = self.fontDescriptor;
  [c encodeObject:self.fontName forKey:@"name"];
  [c encodeObject:self.familyName forKey:@"family"];
  [c encodeDouble:self.pointSize forKey:@"size"];
  [c encodeInteger:d.symbolicTraits forKey:@"traits"];
  NSNumber *weight = [d objectForKey:UIFontDescriptorTraitsAttribute][UIFontWeightTrait];
  if (weight) [c encodeDouble:weight.doubleValue forKey:@"weight"];
}
- (instancetype)initWithCoder:(NSCoder *)c {
  UIFontDescriptor *d = [[UIFontDescriptor alloc] initWithCoder:c];
  return d ? (id)[UIFont fontWithDescriptor:d size:0] : nil;
}
@end

@implementation UIFontDescriptor (UIFontForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c { [[UIFont fontWithDescriptor:self size:0] encodeWithCoder:c]; }
- (instancetype)initWithCoder:(NSCoder *)c {
  NSString *name = [c decodeObjectOfClass:NSString.class forKey:@"name"], *family = [c decodeObjectOfClass:NSString.class forKey:@"family"];
  if (!name || !family) return nil;
  CGFloat size = [c decodeDoubleForKey:@"size"];
  if (![family hasPrefix:@"."]) return (id)[UIFontDescriptor fontDescriptorWithName:name size:size];
  // System fonts have names that apps can't ask for.
  UIFontDescriptor *d = [UIFont systemFontOfSize:size weight:[c containsValueForKey:@"weight"] ? [c decodeDoubleForKey:@"weight"] : UIFontWeightRegular].fontDescriptor;
  return (id)([d fontDescriptorWithSymbolicTraits:(UIFontDescriptorSymbolicTraits)[c decodeIntegerForKey:@"traits"]] ?: d);
}
@end

@implementation NSTextAttachment (NSTextAttachmentForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c {
  if (!(self = [self initWithData:[c decodeObjectOfClass:[NSData class] forKey:@"contents"] ofType:[c decodeObjectOfClass:[NSString class] forKey:@"type"]])) return nil;
  NSData *image = [c decodeObjectOfClass:[NSData class] forKey:@"image"];
  if (image) self.image = [UIImage imageWithData:image scale:[c decodeDoubleForKey:@"scale"] ?: 1];
  self.bounds = CGRectMake([c decodeDoubleForKey:@"x"], [c decodeDoubleForKey:@"y"], [c decodeDoubleForKey:@"width"], [c decodeDoubleForKey:@"height"]);
  return self;
}
- (void)encodeWithCoder:(NSCoder *)c {
  NSData *contents = self.contents; CGRect b = self.bounds;
  if (contents) [c encodeObject:contents forKey:@"contents"];
  if (self.fileType) [c encodeObject:self.fileType forKey:@"type"];
  if (!contents && self.image) {  // with contents the image is made from them again
    [c encodeObject:UIImagePNGRepresentation(self.image) forKey:@"image"];
    [c encodeDouble:self.image.scale forKey:@"scale"];
  }
  [c encodeDouble:b.origin.x forKey:@"x"]; [c encodeDouble:b.origin.y forKey:@"y"]; [c encodeDouble:b.size.width forKey:@"width"]; [c encodeDouble:b.size.height forKey:@"height"];
}
@end

@implementation NSShadow (NSTextForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c {
  if (!(self = [self init])) return nil;
  self.shadowOffset = CGSizeMake([c decodeDoubleForKey:@"width"], [c decodeDoubleForKey:@"height"]);
  self.shadowBlurRadius = [c decodeDoubleForKey:@"radius"];
  self.shadowColor = [c decodeObjectOfClass:[UIColor class] forKey:@"color"];
  return self;
}
- (void)encodeWithCoder:(NSCoder *)c {
  [c encodeDouble:self.shadowOffset.width forKey:@"width"]; [c encodeDouble:self.shadowOffset.height forKey:@"height"]; [c encodeDouble:self.shadowBlurRadius forKey:@"radius"];
  if ([self.shadowColor isKindOfClass:[UIColor class]]) [c encodeObject:self.shadowColor forKey:@"color"];
}
@end
@implementation NSTextTab (NSTextForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c { return [self initWithTextAlignment:[c decodeIntegerForKey:@"alignment"] location:[c decodeDoubleForKey:@"location"] options:@{}]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeInteger:self.alignment forKey:@"alignment"]; [c encodeDouble:self.location forKey:@"location"]; }
@end
@implementation NSTextList (NSTextForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c {
  NSString *format = [c decodeObjectOfClass:[NSString class] forKey:@"format"];
  return format ? [self initWithMarkerFormat:format options:(NSTextListOptions)[c decodeIntegerForKey:@"options"] startingItemNumber:[c decodeIntegerForKey:@"start"]] : nil;
}
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.markerFormat forKey:@"format"]; [c encodeInteger:(NSInteger)self.listOptions forKey:@"options"]; [c encodeInteger:self.startingItemNumber forKey:@"start"]; }
@end
@interface NSParagraphStyle (SIMTake)
- (void)simTake:(NSParagraphStyle *)p;
@end
#define LENGTHS(F) \
  F(lineSpacing) F(paragraphSpacing) F(lineHeightMultiple) F(minimumLineHeight) F(maximumLineHeight) \
  F(paragraphSpacingBefore) F(firstLineHeadIndent) F(headIndent) F(tailIndent) F(defaultTabInterval)
#define NUMBERS(F) F(alignment) F(lineBreakMode) F(baseWritingDirection) F(lineBreakStrategy)
@implementation NSParagraphStyle (NSTextForObjectiveC)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c {
  if (!(self = [self init])) return nil;
  NSMutableParagraphStyle *m = [NSMutableParagraphStyle new];
#define TAKE(n) m.n = [c decodeDoubleForKey:@#n];
  LENGTHS(TAKE) TAKE(hyphenationFactor)
#undef TAKE
#define TAKE(n) m.n = [c decodeIntegerForKey:@#n];
  NUMBERS(TAKE)
#undef TAKE
  m.usesDefaultHyphenation = [c decodeBoolForKey:@"usesDefaultHyphenation"];
  m.allowsDefaultTighteningForTruncation = [c decodeBoolForKey:@"allowsDefaultTighteningForTruncation"];
  if ([c containsValueForKey:@"tabStops"]) m.tabStops = [c decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSTextTab class], nil] forKey:@"tabStops"];
  if ([c containsValueForKey:@"textLists"]) m.textLists = [c decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSTextList class], nil] forKey:@"textLists"];
  [self simTake:m];
  return self;
}
- (void)encodeWithCoder:(NSCoder *)c {
#define PUT(n) [c encodeDouble:self.n forKey:@#n];
  LENGTHS(PUT) PUT(hyphenationFactor)
#undef PUT
#define PUT(n) [c encodeInteger:(NSInteger)self.n forKey:@#n];
  NUMBERS(PUT)
#undef PUT
  [c encodeBool:self.usesDefaultHyphenation forKey:@"usesDefaultHyphenation"];
  [c encodeBool:self.allowsDefaultTighteningForTruncation forKey:@"allowsDefaultTighteningForTruncation"];
  if (![self.tabStops isEqual:[NSParagraphStyle defaultParagraphStyle].tabStops]) [c encodeObject:self.tabStops forKey:@"tabStops"];
  if (self.textLists.count) [c encodeObject:self.textLists forKey:@"textLists"];
}
@end
