#pragma once
// Requests run and report no results.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
NS_ASSUME_NONNULL_BEGIN
@class VNRequest;
typedef NSString *VNBarcodeSymbology NS_TYPED_ENUM;
FOUNDATION_EXPORT VNBarcodeSymbology const VNBarcodeSymbologyPDF417, VNBarcodeSymbologyQR;
typedef void (^VNRequestCompletionHandler)(VNRequest *request, NSError *_Nullable error);
@interface VNObservation : NSObject
@property(readonly) float confidence;
@end
@interface VNDetectedObjectObservation : VNObservation
@property(readonly) CGRect boundingBox;
@end
@interface VNRectangleObservation : VNDetectedObjectObservation
@property(readonly) CGPoint topLeft, topRight, bottomLeft, bottomRight;
@end
@interface VNBarcodeObservation : VNRectangleObservation
@property(readonly) VNBarcodeSymbology symbology;
@property(readonly, nullable) NSString *payloadStringValue;
@end
@interface VNRequest : NSObject
- (instancetype)initWithCompletionHandler:(nullable VNRequestCompletionHandler)handler;
@property(readonly, copy, nullable) NSArray *results;
@property(readonly, copy, nullable) VNRequestCompletionHandler completionHandler;
@end
@interface VNDetectRectanglesRequest : VNRequest
@property float minimumAspectRatio, maximumAspectRatio, quadratureTolerance, minimumSize, minimumConfidence;
@property NSUInteger maximumObservations;
@end
@interface VNDetectBarcodesRequest : VNRequest
@property(copy) NSArray<VNBarcodeSymbology> *symbologies;
@end
@interface VNImageRequestHandler : NSObject
- (instancetype)initWithCGImage:(CGImageRef)image options:(NSDictionary *)options;
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)buffer options:(NSDictionary *)options;
- (BOOL)performRequests:(NSArray<VNRequest *> *)requests error:(NSError *_Nullable *_Nullable)error;
@end
NS_ASSUME_NONNULL_END
