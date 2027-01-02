"""Writes a small .sks file, a keyed archive as Xcode's scene editor makes it. usage: make-scene.py <file>"""
import plistlib, sys
from plistlib import UID
objects = ["$null"]
def add(o): objects.append(o); return UID(len(objects) - 1)
def kind(*names): return add({"$classname": names[0], "$classes": list(names)})
array, value, ship, scene, mapping = kind("NSArray"), kind("NSValue"), kind("SKSpriteNode", "SKNode"), kind("SKScene", "SKNode"), kind("NSMutableDictionary")
empty = add({"$class": array, "NS.objects": []})
info = add({"$class": mapping, "NS.keys": [add("_PB_previewSKNodeCustomClassName")], "NS.objects": [add("Tests.Badge")]})
badge = add({"$class": ship, "_name": add("badge"), "_position": add("{1, 2}"), "_children": empty, "_size": add("{5, 6}"), "_info": info})
node = add({"$class": ship, "_name": add("ship"), "_position": add("{10, 20}"), "_zPosition": 3.0, "_children": add({"$class": array, "NS.objects": [badge]}), "_size": add("{30, 40}"), "_anchorPoint": add("{0.5, 0.5}")})
bounds = add({"$class": value, "NS.rectval": add("{{0, 0}, {320, 480}}"), "NS.special": 3})
root = add({"$class": scene, "Scene_bounds": bounds, "_anchorPoint": add("{0.5, 0.5}"), "_scaleMode": 1, "_children": add({"$class": array, "NS.objects": [node]}),
            "_backgroundColorR": 1.0, "_backgroundColorG": 0.0, "_backgroundColorB": 0.0, "_backgroundColorA": 1.0})
with open(sys.argv[1], "wb") as f:
    plistlib.dump({"$archiver": "NSKeyedArchiver", "$version": 100000, "$top": {"root": root}, "$objects": objects}, f, fmt=plistlib.FMT_BINARY)
