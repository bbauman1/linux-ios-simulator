// Shared by the example app and the tests.
#pragma once
#import <UIKit/UIKit.h>
static NSMutableArray<NSString *> *gLog;
static void Log(NSString *s) { [gLog addObject:s]; }
static UIWindow *gWindow;

// The same screen as test-apps/01-hello-uikit, line for line, in Objective-C.
@interface HelloViewController : UIViewController
@end
@implementation HelloViewController { UIView *_square; UILabel *_title, *_countLabel; UIButton *_button; int _count; }
- (void)viewDidLoad {
  [super viewDidLoad];
  Log(@"viewDidLoad");
  self.view.backgroundColor = UIColor.whiteColor;
  _square = [UIView new];
  _square.backgroundColor = [UIColor colorWithRed:0.20 green:0.40 blue:0.90 alpha:1];
  _square.layer.cornerRadius = 24;
  _square.isAccessibilityElement = YES;
  _square.accessibilityIdentifier = @"square";
  _square.accessibilityLabel = @"Blue square";
  _title = [UILabel new];
  _title.text = @"Hello, world";
  _title.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
  _title.textColor = UIColor.blackColor;
  _title.textAlignment = NSTextAlignmentCenter;
  _title.accessibilityIdentifier = @"title";
  _countLabel = [UILabel new];
  _countLabel.font = [UIFont systemFontOfSize:17];
  _countLabel.textColor = [UIColor colorWithWhite:0.4 alpha:1];
  _countLabel.textAlignment = NSTextAlignmentCenter;
  _countLabel.accessibilityIdentifier = @"count";
  _button = [UIButton buttonWithType:UIButtonTypeCustom];
  [_button setTitle:@"Tap me" forState:UIControlStateNormal];
  [_button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
  _button.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
  _button.backgroundColor = _square.backgroundColor;
  _button.layer.cornerRadius = 12;
  _button.accessibilityIdentifier = @"tapButton";
  __weak HelloViewController *me = self;
  [_button addAction:[UIAction actionWithHandler:^(UIAction *a) {
    HelloViewController *s = me;
    if (s) { s->_count++; [s updateCount]; }
  }] forControlEvents:UIControlEventTouchUpInside];
  for (UIView *v in @[ _square, _title, _countLabel, _button ]) [self.view addSubview:v];
  [self updateCount];
}
- (void)viewWillAppear:(BOOL)a { Log(@"viewWillAppear"); }
- (void)viewDidAppear:(BOOL)a { Log(@"viewDidAppear"); }
- (void)viewDidLayoutSubviews {
  CGFloat w = self.view.bounds.size.width;
  _square.frame = CGRectMake((w - 120) / 2, 200, 120, 120);
  _title.frame = CGRectMake(20, 352, w - 40, 41);
  _countLabel.frame = CGRectMake(20, 405, w - 40, 21);
  _button.frame = CGRectMake((w - 200) / 2, 458, 200, 50);
}
- (void)updateCount { _countLabel.text = _count == 1 ? @"Tapped 1 time" : [NSString stringWithFormat:@"Tapped %d times", _count]; }
@end

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)o {
  Log(@"willConnect");
  self.window = gWindow = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)s];
  self.window.rootViewController = [HelloViewController new];
  [self.window makeKeyAndVisible];
}
@end
@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
- (UISceneConfiguration *)application:(UIApplication *)a configurationForConnectingSceneSession:(UISceneSession *)s options:(UISceneConnectionOptions *)o {
  UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:nil sessionRole:s.role];
  c.delegateClass = [SceneDelegate class];
  return c;
}
@end

