#pragma once
#import <UIKit/UIKit.h>
/// An empty view: there is no system volume to change.
@interface MPVolumeView : UIView
@property(nonatomic) BOOL showsVolumeSlider, showsRouteButton;
@end
