#import "Players.h"
@implementation CountingPlayer
- (void)play { _plays++; [super play]; }
@end
@implementation Jukebox
- (instancetype)initWithSong:(NSURL *)song film:(NSURL *)film {
  if (!(self = [super init])) return nil;
  _seen = [NSMutableArray new]; NSError *error;
  [AVAudioSession.sharedInstance setCategory:AVAudioSessionCategoryPlayback error:&error]; [AVAudioSession.sharedInstance setActive:YES error:&error];
  _song = [[AVAudioPlayer alloc] initWithContentsOfURL:song error:&error]; _song.delegate = self;
  _film = [CountingPlayer playerWithURL:film]; [_film.currentItem addObserver:self forKeyPath:@"status" options:NSKeyValueObservingOptionNew context:NULL];
  __weak Jukebox *me = self;
  [_film addPeriodicTimeObserverForInterval:CMTimeMakeWithSeconds(0.1, 600) queue:dispatch_get_main_queue() usingBlock:^(CMTime t) { if (CMTimeGetSeconds(t) > 0.2 && ![me.seen containsObject:@"time"]) [me.seen addObject:@"time"]; }];
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(ended:) name:AVPlayerItemDidPlayToEndTimeNotification object:_film.currentItem];
  return self;
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
  if ([object status] == AVPlayerItemStatusReadyToPlay && ![_seen containsObject:@"ready"]) [_seen addObject:@"ready"];
}
- (void)ended:(NSNotification *)n { [_seen addObject:@"ended"]; }
- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag { if (player == _song && flag) _finished++; }
- (void)playSong { [_song prepareToPlay]; [_song play]; }
- (void)playFilm { [_film play]; }
- (float)renderEngine {
  AVAudioEngine *engine = [AVAudioEngine new]; AVAudioPlayerNode *node = [AVAudioPlayerNode new]; AVAudioUnitEQ *eq = [[AVAudioUnitEQ alloc] initWithNumberOfBands:1];
  AVAudioFormat *format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:44100 channels:1]; NSError *error;
  AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:4096]; buffer.frameLength = 4096;
  for (int i = 0; i < 4096; i++) buffer.floatChannelData[0][i] = 0.25f * sinf(2 * M_PI * 441 * i / 44100);
  eq.globalGain = 6; [engine attachNode:node]; [engine attachNode:eq]; [engine connect:node to:eq format:format]; [engine connect:eq to:engine.mainMixerNode format:format];
  if (![engine enableManualRenderingMode:AVAudioEngineManualRenderingModeOffline format:format maximumFrameCount:4096 error:&error] || ![engine startAndReturnError:&error]) { NSLog(@"%@", error); return -1; }
  [node scheduleBuffer:buffer completionHandler:nil]; [node play];
  AVAudioPCMBuffer *out = [[AVAudioPCMBuffer alloc] initWithPCMFormat:engine.manualRenderingFormat frameCapacity:4096]; [engine renderOffline:4096 toBuffer:out error:&error];
  float top = 0; for (AVAudioFrameCount i = 2048; i < out.frameLength; i++) top = MAX(top, fabsf(out.floatChannelData[0][i]));
  return top;
}
@end
