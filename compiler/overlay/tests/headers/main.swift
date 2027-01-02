// An app with a bridging header. Only compiled, by scripts/check-objc-compiler.sh: each name has to be there, and only once.
import AVFoundation
import Darwin
import Foundation
import UIKit
let sound: AudioFormatID = kAudioFormatLinearPCM
let picture = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
let now = CMClockGetTime(CMClockGetHostTimeClock()), t = CMTimeMake(value: 3, timescale: 2)
let kind = CMFormatDescriptionGetMediaType, lock = CVPixelBufferLockBaseAddress
func later(_ o: Old) -> CMTime { CMTimeAdd(o.after(t), t) }
print(sound, picture, now.timescale > 0, t.seconds, mach_absolute_time() > 0, UIColor.red)
