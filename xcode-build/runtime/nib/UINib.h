#pragma once
#import <UIKit/UIKit.h>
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

// To be declared by the classes themselves; see SIMNibHooks.m.
@interface UIView (SIMNibCoding)
- (nullable instancetype)initWithCoder:(NSCoder *)coder;
@end
@interface UIViewController (SIMNibCoding)
- (nullable instancetype)initWithCoder:(NSCoder *)coder;
@end
NS_ASSUME_NONNULL_END
