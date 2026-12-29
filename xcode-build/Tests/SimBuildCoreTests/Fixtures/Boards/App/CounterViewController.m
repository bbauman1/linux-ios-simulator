#import "CounterViewController.h"
#import "UINib.h"
#import "UIStoryboard.h"

@implementation MeterView {
    UIView *_bar;
}

- (instancetype)initWithFrame:(CGRect)frame {
    // Objects in a storyboard are made with initWithCoder:, so this must not run.
    NSLog(@"wrong initializer");
    return [super initWithFrame:frame];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [super initWithCoder:coder])) {
        _bar = [UIView new];
        [self addSubview:_bar];
    }
    return self;
}

- (void)awakeFromNib {
    [super awakeFromNib];
    _bar.backgroundColor = self.barColor;
}

- (void)setFraction:(CGFloat)fraction {
    _fraction = fraction;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _bar.frame = CGRectMake(0, 0, self.bounds.size.width * MIN(self.fraction, 1), self.bounds.size.height);
}

@end

@interface CounterViewController ()
@property (nonatomic, weak) IBOutlet UILabel *countLabel;
@property (nonatomic, weak) IBOutlet MeterView *meter;
@property (nonatomic, copy) IBOutletCollection(UILabel) NSArray *labels;
@end

@implementation CounterViewController {
    NSInteger _count;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    NSAssert(self.labels.count == 2, @"the outlet collection has %lu labels", (unsigned long)self.labels.count);
    [self showCount];
}

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    if ([segue.identifier isEqualToString:@"details"]) {
        ((DetailsViewController *)segue.destinationViewController).message = @"Badge from a XIB";
    }
}

- (IBAction)increment:(UIButton *)sender {
    _count += 1;
    [self showCount];
}

- (void)showCount {
    self.countLabel.text = [NSString stringWithFormat:@"Count: %ld", (long)_count];
    self.meter.fraction = _count / 4.0;
}

@end

@interface DetailsViewController ()
@property (nonatomic, weak) IBOutlet UILabel *badgeLabel;
@end

@implementation DetailsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIView *badge = [[UINib nibWithNibName:@"Badge" bundle:nil] instantiateWithOwner:self options:nil].firstObject;
    badge.frame = self.view.bounds;
    badge.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:badge];
    self.badgeLabel.text = self.message;
}

@end
