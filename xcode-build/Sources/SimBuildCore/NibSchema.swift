/// What Interface Builder's element and attribute names mean in UIKit.
/// Enum values are the raw values of UIKit's own enums.
enum NibSchema {
    enum Rule {
        /// Same meaning, possibly under another property name.
        case bool(String), number(String), string(String), localized(String), image(String)
        case choice(String, [String: Int])
        /// Passed to the initializer instead of being set afterwards.
        case create(String, [String: Int])
        /// Has no effect at run time.
        case ignore
        /// Matters, but is written by code that looks at the element.
        case handled
    }

    struct Element {
        var className: String
        var parent: String?
        var rules: [String: Rule] = [:]
    }

    static func rule(_ attribute: String, of element: String) -> Rule? {
        var name: String? = element
        while let current = name, let entry = elements[current] {
            if let rule = entry.rules[attribute] { return rule }
            name = entry.parent
        }
        return common[attribute]
    }

    static func isKind(_ element: String, of ancestor: String) -> Bool {
        var name: String? = element
        while let current = name {
            if current == ancestor { return true }
            name = elements[current]?.parent
        }
        return false
    }

    private static func bools(_ names: String...) -> [String: Rule] {
        Dictionary(uniqueKeysWithValues: names.map { ($0, .bool($0)) })
    }
    private static func numbers(_ names: String...) -> [String: Rule] {
        Dictionary(uniqueKeysWithValues: names.map { ($0, .number($0)) })
    }

    private static let common: [String: Rule] = [
        "id": .handled, "key": .handled, "customClass": .handled, "customModule": .handled, "customModuleProvider": .handled,
        "userLabel": .ignore, "sceneMemberID": .ignore, "misplaced": .ignore, "ambiguous": .ignore, "verifyAmbiguity": .ignore,
        "fixedFrame": .ignore, "placeholderIntrinsicWidth": .ignore, "placeholderIntrinsicHeight": .ignore,
        "simulatedAppContext": .ignore, "colorLabel": .ignore, "useStoryboardIdentifierAsRestorationIdentifier": .ignore,
        "autoresizesArchivedViewToFullSize": .ignore, "restorationIdentifier": .string("restorationIdentifier"),
    ]

    static let lineBreakModes = ["wordwrap": 0, "wordwrapping": 0, "characterwrap": 1, "charwrapping": 1, "clip": 2, "clipping": 2,
                                 "headtruncation": 3, "truncatinghead": 3, "tailtruncation": 4, "truncatingtail": 4,
                                 "middletruncation": 5, "truncatingmiddle": 5]
    static let textAlignments = ["left": 0, "center": 1, "right": 2, "justified": 3, "natural": 4]
    static let states = ["normal": 0, "highlighted": 1, "disabled": 2, "selected": 4, "focused": 8]
    static let events = ["touchDown": 1, "touchDownRepeat": 2, "touchDragInside": 4, "touchDragOutside": 8, "touchDragEnter": 16,
                         "touchDragExit": 32, "touchUpInside": 64, "touchUpOutside": 128, "touchCancel": 256, "valueChanged": 4096,
                         "primaryActionTriggered": 8192, "menuActionTriggered": 16384, "editingDidBegin": 65536,
                         "editingChanged": 131072, "editingDidEnd": 262144, "editingDidEndOnExit": 524288]
    static let layoutAttributes = ["left": 1, "right": 2, "top": 3, "bottom": 4, "leading": 5, "trailing": 6, "width": 7, "height": 8,
                                   "centerX": 9, "centerY": 10, "baseline": 11, "lastBaseline": 11, "firstBaseline": 12,
                                   "leftMargin": 13, "rightMargin": 14, "topMargin": 15, "bottomMargin": 16, "leadingMargin": 17,
                                   "trailingMargin": 18, "centerXWithinMargins": 19, "centerYWithinMargins": 20]
    static let autoresizing = ["flexibleMinX": 1, "widthSizable": 2, "flexibleMaxX": 4, "flexibleMinY": 8, "heightSizable": 16,
                               "flexibleMaxY": 32]
    static let accessibilityTraits = ["button": 1, "link": 2, "image": 4, "selected": 8, "playsSound": 16, "keyboardKey": 32,
                                      "staticText": 64, "summaryElement": 128, "notEnabled": 256, "updatesFrequently": 512,
                                      "searchField": 1024, "startsMediaSession": 2048, "adjustable": 4096,
                                      "allowsDirectInteraction": 8192, "causesPageTurn": 16384, "tabBar": 32768, "header": 65536]
    static let dataDetectors = ["phoneNumber": 1, "link": 2, "address": 4, "calendarEvent": 8, "shipmentTrackingNumber": 16,
                                "flightNumber": 32, "lookupSuggestion": 64]
    static let edges = ["top": 1, "left": 2, "bottom": 4, "right": 8]
    static let popoverArrows = ["up": 1, "down": 2, "left": 4, "right": 8]
    static let fontWeights = ["ultraLight": -0.8, "thin": -0.6, "light": -0.4, "regular": 0, "medium": 0.23, "semibold": 0.3,
                              "bold": 0.4, "heavy": 0.56, "black": 0.62]
    static let blurStyles = ["extraLight": 0, "light": 1, "dark": 2, "extraDark": 3, "regular": 4, "prominent": 5,
                             "systemUltraThinMaterial": 6, "systemThinMaterial": 7, "systemMaterial": 8, "systemThickMaterial": 9,
                             "systemChromeMaterial": 10,
                             "systemUltraThinMaterialLight": 11, "systemThinMaterialLight": 12, "systemMaterialLight": 13,
                             "systemThickMaterialLight": 14, "systemChromeMaterialLight": 15,
                             "systemUltraThinMaterialDark": 16, "systemThinMaterialDark": 17, "systemMaterialDark": 18,
                             "systemThickMaterialDark": 19, "systemChromeMaterialDark": 20]
    static let vibrancyStyles = ["label": 0, "secondaryLabel": 1, "tertiaryLabel": 2, "quaternaryLabel": 3,
                                 "fill": 4, "secondaryFill": 5, "tertiaryFill": 6, "separator": 7]
    private static let metalFormats = ["Invalid": 0, "BGRA8Unorm": 80, "BGRA8Unorm_sRGB": 81, "BGR10A2Unorm": 94, "RGBA16Float": 115,
                                       "BGRA10_XR": 552, "BGRA10_XR_sRGB": 553, "BGR10_XR": 554, "BGR10_XR_sRGB": 555, "Depth16Unorm": 250,
                                       "Depth32Float": 252, "Stencil8": 253, "Depth32Float_Stencil8": 260]
    static let presentationStyles = ["automatic": -2, "fullScreen": 0, "pageSheet": 1, "formSheet": 2, "currentContext": 3, "custom": 4,
                                     "overFullScreen": 5, "overCurrentContext": 6, "popover": 7]
    static let transitionStyles = ["coverVertical": 0, "flipHorizontal": 1, "crossDissolve": 2, "partialCurl": 3]
    private static let threeWay = ["default": 0, "no": 1, "yes": 2]
    private static let bars = ["default": 0, "black": 1]
    private static let scrollDirections = ["vertical": 0, "horizontal": 1]
    private static let accessories = ["none": 0, "disclosureIndicator": 1, "detailDisclosureButton": 2, "checkmark": 3, "detailButton": 4]

    static let textInputTraits: [String: Rule] = [
        "key": .handled,
        "autocapitalizationType": .choice("autocapitalizationType", ["none": 0, "words": 1, "sentences": 2, "allCharacters": 3]),
        "autocorrectionType": .choice("autocorrectionType", threeWay),
        "spellCheckingType": .choice("spellCheckingType", threeWay),
        "smartQuotesType": .choice("smartQuotesType", threeWay),
        "smartDashesType": .choice("smartDashesType", threeWay),
        "smartInsertDeleteType": .choice("smartInsertDeleteType", threeWay),
        "keyboardType": .choice("keyboardType", ["default": 0, "alphabet": 1, "asciiCapable": 1, "numbersAndPunctuation": 2, "URL": 3,
                                                 "numberPad": 4, "phonePad": 5, "namePhonePad": 6, "emailAddress": 7, "decimalPad": 8,
                                                 "twitter": 9, "webSearch": 10, "ASCIICapableNumberPad": 11]),
        "keyboardAppearance": .choice("keyboardAppearance", ["default": 0, "dark": 1, "alert": 1, "light": 2]),
        "returnKeyType": .choice("returnKeyType", ["default": 0, "go": 1, "google": 2, "join": 3, "next": 4, "route": 5, "search": 6,
                                                   "send": 7, "yahoo": 8, "done": 9, "emergencyCall": 10, "continue": 11]),
        "enablesReturnKeyAutomatically": .bool("enablesReturnKeyAutomatically"),
        "secureTextEntry": .bool("secureTextEntry"),
        "textContentType": .string("textContentType"),
    ]

    static let elements: [String: Element] = [
        "view": Element(className: "UIView", rules: bools(
            "opaque", "hidden", "userInteractionEnabled", "multipleTouchEnabled", "clearsContextBeforeDrawing", "autoresizesSubviews",
            "translatesAutoresizingMaskIntoConstraints", "preservesSuperviewLayoutMargins", "insetsLayoutMarginsFromSafeArea"
        ).merging(numbers("alpha", "tag")) { $1 }.merging([
            "clipsSubviews": .bool("clipsToBounds"),
            "layoutMarginsFollowReadableWidth": .bool("followsReadableWidth"),
            "contentMode": .choice("contentMode", ["scaletofill": 0, "scaleaspectfit": 1, "scaleaspectfill": 2, "redraw": 3, "center": 4,
                                                   "top": 5, "bottom": 6, "left": 7, "right": 8, "topleft": 9, "topright": 10,
                                                   "bottomleft": 11, "bottomright": 12]),
            "semanticContentAttribute": .choice("semanticContentAttribute", ["unspecified": 0, "playback": 1, "spatial": 2,
                                                                             "forceLeftToRight": 3, "forceRightToLeft": 4]),
            "tintAdjustmentMode": .choice("tintAdjustmentMode", ["automatic": 0, "normal": 1, "dimmed": 2]),
            "horizontalHuggingPriority": .handled, "verticalHuggingPriority": .handled,
            "horizontalCompressionResistancePriority": .handled, "verticalCompressionResistancePriority": .handled,
        ]) { $1 }),
        // In the files of apps from before storyboards
        "window": Element(className: "UIWindow", parent: "view", rules: ["resizesToFullScreen": .create("resizesToFullScreen", ["NO": 0, "YES": 1]), "visibleAtLaunch": .ignore]),
        "containerView": Element(className: "UIView", parent: "view"),
        "tableViewCellContentView": Element(className: "UIView", parent: "view", rules: ["tableViewCell": .ignore]),
        "collectionViewCellContentView": Element(className: "UIView", parent: "view"),
        "collectionReusableView": Element(className: "UICollectionReusableView", parent: "view",
                                          rules: ["reuseIdentifier": .handled]),
        "visualEffectView": Element(className: "UIVisualEffectView", parent: "view"),
        "label": Element(className: "UILabel", parent: "view", rules: bools(
            "enabled", "highlighted", "adjustsFontForContentSizeCategory"
        ).merging(numbers("numberOfLines", "minimumScaleFactor", "preferredMaxLayoutWidth")) { $1 }.merging([
            "text": .localized("text"), "usesAttributedText": .ignore, "minimumFontSize": .ignore,
            "textAlignment": .choice("textAlignment", textAlignments), "lineBreakMode": .choice("lineBreakMode", lineBreakModes),
            "baselineAdjustment": .choice("baselineAdjustment", ["alignBaselines": 0, "alignCenters": 1, "none": 2]),
            "adjustsFontSizeToFit": .bool("adjustsFontSizeToFitWidth"),
            "adjustsLetterSpacingToFitWidth": .bool("allowsDefaultTighteningForTruncation"),
        ]) { $1 }),
        "imageView": Element(className: "UIImageView", parent: "view", rules: [
            "image": .image("image"), "highlightedImage": .image("highlightedImage"), "catalog": .handled,
            "highlighted": .bool("highlighted"),
            "adjustsImageSizeForAccessibilityContentSizeCategory": .bool("adjustsImageSizeForAccessibilityContentSizeCategory"),
        ]),
        "stackView": Element(className: "UIStackView", parent: "view", rules: [
            "axis": .choice("axis", ["horizontal": 0, "vertical": 1]),
            "distribution": .choice("distribution", ["fill": 0, "fillEqually": 1, "fillProportionally": 2, "equalSpacing": 3,
                                                     "equalCentering": 4]),
            "alignment": .choice("alignment", ["fill": 0, "leading": 1, "top": 1, "firstBaseline": 2, "center": 3, "trailing": 4,
                                               "bottom": 4, "lastBaseline": 5]),
            "spacing": .number("spacing"), "spacingType": .handled,
            "baselineRelativeArrangement": .bool("baselineRelativeArrangement"),
            "layoutMarginsRelativeArrangement": .bool("layoutMarginsRelativeArrangement"),
        ]),
        "scrollView": Element(className: "UIScrollView", parent: "view", rules: bools(
            "showsHorizontalScrollIndicator", "showsVerticalScrollIndicator", "bounces", "alwaysBounceVertical", "alwaysBounceHorizontal",
            "bouncesZoom", "pagingEnabled", "scrollEnabled", "directionalLockEnabled", "delaysContentTouches", "canCancelContentTouches"
        ).merging(numbers("minimumZoomScale", "maximumZoomScale")) { $1 }.merging([
            "keyboardDismissMode": .choice("keyboardDismissMode", ["none": 0, "onDrag": 1, "interactive": 2, "onDragWithAccessory": 3,
                                                                   "interactiveWithAccessory": 4]),
            "contentInsetAdjustmentBehavior": .choice("contentInsetAdjustmentBehavior",
                                                      ["automatic": 0, "scrollableAxes": 1, "never": 2, "always": 3]),
            "indicatorStyle": .choice("indicatorStyle", ["default": 0, "black": 1, "white": 2]),
        ]) { $1 }),
        "textView": Element(className: "UITextView", parent: "scrollView", rules: bools(
            "editable", "selectable", "allowsEditingTextAttributes", "adjustsFontForContentSizeCategory"
        ).merging(["text": .localized("text"), "usesAttributedText": .ignore,
                   "textAlignment": .choice("textAlignment", textAlignments)]) { $1 }),
        "tableView": Element(className: "UITableView", parent: "scrollView", rules: bools(
            "allowsSelection", "allowsMultipleSelection", "allowsSelectionDuringEditing", "allowsMultipleSelectionDuringEditing",
            "springLoaded"
        ).merging(numbers(
            "rowHeight", "sectionHeaderHeight", "sectionFooterHeight", "estimatedRowHeight", "estimatedSectionHeaderHeight",
            "estimatedSectionFooterHeight", "sectionIndexMinimumDisplayRowCount")) { $1 }.merging([
            "style": .create("style", ["plain": 0, "grouped": 1, "insetGrouped": 2]), "dataMode": .handled,
            "separatorStyle": .choice("separatorStyle", ["none": 0, "default": 1, "singleLine": 1, "singleLineEtched": 2]),
            "contentViewInsetsToSafeArea": .bool("insetsContentViewsToSafeArea"),
        ]) { $1 }),
        "tableViewCell": Element(className: "UITableViewCell", parent: "view", rules: bools(
            "showsReorderControl", "shouldIndentWhileEditing"
        ).merging(numbers("indentationLevel", "indentationWidth")) { $1 }.merging([
            "style": .create("style", ["IBUITableViewCellStyleDefault": 0, "IBUITableViewCellStyleValue1": 1,
                                       "IBUITableViewCellStyleValue2": 2, "IBUITableViewCellStyleSubtitle": 3]),
            "reuseIdentifier": .handled, "rowHeight": .handled, "textLabel": .handled, "detailTextLabel": .handled, "imageView": .handled,
            "hidesAccessoryWhenEditing": .ignore,
            "accessoryType": .choice("accessoryType", accessories),
            "editingAccessoryType": .choice("editingAccessoryType", accessories),
            "selectionStyle": .choice("selectionStyle", ["none": 0, "blue": 1, "gray": 2, "default": 3]),
        ]) { $1 }),
        "collectionView": Element(className: "UICollectionView", parent: "scrollView", rules: bools(
            "prefetchingEnabled", "allowsSelection", "allowsMultipleSelection", "springLoaded"
        ).merging(["dataMode": .handled]) { $1 }),
        "collectionViewCell": Element(className: "UICollectionViewCell", parent: "collectionReusableView"),

        "control": Element(className: "UIControl", parent: "view", rules: bools(
            "enabled", "selected", "highlighted", "showsMenuAsPrimaryAction"
        ).merging([
            "contentHorizontalAlignment": .choice("contentHorizontalAlignment", ["center": 0, "left": 1, "right": 2, "fill": 3,
                                                                                 "leading": 4, "trailing": 5]),
            "contentVerticalAlignment": .choice("contentVerticalAlignment", ["center": 0, "top": 1, "bottom": 2, "fill": 3]),
        ]) { $1 }),
        "button": Element(className: "UIButton", parent: "control", rules: bools(
            "adjustsImageWhenHighlighted", "adjustsImageWhenDisabled", "showsTouchWhenHighlighted", "reversesTitleShadowWhenHighlighted",
            "springLoaded", "changesSelectionAsPrimaryAction"
        ).merging([
            "buttonType": .create("buttonType", ["custom": 0, "system": 1, "roundedRect": 1, "detailDisclosure": 2, "infoLight": 3,
                                                 "infoDark": 4, "contactAdd": 5, "plain": 6, "close": 7]),
            "lineBreakMode": .choice("titleLabel.lineBreakMode", lineBreakModes),
            "pointerInteraction": .bool("pointerInteractionEnabled"),
            "hasAttributedTitle": .ignore,
            "role": .choice("role", ["normal": 0, "primary": 1, "cancel": 2, "destructive": 3]),
        ]) { $1 }),
        "textField": Element(className: "UITextField", parent: "control", rules: bools(
            "clearsOnBeginEditing", "clearsOnInsertion", "allowsEditingTextAttributes", "adjustsFontForContentSizeCategory"
        ).merging([
            "text": .localized("text"), "placeholder": .localized("placeholder"), "minimumFontSize": .number("minimumFontSize"),
            "background": .image("background"), "disabledBackground": .image("disabledBackground"), "usesAttributedText": .ignore,
            "adjustsFontSizeToFit": .bool("adjustsFontSizeToFitWidth"),
            "textAlignment": .choice("textAlignment", textAlignments),
            "borderStyle": .choice("borderStyle", ["none": 0, "line": 1, "bezel": 2, "roundedRect": 3]),
            "clearButtonMode": .choice("clearButtonMode", ["never": 0, "whileEditing": 1, "unlessEditing": 2, "always": 3]),
        ]) { $1 }),
        "switch": Element(className: "UISwitch", parent: "control", rules: ["on": .bool("on"), "title": .localized("title")]),
        "slider": Element(className: "UISlider", parent: "control", rules: [
            "value": .number("value"), "minValue": .number("minimumValue"), "maxValue": .number("maximumValue"),
            "continuous": .bool("continuous"),
        ]),
        "stepper": Element(className: "UIStepper", parent: "control", rules: [
            "value": .number("value"), "minimumValue": .number("minimumValue"), "maximumValue": .number("maximumValue"),
            "stepValue": .number("stepValue"), "wraps": .bool("wraps"), "autorepeat": .bool("autorepeat"),
            "continuous": .bool("continuous"),
        ]),
        "segmentedControl": Element(className: "UISegmentedControl", parent: "control", rules: [
            "segmentControlStyle": .ignore, "selectedSegmentIndex": .number("selectedSegmentIndex"), "momentary": .bool("momentary"),
            "apportionsSegmentWidthsByContent": .bool("apportionsSegmentWidthsByContent"),
        ]),
        "pageControl": Element(className: "UIPageControl", parent: "control",
                               rules: numbers("numberOfPages", "currentPage").merging(bools("hidesForSinglePage")) { $1 }),
        "datePicker": Element(className: "UIDatePicker", parent: "control", rules: [
            "datePickerMode": .choice("datePickerMode", ["time": 0, "date": 1, "dateAndTime": 2, "countDownTimer": 3]),
            "minuteInterval": .number("minuteInterval"), "countDownDuration": .number("countDownDuration"), "useCurrentDate": .ignore,
            "style": .choice("preferredDatePickerStyle", ["automatic": 0, "wheels": 1, "compact": 2, "inline": 3]),
        ]),
        "refreshControl": Element(className: "UIRefreshControl", parent: "control"),
        "progressView": Element(className: "UIProgressView", parent: "view", rules: [
            "progress": .number("progress"), "progressViewStyle": .choice("progressViewStyle", ["default": 0, "bar": 1]),
        ]),
        "activityIndicatorView": Element(className: "UIActivityIndicatorView", parent: "view", rules: [
            "animating": .bool("animating"), "hidesWhenStopped": .bool("hidesWhenStopped"),
            "style": .choice("activityIndicatorViewStyle", ["whiteLarge": 0, "white": 1, "gray": 2, "medium": 100, "large": 101]),
        ]),
        "pickerView": Element(className: "UIPickerView", parent: "view"),
        "searchBar": Element(className: "UISearchBar", parent: "view", rules: [
            "text": .localized("text"), "placeholder": .localized("placeholder"), "prompt": .localized("prompt"),
            "searchBarStyle": .choice("searchBarStyle", ["default": 0, "prominent": 1, "minimal": 2]),
            "barStyle": .choice("barStyle", bars), "translucent": .bool("translucent"),
            "showsCancelButton": .bool("showsCancelButton"),
        ]),
        "navigationBar": Element(className: "UINavigationBar", parent: "view", rules: [
            "translucent": .bool("translucent"), "largeTitles": .bool("prefersLargeTitles"), "barStyle": .choice("barStyle", bars),
        ]),
        "toolbar": Element(className: "UIToolbar", parent: "view",
                           rules: ["translucent": .bool("translucent"), "barStyle": .choice("barStyle", bars)]),
        "tabBar": Element(className: "UITabBar", parent: "view",
                          rules: ["translucent": .bool("translucent"), "barStyle": .choice("barStyle", bars)]),
        "navigationBarAppearance": Element(className: "UINavigationBarAppearance"),
        "toolbarAppearance": Element(className: "UIToolbarAppearance"),
        "tabBarAppearance": Element(className: "UITabBarAppearance"),
        "mtkView": Element(className: "MTKView", parent: "view", rules: [
            "colorPixelFormat": .choice("colorPixelFormat", metalFormats), "depthStencilPixelFormat": .choice("depthStencilPixelFormat", metalFormats),
            "sampleCount": .number("sampleCount"), "preferredFramesPerSecond": .number("preferredFramesPerSecond"),
            "enableSetNeedsDisplay": .bool("enableSetNeedsDisplay"), "paused": .bool("paused"), "framebufferOnly": .bool("framebufferOnly"),
        ]),
        "sceneKitView": Element(className: "SCNView", parent: "view", rules: bools("allowsCameraControl", "autoenablesDefaultLighting")),
        "arscnView": Element(className: "ARSCNView", parent: "sceneKitView"),
        "skView": Element(className: "SKView", parent: "view"),
        "arskView": Element(className: "ARSKView", parent: "skView"),
        "wkWebView": Element(className: "WKWebView", parent: "view", rules: bools("allowsBackForwardNavigationGestures",
                                                                                 "allowsLinkPreview")),
        "mapView": Element(className: "MKMapView", parent: "view", rules: bools(
            "zoomEnabled", "scrollEnabled", "rotateEnabled", "pitchEnabled", "showsUserLocation", "showsCompass", "showsScale", "showsTraffic",
            "showsBuildings", "showsPointsOfInterest"
        ).merging(["mapType": .choice("mapType", [
            "standard": 0, "satellite": 1, "hybrid": 2, "satelliteFlyover": 3, "hybridFlyover": 4, "mutedStandard": 5,
        ])]) { $1 }),

        "viewController": Element(className: "UIViewController", rules: bools(
            "definesPresentationContext", "providesPresentationContextTransitionStyle", "hidesBottomBarWhenPushed",
            "extendedLayoutIncludesOpaqueBars", "automaticallyAdjustsScrollViewInsets"
        ).merging([
            "title": .localized("title"), "storyboardIdentifier": .handled, "nibName": .handled,
            "modalPresentationStyle": .choice("modalPresentationStyle", presentationStyles),
            "modalTransitionStyle": .choice("modalTransitionStyle", transitionStyles),
        ]) { $1 }),
        "tableViewController": Element(className: "UITableViewController", parent: "viewController",
                                       rules: bools("clearsSelectionOnViewWillAppear")),
        "collectionViewController": Element(className: "UICollectionViewController", parent: "viewController",
                                            rules: bools("clearsSelectionOnViewWillAppear")),
        "navigationController": Element(className: "UINavigationController", parent: "viewController",
                                        rules: bools("navigationBarHidden", "toolbarHidden", "hidesBarsOnSwipe", "hidesBarsOnTap",
                                                     "hidesBarsWhenKeyboardAppears", "hidesBarsWhenVerticallyCompact")),
        "tabBarController": Element(className: "UITabBarController", parent: "viewController"),
        "pageViewController": Element(className: "UIPageViewController", parent: "viewController", rules: [
            "transitionStyle": .create("transitionStyle", ["pageCurl": 0, "scroll": 1]),
            "navigationOrientation": .create("navigationOrientation", ["horizontal": 0, "vertical": 1]),
            "spineLocation": .create("spineLocation", ["none": 0, "min": 1, "mid": 2, "max": 3]), "pageSpacing": .handled,
        ]),
        "splitViewController": Element(className: "UISplitViewController", parent: "viewController", rules: [
            // Interface Builder's name for the styles with columns. A supplementary column makes it three, when the app runs.
            "allowDoubleColumnStyle": .create("style", ["NO": 0, "YES": 1]),
            "preferredDisplayMode": .choice("preferredDisplayMode", ["automatic": 0, "secondaryOnly": 1, "oneBesideSecondary": 2,
                                                                     "beside": 2, "oneOverSecondary": 3, "twoBesideSecondary": 4,
                                                                     "twoOverSecondary": 5, "twoDisplaceSecondary": 6]),
            "behavior": .choice("preferredSplitBehavior", ["automatic": 0, "tile": 1, "overlay": 2, "displace": 3]),
            "primaryBackgroundStyle": .choice("primaryBackgroundStyle", ["none": 0, "sidebar": 1]),
            "style": .create("style", ["unspecified": 0, "doubleColumn": 1, "tripleColumn": 2]),
        ]),
        "hostingController": Element(className: "UIHostingController", parent: "viewController"),
        "avPlayerViewController": Element(className: "AVPlayerViewController", parent: "viewController",
                                          rules: ["videoGravity": .string("videoGravity")]),
        "viewControllerPlaceholder": Element(className: "UIStoryboardReference", rules: [
            "storyboardName": .handled, "referencedIdentifier": .handled, "bundleIdentifier": .handled,
        ]),

        "navigationItem": Element(className: "UINavigationItem", rules: [
            "title": .localized("title"), "prompt": .localized("prompt"), "hidesBackButton": .bool("hidesBackButton"),
            "leftItemsSupplementBackButton": .bool("leftItemsSupplementBackButton"),
            "largeTitleDisplayMode": .choice("largeTitleDisplayMode", ["automatic": 0, "always": 1, "never": 2]),
        ]),
        "barItem": Element(className: "UIBarItem", rules: [
            "title": .localized("title"), "image": .image("image"), "catalog": .handled, "enabled": .bool("enabled"),
            "tag": .number("tag"), "landscapeImage": .image("landscapeImagePhone"),
        ]),
        "barButtonItem": Element(className: "UIBarButtonItem", parent: "barItem", rules: [
            "systemItem": .create("systemItem", ["done": 0, "cancel": 1, "edit": 2, "save": 3, "add": 4, "flexibleSpace": 5,
                                                 "fixedSpace": 6, "compose": 7, "reply": 8, "action": 9, "organize": 10, "bookmarks": 11,
                                                 "search": 12, "refresh": 13, "stop": 14, "camera": 15, "trash": 16, "play": 17,
                                                 "pause": 18, "rewind": 19, "fastForward": 20, "undo": 21, "redo": 22, "close": 24]),
            "style": .choice("style", ["plain": 0, "bordered": 1, "done": 2]), "width": .number("width"),
        ]),
        "tabBarItem": Element(className: "UITabBarItem", parent: "barItem", rules: [
            "selectedImage": .image("selectedImage"), "badgeValue": .localized("badgeValue"),
            "systemItem": .create("systemItem", ["more": 0, "favorites": 1, "featured": 2, "topRated": 3, "recents": 4, "contacts": 5,
                                                 "history": 6, "bookmarks": 7, "search": 8, "downloads": 9, "mostRecent": 10,
                                                 "mostViewed": 11]),
        ]),

        "gestureRecognizer": Element(className: "UIGestureRecognizer",
                                     rules: bools("enabled", "cancelsTouchesInView", "delaysTouchesBegan", "delaysTouchesEnded")),
        "tapGestureRecognizer": Element(className: "UITapGestureRecognizer", parent: "gestureRecognizer",
                                        rules: numbers("numberOfTapsRequired", "numberOfTouchesRequired")),
        "swipeGestureRecognizer": Element(className: "UISwipeGestureRecognizer", parent: "gestureRecognizer", rules: [
            "direction": .choice("direction", ["right": 1, "left": 2, "up": 4, "down": 8]),
            "numberOfTouchesRequired": .number("numberOfTouchesRequired"),
        ]),
        "panGestureRecognizer": Element(className: "UIPanGestureRecognizer", parent: "gestureRecognizer", rules: [
            "minimumNumberOfTouches": .number("minimumNumberOfTouches"), "maximumNumberOfTouches": .number("maximumNumberOfTouches"),
        ]),
        "pinchGestureRecognizer": Element(className: "UIPinchGestureRecognizer", parent: "gestureRecognizer"),
        "rotationGestureRecognizer": Element(className: "UIRotationGestureRecognizer", parent: "gestureRecognizer"),
        // The misspelling is Interface Builder's own.
        "pongPressGestureRecognizer": Element(className: "UILongPressGestureRecognizer", parent: "gestureRecognizer",
                                              rules: numbers("minimumPressDuration", "allowableMovement", "numberOfTouchesRequired",
                                                             "numberOfTapsRequired")),

        "collectionViewFlowLayout": Element(className: "UICollectionViewFlowLayout", rules: [
            "minimumLineSpacing": .number("minimumLineSpacing"), "minimumInteritemSpacing": .number("minimumInteritemSpacing"),
            "automaticEstimatedItemSize": .handled, "scrollDirection": .choice("scrollDirection", scrollDirections),
            "sectionInsetReference": .choice("sectionInsetReference", ["contentInset": 0, "safeArea": 1, "layoutMargins": 2]),
        ]),
        "collectionViewLayout": Element(className: "UICollectionViewLayout"),
        "customObject": Element(className: "NSObject"),
    ]
}
