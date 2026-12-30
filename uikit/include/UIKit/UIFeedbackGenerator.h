#pragma once
// There is nothing to feel on Linux, so these do nothing.
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIFeedbackGenerator : NSObject <UIInteraction>
+ (instancetype)feedbackGeneratorForView:(UIView *)view NS_SWIFT_NAME(init(view:));
- (void)prepare;
@end
typedef NS_ENUM(NSInteger, UIImpactFeedbackStyle) { UIImpactFeedbackStyleLight, UIImpactFeedbackStyleMedium, UIImpactFeedbackStyleHeavy, UIImpactFeedbackStyleSoft, UIImpactFeedbackStyleRigid };
@interface UIImpactFeedbackGenerator : UIFeedbackGenerator
- (instancetype)initWithStyle:(UIImpactFeedbackStyle)style;
+ (instancetype)feedbackGeneratorWithStyle:(UIImpactFeedbackStyle)style forView:(UIView *)view NS_SWIFT_NAME(init(style:view:));
- (void)impactOccurred;
- (void)impactOccurredWithIntensity:(CGFloat)intensity;
- (void)impactOccurredAtLocation:(CGPoint)location;
- (void)impactOccurredWithIntensity:(CGFloat)intensity atLocation:(CGPoint)location;
@end
typedef NS_ENUM(NSInteger, UINotificationFeedbackType) { UINotificationFeedbackTypeSuccess, UINotificationFeedbackTypeWarning, UINotificationFeedbackTypeError };
@interface UINotificationFeedbackGenerator : UIFeedbackGenerator
- (void)notificationOccurred:(UINotificationFeedbackType)type;
- (void)notificationOccurred:(UINotificationFeedbackType)type atLocation:(CGPoint)location;
@end
@interface UISelectionFeedbackGenerator : UIFeedbackGenerator
- (void)selectionChanged;
- (void)selectionChangedAtLocation:(CGPoint)location;
@end
NS_ASSUME_NONNULL_END
