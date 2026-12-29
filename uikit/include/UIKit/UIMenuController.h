#pragma once
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIMenuItem : NSObject
- (instancetype)initWithTitle:(NSString *)title action:(SEL)action;
@property(nonatomic, copy) NSString *title;
@property(nonatomic) SEL action;
@end
/// The old Copy and Paste bubble. It keeps what the app sets, but nothing is shown yet.
@interface UIMenuController : NSObject
@property(class, nonatomic, readonly) UIMenuController *sharedMenuController;
@property(nonatomic, getter=isMenuVisible) BOOL menuVisible;
- (void)setMenuVisible:(BOOL)menuVisible animated:(BOOL)animated;
- (void)setTargetRect:(CGRect)targetRect inView:(UIView *)targetView;
- (void)showMenuFromView:(UIView *)targetView rect:(CGRect)targetRect;
- (void)hideMenuFromView:(UIView *)targetView;
- (void)hideMenu;
- (void)update;
@property(nullable, nonatomic, copy) NSArray<UIMenuItem *> *menuItems;
@property(nonatomic, readonly) CGRect menuFrame;
@end
UIKIT_EXTERN NSNotificationName const UIMenuControllerWillShowMenuNotification, UIMenuControllerDidShowMenuNotification, UIMenuControllerWillHideMenuNotification,
    UIMenuControllerDidHideMenuNotification, UIMenuControllerMenuFrameDidChangeNotification;
NS_ASSUME_NONNULL_END
