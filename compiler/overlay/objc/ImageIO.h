// What headers that Swift reads mention of ImageIO. The module in frameworks/ has the rest.
#import <Foundation/Foundation.h>
typedef enum __attribute__((enum_extensibility(closed))) CGImagePropertyOrientation : uint32_t {
  kCGImagePropertyOrientationUp = 1, kCGImagePropertyOrientationUpMirrored, kCGImagePropertyOrientationDown, kCGImagePropertyOrientationDownMirrored,
  kCGImagePropertyOrientationLeftMirrored, kCGImagePropertyOrientationRight, kCGImagePropertyOrientationRightMirrored, kCGImagePropertyOrientationLeft,
} CGImagePropertyOrientation;
// Image sources of C aren't the ones of Swift's module, so Swift sees these under other names.
typedef struct CGImageSource *CGImageSourceRef __attribute__((swift_private));
typedef struct CGImageDestination *CGImageDestinationRef __attribute__((swift_private));
typedef const struct CGImageMetadata *CGImageMetadataRef __attribute__((swift_private));
