// Loads the files described in contracts/compiled-nibs.md.
#define _GNU_SOURCE
#import "SIMNib.h"
#import "UIKitPrivate.h"
#import <dlfcn.h>
#import <float.h>
#import <objc/message.h>
#import <objc/runtime.h>

UINibOptionsKey const UINibExternalObjects = @"UINibExternalObjects";

@class SIMNibContext;
@interface SIMNibCoder : NSCoder
@property(nonatomic, strong) SIMNibContext *context;
@property(nonatomic, strong) NSDictionary *node;
@end

/// One nib, or one scene of a storyboard, while it is being brought to life.
@interface SIMNibContext : NSObject
@property(nonatomic, strong) NSBundle *bundle;
/// Name of the .strings file with translations.
@property(nonatomic, copy) NSString *table;
@property(nonatomic, strong) UIStoryboard *storyboard;
@property(nonatomic, weak) UIViewController *controller;
@property(nonatomic, copy) NSString *controllerID;
/// Top-level objects other than the controller, which live as long as the controller does.
@property(nonatomic, strong) NSMutableArray *kept;
/// Connections to things in the controller's view, which is not loaded yet. The object is NSNull for the controller.
@property(nonatomic, strong) NSMutableArray<NSArray *> *late;
@property(nonatomic, strong) NSDictionary *placeholders;
@property(nonatomic, strong) NSMutableDictionary<NSString *, id> *objects;
@property(nonatomic, strong) NSMutableSet<NSString *> *removed;
/// Nodes whose object exists but is not connected yet, with their objects.
@property(nonatomic, strong) NSMutableArray<NSArray *> *pending;
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray *> *collections;
- (id)make:(NSDictionary *)node;
- (id)make:(NSDictionary *)node creator:(id (^)(NSCoder *))creator;
- (void)decode:(NSDictionary *)node into:(id)object;
- (void)finish;
- (BOOL)loadView:(NSDictionary *)node;
- (id)value:(id)v;
@end

@interface SIMSegueTrigger : NSObject
@property(nonatomic, strong) SIMNibContext *context;
@property(nonatomic, strong) NSDictionary *segue;
@end

@interface UINib ()
/// For prototype cells, whose connections and segues belong to the controller of the table.
@property(nonatomic, weak) SIMNibContext *simParent;
@end
@interface UIStoryboard ()
- (UIViewController *)simControllerWithID:(NSString *)sceneID creator:(id (^)(NSCoder *))creator;
@end

static char kContext, kNode, kSegues, kStoryboard, kTriggers;

static NSString *Find(NSBundle *bundle, NSString *name, NSString *type) {
  return [bundle pathForResource:name ofType:type] ?: [bundle pathForResource:name ofType:type inDirectory:@"Base.lproj"];
}

/// The app or the framework inside it that a storyboard names for another storyboard
static NSBundle *NamedBundle(NSString *identifier) {
  if (!identifier.length) return nil;
  if ([NSBundle.mainBundle.bundleIdentifier isEqual:identifier]) return NSBundle.mainBundle;
  NSBundle *loaded = [NSBundle bundleWithIdentifier:identifier]; if (loaded) return loaded;
  NSString *folder = [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Frameworks"];
  for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:NULL]) {
    NSBundle *one = [name.pathExtension isEqual:@"framework"] ? [NSBundle bundleWithPath:[folder stringByAppendingPathComponent:name]] : nil;
    if ([one.bundleIdentifier isEqual:identifier]) return one;
  }
  return nil;
}
static void Missing(NSString *format, ...) {
  static NSMutableSet *seen;
  if (!seen) seen = [NSMutableSet new];
  va_list args;
  va_start(args, format);
  NSString *text = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);
  if ([seen containsObject:text]) return;
  [seen addObject:text];
  NSLog(@"[nib] %@", text);
}

#pragma mark Values

static UIColor *Components(NSDictionary *v) {
  NSArray *c = v[@"color"];
  return c.count == 4 ? [UIColor colorWithRed:[c[0] doubleValue] green:[c[1] doubleValue] blue:[c[2] doubleValue] alpha:[c[3] doubleValue]] : nil;
}
static UIColor *Color(NSDictionary *v, NSBundle *bundle) {
  if (v[@"color"]) return Components(v);
  NSString *name = v[@"systemColor"];
  if (name) {
    SEL s = NSSelectorFromString([name isEqualToString:@"darkTextColor"] ? @"blackColor" : name);
    if ([UIColor respondsToSelector:s]) return ((id(*)(id, SEL))objc_msgSend)([UIColor class], s);
    Missing(@"UIColor has no %@", name);
  } else {
    name = v[@"namedColor"];
    SEL s = NSSelectorFromString(@"colorNamed:inBundle:compatibleWithTraitCollection:");
    if ([UIColor respondsToSelector:s]) {
      UIColor *c = ((id(*)(id, SEL, id, id, id))objc_msgSend)([UIColor class], s, name, bundle, nil);
      if (c) return c;
    }
  }
  return Components(v[@"fallback"]);
}
static UIFont *Font(NSDictionary *v) {
  double size = v[@"size"] ? [v[@"size"] doubleValue] : 17;
  if (v[@"textStyle"]) return [UIFont preferredFontForTextStyle:v[@"textStyle"]];
  if (v[@"name"]) return [UIFont fontWithName:v[@"name"] size:size] ?: [UIFont systemFontOfSize:size];
  if ([v[@"italic"] boolValue]) return [UIFont italicSystemFontOfSize:size];
  return [UIFont systemFontOfSize:size weight:[v[@"weight"] doubleValue]];
}
static id Image(NSDictionary *v, NSBundle *bundle) {
  Class images = NSClassFromString(@"UIImage");
  BOOL system = [v[@"system"] boolValue];
  SEL s = NSSelectorFromString(system ? @"systemImageNamed:" : @"imageNamed:inBundle:compatibleWithTraitCollection:");
  if (![images respondsToSelector:s]) { Missing(@"UIImage cannot load %@", v[@"image"]); return nil; }
  if (system) return ((id(*)(id, SEL, id))objc_msgSend)(images, s, v[@"image"]);
  return ((id(*)(id, SEL, id, id, id))objc_msgSend)(images, s, v[@"image"], bundle, nil);
}
static UIImageSymbolConfiguration *Symbols(NSDictionary *v) {
  NSUInteger scale = [@[ @"default", @"unspecified", @"small", @"medium", @"large" ] indexOfObject:v[@"scale"] ?: @"unspecified"];
  NSUInteger weight = [@[ @"unspecified", @"ultraLight", @"thin", @"light", @"regular", @"medium", @"semibold", @"bold", @"heavy", @"black" ] indexOfObject:v[@"weight"] ?: @"unspecified"];
  UIImageSymbolConfiguration *c = [UIImageSymbolConfiguration configurationWithScale:scale == NSNotFound ? UIImageSymbolScaleUnspecified : (NSInteger)scale - 1];
  if (v[@"font"]) c = [c configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithFont:Font(v[@"font"])]];
  if (v[@"size"]) c = [c configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:[v[@"size"] doubleValue]]];
  if (weight && weight != NSNotFound) c = [c configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithWeight:weight]];
  return c;
}
static double N(NSArray *a, NSUInteger i) { return i < a.count ? [a[i] doubleValue] : 0; }

/// Apple's other frameworks are written in Swift here, so SKView is called SpriteKit.SKView.
static Class ClassNamed(NSString *name) {
  // objc_getClass also knows the second names of Swift classes, from @objc(Name).
  Class found = NSClassFromString(name) ?: (name.length ? objc_getClass(name.UTF8String) : Nil);
  if (found || !name.length) return found;
  NSString *end = [@"." stringByAppendingString:name];
  unsigned count = 0;
  Class *all = objc_copyClassList(&count);
  for (unsigned i = 0; i < count && !found; i++) if ([@(class_getName(all[i])) hasSuffix:end]) found = all[i];
  free(all);
  return found;
}

// A Swift class with a generic class above it is unknown to Objective-C until its first use. Swift's runtime finds it by its mangled name.
// Only where Swift classes are Objective-C classes; otherwise the library that runs Swift apps has registered them all.
static Class SwiftClassNamed(NSString *module, NSString *name) {
  static Class (*ready)(Class); static void *(*find)(const char *, size_t, const void *, const void *const *);
  static dispatch_once_t once;
  dispatch_once(&once, ^{ ready = dlsym(RTLD_DEFAULT, "swift_getInitializedObjCClass"); find = dlsym(RTLD_DEFAULT, "swift_getTypeByMangledNameInContext"); });
  if (!ready || !find || !name.length) return Nil;
  if (!module.length) module = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleExecutable"];
  if (!module.length) return Nil;
  NSString *m = [[module componentsSeparatedByCharactersInSet:[NSCharacterSet.alphanumericCharacterSet invertedSet]] componentsJoinedByString:@"_"];
  const char *t = [NSString stringWithFormat:@"%zu%@%zu%@C", strlen(m.UTF8String), m, strlen(name.UTF8String), name].UTF8String;
  Class c = (__bridge Class)find(t, strlen(t), NULL, NULL);
  return c ? ready(c) : Nil;
}

// The one that takes an unwind in `c` or anywhere below it, such as a page of a navigation controller inside a tab bar. What `c` holds
// is asked first, the front page before the ones under it, so an action that every controller has reaches the page before.
// A controller that holds the source is where nothing would close, so it is only the last resort: `holder`. (Not measured. Without it,
// the close button at the root of a navigation controller would do nothing in IBAnimatable's example.)
static UIViewController *UnwindTarget(UIViewController *c, SEL action, UIViewController *source, id sender, UIViewController **holder) {
  if (c == source) return nil;
  for (UIViewController *child in c.childViewControllers.reverseObjectEnumerator) {
    UIViewController *found = UnwindTarget(child, action, source, sender, holder);
    if (found) return found;
  }
  if (![c canPerformUnwindSegueAction:action fromViewController:source sender:sender]) return nil;
  for (UIViewController *p = source.parentViewController; p; p = p.parentViewController) if (p == c) { *holder = *holder ?: c; return nil; }
  return c;
}

/// Text that is set to Attributed in Interface Builder. Its attributes have the names that NSAttributedString uses.
static NSAttributedString *Styled(SIMNibContext *nib, NSArray *fragments) {
  NSMutableAttributedString *out = [NSMutableAttributedString new];
  for (NSDictionary *fragment in fragments) {
    NSMutableDictionary *attributes = [NSMutableDictionary new];
    for (NSString *key in fragment) {
      if ([key isEqual:@"string"]) continue;
      NSDictionary *style = [fragment[key] isKindOfClass:NSDictionary.class] ? fragment[key][@"paragraphStyle"] : nil;
      if (style) {
        NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
        for (NSString *name in style) @try { [p setValue:style[name] forKey:name]; } @catch (NSException *e) { Missing(@"paragraphs have no %@", name); }
        attributes[NSParagraphStyleAttributeName] = p;
        continue;
      }
      NSString *name = [key isEqual:@"NSFont"] ? NSFontAttributeName : [key isEqual:@"NSColor"] ? NSForegroundColorAttributeName : key;
      attributes[name] = [nib value:fragment[key]];
    }
    [out appendAttributedString:[[NSAttributedString alloc] initWithString:fragment[@"string"] attributes:attributes]];
  }
  return out;
}

@implementation SIMNibContext

- (instancetype)init {
  if ((self = [super init])) {
    _objects = [NSMutableDictionary new];
    _removed = [NSMutableSet new];
    _pending = [NSMutableArray new];
    _collections = [NSMutableDictionary new];
    _kept = [NSMutableArray new];
    _late = [NSMutableArray new];
  }
  return self;
}

/// The controller is looked up separately so that the context does not keep it alive.
- (id)find:(NSString *)identifier {
  return [identifier isEqual:self.controllerID] ? self.controller : self.objects[identifier];
}

- (NSString *)text:(id)v {
  if (![v isKindOfClass:[NSDictionary class]]) return v;
  if (!self.table) return v[@"string"];
  // A bundle answers with the key when there is neither a translation nor a text
  NSString *none = @"\u200B\uFFFC", *s = [self.bundle localizedStringForKey:v[@"key"] value:[v[@"string"] length] ? v[@"string"] : none table:self.table];
  return [s isEqual:none] ? v[@"string"] : s;
}

/// What a value in the file stands for. NSNull means nil.
- (id)value:(id)v {
  if ([v isKindOfClass:[NSArray class]]) {
    NSMutableArray *out = [NSMutableArray new];
    for (id item in v) { id x = [self value:item]; if (x) [out addObject:x]; }
    return out;
  }
  if (![v isKindOfClass:[NSDictionary class]]) return v;
  NSArray *a;
  if (v[@"string"]) return [self text:v];
  if (v[@"color"] || v[@"systemColor"] || v[@"namedColor"]) return Color(v, self.bundle);
  if (v[@"font"]) return Font(v[@"font"]);
  if (v[@"image"]) return Image(v, self.bundle);
  if (v[@"buttonConfiguration"]) return [self buttonConfiguration:v[@"buttonConfiguration"]];
  if (v[@"symbolConfiguration"]) return Symbols(v[@"symbolConfiguration"]);
  if (v[@"object"]) return [self make:v[@"object"]];
  if (v[@"textAttributes"]) {
    NSMutableDictionary *out = [NSMutableDictionary new];
    out[NSForegroundColorAttributeName] = [self value:v[@"textAttributes"][@"foregroundColor"]];
    out[NSFontAttributeName] = [self value:v[@"textAttributes"][@"font"]];
    return out;
  }
  if (v[@"date"]) return [NSDate dateWithTimeIntervalSinceReferenceDate:[v[@"date"] doubleValue]];
  if (v[@"locale"]) return [NSLocale localeWithLocaleIdentifier:v[@"locale"]];
  if (v[@"timeZone"]) return [NSTimeZone timeZoneWithName:v[@"timeZone"]];
  if ((a = v[@"rect"])) { CGRect r = CGRectMake(N(a, 0), N(a, 1), N(a, 2), N(a, 3)); return [NSValue valueWithBytes:&r objCType:@encode(CGRect)]; }
  if ((a = v[@"size"])) { CGSize s = CGSizeMake(N(a, 0), N(a, 1)); return [NSValue valueWithBytes:&s objCType:@encode(CGSize)]; }
  if ((a = v[@"point"])) { CGPoint p = CGPointMake(N(a, 0), N(a, 1)); return [NSValue valueWithBytes:&p objCType:@encode(CGPoint)]; }
  if ((a = v[@"insets"] ?: v[@"directionalInsets"])) {
    UIEdgeInsets i = UIEdgeInsetsMake(N(a, 0), N(a, 1), N(a, 2), N(a, 3));  // NSDirectionalEdgeInsets has the same layout
    return [NSValue valueWithBytes:&i objCType:@encode(UIEdgeInsets)];
  }
  if (v[@"attributedString"]) return Styled(self, v[@"attributedString"]);
  Missing(@"values of the kind %@ are not supported yet", [[v allKeys] componentsJoinedByString:@", "]);
  return nil;
}

/// Old apps declare their outlets as instance variables, without a property.
static BOOL SetVariable(id object, NSString *key, id value) {
  NSString *big = [[key substringToIndex:1].uppercaseString stringByAppendingString:[key substringFromIndex:1]];
  Ivar found = NULL;
  for (NSString *name in @[[@"_" stringByAppendingString:key], [@"_is" stringByAppendingString:big], key, [@"is" stringByAppendingString:big]])
    if ((found = class_getInstanceVariable(object_getClass(object), name.UTF8String))) break;
  if (!found || (!value && *ivar_getTypeEncoding(found) != '@')) return NO;
  // GNUstep's key-value coding knows nothing of weak variables, and the runtime only tells by its own flags (objc_ivar in libobjc2).
  struct { const char *name, *type; int *offset; uint32_t size, flags; } *v = (void *)found;
  if (*v->type == '@' && (v->flags & 3) == 2) object_setIvar(object, found, value);
  else [object setValue:value forKey:key];
  return YES;
}
- (void)set:(NSString *)path of:(id)object to:(id)value {
  NSRange dot = [path rangeOfString:@"."];
  if (dot.length) {
    id next = [object valueForKey:[path substringToIndex:dot.location]];
    if (next) [self set:[path substringFromIndex:NSMaxRange(dot)] of:next to:value];
    return;
  }
  NSString *name = [NSString stringWithFormat:@"set%@%@:", [path substringToIndex:1].uppercaseString, [path substringFromIndex:1]];
  SEL setter = NSSelectorFromString(name);
  NSMethodSignature *signature = [object methodSignatureForSelector:setter];
  if (value == [NSNull null]) value = nil;
  if (!signature) {
    if (SetVariable(object, path, value)) return;
    // Apps may take any key they like; UIKit's own keys are only absent when UIKit is incomplete.
    SEL undefined = @selector(setValue:forUndefinedKey:);
    IMP own = class_getMethodImplementation([object class], undefined);
    if (own != class_getMethodImplementation([NSObject class], undefined) && own != class_getMethodImplementation([UIResponder class], undefined)) [object setValue:value forKey:path];
    else Missing(@"%@ has no property %@", [object class], path);
    return;
  }
  if ([value isEqual:@"automatic"] && [path isEqualToString:@"estimatedItemSize"]) value = [NSValue valueWithBytes:&UICollectionViewFlowLayoutAutomaticSize objCType:@encode(CGSize)];
  const char *type = [signature getArgumentTypeAtIndex:2];
  while (strchr("rnNoORV", *type)) type++;
  if (*type == '{') {
    NSUInteger size;
    NSGetSizeAndAlignment(type, &size, NULL);
    NSUInteger given = 0;
    if ([value isKindOfClass:[NSValue class]]) NSGetSizeAndAlignment([value objCType], &given, NULL);
    if (given != size) { Missing(@"%@.%@ got a value of the wrong type", [object class], path); return; }
    void *bytes = calloc(1, size);
    [value getValue:bytes];
    NSInvocation *call = [NSInvocation invocationWithMethodSignature:signature];
    call.selector = setter;
    [call setArgument:bytes atIndex:2];
    [call invokeWithTarget:object];
    free(bytes);
  } else if (*type == '@' || (value && [value isKindOfClass:[NSNumber class]] && *type != '^')) {
    [object setValue:value forKey:path];
  } else {
    // As on iOS, a UIColor for layer.borderColor has no effect.
    Missing(@"%@.%@ cannot be set from a nib", [object class], path);
  }
}

#pragma mark Objects

- (id)make:(NSDictionary *)node { return [self make:node creator:nil]; }

- (id)make:(NSDictionary *)node creator:(id (^)(NSCoder *))creator {
  NSString *name = node[@"class"], *custom = node[@"customClass"];
  Class c = Nil;
  if (custom) {
    if (node[@"customModule"]) c = NSClassFromString([NSString stringWithFormat:@"%@.%@", node[@"customModule"], custom]);
    if (!c) c = ClassNamed(custom);
    if (!c) c = SwiftClassNamed(node[@"customModule"], custom);
    if (!c) NSLog(@"Unknown class %@ in Interface Builder file.", custom);
  }
  if (!c) c = ClassNamed(name);
  if (!c) {
    Missing(@"UIKit has no %@", name);
    if (node[@"subviews"] || node[@"properties"][@"frame"]) c = [UIView class];
    if (!c && [name hasSuffix:@"Controller"]) c = [UIViewController class];
    if (!c) return nil;
  }
  SIMNibCoder *coder = [SIMNibCoder new];
  coder.context = self;
  coder.node = node;
  id object = creator ? creator(coder) : nil;
  if (!object) {
    if ([c instancesRespondToSelector:@selector(initWithCoder:)]) {
      object = [(id<NSCoding>)[c alloc] initWithCoder:coder];
      object = [object awakeAfterUsingCoder:coder];  // may give another object, such as a view from a file of its own
    } else {
      object = [c new];
      [self decode:node into:object];
    }
  }
  return object;
}

/// 0, or how many trait conditions hold. -1 if one does not.
- (int)match:(NSDictionary *)variation {
  CGSize s = SIMWindowBounds().size;
  // iPhones are compact across in portrait. Real size classes come from UITraitCollection, once UIKit has it.
  NSString *width = s.width >= 768 ? @"regular" : @"compact", *height = s.height > s.width || s.height >= 768 ? @"regular" : @"compact";
  int n = 0;
  if (variation[@"widthClass"]) { if (![variation[@"widthClass"] isEqual:width]) return -1; n++; }
  if (variation[@"heightClass"]) { if (![variation[@"heightClass"] isEqual:height]) return -1; n++; }
  return n;
}
/// Those that apply, the most specific last.
- (NSArray *)matching:(NSArray *)variations {
  NSMutableArray *out = [NSMutableArray new];
  for (int n = 0; n <= 2; n++) for (NSDictionary *v in variations) if ([self match:v] == n) [out addObject:v];
  return out;
}

- (void)apply:(NSDictionary *)properties to:(id)object {
  for (NSString *key in [properties.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
    id v = properties[key];
    if ([v isKindOfClass:[NSDictionary class]] && v[@"configure"]) {
      id part = [object respondsToSelector:NSSelectorFromString(key)] ? [object valueForKey:key] : nil;
      id own = part && v[@"configure"][@"customClass"] && [@[ @"navigationBar", @"toolbar", @"tabBar" ] containsObject:key] ? [self make:v[@"configure"]] : nil;
      if ([own isKindOfClass:[UIView class]]) [object setValue:own forKey:key];  // a bar of the app's own class
      else if (part) [self decode:v[@"configure"] into:part]; else Missing(@"%@ has no %@", [object class], key);
    } else if ([key isEqualToString:@"spacing"] && [v isEqual:@"system"]) {
      [self set:key of:object to:@(FLT_MIN)];  // UIStackViewSpacingUseSystem
    } else if ([key isEqualToString:@"view"] && [object isKindOfClass:[UIViewController class]]) {
      continue;  // Made when it is first needed.
    } else if ([key isEqualToString:@"animating"]) {
      if ([v boolValue] && [object respondsToSelector:NSSelectorFromString(@"startAnimating")])
        ((void (*)(id, SEL))objc_msgSend)(object, NSSelectorFromString(@"startAnimating"));
    } else {
      id value = [self value:v];
      if (value) [self set:key of:object to:value];
    }
  }
}

- (void)decode:(NSDictionary *)node into:(id)object {
  NSString *identifier = node[@"id"];
  if (identifier && ![identifier isEqual:self.controllerID]) self.objects[identifier] = object;
  [self.pending addObject:@[ node, object ]];
  for (NSDictionary *v in [self matching:node[@"variations"]]) {
    [self.removed addObjectsFromArray:v[@"removeSubviews"] ?: @[]];
    [self.removed addObjectsFromArray:v[@"removeConstraints"] ?: @[]];
    for (NSString *key in @[ @"addSubviews", @"addConstraints" ]) for (NSString *i in v[key]) [self.removed removeObject:i];
  }
  // The file says when a view takes no touches, also for pictures and labels, which take none when made in code.
  if ([object isKindOfClass:[UIImageView class]] || [object isKindOfClass:[UILabel class]]) ((UIView *)object).userInteractionEnabled = YES;
  [self addSegments:node[@"segments"] to:object];  // before the properties choose one
  [self apply:node[@"properties"] to:object];
  for (NSDictionary *v in [self matching:node[@"variations"]]) [self apply:v[@"properties"] to:object];

  [(NSDictionary<NSString *, NSString *> *)node[@"guides"] enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *guide, BOOL *stop) {
    if ([object isKindOfClass:[UIViewController class]]) { self.objects[guide] = name; return; }
    id value = [object respondsToSelector:NSSelectorFromString(name)] ? [object valueForKey:name] : nil;
    if (value) self.objects[guide] = value; else Missing(@"%@ has no %@", [object class], name);
  }];
  if ([object isKindOfClass:[UIView class]]) [self decodeView:node into:object];
  // The states of a button with a configuration only hold what Interface Builder put there first, such as the title "Button".
  if ([object isKindOfClass:[UIButton class]] && !node[@"properties"][@"configuration"]) for (NSDictionary *state in node[@"states"]) [self apply:state toButton:object];
}

- (UIButtonConfiguration *)buttonConfiguration:(NSDictionary *)v {
  SEL make = NSSelectorFromString([v[@"style"] ?: @"plain" stringByAppendingString:@"ButtonConfiguration"]);
  if (![UIButtonConfiguration respondsToSelector:make]) { Missing(@"UIButtonConfiguration has no %@", NSStringFromSelector(make)); make = @selector(plainButtonConfiguration); }
  UIButtonConfiguration *c = ((id (*)(id, SEL))objc_msgSend)([UIButtonConfiguration class], make);
  NSDictionary *names = @{
    @"imagePlacement" : @{@"top" : @1, @"leading" : @2, @"bottom" : @4, @"trailing" : @8, @"all" : @15},
    @"cornerStyle" : @{@"fixed" : @(-1), @"dynamic" : @0, @"small" : @1, @"medium" : @2, @"large" : @3, @"capsule" : @4},
    @"buttonSize" : @{@"medium" : @0, @"small" : @1, @"mini" : @2, @"large" : @3},
    @"titleAlignment" : @{@"automatic" : @0, @"leading" : @1, @"center" : @2, @"trailing" : @3},
  };
  for (NSString *key in v) {
    if ([key isEqualToString:@"style"]) continue;
    if ([key isEqualToString:@"font"]) {
      UIFont *font = Font(v[key][@"font"] ?: v[key]);
      c.titleTextAttributesTransformer = ^(NSDictionary *a) { NSMutableDictionary *m = [a mutableCopy]; m[NSFontAttributeName] = font; return m; };
      continue;
    }
    id value = names[key] ? names[key][v[key]] : [v[key] isKindOfClass:[NSDictionary class]] ? [self value:v[key]] : v[key];
    if (value) [self set:key of:c to:value]; else Missing(@"%@ of a button's configuration can't be %@", key, v[key]);
  }
  return c;
}
- (void)apply:(NSDictionary *)state toButton:(UIButton *)button {
  NSUInteger flag = [state[@"state"] unsignedIntegerValue];
  for (NSString *key in state) {
    if ([key isEqualToString:@"state"]) continue;
    if ([key isEqualToString:@"symbolConfiguration"]) { [button setPreferredSymbolConfiguration:[self value:state[key]] forImageInState:flag]; continue; }
    SEL s = NSSelectorFromString([NSString stringWithFormat:@"set%@%@:forState:", [key substringToIndex:1].uppercaseString, [key substringFromIndex:1]]);
    if (![button respondsToSelector:s]) { Missing(@"UIButton has no %@", NSStringFromSelector(s)); continue; }
    ((void (*)(id, SEL, id, NSUInteger))objc_msgSend)(button, s, [self value:state[key]], flag);
  }
}

- (void)decodeView:(NSDictionary *)node into:(UIView *)view {
  NSDictionary *p = node[@"priorities"];
  if (p[@"horizontalHugging"]) [view setContentHuggingPriority:[p[@"horizontalHugging"] floatValue] forAxis:UILayoutConstraintAxisHorizontal];
  if (p[@"verticalHugging"]) [view setContentHuggingPriority:[p[@"verticalHugging"] floatValue] forAxis:UILayoutConstraintAxisVertical];
  if (p[@"horizontalResistance"]) [view setContentCompressionResistancePriority:[p[@"horizontalResistance"] floatValue] forAxis:UILayoutConstraintAxisHorizontal];
  if (p[@"verticalResistance"]) [view setContentCompressionResistancePriority:[p[@"verticalResistance"] floatValue] forAxis:UILayoutConstraintAxisVertical];
  for (NSString *key in @[ @"subviews", @"arrangedSubviews" ])
    for (NSDictionary *child in node[key]) {
      if (child[@"existing"]) {
        id part = nil;
        for (UIView *v = view; v && !part; v = v.superview)
          if ([v respondsToSelector:NSSelectorFromString(child[@"existing"])]) part = [v valueForKey:child[@"existing"]];
        if (part) { [self decode:child into:part]; continue; }
      }
      UIView *made = [self make:child];
      if (!made || [self.removed containsObject:child[@"id"]]) continue;
      if ([key isEqualToString:@"arrangedSubviews"]) [(UIStackView *)view addArrangedSubview:made]; else [view addSubview:made];
    }
  SEL registers = NSSelectorFromString([view isKindOfClass:NSClassFromString(@"UITableView")] ? @"registerNib:forCellReuseIdentifier:"
                                                                                              : @"registerNib:forCellWithReuseIdentifier:");
  for (NSDictionary *cell in node[@"prototypes"]) {
    [self nameSegues:cell];
    if (!cell[@"reuseIdentifier"]) continue;
    if ([view respondsToSelector:registers])
      ((void (*)(id, SEL, id, id))objc_msgSend)(view, registers, [self nibForCell:cell], cell[@"reuseIdentifier"]);
    else Missing(@"%@ cannot register cells", [view class]);
  }
  if ([view isKindOfClass:[UICollectionView class]])
    for (NSString *key in @[ @"sectionHeaderView", @"sectionFooterView" ]) {
      NSDictionary *part = node[key];
      if (part[@"reuseIdentifier"])
        [(UICollectionView *)view registerNib:[self nibForCell:part] forSupplementaryViewOfKind:[key isEqual:@"sectionHeaderView"] ? UICollectionElementKindSectionHeader : UICollectionElementKindSectionFooter withReuseIdentifier:part[@"reuseIdentifier"]];
    }
  // A table with prototypes can carry an empty list of sections.
  if ([node[@"sections"] count] && [view isKindOfClass:[UITableView class]]) {
    NSMutableArray *sections = [NSMutableArray new];
    for (NSDictionary *s in node[@"sections"]) {
      NSMutableArray *cells = [NSMutableArray new], *heights = [NSMutableArray new];
      for (NSDictionary *c in s[@"cells"]) {
        id cell = [self make:c];
        if (!cell) continue;
        [cells addObject:cell];
        [heights addObject:c[@"rowHeight"] ?: @(((UITableView *)view).rowHeight)];  // a row without a height of its own has the table's, which may be automatic
      }
      NSMutableDictionary *d = [@{@"cells" : cells, @"heights" : heights} mutableCopy];
      if (s[@"headerTitle"]) d[@"header"] = [self text:s[@"headerTitle"]];
      if (s[@"footerTitle"]) d[@"footer"] = [self text:s[@"footerTitle"]];
      [sections addObject:d];
    }
    ((UITableView *)view).simStaticSections = sections;
  }
}
- (void)addSegments:(NSArray *)segments to:(id)object {
  if (![object isKindOfClass:[UISegmentedControl class]]) return;
  NSUInteger i = 0;
  for (NSDictionary *s in segments) {
    id title = [self value:s[@"title"]], image = title ? nil : [self value:s[@"image"]];
    if (image) [object insertSegmentWithImage:image atIndex:i animated:NO]; else [object insertSegmentWithTitle:title ?: @"" atIndex:i animated:NO];
    if (s[@"enabled"]) [object setEnabled:[s[@"enabled"] boolValue] forSegmentAtIndex:i];
    i++;
  }
}

#pragma mark Constraints

/// A view or guide, and the attribute to use with it.
- (id)item:(NSDictionary *)end attribute:(NSLayoutAttribute *)attribute {
  *attribute = [end[@"attribute"] integerValue];
  id item = [self find:end[@"item"]];
  if ([item isKindOfClass:[UIView class]]) return [self.removed containsObject:end[@"item"]] ? nil : item;
  if (![item isKindOfClass:[NSString class]]) return item;
  // topLayoutGuide and bottomLayoutGuide, which the safe area replaced. Their inner edge is the edge of the safe area.
  BOOL top = [item isEqualToString:@"topLayoutGuide"];
  if (*attribute == NSLayoutAttributeTop || *attribute == NSLayoutAttributeBottom) {
    BOOL inner = top == (*attribute == NSLayoutAttributeBottom);
    *attribute = top ? NSLayoutAttributeTop : NSLayoutAttributeBottom;
    return inner ? self.controller.view.safeAreaLayoutGuide : self.controller.view;
  }
  return self.controller.view.safeAreaLayoutGuide;
}

- (void)constrain:(NSDictionary *)node {
  NSMutableArray *active = [NSMutableArray new];
  for (NSDictionary *c in node[@"constraints"]) {
    NSLayoutAttribute first, second = NSLayoutAttributeNotAnAttribute;
    id a = [self item:c[@"first"] attribute:&first], b = nil;
    if (c[@"second"]) b = [self item:c[@"second"] attribute:&second];
    if (!a || (c[@"second"] && !b)) continue;
    double constant = [c[@"constant"] doubleValue], priority = c[@"priority"] ? [c[@"priority"] doubleValue] : 1000;
    for (NSDictionary *v in [self matching:c[@"variations"]]) {
      if (v[@"constant"]) constant = [v[@"constant"] doubleValue];
      if (v[@"priority"]) priority = [v[@"priority"] doubleValue];
    }
    NSLayoutConstraint *made = [NSLayoutConstraint constraintWithItem:a attribute:first relatedBy:[c[@"relation"] integerValue] toItem:b attribute:second
                                                           multiplier:c[@"multiplier"] ? [c[@"multiplier"] doubleValue] : 1 constant:constant];
    made.priority = priority;
    made.identifier = c[@"identifier"];
    if (c[@"id"]) self.objects[c[@"id"]] = made;
    if (![self.removed containsObject:c[@"id"]]) [active addObject:made];
  }
  [NSLayoutConstraint activateConstraints:active];
}

#pragma mark Connections

- (NSString *)kindOfPlaceholder:(NSString *)identifier { return self.placeholders[identifier][@"kind"]; }

- (void)connect:(NSDictionary *)node object:(id)object {
  NSMutableDictionary<NSString *, NSMutableArray *> *late = [NSMutableDictionary new];
  void (^wait)(NSString *, NSDictionary *) = ^(NSString *kind, NSDictionary *connection) {
    if (!late[kind]) late[kind] = [NSMutableArray new];
    [late[kind] addObject:connection];
  };
  for (NSDictionary *o in node[@"outlets"]) {
    id target = [self find:o[@"destination"]];
    if (target) [self set:o[@"property"] of:object to:target]; else wait(@"outlets", o);
  }
  for (NSDictionary *o in node[@"outletCollections"]) {
    id target = [self find:o[@"destination"]];
    if (!target) { wait(@"outletCollections", o); continue; }
    NSString *property = o[@"property"];
    if ([property isEqualToString:@"gestureRecognizers"]) { [object addGestureRecognizer:target]; continue; }
    NSString *key = [NSString stringWithFormat:@"%p.%@", object, property];
    if (!self.collections[key]) self.collections[key] = [NSMutableArray new];
    [self.collections[key] addObject:target];
    [self set:property of:object to:[self.collections[key] copy]];
  }
  for (NSDictionary *a in node[@"actions"]) {
    SEL action = NSSelectorFromString(a[@"selector"]);
    id target = [self find:a[@"destination"]];
    if (!target && ![[self kindOfPlaceholder:a[@"destination"]] isEqual:@"firstResponder"]) { wait(@"actions", a); continue; }
    [self send:action to:target from:object events:[a[@"events"] unsignedIntegerValue]];
  }
  if (late.count && self.controllerID && !self.controller.viewIfLoaded)
    [self.late addObject:@[ late, object == self.controller ? [NSNull null] : object ]];
  if (!self.controller) return;
  for (NSDictionary *s in node[@"segues"]) [self prepare:s from:object];
}

- (void)send:(SEL)action to:(id)target from:(id)object events:(NSUInteger)events {
  if ([object isKindOfClass:[UIControl class]]) {
    [object addTarget:target action:action forControlEvents:events ?: UIControlEventTouchUpInside];
  } else if ([object isKindOfClass:[UIGestureRecognizer class]]) {
    [object addTarget:target action:action];
  } else if ([object respondsToSelector:@selector(setTarget:)]) {
    [object setValue:target forKey:@"target"];
    ((void (*)(id, SEL, SEL))objc_msgSend)(object, @selector(setAction:), action);
  } else {
    Missing(@"%@ cannot send actions", [object class]);
  }
}

- (void)finish { [self finishViews:self.pending late:nil controller:nil]; }

- (void)finishViews:(NSArray *)done late:(NSArray *)late controller:(UIViewController *)controller {
  self.pending = [NSMutableArray new];
  for (NSArray *pair in done) [self constrain:pair[0]];
  for (NSArray *pair in done)
    for (NSDictionary *a in pair[0][@"runtimeAttributes"]) {
      id value = [self value:a[@"value"]];
      if (value) [self set:a[@"keyPath"] of:pair[1] to:value];
    }
  for (NSArray *pair in late) [self connect:pair[0] object:pair[1] == [NSNull null] ? controller : pair[1]];
  for (NSArray *pair in done) [self connect:pair[0] object:pair[1]];
  for (NSString *identifier in self.placeholders)
    if ([self.placeholders[identifier][@"kind"] isEqual:@"owner"] && self.objects[identifier])
      [self connect:self.placeholders[identifier] object:self.objects[identifier]];
  for (NSArray *pair in done) [pair[1] awakeFromNib];
}

#pragma mark Segues

- (UIViewController *)destination:(NSDictionary *)s sender:(id)sender {
  UIViewController *source = self.controller;
  id (^creator)(NSCoder *) = nil;
  NSString *name = s[@"destinationCreationSelector"];
  SEL action = name ? NSSelectorFromString(name) : NULL;
  if (action && [source respondsToSelector:action]) {
    NSUInteger extra = [name componentsSeparatedByString:@":"].count - 2;
    creator = ^id(NSCoder *coder) {
      // Swift and Objective-C both return this object without ownership.
      if (extra == 0) return ((id(*)(id, SEL, id))objc_msgSend)(source, action, coder);
      if (extra == 1) return ((id(*)(id, SEL, id, id))objc_msgSend)(source, action, coder, sender);
      return ((id(*)(id, SEL, id, id, id))objc_msgSend)(source, action, coder, sender, s[@"identifier"]);
    };
  }
  return [self.storyboard simControllerWithID:s[@"destination"] creator:creator];
}

- (UIStoryboardSegue *)segue:(NSDictionary *)s to:(UIViewController *)destination {
  Class c = Nil;
  if (s[@"customClass"]) {
    if (s[@"customModule"]) c = NSClassFromString([NSString stringWithFormat:@"%@.%@", s[@"customModule"], s[@"customClass"]]);
    if (!c) c = NSClassFromString(s[@"customClass"]);
  }
  if (c) return [[c alloc] initWithIdentifier:s[@"identifier"] source:self.controller destination:destination];
  __weak UIViewController *source = self.controller;
  NSString *kind = s[@"kind"];
  BOOL animated = s[@"animates"] ? [s[@"animates"] boolValue] : YES;
  return [UIStoryboardSegue segueWithIdentifier:s[@"identifier"] source:source destination:destination performHandler:^{
    BOOL shows = [kind isEqualToString:@"show"] || [kind isEqualToString:@"push"] || [kind isEqualToString:@"showDetail"];
    SEL show = NSSelectorFromString([kind isEqualToString:@"showDetail"] ? @"showDetailViewController:sender:" : @"showViewController:sender:");
    SEL present = NSSelectorFromString(@"presentViewController:animated:completion:");
    if (shows && [source respondsToSelector:show]) ((void (*)(id, SEL, id, id))objc_msgSend)(source, show, destination, nil);
    else if ([source respondsToSelector:present]) ((void (*)(id, SEL, id, BOOL, id))objc_msgSend)(source, present, destination, animated, nil);
    else Missing(@"UIViewController cannot present another one, so a %@ segue did nothing", kind);
  }];
}

- (void)run:(NSDictionary *)s sender:(id)sender {
  UIViewController *source = self.controller;
  NSString *identifier = s[@"identifier"];
  if ([s[@"kind"] isEqual:@"unwind"]) {
    SEL action = NSSelectorFromString(s[@"unwindAction"]);
    // Outwards from the source: its parents, whoever presented it, and what those hold.
    UIViewController *holder = nil;
    for (UIViewController *c = source; c;) {
      c = c.parentViewController ?: c.presentingViewController;
      UIViewController *found = UnwindTarget(c, action, source, sender, &holder);
      if (!found && !(c.parentViewController ?: c.presentingViewController)) found = holder;
      if (!found) continue;
      UIStoryboardSegue *segue = [[UIStoryboardSegue alloc] initWithIdentifier:identifier source:source destination:found];
      [source prepareForSegue:segue sender:sender];
      ((void (*)(id, SEL, id))objc_msgSend)(found, action, segue);
      UINavigationController *n = found.navigationController;
      BOOL covered = found.presentedViewController != nil;
      if (n && n.topViewController != found && [n.viewControllers containsObject:found]) [n popToViewController:found animated:!covered];
      if (covered) [found dismissViewControllerAnimated:YES completion:nil];
      [segue perform];
      for (UIViewController *p = found.parentViewController, *to = found; p; to = p, p = p.parentViewController) [p unwindForSegue:segue towardsViewController:to];
      return;
    }
    Missing(@"no open view controller has %@, so an unwind segue did nothing", s[@"unwindAction"]);
    return;
  }
  UIViewController *destination = [self destination:s sender:sender];
  if (!destination) return;
  for (NSString *key in @[ @"modalPresentationStyle", @"modalTransitionStyle" ]) if (s[key]) [self set:key of:destination to:s[key]];
  UIStoryboardSegue *segue = [self segue:s to:destination];
  [source prepareForSegue:segue sender:sender];
  [segue perform];
}

- (void)prepare:(NSDictionary *)s from:(id)object {
  UIViewController *controller = self.controller;
  NSString *kind = s[@"kind"];
  if ([kind isEqualToString:@"embed"]) {
    UIViewController *child = [self destination:s sender:nil];
    if (!child) return;
    [controller prepareForSegue:[[UIStoryboardSegue alloc] initWithIdentifier:s[@"identifier"] source:controller destination:child] sender:nil];
    [controller addChildViewController:child];
    child.view.translatesAutoresizingMaskIntoConstraints = YES;  // whatever the page's own storyboard says: it has to fill the container
    child.view.frame = [object bounds];
    child.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [object addSubview:child.view];
    [child didMoveToParentViewController:controller];
    return;
  }
  if ([kind isEqualToString:@"relationship"]) {
    NSNumber *column = @{@"masterViewController" : @0, @"supplementaryViewController" : @1, @"detailViewController" : @2, @"compactViewController" : @3}[s[@"relationship"] ?: @""];
    if (column && [controller isKindOfClass:[UISplitViewController class]]) {
      UIViewController *child = [self destination:s sender:nil];
      if (child) [(UISplitViewController *)controller simSetFromNib:child column:column.integerValue];
      return;
    }
    if (![controller respondsToSelector:@selector(setViewControllers:)]) { Missing(@"%@ cannot hold other controllers", [controller class]); return; }
    UIViewController *child = [self destination:s sender:nil];
    if (child) [controller setValue:[([controller valueForKey:@"viewControllers"] ?: @[]) arrayByAddingObject:child] forKey:@"viewControllers"];
    return;
  }
  NSMutableDictionary *named = objc_getAssociatedObject(controller, &kSegues);
  if (!named) objc_setAssociatedObject(controller, &kSegues, named = [NSMutableDictionary new], OBJC_ASSOCIATION_RETAIN);
  if (s[@"identifier"]) named[s[@"identifier"]] = s;
  if (object == controller) return;
  SIMSegueTrigger *trigger = [SIMSegueTrigger new];
  trigger.context = self;
  trigger.segue = s;
  NSMutableArray *triggers = objc_getAssociatedObject(object, &kTriggers) ?: [NSMutableArray new];
  [triggers addObject:trigger];
  objc_setAssociatedObject(object, &kTriggers, triggers, OBJC_ASSOCIATION_RETAIN);
  // The table or grid fires it.
  if ([object isKindOfClass:[UITableViewCell class]] || [object isKindOfClass:[UICollectionViewCell class]]) { ((UITableViewCell *)object).simSelectTrigger = trigger; return; }
  [self send:@selector(fire:) to:trigger from:object events:0];
}

- (BOOL)loadView:(NSDictionary *)node {
  UIViewController *controller = self.controller;
  UIView *view = node ? [self make:node] : nil;
  if (!view) return NO;
  controller.view = view;
  NSArray *late = self.late;
  self.late = [NSMutableArray new];
  NSArray *made = self.pending;
  [self finishViews:made late:late controller:controller];
  // The views belong to the controller now; holding on to them would keep it alive.
  [self.objects removeAllObjects];
  [self.collections removeAllObjects];
  return YES;
}

/// A page can perform the named segues of its row templates before there is a row.
- (void)nameSegues:(id)node {
  if ([node isKindOfClass:[NSArray class]]) { for (id n in node) [self nameSegues:n]; return; }
  if (![node isKindOfClass:[NSDictionary class]]) return;
  for (NSString *key in node) if (![key isEqual:@"segues"]) [self nameSegues:node[key]];
  for (NSDictionary *s in node[@"segues"]) {
    if (!s[@"identifier"] || [s[@"kind"] isEqual:@"embed"]) continue;
    NSMutableDictionary *named = objc_getAssociatedObject(self.controller, &kSegues);
    if (!named) objc_setAssociatedObject(self.controller, &kSegues, named = [NSMutableDictionary new], OBJC_ASSOCIATION_RETAIN);
    if (!named[s[@"identifier"]]) named[s[@"identifier"]] = s;
  }
}

- (UINib *)nibForCell:(NSDictionary *)cell {
  NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"version" : @1, @"objects" : @[ cell ], @"placeholders" : @{}} options:0 error:NULL];
  UINib *nib = [UINib nibWithData:data bundle:self.bundle];
  [nib setValue:self.table forKey:@"table"];
  nib.simParent = self;
  return nib;
}
@end

@implementation SIMNibCoder
- (BOOL)allowsKeyedCoding { return YES; }
- (BOOL)requiresSecureCoding { return NO; }
- (id)raw:(NSString *)key { return self.node[@"properties"][key] ?: self.node[@"create"][key] ?: self.node[key]; }
- (BOOL)containsValueForKey:(NSString *)key { return [self raw:key] != nil; }
- (id)decodeObjectForKey:(NSString *)key { return [self raw:key] ? [self.context value:[self raw:key]] : nil; }
- (id)decodeObjectOfClass:(Class)c forKey:(NSString *)key { return [self decodeObjectForKey:key]; }
- (id)decodeObjectOfClasses:(NSSet *)c forKey:(NSString *)key { return [self decodeObjectForKey:key]; }
- (id)number:(NSString *)key { id v = [self raw:key]; return [v isKindOfClass:[NSNumber class]] ? v : nil; }
- (BOOL)decodeBoolForKey:(NSString *)key { return [[self number:key] boolValue]; }
- (NSInteger)decodeIntegerForKey:(NSString *)key { return [[self number:key] integerValue]; }
- (int)decodeIntForKey:(NSString *)key { return [[self number:key] intValue]; }
- (int32_t)decodeInt32ForKey:(NSString *)key { return [[self number:key] intValue]; }
- (int64_t)decodeInt64ForKey:(NSString *)key { return [[self number:key] longLongValue]; }
- (float)decodeFloatForKey:(NSString *)key { return [[self number:key] floatValue]; }
- (double)decodeDoubleForKey:(NSString *)key { return [[self number:key] doubleValue]; }
@end

@implementation NSObject (UINibLoadingAdditions)
- (void)awakeFromNib {}
- (void)prepareForInterfaceBuilder {}
@end

#pragma mark UINib

static NSDictionary *Read(NSData *data) {
  id root = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
  return [root isKindOfClass:[NSDictionary class]] ? root : nil;
}

@implementation UINib {
  NSDictionary *_root;
  NSBundle *_bundle;
  NSString *_name;
}
+ (UINib *)nibWithNibName:(NSString *)name bundle:(NSBundle *)bundle {
  UINib *nib = [self new];
  nib->_name = [name copy];
  nib->_bundle = bundle ?: NSBundle.mainBundle;
  return nib;
}
+ (UINib *)nibWithData:(NSData *)data bundle:(NSBundle *)bundle {
  UINib *nib = [self new];
  nib->_root = Read(data);
  nib->_bundle = bundle ?: NSBundle.mainBundle;
  return nib;
}
- (void)setTable:(NSString *)table { _name = [table copy]; }
- (NSArray *)instantiateWithOwner:(id)owner options:(NSDictionary *)options {
  if (!_root && _name) _root = Read([NSData dataWithContentsOfFile:Find(_bundle, _name, @"nib")]);
  if (!_root)
    [NSException raise:NSInternalInconsistencyException format:@"Could not load NIB in bundle: '%@' with name '%@'", _bundle, _name];
  SIMNibContext *context = [SIMNibContext new];
  context.bundle = _bundle;
  context.table = _name;
  context.placeholders = _root[@"placeholders"];
  if ([owner isKindOfClass:[UIViewController class]]) context.controller = owner;
  SIMNibContext *parent = self.simParent;
  if (parent) { context.controller = parent.controller; context.controllerID = parent.controllerID; context.storyboard = parent.storyboard; }
  for (NSString *identifier in context.placeholders) {
    NSDictionary *p = context.placeholders[identifier];
    id value = [p[@"kind"] isEqual:@"owner"] ? owner : p[@"identifier"] ? options[UINibExternalObjects][p[@"identifier"]] : nil;
    if (value) context.objects[identifier] = value;
  }
  NSMutableArray *top = [NSMutableArray new];
  for (NSDictionary *node in _root[@"objects"]) { id made = [context make:node]; if (made) [top addObject:made]; }
  [context finish];
  if (parent) [context.objects removeAllObjects];  // a segue keeps the context, and the cell keeps the segue
  return top;
}
@end

@implementation NSBundle (UINibLoadingAdditions)
- (NSArray *)loadNibNamed:(NSString *)name owner:(id)owner options:(NSDictionary *)options {
  return [[UINib nibWithNibName:name bundle:self] instantiateWithOwner:owner options:options];
}
@end

#pragma mark UIStoryboard

@implementation UIStoryboard {
  NSDictionary *_root;
  NSBundle *_bundle;
  NSString *_name;
}
+ (UIStoryboard *)storyboardWithName:(NSString *)name bundle:(NSBundle *)bundle {
  UIStoryboard *s = [self new];
  s->_bundle = bundle ?: NSBundle.mainBundle;
  s->_name = [name copy];
  NSString *folder = Find(s->_bundle, name, @"storyboardc");
  s->_root = Read([NSData dataWithContentsOfFile:[folder stringByAppendingPathComponent:@"storyboard.json"]]);
  if (!s->_root)
    [NSException raise:NSInvalidArgumentException format:@"Could not find a storyboard named '%@' in bundle %@", name, s->_bundle];
  return s;
}
- (UIViewController *)instantiateInitialViewController { return [self instantiateInitialViewControllerWithCreator:nil]; }
- (UIViewController *)instantiateInitialViewControllerWithCreator:(NS_NOESCAPE UIStoryboardViewControllerCreator)creator {
  return _root[@"initial"] ? [self simControllerWithID:_root[@"initial"] creator:creator] : nil;
}
- (UIViewController *)instantiateViewControllerWithIdentifier:(NSString *)identifier {
  return [self instantiateViewControllerWithIdentifier:identifier creator:nil];
}
- (UIViewController *)instantiateViewControllerWithIdentifier:(NSString *)identifier creator:(NS_NOESCAPE UIStoryboardViewControllerCreator)creator {
  NSString *scene = _root[@"identifiers"][identifier];
  if (!scene)
    [NSException raise:NSInvalidArgumentException format:@"Storyboard (%@) doesn't contain a view controller with identifier '%@'", _name, identifier];
  return [self simControllerWithID:scene creator:creator];
}
- (UIViewController *)simControllerWithID:(NSString *)sceneID creator:(id (^)(NSCoder *))creator {
  for (NSDictionary *scene in _root[@"scenes"]) {
    if (![scene[@"controller"] isEqual:sceneID]) continue;
    SIMNibContext *context = [SIMNibContext new];
    context.bundle = _bundle;
    context.table = _name;
    context.storyboard = self;
    context.placeholders = scene[@"placeholders"];
    context.controllerID = sceneID;
    UIViewController *controller = nil;
    for (NSDictionary *node in scene[@"objects"]) {
      if (![node[@"id"] isEqual:sceneID]) continue;
      if (node[@"storyboardName"]) {
        UIStoryboard *other = [UIStoryboard storyboardWithName:node[@"storyboardName"] bundle:NamedBundle(node[@"bundleIdentifier"]) ?: _bundle];
        return node[@"referencedIdentifier"] ? [other instantiateViewControllerWithIdentifier:node[@"referencedIdentifier"] creator:creator]
                                             : [other instantiateInitialViewControllerWithCreator:creator];
      }
      controller = [context make:node creator:creator];
      objc_setAssociatedObject(controller, &kNode, node[@"properties"][@"view"][@"object"], OBJC_ASSOCIATION_RETAIN);
    }
    if (!controller) return nil;
    context.controller = controller;
    objc_setAssociatedObject(controller, &kStoryboard, self, OBJC_ASSOCIATION_RETAIN);
    objc_setAssociatedObject(controller, &kContext, context, OBJC_ASSOCIATION_RETAIN);
    for (NSDictionary *node in scene[@"objects"]) {
      id made = [node[@"id"] isEqual:sceneID] ? nil : [context make:node];
      if (made) [context.kept addObject:made];
    }
    [context finish];
    return controller;
  }
  return nil;
}
@end

@implementation SIMSegueTrigger
- (void)fire:(id)sender {
  NSString *identifier = self.segue[@"identifier"] ?: @"";
  if ([self.context.controller shouldPerformSegueWithIdentifier:identifier sender:sender]) [self.context run:self.segue sender:sender];
}
@end

@implementation UIStoryboardSegue { void (^_handler)(void); }
+ (instancetype)segueWithIdentifier:(NSString *)identifier source:(UIViewController *)source destination:(UIViewController *)destination performHandler:(void (^)(void))handler {
  UIStoryboardSegue *segue = [[self alloc] initWithIdentifier:identifier source:source destination:destination];
  segue->_handler = [handler copy];
  return segue;
}
- (instancetype)initWithIdentifier:(NSString *)identifier source:(UIViewController *)source destination:(UIViewController *)destination {
  if ((self = [super init])) {
    _identifier = [identifier copy];
    _sourceViewController = source;
    _destinationViewController = destination;
  }
  return self;
}
- (void)perform { if (_handler) _handler(); }
@end

@implementation UIViewController (UIStoryboard)
- (UIStoryboard *)storyboard { return objc_getAssociatedObject(self, &kStoryboard); }
- (void)performSegueWithIdentifier:(NSString *)identifier sender:(id)sender {
  NSDictionary *segue = objc_getAssociatedObject(self, &kSegues)[identifier];
  if (!segue)
    [NSException raise:NSInvalidArgumentException format:@"Receiver (%@) has no segue with identifier '%@'", self, identifier];
  [(SIMNibContext *)objc_getAssociatedObject(self, &kContext) run:segue sender:sender];
}
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender { return YES; }
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {}
- (BOOL)canPerformUnwindSegueAction:(SEL)action fromViewController:(UIViewController *)from sender:(id)sender { return [self respondsToSelector:action]; }
- (void)unwindForSegue:(UIStoryboardSegue *)segue towardsViewController:(UIViewController *)to {}
@end

#pragma mark For UIKit

IMP SIMSystemMethod(id object, SEL selector) {
  static void *uikit;
  Dl_info info;
  if (!uikit) { dladdr((void *)SIMSystemMethod, &info); uikit = info.dli_fbase; }
  for (Class c = object_getClass(object); c; c = class_getSuperclass(c)) {
    IMP imp = class_getMethodImplementation(c, selector);
    if (dladdr((void *)imp, &info) && info.dli_fbase == uikit) return imp;
  }
  return class_getMethodImplementation(object_getClass(object), selector);
}

void SIMNibDecode(NSCoder *coder, id object) {
  if ([coder isKindOfClass:[SIMNibCoder class]]) [((SIMNibCoder *)coder).context decode:((SIMNibCoder *)coder).node into:object];
}
CGRect SIMNibFrame(NSCoder *coder) {
  if (![coder isKindOfClass:[SIMNibCoder class]]) return CGRectZero;
  NSArray *r = ((SIMNibCoder *)coder).node[@"properties"][@"frame"][@"rect"];
  return CGRectMake(N(r, 0), N(r, 1), N(r, 2), N(r, 3));
}
id SIMNibCreationValue(NSCoder *coder, NSString *key) {
  return [coder isKindOfClass:[SIMNibCoder class]] ? ((SIMNibCoder *)coder).node[@"create"][key] : nil;
}
BOOL SIMNibLoadView(UIViewController *controller, NSString *name, NSBundle *bundle) {
  SIMNibContext *context = objc_getAssociatedObject(controller, &kContext);
  if (context) return [context loadView:objc_getAssociatedObject(controller, &kNode)];
  Dl_info own, uikit;
  if (!name && dladdr((__bridge void *)[controller class], &own) && dladdr((void *)SIMSystemMethod, &uikit) && own.dli_fbase == uikit.dli_fbase) return NO;
  bundle = bundle ?: [NSBundle bundleForClass:[controller class]];
  if (!name) {
    // UIKit's rule: FooViewController loads FooView.nib, or else FooViewController.nib.
    NSString *own = [NSStringFromClass([controller class]) componentsSeparatedByString:@"."].lastObject;
    NSString *shorter = [own hasSuffix:@"Controller"] ? [own substringToIndex:own.length - 10] : nil;
    name = shorter && Find(bundle, shorter, @"nib") ? shorter : Find(bundle, own, @"nib") ? own : nil;
    if (!name) return NO;
  }
  [bundle loadNibNamed:name owner:controller options:nil];
  return controller.viewIfLoaded != nil;
}
