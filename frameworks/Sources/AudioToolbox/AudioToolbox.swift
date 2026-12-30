// Sound effects. They are silent, because the simulator has no sound output yet.
@_exported import CoreAudioTypes
@_exported import CoreFoundation
@_exported import Foundation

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
nonisolated(unsafe) private var completions: [SystemSoundID: () -> Void] = [:]

@discardableResult
public func AudioServicesCreateSystemSoundID(_ url: CFURL, _ sound: UnsafeMutablePointer<SystemSoundID>) -> Int32 {
    guard FileManager.default.isReadableFile(atPath: (url as URL).path) else {
        sound.pointee = 0
        return kAudioServicesSystemSoundUnspecifiedError
    }
    lock.withLock { sound.pointee = next; next += 1 }
    return kAudioServicesNoError
}

@discardableResult
public func AudioServicesDisposeSystemSoundID(_ sound: SystemSoundID) -> Int32 {
    AudioServicesRemoveSystemSoundCompletion(sound)
    return kAudioServicesNoError
}

public func AudioServicesPlaySystemSound(_ sound: SystemSoundID) { finish(sound, nil) }
public func AudioServicesPlayAlertSound(_ sound: SystemSoundID) { finish(sound, nil) }
public func AudioServicesPlaySystemSoundWithCompletion(_ sound: SystemSoundID, _ completion: (() -> Void)?) { finish(sound, completion) }
public func AudioServicesPlayAlertSoundWithCompletion(_ sound: SystemSoundID, _ completion: (() -> Void)?) { finish(sound, completion) }

@discardableResult
public func AudioServicesAddSystemSoundCompletion(_ sound: SystemSoundID, _ loop: CFRunLoop?, _ mode: CFString?,
                                                  _ routine: @escaping AudioServicesSystemSoundCompletionProc, _ data: UnsafeMutableRawPointer?) -> Int32 {
    lock.withLock { completions[sound] = { routine(sound, data) } }
    return kAudioServicesNoError
}
public func AudioServicesRemoveSystemSoundCompletion(_ sound: SystemSoundID) { lock.withLock { completions[sound] = nil } }

/// A silent sound is over at once.
private func finish(_ sound: SystemSoundID, _ completion: (() -> Void)?) {
    let registered = lock.withLock { completions[sound] }
    guard registered != nil || completion != nil else { return }
    nonisolated(unsafe) let done = { registered?(); completion?() }
    DispatchQueue.main.async { done() }
}
