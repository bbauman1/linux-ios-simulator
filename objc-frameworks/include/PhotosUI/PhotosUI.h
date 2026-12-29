#pragma once
#import <Photos/Photos.h>
@class UIViewController;
@interface PHPhotoLibrary (PhotosUISupport)
/// Does nothing: access is never limited.
- (void)presentLimitedLibraryPickerFromViewController:(UIViewController *_Nonnull)controller;
@end
