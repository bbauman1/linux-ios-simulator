#pragma once
#import <UIKit/UIKitDefines.h>
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NSString *UINibOptionsKey NS_TYPED_ENUM;
UIKIT_EXTERN UINibOptionsKey const UINibExternalObjects;

@interface UINib : NSObject
/// Does not fail until the nib is instantiated.
+ (UINib *)nibWithNibName:(NSString *)name bundle:(nullable NSBundle *)bundle;
+ (UINib *)nibWithData:(NSData *)data bundle:(nullable NSBundle *)bundle;
/// Everything at the top level of the nib. The caller has to keep what it needs.
- (NSArray *)instantiateWithOwner:(nullable id)owner options:(nullable NSDictionary<UINibOptionsKey, id> *)options;
@end

@interface NSBundle (UINibLoadingAdditions)
- (nullable NSArray *)loadNibNamed:(NSString *)name owner:(nullable id)owner options:(nullable NSDictionary<UINibOptionsKey, id> *)options;
@end

@interface NSObject (UINibLoadingAdditions)
- (void)awakeFromNib;
- (void)prepareForInterfaceBuilder;
@end
// Again for the classes that override them, because Swift can't reach methods that all objects share
@interface UIView (UINibLoadingAdditions)
- (nullable id)awakeAfterUsingCoder:(NSCoder *)coder;  // another object to take instead
- (void)awakeFromNib;
- (void)prepareForInterfaceBuilder;
@end
@interface UIViewController (UINibLoadingAdditions)
- (nullable id)awakeAfterUsingCoder:(NSCoder *)coder;  // another object to take instead
- (void)awakeFromNib;
@end
@interface NSLayoutConstraint (UINibLoadingAdditions)
- (void)awakeFromNib;
@end
@interface UIGestureRecognizer (UINibLoadingAdditions)
- (void)awakeFromNib;
@end
@interface UIBarItem (UINibLoadingAdditions)
- (void)awakeFromNib;
- (void)prepareForInterfaceBuilder;
@end
@interface UINavigationItem (UINibLoadingAdditions)
- (void)awakeFromNib;
@end
NS_ASSUME_NONNULL_END
