"""Writes a small .scn file, a keyed archive as Xcode's scene editor makes it. usage: make-3d-scene.py <file>"""
import plistlib, struct, sys
from plistlib import UID
def archive():
    objects = ["$null"]
    def add(o): objects.append(o); return UID(len(objects) - 1)
    def kind(*names): return add({"$classname": names[0], "$classes": list(names)})
    def done(root): return plistlib.dumps({"$archiver": "NSKeyedArchiver", "$version": 100000, "$top": {"root": root}, "$objects": objects}, fmt=plistlib.FMT_BINARY)
    return add, kind, done
def floats(*v): return struct.pack("<%df" % len(v), *v)

add, kind, done = archive()
color, array, data, material, prop, node = kind("NSColor", "NSObject"), kind("NSMutableArray"), kind("NSMutableData"), kind("SCNMaterial"), kind("SCNMaterialProperty"), kind("SCNNode")
def many(*all): return add({"$class": array, "NS.objects": list(all)})
def paint(text): return add({"$class": prop, "color": add({"$class": color, "NSColorSpace": 1, "NSRGB": text.encode() + b"\0"}), "intensity": 1.0})
def look(name, text): return add({"$class": material, "name": add(name), "diffuse": paint(text), "lightingModelName": add("SCNLightingModelConstant"), "transparency": 1.0, "doubleSided": True})
box = add({"$class": kind("SCNBox", "SCNGeometry"), "name": add("box"), "boxwidth": 2.0, "boxheight": 2.0, "boxlength": 2.0, "boxchamferRadius": 0.0, "materials": many(look("red", "1 0 0"))})
points = add({"$class": data, "NS.bytes": floats(-1, -1, 0, 1, -1, 0, 0, 1, 0)})
source = add({"$class": kind("SCNGeometrySource"), "data": points, "semantic": add("kGeometrySourceSemanticVertex"), "vectorCount": 3, "componentsPerVector": 3, "bytesPerComponent": 4, "floatComponents": True, "dataOffset": 0, "dataStride": 12})
element = add({"$class": kind("SCNGeometryElement"), "elementData": add({"$class": data, "NS.data": struct.pack("<3H", 0, 1, 2)}), "bytesPerIndex": 2, "primitiveCount": 1, "primitiveType": 0})
free = add({"$class": kind("SCNGeometry"), "kGeometrySourceSemanticVertex": many(source), "elements": many(element), "materials": many(look("blue", "0 0 1"))})
# A light's color is an archive inside the archive.
inner, inner_kind, inner_done = archive()
yellow = inner_done(inner({"$class": inner_kind("NSColor", "NSObject"), "NSColorSpace": 1, "NSRGB": b"1 1 0\0"}))
light = add({"$class": kind("SCNLight"), "type": add("spot"), "color": add({"$class": data, "NS.data": yellow}), "intensity": 500.0, "castsShadow": True, "spotInnerAngle": 10.0, "spotOuterAngle": 60.0})
camera = add({"$class": kind("SCNCamera"), "xFov": 0.0, "yFov": 40.0, "zNear": 0.5, "zFar": 50.0})
spin = add({"$class": kind("SCNActionRepeat"), "_forever": True, "_repeatedAction": add({"$class": kind("SCNActionRotate"), "_rotX": 0.0, "_rotY": 1.0, "_rotZ": 0.0, "_isRelative": True, "_duration": 1.0})})
actions = add({"$class": kind("NSMutableDictionary"), "NS.keys": [add("spin")], "NS.objects": [spin]})
def place(name, at, *children, **more): return add({"$class": node, "name": add(name), "position": floats(*at), "scale": floats(1, 1, 1), "rotation": floats(0, 0, 1, 0), "opacity": 1.0, "hidden": False, "childNodes": many(*children), **more})
# An animation that moves a node below the one that has it: one matrix for each time, in seconds, with the high byte first
def words(v):
    if isinstance(v, dict): return add({"$class": words_kind, "NS.keys": [add(k) for k in v], "NS.objects": [words(x) for x in v.values()]})
    if isinstance(v, list): return many(*[words(x) for x in v])
    return add(v)  # bytes stand there as they are
words_kind = kind("NSMutableDictionary")
def moved(x): return (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, 0, 0, 1)
timing = {"speed": 1.0, "autoreverses": False, "removeOnCompletion": True, "duration": 2.0, "beginTime": 0.0, "timeOffset": 0.0, "fadeInDuration": 0.0, "fadeOutDuration": 0.0, "sceneTimeBased": False}
steps = {"keytimes-data": struct.pack(">3d", 0, 1, 2), "values-data": struct.pack(">48f", *moved(0), *moved(8), *moved(10)), "values": {"accessor": {"componentsType": 11, "componentsPerValue": 1, "stride": 64, "offset": 0, "valuesCount": 3}}}
walk = {"class": "group", "animation": {**timing, "repeatCount": float("inf"), "fillModeMask": 3, "channels": [{"animation": {**timing, "type": "keyframedAnimation", "repeatCount": 0.0, "keyframeController": steps}, "targetPath": ["/Armature_heel", "transform"]}]}}
player = add({"$class": kind("SCNAnimationPlayer"), "speed": 1.0, "weight": 1.0, "paused": False})
# A skin with five bones for each point, of which only the last counts. The bone comes later in the file, and the node's own place doesn't matter.
heel = place("heel", (0, 0, 0), entityID=add("Armature_heel"))
def each(meaning, kinds, size, *v): return add({"$class": kind("SCNGeometrySource"), "data": struct.pack("<15" + kinds, *v * 3), "semantic": add("kGeometrySourceSemantic" + meaning), "vectorCount": 3, "componentsPerVector": 5, "bytesPerComponent": size, "floatComponents": kinds == "f", "dataOffset": 0, "dataStride": 5 * size})
skinner = add({"$class": kind("SCNSkinner"), "bones": many(heel), "skeleton": heel, "baseGeometry": free, "boneWeights": each("BoneWeights", "f", 4, 0, 0, 0, 0, 1), "boneIndices": each("BoneIndices", "H", 2, 9, 9, 9, 9, 0), "baseGeometryBindTransform": floats(*moved(0)), "baseGeometryBindTransform-0": floats(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 50, 0, 1)})
suit = place("suit", (30, 0, 0), geometry=free, skinner=skinner)
child = place("triangle", (0, 3, 0), geometry=free)
root = place("root", (0, 0, 0), place("box", (1, 0, 0), child, geometry=box, actions=actions, **{"action-keys": many(add("spin"))}), place("lamp", (0, 9, 0), light=light), place("walker", (0, -50, 0), suit, heel, animations=words({"walk": walk}), **{"animation-keys": many(add("walk")), "animation-players": many(player)}), place("eye", (0, 0, 10), camera=camera))
with open(sys.argv[1], "wb") as f:
    f.write(done(add({"$class": kind("SCNScene"), "rootNode": root, "background": paint("0 1 0"), "fogStartDistance": 0.0, "fogEndDistance": 0.0})))
