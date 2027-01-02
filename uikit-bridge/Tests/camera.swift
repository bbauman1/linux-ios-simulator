// The camera that SIM_CAMERA stands in for: preview, frames, photos, movies, codes. The film is a picture with four colors and a code.
import AVFoundation
import CoreImage
import ImageIO
import UIKit

@MainActor final class Eyes: NSObject, @preconcurrency AVCaptureVideoDataOutputSampleBufferDelegate, @preconcurrency AVCaptureAudioDataOutputSampleBufferDelegate, @preconcurrency AVCaptureMetadataOutputObjectsDelegate,
    @preconcurrency AVCapturePhotoCaptureDelegate, @preconcurrency AVCaptureFileOutputRecordingDelegate {
    var frames = 0, sounds = 0, last: CMSampleBuffer?, codes: [AVMetadataObject] = [], photo: AVCapturePhoto?, movie: (URL, (any Error)?)?, started = false
    func captureOutput(_ output: AVCaptureOutput, didOutput b: CMSampleBuffer, from c: AVCaptureConnection) { if output is AVCaptureAudioDataOutput { sounds += b.numSamples } else { frames += 1; last = b } }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput o: [AVMetadataObject], from c: AVCaptureConnection) { codes = o }
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto p: AVCapturePhoto, error: (any Error)?) { if error == nil { photo = p } }
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo u: URL, from c: [AVCaptureConnection]) { started = true }
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo u: URL, from c: [AVCaptureConnection], error: (any Error)?) { movie = (u, error) }
}
@main @MainActor struct CameraTests {
    static var failed = 0
    static func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED:", what) } }
    static func wait(_ seconds: Double = 10, _ until: () -> Bool) { let end = Date() + seconds; while !until(), Date() < end { RunLoop.main.run(until: Date() + 0.02) } }
    /// A color's name at a place from 0 to 1, y going down
    static func color(_ b: CVPixelBuffer, _ x: Double, _ y: Double) -> String {
        CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
        let p = CVPixelBufferGetBaseAddress(b)! + Int(y * Double(CVPixelBufferGetHeight(b))) * CVPixelBufferGetBytesPerRow(b) + Int(x * Double(CVPixelBufferGetWidth(b))) * 4
        return name(p.load(fromByteOffset: 2, as: UInt8.self), p.load(fromByteOffset: 1, as: UInt8.self), p.load(as: UInt8.self))
    }
    static func name(_ r: UInt8, _ g: UInt8, _ b: UInt8) -> String { switch (r > 128, g > 128, b > 128) { case (true, false, false): "red"; case (false, true, false): "green"; case (false, false, true): "blue"; case (true, true, false): "yellow"; case (true, true, true): "white"; default: "other" } }
    static func corners(_ b: CVPixelBuffer) -> [String] { [color(b, 0.1, 0.1), color(b, 0.9, 0.1), color(b, 0.1, 0.9), color(b, 0.9, 0.9)] }

    static func main() {
        // Red and green above, blue and yellow below, a code in the middle
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("camera-\(getpid())"); try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let film = folder.appendingPathComponent("film.png")
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let made = UIGraphicsImageRenderer(size: CGSize(width: 1080, height: 1920), format: format).image { c in
            for (i, k) in [UIColor.red, .green, .blue, .yellow].enumerated() { k.setFill(); c.fill(CGRect(x: i % 2 * 540, y: i / 2 * 960, width: 540, height: 960)) }
            let filter = CIFilter(name: "CIQRCodeGenerator")!; filter.setValue(Data("https://example.com/tapsim".utf8), forKey: "inputMessage")
            let code = CIContext().createCGImage(filter.outputImage!, from: filter.outputImage!.extent)!
            UIColor.white.setFill(); c.fill(CGRect(x: 290, y: 460, width: 500, height: 500))
            c.cgContext.interpolationQuality = .none; UIImage(cgImage: code).draw(in: CGRect(x: 340, y: 510, width: 400, height: 400))
        }
        try! made.pngData()!.write(to: film)
        setenv("SIM_CAMERA", film.path, 1); setenv("SIM_MICROPHONE", "allow", 1)

        // Devices
        var early = false; DispatchQueue.main.async { early = true }
        let back = AVCaptureDevice.default(for: .video), front = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front), ear = AVCaptureDevice.default(for: .audio)
        check(!early, "looking for cameras runs nothing else on the main thread")
        check(back?.position == .back && front?.position == .front && ear != nil, "a back and a front camera, and a microphone")
        check(AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera], mediaType: .video, position: .unspecified).devices.count == 2, "found by looking")
        guard let back, let front, let ear else { print("camera: FAILED"); exit(1) }

        let session = AVCaptureSession(), eyes = Eyes()
        session.sessionPreset = .hd1280x720
        let input = try! AVCaptureDeviceInput(device: back); session.addInput(input); session.addInput(try! AVCaptureDeviceInput(device: ear))
        check(!session.canAddInput(try! AVCaptureDeviceInput(device: front)), "one camera at a time")
        let video = AVCaptureVideoDataOutput(), audio = AVCaptureAudioDataOutput(), meta = AVCaptureMetadataOutput(), photos = AVCapturePhotoOutput(), movies = AVCaptureMovieFileOutput()
        check((video.value(forKey: "availableVideoCVPixelFormatTypes") as? [NSNumber])?.map { $0.uint32Value } == video.availableVideoPixelFormatTypes, "formats by name")
        video.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        video.setSampleBufferDelegate(eyes, queue: .main); audio.setSampleBufferDelegate(eyes, queue: .main)
        for o in [video, audio, meta, photos, movies] as [AVCaptureOutput] { check(session.canAddOutput(o), "\(o)"); session.addOutput(o) }
        meta.setMetadataObjectsDelegate(eyes, queue: .main); meta.metadataObjectTypes = [.qr]
        check(meta.availableMetadataObjectTypes.contains(.qr), "codes are offered")
        let layer = AVCaptureVideoPreviewLayer(session: session); layer.frame = CGRect(x: 0, y: 0, width: 200, height: 200); layer.videoGravity = .resizeAspectFill
        session.startRunning()

        // Frames as the sensor sees them, then upright, then mirrored
        wait { eyes.frames > 3 && eyes.sounds > 0 && !eyes.codes.isEmpty && layer.contents != nil }
        guard let first = eyes.last?.imageBuffer else { print("camera: FAILED, no frames"); exit(1) }
        check(CVPixelBufferGetWidth(first) == 1280 && CVPixelBufferGetHeight(first) == 720, "on its side: \(CVPixelBufferGetWidth(first))")
        check(corners(first) == ["green", "yellow", "red", "blue"], "turned to the left: \(corners(first))")
        let c = video.connection(with: .video)!
        c.videoOrientation = .portrait; check(c.videoRotationAngle == 90, "angle")
        wait { eyes.last.flatMap(\.imageBuffer).map(CVPixelBufferGetWidth) == 720 }
        check(corners(eyes.last!.imageBuffer!) == ["red", "green", "blue", "yellow"], "upright: \(corners(eyes.last!.imageBuffer!))")
        c.isVideoMirrored = true
        wait { color(eyes.last!.imageBuffer!, 0.1, 0.1) == "green" }
        check(corners(eyes.last!.imageBuffer!) == ["green", "red", "yellow", "blue"], "mirrored")
        let count = eyes.frames, before = Date(); RunLoop.main.run(until: Date() + 1)
        let rate = Double(eyes.frames - count) / Date().timeIntervalSince(before); check(rate > 20 && rate < 35, "about 30 a second: \(rate)")
        check(eyes.sounds > 20000, "sound: \(eyes.sounds)")

        // The code, on the sensor and in the layer
        let code = eyes.codes.first as? AVMetadataMachineReadableCodeObject
        check(code?.stringValue == "https://example.com/tapsim", "the code's text")
        if let code, let shown = layer.transformedMetadataObject(for: code) {
            // The code's middle is (540, 710) of 1080 x 1920. The layer shows the middle square, 1080 high, in 200 points.
            check(abs(shown.bounds.midX - 100) < 3 && abs(shown.bounds.midY - (710 - 420) * 200 / 1080) < 3, "its place in the layer: \(shown.bounds)")
            check(abs(code.bounds.midX - 710.0 / 1920) < 0.01 && abs(code.bounds.midY - 0.5) < 0.01, "its place on the sensor: \(code.bounds)")
        }
        let p = CGPoint(x: 30, y: 50), q = layer.layerPointConverted(fromCaptureDevicePoint: layer.captureDevicePointConverted(fromLayerPoint: p))
        check(abs(p.x - q.x) + abs(p.y - q.y) < 0.01, "points go there and back")

        // Zoom: only the middle is left
        c.isVideoMirrored = false; try! back.lockForConfiguration(); back.videoZoomFactor = 8; back.unlockForConfiguration()
        wait(3) { let b = eyes.last!.imageBuffer!; return color(b, 0.02, 0.98) == "blue" && color(b, 0.5, 0.02) != "red" && color(b, 0.02, 0.02) != "red" }
        check(layer.contentsRect.width == 0.125, "zoom in the preview: \(layer.contentsRect)")
        back.videoZoomFactor = 1

        // A photo: on its side, and its file says so
        photos.capturePhoto(with: AVCapturePhotoSettings(), delegate: eyes)
        wait { eyes.photo != nil }
        if let photo = eyes.photo, let data = photo.fileDataRepresentation(), let image = UIImage(data: data) {
            check(photo.cgImageRepresentation()?.width == 1280 && image.imageOrientation == .right && image.size == CGSize(width: 720, height: 1280), "the photo lies, and is shown upright: \(image.imageOrientation.rawValue) \(image.size)")
            let source = CGImageSourceCreateWithData(data as CFData, nil)!, about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]
            check(about?["Orientation"] as? UInt32 == 6, "and its file says how to turn it: \(about?["Orientation"] ?? "nothing")")
        } else { check(false, "a photo") }

        // A Live Photo: the picture first, then its film, which says where the picture is
        final class Live: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
            var steps: [String] = [], length = 0.0, at = 0.0
            func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) { steps.append("photo") }
            func photoOutput(_ output: AVCapturePhotoOutput, didFinishRecordingLivePhotoMovieForEventualFileAt file: URL, resolvedSettings: AVCaptureResolvedPhotoSettings) { steps.append("recorded \(resolvedSettings.livePhotoMovieDimensions.width > 0)") }
            func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingLivePhotoToMovieFileAt file: URL, duration: CMTime, photoDisplayTime: CMTime, resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) { steps.append(error == nil ? "film" : "no film"); length = duration.seconds; at = photoDisplayTime.seconds }
            func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) { steps.append("end") }
        }
        check(photos.isLivePhotoCaptureSupported && !photos.isLivePhotoCaptureEnabled, "Live Photos are possible, and off"); photos.isLivePhotoCaptureEnabled = true
        let live = Live(), asked = AVCapturePhotoSettings(), liveFilm = FileManager.default.temporaryDirectory.appendingPathComponent("live-\(UUID().uuidString).mov"); asked.livePhotoMovieFileURL = liveFilm
        photos.capturePhoto(with: asked, delegate: live); wait(10) { live.steps.last == "end" }; photos.isLivePhotoCaptureEnabled = false
        check(live.steps == ["photo", "recorded true", "film", "end"], "in this order: \(live.steps)")
        let filmed = AVURLAsset(url: liveFilm)
        check(live.at > 0 && abs(live.length - live.at - 1.5) < 0.01 && abs(filmed.duration.seconds - live.length) < 0.1, "a second and a half after the picture: \(live.at) of \(live.length), \(filmed.duration.seconds)")
        check(filmed.tracks(withMediaType: .metadata).count == 1 && filmed.tracks(withMediaType: .video).first?.preferredTransform != .identity, "with the mark and the turn"); try? FileManager.default.removeItem(at: liveFilm)

        final class Older: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
            var buffer: CMSampleBuffer?
            func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto b: CMSampleBuffer?, previewPhoto: CMSampleBuffer?, resolvedSettings: AVCaptureResolvedPhotoSettings, bracketSettings: AVCaptureBracketedStillImageSettings?, error: (any Error)?) { buffer = b }
        }
        let older = Older()
        photos.capturePhoto(with: AVCapturePhotoSettings(format: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]), delegate: older)
        wait { older.buffer != nil }
        check(older.buffer?.imageBuffer.map(corners) == ["green", "yellow", "red", "blue"], "the older delegate method")

        // A movie
        let file = folder.appendingPathComponent("movie.mov")
        movies.startRecording(to: file, recordingDelegate: eyes); check(movies.isRecording, "recording")
        RunLoop.main.run(until: Date() + 1.5); movies.stopRecording(); check(eyes.started, "told about the start")
        wait { eyes.movie != nil }
        let asset = AVURLAsset(url: file)
        if let track = asset.tracks(withMediaType: .video).first {
            check(track.naturalSize.width > track.naturalSize.height && track.preferredTransform.b == 1 && track.preferredTransform.a == 0, "the movie's frames lie, and its track turns them: \(track.naturalSize) \(track.preferredTransform)")
        }
        check(eyes.movie != nil && eyes.movie?.1 == nil && abs(asset.duration.seconds - 1.5) < 0.3 && asset.tracks(withMediaType: .audio).count == 1, "movie: \(asset.duration.seconds)")
        check(asset.tracks(withMediaType: .video).first?.naturalSize == CGSize(width: 1280, height: 720), "its size")

        // What newer apps set
        try! back.lockForConfiguration()
        back.setExposureTargetBias(1.5); back.setExposureModeCustom(duration: CMTime(value: 1, timescale: 500), iso: 400); back.setFocusModeLocked(lensPosition: 0.25)
        check(back.exposureTargetBias == 1.5 && back.iso == 400 && back.exposureDuration.timescale == 500 && back.exposureMode == .custom, "exposure"); check(back.lensPosition == 0.25 && back.focusMode == .locked, "focus")
        for t in [2800, 4000, 5600, 9000] as [Float] {
            let gains = back.deviceWhiteBalanceGains(for: .init(temperature: t, tint: 12)), again = back.temperatureAndTintValues(for: gains)
            check(abs(again.temperature - t) < t / 100 && abs(again.tint - 12) < 1, "white balance: \(t), \(again)")
        }
        let warm = back.deviceWhiteBalanceGains(for: .init(temperature: 3000, tint: 0)), cold = back.deviceWhiteBalanceGains(for: .init(temperature: 9000, tint: 0))
        check(warm.blueGain > cold.blueGain && warm.redGain < cold.redGain, "warm light needs more blue")
        back.unlockForConfiguration()
        check(AVCaptureDevice(uniqueID: back.uniqueID) == back && AVCaptureDevice(uniqueID: "none") == nil, "found by its id")
        let turning = AVCaptureDevice.RotationCoordinator(device: back, previewLayer: layer)
        check(turning.videoRotationAngleForHorizonLevelCapture == 90 && turning.videoRotationAngleForHorizonLevelPreview == 90, "upright")
        final class Ready: NSObject, AVCapturePhotoOutputReadinessCoordinatorDelegate { var seen: [AVCapturePhotoOutput.CaptureReadiness] = []
            func readinessCoordinator(_ c: AVCapturePhotoOutputReadinessCoordinator, captureReadinessDidChange r: AVCapturePhotoOutput.CaptureReadiness) { seen.append(r) } }
        let ready = Ready(), coordinator = AVCapturePhotoOutputReadinessCoordinator(photoOutput: photos); coordinator.delegate = ready
        wait(2) { ready.seen == [.ready] }
        eyes.photo = nil
        photos.maxPhotoDimensions = back.activeFormat.supportedMaxPhotoDimensions.last!
        let large = AVCapturePhotoSettings(); large.maxPhotoDimensions = photos.maxPhotoDimensions; large.photoQualityPrioritization = .quality
        photos.capturePhoto(with: large, delegate: eyes)
        wait { eyes.photo != nil && ready.seen.count > 2 }
        check(eyes.photo?.cgImageRepresentation()?.width == 4032, "a photo with all of the sensor"); check(ready.seen == [.ready, .notReadyWaitingForCapture, .ready], "ready: \(ready.seen)")
        eyes.photo = nil
        photos.capturePhoto(with: AVCapturePhotoBracketSettings(rawPixelFormatType: 0, processedFormat: nil, bracketedSettings: [-1, 0, 1].map { AVCaptureAutoExposureBracketedStillImageSettings.autoExposureSettings(exposureTargetBias: $0) }), delegate: eyes)
        wait { eyes.photo?.photoCount == 3 }; check(eyes.photo?.photoCount == 3, "three photos")

        // The other camera shows itself mirrored in the preview; then all is quiet
        session.beginConfiguration(); session.removeInput(input); session.addInput(try! AVCaptureDeviceInput(device: front)); session.commitConfiguration()
        check(video.connection(with: .video) != nil, "the outputs go on")
        func decoders() -> Int {  // ffmpeg processes that this one has started
            let all = (try? FileManager.default.contentsOfDirectory(atPath: "/proc")) ?? []
            return all.filter { id in
                guard Int(id) != nil, let s = try? String(contentsOfFile: "/proc/\(id)/stat", encoding: .utf8), let end = s.lastIndex(of: ")") else { return false }
                let rest = s[end...].split(separator: " "); return s.contains("(ffmpeg)") && rest[1] != "Z" && rest[2] == "\(ProcessInfo.processInfo.processIdentifier)"
            }.count
        }
        wait { decoders() > 1 }; let busy = decoders()
        session.removeOutput(video); wait(3) { decoders() < busy }; check(decoders() < busy, "an output that is taken out ends its decoder: \(decoders()) of \(busy)")
        session.addOutput(video); wait(5) { decoders() == busy }
        session.stopRunning(); RunLoop.main.run(until: Date() + 0.3)
        wait(3) { decoders() == 0 }; check(decoders() == 0, "no decoder is left: \(decoders())")
        let end = eyes.frames; RunLoop.main.run(until: Date() + 0.5); check(eyes.frames == end, "stopped")
        session.outputs.forEach(session.removeOutput); check(video.connection(with: .video) == nil, "no connection left")
        print(failed == 0 ? "camera: all passed" : "camera: \(failed) FAILED")
        exit(failed == 0 ? 0 : 1)
    }
}
