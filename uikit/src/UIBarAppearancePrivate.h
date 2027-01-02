#pragma once
#import "UIKitPrivate.h"
// A bar's appearance now: nil for one that was never touched, which keeps the measured look.
UIBarAppearance *SIMBarLook(id bar, id item, BOOL contentUnder);
BOOL SIMBarWasGiven(id bar, SEL getter);
void SIMApplyBarLook(UIView *back, UIView *line, UIBarAppearance *look, SrMaterialKind kind, UITraitCollection *traits);
@interface UIBarButtonItemAppearance (SIM)
- (NSDictionary *)simAttributesFor:(UIControlState)state;
@end
@interface UITabBarItemAppearance (SIM)
- (NSDictionary *)simAttributesFor:(UIControlState)state;
- (UITabBarItemStateAppearance *)simState:(UIControlState)state;
@end
@protocol SIMAppearanceOwner
- (void)simAppearanceChanged;
@end
