#import "Kid.h"
@implementation Kid
- (instancetype)initWithYears:(NSInteger)years { return [super initWithYears:years]; }
- (void)greet { [super greet]; _greetings++; _toy = [NSString stringWithFormat:@"ball %d", (int)_greetings]; }
+ (NSString *)kind { return [[super kind] stringByAppendingString:@"'s kid"]; }
+ (NSString *)cousins { return [[Cousin word] stringByAppendingString:NSStringFromClass([Nephew superclass])]; }
@end
@implementation Nephew
@end
