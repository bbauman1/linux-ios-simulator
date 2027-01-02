#import "UIKitPrivate.h"
// Categories in the headers that only say which protocols a class has; the methods are in the class itself. Without an implementation of
// the category the compiler leaves the protocol out of the class, and `as? UITraitChangeObservable` finds nothing.
#pragma clang diagnostic ignored "-Wincomplete-implementation"
#pragma clang diagnostic ignored "-Wobjc-property-implementation"
#pragma clang diagnostic ignored "-Wprotocol"
@implementation UIAccessibilityElement (UIAccessibilityIdentification) @end
@implementation UIAlertAction (UIAccessibilityIdentification) @end
@implementation UIBarItem (UIAccessibilityIdentification) @end
@implementation UIImage (UIAccessibilityIdentification) @end
@implementation UIMenuElement (UIAccessibilityIdentification) @end
@implementation UITab (UIAccessibilityIdentification) @end
@implementation UIView (UIAccessibilityIdentification) @end
@implementation UICellConfigurationState (UIConfigurationState) @end
@implementation UIViewConfigurationState (UIConfigurationState) @end
@implementation UIResponder (ActivityContinuation) @end
@implementation UITextField (UITextDragging) @end
@implementation UITextView (UITextDragging) @end
@implementation UITraitOverrides (UITrait) @end
@implementation UIView (UITraitChangeObservable) @end
@implementation UIViewController (UITraitChangeObservable) @end
@implementation UIWindowScene (UITraitChangeObservable) @end
@implementation UIViewController (UIAppearance) @end
