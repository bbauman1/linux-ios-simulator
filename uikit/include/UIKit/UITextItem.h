// A link, an attachment or a tagged part of a text view that can be tapped, or held for a menu.
#pragma once
#import <UIKit/UITextView.h>
#import <UIKit/UIMenu.h>
#import <UIKit/UIContextMenuInteraction.h>
NS_ASSUME_NONNULL_BEGIN
/// Marks a part of the text as an item of its own. The value is a string.
UIKIT_EXTERN NSAttributedStringKey const UITextItemTagAttributeName NS_SWIFT_NAME(NSAttributedStringKey.textItemTag);
typedef NS_ENUM(NSInteger, UITextItemContentType) { UITextItemContentTypeLink, UITextItemContentTypeTextAttachment, UITextItemContentTypeTag } NS_SWIFT_NAME(UITextItem.ContentType);
@interface UITextItem : NSObject
@property(nonatomic, readonly) UITextItemContentType contentType;
@property(nonatomic, readonly) NSRange range;
@property(nullable, nonatomic, readonly) NSURL *link;
@property(nullable, nonatomic, readonly) NSTextAttachment *textAttachment;
@property(nullable, nonatomic, readonly) NSString *tagIdentifier;
@end
NS_SWIFT_NAME(UITextItem.MenuPreview) @interface UITextItemMenuPreview : NSObject
/// The item's own text.
+ (instancetype)defaultPreview;
- (instancetype)initWithView:(UIView *)view;
@end
NS_SWIFT_NAME(UITextItem.MenuConfiguration) @interface UITextItemMenuConfiguration : NSObject
+ (instancetype)configurationWithMenu:(UIMenu *)menu;
/// Without a preview, only the menu shows.
+ (instancetype)configurationWithPreview:(nullable UITextItemMenuPreview *)preview menu:(UIMenu *)menu;
@end
NS_ASSUME_NONNULL_END
