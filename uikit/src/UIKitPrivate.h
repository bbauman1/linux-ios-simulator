// Private. What UIKit's own classes know about each other.
#pragma once
#import <UIKit/UIKit.h>
#import "CALayerPrivate.h"
#pragma clang diagnostic ignored "-Wnullability-completeness"
#pragma clang diagnostic ignored "-Wobjc-property-implicit-mismatch"

/// Something that needs a call every frame while it is registered.
@protocol SIMFrameClient <NSObject>
/// Return NO to be unregistered.
- (BOOL)simFrameAtTime:(NSTimeInterval)now;
@end
extern void SIMAddFrameClient(id<SIMFrameClient> client);
/// Runs after the current frame's layout, on the main thread.
extern void SIMAfterLayout(dispatch_block_t block);
extern void SIMRunFrameClients(NSTimeInterval now);
extern void SIMRunAfterLayout(void);

/// Calls a target-action method taking 0, 1 or 2 arguments.
extern void SIMPerform(id target, SEL action, id sender, UIEvent *event);
extern CGFloat SIMCeilToPixel(CGFloat v);

/// +1. nil or infinite limits are written as 0.
extern SrTextLayout *SIMCreateTextLayout(NSAttributedString *text, CGSize limit, NSInteger lines,
                                         NSTextAlignment align, NSLineBreakMode lineBreak);

@interface UIFont ()
@property(nonatomic, readonly) SrFont *srFont;
@end

@interface UITouch ()
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic) UITouchPhase phase;
@property(nonatomic) NSUInteger tapCount;
@property(nonatomic, strong) UIWindow *window;
@property(nonatomic, strong) UIView *view;
@property(nonatomic, copy) NSArray<UIGestureRecognizer *> *gestureRecognizers;
@property(nonatomic) CGPoint simLocation, simPrevious;  // window coordinates
@property(nonatomic) BOOL simViewCancelled;
@end
@interface UIEvent ()
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic, copy) NSSet<UITouch *> *allTouches;
@end

@interface UIGestureRecognizer ()
@property(nullable, nonatomic, weak) UIView *view;
@property(nonatomic, readonly) NSMutableArray<UITouch *> *simTouches;
@property(nonatomic, readonly) NSTimeInterval simNow;
@property(nonatomic) BOOL simInSequence;
@property(nonatomic) CGPoint simLast;
@property(nonatomic, readonly) BOOL simFinished;
- (CGPoint)simConvert:(CGPoint)p to:(UIView *)v;  // from window coordinates
- (void)simDeliver:(UITouch *)touch event:(UIEvent *)event;
- (void)simTouchGone:(UITouch *)touch;
/// Called every frame while the recognizer is part of a touch sequence.
- (void)simTick:(NSTimeInterval)now;
@end

@interface UIView ()
@property(nonatomic, weak) UIViewController *simViewController;
@property(nonatomic, readonly) NSString *simAccessibilityRole;
/// Content depends on size, so a resize must redraw.
@property(nonatomic, readonly) BOOL simRedrawsOnResize;
- (void)simSetWindow:(UIWindow *)window;
@end

@interface UIControl ()
- (void)simStateChanged;
@property(nonatomic, readonly) BOOL simPrimaryOnTap;
@end

@interface UIApplication ()
- (void)simWindow:(UIWindow *)window visible:(BOOL)visible;
- (void)simMakeKey:(UIWindow *)window;
@property(nonatomic, weak) UIResponder *simFirstResponder;
@property(nonatomic) UIApplicationState applicationState;
@property(nonatomic, readonly) CALayer *simScreenLayer;
@end

extern UIEdgeInsets SIMScreenSafeArea(void);
