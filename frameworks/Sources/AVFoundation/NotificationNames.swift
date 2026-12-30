import Foundation
import CoreGraphics
import CoreMedia

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
}

public typealias AVAssetImageGeneratorCompletionHandler = (CMTime, CGImage?, CMTime, AVAssetImageGenerator.Result, (any Error)?) -> Void
public typealias AVAudioPlayerNodeCompletionHandler = (AVAudioPlayerNodeCompletionCallbackType) -> Void
extension AVSpeechSynthesizer { public typealias MarkerCallback = ([AVSpeechSynthesisMarker]) -> Void }
