#import "UIKitPrivate.h"

#define KEY(n) UIImagePickerControllerInfoKey const UIImagePickerController##n = @"UIImagePickerController" #n;
KEY(MediaType) KEY(OriginalImage) KEY(EditedImage) KEY(CropRect) KEY(MediaURL) KEY(ReferenceURL) KEY(MediaMetadata) KEY(LivePhoto) KEY(PHAsset) KEY(ImageURL)
#undef KEY

@interface SIMEmptyPicker : UIViewController
@property(nonatomic, copy) NSString *message;
@property(nonatomic, copy) void (^cancelled)(void);
@end
@implementation SIMEmptyPicker
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
  UILabel *l = [[UILabel alloc] initWithFrame:self.view.bounds];
  l.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  l.text = _message;
  l.textAlignment = NSTextAlignmentCenter;
  l.textColor = UIColor.secondaryLabelColor;
  [self.view addSubview:l];
}
- (void)cancel { if (_cancelled) _cancelled(); }
@end

@implementation UIImagePickerController
@dynamic delegate;
+ (BOOL)isSourceTypeAvailable:(UIImagePickerControllerSourceType)t { return t != UIImagePickerControllerSourceTypeCamera; }
+ (BOOL)isCameraDeviceAvailable:(UIImagePickerControllerCameraDevice)d { return NO; }
+ (BOOL)isFlashAvailableForCameraDevice:(UIImagePickerControllerCameraDevice)d { return NO; }
+ (NSArray *)availableMediaTypesForSourceType:(UIImagePickerControllerSourceType)t { return [self isSourceTypeAvailable:t] ? @[ @"public.image", @"public.movie" ] : nil; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) {
    _mediaTypes = @[ @"public.image" ];
    _showsCameraControls = YES;
    _videoMaximumDuration = 600;
    _videoQuality = UIImagePickerControllerQualityTypeMedium;
    _cameraViewTransform = CGAffineTransformIdentity;
    SIMEmptyPicker *p = [SIMEmptyPicker new];
    p.title = @"Photos"; p.message = @"No Photos";
    __weak UIImagePickerController *me = self;
    p.cancelled = ^{
      UIImagePickerController *c = me;
      if ([c.delegate respondsToSelector:@selector(imagePickerControllerDidCancel:)]) [c.delegate imagePickerControllerDidCancel:c];  // which has to dismiss it
      else [c dismissViewControllerAnimated:YES completion:nil];
    };
    self.viewControllers = @[ p ];
  }
  return self;
}
- (void)setSourceType:(UIImagePickerControllerSourceType)t {
  if (![UIImagePickerController isSourceTypeAvailable:t]) [NSException raise:NSInvalidArgumentException format:@"Source type %d not available", (int)t];
  _sourceType = t;
}
- (void)takePicture {}
- (BOOL)startVideoCapture { return NO; }
- (void)stopVideoCapture {}
@end

@implementation UIDocumentPickerViewController
- (instancetype)initWithDocumentTypes:(NSArray *)t inMode:(UIDocumentPickerMode)m { if ((self = [super initWithNibName:nil bundle:nil])) _documentPickerMode = m; return self; }
- (instancetype)initWithURL:(NSURL *)u inMode:(UIDocumentPickerMode)m { return [self initWithDocumentTypes:@[] inMode:m]; }
- (instancetype)initWithURLs:(NSArray *)u inMode:(UIDocumentPickerMode)m { return [self initWithDocumentTypes:@[] inMode:m]; }
- (instancetype)initForExportingURLs:(NSArray *)u asCopy:(BOOL)c { return [self initWithDocumentTypes:@[] inMode:c ? UIDocumentPickerModeExportToService : UIDocumentPickerModeMoveToService]; }
- (instancetype)initForExportingURLs:(NSArray *)u { return [self initForExportingURLs:u asCopy:NO]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  SIMEmptyPicker *p = [SIMEmptyPicker new];
  p.title = @"Files"; p.message = @"No Files";
  __weak UIDocumentPickerViewController *me = self;
  p.cancelled = ^{
    UIDocumentPickerViewController *c = me;
    [c dismissViewControllerAnimated:YES completion:nil];
    if ([c.delegate respondsToSelector:@selector(documentPickerWasCancelled:)]) [c.delegate documentPickerWasCancelled:c];
  };
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:p];
  [self addChildViewController:n];
  n.view.frame = self.view.bounds;
  n.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:n.view];
  [n didMoveToParentViewController:self];
}
@end

@implementation UIDocumentInteractionController
+ (UIDocumentInteractionController *)interactionControllerWithURL:(NSURL *)u { UIDocumentInteractionController *c = [self new]; c.URL = u; return c; }
- (void)setURL:(NSURL *)u { _URL = [u copy]; _name = u.lastPathComponent; }
- (NSArray *)icons { return @[]; }
- (BOOL)presentPreviewAnimated:(BOOL)a { return NO; }
- (BOOL)presentOptionsMenuFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a { return NO; }
- (BOOL)presentOptionsMenuFromBarButtonItem:(UIBarButtonItem *)i animated:(BOOL)a { return NO; }
- (BOOL)presentOpenInMenuFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a { return NO; }
- (BOOL)presentOpenInMenuFromBarButtonItem:(UIBarButtonItem *)i animated:(BOOL)a { return NO; }
- (void)dismissPreviewAnimated:(BOOL)a {}
- (void)dismissMenuAnimated:(BOOL)a {}
@end
