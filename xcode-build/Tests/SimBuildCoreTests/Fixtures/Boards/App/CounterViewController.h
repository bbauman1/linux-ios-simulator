#import <UIKit/UIKit.h>

@interface MeterView : UIView
@property (nonatomic, strong) UIColor *barColor;
@property (nonatomic) CGFloat fraction;
@end

@interface CounterViewController : UIViewController
@end

@interface DetailsViewController : UIViewController
@property (nonatomic, copy) NSString *message;
@end
