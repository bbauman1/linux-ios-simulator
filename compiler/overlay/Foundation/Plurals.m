// Plurals of a .stringsdict, as on Apple's systems: NSBundle gives the "other" form, and NSString chooses the right one when it puts the numbers in.
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <stdatomic.h>

NSString *SIMPluralText(NSString *key, NSString *table, NSBundle *bundle) NS_RETURNS_RETAINED;
NSString *SIMPluralFormat(NSString *format, const double *numbers, NSInteger count) NS_RETURNS_RETAINED;

static NSMutableSet *formats;
static atomic_bool any;
enum { Most = 16 };

/// Reads the arguments' numbers. Texts and other objects count as 0.
static NSInteger Numbers(NSString *format, va_list list, double *numbers) {
  char kinds[Most] = {0};
  NSInteger count = 0, next = 0;
  for (const char *c = format.UTF8String; *c; c++) {
    if (*c != '%') continue;
    if (*++c == '%') continue;
    NSInteger position = 0;
    const char *digits = c;
    for (; *digits >= '0' && *digits <= '9'; digits++) if (position < 1000) position = position * 10 + *digits - '0';
    if (*digits == '$' && position) c = digits + 1; else position = 0;
    c += strspn(c, "-+ 0#'123456789.");
    BOOL wide = NO;
    for (; *c && strchr("hlqztjL", *c); c++) if (*c != 'h') wide = YES;
    if (!*c) break;
    NSInteger index = position ? position - 1 : next++;
    if (index >= Most) return -1;
    kinds[index] = strchr("aAeEfFgG", *c) ? 'f' : strchr("diouxXcCDUO", *c) ? (wide || strchr("DUO", *c) ? 'l' : 'd') : '@';
    count = MAX(count, index + 1);
  }
  va_list copy;
  va_copy(copy, list);
  for (NSInteger i = 0; i < count; i++) {
    switch (kinds[i]) {
      case 'f': numbers[i] = va_arg(copy, double); break;
      case 'l': numbers[i] = va_arg(copy, long); break;
      case '@': (void)va_arg(copy, void *); numbers[i] = 0; break;
      default: numbers[i] = va_arg(copy, int);
    }
  }
  va_end(copy);
  return count;
}

typedef id (*Fill)(id, SEL, NSString *, NSDictionary *, va_list);
/// `self` is taken and the result given, as in every initializer.
static void FillPlurals(Class type) {
  Method method = class_getInstanceMethod(type, @selector(initWithFormat:locale:arguments:));
  Fill before = (Fill)method_getImplementation(method);
  const char *types = method_getTypeEncoding(method);
  id (^now)(id, NSString *, NSDictionary *, va_list) = ^id (__unsafe_unretained id self, NSString *format, NSDictionary *locale, va_list list) {
    SEL name = @selector(initWithFormat:locale:arguments:);
    if (!atomic_load_explicit(&any, memory_order_acquire)) return before(self, name, format, locale, list);
    BOOL known;
    @synchronized (formats) { known = format && [formats containsObject:format]; }
    double numbers[Most];
    NSInteger count = known ? Numbers(format, list, numbers) : -1;
    NSString *chosen = count < 0 ? nil : SIMPluralFormat(format, numbers, count);
    return before(self, name, chosen ?: format, locale, list);
  };
  class_replaceMethod(type, @selector(initWithFormat:locale:arguments:), imp_implementationWithBlock(now), types);
}

__attribute__((constructor)) static void Plurals(void) {
  @autoreleasepool {
    formats = [NSMutableSet new];
    // GNUstep makes strings with these two.
    FillPlurals(object_getClass([NSString allocWithZone:NULL]));
    FillPlurals(object_getClass([NSMutableString allocWithZone:NULL]));
    SEL name = @selector(localizedStringForKey:value:table:);
    Method method = class_getInstanceMethod(NSBundle.class, name);
    NSString *(*before)(id, SEL, NSString *, NSString *, NSString *) = (void *)method_getImplementation(method);
    method_setImplementation(method, imp_implementationWithBlock(^NSString *(NSBundle *bundle, NSString *key, NSString *value, NSString *table) {
      NSString *text = key ? SIMPluralText(key, table, bundle) : nil;
      if (!text) return before(bundle, name, key, value, table);
      @synchronized (formats) { [formats addObject:text]; }
      atomic_store_explicit(&any, YES, memory_order_release);
      return text;
    }));
  }
}
