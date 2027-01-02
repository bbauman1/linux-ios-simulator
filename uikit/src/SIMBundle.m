// What Apple's NSBundle accepts and GNUstep's doesn't: a resource type with its dot, as in ".html", a name with its folder, as in
// "art.scnassets/ship.scn", and tables of translations that are property lists. simbuild makes those from string catalogs. And the bundle of a class in a framework is the framework.
#define _GNU_SOURCE
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/runtime.h>

static NSString *Type(NSString *type) { return type.length > 1 && [type hasPrefix:@"."] ? [type substringFromIndex:1] : type; }
static void Split(NSString **name, NSString **folder) {
  NSString *in = (*name).stringByDeletingLastPathComponent;
  if (!in.length || [in isEqual:@"/"]) return;
  *name = (*name).lastPathComponent; *folder = (*folder).length ? [*folder stringByAppendingPathComponent:in] : in;
}
static void Wrap(Class c, SEL s, id (^make)(IMP original)) {
  Method m = class_getInstanceMethod(c, s);
  if (m) method_setImplementation(m, imp_implementationWithBlock(make(method_getImplementation(m))));
}

@interface SIMBundle : NSObject
@end
@implementation SIMBundle
+ (void)load {
  SEL s = @selector(pathForResource:ofType:inDirectory:);
  Wrap(NSBundle.class, s, ^id(IMP old) {
    return ^(NSBundle *b, NSString *name, NSString *type, NSString *folder) { Split(&name, &folder); return ((id (*)(id, SEL, id, id, id))old)(b, s, name, Type(type), folder); };
  });
  SEL l = @selector(pathForResource:ofType:inDirectory:forLocalization:);
  Wrap(NSBundle.class, l, ^id(IMP old) {
    return ^(NSBundle *b, NSString *name, NSString *type, NSString *folder, NSString *language) {
      Split(&name, &folder);
      return ((id (*)(id, SEL, id, id, id, id))old)(b, l, name, Type(type), folder, language);
    };
  });
  SEL a = @selector(pathsForResourcesOfType:inDirectory:);
  Wrap(NSBundle.class, a, ^id(IMP old) {
    return ^(NSBundle *b, NSString *type, NSString *folder) { return ((id (*)(id, SEL, id, id))old)(b, a, Type(type), folder); };
  });
  SEL c = @selector(bundleForClass:);
  Wrap(object_getClass(NSBundle.class), c, ^id(IMP old) {
    return ^id(Class meta, Class cls) {
      Dl_info image;
      if (cls && dladdr((__bridge void *)cls, &image) && image.dli_fname) {
        NSString *folder = [@(image.dli_fname) stringByDeletingLastPathComponent];
        if ([folder.pathExtension isEqual:@"framework"]) {
          // A static framework is a library of its own here and stays beside the app. On iOS its classes are part of the app.
          NSBundle *b = NSBundle.mainBundle;
          NSString *own = b.bundlePath.stringByResolvingSymlinksInPath, *path = folder.stringByResolvingSymlinksInPath;
          if ([own.pathExtension isEqual:@"app"] && ![path hasPrefix:[own stringByAppendingString:@"/"]] &&
              [path hasPrefix:[own.stringByDeletingLastPathComponent stringByAppendingString:@"/"]]) return b;
          if ((b = [NSBundle bundleWithPath:folder.stringByStandardizingPath])) return b;
        }
      }
      return ((id (*)(id, SEL, Class))old)(meta, c, cls);
    };
  });
  // GNUstep's bundles have a folder Resources. Those of iOS are flat.
  SEL r = @selector(resourcePath);
  Wrap(NSBundle.class, r, ^id(IMP old) {
    return ^id(NSBundle *b) {
      NSString *folder = ((id (*)(id, SEL))old)(b, r);
      return [NSFileManager.defaultManager fileExistsAtPath:folder] ? folder : b.bundlePath;
    };
  });
  SEL p = @selector(propertyListFromStringsFileFormat);
  Wrap(NSString.class, p, ^id(IMP old) {
    return ^id(NSString *text) {
      if (![text hasPrefix:@"<?xml"]) return ((id (*)(id, SEL))old)(text, p);
      id table = [NSPropertyListSerialization propertyListWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 format:NULL error:NULL];
      return [table isKindOfClass:NSDictionary.class] ? table : nil;
    };
  });
}
@end
