#import "UIKitPrivate.h"

@implementation UIDocumentInteractionController
+ (UIDocumentInteractionController *)interactionControllerWithURL:(NSURL *)u { UIDocumentInteractionController *c = [self new]; c.URL = u; return c; }
- (void)setURL:(NSURL *)u { _URL = [u copy]; _name = u.lastPathComponent; }
- (NSArray *)icons { return @[]; }
- (BOOL)presentPreviewAnimated:(BOOL)a { return NO; }
- (BOOL)presentOptionsMenuFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a { return NO; }
- (BOOL)presentOptionsMenuFromBarButtonItem:(UIBarButtonItem *)i animated:(BOOL)a { return NO; }
- (BOOL)presentOpenInMenuFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a { return NO; }
- (BOOL)presentOpenInMenuFromBarButtonItem:(UIBarButtonItem *)i animated:(BOOL)a { return NO; }
- (void)dismissPreviewAnimated:(BOOL)a {}
- (void)dismissMenuAnimated:(BOOL)a {}
@end
