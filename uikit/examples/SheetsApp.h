// test-apps/11-sheets-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface SheetsPageController : UIViewController
@end
@implementation SheetsPageController { NSString *_name; void (^_onClose)(void); }
- (instancetype)initWithName:(NSString *)n onClose:(void (^)(void))c { if ((self = [super initWithNibName:nil bundle:nil])) { _name = n; _onClose = [c copy]; } return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = _name;
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(close)];
  done.accessibilityIdentifier = @"done";
  self.navigationItem.rightBarButtonItem = done;
  UILabel *label = [UILabel new];
  label.text = [_name stringByAppendingString:@" content"];
  label.accessibilityIdentifier = @"content";
  label.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:label];
  [label.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24].active = YES;
  [label.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor].active = YES;
}
- (void)close { _onClose(); [self dismissViewControllerAnimated:YES completion:nil]; }
@end
@interface SheetsPage : UIViewController <UIPopoverPresentationControllerDelegate>
@property(nonatomic, readonly) UILabel *status;
@end
@implementation SheetsPage { UIStackView *_stack; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Sheets";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _status = [UILabel new];
  _status.accessibilityIdentifier = @"status";
  [self report:@"Nothing yet"];
  _stack = [UIStackView new];
  _stack.axis = UILayoutConstraintAxisVertical;
  _stack.spacing = 12;
  [_stack addArrangedSubview:_status];
  [self add:@"Sheet" name:@"sheet" action:@selector(showSheet)];
  [self add:@"Resizable sheet" name:@"detents" action:@selector(showResizable)];
  [self add:@"Full screen" name:@"cover" action:@selector(showCover)];
  [self add:@"Alert" name:@"alert" action:@selector(showAlert)];
  [self add:@"Alert with text" name:@"prompt" action:@selector(showPrompt)];
  [self add:@"Choices" name:@"choices" action:@selector(showChoices)];
  [self add:@"Popover" name:@"popover" action:@selector(showPopover)];
  _stack.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:_stack];
  [_stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16].active = YES;
  [_stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16].active = YES;
  [_stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16].active = YES;
}
- (void)add:(NSString *)title name:(NSString *)name action:(SEL)s {
  __weak SheetsPage *me = self;
  UIButton *b = [UIButton buttonWithConfiguration:[UIButtonConfiguration grayButtonConfiguration] primaryAction:[UIAction actionWithTitle:title image:nil identifier:nil handler:^(UIAction *a) { [UIApplication.sharedApplication sendAction:s to:me from:nil forEvent:nil]; }]];
  b.accessibilityIdentifier = name;
  [b.heightAnchor constraintEqualToConstant:44].active = YES;
  [_stack addArrangedSubview:b];
}
- (void)report:(NSString *)t { _status.text = [@"Result: " stringByAppendingString:t]; }
- (UINavigationController *)page:(NSString *)name closed:(NSString *)closed {
  __weak SheetsPage *me = self;
  return [[UINavigationController alloc] initWithRootViewController:[[SheetsPageController alloc] initWithName:name onClose:^{ [me report:closed]; }]];
}
- (void)showSheet { [self presentViewController:[self page:@"Sheet" closed:@"Sheet closed"] animated:YES completion:nil]; }
- (void)showResizable {
  UINavigationController *n = [self page:@"Resizable" closed:@"Resizable closed"];
  UISheetPresentationController *s = n.sheetPresentationController;
  s.detents = @[ [UISheetPresentationControllerDetent customDetentWithIdentifier:nil resolver:^CGFloat(id c) { return 200; }], [UISheetPresentationControllerDetent mediumDetent], [UISheetPresentationControllerDetent largeDetent] ];
  s.selectedDetentIdentifier = UISheetPresentationControllerDetentIdentifierMedium;
  s.prefersGrabberVisible = YES;
  [self presentViewController:n animated:YES completion:nil];
}
- (void)showCover {
  UINavigationController *n = [self page:@"Full screen" closed:@"Full screen closed"];
  n.modalPresentationStyle = UIModalPresentationFullScreen;
  [self presentViewController:n animated:YES completion:nil];
}
- (UIAlertAction *)action:(NSString *)t style:(UIAlertActionStyle)s { return [UIAlertAction actionWithTitle:t style:s handler:^(UIAlertAction *a) { [self report:t]; }]; }
- (void)showAlert {
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Delete photo?" message:@"This cannot be undone." preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[self action:@"Cancel" style:UIAlertActionStyleCancel]];
  [a addAction:[self action:@"Delete" style:UIAlertActionStyleDestructive]];
  [self presentViewController:a animated:YES completion:nil];
}
- (void)showPrompt {
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"New Folder" message:@"Enter a name." preferredStyle:UIAlertControllerStyleAlert];
  [a addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"Name"; }];
  [a addAction:[self action:@"Cancel" style:UIAlertActionStyleCancel]];
  __weak UIAlertController *weak = a;
  UIAlertAction *save = [UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { [self report:weak.textFields.firstObject.text ?: @""]; }];
  [a addAction:save];
  a.preferredAction = save;
  [self presentViewController:a animated:YES completion:nil];
}
- (void)showChoices {
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Photo" message:@"Choose an action." preferredStyle:UIAlertControllerStyleActionSheet];
  [a addAction:[self action:@"Save" style:UIAlertActionStyleDefault]];
  [a addAction:[self action:@"Share" style:UIAlertActionStyleDefault]];
  [a addAction:[self action:@"Delete" style:UIAlertActionStyleDestructive]];
  [a addAction:[self action:@"Cancel" style:UIAlertActionStyleCancel]];
  a.popoverPresentationController.sourceItem = _stack.arrangedSubviews[6];
  [self presentViewController:a animated:YES completion:nil];
}
- (void)showPopover {
  UILabel *l = [UILabel new];
  l.text = @"A small note";
  l.textAlignment = NSTextAlignmentCenter;
  l.accessibilityIdentifier = @"note";
  UIViewController *p = [UIViewController new];
  p.view = l;
  p.modalPresentationStyle = UIModalPresentationPopover;
  p.preferredContentSize = CGSizeMake(200, 80);
  p.popoverPresentationController.sourceItem = _stack.arrangedSubviews[7];
  p.popoverPresentationController.delegate = self;
  [self presentViewController:p animated:YES completion:nil];
}
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)c traitCollection:(UITraitCollection *)t { return UIModalPresentationNone; }
@end
