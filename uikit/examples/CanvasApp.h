// The pages of test-apps/02-canvas-uikit, line for line, in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
#define RGB(r, g, b) [UIColor colorWithRed:r green:g blue:b alpha:1]
#define BLUE RGB(0.24, 0.39, 0.87)
#define RED RGB(0.90, 0.28, 0.30)
#define GREEN RGB(0.19, 0.64, 0.42)
#define YELLOW RGB(1.00, 0.70, 0.14)

static UIView *Box(UIColor *color, void (^configure)(UIView *)) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  v.backgroundColor = color;
  if (configure) configure(v);
  return v;
}
static UIView *Child(CGFloat x, CGFloat y, CGFloat w, CGFloat h, UIColor *c) {
  UIView *v = [[UIView alloc] initWithFrame:CGRectMake(x, y, w, h)];
  v.backgroundColor = c;
  return v;
}

@interface CanvasGrid : UIViewController
@property(nonatomic, copy) NSArray<UIView *> *cells;
@end
@implementation CanvasGrid
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.whiteColor;
  [self.cells enumerateObjectsUsingBlock:^(UIView *cell, NSUInteger i, BOOL *stop) {
    cell.bounds = CGRectMake(0, 0, 100, 100);
    cell.center = CGPointMake(70 + (i % 3) * 120, 140 + (i / 3) * 120);
    cell.isAccessibilityElement = YES;
    cell.accessibilityIdentifier = [NSString stringWithFormat:@"cell%d", (int)i];
    cell.accessibilityLabel = [NSString stringWithFormat:@"Cell %d", (int)i];
    [self.view addSubview:cell];
  }];
}
@end

static NSArray<UIView *> *ShapeCells(void) {
  return @[
    Box(BLUE, nil),
    Box(BLUE, ^(UIView *v) { v.layer.cornerRadius = 20; }),
    Box(BLUE, ^(UIView *v) { v.layer.cornerRadius = 30; v.layer.cornerCurve = kCACornerCurveContinuous; }),
    Box(BLUE, ^(UIView *v) { v.layer.cornerRadius = 50; }),
    Box(UIColor.whiteColor, ^(UIView *v) { v.layer.borderWidth = 4; v.layer.borderColor = RED.CGColor; }),
    Box(YELLOW, ^(UIView *v) { v.layer.cornerRadius = 20; v.layer.borderWidth = 1; v.layer.borderColor = UIColor.blackColor.CGColor; }),
    Box(UIColor.whiteColor, ^(UIView *v) {
      v.layer.shadowColor = UIColor.blackColor.CGColor; v.layer.shadowOpacity = 0.3;
      v.layer.shadowRadius = 8; v.layer.shadowOffset = CGSizeMake(0, 4);
    }),
    Box(GREEN, ^(UIView *v) { v.alpha = 0.5; }),
    Box([GREEN colorWithAlphaComponent:0.5], nil),
    Box(RED, ^(UIView *v) { v.layer.cornerRadius = 30; v.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMaxYCorner; }),
    Box(YELLOW, ^(UIView *v) { v.layer.cornerRadius = 30; v.clipsToBounds = YES; [v addSubview:Child(50, 50, 100, 100, BLUE)]; }),
    Box(YELLOW, ^(UIView *v) { [v addSubview:Child(60, 60, 50, 50, BLUE)]; }),
  ];
}

@interface DrawView : UIView
@property(nonatomic, copy) void (^drawing)(CGContextRef);
@end
@implementation DrawView
- (void)drawRect:(CGRect)r { self.drawing(UIGraphicsGetCurrentContext()); }
@end
static UIView *Draw(void (^d)(CGContextRef c)) {
  DrawView *v = [[DrawView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
  v.backgroundColor = [UIColor colorWithWhite:0.95 alpha:1];
  v.drawing = d;
  return v;
}
static void AddStar(CGContextRef c) {
  CGMutablePathRef p = CGPathCreateMutable();
  for (int i = 0; i < 5; i++) {
    CGFloat a = i * 4 * M_PI / 5 - M_PI / 2, x = 50 + 42 * cos(a), y = 52 + 42 * sin(a);
    if (i) CGPathAddLineToPoint(p, NULL, x, y); else CGPathMoveToPoint(p, NULL, x, y);
  }
  CGPathCloseSubpath(p);
  CGContextAddPath(c, p);
  CGPathRelease(p);
}
static UIView *Zigzag(CGLineJoin join, CGLineCap cap) {
  return Draw(^(CGContextRef c) {
    CGContextSetStrokeColorWithColor(c, BLUE.CGColor);
    CGContextSetLineWidth(c, 12);
    CGContextSetLineJoin(c, join);
    CGContextSetLineCap(c, cap);
    CGPoint p[] = {{18, 75}, {40, 28}, {60, 72}, {82, 25}};
    CGContextAddLines(c, p, 4);
    CGContextStrokePath(c);
  });
}
static NSArray<UIView *> *PathCells(void) {
  return @[
    Draw(^(CGContextRef c) { CGContextSetFillColorWithColor(c, RED.CGColor); AddStar(c); CGContextFillPath(c); }),
    Draw(^(CGContextRef c) { CGContextSetFillColorWithColor(c, RED.CGColor); AddStar(c); CGContextEOFillPath(c); }),
    Draw(^(CGContextRef c) { CGContextSetStrokeColorWithColor(c, RED.CGColor); CGContextSetLineWidth(c, 2); AddStar(c); CGContextStrokePath(c); }),
    Zigzag(kCGLineJoinMiter, kCGLineCapButt), Zigzag(kCGLineJoinRound, kCGLineCapRound), Zigzag(kCGLineJoinBevel, kCGLineCapSquare),
    Draw(^(CGContextRef c) {
      CGFloat dash[] = {12, 6};
      CGContextSetStrokeColorWithColor(c, GREEN.CGColor);
      CGContextSetLineWidth(c, 4);
      CGContextSetLineDash(c, 0, dash, 2);
      CGContextStrokeRect(c, CGRectMake(15, 15, 70, 70));
    }),
    Draw(^(CGContextRef c) {
      CGContextSetStrokeColorWithColor(c, GREEN.CGColor);
      CGContextSetLineWidth(c, 5);
      CGContextMoveToPoint(c, 10, 80);
      CGContextAddCurveToPoint(c, 40, -20, 60, 120, 90, 20);
      CGContextStrokePath(c);
    }),
    Draw(^(CGContextRef c) {
      CGContextSetFillColorWithColor(c, YELLOW.CGColor);
      CGContextMoveToPoint(c, 50, 50);
      CGContextAddArc(c, 50, 50, 40, 0, 1.5 * M_PI, 0);
      CGContextClosePath(c);
      CGContextFillPath(c);
    }),
    Draw(^(CGContextRef c) {
      CGContextSetFillColorWithColor(c, UIColor.blackColor.CGColor);
      for (int i = 0; i < 10; i++) CGContextFillRect(c, CGRectMake(10, 8 + i * (9 + 1.0 / 12), 80, 1.0 / 3));
    }),
    Draw(^(CGContextRef c) {
      CGContextAddEllipseInRect(c, CGRectMake(15, 15, 70, 70));
      CGContextClip(c);
      CGContextSetFillColorWithColor(c, BLUE.CGColor);
      CGContextFillRect(c, CGRectMake(0, 0, 50, 100));
      CGContextSetFillColorWithColor(c, YELLOW.CGColor);
      CGContextFillRect(c, CGRectMake(50, 0, 50, 100));
    }),
    Draw(^(CGContextRef c) {
      CGContextAddPath(c, [UIBezierPath bezierPathWithRoundedRect:CGRectMake(10, 25, 80, 50) cornerRadius:16].CGPath);
      CGContextSetFillColorWithColor(c, BLUE.CGColor);
      CGContextSetStrokeColorWithColor(c, UIColor.blackColor.CGColor);
      CGContextSetLineWidth(c, 3);
      CGContextDrawPath(c, kCGPathFillStroke);
    }),
  ];
}
static UIView *Gradient(CAGradientLayerType type, NSArray<UIColor *> *colors, CGPoint start, CGPoint end, NSArray<NSNumber *> *locations) {
  return Box(nil, ^(UIView *v) {
    CAGradientLayer *l = [CAGradientLayer new];
    NSMutableArray *cs = [NSMutableArray new];
    for (UIColor *c in colors) [cs addObject:(__bridge id)c.CGColor];
    l.type = type; l.colors = cs; l.startPoint = start; l.endPoint = end; l.locations = locations;
    l.frame = v.bounds;
    [v.layer addSublayer:l];
  });
}
static NSArray<UIView *> *GradientCells(void) {
  CGPoint top = {0.5, 0}, bottom = {0.5, 1}, center = {0.5, 0.5};
  return @[
    Gradient(kCAGradientLayerAxial, @[ BLUE, RED ], top, bottom, nil),
    Gradient(kCAGradientLayerAxial, @[ BLUE, RED ], CGPointZero, CGPointMake(1, 1), nil),
    Gradient(kCAGradientLayerAxial, @[ BLUE, YELLOW, RED ], top, bottom, @[ @0, @0.2, @1 ]),
    Gradient(kCAGradientLayerRadial, @[ YELLOW, RED ], center, CGPointMake(1, 1), nil),
    Gradient(kCAGradientLayerConic, @[ BLUE, RED, BLUE ], center, CGPointMake(1, 0.5), nil),
    Gradient(kCAGradientLayerAxial, @[ BLUE, [BLUE colorWithAlphaComponent:0] ], top, bottom, nil),
  ];
}
static NSArray<UIView *> *TransformCells(void) {
  return @[
    Box(BLUE, ^(UIView *v) { v.transform = CGAffineTransformMakeRotation(M_PI / 12); }),
    Box(BLUE, ^(UIView *v) { v.transform = CGAffineTransformMakeScale(0.5, 0.8); }),
    Box(BLUE, ^(UIView *v) { v.transform = CGAffineTransformScale(CGAffineTransformRotate(CGAffineTransformMakeTranslation(10, -10), M_PI / 4), 0.6, 0.6); }),
    Box(GREEN, ^(UIView *v) {
      UIView *c = [UIView new];
      c.layer.anchorPoint = CGPointZero;
      c.frame = CGRectMake(20, 10, 70, 40);
      c.backgroundColor = YELLOW;
      c.transform = CGAffineTransformMakeRotation(M_PI / 9);
      [v addSubview:c];
    }),
    Box(nil, ^(UIView *v) { v.alpha = 0.5; [v addSubview:Child(10, 10, 50, 50, RED)]; [v addSubview:Child(40, 40, 50, 50, BLUE)]; }),
    Box(RED, ^(UIView *v) {
      CATransform3D t = CATransform3DIdentity;
      t.m34 = -1.0 / 300;
      v.layer.transform = CATransform3DRotate(t, M_PI / 4, 0, 1, 0);
    }),
  ];
}
static UIView *Picture(UIViewContentMode mode, void (^configure)(UIImageView *)) {
  UIImageView *v = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"Pattern"]];
  v.contentMode = mode;
  v.backgroundColor = [UIColor colorWithWhite:0.9 alpha:1];
  v.clipsToBounds = YES;
  if (configure) configure(v);
  return v;
}
static NSArray<UIView *> *ImageCells(void) {
  return @[
    Picture(UIViewContentModeScaleToFill, nil), Picture(UIViewContentModeScaleAspectFit, nil), Picture(UIViewContentModeScaleAspectFill, nil),
    Picture(UIViewContentModeCenter, nil), Picture(UIViewContentModeTopLeft, nil), Picture(UIViewContentModeBottomRight, nil),
    Picture(UIViewContentModeScaleAspectFill, ^(UIImageView *v) { v.layer.cornerRadius = 50; }),
    Picture(UIViewContentModeCenter, ^(UIImageView *v) {
      v.image = [[UIImage imageNamed:@"Pattern"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
      v.tintColor = GREEN;
    }),
    Picture(UIViewContentModeScaleToFill, ^(UIImageView *v) { v.image = [[UIImage imageNamed:@"Pattern"] resizableImageWithCapInsets:UIEdgeInsetsMake(8, 20, 8, 8)]; }),
  ];
}

@interface CanvasText : UIViewController
@end
@implementation CanvasText
- (void)add:(NSString *)ident y:(CGFloat)y h:(CGFloat)h text:(id)text align:(NSTextAlignment)a lines:(NSInteger)n {
  UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, y, 350, h)];
  l.font = [UIFont systemFontOfSize:17];
  l.textColor = UIColor.blackColor;
  if ([text isKindOfClass:[NSAttributedString class]]) l.attributedText = text;
  else { l.text = text; l.textAlignment = a; }
  l.numberOfLines = n;
  l.accessibilityIdentifier = ident;
  [self.view addSubview:l];
}
static NSAttributedString *Styled(NSString *s, UIFont *f) { return [[NSAttributedString alloc] initWithString:s attributes:@{NSFontAttributeName : f}]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.whiteColor;
  NSString *longText = @"The quick brown fox jumps over the lazy dog, then turns around and does it all over again.";
  const NSTextAlignment natural = NSTextAlignmentNatural;
  UIFont *body = [UIFont systemFontOfSize:17];
  NSMutableAttributedString *weights = [NSMutableAttributedString new], *designs = [NSMutableAttributedString new];
  NSArray *names = @[ @"Thin ", @"Regular ", @"Medium ", @"Bold ", @"Black" ];
  const UIFontWeight w[] = {UIFontWeightThin, UIFontWeightRegular, UIFontWeightMedium, UIFontWeightBold, UIFontWeightBlack};
  for (int i = 0; i < 5; i++) [weights appendAttributedString:Styled(names[i], [UIFont systemFontOfSize:17 weight:w[i]])];
  [self add:@"weights" y:80 h:24 text:weights align:natural lines:1];
  NSArray *kinds = @[ UIFontDescriptorSystemDesignDefault, UIFontDescriptorSystemDesignSerif, UIFontDescriptorSystemDesignRounded, UIFontDescriptorSystemDesignMonospaced ];
  names = @[ @"Default ", @"Serif ", @"Rounded ", @"Mono" ];
  for (int i = 0; i < 4; i++)
    [designs appendAttributedString:Styled(names[i], [UIFont fontWithDescriptor:[body.fontDescriptor fontDescriptorWithDesign:kinds[i]] size:17])];
  [self add:@"designs" y:114 h:24 text:designs align:natural lines:1];
  [self add:@"left" y:150 h:24 text:@"Left aligned" align:NSTextAlignmentLeft lines:1];
  [self add:@"center" y:180 h:24 text:@"Centered" align:NSTextAlignmentCenter lines:1];
  [self add:@"right" y:210 h:24 text:@"Right aligned" align:NSTextAlignmentRight lines:1];
  [self add:@"wrapped" y:245 h:66 text:longText align:natural lines:0];
  [self add:@"truncated" y:320 h:24 text:longText align:natural lines:1];
  [self add:@"twoLines" y:350 h:44 text:longText align:natural lines:2];
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.lineSpacing = 8;
  [self add:@"spacing" y:405 h:90 text:[[NSAttributedString alloc] initWithString:longText attributes:@{NSFontAttributeName : body, NSParagraphStyleAttributeName : p}] align:natural lines:0];
  NSMutableAttributedString *d = [[NSMutableAttributedString alloc] initWithString:@"Underline Strike Kern Color" attributes:@{NSFontAttributeName : body}];
  [d addAttribute:NSUnderlineStyleAttributeName value:@(NSUnderlineStyleSingle) range:NSMakeRange(0, 9)];
  [d addAttribute:NSStrikethroughStyleAttributeName value:@(NSUnderlineStyleSingle) range:NSMakeRange(10, 6)];
  [d addAttribute:NSKernAttributeName value:@4 range:NSMakeRange(17, 4)];
  [d addAttribute:NSForegroundColorAttributeName value:RED range:NSMakeRange(22, 5)];
  [self add:@"decorated" y:505 h:24 text:d align:natural lines:1];
  [self add:@"scripts" y:540 h:24 text:@"Ünïcödé  日本語  العربية  हिन्दी" align:natural lines:1];
  [self add:@"emoji" y:570 h:28 text:@"Emoji 👋🏽 👩‍👩‍👧 🇯🇵" align:natural lines:1];
  const int sizes[] = {11, 13, 15, 20, 28};
  for (int i = 0; i < 5; i++)
    [self add:[NSString stringWithFormat:@"size%d", sizes[i]] y:610 + i * 32 h:36 text:Styled([NSString stringWithFormat:@"%d point text", sizes[i]], [UIFont systemFontOfSize:sizes[i]]) align:natural lines:1];
}
@end

static NSArray<NSString *> *CanvasPageNames(void) { return @[ @"shapes", @"paths", @"gradients", @"transforms", @"images", @"text" ]; }
static UIViewController *CanvasPage(NSString *name) {
  if ([name isEqual:@"text"]) return [CanvasText new];
  CanvasGrid *g = [CanvasGrid new];
  g.cells = [name isEqual:@"paths"] ? PathCells() : [name isEqual:@"gradients"] ? GradientCells() : [name isEqual:@"transforms"] ? TransformCells()
            : [name isEqual:@"images"] ? ImageCells() : ShapeCells();
  return g;
}
#undef RGB
#undef BLUE
#undef RED
#undef GREEN
#undef YELLOW
