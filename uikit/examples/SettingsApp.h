// test-apps/04-settings-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface SettingsList : UITableViewController <UITextFieldDelegate>
@end
@implementation SettingsList {
  NSArray<NSString *> *_titles; NSArray<NSArray<UITableViewCell *> *> *_rows;
  UITextField *_name; UISwitch *_wifi; UITableViewCell *_network, *_reset; UISlider *_slider; UILabel *_volume, *_copiesLabel; UIStepper *_stepper;
  UISegmentedControl *_theme; UIButton *_language; UIDatePicker *_date; UIProgressView *_progress;
}
- (instancetype)init { return [super initWithStyle:UITableViewStyleInsetGrouped]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Settings";
  self.navigationController.navigationBar.prefersLargeTitles = YES;
  _name = [UITextField new]; _wifi = [UISwitch new]; _slider = [UISlider new]; _volume = [UILabel new]; _stepper = [UIStepper new]; _copiesLabel = [UILabel new];
  _network = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
  _reset = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  _theme = [[UISegmentedControl alloc] initWithItems:@[ @"Auto", @"Light", @"Dark" ]];
  _language = [UIButton buttonWithType:UIButtonTypeSystem];
  _date = [UIDatePicker new];
  _progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];

  _name.placeholder = @"Your name";
  _name.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
  _name.returnKeyType = UIReturnKeyDone;
  _name.autocorrectionType = UITextAutocorrectionTypeNo;
  _name.delegate = self;
  [_wifi addTarget:self action:@selector(wifiChanged) forControlEvents:UIControlEventValueChanged];
  [_slider addTarget:self action:@selector(volumeChanged) forControlEvents:UIControlEventValueChanged];
  _stepper.minimumValue = 1;
  _stepper.maximumValue = 9;
  [_stepper addTarget:self action:@selector(copiesChanged) forControlEvents:UIControlEventValueChanged];
  _language.changesSelectionAsPrimaryAction = YES;
  _language.showsMenuAsPrimaryAction = YES;
  NSMutableArray *items = [NSMutableArray new];
  for (NSString *t in @[ @"English", @"Français", @"日本語" ]) [items addObject:[UIAction actionWithTitle:t image:nil identifier:nil handler:^(UIAction *a) {}]];
  _language.menu = [UIMenu menuWithChildren:items];
  _date.datePickerMode = UIDatePickerModeDate;
  _date.preferredDatePickerStyle = UIDatePickerStyleCompact;
  _date.timeZone = [NSTimeZone timeZoneWithName:@"UTC"];

  NSArray *views = @[ _name, _wifi, _network, _slider, _volume, _stepper, _copiesLabel, _theme, _language, _date, _progress, _reset ];
  NSArray *ids = @[ @"name", @"wifi", @"network", @"volume", @"volumeLabel", @"copies", @"copiesLabel", @"theme", @"language", @"date", @"progress", @"reset" ];
  for (NSUInteger i = 0; i < ids.count; i++) ((UIView *)views[i]).accessibilityIdentifier = ids[i];

  _network.textLabel.text = @"Network";
  _network.detailTextLabel.text = @"Home";
  _network.selectionStyle = UITableViewCellSelectionStyleNone;
  _reset.textLabel.text = @"Reset All Settings";
  _reset.textLabel.textColor = UIColor.systemRedColor;
  _titles = @[ @"Profile", @"Connection", @"Controls" ];
  _rows = @[
    @[ [self cell:@[ _name ]] ], @[ [self cell:@[ [self text:@"Wi-Fi"], _wifi ]], _network ],
    @[ [self cell:@[ _volume, _slider ]], [self cell:@[ _copiesLabel, _stepper ]], [self cell:@[ _theme ]], [self cell:@[ [self text:@"Language"], _language ]],
       [self cell:@[ [self text:@"Start date"], _date ]], [self cell:@[ _progress ]] ],
    @[ _reset ],
  ];
  [self restoreDefaults];
}
- (void)restoreDefaults {
  _name.text = nil;
  _wifi.on = YES;
  _slider.value = 0.5;
  _stepper.value = 1;
  _theme.selectedSegmentIndex = 0;
  _progress.progress = 0.3;
  _date.date = [NSDate dateWithTimeIntervalSince1970:1767225600];
  [self wifiChanged]; [self volumeChanged]; [self copiesChanged];
}
- (void)wifiChanged { _network.detailTextLabel.text = _wifi.on ? @"Home" : @"Off"; }
- (void)volumeChanged { _volume.text = [NSString stringWithFormat:@"Volume %d%%", (int)roundf(_slider.value * 100)]; }
- (void)copiesChanged { _copiesLabel.text = [NSString stringWithFormat:@"Copies: %d", (int)_stepper.value]; }
- (BOOL)textFieldShouldReturn:(UITextField *)f { [f resignFirstResponder]; return YES; }
- (UILabel *)text:(NSString *)t { UILabel *l = [UILabel new]; l.text = t; return l; }
- (UITableViewCell *)cell:(NSArray<UIView *> *)views {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  c.selectionStyle = UITableViewCellSelectionStyleNone;
  for (UILabel *l in views) if ([l isKindOfClass:[UILabel class]]) {
    l.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    [l setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  }
  UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:views];
  s.spacing = 12;
  s.alignment = UIStackViewAlignmentCenter;
  if ([views containsObject:_slider]) [_slider.widthAnchor constraintEqualToConstant:180].active = YES;
  s.translatesAutoresizingMaskIntoConstraints = NO;
  [c.contentView addSubview:s];
  UILayoutGuide *m = c.contentView.layoutMarginsGuide;
  [NSLayoutConstraint activateConstraints:@[
    [s.topAnchor constraintEqualToAnchor:m.topAnchor], [s.bottomAnchor constraintEqualToAnchor:m.bottomAnchor],
    [s.leadingAnchor constraintEqualToAnchor:m.leadingAnchor], [s.trailingAnchor constraintEqualToAnchor:m.trailingAnchor],
  ]];
  return c;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return (NSInteger)_rows.count; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows[s].count; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return s < (NSInteger)_titles.count ? _titles[s] : nil; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { return _rows[p.section][p.row]; }
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  [t deselectRowAtIndexPath:p animated:YES];
  if (_rows[p.section][p.row] != _reset) return;
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Reset All Settings?" message:@"Every value on this screen returns to its default." preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
  __weak SettingsList *me = self;
  [a addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) { [me restoreDefaults]; }]];
  [self presentViewController:a animated:YES completion:nil];
}
@end
