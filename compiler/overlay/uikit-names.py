#!/usr/bin/env python3
"""Fits copies of uikit/'s headers to Swift: uikit-names.py INCLUDE_DIR

Core Graphics objects become memory managed, and its create functions become initializers.
Classes that apps know as Swift structs or generic types get an underscore; UIKit/*.swift has what apps see.
"""
import pathlib, re, sys

INITS = """
CGPathCreateMutable CGMutablePath.init()
CGPathCreateWithRect CGPath.init(rect:transform:)
CGPathCreateWithEllipseInRect CGPath.init(ellipseIn:transform:)
CGPathCreateWithRoundedRect CGPath.init(roundedRect:cornerWidth:cornerHeight:transform:)
CGPathCreateCopyByStrokingPath CGPath.init(__byStroking:transform:lineWidth:lineCap:lineJoin:miterLimit:)
CGPathCreateCopyByDashingPath CGPath.init(__byDashing:transform:phase:lengths:count:)
CGColorCreateSRGB CGColor.init(srgbRed:green:blue:alpha:)
CGColorCreateGenericRGB CGColor.init(red:green:blue:alpha:)
CGColorCreate CGColor.init(colorSpace:components:)
CGColorSpaceCreateWithName CGColorSpace.init(name:)
CGColorSpaceCreatePattern CGColorSpace.init(patternBaseSpace:)
CGPatternCreate CGPattern.init(info:bounds:matrix:xStep:yStep:tiling:isColored:callbacks:)
CGLayerCreateWithContext CGLayer.init(_:size:auxiliaryInfo:)
CGDataProviderCreateWithNSData _CGDataProviderCreate(_:)
CGImageCreate CGImage.init(width:height:bitsPerComponent:bitsPerPixel:bytesPerRow:space:bitmapInfo:provider:decode:shouldInterpolate:intent:)
CGImageCreateWithJPEGDataProvider CGImage.init(jpegDataProviderSource:decode:shouldInterpolate:intent:)
CGImageCreateWithPNGDataProvider CGImage.init(pngDataProviderSource:decode:shouldInterpolate:intent:)
CGImageMaskCreate CGImage.init(maskWidth:height:bitsPerComponent:bitsPerPixel:bytesPerRow:provider:decode:shouldInterpolate:)
CGBitmapContextCreate CGContext.init(data:width:height:bitsPerComponent:bytesPerRow:space:bitmapInfo:)
CGDataProviderCreateWithData CGDataProvider.init(dataInfo:data:size:releaseData:)
CGBitmapContextCreateWithData CGContext.init(data:width:height:bitsPerComponent:bytesPerRow:space:bitmapInfo:releaseCallback:releaseInfo:)
CGGradientCreateWithColors _CGGradientCreate(_:_:_:)
CGGradientCreateWithColorComponents CGGradient.init(colorSpace:colorComponents:locations:count:)
"""
# Objective-C class, and the Swift struct in UIKit/ that stands for it wherever the class appears.
VALUES = """
UIListContentConfiguration UIListContentConfiguration
UIButtonConfiguration _UIButtonConfigurationValue
UIBackgroundConfiguration UIBackgroundConfiguration
UICollectionLayoutListConfiguration UICollectionLayoutListConfiguration
UICellConfigurationState UICellConfigurationState
UIViewConfigurationState UIViewConfigurationState
UICellAccessory UICellAccessory
"""
# Written again in Swift, on top of the original.
HIDDEN = """UICellAccessoryDisclosureIndicator UICellAccessoryCheckmark UICellAccessoryLabel UICellAccessoryCustomView
UIListContentTextProperties UIListContentImageProperties NSDiffableDataSourceSnapshot NSDiffableDataSourceSectionSnapshot UICellAccessoryOutlineDisclosure
UICellAccessoryDelete UICellAccessoryInsert UICellAccessoryReorder UICellAccessoryMultiselect UICellAccessoryDetail
NSDiffableDataSourceTransaction NSDiffableDataSourceSectionTransaction UICollectionViewDiffableDataSourceReorderingHandlers
UICollectionViewDiffableDataSourceSectionSnapshotHandlers UICollectionViewDiffableDataSource UITableViewDiffableDataSource UIPointerEffect UIPointerHighlightEffect UIPointerLiftEffect UIPointerHoverEffect UIPointerShape
UIContentConfiguration UIContentView UIConfigurationState
UITraitDefinition UICGFloatTraitDefinition UINSIntegerTraitDefinition UIObjectTraitDefinition UIMutableTraits UITraitChangeObservable
""".split() + ["UITrait" + t for t in """UserInterfaceStyle UserInterfaceLevel PreferredContentSizeCategory HorizontalSizeClass VerticalSizeClass LayoutDirection DisplayScale
LegibilityWeight UserInterfaceIdiom DisplayGamut AccessibilityContrast ForceTouchCapability ActiveAppearance SceneCaptureState VerticalBarEdge TabAccessoryEnvironment""".split()]
# A class that lists its own designated initializers doesn't inherit NSObject's init(), so subclasses can declare one.
# The others that it inherits have to be listed too: Swift gives a subclass without initializers only the designated ones, and a
# page from a storyboard would start with its stored properties empty.
DESIGNATED = {"UIViewController": "initWithNibName:bundle:", "UITableViewController": "initWithStyle:", "UIActivityViewController": "initWithActivityItems:applicationActivities:",
              "UITableViewHeaderFooterView": "initWithReuseIdentifier:", "UITableViewCell": "initWithStyle:reuseIdentifier:"}
CODER = "- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;\n"
NIB = "- (instancetype)initWithNibName:(nullable NSString *)nib bundle:(nullable NSBundle *)bundle NS_DESIGNATED_INITIALIZER;\n"
ALSO = {"UIKeyCommand": "@property(nullable, nonatomic, readonly) SEL action;\n", "UIViewController": CODER, "UITableViewController": NIB + CODER, "UITableView": CODER, "UITableViewCell": CODER, "UITableViewHeaderFooterView": CODER, "UICollectionView": CODER, "UIButton": CODER,
        **dict.fromkeys(["UIBarAppearance", "UIBarButtonItemAppearance", "UITabBarItemAppearance"], "- (instancetype)copy;\n"),
        "UIActivityViewController": (NIB + CODER).replace("NS_DESIGNATED_INITIALIZER", "NS_UNAVAILABLE")}  # so a subclass needs no init(coder:)
also = set()
# Classes at the top of a family that belongs to the main actor (subclasses inherit that), and the protocols that don't.
MAIN = set("""UIResponder UIGestureRecognizer UIBarItem UIMenuElement UIEvent UITouch UINavigationItem UIScreen UILayoutGuide NSLayoutConstraint
NSLayoutAnchor UISceneSession UISceneConfiguration UIAlertAction UIContextualAction UISwipeActionsConfiguration UICollectionViewLayout
UIPresentationController UISheetPresentationControllerDetent UIStoryboard UIStoryboardSegue UINib UITextPosition UITextRange
UICollectionViewDiffableDataSource UITableViewDiffableDataSource""".split())
FREE = {"UIContentConfiguration", "NSCollectionLayoutContainer", "NSCollectionLayoutEnvironment", "UITraitEnvironment"}
# Traits.swift has these for traits that are Swift types.
TRAITS = re.compile(r"(^- \([^;\n]*\)(?:(?:un)?registerForTraitChanges:|containsTrait:|removeTrait:)[^;]*);", re.M)
REFINED = ["menuWithTitle:[^;]* image:", "buttonWithType:[^;]* primaryAction:", "buttonWithConfiguration:", "configurationWithIdentifier:[^;]* previewProvider:"]
refined, named = set(), set()
# Methods and functions whose Swift name isn't what the compiler works out.
NAMED = {
  "beginTrackingWithTouch:": "beginTracking(_:with:)", "continueTrackingWithTouch:": "continueTracking(_:with:)", "endTrackingWithTouch:": "endTracking(_:with:)",
  "cancelTrackingWithEvent:": "cancelTracking(with:)", "touchesShouldBegin:": "touchesShouldBegin(_:with:in:)", "touchesShouldCancelInContentView:": "touchesShouldCancel(in:)",
  "sendEvent:": "sendEvent(_:)", "scrollViewShouldScrollToTop:": "scrollViewShouldScrollToTop(_:)", "scrollViewDidScrollToTop:": "scrollViewDidScrollToTop(_:)",
  "sizeWithAttributes:": "size(withAttributes:)",
  "styleWithEffect:": "init(__effect:shape:)", "styleWithShape:": "init(__shape:constrainedAxes:)",
}
inc = pathlib.Path(sys.argv[1])
with open(inc / "CoreGraphics.apinotes", "w") as f:
    f.write("# Written by uikit-names.py.\nName: CoreGraphics\nFunctions:\n")
    for line in INITS.strip().splitlines():
        name, swift = line.split(" ", 1)
        f.write(f"- Name: {name}\n  SwiftName: '{swift}'\n")

# Functions that return +1 have Create or Copy in their names, so Swift can manage every Core Graphics object itself.
for folder in ("CoreGraphics", "QuartzCore", "UIKit"):
    for path in (inc / folder).glob("*.h"):
        text = path.read_text()
        if "arc_cf_code_audited" in text: continue
        text = re.sub(r"^NS_ASSUME_NONNULL_BEGIN\b.*$", r"\g<0>\n#pragma clang arc_cf_code_audited begin", text, flags=re.M)
        text = re.sub(r"^NS_ASSUME_NONNULL_END\b.*$", r"#pragma clang arc_cf_code_audited end\n\g<0>", text, flags=re.M)
        path.write_text(text)

# NSFontAttributeName is NSAttributedString.Key.font, and so on.
keys = re.findall(r"NSAttributedStringKey const NS(\w+)AttributeName;", (inc / "UIKit/NSText.h").read_text())
notes = inc / "UIKit.apinotes"
lines = "".join(f"- Name: NS{k}AttributeName\n  SwiftName: {k[0].lower()}{k[1:]}\n" for k in keys)
text = notes.read_text()
lines = "".join(l + "\n" for l in re.findall(r"- Name: \w+\n  SwiftName: \w+", lines) if l.split("\n")[0] + "\n" not in text)
assert text.count("\nGlobals:\n") == 1 and keys
notes.write_text(text.replace("\nGlobals:\n", "\nGlobals:\n" + lines))

# Swift doesn't take a name inside a class from another module. UIKit/AttributedText.swift has NSAttributedString.DocumentType and so on.
path = inc / "UIKit/NSAttributedStringDocuments.h"
text, k = re.subn(r" NS_SWIFT_NAME\(NSAttributedString\.\w+\)(?=;)", "", path.read_text())
assert k == 3, k
path.write_text(text)

# Foundation/AttributedString.swift has these for Swift, so that they work without UIKit.
path = inc / "UIKit/NSText.h"
text, k = re.subn(r"^@interface NSAttributedString \(SIMEnumeration\)$.*?^@end$", "", path.read_text(), flags=re.M | re.S)
assert k == 1
path.write_text(text)

values = dict(line.split() for line in VALUES.strip().splitlines())
hidden = set(values) | set(HIDDEN)
left = set(hidden)
def rename(m):
    name = m[2]
    main = name not in FREE if m[1] == "protocol" else name in MAIN
    actor = '__attribute__((swift_attr("@MainActor")))\n' if main else ""
    if name not in hidden: return actor + m[0]
    left.discard(name)
    bridge = f', swift_bridge("UIKit.{values[name]}")' if name in values else ""
    return f'__attribute__((swift_name("_{name}"){bridge}))\n{actor}{m[0]}'
MAIN_MARK = '__attribute__((swift_attr("@MainActor")))'
on_main = 0
def on_the_main_actor(m):
    """Every member of a category of NSObject, one by one, because a category itself takes no attributes."""
    global on_main
    text, k = re.subn(r"^(@property\([^)]*\)) ", rf"\1 {MAIN_MARK} ", m[0], flags=re.M)
    text, j = re.subn(r"^([-+] \([^;\n]*);", rf"\1 {MAIN_MARK};", text, flags=re.M)
    on_main += k + j
    return text
for path in (inc / "UIKit").glob("*.h"):
    text = path.read_text()
    text = re.sub(r"^@interface NSObject \(UIAccessibility\w*\)$.*?^@end$", on_the_main_actor, text, flags=re.M | re.S)
    # Foundation/UserActivity.h has the class for Swift too.
    if path.name in ("UIResponder.h", "UIApplication.h"): text = text.replace("#ifndef __swift__", "#if 1")
    text = re.sub(r"^@(interface|protocol) (\w+)(?! *\()(?! *;)", rename, text, flags=re.M)
    text = re.sub(r"(id<UIContentConfiguration> (?:c|headerC|footerC)ontentConfiguration)(?=;)", r"\1 __attribute__((swift_private))", text)
    for cls, start in DESIGNATED.items():
        first = start.split(":")[0]
        text = re.sub(r"(^@interface " + cls + r"\b(?:(?!^@end).)*?^- \([^)]*\)" + first + r":[^;]*?)(\s*NS_DESIGNATED_INITIALIZER)?;", r"\1 NS_DESIGNATED_INITIALIZER;", text, flags=re.M | re.S)
    for cls, lines in ALSO.items():
        if cls == "UIViewController": text = text.replace("- (nullable instancetype)initWithCoder:(NSCoder *)coder;\n", "") if "@interface UIViewController : " in text else text
        text, k = re.subn(r"^(@interface " + cls + r" : (?:(?!^@end).)*)(?=^@end)", lambda m: m[1] + lines, text, count=1, flags=re.M | re.S)
        also.update([cls] * k)
    for start, swift in NAMED.items():
        text, k = re.subn(r"(^[-+] \([^()]*\)" + start + r"[^;]*);", rf'\1 __attribute__((swift_name("{swift}")));', text, flags=re.M)
        named.update([start] * k)
    text = re.sub(r"^- \((\w+)\)((?:CG|UI|directional)\w+Value);", r"@property(nonatomic, readonly) \1 \2;", text, flags=re.M)
    text = re.sub(r"^(typedef Class<UITraitDefinition> UITrait);", r'\1 __attribute__((swift_name("_UITrait")));', text, flags=re.M)
    path.write_text(text)
    text = TRAITS.sub(r"\1 __attribute__((swift_private));", text)
    # Defaults.swift declares these again with default arguments.
    for start in REFINED:
        text, k = re.subn(r"(^\+ [^;\n]*\b" + start + r"[^;]*);", r"\1 __attribute__((swift_private));", text, flags=re.M)
        refined.update([start] * k)
    # What an element tells VoiceOver belongs to the main actor, as in Apple's headers.
    text = re.sub(r"^@interface NSObject \(UIAccessibility\w*\)$.*?^@end$",
        lambda m: re.sub(r"^((?:@property|[-+] *\()[^;]*);", r'\1 __attribute__((swift_attr("@MainActor")));', m[0], flags=re.M), text, flags=re.M | re.S)
    path.write_text(text)
assert not left, left
assert on_main > 30, on_main
assert refined == set(REFINED), refined
assert named == set(NAMED), named
assert also == set(ALSO), also
text = notes.read_text()
text = re.sub(r"^- Name: (\w+)\n  SwiftName: [^\n]*\n", lambda m: f"- Name: {m[1]}\n" if m[1] in hidden else m[0], text, flags=re.M)
text, k = re.subn(r"'animate\(springDuration:bounce:initial", "'__animate(springDuration:bounce:initial", text)
assert k == 1
notes.write_text(text)

# Apple keeps these without an async form. With one, a plain call in an async function would need an "await".
PLAIN = re.compile(r"^([-+] *\(void\)(?:presentViewController|dismissViewControllerAnimated|animateWithDuration|animateKeyframesWithDuration|transitionWithView|transitionFromView|transitionFromViewController"
                   r"|performSystemAnimation):.*completion:.*\)completion);", re.M)
found = 0
for name in ("UIViewController.h", "UIView.h", "UIViewMore.h"):
    path = inc / "UIKit" / name
    text, k = PLAIN.subn(r"\1 __attribute__((swift_async(none)));", path.read_text())
    path.write_text(text); found += k
assert found >= 10, found
