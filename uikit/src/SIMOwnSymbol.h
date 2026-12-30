#import <UIKit/UIKit.h>

/// One drawing of an app's own symbol, for a font of 100 points, with the origin at the leading margin on the baseline.
@interface SIMOwnSymbol : NSObject
@property (nonatomic, readonly) NSMutableArray<UIBezierPath *> *paths;
/// The colour of each path: 0 for the primary one
@property (nonatomic, readonly) NSMutableArray<NSNumber *> *levels;
@property (nonatomic, readonly) CGRect ink;
@property (nonatomic) CGFloat width;
@end
/// The drawing nearest to a weight (1 to 9) and scale (1 to 3), and how much larger it has to be. 0 stands for the usual one.
extern SIMOwnSymbol *SIMFindOwnSymbol(NSBundle *bundle, NSString *name, NSInteger weight, NSInteger scale, CGFloat *times);
