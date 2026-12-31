#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "UIKitPrivate.h"
@implementation UIShape
- (id)copyWithZone:(NSZone *)z { return self; }
+ (UIShape *)rectShape { return [UIShape new]; }
+ (UIShape *)capsuleShape { return [UIShape new]; }
+ (UIShape *)circleShape { return [UIShape new]; }
+ (instancetype)rectShapeWithCornerRadius:(CGFloat)r { return [self new]; }
+ (instancetype)rectShapeWithCornerRadius:(CGFloat)r cornerCurve:(NSString *)c maskedCorners:(UIRectCorner)m { return [self new]; }
+ (instancetype)shapeWithBezierPath:(UIBezierPath *)p { return [self new]; }
- (UIShape *)shapeByApplyingInsets:(UIEdgeInsets)i { return self; }
- (UIShape *)shapeByApplyingInset:(CGFloat)i { return self; }
@end
@implementation UIHoverAutomaticEffect
@end
@implementation UIHoverHighlightEffect
@end
@implementation UIHoverLiftEffect
@end
@implementation UIHoverStyle
- (instancetype)init { if ((self = [super init])) { _effect = [UIHoverAutomaticEffect new]; _enabled = YES; } return self; }
+ (instancetype)styleWithEffect:(id<UIHoverEffect>)e shape:(UIShape *)s { UIHoverStyle *h = [self new]; h.effect = e; h.shape = s; return h; }
+ (instancetype)styleWithShape:(UIShape *)s { UIHoverStyle *h = [self new]; h.shape = s; return h; }
+ (instancetype)automaticStyle { return [self new]; }
- (id)copyWithZone:(NSZone *)z { UIHoverStyle *h = [[self class] styleWithEffect:_effect shape:_shape]; h.enabled = _enabled; return h; }
@end
@implementation UIView (UIHoverStyle)
static char kHover;
- (UIHoverStyle *)hoverStyle { return objc_getAssociatedObject(self, &kHover); }
- (void)setHoverStyle:(UIHoverStyle *)s { objc_setAssociatedObject(self, &kHover, s, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end

@implementation UIScribbleInteraction { __weak UIView *_view; }
- (instancetype)initWithDelegate:(id<UIScribbleInteractionDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
- (BOOL)isHandlingWriting { return NO; }
+ (BOOL)isPencilInputExpected { return NO; }
@end
@implementation UICanvasFeedbackGenerator
- (void)alignmentOccurredAtLocation:(CGPoint)p {}
- (void)pathCompletedAtLocation:(CGPoint)p {}
@end
UIGuidedAccessRestrictionState UIGuidedAccessRestrictionStateForIdentifier(NSString *i) { return UIGuidedAccessRestrictionStateAllow; }
@implementation UISceneActivationConditions
- (instancetype)init { if ((self = [super init])) { _canActivateForTargetContentIdentifierPredicate = [NSPredicate predicateWithValue:YES]; _prefersToActivateForTargetContentIdentifierPredicate = [NSPredicate predicateWithValue:NO]; } return self; }
@end
@implementation UIScene (UISceneActivationConditions)
static char kConditions;
- (UISceneActivationConditions *)activationConditions {
  UISceneActivationConditions *c = objc_getAssociatedObject(self, &kConditions);
  if (!c) self.activationConditions = c = [UISceneActivationConditions new];
  return c;
}
- (void)setActivationConditions:(UISceneActivationConditions *)c { objc_setAssociatedObject(self, &kConditions, c, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation UIBackgroundExtensionView
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) _automaticallyPlacesContentView = YES; return self; }
- (void)setContentView:(UIView *)v { if (v == _contentView) return; if (_contentView.superview == self) [_contentView removeFromSuperview]; _contentView = v; if (v) [self addSubview:v]; [self setNeedsLayout]; }
- (void)layoutSubviews { [super layoutSubviews]; if (_automaticallyPlacesContentView) _contentView.frame = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets); }
@end

@implementation UIScrollEdgeElementContainerInteraction { __weak UIView *_view; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end
@implementation UIBandSelectionInteraction { __weak UIView *_view; void (^_handler)(UIBandSelectionInteraction *); }
- (instancetype)initWithSelectionHandler:(void (^)(UIBandSelectionInteraction *))h { if ((self = [super init])) { _handler = [h copy]; _enabled = YES; } return self; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
- (UIBandSelectionInteractionState)state { return UIBandSelectionInteractionStatePossible; }
- (CGRect)selectionRect { return CGRectNull; }
- (UIKeyModifierFlags)initialModifierFlags { return 0; }
@end

@interface UIDocumentBrowserViewController () <UITableViewDataSource, UITableViewDelegate>
@end
@implementation UIDocumentBrowserViewController { UITableViewController *_list; NSArray<NSURL *> *_files; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { if ((self = [super initWithNibName:n bundle:b])) { _allowsDocumentCreation = YES; _additionalLeadingNavigationBarButtonItems = _additionalTrailingNavigationBarButtonItems = @[]; } return self; }
- (instancetype)initForOpeningContentTypes:(NSArray *)t { return [self initWithNibName:nil bundle:nil]; }
- (NSURL *)folder { return [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject; }
- (void)viewDidLoad {
  [super viewDidLoad];
  _list = [[UITableViewController alloc] initWithStyle:UITableViewStylePlain];
  _list.title = @"Browse";
  _list.tableView.dataSource = self;
  _list.tableView.delegate = self;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:_list];
  [self addChildViewController:n];
  n.view.frame = self.view.bounds;
  n.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:n.view];
  [n didMoveToParentViewController:self];
  [self simBar];
}
- (void)viewWillAppear:(BOOL)a { [super viewWillAppear:a]; [self simRead]; }
- (void)simRead {
  NSArray *all = [NSFileManager.defaultManager contentsOfDirectoryAtURL:self.folder includingPropertiesForKeys:nil options:NSDirectoryEnumerationSkipsHiddenFiles error:NULL];
  _files = [all sortedArrayUsingComparator:^(NSURL *a, NSURL *b) { return [a.lastPathComponent localizedCaseInsensitiveCompare:b.lastPathComponent]; }];
  if (_list.viewIfLoaded) [_list.tableView reloadData];
}
- (void)simBar {
  UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(simCreate)];
  add.accessibilityLabel = @"Create Document";
  _list.navigationItem.leftBarButtonItems = _additionalLeadingNavigationBarButtonItems;
  _list.navigationItem.rightBarButtonItems = [_allowsDocumentCreation ? @[ add ] : @[] arrayByAddingObjectsFromArray:_additionalTrailingNavigationBarButtonItems];
}
- (void)setAllowsDocumentCreation:(BOOL)a { _allowsDocumentCreation = a; [self simBar]; }
- (void)setAdditionalLeadingNavigationBarButtonItems:(NSArray *)a { _additionalLeadingNavigationBarButtonItems = [a copy]; [self simBar]; }
- (void)setAdditionalTrailingNavigationBarButtonItems:(NSArray *)a { _additionalTrailingNavigationBarButtonItems = [a copy]; [self simBar]; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_files.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"file"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"file"];
  NSString *n = _files[(NSUInteger)p.row].lastPathComponent;
  c.textLabel.text = _shouldShowFileExtensions ? n : n.stringByDeletingPathExtension;
  c.imageView.image = [UIImage systemImageNamed:@"doc"];
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  [t deselectRowAtIndexPath:p animated:YES];
  if ([_delegate respondsToSelector:@selector(documentBrowser:didPickDocumentsAtURLs:)]) [_delegate documentBrowser:self didPickDocumentsAtURLs:@[ _files[(NSUInteger)p.row] ]];
}
- (void)simCreate {
  if (![_delegate respondsToSelector:@selector(documentBrowser:didRequestDocumentCreationWithHandler:)]) return;
  [_delegate documentBrowser:self didRequestDocumentCreationWithHandler:^(NSURL *u, UIDocumentBrowserImportMode m) { if (u && m != UIDocumentBrowserImportModeNone) [self simImport:u move:m == UIDocumentBrowserImportModeMove done:nil]; }];
}
- (void)simImport:(NSURL *)u move:(BOOL)move done:(void (^)(NSURL *, NSError *))done {
  NSFileManager *m = NSFileManager.defaultManager;
  NSURL *folder = self.folder, *to = [folder URLByAppendingPathComponent:u.lastPathComponent];
  NSString *base = u.lastPathComponent.stringByDeletingPathExtension, *ext = u.pathExtension;
  for (int i = 2; [m fileExistsAtPath:to.path]; i++) { NSString *n = [NSString stringWithFormat:@"%@ %d", base, i]; to = [folder URLByAppendingPathComponent:ext.length ? [n stringByAppendingPathExtension:ext] : n]; }
  NSError *e = nil;
  [m createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:NULL];
  BOOL ok = move ? [m moveItemAtURL:u toURL:to error:&e] : [m copyItemAtURL:u toURL:to error:&e];
  [self simRead];
  if (ok && [_delegate respondsToSelector:@selector(documentBrowser:didImportDocumentAtURL:toDestinationURL:)]) [_delegate documentBrowser:self didImportDocumentAtURL:u toDestinationURL:to];
  if (!ok && [_delegate respondsToSelector:@selector(documentBrowser:failedToImportDocumentAtURL:error:)]) [_delegate documentBrowser:self failedToImportDocumentAtURL:u error:e];
  if (done) done(ok ? to : nil, e);
}
- (void)renameDocumentAtURL:(NSURL *)u proposedName:(NSString *)name completionHandler:(void (^)(NSURL *, NSError *))done {
  NSString *ext = u.pathExtension, *file = !ext.length || [name.pathExtension caseInsensitiveCompare:ext] == NSOrderedSame ? name : [name stringByAppendingPathExtension:ext];
  NSURL *to = [u.URLByDeletingLastPathComponent URLByAppendingPathComponent:file];
  NSError *e = nil;
  BOOL ok = [to.path isEqual:u.path] || [NSFileManager.defaultManager moveItemAtURL:u toURL:to error:&e];
  [self simRead];
  if (done) dispatch_async(dispatch_get_main_queue(), ^{ done(ok ? to : nil, e); });
}
- (void)revealDocumentAtURL:(NSURL *)u importIfNeeded:(BOOL)import completion:(void (^)(NSURL *, NSError *))done {
  if (import && ![u.path.stringByStandardizingPath hasPrefix:self.folder.path.stringByStandardizingPath]) { [self simImport:u move:NO done:done]; return; }
  [self simRead];
  if (done) done(u, nil);
}
@end
