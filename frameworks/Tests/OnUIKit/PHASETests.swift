import AVFoundation
import ModelIO
import PHASE
import UIKit

func near(_ a: Double, _ b: Double, _ room: Double, _ what: String) { check(abs(a - b) <= room, "\(what): \(a), not \(b)") }
func loud(_ samples: ArraySlice<Float>) -> Double { (samples.reduce(0) { $0 + Double($1 * $1) } / Double(max(1, samples.count))).squareRoot() }
final class Told: @unchecked Sendable { var log: [String] = []; let lock = NSLock(); func add(_ s: String) { lock.withLock { log.append(s) } } }

// The spatial sound engine: what is heard in each ear, rendered without a speaker
@main struct PHASETests {
  static let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
  static func tone(_ frequency: Double, _ seconds: Double, _ level: Double = 0.1) -> Data {
    let samples = (0..<Int(seconds * 48000)).map { Float(sin(Double($0) * 2 * .pi * frequency / 48000) * level * 2.0.squareRoot()) }; return samples.withUnsafeBytes { Data($0) }
  }
  /// An engine with a listener, a source in front of it, and a sound of 1,000 Hz and 0.1 that repeats
  struct Stage {
    let engine = PHASEEngine(updateMode: .automatic), listener: PHASEListener, source: PHASESource, mixer: PHASESpatialMixerDefinition, sampler: PHASESamplerNodeDefinition
    init(_ flags: PHASESpatialPipeline.Flags = .directPathTransmission, frequency: Double = 1000, seconds: Double = 1, shapes: [PHASEShape] = []) {
      listener = PHASEListener(engine: engine); source = PHASESource(engine: engine, shapes: shapes); mixer = PHASESpatialMixerDefinition(spatialPipeline: PHASESpatialPipeline(flags: flags)!)
      try! engine.rootObject.addChild(listener); try! engine.rootObject.addChild(source)
      try! engine.assetRegistry.registerSoundAsset(data: PHASETests.tone(frequency, seconds), identifier: "tone", format: PHASETests.format, normalizationMode: .none)
      sampler = PHASESamplerNodeDefinition(soundAssetIdentifier: "tone", mixerDefinition: mixer); sampler.playbackMode = .looping
      try! engine._startByHand()
    }
    func put(_ x: Float, _ y: Float, _ z: Float) { source.transform.columns.3 = simd_float4(x, y, z, 1) }
    func event(_ root: PHASESoundEventNodeDefinition? = nil) -> PHASESoundEvent {
      let name = UUID().uuidString, places = PHASEMixerParameters(); places.addSpatialMixerParameters(identifier: mixer.identifier, source: source, listener: listener)
      try! engine.assetRegistry.registerSoundEventAsset(rootNode: root ?? sampler, identifier: name); return try! PHASESoundEvent(engine: engine, assetIdentifier: name, mixerParameters: places)
    }
    /// How loud it is on the left and the right, after a moment to settle
    func hear(_ frames: Int = 9600) -> (left: Double, right: Double) { let h = engine._hear(frames); return (loud(h[0].suffix(4800)), loud(h[1].suffix(4800))) }
  }
  static func main() {
    values(); places(); models(); walls(); trees(); lives(); groups(); streams(); rooms(); mixers()
    finish("PHASE")
  }

  static func values() {
    same(PHASEObject.forward, simd_float3(0, 0, -1), "forward"); same(PHASEObject.up, simd_float3(0, 1, 0), "up")
    let curve = PHASEEnvelope(startPoint: .init(0, 1), segments: [.init(endPoint: .init(10, 0), curveType: .linear), .init(endPoint: .init(2, 0.5), curveType: .squared)])!
    same(curve.segments.map(\.endPoint.x), [2, 10], "segments in order"); same([curve.domain.first, curve.domain.second, curve.range.first, curve.range.second], [0, 10, 0, 1], "domain and range")
    near(curve.evaluate(x: 1), 0.875, 1e-9, "a squared piece"); near(curve.evaluate(x: 6), 0.25, 1e-9, "a linear piece"); same([curve.evaluate(x: -5), curve.evaluate(x: 99)], [1, 0], "outside of the curve")
    check(PHASEEnvelope(startPoint: .init(5, 0), segments: [.init(endPoint: .init(1, 1), curveType: .linear)]) == nil, "a curve that ends before it starts")
    same(PHASEEnvelope(startPoint: .init(3, 2), segments: [])!.segments.count, 1, "a curve without segments"); check(PHASESpatialPipeline(flags: []) == nil, "a pipeline of nothing")
    let engine = PHASEEngine(updateMode: .automatic), a = PHASEObject(engine: engine), b = PHASESource(engine: engine)
    try! engine.rootObject.addChild(a); try! a.addChild(b); a.transform.columns.3 = simd_float4(1, 2, 3, 1); b.transform.columns.3 = simd_float4(1, 0, 0, 1)
    same(b.worldTransform.columns.3, simd_float4(2, 2, 3, 1), "place in the world"); b.worldTransform.columns.3 = simd_float4(0, 0, 0, 1); same(b.transform.columns.3, simd_float4(-1, -2, -3, 1), "moved in the world")
    do { try engine.rootObject.addChild(b); check(false, "a second parent") } catch let error as PHASEError { same(error.code, .invalidObject, "a second parent") } catch { check(false, "\(error)") }
    b.gain = 7; same(b.gain, 1, "gain is at most 1"); let twin = b.copy() as! PHASESource; check(twin !== b && twin.parent == nil && twin.transform == b.transform, "a copy")
    a.removeChildren(); check(b.parent == nil && a.children.isEmpty, "children removed")
    do { try engine.assetRegistry.registerSoundAsset(url: URL(fileURLWithPath: "/nowhere.wav"), identifier: nil, assetType: .resident, channelLayout: nil, normalizationMode: .none); check(false, "no file") } catch let error as PHASEAssetError { same(error.code, .failedToLoad, "no file") } catch { check(false, "\(error)") }
    let data = tone(440, 0.1); _ = try! engine.assetRegistry.registerSoundAsset(data: data, identifier: "a", format: format, normalizationMode: .none)
    do { try engine.assetRegistry.registerSoundAsset(data: data, identifier: "a", format: format, normalizationMode: .none); check(false, "twice") } catch let error as PHASEAssetError { same(error.code, .alreadyExists, "twice") } catch { check(false, "\(error)") }
    do { _ = try PHASESoundEvent(engine: engine, assetIdentifier: "b"); check(false, "unknown") } catch let error as PHASESoundEventError { same(error.code, .notFound, "an unknown event") } catch { check(false, "\(error)") }
    same((engine.assetRegistry.asset(forIdentifier: "a") as? PHASESoundAsset)?.data, data, "its data")
    let random = PHASERandomNodeDefinition(); random.uniqueSelectionQueueLength = 1; same(random.identifier.isEmpty, false, "names by itself")
  }

  static func places() {
    let s = Stage(); s.put(0, 0, -1); let event = s.event(); same(event.isIndefinite, true, "it repeats"); same(event.renderingState, .stopped, "before"); event.start()
    same(s.engine.soundEvents.count, 1, "what plays"); same(event.renderingState, .started, "playing")
    var h = s.hear(); near(h.left, 0.1, 0.003, "a meter in front, left"); near(h.right, 0.1, 0.003, "right")
    s.put(0, 0, -2); h = s.hear(); near(h.left, 0.05, 0.002, "twice as far is half as loud"); s.engine.unitsPerMeter = 2; h = s.hear(); near(h.left, 0.1, 0.003, "units"); s.engine.unitsPerMeter = 1
    s.put(1, 0, 0); h = s.hear(); check(h.right > 0.13 && h.left < 0.002, "on the right: \(h)"); s.put(-0.7, 0, -0.7); h = s.hear(); check(h.left > h.right * 2, "half left: \(h)")
    // The listener turns to the left and has the sound in front.
    s.put(-1, 0, 0); s.listener.transform = simd_float4x4(simd_quatf(angle: .pi / 2, axis: simd_float3(0, 1, 0))); h = s.hear(); near(h.left, h.right, 0.002, "turned to it"); near(h.left, 0.1, 0.003, "as loud")
    s.listener.transform = matrix_identity_float4x4; s.source.gain = 0.5; s.listener.gain = 0.5; s.put(0, 0, -1); h = s.hear(); near(h.left, 0.025, 0.001, "gains of both")
    s.source.gain = 1; s.listener.gain = 1; s.engine.outputSpatializationMode = .alwaysUseBinaural; s.put(1, 0, 0)
    // Apart, but both ears hear it, and the far one later.
    h = s.hear(); check(h.right > h.left * 1.5 && h.left > 0.005, "with a head: \(h)")
    s.engine.stop(); same([event.renderingState, s.engine.renderingState], [.stopped, .stopped], "stopped"); check(s.engine.lastRenderTime == nil, "no time when stopped")
  }

  static func models() {
    let s = Stage(); s.put(0, 0, -4); let model = PHASEGeometricSpreadingDistanceModelParameters(); model.rolloffFactor = 0.5; s.mixer.distanceModelParameters = model; s.event().start()
    near(s.hear().left, 0.05, 0.002, "half the roll-off"); model.rolloffFactor = 0; near(s.hear().left, 0.1, 0.004, "no roll-off")
    model.fadeOutParameters = .init(cullDistance: 3); near(s.hear().left, 0, 1e-6, "too far away"); s.put(0, 0, -1); near(s.hear().left, 0.1, 0.003, "back again"); model.fadeOutParameters = nil
    s.mixer.distanceModelParameters = PHASEEnvelopeDistanceModelParameters(envelope: PHASEEnvelope(startPoint: .init(0, 1), segments: [.init(endPoint: .init(10, 0), curveType: .linear)])!)
    s.put(0, 0, -5); near(s.hear().left, 0.05, 0.002, "a curve for distance"); s.put(0, 0, -1); s.mixer.distanceModelParameters = nil
    let cone = PHASEConeDirectivityModelSubbandParameters(); cone.setAngles(innerAngle: 90, outerAngle: 180); cone.outerGain = 0.2; s.mixer.sourceDirectivityModelParameters = PHASEConeDirectivityModelParameters(subbandParameters: [cone])
    near(s.hear().left, 0.02, 0.002, "it faces away"); s.source.transform = simd_float4x4(simd_quatf(angle: .pi, axis: simd_float3(0, 1, 0))); s.put(0, 0, -1); near(s.hear().left, 0.1, 0.003, "it faces the listener")
    let heart = PHASECardioidDirectivityModelSubbandParameters(); heart.pattern = 0.5; s.mixer.sourceDirectivityModelParameters = nil; s.mixer.listenerDirectivityModelParameters = PHASECardioidDirectivityModelParameters(subbandParameters: [heart])
    near(s.hear().left, 0.1, 0.003, "heart, in front"); s.put(0, 0, 1); near(s.hear().left, 0, 0.001, "heart, behind")
    heart.pattern = 9; heart.sharpness = 0; same([heart.pattern, heart.sharpness], [1, 1], "within limits")
    // A large source is as near as its nearest side.
    let engine = PHASEEngine(updateMode: .automatic), box = PHASEShape(engine: engine, mesh: MDLMesh(boxWithExtent: simd_float3(4, 4, 4), segments: simd_uint3(1, 1, 1), inwardNormals: false, geometryType: .triangles, allocator: nil))
    let wide = Stage(shapes: [box]); wide.put(0, 0, -4); wide.event().start(); near(wide.hear().left, 0.05, 0.002, "a large source")
  }

  static func walls() {
    let s = Stage(); s.put(0, 0, -4); s.event().start(); let open = s.hear().left
    let mesh = MDLMesh(boxWithExtent: simd_float3(2, 2, 0.2), segments: simd_uint3(1, 1, 1), inwardNormals: false, geometryType: .triangles, allocator: nil)
    func wall(_ preset: PHASEMaterialPreset) -> PHASEOccluder { PHASEOccluder(engine: s.engine, shapes: [PHASEShape(engine: s.engine, mesh: mesh, materials: [PHASEMaterial(engine: s.engine, preset: preset)])]) }
    let card = wall(.cardboard); card.transform.columns.3 = simd_float4(0, 0, -2, 1); try! s.engine.rootObject.addChild(card); let paper = s.hear().left; check(paper < open * 0.75 && paper > open * 0.4, "behind cardboard: \(paper) of \(open)")
    card.transform.columns.3.x = 3; near(s.hear().left, open, 0.0005, "the wall stands beside the way"); card.transform.columns.3 = simd_float4(0, 0, -6, 1); near(s.hear().left, open, 0.0005, "the wall stands behind the source")
    s.engine.rootObject.removeChild(card); let brick = wall(.brick); brick.transform.columns.3 = simd_float4(0, 0, -2, 1); try! s.engine.rootObject.addChild(brick); check(s.hear().left < paper / 2, "behind bricks")
    same(card.shapes[0].elements.count, mesh.submeshes!.count, "a part for each submesh")
  }

  static func trees() {
    let s = Stage(); s.put(0, 0, -1); for (name, level) in [("one", 0.05), ("two", 0.1), ("three", 0.2)] { try! s.engine.assetRegistry.registerSoundAsset(data: tone(1000, 1, level), identifier: name, format: format, normalizationMode: .none) }
    func sampler(_ name: String) -> PHASESamplerNodeDefinition { let new = PHASESamplerNodeDefinition(soundAssetIdentifier: name, mixerDefinition: s.mixer); new.playbackMode = .looping; return new }
    let words = PHASEStringMetaParameterDefinition(value: "soft", identifier: "ground"), fork = PHASESwitchNodeDefinition(switchMetaParameterDefinition: words); fork.addSubtree(sampler("one"), switchValue: "soft"); fork.addSubtree(sampler("three"), switchValue: "hard")
    var event = s.event(fork); event.start(); near(s.hear().left, 0.05, 0.002, "the first way"); event.stopAndInvalidate()
    event = s.event(fork); event.metaParameters["ground"]!.value = "hard"; event.start(); near(s.hear().left, 0.2, 0.006, "the other way"); event.stopAndInvalidate(); near(s.hear().left, 0, 1e-6, "silence")
    let both = PHASEContainerNodeDefinition(identifier: "both"); both.addSubtree(sampler("one")); both.addSubtree(sampler("two")); event = s.event(both); event.start(); near(s.hear().left, 0.15, 0.005, "both at once"); event.stopAndInvalidate()
    let number = PHASENumberMetaParameterDefinition(value: 0, minimum: 0, maximum: 10, identifier: "wet"), blend = PHASEBlendNodeDefinition(blendMetaParameterDefinition: number)
    blend.addRangeForInputValuesBelow(value: 6, fullGainAtValue: 4, fadeCurveType: .linear, subtree: sampler("one")); blend.addRangeForInputValuesAbove(value: 4, fullGainAtValue: 6, fadeCurveType: .linear, subtree: sampler("three"))
    event = s.event(blend); event.start(); near(s.hear().left, 0.05, 0.002, "one end"); let wet = event.metaParameters["wet"] as! PHASENumberMetaParameter
    wet.value = 5; near(s.hear().left, 0.125, 0.004, "in between"); wet.value = 99; same(wet.value as? Double, 10, "at most its maximum"); near(s.hear().left, 0.2, 0.006, "the other end")
    wet.fade(value: 0, duration: 1); _ = s.engine._hear(24000); near(wet.value as! Double, 5, 0.05, "half of the way"); _ = s.engine._hear(24000); near(wet.value as! Double, 0, 0.01, "arrived"); event.stopAndInvalidate()
    // A value for everything, and one that follows it
    let speed = PHASENumberMetaParameterDefinition(value: 1, identifier: "speed"); try! s.engine.assetRegistry.registerGlobalMetaParameter(metaParameterDefinition: speed)
    let follow = PHASEMappedMetaParameterDefinition(inputMetaParameterDefinition: speed, envelope: PHASEEnvelope(startPoint: .init(0, 0), segments: [.init(endPoint: .init(2, 1), curveType: .linear)])!, identifier: "gain"), two = sampler("two")
    two.gainMetaParameterDefinition = follow; event = s.event(two); event.start(); near(s.hear().left, 0.05, 0.002, "a value that follows"); s.engine.assetRegistry.globalMetaParameters["speed"]!.value = 2.0; near(s.hear().left, 0.1, 0.003, "the one for everything changed"); event.stopAndInvalidate()
    let far = PHASEBlendNodeDefinition(distanceBlendWithSpatialMixerDefinition: s.mixer); far.addRangeForInputValuesBelow(value: 3, fullGainAtValue: 2, fadeCurveType: .linear, subtree: sampler("two")); event = s.event(far); event.start()
    near(s.hear().left, 0.1, 0.003, "near"); s.put(0, 0, -2.5); near(s.hear().left, 0.02, 0.002, "between"); s.put(0, 0, -1); event.stopAndInvalidate()
    let random = PHASERandomNodeDefinition(); random.uniqueSelectionQueueLength = 1; random.addSubtree(sampler("one"), weight: 1); random.addSubtree(sampler("three"), weight: 5); var heard: [Bool] = []
    for _ in 0..<6 { event = s.event(random); event.start(); heard.append(s.hear().left > 0.1); event.stopAndInvalidate() }; check(zip(heard, heard.dropFirst()).allSatisfy { $0 != $1 }, "never the same twice: \(heard)")
    two.gainMetaParameterDefinition = nil; two.setCalibrationMode(calibrationMode: .relativeSpl, level: -6.0206); event = s.event(two); event.start(); near(s.hear().left, 0.05, 0.002, "6 decibels less"); event.stopAndInvalidate()
  }

  static func lives() {
    let s = Stage(seconds: 0.5); s.put(0, 0, -1); s.sampler.playbackMode = .oneShot; let told = Told(); var event = s.event(); same(event.isIndefinite, false, "it ends")
    func wait(_ what: String) { let end = Date().addingTimeInterval(3); while !told.lock.withLock({ told.log.contains(what) }), Date() < end { usleep(2000) }; check(told.lock.withLock { told.log.contains(what) }, "told: \(what), only \(told.log)"); told.lock.withLock { told.log = [] } }
    event.prepare { told.add("prepared \($0 == .prepared)") }; wait("prepared true"); same(event.prepareState, .prepared, "prepared"); event.start { told.add("end \($0.rawValue)") }
    _ = s.engine._hear(14400); event.pause(); same(event.renderingState, .paused, "paused"); near(s.hear().left, 0, 1e-6, "silence"); event.resume(); var rest = s.engine._hear(19200)[0]; near(loud(rest[0..<9000]), 0.1, 0.004, "the rest"); near(loud(rest[11000...]), 0, 1e-5, "then nothing")
    wait("end 0"); same(event.renderingState, .stopped, "over"); same(s.engine.soundEvents.count, 0, "nothing plays")
    event.start { told.add("again \($0.rawValue)") }; _ = s.engine._hear(4800); event.seek(to: 0.45) { told.add("seek \($0.rawValue)") }; wait("seek 0"); _ = s.engine._hear(4800); wait("again 0")
    event.start { told.add("cut \($0.rawValue)") }; event.stopAndInvalidate(); wait("cut 1"); event.start { told.add("dead \($0.rawValue)") }; wait("dead 2")
    event = s.event(); let now = s.engine.lastRenderTime!; event.start(at: AVAudioTime(sampleTime: now.sampleTime + 4800, atRate: 48000)); rest = s.engine._hear(9600)[0]; near(loud(rest[0..<4700]), 0, 1e-6, "not yet"); near(loud(rest[5000...]), 0.1, 0.005, "at its time"); event.stopAndInvalidate()
    // Away and back
    for (option, later) in [(PHASECullOption.sleepWakeAtRealtimeOffset, 0.0), (.sleepWakeAtZero, 0.1), (.terminate, 0.0), (.doNotCull, 0.0)] {
      let model = PHASEGeometricSpreadingDistanceModelParameters(); model.fadeOutParameters = .init(cullDistance: 5); s.mixer.distanceModelParameters = model; s.sampler.cullOption = option; s.put(0, 0, -1); event = s.event(); event.start(); _ = s.engine._hear(4800)
      s.put(0, 0, -50); near(loud(s.engine._hear(21600)[0].suffix(4800)), 0, 1e-5, "far away"); s.put(0, 0, -1); near(loud(s.engine._hear(4800)[0].suffix(2400)), later, 0.005, "back, \(option)"); event.stopAndInvalidate()
    }
    // An app that says when
    let engine = PHASEEngine(updateMode: .manual), mixer = PHASEChannelMixerDefinition(channelLayout: AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_Mono)!); try! engine.assetRegistry.registerSoundAsset(data: tone(1000, 1), identifier: "tone", format: format, normalizationMode: .none)
    try! engine.assetRegistry.registerSoundEventAsset(rootNode: PHASESamplerNodeDefinition(soundAssetIdentifier: "tone", mixerDefinition: mixer), identifier: "e"); try! engine._startByHand(); event = try! PHASESoundEvent(engine: engine, assetIdentifier: "e"); event.start { told.add("manual \($0.rawValue)") }
    near(loud(engine._hear(4800)[0][...]), 0, 1e-6, "nothing before the update"); engine.update(); near(loud(engine._hear(4800)[0][...]), 0.1, 0.004, "after it"); _ = engine._hear(48000); same(told.log, [], "not told yet"); engine.update(); same(told.log, ["manual 0"], "told in the update")
  }

  static func groups() {
    let s = Stage(); s.put(0, 0, -1); let music = PHASEGroup(identifier: "music"), voice = PHASEGroup(identifier: "voice"); music.register(engine: s.engine); voice.register(engine: s.engine); s.sampler.group = music; s.event().start(); same(Set(s.engine.groups.keys), ["music", "voice"], "groups")
    near(s.hear().left, 0.1, 0.003, "as it is"); music.gain = 0.5; near(s.hear().left, 0.05, 0.002, "half"); music.mute(); near(s.hear().left, 0, 1e-6, "muted"); music.unmute(); voice.solo(); near(s.hear().left, 0, 1e-6, "another one solo"); voice.unsolo()
    music.fadeGain(gain: 1, duration: 1, curveType: .linear); _ = s.engine._hear(24000); near(music.gain, 0.75, 0.01, "on its way"); _ = s.engine._hear(24000); near(music.gain, 1, 0.001, "there")
    let preset = PHASEGroupPreset(engine: s.engine, settings: ["music": .init(gain: 0.2, rate: 1, gainCurveType: .linear, rateCurveType: .linear)], timeToTarget: 0.1, timeToReset: 0.1); preset.activate(); check(s.engine.activeGroupPreset === preset, "active preset")
    near(s.hear().left, 0.02, 0.002, "the preset"); preset.deactivate(); near(s.hear(14400).left, 0.1, 0.003, "reset"); check(s.engine.activeGroupPreset == nil, "no preset")
    let duck = PHASEDucker(engine: s.engine, sourceGroups: [voice], targetGroups: [music], gain: 0.1, attackTime: 0.05, releaseTime: 0.05, attackCurve: .linear, releaseCurve: .linear); duck.activate(); same(s.engine.duckers.count, 1, "duckers"); near(s.hear().left, 0.1, 0.003, "nobody speaks")
    try! s.engine.assetRegistry.registerSoundAsset(data: tone(1000, 0.5, 0), identifier: "words", format: format, normalizationMode: .none); let words = PHASESamplerNodeDefinition(soundAssetIdentifier: "words", mixerDefinition: s.mixer); words.group = voice; s.event(words).start()
    near(s.hear().left, 0.01, 0.002, "quiet while somebody speaks"); _ = s.engine._hear(19200); near(s.hear().left, 0.1, 0.003, "and back"); duck.deactivate()
    // Twice as fast is an octave higher.
    music.rate = 2; _ = s.engine._hear(4800); let fast = s.engine._hear(4800)[0]; near(Double(zip(fast, fast.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count), 200, 2, "waves in a tenth of a second")
  }

  static func streams() {
    let s = Stage(); s.put(0, 0, -1); let told = Told(), push = PHASEPushStreamNodeDefinition(mixerDefinition: s.mixer, format: format, identifier: "push"); var event = s.event(push); event.start(); let node = event.pushStreamNodes["push"]!; same(node.mixer.identifier, s.mixer.identifier, "its mixer")
    func buffer(_ level: Float) -> AVAudioPCMBuffer { let new = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4800)!; new.frameLength = 4800; for i in 0..<4800 { new.floatChannelData![0][i] = i % 2 < 1 ? level : level }; return new }
    near(s.hear().left, 0, 1e-6, "no sound yet"); node.scheduleBuffer(buffer: buffer(0.1)); node.scheduleBuffer(buffer: buffer(0.2), completionCallbackType: .dataRendered) { _ in told.add("rendered") }
    let h = s.engine._hear(14400)[0]; near(Double(h[4000]), 0.1, 0.002, "the first piece"); near(Double(h[9000]), 0.2, 0.004, "the second"); near(Double(h[13000]), 0, 0.001, "then nothing"); let end = Date().addingTimeInterval(2); while told.lock.withLock({ told.log.isEmpty }), Date() < end { usleep(2000) }; same(told.log, ["rendered"], "told")
    node.scheduleBuffer(buffer: buffer(0.1), time: nil, options: .loops); near(Double(s.engine._hear(24000)[0].last!), 0.1, 0.002, "repeats"); node.scheduleBuffer(buffer: buffer(0.3), time: nil, options: .interrupts); near(Double(s.engine._hear(4000)[0].last!), 0.3, 0.006, "cuts in"); event.stopAndInvalidate()
    let pull = PHASEPullStreamNodeDefinition(mixerDefinition: s.mixer, format: format, identifier: "pull"); event = s.event(pull)
    event.pullStreamNodes["pull"]!.renderHandler = { _, _, frames, list in let to = UnsafeMutableAudioBufferListPointer(list)[0].mData!.assumingMemoryBound(to: Float.self); for i in 0..<Int(frames) { to[i] = 0.25 }; return noErr }
    event.start(); near(Double(s.engine._hear(4800)[0].last!), 0.25, 0.005, "sound of the app")
  }

  static func rooms() {
    for flag in [PHASESpatialPipeline.Flags.lateReverb, .earlyReflections] {
      let s = Stage([.directPathTransmission, flag], seconds: 0.2); s.sampler.playbackMode = .oneShot; s.put(0, 0, -1); s.event().start(); let dry = s.engine._hear(14400)[0]; near(loud(dry[9800...]), 0, 1e-5, "no room, no echo")
      s.engine.defaultReverbPreset = .largeHall; s.event().start(); let wet = s.engine._hear(14400)[0]; check(loud(wet[9800..<10800]) > 0.0005, "an echo in a hall: \(loud(wet[9800..<10800]))")
    }
    let s = Stage(.lateReverb); s.mixer.spatialPipeline.entries[.lateReverb]!.sendLevel = 0; s.engine.defaultReverbPreset = .cathedral; s.put(0, 0, -1); s.event().start(); near(s.hear().left, 0, 1e-6, "nothing sent")
  }

  static func mixers() {
    let engine = PHASEEngine(updateMode: .automatic), listener = PHASEListener(engine: engine); try! engine.rootObject.addChild(listener); try! engine._startByHand(); let stereo = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, layout = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_Stereo)!
    try! engine.assetRegistry.registerSoundAsset(data: tone(1000, 1) + tone(1000, 1, 0), identifier: "left", format: stereo, normalizationMode: .none)
    func play(_ mixer: PHASEMixerDefinition) -> (Double, Double) {
      let places = PHASEMixerParameters(); places.addAmbientMixerParameters(identifier: mixer.identifier, listener: listener); try! engine.assetRegistry.registerSoundEventAsset(rootNode: PHASESamplerNodeDefinition(soundAssetIdentifier: "left", mixerDefinition: mixer), identifier: mixer.identifier)
      let event = try! PHASESoundEvent(engine: engine, assetIdentifier: mixer.identifier, mixerParameters: places); event.start(); let h = engine._hear(9600); event.stopAndInvalidate(); return (loud(h[0].suffix(4800)), loud(h[1].suffix(4800)))
    }
    var h = play(PHASEChannelMixerDefinition(channelLayout: layout)); near(h.0, 0.1, 0.003, "left as it is"); near(h.1, 0, 1e-6, "right as it is")
    h = play(PHASEAmbientMixerDefinition(channelLayout: layout, orientation: simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))); check(h.0 > h.1 * 1.5 && h.1 > 0, "the left speaker in front: \(h)")
    h = play(PHASEAmbientMixerDefinition(channelLayout: layout, orientation: simd_quatf(angle: .pi, axis: simd_float3(0, 1, 0)))); check(h.1 > h.0 * 1.5, "the speakers stand behind: \(h)")
    // From a file, made louder, in memory and read in pieces
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("phase-\(getpid()).wav"); defer { try? FileManager.default.removeItem(at: file) }
    do { let out = try AVAudioFile(forWriting: file, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 24000.0, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16]), piece = AVAudioPCMBuffer(pcmFormat: out.processingFormat, frameCapacity: 48000)!; piece.frameLength = 48000
      for i in 0..<48000 { piece.floatChannelData![0][i] = Float(sin(Double(i) * 2 * .pi * 500 / 24000) * 0.01 * 2.0.squareRoot()) }; try out.write(from: piece) } catch { check(false, "\(error)") }
    for type in [PHASEAsset.AssetType.resident, .streamed] {
      let name = "file\(type.rawValue)", mixer = PHASEChannelMixerDefinition(channelLayout: AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_Mono)!); let asset = try! engine.assetRegistry.registerSoundAsset(url: file, identifier: name, assetType: type, channelLayout: nil, normalizationMode: .dynamic); same(asset.type, type, "its type")
      try! engine.assetRegistry.registerSoundEventAsset(rootNode: PHASESamplerNodeDefinition(soundAssetIdentifier: name, mixerDefinition: mixer), identifier: "e" + name); let event = try! PHASESoundEvent(engine: engine, assetIdentifier: "e" + name); event.seek(to: 0.5); event.start()
      let h = engine._hear(57600)[0]; near(loud(h.suffix(4800)), 0.1, 0.003, "from a file, \(type)"); _ = engine._hear(24000); same(engine.soundEvents.count, 0, "over at its end")
    }
  }
}
