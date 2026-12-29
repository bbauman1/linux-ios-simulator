#import "CounterViewController.h"

@implementation CounterViewController {
    UILabel *_countLabel;
    NSInteger _count;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;

    UILabel *title = [UILabel new];
    // Set by the project, so it shows that build settings reach the code and the Info.plist.
    title.text = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CounterTitle"] ?: @"no Info.plist";
    title.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];

    _countLabel = [UILabel new];
    _countLabel.font = [UIFont systemFontOfSize:17];
    _countLabel.accessibilityIdentifier = @"count";

    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:@BUTTON_TITLE forState:UIControlStateNormal];
    button.backgroundColor = [UIColor colorWithRed:0.2 green:0.4 blue:0.9 alpha:1];
    button.layer.cornerRadius = 12;
    button.accessibilityIdentifier = @"button";
    [button addTarget:self action:@selector(increment:) forControlEvents:UIControlEventTouchUpInside];

    CGFloat y = 300;
    for (UIView *view in @[title, _countLabel, button]) {
        view.translatesAutoresizingMaskIntoConstraints = NO;
        [self.view addSubview:view];
        [NSLayoutConstraint activateConstraints:@[
            [view.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
            [view.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:y],
        ]];
        y += 60;
    }
    [NSLayoutConstraint activateConstraints:@[
        [button.widthAnchor constraintEqualToConstant:200],
        [button.heightAnchor constraintEqualToConstant:50],
    ]];
    [self showCount];
}

- (void)increment:(UIButton *)sender {
    _count += 1;
    [self showCount];
}

- (void)showCount {
    _countLabel.text = [NSString stringWithFormat:@"Count: %ld", (long)_count];
}

@end
