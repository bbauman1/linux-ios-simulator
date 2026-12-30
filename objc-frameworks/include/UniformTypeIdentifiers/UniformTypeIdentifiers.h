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
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeData __attribute__((swift_name("UTType.data")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeImage __attribute__((swift_name("UTType.image")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeJPEG __attribute__((swift_name("UTType.jpeg")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypePNG __attribute__((swift_name("UTType.png")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeRTF __attribute__((swift_name("UTType.rtf")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeFlatRTFD __attribute__((swift_name("UTType.flatRTFD")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeGIF __attribute__((swift_name("UTType.gif")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeHEIC __attribute__((swift_name("UTType.heic")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeHEIF __attribute__((swift_name("UTType.heif")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeWebP __attribute__((swift_name("UTType.webP")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeTIFF __attribute__((swift_name("UTType.tiff")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeLivePhoto __attribute__((swift_name("UTType.livePhoto")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeMovie __attribute__((swift_name("UTType.movie")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeVideo __attribute__((swift_name("UTType.video")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeMPEG4Movie __attribute__((swift_name("UTType.mpeg4Movie")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeQuickTimeMovie __attribute__((swift_name("UTType.quickTimeMovie")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeAudio __attribute__((swift_name("UTType.audio")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeMP3 __attribute__((swift_name("UTType.mp3")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeMPEG4Audio __attribute__((swift_name("UTType.mpeg4Audio")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeText __attribute__((swift_name("UTType.text")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypePlainText __attribute__((swift_name("UTType.plainText")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeUTF8PlainText __attribute__((swift_name("UTType.utf8PlainText")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeURL __attribute__((swift_name("UTType.url")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeFileURL __attribute__((swift_name("UTType.fileURL")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeHTML __attribute__((swift_name("UTType.html")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypePDF __attribute__((swift_name("UTType.pdf")));
FOUNDATION_EXPORT UTType *SIM_UT_CONST UTTypeZIP __attribute__((swift_name("UTType.zip")));
NS_ASSUME_NONNULL_END
