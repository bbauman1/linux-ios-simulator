#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// An Objective-C class that Swift subclasses.
@interface LegacyStore : NSObject { int _saves; }
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) int saves;
- (instancetype)initWithName:(NSString *)name;
- (BOOL)saveValue:(NSString *)value error:(NSError **)error;
- (NSArray<NSString *> *)items;
- (void)fetchWithCompletion:(void (^)(NSString *result, NSInteger count))completion;
- (NSString *)describe;   // calls -name on self, which Swift may override
@end
// An Objective-C function that uses Swift classes through the generated header.
int runObjCSide(void);
NS_ASSUME_NONNULL_END
