// Appearances of bars. A change to one that a bar has reaches the bar at once.
#import "UIBarAppearancePrivate.h"
#import <objc/runtime.h>

static char kParent;
static void SetParent(id child, id parent) { if (!child) return; __weak id w = parent; objc_setAssociatedObject(child, &kParent, ^id { return w; }, OBJC_ASSOCIATION_COPY_NONATOMIC); }
// Who is told of changes, a name of Apple's that libraries with bars of their own use (LNPopupController).
static char kObserver;
@interface NSObject (SIMAppearanceObserver)
- (void)appearance:(UIBarAppearance *)appearance categoriesChanged:(NSInteger)categories;
@end
static void Changed(id part) {
  id (^who)(void) = objc_getAssociatedObject(part, &kObserver);
  id observer = who ? who() : nil;
  if ([observer respondsToSelector:@selector(appearance:categoriesChanged:)]) [observer appearance:part categoriesChanged:-1];
  id (^up)(void) = objc_getAssociatedObject(part, &kParent);
  id p = up ? up() : nil;
  if ([p respondsToSelector:@selector(simAppearanceChanged)]) [p simAppearanceChanged]; else if (p) Changed(p);
}
#define KEEP(type, set, ivar, value) - (void)set:(type)v { ivar = value; Changed(self); }

@implementation UIBarAppearance { @package BOOL _simMaterialIsOwn; }
- (instancetype)init { return [self initWithIdiom:UIUserInterfaceIdiomPhone]; }
- (instancetype)initWithIdiom:(UIUserInterfaceIdiom)i {
  if ((self = [super init])) { _idiom = i; _backgroundImageContentMode = UIViewContentModeScaleToFill; [self configureWithDefaultBackground]; }
  return self;
}
- (instancetype)initWithBarAppearance:(UIBarAppearance *)a {
  if ((self = [self initWithIdiom:a.idiom])) [self simTake:a];
  return self;
}
- (void)simTake:(UIBarAppearance *)a {
  _backgroundEffect = a->_backgroundEffect; _backgroundColor = a->_backgroundColor; _backgroundImage = a->_backgroundImage;
  _backgroundImageContentMode = a->_backgroundImageContentMode; _shadowColor = a->_shadowColor; _shadowImage = a->_shadowImage;
}
- (id)copyWithZone:(NSZone *)z { return [[[self class] alloc] initWithBarAppearance:self]; }
- (void)simBase:(UIBlurEffect *)e color:(UIColor *)c shadow:(UIColor *)s {
  _backgroundEffect = e; _backgroundColor = c; _shadowColor = s; _backgroundImage = nil; _shadowImage = nil;
  Changed(self);
}
static UIColor *Shadow(void) { return SIMSystemVersion() >= 26 ? [UIColor.labelColor colorWithAlphaComponent:0.1] : UIColor.separatorColor; }
- (void)configureWithDefaultBackground { [self simBase:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial] color:nil shadow:Shadow()]; }
- (void)configureWithOpaqueBackground { [self simBase:nil color:UIColor.systemBackgroundColor shadow:Shadow()]; }
- (void)configureWithTransparentBackground { [self simBase:nil color:nil shadow:nil]; }
KEEP(UIBlurEffect *, setBackgroundEffect, _backgroundEffect, [v copy])
KEEP(UIColor *, setBackgroundColor, _backgroundColor, v)
KEEP(UIImage *, setBackgroundImage, _backgroundImage, v)
KEEP(UIViewContentMode, setBackgroundImageContentMode, _backgroundImageContentMode, v)
KEEP(UIColor *, setShadowColor, _shadowColor, v)
KEEP(UIImage *, setShadowImage, _shadowImage, v)
@end

@implementation UIBarAppearance (SIMAppearanceObserver)
- (id)changeObserver { id (^who)(void) = objc_getAssociatedObject(self, &kObserver); return who ? who() : nil; }
- (void)setChangeObserver:(id)o { __weak id w = o; objc_setAssociatedObject(self, &kObserver, ^id { return w; }, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end

@implementation UIBarButtonItemStateAppearance
- (instancetype)init { if ((self = [super init])) _titleTextAttributes = @{}; return self; }
KEEP(NSDictionary *, setTitleTextAttributes, _titleTextAttributes, [v copy] ?: @{})
KEEP(UIImage *, setBackgroundImage, _backgroundImage, v)
@end
@implementation UIBarButtonItemAppearance { UIBarButtonItemStyle _style; }
- (instancetype)init { return [self initWithStyle:UIBarButtonItemStylePlain]; }
- (instancetype)initWithStyle:(UIBarButtonItemStyle)s { if ((self = [super init])) [self configureWithDefaultForStyle:s]; return self; }
- (void)configureWithDefaultForStyle:(UIBarButtonItemStyle)s {
  _style = s;
  _normal = [UIBarButtonItemStateAppearance new]; _highlighted = [UIBarButtonItemStateAppearance new]; _disabled = [UIBarButtonItemStateAppearance new]; _focused = [UIBarButtonItemStateAppearance new];
  for (id x in @[ _normal, _highlighted, _disabled, _focused ]) SetParent(x, self);
  Changed(self);
}
- (id)copyWithZone:(NSZone *)z {
  UIBarButtonItemAppearance *a = [[UIBarButtonItemAppearance alloc] initWithStyle:_style];
  NSArray<UIBarButtonItemStateAppearance *> *from = @[ _normal, _highlighted, _disabled, _focused ], *to = @[ a->_normal, a->_highlighted, a->_disabled, a->_focused ];
  for (int i = 0; i < 4; i++) {
    to[i].titleTextAttributes = from[i].titleTextAttributes; to[i].titlePositionAdjustment = from[i].titlePositionAdjustment;
    to[i].backgroundImage = from[i].backgroundImage; to[i].backgroundImagePositionAdjustment = from[i].backgroundImagePositionAdjustment;
  }
  return a;
}
- (NSDictionary *)simAttributesFor:(UIControlState)s {
  NSMutableDictionary *d = [_normal.titleTextAttributes mutableCopy];
  if (s & UIControlStateDisabled) [d addEntriesFromDictionary:_disabled.titleTextAttributes]; else if (s & UIControlStateHighlighted) [d addEntriesFromDictionary:_highlighted.titleTextAttributes];
  // A disabled or pressed button only takes the general colour if nothing says otherwise.
  if ((s & UIControlStateDisabled) && !_disabled.titleTextAttributes[NSForegroundColorAttributeName]) [d removeObjectForKey:NSForegroundColorAttributeName];
  return d;
}
@end

#define PART(type, name, set, ivar) \
  - (void)set:(type *)v { ivar = [v copy]; SetParent(ivar, self); Changed(self); }
@implementation UINavigationBarAppearance
@synthesize backIndicatorImage = _backIndicatorImage, backIndicatorTransitionMaskImage = _backIndicatorTransitionMaskImage;
- (instancetype)initWithIdiom:(UIUserInterfaceIdiom)i {
  if ((self = [super initWithIdiom:i])) {
    _titleTextAttributes = _largeTitleTextAttributes = _subtitleTextAttributes = _largeSubtitleTextAttributes = @{};
    self.buttonAppearance = [UIBarButtonItemAppearance new]; self.backButtonAppearance = [UIBarButtonItemAppearance new];
    self.doneButtonAppearance = [[UIBarButtonItemAppearance alloc] initWithStyle:UIBarButtonItemStyleDone];
  }
  return self;
}
- (void)simTake:(UIBarAppearance *)b {
  [super simTake:b];
  if (![b isKindOfClass:[UINavigationBarAppearance class]]) return;
  UINavigationBarAppearance *a = (id)b;
  _titleTextAttributes = a->_titleTextAttributes; _largeTitleTextAttributes = a->_largeTitleTextAttributes;
  _subtitleTextAttributes = a->_subtitleTextAttributes; _largeSubtitleTextAttributes = a->_largeSubtitleTextAttributes; _titlePositionAdjustment = a->_titlePositionAdjustment;
  self.buttonAppearance = a->_buttonAppearance; self.doneButtonAppearance = a->_doneButtonAppearance; self.backButtonAppearance = a->_backButtonAppearance;
  _backIndicatorImage = a->_backIndicatorImage; _backIndicatorTransitionMaskImage = a->_backIndicatorTransitionMaskImage;
}
KEEP(NSDictionary *, setTitleTextAttributes, _titleTextAttributes, [v copy] ?: @{})
KEEP(NSDictionary *, setLargeTitleTextAttributes, _largeTitleTextAttributes, [v copy] ?: @{})
KEEP(NSDictionary *, setSubtitleTextAttributes, _subtitleTextAttributes, [v copy] ?: @{})
KEEP(NSDictionary *, setLargeSubtitleTextAttributes, _largeSubtitleTextAttributes, [v copy] ?: @{})
PART(UIBarButtonItemAppearance, buttonAppearance, setButtonAppearance, _buttonAppearance)
PART(UIBarButtonItemAppearance, doneButtonAppearance, setDoneButtonAppearance, _doneButtonAppearance)
- (UIBarButtonItemAppearance *)prominentButtonAppearance { return self.doneButtonAppearance; }
- (void)setProminentButtonAppearance:(UIBarButtonItemAppearance *)a { self.doneButtonAppearance = a; }
PART(UIBarButtonItemAppearance, backButtonAppearance, setBackButtonAppearance, _backButtonAppearance)
static UIImage *Chevron(void) { return [UIImage systemImageNamed:@"chevron.backward"]; }
- (UIImage *)backIndicatorImage { return _backIndicatorImage ?: Chevron(); }
- (UIImage *)backIndicatorTransitionMaskImage { return _backIndicatorTransitionMaskImage ?: Chevron(); }
- (void)setBackIndicatorImage:(UIImage *)i transitionMaskImage:(UIImage *)m { _backIndicatorImage = i && m ? i : nil; _backIndicatorTransitionMaskImage = i && m ? m : nil; Changed(self); }
@end
@implementation UIToolbarAppearance
- (instancetype)initWithIdiom:(UIUserInterfaceIdiom)i {
  if ((self = [super initWithIdiom:i])) { self.buttonAppearance = [UIBarButtonItemAppearance new]; self.doneButtonAppearance = [[UIBarButtonItemAppearance alloc] initWithStyle:UIBarButtonItemStyleDone]; }
  return self;
}
- (void)simTake:(UIBarAppearance *)b {
  [super simTake:b];
  if ([b isKindOfClass:[UIToolbarAppearance class]]) { self.buttonAppearance = ((UIToolbarAppearance *)b)->_buttonAppearance; self.doneButtonAppearance = ((UIToolbarAppearance *)b)->_doneButtonAppearance; }
}
PART(UIBarButtonItemAppearance, buttonAppearance, setButtonAppearance, _buttonAppearance)
PART(UIBarButtonItemAppearance, doneButtonAppearance, setDoneButtonAppearance, _doneButtonAppearance)
- (UIBarButtonItemAppearance *)prominentButtonAppearance { return self.doneButtonAppearance; }
- (void)setProminentButtonAppearance:(UIBarButtonItemAppearance *)a { self.doneButtonAppearance = a; }
@end

@implementation UITabBarItemStateAppearance
- (instancetype)init { if ((self = [super init])) _titleTextAttributes = _badgeTextAttributes = @{}; return self; }
KEEP(NSDictionary *, setTitleTextAttributes, _titleTextAttributes, [v copy] ?: @{})
KEEP(NSDictionary *, setBadgeTextAttributes, _badgeTextAttributes, [v copy] ?: @{})
KEEP(UIColor *, setIconColor, _iconColor, v)
KEEP(UIColor *, setBadgeBackgroundColor, _badgeBackgroundColor, v)
@end
@implementation UITabBarItemAppearance { UITabBarItemAppearanceStyle _style; }
- (instancetype)init { return [self initWithStyle:UITabBarItemAppearanceStyleStacked]; }
- (instancetype)initWithStyle:(UITabBarItemAppearanceStyle)s { if ((self = [super init])) [self configureWithDefaultForStyle:s]; return self; }
- (void)configureWithDefaultForStyle:(UITabBarItemAppearanceStyle)s {
  _style = s;
  _normal = [UITabBarItemStateAppearance new]; _selected = [UITabBarItemStateAppearance new]; _disabled = [UITabBarItemStateAppearance new]; _focused = [UITabBarItemStateAppearance new];
  for (id x in @[ _normal, _selected, _disabled, _focused ]) SetParent(x, self);
  Changed(self);
}
- (id)copyWithZone:(NSZone *)z {
  UITabBarItemAppearance *a = [[UITabBarItemAppearance alloc] initWithStyle:_style];
  NSArray<UITabBarItemStateAppearance *> *from = @[ _normal, _selected, _disabled, _focused ], *to = @[ a->_normal, a->_selected, a->_disabled, a->_focused ];
  for (int i = 0; i < 4; i++) {
    to[i].titleTextAttributes = from[i].titleTextAttributes; to[i].badgeTextAttributes = from[i].badgeTextAttributes; to[i].iconColor = from[i].iconColor; to[i].badgeBackgroundColor = from[i].badgeBackgroundColor;
    to[i].titlePositionAdjustment = from[i].titlePositionAdjustment; to[i].badgePositionAdjustment = from[i].badgePositionAdjustment; to[i].badgeTitlePositionAdjustment = from[i].badgeTitlePositionAdjustment;
  }
  return a;
}
- (UITabBarItemStateAppearance *)simState:(UIControlState)s { return s & UIControlStateDisabled ? _disabled : s & UIControlStateSelected ? _selected : _normal; }
- (NSDictionary *)simAttributesFor:(UIControlState)s {
  NSMutableDictionary *d = [_normal.titleTextAttributes mutableCopy];
  if (s) { [d removeObjectForKey:NSForegroundColorAttributeName]; [d addEntriesFromDictionary:[self simState:s].titleTextAttributes]; }
  return d;
}
@end
@implementation UITabBarAppearance
- (instancetype)initWithIdiom:(UIUserInterfaceIdiom)i {
  if ((self = [super initWithIdiom:i])) {
    self.stackedLayoutAppearance = [UITabBarItemAppearance new];
    self.inlineLayoutAppearance = [[UITabBarItemAppearance alloc] initWithStyle:UITabBarItemAppearanceStyleInline];
    self.compactInlineLayoutAppearance = [[UITabBarItemAppearance alloc] initWithStyle:UITabBarItemAppearanceStyleCompactInline];
  }
  return self;
}
- (void)simTake:(UIBarAppearance *)b {
  [super simTake:b];
  if (![b isKindOfClass:[UITabBarAppearance class]]) return;
  UITabBarAppearance *a = (id)b;
  _stackedItemPositioning = a->_stackedItemPositioning; _stackedItemWidth = a->_stackedItemWidth; _stackedItemSpacing = a->_stackedItemSpacing;
  self.stackedLayoutAppearance = a->_stackedLayoutAppearance; self.inlineLayoutAppearance = a->_inlineLayoutAppearance; self.compactInlineLayoutAppearance = a->_compactInlineLayoutAppearance;
  _selectionIndicatorTintColor = a->_selectionIndicatorTintColor; _selectionIndicatorImage = a->_selectionIndicatorImage;
}
PART(UITabBarItemAppearance, stackedLayoutAppearance, setStackedLayoutAppearance, _stackedLayoutAppearance)
PART(UITabBarItemAppearance, inlineLayoutAppearance, setInlineLayoutAppearance, _inlineLayoutAppearance)
PART(UITabBarItemAppearance, compactInlineLayoutAppearance, setCompactInlineLayoutAppearance, _compactInlineLayoutAppearance)
@end

#pragma mark Bars
static void Store(id owner, const void *key, UIBarAppearance *a) {
  a = [a copy];
  SetParent(a, owner);
  objc_setAssociatedObject(owner, key, a, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [owner simAppearanceChanged];
}
static char kStandard, kEdge, kCompact, kCompactEdge;
static id Standard(id owner, Class cls) {
  id a = objc_getAssociatedObject(owner, &kStandard);
  if (!a) { a = [cls new]; SetParent(a, owner); objc_setAssociatedObject(owner, &kStandard, a, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
  return a;
}
#define SLOT(type, name, set, key) \
  - (type *)name { return objc_getAssociatedObject(self, &key); } \
  - (void)set:(type *)a { Store(self, &key, a); }
@implementation UINavigationBar (UIBarAppearance)
- (UINavigationBarAppearance *)standardAppearance { return Standard(self, [UINavigationBarAppearance class]); }
- (void)setStandardAppearance:(UINavigationBarAppearance *)a { Store(self, &kStandard, a); }
SLOT(UINavigationBarAppearance, compactAppearance, setCompactAppearance, kCompact)
SLOT(UINavigationBarAppearance, scrollEdgeAppearance, setScrollEdgeAppearance, kEdge)
SLOT(UINavigationBarAppearance, compactScrollEdgeAppearance, setCompactScrollEdgeAppearance, kCompactEdge)
@end
@implementation UINavigationItem (UIBarAppearance)
SLOT(UINavigationBarAppearance, standardAppearance, setStandardAppearance, kStandard)
SLOT(UINavigationBarAppearance, compactAppearance, setCompactAppearance, kCompact)
SLOT(UINavigationBarAppearance, scrollEdgeAppearance, setScrollEdgeAppearance, kEdge)
SLOT(UINavigationBarAppearance, compactScrollEdgeAppearance, setCompactScrollEdgeAppearance, kCompactEdge)
@end
@implementation UIToolbar (UIBarAppearance)
- (UIToolbarAppearance *)standardAppearance { return Standard(self, [UIToolbarAppearance class]); }
- (void)setStandardAppearance:(UIToolbarAppearance *)a { Store(self, &kStandard, a); }
SLOT(UIToolbarAppearance, compactAppearance, setCompactAppearance, kCompact)
SLOT(UIToolbarAppearance, scrollEdgeAppearance, setScrollEdgeAppearance, kEdge)
SLOT(UIToolbarAppearance, compactScrollEdgeAppearance, setCompactScrollEdgeAppearance, kCompactEdge)
@end
@implementation UITabBar (UIBarAppearance)
- (UITabBarAppearance *)standardAppearance { return Standard(self, [UITabBarAppearance class]); }
- (void)setStandardAppearance:(UITabBarAppearance *)a { Store(self, &kStandard, a); }
SLOT(UITabBarAppearance, scrollEdgeAppearance, setScrollEdgeAppearance, kEdge)
@end
@implementation UITabBarItem (UIBarAppearance)
SLOT(UITabBarAppearance, standardAppearance, setStandardAppearance, kStandard)
SLOT(UITabBarAppearance, scrollEdgeAppearance, setScrollEdgeAppearance, kEdge)
@end

UIBarAppearance *SIMBarLook(id bar, id item, BOOL under) {
#define HAS(o, k) (o ? objc_getAssociatedObject(o, &k) : nil)
  UIBarAppearance *standard = HAS(item, kStandard) ?: HAS(bar, kStandard);
  if (under) return standard;
  UIBarAppearance *edge = HAS(item, kEdge) ?: HAS(bar, kEdge);
  if (edge || !standard) return edge;
  standard = [standard copy];
  [standard configureWithTransparentBackground];
  return standard;
}
void SIMApplyBarLook(UIView *back, UIView *line, UIBarAppearance *a, SrMaterialKind kind, UITraitCollection *t) {
  // The colour and the picture lie over the blur, on a view of their own.
  static char kFill;
  UIImageView *fill = objc_getAssociatedObject(back, &kFill);
  BOOL want = a.backgroundColor || a.backgroundImage;
  if (want && !fill) {
    fill = [[UIImageView alloc] initWithFrame:back.bounds];
    fill.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    fill.clipsToBounds = YES;
    [back insertSubview:fill atIndex:0];
    objc_setAssociatedObject(back, &kFill, fill, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  fill.hidden = !want;
  fill.backgroundColor = a.backgroundColor; fill.image = a.backgroundImage;
  fill.contentMode = a.backgroundImageContentMode;
  if (!a) return;
  back.backgroundColor = nil;
  SIMSetMaterial(back.layer, kind, t, a.backgroundEffect != nil);
  static char kLine;
  UIImageView *picture = objc_getAssociatedObject(line, &kLine);
  if (a.shadowImage && !picture) {
    picture = [[UIImageView alloc] initWithFrame:line.bounds];
    picture.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [line addSubview:picture];
    objc_setAssociatedObject(line, &kLine, picture, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  picture.image = a.shadowImage;
  line.backgroundColor = a.shadowImage ? nil : a.shadowColor;
  line.alpha = a.shadowColor || a.shadowImage ? 1 : 0;
}

#pragma mark Archives
// Each part is written by the names of its properties. What is missing in an archive keeps the value that it starts with.
static NSDictionary<NSString *, NSArray<NSString *> *> *Parts(void) {
  return @{ @"UIBarButtonItemAppearance": @[ @"normal", @"highlighted", @"disabled", @"focused" ], @"UITabBarItemAppearance": @[ @"normal", @"selected", @"disabled", @"focused" ],
            @"UINavigationBarAppearance": @[ @"buttonAppearance", @"doneButtonAppearance", @"backButtonAppearance" ], @"UIToolbarAppearance": @[ @"buttonAppearance", @"doneButtonAppearance" ],
            @"UITabBarAppearance": @[ @"stackedLayoutAppearance", @"inlineLayoutAppearance", @"compactInlineLayoutAppearance" ] };
}
static NSDictionary<NSString *, NSArray<NSString *> *> *Values(void) {
  return @{ @"UIBarAppearance": @[ @"backgroundColor", @"backgroundImage", @"backgroundImageContentMode", @"shadowColor", @"shadowImage" ],
            @"UIBarButtonItemStateAppearance": @[ @"titleTextAttributes", @"backgroundImage" ],
            @"UINavigationBarAppearance": @[ @"titleTextAttributes", @"largeTitleTextAttributes", @"subtitleTextAttributes", @"largeSubtitleTextAttributes" ],
            @"UITabBarItemStateAppearance": @[ @"titleTextAttributes", @"badgeTextAttributes", @"iconColor", @"badgeBackgroundColor" ],
            @"UITabBarAppearance": @[ @"stackedItemPositioning", @"stackedItemWidth", @"stackedItemSpacing", @"selectionIndicatorTintColor", @"selectionIndicatorImage" ] };
}
static void Walk(id object, NSString *path, void (^each)(id object, NSString *name, NSString *path)) {
  for (Class c = [object class]; c && c != [NSObject class]; c = [c superclass]) {
    for (NSString *n in Values()[NSStringFromClass(c)]) each(object, n, [path stringByAppendingString:n]);
    for (NSString *n in Parts()[NSStringFromClass(c)]) Walk([object valueForKey:n], [NSString stringWithFormat:@"%@%@.", path, n], each);
  }
}
@implementation UIBarAppearance (UIBarAppearanceCoding)
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)coder {
  [coder encodeInteger:self.idiom forKey:@"idiom"];
  [coder encodeBool:self.backgroundEffect != nil forKey:@"hasEffect"];
  Walk(self, @"", ^(id o, NSString *n, NSString *path) { id v = [o valueForKey:n]; if (v) [coder encodeObject:v forKey:path]; });
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  if (!(self = [self initWithIdiom:[coder decodeIntegerForKey:@"idiom"]])) return nil;
  if ([coder containsValueForKey:@"hasEffect"]) {
    [self configureWithTransparentBackground];
    if ([coder decodeBoolForKey:@"hasEffect"]) self.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
  }
  NSSet *known = [NSSet setWithObjects:[NSDictionary class], [NSString class], [NSNumber class], [UIColor class], [UIFont class], [UIImage class], [NSShadow class], [NSParagraphStyle class], nil];
  Walk(self, @"", ^(id o, NSString *n, NSString *path) { id v = [coder containsValueForKey:path] ? [coder decodeObjectOfClasses:known forKey:path] : nil; if (v) [o setValue:v forKey:n]; });
  return self;
}
@end
