// Sound effects. Vibrating is silent.
@_exported import CoreAudioTypes
@_exported import CoreFoundation
@_exported import Foundation
internal import SimSound

public typealias SystemSoundID = UInt32
public typealias AudioServicesPropertyID = UInt32
public typealias AudioServicesSystemSoundCompletionProc = @convention(c) (SystemSoundID, UnsafeMutableRawPointer?) -> Void

public let kSystemSoundID_Vibrate: SystemSoundID = 4095
public let kAudioServicesNoError: Int32 = 0
public let kAudioServicesUnsupportedPropertyError: Int32 = 0x7074_793F  // 'pty?'
public let kAudioServicesBadPropertySizeError: Int32 = 0x2173_697A  // '!siz'
public let kAudioServicesBadSpecifierSizeError: Int32 = 0x2173_7063  // '!spc'
public let kAudioServicesSystemSoundUnspecifiedError: Int32 = -1500
public let kAudioServicesSystemSoundClientTimedOutError: Int32 = -1501

private let lock = NSLock()
nonisolated(unsafe) private var next: SystemSoundID = 4096
nonisolated(unsafe) private var files: [SystemSoundID: Effect] = [:]
nonisolated(unsafe) private var completions: [SystemSoundID: () -> Void] = [:]

/// One sound on its way. It keeps itself until it has been heard.
private final class Effect: @unchecked Sendable {
    private let path: String
    private var player: OpaquePointer?, voice: OpaquePointer?, samples: [Float] = [], at = 0, done: (() -> Void)?
    init(_ path: String) { self.path = path }
    var copy: Effect { Effect(path) }
    deinit { simsound_player_close(player) }
    /// Reads the file, so that the sound is heard at once later.
    func prepare() { player = simsound_player_open(path); simsound_player_prepare(player, 0) }

    func play(_ done: @escaping () -> Void) {
        self.done = done; player = simsound_player_open(path)
        simsound_player_on_end(player, { Unmanaged<Effect>.fromOpaque($0!).takeRetainedValue().finish() }, Unmanaged.passRetained(self).toOpaque())
        simsound_player_play(player, 0, 1, 0)
    }
    /// The system's own sounds are Apple's, so ours are only of the same kind: a tick for keys, two soft notes for the others.
    func play(system sound: SystemSoundID, _ done: @escaping () -> Void) {
        self.done = done
        let rate = Float(SIMSOUND_RATE), keys: ClosedRange<SystemSoundID> = 1100...1110
        func note(_ hertz: Float, from start: Float, for seconds: Float, _ volume: Float) {
            let first = Int(start * rate), count = Int(seconds * rate)
            if samples.count < first + count { samples += [Float](repeating: 0, count: first + count - samples.count) }
            for i in 0..<count { samples[first + i] += volume * sinf(2 * .pi * hertz * Float(i) / rate) * expf(-6 * Float(i) / Float(count)) * min(1, Float(i) / 48) }
        }
        if keys.contains(sound) { note(1900, from: 0, for: 0.03, 0.2) } else { note(880, from: 0, for: 0.35, 0.2); note(1174.7, from: 0.12, for: 0.45, 0.2) }
        simsound_note("system sound \(sound)")
        simsound_voice_start({ context, out, frames, _ in
            let effect = Unmanaged<Effect>.fromOpaque(context!).takeUnretainedValue()
            guard effect.at < effect.samples.count else { return effect.over() }
            for i in 0..<min(Int(frames), effect.samples.count - effect.at) { out![i * 2] = effect.samples[effect.at + i]; out![i * 2 + 1] = effect.samples[effect.at + i] }
            effect.at += Int(frames)
        }, Unmanaged.passRetained(self).toOpaque()).map { started in lock.withLock { voice = started } }
    }
    private func over() {
        guard let voice = lock.withLock({ defer { self.voice = nil }; return self.voice }) else { return }  // not told yet
        simsound_voice_stop(voice); Unmanaged.passUnretained(self).release(); finish()
    }
    /// Called on the mixer's thread, which a player can't be closed on while it is playing.
    private func finish() { DispatchQueue.main.async { [self] in done?(); done = nil } }
}

@discardableResult
public func AudioServicesCreateSystemSoundID(_ url: CFURL, _ sound: UnsafeMutablePointer<SystemSoundID>) -> Int32 {
    guard FileManager.default.isReadableFile(atPath: (url as URL).path) else {
        sound.pointee = 0
        return kAudioServicesSystemSoundUnspecifiedError
    }
    let effect = Effect((url as URL).path); effect.prepare()
    lock.withLock { sound.pointee = next; files[next] = effect; next += 1 }
    return kAudioServicesNoError
}

@discardableResult
public func AudioServicesDisposeSystemSoundID(_ sound: SystemSoundID) -> Int32 {
    AudioServicesRemoveSystemSoundCompletion(sound)
    _ = lock.withLock { files.removeValue(forKey: sound) }
    return kAudioServicesNoError
}

public func AudioServicesPlaySystemSound(_ sound: SystemSoundID) { play(sound, nil) }
public func AudioServicesPlayAlertSound(_ sound: SystemSoundID) { play(sound, nil) }
public func AudioServicesPlaySystemSoundWithCompletion(_ sound: SystemSoundID, _ completion: (() -> Void)?) { play(sound, completion) }
public func AudioServicesPlayAlertSoundWithCompletion(_ sound: SystemSoundID, _ completion: (() -> Void)?) { play(sound, completion) }

@discardableResult
public func AudioServicesAddSystemSoundCompletion(_ sound: SystemSoundID, _ loop: CFRunLoop?, _ mode: CFString?,
                                                  _ routine: @escaping AudioServicesSystemSoundCompletionProc, _ data: UnsafeMutableRawPointer?) -> Int32 {
    lock.withLock { completions[sound] = { routine(sound, data) } }
    return kAudioServicesNoError
}
public func AudioServicesRemoveSystemSoundCompletion(_ sound: SystemSoundID) { lock.withLock { completions[sound] = nil } }

private func play(_ sound: SystemSoundID, _ completion: (() -> Void)?) {
    nonisolated(unsafe) let done = { let registered = lock.withLock { completions[sound] }; registered?(); completion?() }
    if let file = lock.withLock({ files[sound] }) { file.copy.play(done) }
    else if (1000..<kSystemSoundID_Vibrate).contains(sound), !(1519...1521).contains(sound) { Effect("").play(system: sound, done) }
    else { DispatchQueue.main.async { done() } }  // vibrates, or is unknown
}
