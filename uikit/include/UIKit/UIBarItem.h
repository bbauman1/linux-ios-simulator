#pragma once
#import <UIKit/UIGeometry.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIBarItem : NSObject
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nullable, nonatomic, copy) NSString *title;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic) NSInteger tag;
@end
NS_ASSUME_NONNULL_END
