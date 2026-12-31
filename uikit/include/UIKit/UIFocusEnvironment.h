#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
@class UIView, UIFocusUpdateContext, UIFocusAnimationCoordinator;
/// What the focus can move through: see UIFocus.h.
@protocol UIFocusEnvironment <NSObject>
@property(nonatomic, copy, readonly) NSArray<id<UIFocusEnvironment>> *preferredFocusEnvironments;
- (void)setNeedsFocusUpdate;
- (void)updateFocusIfNeeded;
- (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)context;
- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator;
@optional
/// The older way to name one view.
@property(nonatomic, weak, readonly, nullable) UIView *preferredFocusedView;
@end
NS_ASSUME_NONNULL_END
