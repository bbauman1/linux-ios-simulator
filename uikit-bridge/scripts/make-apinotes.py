#!/usr/bin/env python3
"""Writes the .apinotes files: Swift names that Apple documents and that Swift's own import rules don't produce.

Apple's rules drop needless words by themselves (addSubview:, viewWithTag: and most others), so only the
exceptions are listed here. Names of things that uikit/ doesn't have yet do no harm.
"""
import pathlib, sys

# Types that live inside another type in Swift. The rest are found by prefix: see nested().
TYPES = """
UINavigationItemSearchBarPlacement UINavigationItem.SearchBarPlacement
UINavigationItemTitleAlignment UINavigationItem.TitleAlignment
UISwitchStyle UISwitch.Style
UISegmentedControlSegment UISegmentedControl.Segment
UISheetPresentationControllerPlacement UISheetPresentationController.Placement
UIVibrancyEffectStyle UIVibrancyEffectStyle
UIMenuElementSize UIMenu.ElementSize
UIMenuDisplayPreferences UIMenuDisplayPreferences
UIContextMenuConfigurationElementOrder UIContextMenuConfiguration.ElementOrder
UIImageReaderConfiguration UIImageReader.Configuration
UISearchBarIcon UISearchBar.Icon
UISearchBarStyle UISearchBar.Style
UINavigationItemBackButtonDisplayMode UINavigationItem.BackButtonDisplayMode
UINavigationItemStyle UINavigationItem.ItemStyle
UIWindowSceneGeometryPreferences UIWindowScene.GeometryPreferences
UIWindowSceneGeometryPreferencesIOS UIWindowScene.GeometryPreferences.iOS
UIWindowSceneGeometry UIWindowScene.Geometry
UIWindowSceneWindowingControlStyle UIWindowScene.WindowingControlStyle
UISceneActivationRequestOptions UIScene.ActivationRequestOptions
UIWindowSceneActivationRequestOptions UIWindowScene.ActivationRequestOptions
UIScrollEdgeEffectStyle UIScrollEdgeEffect.Style
UIEventButtonMask UIEvent.ButtonMask
UIContentUnavailableAlignment UIContentUnavailableConfiguration.Alignment
UIContentUnavailableButtonProperties UIContentUnavailableConfiguration.ButtonProperties
UIButtonRole UIButton.Role
UIActivityType UIActivity.ActivityType
UIActivityCategory UIActivity.Category
UIActivityViewControllerCompletionWithItemsHandler UIActivityViewController.CompletionWithItemsHandler
UIApplicationShortcutIconType UIApplicationShortcutIcon.IconType
UIImagePickerControllerInfoKey UIImagePickerController.InfoKey
UIImagePickerControllerSourceType UIImagePickerController.SourceType
UIImagePickerControllerQualityType UIImagePickerController.QualityType
UIImagePickerControllerCameraDevice UIImagePickerController.CameraDevice
UIImagePickerControllerCameraCaptureMode UIImagePickerController.CameraCaptureMode
UIImagePickerControllerCameraFlashMode UIImagePickerController.CameraFlashMode
UISplitViewControllerStyle UISplitViewController.Style
UISplitViewControllerColumn UISplitViewController.Column
UISplitViewControllerDisplayMode UISplitViewController.DisplayMode
UISplitViewControllerSplitBehavior UISplitViewController.SplitBehavior
UIControlEvents UIControl.Event
UIDatePickerMode UIDatePicker.Mode
UIBarButtonSystemItem UIBarButtonItem.SystemItem
UITextBorderStyle UITextField.BorderStyle
UITableViewCellStyle UITableViewCell.CellStyle
UITextFieldDidEndEditingReason UITextField.DidEndEditingReason
UISceneConnectionOptions UIScene.ConnectionOptions
UISceneSessionRole UISceneSession.Role
UISceneOpenURLOptions UIScene.OpenURLOptions
UISceneOpenExternalURLOptions UIScene.OpenExternalURLOptions
UITabBarSystemItem UITabBarItem.SystemItem
UITabBarItemPositioning UITabBar.ItemPositioning
UILayoutConstraintAxis NSLayoutConstraint.Axis
NSLayoutRelation NSLayoutConstraint.Relation
NSLayoutAttribute NSLayoutConstraint.Attribute
NSLayoutFormatOptions NSLayoutConstraint.FormatOptions
UIFontDescriptorSystemDesign UIFontDescriptor.SystemDesign
UIFontDescriptorAttributeName UIFontDescriptor.AttributeName
UIFontDescriptorFeatureKey UIFontDescriptor.FeatureKey
UIFontDescriptorTraitKey UIFontDescriptor.TraitKey
UIFontDescriptorSymbolicTraits UIFontDescriptor.SymbolicTraits
UIViewAutoresizing UIView.AutoresizingMask
UIActivityIndicatorViewStyle UIActivityIndicatorView.Style
UICollectionElementCategory UICollectionView.ElementCategory
UICollectionViewScrollPosition UICollectionView.ScrollPosition
UICollectionViewScrollDirection UICollectionView.ScrollDirection
UICollectionViewSelfSizingInvalidation UICollectionView.SelfSizingInvalidation
UICollectionUpdateAction UICollectionViewUpdateItem.Action
UITableViewSelfSizingInvalidation UITableView.SelfSizingInvalidation
UITableViewSeparatorInsetReference UITableView.SeparatorInsetReference
UITableViewRowActionStyle UITableViewRowAction.Style
UIInputViewStyle UIInputView.Style
UISystemAnimation UIView.SystemAnimation
UIFontWidth UIFont.Width
UITextContentType UITextContentType
UIGraphicsImageRendererContext UIGraphicsImageRendererContext
UISceneCaptureState UISceneCaptureState
UINibOptionsKey UINib.OptionsKey
UIImageSymbolConfiguration UIImage.SymbolConfiguration
UIImageConfiguration UIImage.Configuration
UIImageSymbolWeight UIImage.SymbolWeight
UIImageSymbolScale UIImage.SymbolScale
UIPageViewControllerNavigationOrientation UIPageViewController.NavigationOrientation
UIStoryboardViewControllerCreator UIStoryboard.ViewControllerCreator
UIViewAnimationOptions UIView.AnimationOptions
UIViewAnimationCurve UIView.AnimationCurve
UIControlContentHorizontalAlignment UIControl.ContentHorizontalAlignment
UIControlContentVerticalAlignment UIControl.ContentVerticalAlignment
UIUserInterfaceLayoutDirection UIUserInterfaceLayoutDirection
UISheetPresentationControllerDetent UISheetPresentationController.Detent
UIViewControllerTransition UIViewController.Transition
UITextSearchMatchMethod UITextSearchOptions.WordMatchMethod
UIFontPickerViewControllerConfiguration UIFontPickerViewController.Configuration
UIPasteControlConfiguration UIPasteControl.Configuration
UITabBarControllerSidebar UITabBarController.Sidebar
UIZoomTransitionOptions UIViewControllerTransition.ZoomOptions
UIZoomTransitionInteractionContext UIZoomTransitionOptions.InteractionContext
UIZoomTransitionAlignmentRectContext UIZoomTransitionOptions.AlignmentRectContext
UIZoomTransitionSourceViewProviderContext UIViewControllerTransition.ZoomSourceViewProviderContext
UISheetPresentationControllerDetentIdentifier UISheetPresentationControllerDetent.Identifier
UIBarButtonItemStyle UIBarButtonItem.Style
UIBarButtonItemBadge UIBarButtonItem.Badge
UISliderStyle UISlider.Style
UISearchControllerScopeBarActivation UISearchController.ScopeBarActivation
UISliderTrackConfiguration UISlider.TrackConfiguration
UISliderTick UISliderTrackConfiguration.Tick
UIImpactFeedbackStyle UIImpactFeedbackGenerator.FeedbackStyle
UINotificationFeedbackType UINotificationFeedbackGenerator.FeedbackType
UIListContentTextProperties UIListContentConfiguration.TextProperties
UIListContentImageProperties UIListContentConfiguration.ImageProperties
UIButtonConfiguration UIButton.Configuration
UITabBarMinimizeBehavior UITabBarController.MinimizeBehavior
UIButtonConfigurationSize UIButtonConfigurationSize
UIButtonConfigurationTitleAlignment UIButtonConfigurationTitleAlignment
UIButtonConfigurationCornerStyle UIButtonConfigurationCornerStyle
UICollectionLayoutListAppearance UICollectionLayoutListConfiguration.Appearance
UICollectionLayoutListHeaderMode UICollectionLayoutListConfiguration.HeaderMode
UICollectionLayoutListFooterMode UICollectionLayoutListConfiguration.FooterMode
UICollectionLayoutSectionOrthogonalScrollingBehavior UICollectionLayoutSectionOrthogonalScrollingBehavior
UIViewAnimatingState UIViewAnimatingState
UIViewAnimatingPosition UIViewAnimatingPosition
UICalendarViewDecoration UICalendarView.Decoration
UIDocumentChangeKind UIDocument.ChangeKind
UIDocumentSaveOperation UIDocument.SaveOperation
UIDocumentState UIDocument.State
UICalendarViewDecorationSize UICalendarView.DecorationSize
UITextRange UITextRange
UITextPosition UITextPosition
"""
# Classes that have types inside them.
OUTER = """UITableViewRowAction UICollectionViewUpdateItem UITableViewHeaderFooterView UITableViewCell UITableViewController UITableView UICollectionViewLayout UICollectionViewCell UICollectionView UIScrollView
UINavigationItem UINavigationController UINavigationBar UITabBarItem UITabBarController UITabBar UIProgressView UIImage UIFontDescriptor UIFont UITouch UIEvent
UIGestureRecognizer UISwipeGestureRecognizer UIAlertController UIAlertAction UIContextualAction UIApplication UIScene UIStackView UIMenuElement UIMenu UIAction UIView UILabel
UIButton UIControl UITextField UITextView UISearchBar UISearchController UISegmentedControl UIWindow UIPageControl UIPageViewController UISplitViewController UIDocumentPickerViewController UITabBarItemAppearance
UIToolbar UIBlurEffect UIGlassEffect UIVibrancyEffect UIImageView UIFeedbackGenerator UIImpactFeedbackGenerator UINotificationFeedbackGenerator""".split()
STAY = {"UITouchType": "UITouch.TouchType", "UIEventType": "UIEvent.EventType", "UIEventSubtype": "UIEvent.EventSubtype", "UIButtonType": "UIButton.ButtonType",
        "UITableViewCellEditingStyle": "UITableViewCell.EditingStyle"}

METHODS = """
UIWindow becomeKeyWindow becomeKey()
UIWindow resignKeyWindow resignKey()
UIWindow makeKeyWindow makeKey()
UIControl beginTrackingWithTouch:withEvent: beginTracking(_:with:)
UIControl continueTrackingWithTouch:withEvent: continueTracking(_:with:)
UIControl endTrackingWithTouch:withEvent: endTracking(_:with:)
UITraitCollection performAsCurrentTraitCollection: performAsCurrent(_:)
UIView +setAnimationWillStartSelector: setAnimationWillStart(_:)
UIView +setAnimationDidStopSelector: setAnimationDidStop(_:)
UIView +setAnimationStartDate: setAnimationStart(_:)
UIView +setAnimationTransition:forView:cache: setAnimationTransition(_:for:cache:)
UIView +beginAnimations:context: beginAnimations(_:context:)
UISegmentedControl insertSegmentWithAction:atIndex:animated: insertSegment(action:at:animated:)
UISegmentedControl actionForSegmentAtIndex: actionForSegment(at:)
UISegmentedControl segmentIndexForActionIdentifier: segmentIndex(identifiedBy:)
UIDocument changeCountTokenForSaveOperation: changeCountToken(for:)
UIDocument updateChangeCountWithToken:forSaveOperation: updateChangeCount(withToken:for:)
UIDocument saveToURL:forSaveOperation:completionHandler: save(to:for:completionHandler:)
UIDocument writeContents:andAttributes:safelyToURL:forSaveOperation:error: writeContents(_:andAttributes:safelyTo:for:)
UIDocument writeContents:toURL:forSaveOperation:originalContentsURL:error: writeContents(_:to:for:originalContentsURL:)
UIDocument fileAttributesToWriteToURL:forSaveOperation:error: fileAttributesToWrite(to:for:)
UIDocument performAsynchronousFileAccessUsingBlock: performAsynchronousFileAccess(_:)
UIDocument userInteractionNoLongerPermittedForError: userInteractionNoLongerPermitted(forError:)
UIView simRegisterForTraitKeys:handler: simRegister(forTraitKeys:handler:)
UIView simRegisterForTraitKeys:target:action: simRegister(forTraitKeys:target:action:)
UIView simUnregisterTraits: simUnregisterTraits(_:)
UIViewController simRegisterForTraitKeys:handler: simRegister(forTraitKeys:handler:)
UIViewController simRegisterForTraitKeys:target:action: simRegister(forTraitKeys:target:action:)
UIViewController simUnregisterTraits: simUnregisterTraits(_:)
UIWindowScene simRegisterForTraitKeys:handler: simRegister(forTraitKeys:handler:)
UIWindowScene simRegisterForTraitKeys:target:action: simRegister(forTraitKeys:target:action:)
UIWindowScene simUnregisterTraits: simUnregisterTraits(_:)
UIWindowScene requestGeometryUpdateWithPreferences:errorHandler: requestGeometryUpdate(_:errorHandler:)
UIContentUnavailableConfiguration +emptyConfiguration empty()
UIContentUnavailableConfiguration +loadingConfiguration loading()
UIContentUnavailableConfiguration +searchConfiguration search()
UIViewController transitionFromViewController:toViewController:duration:options:animations:completion: transition(from:to:duration:options:animations:completion:)
UIApplication canOpenURL: canOpenURL(_:)
UISplitViewControllerDelegate splitViewController:collapseSecondaryViewController:ontoPrimaryViewController: splitViewController(_:collapseSecondary:onto:)
UISplitViewControllerDelegate splitViewController:showDetailViewController:sender: splitViewController(_:showDetail:sender:)
UIView viewWithTag: viewWithTag(_:)
UIView bringSubviewToFront: bringSubviewToFront(_:)
UIView sendSubviewToBack: sendSubviewToBack(_:)
UIView exchangeSubviewAtIndex:withSubviewAtIndex: exchangeSubview(at:withSubviewAt:)
UIView willMoveToWindow: willMove(toWindow:)
UIView setNeedsDisplayInRect: setNeedsDisplay(_:)
UIView insertSubview:belowSubview: insertSubview(_:belowSubview:)
UIView insertSubview:aboveSubview: insertSubview(_:aboveSubview:)
UIImage imageByApplyingSymbolConfiguration: applyingSymbolConfiguration(_:)
UIImage +systemImageNamed: init(systemName:)
UIImage +systemImageNamed:withConfiguration: init(systemName:withConfiguration:)
UIImage +systemImageNamed:compatibleWithTraitCollection: init(systemName:compatibleWith:)
UIImage +systemImageNamed:variableValue:withConfiguration: init(systemName:variableValue:configuration:)
UIImage +imageNamed:inBundle:withConfiguration: init(named:in:with:)
UIImage +imageNamed:inBundle:variableValue:withConfiguration: init(named:in:variableValue:configuration:)
UIFont +systemFontOfSize: systemFont(ofSize:)
UIBarButtonItemBadge +badgeWithCount: count(_:)
UIBarButtonItemBadge +badgeWithString: string(_:)
UIBarButtonItemBadge +indicatorBadge indicator()
UIBarButtonItem +fixedSpaceItem fixedSpace()
UIBarButtonItem +fixedSpaceItemOfWidth: fixedSpace(_:)
UIBarButtonItem +flexibleSpaceItem flexibleSpace()
UITab initWithTitle:image:identifier:viewControllerProvider: init(title:image:identifier:viewControllerProvider:)
UISearchTab initWithViewControllerProvider: init(viewControllerProvider:)
UITabAccessory initWithContentView: init(contentView:)
UICornerRadius +fixedRadius: fixed(_:)
UICornerRadius +containerConcentricRadius containerConcentric()
UICornerRadius +containerConcentricRadiusWithMinimum: containerConcentric(minimum:)
UICornerConfiguration +capsuleConfiguration capsule()
UICornerConfiguration +capsuleConfigurationWithMaximumRadius: capsule(maximumRadius:)
UICornerConfiguration +configurationWithUniformRadius: corners(radius:)
UIBarButtonItem initWithImage:style:target:action: init(image:style:target:action:)
UIActivityIndicatorView initWithActivityIndicatorStyle: init(style:)
UIControl actionsForTarget:forControlEvent: actions(forTarget:forControlEvent:)
UIControl addAction:forControlEvents: addAction(_:for:)
UIControl removeAction:forControlEvents: removeAction(_:for:)
UIViewController addChildViewController: addChild(_:)
UIViewController removeFromParentViewController removeFromParent()
UIViewController willMoveToParentViewController: willMove(toParent:)
UIViewController didMoveToParentViewController: didMove(toParent:)
UIViewController prepareForSegue:sender: prepare(for:sender:)
UINavigationController popToViewController:animated: popToViewController(_:animated:)
UITableView cellForRowAtIndexPath: cellForRow(at:)
UITextField selectAll: selectAll(_:)
UISegmentedControl isEnabledForSegmentAtIndex: isEnabledForSegment(at:)
UISegmentedControl setTitle:forSegmentAtIndex: setTitle(_:forSegmentAt:)
UIStoryboardSegue initWithIdentifier:source:destination: init(identifier:source:destination:)
UIListContentConfiguration +cellConfiguration cell()
UIListContentConfiguration +subtitleCellConfiguration subtitleCell()
UIListContentConfiguration +valueCellConfiguration valueCell()
UIAlertController addTextFieldWithConfigurationHandler: addTextField(configurationHandler:)
NSParagraphStyle +defaultParagraphStyle default()
NSTextRange initWithLocation:endLocation: init(location:end:)
NSTextContentManager locationFromLocation:withOffset: location(_:offsetBy:)
NSTextContentManager offsetFromLocation:toLocation: offset(from:to:)
NSTextContentManager enumerateTextElementsFromLocation:options:usingBlock: enumerateTextElements(from:options:using:)
NSTextContentManager performEditingTransactionUsingBlock: performEditingTransaction(_:)
NSTextLayoutManager enumerateTextLayoutFragmentsFromLocation:options:usingBlock: enumerateTextLayoutFragments(from:options:using:)
NSTextLayoutManager enumerateTextSegmentsInRange:type:options:usingBlock: enumerateTextSegments(in:type:options:using:)
NSTextLayoutManager textLayoutFragmentForPosition: textLayoutFragment(for:)
NSTextLayoutManager textLayoutFragmentForLocation: textLayoutFragment(for:)
NSTextLayoutFragment drawAtPoint:inContext: draw(at:in:)
NSTextLineFragment drawAtPoint:inContext: draw(at:in:)
NSTextAttachment +registerTextAttachmentViewProviderClass:forFileType: registerViewProviderClass(_:forFileType:)
NSLayoutManager lineFragmentRectForGlyphAtIndex:effectiveRange: lineFragmentRect(forGlyphAt:effectiveRange:)
NSLayoutManager lineFragmentUsedRectForGlyphAtIndex:effectiveRange: lineFragmentUsedRect(forGlyphAt:effectiveRange:)
NSLayoutManager lineFragmentRectForGlyphAtIndex:effectiveRange:withoutAdditionalLayout: lineFragmentRect(forGlyphAt:effectiveRange:withoutAdditionalLayout:)
NSLayoutManager lineFragmentUsedRectForGlyphAtIndex:effectiveRange:withoutAdditionalLayout: lineFragmentUsedRect(forGlyphAt:effectiveRange:withoutAdditionalLayout:)
NSLayoutManager textContainerForGlyphAtIndex:effectiveRange: textContainer(forGlyphAt:effectiveRange:)
NSLayoutManager textContainerForGlyphAtIndex:effectiveRange:withoutAdditionalLayout: textContainer(forGlyphAt:effectiveRange:withoutAdditionalLayout:)
NSLayoutManager locationForGlyphAtIndex: location(forGlyphAt:)
NSLayoutManager propertyForGlyphAtIndex: propertyForGlyph(at:)
UICalendarViewDecoration +decorationWithColor:size: default(color:size:)
UICalendarViewDecoration +decorationWithImage:color:size: image(_:color:size:)
UICalendarViewDecoration initWithCustomViewProvider: init(customViewProvider:)
UICalendarViewDelegate calendarView:decorationForDateComponents: calendarView(_:decorationFor:)
UICalendarView setVisibleDateComponents:animated: setVisible(_:animated:)
UICalendarSelectionMultiDate setSelectedDates:animated: setSelectedDates(_:animated:)
UICalendarSelectionSingleDate setSelectedDate:animated: setSelected(_:animated:)
NSCollectionLayoutDimension +fractionalWidthDimension: fractionalWidth(_:)
NSCollectionLayoutDimension +fractionalHeightDimension: fractionalHeight(_:)
UIImageReader imageWithData: image(data:)
UIImageReader imageWithContentsOfFileURL: image(contentsOf:)
UIFontMetrics scaledValueForValue: scaledValue(for:)
UIFontMetrics scaledValueForValue:compatibleWithTraitCollection: scaledValue(for:compatibleWith:)
NSCollectionLayoutDimension +absoluteDimension: absolute(_:)
NSCollectionLayoutDimension +estimatedDimension: estimated(_:)
NSCollectionLayoutEdgeSpacing +spacingForLeading:top:trailing:bottom: init(leading:top:trailing:bottom:)
NSCollectionLayoutSpacing +fixedSpacing: fixed(_:)
NSCollectionLayoutSpacing +flexibleSpacing: flexible(_:)
NSCollectionLayoutGroup +horizontalGroupWithLayoutSize:repeatingSubitem:count: horizontal(layoutSize:repeatingSubitem:count:)
NSCollectionLayoutGroup +horizontalGroupWithLayoutSize:subitem:count: horizontal(layoutSize:subitem:count:)
NSCollectionLayoutGroup +horizontalGroupWithLayoutSize:subitems: horizontal(layoutSize:subitems:)
NSCollectionLayoutGroup +verticalGroupWithLayoutSize:repeatingSubitem:count: vertical(layoutSize:repeatingSubitem:count:)
NSCollectionLayoutGroup +verticalGroupWithLayoutSize:subitem:count: vertical(layoutSize:subitem:count:)
NSCollectionLayoutGroup +verticalGroupWithLayoutSize:subitems: vertical(layoutSize:subitems:)
NSCollectionLayoutGroup +customGroupWithLayoutSize:itemProvider: custom(layoutSize:itemProvider:)
NSCollectionLayoutDecorationItem +backgroundDecorationItemWithElementKind: background(elementKind:)
UIListContentConfiguration +plainHeaderConfiguration plainHeader()
UIListContentConfiguration +headerConfiguration header()
UIListContentConfiguration +footerConfiguration footer()
UIListContentConfiguration +plainFooterConfiguration plainFooter()
UIListContentConfiguration +prominentInsetGroupedHeaderConfiguration prominentInsetGroupedHeader()
UIListContentConfiguration +extraProminentInsetGroupedHeaderConfiguration extraProminentInsetGroupedHeader()
UIListContentConfiguration +groupedHeaderConfiguration groupedHeader()
UIListContentConfiguration +groupedFooterConfiguration groupedFooter()
UIBackgroundConfiguration +clearConfiguration clear()
UIBackgroundConfiguration +listPlainCellConfiguration listPlainCell()
UIBackgroundConfiguration +listGroupedCellConfiguration listGroupedCell()
UIBackgroundConfiguration +listCellConfiguration listCell()
UIBackgroundConfiguration +listHeaderConfiguration listHeader()
UIBackgroundConfiguration +listFooterConfiguration listFooter()
UIBackgroundConfiguration +listPlainHeaderFooterConfiguration listPlainHeaderFooter()
UIBackgroundConfiguration +listGroupedHeaderFooterConfiguration listGroupedHeaderFooter()
UIBackgroundConfiguration resolvedBackgroundColorForTintColor: resolvedBackgroundColor(for:)
UIBackgroundConfiguration resolvedStrokeColorForTintColor: resolvedStrokeColor(for:)
UIBackgroundConfiguration simUpdatedWhenOn: simUpdated(whenOn:)
UICellConfigurationState setCustomState:forKey: setCustomState(_:forKey:)
UIViewConfigurationState setCustomState:forKey: setCustomState(_:forKey:)
UITableViewCell updateConfigurationUsingState: updateConfiguration(using:)
UITableViewHeaderFooterView updateConfigurationUsingState: updateConfiguration(using:)
UICollectionViewCompositionalLayout +layoutWithListConfiguration: list(using:)
NSCollectionLayoutSection +sectionWithListConfiguration:layoutEnvironment: list(using:layoutEnvironment:)
UICollectionViewCompositionalLayout initWithSectionProvider: init(sectionProvider:)
UICollectionViewCell updateConfigurationUsingState: updateConfiguration(using:)
UIView +animateWithSpringDuration:bounce:initialSpringVelocity:delay:options:animations:completion: animate(springDuration:bounce:initialSpringVelocity:delay:options:animations:completion:)
UIButton +systemButtonWithPrimaryAction: systemButton(primaryAction:)
UIAlertView dismissWithClickedButtonIndex:animated: dismiss(withClickedButtonIndex:animated:)
UIApplicationDelegate application:openURL:options: application(_:open:options:)
UIResponder buildMenuWithBuilder: buildMenu(with:)
UIMenuBuilder menuForIdentifier: menu(for:)
UIMenuBuilder actionForIdentifier: action(for:)
UIMenuBuilder replaceMenuForIdentifier:withMenu: replace(menu:with:)
UIMenuBuilder replaceChildrenOfMenuForIdentifier:fromChildrenBlock: replaceChildren(ofMenu:from:)
UIMenuBuilder insertSiblingMenu:beforeMenuForIdentifier: insertSibling(_:beforeMenu:)
UIMenuBuilder insertSiblingMenu:afterMenuForIdentifier: insertSibling(_:afterMenu:)
UIMenuBuilder insertChildMenu:atStartOfMenuForIdentifier: insertChild(_:atStartOfMenu:)
UIMenuBuilder insertChildMenu:atEndOfMenuForIdentifier: insertChild(_:atEndOfMenu:)
UIMenuBuilder removeMenuForIdentifier: remove(menu:)
UIImpactFeedbackGenerator impactOccurredWithIntensity: impactOccurred(intensity:)
UIImpactFeedbackGenerator impactOccurredAtLocation: impactOccurred(at:)
UIImpactFeedbackGenerator impactOccurredWithIntensity:atLocation: impactOccurred(intensity:at:)
UISelectionFeedbackGenerator selectionChangedAtLocation: selectionChanged(at:)
UINotificationFeedbackGenerator notificationOccurred:atLocation: notificationOccurred(_:at:)
UIButtonConfiguration +plainButtonConfiguration plain()
UIButtonConfiguration +tintedButtonConfiguration tinted()
UIButtonConfiguration +grayButtonConfiguration gray()
UIButtonConfiguration +filledButtonConfiguration filled()
UIButtonConfiguration +borderlessButtonConfiguration borderless()
UIButtonConfiguration +borderedButtonConfiguration bordered()
UIButtonConfiguration +borderedTintedButtonConfiguration borderedTinted()
UIButtonConfiguration +borderedProminentButtonConfiguration borderedProminent()
UIButtonConfiguration +glassButtonConfiguration glass()
UIButtonConfiguration +prominentGlassButtonConfiguration prominentGlass()
UIButtonConfiguration +clearGlassButtonConfiguration clearGlass()
UIButtonConfiguration +prominentClearGlassButtonConfiguration prominentClearGlass()
"""
anchors = ""
for relation, name in [("EqualTo", "equalTo"), ("GreaterThanOrEqualTo", "greaterThanOrEqualTo"), ("LessThanOrEqualTo", "lessThanOrEqualTo")]:
    anchors += f"NSLayoutAnchor constraint{relation}Anchor: constraint({name}:)\n"
    anchors += f"NSLayoutAnchor constraint{relation}Anchor:constant: constraint({name}:constant:)\n"
    anchors += f"NSLayoutDimension constraint{relation}Constant: constraint({name}Constant:)\n"
    anchors += f"NSLayoutDimension constraint{relation}Anchor:multiplier: constraint({name}:multiplier:)\n"
    anchors += f"NSLayoutDimension constraint{relation}Anchor:multiplier:constant: constraint({name}:multiplier:constant:)\n"
    system = relation.replace("To", "ToSystemSpacing")
    for cls, word in [("NSLayoutXAxisAnchor", "After"), ("NSLayoutYAxisAnchor", "Below")]:
        anchors += f"{cls} constraint{system}{word}Anchor:multiplier: constraint({name}SystemSpacing{word}:multiplier:)\n"
METHODS += anchors

PROPERTIES = """
UIScrollEdgeEffectStyle automaticStyle automatic class
UIScrollEdgeEffectStyle softStyle soft class
UIScrollEdgeEffectStyle hardStyle hard class
UIView layoutMarginsGuide layoutMarginsGuide
UIColor tintColor tintColor instance=no
UIViewController childViewControllers children
UIViewController childViewControllerForStatusBarStyle childForStatusBarStyle
UIViewController childViewControllerForStatusBarHidden childForStatusBarHidden
UIViewController childViewControllerForHomeIndicatorAutoHidden childForHomeIndicatorAutoHidden
UIViewController childViewControllerForScreenEdgesDeferringSystemGestures childForScreenEdgesDeferringSystemGestures
UIViewController movingToParentViewController isMovingToParent
UIViewController movingFromParentViewController isMovingFromParent
UIViewController parentViewController parent
UIViewController presentedViewController presentedViewController
UIViewController presentingViewController presentingViewController
UIListContentConfiguration directionalLayoutMargins directionalLayoutMargins
UIScreen mainScreen main class
UIApplication sharedApplication shared class
UIDevice currentDevice current class
UIStoryboardSegue sourceViewController source
UIStoryboardSegue destinationViewController destination
"""
GLOBALS = """
NSTextStorageWillProcessEditingNotification NSTextStorage.willProcessEditingNotification
NSTextStorageDidProcessEditingNotification NSTextStorage.didProcessEditingNotification
UIAccessibilityCustomActionCategoryEdit UIAccessibilityCustomAction.editCategory
UIStackViewSpacingUseDefault UIStackView.spacingUseDefault
UIStackViewSpacingUseSystem UIStackView.spacingUseSystem
UIApplicationBackgroundFetchIntervalMinimum UIApplication.backgroundFetchIntervalMinimum
UIApplicationBackgroundFetchIntervalNever UIApplication.backgroundFetchIntervalNever
UIPageViewControllerOptionSpineLocationKey UIPageViewController.OptionsKey.spineLocation
UIPageViewControllerOptionInterPageSpacingKey UIPageViewController.OptionsKey.interPageSpacing
UITransitionContextFromViewControllerKey UITransitionContextViewControllerKey.from
UITransitionContextToViewControllerKey UITransitionContextViewControllerKey.to
UITransitionContextFromViewKey UITransitionContextViewKey.from
UITransitionContextToViewKey UITransitionContextViewKey.to
UIAccessibilityFocusedElementKey UIAccessibility.focusedElementUserInfoKey
UIAccessibilityUnfocusedElementKey UIAccessibility.unfocusedElementUserInfoKey
UIAccessibilityAssistiveTechnologyKey UIAccessibility.assistiveTechnologyUserInfoKey
UISplitViewControllerAutomaticDimension UISplitViewController.automaticDimension
UIKeyboardWillShowNotification UIResponder.keyboardWillShowNotification
UIKeyboardDidShowNotification UIResponder.keyboardDidShowNotification
UIKeyboardWillHideNotification UIResponder.keyboardWillHideNotification
UIKeyboardDidHideNotification UIResponder.keyboardDidHideNotification
UIKeyboardWillChangeFrameNotification UIResponder.keyboardWillChangeFrameNotification
UIKeyboardDidChangeFrameNotification UIResponder.keyboardDidChangeFrameNotification
UIKeyboardFrameBeginUserInfoKey UIResponder.keyboardFrameBeginUserInfoKey
UIKeyboardFrameEndUserInfoKey UIResponder.keyboardFrameEndUserInfoKey
UIKeyboardAnimationDurationUserInfoKey UIResponder.keyboardAnimationDurationUserInfoKey
UIKeyboardAnimationCurveUserInfoKey UIResponder.keyboardAnimationCurveUserInfoKey
UIKeyboardIsLocalUserInfoKey UIResponder.keyboardIsLocalUserInfoKey
UIApplicationOpenURLOptionsSourceApplicationKey UIApplication.OpenURLOptionsKey.sourceApplication
UIApplicationOpenURLOptionsAnnotationKey UIApplication.OpenURLOptionsKey.annotation
UIApplicationOpenURLOptionsOpenInPlaceKey UIApplication.OpenURLOptionsKey.openInPlace
UIApplicationOpenSettingsURLString UIApplication.openSettingsURLString
UIApplicationOpenNotificationSettingsURLString UIApplication.openNotificationSettingsURLString
UITableViewAutomaticDimension UITableView.automaticDimension
UITableViewIndexSearch UITableView.indexSearch
UIApplicationLaunchOptionsURLKey UIApplication.LaunchOptionsKey.url
UIApplicationLaunchOptionsSourceApplicationKey UIApplication.LaunchOptionsKey.sourceApplication
UIApplicationLaunchOptionsAnnotationKey UIApplication.LaunchOptionsKey.annotation
UIApplicationLaunchOptionsRemoteNotificationKey UIApplication.LaunchOptionsKey.remoteNotification
UIApplicationLaunchOptionsLocalNotificationKey UIApplication.LaunchOptionsKey.localNotification
UIApplicationLaunchOptionsLocationKey UIApplication.LaunchOptionsKey.location
UIApplicationLaunchOptionsUserActivityDictionaryKey UIApplication.LaunchOptionsKey.userActivityDictionary
UIApplicationLaunchOptionsUserActivityTypeKey UIApplication.LaunchOptionsKey.userActivityType
UIApplicationLaunchOptionsBluetoothCentralsKey UIApplication.LaunchOptionsKey.bluetoothCentrals
UIApplicationLaunchOptionsBluetoothPeripheralsKey UIApplication.LaunchOptionsKey.bluetoothPeripherals
UIApplicationLaunchOptionsShortcutItemKey UIApplication.LaunchOptionsKey.shortcutItem
UIWindowDidBecomeVisibleNotification UIWindow.didBecomeVisibleNotification
UIWindowDidBecomeHiddenNotification UIWindow.didBecomeHiddenNotification
UIWindowDidBecomeKeyNotification UIWindow.didBecomeKeyNotification
UIWindowDidResignKeyNotification UIWindow.didResignKeyNotification
UISceneWillConnectNotification UIScene.willConnectNotification
UISceneDidDisconnectNotification UIScene.didDisconnectNotification
UISceneDidActivateNotification UIScene.didActivateNotification
UISceneWillDeactivateNotification UIScene.willDeactivateNotification
UISceneWillEnterForegroundNotification UIScene.willEnterForegroundNotification
UISceneDidEnterBackgroundNotification UIScene.didEnterBackgroundNotification
UIMenuControllerWillShowMenuNotification UIMenuController.willShowMenuNotification
UIMenuControllerDidShowMenuNotification UIMenuController.didShowMenuNotification
UIMenuControllerWillHideMenuNotification UIMenuController.willHideMenuNotification
UIMenuControllerDidHideMenuNotification UIMenuController.didHideMenuNotification
UIMenuControllerMenuFrameDidChangeNotification UIMenuController.menuFrameDidChangeNotification
UIPasteboardChangedNotification UIPasteboard.changedNotification
UITableViewSelectionDidChangeNotification UITableView.selectionDidChangeNotification
UIApplicationDidChangeStatusBarOrientationNotification UIApplication.didChangeStatusBarOrientationNotification
UIApplicationWillChangeStatusBarOrientationNotification UIApplication.willChangeStatusBarOrientationNotification
UIApplicationDidChangeStatusBarFrameNotification UIApplication.didChangeStatusBarFrameNotification
UIApplicationWillChangeStatusBarFrameNotification UIApplication.willChangeStatusBarFrameNotification
UIContentSizeCategoryDidChangeNotification UIContentSizeCategory.didChangeNotification
UITextInputCurrentInputModeDidChangeNotification UITextInputMode.currentInputModeDidChangeNotification
UIViewNoIntrinsicMetric UIView.noIntrinsicMetric
UILayoutFittingCompressedSize UIView.layoutFittingCompressedSize
UILayoutFittingExpandedSize UIView.layoutFittingExpandedSize
UITextFieldTextDidBeginEditingNotification UITextField.textDidBeginEditingNotification
UITextFieldTextDidEndEditingNotification UITextField.textDidEndEditingNotification
UITextFieldTextDidChangeNotification UITextField.textDidChangeNotification
UITextViewTextDidBeginEditingNotification UITextView.textDidBeginEditingNotification
UITextViewTextDidChangeNotification UITextView.textDidChangeNotification
UITextViewTextDidEndEditingNotification UITextView.textDidEndEditingNotification
UICollectionElementKindSectionHeader UICollectionView.elementKindSectionHeader
UICollectionElementKindSectionFooter UICollectionView.elementKindSectionFooter
UIAccessibilityTraitNone UIAccessibilityTraits.none
UIAccessibilityTraitButton UIAccessibilityTraits.button
UIAccessibilityTraitLink UIAccessibilityTraits.link
UIAccessibilityTraitHeader UIAccessibilityTraits.header
UIAccessibilityTraitSearchField UIAccessibilityTraits.searchField
UIAccessibilityTraitImage UIAccessibilityTraits.image
UIAccessibilityTraitSelected UIAccessibilityTraits.selected
UIAccessibilityTraitPlaysSound UIAccessibilityTraits.playsSound
UIAccessibilityTraitKeyboardKey UIAccessibilityTraits.keyboardKey
UIAccessibilityTraitStaticText UIAccessibilityTraits.staticText
UIAccessibilityTraitSummaryElement UIAccessibilityTraits.summaryElement
UIAccessibilityTraitNotEnabled UIAccessibilityTraits.notEnabled
UIAccessibilityTraitUpdatesFrequently UIAccessibilityTraits.updatesFrequently
UIAccessibilityTraitStartsMediaSession UIAccessibilityTraits.startsMediaSession
UIAccessibilityTraitAdjustable UIAccessibilityTraits.adjustable
UIAccessibilityTraitAllowsDirectInteraction UIAccessibilityTraits.allowsDirectInteraction
UIAccessibilityTraitCausesPageTurn UIAccessibilityTraits.causesPageTurn
UIAccessibilityTraitTabBar UIAccessibilityTraits.tabBar
UIAccessibilityTraitToggleButton UIAccessibilityTraits.toggleButton
UIWindowSceneSessionRoleApplication UISceneSessionRole.windowApplication
UIApplicationDidFinishLaunchingNotification UIApplication.didFinishLaunchingNotification
UIApplicationDidBecomeActiveNotification UIApplication.didBecomeActiveNotification
UIApplicationWillResignActiveNotification UIApplication.willResignActiveNotification
UIApplicationDidEnterBackgroundNotification UIApplication.didEnterBackgroundNotification
UIApplicationWillEnterForegroundNotification UIApplication.willEnterForegroundNotification
UIApplicationWillTerminateNotification UIApplication.willTerminateNotification
UIApplicationDidReceiveMemoryWarningNotification UIApplication.didReceiveMemoryWarningNotification
UIApplicationSignificantTimeChangeNotification UIApplication.significantTimeChangeNotification
UIApplicationUserDidTakeScreenshotNotification UIApplication.userDidTakeScreenshotNotification
UIApplicationBackgroundRefreshStatusDidChangeNotification UIApplication.backgroundRefreshStatusDidChangeNotification
UIApplicationProtectedDataWillBecomeUnavailable UIApplication.protectedDataWillBecomeUnavailableNotification
UIApplicationProtectedDataDidBecomeAvailable UIApplication.protectedDataDidBecomeAvailableNotification
UIDeviceOrientationDidChangeNotification UIDevice.orientationDidChangeNotification
UIDeviceBatteryStateDidChangeNotification UIDevice.batteryStateDidChangeNotification
UIDeviceBatteryLevelDidChangeNotification UIDevice.batteryLevelDidChangeNotification
UIDeviceProximityStateDidChangeNotification UIDevice.proximityStateDidChangeNotification
UIBackgroundTaskInvalid UIBackgroundTaskIdentifier.invalid
UIFontFeatureTypeIdentifierKey UIFontDescriptor.FeatureKey.featureIdentifier
UIFontFeatureSelectorIdentifierKey UIFontDescriptor.FeatureKey.typeIdentifier
UIFontDescriptorFamilyAttribute UIFontDescriptor.AttributeName.family
UIFontDescriptorNameAttribute UIFontDescriptor.AttributeName.name
UIFontDescriptorFaceAttribute UIFontDescriptor.AttributeName.face
UIFontDescriptorSizeAttribute UIFontDescriptor.AttributeName.size
UIFontDescriptorTraitsAttribute UIFontDescriptor.AttributeName.traits
UIFontDescriptorFeatureSettingsAttribute UIFontDescriptor.AttributeName.featureSettings
UIFontDescriptorTextStyleAttribute UIFontDescriptor.AttributeName.textStyle
UIFontSymbolicTrait UIFontDescriptor.TraitKey.symbolic
UIFontWeightTrait UIFontDescriptor.TraitKey.weight
UIFontWidthTrait UIFontDescriptor.TraitKey.width
UIFontSlantTrait UIFontDescriptor.TraitKey.slant
UIAccessibilityScreenChangedNotification UIAccessibilityNotifications.screenChanged
UIAccessibilityLayoutChangedNotification UIAccessibilityNotifications.layoutChanged
UIAccessibilityAnnouncementNotification UIAccessibilityNotifications.announcement
UIAccessibilityPageScrolledNotification UIAccessibilityNotifications.pageScrolled
"""
for menu in """Application File Edit View Window Help Format About Preferences Services Hide Quit NewScene Open OpenRecent Close Print Document UndoRedo StandardEdit
Find Replace Share TextStyle Spelling Substitutions Transformations Speech Lookup Learn Font TextSize TextColor Alignment Toolbar Sidebar Fullscreen MinimizeAndZoom
BringAllToFront Root""".split(): GLOBALS += f"UIMenu{menu} UIMenu.Identifier.{menu[0].lower()}{menu[1:]}\n"
for key in "UpArrow DownArrow LeftArrow RightArrow Escape PageUp PageDown Home End Delete".split(): GLOBALS += f"UIKeyInput{key} UIKeyCommand.input{key}\n"
ENUMERATORS = """
UIFontDescriptorTraitItalic traitItalic
UIFontDescriptorTraitBold traitBold
UIFontDescriptorTraitMonoSpace traitMonoSpace
UIFontDescriptorTraitExpanded traitExpanded
UIFontDescriptorTraitCondensed traitCondensed
UIBarButtonItemStyleProminent prominent
UIUserInterfaceIdiomPhone phone
UIUserInterfaceIdiomPad pad
UIControlEventAllEvents allEvents
"""

def rows(text): return [line.split(None, 2) for line in text.strip().splitlines()]

def nested(name):
    if name in STAY: return STAY[name]
    for outer in sorted(OUTER, key=len, reverse=True):
        if name.startswith(outer) and len(name) > len(outer) and name[len(outer)].isupper(): return f"{outer}.{name[len(outer):]}"

KEYS = []  # attributed string keys: Swift puts them in NSAttributedString.Key by their type
def write(module, folder, found):
    explicit = dict(r for r in rows(TYPES))
    out = [f"# Written by scripts/make-apinotes.py.", f"Name: {module}"]
    names = {}
    for name in found: names[name] = explicit.get(name) or (nested(name) if found[name] not in ("class", "protocol") else None)
    names = {k: v for k, v in names.items() if v and v != k}
    classes = {}
    if module == "UIKit":
        for cls, selector, swift in rows(METHODS):
            kind = "Class" if selector.startswith("+") else "Instance"
            classes.setdefault(cls, {}).setdefault("Methods", []).append((selector.lstrip("+"), kind, swift))
        for cls, prop, rest in rows(PROPERTIES):
            parts = rest.split()
            kind = "Class" if len(parts) > 1 else "Instance"
            classes.setdefault(cls, {}).setdefault("Properties", []).append((prop, kind, parts[0]))
    class_names = {k for k, v in names.items() if found.get(k) == "class"}
    protocols = {c for c in classes if found.get(c) == "protocol"}
    for section_name, members in (("Classes", (set(classes) - protocols) | class_names), ("Protocols", protocols)):
        if not members: continue
        out.append(section_name + ":")
        for cls in sorted(members):
            out.append(f"- Name: {cls}")
            if cls in class_names: out.append(f"  SwiftName: {names[cls]}")
            for section in ("Methods", "Properties"):
                rowset = classes.get(cls, {}).get(section)
                if not rowset: continue
                out.append(f"  {section}:")
                for what, kind, swift in rowset:
                    out += [f"  - {'Selector' if section == 'Methods' else 'Name'}: {chr(39)}{what}{chr(39)}", *( [f"    MethodKind: {kind}"] if section == "Methods" else [f"    PropertyKind: {kind}"]), f"    SwiftName: '{swift}'"]
    if module == "UIKit":
        out.append("Globals:")
        for name, swift in [*(r[:2] for r in rows(GLOBALS)), *KEYS]: out += [f"- Name: {name}", f"  SwiftName: {swift}"]
        out.append("Enumerators:")
        for name, swift in (r[:2] for r in rows(ENUMERATORS)): out += [f"- Name: {name}", f"  SwiftName: {swift}"]
    for section, kind in (("Tags", "enum"), ("Typedefs", "typedef")):
        chosen = [n for n in sorted(names) if found.get(n) in (kind,)]
        if chosen:
            out.append(section + ":")
            for n in chosen: out += [f"- Name: {n}", f"  SwiftName: {names[n]}"]
    (folder / f"{module}.apinotes").write_text("\n".join(out) + "\n")

if __name__ == "__main__":
    import re
    headers, folder = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    text = "\n".join(p.read_text() for p in sorted((headers / "UIKit").glob("*.h")))
    found = {}
    for m in re.finditer(r"NS_(?:ENUM|OPTIONS)\(\w+,\s*(\w+)\)", text): found[m[1]] = "enum"
    for m in re.finditer(r"typedef [^;{]*?(\w+)\s+NS_(?:TYPED|STRING)\w*ENUM;", text): found[m[1]] = "typedef"
    for m in re.finditer(r"typedef [^;{]*?\(\^(\w+)\)", text): found[m[1]] = "typedef"
    for m in re.finditer(r"@protocol (\w+)[^;{]*?\n", text): found[m[1]] = "protocol"
    for m in re.finditer(r"@interface (\w+)\s*(?:<[^:>]*>)?\s*:", text): found[m[1]] = "class"
    keys = re.findall(r"NSAttributedStringKey const NS(\w+)AttributeName", text)
    if (folder / "Foundation.apinotes").exists():  # only the custom compiler's overlay nests the type
        KEYS[:] = [(f"NS{k}AttributeName", k[0].lower() + k[1:]) for k in keys] + [("UITrackingRunLoopMode", "tracking")]
    write("UIKit", folder, found)
