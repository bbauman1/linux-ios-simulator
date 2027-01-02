#pragma once
// What an app tells VoiceOver about a chart. Apps can make and read these; nothing plays them here. Clean room, from public documentation.
#import <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, AXChartDescriptorContentDirection) {
  AXChartContentDirectionLeftToRight, AXChartContentDirectionRightToLeft, AXChartContentDirectionTopToBottom, AXChartContentDirectionBottomToTop,
  AXChartContentDirectionRadialClockwise, AXChartContentDirectionRadialCounterClockwise,
};
typedef NS_ENUM(NSInteger, AXNumericDataAxisDescriptorScale) { AXScaleTypeLinear, AXScaleTypeLog10, AXScaleTypeLn };
@interface AXDataPointValue : NSObject <NSCopying>
@property(nonatomic) double number;
@property(nonatomic, copy, nullable) NSString *category;
+ (instancetype)valueWithNumber:(double)number;
+ (instancetype)valueWithCategory:(NSString *)category;
@end
@interface AXDataPoint : NSObject <NSCopying>
@property(nonatomic, copy) AXDataPointValue *xValue;
@property(nonatomic, copy, nullable) AXDataPointValue *yValue;
@property(nonatomic, copy) NSArray<AXDataPointValue *> *additionalValues;
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, copy, nullable) NSAttributedString *attributedLabel;
- (instancetype)initWithX:(AXDataPointValue *)x y:(nullable AXDataPointValue *)y;
- (instancetype)initWithX:(AXDataPointValue *)x y:(nullable AXDataPointValue *)y additionalValues:(nullable NSArray<AXDataPointValue *> *)more;
- (instancetype)initWithX:(AXDataPointValue *)x y:(nullable AXDataPointValue *)y additionalValues:(nullable NSArray<AXDataPointValue *> *)more label:(nullable NSString *)label;
@end
@protocol AXDataAxisDescriptor <NSCopying>
@property(nonatomic, copy) NSString *title;
@property(nonatomic, copy) NSAttributedString *attributedTitle;
@end
@interface AXNumericDataAxisDescriptor : NSObject <AXDataAxisDescriptor>
@property(nonatomic) AXNumericDataAxisDescriptorScale scaleType;
@property(nonatomic) double lowerBound, upperBound;
@property(nonatomic, copy) NSString * (^valueDescriptionProvider)(double value);
@property(nonatomic, copy) NSArray<NSNumber *> *gridlinePositions;
- (instancetype)initWithTitle:(NSString *)title lowerBound:(double)low upperBound:(double)high gridlinePositions:(nullable NSArray<NSNumber *> *)lines valueDescriptionProvider:(NSString * (^)(double))text;
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title lowerBound:(double)low upperBound:(double)high gridlinePositions:(nullable NSArray<NSNumber *> *)lines valueDescriptionProvider:(NSString * (^)(double))text;
@end
@interface AXCategoricalDataAxisDescriptor : NSObject <AXDataAxisDescriptor>
@property(nonatomic, copy) NSArray<NSString *> *categoryOrder;
- (instancetype)initWithTitle:(NSString *)title categoryOrder:(NSArray<NSString *> *)order;
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title categoryOrder:(NSArray<NSString *> *)order;
@end
@interface AXDataSeriesDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *name;
@property(nonatomic, copy) NSAttributedString *attributedName;
@property(nonatomic) BOOL isContinuous;
@property(nonatomic, copy) NSArray<AXDataPoint *> *dataPoints;
- (instancetype)initWithName:(NSString *)name isContinuous:(BOOL)continuous dataPoints:(NSArray<AXDataPoint *> *)points;
- (instancetype)initWithAttributedName:(NSAttributedString *)name isContinuous:(BOOL)continuous dataPoints:(NSArray<AXDataPoint *> *)points;
@end
@interface AXChartDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *title, *summary;
@property(nonatomic, copy, nullable) NSAttributedString *attributedTitle;
@property(nonatomic) AXChartDescriptorContentDirection contentDirection;
@property(nonatomic) CGRect contentFrame;
@property(nonatomic, copy) NSArray<AXDataSeriesDescriptor *> *series;
@property(nonatomic, strong) id<AXDataAxisDescriptor> xAxis;
@property(nonatomic, strong, nullable) AXNumericDataAxisDescriptor *yAxis;
@property(nonatomic, copy, nullable) NSArray<id<AXDataAxisDescriptor>> *additionalAxes;
- (instancetype)initWithTitle:(nullable NSString *)title summary:(nullable NSString *)summary xAxisDescriptor:(id<AXDataAxisDescriptor>)x yAxisDescriptor:(nullable AXNumericDataAxisDescriptor *)y series:(NSArray<AXDataSeriesDescriptor *> *)series;
- (instancetype)initWithTitle:(nullable NSString *)title summary:(nullable NSString *)summary xAxisDescriptor:(id<AXDataAxisDescriptor>)x yAxisDescriptor:(nullable AXNumericDataAxisDescriptor *)y additionalAxes:(nullable NSArray<id<AXDataAxisDescriptor>> *)axes series:(NSArray<AXDataSeriesDescriptor *> *)series;
- (instancetype)initWithAttributedTitle:(nullable NSAttributedString *)title summary:(nullable NSString *)summary xAxisDescriptor:(id<AXDataAxisDescriptor>)x yAxisDescriptor:(nullable AXNumericDataAxisDescriptor *)y series:(NSArray<AXDataSeriesDescriptor *> *)series;
- (instancetype)initWithAttributedTitle:(nullable NSAttributedString *)title summary:(nullable NSString *)summary xAxisDescriptor:(id<AXDataAxisDescriptor>)x yAxisDescriptor:(nullable AXNumericDataAxisDescriptor *)y additionalAxes:(nullable NSArray<id<AXDataAxisDescriptor>> *)axes series:(NSArray<AXDataSeriesDescriptor *> *)series;
@end
@protocol AXChart <NSObject>
@property(nonatomic, strong, nullable) AXChartDescriptor *accessibilityChartDescriptor;
@end
NS_ASSUME_NONNULL_END
