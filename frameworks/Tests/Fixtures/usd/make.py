"""Writes the USD files that ModelIOTests reads, with the library that defines the format:

    pip install usd-core && python3 make.py

world.usdz holds packed layers, a picture, references, variants, classes and movement. facts.json says what the
library makes of it: every number of every prim at some times, and where each thing stands.
"""
import json, os, struct, zlib
from pxr import Gf, Sdf, Usd, UsdGeom, UsdShade, UsdUtils, Vt

os.chdir(os.path.dirname(os.path.abspath(__file__)))

def png(path, size, color):
    rows = b"".join(b"\0" + b"".join(bytes(color(x, y)) for x in range(size)) for y in range(size))
    def chunk(kind, data): return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))

png("check.png", 8, lambda x, y: (255, 40, 0) if (x // 2 + y // 2) % 2 else (20, 20, 200))

# What the world refers to
part = Usd.Stage.CreateNew("part.usdc")
top = UsdGeom.Xform.Define(part, "/Part"); part.SetDefaultPrim(top.GetPrim()); top.AddTranslateOp().Set((1, 2, 3))
ball = UsdGeom.Sphere.Define(part, "/Part/Ball"); ball.GetRadiusAttr().Set(2.5)
sets = top.GetPrim().GetVariantSets().AddVariantSet("size")
for name, r in [("small", 0.5), ("large", 7.0)]:
    sets.AddVariant(name); sets.SetVariantSelection(name)
    with sets.GetVariantEditContext(): ball.GetPrim().CreateAttribute("user:reach", Sdf.ValueTypeNames.Float).Set(r)
sets.SetVariantSelection("small"); part.GetRootLayer().Save()

s = Usd.Stage.CreateNew("world.usdc")
UsdGeom.SetStageMetersPerUnit(s, 0.5); UsdGeom.SetStageUpAxis(s, "Z"); s.SetStartTimeCode(0); s.SetEndTimeCode(20); s.SetTimeCodesPerSecond(10)
world = UsdGeom.Xform.Define(s, "/World"); s.SetDefaultPrim(world.GetPrim()); world.AddScaleOp().Set((2, 2, 2))

kind = s.CreateClassPrim("/_usual"); kind.CreateAttribute("user:wheels", Sdf.ValueTypeNames.Int).Set(4); kind.CreateAttribute("user:words", Sdf.ValueTypeNames.TokenArray).Set(["a", "b"])
one = s.DefinePrim("/World/One", "Xform"); one.GetReferences().AddReference("./part.usdc"); one.GetInherits().AddInherit("/_usual")
two = s.DefinePrim("/World/Two", "Xform"); two.GetReferences().AddReference("./part.usdc"); two.GetVariantSets().SetSelection("size", "large"); two.GetInherits().AddInherit("/_usual"); two.GetAttribute("user:wheels").Set(2)
UsdGeom.Xformable(two).ClearXformOpOrder(); UsdGeom.Xformable(two).AddRotateXYZOp().Set((10, 20, 30))
s.OverridePrim("/World/Two/Ball").GetAttribute("radius").Set(1.25)

mover = UsdGeom.Xform.Define(s, "/World/Mover"); t = mover.AddTranslateOp(); r = mover.AddRotateXYZOp(); back = mover.AddTranslateOp(opSuffix="pivot"); back.Set((1, 0, 0))
for at, p, q in [(0, (0, 0, 0), (0, 0, 0)), (10, (10, 0, 0), (0, 90, 0)), (20, (10, 5, 0), (45, 90, 180))]: t.Set(p, at); r.Set(q, at)
mover.AddTranslateOp(opSuffix="pivot", isInverseOp=True)
turner = UsdGeom.Xform.Define(s, "/World/Mover/Turner"); o = turner.AddOrientOp(); o.Set(Gf.Quatf(1, 0, 0, 0), 0); o.Set(Gf.Quatf(0.5, 0.5, 0.5, 0.5), 20)
free = UsdGeom.Xform.Define(s, "/World/Mover/Free"); free.AddTransformOp().Set(Gf.Matrix4d().SetTranslate((7, 8, 9))); free.SetResetXformStack(True)

# A wavy sheet: long enough lists that the format packs them
n = 24; sheet = UsdGeom.Mesh.Define(s, "/World/Sheet")
import math
points = lambda k: Vt.Vec3fArray([Gf.Vec3f(x, y, k * math.sin(x * 0.7) * math.cos(y * 0.3)) for y in range(n + 1) for x in range(n + 1)])
sheet.GetPointsAttr().Set(points(1)); sheet.GetPointsAttr().Set(points(0), 0); sheet.GetPointsAttr().Set(points(2), 20)
sheet.GetFaceVertexCountsAttr().Set([4] * (n * n)); sheet.GetFaceVertexIndicesAttr().Set([y * (n + 1) + x + dx + dy * (n + 1) for y in range(n) for x in range(n) for dx, dy in [(0, 0), (1, 0), (1, 1), (0, 1)]])
sheet.GetSubdivisionSchemeAttr().Set("none")
st = UsdGeom.PrimvarsAPI(sheet).CreatePrimvar("st", Sdf.ValueTypeNames.TexCoord2fArray, "faceVarying"); st.Set([(0, 0), (1, 0), (1, 1), (0, 1)]); st.SetIndices([0, 1, 2, 3] * (n * n))
p = sheet.GetPrim()
p.CreateAttribute("user:halves", Sdf.ValueTypeNames.Half3Array).Set([(0.5, -2, 100)] * 40)
p.CreateAttribute("user:whole", Sdf.ValueTypeNames.FloatArray).Set([float(i * 3 - 50) for i in range(200)])
p.CreateAttribute("user:few", Sdf.ValueTypeNames.FloatArray).Set([0.1 if i % 3 else 7.25 for i in range(200)])
p.CreateAttribute("user:doubles", Sdf.ValueTypeNames.DoubleArray).Set([i / 7 for i in range(50)])
p.CreateAttribute("user:long", Sdf.ValueTypeNames.Int64Array).Set([i * i for i in range(300)])
p.CreateAttribute("user:flags", Sdf.ValueTypeNames.BoolArray).Set([True, False, True])
p.CreateAttribute("user:turns", Sdf.ValueTypeNames.QuathArray).Set([Gf.Quath(1, 0, 0, 0), Gf.Quath(0.5, 0.5, 0.5, 0.5)])
p.CreateAttribute("user:matrix", Sdf.ValueTypeNames.Matrix4d).Set(Gf.Matrix4d(2))
p.CreateAttribute("user:gone", Sdf.ValueTypeNames.Float).Set(3); p.GetAttribute("user:gone").Block()
steps = p.CreateAttribute("user:steps", Sdf.ValueTypeNames.Int); steps.Set(1, 0); steps.Set(5, 10)
left = UsdGeom.Subset.CreateGeomSubset(sheet, "left", "face", [y * n + x for y in range(n) for x in range(n // 2)], "materialBind"); right = UsdGeom.Subset.CreateGeomSubset(sheet, "right", "face", [y * n + x for y in range(n) for x in range(n // 2, n)], "materialBind")

def material(name, **inputs):
    m = UsdShade.Material.Define(s, "/World/Looks/" + name); surface = UsdShade.Shader.Define(s, m.GetPath().AppendChild("Surface")); surface.CreateIdAttr("UsdPreviewSurface"); m.CreateSurfaceOutput().ConnectToSource(surface.ConnectableAPI(), "surface")
    for k, v in inputs.items():
        kind = Sdf.ValueTypeNames.Color3f if isinstance(v, tuple) else Sdf.ValueTypeNames.Float; surface.CreateInput(k, kind).Set(v)
    return m, surface
blue, _ = material("Blue", diffuseColor=(0.1, 0.2, 0.9), roughness=0.25, metallic=1.0, opacity=0.5)
checks, surface = material("Checks", roughness=0.75)
reader = UsdShade.Shader.Define(s, "/World/Looks/Checks/Places"); reader.CreateIdAttr("UsdPrimvarReader_float2"); reader.CreateInput("varname", Sdf.ValueTypeNames.String).Set("st")
move = UsdShade.Shader.Define(s, "/World/Looks/Checks/Move"); move.CreateIdAttr("UsdTransform2d"); move.CreateInput("in", Sdf.ValueTypeNames.Float2).ConnectToSource(reader.ConnectableAPI(), "result"); move.CreateInput("scale", Sdf.ValueTypeNames.Float2).Set((2, 3)); move.CreateInput("rotation", Sdf.ValueTypeNames.Float).Set(90)
picture = UsdShade.Shader.Define(s, "/World/Looks/Checks/Picture"); picture.CreateIdAttr("UsdUVTexture"); picture.CreateInput("file", Sdf.ValueTypeNames.Asset).Set("./check.png"); picture.CreateInput("wrapS", Sdf.ValueTypeNames.Token).Set("mirror"); picture.CreateInput("st", Sdf.ValueTypeNames.Float2).ConnectToSource(move.ConnectableAPI(), "result")
surface.CreateInput("diffuseColor", Sdf.ValueTypeNames.Color3f).ConnectToSource(picture.ConnectableAPI(), "rgb")
for prim, m in [(left.GetPrim(), blue), (right.GetPrim(), checks)]: UsdShade.MaterialBindingAPI.Apply(prim).Bind(m)
s.GetRootLayer().Save()

UsdUtils.CreateNewUsdzPackage("world.usdc", "world.usdz")
s.GetRootLayer().Export("world.usda")

# What the library makes of it
s = Usd.Stage.Open("world.usdz"); times = [0, 5, 12.5, 20]; facts = {}
def numbers(v):
    if v is None: return None
    if isinstance(v, (bool, int, float)): return [float(v)]
    if isinstance(v, (Gf.Quatf, Gf.Quath, Gf.Quatd)): return [*map(float, v.GetImaginary()), float(v.GetReal())]
    if isinstance(v, str) or not hasattr(v, "__iter__"): return None
    out = []
    for one in v:
        f = numbers(one)
        if f is None: return None
        out += f
    return out
for prim in s.Traverse():
    values = {}
    for a in prim.GetAuthoredAttributes():
        all = [numbers(a.Get())] + [numbers(a.Get(t)) for t in times]
        if all[1] is None: continue
        # Long lists as their length, their sum, and some of their entries
        values[a.GetName()] = [None if f is None else [round(x, 6) for x in (f if len(f) <= 16 else [len(f), sum(f), *f[::max(1, len(f) // 9)]])] for f in all]
    here = {"values": values, "children": [c.GetName() for c in prim.GetChildren()]}
    if prim.IsA(UsdGeom.Xformable): here["world"] = [[round(x, 6) for row in UsdGeom.Xformable(prim).ComputeLocalToWorldTransform(t) for x in row] for t in times]
    facts[str(prim.GetPath())] = here
json.dump(facts, open("facts.json", "w"), separators=(",", ":"))
for f in ["world.usdc"]: os.remove(f)
