#import <Foundation/Foundation.h>
#import "Family-Swift.h"
NS_ASSUME_NONNULL_BEGIN
@interface Kid : Elder
/// Swift doesn't see the designated initializers that this class inherits from one written in Swift.
- (instancetype)initWithYears:(NSInteger)years NS_DESIGNATED_INITIALIZER;
@property (nonatomic, copy) NSString *toy;
@property (nonatomic) NSInteger greetings;
+ (NSString *)cousins;
@end
@interface Nephew : Cousin
@end
NS_ASSUME_NONNULL_END
