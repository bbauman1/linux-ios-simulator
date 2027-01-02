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
/// Nothing asks for the items: a phone without a keyboard has no focus.
@protocol UIFocusItemContainer <NSObject>
@property(nonatomic, readonly, strong) id<UICoordinateSpace> coordinateSpace;
- (NSArray *)focusItemsInRect:(CGRect)rect;
@end
@interface UIView (UICoordinateSpace) <UICoordinateSpace, UIFocusItemContainer>
@end
@interface UIScreen (UICoordinateSpace) <UICoordinateSpace>
/// The same space twice. On a turned device the fixed one should stay upright.
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace, fixedCoordinateSpace;
@end
@interface UIWindow (UIWindowConversion)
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
