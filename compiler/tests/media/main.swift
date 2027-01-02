// Each of these names was ambiguous while Swift and Objective-C had their own Core Media.
import Foundation
import AVFoundation
import CoreMedia
import Frames
struct Track { let start: CMTime; let sample: CMSampleBuffer?; let format: CMFormatDescription?; let block: CMBlockBuffer? }
func layout(_ l: inout AudioChannelLayout, _ d: CMAudioFormatDescription?) -> UInt32 { l.mChannelLayoutTag }
func pool(_ p: CVPixelBufferPool?) -> CVPixelBuffer? { nil }
let frame = Frame(position: CMTimeMake(value: 3, timescale: 30))
let sample = frame.copySample()
let track = Track(start: frame.position, sample: sample, format: sample.flatMap { CMSampleBufferGetFormatDescription($0) }, block: sample.flatMap { CMSampleBufferGetDataBuffer($0) })
let time = sample.map { CMSampleBufferGetPresentationTimeStamp($0) } ?? .invalid
precondition(CMTimeCompare(time, track.start) == 0 && track.format != nil && CMBlockBufferGetDataLength(track.block!) == 4)
print("ok   Core Media in a library's header")
