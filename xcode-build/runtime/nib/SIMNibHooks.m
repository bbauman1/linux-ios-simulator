#define _GNU_SOURCE
// Stands in for what UIKit's own classes will do: initWithCoder:, and controllers that get their view from a nib.
// Delete this file once uikit/ calls SIMNib.h itself.
#import "SIMNib.h"
#import <dlfcn.h>
#import <objc/runtime.h>

#pragma clang diagnostic ignored "-Wobjc-designated-initializers"
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

/// UIKit's own version of an initializer. An app's override must not run when the object comes from a nib.
static IMP SystemMethod(id object, SEL selector, Class root) {
  Dl_info uikit, info;
  dladdr((void *)class_getMethodImplementation(root, selector), &uikit);
  for (Class c = object_getClass(object); c; c = class_getSuperclass(c)) {
    IMP imp = class_getMethodImplementation(c, selector);
    if (dladdr((void *)imp, &info) && info.dli_fbase == uikit.dli_fbase) return imp;
  }
  return class_getMethodImplementation(root, selector);
}

@implementation UIView (SIMNibHooks)
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(initWithFrame:);
  self = ((id(*)(id, SEL, CGRect))SystemMethod(self, s, [UIView class]))(self, s, SIMNibFrame(coder));
  if (self) {
    id type = SIMNibCreationValue(coder, @"buttonType");
    if (type) [self setValue:type forKey:@"buttonType"];
    SIMNibDecode(coder, self);
  }
  return self;
}
@end

@implementation UIViewController (SIMNibHooks)
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(init);
  self = ((id(*)(id, SEL))SystemMethod(self, s, [UIViewController class]))(self, s);
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)loadView {
  if (!SIMNibLoadView(self, nil, nil)) self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
}
@end
