#import "UIKitPrivate.h"

static BOOL Glass(void) { return SIMSystemVersion() >= 26; }

#define TYPE(n) UIActivityType const UIActivityType##n = @"com.apple.UIKit.activity." #n
TYPE(PostToFacebook); TYPE(PostToTwitter); TYPE(PostToWeibo); TYPE(Message); TYPE(Mail); TYPE(Print); TYPE(CopyToPasteboard); TYPE(AssignToContact);
TYPE(SaveToCameraRoll); TYPE(AddToReadingList); TYPE(PostToFlickr); TYPE(PostToVimeo); TYPE(AirDrop); TYPE(MarkupAsPDF); TYPE(SharePlay); TYPE(CollaborationInviteWithLink); TYPE(CollaborationCopyLink); TYPE(AddToHomeScreen);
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

/// Stands for another app in the row of apps. The simulator's Reminders takes what is shared, and nothing is saved anywhere.
@interface SIMOtherAppActivity : SIMActivity
@end
@implementation SIMOtherAppActivity
+ (UIActivityCategory)activityCategory { return UIActivityCategoryShare; }
- (UIActivityType)activityType { return @"com.apple.reminders.sharingextension"; }
- (NSString *)activityTitle { return @"Reminders"; }
- (UIImage *)activityImage { return [[UIImage systemImageNamed:@"checklist"] imageWithTintColor:UIColor.systemOrangeColor renderingMode:UIImageRenderingModeAlwaysOriginal]; }
- (BOOL)canPerformWithActivityItems:(NSArray *)items { return YES; }
@end

/// One app in the row of an iPad's share sheet: its icon and its name. Measured on 18.0 and 27.2.
@interface _SIMShareApp : UIControl
@end
@implementation _SIMShareApp
- (instancetype)initWithTitle:(NSString *)title image:(UIImage *)image at:(NSUInteger)n {
  const BOOL round = Glass();
  const CGFloat side = round ? 63 : 60, step = round ? 85.5 : 86;
  if ((self = [super initWithFrame:CGRectMake((round ? 15.75 : 2) + step * n, round ? 122.5 : 94, step, round ? 86 : 80)])) {
    self.accessibilityLabel = title;
    UIImageView *i = [[UIImageView alloc] initWithFrame:CGRectMake((step - side) / 2, 0, side, side)];
    i.layer.cornerRadius = round ? 15 : 13.5;
    i.clipsToBounds = !image.symbolImage;
    i.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    i.layer.shadowOpacity = 0.08;
    i.layer.shadowRadius = 5;
    i.layer.shadowOffset = CGSizeZero;
    i.tintColor = UIColor.secondaryLabelColor;
    if (image.symbolImage) image = [image imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:30 weight:UIImageSymbolWeightRegular]];
    i.image = image;
    i.contentMode = image.symbolImage ? UIViewContentModeCenter : UIViewContentModeScaleAspectFill;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(2, round ? 71 : 65, step - 4, 15)];
    l.text = title;
    l.font = [UIFont systemFontOfSize:round ? 12 : 11];
    l.textAlignment = NSTextAlignmentCenter;
    for (UIView *v in @[ i, l ]) [self addSubview:v];
  }
  return self;
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setHighlighted:(BOOL)h { [super setHighlighted:h]; self.alpha = h ? 0.4 : 1; }
@end

/// One action of an iPad's share sheet: a row on iOS 18, a round button with its name below on iOS 27. Measured on 18.0 and 27.2.
@interface _SIMShareAction : UIControl
@end
@implementation _SIMShareAction { UIView *_plate; }
+ (CGFloat)wide { return 85.5; }
- (instancetype)initWithActivity:(UIActivity *)a at:(NSUInteger)n {
  const BOOL round = Glass();
  if ((self = [super initWithFrame:round ? CGRectMake(15.75 + self.class.wide * (n % 4), 241.5 + 118 * (n / 4), self.class.wide, 104) : CGRectMake(16, 200 + 60.5 * n, 343, 50)])) {
    self.accessibilityLabel = a.activityTitle;
    CGFloat w = self.bounds.size.width;
    _plate = [[UIView alloc] initWithFrame:round ? CGRectMake((w - 65) / 2, 0, 65, 65) : self.bounds];
    _plate.userInteractionEnabled = NO;
    _plate.layer.cornerRadius = round ? 32.5 : 10;
    _plate.backgroundColor = round ? [UIColor.labelColor colorWithAlphaComponent:0.09] : UIColor.secondarySystemGroupedBackgroundColor;
    UIImage *picture = a.activityImage;
    if (picture.symbolImage) picture = [picture imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:round ? 26 : 21 weight:UIImageSymbolWeightRegular]];
    UIImageView *i = [[UIImageView alloc] initWithImage:[picture imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    i.contentMode = picture.symbolImage ? UIViewContentModeCenter : UIViewContentModeScaleAspectFit;
    i.tintColor = UIColor.labelColor;
    i.frame = round ? CGRectInset(_plate.frame, 14, 14) : CGRectMake(332.5 - 16 - 17, 8, 34, 34);
    UILabel *l = [[UILabel alloc] initWithFrame:round ? CGRectMake(1, 71, w - 2, 32) : CGRectMake(16, 0, 268, 50)];
    l.text = a.activityTitle;
    l.font = [UIFont systemFontOfSize:round ? 12 : 17];
    l.numberOfLines = round ? 2 : 1;
    l.textAlignment = round ? NSTextAlignmentCenter : NSTextAlignmentNatural;
    if (round) l.frame = CGRectMake(1, 71, w - 2, MIN(32, [l sizeThatFits:CGSizeMake(w - 2, 32)].height));
    for (UIView *v in @[ _plate, i, l ]) [self addSubview:v];
  }
  return self;
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setHighlighted:(BOOL)h { [super setHighlighted:h]; self.alpha = h ? 0.4 : 1; }
@end

@interface UIActivityViewController () <UITableViewDataSource, UITableViewDelegate>
@end
@implementation UIActivityViewController { NSArray *_items, *_own; NSArray<UIActivity *> *_shown; UITableView *_table; UIView *_head; UIScrollView *_page; BOOL _finished; }
- (instancetype)initWithActivityItems:(NSArray *)i applicationActivities:(NSArray *)a {
  if ((self = [super initWithNibName:nil bundle:nil])) {
    _items = [i copy]; _own = [a copy];
    // On an iPad it points at what the app names as its source. A narrow window has the sheet instead.
    self.modalPresentationStyle = SIMOnPad() ? UIModalPresentationPopover : UIModalPresentationPageSheet;
    // The arrow too. The light gray is measured on iOS 18.0; iOS 27 has the glass of other popovers.
    if (!Glass()) self.popoverPresentationController.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.systemGroupedBackgroundColor : [UIColor colorWithWhite:245 / 255.0 alpha:1]; }];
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
  NSArray *ours = SIMIsPad() ? @[ [SIMCopyActivity new], [SIMSaveActivity new], [SIMOtherAppActivity new] ] : @[ [SIMCopyActivity new], [SIMSaveActivity new] ];
  for (UIActivity *a in [ours arrayByAddingObjectsFromArray:_own ?: @[]])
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
  if (SIMIsPad()) { [self simFillPopover:title url:url image:image]; return; }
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
}
/// The sheet in an iPad's popover, without a button to close it: a row of apps, where the app's own activities for sharing are too, then the actions.
- (void)simFillPopover:(NSString *)title url:(NSURL *)url image:(UIImage *)image {
  const BOOL round = Glass(), text = !url && !image;
  self.view.backgroundColor = UIColor.clearColor;
  _page = [[UIScrollView alloc] initWithFrame:self.view.bounds];
  _page.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  _page.alwaysBounceVertical = NO;
  UIImageView *icon = [[UIImageView alloc] initWithImage:image ?: [[UIImage systemImageNamed:!url ? @"character.cursor.ibeam" : url.isFileURL ? @"doc.text" : @"safari"] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:round ? 28 : 18]]];
  icon.frame = round ? CGRectMake(26, 26.5, 65, 65) : CGRectMake(16, 16, 40, 40);
  icon.contentMode = image ? UIViewContentModeScaleAspectFill : UIViewContentModeCenter;
  icon.clipsToBounds = YES;
  icon.layer.cornerRadius = round ? 14 : 5;
  icon.tintColor = UIColor.secondaryLabelColor;
  icon.backgroundColor = image ? nil : text ? UIColor.secondarySystemGroupedBackgroundColor : UIColor.tertiarySystemFillColor;
  NSString *host = url.isFileURL ? nil : url.host;
  CGFloat x = round ? 106 : 64, mid = round ? 59 : 36, w = 375 - x - 16;
  UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(x, mid - 20, w, 40)], *more = [UILabel new];
  name.text = title ?: (url.isFileURL ? url.lastPathComponent : host ?: url.absoluteString) ?: (image ? @"Image" : @"");
  name.font = text ? [UIFont systemFontOfSize:round ? 15 : 13] : [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
  if (text) { name.numberOfLines = 2; if (round) name.textColor = UIColor.secondaryLabelColor; }
  else if (host) {
    name.frame = CGRectMake(x, round ? 39.5 : 17.5, w, 18);
    more.frame = CGRectMake(x, round ? 61 : 37.5, w, 16);
    more.text = host;
    more.font = [UIFont systemFontOfSize:13];
    more.textColor = UIColor.secondaryLabelColor;
  }
  UIView *line = [[UIView alloc] initWithFrame:round ? CGRectMake(26, 106.5, 323, 1) : CGRectMake(0, 72, 375, 0.5)];
  line.backgroundColor = round ? [UIColor.labelColor colorWithAlphaComponent:0.09] : UIColor.separatorColor;
  for (UIView *v in @[ icon, name, more, line ]) [_page addSubview:v];
  UIScrollView *apps = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 375, round ? 225 : 184)];
  apps.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  apps.showsHorizontalScrollIndicator = NO;
  [_page insertSubview:apps atIndex:0];
  CGFloat end = 0;
  NSUInteger app = 0, action = 0;
  for (NSUInteger n = 0; n < _shown.count; n++) {
    const BOOL shares = [_shown[n].class activityCategory] == UIActivityCategoryShare;
    UIControl *b = shares ? [[_SIMShareApp alloc] initWithTitle:_shown[n].activityTitle image:_shown[n].activityImage at:app++] : [[_SIMShareAction alloc] initWithActivity:_shown[n] at:action++];
    __weak UIActivityViewController *me = self;
    [b addAction:[UIAction actionWithHandler:^(UIAction *a) { [me simChoose:n]; }] forControlEvents:UIControlEventTouchUpInside];
    [shares ? apps : _page addSubview:b];
    if (!shares) end = CGRectGetMaxY(b.frame);
  }
  // Apple's lists the apps that were left out. Here there are none.
  _SIMShareApp *others = [[_SIMShareApp alloc] initWithTitle:@"More" image:[UIImage systemImageNamed:@"ellipsis"] at:app];
  others.userInteractionEnabled = NO;
  [apps addSubview:others];
  apps.contentSize = CGSizeMake(CGRectGetMaxX(others.frame) + 2, apps.bounds.size.height);
  if (round && action) {
    UIView *second = [[UIView alloc] initWithFrame:CGRectMake(26, 224.5, 323, 1)];
    second.backgroundColor = line.backgroundColor;
    [_page addSubview:second];
  }
  end = (end ?: CGRectGetMaxY(apps.frame)) + (round ? 13.5 : 16);
  _page.contentSize = CGSizeMake(375, end);
  [self.view addSubview:_page];
  if (self.preferredContentSize.height <= 0) self.preferredContentSize = CGSizeMake(375, round ? MIN(end, 640) : MAX(556, MIN(end, 640)));
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  if (_page) { _page.frame = UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets); return; }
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
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { [self simChoose:p.row]; }
- (void)simChoose:(NSUInteger)n {
  UIActivity *a = _shown[n];
  UIActivityType type = a.activityType;
  [a prepareWithActivityItems:[self simItemsFor:type ?: @""]];
  __weak UIActivityViewController *me = self;
  a.simFinished = ^(BOOL done) { [me simFinish:type completed:done]; };
  UIViewController *own = a.activityViewController;
  if (own) [self presentViewController:own animated:YES completion:nil]; else [a performActivity];
}
- (UIActivityViewControllerCompletionWithItemsHandler)simDone {
  void (^old)(UIActivityType, BOOL) = _completionHandler;
  return _completionWithItemsHandler ?: old ? ^(UIActivityType t, BOOL done, NSArray *r, NSError *x) { old(t, done); } : nil;
}
- (void)simFinish:(UIActivityType)type completed:(BOOL)done {
  if (_finished) return;
  _finished = YES;
  UIActivityViewControllerCompletionWithItemsHandler f = self.simDone;
  [self dismissViewControllerAnimated:YES completion:^{ if (f) f(type, done, nil, nil); }];
}
- (void)viewDidDisappear:(BOOL)a {
  [super viewDidDisappear:a];
  if (_finished || self.presentedViewController) return;
  _finished = YES;  // closed without a choice
  UIActivityViewControllerCompletionWithItemsHandler f = self.simDone;
  if (f) f(nil, NO, nil, nil);
}
@end
