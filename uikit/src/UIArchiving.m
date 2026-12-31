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
