#pragma once
// A short list of file types with their extensions, MIME types and parents.
#import <Foundation/Foundation.h>
#ifndef SIM_UT_CONST
#define SIM_UT_CONST const
#endif
NS_ASSUME_NONNULL_BEGIN
@interface UTType : NSObject <NSCopying>
@property(readonly) NSString *identifier;
@property(nullable, readonly) NSString *preferredFilenameExtension, *preferredMIMEType;
+ (nullable instancetype)typeWithIdentifier:(NSString *)identifier;
+ (nullable instancetype)typeWithFilenameExtension:(NSString *)extension;
+ (nullable instancetype)typeWithMIMEType:(NSString *)type;
- (BOOL)conformsToType:(UTType *)type;
@end
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeData, *SIM_UT_CONST UTTypeImage, *SIM_UT_CONST UTTypeJPEG, *SIM_UT_CONST UTTypePNG, *SIM_UT_CONST UTTypeGIF, *SIM_UT_CONST UTTypeHEIC, *SIM_UT_CONST UTTypeHEIF, *SIM_UT_CONST UTTypeWebP, *SIM_UT_CONST UTTypeTIFF, *SIM_UT_CONST UTTypeLivePhoto,
    *SIM_UT_CONST UTTypeMovie, *SIM_UT_CONST UTTypeVideo, *SIM_UT_CONST UTTypeMPEG4Movie, *SIM_UT_CONST UTTypeQuickTimeMovie, *SIM_UT_CONST UTTypeAudio, *SIM_UT_CONST UTTypeMP3, *SIM_UT_CONST UTTypeMPEG4Audio, *SIM_UT_CONST UTTypeText, *SIM_UT_CONST UTTypePlainText,
    *SIM_UT_CONST UTTypeUTF8PlainText, *SIM_UT_CONST UTTypeURL, *SIM_UT_CONST UTTypeFileURL, *SIM_UT_CONST UTTypeHTML, *SIM_UT_CONST UTTypePDF, *SIM_UT_CONST UTTypeZIP;
NS_ASSUME_NONNULL_END
