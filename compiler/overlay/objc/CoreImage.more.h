@interface CIFilter (Lists)
+ (nullable CIFilter *)filterWithName:(NSString *_Nonnull)name keysAndValues:(nullable id)key0, ... NS_REQUIRES_NIL_TERMINATION;
@end
@interface CISampler (Lists)
+ (nonnull instancetype)samplerWithImage:(CIImage *_Nonnull)image keysAndValues:(nullable id)key0, ... NS_REQUIRES_NIL_TERMINATION;
- (nonnull instancetype)initWithImage:(CIImage *_Nonnull)image keysAndValues:(nullable id)key0, ...;
@end
