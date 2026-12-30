#import "UIKitPrivate.h"

@implementation UIApplicationShortcutIcon { NSString *_name; NSInteger _type; }
+ (instancetype)iconWithType:(UIApplicationShortcutIconType)t { UIApplicationShortcutIcon *i = [self new]; i->_type = t; return i; }
+ (instancetype)iconWithTemplateImageName:(NSString *)n { UIApplicationShortcutIcon *i = [self new]; i->_name = [n copy]; i->_type = -1; return i; }
+ (instancetype)iconWithSystemImageName:(NSString *)n { UIApplicationShortcutIcon *i = [self new]; i->_name = [n copy]; i->_type = -2; return i; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIApplicationShortcutIcon class]] && ((UIApplicationShortcutIcon *)o)->_type == _type && (((UIApplicationShortcutIcon *)o)->_name == _name || [((UIApplicationShortcutIcon *)o)->_name isEqual:_name]); }
- (NSUInteger)hash { return _name.hash ^ (NSUInteger)_type; }
@end
@interface UIApplicationShortcutItem ()
@property(nonatomic, copy) NSString *type, *localizedTitle;
@property(nullable, nonatomic, copy) NSString *localizedSubtitle;
@property(nullable, nonatomic, copy) UIApplicationShortcutIcon *icon;
@property(nullable, nonatomic, copy) NSDictionary<NSString *, id> *userInfo;
@property(nullable, nonatomic, copy) id targetContentIdentifier;
@end
@implementation UIApplicationShortcutItem
- (instancetype)initWithType:(NSString *)t localizedTitle:(NSString *)title { return [self initWithType:t localizedTitle:title localizedSubtitle:nil icon:nil userInfo:nil]; }
- (instancetype)initWithType:(NSString *)t localizedTitle:(NSString *)title localizedSubtitle:(NSString *)s icon:(UIApplicationShortcutIcon *)i userInfo:(NSDictionary *)u {
  if ((self = [super init])) { _type = [t copy]; _localizedTitle = [title copy]; _localizedSubtitle = [s copy]; _icon = i; _userInfo = [u copy]; }
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (id)mutableCopyWithZone:(NSZone *)z {
  UIMutableApplicationShortcutItem *i = [[UIMutableApplicationShortcutItem alloc] initWithType:_type localizedTitle:_localizedTitle localizedSubtitle:_localizedSubtitle icon:_icon userInfo:_userInfo];
  i.targetContentIdentifier = _targetContentIdentifier;
  return i;
}
- (BOOL)isEqual:(id)o {
  if (![o isKindOfClass:[UIApplicationShortcutItem class]]) return NO;
  UIApplicationShortcutItem *i = o;
#define SAME(k) (i.k == self.k || [i.k isEqual:self.k])
  return SAME(type) && SAME(localizedTitle) && SAME(localizedSubtitle) && SAME(icon) && SAME(userInfo) && SAME(targetContentIdentifier);
#undef SAME
}
- (NSUInteger)hash { return _type.hash ^ _localizedTitle.hash; }
@end
@implementation UIMutableApplicationShortcutItem
@dynamic type, localizedTitle, localizedSubtitle, icon, userInfo, targetContentIdentifier;
- (id)copyWithZone:(NSZone *)z {
  UIApplicationShortcutItem *i = [[UIApplicationShortcutItem alloc] initWithType:self.type localizedTitle:self.localizedTitle localizedSubtitle:self.localizedSubtitle icon:self.icon userInfo:self.userInfo];
  i.targetContentIdentifier = self.targetContentIdentifier;
  return i;
}
@end
@implementation UIApplication (UIShortcutItems)
static char kItems;
- (NSArray *)shortcutItems { return objc_getAssociatedObject(self, &kItems); }
- (void)setShortcutItems:(NSArray *)i { objc_setAssociatedObject(self, &kItems, i, OBJC_ASSOCIATION_COPY); }
@end
