import SceneKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

/// Two nodes, hip and knee, that one animation of a file moves over two seconds, and a second animation without a name
let walking = """
<?xml version="1.0"?>
<COLLADA xmlns="http://www.collada.org/2005/11/COLLADASchema" version="1.4.1">
  <library_animations>
    <animation id="walkID" name="walk">
      \(track("hip", "translate", "0 0 0 10 0 0", 3))
      \(track("knee.L", "translate", "0 2 0 0 4 0", 3))
      <channel source="#hip-sampler" target="hip/move"/><channel source="#knee.L-sampler" target="knee.L/move"/>
    </animation>
    <animation>
      \(track("foot", "translate", "0 0 0 0 0 6", 3))
      <channel source="#foot-sampler" target="foot/move"/>
    </animation>
  </library_animations>
  <library_visual_scenes><visual_scene id="scene">
    <node id="hip" name="hip"><translate sid="move">0 0 0</translate><node id="knee.L" name="knee.L"><translate sid="move">0 2 0</translate><node id="foot" name="foot"><translate sid="move">0 0 0</translate></node></node></node>
  </visual_scene></library_visual_scenes>
  <scene><instance_visual_scene url="#scene"/></scene>
</COLLADA>
"""
func track(_ id: String, _ kind: String, _ values: String, _ stride: Int) -> String {
  """
  <source id="\(id)-in"><float_array id="\(id)-in-a" count="2">0 2</float_array><technique_common><accessor source="#\(id)-in-a" count="2" stride="1"><param name="TIME" type="float"/></accessor></technique_common></source>
  <source id="\(id)-out"><float_array id="\(id)-out-a" count="\(2 * stride)">\(values)</float_array><technique_common><accessor source="#\(id)-out-a" count="2" stride="\(stride)"><param name="X" type="float"/></accessor></technique_common></source>
  <sampler id="\(id)-sampler"><input semantic="INPUT" source="#\(id)-in"/><input semantic="OUTPUT" source="#\(id)-out"/></sampler>
  """
}
final class Watcher: NSObject, CAAnimationDelegate {
  var said: [String] = []
  func animationDidStart(_ anim: CAAnimation) { said.append("start") }
  func animationDidStop(_ anim: CAAnimation, finished flag: Bool) { said.append(flag ? "stop" : "cut") }
}

@main struct SceneKitCharacterTests {
  @MainActor static func main() {
    func near(_ a: Float, _ b: Float, _ what: String, _ by: Float = 0.06) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    let folder = NSTemporaryDirectory() + "character"; try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    let file = URL(fileURLWithPath: folder + "/walking.dae"); try! walking.write(to: file, atomically: true, encoding: .utf8)
    let view = SCNView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)), scene = SCNScene(), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); view.scene = scene; window.addSubview(view); window.makeKeyAndVisible(); view.isPlaying = true; clock(0.1)
    /// The character standing still, in a node of its own
    func person() -> (SCNNode, SCNNode, SCNNode, SCNNode) {
      let node = SCNNode(), still = try! SCNScene(url: file, options: [.animationImportPolicy: SCNSceneSource.AnimationImportPolicy.doNotPlay]); for c in still.rootNode.childNodes { node.addChildNode(c) }; scene.rootNode.addChildNode(node)
      return (node, node.childNode(withName: "hip", recursively: true)!, node.childNode(withName: "knee.L", recursively: true)!, node.childNode(withName: "foot", recursively: true)!)
    }
    func loaded(_ id: String) -> CAAnimation? { SCNSceneSource(url: file, options: nil)?.entryWithIdentifier(id, withClass: CAAnimation.self) }

    // What the file holds
    let source = SCNSceneSource(url: file, options: nil)!; same(source.identifiersOfEntries(withClass: CAAnimation.self).filter { ["walkID", "walk", "walking-2"].contains($0) }.count, 3, "its animations by id, by name and by the file's name")
    let walk = loaded("walkID")!; near(Float(walk.duration), 2, "its length"); same(Set(((walk as? CAAnimationGroup)?.animations ?? []).compactMap { ($0 as? CAPropertyAnimation)?.keyPath?.hasPrefix("/knee.L.") }), [true, false], "its paths name the nodes")

    // Added to the node that holds the character, as games do
    let (node, hip, knee, foot) = person(), watcher = Watcher(); var steps: [String] = []
    walk.repeatCount = 1; walk.delegate = watcher; walk.animationEvents = [SCNAnimationEvent(keyTime: 0.5) { a, on, back in steps.append("half \((on as? SCNNode) === node) \(back)") }, SCNAnimationEvent(keyTime: 1) { _, _, _ in steps.append("end") }]
    node.addAnimation(walk, forKey: "walk"); same(node.animationKeys, ["walk"], "its key"); check(hip.animationKeys.isEmpty, "the bones have no keys of their own")
    clock(0.5); near(hip.presentation.position.x, 2.5, "the hip after a quarter", 0.2); same(steps, [], "no event yet"); clock(0.6); near(hip.presentation.position.x, 5.5, "after a half", 0.2); near(knee.presentation.position.y, 3.1, "the knee", 0.1)
    near(hip.position.x, 0, "the node itself stays"); near(foot.presentation.position.z, 0, "what it doesn't name"); same(steps, ["half true false"], "the event in the middle"); same(watcher.said, ["start"], "started")
    clock(1); same(steps, ["half true false", "end"], "the one at the end"); same(watcher.said, ["start", "stop"], "ended"); check(node.animationKeys.isEmpty, "gone"); near(hip.presentation.position.x, 0, "and back")

    // Fading in, out and into each other
    let slow = loaded("walk")!; (slow.repeatCount, slow.speed, slow.timeOffset) = (.infinity, 0, 1); slow.fadeInDuration = 1; node.addAnimation(slow, forKey: "walk")
    clock(0.5); near(hip.presentation.position.x, 2.5, "half there", 0.2); clock(0.6); near(hip.presentation.position.x, 5, "all there")
    let run = loaded("walk")!; (run.repeatCount, run.speed, run.timeOffset) = (.infinity, 0, 2 * 0.9); run.fadeInDuration = 1; node.addAnimation(run, forKey: "run")
    clock(0.5); near(hip.presentation.position.x, 7, "between the two", 0.25); clock(0.6); near(hip.presentation.position.x, 9, "the second one")
    node.removeAnimation(forKey: "run", blendOutDuration: 1); same(node.animationKeys, ["walk"], "taken out"); clock(0.5); near(hip.presentation.position.x, 7, "on the way back", 0.25); clock(0.6); near(hip.presentation.position.x, 5, "the first one again")
    let other = loaded("walk")!; (other.repeatCount, other.speed, other.timeOffset) = (.infinity, 0, 0); other.fadeInDuration = 1; node.addAnimation(other, forKey: "walk"); clock(0.5); near(hip.presentation.position.x, 2.5, "another one with the same key", 0.25); clock(0.6)
    near(hip.presentation.position.x, 0, "has taken its place"); node.removeAllAnimations(); check(node.animationKeys.isEmpty, "none left"); near(hip.presentation.position.x, 0, "still")

    // A player of SceneKit's own kind of animation
    let kind = SCNAnimation(contentsOf: file), player = SCNAnimationPlayer(animation: kind); var heard: [String] = []; near(Float(kind.duration), 2, "read from the file")
    let ready = SCNAnimation(caAnimation: loaded("walk")!); ready.repeatCount = 1; ready.animationDidStart = { a, on in heard.append("start \(on === node)") }; ready.animationDidStop = { _, _, done in heard.append("stop \(done)") }; ready.isAppliedOnCompletion = true
    _ = player; let second = SCNAnimationPlayer(animation: ready); second.paused = true; node.addAnimationPlayer(second, forKey: "walk"); clock(0.5); near(hip.presentation.position.x, 0, "waits"); second.play(); clock(1); near(hip.presentation.position.x, 5, "plays", 0.2)
    second.blendFactor = 0.5; near(hip.presentation.position.x, 2.5, "half as strong", 0.15); second.blendFactor = 1; second.paused = true; clock(1); near(hip.presentation.position.x, 5, "paused", 0.2); second.paused = false; clock(1.2); same(heard, ["start true", "stop true"], "its blocks")
    near(hip.position.x, 10, "the nodes stay as it left them")

    // Transforms as a whole, and one that stays at its end
    let box = SCNNode(); box.name = "box"; scene.rootNode.addChildNode(box); let turn = CAKeyframeAnimation(keyPath: "transform"); turn.values = [NSValue(scnMatrix4: SCNMatrix4Identity), NSValue(scnMatrix4: SCNMatrix4MakeTranslation(4, 0, 0))]; (turn.duration, turn.fillMode, turn.isRemovedOnCompletion) = (1, .forwards, false)
    box.addAnimation(turn, forKey: nil); clock(0.5); near(box.presentation.position.x, 2, "a transform's place", 0.15); clock(0.6); near(box.presentation.position.x, 4, "stays at its end"); box.removeAllAnimations(); near(box.presentation.position.x, 0, "until it is taken out")
    finish("SceneKit characters")
  }
}
