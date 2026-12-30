#pragma once
#import <UIKit/UITextItem.h>
/// Taps and menus on the links, attachments and tags of a text view that can't be edited.
@interface SIMTextItems : NSObject <UIContextMenuInteractionDelegate>
- (instancetype)initWithView:(UITextView *)view;
- (void)update;  // the text or what may be done with it changed
- (UITextItem *)itemAt:(CGPoint)point;
- (BOOL)tap:(CGPoint)point;
@end
