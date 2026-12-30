#pragma once
// Keys of a keyboard, and the focus that moves between views. Nothing has focus.
#import <UIKit/UIEvent.h>
#import <UIKit/UIKey.h>
#import <UIKit/UIGestureRecognizer.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIPressPhase) { UIPressPhaseBegan, UIPressPhaseChanged, UIPressPhaseStationary, UIPressPhaseEnded, UIPressPhaseCancelled };
typedef NS_ENUM(NSInteger, UIPressType) { UIPressTypeUpArrow, UIPressTypeDownArrow, UIPressTypeLeftArrow, UIPressTypeRightArrow, UIPressTypeSelect, UIPressTypeMenu, UIPressTypePlayPause };
@interface UIPress : NSObject
@property(nonatomic, readonly) NSTimeInterval timestamp;
@property(nonatomic, readonly) UIPressPhase phase;
@property(nonatomic, readonly) UIPressType type;
@property(nonatomic, readonly) CGFloat force;
@property(nullable, nonatomic, readonly, strong) UIWindow *window;
@property(nullable, nonatomic, readonly, strong) UIResponder *responder;
@property(nullable, nonatomic, readonly, copy) NSArray<UIGestureRecognizer *> *gestureRecognizers;
@property(nullable, nonatomic, readonly) UIKey *key;
@end
/// Its type is `UIEventTypePresses`.
@interface UIPressesEvent : UIEvent
@property(nonatomic, readonly) NSSet<UIPress *> *allPresses;
- (NSSet<UIPress *> *)pressesForGestureRecognizer:(UIGestureRecognizer *)gesture;
@end
/// Always empty: the simulator's fingers come without keys held down.
@interface UIEvent (UIPress)
@property(nonatomic, readonly) UIKeyModifierFlags modifierFlags;
@end
@interface UIGestureRecognizer (UIPress)
@property(nonatomic, readonly) UIKeyModifierFlags modifierFlags;
@end
@interface UIResponder (UIPress)
- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(nullable UIPressesEvent *)event;
- (void)pressesChanged:(NSSet<UIPress *> *)presses withEvent:(nullable UIPressesEvent *)event;
- (void)pressesEnded:(NSSet<UIPress *> *)presses withEvent:(nullable UIPressesEvent *)event;
- (void)pressesCancelled:(NSSet<UIPress *> *)presses withEvent:(nullable UIPressesEvent *)event;
@end
NS_ASSUME_NONNULL_END
