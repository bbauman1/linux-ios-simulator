import SceneKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

/// A model as Blender and others write it: a square with a picture, shape changes, two bones, a lamp, a camera and moves
private let model = """
<?xml version="1.0" encoding="utf-8"?>
<COLLADA xmlns="http://www.collada.org/2005/11/COLLADASchema" version="1.4.1">
  <asset><unit name="centimeter" meter="0.01"/><up_axis>Z_UP</up_axis></asset>
  <library_images><image id="pic"><init_from>textures/red%20one.png</init_from></image></library_images>
  <library_effects><effect id="fx"><profile_COMMON>
    <newparam sid="surf"><surface type="2D"><init_from>pic</init_from></surface></newparam>
    <newparam sid="samp"><sampler2D><source>surf</source><wrap_s>MIRROR</wrap_s></sampler2D></newparam>
    <technique sid="common"><phong><diffuse><texture texture="samp" texcoord="UV"/></diffuse><specular><color>0.5 0.5 0.5 1</color></specular>
      <shininess><float>64</float></shininess><transparent opaque="A_ONE"><color>1 1 1 1</color></transparent><transparency><float>0.5</float></transparency></phong></technique>
  </profile_COMMON></effect></library_effects>
  <library_materials><material id="mat" name="Paint"><instance_effect url="#fx"/></material></library_materials>
  <library_geometries>
    <geometry id="square" name="Square"><mesh>
      <source id="sp"><float_array id="spa" count="12">-1 0 0  1 0 0  1 4 0  -1 4 0</float_array><technique_common><accessor source="#spa" count="4" stride="3"/></technique_common></source>
      <source id="sn"><float_array id="sna" count="3">0 0 1</float_array><technique_common><accessor source="#sna" count="1" stride="3"/></technique_common></source>
      <source id="st"><float_array id="sta" count="8">0 0 1 0 1 1 0 1</float_array><technique_common><accessor source="#sta" count="4" stride="2"/></technique_common></source>
      <vertices id="sv"><input semantic="POSITION" source="#sp"/></vertices>
      <polylist count="1" material="slot"><input semantic="VERTEX" source="#sv" offset="0"/><input semantic="NORMAL" source="#sn" offset="1"/><input semantic="TEXCOORD" source="#st" offset="2"/>
        <vcount>4</vcount><p>0 0 0 1 0 1 2 0 2 3 0 3</p></polylist>
    </mesh></geometry>
    <geometry id="far"><mesh>
      <source id="fp"><float_array id="fpa" count="12">9 0 0  11 0 0  11 4 0  9 4 0</float_array><technique_common><accessor source="#fpa" count="4" stride="3"/></technique_common></source>
      <vertices id="fv"><input semantic="POSITION" source="#fp"/></vertices>
      <triangles count="2"><input semantic="VERTEX" source="#fv" offset="0"/><p>0 1 2 0 2 3</p></triangles>
    </mesh></geometry>
  </library_geometries>
  <library_controllers>
    <controller id="change"><morph source="#square" method="NORMALIZED">
      <source id="mt"><IDREF_array id="mta" count="1">far</IDREF_array><technique_common><accessor source="#mta" count="1"/></technique_common></source>
      <source id="mw"><float_array id="mwa" count="1">0</float_array><technique_common><accessor source="#mwa" count="1"/></technique_common></source>
      <targets><input semantic="MORPH_TARGET" source="#mt"/><input semantic="MORPH_WEIGHT" source="#mw"/></targets>
    </morph></controller>
    <controller id="bend"><skin source="#square"><bind_shape_matrix>1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1</bind_shape_matrix>
      <source id="jn"><Name_array id="jna" count="2">hip knee</Name_array><technique_common><accessor source="#jna" count="2"/></technique_common></source>
      <source id="jb"><float_array id="jba" count="32">1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1  1 0 0 0 0 1 0 -2 0 0 1 0 0 0 0 1</float_array><technique_common><accessor source="#jba" count="2" stride="16"/></technique_common></source>
      <source id="jw"><float_array id="jwa" count="1">1</float_array><technique_common><accessor source="#jwa" count="1"/></technique_common></source>
      <joints><input semantic="JOINT" source="#jn"/><input semantic="INV_BIND_MATRIX" source="#jb"/></joints>
      <vertex_weights count="4"><input semantic="JOINT" source="#jn" offset="0"/><input semantic="WEIGHT" source="#jw" offset="1"/><vcount>1 1 1 1</vcount><v>0 0 0 0 1 0 1 0</v></vertex_weights>
    </skin></controller>
  </library_controllers>
  <library_lights><light id="lamp" name="Lamp"><technique_common><spot><color>500 250 0</color><falloff_angle>30</falloff_angle></spot></technique_common></light></library_lights>
  <library_cameras><camera id="cam"><optics><technique_common><perspective><xfov>90</xfov><aspect_ratio>1</aspect_ratio><znear>0.5</znear><zfar>50</zfar></perspective></technique_common></optics></camera></library_cameras>
  <library_animations>
    <animation id="slide"><source id="ai"><float_array id="aia" count="2">0 2</float_array><technique_common><accessor source="#aia" count="2"/></technique_common></source>
      <source id="ao"><float_array id="aoa" count="2">0 10</float_array><technique_common><accessor source="#aoa" count="2"/></technique_common></source>
      <source id="aw"><Name_array id="awa" count="2">LINEAR LINEAR</Name_array><technique_common><accessor source="#awa" count="2"/></technique_common></source>
      <sampler id="as"><input semantic="INPUT" source="#ai"/><input semantic="OUTPUT" source="#ao"/><input semantic="INTERPOLATION" source="#aw"/></sampler>
      <channel source="#as" target="mover/place.X"/></animation>
  </library_animations>
  <library_visual_scenes><visual_scene id="scene">
    <node id="mover" name="Mover"><translate sid="place">0 3 0</translate><rotate sid="turn">0 0 1 90</rotate><scale>2 2 2</scale></node>
    <node id="plain" name="Plain"><matrix>1 0 0 20 0 1 0 0 0 0 1 0 0 0 0 1</matrix><instance_geometry url="#square"><bind_material><technique_common><instance_material symbol="slot" target="#mat"/></technique_common></bind_material></instance_geometry></node>
    <node id="soft" name="Soft"><instance_controller url="#change"/></node>
    <node id="hipnode" name="Hip" sid="hip" type="JOINT"><node id="kneenode" name="Knee" sid="knee" type="JOINT"><translate>0 2 0</translate></node></node>
    <node id="body" name="Body"><instance_controller url="#bend"><skeleton>#hipnode</skeleton></instance_controller></node>
    <node id="lampnode"><instance_light url="#lamp"/></node><node id="camnode"><instance_camera url="#cam"/></node>
  </visual_scene></library_visual_scenes>
  <scene><instance_visual_scene url="#scene"/></scene>
</COLLADA>
"""

@main struct ColladaTests {
  @MainActor static func main() throws {
    func near(_ a: SCNVector3, _ b: SCNVector3, _ what: String, _ by: Float = 0.02) { check(abs(a.x - b.x) <= by && abs(a.y - b.y) <= by && abs(a.z - b.z) <= by, "\(what): \(a), not \(b)") }
    func hit(_ node: SCNNode, _ x: Float, _ y: Float) -> Bool { !node.hitTestWithSegment(from: SCNVector3(x, y, 5), to: SCNVector3(x, y, -5)).isEmpty }
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("collada-\(UUID().uuidString)"), url = folder.appendingPathComponent("Model.dae")
    try FileManager.default.createDirectory(at: folder.appendingPathComponent("textures"), withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    try Data(model.utf8).write(to: url)
    let red = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).pngData { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }
    try red.write(to: folder.appendingPathComponent("textures/red one.png"))
    clock(0.01)

    let scene = try SCNScene(url: url), top = scene.rootNode
    same(top.childNodes.map(\.name), ["Mover", "Plain", "Soft", "Hip", "Body", "lampnode", "camnode"], "the nodes and their names")
    let mover = top.childNode(withName: "Mover", recursively: true)!, plain = top.childNode(withName: "Plain", recursively: true)!
    near(mover.convertPosition(SCNVector3(1, 0, 0), to: nil), SCNVector3(0, 5, 0), "steps in their order"); near(plain.position, SCNVector3(20, 0, 0), "a matrix")

    // Mesh and material
    let g = plain.geometry!; same(g.name, "Square", "name"); same(g.sources(for: .vertex).first?.vectorCount, 4, "corners"); same(g.elementCount, 1, "elements"); same(g.sources(for: .texcoord).count, 1, "texture places")
    check(hit(plain, 0.5, 3.5) && !hit(plain, 1.5, 1), "four corners make two triangles")
    let m = g.firstMaterial!; same(m.name, "Paint"); same(m.lightingModel, .phong); same(m.shininess, 0.5); same(m.transparency, 0.5); same(m.diffuse.wrapS, .mirror); same(m.diffuse.wrapT, .repeat)
    same((m.diffuse.contents as? URL)?.lastPathComponent, "red one.png", "a picture with a space in its name")

    // Shape changes
    let soft = top.childNode(withName: "Soft", recursively: true)!; same(soft.morpher?.targets.count, 1); check(hit(soft, 0, 1), "before"); soft.morpher?.setWeight(1, forTargetAt: 0); check(hit(soft, 10, 1) && !hit(soft, 0, 1), "takes the other shape")

    // Bones
    let body = top.childNode(withName: "Body", recursively: true)!, knee = top.childNode(withName: "Knee", recursively: true)!
    same(body.skinner?.bones.map(\.name), ["Hip", "Knee"]); same(body.skinner?.skeleton?.name, "Hip"); check(hit(body, 0, 3.5), "at rest as drawn")
    knee.position.y = 6; check(hit(body, 0, 7.5), "the knee takes its points along"); check(hit(body, 0, 0.5), "the hip keeps its own")

    // Lights and cameras
    let light = top.childNode(withName: "lampnode", recursively: true)?.light, camera = top.childNode(withName: "camnode", recursively: true)?.camera
    same(light?.type, .spot); same(light?.spotOuterAngle, 30); same(light?.name, "Lamp"); var r: CGFloat = 0, gr: CGFloat = 0, b: CGFloat = 0; (light?.color as? UIColor)?.getRed(&r, green: &gr, blue: &b, alpha: nil)
    check(abs(r - 1) < 0.01 && abs(gr - 0.5) < 0.01 && b < 0.01, "a lamp's watts become a color")
    check(abs((camera?.fieldOfView ?? 0) - 90) < 0.01, "field of view"); same(camera?.zNear, 0.5); same(camera?.zFar, 50)

    // Moves
    same(mover.animationKeys, ["slide"]); clock(1); near(mover.presentation.position, SCNVector3(5, 3, 0), "half way", 0.3)
    near(mover.presentation.scale, SCNVector3(2, 2, 2), "the other steps stay"); clock(1.5); near(mover.presentation.position, SCNVector3(2.5, 3, 0), "again from the start", 0.4)

    // Options
    let still = try SCNScene(url: url, options: [.animationImportPolicy: SCNSceneSource.AnimationImportPolicy.doNotPlay, .convertToYUp: true, .convertUnitsToMeters: NSNumber(value: 1)])
    let quiet = still.rootNode.childNode(withName: "Mover", recursively: true)!; same(quiet.animationKeys, [], "no moves"); near(quiet.worldPosition, SCNVector3(0, 0, -0.03), "y is up, in meters", 0.001)

    // By name
    let source = SCNSceneSource(url: url)!
    same(source.entryWithIdentifier("mover", withClass: SCNNode.self)?.name, "Mover"); same(source.entryWithIdentifier("square", withClass: SCNGeometry.self)?.name, "Square"); check(source.entryWithIdentifier("slide", withClass: CAAnimation.self) != nil, "the animation")
    check(source.identifiersOfEntries(withClass: SCNNode.self).contains("hipnode"), "identifiers")
    let held = SCNSceneSource(data: Data(model.utf8))!; same(try held.scene().rootNode.childNodes.count, 7, "from data")

    // Damaged files
    for (cut, text) in [String(model.prefix(3000)), model.replacingOccurrences(of: "0 0 0 1 0 1 2 0 2 3 0 3", with: "0 0 0 1 0 1 2 0 2 99 -5 3"), model.replacingOccurrences(of: "<vcount>4</vcount>", with: "<vcount>4 9999999999 -3</vcount>"), model.replacingOccurrences(of: "stride=\"3\"", with: "stride=\"-7\"")].enumerated() {
      let bad = folder.appendingPathComponent("Bad\(cut).dae"); try Data(text.utf8).write(to: bad); let read = try? SCNScene(url: bad); check(cut > 0 || read == nil, "half a file is an error")
    }
    finish("Collada")
  }
}
