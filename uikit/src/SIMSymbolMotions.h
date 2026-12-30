#import "UIKitPrivate.h"
#if SIM_HAS_SYMBOLS
#include "simsymbols.h"
@interface UIImage (SIMSymbolMotions)
/// Nil for an app's own symbols.
@property(nonatomic, readonly) NSString *simSymbolName;
/// Returns how many colours the image brings along, up to 3.
- (int)simSymbol:(SimSymbol *)symbol paints:(SrColor *)paints;
@end
#endif

/// The symbol effects of an image view. While there are any, the symbol is drawn on a layer of its own, part by part.
@interface SIMSymbolMotions : NSObject
@property(nonatomic, strong) UIImage *image;
@property(nonatomic, strong) UIColor *tint;
@property(nonatomic) BOOL mirrored;
/// Something is still on its way; `empty` when the image view can go back to showing its image itself.
@property(nonatomic, readonly) BOOL moves, empty, endless;
- (void)add:(NSInteger)kind numbers:(NSArray<NSNumber *> *)numbers animated:(BOOL)animated completion:(void (^)(BOOL))done;
/// NO if there was nothing to remove.
- (BOOL)remove:(NSInteger)kind animated:(BOOL)animated completion:(void (^)(BOOL))done;
- (void)replace:(UIImage *)old style:(NSInteger)style magic:(BOOL)magic speed:(double)speed completion:(void (^)(BOOL))done;
/// Returns `moves`.
- (BOOL)runTo:(NSTimeInterval)now;
/// NO if the image isn't a symbol.
- (BOOL)drawIn:(UIImageView *)view;
@end
