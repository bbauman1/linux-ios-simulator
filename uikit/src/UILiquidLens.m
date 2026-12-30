// The lens of the iOS 27 tab bar as a view that an app moves by itself. Apps with their own tab bars look for this class by name
// and call it through selectors, so its methods and argument types are what they expect. Without it they fall back to a flat pill.
#import "UIKitPrivate.h"

typedef struct { CGFloat at, speed; } Spring;
static const CGFloat kSpeed = 32;  // as in UITabBar's lens

@interface _UILiquidLensLayer : CALayer
@property(nonatomic, copy) void (^simMoved)(void);
@end
@implementation _UILiquidLensLayer
- (void)addAnimation:(CAAnimation *)a forKey:(NSString *)k { [super addAnimation:a forKey:k]; if (_simMoved) _simMoved(); }
@end

@interface _UILiquidLensView : UIView
@end
@implementation _UILiquidLensView {
  UIView *_resting, *_clip, *_still, *_content;
  SIMGlassView *_glass, *_below;
  Spring _lift;
  BOOL _up;
  CADisplayLink *_link;
  NSMutableArray<void (^)(void)> *_done;
}
+ (Class)layerClass { return [_UILiquidLensLayer class]; }
- (instancetype)initWithRestingBackground:(UIView *)resting {
  if ((self = [super initWithFrame:CGRectZero])) {
    self.userInteractionEnabled = NO;
    _done = [NSMutableArray new];
    _resting = resting;
    _clip = [UIView new];
    _clip.clipsToBounds = YES;
    _still = [UIView new];
    _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_LENS];
    _below = [[SIMGlassView alloc] initWithKind:SR_GLASS_LENS_BELOW];
    _glass.hidden = _below.hidden = YES;
    if (resting) [self addSubview:resting];
    [self addSubview:_below];
    [self addSubview:_clip];
    [_clip addSubview:_still];
    [self addSubview:_glass];
    __weak _UILiquidLensView *me = self;
    ((_UILiquidLensLayer *)self.layer).simMoved = ^{ [me simStart]; };
  }
  return self;
}
- (instancetype)initWithFrame:(CGRect)f { if ((self = [self initWithRestingBackground:nil])) self.frame = f; return self; }

// Where the lens is allowed to draw, how it treats what is below, and what the system would cut out: the lens always draws in
// itself, always bends what is below, and cuts nothing.
- (void)setLiftedContainerView:(UIView *)v {}
- (void)setOverridePunchoutView:(UIView *)v {}
- (void)setLiftedContentMode:(int)m {}
- (void)setStyle:(int)s {}
- (void)setWarpsContentBelow:(BOOL)w {}

// The content is laid out like the whole bar. It stays where it is, and only the part under the lens shows. The app makes it
// larger itself.
- (void)setLiftedContentView:(UIView *)v {
  if (v == _content) return;
  if (_content.superview == _still) [_content removeFromSuperview];
  _content = v;
  if (v) [_still addSubview:v];
  [self simPlace];
}
- (BOOL)_lifted { return _up; }
- (void)setLifted:(BOOL)up animated:(BOOL)animated alongsideAnimations:(void (^)(void))along completion:(void (^)(void))done {
  _up = up;
  if (animated && self.window) {
    if (along) [UIView animateWithDuration:0.25 animations:along];
    if (done) [_done addObject:[done copy]];
    [self simStart];
    return;
  }
  _lift = (Spring){up, 0};
  if (along) along();
  [self simPlace];
  [self simFinish];
  if (done) done();
}
- (void)simFinish {
  NSArray *all = [_done copy];
  [_done removeAllObjects];
  for (void (^b)(void) in all) b();
}

- (void)setCenter:(CGPoint)c { [super setCenter:c]; [self simStart]; }
- (void)setBounds:(CGRect)b { [super setBounds:b]; [self simStart]; }
- (void)setFrame:(CGRect)f { [super setFrame:f]; [self simStart]; }
- (void)setTransform:(CGAffineTransform)t { [super setTransform:t]; [self simStart]; }
- (void)layoutSubviews { [super layoutSubviews]; [self simPlace]; }
- (void)didMoveToWindow { [super didMoveToWindow]; if (self.window) [self simStart]; else { [self simStop]; _lift = (Spring){_up, 0}; [self simFinish]; } }
- (void)simStop { [_link invalidate]; _link = nil; }
- (void)simStart {
  if (!_link && self.window) {
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(simFrame:)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  }
  [self simPlace];
}
- (void)simFrame:(CADisplayLink *)l {
  CGFloat to = _up ? 1 : 0, d = _lift.at - to, c = _lift.speed + kSpeed * d, e = exp(-kSpeed * l.duration);
  _lift.at = to + (d + c * l.duration) * e;
  _lift.speed = (_lift.speed - kSpeed * c * l.duration) * e;
  BOOL lifted = fabs(_lift.at - to) < 0.003;
  if (lifted) _lift = (Spring){to, 0};
  CALayer *now = self.layer.presentationLayer;
  BOOL rests = lifted && !self.layer.animationKeys.count && CGPointEqualToPoint(now.position, self.layer.position) && CGRectEqualToRect(now.bounds, self.layer.bounds);
  if (rests) [self simStop];
  [self simPlace];
  // On the way down the app shows its own capsule again when it hears back, so that comes as soon as the glass has faded.
  if (lifted || (!_up && [self simClear] <= 0)) [self simFinish];
}
- (CGFloat)simClear { return MIN(MAX((_lift.at - 0.2) / 0.6, 0), 1); }
// The app may move the lens with any animation. Its parts follow what is on screen in each frame, not where it will end.
- (void)simPlace {
  CALayer *now = _link ? self.layer.presentationLayer ?: self.layer : self.layer;
  CGRect b = now.bounds;
  if (CGRectIsEmpty(b)) return;
  CGPoint at = now.position;
  CGFloat clear = [self simClear];
  [UIView performWithoutAnimation:^{
    // Bounds that change don't move the middle of a layer, but its children are placed from its corner.
    self->_resting.frame = self->_clip.frame = self->_glass.frame = self->_below.frame = b;
    self->_clip.layer.cornerRadius = MIN(b.size.width, b.size.height) / 2;
    self->_still.bounds = CGRectMake(at.x, at.y, 0, 0);  // the lens's middle, in the bar
    self->_still.center = CGPointMake(b.size.width / 2, b.size.height / 2);
    // The app may also stretch the lens while it moves. That changes its shape, but not what it shows.
    CGAffineTransform t = now.affineTransform;
    self->_still.transform = fabs(t.a * t.d - t.b * t.c) > 1e-4 ? CGAffineTransformInvert(CGAffineTransformMake(t.a, t.b, t.c, t.d, 0, 0)) : CGAffineTransformIdentity;
    self->_glass.alpha = clear;
    self->_glass.hidden = self->_below.hidden = clear <= 0;
    self->_resting.alpha = 1 - clear;
    [self->_glass layoutIfNeeded];
  }];
}
@end
