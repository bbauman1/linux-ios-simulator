#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UILabel.h>
#import <UIKit/UIImageView.h>
#import <UIKit/UICollectionView.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIButtonRole) { UIButtonRoleNormal, UIButtonRolePrimary, UIButtonRoleCancel, UIButtonRoleDestructive };
typedef NS_ENUM(NSInteger, UIButtonType) {
  UIButtonTypeCustom = 0, UIButtonTypeSystem = 1, UIButtonTypeDetailDisclosure, UIButtonTypeInfoLight, UIButtonTypeInfoDark, UIButtonTypeContactAdd, UIButtonTypeClose = 7,
  UIButtonTypeRoundedRect = UIButtonTypeSystem,
};
typedef NS_ENUM(NSInteger, UIButtonConfigurationSize) { UIButtonConfigurationSizeMedium, UIButtonConfigurationSizeSmall, UIButtonConfigurationSizeMini, UIButtonConfigurationSizeLarge };
typedef NS_ENUM(NSInteger, UIButtonConfigurationTitleAlignment) {
  UIButtonConfigurationTitleAlignmentAutomatic, UIButtonConfigurationTitleAlignmentLeading, UIButtonConfigurationTitleAlignmentCenter, UIButtonConfigurationTitleAlignmentTrailing,
};
typedef NS_ENUM(NSInteger, UIButtonConfigurationCornerStyle) {
  UIButtonConfigurationCornerStyleFixed = -1, UIButtonConfigurationCornerStyleDynamic, UIButtonConfigurationCornerStyleSmall, UIButtonConfigurationCornerStyleMedium,
  UIButtonConfigurationCornerStyleLarge, UIButtonConfigurationCornerStyleCapsule,
};
typedef NSDictionary<NSAttributedStringKey, id> *_Nonnull (^UIConfigurationTextAttributesTransformer)(NSDictionary<NSAttributedStringKey, id> *textAttributes);

typedef NS_ENUM(NSInteger, UIButtonConfigurationIndicator) { UIButtonConfigurationIndicatorAutomatic, UIButtonConfigurationIndicatorNone, UIButtonConfigurationIndicatorPopup, UIButtonConfigurationIndicatorMenu };
@interface UIButtonConfiguration : NSObject <NSCopying>
+ (instancetype)plainButtonConfiguration;
+ (instancetype)tintedButtonConfiguration;
+ (instancetype)grayButtonConfiguration;
+ (instancetype)filledButtonConfiguration;
+ (instancetype)borderlessButtonConfiguration;
+ (instancetype)borderedButtonConfiguration;
+ (instancetype)borderedTintedButtonConfiguration;
+ (instancetype)borderedProminentButtonConfiguration;
+ (instancetype)glassButtonConfiguration;
+ (instancetype)prominentGlassButtonConfiguration;
+ (instancetype)clearGlassButtonConfiguration;
+ (instancetype)prominentClearGlassButtonConfiguration;
@property(nonatomic, strong) UIBackgroundConfiguration *background;
@property(nonatomic) UIButtonConfigurationCornerStyle cornerStyle;
@property(nonatomic) UIButtonConfigurationSize buttonSize;
@property(nullable, nonatomic, strong) UIColor *baseForegroundColor, *baseBackgroundColor;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nullable, nonatomic, copy) UIConfigurationColorTransformer imageColorTransformer, activityIndicatorColorTransformer, indicatorColorTransformer;
@property(nullable, nonatomic, copy) UIImageSymbolConfiguration *preferredSymbolConfigurationForImage;
/// Shows a spinner in place of the image.
@property(nonatomic) BOOL showsActivityIndicator;
@property(nullable, nonatomic, copy) NSString *title, *subtitle;
@property(nullable, nonatomic, copy) NSAttributedString *attributedTitle, *attributedSubtitle;
@property(nullable, nonatomic, copy) UIConfigurationTextAttributesTransformer titleTextAttributesTransformer, subtitleTextAttributesTransformer;
@property(nonatomic) NSDirectionalEdgeInsets contentInsets;
- (void)setDefaultContentInsets;
@property(nonatomic) NSDirectionalRectEdge imagePlacement;
@property(nonatomic) CGFloat imagePadding, titlePadding;
@property(nonatomic) UIButtonConfigurationTitleAlignment titleAlignment;
/// Text only takes several lines with ByWordWrapping, the default.
@property(nonatomic) NSLineBreakMode titleLineBreakMode, subtitleLineBreakMode;
@property(nonatomic) BOOL automaticallyUpdateForSelection;
/// Automatic shows two chevrons after the title of a button that keeps the choice made in its menu.
@property(nonatomic) UIButtonConfigurationIndicator indicator;
@end


@class UIButton, UIPointerEffect, UIPointerShape, UIPointerStyle;
typedef UIPointerStyle *_Nullable (^UIButtonPointerStyleProvider)(UIButton *button, UIPointerEffect *proposedEffect, UIPointerShape *proposedShape) NS_SWIFT_NAME(UIButton.PointerStyleProvider);
@interface UIButton : UIControl
+ (instancetype)buttonWithType:(UIButtonType)type;
+ (instancetype)buttonWithType:(UIButtonType)type primaryAction:(nullable UIAction *)action;
+ (instancetype)systemButtonWithImage:(UIImage *)image target:(nullable id)target action:(nullable SEL)action;
+ (instancetype)systemButtonWithPrimaryAction:(nullable UIAction *)action;
+ (instancetype)buttonWithConfiguration:(UIButtonConfiguration *)configuration primaryAction:(nullable UIAction *)action;
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
@property(nonatomic, readonly) UIButtonType buttonType;
/// Destructive buttons with a configuration are red; the other roles look the same.
@property(nonatomic) UIButtonRole role;
/// YES by default. Whether the image fades while pressed or disabled.
@property(nonatomic) BOOL adjustsImageWhenHighlighted, adjustsImageWhenDisabled;
/// NO by default. A white glow behind a pressed button. It is kept, but not drawn.
@property(nonatomic) BOOL showsTouchWhenHighlighted;
/// With one set, it decides the whole look; without, the titles and images below do.
@property(nullable, nonatomic, copy) UIButtonConfiguration *configuration;
@property(nullable, nonatomic, copy) void (^configurationUpdateHandler)(__kindof UIButton *button);
@property(nonatomic) BOOL automaticallyUpdatesConfiguration;
- (void)setNeedsUpdateConfiguration;
- (void)updateConfiguration;
@property(nonatomic) UIEdgeInsets contentEdgeInsets, titleEdgeInsets, imageEdgeInsets;
/// For subclasses to override. Buttons with a configuration don't ask.
- (CGRect)backgroundRectForBounds:(CGRect)bounds;
- (CGRect)contentRectForBounds:(CGRect)bounds;
- (CGRect)titleRectForContentRect:(CGRect)contentRect;
- (CGRect)imageRectForContentRect:(CGRect)contentRect;
- (void)setTitle:(nullable NSString *)title forState:(UIControlState)state;
- (void)setAttributedTitle:(nullable NSAttributedString *)title forState:(UIControlState)state;
- (void)setTitleColor:(nullable UIColor *)color forState:(UIControlState)state;
- (void)setImage:(nullable UIImage *)image forState:(UIControlState)state;
/// The title label's `shadowOffset` says where the shadow falls.
- (void)setTitleShadowColor:(nullable UIColor *)color forState:(UIControlState)state;
- (nullable UIColor *)titleShadowColorForState:(UIControlState)state;
@property(nullable, nonatomic, readonly) UIColor *currentTitleShadowColor;
- (void)setBackgroundImage:(nullable UIImage *)image forState:(UIControlState)state;
- (void)setPreferredSymbolConfiguration:(nullable UIImageSymbolConfiguration *)configuration forImageInState:(UIControlState)state;
- (nullable NSString *)titleForState:(UIControlState)state;
- (nullable NSAttributedString *)attributedTitleForState:(UIControlState)state;
- (nullable UIColor *)titleColorForState:(UIControlState)state;
- (nullable UIImage *)imageForState:(UIControlState)state;
- (nullable UIImage *)backgroundImageForState:(UIControlState)state;
@property(nonatomic) UIContextMenuConfigurationElementOrder preferredMenuElementOrder;
/// Opens on a tap with `showsMenuAsPrimaryAction`.
@property(nullable, nonatomic, copy) UIMenu *menu;
/// The title follows the menu item that is on; without a menu, a tap turns `selected` on and off.
@property(nonatomic) BOOL changesSelectionAsPrimaryAction;
@property(nullable, nonatomic, readonly) NSString *currentTitle;
@property(nullable, nonatomic, readonly) NSAttributedString *currentAttributedTitle;
@property(nonatomic, readonly) UIColor *currentTitleColor;
@property(nullable, nonatomic, readonly) UIImage *currentImage, *currentBackgroundImage;
@property(nullable, nonatomic, readonly, strong) UILabel *titleLabel;
/// Only a button with a configuration that has a subtitle shows it.
@property(nullable, nonatomic, readonly, strong) UILabel *subtitleLabel;
@property(nullable, nonatomic, readonly) UIImageSymbolConfiguration *currentPreferredSymbolConfiguration;
- (nullable UIImageSymbolConfiguration *)preferredSymbolConfigurationForImageInState:(UIControlState)state NS_SWIFT_NAME(preferredSymbolConfigurationForImage(in:));
/// YES while the menu of the button is open. No pointer is ever over a button.
@property(nonatomic, readonly, getter=isHeld) BOOL held;
@property(nonatomic, readonly, getter=isHovered) BOOL hovered;
@property(nonatomic, getter=isPointerInteractionEnabled) BOOL pointerInteractionEnabled;
/// Kept, and never asked.
@property(nullable, nonatomic, copy) UIButtonPointerStyleProvider pointerStyleProvider;
/// Buttons always behave as on an iPad or iPhone: the Mac style is only for apps on a Mac.
@property(nonatomic) UIBehavioralStyle preferredBehavioralStyle;
@property(nonatomic, readonly) UIBehavioralStyle behavioralStyle;
@property(nullable, nonatomic, readonly, strong) UIImageView *imageView;
@end
NS_ASSUME_NONNULL_END
