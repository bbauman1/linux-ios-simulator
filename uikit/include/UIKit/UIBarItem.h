#pragma once
#import <UIKit/UIGeometry.h>
#import <UIKit/UIControl.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIBarItem : NSObject <NSCoding>
- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
/// Moves the image: positive values move an edge inwards.
@property(nonatomic) UIEdgeInsets imageInsets;
/// Moves the image on a phone on its side, where tabs are lower.
@property(nonatomic) UIEdgeInsets landscapeImagePhoneInsets;
@property(nullable, nonatomic, strong) UIImage *landscapeImagePhone;
/// For the large content viewer. Kept.
@property(nullable, nonatomic, strong) UIImage *largeContentSizeImage;
@property(nonatomic) UIEdgeInsets largeContentSizeImageInsets;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nullable, nonatomic, copy) NSString *title;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic) NSInteger tag;
/// The font and the foreground color are used.
- (void)setTitleTextAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes forState:(UIControlState)state;
- (nullable NSDictionary<NSAttributedStringKey, id> *)titleTextAttributesForState:(UIControlState)state;
@end
NS_ASSUME_NONNULL_END
