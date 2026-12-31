#import "UIKitPrivate.h"

@implementation UIMenuElement { @protected NSString *_title; UIImage *_image; }
- (instancetype)init { if ((self = [super init])) _title = @""; return self; }
- (NSString *)title { return _title; }
- (UIImage *)image { return _image; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@interface UIAction ()
@property(nonatomic, copy) UIActionHandler simHandler;
@property(nonatomic, weak) id sender;
@end
@implementation UIAction
@dynamic title, image;
+ (instancetype)actionWithHandler:(UIActionHandler)h { UIAction *a = [self new]; a.simHandler = h; return a; }
+ (instancetype)actionWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n handler:(UIActionHandler)h {
  UIAction *a = [self actionWithHandler:h];
  a.title = t; a.image = i;
  if (n) a->_identifier = [n copy];
  return a;
}
- (instancetype)init { if ((self = [super init])) _identifier = NSUUID.UUID.UUIDString; return self; }
- (void)setTitle:(NSString *)t { _title = [t copy] ?: @""; }
- (void)setImage:(UIImage *)i { _image = i; }
- (id)copyWithZone:(NSZone *)z {
  UIAction *a = [UIAction actionWithTitle:self.title image:self.image identifier:_identifier handler:self.simHandler];
  a.attributes = _attributes; a.state = _state; a.subtitle = self.subtitle; a.discoverabilityTitle = _discoverabilityTitle; a.selectedImage = _selectedImage;
  return a;
}
- (void)performWithSender:(id)s target:(id)t { [self simPerformFrom:s]; }
- (void)simPerformFrom:(id)s { self.sender = s; if (self.simHandler) self.simHandler(self); }
@end

@implementation UIMenuDisplayPreferences
- (id)copyWithZone:(NSZone *)z { UIMenuDisplayPreferences *p = [UIMenuDisplayPreferences new]; p.maximumNumberOfTitleLines = _maximumNumberOfTitleLines; return p; }
@end
@implementation UIMenu
+ (instancetype)menuWithChildren:(NSArray *)c { return [self menuWithTitle:@"" image:nil identifier:nil options:0 children:c]; }
+ (instancetype)menuWithTitle:(NSString *)t children:(NSArray *)c { return [self menuWithTitle:t image:nil identifier:nil options:0 children:c]; }
+ (instancetype)menuWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n options:(UIMenuOptions)o children:(NSArray *)c {
  UIMenu *m = [self new];
  m->_title = [t copy] ?: @""; m->_image = i; m->_identifier = [n copy] ?: NSUUID.UUID.UUIDString; m->_options = o; m->_children = [c copy]; m->_preferredElementSize = UIMenuElementSizeAutomatic;
  return m;
}
+ (instancetype)menuWithTitle:(NSString *)t subtitle:(NSString *)s image:(UIImage *)i identifier:(NSString *)n options:(UIMenuOptions)o children:(NSArray *)c {
  UIMenu *m = [self menuWithTitle:t image:i identifier:n options:o children:c];
  m.subtitle = s;
  return m;
}
- (UIMenu *)menuByReplacingChildren:(NSArray *)c { 
  UIMenu *m = [UIMenu menuWithTitle:self.title subtitle:self.subtitle image:self.image identifier:_identifier options:_options children:c];
  m.preferredElementSize = _preferredElementSize;
  m.displayPreferences = self.displayPreferences;
  return m;
}
- (NSArray<UIMenuElement *> *)selectedElements {
  NSMutableArray *a = [NSMutableArray new];
  for (UIAction *x in self.simActions) if (x.state == UIMenuElementStateOn) [a addObject:x];
  return a;
}
- (NSArray<UIAction *> *)simActions {
  NSMutableArray *a = [NSMutableArray new];
  for (UIMenuElement *e in _children) {
    if ([e isKindOfClass:[UIMenu class]]) [a addObjectsFromArray:((UIMenu *)e).simActions];
    else if ([e isKindOfClass:[UIAction class]] && !(((UIAction *)e).attributes & UIMenuElementAttributesHidden)) [a addObject:e];
  }
  return a;
}
@end

@implementation UIDeferredMenuElement { void (^_provider)(void (^)(NSArray<UIMenuElement *> *)); NSArray *_made; BOOL _cached, _asked; }
+ (instancetype)elementWithProvider:(void (^)(void (^)(NSArray<UIMenuElement *> *)))p { UIDeferredMenuElement *e = [self new]; e->_provider = [p copy]; e->_cached = YES; return e; }
+ (instancetype)elementWithUncachedProvider:(void (^)(void (^)(NSArray<UIMenuElement *> *)))p { UIDeferredMenuElement *e = [self elementWithProvider:p]; e->_cached = NO; return e; }
- (void)simForget { if (!_cached) { _made = nil; _asked = NO; } }
/// nil until the provider answers, which `ready` tells if it isn't at once.
- (NSArray<UIMenuElement *> *)simElements:(void (^)(void))ready {
  if (_asked) return _made;
  _asked = YES;
  __block BOOL now = YES;
  _provider(^(NSArray<UIMenuElement *> *es) { self->_made = [es copy] ?: @[]; if (!now) ready(); });
  now = NO;
  return _made;
}
@end
