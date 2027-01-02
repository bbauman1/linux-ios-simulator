#import "UIKitPrivate.h"

#define KEY(n) UIImagePickerControllerInfoKey const UIImagePickerController##n = @"UIImagePickerController" #n
KEY(MediaType); KEY(OriginalImage); KEY(EditedImage); KEY(CropRect); KEY(MediaURL); KEY(MediaMetadata); KEY(ImageURL); KEY(ReferenceURL); KEY(LivePhoto); KEY(PHAsset);

@interface SIMPhotoCell : UICollectionViewCell
@property(nonatomic, readonly) UIImageView *picture;
@end
@implementation SIMPhotoCell
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _picture = [[UIImageView alloc] initWithFrame:self.contentView.bounds];
    _picture.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    [self.contentView addSubview:_picture];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitImage | UIAccessibilityTraitButton;
  }
  return self;
}
@end

extern NSString *SIMPhotosFolder(void);
@interface SIMPhotosPage : UICollectionViewController
@property(nonatomic, copy) void (^picked)(NSString *path);  // nil when cancelled
@end
@implementation SIMPhotosPage { NSArray<NSString *> *_files; }
- (instancetype)init {
  UICollectionViewFlowLayout *l = [UICollectionViewFlowLayout new];
  l.minimumLineSpacing = l.minimumInteritemSpacing = 2;
  return self = [super initWithCollectionViewLayout:l];
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Photos";
  __weak SIMPhotosPage *me = self;
  self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel primaryAction:[UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *a) { if (me.picked) me.picked(nil); }]];
  NSString *dir = SIMPhotosFolder();
  NSMutableArray *f = [NSMutableArray new];
  for (NSString *n in [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:NULL] sortedArrayUsingSelector:@selector(compare:)])
    if ([@[ @"png", @"jpg", @"jpeg", @"gif", @"webp", @"heic", @"avif" ] containsObject:n.pathExtension.lowercaseString]) [f addObject:[dir stringByAppendingPathComponent:n]];
  _files = f;
  CGFloat side = floor((self.view.bounds.size.width - 4) / 3);
  ((UICollectionViewFlowLayout *)self.collectionViewLayout).itemSize = CGSizeMake(side, side);
  self.collectionView.backgroundColor = UIColor.systemBackgroundColor;
  [self.collectionView registerClass:[SIMPhotoCell class] forCellWithReuseIdentifier:@"photo"];
  if (_files.count) return;
  UILabel *none = [UILabel new];
  none.text = @"No Photos";
  none.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
  none.textColor = UIColor.secondaryLabelColor;
  none.textAlignment = NSTextAlignmentCenter;
  self.collectionView.backgroundView = none;
}
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return _files.count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  SIMPhotoCell *c = [v dequeueReusableCellWithReuseIdentifier:@"photo" forIndexPath:p];
  c.picture.image = [UIImage imageWithContentsOfFile:_files[p.item]];
  c.accessibilityLabel = [@"Photo, " stringByAppendingString:[_files[p.item] lastPathComponent]];  // as in PHPickerViewController
  return c;
}
- (void)collectionView:(UICollectionView *)v didSelectItemAtIndexPath:(NSIndexPath *)p { if (_picked) _picked(_files[p.item]); }
@end

@implementation UIImagePickerController
@dynamic delegate;
+ (BOOL)isSourceTypeAvailable:(UIImagePickerControllerSourceType)s { return s != UIImagePickerControllerSourceTypeCamera; }
+ (NSArray *)availableMediaTypesForSourceType:(UIImagePickerControllerSourceType)s { return [self isSourceTypeAvailable:s] ? @[ @"public.image" ] : nil; }
+ (BOOL)isCameraDeviceAvailable:(UIImagePickerControllerCameraDevice)d { return NO; }
+ (BOOL)isFlashAvailableForCameraDevice:(UIImagePickerControllerCameraDevice)d { return NO; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) { _mediaTypes = @[ @"public.image" ]; _videoMaximumDuration = 600; _showsCameraControls = YES; _cameraViewTransform = CGAffineTransformIdentity; _videoQuality = UIImagePickerControllerQualityTypeMedium; }
  return self;
}
- (void)setSourceType:(UIImagePickerControllerSourceType)s {
  if (![UIImagePickerController isSourceTypeAvailable:s]) [NSException raise:NSInvalidArgumentException format:@"Source type %ld not available", (long)s];
  _sourceType = s;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  if (self.viewControllers.count) return;
  SIMPhotosPage *page = [SIMPhotosPage new];
  __weak UIImagePickerController *me = self;
  page.picked = ^(NSString *path) { [me simPicked:path]; };
  self.viewControllers = @[ page ];
}
- (void)simPicked:(NSString *)path {
  id<UIImagePickerControllerDelegate> d = self.delegate;
  UIImage *i = path ? [UIImage imageWithContentsOfFile:path] : nil;
  if (i && [d respondsToSelector:@selector(imagePickerController:didFinishPickingMediaWithInfo:)]) {
    NSMutableDictionary *info = [@{UIImagePickerControllerMediaType : @"public.image", UIImagePickerControllerOriginalImage : i, UIImagePickerControllerImageURL : [NSURL fileURLWithPath:path]} mutableCopy];
    if (_allowsEditing) { info[UIImagePickerControllerEditedImage] = i; info[UIImagePickerControllerCropRect] = [NSValue valueWithCGRect:CGRectMake(0, 0, i.size.width * i.scale, i.size.height * i.scale)]; }
    [d imagePickerController:self didFinishPickingMediaWithInfo:info];
  } else if (!i && [d respondsToSelector:@selector(imagePickerControllerDidCancel:)]) [d imagePickerControllerDidCancel:self];
  else [self dismissViewControllerAnimated:YES completion:nil];
}
- (BOOL)startVideoCapture { return NO; }
- (void)stopVideoCapture {}
- (void)takePicture {}
@end

@implementation UIVideoEditorController
@dynamic delegate;
+ (BOOL)canEditVideoAtPath:(NSString *)path { return NO; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) { _videoMaximumDuration = 600; _videoQuality = UIImagePickerControllerQualityTypeLow; _videoPath = @""; self.modalPresentationStyle = UIModalPresentationFullScreen; }
  return self;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  if (self.viewControllers.count) return;
  UIViewController *page = [UIViewController new];
  page.view.backgroundColor = UIColor.blackColor;
  page.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(simCancel)];
  page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemSave target:self action:@selector(simSave)];
  self.viewControllers = @[ page ];
}
- (void)simCancel {
  id<UIVideoEditorControllerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(videoEditorControllerDidCancel:)]) [d videoEditorControllerDidCancel:self];
  else [self dismissViewControllerAnimated:YES completion:nil];
}
- (void)simSave {
  id<UIVideoEditorControllerDelegate> d = self.delegate;
  NSString *copy = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"trim.%@.%@", NSUUID.UUID.UUIDString, _videoPath.pathExtension]];
  NSError *e = nil;
  if ([NSFileManager.defaultManager copyItemAtPath:_videoPath toPath:copy error:&e]) {
    if ([d respondsToSelector:@selector(videoEditorController:didSaveEditedVideoToPath:)]) [d videoEditorController:self didSaveEditedVideoToPath:copy];
  } else if ([d respondsToSelector:@selector(videoEditorController:didFailWithError:)]) [d videoEditorController:self didFailWithError:e];
}
@end
