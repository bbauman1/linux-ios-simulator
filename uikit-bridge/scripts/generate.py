#!/usr/bin/env python3
"""Writes the Swift UIKit module from what Swift itself makes of our Objective-C headers.

usage: generate.py <toolchain usr folder> <staged headers> <GNUstep include folder> <output folder>

Swift's own importer supplies every name, so they follow the rules that Apple's SDK gets. For each declaration this writes a
Swift one that calls the Objective-C method, and for methods that an app can implement, a C function that Objective-C can call.
Writes Generated0.swift and so on, Exports.m and skipped.txt (declarations that have no Swift counterpart yet).
"""
import copy, json, pathlib, re, subprocess, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from sourcekit import module_info
from optional_methods import optional_methods

MODULES = ["QuartzCore", "UIKit"]
# Written by hand in Sources/UIKit, or replaced by a Swift type there.
SKIP = set("""UITraitVerticalBarEdge UITraitTabAccessoryEnvironment UIConfigurationState UITextPasteItem UITextPasteDelegate UITextPasteConfigurationSupporting UIPasteConfigurationSupporting UIMutableTraits UICGFloatTraitDefinition UINSIntegerTraitDefinition UIObjectTraitDefinition UITrait UITraitDefinition UITraitChangeObservable UITraitUserInterfaceStyle UITraitUserInterfaceLevel UITraitPreferredContentSizeCategory UITraitHorizontalSizeClass UITraitVerticalSizeClass UITraitUserInterfaceIdiom UITraitDisplayGamut UIActivityItemProvider UITraitLayoutDirection UITraitDisplayScale UITraitLegibilityWeight UITraitAccessibilityContrast UITraitForceTouchCapability UITraitActiveAppearance UITraitSceneCaptureState
UIEdgeInsets NSDirectionalEdgeInsets UIOffset UIFloatRange UIPointerAccessoryPosition NSObject NSValue NSIndexPath NSBundle NSString NSAttributedString CATransform3D
UICollectionViewCellRegistration UICollectionViewSupplementaryRegistration UIDocument UIApplicationMain NSNotificationCenter NSCoder""".split())
# Classes that are Swift structs for apps. The generated class gets an underscore and the struct wraps it.
STRUCT_CLASSES = """UIButton.Configuration UIListContentConfiguration UIListContentConfiguration.TextProperties UIListContentConfiguration.ImageProperties
UIBackgroundConfiguration UICollectionLayoutListConfiguration UIListSeparatorConfiguration UICellConfigurationState UIViewConfigurationState
UIContentUnavailableConfiguration UIContentUnavailableConfiguration.ButtonProperties UIContentUnavailableConfigurationState""".split()
# Types whose Swift form is written by hand in Sources/UIKit, on top of a generated class or protocol with an underscore
HAND = """UICellAccessory UICellAccessoryDisclosureIndicator UICellAccessoryCheckmark UICellAccessoryLabel UICellAccessoryCustomView UICellAccessoryDelete
UICellAccessoryReorder UICellAccessoryInsert UICellAccessoryMultiselect UICellAccessoryDetail UICellAccessoryOutlineDisclosure NSDiffableDataSourceTransaction NSDiffableDataSourceSectionTransaction
UICollectionViewDiffableDataSourceReorderingHandlers NSDiffableDataSourceSnapshot NSDiffableDataSourceSectionSnapshot
UICollectionViewDiffableDataSourceSectionSnapshotHandlers UICollectionViewDiffableDataSource UITableViewDiffableDataSource
UIContentConfiguration CAFrameRateRange""".split()
INNER = {n: "_" + n.replace(".", "") for n in STRUCT_CLASSES + HAND}
OUTSIDE = {v: k for k, v in INNER.items()}
# Members with types that only exist in Swift. They are here, not in an extension, so that apps can override them.
SWIFT_MEMBERS = {"UIResponder": [
    "/// Kept by the Swift object, so only objects of the app's own classes are sure to keep it.",
    "open var userActivity: NSUserActivity?",
    "open func restoreUserActivityState(_ activity: NSUserActivity) {}",
    "open func updateUserActivityState(_ activity: NSUserActivity) {}",
    "/// What a Paste button hands to its target, and Command-V to a responder with a `pasteConfiguration`.",
    "open func paste(itemProviders: [NSItemProvider]) {}",
    "open func canPaste(_ itemProviders: [NSItemProvider]) -> Bool { _takes(itemProviders) }"]}
# The same for protocols: the requirement and what happens in an app that leaves it out
PROTOCOL_MEMBERS = {
    "UISceneDelegate": [("func scene(_ scene: UIScene, continue userActivity: NSUserActivity)", "SIMIgnoreLink()"), ("func scene(_ scene: UIScene, didUpdate userActivity: NSUserActivity)", "")],
    "UIApplicationDelegate": [("func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([any UIUserActivityRestoring]?) -> Void) -> Bool", "false"),
        ("func application(_ application: UIApplication, didUpdate userActivity: NSUserActivity)", "")]}
SWIFT_PROTOCOLS = {"UIResponder": ["UIUserActivityRestoring"], "UIFont": ["NSSecureCoding"], "UIColor": ["NSSecureCoding"], "UIFontDescriptor": ["NSSecureCoding"]}
for name in ("UIFont", "UIColor"):  # Coding.swift has the values
    SWIFT_MEMBERS[name] = ["open class var supportsSecureCoding: Bool { true }", "open func encode(with coder: NSCoder) { _encode(self, coder) }",
        "public required convenience init?(coder: NSCoder) { guard let v = _decode%s(coder) else { return nil }; %s }"
        % (("Font", "self.init(descriptor: v.0, size: v.1)") if name == "UIFont" else
           ("Color", "let (l, d) = v; if l == d { self.init(red: l[0], green: l[1], blue: l[2], alpha: l[3]) } else { self.init(dynamicProvider: _dynamic(l, d)) }"))]
SWIFT_PROTOCOLS["UIImage"] = ["NSSecureCoding"]
SWIFT_MEMBERS.setdefault("UIImage", []).extend(["open class var supportsSecureCoding: Bool { true }", "open func encode(with coder: NSCoder) { _encode(self, coder) }",
    "public required convenience init?(coder: NSCoder) { guard let v = _decodeImage(coder) else { return nil }; self.init(data: v.0, scale: v.1) }"])
SWIFT_MEMBERS["UIFontDescriptor"] = ["open class var supportsSecureCoding: Bool { true }", "open func encode(with coder: NSCoder) { _encode(UIFont(descriptor: self, size: 0), coder) }",
    "public required convenience init?(coder: NSCoder) { guard let v = _decodeFont(coder) else { return nil }; self.init(fontAttributes: v.0.fontAttributes) }"]
SWIFT_PROTOCOLS["NSTextAttachment"] = ["NSSecureCoding"]
# Apps subclass this one, so its initializer is a designated one. SEL_INIT is the number of the selector init.
SWIFT_MEMBERS["NSTextAttachment"] = ["open class var supportsSecureCoding: Bool { true }", "open func encode(with coder: NSCoder) { _encode(self, coder) }",
    "public required init?(coder: NSCoder) { _begin(); super.init(); if _end() { _construct(self, SEL_INIT, { o, f in unsafeBitCast(f, to: (@convention(c) (_P, _P) -> _P?).self)(o, _S[SEL_INIT]!) }) }; _decode(self, coder) }"]
for name, start in (("NSParagraphStyle", "self.init(); _decode(self, coder)"), ("NSShadow", "self.init(); _decode(self, coder)"),
                    ("NSTextTab", "self.init(textAlignment: NSTextAlignment(rawValue: coder.decodeInteger(forKey: \"alignment\")) ?? .left, location: CGFloat(coder.decodeDouble(forKey: \"location\")))"),
                    ("NSTextList", "guard let v = _decodeList(coder) else { return nil }; self.init(markerFormat: v.0, options: v.1, startingItemNumber: v.2)")):
    SWIFT_PROTOCOLS[name] = ["NSSecureCoding"]
    SWIFT_MEMBERS[name] = ["open class var supportsSecureCoding: Bool { true }", "open func encode(with coder: NSCoder) { _encode(self, coder) }", "public required convenience init?(coder: NSCoder) { " + start + " }"]
for name in ("UIView", "UIViewController"):
    SWIFT_MEMBERS[name] = ["/// For apps that override it. Views and view controllers themselves write nothing.", "open func encode(with coder: NSCoder) {}"]
HAND_ALIASES = {"UIConfigurationTextAttributesTransformer", "UIConfigurationColorTransformer"}
BY_HAND = {"_UICollectionViewDiffableDataSource", "_UITableViewDiffableDataSource"}  # only their properties and initializers are generated
NAMED = {"init": "_sel_init", "initWithCollectionView:cellProvider:": "_sel_initCollection", "initWithTableView:cellProvider:": "_sel_initTable",
         "applySnapshot:animatingDifferences:completion:": "_sel_apply", "applySnapshotUsingReloadData:": "_sel_applyReload"}
STRUCT_SKIP = {"attributedTitle", "attributedSubtitle", "titleTextAttributesTransformer", "subtitleTextAttributesTransformer", "imageColorTransformer",
               "backgroundColorTransformer", "strokeColorTransformer", "customState(forKey:)", "setCustomState(_:forKey:)", "simUpdated(whenOn:)", "customState", "setCustomState", "simUpdated"}
MAIN = set("""UIResponder UIGestureRecognizer UIBarItem UIBarButtonItem UIMenuElement UIEvent UITouch UINavigationItem UIScreen UILayoutGuide NSLayoutConstraint
NSLayoutAnchor UISceneSession UISceneConfiguration UIAlertAction UIContextualAction UISwipeActionsConfiguration UICollectionViewLayout
UISearchDisplayController UIPresentationController UISheetPresentationControllerDetent UIStoryboard UIStoryboardSegue UINib UITextPosition UITextRange _UICollectionViewDiffableDataSource _UITableViewDiffableDataSource
NSCollectionLayoutAnchor NSCollectionLayoutDimension NSCollectionLayoutEdgeSpacing NSCollectionLayoutGroupCustomItem NSCollectionLayoutItem NSCollectionLayoutSection
NSCollectionLayoutSize NSCollectionLayoutSpacing UIAccessibilityCustomAction UIAccessibilityCustomRotor UIAccessibilityCustomRotorItemResult
UIAccessibilityCustomRotorSearchPredicate UIActivityItemsConfiguration UIBandSelectionInteraction UIBarAppearance UIBarButtonItemAppearance UIBarButtonItemGroup
UIBarButtonItemStateAppearance UICalendarSelection UICalendarViewDecoration UICollectionLayoutSectionOrthogonalScrollingProperties
UICollectionViewCompositionalLayoutConfiguration UICollectionViewLayoutAttributes UICollectionViewLayoutInvalidationContext UICollectionViewPlaceholder
UICollectionViewUpdateItem UICommandAlternate UIContextMenuConfiguration UIContextMenuInteraction UICubicTimingParameters UIDevice UIDictationPhrase
UIDocumentInteractionController UIDocumentProperties UIDragInteraction UIDragItem UIDragPreview UIDropInteraction UIDropProposal UIDynamicBehavior UIDynamicItemGroup
UIEditMenuConfiguration UIEditMenuInteraction UIEventAttribution UIFeedbackGenerator UIFindInteraction UIFindSession UIFocusAnimationCoordinator UIFocusSystem
UIFocusUpdateContext UIFontPickerViewControllerConfiguration UIHinge UIHingeInteraction UIHingeInteractionUpdate UIHoverStyle UIKey UILargeContentViewerInteraction
UILexicon UILexiconEntry UILocalNotification UILocalizedIndexedCollation UIMenuController UIMenuDisplayPreferences UIMenuItem UIMenuSystem UIMotionEffect UIOpenURLContext
UIPasteConfiguration UIPasteControlConfiguration UIPencilInteraction UIPencilInteractionTap UIPencilInteractionSqueeze UIPencilHoverPose UIPercentDrivenInteractiveTransition UIPointerAccessory UIPointerInteraction UIPointerRegion
UIPointerRegionRequest UIPointerStyle UIPopoverController UIPreviewAction UIPreviewActionGroup UIPreviewInteraction UIPreviewParameters UIPreviewTarget UIPrintInfo
UIPrintInteractionController UIRegion UISceneActivationConditions UISceneActivationRequestOptions UISceneConnectionOptions UISceneDestructionRequestOptions
UISceneOpenExternalURLOptions UISceneOpenURLOptions UISceneSizeRestrictions UIScreenshotService UIScribbleInteraction UIScrollEdgeEffect UIScrollEdgeEffectStyle
UIScrollEdgeElementContainerInteraction UISearchSuggestionItem UISearchToken UISpringLoadedInteraction UISpringTimingParameters UIStatusBarManager UITab UITabAccessory
UITabBarControllerSidebar UITabBarItemAppearance UITabBarItemStateAppearance UITabSidebarItem UITabSidebarItemRequest UITableViewPlaceholder UITableViewRowAction
UITargetedPreview UITextChecker UITextInputAssistantItem UITextInputMode UITextInputPasswordRules UITextInputStringTokenizer UITextInteraction UITextItem
UITextLoupeSession UITextPlaceholder UITextSearchOptions UITextSelectionDisplayInteraction UITextSelectionRect UIToolTipConfiguration UIToolTipInteraction UIUpdateInfo
UIUpdateLink UIUserNotificationAction UIUserNotificationCategory UIUserNotificationSettings UIViewPropertyAnimator UIVisualEffect""".split())
# Default arguments that Apple's Swift interface has and Swift's importer doesn't add
DEFAULTS = {"configurationWithIdentifier:previewProvider:actionProvider:": {"identifier": "nil", "previewProvider": "nil", "actionProvider": "nil"},
            "menuWithTitle:subtitle:image:identifier:options:children:": {"title": '""', "image": "nil", "identifier": "nil", "options": "[]", "children": "[]"},
            "menuWithTitle:image:identifier:options:children:": {"title": '""', "image": "nil", "identifier": "nil", "options": "[]", "children": "[]"},
            "buttonWithType:primaryAction:": {"type": ".system"}, "decorationWithColor:size:": {"color": "nil", "size": ".medium"}, "decorationWithImage:color:size:": {"color": "nil", "size": ".medium"},
            "buttonWithConfiguration:primaryAction:": {"primaryAction": "nil"},
            "animateWithSpringDuration:bounce:initialSpringVelocity:delay:options:animations:completion:":
                {"springDuration": "0.5", "bounce": "0", "initialSpringVelocity": "0", "delay": "0", "options": "[]", "completion": "nil"}}
MAIN_METHODS = {"makeContentView()"}
NONISOLATED_PROTOCOLS = {"UIContentConfiguration", "NSCollectionLayoutContainer", "NSCollectionLayoutEnvironment", "UITraitEnvironment", "CALayerDelegate", "CAAnimationDelegate", "CAMediaTiming", "CAAction",
                          "NSTextStorageDelegate", "NSLayoutManagerDelegate", "NSTextLayoutManagerDelegate", "NSTextContentManagerDelegate",
                          "NSTextContentStorageDelegate", "NSTextLocation", "NSTextViewportLayoutControllerDelegate"}
# A class that names a main actor protocol in its declaration belongs to the main actor as a whole. These are for any thread,
# as in Apple's UIKit, so they adopt the protocol in an extension.
ANY_THREAD = {"UIImage": {"UIAccessibilityIdentification"}}
def mangled(name, module="UIKit"):
    """Swift writes a word that came before, also in the module's name, as a letter: UITableViewHeaderFooterView is 023UITableViewHeaderFooterC0."""
    def words(s):
        out, start = [], 0
        for i in range(1, len(s) + 1):
            if i == len(s) or not s[i - 1].isupper() and s[i].isupper():
                if i - start >= 2: out.append((start, i))
                start = i
        return out
    known, text, at, substituted = [module[a:b] for a, b in words(module)], "", 0, False
    for a, b in words(name):
        w = name[a:b]
        if w not in known: known.append(w); continue
        letter = chr(65 + known.index(w))
        if a > at: text += f"{a - at}{name[at:a]}"
        elif substituted: text = text[:-1] + text[-1].lower()
        text += letter; at, substituted = b, True
    if not substituted: return f"{len(name)}{name}"
    return "0" + text + (f"{len(name) - at}{name[at:]}" if at < len(name) else "0")
NEVER_NIL = {"UIStackView", "UIActivityIndicatorView", "UIReferenceLibraryViewController"}  # the ones whose init(coder:) can't fail for Swift
# Initializers inherited from the superclass that only forward to the class's own one.
FORWARD_INHERITED = {"UIView", "UIViewController", "UITableView", "UICollectionView", "UITableViewCell", "UITableViewHeaderFooterView", "UITextView"}
CONVENIENCE = {("UIStackView", "initWithArrangedSubviews:")}
# Methods that take a narrower type than the superclass's: for Swift another method of the same name, not an override.
OVERLOADS = {("UITargetedDragPreview", "retargetedPreviewWithTarget:")}
NARROWED = {"UIScrollView": "delegate", "UINavigationController": "delegate", "UIPresentationController": "delegate", "UIPageControlProgress": "delegate", "NSTextContentManager": "delegate"}
# #colorLiteral, #imageLiteral, and numbers for the radius of a corner. The initializers are `required`, so an extension can't have them.
LITERALS = {"UIColor": "init(_colorLiteralRed red: Float, green: Float, blue: Float, alpha: Float) { self.init(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha)) }",
            "UIImage": "init(imageLiteralResourceName name: String) { self.init(named: name)! }",
            "UICornerRadius": "init(floatLiteral value: Double) { self.init(fixedRadius: value) }\n  public required convenience init(integerLiteral value: Int) { self.init(fixedRadius: CGFloat(value)) }"}
# Members written in Swift that apps override, so they must be in the class itself
MEMBERS = {"UIResponder": "open var undoManager: UndoManager? { UIResponder._undoManager(of: self) }",
           "UIWebView": "public private(set) var request: URLRequest?\n  open func loadRequest(_ request: URLRequest) { self.request = request; loadHTMLString(\"\", baseURL: nil) }"}
# Initializers that extensions of apps use to conform to a protocol of theirs. Apple's are Objective-C, where every initializer can do that.
REQUIRED = {("UIImage", "init(data:)"), ("UIStoryboardSegue", "init(identifier:source:destination:performHandler:)")}  # the segue for generic types, as in R.swift
CODER = {"CALayer", "UIView", "UIViewController", "UICollectionViewLayout", "NSTextStorage", "UIBarItem"}
ACCESSIBILITY = ["UIResponder", "UIBarItem", "UIBarButtonItem", "UINavigationItem"]

STRUCTS = {"CGPoint": "2", "CGSize": "2", "CGVector": "2", "UIOffset": "2", "UIFloatRange": "2", "UIPointerAccessoryPosition": "2", "UIPointerAccessory.Position": "2", "CGRect": "4", "UIEdgeInsets": "4", "NSDirectionalEdgeInsets": "4",
           "CGAffineTransform": "6", "CATransform3D": "16"}
SCALARS = {"Int": "q", "UInt": "Q", "Int32": "i", "UInt32": "I", "Int64": "q", "UInt64": "Q", "Float": "f", "Double": "d"}
VALUES = {"NSString": ("String", "_string"), "NSIndexPath": ("IndexPath", "_indexPath"), "NSIndexSet": ("IndexSet", "_indexSet"), "NSDate": ("Date", "_date"),
          "NSURL": ("URL", "_url"), "NSUUID": ("UUID", "_uuid"), "NSData": ("Data", "_data"), "NSTimeZone": ("TimeZone", "_timeZone"), "NSLocale": ("Locale", "_locale"),
          "NSCalendar": ("Calendar", "_calendar"), "NSBundle": ("Bundle", "_bundle"), "NSAttributedString": ("NSAttributedString", "_attributed"),
          "NSError": ("Error", "_error"), "CGColor": ("CGColor", "_colorFrom"), "CGPath": ("CGPath", "_cgPath"), "CGImage": ("CGImage", "_cgImage"),
          "CGContext": ("CGContext", "_cgContext"), "NSCoder": ("NSCoder", "_coder"), "NSDateComponents": ("DateComponents", "_components"), "NSDateInterval": ("DateInterval", "_interval"), "NSRunLoop": ("RunLoop", "_runLoop"), "NSNumber": ("NSNumber", "_number"), "NSValue": ("NSValue", "_value")}
FOUNDATION_NAMES = {"NSAttributedStringKey": "NSAttributedString.Key", "NSNotificationName": "NSNotification.Name", "NSTimeInterval": "TimeInterval", "NSRunLoopMode": "RunLoop.Mode"}
CG_ENUMS = {"CGBlendMode", "CGLineCap", "CGLineJoin"}

# Names from Swift 4 that are written by hand
OLD_NAMES = (pathlib.Path(__file__).resolve().parent.parent / "Sources/UIKit/OldNames.swift").read_text()

class Unsupported(Exception): pass

# ---------------------------------------------------------------- Types

def split(text, sep=","):
    parts, depth, start, i = [], 0, 0, 0
    while i < len(text):
        c = text[i]
        if c in "(<[{": depth += 1
        elif c in ")]}" or (c == ">" and text[i - 1] != "-"): depth -= 1
        elif c == sep and depth == 0: parts.append(text[start:i]); start = i + 1
        i += 1
    last = text[start:]
    return [p.strip() for p in parts + [last] if p.strip()]

def closing(text, i):
    depth = 0
    for j in range(i, len(text)):
        if text[j] in "(<[{": depth += 1
        elif text[j] in ")]}" or (text[j] == ">" and text[j - 1] != "-"):
            depth -= 1
            if depth == 0: return j
    raise ValueError(text)

counter = 0
def fresh():
    global counter
    counter += 1
    return f"v{counter}"

class T:
    """A type: how apps see it, its C form, and expressions that convert between them."""
    def __init__(self, swift, c, to, frm, enc="@"): self.swift, self.c, self.to, self.frm, self.enc = swift, c, to, frm, enc
    optional = False
    default = None

def returned(t, e):
    """`e` for Objective-C, which gets it autoreleased: the Swift object may have no other owner."""
    if t.c != "_P?": return t.to(e)
    x = t.to(e)
    for plain in ("_object", "_objectOrNil", "_any"):
        if x == f"{plain}({e})": return f"_returned{plain}({e})"
    if re.fullmatch(r"_opt\(.*\) \{ (v\d+) in _object\(\1\) \}", x): return re.sub(r"_object\((v\d+)\) \}$", r"_returned_object(\1)! }", x)
    return f"_returned({e})" if x in (f"{e}._o", f"{e}?._p") else x

class World:
    def __init__(self):
        self.enums, self.classes, self.protocols, self.aliases, self.generic, self.owner = {n: ("Int32", False) for n in CG_ENUMS}, {}, {}, {}, set(), None
        self.wrappers = {"NSAttributedStringKey": "NSString", "NSNotificationName": "NSString", "NSRunLoopMode": "NSString", "RunLoop.Mode": "NSString"}

    def type(self, text):
        text = text.strip()
        while True:
            m = re.match(r"(@escaping|@Sendable|@MainActor|inout|__owned|sending)\s+", text)
            if not m: break
            text = text[m.end():]
        if text.startswith("(") and re.match(r"\s*(->|async|throws)", text[closing(text, 0) + 1:]):
            return self.function(text)
        if text[-1] in "?!" and not text.startswith("any "): return self.opt(self.type(text[:-1]), text[-1])
        if text[-1] in "?!": return self.opt(self.type(text[:-1]), text[-1])
        if text.startswith("(") and closing(text, 0) == len(text) - 1: return self.type(text[1:-1])
        if text.startswith("any "): return self.existential(text[4:])
        m = re.match(r"([\w.]+)<(.*)>$", text)
        if m: return self.generic_type(m[1], split(m[2]))
        return self.named(text)

    def opt(self, t, mark):
        v = fresh()
        if t.c != "_P?": raise Unsupported("optional " + t.swift)
        name = f"({t.swift})" if "->" in t.swift or " " in t.swift else t.swift
        if t.swift == "Any": out = T("Any" + mark, "_P?", lambda e: f"_any({e})", lambda e: f"_fromAny({e})")
        elif t.swift == "AnyObject": out = T("AnyObject" + mark, "_P?", lambda e: f"_objectOrNil({e})", lambda e: f"_wrap({e})")
        elif t.to("X").endswith("X._o"): out = T(name + mark, "_P?", lambda e: f"{e}?._p", lambda e: t.frm(e)[:-1])
        else: out = T(name + mark, "_P?", lambda e: f"_opt({e}) {{ {v} in {t.to(v)} }}", lambda e: f"_optFrom({e}) {{ {v} in {t.frm(v)} }}", t.enc)
        out.optional = True; out.default = "nil"
        return out

    def existential(self, text):
        if "&" in text: return T(f"any {text}", "_P?", lambda e: f"_object({e})", lambda e: f"_w(protocol: (any {text}).self, {e}) {{ _ in fatalError() }}!")
        if text == "UIContentConfiguration": return T("any UIContentConfiguration", "_P?", lambda e: f"_content({e})", lambda e: f"_contentValue({e}!)")
        if text == "NSCopying": return T("any NSCopying", "_P?", lambda e: f"_any({e})!", lambda e: f"_copying({e}!)")
        if text == "NSObjectProtocol": return T("any NSObjectProtocol", "_P?", lambda e: f"_any({e})!", lambda e: f"_fromAny({e}!) as! any NSObjectProtocol")
        if text not in self.protocols: raise Unsupported("protocol " + text)
        return T(f"any {text}", "_P?", lambda e: f"_object({e})", lambda e: f"_w(protocol: (any {text}).self, {e}) {{ _Proxy_{text}($0) }}!")

    def generic_type(self, name, args):
        if name in ("UnsafeMutablePointer", "UnsafePointer"):
            x = args[0].replace("SIMFloat", "CGFloat")
            x = {"BOOL": "ObjCBool", "Bool": "ObjCBool", "CGGlyph": "UInt16", "Int": "Int", "UInt": "UInt"}.get(x, x)
            if x not in ("CGFloat", "CGPoint", "CGRect", "CGSize", "NSRange", "ObjCBool", "UInt16", "Float", "Int", "UInt", "UInt8", "NSLayoutManager.GlyphProperty"): raise Unsupported(name + "<" + x + ">")
            if name == "UnsafePointer": return T(f"UnsafePointer<{x}>", "_P?", lambda e: f"_P(mutating: {e})", lambda e: f"UnsafePointer({e}!.assumingMemoryBound(to: {x}.self))", "^d")
            return T(f"UnsafeMutablePointer<{x}>", "_P?", lambda e: f"_P({e})", lambda e: f"{e}!.assumingMemoryBound(to: {x}.self)", "^d")
        if name == "Unmanaged": return self.type(args[0])
        v = fresh()
        if name in ("NSArray", "NSMutableArray"):
            t = self.type(args[0]); el = T("Any", "_P?", lambda e: f"_any({e})!", lambda e: f"_fromAny({e})!") if t.swift == "AnyObject" else t
            s = f"({el.swift})" if "any " in el.swift else el.swift
            out = T(f"[{s}]", "_P?", lambda e: f"_list({e}) {{ {v} in {el.to(v)} }}", lambda e: f"_array({e}!) {{ {v} in {el.frm(v)} }}"); out.default = "[]"; return out
        if name == "NSSet":
            el = self.type(args[0])
            if el.swift == "AnyObject": el = T("AnyHashable", "_P?", lambda e: f"_any({e}.base)!", lambda e: f"_fromAny({e})! as! AnyHashable")
            return T(f"Set<{el.swift}>", "_P?", lambda e: f"_set({e}) {{ {v} in {el.to(v)} }}", lambda e: f"_setFrom({e}!) {{ {v} in {el.frm(v)} }}")
        if name == "NSDictionary":
            if args[0] == "any NSCopying": k = T("AnyHashable", "_P?", lambda e: f"_any({e}.base)!", lambda e: f"_fromAny({e})! as! AnyHashable")
            else: k = self.type(args[0])
            x = self.type(args[1])
            if x.swift == "AnyObject" or x.swift == "Any": x = T("Any", "_P?", lambda e: f"(_any({e}) ?? so_null())", lambda e: f"_fromAny({e})!")
            w = fresh()
            return T(f"[{k.swift}: {x.swift}]", "_P?", lambda e: f"_dict({e}, {{ {v} in {k.to(v)} }}, {{ {w} in {x.to(w)} }})",
                     lambda e: f"_dictFrom({e}!, {{ {v} in {k.frm(v)} }}, {{ {w} in {x.frm(w)} }})")
        if name in INNER: name = INNER[name]; return T(name, "_P?", lambda e: f"{e}._o", lambda e: f"_w({name}.self, {e})!")
        if name in self.classes:
            full = f"{name}<{', '.join(args)}>"
            return T(full, "_P?", lambda e: f"{e}._o", lambda e: f"_w({full}.self, {e})!")
        raise Unsupported(name + "<>")

    def named(self, n):
        if n == "Self": return self.named(OUTSIDE.get(self.owner, self.owner) if OUTSIDE.get(self.owner) in STRUCT_CLASSES else self.owner)
        if n in ("SectionIdentifierType", "ItemIdentifierType"): n = "NSNumber"
        if n in STRUCT_CLASSES: return T(n, "_P?", lambda e: f"{e}._pointer", lambda e: f"{n}(_p: {e}!)")
        if n == "UICellAccessory": return T(n, "_P?", lambda e: f"{e}._pointer", lambda e: f"{n}(_p: {e}!)")
        if n in INNER and n != "CAFrameRateRange": n = INNER[n]
        if n == "CAFrameRateRange": return T(n, "SOF3", lambda e: f"_c({e})", lambda e: f"CAFrameRateRange({e})", "{CAFrameRateRange=fff}")
        if n in ("Void", "()"): return T("Void", "Void", lambda e: e, lambda e: e, "v")
        if n in ("BOOL", "Bool"): t = T("Bool", "UInt8", lambda e: f"({e} ? 1 : 0)", lambda e: f"({e} != 0)", "C"); t.default = "false"; return t
        if n == "SIMFloat": t = T("CGFloat", "Double", lambda e: f"Double({e})", lambda e: f"CGFloat({e})", "d"); t.default = "0"; return t
        if n in ("NSTimeInterval", "CFTimeInterval"): return T("TimeInterval", "Double", lambda e: e, lambda e: e, "d")
        if n in ("NSComparisonResult", "ComparisonResult"): return T("ComparisonResult", "Int", lambda e: f"{e}.rawValue", lambda e: f"ComparisonResult(rawValue: {e})!", "q")
        if n in ("NSStringCompareOptions", "NSString.CompareOptions"): return T("NSString.CompareOptions", "UInt", lambda e: f"{e}.rawValue", lambda e: f"NSString.CompareOptions(rawValue: {e})", "Q")
        if n == "CGGlyph": return T("UInt16", "UInt16", lambda e: e, lambda e: e, "S")
        if n == "NSRange": return T("NSRange", "SORange", lambda e: f"_cRange({e})", lambda e: f"NSRange(location: {e}.a, length: {e}.b)", "{_NSRange=QQ}")
        if n in SCALARS: t = T(n, n, lambda e: e, lambda e: e, SCALARS[n]); t.default = "0"; return t
        if n in STRUCTS:
            k = STRUCTS[n]
            t = T(n, "SO" + k, lambda e: f"_c{k}({e})", lambda e: f"_s({e}, {n}.self)", "{%s=%s}" % (n, "d" * int(k))); t.default = n + "()"; return t
        if n in VALUES: s, f = VALUES[n]; return T(s, "_P?", lambda e: f"_ns({e})", lambda e: f"{f}({e}!)")
        if n == "OpaquePointer": return T("Selector", "_P?", lambda e: f"{e}.p", lambda e: f"Selector(p: {e}!)", ":")
        if n == "UnsafeMutableRawPointer": return T(n, "_P?", lambda e: e, lambda e: f"{e}!", "^v")
        if n == "AnyClass": return T("AnyClass", "_P?", lambda e: f"_class({e})", lambda e: f"_type({e}!)", "#")
        if n == "Any": return T("Any", "_P?", lambda e: f"_any({e})", lambda e: f"_fromAny({e})!")
        if n == "AnyObject": return T("AnyObject", "_P?", lambda e: f"_object({e})", lambda e: f"_wrap({e})!")
        if n in self.enums:
            raw, isset = self.enums[n]; inner = self.named(raw)
            t = T(n, inner.c, lambda e: f"{e}.rawValue", (lambda e: f"{n}(rawValue: {e})") if isset else (lambda e: f"_enum({n}.self, {e})"), inner.enc)
            t.default = f"{n}(rawValue: 0)" + ("" if isset else "!"); return t
        if n in self.wrappers:
            raw = self.named(self.wrappers[n]); s = FOUNDATION_NAMES.get(n, n)
            return T(s, raw.c, lambda e: raw.to(e + ".rawValue"), lambda e: f"{s}(rawValue: {raw.frm(e)})", raw.enc)
        if n in self.aliases:
            t = self.type(self.aliases[n])
            if n in HAND_ALIASES: return t
            out = T(n, t.c, t.to, t.frm, t.enc); out.function = getattr(t, "function", None); out.optional = t.optional; return out
        if n in self.generic: return T(n, "_P?", lambda e: f"_object({e})", lambda e: f"_w({n}.self, {e})!")
        if n in self.classes:
            t = T(n, "_P?", lambda e: f"{e}._o", lambda e: f"_w({n}.self, {e})!"); t.default = n + "()"; return t
        raise Unsupported(n)

    def function(self, text):
        end = closing(text, 0)
        rest = text[end + 1:].strip()
        if rest.startswith("async") or rest.startswith("throws"): raise Unsupported("async")
        ret = self.type(rest[2:].strip())
        params = []
        for p in split(text[1:end]):
            m = re.match(r"(?:_ )?\w+: (.*)", p)
            params.append((m[1] if m else p))
        ts = [self.type(p) for p in params]
        shown = [("@escaping " if hasattr(t, "function") and t.function and not t.optional else "") + t.swift for t in ts]
        swift = f"({', '.join(shown)}) -> {ret.swift}"
        c = f"@convention(c) ({', '.join(['_P?'] + [t.c for t in ts])}) -> {ret.c}"
        names = [fresh() for _ in ts]
        def to(e):
            call = f"_closure(b!, (({swift}).self))({', '.join(t.frm(n) for t, n in zip(ts, names))})"
            return f"_block({e}, unsafeBitCast({{ {', '.join(['b'] + names)} in {returned(ret, call)} }} as {c}, to: _P.self))"
        def frm(e):
            args = ", ".join(["k.p"] + [t.to(n) for t, n in zip(ts, names)])
            typed = ", ".join(f"{n}: {s}" for n, s in zip(names, shown))
            call = ret.frm(f"unsafeBitCast(k.invoke, to: ({c}).self)({args})")
            return f"{{ (p: _P) -> ({swift}) in let k = _Block(p); return {{ ({typed}) -> {ret.swift} in {call} }} }}({e}!)"
        t = T(swift, "_P?", to, frm, "@?"); t.function = True
        return t

# ---------------------------------------------------------------- Declarations

class Param:
    def __init__(self, world, text):
        m = re.match(r"(?:(\w+|`\w+`) )?(\w+|`\w+`): (.*)$", text, re.S)
        self.label, self.name, rest = m[1] or m[2], m[2], m[3]
        pieces = re.match(r"(.*?)(?: = (nil|\[\]|\S+))?$", rest, re.S)
        self.text, self.default = pieces[1], pieces[2]
        self.type = world.type(self.text)
        if self.name in ("self", "o", "f", "s", "_", "c", "p", "k", "type", "v", "b") or self.name in KEYWORDS: self.name += "_"
        # Methods lend a closure that Apple doesn't mark as escaping. Elsewhere it does escape, into a block, but `self` stays optional in it.
        self.escaping = getattr(self.type, "function", None) and not self.type.optional
        self.quiet = self.escaping and "@escaping" not in self.text
        # A header can say that a block runs on the main actor. The declaration says so too. Below it the closure is a plain one, as blocks don't know actors.
        if "@MainActor" in self.text and "->" in self.text:
            t = copy.copy(self.type); plain, to = t.swift, t.to
            t.swift = plain.replace("((", "(@MainActor (", 1) if t.optional else f"@MainActor {plain}"
            t.to = lambda e: to(f"unsafeBitCast({e}, to: ({plain}).self)")
            self.type = t
    def declare(self, defaults=True, lent=False):
        label = f"{self.label} {self.name}" if self.label != self.name else self.name
        lent = lent and self.quiet
        # Batch updates run before the call returns, so Apple's headers let them name members without `self.`
        now = self.name == "updates" and self.type.optional
        attr = "@_implicitSelfCapture " if self.quiet and not lent or now else ""
        return f"{attr}{label}: {'@escaping ' if self.escaping and not lent else ''}{self.type.swift}" + (f" = {self.default}" if self.default and defaults else "")
KEYWORDS = {"continue", "return", "where", "switch", "self", "func", "import", "else", "in", "is", "as", "for", "class", "default", "init", "operator", "protocol", "repeat"}

class Decl:
    """A method, property or initializer."""

def main():
    usr, stage, gnustep, out = sys.argv[1:5]
    out = pathlib.Path(out); out.mkdir(parents=True, exist_ok=True)
    args = ["-target", "x86_64-unknown-linux-gnu", "-I", stage, "-I", gnustep, "-resource-dir", usr + "/lib/swift", "-module-cache-path", str(out / "cache"),
            "-Xfrontend", "-enable-objc-interop", "-Xcc", "-fobjc-runtime=gnustep-2.0", "-Xcc", "-fblocks"]
    infos = {m: module_info(usr, m, args) for m in MODULES}
    Generator(infos, pathlib.Path(stage), gnustep, out).run()

class Generator:
    def __init__(self, infos, stage, gnustep, out):
        self.infos, self.stage, self.gnustep, self.outdir = infos, stage, gnustep, out
        self.w = World(); self.overloads = {}; self.told_apart = {}; self.out = []; self.selectors = {}; self.protocol_decls = []; self.exports = []; self.functions = []; self.skipped = []; self.forwarders = 0
        self.order = []          # class names, superclasses first
        self.getters = {}
        for h in stage.rglob("*.h"):
            # Two classes can have a property of one name, such as keyWindow, and only one of them its own getter
            owner = None
            for m in re.finditer(r"@(?:interface|protocol)\s+(\w+)|" + r"@property\s*\(([^)]*getter=(\w+)[^)]*)\)[^;]*?(\w+)\s*(?:NS_\w+|API_\w+\([^)]*\)|UI_\w+)?\s*;", h.read_text()):
                if m[1]: owner = m[1]
                else: self.getters[owner, m[4]] = m[3]

    def sel(self, name): return self.selectors.setdefault(name, len(self.selectors))
    def line(self, text=""): self.out.append(text)

    # Pass 1: names of all types
    def collect(self):
        self.types = []  # (kind, full name, entity, text)
        self.members = {}  # class or protocol → {usr: (entity, decl text)}
        self.supers, self.conforms, self.globals = {}, {}, {}
        self.added = {}  # what categories add to a class
        for info in self.infos.values():
            src = info["key.sourcetext"].encode()
            for e in info["key.entities"]: self.visit(e, src, "")
        # Swift takes a property that only repeats the superclass's for a method, and the superclass of this one is Foundation's
        usr = "c:objc(cs)NSTextStorage(py)string"
        if storage := self.members.get("NSTextStorage"):
            for other in [u for u, m in storage.items() if m[0]["key.name"] == "string()"]: del storage[other]
            storage[usr] = ({"key.name": "string", "key.usr": usr, "key.kind": "source.lang.swift.decl.var.instance"}, "var string: NSString { get }", "string")
        for name, more in self.added.items():
            if name in self.conforms: self.conforms[name] += [p for p in dict.fromkeys(more) if p in self.w.protocols and p not in self.conforms[name]]

    def text(self, e, src): return src[e["key.offset"]:e["key.offset"] + e["key.length"]].decode()

    def visit(self, e, src, outer):
        kind = e.get("key.kind", "").removeprefix("source.lang.swift.decl.")
        name = e.get("key.name", "")
        text = self.text(e, src)
        children = e.get("key.entities", [])
        if kind.startswith("extension"):
            target = re.match(r"(?:@\w+ )*extension ([\w.]+)", text)
            name = target[1] if target else name
            self.added.setdefault(INNER.get(name, name), []).extend(INNER.get(i["key.name"], i["key.name"]) for i in e.get("key.conforms", []))
            for c in children: self.visit(c, src, name)
            return
        full = f"{outer}.{name}" if outer else name
        if kind in ("enum", "struct") and full not in self.w.enums and full not in self.w.wrappers:
            head = text.split("{")[0]
            raw = re.search(r"init\((?:rawValue |_ )rawValue: (\w+)\)", text)
            if kind == "enum": self.w.enums[full] = (re.search(r"enum [\w`]+ : (\w+)", head)[1], False)
            elif "OptionSet" in head: self.w.enums[full] = (raw[1], True)
            elif raw: self.w.wrappers[full] = raw[1]
            else: return
            self.types.append((kind, full, e, src))
        elif kind == "class":
            full = INNER.get(full, full)
            if full not in self.w.classes:
                self.w.classes[full] = e
                g = re.match(r"(?:@\w+ )*class \w+<(.*?)>", text)
                self.supers[full] = next((i["key.name"] for i in e.get("key.inherits", [])), None)
                head = text.split("{")[0]
                m = re.search(r"class [\w<>: ,]*? : ([\w.]+(?:<[\w, ]+>)?)", head)
                if m and self.supers[full]: self.supers[full] = m[1]
                self.generics = getattr(self, "generics", {})
                self.supers[full] = INNER.get(self.supers[full], self.supers[full])
                if g and full not in OUTSIDE: self.generics[full] = [x.split(":")[0].strip() for x in split(g[1])]
                self.conforms[full] = [INNER.get(i["key.name"], i["key.name"]) for i in e.get("key.conforms", [])]
                self.members.setdefault(full, {})
        elif kind == "protocol":
            full = INNER.get(full, full)
            self.w.protocols[full] = e
            self.conforms[full] = [INNER.get(i["key.name"], i["key.name"]) for i in e.get("key.conforms", [])]
            self.members.setdefault(full, {})
        elif kind == "typealias":
            m = re.search(r"typealias [\w`]+ = (.*)", text, re.S)
            self.w.aliases[full] = m[1]
        elif kind.startswith(("function", "var")) and "local" not in kind:
            outer = INNER.get(outer, outer)
            usr = e.get("key.usr", "")
            if not outer: self.globals.setdefault(usr, (e, text, None))
            elif usr.startswith("c:@") or "objc" not in usr:
                if outer not in self.w.enums and outer not in self.w.wrappers or usr.startswith("c:@") and "enum" not in kind and "@E" not in usr and "@Ea" not in usr:
                    self.globals.setdefault(usr, (e, text, outer))
            elif " async" not in re.sub(r"\(.*\)", "", text) :
                self.members.setdefault(outer, {}).setdefault(usr, (e, text, info_usr_selector(usr)))
            return
        for c in children: self.visit(c, src, OUTSIDE.get(full, full))

    # Constants: the values of option sets and of names that share a value
    def constants(self):
        wanted = []
        for kind, full, e, src in self.types:
            for c in e.get("key.entities", []):
                k = c.get("key.kind", "")
                if k.endswith(("var.static", "enumelement")) and c.get("key.usr", "").startswith("c:@"): wanted.append(c["key.usr"].split("@")[-1])
        path = self.outdir / "values.m"
        wanted = [n for n in sorted(set(wanted)) if re.fullmatch(r"\w+", n) and self.is_integer(n)]
        path.write_text("#import <UIKit/UIKit.h>\nconst long long values[] = {" + ", ".join(f"(long long){n}" for n in wanted) + "};\n")
        ir = subprocess.run(["/usr/bin/clang", "-fobjc-runtime=gnustep-2.0", "-fblocks", "-w", "-DGNUSTEP", "-DGNUSTEP_BASE_LIBRARY=1", "-D_NATIVE_OBJC_EXCEPTIONS",
                             "-isystem", self.gnustep, "-I", str(self.stage), "-S", "-emit-llvm", "-o", "-", str(path)], check=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
        row = re.search(r"@values = .*?\[(.*?)\],? align", ir)[1].split("[")[-1]
        self.values = dict(zip(wanted, (int(x) for x in re.findall(r"i64 (-?\d+)", row))))
        path.unlink()

    def is_integer(self, name):
        if not hasattr(self, "enum_names"):
            text = "\n".join(h.read_text() for h in self.stage.rglob("*.h"))
            self.enum_names = set()
            for m in re.finditer(r"NS_(?:ENUM|OPTIONS)\([\w ]+,\s*\w+\)\s*\{(.*?)\}", text, re.S): self.enum_names |= set(re.findall(r"\b([A-Za-z_]\w+)\b", re.sub(r"//.*|/\*.*?\*/", "", m[1])))
        return name in self.enum_names

    def emit_types(self):
        for kind, full, e, src in self.types:
            if full.split(".")[0] in SKIP and full.split(".")[0] not in self.w.classes: continue
            if full in FOUNDATION_NAMES: self.foundation_constants(full, e, src); continue
            outer, _, name = full.rpartition(".")
            # Swift 4 had these types under their Objective-C names.
            old = e.get("key.usr", "").split("@")[-1]
            if outer and re.fullmatch(r"(UI|NS)\w+", old) and not re.search(rf"\b(typealias|class|struct|enum) {old}\b", OLD_NAMES):
                self.line(f'@available(swift, obsoleted: 4.2, renamed: "{full}") public typealias {old} = {full}')
            if outer: self.line(f"extension {outer} {{")
            if full in self.w.enums:
                raw, isset = self.w.enums[full]; raw = "Int" if raw == "NSInteger" else raw
                self.line(f"public {'struct' if isset else 'enum'} {name}: {'OptionSet, ' if isset else raw + ', '}{'Hashable, ' if isset else ''}Sendable {{")
                if isset: self.line(f"  public let rawValue: {raw}; public init(rawValue: {raw}) {{ self.rawValue = rawValue }}")
                seen = set()
                for c in e.get("key.entities", []):
                    k, t = c.get("key.kind", ""), self.text(c, src)
                    constant = c.get("key.usr", "").split("@")[-1]
                    if constant not in getattr(self, "values", {}): continue
                    member, v = re.sub(r"\(.*", "", c["key.name"]), self.values[constant]
                    if member in seen: continue
                    seen.add(member)
                    shown = f"`{member}`" if member in KEYWORDS else member
                    if k.endswith("enumelement"): self.line(f"  case {shown} = {v}")
                    elif isset: self.line(f"  public static let {shown} = {name}(rawValue: {v & 0xffffffffffffffff if raw.startswith('U') else v})")
                    else: self.line(f"  public static var {shown}: {name} {{ {name}(rawValue: {v})! }}")
                # Apps make a curve from the keyboard's number, 7, which Apple doesn't list. A fifth case would break every switch over the four.
                if full == "UIView.AnimationCurve": self.line("  public init?(rawValue: Int) { switch rawValue { case 1: self = .easeIn; case 2: self = .easeOut; case 3: self = .linear; case 0, 4...7: self = .easeInOut; default: return nil } }")
                self.line("}")
            else:
                raw = self.w.named(self.w.wrappers[full]).swift
                self.line(f"public struct {name}: {'OptionSet' if full == 'UIAccessibilityTraits' else 'RawRepresentable'}, Hashable, Sendable {{")
                self.line(f"  public {'let' if full == 'UIAccessibilityTraits' else 'var'} rawValue: {raw}; public init(rawValue: {raw}) {{ self.rawValue = rawValue }}; public init(_ rawValue: {raw}) {{ self.rawValue = rawValue }}")
                self.wrapper_constants(full, e)
                self.line("}")
            if outer: self.line("}")

    def foundation_constants(self, full, e, src):
        self.line(f"extension {FOUNDATION_NAMES[full]} {{")
        self.wrapper_constants(full, e)
        self.line("}")

    def wrapper_constants(self, full, e):
        found = {c["key.usr"]: c["key.name"] for c in e.get("key.entities", []) if c.get("key.kind", "").endswith("var.static") and c.get("key.usr", "").startswith("c:@")}
        found.update({usr: x["key.name"] for usr, (x, _, outer) in self.globals.items() if outer == full})
        for usr, name in found.items():
            shown = f"`{name}`" if name in KEYWORDS else name
            own = re.search(r": ([^{:]*)$", self.globals[usr][1]) if usr in self.globals else None  # UIContentSizeCategory.didChangeNotification isn't a category
            t = self.w.type(own[1].strip()) if own and "NSNotification" in own[1] else self.w.named(full)
            self.line(f"  public static let {shown} = {self.load(usr.split('@')[-1], t)}")

    def load(self, c_name, t):
        if c_name not in self.exports: self.exports.append(c_name)
        return t.frm(f"so_global({self.exports.index(c_name)}).load(as: {t.c.replace('_P?', 'Optional<_P>') if t.c == '_P?' else t.c}.self)")

    # Methods

    def parse(self, e, text, owner):
        """Returns (kind, static, params, return type, failable, convenience, optional, settable)."""
        self.w.owner = owner
        self.w.generic = set(getattr(self, "generics", {}).get(owner, []))
        text = re.sub(r"/\*.*?\*/", "", text)
        d = Decl()
        d.optional = bool(e.get("key.is_optional"))
        d.inherited = "/*not inherited*/" not in self_text(e, text)
        d.name = e["key.name"]
        d.usr = e["key.usr"]
        d.selector = info_usr_selector(d.usr)
        d.cls = "(cm)" in d.usr or "(cpy)" in d.usr
        m = re.search(r"\b(func|var|let|init|subscript)\b", text)
        d.kind = m[1]
        d.weak = bool(re.search(r"\bweak\b", text[:m.start()]))
        if d.kind == "subscript": raise Unsupported("subscript")
        d.convenience = "convenience" in text[:m.start()]
        rest = text[m.end():]
        if d.kind in ("var", "let"):
            m = re.match(r"\s*([\w`]+): (.*?)(\s*\{(.*)\})?$", rest, re.S)
            d.name = m[1]; d.type = self.w.type(m[2])
            d.settable = d.kind == "var" and (not m[3] or "set" in m[4])
            prop = d.selector
            d.getter = self.getters.get((re.search(r"objc\((?:cs|pl)\)(\w+)", d.usr)[1], prop), prop)
            d.setter = "set" + prop[0].upper() + prop[1:] + ":"
            return d
        d.failable = rest.startswith(("?", "!")) if d.kind == "init" else False
        start = rest.index("(")
        d.head = rest[:start].strip()
        end = closing(rest, start)
        d.params = [Param(self.w, p) for p in split(rest[start + 1:end])]
        for p in d.params: p.default = DEFAULTS.get(d.selector, {}).get(p.label, p.default)
        tail = rest[end + 1:].strip()
        if tail.startswith("throws"): raise Unsupported("throws")
        if tail.startswith("where"): raise Unsupported("where")
        d.ret = self.w.type(tail[2:].strip()) if tail.startswith("->") else self.w.type("Void")
        d.shown = d.name.split("(")[0]
        if d.shown in KEYWORDS: d.shown = f"`{d.shown}`"
        return d

    def cfunc(self, params, ret): return f"@convention(c) ({', '.join(['_P', '_P'] + [p.c for p in params])}) -> {ret}"

    def send(self, selector, params, ret, target="_o", imp=None):
        """The expression that calls a method; params are (type, expression) pairs."""
        s = self.sel(selector)
        call = f"unsafeBitCast({imp or f'_imp(self, {s})'}, to: ({self.cfunc([t for t, _ in params], ret.c)}).self)({', '.join([target, f'_S[{s}]!'] + [t.to(e) for t, e in params])})"
        return ret.frm(call)

    def emit_member(self, owner, d, access="open", override=False, mirrored=None, target="_o"):
        """A method or property of a class that calls Objective-C."""
        o = "override " if override else ""
        void = self.w.named("Void")
        def imp(selector): return f"_classImp({cls}, {self.sel(selector)})" if d.cls else None
        cls = "_class(self)"
        tgt = cls if d.cls else target
        lead = f"  {o}{access} {'class ' if d.cls else ''}"
        def guarded(selector, expression, fallback):
            if not mirrored or not d.optional: return expression
            return f"{{ guard so_responds(_o, _S[{self.sel(selector)}]!) else {{ {fallback} }}; return {expression} }}()"
        if d.kind in ("var", "let"):
            get = self.send(d.getter, [], d.type, tgt, imp(d.getter))
            if mirrored and d.optional: get = guarded(d.getter, get, self.zero(d.type))
            if d.settable:
                put = self.send(d.setter, [(d.type, "newValue")], void, tgt, imp(d.setter))
                if mirrored and d.optional: put = f"if so_responds(_o, _S[{self.sel(d.setter)}]!) {{ {put} }}"
                # Apps may override a weak property with or without the word, but a strong one only without it
                weak = "weak " if d.weak and not override else ""
                self.line(f"  {weak}{lead.strip()} var {d.name}: {d.type.swift} {{ get {{ {get} }} set {{ {put} }} }}")
            else: self.line(f"{lead}var {d.name}: {d.type.swift} {{ {get} }}")
        else:
            call = self.send(d.selector, [(p.type, p.name) for p in d.params], d.ret, tgt, imp(d.selector))
            lent = [p.name for p in d.params if p.quiet]
            for n in lent:
                assert f"_block({n}, " in call
                call = f"withoutActuallyEscaping({n}) {{ {n} in let l_{n} = _Loan({n}); defer {{ l_{n}.end() }}; return {call.replace(f'_block({n}, ', f'l_{n}.block(')} }}"
            ps = ", ".join(p.declare(lent=True) for p in d.params)
            guard = f"guard so_responds(_o, _S[{self.sel(d.selector)}]!) else {{ {self.zero(d.ret)} }}; " if mirrored and d.optional else ""
            result = "" if d.ret.swift == "Void" else f" -> {d.ret.swift}"
            # The layer that a layer's copy is made of has the same class
            if d.selector == "presentationLayer": result, call = " -> Self?", f"({call}).map {{ unsafeDowncast($0, to: Self.self) }}"
            # Each kind of size makes its own class's, which extensions of apps give back as Self.
            if d.cls and d.ret.swift == "NSCollectionLayoutDimension": result, call = " -> Self", f"unsafeDowncast({call}, to: Self.self)"
            if d.selector == "modelLayer": result, call = " -> Self", f"unsafeDowncast({call}, to: Self.self)"
            discard = ("@MainActor " if d.name in MAIN_METHODS else "") + "" if d.ret.swift == "Void" else "@discardableResult "
            self.line(f"  {discard}{lead.strip()} func {d.shown}({ps}){result} {{ {guard}return {call} }}")

    def late(self, d):
        """In the empty version of an optional method: a class whose parent conforms may have the method, which Swift's conformance doesn't see."""
        if d.cls or not d.params or any("->" in p.type.swift for p in d.params): return ""
        call = f"f(self, [{', '.join(p.name for p in d.params)}])"
        found = f"if let f = _added(self, {self.sel(d.selector)}, \"{self.told_apart.get(id(d), d.name)}\")"
        if d.ret.swift == "Void": return f"{found} {{ _ = {call}; return }}; "
        if d.ret.optional: return f"{found} {{ return {call} as? {d.ret.swift.rstrip('?!')} }}; "
        return f"{found}, let r = {call} as? {d.ret.swift} {{ return r }}; "

    def zero(self, t):
        if t.swift == "Void": return "return"
        if t.optional: return "_simMissing(); return nil"
        return f"_simMissing(); return {t.default}" if t.default else "fatalError(\"not implemented\")"

    def forwarder(self, owner, d, is_protocol):
        """C functions through which Objective-C reaches an app's implementation. Returns _Entry expressions."""
        entries = []
        def emit(selector, params, ret, body):
            n = self.forwarders; self.forwarders += 1
            typed = "".join(f", _ a{i}: {t.c}" for i, t in enumerate(params))
            names = "".join(f", a{i}" for i in range(len(params)))
            c = self.cfunc(params, ret.c)
            dead = "return _none()" if is_protocol else f"return unsafeBitCast({'_metaFramework' if d.cls else '_framework'}(o, s), to: ({c}).self)(o, s{names})"
            if d.cls: find = f"guard let v = _type(o) as? {owner}.Type else {{ {dead} }}"
            elif is_protocol: find = f"guard let v = _live(o) as? any {owner} else {{ {dead} }}"
            else: find = f"guard let l = _live(o) else {{ {dead} }}; let v = unsafeDowncast(l, to: {owner}.self)"
            iso = "@MainActor " if d.name in MAIN_METHODS else "" if owner in NONISOLATED_PROTOCOLS or not (is_protocol or self.is_main(owner)) else "@MainActor "
            self.line(f"{iso}func _f{n}(_ o: _P, _ s: _P{typed}) -> {ret.c} {{ {find}; {body} }}")
            enc = ret.enc + "@:" + "".join(t.enc for t in params)
            entries.append(f'_Entry(name: "{self.told_apart.get(id(d), d.name)}", selector: {self.sel(selector)}, types: "{enc}", imp: unsafeBitCast({{ {iso}{closure_names(len(params))} in _f{n}({closure_names(len(params))}) }} as {iso}{c}, to: _P.self), isClass: {"true" if d.cls else "false"}, isOptional: {"true" if d.optional else "false"})')
        void = self.w.named("Void")
        if d.kind in ("var", "let"):
            emit(d.getter, [], d.type, f"return {returned(d.type, 'v.' + d.name)}")
            if d.settable: emit(d.setter, [d.type], void, f"{'var w = v; w' if is_protocol else 'v'}.{d.name} = {d.type.frm('a0')}")
        else:
            args = ", ".join((f"{p.label}: " if p.label != "_" else "") + p.type.frm(f"a{i}") for i, p in enumerate(d.params))
            call = f"v.{d.shown}({args})"
            emit(d.selector, [p.type for p in d.params], d.ret, "return " + returned(d.ret, call) if d.ret.swift != "Void" else call)
        return entries

    def is_main(self, cls):
        while cls:
            cls = cls.split("<")[0]
            if cls in MAIN: return True
            cls = self.supers.get(cls)
        return False

    def ancestors(self, cls):
        out = []
        cls = self.supers.get(cls)
        while cls:
            cls = cls.split("<")[0]
            if cls not in self.w.classes: break
            out.append(cls); cls = self.supers.get(cls)
        return out

    def protocol_closure(self, names):
        out = []
        for n in names:
            if n in self.w.protocols and n not in out: out.append(n); out += [x for x in self.protocol_closure(self.conforms[n]) if x not in out]
        return out

    def decls(self, owner):
        result = []
        for usr, (e, text, sel) in self.members.get(owner, {}).items():
            if e["key.name"].startswith("init") or not e.get("key.kind", "").endswith("static"):
                try: result.append(self.parse(e, text, owner))
                except Unsupported as x: self.skipped.append(f"{owner}.{e['key.name']}: {x}")
        return result

    # Protocols

    def emit_protocol(self, name):
        decls = [d for d in self.decls(name) if d.kind != "init" and not d.cls]
        # Methods that differ only in a type, such as shouldReceive for a touch, a press or an event: the app may have just one of them.
        for d in decls:
            same = [x for x in decls if x.kind == "func" and x.name == d.name] if d.kind == "func" else []
            if len(same) < 2: continue
            at = next(i for i in range(len(d.params)) if len({x.params[i].type.swift for x in same}) == len(same))
            self.overloads[d.name] = str(at)
            self.told_apart[id(d)] = f"{d.name}|{d.params[at].type.swift.split('.')[-1]}"
        above = [c for c in self.conforms[name] if c in self.w.protocols]
        iso = "" if name in NONISOLATED_PROTOCOLS else "@preconcurrency @MainActor "
        self.line(f"{iso}public protocol {name}: {', '.join(above) or 'NSObjectProtocol'} {{")
        for d in decls:
            if d.kind == "var": self.line(f"  var {d.name}: {d.type.swift} {{ get{' set' if d.settable else ''} }}")
            else: self.line(f"  {'@MainActor ' if d.name in MAIN_METHODS else ''}func {d.shown}({', '.join(p.declare(False) for p in d.params)}) -> {d.ret.swift}")
        for need, _ in PROTOCOL_MEMBERS.get(name, []): self.line("  " + need)
        self.line("}")
        self.line(f"extension {name} {{")
        for need, body in PROTOCOL_MEMBERS.get(name, []): self.line(f"  public {need} {{ {body} }}")
        for d in decls:
            if not d.optional: continue
            if d.kind == "var": self.line(f"  public var {d.name}: {d.type.swift} {{ get {{ {self.zero(d.type)} }}{' set {}' if d.settable else ''} }}")
            else: self.line(f"  public func {d.shown}({', '.join(p.declare(False) for p in d.params)}) -> {d.ret.swift} {{ {self.late(d)}{'SIMIgnoreLink(); ' if any(p.name == 'URLContexts' for p in d.params) else ''}{self.zero(d.ret)} }}")
        self.line("}")
        self.protocol_decls.append((name, decls))
        entries = [x for d in decls for x in self.forwarder(name, d, True)]
        self.protocol_tables.append((name, entries))
        # A stand-in for private objects of the framework
        self.line(f"{iso}final class _Proxy_{name}: _SIMObject, {name}, @unchecked Sendable {{")
        self.line("  nonisolated init(_ p: _P) { _begin(); super.init(); _ = _end(); so_retain(p); _p = p }")
        seen = set()
        for p in [name] + self.protocol_closure(self.conforms[name]):
            for d in self.decls(p):
                if d.kind == "init" or d.cls or member_key(d) in seen: continue
                seen.add(member_key(d)); self.emit_member(name, d, access="public", mirrored=True)
        self.line("}")

    # Classes

    def emit_class(self, name):
        sup = self.supers.get(name)
        base = sup if sup and sup.split("<")[0] in self.w.classes else "_SIMObject" if self.is_main(name) else "_SIMPlain"
        chain = self.ancestors(name)
        inherited = {member_key(d) for a in chain for d in self.class_decls[a]}
        above = {p for a in chain for p in self.protocol_closure(self.conforms[a])}
        protocols = [p for p in self.conforms[name] if p in self.w.protocols and p not in above]
        generics = getattr(self, "generics", {}).get(name)
        # @preconcurrency gives apps in Swift 5 mode the leniency they get with Apple's UIKit
        iso = "@preconcurrency @MainActor " if self.is_main(name) and not any(self.is_main(a) for a in chain) else ""
        gen = "<" + ", ".join(f"{g}: AnyObject" for g in generics) + ">" if generics else ""
        outer, _, short = name.rpartition(".")
        if outer: self.line(f"extension {outer} {{")
        # `extension` members can't be overridden in Swift, so categories are part of the class here.
        copies = "NSCopying" in self.conforms[name] and not name.startswith("_") and not any("NSCopying" in self.conforms[a] for a in chain)
        mutable = copies and "NSMutableCopying" in self.conforms[name]
        self.line(f"{iso}open class {short}{gen}: {', '.join([base] + [p for p in protocols if p not in ANY_THREAD.get(name, ())] + SWIFT_PROTOCOLS.get(name, []) + (['NSCopying'] if copies else []) + (['NSMutableCopying'] if mutable else []))}, @unchecked Sendable {{")
        for member in SWIFT_MEMBERS.get(name, []): self.line("  " + (member.replace("SEL_INIT", str(self.sel("init"))) if "SEL_INIT" in member else member))
        if copies: self.line("  nonisolated open func copy(with zone: NSZone? = nil) -> Any { _frameworkCopy() }")
        if mutable: self.line("  nonisolated open func mutableCopy(with zone: NSZone? = nil) -> Any { _frameworkCopy(mutable: true) }")
        own = [d for d in self.class_decls[name]]
        members, seen = [], set()
        for d in own:
            if d.kind == "init" or member_key(d) in seen or NARROWED.get(name) == d.name: continue
            seen.add(member_key(d)); members.append(d)
            self.emit_member(name, d, override=member_key(d) in inherited and (name, d.selector) not in OVERLOADS and not any(NARROWED.get(a) == d.name for a in chain))
        for p in self.protocol_closure(protocols):
            for d in self.decls(p):
                if d.kind == "init" or member_key(d) in seen or member_key(d) in inherited: continue
                seen.add(member_key(d)); members.append(d)
                self.emit_member(name, d, mirrored=True)
                self.class_decls[name].append(d)
        self.emit_constants(name)
        entries = self.emit_inits(name, base, chain)
        if name in MEMBERS: self.line("  " + MEMBERS[name])
        if name in LITERALS: self.line("  public required convenience " + LITERALS[name])
        self.line("}")
        for p in ANY_THREAD.get(name, ()): self.line(f"extension {name}: {p} {{}}")
        if name in NARROWED:
            # Subclasses give this property a narrower type, which Swift only allows for a property that isn't a member of the class.
            d = next(d for d in own if d.name == NARROWED[name]); start = len(self.out)
            self.emit_member(name, d, access="public")
            self.out[start] = f"@preconcurrency @MainActor public protocol _{name}Base: {name} {{}}\nextension {name}: _{name}Base {{}}\nextension _{name}Base {{\n{self.out[start]}\n}}"
        if outer: self.line("}")
        if generics: return
        pairs = [x for d in members if not (d.cls and d.kind != "var") for x in self.forwarder(name, d, False)] + entries
        if copies: pairs.append(f'_Entry(name: "copy(with:)", selector: {self.sel("copyWithZone:")}, types: "@@:^v", imp: unsafeBitCast(_copyThunk, to: _P.self))')
        self.class_tables.append((name, pairs))

    def emit_struct(self, full):
        """The struct that apps see in place of a class. It copies its object before a change when someone else may see it too."""
        inner = INNER[full]; outer, _, short = full.rpartition(".")
        protocols = ["UIContentConfiguration"] if "_UIContentConfiguration" in self.conforms[inner] else []
        if outer: self.line(f"extension {outer} {{")
        self.line(f"public struct {short}: {', '.join(['_SIMValue', 'Hashable', '@unchecked Sendable'] + protocols)} {{")
        self.line(f"  var _ref: {inner}\n  public var _pointer: _P {{ so_autorelease(so_copy(_ref._o)!) }}\n  public init(_p p: _P) {{ _ref = {inner}._copying(p) }}\n  init(_ref r: {inner}) {{ _ref = r }}")
        self.line(f"  mutating func _own() {{ if !isKnownUniquelyReferenced(&_ref) {{ _ref = {inner}._copying(_ref._o) }} }}")
        self.line(f"  public static func == (a: Self, b: Self) -> Bool {{ a._ref === b._ref || so_equal(a._ref._o, b._ref._o) }}\n  public func hash(into h: inout Hasher) {{ h.combine(_ref.hash) }}")
        nested, copied, seen = [], [], set()
        for d in self.class_decls[inner]:
            if member_key(d) in seen or d.name in STRUCT_SKIP: continue
            seen.add(member_key(d))
            if d.kind in ("var", "let"):
                inside = INNER.get(d.type.swift) if d.type.swift in STRUCT_CLASSES else None
                if d.settable: self.line(f"  public var {d.name}: {d.type.swift} {{ get {{ _ref.{d.name} }} set {{ _own(); _ref.{d.name} = newValue }} }}"); copied.append(d.name)
                elif inside: self.line(f"  public var {d.name}: {d.type.swift} {{ get {{ _ref.{d.name} }} set {{ _own(); _ref._live_{d.name}._assign(newValue._ref) }} }}"); nested.append((d, inside))
                else: self.line(f"  public var {d.name}: {d.type.swift} {{ _ref.{d.name} }}")
                continue
            ps = ", ".join(p.declare() for p in d.params)
            args = ", ".join((f"{p.label}: " if p.label != "_" else "") + p.name for p in d.params)
            if d.kind == "init": self.line(f"  public init({ps}) {{ _ref = {inner}({args}) }}")
            elif d.cls: self.line(f"  public static func {d.shown}({ps}) -> {d.ret.swift} {{ {inner}.{d.shown}({args}) }}")
            else:
                main = "@MainActor " if d.name in MAIN_METHODS else ""
                self.line(f"  {main}public {'mutating ' if d.ret.swift == 'Void' else ''}func {d.shown}({ps}) -> {d.ret.swift} {{ {'_own(); ' if d.ret.swift == 'Void' else ''}_ref.{d.shown}({args}) }}")
        self.line("}")
        if outer: self.line("}")
        self.line(f"extension {inner} {{\n  static func _copying(_ p: _P) -> {inner} {{ let c = so_copy(p)!; defer {{ so_release(c) }}; return _w({inner}.self, c)! }}")
        for d, inside in nested:
            s = self.sel(d.getter)
            self.line(f"  var _live_{d.name}: {inside} {{ _w({inside}.self, unsafeBitCast(_imp(self, {s}), to: (@convention(c) (_P, _P) -> _P?).self)(_o, _S[{s}]!))! }}")
        self.line(f"  func _assign(_ o: {inner}) {{ {'; '.join([f'{n} = o.{n}' for n in copied] + [f'_live_{d.name}._assign(o._live_{d.name})' for d, _ in nested])} }}\n}}")

    def emit_constants(self, owner):
        for usr, (e, text, outer) in self.globals.items():
            if outer != owner or "var" not in e["key.kind"]: continue
            try:
                m = re.search(r"(?:let|var) ([\w`]+): ([^{]*)", text)
                self.line(f"  nonisolated public class var {m[1]}: {self.w.type(m[2]).swift} {{ {self.load(usr.split('@')[-1], self.w.type(m[2]))} }}")
            except Unsupported as x: self.skipped.append(f"{owner}.{e['key.name']}: {x}")

    def emit_inits(self, name, base, chain):
        """Designated initializers make the Objective-C object; the others prepare one and call a designated initializer."""
        inits = [d for d in self.class_decls[name] if d.kind == "init"]
        signature = lambda d: d.name
        coder = any(c in CODER for c in [name] + chain)
        designated, others = [], []
        used = set()
        for d in sorted(inits, key=lambda d: d.cls):  # some exist both as an initializer and as a factory method
            if d.selector == "initWithCoder:" or signature(d) in used or (d.name == "init()" and name in FORWARD_INHERITED): continue
            used.add(signature(d))
            original = self.members[name].get(d.usr)
            plain = not d.convenience and d.inherited and not d.cls and (name, d.selector) not in CONVENIENCE and not d.failable
            (designated if plain else others).append(d)
        # Classes such as UIImage, whose initializers need values that can't be made up
        if designated and name not in ("UIAccessibilityElement", "UIAccessibilityCustomAction", "NSTextAttachmentViewProvider") and not all(p.type.default or p.type.swift == "String" for p in designated[0].params): designated, others = [], designated + others
        parent = next((self.designated[a] for a in chain if a in self.designated), [])
        taken = {signature(d) for d in inits if not (d.name == "init()" and name in FORWARD_INHERITED)}
        empty = Decl(); empty.name, empty.selector, empty.params, empty.root = "init()", "init", [], True
        if not chain: parent = [empty]
        entries = []
        if not designated:
            self.designated[name] = parent
            primary = parent[0]
            if name in NEVER_NIL or name in CODER:  # with an init(coder:) of its own it inherits none
                for d in parent: self.designated_init(name, d, d, override=True)
        else:
            primary = designated[0]
            up = parent[0]
            passed = [d for d in parent if signature(d) not in taken]
            if passed and name not in FORWARD_INHERITED: primary = passed[0]
            for d in designated: self.designated_init(name, d, up, override=any(signature(p) == signature(d) for p in parent))
            if name in FORWARD_INHERITED:
                for d in passed:
                    known = {p.name: p for p in d.params}
                    a = ", ".join((f"{p.label}: " if p.label != '_' else '') + (p.name if p.name in known else self.default(p)) for p in primary.params)
                    self.line(f"  public override convenience init({', '.join(p.declare() for p in d.params)}) {{ self.init({a}) }}")
                self.designated[name] = list(designated)
            else:
                for d in passed: self.designated_init(name, d, d, override=True)
                self.designated[name] = designated + passed
        if coder and (designated or name in CODER or name in NEVER_NIL):
            s = self.sel("initWithCoder:")
            start = "super.init(coder: coder)" + ("!" if name in NEVER_NIL else "") if name not in CODER else "super.init()"
            self.line(f"  public required init{'' if name in NEVER_NIL else '?'}(coder: NSCoder) {{ _begin(); {start}; if _end(), !_construct(self, {s}, {{ o, f in unsafeBitCast(f, to: (@convention(c) (_P, _P, _P?) -> _P?).self)(o, _S[{s}]!, _ns(coder)) }}) {{ {'fatalError()' if name in NEVER_NIL else 'return nil'} }} }}")
        if designated and chain and coder and name not in CODER and "init()" not in taken and not any(signature(p) == "init()" for p in parent):
            a = ", ".join((f"{p.label}: " if p.label != '_' else '') + self.default(p) for p in primary.params)
            if name == "UIWindow": a = "frame: UIScreen.main.bounds"
            self.line(f"  public convenience init() {{ self.init({a}) }}")
        for d in others:
            args = [(p.type, p.name) for p in d.params]
            s = self.sel(d.selector)
            call = f"unsafeBitCast(f, to: ({self.cfunc([t for t, _ in args], '_P?')}).self)({', '.join(['c', f'_S[{s}]!'] + [t.to(e) for t, e in args])})"
            a = ", ".join((f"{p.label}: " if p.label != '_' else '') + self.default(p) for p in primary.params)
            if d.name == "init()" and any(signature(p) == "init()" for p in parent):
                if designated and primary.name != "init()": self.line(f"  public override convenience init() {{ self.init({a}) }}")
                continue
            over = "override " if any(signature(p) == signature(d) for p in parent) else ""
            fail = "return nil" if d.failable else 'fatalError("%s returned nil")' % d.selector
            over = "required " if (name, d.name) in REQUIRED else over
            self.line(f"  public {over}convenience init{'?' if d.failable else ''}({', '.join(p.declare() for p in d.params)}) {{ guard _prepare(type(of: self), alloc: {'false' if d.cls else 'true'}, {s}, {{ c, f in {call} }}) else {{ {fail} }}; self.init({a}) }}")
        # Objects that Objective-C makes of an app's class
        if designated and not getattr(self, "generics", {}).get(name) or name in CODER or name == "UIResponder" or not chain and "NSCopying" in self.conforms[name] and not getattr(self, "generics", {}).get(name):
            mine = (designated if name in FORWARD_INHERITED else self.designated[name]) or [empty]
            cases = []
            iso = "@MainActor " if self.is_main(name) else ""
            for i, d in enumerate(mine):
                a = ", ".join((f"{p.label}: " if p.label != '_' else '') + f"_argument({j})" for j, p in enumerate(d.params))
                cases.append(f"case {i}: self.init({a})")
                entries.append(self.init_entry(name, d, i, iso))
            if name in CODER:
                cases.append("case 99: self.init(coder: _argument(0))" + ("" if name in NEVER_NIL else "!"))
                c = Decl(); c.name, c.selector = "init(coder:)", "initWithCoder:"
                c.params = [Param(self.w, "coder: NSCoder")]
                entries.append(self.init_entry(name, c, 99, iso))
            self.line(f"  public convenience init(x: ()) {{ switch _thread.c.next {{ {'; '.join(cases)}; default: fatalError() }} }}")
            self.makers.add(name)
        self.primary[name] = primary
        return entries

    def init_entry(self, name, d, i, iso):
        n = self.forwarders; self.forwarders += 1
        ts = [p.type for p in d.params]
        typed = "".join(f", _ a{k}: {t.c}" for k, t in enumerate(ts)); names = "".join(f", a{k}" for k in range(len(ts)))
        c = self.cfunc(ts, "_P?")
        arguments = ", ".join(t.frm(f"a{k}") + ("" if not t.optional else " as Any?") for k, t in enumerate(ts))
        self.pending.append(f"func _f{n}(_ o: _P, _ s: _P{typed}) -> _P? {{ if let r = _create(o, {name}.self, {i}, [{arguments}]) {{ return r }}; return unsafeBitCast(_framework(o, s), to: ({c}).self)(o, s{names}) }}")
        return f'_Entry(name: "{d.name}", selector: {self.sel(d.selector)}, types: "@@:{"".join(t.enc for t in ts)}", imp: unsafeBitCast(_f{n} as {c}, to: _P.self))'

    def default(self, p):
        t = p.type
        if t.default: return t.default
        if t.swift == "String": return '""'
        if t.swift == "Any": return "NSNull()"
        if t.swift == "any NSTextLocation": return "_NoTextLocation()"
        raise SystemExit(f"no default for {t.swift}")

    def designated_init(self, name, d, up, override):
        a = ", ".join((f"{p.label}: " if p.label != '_' else '') + (p.name if up is d else self.default(p)) for p in up.params)
        s = self.sel(d.selector)
        args = [(p.type, p.name) for p in d.params]
        call = f"unsafeBitCast(f, to: ({self.cfunc([t for t, _ in args], '_P?')}).self)({', '.join(['o', f'_S[{s}]!'] + [t.to(e) for t, e in args])})"
        self.line(f"  public {'override ' if override else ''}init({', '.join(p.declare() for p in d.params)}) {{ _begin(); super.init({a}); if _end() {{ _construct(self, {s}, {{ o, f in {call} }}) }} }}")

    def write_parts(self):
        """Several files of about the same size, so that Swift can compile them at the same time."""
        blocks = []
        for line in "\n".join(self.out).split("\n"):
            # A declaration starts in the first column. An attribute alone on a line belongs to the one after it.
            starts = line[:1] not in ("", " ", "}", ")", "]", "#", "/")
            # So does a class inside an extension.
            if starts and not (blocks and (re.fullmatch(r"@[\w@() ,\"]+", blocks[-1][-1]) or re.fullmatch(r"extension [\w.]+ \{", blocks[-1][-1]))): blocks.append([line])
            elif blocks: blocks[-1].append(line)
        imports = [b[0] for b in blocks if b[0].startswith("import ")]
        blocks = ["\n".join(b) for b in blocks if not b[0].startswith("import ")]
        parts = [[] for _ in range(PARTS)]; total = sum(map(len, blocks)); done = 0
        for b in blocks: parts[min(PARTS - 1, done * PARTS // total)].append(b); done += len(b)
        for old in self.outdir.glob("Generated*.swift"): old.unlink()
        for i, part in enumerate(parts): (self.outdir / f"Generated{i}.swift").write_text("\n".join(["// Written by scripts/generate.py"] + imports + part) + "\n")

    def emit_functions(self):
        for usr, (e, text, outer) in self.globals.items():
            name = usr.split("@")[-1]
            if outer or e["key.name"].split("(")[0] in SKIP: continue
            try:
                if "function" in e["key.kind"]:
                    if "..." in text: raise Unsupported("variadic")
                    m = re.search(r"func ([\w`]+)\(", text); start = m.end() - 1; end = closing(text, start)
                    params = [Param(self.w, p) for p in split(text[start + 1:end])]
                    tail = text[end + 1:].strip(); ret = self.w.type(tail[2:] if tail.startswith("->") else "Void")
                    if name not in self.functions: self.functions.append(name)
                    c = f"@convention(c) ({', '.join(p.type.c for p in params)}) -> {ret.c}"
                    call = ret.frm(f"unsafeBitCast(so_function({self.functions.index(name)}), to: ({c}).self)({', '.join(p.type.to(p.name) for p in params)})")
                    self.line(f"public func {m[1]}({', '.join(p.declare() for p in params)}) -> {ret.swift} {{ {call} }}")
                else:
                    m = re.search(r"(?:let|var) ([\w`]+): ([^{]*)", text)
                    if "NSAttributedStringKey" in m[2]:
                        short = re.sub(r"^(?:NS|UI)(\w)(\w*?)(?:AttributeName|DocumentAttribute)?$", lambda k: k[1].lower() + k[2], m[1])
                        self.line(f"extension NSAttributedString.Key {{ public static let {short} = {self.load(name, self.w.type(m[2]))} }}"); continue
                    if e["key.kind"].endswith("global") and "{" in text: raise Unsupported("enum constant")
                    self.line(f"public var {m[1]}: {self.w.type(m[2]).swift} {{ {self.load(name, self.w.type(m[2]))} }}")
            except Unsupported as x: self.skipped.append(f"{e['key.name']}: {x}")

    def run(self):
        self.collect()
        for n in SKIP:
            self.w.classes.pop(n, None); self.w.protocols.pop(n, None)
        self.constants()
        self.class_decls, self.designated, self.primary = {}, {}, {}
        self.class_tables, self.protocol_tables, self.makers, self.pending = [], [], set(), []
        self.line("// Written by scripts/generate.py from the headers in uikit/include.\nimport SimObjC\nimport Foundation\nimport FoundationNetworking\nimport CoreGraphics\n")
        self.emit_types()
        for alias, text in self.w.aliases.items():
            if alias in HAND_ALIASES: continue
            outer, _, short = alias.rpartition(".")
            try: t = self.w.type(text)
            except Unsupported as x: self.skipped.append(f"{alias}: {x}"); continue
            self.line((f"extension {outer} {{ " if outer else "") + f"public typealias {short} = {t.swift}" + (" }" if outer else ""))
        for name in self.w.classes:
            self.class_decls[name] = [d for d in self.decls(name) if name not in BY_HAND or d.kind != "func"]
        for name in [n for n in ACCESSIBILITY if n in self.class_decls and not set(self.ancestors(n)) & set(ACCESSIBILITY)]:
            self.class_decls[name] += [d for d in self.decls("NSObject") if d.kind == "var" or d.kind == "func" and (d.name.startswith("accessibility") or d.name == "index(ofAccessibilityElement:)")]
        for name in self.w.protocols: self.emit_protocol(name)
        order = sorted(self.w.classes, key=lambda n: len(self.ancestors(n)))
        for name in order: self.emit_class(name)
        structs = [n for n in STRUCT_CLASSES if INNER[n] in self.w.classes]
        for name in structs: self.emit_struct(name)
        self.line(ONCE + " func _generatedValues() -> [(String, (_P) -> Any)] {\n  [" + ",\n   ".join(f'("{self.w.classes[INNER[n]]["key.usr"].split(")")[-1]}", {{ {n}(_p: $0) }})' for n in structs) + "]\n}")
        self.out += self.pending
        self.emit_functions()
        self.line(ONCE + " func _generatedClasses() -> [_Generated] {\n  var all: [_Generated] = []")
        for i, (name, entries) in enumerate(self.class_tables):
            c = self.w.classes[name]["key.usr"].split(")")[-1]
            p = self.primary[name]
            a = ", ".join((f"{x.label}: " if x.label != '_' else '') + self.default(x) for x in p.params)
            maker = f'"$s5UIKit{mangled(name)}C1xACyt_tcfC"' if name in self.makers else "nil"
            self.line(f'  all.append(_Generated(name: "{c}", type: {name}.self, make: _free {{ {name}({a}) }}, maker: {maker}, entries: _table{i}()))')
        self.line("  return all\n}")
        for i, (name, entries) in enumerate(self.class_tables): self.line(f"{ONCE} func _table{i}() -> [_Entry] {{ [{', '.join(entries)}] }}")
        self.line(ONCE + " func _generatedProtocolList() -> [_GeneratedProtocol] {\n  var all: [_GeneratedProtocol] = []")
        for i, (name, entries) in enumerate(self.protocol_tables): self.line(f'  all.append(_GeneratedProtocol(name: "{name}", type: (any {name}).self, matches: {{ $0 is any {name}.Type }}, entries: _ptable{i}()))')
        self.line("  return all\n}")
        for i, (name, entries) in enumerate(self.protocol_tables): self.line(f"{ONCE} func _ptable{i}() -> [_Entry] {{ [{', '.join(entries)}] }}")
        for name, constant in NAMED.items(): self.line(f"let {constant} = {self.sel(name)}")
        self.sel("initWithCoder:")
        self.write_parts()
        names = sorted(self.selectors, key=self.selectors.get)
        (self.outdir / "Exports.m").write_text("// Written by scripts/generate.py\n#import <UIKit/UIKit.h>\n#include \"SimObjC.h\"\n"
            + "const char *const so_selector_names[] = {" + ", ".join(f'"{n}"' for n in names) + "};\n" + f"const int so_selector_count = {len(names)};\n"
            + "static const void *const kGlobals[] = {" + ", ".join(f"&{n}" for n in self.exports) + "};\nconst void *so_global(long i) { return kGlobals[i]; }\n"
            + "static void *const kFunctions[] = {" + ", ".join(f"(void *){n}" for n in self.functions) + "};\nvoid *so_function(long i) { return kFunctions[i]; }\n")
        # A protocol that no class adopts isn't in the library unless something names it. The runtime is asked for them by name.
        found = sorted({n for h in (pathlib.Path(__file__).resolve().parents[2] / "uikit/include/UIKit").glob("*.h") for n in re.findall(r"^@protocol (\w+) *(?:<.*)?$", h.read_text(), re.M)})
        with open(self.outdir / "Exports.m", "a") as f: f.write("void so_keep_protocols(void) { Protocol *all[] = {" + ", ".join(f"@protocol({n})" for n in found) + "}; (void)all[0]; }\n")
        table = {n: {d.name: d.selector for d in ds if d.kind == "func"} for n, ds in self.class_decls.items()}
        # The optional methods of delegates, for calls such as delegate.done?(self)
        table["?"] = optional_methods(pathlib.Path(__file__).resolve().parents[2] / "frameworks/Sources") | {d.name: "Void" if d.ret.swift == "Void" else "value" for n, ds in self.protocol_decls for d in ds if d.kind == "func" and d.optional}
        # For #selector(UIScrollViewDelegate.scrollViewDidScroll(_:))
        table.update({"@" + n: {d.name: d.selector for d in ds if d.kind == "func"} for n, ds in self.protocol_decls})
        table["?overloads"] = self.overloads
        (self.outdir / "selectors.json").write_text(json.dumps({k: v for k, v in table.items() if v or k in self.class_decls}, indent=1, sort_keys=True))
        (self.outdir / "skipped.txt").write_text("\n".join(sorted(set(self.skipped))) + "\n")
        print(f"{len(self.w.classes)} classes, {len(self.w.protocols)} protocols, {len(names)} selectors, {len(set(self.skipped))} skipped")

# The tables are read once, when the app starts. Optimizing them took a third of the build and gains nothing.
ONCE = "@_optimize(none)"
PARTS = 12

def member_key(d): return (d.name, d.cls, d.selector)
def closure_names(n): return ", ".join(["o", "s"] + [f"a{i}" for i in range(n)])
def self_text(e, text): return text
def info_usr_selector(usr):
    m = re.search(r"\((?:im|cm|py|cpy)\)(.*)$", usr)
    return m[1] if m else ""

if __name__ == "__main__": main()
