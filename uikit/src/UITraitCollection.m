// Traits. A view's collection has every trait: the system's values, with what views and controllers above it override.
// One that an app makes has only the traits it was made with.
#import "UIKitPrivate.h"
#import <UIKit/UITrait.h>
#import <objc/runtime.h>

@interface UITraitCollection () { NSDictionary<NSString *, id> *_set; BOOL _full; UIUserInterfaceSizeClass _across, _down; }  // of the window when it was made: it can turn or get another width
@end
@implementation UITraitCollection
static UITraitCollection *Current(void) { return SIMThreadStack(SIMStackTraits).lastObject; }
static void SetCurrent(UITraitCollection *t) { [SIMThreadStack(SIMStackTraits) setArray:t ? @[ t ] : @[]]; }
- (instancetype)init { if ((self = [super init])) { _userInterfaceLevel = UIUserInterfaceLevelUnspecified; _preferredContentSizeCategory = UIContentSizeCategoryUnspecified; } return self; }
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)s elevated:(BOOL)up { return [self simStyle:s elevated:up size:SIMSystemSizeIndex()]; }
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)s elevated:(BOOL)up size:(NSInteger)size {
  static UITraitCollection *all[6 * 13 * 16];
  if (s < 0 || s > 2) s = 0;
  UIUserInterfaceSizeClass across = SIMSizeClass(NO), down = SIMSizeClass(YES);
  BOOL contrast = UIAccessibilityDarkerSystemColorsEnabled(), bold = UIAccessibilityIsBoldTextEnabled();
  NSInteger i = s + (up ? 3 : 0) + 6 * (size + 1) + 78 * ((across == UIUserInterfaceSizeClassRegular) + 2 * (down == UIUserInterfaceSizeClassRegular) + 4 * contrast + 8 * bold);
  if (!all[i]) {
    UITraitCollection *t = all[i] = [UITraitCollection new];
    t->_full = YES; t->_across = across; t->_down = down; t->_userInterfaceStyle = s; t->_userInterfaceLevel = up ? UIUserInterfaceLevelElevated : UIUserInterfaceLevelBase; t->_preferredContentSizeCategory = SIMSizeCategoryAt(size);
    NSMutableDictionary *set = [NSMutableDictionary new];
    if (contrast) set[@"accessibilityContrast"] = @(UIAccessibilityContrastHigh);
    if (bold) set[@"legibilityWeight"] = @(UILegibilityWeightBold);
    if (set.count) t->_set = set;
  }
  return all[i];
}
- (UITraitCollection *)simWith:(NSDictionary<NSString *, id> *)more {
  if (!more.count) return self;
  UITraitCollection *t = [UITraitCollection new];
  NSMutableDictionary *all = [_set mutableCopy] ?: [NSMutableDictionary new];
  t->_full = _full; t->_across = _across; t->_down = _down; t->_userInterfaceStyle = _userInterfaceStyle; t->_userInterfaceLevel = _userInterfaceLevel; t->_preferredContentSizeCategory = _preferredContentSizeCategory;
  for (NSString *k in more) {
    if ([k isEqual:@"userInterfaceStyle"]) t->_userInterfaceStyle = [more[k] integerValue];
    else if ([k isEqual:@"userInterfaceLevel"]) t->_userInterfaceLevel = [more[k] integerValue];
    else if ([k isEqual:@"preferredContentSizeCategory"]) t->_preferredContentSizeCategory = [more[k] copy];
    else all[k] = more[k];
  }
  t->_set = all.count ? all : nil;
  return t;
}
+ (UITraitCollection *)traitCollectionWithSimTraits:(UITraitOverrides *)o { return [self simOnly:o.simValues]; }
- (UITraitCollection *)simApplying:(UITraitOverrides *)o { return [self simWith:o.simValues]; }
+ (UITraitCollection *)simOnly:(NSDictionary *)d { return [[UITraitCollection new] simWith:d]; }
- (NSDictionary *)simSpecified {
  NSMutableDictionary *d = [_set mutableCopy] ?: [NSMutableDictionary new];
  if (_userInterfaceStyle) d[@"userInterfaceStyle"] = @(_userInterfaceStyle);
  if (_userInterfaceLevel != UIUserInterfaceLevelUnspecified) d[@"userInterfaceLevel"] = @(_userInterfaceLevel);
  if (SIMSizeIndex(_preferredContentSizeCategory) >= 0) d[@"preferredContentSizeCategory"] = _preferredContentSizeCategory;
  if (_full) for (NSString *k in @[ @"userInterfaceIdiom", @"horizontalSizeClass", @"verticalSizeClass", @"displayScale", @"layoutDirection", @"displayGamut", @"forceTouchCapability", @"accessibilityContrast", @"legibilityWeight" ]) if (!d[k]) d[k] = [self valueForKey:k];
  return d;
}
- (id)simValue:(NSString *)key { return _set[key] ?: [self respondsToSelector:NSSelectorFromString(key)] ? [self valueForKey:key] : nil; }
- (BOOL)isEqual:(id)o {
  if (o == self) return YES;
  if (![o isKindOfClass:[UITraitCollection class]]) return NO;
  UITraitCollection *t = o;
  if (t->_userInterfaceStyle != _userInterfaceStyle || t->_userInterfaceLevel != _userInterfaceLevel || ![t->_preferredContentSizeCategory isEqual:_preferredContentSizeCategory]) return NO;
  return t->_full == _full && t->_across == _across && t->_down == _down ? t->_set == _set || [t->_set isEqual:_set] : [t.simSpecified isEqual:self.simSpecified];
}
- (NSUInteger)hash { return (NSUInteger)(_userInterfaceStyle * 31 + _userInterfaceLevel) ^ _preferredContentSizeCategory.hash; }

#define ONLY(name, type, key, value) + (UITraitCollection *)name:(type)v { return [self simOnly:@{ @#key : value }]; }
ONLY(traitCollectionWithUserInterfaceStyle, UIUserInterfaceStyle, userInterfaceStyle, @(v))
ONLY(traitCollectionWithUserInterfaceLevel, UIUserInterfaceLevel, userInterfaceLevel, @(v))
ONLY(traitCollectionWithPreferredContentSizeCategory, UIContentSizeCategory, preferredContentSizeCategory, v)
ONLY(traitCollectionWithUserInterfaceIdiom, UIUserInterfaceIdiom, userInterfaceIdiom, @(v))
ONLY(traitCollectionWithHorizontalSizeClass, UIUserInterfaceSizeClass, horizontalSizeClass, @(v))
ONLY(traitCollectionWithVerticalSizeClass, UIUserInterfaceSizeClass, verticalSizeClass, @(v))
ONLY(traitCollectionWithDisplayScale, CGFloat, displayScale, @(v))
ONLY(traitCollectionWithLayoutDirection, UITraitEnvironmentLayoutDirection, layoutDirection, @(v))
ONLY(traitCollectionWithDisplayGamut, UIDisplayGamut, displayGamut, @(v))
ONLY(traitCollectionWithForceTouchCapability, UIForceTouchCapability, forceTouchCapability, @(v))
ONLY(traitCollectionWithAccessibilityContrast, UIAccessibilityContrast, accessibilityContrast, @(v))
ONLY(traitCollectionWithLegibilityWeight, UILegibilityWeight, legibilityWeight, @(v))
ONLY(traitCollectionWithImageDynamicRange, UIImageDynamicRange, imageDynamicRange, @(v))
+ (UITraitCollection *)traitCollectionWithTraitsFromCollections:(NSArray<UITraitCollection *> *)a {
  NSMutableDictionary *d = [NSMutableDictionary new];
  for (UITraitCollection *t in a) [d addEntriesFromDictionary:t.simSpecified];
  return [self simOnly:d];
}
- (BOOL)containsTraitsInCollection:(UITraitCollection *)o {
  NSDictionary *mine = self.simSpecified, *theirs = o.simSpecified;
  for (NSString *k in theirs) if (![mine[k] isEqual:theirs[k]]) return NO;
  return YES;
}
+ (UITraitCollection *)traitCollectionWithTraits:(void (NS_NOESCAPE ^)(id<UIMutableTraits>))change { return [[UITraitCollection new] traitCollectionByModifyingTraits:change]; }
- (UITraitCollection *)traitCollectionByModifyingTraits:(void (NS_NOESCAPE ^)(id<UIMutableTraits>))change {
  UITraitOverrides *m = [UITraitOverrides new];
  change((id)m);
  return [self simWith:m.simValues];
}

+ (UITraitCollection *)currentTraitCollection { return Current() ?: [self simStyle:SIMSystemStyle() elevated:NO]; }
+ (void)setCurrentTraitCollection:(UITraitCollection *)t { SetCurrent(t); }
- (void)performAsCurrentTraitCollection:(void (NS_NOESCAPE ^)(void))actions {
  UITraitCollection *old = Current();
  SetCurrent(self);
  @try { actions(); } @finally { SetCurrent(old); }
}
- (id)copyWithZone:(NSZone *)z { return self; }
#define GET(type, name, number, system, none) - (type)name { NSNumber *v = _set[@#name]; return v ? (type)v.number : _full ? system : none; }
GET(UIUserInterfaceIdiom, userInterfaceIdiom, integerValue, UIDevice.currentDevice.userInterfaceIdiom, UIUserInterfaceIdiomUnspecified)
GET(UIUserInterfaceSizeClass, horizontalSizeClass, integerValue, _across, UIUserInterfaceSizeClassUnspecified)
GET(UIUserInterfaceSizeClass, verticalSizeClass, integerValue, _down, UIUserInterfaceSizeClassUnspecified)
GET(CGFloat, displayScale, doubleValue, UIScreen.mainScreen.scale, 0)
GET(UITraitEnvironmentLayoutDirection, layoutDirection, integerValue, (UITraitEnvironmentLayoutDirection)UIApplication.sharedApplication.userInterfaceLayoutDirection, UITraitEnvironmentLayoutDirectionUnspecified)
GET(UIDisplayGamut, displayGamut, integerValue, UIDisplayGamutP3, UIDisplayGamutUnspecified)
GET(UIForceTouchCapability, forceTouchCapability, integerValue, UIForceTouchCapabilityUnavailable, UIForceTouchCapabilityUnknown)
GET(UIAccessibilityContrast, accessibilityContrast, integerValue, UIAccessibilityContrastNormal, UIAccessibilityContrastUnspecified)
GET(UILegibilityWeight, legibilityWeight, integerValue, UILegibilityWeightRegular, UILegibilityWeightUnspecified)
GET(UIImageDynamicRange, imageDynamicRange, integerValue, UIImageDynamicRangeStandard, UIImageDynamicRangeUnspecified)
GET(UITabAccessoryEnvironment, tabAccessoryEnvironment, integerValue, UITabAccessoryEnvironmentNone, UITabAccessoryEnvironmentUnspecified)
- (BOOL)hasDifferentColorAppearanceComparedToTraitCollection:(UITraitCollection *)o {
  return !o || o.userInterfaceStyle != _userInterfaceStyle || o.userInterfaceLevel != _userInterfaceLevel || o.accessibilityContrast != self.accessibilityContrast;
}

#pragma mark Traits of the app's own
static id Default(Class<UIObjectTraitDefinition> trait) { return [trait defaultValue]; }
- (id)objectForTrait:(Class<UIObjectTraitDefinition>)t { return [self simValue:SIMTraitKey(t)] ?: Default(t); }
- (CGFloat)valueForCGFloatTrait:(Class<UICGFloatTraitDefinition>)t { NSNumber *n = [self simValue:SIMTraitKey(t)]; return n ? n.doubleValue : [t defaultValue]; }
- (NSInteger)valueForNSIntegerTrait:(Class<UINSIntegerTraitDefinition>)t { NSNumber *n = [self simValue:SIMTraitKey(t)]; return n ? n.integerValue : [t defaultValue]; }
@end

#pragma mark Overrides

@implementation UITraitOverrides { NSMutableDictionary<NSString *, id> *_values; }
- (instancetype)init { if ((self = [super init])) _values = [NSMutableDictionary new]; return self; }
- (NSDictionary *)simValues { return _values; }
- (id)simValueForTrait:(NSString *)k { return _values[k]; }
- (void)simSetValue:(id)v forTrait:(NSString *)k {
  if (v == _values[k] || [v isEqual:_values[k]]) return;
  _values[k] = v;
  if (self.simOwner) { SIMAnyOverrides = YES; [(UIView *)self.simOwner simUpdateTraits]; }
}
#define SETS(type, name, Name, number, none) \
- (type)name { NSNumber *v = _values[@#name]; return v ? (type)v.number : none; } \
- (void)set##Name:(type)v { [self simSetValue:v == none ? nil : @(v) forTrait:@#name]; }
SETS(UIUserInterfaceStyle, userInterfaceStyle, UserInterfaceStyle, integerValue, UIUserInterfaceStyleUnspecified)
SETS(UIUserInterfaceLevel, userInterfaceLevel, UserInterfaceLevel, integerValue, UIUserInterfaceLevelUnspecified)
SETS(UIUserInterfaceIdiom, userInterfaceIdiom, UserInterfaceIdiom, integerValue, UIUserInterfaceIdiomUnspecified)
SETS(UIUserInterfaceSizeClass, horizontalSizeClass, HorizontalSizeClass, integerValue, UIUserInterfaceSizeClassUnspecified)
SETS(UIUserInterfaceSizeClass, verticalSizeClass, VerticalSizeClass, integerValue, UIUserInterfaceSizeClassUnspecified)
SETS(CGFloat, displayScale, DisplayScale, doubleValue, 0)
SETS(UITraitEnvironmentLayoutDirection, layoutDirection, LayoutDirection, integerValue, UITraitEnvironmentLayoutDirectionUnspecified)
SETS(UIAccessibilityContrast, accessibilityContrast, AccessibilityContrast, integerValue, UIAccessibilityContrastUnspecified)
SETS(UILegibilityWeight, legibilityWeight, LegibilityWeight, integerValue, UILegibilityWeightUnspecified)
- (UIContentSizeCategory)preferredContentSizeCategory { return _values[@"preferredContentSizeCategory"] ?: UIContentSizeCategoryUnspecified; }
- (void)setPreferredContentSizeCategory:(UIContentSizeCategory)c { [self simSetValue:SIMSizeIndex(c) < 0 ? nil : c forTrait:@"preferredContentSizeCategory"]; }
- (id)objectForTrait:(Class<UIObjectTraitDefinition>)t { return _values[SIMTraitKey(t)] ?: [t defaultValue]; }
- (void)setObject:(id)o forTrait:(Class<UIObjectTraitDefinition>)t { [self simSetValue:o forTrait:SIMTraitKey(t)]; }
- (CGFloat)valueForCGFloatTrait:(Class<UICGFloatTraitDefinition>)t { NSNumber *n = _values[SIMTraitKey(t)]; return n ? n.doubleValue : [t defaultValue]; }
- (void)setCGFloatValue:(CGFloat)v forTrait:(Class<UICGFloatTraitDefinition>)t { [self simSetValue:@(v) forTrait:SIMTraitKey(t)]; }
- (NSInteger)valueForNSIntegerTrait:(Class<UINSIntegerTraitDefinition>)t { NSNumber *n = _values[SIMTraitKey(t)]; return n ? n.integerValue : [t defaultValue]; }
- (void)setNSIntegerValue:(NSInteger)v forTrait:(Class<UINSIntegerTraitDefinition>)t { [self simSetValue:@(v) forTrait:SIMTraitKey(t)]; }
- (BOOL)containsTrait:(UITrait)t { return _values[SIMTraitKey(t)] != nil; }
- (void)removeTrait:(UITrait)t { [self simSetValue:nil forTrait:SIMTraitKey(t)]; }
@end
BOOL SIMAnyOverrides;
static char kOverrides;
UITraitOverrides *SIMOverridesOf(id owner, BOOL make) {
  if (!owner) return nil;
  UITraitOverrides *o = objc_getAssociatedObject(owner, &kOverrides);
  if (!o && make) { o = [UITraitOverrides new]; o.simOwner = owner; objc_setAssociatedObject(owner, &kOverrides, o, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
  return o;
}
