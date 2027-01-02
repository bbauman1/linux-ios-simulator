// Methods with a list of any length, which Swift can't have. They are declared in CoreImage.more.h.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdarg.h>
@interface NSObject (CoreImageMakers)
+ (id)filterWithName:(NSString *)name;
- (id)initWithImage:(id)image options:(NSDictionary *)options;
- (void)setDefaults;
@end
static void Each(id key, va_list rest, void (^use)(NSString *, id)) {
  while (key) { id value = va_arg(rest, id); use(key, value); key = value ? va_arg(rest, id) : nil; }
}
static id Filter(Class c, SEL s, NSString *name, id key, ...) {
  id filter = [c filterWithName:name]; va_list rest; va_start(rest, key); Each(key, rest, ^(NSString *k, id v) { [filter setValue:v forKey:k]; }); va_end(rest); return filter;
}
static NSDictionary *Options(id key, va_list rest) { NSMutableDictionary *all = [NSMutableDictionary dictionary]; Each(key, rest, ^(NSString *k, id v) { all[k] = v; }); return all; }
static id Sampler(Class c, SEL s, id image, id key, ...) { va_list rest; va_start(rest, key); NSDictionary *o = Options(key, rest); va_end(rest); return [[[c alloc] initWithImage:image options:o] autorelease]; }
static id InitSampler(id self, SEL s, id image, id key, ...) { va_list rest; va_start(rest, key); NSDictionary *o = Options(key, rest); va_end(rest); return [self initWithImage:image options:o]; }
__attribute__((constructor)) static void Add(void) {
  Class f = objc_getClass("CIFilter"), s = objc_getClass("CISampler");
  if (f) class_addMethod(object_getClass(f), @selector(filterWithName:keysAndValues:), (IMP)Filter, "@@:@@");
  if (s) { class_addMethod(object_getClass(s), @selector(samplerWithImage:keysAndValues:), (IMP)Sampler, "@@:@@"); class_addMethod(s, @selector(initWithImage:keysAndValues:), (IMP)InitSampler, "@@:@@"); }
}
