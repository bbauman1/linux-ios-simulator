#import <UIKit/UIKit.h>
#import "UIKitPrivate.h"
@implementation UIFontPickerViewControllerConfiguration
- (id)copyWithZone:(NSZone *)z {
  UIFontPickerViewControllerConfiguration *c = [[self class] new];
  c.includeFaces = _includeFaces; c.displayUsingSystemFont = _displayUsingSystemFont; c.filteredTraits = _filteredTraits;
  return c;
}
@end
@interface _UIFontList : UITableViewController <UISearchResultsUpdating>
@property(nonatomic, copy) NSArray<UIFont *> *fonts;
@property(nonatomic) BOOL plain, faces;
@property(nonatomic, copy) NSString *chosen;
@property(nonatomic, copy) void (^picked)(UIFont *_Nullable font);
@end
@implementation _UIFontList { NSArray<UIFont *> *_shown; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Choose Font";
  __weak _UIFontList *me = self;
  self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
  UISearchController *s = [[UISearchController alloc] initWithSearchResultsController:nil];
  s.searchResultsUpdater = me;
  s.obscuresBackgroundDuringPresentation = NO;
  self.navigationItem.searchController = s;
  self.navigationItem.hidesSearchBarWhenScrolling = NO;
}
- (void)cancel { _picked(nil); }
- (NSString *)nameOf:(UIFont *)f { return _faces ? f.fontName : f.familyName; }
- (void)updateSearchResultsForSearchController:(UISearchController *)s {
  NSString *q = s.searchBar.text;
  _shown = q.length ? [_fonts filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(UIFont *f, NSDictionary *b) { return [[self nameOf:f] rangeOfString:q options:NSCaseInsensitiveSearch].location != NSNotFound; }]] : _fonts;
  [self.tableView reloadData];
}
- (NSArray<UIFont *> *)rows { return _shown ?: _fonts; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)self.rows.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"font"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"font"];
  UIFont *f = self.rows[(NSUInteger)p.row];
  c.textLabel.text = [self nameOf:f];
  c.textLabel.font = _plain ? [UIFont systemFontOfSize:17] : f;
  c.accessoryType = [c.textLabel.text isEqualToString:_chosen] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { _chosen = [self nameOf:self.rows[(NSUInteger)p.row]]; [t reloadData]; _picked(self.rows[(NSUInteger)p.row]); }
@end
@implementation UIFontPickerViewController { _UIFontList *_list; }
- (instancetype)initWithConfiguration:(UIFontPickerViewControllerConfiguration *)c { if ((self = [super initWithNibName:nil bundle:nil])) _configuration = [c copy]; return self; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { if ((self = [super initWithNibName:n bundle:b])) _configuration = [UIFontPickerViewControllerConfiguration new]; return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  NSMutableArray *fonts = [NSMutableArray new];
  for (NSString *family in [UIFont.familyNames sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)]) {
    NSArray<NSString *> *names = [UIFont fontNamesForFamilyName:family];
    NSMutableArray<UIFont *> *of = [NSMutableArray new];
    for (NSString *n in names) {
      UIFont *f = [UIFont fontWithName:n size:17];
      UIFontDescriptorSymbolicTraits want = _configuration.filteredTraits;
      if (f && (f.fontDescriptor.symbolicTraits & want) == want) [of addObject:f];
    }
    if (_configuration.includeFaces) [fonts addObjectsFromArray:of];
    else if (of.count) {
      NSUInteger i = [of indexOfObjectPassingTest:^BOOL(UIFont *f, NSUInteger x, BOOL *stop) { return [f.fontName hasSuffix:@"-Regular"] || ![f.fontName containsString:@"-"]; }];
      [fonts addObject:of[i == NSNotFound ? 0 : i]];
    }
  }
  _list = [_UIFontList new];
  _list.fonts = fonts;
  _list.plain = _configuration.displayUsingSystemFont;
  _list.faces = _configuration.includeFaces;
  [self simChoose];
  __weak UIFontPickerViewController *me = self;
  _list.picked = ^(UIFont *f) { [me simPicked:f]; };
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:_list];
  [self addChildViewController:n];
  n.view.frame = self.view.bounds;
  n.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:n.view];
  [n didMoveToParentViewController:self];
}
- (void)simChoose {
  UIFont *f = _selectedFontDescriptor ? [UIFont fontWithDescriptor:_selectedFontDescriptor size:17] : nil;
  _list.chosen = _list.faces ? f.fontName : f.familyName;
  if (_list.viewIfLoaded) [_list.tableView reloadData];
}
- (void)setSelectedFontDescriptor:(UIFontDescriptor *)d { _selectedFontDescriptor = d; [self simChoose]; }
- (void)simPicked:(UIFont *)f {
  id<UIFontPickerViewControllerDelegate> d = _delegate;
  if (f) {
    _selectedFontDescriptor = f.fontDescriptor;
    if ([d respondsToSelector:@selector(fontPickerViewControllerDidPickFont:)]) [d fontPickerViewControllerDidPickFont:self];
  } else if ([d respondsToSelector:@selector(fontPickerViewControllerDidCancel:)]) [d fontPickerViewControllerDidCancel:self];
  if (self.presentingViewController) [self dismissViewControllerAnimated:YES completion:nil];
}
@end
