#pragma once
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIImagePickerControllerSourceType) { UIImagePickerControllerSourceTypePhotoLibrary, UIImagePickerControllerSourceTypeCamera, UIImagePickerControllerSourceTypeSavedPhotosAlbum };
typedef NS_ENUM(NSInteger, UIImagePickerControllerCameraDevice) { UIImagePickerControllerCameraDeviceRear, UIImagePickerControllerCameraDeviceFront };
typedef NS_ENUM(NSInteger, UIImagePickerControllerCameraCaptureMode) { UIImagePickerControllerCameraCaptureModePhoto, UIImagePickerControllerCameraCaptureModeVideo };
typedef NS_ENUM(NSInteger, UIImagePickerControllerCameraFlashMode) { UIImagePickerControllerCameraFlashModeOff = -1, UIImagePickerControllerCameraFlashModeAuto, UIImagePickerControllerCameraFlashModeOn };
typedef NS_ENUM(NSInteger, UIImagePickerControllerQualityType) {
  UIImagePickerControllerQualityTypeHigh, UIImagePickerControllerQualityTypeMedium, UIImagePickerControllerQualityTypeLow,
  UIImagePickerControllerQualityType640x480, UIImagePickerControllerQualityTypeIFrame1280x720, UIImagePickerControllerQualityTypeIFrame960x540,
};
typedef NS_ENUM(NSInteger, UIImagePickerControllerImageURLExportPreset) { UIImagePickerControllerImageURLExportPresetCompatible, UIImagePickerControllerImageURLExportPresetCurrent };
typedef NSString *UIImagePickerControllerInfoKey NS_TYPED_ENUM;
UIKIT_EXTERN UIImagePickerControllerInfoKey const UIImagePickerControllerMediaType, UIImagePickerControllerOriginalImage, UIImagePickerControllerEditedImage,
    UIImagePickerControllerCropRect, UIImagePickerControllerMediaURL, UIImagePickerControllerMediaMetadata, UIImagePickerControllerImageURL,
    UIImagePickerControllerReferenceURL, UIImagePickerControllerLivePhoto, UIImagePickerControllerPHAsset;
@class UIImagePickerController;
@protocol UIImagePickerControllerDelegate <NSObject>
@optional
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
@end
/// Shows the pictures in the app's own Photos folder, where UIImageWriteToSavedPhotosAlbum puts them. There is no camera.
@interface UIImagePickerController : UINavigationController
+ (BOOL)isSourceTypeAvailable:(UIImagePickerControllerSourceType)sourceType;
+ (nullable NSArray<NSString *> *)availableMediaTypesForSourceType:(UIImagePickerControllerSourceType)sourceType;
+ (BOOL)isCameraDeviceAvailable:(UIImagePickerControllerCameraDevice)cameraDevice;
+ (BOOL)isFlashAvailableForCameraDevice:(UIImagePickerControllerCameraDevice)cameraDevice;
@property(nullable, nonatomic, weak) id<UINavigationControllerDelegate, UIImagePickerControllerDelegate> delegate;
@property(nonatomic) UIImagePickerControllerSourceType sourceType;
@property(nonatomic, copy) NSArray<NSString *> *mediaTypes;
@property(nonatomic) BOOL allowsEditing, showsCameraControls;
@property(nonatomic) NSTimeInterval videoMaximumDuration;
@property(nonatomic) UIImagePickerControllerQualityType videoQuality;
/// Kept, without effect: pictures and films are handed over as they are.
@property(nonatomic) UIImagePickerControllerImageURLExportPreset imageExportPreset;
@property(nonatomic, copy) NSString *videoExportPreset;
@property(nonatomic) UIImagePickerControllerCameraDevice cameraDevice;
@property(nonatomic) UIImagePickerControllerCameraCaptureMode cameraCaptureMode;
@property(nonatomic) UIImagePickerControllerCameraFlashMode cameraFlashMode;
@property(nullable, nonatomic, strong) UIView *cameraOverlayView;
@property(nonatomic) CGAffineTransform cameraViewTransform;
- (void)takePicture;
- (BOOL)startVideoCapture;
- (void)stopVideoCapture;
@end

@class UIVideoEditorController;
@protocol UIVideoEditorControllerDelegate <NSObject>
@optional
- (void)videoEditorController:(UIVideoEditorController *)editor didSaveEditedVideoToPath:(NSString *)editedVideoPath;
- (void)videoEditorController:(UIVideoEditorController *)editor didFailWithError:(NSError *)error;
- (void)videoEditorControllerDidCancel:(UIVideoEditorController *)editor;
@end
/// A black page with Cancel and Save. It can't be made shorter here, so `canEditVideoAtPath:` says no, and Save gives a copy.
@interface UIVideoEditorController : UINavigationController
+ (BOOL)canEditVideoAtPath:(NSString *)videoPath;
@property(nullable, nonatomic, assign) id<UINavigationControllerDelegate, UIVideoEditorControllerDelegate> delegate;
@property(nonatomic, copy) NSString *videoPath;
@property(nonatomic) NSTimeInterval videoMaximumDuration;
@property(nonatomic) UIImagePickerControllerQualityType videoQuality;
@end
NS_ASSUME_NONNULL_END
