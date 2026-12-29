#import "UIKitPrivate.h"

@implementation UIFeedbackGenerator { __weak UIView *_view; }
+ (instancetype)feedbackGeneratorForView:(UIView *)v { UIFeedbackGenerator *g = [self new]; [v addInteraction:g]; return g; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
- (void)prepare {}
@end
@implementation UIImpactFeedbackGenerator
- (instancetype)initWithStyle:(UIImpactFeedbackStyle)s { return [super init]; }
+ (instancetype)feedbackGeneratorWithStyle:(UIImpactFeedbackStyle)s forView:(UIView *)v { return [self feedbackGeneratorForView:v]; }
- (void)impactOccurred {}
- (void)impactOccurredWithIntensity:(CGFloat)i {}
- (void)impactOccurredAtLocation:(CGPoint)p {}
- (void)impactOccurredWithIntensity:(CGFloat)i atLocation:(CGPoint)p {}
@end
@implementation UINotificationFeedbackGenerator
- (void)notificationOccurred:(UINotificationFeedbackType)t {}
- (void)notificationOccurred:(UINotificationFeedbackType)t atLocation:(CGPoint)p {}
@end
@implementation UISelectionFeedbackGenerator
- (void)selectionChanged {}
- (void)selectionChangedAtLocation:(CGPoint)p {}
@end
