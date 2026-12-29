#pragma once
// A short list of file types with their extensions, MIME types and parents.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface UTType : NSObject <NSCopying>
@property(readonly) NSString *identifier;
@property(nullable, readonly) NSString *preferredFilenameExtension, *preferredMIMEType;
+ (nullable instancetype)typeWithIdentifier:(NSString *)identifier;
+ (nullable instancetype)typeWithFilenameExtension:(NSString *)extension;
+ (nullable instancetype)typeWithMIMEType:(NSString *)type;
- (BOOL)conformsToType:(UTType *)type;
@end
FOUNDATION_EXPORT UTType *const UTTypeData, *const UTTypeImage, *const UTTypeJPEG, *const UTTypePNG, *const UTTypeGIF, *const UTTypeHEIC, *const UTTypeHEIF, *const UTTypeWebP, *const UTTypeTIFF, *const UTTypeLivePhoto,
    *const UTTypeMovie, *const UTTypeVideo, *const UTTypeMPEG4Movie, *const UTTypeQuickTimeMovie, *const UTTypeAudio, *const UTTypeMP3, *const UTTypeMPEG4Audio, *const UTTypeText, *const UTTypePlainText,
    *const UTTypeUTF8PlainText, *const UTTypeURL, *const UTTypeFileURL, *const UTTypeHTML, *const UTTypePDF, *const UTTypeZIP;
NS_ASSUME_NONNULL_END
