// test-apps/05-tasks-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface TaskItem : NSObject
@property(nonatomic) NSInteger ident;
@property(nonatomic, copy) NSString *title, *notes, *priority;
@property(nonatomic) BOOL done;
@end
@implementation TaskItem
- (NSDictionary *)json { return @{@"id" : @(_ident), @"title" : _title, @"notes" : _notes, @"priority" : _priority, @"isDone" : @(_done)}; }
+ (instancetype)from:(NSDictionary *)d {
  TaskItem *t = [self new];
  t.ident = [d[@"id"] integerValue]; t.title = d[@"title"]; t.notes = d[@"notes"]; t.priority = d[@"priority"]; t.done = [d[@"isDone"] boolValue];
  return t;
}
// A value: a changed task is another item to the data source.
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[TaskItem class]] && [[o json] isEqual:self.json]; }
- (NSUInteger)hash { return (NSUInteger)_ident; }
@end
@interface TaskStore : NSObject
@property(nonatomic) NSMutableArray<TaskItem *> *tasks;
@end
@implementation TaskStore { NSString *_file; }
- (instancetype)initWithFile:(NSString *)f {
  if ((self = [super init])) {
    _file = f; _tasks = [NSMutableArray new];
    NSData *d = [NSData dataWithContentsOfFile:f];
    if (d) for (NSDictionary *t in [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]) [_tasks addObject:[TaskItem from:t]];
  }
  return self;
}
- (void)save {
  [[NSJSONSerialization dataWithJSONObject:[_tasks valueForKey:@"json"] options:0 error:NULL] writeToFile:_file atomically:YES];
  [NSNotificationCenter.defaultCenter postNotificationName:@"TaskStoreDidChange" object:self];
}
- (void)change:(NSInteger)ident remove:(BOOL)gone {
  for (NSUInteger i = 0; i < _tasks.count; i++) if (_tasks[i].ident == ident) {
    if (gone) [_tasks removeObjectAtIndex:i];
    else { TaskItem *t = [TaskItem from:_tasks[i].json]; t.done = !t.done; _tasks[i] = t; }
    break;
  }
  [self save];
}
@end

@interface TaskEditor : UIViewController
@property(nonatomic, copy) void (^saved)(NSString *title, NSString *notes, NSString *priority);
@end
@implementation TaskEditor { UITextField *_titleField, *_notesField; UISegmentedControl *_priority; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"New Task";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UIBarButtonItem *cancel = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
  UIBarButtonItem *save = [[UIBarButtonItem alloc] initWithTitle:@"Save" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
  save.enabled = NO;
  cancel.accessibilityIdentifier = @"cancel"; save.accessibilityIdentifier = @"save";
  self.navigationItem.leftBarButtonItem = cancel; self.navigationItem.rightBarButtonItem = save;
  _titleField = [UITextField new]; _notesField = [UITextField new];
  _titleField.placeholder = @"Title"; _titleField.accessibilityIdentifier = @"title";
  _notesField.placeholder = @"Notes"; _notesField.accessibilityIdentifier = @"notes";
  for (UITextField *f in @[ _titleField, _notesField ]) { f.borderStyle = UITextBorderStyleRoundedRect; f.autocorrectionType = UITextAutocorrectionTypeNo; }
  [_titleField addTarget:self action:@selector(titleChanged) forControlEvents:UIControlEventEditingChanged];
  _priority = [[UISegmentedControl alloc] initWithItems:@[ @"Low", @"Normal", @"High" ]];
  _priority.selectedSegmentIndex = 1;
  UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:@[ _titleField, _notesField, _priority ]];
  s.axis = UILayoutConstraintAxisVertical;
  s.spacing = 16;
  s.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:s];
  [NSLayoutConstraint activateConstraints:@[
    [s.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
    [s.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
    [s.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
  ]];
}
- (NSString *)trimmed { return [_titleField.text ?: @"" stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet]; }
- (void)titleChanged { self.navigationItem.rightBarButtonItem.enabled = self.trimmed.length > 0; }
- (void)cancel { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)save { _saved(self.trimmed, _notesField.text ?: @"", [_priority titleForSegmentAtIndex:_priority.selectedSegmentIndex]); }
@end

@interface TaskList : UIViewController <UICollectionViewDelegate>
- (instancetype)initWithStore:(TaskStore *)store;
@property(nonatomic, readonly) UICollectionView *collectionView;
@end
@implementation TaskList { TaskStore *_store; UISegmentedControl *_filter; UICollectionViewDiffableDataSource<NSNumber *, TaskItem *> *_source; }
- (instancetype)initWithStore:(TaskStore *)s { if ((self = [super initWithNibName:nil bundle:nil])) _store = s; return self; }
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  self.title = @"Tasks";
  self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
  self.navigationController.navigationBar.prefersLargeTitles = YES;
  UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)];
  add.accessibilityIdentifier = @"add";
  self.navigationItem.rightBarButtonItem = add;
  _filter = [[UISegmentedControl alloc] initWithItems:@[ @"All", @"Active", @"Done" ]];
  _filter.selectedSegmentIndex = 0;
  _filter.accessibilityIdentifier = @"filter";
  [_filter addTarget:self action:@selector(refresh) forControlEvents:UIControlEventValueChanged];

  __weak TaskList *me = self;
  UICollectionLayoutListConfiguration *c = [[UICollectionLayoutListConfiguration alloc] initWithAppearance:UICollectionLayoutListAppearancePlain];
  c.trailingSwipeActionsConfigurationProvider = ^UISwipeActionsConfiguration *(NSIndexPath *p) {
    TaskList *l = me;
    TaskItem *t = [l->_source itemIdentifierForIndexPath:p];
    if (!t) return nil;
    return [UISwipeActionsConfiguration configurationWithActions:@[ [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"Delete"
        handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) { [l->_store change:t.ident remove:YES]; done(YES); }] ]];
  };
  _collectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:[UICollectionViewCompositionalLayout layoutWithListConfiguration:c]];
  _collectionView.delegate = self;
  UICollectionViewCellRegistration *r = [UICollectionViewCellRegistration registrationWithCellClass:[UICollectionViewListCell class]
      configurationHandler:^(UICollectionViewListCell *cell, NSIndexPath *p, TaskItem *t) {
    UIListContentConfiguration *k = cell.defaultContentConfiguration;
    k.attributedText = [[NSAttributedString alloc] initWithString:t.title attributes:t.done ? @{NSStrikethroughStyleAttributeName : @(NSUnderlineStyleSingle), NSForegroundColorAttributeName : UIColor.secondaryLabelColor} : @{}];
    k.secondaryText = t.notes.length ? t.notes : nil;
    k.image = [UIImage systemImageNamed:t.done ? @"checkmark.circle.fill" : @"circle"];
    cell.contentConfiguration = k;
    UICellAccessoryLabel *high = [[UICellAccessoryLabel alloc] initWithText:@"High"];
    high.tintColor = UIColor.systemRedColor;
    cell.accessories = [t.priority isEqual:@"High"] ? @[ high ] : @[];
    cell.accessibilityIdentifier = [NSString stringWithFormat:@"task-%d", (int)t.ident];
  }];
  _source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:_collectionView cellProvider:^(UICollectionView *v, NSIndexPath *p, TaskItem *t) {
    return [v dequeueConfiguredReusableCellWithRegistration:r forIndexPath:p item:t];
  }];
  for (UIView *v in @[ _filter, _collectionView ]) { v.translatesAutoresizingMaskIntoConstraints = NO; [self.view addSubview:v]; }
  UIView *v = self.view;
  [NSLayoutConstraint activateConstraints:@[
    [_filter.topAnchor constraintEqualToAnchor:v.safeAreaLayoutGuide.topAnchor constant:8],
    [_filter.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
    [_filter.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
    [_collectionView.topAnchor constraintEqualToAnchor:_filter.bottomAnchor constant:8],
    [_collectionView.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
    [_collectionView.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
    [_collectionView.bottomAnchor constraintEqualToAnchor:v.bottomAnchor],
  ]];
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:@"TaskStoreDidChange" object:_store];
  [self refresh];
}
- (void)refresh {
  NSMutableArray *shown = [NSMutableArray new];
  for (TaskItem *t in _store.tasks) if (_filter.selectedSegmentIndex == 0 || t.done == (_filter.selectedSegmentIndex == 2)) [shown addObject:t];
  NSDiffableDataSourceSnapshot *s = [NSDiffableDataSourceSnapshot new];
  [s appendSectionsWithIdentifiers:@[ @0 ]];
  [s appendItemsWithIdentifiers:shown];
  [_source applySnapshot:s animatingDifferences:self.view.window != nil];
  UILabel *e = [UILabel new];
  e.text = @"No tasks";
  e.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
  e.textColor = UIColor.secondaryLabelColor;
  e.textAlignment = NSTextAlignmentCenter;
  e.accessibilityIdentifier = @"empty";
  _collectionView.backgroundView = shown.count ? nil : e;
}
- (void)add {
  TaskEditor *e = [TaskEditor new];
  __weak TaskList *me = self;
  e.saved = ^(NSString *title, NSString *notes, NSString *priority) {
    TaskList *l = me;
    NSInteger top = 0;
    for (TaskItem *t in l->_store.tasks) top = MAX(top, t.ident);
    [l->_store.tasks addObject:[TaskItem from:@{@"id" : @(top + 1), @"title" : title, @"notes" : notes, @"priority" : priority}]];
    [l->_store save];
    [l dismissViewControllerAnimated:YES completion:nil];
  };
  [self presentViewController:[[UINavigationController alloc] initWithRootViewController:e] animated:YES completion:nil];
}
- (void)collectionView:(UICollectionView *)c didSelectItemAtIndexPath:(NSIndexPath *)p {
  [c deselectItemAtIndexPath:p animated:YES];
  TaskItem *t = [_source itemIdentifierForIndexPath:p];
  if (t) [_store change:t.ident remove:NO];
}
@end
