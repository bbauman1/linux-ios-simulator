// What headers that Swift reads mention of ImageIO. The module in frameworks/ has the rest.
#import <Foundation/Foundation.h>
typedef enum __attribute__((enum_extensibility(closed))) CGImagePropertyOrientation : uint32_t {
  kCGImagePropertyOrientationUp = 1, kCGImagePropertyOrientationUpMirrored, kCGImagePropertyOrientationDown, kCGImagePropertyOrientationDownMirrored,
  kCGImagePropertyOrientationLeftMirrored, kCGImagePropertyOrientationRight, kCGImagePropertyOrientationRightMirrored, kCGImagePropertyOrientationLeft,
} CGImagePropertyOrientation;
