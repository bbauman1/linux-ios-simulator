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
CGColorCreateSRGB CGColor.init(srgbRed:green:blue:alpha:)
CGColorCreateGenericRGB CGColor.init(red:green:blue:alpha:)
CGColorCreate CGColor.init(colorSpace:components:)
CGColorSpaceCreateWithName CGColorSpace.init(name:)
CGDataProviderCreateWithNSData CGDataProvider.init(data:)
CGImageCreate CGImage.init(width:height:bitsPerComponent:bitsPerPixel:bytesPerRow:space:bitmapInfo:provider:decode:shouldInterpolate:intent:)
CGBitmapContextCreate CGContext.init(data:width:height:bitsPerComponent:bytesPerRow:space:bitmapInfo:)
CGGradientCreateWithColors CGGradient.init(colorsSpace:colors:locations:)
CGGradientCreateWithColorComponents CGGradient.init(colorSpace:colorComponents:locations:count:)
"""
# Objective-C class, and the Swift struct in UIKit/ that stands for it wherever the class appears.
VALUES = """
UIListContentConfiguration UIListContentConfiguration
UIButtonConfiguration _UIButtonConfigurationValue
UIBackgroundConfiguration UIBackgroundConfiguration
UICollectionLayoutListConfiguration UICollectionLayoutListConfiguration
UICellConfigurationState UICellConfigurationState
UICellAccessory UICellAccessory
"""
# Written again in Swift, on top of the original.
HIDDEN = """UICellAccessoryDisclosureIndicator UICellAccessoryCheckmark UICellAccessoryLabel UICellAccessoryCustomView
UIListContentTextProperties UIListContentImageProperties NSDiffableDataSourceSnapshot UICollectionViewDiffableDataSource UITableViewDiffableDataSource
UIContentConfiguration UIContentView""".split()
# A class that lists its own designated initializers doesn't inherit NSObject's init(), so subclasses can declare one.
DESIGNATED = {"UIViewController": "initWithNibName:bundle:", "UITableViewController": "initWithStyle:"}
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
    if name not in hidden: return m[0]
    left.discard(name)
    bridge = f', swift_bridge("UIKit.{values[name]}")' if name in values else ""
    return f'__attribute__((swift_name("_{name}"){bridge}))\n{m[0]}'
for path in (inc / "UIKit").glob("*.h"):
    text = path.read_text()
    text = re.sub(r"^@(interface|protocol) (\w+)(?! *\()(?! *;)", rename, text, flags=re.M)
    text = re.sub(r"(id<UIContentConfiguration> contentConfiguration)(?=;)", r"\1 __attribute__((swift_private))", text)
    for cls, start in DESIGNATED.items():
        first = start.split(":")[0]
        text = re.sub(r"(^@interface " + cls + r"\b(?:(?!^@end).)*?^- \([^)]*\)" + first + r":[^;]*?)(\s*NS_DESIGNATED_INITIALIZER)?;", r"\1 NS_DESIGNATED_INITIALIZER;", text, flags=re.M | re.S)
    path.write_text(text)
assert not left, left
text = notes.read_text()
text = re.sub(r"^- Name: (\w+)\n  SwiftName: [^\n]*\n", lambda m: f"- Name: {m[1]}\n" if m[1] in hidden else m[0], text, flags=re.M)
notes.write_text(text)
