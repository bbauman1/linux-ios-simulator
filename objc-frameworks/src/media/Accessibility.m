#import <Accessibility/Accessibility.h>

static NSAttributedString *Styled(NSString *text) { return [[NSAttributedString alloc] initWithString:text ?: @""]; }

@implementation AXDataPointValue
+ (instancetype)valueWithNumber:(double)number { AXDataPointValue *v = [self new]; v.number = number; return v; }
+ (instancetype)valueWithCategory:(NSString *)category { AXDataPointValue *v = [self new]; v.category = category; return v; }
- (id)copyWithZone:(NSZone *)zone { AXDataPointValue *v = [[self class] new]; v.number = _number; v.category = _category; return v; }
@end

@implementation AXDataPoint
- (instancetype)initWithX:(AXDataPointValue *)x y:(AXDataPointValue *)y { return [self initWithX:x y:y additionalValues:nil label:nil]; }
- (instancetype)initWithX:(AXDataPointValue *)x y:(AXDataPointValue *)y additionalValues:(NSArray *)more { return [self initWithX:x y:y additionalValues:more label:nil]; }
- (instancetype)initWithX:(AXDataPointValue *)x y:(AXDataPointValue *)y additionalValues:(NSArray *)more label:(NSString *)label {
  if ((self = [super init])) { _xValue = [x copy]; _yValue = [y copy]; _additionalValues = [more copy] ?: @[]; self.label = label; }
  return self;
}
- (void)setLabel:(NSString *)label { _label = [label copy]; _attributedLabel = label ? Styled(label) : nil; }
- (void)setAttributedLabel:(NSAttributedString *)label { _attributedLabel = [label copy]; _label = label.string; }
- (id)copyWithZone:(NSZone *)zone { AXDataPoint *p = [[[self class] alloc] initWithX:_xValue y:_yValue additionalValues:_additionalValues]; p.attributedLabel = _attributedLabel; return p; }
@end

#define TITLE \
  - (void)setTitle:(NSString *)title { _title = [title copy]; _attributedTitle = title ? Styled(title) : nil; } \
  - (void)setAttributedTitle:(NSAttributedString *)title { _attributedTitle = [title copy]; _title = title.string; }

@implementation AXNumericDataAxisDescriptor
@synthesize title = _title, attributedTitle = _attributedTitle;
TITLE
- (instancetype)initWithTitle:(NSString *)title lowerBound:(double)low upperBound:(double)high gridlinePositions:(NSArray *)lines valueDescriptionProvider:(NSString * (^)(double))text {
  return [self initWithAttributedTitle:Styled(title) lowerBound:low upperBound:high gridlinePositions:lines valueDescriptionProvider:text];
}
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title lowerBound:(double)low upperBound:(double)high gridlinePositions:(NSArray *)lines valueDescriptionProvider:(NSString * (^)(double))text {
  if ((self = [super init])) { self.attributedTitle = title; _lowerBound = low; _upperBound = high; _gridlinePositions = [lines copy] ?: @[]; _valueDescriptionProvider = [text copy]; }
  return self;
}
- (id)copyWithZone:(NSZone *)zone {
  AXNumericDataAxisDescriptor *d = [[[self class] alloc] initWithAttributedTitle:_attributedTitle lowerBound:_lowerBound upperBound:_upperBound gridlinePositions:_gridlinePositions valueDescriptionProvider:_valueDescriptionProvider];
  d.scaleType = _scaleType; return d;
}
@end

@implementation AXCategoricalDataAxisDescriptor
@synthesize title = _title, attributedTitle = _attributedTitle;
TITLE
- (instancetype)initWithTitle:(NSString *)title categoryOrder:(NSArray *)order { return [self initWithAttributedTitle:Styled(title) categoryOrder:order]; }
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title categoryOrder:(NSArray *)order { if ((self = [super init])) { self.attributedTitle = title; _categoryOrder = [order copy]; } return self; }
- (id)copyWithZone:(NSZone *)zone { return [[[self class] alloc] initWithAttributedTitle:_attributedTitle categoryOrder:_categoryOrder]; }
@end

@implementation AXDataSeriesDescriptor
- (void)setName:(NSString *)name { _name = [name copy]; _attributedName = Styled(name); }
- (void)setAttributedName:(NSAttributedString *)name { _attributedName = [name copy]; _name = name.string; }
- (instancetype)initWithName:(NSString *)name isContinuous:(BOOL)continuous dataPoints:(NSArray *)points { return [self initWithAttributedName:Styled(name) isContinuous:continuous dataPoints:points]; }
- (instancetype)initWithAttributedName:(NSAttributedString *)name isContinuous:(BOOL)continuous dataPoints:(NSArray *)points {
  if ((self = [super init])) { self.attributedName = name; _isContinuous = continuous; _dataPoints = [points copy]; }
  return self;
}
- (id)copyWithZone:(NSZone *)zone { return [[[self class] alloc] initWithAttributedName:_attributedName isContinuous:_isContinuous dataPoints:_dataPoints]; }
@end

@implementation AXChartDescriptor
TITLE
- (instancetype)initWithTitle:(NSString *)title summary:(NSString *)summary xAxisDescriptor:(id)x yAxisDescriptor:(id)y series:(NSArray *)series {
  return [self initWithTitle:title summary:summary xAxisDescriptor:x yAxisDescriptor:y additionalAxes:nil series:series];
}
- (instancetype)initWithTitle:(NSString *)title summary:(NSString *)summary xAxisDescriptor:(id)x yAxisDescriptor:(id)y additionalAxes:(NSArray *)axes series:(NSArray *)series {
  return [self initWithAttributedTitle:title ? Styled(title) : nil summary:summary xAxisDescriptor:x yAxisDescriptor:y additionalAxes:axes series:series];
}
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title summary:(NSString *)summary xAxisDescriptor:(id)x yAxisDescriptor:(id)y series:(NSArray *)series {
  return [self initWithAttributedTitle:title summary:summary xAxisDescriptor:x yAxisDescriptor:y additionalAxes:nil series:series];
}
- (instancetype)initWithAttributedTitle:(NSAttributedString *)title summary:(NSString *)summary xAxisDescriptor:(id)x yAxisDescriptor:(id)y additionalAxes:(NSArray *)axes series:(NSArray *)series {
  if ((self = [super init])) { self.attributedTitle = title; _summary = [summary copy]; _xAxis = x; _yAxis = y; _additionalAxes = [axes copy]; _series = [series copy]; }
  return self;
}
- (id)copyWithZone:(NSZone *)zone {
  AXChartDescriptor *d = [[[self class] alloc] initWithAttributedTitle:_attributedTitle summary:_summary xAxisDescriptor:_xAxis yAxisDescriptor:_yAxis additionalAxes:_additionalAxes series:_series];
  d.contentDirection = _contentDirection; d.contentFrame = _contentFrame; return d;
}
@end
