#pragma once
#import <UIKit/UIScene.h>
#import <UIKit/UIWindow.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UICoordinateSpace <NSObject>
- (CGPoint)convertPoint:(CGPoint)point toCoordinateSpace:(id<UICoordinateSpace>)space;
- (CGPoint)convertPoint:(CGPoint)point fromCoordinateSpace:(id<UICoordinateSpace>)space;
- (CGRect)convertRect:(CGRect)rect toCoordinateSpace:(id<UICoordinateSpace>)space;
- (CGRect)convertRect:(CGRect)rect fromCoordinateSpace:(id<UICoordinateSpace>)space;
@property(nonatomic, readonly) CGRect bounds;
@end
@interface UIView (UICoordinateSpace) <UICoordinateSpace>
@end
@interface UIScreen (UICoordinateSpace) <UICoordinateSpace>
/// The same space twice. On a turned device the fixed one should stay upright.
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace, fixedCoordinateSpace;
@end
@interface UIWindow (UIWindowConversion)
/// The window itself
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace;
- (CGPoint)convertPoint:(CGPoint)point toWindow:(nullable UIWindow *)window;
- (CGPoint)convertPoint:(CGPoint)point fromWindow:(nullable UIWindow *)window;
- (CGRect)convertRect:(CGRect)rect toWindow:(nullable UIWindow *)window;
- (CGRect)convertRect:(CGRect)rect fromWindow:(nullable UIWindow *)window;
@end
@interface UIWindowScene (UICoordinateSpace)
/// The screen's, as a scene here fills it.
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace;
@end
NS_ASSUME_NONNULL_END
