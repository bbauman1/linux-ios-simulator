#pragma once
#import <UIKit/UIContentConfiguration.h>
#import <UIKit/UIButton.h>
#import <UIKit/UICollectionView.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIContentUnavailableAlignment) { UIContentUnavailableAlignmentCenter, UIContentUnavailableAlignmentNatural };
@interface UIContentUnavailableButtonProperties : NSObject <NSCopying>
@property(nullable, nonatomic, copy) UIAction *primaryAction;
@property(nullable, nonatomic, copy) UIMenu *menu;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic) UIButtonRole role;
@end
/// What a page is updated for.
@interface UIContentUnavailableConfigurationState : NSObject <NSCopying>
- (instancetype)initWithTraitCollection:(UITraitCollection *)traitCollection;
@property(nonatomic, strong) UITraitCollection *traitCollection;
/// The text in the controller's search bar.
@property(nullable, nonatomic, copy) NSString *searchText;
@end
/// A page that says why there is nothing to show.
@interface UIContentUnavailableConfiguration : NSObject <UIContentConfiguration>
+ (instancetype)emptyConfiguration;
/// A spinner over "Loading…".
+ (instancetype)loadingConfiguration;
/// "No Results", with the search text once updated for a state that has one.
+ (instancetype)searchConfiguration;
- (instancetype)updatedConfigurationForState:(UIContentUnavailableConfigurationState *)state;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic, readonly) UIListContentImageProperties *imageProperties;
@property(nullable, nonatomic, copy) NSString *text, *secondaryText;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText, *secondaryAttributedText;
@property(nonatomic, readonly) UIListContentTextProperties *textProperties, *secondaryTextProperties;
@property(nonatomic, strong) UIButtonConfiguration *button, *secondaryButton;
@property(nonatomic, readonly) UIContentUnavailableButtonProperties *buttonProperties, *secondaryButtonProperties;
@property(nonatomic) UIContentUnavailableAlignment alignment;
@property(nonatomic) NSDirectionalEdgeInsets directionalLayoutMargins;
@property(nonatomic) CGFloat imageToTextPadding, textToSecondaryTextPadding, textToButtonPadding, buttonToSecondaryButtonPadding;
@property(nonatomic, strong) UIBackgroundConfiguration *background;
@end
@interface UIContentUnavailableView : UIView <UIContentView>
- (instancetype)initWithConfiguration:(UIContentUnavailableConfiguration *)configuration;
@property(nonatomic, getter=isScrollEnabled) BOOL scrollEnabled;
@end
@interface UIViewController (UIContentUnavailable)
/// Laid over the controller's view; nil takes it away.
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentUnavailableConfiguration;
@property(nonatomic, readonly) UIContentUnavailableConfigurationState *contentUnavailableConfigurationState;
/// Asks for `updateContentUnavailableConfigurationUsingState:` before the next layout. The first layout asks by itself.
- (void)setNeedsUpdateContentUnavailableConfiguration;
- (void)updateContentUnavailableConfigurationUsingState:(UIContentUnavailableConfigurationState *)state;
@end
NS_ASSUME_NONNULL_END
