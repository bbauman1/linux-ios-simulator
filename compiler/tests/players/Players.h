// An app's player in Objective-C, with its own kinds of AVPlayer and AVPlayerItem.
#import <AVFAudio/AVFAudio.h>
#import <AVFoundation/AVFoundation.h>
#import <AVFoundation/AVPlayer.h>
NS_ASSUME_NONNULL_BEGIN
@interface CountingPlayer : AVPlayer
@property (nonatomic, readonly) NSInteger plays;
@end
@interface Jukebox : NSObject <AVAudioPlayerDelegate>
@property (nonatomic, strong, readonly) CountingPlayer *film;
@property (nonatomic, strong, readonly, nullable) AVAudioPlayer *song;
@property (nonatomic, readonly) NSInteger finished;
@property (nonatomic, readonly) NSMutableArray<NSString *> *seen;
- (instancetype)initWithSong:(NSURL *)song film:(NSURL *)film;
- (void)playSong;
- (void)playFilm;
/// How loud a tone is that an engine with an equalizer makes.
- (float)renderEngine;
@end
NS_ASSUME_NONNULL_END
