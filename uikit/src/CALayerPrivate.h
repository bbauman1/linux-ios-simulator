// Private. The renderer handle behind a CALayer, and whole-tree passes.
#pragma once
#import <QuartzCore/QuartzCore.h>
#import "SIMBridge.h"

@interface CALayer ()
/// Set on a window's layer while the window is showing.
@property(nonatomic) BOOL simIsScreenRoot;
@property(nonatomic, readonly) BOOL simOnScreen;
+ (SrLayerKind)simLayerKind;
@property(nonatomic, readonly) SrLayer *_Nonnull srLayer;
- (void)simLayoutTree;
- (void)simDisplayTree;
@end
