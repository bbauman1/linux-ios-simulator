// How menus look on screen, for buttons, bar buttons and held views.
#pragma once
#import "UIKitPrivate.h"
@interface UIDeferredMenuElement ()
- (void)simForget;
- (NSArray<UIMenuElement *> *)simElements:(void (^)(void))ready;
@end
@interface _UIContextMenuContainerView : UIView
@property(nonatomic) UIMenu *menu;                       // setting it while open redraws the menu
@property(nonatomic, copy) void (^chosen)(UIAction *action);
@property(nonatomic, copy) void (^closing)(UIAction *action);  // as the menu starts to close; nil if nothing was picked
@property(nonatomic, copy) void (^closed)(void);
@property(nonatomic, copy) void (^previewTapped)(void);
@property(nonatomic, weak) UIView *source;
@property(nonatomic) BOOL nearestFirst;  // above its view, the first row is the lowest
/// Next to a control, lined up with its title.
- (void)openFrom:(UIView *)control title:(CGRect)title gap:(CGFloat)gap reversible:(BOOL)reversible;
/// Next to an enlarged copy of a view, over the blurred screen. `lift` is how much it has grown already.
- (void)openWithPreview:(UITargetedPreview *)preview content:(UIView *)content lift:(CGFloat)lift;
- (void)closeWith:(UIAction *)picked;
/// Follows the finger that opened the menu, in window coordinates.
- (void)trackTo:(CGPoint)point ended:(BOOL)ended;
@end
