// Readers and writers of attributed strings, one file each.
#import <UIKit/UIKit.h>
extern NSAttributedString *SIMReadHTML(NSString *text, NSURL *base);
extern NSAttributedString *SIMReadRTF(NSData *data, NSMutableDictionary *found);
extern NSString *SIMWriteHTML(NSAttributedString *s);
extern NSString *SIMWriteRTF(NSAttributedString *s);
/// The first of `families` that exists, or the nearest: Times, Helvetica and Courier have stand-ins.
extern UIFont *SIMDocumentFont(NSArray<NSString *> *families, CGFloat size, NSInteger weight, BOOL italic);
/// Font weights as CSS counts them, 100 to 900.
extern NSInteger SIMWeightOf(UIFont *font);
