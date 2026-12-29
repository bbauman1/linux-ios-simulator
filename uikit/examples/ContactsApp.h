// test-apps/03-contacts-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface Contact : NSObject
@property(nonatomic, copy) NSString *first, *last, *city, *phone;
@property(nonatomic, readonly) NSString *name;
@end
@implementation Contact
- (NSString *)name { return [NSString stringWithFormat:@"%@ %@", _first, _last]; }
@end
static NSArray<Contact *> *Samples(void) {
  NSArray *raw = @[ @"Ada Abbott Austin", @"Omar Aziz Cairo", @"Bea Barnes Boston", @"Kofi Boateng Accra", @"Carla Costa Lisbon", @"Dev Desai Mumbai",
    @"Elena Duarte Porto", @"Finn Eriksen Oslo", @"Grace Fletcher Leeds", @"Hana Fujita Osaka", @"Ivan Georgiev Sofia", @"June Harper Denver",
    @"Karl Hoffmann Berlin", @"Lena Ivanova Varna", @"Mateo Jimenez Bogotá", @"Nora Kelly Dublin", @"Owen Lloyd Cardiff", @"Priya Menon Kochi",
    @"Quinn Nakamura Kyoto", @"Rosa Ortiz Quito" ];
  NSMutableArray *out = [NSMutableArray new];
  for (NSString *line in raw) {
    NSArray *w = [line componentsSeparatedByString:@" "];
    Contact *c = [Contact new];
    c.first = w[0]; c.last = w[1]; c.city = w[2]; c.phone = [NSString stringWithFormat:@"555-01%d", (int)out.count + 10];
    [out addObject:c];
  }
  return out;
}

@interface ContactDetail : UIViewController
@property(nonatomic, strong) Contact *contact;
@end
@implementation ContactDetail
static UILabel *Styled3(NSString *t, UIFontTextStyle s, UIColor *c, NSString *ident) {
  UILabel *l = [UILabel new];
  l.text = t; l.font = [UIFont preferredFontForTextStyle:s]; l.textColor = c; l.accessibilityIdentifier = ident;
  return l;
}
static UIView *Row(NSString *title, NSString *value) {
  NSString *k = title.lowercaseString;
  UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:@[
    Styled3(title, UIFontTextStyleBody, UIColor.secondaryLabelColor, [k stringByAppendingString:@"-title"]),
    Styled3(value, UIFontTextStyleBody, UIColor.labelColor, [k stringByAppendingString:@"-value"]) ]];
  s.distribution = UIStackViewDistributionEqualSpacing;
  return s;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = self.contact.name;
  self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
  UIView *view = self.view;
  view.backgroundColor = UIColor.systemBackgroundColor;
  NSString *initials = [NSString stringWithFormat:@"%@%@", [self.contact.first substringToIndex:1], [self.contact.last substringToIndex:1]];
  UILabel *avatar = Styled3(initials, UIFontTextStyleLargeTitle, UIColor.whiteColor, @"initials");
  avatar.textAlignment = NSTextAlignmentCenter;
  avatar.backgroundColor = UIColor.systemIndigoColor;
  avatar.layer.cornerRadius = 50;
  avatar.clipsToBounds = YES;
  UILabel *name = Styled3(self.contact.name, UIFontTextStyleTitle1, UIColor.labelColor, @"name");
  UIView *line = [UIView new];
  line.backgroundColor = UIColor.separatorColor;
  [line.heightAnchor constraintEqualToConstant:1].active = YES;
  UIStackView *rows = [[UIStackView alloc] initWithArrangedSubviews:@[ Row(@"Phone", self.contact.phone), line, Row(@"City", self.contact.city) ]];
  rows.axis = UILayoutConstraintAxisVertical;
  rows.spacing = 12;
  rows.layoutMarginsRelativeArrangement = YES;
  rows.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(12, 16, 12, 16);
  rows.backgroundColor = UIColor.secondarySystemBackgroundColor;
  rows.layer.cornerRadius = 12;
  for (UIView *v in @[ avatar, name, rows ]) { v.translatesAutoresizingMaskIntoConstraints = NO; [view addSubview:v]; }
  [NSLayoutConstraint activateConstraints:@[
    [avatar.topAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.topAnchor constant:24], [avatar.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
    [avatar.widthAnchor constraintEqualToConstant:100], [avatar.heightAnchor constraintEqualToAnchor:avatar.widthAnchor],
    [name.topAnchor constraintEqualToAnchor:avatar.bottomAnchor constant:16], [name.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
    [rows.topAnchor constraintEqualToAnchor:name.bottomAnchor constant:24], [rows.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
    [rows.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16] ]];
}
@end

@interface ContactList : UITableViewController <UISearchResultsUpdating>
@end
@implementation ContactList { NSMutableArray<Contact *> *_contacts; NSArray<NSArray<Contact *> *> *_sections; BOOL _showsCity; UISearchController *_search; }
- (void)viewDidLoad {
  [super viewDidLoad];
  _contacts = [Samples() mutableCopy];
  _showsCity = YES;
  self.title = @"Contacts";
  self.navigationController.navigationBar.prefersLargeTitles = YES;
  [self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:@"contact"];
  _search = [[UISearchController alloc] initWithSearchResultsController:nil];
  _search.searchResultsUpdater = self;
  _search.obscuresBackgroundDuringPresentation = NO;
  self.navigationItem.searchController = _search;
  self.navigationItem.hidesSearchBarWhenScrolling = NO;
  UIBarButtonItem *b = [[UIBarButtonItem alloc] initWithTitle:@"Hide Cities" style:UIBarButtonItemStylePlain target:self action:@selector(toggleCities:)];
  b.accessibilityIdentifier = @"toggleCities";
  self.navigationItem.rightBarButtonItem = b;
  [self group];
}
- (void)updateSearchResultsForSearchController:(UISearchController *)s { [self group]; [self.tableView reloadData]; }
- (void)group {
  NSMutableDictionary<NSString *, NSMutableArray *> *d = [NSMutableDictionary new];
  NSString *want = _search.searchBar.text;
  for (Contact *c in _contacts) if (!want.length || [c.name rangeOfString:want options:NSCaseInsensitiveSearch].length) { NSString *k = [c.last substringToIndex:1]; if (!d[k]) d[k] = [NSMutableArray new]; [d[k] addObject:c]; }
  NSMutableArray *s = [NSMutableArray new];
  for (NSString *k in [d.allKeys sortedArrayUsingSelector:@selector(compare:)]) [s addObject:d[k]];
  _sections = s;
}
- (void)toggleCities:(UIBarButtonItem *)sender {
  _showsCity = !_showsCity;
  sender.title = _showsCity ? @"Hide Cities" : @"Show Cities";
  [self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return (NSInteger)_sections.count; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_sections[s].count; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return [_sections[s][0].last substringToIndex:1]; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:@"contact" forIndexPath:p];
  Contact *c = _sections[p.section][p.row];
  UIListContentConfiguration *k = [cell defaultContentConfiguration];
  k.text = c.name;
  k.secondaryText = _showsCity ? c.city : nil;
  cell.contentConfiguration = k;
  cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
  cell.accessibilityIdentifier = [@"contact-" stringByAppendingString:c.last.lowercaseString];
  return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  ContactDetail *d = [ContactDetail new];
  d.contact = _sections[p.section][p.row];
  [self.navigationController pushViewController:d animated:YES];
}
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)e forRowAtIndexPath:(NSIndexPath *)p {
  if (e != UITableViewCellEditingStyleDelete) return;
  BOOL last = _sections[p.section].count == 1;
  [_contacts removeObject:_sections[p.section][p.row]];
  [self group];
  if (last) [t deleteSections:[NSIndexSet indexSetWithIndex:p.section] withRowAnimation:UITableViewRowAnimationAutomatic];
  else [t deleteRowsAtIndexPaths:@[ p ] withRowAnimation:UITableViewRowAnimationAutomatic];
}
@end
