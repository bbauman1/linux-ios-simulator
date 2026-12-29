// What UIKit's own classes call. Not for apps.
#pragma once
// initWithCoder: calls UIKit's own initializers through SIMSystemMethod, which the compiler cannot see.
#pragma clang diagnostic ignored "-Wobjc-designated-initializers"
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
/// Sets up `object`, which has just been made from `coder`: properties, subviews, layout guides.
/// UIView and UIViewController call this from initWithCoder:.
UIKIT_EXTERN void SIMNibDecode(NSCoder *coder, id object);
/// The frame, or a value that has to be known when the object is made, such as buttonType.
UIKIT_EXTERN CGRect SIMNibFrame(NSCoder *coder);
UIKIT_EXTERN id _Nullable SIMNibCreationValue(NSCoder *coder, NSString *key);
/// Gives the controller its view, if it came from a storyboard or has a nib. NO if there is none.
UIKIT_EXTERN BOOL SIMNibLoadView(UIViewController *controller, NSString *_Nullable nibName, NSBundle *_Nullable bundle);
/// UIKit's own version of an initializer. An app's override must not run when the object comes from a nib.
UIKIT_EXTERN IMP SIMSystemMethod(id object, SEL selector);
NS_ASSUME_NONNULL_END
