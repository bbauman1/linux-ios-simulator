import AVFoundation
import CoreML
import Foundation
import MediaAccessibility
import SoundAnalysis

private func whole(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : [UInt8(n & 127 | 128)] + whole(n >> 7) }
private func field(_ n: Int, _ bytes: [UInt8]) -> [UInt8] { whole(n << 3 | 2) + whole(bytes.count) + bytes }
private func field(_ n: Int, _ text: String) -> [UInt8] { field(n, Array(text.utf8)) }
private func pack(_ n: Int, _ values: [Double]) -> [UInt8] { field(n, values.flatMap { v in withUnsafeBytes(of: v.bitPattern) { Array($0) } }) }
private func feature(_ name: String, _ type: Int) -> [UInt8] { field(1, name) + field(3, field(type, [UInt8]())) }

final class Observer: NSObject, SNResultsObserving {
    var results: [SNClassificationResult] = [], failed = 0, done = 0
    func request(_ request: SNRequest, didProduce result: SNResult) { if let result = result as? SNClassificationResult { results.append(result) } }
    func request(_ request: SNRequest, didFailWithError error: Error) { failed += 1 }
    func requestDidComplete(_ request: SNRequest) { done += 1 }
}
@main struct Main {
    static func main() async throws {
        setenv("SIM_SOUNDS", "laughter@4-6:0.8,speech:0.6,my_sound:0.1", 1)
        // 4 seconds of silence, then 6 of a tone, in two channels
        let format = AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 2)!, url = FileManager.default.temporaryDirectory.appendingPathComponent("tone.wav")
        func tone(_ from: Int, _ count: Int) -> AVAudioPCMBuffer { let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!; b.frameLength = AVAudioFrameCount(count); for c in 0..<2 { for i in 0..<count { b.floatChannelData![c][i] = from + i < 32000 ? 0 : 0.2 * Float(sin(Double(from + i) * 0.3)) } }; return b }
        try { let file = try AVAudioFile(forWriting: url, settings: format.settings); try file.write(from: tone(0, 80000)) }()
        let request = try SNClassifySoundRequest(classifierIdentifier: .version1), observer = Observer(); request.windowDuration = CMTime(value: 2, timescale: 1); same(request.overlapFactor, 0.5, "half")
        check(request.knownClassifications.contains("laughter") && request.knownClassifications.contains("my_sound"), "names"); let analyzer = try SNAudioFileAnalyzer(url: url); try analyzer.add(request, withObserver: observer); setvbuf(stdout, nil, _IONBF, 0); _ = { analyzer.analyze() }()
        same(observer.results.map { $0.timeRange.start.seconds }, [0, 1, 2, 3, 4, 5, 6, 7, 8], "windows"); same(observer.results.map { $0.classifications[0].identifier }, ["silence", "silence", "silence", "laughter", "laughter", "laughter", "speech", "speech", "speech"], "first of each"); same(observer.done, 1, "complete")
        same(observer.results[0].timeRange.duration.seconds, 2, "length"); same(observer.results[4].classification(forIdentifier: "speech")?.confidence, 0.6, "by name"); check(observer.results[4].classification(forIdentifier: "nothing") == nil, "no such name")
        request.windowDuration = CMTime(value: 100, timescale: 1); same(request.windowDuration.seconds, 15, "at most"); request.windowDuration = CMTime(value: 1, timescale: 10); same(request.windowDuration.seconds, 0.5, "at least")
        let again = try SNAudioFileAnalyzer(url: url), second = Observer(); try again.add(request, withObserver: second); let ended = await again.analyze(); check(ended, "ended"); same(second.results.count, 39, "small windows")
        do { _ = try SNAudioFileAnalyzer(url: URL(fileURLWithPath: "/nowhere.wav")); check(false, "no file") } catch { same((error as? SNError)?.code, .invalidFile, "no file") }
        // A stream, in uneven pieces
        let stream = SNAudioStreamAnalyzer(format: format), third = Observer(); request.windowDuration = CMTime(value: 2, timescale: 1); try stream.add(request, withObserver: third); var at = 0
        for n in [100, 7000, 20000, 1, 30000, 22899] { stream.analyze(tone(at, n), atAudioFramePosition: AVAudioFramePosition(at)); at += n }
        same(third.results.map { $0.classifications[0].identifier }, observer.results.map { $0.classifications[0].identifier }, "the same"); same(third.done, 0, "not yet"); stream.completeAnalysis(); stream.completeAnalysis(); same(third.done, 1, "once")
        let jump = SNAudioStreamAnalyzer(format: format), fourth = Observer(); try jump.add(request, withObserver: fourth); jump.analyze(tone(0, 8000), atAudioFramePosition: 0); jump.analyze(tone(40000, 16000), atAudioFramePosition: 40000); same(fourth.results.map { $0.timeRange.start.seconds }, [5], "a jump begins anew"); jump.remove(request); jump.analyze(tone(56000, 16000), atAudioFramePosition: 56000); same(fourth.results.count, 1, "removed")
        // An app's own model: here one that says whether the sound lies above or below zero
        let spec = field(2, field(1, feature("audioSamples", 5)) + field(10, feature("kind", 3)) + field(10, feature("odds", 6)) + field(11, "kind") + field(12, "odds")), body = field(1, pack(1, [Double](repeating: 0.001, count: 15600))) + pack(2, [0]) + field(100, field(1, "low") + field(1, "high"))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("Own.mlmodel"); try Data(whole(8) + whole(1) + spec + field(400, body)).write(to: file); let compiled = try { () throws -> URL in try MLModel.compileModel(at: file) }(), own = try SNClassifySoundRequest(mlModel: MLModel(contentsOf: compiled))
        same(own.knownClassifications, ["low", "high"], "its labels"); own.windowDuration = CMTime(value: 9, timescale: 1); same(own.windowDuration.seconds, 0.975, "its length"); own.overlapFactor = 0
        for rate in [8000.0, 16000, 48000] {
            let f = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!, n = Int(rate * 1.95), b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(n))!, o = Observer(); b.frameLength = AVAudioFrameCount(n); for i in 0..<n { b.floatChannelData![0][i] = i < n / 2 ? 0.5 : -0.5 }
            let s = SNAudioStreamAnalyzer(format: f); try s.add(own, withObserver: o); s.analyze(b, atAudioFramePosition: 0); same(o.results.map { $0.classifications[0].identifier }, ["high", "low"], "own model at \(rate)")
        }
        // Captions
        var how = MACaptionAppearanceBehavior.useValue; var told = 0; let token = NotificationCenter.default.addObserver(forName: Notification.Name("\(kMACaptionAppearanceSettingsChangedNotification)"), object: nil, queue: nil) { _ in told += 1 }
        same(MACaptionAppearanceGetDisplayType(.user), .automatic, "as it comes"); same(MACaptionAppearanceGetRelativeCharacterSize(.user, &how), 1, "size"); same(how, .useContentIfAvailable, "the film decides"); check(!MACaptionAppearanceIsCustomized(.user), "nothing chosen")
        MACaptionAppearanceSetDisplayType(.user, .alwaysOn); same(MACaptionAppearanceGetDisplayType(.user), .alwaysOn, "on"); _ = MACaptionAppearanceAddSelectedLanguage(.user, "de" as NSString); _ = MACaptionAppearanceAddSelectedLanguage(.user, "fr" as NSString); same(MACaptionAppearanceCopySelectedLanguages(.user).takeRetainedValue() as? [String], ["fr", "de"], "languages")
        MACaptionAppearanceSetActiveProfileID("large" as NSString); same(MACaptionAppearanceGetRelativeCharacterSize(.user, &how), 1.5, "large"); same(how, .useValue, "the person decides"); same("\(MACaptionAppearanceCopyProfileName(MACaptionAppearanceCopyActiveProfileID()))", "Large Text", "name")
        MACaptionAppearanceExecuteBlockForProfileID("outline" as NSString) { same(MACaptionAppearanceGetTextEdgeStyle(.user, nil), .uniform, "for a moment") }; same(MACaptionAppearanceGetTextEdgeStyle(.user, nil), .none, "and back"); same(told, 4, "told of each change"); NotificationCenter.default.removeObserver(token)
        finish("Sound analysis and captions")
    }
}
