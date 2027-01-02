#import "UIKitPrivate.h"

#define MENU(name, text) UIMenuIdentifier const name = @"com.apple.menu." text;
MENU(UIMenuApplication, "application") MENU(UIMenuFile, "file") MENU(UIMenuEdit, "edit") MENU(UIMenuView, "view") MENU(UIMenuWindow, "window") MENU(UIMenuHelp, "help") MENU(UIMenuFormat, "format")
MENU(UIMenuAbout, "about") MENU(UIMenuPreferences, "preferences") MENU(UIMenuServices, "services") MENU(UIMenuHide, "hide") MENU(UIMenuQuit, "quit") MENU(UIMenuNewScene, "new-scene")
MENU(UIMenuOpen, "open") MENU(UIMenuOpenRecent, "open-recent") MENU(UIMenuClose, "close") MENU(UIMenuPrint, "print") MENU(UIMenuDocument, "document")
MENU(UIMenuUndoRedo, "undo-redo") MENU(UIMenuStandardEdit, "standard-edit") MENU(UIMenuFind, "find") MENU(UIMenuReplace, "replace") MENU(UIMenuShare, "share") MENU(UIMenuTextStyle, "text-style")
MENU(UIMenuAutoFill, "autofill") MENU(UIMenuSpelling, "spelling") MENU(UIMenuSubstitutions, "substitutions") MENU(UIMenuTransformations, "transformations") MENU(UIMenuSpeech, "speech") MENU(UIMenuLookup, "lookup") MENU(UIMenuLearn, "learn")
MENU(UIMenuFont, "font") MENU(UIMenuTextSize, "text-size") MENU(UIMenuTextColor, "text-color") MENU(UIMenuAlignment, "alignment") MENU(UIMenuToolbar, "toolbar") MENU(UIMenuSidebar, "sidebar")
MENU(UIMenuFullscreen, "fullscreen") MENU(UIMenuMinimizeAndZoom, "minimize-and-zoom") MENU(UIMenuBringAllToFront, "bring-all-to-front") MENU(UIMenuRoot, "root")

@interface SIMMenuBuilder : NSObject <UIMenuBuilder>
@property(nonatomic) UIMenuSystem *system;
@property(nonatomic) UIMenu *root;
@end
@implementation SIMMenuBuilder
- (instancetype)init {
  if ((self = [super init])) {
    UIMenu *(^menu)(NSString *, UIMenuIdentifier, NSArray *) = ^(NSString *t, UIMenuIdentifier n, NSArray *inside) {
      NSMutableArray *kids = [NSMutableArray new];
      for (UIMenuIdentifier i in inside) [kids addObject:[UIMenu menuWithTitle:@"" image:nil identifier:i options:UIMenuOptionsDisplayInline children:@[]]];
      return [UIMenu menuWithTitle:t image:nil identifier:n options:0 children:kids];
    };
    _root = [UIMenu menuWithTitle:@"" image:nil identifier:UIMenuRoot options:0 children:@[
      menu(@"", UIMenuApplication, @[ UIMenuAbout, UIMenuPreferences, UIMenuServices, UIMenuHide, UIMenuQuit ]),
      menu(@"File", UIMenuFile, @[ UIMenuNewScene, UIMenuOpen, UIMenuOpenRecent, UIMenuClose, UIMenuDocument, UIMenuPrint ]),
      menu(@"Edit", UIMenuEdit, @[ UIMenuUndoRedo, UIMenuStandardEdit, UIMenuFind, UIMenuReplace, UIMenuShare, UIMenuSpelling, UIMenuSubstitutions, UIMenuTransformations, UIMenuSpeech, UIMenuLookup, UIMenuLearn ]),
      menu(@"Format", UIMenuFormat, @[ UIMenuFont, UIMenuTextStyle, UIMenuTextSize, UIMenuTextColor, UIMenuAlignment ]),
      menu(@"View", UIMenuView, @[ UIMenuToolbar, UIMenuSidebar, UIMenuFullscreen ]),
      menu(@"Window", UIMenuWindow, @[ UIMenuMinimizeAndZoom, UIMenuBringAllToFront ]),
      menu(@"Help", UIMenuHelp, @[]),
    ]];
  }
  return self;
}
/// Gives every element to `edit`, which returns what should stand in its place.
static UIMenu *Edit(UIMenu *m, NSArray * (^edit)(UIMenuElement *)) {
  NSMutableArray *kids = [NSMutableArray new];
  for (UIMenuElement *e in m.children)
    for (UIMenuElement *x in edit(e)) [kids addObject:x == e && [x isKindOfClass:[UIMenu class]] ? Edit((UIMenu *)x, edit) : x];
  return [m menuByReplacingChildren:kids];
}
static BOOL Is(UIMenuElement *e, NSString *n) { return ([e isKindOfClass:[UIMenu class]] || [e isKindOfClass:[UIAction class]]) && [((UIMenu *)e).identifier isEqual:n]; }
static id Find(UIMenu *m, NSString *n) {
  if (Is(m, n)) return m;
  for (UIMenuElement *e in m.children) {
    if (Is(e, n)) return e;
    id x = [e isKindOfClass:[UIMenu class]] ? Find((UIMenu *)e, n) : nil;
    if (x) return x;
  }
  return nil;
}
- (UIMenu *)menuForIdentifier:(UIMenuIdentifier)n { id m = Find(_root, n); return [m isKindOfClass:[UIMenu class]] ? m : nil; }
- (UIAction *)actionForIdentifier:(UIActionIdentifier)n { id a = Find(_root, n); return [a isKindOfClass:[UIAction class]] ? a : nil; }
- (void)simReplace:(NSString *)n with:(NSArray * (^)(UIMenu *))make {
  UIMenu *old = [self menuForIdentifier:n];
  if (!old) return;
  NSArray *new = make(old);
  _root = old == _root ? new.firstObject ?: _root : Edit(_root, ^NSArray *(UIMenuElement *e) { return e == old ? new : @[ e ]; });
}
- (void)replaceMenuForIdentifier:(UIMenuIdentifier)n withMenu:(UIMenu *)r { [self simReplace:n with:^(UIMenu *m) { return @[ r ]; }]; }
- (void)replaceChildrenOfMenuForIdentifier:(UIMenuIdentifier)n fromChildrenBlock:(NSArray<UIMenuElement *> * (NS_NOESCAPE ^)(NSArray<UIMenuElement *> *))b {
  UIMenu *old = [self menuForIdentifier:n];
  if (!old) return;
  UIMenu *new = [old menuByReplacingChildren:b(old.children)];
  [self simReplace:n with:^(UIMenu *m) { return @[ new ]; }];
}
- (void)insertSiblingMenu:(UIMenu *)s beforeMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ s, m ]; }]; }
- (void)insertSiblingMenu:(UIMenu *)s afterMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ m, s ]; }]; }
- (void)insertChildMenu:(UIMenu *)c atStartOfMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ [m menuByReplacingChildren:[@[ c ] arrayByAddingObjectsFromArray:m.children]] ]; }]; }
- (void)insertChildMenu:(UIMenu *)c atEndOfMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ [m menuByReplacingChildren:[m.children arrayByAddingObject:c]] ]; }]; }
- (void)removeMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[]; }]; }
static UICommand *FindCommand(UIMenu *m, SEL a, id list) {
  for (UIMenuElement *e in m.children) {
    UICommand *c = (UICommand *)e;
    if ([e isKindOfClass:[UICommand class]] && sel_isEqual(c.action, a) && (c.propertyList == list || [c.propertyList isEqual:list])) return c;
    if ([e isKindOfClass:[UIMenu class]] && (c = FindCommand((UIMenu *)e, a, list))) return c;
  }
  return nil;
}
- (UICommand *)commandForAction:(SEL)a propertyList:(id)l { return FindCommand(_root, a, l); }
- (void)simPut:(NSArray *)new for:(UIMenuElement *)old { if (old) _root = Edit(_root, ^NSArray *(UIMenuElement *e) { return e == old ? new : @[ e ]; }); }
#define AROUND(find) UIMenuElement *old = find; if (!old) return;
- (void)replaceActionForIdentifier:(UIActionIdentifier)n withElements:(NSArray *)e { AROUND([self actionForIdentifier:n]) [self simPut:e for:old]; }
- (void)replaceCommandForAction:(SEL)a propertyList:(id)l withElements:(NSArray *)e { AROUND([self commandForAction:a propertyList:l]) [self simPut:e for:old]; }
- (void)insertElements:(NSArray *)e beforeMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return [e arrayByAddingObject:m]; }]; }
- (void)insertElements:(NSArray *)e afterMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return [@[ m ] arrayByAddingObjectsFromArray:e]; }]; }
- (void)insertElements:(NSArray *)e beforeActionForIdentifier:(UIActionIdentifier)n { AROUND([self actionForIdentifier:n]) [self simPut:[e arrayByAddingObject:old] for:old]; }
- (void)insertElements:(NSArray *)e afterActionForIdentifier:(UIActionIdentifier)n { AROUND([self actionForIdentifier:n]) [self simPut:[@[ old ] arrayByAddingObjectsFromArray:e] for:old]; }
- (void)insertElements:(NSArray *)e beforeCommandForAction:(SEL)a propertyList:(id)l { AROUND([self commandForAction:a propertyList:l]) [self simPut:[e arrayByAddingObject:old] for:old]; }
- (void)insertElements:(NSArray *)e afterCommandForAction:(SEL)a propertyList:(id)l { AROUND([self commandForAction:a propertyList:l]) [self simPut:[@[ old ] arrayByAddingObjectsFromArray:e] for:old]; }
- (void)insertElements:(NSArray *)e atStartOfMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ [m menuByReplacingChildren:[e arrayByAddingObjectsFromArray:m.children]] ]; }]; }
- (void)insertElements:(NSArray *)e atEndOfMenuForIdentifier:(UIMenuIdentifier)n { [self simReplace:n with:^(UIMenu *m) { return @[ [m menuByReplacingChildren:[m.children arrayByAddingObjectsFromArray:e]] ]; }]; }
- (void)removeActionForIdentifier:(UIActionIdentifier)n { AROUND([self actionForIdentifier:n]) [self simPut:@[] for:old]; }
- (void)removeCommandForAction:(SEL)a propertyList:(id)l { AROUND([self commandForAction:a propertyList:l]) [self simPut:@[] for:old]; }
@end

static void Flatten(UIMenu *m, NSMutableArray *into) {
  for (UIMenuElement *e in m.children) if ([e isKindOfClass:[UIMenu class]]) Flatten((UIMenu *)e, into); else [into addObject:e];
}
@implementation UIMenuSystem { NSArray *_elements; }
+ (UIMenuSystem *)mainSystem { return UIMainMenuSystem.sharedSystem; }
+ (UIMenuSystem *)contextSystem { static UIMenuSystem *s; if (!s) s = [UIMenuSystem new]; return s; }
- (void)setNeedsRebuild { _elements = nil; }
- (void)setNeedsRevalidate {}
- (void)simBuild:(SIMMenuBuilder *)b {
  UIApplication *app = UIApplication.sharedApplication;
  [app buildMenuWithBuilder:b];
  if ([app.delegate isKindOfClass:[UIResponder class]]) [(UIResponder *)app.delegate buildMenuWithBuilder:b];
}
- (NSArray<UIMenuElement *> *)simElements {
  if (_elements) return _elements;
  SIMMenuBuilder *b = [SIMMenuBuilder new];
  b.system = self;
  [self simBuild:b];
  NSMutableArray *all = [NSMutableArray new];
  Flatten(b.root, all);
  return _elements = all;
}
@end

@implementation UIMenuSystemFindElementGroupConfiguration
- (id)copyWithZone:(NSZone *)z { UIMenuSystemFindElementGroupConfiguration *c = [[self class] new]; c.style = _style; return c; }
@end
@implementation UIMainMenuSystemConfiguration
- (instancetype)init { if ((self = [super init])) _findingConfiguration = [UIMenuSystemFindElementGroupConfiguration new]; return self; }
- (id)copyWithZone:(NSZone *)z {
  UIMainMenuSystemConfiguration *c = [[self class] new];
  c.newScenePreference = _newScenePreference; c.documentPreference = _documentPreference; c.printingPreference = _printingPreference; c.findingPreference = _findingPreference;
  c.toolbarPreference = _toolbarPreference; c.sidebarPreference = _sidebarPreference; c.inspectorPreference = _inspectorPreference; c.textFormattingPreference = _textFormattingPreference;
  c.findingConfiguration.style = _findingConfiguration.style;
  return c;
}
@end
@implementation UIMainMenuSystem { UIMainMenuSystemConfiguration *_configuration; void (^_handler)(id<UIMenuBuilder>); }
+ (UIMainMenuSystem *)sharedSystem { static UIMainMenuSystem *s; if (!s) s = [UIMainMenuSystem new]; return s; }
- (void)setBuildConfiguration:(UIMainMenuSystemConfiguration *)c buildHandler:(void (^)(id<UIMenuBuilder>))h { _configuration = [c copy]; _handler = [h copy]; [self setNeedsRebuild]; }
- (void)simBuild:(SIMMenuBuilder *)b {
  UIMainMenuSystemConfiguration *c = _configuration;
  void (^group)(UIMenuSystemElementGroupPreference, UIMenuIdentifier) = ^(UIMenuSystemElementGroupPreference p, UIMenuIdentifier n) { if (p == UIMenuSystemElementGroupPreferenceRemoved) [b removeMenuForIdentifier:n]; };
  group(c.newScenePreference, UIMenuNewScene); group(c.documentPreference, UIMenuDocument); group(c.printingPreference, UIMenuPrint); group(c.findingPreference, UIMenuFind);
  group(c.toolbarPreference, UIMenuToolbar); group(c.sidebarPreference, UIMenuSidebar); group(c.textFormattingPreference, UIMenuFormat);
  if (_handler) _handler(b); else [super simBuild:b];
}
@end
