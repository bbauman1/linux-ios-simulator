"""Writes a small .scnp file as Xcode's particle editor makes it. usage: make-particles.py <file>"""
import plistlib, struct, sys
from plistlib import UID
objects = ["$null", None]
def add(o): objects.append(o); return UID(len(objects) - 1)
def kind(*names): return add({"$classname": names[0], "$classes": list(names)})
table, data = kind("NSMutableDictionary", "NSDictionary"), kind("NSMutableData", "NSData")
def of(**all): return add({"$class": table, "NS.keys": [add(k.replace("_", "-")) for k in all], "NS.objects": [v if isinstance(v, UID) else add(v) for v in all.values()]})
def block(raw): return add({"$class": data, "NS.data": raw})
def curve(times, values, wide):
    numbers = of(accessor=of(valuesCount=len(times), stride=4 * wide, offset=0, componentsPerValue=1))
    keys = of(keytimes_data=block(struct.pack(">%dd" % len(times), *times)), values=numbers, values_data=block(struct.pack(">%df" % len(values), *values)))
    return {"$class": control, "animation": of(**{"class": "keyframe", "animation": of(duration=1.0, keyframeController=keys)}), "inputMode": 0, "inputScale": 1.0, "inputBias": 0.0}
control = kind("SCNParticlePropertyController", "NSObject")
objects[1] = {"$class": kind("SCNParticleSystem", "NSObject"), "birthRate": 1.0, "emissionDuration": 0.0, "loops": False, "particleLifeSpan": 1.0, "particleSize": 2.0, "particleVelocity": 0.0, "blendMode": 4,
    "birthLocation": 1, "birthDirection": 1, "affectedByGravity": False, "acceleration": struct.pack("<3f", 0, 0, 0), "emittingDirection": struct.pack("<3f", 0, 0, 1), "particleColorVariation": struct.pack("<4f", 0, 0, 0, 0),
    "particleColor": add({"$class": kind("NSColor", "NSObject"), "NSColorSpace": 1, "NSRGB": b"1 1 0\0"}), "imageSequenceRowCount": 1, "imageSequenceColumnCount": 1,
    "emitterShape": add({"$class": kind("SCNSphere", "SCNGeometry"), "sphereradius": 0.01, "spheresegmentCount": 8}),
    "propertyControllers": of(Size=add(curve([0, 0.5, 1], [1, 2, 0], 1)), Color=add(curve([0, 0.4, 1], [1, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1], 4)))}
with open(sys.argv[1], "wb") as f:
    plistlib.dump({"$archiver": "NSKeyedArchiver", "$version": 100000, "$top": {"root": UID(1)}, "$objects": objects}, f, fmt=plistlib.FMT_BINARY)
