#import "UIKitPrivate.h"
#import <objc/runtime.h>
#define ENVIRONMENT(empty) \
  - (NSArray *)preferredFocusEnvironments { return empty; } \
  - (void)setNeedsFocusUpdate {} \
  - (void)updateFocusIfNeeded {} \
  - (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)c { return YES; } \
  - (void)didUpdateFocusInContext:(UIFocusUpdateContext *)c withAnimationCoordinator:(UIFocusAnimationCoordinator *)a {}
@implementation UIView (UIFocus)
ENVIRONMENT(@[])
@end
@implementation UIViewController (UIFocus)
ENVIRONMENT(self.viewIfLoaded ? @[ self.viewIfLoaded ] : @[])
@end
@implementation UIFocusUpdateContext
@end
@implementation UIFocusAnimationCoordinator
- (void)addCoordinatedAnimations:(void (^)(void))a completion:(void (^)(void))c { if (a) a(); if (c) c(); }
@end
@implementation UIFocusSystem
+ (UIFocusSystem *)focusSystemForEnvironment:(id)e { return nil; }
- (void)requestFocusUpdateToEnvironment:(id)e {}
- (void)updateFocusIfNeeded {}
@end
@implementation UIFocusEffect
+ (instancetype)effect { return [self new]; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIFocusHaloEffect
+ (instancetype)effectWithRect:(CGRect)r { return [self new]; }
+ (instancetype)effectWithRoundedRect:(CGRect)r cornerRadius:(CGFloat)c curve:(CALayerCornerCurve)v { return [self new]; }
+ (instancetype)effectWithPath:(UIBezierPath *)p { return [self new]; }
@end
@implementation UIFocusGuide
- (instancetype)init { if ((self = [super init])) { _enabled = YES; _preferredFocusEnvironments = @[]; } return self; }
- (void)setPreferredFocusEnvironments:(NSArray *)e { _preferredFocusEnvironments = [e copy] ?: @[]; }
@end
@implementation UIView (UIFocusEffect)
- (UIFocusEffect *)focusEffect { return objc_getAssociatedObject(self, @selector(focusEffect)); }
- (void)setFocusEffect:(UIFocusEffect *)e { objc_setAssociatedObject(self, @selector(focusEffect), e, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end
