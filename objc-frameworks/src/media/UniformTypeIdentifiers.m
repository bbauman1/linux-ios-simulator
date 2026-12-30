#define SIM_UT_CONST  // the header calls the types constant; they are filled in before any app code runs
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <MobileCoreServices/MobileCoreServices.h>
// Name, identifier, extension, MIME type, and the types it belongs to.
#define TYPES(T) \
  T(UTTypeData, @"public.data", nil, nil, nil) \
  T(UTTypeImage, @"public.image", nil, nil, @"public.data") \
  T(UTTypeJPEG, @"public.jpeg", @"jpeg", @"image/jpeg", @"public.image") \
  T(UTTypeRTF, @"public.rtf", @"rtf", @"text/rtf", @"public.text") \
  T(UTTypeFlatRTFD, @"com.apple.flat-rtfd", nil, nil, @"public.data") \
  T(UTTypePNG, @"public.png", @"png", @"image/png", @"public.image") \
  T(UTTypeGIF, @"com.compuserve.gif", @"gif", @"image/gif", @"public.image") \
  T(UTTypeHEIF, @"public.heif", @"heif", @"image/heif", @"public.image") \
  T(UTTypeHEIC, @"public.heic", @"heic", @"image/heic", @"public.heif") \
  T(UTTypeWebP, @"org.webmproject.webp", @"webp", @"image/webp", @"public.image") \
  T(UTTypeTIFF, @"public.tiff", @"tiff", @"image/tiff", @"public.image") \
  T(UTTypeLivePhoto, @"com.apple.live-photo", nil, nil, @"public.data") \
  T(UTTypeMovie, @"public.movie", nil, nil, @"public.data") \
  T(UTTypeVideo, @"public.video", nil, nil, @"public.movie") \
  T(UTTypeMPEG4Movie, @"public.mpeg-4", @"mp4", @"video/mp4", @"public.movie") \
  T(UTTypeQuickTimeMovie, @"com.apple.quicktime-movie", @"mov", @"video/quicktime", @"public.movie") \
  T(UTTypeAudio, @"public.audio", nil, nil, @"public.data") \
  T(UTTypeMP3, @"public.mp3", @"mp3", @"audio/mpeg", @"public.audio") \
  T(UTTypeMPEG4Audio, @"public.mpeg-4-audio", @"mp4", @"audio/mp4", @"public.audio") \
  T(UTTypeText, @"public.text", nil, nil, @"public.data") \
  T(UTTypePlainText, @"public.plain-text", @"txt", @"text/plain", @"public.text") \
  T(UTTypeUTF8PlainText, @"public.utf8-plain-text", nil, nil, @"public.plain-text") \
  T(UTTypeURL, @"public.url", nil, nil, @"public.data") \
  T(UTTypeFileURL, @"public.file-url", nil, nil, @"public.url") \
  T(UTTypeHTML, @"public.html", @"html", @"text/html", @"public.text") \
  T(UTTypePDF, @"com.adobe.pdf", @"pdf", @"application/pdf", @"public.data") \
  T(UTTypeZIP, @"public.zip-archive", @"zip", @"application/zip", @"public.data")

#define DEFINE(name, i, e, m, p) UTType *name;
TYPES(DEFINE)
#define CF(name, value) const CFStringRef name = (__bridge CFStringRef) value;
CF(kUTTypeImage, @"public.image") CF(kUTTypeJPEG, @"public.jpeg") CF(kUTTypePNG, @"public.png") CF(kUTTypeGIF, @"com.compuserve.gif") CF(kUTTypeMovie, @"public.movie") CF(kUTTypeVideo, @"public.video")
CF(kUTTypeMPEG4, @"public.mpeg-4") CF(kUTTypeAudio, @"public.audio") CF(kUTTypeText, @"public.text") CF(kUTTypePlainText, @"public.plain-text") CF(kUTTypeURL, @"public.url") CF(kUTTypeFileURL, @"public.file-url") CF(kUTTypeData, @"public.data")

static NSMutableArray<UTType *> *all;
@implementation UTType {
  NSString *_parent;
}
+ (void)load {
  @autoreleasepool {
    all = [NSMutableArray new];
#define FILL(name, i, e, m, p) name = [UTType new], name->_identifier = i, name->_preferredFilenameExtension = e, name->_preferredMIMEType = m, name->_parent = p, [all addObject:name];
    TYPES(FILL)
  }
}
static UTType *find(NSString *(^of)(UTType *), NSString *value) {
  value = value.lowercaseString;
  for (UTType *t in all) if (value && [of(t) isEqual:value]) return t;
  return nil;
}
+ (instancetype)typeWithIdentifier:(NSString *)i { return find(^(UTType *t) { return t.identifier; }, i); }
+ (instancetype)typeWithFilenameExtension:(NSString *)e {
  e = e.lowercaseString;
  NSString *same = @{@"jpg": @"jpeg", @"tif": @"tiff", @"htm": @"html"}[e];
  if ([e isEqual:@"m4a"]) return UTTypeMPEG4Audio;
  return find(^(UTType *t) { return t.preferredFilenameExtension; }, same ?: e);
}
+ (instancetype)typeWithMIMEType:(NSString *)m { return find(^(UTType *t) { return t.preferredMIMEType; }, m); }
- (BOOL)conformsToType:(UTType *)other {
  for (UTType *t = self; t; t = t->_parent ? [UTType typeWithIdentifier:t->_parent] : nil) if (t == other) return YES;
  return NO;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (NSString *)description { return _identifier; }
@end
