// test-apps/08-motion-uikit in Objective-C. `progress` is what -progress gives there; negative means none.
#pragma once
#import <UIKit/UIKit.h>

@interface CurvesPage : UIViewController
- (instancetype)initWithProgress:(double)progress;
@property(nonatomic) BOOL trace;
/// Lane name to [[time, fraction]].
@property(nonatomic, readonly) NSDictionary<NSString *, NSArray<NSArray<NSNumber *> *> *> *samples;
@end
static NSString *const kLanes[] = {@"linear", @"easeIn", @"easeOut", @"easeInOut", @"smooth", @"bouncy"};
@implementation CurvesPage {
  double _progress; UIView *_lanes; UILabel *_state; NSMutableArray<UIView *> *_dots; BOOL _atEnd;
  CADisplayLink *_link; double _start; NSMutableDictionary<NSString *, NSMutableArray *> *_samples;
}
- (instancetype)initWithProgress:(double)p { if ((self = [super initWithNibName:nil bundle:nil])) { _progress = p; _dots = [NSMutableArray new]; } return self; }
- (NSDictionary *)samples { return _samples; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _lanes = [[UIView alloc] initWithFrame:CGRectMake(0, 80, 336, 480)];
  [self.view addSubview:_lanes];
  for (int i = 0; i < 6; i++) {
    CGFloat y = i * 72;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(16, y, 200, 20)];
    l.text = kLanes[i];
    l.font = [UIFont systemFontOfSize:15];
    l.accessibilityIdentifier = [@"lane-" stringByAppendingString:kLanes[i]];
    UIView *track = [[UIView alloc] initWithFrame:CGRectMake(16, y + 26, 304, 24)], *dot = [[UIView alloc] initWithFrame:CGRectMake(16, y + 26, 24, 24)];
    track.backgroundColor = UIColor.secondarySystemFillColor;
    dot.backgroundColor = UIColor.systemBlueColor;
    track.layer.cornerRadius = dot.layer.cornerRadius = 12;
    [_dots addObject:dot];
    for (UIView *v in @[ l, track, dot ]) [_lanes addSubview:v];
  }
  __weak CurvesPage *weak = self;
  UIButton *play = [UIButton buttonWithConfiguration:[UIButtonConfiguration filledButtonConfiguration]
                                       primaryAction:[UIAction actionWithTitle:@"Play" image:nil identifier:nil handler:^(UIAction *a) { [weak play]; }]];
  play.frame = CGRectMake(16, 540, 100, 44);
  play.accessibilityIdentifier = @"play";
  _state = [[UILabel alloc] initWithFrame:CGRectMake(132, 540, 200, 44)];
  _state.text = @"At start";
  _state.accessibilityIdentifier = @"state";
  [self.view addSubview:play]; [self.view addSubview:_state];
}
- (void)viewDidAppear:(BOOL)a {
  [super viewDidAppear:a];
  if (_progress < 0) return;
  _lanes.layer.speed = 0;
  _lanes.layer.timeOffset = 0;
  [self play];
  [CATransaction flush];
  _lanes.layer.timeOffset = _progress;
}
- (void)play {
  _atEnd = !_atEnd;
  _state.text = _atEnd ? @"At end" : @"At start";
  if (_trace) {
    _samples = [NSMutableDictionary new];
    _start = CACurrentMediaTime();
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(sample)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  }
  CGFloat x = 16 + (_atEnd ? 280 : 0);
  static const UIViewAnimationOptions options[] = {UIViewAnimationOptionCurveLinear, UIViewAnimationOptionCurveEaseIn, UIViewAnimationOptionCurveEaseOut, UIViewAnimationOptionCurveEaseInOut};
  for (int i = 0; i < 6; i++) {
    UIView *dot = _dots[i];
    void (^move)(void) = ^{ CGRect f = dot.frame; f.origin.x = x; dot.frame = f; };
    if (i < 4) [UIView animateWithDuration:1 delay:0 options:options[i] animations:move completion:nil];
    else [UIView animateWithSpringDuration:1 bounce:i == 4 ? 0 : 0.3 initialSpringVelocity:0 delay:0 options:0 animations:move completion:nil];
  }
}
- (void)sample {
  double t = CACurrentMediaTime() - _start;
  for (int i = 0; i < 6; i++) {
    CALayer *shown = _dots[i].layer.presentationLayer;
    if (!_samples[kLanes[i]]) _samples[kLanes[i]] = [NSMutableArray new];
    [_samples[kLanes[i]] addObject:@[ @(t), @((shown.frame.origin.x - 16) / 280) ]];
  }
  if (t > 2.5) { [_link invalidate]; _link = nil; }
}
@end

@interface TransitionsPage : UIViewController
@end
@implementation TransitionsPage { NSMutableArray<UIView *> *_tiles; UIView *_card; UILabel *_number; BOOL _hidden, _expanded; int _count; }
- (void)button:(NSString *)title ident:(NSString *)ident y:(CGFloat)y action:(SEL)action {
  UIButton *b = [UIButton buttonWithConfiguration:[UIButtonConfiguration grayButtonConfiguration]
                                    primaryAction:[UIAction actionWithTitle:title image:nil identifier:nil handler:^(UIAction *a) {}]];
  [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
  b.frame = CGRectMake(16, y, 110, 44);
  b.accessibilityIdentifier = ident;
  [self.view addSubview:b];
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _tiles = [NSMutableArray new];
  NSArray *names = @[ @"fade", @"scale", @"slide", @"turn" ];
  NSArray *colors = @[ UIColor.systemBlueColor, UIColor.systemGreenColor, UIColor.systemOrangeColor, UIColor.systemPurpleColor ];
  for (int i = 0; i < 4; i++) {
    CGFloat x = 16 + i * 88;
    UIView *t = [[UIView alloc] initWithFrame:CGRectMake(x, 80, 72, 72)];
    t.backgroundColor = colors[i];
    t.layer.cornerRadius = 12;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(x, 170, 72, 20)];
    l.text = names[i];
    l.font = [UIFont systemFontOfSize:15];
    l.textAlignment = NSTextAlignmentCenter;
    l.accessibilityIdentifier = [@"tile-" stringByAppendingString:names[i]];
    [self.view addSubview:t]; [self.view addSubview:l];
    [_tiles addObject:t];
  }
  [self button:@"Toggle" ident:@"toggle" y:210 action:@selector(toggle)];
  _card = [[UIView alloc] initWithFrame:CGRectMake(16, 330, 100, 100)];
  _card.backgroundColor = UIColor.systemIndigoColor;
  _card.layer.cornerRadius = 16;
  [self.view addSubview:_card];
  [self button:@"Expand" ident:@"expand" y:270 action:@selector(expand)];
  _count = 1;
  _number = [[UILabel alloc] initWithFrame:CGRectMake(16, 660, 120, 60)];
  _number.text = @"1";
  _number.font = [UIFont monospacedDigitSystemFontOfSize:48 weight:UIFontWeightBold];
  _number.accessibilityIdentifier = @"number";
  [self.view addSubview:_number];
  [self button:@"Count" ident:@"count" y:730 action:@selector(increment)];
}
- (void)toggle {
  _hidden = !_hidden;
  [UIView animateWithDuration:0.6 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
    for (UIView *t in self->_tiles) { t.alpha = 1; t.transform = CGAffineTransformIdentity; }
    if (!self->_hidden) return;
    self->_tiles[0].alpha = 0;
    self->_tiles[1].transform = CGAffineTransformMakeScale(0.01, 0.01);
    self->_tiles[2].transform = CGAffineTransformMakeTranslation(0, 80); self->_tiles[2].alpha = 0;
    self->_tiles[3].transform = CGAffineTransformMakeRotation(M_PI_2); self->_tiles[3].alpha = 0;
  } completion:nil];
}
- (void)expand {
  _expanded = !_expanded;
  [UIView animateWithSpringDuration:0.6 bounce:0.2 initialSpringVelocity:0 delay:0 options:0 animations:^{
    CGRect f = self->_card.frame;
    f.size = self->_expanded ? CGSizeMake(336, 300) : CGSizeMake(100, 100);
    self->_card.frame = f;
    self->_card.layer.cornerRadius = self->_expanded ? 40 : 16;
  } completion:nil];
}
- (void)increment {
  _count++;
  [UIView transitionWithView:_number duration:0.4 options:UIViewAnimationOptionTransitionCrossDissolve
                  animations:^{ self->_number.text = [NSString stringWithFormat:@"%d", self->_count]; } completion:nil];
}
@end
