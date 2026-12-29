// test-apps/12-text-uikit, in Objective-C.
#import <UIKit/UIKit.h>

@interface TextViewController : UIViewController <UITextFieldDelegate, UITextViewDelegate>
@end
@implementation TextViewController { UITextField *_name, *_email, *_password, *_amount; UITextView *_editor; UILabel *_count; }
- (UITextField *)field:(NSString *)placeholder ident:(NSString *)i {
  UITextField *f = [UITextField new];
  f.placeholder = placeholder;
  f.borderStyle = UITextBorderStyleRoundedRect;
  f.autocorrectionType = UITextAutocorrectionTypeNo;
  f.spellCheckingType = UITextSpellCheckingTypeNo;
  f.delegate = self;
  f.accessibilityIdentifier = i;
  return f;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Text";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _name = [self field:@"Name" ident:@"name"];
  _name.autocapitalizationType = UITextAutocapitalizationTypeWords;
  _name.returnKeyType = UIReturnKeyNext;
  _name.clearButtonMode = UITextFieldViewModeWhileEditing;
  _email = [self field:@"Email" ident:@"email"];
  _email.keyboardType = UIKeyboardTypeEmailAddress;
  _email.autocapitalizationType = UITextAutocapitalizationTypeNone;
  _email.returnKeyType = UIReturnKeyNext;
  _password = [self field:@"Password" ident:@"password"];
  _password.secureTextEntry = YES;
  _password.returnKeyType = UIReturnKeyDone;
  _amount = [self field:@"Amount" ident:@"amount"];
  _amount.keyboardType = UIKeyboardTypeDecimalPad;

  _editor = [UITextView new];
  _editor.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
  _editor.text = @"Edit this text.";
  _editor.autocorrectionType = UITextAutocorrectionTypeNo;
  _editor.scrollEnabled = NO;
  _editor.delegate = self;
  _editor.layer.borderWidth = 1;
  _editor.layer.borderColor = UIColor.systemGray4Color.CGColor;
  _editor.layer.cornerRadius = 8;
  _editor.accessibilityIdentifier = @"editor";
  _count = [UILabel new];
  _count.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
  _count.textColor = UIColor.secondaryLabelColor;
  _count.accessibilityIdentifier = @"count";
  [self textViewDidChange:_editor];

  UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 320, 44)];
  UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(endEditing)];
  done.accessibilityIdentifier = @"keyboard-done";
  bar.items = @[ UIBarButtonItem.flexibleSpaceItem, done ];
  _amount.inputAccessoryView = bar;
  _editor.inputAccessoryView = bar;

  UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ _name, _email, _password, _amount, _editor, _count ]];
  stack.axis = UILayoutConstraintAxisVertical;
  stack.spacing = 12;
  stack.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:stack];
  [NSLayoutConstraint activateConstraints:@[
    [stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
    [stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
    [stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
  ]];
}
- (void)endEditing { [self.view endEditing:YES]; }
- (BOOL)textFieldShouldReturn:(UITextField *)f {
  if (f == _name) [_email becomeFirstResponder];
  else if (f == _email) [_password becomeFirstResponder];
  else [f resignFirstResponder];
  return NO;
}
- (void)textViewDidChange:(UITextView *)v { _count.text = [NSString stringWithFormat:@"%d characters", (int)v.text.length]; }
@end
