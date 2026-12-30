import AVKit
// Plays a video that ffmpeg makes, and watches the player the way apps do.
final class Host: UIView { override class var layerClass: AnyClass { AVPlayerLayer.self } }
/// Hands over a video from memory
final class Loader: NSObject, AVAssetResourceLoaderDelegate {
    let data: Data
    init(_ d: Data) { data = d }
    func resourceLoader(_ l: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource r: AVAssetResourceLoadingRequest) -> Bool {
        r.contentInformationRequest?.contentLength = Int64(data.count)
        r.dataRequest?.respond(with: data); r.finishLoading()
        return true
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    var failed = 0, looper: AVPlayerLooper?, watch: NSKeyValueObservation?, seen: [Double] = [], states: [AVPlayer.TimeControlStatus] = [], ends = 0
    func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
        Task { @MainActor in
            do { try await run() } catch { check("no error, but \(error)", false) }
            print(failed == 0 ? "video: all passed" : "video: \(failed) failed")
            exit(failed == 0 ? 0 : 1)
        }
        return true
    }
    func pause(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    func color(_ i: CGImage) -> [UInt8] {
        var p = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1)); return p
    }
    func run() async throws {
        let half = CMTime(value: 1, timescale: 2), third = CMTime(value: 1, timescale: 3)
        check("times", half + third == CMTime(value: 5, timescale: 6) && half > third && CMTime(seconds: 1.5, preferredTimescale: 600).value == 900 && CMTime.invalid.seconds.isNaN && CMTime.zero < .indefinite && CMTime.indefinite < .positiveInfinity)
        check("rounding", CMTime(value: 1, timescale: 3).convertScale(10, method: .default).value == 3 && CMTime(value: -5, timescale: 10).convertScale(1, method: .default).value == -1 && NSValue(time: third).timeValue == third)
        let r = CMTimeRange(start: .zero, duration: half)
        check("ranges", r.containsTime(third) && !r.containsTime(half) && r.intersection(CMTimeRange(start: third, duration: half)).duration == CMTime(value: 1, timescale: 6))

        // Red for a second, then blue
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), file = folder.appendingPathComponent("colors.mp4"), make = Process()
        make.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        make.arguments = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "color=red:size=160x90:rate=30:duration=1", "-f", "lavfi", "-i", "color=blue:size=160x90:rate=30:duration=1", "-f", "lavfi", "-i", "sine=duration=2", "-filter_complex", "[0][1]concat", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", "-metadata", "title=Colors", file.path]
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        try make.run(); make.waitUntilExit()

        let asset = AVURLAsset(url: file), (duration, tracks) = try await asset.load(.duration, .tracks)
        check("duration", abs(duration.seconds - 2) < 0.1)
        check("tracks", tracks.count == 2 && asset.tracks(withMediaType: .audio).count == 1)
        let size = try await asset.loadTracks(withMediaType: .video)[0].load(.naturalSize)
        check("size", size == CGSize(width: 160, height: 90))
        check("title", asset.commonMetadata.first { $0.commonKey == .commonKeyTitle }?.stringValue == "Colors")
        do { _ = try await AVURLAsset(url: folder.appendingPathComponent("none.mp4")).load(.duration); check("missing file", false) } catch AVError.fileFormatNotRecognized {} catch { check("missing file's error", false) }

        let g = AVAssetImageGenerator(asset: asset); g.maximumSize = CGSize(width: 80, height: 80)
        let first = try g.copyCGImage(at: .zero, actualTime: nil), late = try await g.image(at: CMTime(seconds: 1.5, preferredTimescale: 600)).image
        check("thumbnails", first.width == 80 && color(first)[0] > 200 && color(late)[2] > 200 && color(late)[0] < 60)

        let memory = AVURLAsset(url: URL(string: "memory://video")!), loader = Loader(try Data(contentsOf: file))
        memory.resourceLoader.setDelegate(loader, queue: .global())
        check("from memory", try await memory.load(.isPlayable))

        let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPreset640x480)!
        export.outputURL = folder.appendingPathComponent("copy.mp4"); export.outputFileType = .mp4; export.timeRange = CMTimeRange(start: .zero, duration: CMTime(value: 1, timescale: 1))
        await export.export()
        let copied = AVURLAsset(url: export.outputURL!).duration.seconds
        check("export", export.status == .completed && abs(copied - 1) < 0.15)

        let host = Host(frame: CGRect(x: 0, y: 100, width: 320, height: 180)), layer = host.layer as! AVPlayerLayer
        window!.rootViewController!.view.addSubview(host)
        let player = AVPlayer(url: file)
        layer.player = player; layer.videoGravity = .resizeAspectFill
        watch = player.observe(\.timeControlStatus) { p, _ in self.states.append(p.timeControlStatus) }
        let token = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main) { _ in self.ends += 1 }
        let timer = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 4), queue: .main) { self.seen.append($0.seconds) }
        await pause(1)
        check("ready", player.currentItem?.status == .readyToPlay && player.currentItem?.presentationSize == size)
        check("first frame while paused", layer.isReadyForDisplay && (layer.contents as! CGImage?).map { color($0)[0] > 200 } == true)
        player.play()
        await pause(1.6)
        check("runs", (1.1...1.9).contains(player.currentTime().seconds))
        check("shows blue", (layer.contents as! CGImage?).map { color($0)[2] > 200 } == true)
        await pause(1)
        check("ends once and pauses", ends == 1 && player.rate == 0 && player.timeControlStatus == .paused)
        check("watched", states == [.playing, .paused])
        check("time observer", (7...11).contains(seen.count) && seen == seen.sorted())
        check("seek", await player.seek(to: half)); await pause(0.7)
        check("seek shows red", player.currentTime() == half && (layer.contents as! CGImage?).map { color($0)[0] > 200 } == true)
        player.removeTimeObserver(timer); NotificationCenter.default.removeObserver(token)

        let queue = AVQueuePlayer()
        looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: export.outputURL!))
        queue.play(); await pause(2.7)
        check("loops", (1...3).contains(looper!.loopCount) && queue.rate == 1)
        queue.pause()

        let page = AVPlayerViewController(); page.player = player
        page.view.frame = UIScreen.main.bounds; page.view.layoutIfNeeded(); await pause(0.3)
        func labels(_ v: UIView) -> [String] { ((v as? UILabel)?.text.map { [$0] } ?? []) + v.subviews.flatMap(labels) }
        check("page's times", labels(page.view).contains("00:00") && labels(page.view).contains("-00:02"))
        let sound = try AVAudioPlayer(contentsOf: file); sound.play(); await pause(0.3)
        check("sound", sound.isPlaying && sound.currentTime > 0.2)
        check("no camera", AVCaptureDevice.default(for: .video) == nil && AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined)
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.duckOthers])
        check("session", AVAudioSession.sharedInstance().category == .playback)
    }
}
