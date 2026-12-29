// test-apps/09-menus-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface MenusPage : UIViewController <UIContextMenuInteractionDelegate>
@property(nonatomic, readonly) UILabel *status;
@property(nonatomic, readonly) UIButton *options;
@end
@implementation MenusPage { UIButton *_size; UILabel *_card; NSString *_sort; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Menus";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _sort = @"Name";
  _status = [UILabel new];
  _status.accessibilityIdentifier = @"status";
  [self report:@"None"];

  _options = [UIButton buttonWithConfiguration:[UIButtonConfiguration filledButtonConfiguration] primaryAction:nil];
  [_options setTitle:@"Options" forState:UIControlStateNormal];
  _options.showsMenuAsPrimaryAction = YES;
  _options.accessibilityIdentifier = @"options";
  [self updateOptionsMenu];

  __weak MenusPage *me = self;
  _size = [UIButton buttonWithConfiguration:[UIButtonConfiguration grayButtonConfiguration] primaryAction:nil];
  NSMutableArray *sizes = [NSMutableArray new];
  for (NSString *n in @[ @"Small", @"Medium", @"Large" ]) {
    UIAction *a = [UIAction actionWithTitle:n image:nil identifier:nil handler:^(UIAction *x) { [me report:n]; }];
    a.state = [n isEqual:@"Medium"] ? UIMenuElementStateOn : UIMenuElementStateOff;
    [sizes addObject:a];
  }
  _size.menu = [UIMenu menuWithChildren:sizes];
  _size.showsMenuAsPrimaryAction = YES;
  _size.changesSelectionAsPrimaryAction = YES;
  _size.accessibilityIdentifier = @"size";

  _card = [UILabel new];
  _card.text = @"Hold me";
  _card.textAlignment = NSTextAlignmentCenter;
  _card.textColor = UIColor.whiteColor;
  _card.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
  _card.backgroundColor = UIColor.systemTealColor;
  _card.layer.cornerRadius = 20;
  _card.clipsToBounds = YES;
  _card.userInteractionEnabled = YES;
  [_card addInteraction:[[UIContextMenuInteraction alloc] initWithDelegate:self]];
  _card.accessibilityIdentifier = @"card";

  UIBarButtonItem *more = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis.circle"] menu:[UIMenu menuWithChildren:@[
    [self action:@"Select" image:@"checkmark.circle" attributes:0], [self action:@"Scan" image:@"doc.viewfinder" attributes:0] ]]];
  more.accessibilityIdentifier = @"more";
  more.accessibilityLabel = @"More";
  self.navigationItem.rightBarButtonItem = more;

  for (UIView *v in @[ _status, _options, _size, _card ]) { v.translatesAutoresizingMaskIntoConstraints = NO; [self.view addSubview:v]; }
  [NSLayoutConstraint activateConstraints:@[
    [_status.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
    [_status.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
    [_options.topAnchor constraintEqualToAnchor:_status.bottomAnchor constant:24],
    [_options.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
    [_size.centerYAnchor constraintEqualToAnchor:_options.centerYAnchor],
    [_size.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
    [_card.topAnchor constraintEqualToAnchor:_options.bottomAnchor constant:260],
    [_card.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
    [_card.widthAnchor constraintEqualToConstant:200],
    [_card.heightAnchor constraintEqualToConstant:120],
  ]];
}
- (void)report:(NSString *)t { _status.text = [@"Last action: " stringByAppendingString:t]; }
- (UIAction *)action:(NSString *)t image:(NSString *)i attributes:(UIMenuElementAttributes)f {
  __weak MenusPage *me = self;
  UIAction *a = [UIAction actionWithTitle:t image:[UIImage systemImageNamed:i] identifier:nil handler:^(UIAction *x) { [me report:t]; }];
  a.attributes = f;
  return a;
}
- (void)updateOptionsMenu {
  __weak MenusPage *me = self;
  NSMutableArray *sorts = [NSMutableArray new];
  for (NSString *n in @[ @"Name", @"Date", @"Size" ]) {
    UIAction *a = [UIAction actionWithTitle:n image:nil identifier:nil handler:^(UIAction *x) { [me sortBy:n]; }];
    a.state = [n isEqual:_sort] ? UIMenuElementStateOn : UIMenuElementStateOff;
    [sorts addObject:a];
  }
  UIMenu *(^section)(NSArray *) = ^(NSArray *c) { return [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:c]; };
  _options.menu = [UIMenu menuWithChildren:@[
    section(@[ [self action:@"Rename" image:@"pencil" attributes:0], [self action:@"Duplicate" image:@"plus.square.on.square" attributes:0], [self action:@"Move" image:@"folder" attributes:UIMenuElementAttributesDisabled] ]),
    [UIMenu menuWithTitle:@"Sort By" image:[UIImage systemImageNamed:@"arrow.up.arrow.down"] identifier:nil options:UIMenuOptionsSingleSelection children:sorts],
    section(@[ [self action:@"Delete" image:@"trash" attributes:UIMenuElementAttributesDestructive] ]),
  ]];
}
- (void)sortBy:(NSString *)n { _sort = n; [self report:[@"Sort by " stringByAppendingString:n]]; [self updateOptionsMenu]; }
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  __weak MenusPage *me = self;
  return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *suggested) {
    return [UIMenu menuWithChildren:@[ [me action:@"Copy" image:@"doc.on.doc" attributes:0], [me action:@"Share" image:@"square.and.arrow.up" attributes:0],
                                       [me action:@"Remove" image:@"trash" attributes:UIMenuElementAttributesDestructive] ]];
  }];
}
@end
