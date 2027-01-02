// The stand-in for the Files app inside an app. It shows one folder and what is in it, as SwiftUI's file importer does:
// what SIM_FILES names, or the app's own Documents.
#import "UIKitPrivate.h"
#import <dlfcn.h>

/// Whether a file with this ending, or a folder that counts as one file, is of one of the types. UniformTypeIdentifiers knows; without it every file fits.
static BOOL Fits(NSString *ending, BOOL isFolder, NSArray<NSString *> *types) {
  static bool (*conforms)(const char *, bool, const char *);
  static dispatch_once_t once;
  dispatch_once(&once, ^{ conforms = dlsym(RTLD_DEFAULT, "tapsim_file_conforms"); });
  if (!conforms) return !isFolder;
  for (NSString *t in types) if (conforms(ending.UTF8String, isFolder, t.UTF8String)) return YES;
  return NO;
}
/// A name in the folder that nothing has yet: "Song.mp3", then "Song 2.mp3"
static NSURL *FreeURL(NSURL *folder, NSString *name) {
  NSURL *u = [folder URLByAppendingPathComponent:name];
  NSString *base = name.stringByDeletingPathExtension, *ending = name.pathExtension;
  for (int i = 2; [NSFileManager.defaultManager fileExistsAtPath:u.path]; i++) {
    NSString *next = [NSString stringWithFormat:@"%@ %d", base, i];
    u = [folder URLByAppendingPathComponent:ending.length ? [next stringByAppendingPathExtension:ending] : next];
  }
  return u;
}

@interface SIMFileEntry : NSObject
@property(nonatomic, copy) NSURL *URL;
@property(nonatomic) BOOL isFolder, fits;
@property(nonatomic, copy) NSString *detail, *symbol;
@end
@implementation SIMFileEntry
@end

/// Symbols have different widths. The names start in one line all the same.
@interface SIMFileCell : UITableViewCell
@end
@implementation SIMFileCell
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat width = self.contentView.bounds.size.width;
  self.imageView.center = CGPointMake(32, self.contentView.bounds.size.height / 2);
  for (UILabel *l in @[ self.textLabel, self.detailTextLabel ]) { CGRect f = l.frame; f.origin.x = 60; f.size.width = MAX(MIN(f.size.width, width - 68), 0); l.frame = f; }
}
@end

@interface UIDocumentPickerViewController ()
- (void)_simFinish:(NSArray<NSURL *> *)picked;
@property(nonatomic, copy) NSArray<NSString *> *_simTypes;
@property(nonatomic, copy) NSArray<NSURL *> *_simExported;
@end

@interface SIMFileFolderController : UITableViewController
@property(nonatomic, copy) NSURL *folder;
@property(nonatomic, weak) UIDocumentPickerViewController *picker;
@end
@implementation SIMFileFolderController {
  NSArray<SIMFileEntry *> *_entries;
  NSMutableArray<NSURL *> *_chosen;
}
- (BOOL)picksFolders { return _picker._simExported || [_picker._simTypes containsObject:@"public.folder"] || [_picker._simTypes containsObject:@"public.directory"]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  _chosen = [NSMutableArray new];
  self.tableView.rowHeight = 60;
  if (self.navigationController.viewControllers.firstObject == self)
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
  if (_picker._simExported || _picker.allowsMultipleSelection || self.picksFolders) {
    NSString *title = !_picker._simExported ? @"Open" : _picker.documentPickerMode == UIDocumentPickerModeMoveToService ? @"Move" : @"Save";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:title style:UIBarButtonItemStyleDone target:self action:@selector(done)];
    self.navigationItem.rightBarButtonItem.enabled = self.picksFolders;
  }
  [self read];
}
- (void)read {
  NSFileManager *files = NSFileManager.defaultManager;
  NSMutableArray *all = [NSMutableArray new];
  NSArray *names = [[files contentsOfDirectoryAtPath:_folder.path error:NULL] sortedArrayUsingComparator:^(NSString *a, NSString *b) { return [a compare:b options:NSCaseInsensitiveSearch | NSNumericSearch]; }];
  for (NSString *name in names) {
    if ([name hasPrefix:@"."]) continue;
    SIMFileEntry *e = [SIMFileEntry new];
    e.URL = [_folder URLByAppendingPathComponent:name];
    NSDictionary *about = [files attributesOfItemAtPath:e.URL.path.stringByResolvingSymlinksInPath error:NULL];
    NSString *ending = name.pathExtension;
    BOOL isFolder = [about[NSFileType] isEqual:NSFileTypeDirectory];
    e.fits = !_picker._simExported && Fits(ending, isFolder, _picker._simTypes);
    e.isFolder = isFolder && !e.fits;
    if (e.isFolder) e.symbol = @"folder.fill";
    else {
      e.symbol = Fits(ending, NO, @[ @"public.image" ]) ? @"photo" : Fits(ending, NO, @[ @"public.movie" ]) ? @"film" : Fits(ending, NO, @[ @"public.audio" ]) ? @"music.note" : @"doc";
      NSString *size = [NSByteCountFormatter stringFromByteCount:[about[NSFileSize] longLongValue] countStyle:NSByteCountFormatterCountStyleFile];
      NSDate *date = about[NSFileModificationDate];
      e.detail = date ? [NSString stringWithFormat:@"%@ - %@", [NSDateFormatter localizedStringFromDate:date dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterNoStyle], size] : size;
    }
    [all addObject:e];
  }
  _entries = all;
  if (!all.count) {
    UILabel *l = [UILabel new];
    l.text = @"Folder is Empty"; l.textAlignment = NSTextAlignmentCenter; l.textColor = UIColor.secondaryLabelColor;
    self.tableView.backgroundView = l;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
  }
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return _entries.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"file"] ?: [[SIMFileCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"file"];
  SIMFileEntry *e = _entries[p.row];
  BOOL enabled = e.isFolder || e.fits;
  c.textLabel.text = e.URL.lastPathComponent;
  c.textLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
  c.textLabel.textColor = enabled ? UIColor.labelColor : UIColor.tertiaryLabelColor;
  c.detailTextLabel.text = e.detail;
  c.detailTextLabel.textColor = enabled ? UIColor.secondaryLabelColor : UIColor.tertiaryLabelColor;
  c.imageView.image = [UIImage systemImageNamed:e.symbol];
  c.imageView.tintColor = e.isFolder ? nil : UIColor.secondaryLabelColor;
  c.accessoryType = e.isFolder ? UITableViewCellAccessoryDisclosureIndicator : [_chosen containsObject:e.URL] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
  c.separatorInset = UIEdgeInsetsMake(0, 60, 0, 0);
  c.selectionStyle = enabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  SIMFileEntry *e = _entries[p.row];
  [t deselectRowAtIndexPath:p animated:YES];
  if (e.isFolder) {
    SIMFileFolderController *next = [[SIMFileFolderController alloc] initWithStyle:UITableViewStylePlain];
    next.folder = e.URL; next.picker = _picker; next.title = e.URL.lastPathComponent;
    [self.navigationController pushViewController:next animated:YES];
  } else if (e.fits && !_picker.allowsMultipleSelection) [_picker _simFinish:@[ e.URL ]];
  else if (e.fits) {
    if ([_chosen containsObject:e.URL]) [_chosen removeObject:e.URL]; else [_chosen addObject:e.URL];
    self.navigationItem.rightBarButtonItem.enabled = _chosen.count || self.picksFolders;
    [t reloadRowsAtIndexPaths:@[ p ] withRowAnimation:UITableViewRowAnimationNone];
  }
}
- (void)cancel { [_picker _simFinish:nil]; }
- (void)done { [_picker _simFinish:_chosen.count ? _chosen : @[ _folder ]]; }
@end

@implementation UIDocumentPickerViewController
- (instancetype)initWithDocumentTypes:(NSArray *)t inMode:(UIDocumentPickerMode)m {
  if ((self = [super initWithNibName:nil bundle:nil])) { _documentPickerMode = m; __simTypes = [t copy] ?: @[]; }
  return self;
}
- (instancetype)initForOpeningContentTypes:(NSArray *)t asCopy:(BOOL)c {
  NSMutableArray *names = [NSMutableArray new];
  for (id one in t) [names addObject:[one isKindOfClass:NSString.class] ? one : [one valueForKey:@"identifier"]];
  return [self initWithDocumentTypes:names inMode:c ? UIDocumentPickerModeImport : UIDocumentPickerModeOpen];
}
- (instancetype)initForOpeningContentTypes:(NSArray *)t { return [self initForOpeningContentTypes:t asCopy:NO]; }
- (instancetype)initWithURL:(NSURL *)u inMode:(UIDocumentPickerMode)m { return [self initWithURLs:@[ u ] inMode:m]; }
- (instancetype)initWithURLs:(NSArray *)u inMode:(UIDocumentPickerMode)m {
  if ((self = [self initWithDocumentTypes:@[] inMode:m])) __simExported = [u copy];
  return self;
}
- (instancetype)initForExportingURLs:(NSArray *)u asCopy:(BOOL)c { return [self initWithURLs:u inMode:c ? UIDocumentPickerModeExportToService : UIDocumentPickerModeMoveToService]; }
- (instancetype)initForExportingURLs:(NSArray *)u { return [self initForExportingURLs:u asCopy:NO]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  SIMFileFolderController *first = [[SIMFileFolderController alloc] initWithStyle:UITableViewStylePlain];
  NSString *files = getenv("SIM_FILES") ? @(getenv("SIM_FILES")) : nil;
  BOOL isPad = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad;
  first.folder = files.length ? [NSURL fileURLWithPath:files isDirectory:YES] : [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
  first.title = isPad ? @"On My iPad" : @"On My iPhone";
  BOOL isFolder = NO;
  if (_directoryURL && [NSFileManager.defaultManager fileExistsAtPath:_directoryURL.path isDirectory:&isFolder] && isFolder) { first.folder = _directoryURL; first.title = _directoryURL.lastPathComponent; }
  first.picker = self;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:first];
  [self addChildViewController:n];
  n.view.frame = self.view.bounds;
  n.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:n.view];
  [n didMoveToParentViewController:self];
}
/// What the app gets: the files themselves, copies in its own folder for temporary files, or where its files went.
- (NSArray<NSURL *> *)results:(NSArray<NSURL *> *)picked {
  NSFileManager *files = NSFileManager.defaultManager;
  NSMutableArray *all = [NSMutableArray new];
  if (__simExported) {
    for (NSURL *u in __simExported) {
      NSURL *to = FreeURL(picked.firstObject, u.lastPathComponent);
      NSError *error = nil;
      BOOL ok = _documentPickerMode == UIDocumentPickerModeMoveToService ? [files moveItemAtURL:u toURL:to error:&error] : [files copyItemAtURL:u toURL:to error:&error];
      if (ok) [all addObject:to]; else NSLog(@"UIDocumentPickerViewController: %@", error.localizedDescription);
    }
    return all;
  }
  if (_documentPickerMode != UIDocumentPickerModeImport) return picked;
  NSURL *inbox = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@-Inbox", NSBundle.mainBundle.bundleIdentifier ?: @"App"]];
  [files createDirectoryAtURL:inbox withIntermediateDirectories:YES attributes:nil error:NULL];
  for (NSURL *u in picked) {
    NSURL *to = FreeURL(inbox, u.lastPathComponent);
    if ([files copyItemAtURL:u toURL:to error:NULL]) [all addObject:to];
  }
  return all;
}
- (void)_simFinish:(NSArray<NSURL *> *)picked {
  NSArray *all = picked ? [self results:picked] : nil;
  void (^tell)(void) = ^{
    id<UIDocumentPickerDelegate> d = self.delegate;
    if (!all.count) { if ([d respondsToSelector:@selector(documentPickerWasCancelled:)]) [d documentPickerWasCancelled:self]; }
    else if ([d respondsToSelector:@selector(documentPicker:didPickDocumentsAtURLs:)]) [d documentPicker:self didPickDocumentsAtURLs:all];
    else if ([d respondsToSelector:@selector(documentPicker:didPickDocumentAtURL:)]) for (NSURL *u in all) [d documentPicker:self didPickDocumentAtURL:u];
  };
  if (self.presentingViewController) [self.presentingViewController dismissViewControllerAnimated:YES completion:tell]; else tell();
}
@end
