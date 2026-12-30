#pragma once
#include <CoreFoundation/CoreFoundation.h>
CF_EXPORT const CFStringRef kUTTypeImage, kUTTypeJPEG, kUTTypePNG, kUTTypeGIF, kUTTypeMovie, kUTTypeVideo, kUTTypeMPEG4, kUTTypeAudio, kUTTypeText, kUTTypePlainText, kUTTypeURL, kUTTypeFileURL, kUTTypeData;
CF_EXPORT const CFStringRef kUTTypeTIFF, kUTTypePDF, kUTTypeRTF, kUTTypeHTML, kUTTypeUTF8PlainText, kUTTypeQuickTimeMovie, kUTTypeMP3, kUTTypeMPEG4Audio, kUTTypeZipArchive, kUTTypeLivePhoto;
CF_EXPORT const CFStringRef kUTTagClassFilenameExtension, kUTTagClassMIMEType;
/// For an extension or MIME type that isn't known, a dynamic type: one that starts with "dyn.", conforms to nothing but data and is the same each time.
CF_EXPORT CFStringRef _Nullable UTTypeCreatePreferredIdentifierForTag(CFStringRef tagClass, CFStringRef tag, CFStringRef _Nullable conformingTo) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef _Nullable UTTypeCopyPreferredTagWithClass(CFStringRef type, CFStringRef tagClass) CF_RETURNS_RETAINED;
CF_EXPORT Boolean UTTypeConformsTo(CFStringRef type, CFStringRef conformsTo);
CF_EXPORT Boolean UTTypeEqual(CFStringRef a, CFStringRef b);
CF_EXPORT Boolean UTTypeIsDynamic(CFStringRef type);
CF_EXPORT Boolean UTTypeIsDeclared(CFStringRef type);
