// A view that shows another view a second time. Not in Apple's headers, but apps look the class up by name.
#import "UIKitPrivate.h"

@interface _UIPortalView : UIView
@property (nonatomic, weak) UIView *sourceView;
@property (nonatomic) bool matchesPosition, matchesTransform, matchesAlpha, hidesSourceView;
@property (nonatomic) bool allowsHitTesting, allowsBackdropGroups, forwardsClientHitTestingToSourceView;
@end

@implementation _UIPortalView
- (instancetype)initWithSourceView:(UIView *)v {
  if ((self = [self initWithFrame:v ? v.bounds : CGRectZero])) self.sourceView = v;
  return self;
}
- (void)simUpdate {
  int flags = (_matchesPosition ? SR_PORTAL_MATCHES_POSITION : 0) | (_matchesAlpha ? SR_PORTAL_MATCHES_OPACITY : 0) | (_hidesSourceView ? SR_PORTAL_HIDES_SOURCE : 0);
  UIView *source = _sourceView;
  sr_layer_set_portal(self.layer.srLayer, source ? source.layer.srLayer : NULL, flags);
  [self.layer setNeedsLayout];  // asks for a frame
}
- (void)setSourceView:(UIView *)v { _sourceView = v; [self simUpdate]; }
- (void)setMatchesPosition:(bool)y { _matchesPosition = y; [self simUpdate]; }
- (void)setMatchesAlpha:(bool)y { _matchesAlpha = y; [self simUpdate]; }
- (void)setHidesSourceView:(bool)y { _hidesSourceView = y; [self simUpdate]; }
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
  if (!_allowsHitTesting) return nil;
  UIView *source = _sourceView, *hit = [super hitTest:p withEvent:e];
  if (hit != self || !_forwardsClientHitTestingToSourceView || !source) return hit;
  return [source hitTest:_matchesPosition ? [self convertPoint:p toView:source] : p withEvent:e] ?: hit;
}
@end
