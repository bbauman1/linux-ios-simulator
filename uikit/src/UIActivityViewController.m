#import "UIKitPrivate.h"

#define TYPE(n) UIActivityType const UIActivityType##n = @"com.apple.UIKit.activity." #n
TYPE(PostToFacebook); TYPE(PostToTwitter); TYPE(PostToWeibo); TYPE(Message); TYPE(Mail); TYPE(Print); TYPE(CopyToPasteboard); TYPE(AssignToContact);
TYPE(SaveToCameraRoll); TYPE(AddToReadingList); TYPE(PostToFlickr); TYPE(PostToVimeo); TYPE(AirDrop); TYPE(MarkupAsPDF); TYPE(SharePlay);
UIActivityType const UIActivityTypePostToTencentWeibo = @"com.apple.UIKit.activity.TencentWeibo", UIActivityTypeOpenInIBooks = @"com.apple.UIKit.activity.OpenInIBooks";

@interface UIActivity ()
@property(nonatomic, copy) void (^simFinished)(BOOL);
@end
@implementation UIActivity
+ (UIActivityCategory)activityCategory { return UIActivityCategoryAction; }
- (UIActivityType)activityType { return nil; }
- (NSString *)activityTitle { return nil; }
- (UIImage *)activityImage { return nil; }
- (BOOL)canPerformWithActivityItems:(NSArray *)i { return NO; }
- (void)prepareWithActivityItems:(NSArray *)i {}
- (UIViewController *)activityViewController { return nil; }
- (void)performActivity { [self activityDidFinish:YES]; }
- (void)activityDidFinish:(BOOL)c { void (^f)(BOOL) = _simFinished; _simFinished = nil; if (f) f(c); }
@end

/// The two activities that work without other apps.
@interface SIMActivity : UIActivity
@property(nonatomic, copy) NSArray *items;
@end
@implementation SIMActivity
- (void)prepareWithActivityItems:(NSArray *)i { _items = i; }
@end
@interface SIMCopyActivity : SIMActivity
@end
@implementation SIMCopyActivity
- (UIActivityType)activityType { return UIActivityTypeCopyToPasteboard; }
- (NSString *)activityTitle { return @"Copy"; }
- (UIImage *)activityImage { return [UIImage systemImageNamed:@"doc.on.doc"]; }
- (BOOL)canPerformWithActivityItems:(NSArray *)items {
  for (id i in items) if ([i isKindOfClass:[NSString class]] || [i isKindOfClass:[NSURL class]] || [i isKindOfClass:[UIImage class]] || [i isKindOfClass:[NSAttributedString class]]) return YES;
  return NO;
}
- (void)performActivity {
  UIPasteboard *p = UIPasteboard.generalPasteboard;
  NSMutableArray *text = [NSMutableArray new];
  UIImage *image = nil;
  for (id i in self.items) {
    if ([i isKindOfClass:[UIImage class]]) image = i;
    else if ([i isKindOfClass:[NSURL class]]) [text addObject:[i absoluteString]];
    else if ([i isKindOfClass:[NSAttributedString class]]) [text addObject:[i string]];
    else if ([i isKindOfClass:[NSString class]]) [text addObject:i];
  }
  if (text.count) p.string = [text componentsJoinedByString:@"\n"]; else if (image) p.image = image;
  [self activityDidFinish:YES];
}
@end
@interface SIMSaveActivity : SIMActivity
@end
@implementation SIMSaveActivity
- (UIActivityType)activityType { return UIActivityTypeSaveToCameraRoll; }
- (NSString *)activityTitle { return @"Save Image"; }
- (UIImage *)activityImage { return [UIImage systemImageNamed:@"square.and.arrow.down"]; }
- (BOOL)canPerformWithActivityItems:(NSArray *)items { for (id i in items) if ([i isKindOfClass:[UIImage class]]) return YES; return NO; }
- (void)performActivity { for (id i in self.items) if ([i isKindOfClass:[UIImage class]]) UIImageWriteToSavedPhotosAlbum(i, nil, NULL, NULL); [self activityDidFinish:YES]; }
@end

@interface UIActivityViewController () <UITableViewDataSource, UITableViewDelegate>
@end
@implementation UIActivityViewController { NSArray *_items, *_own; NSArray<UIActivity *> *_shown; UITableView *_table; UIView *_head; BOOL _finished; }
- (instancetype)initWithActivityItems:(NSArray *)i applicationActivities:(NSArray *)a {
  if ((self = [super initWithNibName:nil bundle:nil])) {
    _items = [i copy]; _own = [a copy];
    // On an iPad it points at what the app names as its source. A narrow window has the sheet instead.
    self.modalPresentationStyle = SIMOnPad() ? UIModalPresentationPopover : UIModalPresentationPageSheet;
    self.popoverPresentationController.backgroundColor = UIColor.systemGroupedBackgroundColor;  // the arrow too
    (self.popoverPresentationController.adaptiveSheetPresentationController ?: self.sheetPresentationController).detents = @[ UISheetPresentationControllerDetent.mediumDetent, UISheetPresentationControllerDetent.largeDetent ];
  }
  return self;
}
- (NSArray *)simItemsFor:(UIActivityType)type {
  NSMutableArray *a = [NSMutableArray new];
  for (id i in _items) {
    id v = i;
    if ([i conformsToProtocol:@protocol(UIActivityItemSource)]) v = type ? [i activityViewController:self itemForActivityType:type] : [i activityViewControllerPlaceholderItem:self];
    if (v) [a addObject:v];
  }
  return a;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
  NSArray *items = [self simItemsFor:nil];
  NSMutableArray *shown = [NSMutableArray new];
  for (UIActivity *a in [@[ [SIMCopyActivity new], [SIMSaveActivity new] ] arrayByAddingObjectsFromArray:_own ?: @[]])
    if (!(a.activityType && [_excludedActivityTypes containsObject:a.activityType]) && [a canPerformWithActivityItems:items]) [shown addObject:a];
  _shown = shown;
  CGFloat w = self.view.bounds.size.width;
  NSString *title = nil; UIImage *image = nil; NSURL *url = nil;
  for (id i in items) {
    if ([i isKindOfClass:[UIImage class]]) image = image ?: i;
    else if ([i isKindOfClass:[NSURL class]]) url = url ?: i;
    else if ([i isKindOfClass:[NSString class]]) title = title ?: i;
    else if ([i isKindOfClass:[NSAttributedString class]]) title = title ?: [i string];
  }
  UIImageView *icon = [[UIImageView alloc] initWithImage:image ?: [UIImage systemImageNamed:url && !url.isFileURL ? @"safari" : @"doc.text"]];
  icon.frame = CGRectMake(16, 16, 44, 44);
  icon.contentMode = image ? UIViewContentModeScaleAspectFill : UIViewContentModeCenter;
  icon.clipsToBounds = YES;
  icon.layer.cornerRadius = 8;
  icon.backgroundColor = UIColor.tertiarySystemFillColor;
  UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(72, 16, w - 72 - 60, 44)];
  label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
  label.numberOfLines = 2;
  label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
  label.text = title ?: (url.isFileURL ? url.lastPathComponent : url.host ?: url.absoluteString) ?: (image ? @"Image" : @"");
  __weak UIActivityViewController *me = self;
  UIButton *close = [UIButton systemButtonWithPrimaryAction:[UIAction actionWithTitle:@"" image:[UIImage systemImageNamed:@"xmark"] identifier:nil handler:^(UIAction *a) { [me dismissViewControllerAnimated:YES completion:nil]; }]];
  close.accessibilityLabel = @"Close";
  close.frame = CGRectMake(w - 52, 16, 44, 44);
  close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
  _table = [[UITableView alloc] initWithFrame:CGRectMake(0, 72, w, self.view.bounds.size.height - 72) style:UITableViewStyleInsetGrouped];
  _table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  _table.dataSource = self;
  _table.delegate = self;
  _head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 72)];
  _head.autoresizingMask = UIViewAutoresizingFlexibleWidth;
  for (UIView *v in @[ icon, label, close ]) [_head addSubview:v];
  for (UIView *v in @[ _table, _head ]) [self.view addSubview:v];
  if (!SIMOnPad() || self.preferredContentSize.height > 0) return;
  // A popover is as high as its rows.
  [_table layoutIfNeeded];
  self.preferredContentSize = CGSizeMake(375, MIN(72 + _table.contentSize.height, 640));
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  if (!SIMIsPad()) return;
  // The arrow of a popover takes room at one side.
  UIEdgeInsets i = self.view.safeAreaInsets;
  CGSize z = self.view.bounds.size;
  _head.frame = CGRectMake(i.left, i.top, z.width - i.left - i.right, 72);
  _table.frame = CGRectMake(0, i.top + 72, z.width, z.height - i.top - 72);
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return _shown.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  UIActivity *a = _shown[p.row];
  c.textLabel.text = a.activityTitle;
  UIImageView *i = [[UIImageView alloc] initWithImage:[a.activityImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
  i.frame = CGRectMake(0, 0, 24, 24);
  i.contentMode = UIViewContentModeScaleAspectFit;
  i.tintColor = UIColor.labelColor;
  c.accessoryView = i;
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  UIActivity *a = _shown[p.row];
  UIActivityType type = a.activityType;
  [a prepareWithActivityItems:[self simItemsFor:type ?: @""]];
  __weak UIActivityViewController *me = self;
  a.simFinished = ^(BOOL done) { [me simFinish:type completed:done]; };
  UIViewController *own = a.activityViewController;
  if (own) [self presentViewController:own animated:YES completion:nil]; else [a performActivity];
}
- (void)simFinish:(UIActivityType)type completed:(BOOL)done {
  if (_finished) return;
  _finished = YES;
  UIActivityViewControllerCompletionWithItemsHandler f = _completionWithItemsHandler;
  [self dismissViewControllerAnimated:YES completion:^{ if (f) f(type, done, nil, nil); }];
}
- (void)viewDidDisappear:(BOOL)a {
  [super viewDidDisappear:a];
  if (_finished || self.presentedViewController) return;
  _finished = YES;  // closed without a choice
  if (_completionWithItemsHandler) _completionWithItemsHandler(nil, NO, nil, nil);
}
@end
