#pragma once
#import <UIKit/UIContextMenuInteraction.h>
#import <UIKit/UIMenu.h>
#import <UIKit/UIView.h>
#import <UIKit/UITouch.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_OPTIONS(NSUInteger, UIControlEvents) {
  UIControlEventTouchDown = 1 << 0, UIControlEventTouchDownRepeat = 1 << 1, UIControlEventTouchDragInside = 1 << 2,
  UIControlEventTouchDragOutside = 1 << 3, UIControlEventTouchDragEnter = 1 << 4, UIControlEventTouchDragExit = 1 << 5,
  UIControlEventTouchUpInside = 1 << 6, UIControlEventTouchUpOutside = 1 << 7, UIControlEventTouchCancel = 1 << 8,
  UIControlEventValueChanged = 1 << 12, UIControlEventPrimaryActionTriggered = 1 << 13, UIControlEventMenuActionTriggered = 1 << 14,
  UIControlEventEditingDidBegin = 1 << 16, UIControlEventEditingChanged = 1 << 17, UIControlEventEditingDidEnd = 1 << 18,
  UIControlEventEditingDidEndOnExit = 1 << 19,
  UIControlEventAllTouchEvents = 0x00000FFF, UIControlEventAllEditingEvents = 0x000F0000,
  UIControlEventApplicationReserved = 0x0F000000, UIControlEventSystemReserved = 0xF0000000, UIControlEventAllEvents = 0xFFFFFFFF,
};
typedef NS_OPTIONS(NSUInteger, UIControlState) {
  UIControlStateNormal = 0, UIControlStateHighlighted = 1 << 0, UIControlStateDisabled = 1 << 1, UIControlStateSelected = 1 << 2,
  UIControlStateFocused = 1 << 3, UIControlStateApplication = 0x00FF0000, UIControlStateReserved = 0xFF000000,
};
typedef NS_ENUM(NSInteger, UIControlContentHorizontalAlignment) {
  UIControlContentHorizontalAlignmentCenter, UIControlContentHorizontalAlignmentLeft,
  UIControlContentHorizontalAlignmentRight, UIControlContentHorizontalAlignmentFill,
  UIControlContentHorizontalAlignmentLeading, UIControlContentHorizontalAlignmentTrailing,
};
typedef NS_ENUM(NSInteger, UIControlContentVerticalAlignment) {
  UIControlContentVerticalAlignmentCenter, UIControlContentVerticalAlignmentTop, UIControlContentVerticalAlignmentBottom, UIControlContentVerticalAlignmentFill,
};
typedef NS_ENUM(NSUInteger, UIBehavioralStyle) { UIBehavioralStyleAutomatic = 0, UIBehavioralStylePad, UIBehavioralStyleMac };
@interface UIControl : UIView <UIContextMenuInteractionDelegate>
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
/// The action runs when a button is tapped, and when the person changes the value of another control.
- (instancetype)initWithFrame:(CGRect)frame primaryAction:(nullable UIAction *)action;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nonatomic) UIControlContentHorizontalAlignment contentHorizontalAlignment;
/// Only buttons follow this so far.
@property(nonatomic) UIControlContentVerticalAlignment contentVerticalAlignment;
/// Left or right, center or fill: what leading and trailing come to in the direction of reading.
@property(nonatomic, readonly) UIControlContentHorizontalAlignment effectiveContentHorizontalAlignment;
@property(nonatomic, readonly) UIControlState state;
@property(nonatomic, readonly, getter=isTracking) BOOL tracking;
@property(nonatomic, readonly, getter=isTouchInside) BOOL touchInside;
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(nullable UIEvent *)event;
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(nullable UIEvent *)event;
- (void)endTrackingWithTouch:(nullable UITouch *)touch withEvent:(nullable UIEvent *)event;
- (void)cancelTrackingWithEvent:(nullable UIEvent *)event;
- (void)addTarget:(nullable id)target action:(SEL)action forControlEvents:(UIControlEvents)events;
- (void)removeTarget:(nullable id)target action:(nullable SEL)action forControlEvents:(UIControlEvents)events;
/// The menu opens on touch down when it is the primary action. Controls other than buttons also need `contextMenuInteractionEnabled`.
@property(nonatomic) BOOL showsMenuAsPrimaryAction;
/// On for a button with a menu. Another control that turns it on answers for the menu itself, by overriding the methods below.
@property(nonatomic, getter=isContextMenuInteractionEnabled) BOOL contextMenuInteractionEnabled;
@property(nullable, nonatomic, readonly, strong) UIContextMenuInteraction *contextMenuInteraction;
- (nullable UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configurationForMenuAtLocation:(CGPoint)location;
/// nil, for the control itself. The first one is asked before the older second one.
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configuration:(UIContextMenuConfiguration *)configuration highlightPreviewForItemWithIdentifier:(id<NSCopying>)identifier;
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction previewForHighlightingMenuWithConfiguration:(UIContextMenuConfiguration *)configuration NS_SWIFT_NAME(contextMenuInteraction(_:previewForHighlightingMenuWithConfiguration:));
/// Never asked: the menu closes to where it came from.
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configuration:(UIContextMenuConfiguration *)configuration dismissalPreviewForItemWithIdentifier:(id<NSCopying>)identifier;
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction previewForDismissingMenuWithConfiguration:(UIContextMenuConfiguration *)configuration NS_SWIFT_NAME(contextMenuInteraction(_:previewForDismissingMenuWithConfiguration:));
/// Where a menu that opens on touch down hangs, in the control's coordinates. The middle of the lower edge.
- (CGPoint)menuAttachmentPointForConfiguration:(UIContextMenuConfiguration *)configuration NS_SWIFT_NAME(menuAttachmentPoint(for:));
- (void)contextMenuInteraction:(UIContextMenuInteraction *)interaction willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator;
- (void)contextMenuInteraction:(UIContextMenuInteraction *)interaction willEndForConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator;
- (void)addAction:(UIAction *)action forControlEvents:(UIControlEvents)events;
/// By identity or by the action's identifier.
- (void)removeAction:(UIAction *)action forControlEvents:(UIControlEvents)events;
- (void)removeActionForIdentifier:(UIActionIdentifier)identifier forControlEvents:(UIControlEvents)events NS_SWIFT_NAME(removeAction(identifiedBy:for:));
- (void)sendAction:(UIAction *)action NS_SWIFT_NAME(sendAction(_:));
- (void)enumerateEventHandlers:(void (NS_NOESCAPE ^)(UIAction *_Nullable action, id _Nullable target, SEL _Nullable selector, UIControlEvents events, BOOL *stop))iterator;
@property(nonatomic, readonly) UIControlEvents allControlEvents;
- (void)performPrimaryAction;
/// Shown nowhere: there is no pointer.
@property(nullable, nonatomic, copy) NSString *toolTip;
@property(nonatomic, getter=isSymbolAnimationEnabled) BOOL symbolAnimationEnabled;
@property(nonatomic, readonly) NSSet *allTargets;
- (nullable NSArray<NSString *> *)actionsForTarget:(nullable id)target forControlEvent:(UIControlEvents)event;
- (void)sendAction:(SEL)action to:(nullable id)target forEvent:(nullable UIEvent *)event;
- (void)sendActionsForControlEvents:(UIControlEvents)events;
@end
NS_ASSUME_NONNULL_END
