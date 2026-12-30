#import <AVFoundation/AVFoundation.h>
#include <math.h>
#include <stdlib.h>
NSNotificationName const AVAudioEngineConfigurationChangeNotification = @"AVAudioEngineConfigurationChangeNotification";
enum { kFloat = 1, kSigned = 4, kPacked = 8, kNonInterleaved = 32 };  // kAudioFormatFlag…
static BOOL Fail(NSError **e, NSInteger code) { if (e) *e = [NSError errorWithDomain:@"com.apple.coreaudio.avfaudio" code:code userInfo:nil]; return NO; }
enum { kUnsupportedFile = 1954115647, kNoFile = 2003334207, kBadFormat = 1718449215, kEndOfFile = -39 };

// MARK: Formats
@implementation AVAudioFormat { AudioStreamBasicDescription _d; }
- (instancetype)initWithCMAudioFormatDescription:(CMAudioFormatDescriptionRef)f { return [self initWithStreamDescription:CMAudioFormatDescriptionGetStreamBasicDescription(f)]; }
static UInt32 Bytes(AVAudioCommonFormat f) { return f == AVAudioPCMFormatInt16 ? 2 : f == AVAudioPCMFormatFloat64 ? 8 : 4; }
- (instancetype)initWithCommonFormat:(AVAudioCommonFormat)f sampleRate:(double)r channels:(AVAudioChannelCount)n interleaved:(BOOL)i {
  if (!(self = [super init]) || f == AVAudioOtherFormat || f > AVAudioPCMFormatInt32 || !n || r <= 0) return nil;
  UInt32 b = Bytes(f) * (i ? n : 1);
  _commonFormat = f;
  _d = (AudioStreamBasicDescription){ r, kAudioFormatLinearPCM, (f <= AVAudioPCMFormatFloat64 ? kFloat : kSigned) | kPacked | (i ? 0 : kNonInterleaved), b, 1, b, n, Bytes(f) * 8, 0 };
  return self;
}
- (instancetype)initStandardFormatWithSampleRate:(double)r channels:(AVAudioChannelCount)n { return [self initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:r channels:n interleaved:NO]; }
- (instancetype)initWithStreamDescription:(const AudioStreamBasicDescription *)d {
  if (!(self = [super init]) || !d || !d->mChannelsPerFrame) return nil;
  _d = *d;
  if (d->mFormatID == kAudioFormatLinearPCM && !(d->mFormatFlags & 2)) {
    if (d->mFormatFlags & kFloat) _commonFormat = d->mBitsPerChannel == 32 ? AVAudioPCMFormatFloat32 : d->mBitsPerChannel == 64 ? AVAudioPCMFormatFloat64 : AVAudioOtherFormat;
    else if (d->mFormatFlags & kSigned) _commonFormat = d->mBitsPerChannel == 16 ? AVAudioPCMFormatInt16 : d->mBitsPerChannel == 32 ? AVAudioPCMFormatInt32 : AVAudioOtherFormat;
  }
  return self;
}
- (instancetype)initWithSettings:(NSDictionary *)s {
  UInt32 kind = [s[AVFormatIDKey] unsignedIntValue], n = [s[AVNumberOfChannelsKey] unsignedIntValue], bits = [s[AVLinearPCMBitDepthKey] unsignedIntValue] ?: 16;
  double r = [s[AVSampleRateKey] doubleValue];
  if (kind && kind != kAudioFormatLinearPCM) { AudioStreamBasicDescription d = { r, kind, 0, 0, kind == kAudioFormatMPEG4AAC ? 1024 : 0, 0, n, 0, 0 }; return [self initWithStreamDescription:&d]; }
  BOOL f = [s[AVLinearPCMIsFloatKey] boolValue], split = [s[AVLinearPCMIsNonInterleaved] boolValue];
  UInt32 b = bits / 8 * (split ? 1 : n);
  AudioStreamBasicDescription d = { r, kAudioFormatLinearPCM, (f ? kFloat : kSigned) | kPacked | (split ? kNonInterleaved : 0) | ([s[AVLinearPCMIsBigEndianKey] boolValue] ? 2 : 0), b, 1, b, n, bits, 0 };
  return [self initWithStreamDescription:&d];
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (double)sampleRate { return _d.mSampleRate; }
- (AVAudioChannelCount)channelCount { return _d.mChannelsPerFrame; }
- (BOOL)isInterleaved { return !(_d.mFormatFlags & kNonInterleaved); }
- (BOOL)isStandard { return _commonFormat == AVAudioPCMFormatFloat32 && !self.interleaved; }
- (const AudioStreamBasicDescription *)streamDescription { return &_d; }
- (NSDictionary *)settings {
  return @{ AVFormatIDKey: @(_d.mFormatID), AVSampleRateKey: @(_d.mSampleRate), AVNumberOfChannelsKey: @(_d.mChannelsPerFrame), AVLinearPCMBitDepthKey: @(_d.mBitsPerChannel),
            AVLinearPCMIsFloatKey: @((_d.mFormatFlags & kFloat) != 0), AVLinearPCMIsBigEndianKey: @((_d.mFormatFlags & 2) != 0), AVLinearPCMIsNonInterleaved: @(!self.interleaved) };
}
- (BOOL)isEqual:(id)o { return [o isKindOfClass:AVAudioFormat.class] && !memcmp(&_d, [o streamDescription], sizeof _d); }
- (NSUInteger)hash { return (NSUInteger)_d.mSampleRate * 31 + _d.mChannelsPerFrame * 7 + _commonFormat; }
- (NSString *)description { return [NSString stringWithFormat:@"<AVAudioFormat %p: %u ch, %6.0f Hz, format %lu%@>", self, _d.mChannelsPerFrame, _d.mSampleRate, (unsigned long)_commonFormat, self.interleaved ? @", interleaved" : @""]; }
@end

// MARK: Buffers
@interface AVAudioBuffer () { @package AudioBufferList *_list; void **_channels; }
- (instancetype)initWithFormat:(AVAudioFormat *)f buffers:(UInt32)n channels:(UInt32)c bytes:(size_t)bytes;
@end
@implementation AVAudioBuffer
- (instancetype)initWithFormat:(AVAudioFormat *)f buffers:(UInt32)n channels:(UInt32)c bytes:(size_t)bytes {
  if (!(self = [super init])) return nil;
  _format = f;
  _list = calloc(1, sizeof(AudioBufferList) + n * sizeof(AudioBuffer));
  _list->mNumberBuffers = n;
  for (UInt32 i = 0; i < n; i++) _list->mBuffers[i] = (AudioBuffer){ c, (UInt32)bytes, calloc(1, bytes ?: 1) };
  return self;
}
- (const AudioBufferList *)audioBufferList { return _list; }
- (AudioBufferList *)mutableAudioBufferList { return _list; }
- (void)dealloc { if (_list) for (UInt32 i = 0; i < _list->mNumberBuffers; i++) free(_list->mBuffers[i].mData); free(_list); free(_channels); }
@end
@implementation AVAudioPCMBuffer
- (instancetype)initWithPCMFormat:(AVAudioFormat *)f frameCapacity:(AVAudioFrameCount)n {
  const AudioStreamBasicDescription *d = f.streamDescription;
  if (!f || d->mFormatID != kAudioFormatLinearPCM || !d->mBytesPerFrame) return nil;
  UInt32 c = f.channelCount; BOOL i = f.interleaved;
  if (!(self = [super initWithFormat:f buffers:i ? 1 : c channels:i ? c : 1 bytes:(size_t)n * d->mBytesPerFrame])) return nil;
  _frameCapacity = n;
  _channels = calloc(c, sizeof(void *));
  for (UInt32 k = 0; k < c; k++) _channels[k] = i ? (char *)_list->mBuffers[0].mData + k * d->mBitsPerChannel / 8 : _list->mBuffers[k].mData;
  self.frameLength = 0;
  return self;
}
- (void)setFrameLength:(AVAudioFrameCount)n {
  if (n > _frameCapacity) [NSException raise:NSInvalidArgumentException format:@"frameLength %u is more than frameCapacity %u", n, _frameCapacity];
  _frameLength = n;
  for (UInt32 i = 0; i < _list->mNumberBuffers; i++) _list->mBuffers[i].mDataByteSize = n * self.format.streamDescription->mBytesPerFrame;
}
- (NSUInteger)stride { return self.format.interleaved ? self.format.channelCount : 1; }
- (float *const *)floatChannelData { return self.format.commonFormat == AVAudioPCMFormatFloat32 ? (float *const *)_channels : NULL; }
- (int16_t *const *)int16ChannelData { return self.format.commonFormat == AVAudioPCMFormatInt16 ? (int16_t *const *)_channels : NULL; }
- (int32_t *const *)int32ChannelData { return self.format.commonFormat == AVAudioPCMFormatInt32 ? (int32_t *const *)_channels : NULL; }
@end
@implementation AVAudioCompressedBuffer
- (AudioStreamPacketDescription *)packetDescriptions { return NULL; }
- (instancetype)initWithFormat:(AVAudioFormat *)f packetCapacity:(AVAudioPacketCount)n maximumPacketSize:(NSInteger)size {
  if (self = [super initWithFormat:f buffers:1 channels:f.channelCount bytes:n * size]) _packetCapacity = n, _maximumPacketSize = size, _byteCapacity = (uint32_t)(n * size), self.byteLength = 0;
  return self;
}
- (instancetype)initWithFormat:(AVAudioFormat *)f packetCapacity:(AVAudioPacketCount)n { return [self initWithFormat:f packetCapacity:n maximumPacketSize:f.streamDescription->mBytesPerPacket ?: 1]; }
- (void *)data { return _list->mBuffers[0].mData; }
- (void)setByteLength:(uint32_t)n { _byteLength = n; _list->mBuffers[0].mDataByteSize = n; }
@end

// MARK: Conversion
static float Get(AVAudioPCMBuffer *b, UInt32 c, UInt32 i) {
  size_t k = i * b.stride; void *p = b->_channels[c];
  switch (b.format.commonFormat) {
    case AVAudioPCMFormatFloat32: return ((float *)p)[k];
    case AVAudioPCMFormatFloat64: return ((double *)p)[k];
    case AVAudioPCMFormatInt16: return ((int16_t *)p)[k] / 32768.0f;
    default: return ((int32_t *)p)[k] / 2147483648.0f;
  }
}
static void Put(AVAudioPCMBuffer *b, UInt32 c, UInt32 i, float v) {
  size_t k = i * b.stride; void *p = b->_channels[c];
  switch (b.format.commonFormat) {
    case AVAudioPCMFormatFloat32: ((float *)p)[k] = v; break;
    case AVAudioPCMFormatFloat64: ((double *)p)[k] = v; break;
    case AVAudioPCMFormatInt16: ((int16_t *)p)[k] = lrintf(fmaxf(-32768, fminf(32767, v * 32768))); break;
    default: ((int32_t *)p)[k] = (int32_t)llrint(fmax(-2147483648.0, fmin(2147483647.0, v * 2147483648.0)));
  }
}
@implementation AVAudioConverter {
  NSMutableData *_waiting;  // frames of the input not yet used, as floats, with the channels of the output
  double _at;               // where the next output frame lies in them
  BOOL _ended;
}
- (NSInteger)maximumOutputPacketSize { return _outputFormat.streamDescription->mBytesPerPacket; }
- (instancetype)initFromFormat:(AVAudioFormat *)a toFormat:(AVAudioFormat *)b {
  if (!(self = [super init]) || !a.commonFormat || !b.commonFormat) return nil;
  _inputFormat = a; _outputFormat = b; _sampleRateConverterQuality = 64;
  [self reset];
  return self;
}
- (void)reset { _waiting = [NSMutableData new]; _at = 0; _ended = NO; }
- (void)take:(AVAudioPCMBuffer *)in {
  UInt32 n = in.frameLength, from = _inputFormat.channelCount, to = _outputFormat.channelCount;
  NSUInteger old = _waiting.length;
  _waiting.length = old + (NSUInteger)n * to * sizeof(float);
  float *out = (float *)((char *)_waiting.mutableBytes + old);
  for (UInt32 i = 0; i < n; i++) for (UInt32 c = 0; c < to; c++) {
    float v = 0;
    if (_downmix && to == 1 && from > 1) { for (UInt32 k = 0; k < from; k++) v += Get(in, k, i) / from; }
    else if (c < from || from == 1) v = Get(in, from == 1 ? 0 : c, i);
    out[i * to + c] = v;
  }
}
- (void)fill:(AVAudioPCMBuffer *)out {
  UInt32 n = _outputFormat.channelCount, k = out.frameLength;
  double step = _inputFormat.sampleRate / _outputFormat.sampleRate;
  NSUInteger have = _waiting.length / sizeof(float) / n;
  const float *in = _waiting.bytes;
  for (; k < out.frameCapacity; _at += step) {
    NSUInteger i = (NSUInteger)_at; float f = _at - i;
    if (i >= have || (f > 0 && i + 1 >= have && !_ended)) break;
    NSUInteger j = MIN(i + 1, have - 1);
    if (out.frameLength <= k) out.frameLength = k + 1;
    for (UInt32 c = 0; c < n; c++) Put(out, c, k, f > 0 ? in[i * n + c] * (1 - f) + in[j * n + c] * f : in[i * n + c]);
    k++;
  }
  NSUInteger used = MIN((NSUInteger)_at, have);
  [_waiting replaceBytesInRange:NSMakeRange(0, used * n * sizeof(float)) withBytes:NULL length:0];
  _at -= used;
}
- (BOOL)convertToBuffer:(AVAudioPCMBuffer *)out fromBuffer:(const AVAudioPCMBuffer *)input error:(NSError **)e {
  AVAudioPCMBuffer *in = (AVAudioPCMBuffer *)input;
  if (_inputFormat.sampleRate != _outputFormat.sampleRate || out.frameCapacity < in.frameLength || ![in.format isEqual:_inputFormat] || ![out.format isEqual:_outputFormat]) return Fail(e, -50);
  [self reset]; [self take:in];
  out.frameLength = 0;
  [self fill:out];
  return YES;
}
- (AVAudioConverterOutputStatus)convertToBuffer:(AVAudioBuffer *)buffer error:(NSError **)e withInputFromBlock:(NS_NOESCAPE AVAudioConverterInputBlock)more {
  AVAudioPCMBuffer *out = (id)buffer;
  if (![out isKindOfClass:AVAudioPCMBuffer.class] || ![out.format isEqual:_outputFormat]) { Fail(e, -50); return AVAudioConverterOutputStatus_Error; }
  out.frameLength = 0;
  BOOL dry = NO;
  while (1) {
    [self fill:out];
    if (out.frameLength == out.frameCapacity) return AVAudioConverterOutputStatus_HaveData;
    if (_ended) return out.frameLength ? AVAudioConverterOutputStatus_HaveData : AVAudioConverterOutputStatus_EndOfStream;
    if (dry) return AVAudioConverterOutputStatus_InputRanDry;
    AVAudioConverterInputStatus s = AVAudioConverterInputStatus_NoDataNow;
    AVAudioPacketCount want = ceil((out.frameCapacity - out.frameLength) * _inputFormat.sampleRate / _outputFormat.sampleRate);
    AVAudioPCMBuffer *in = (id)more(want, &s);
    if (s == AVAudioConverterInputStatus_EndOfStream) _ended = YES;
    else if (s == AVAudioConverterInputStatus_NoDataNow || !in.frameLength) dry = YES;
    else if (![in.format isEqual:_inputFormat]) { Fail(e, -50); return AVAudioConverterOutputStatus_Error; }
    else [self take:in];
  }
}
@end

// MARK: Files
static UInt32 LE32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (UInt32)p[3] << 24; }
static UInt32 LE16(const uint8_t *p) { return p[0] | p[1] << 8; }
@implementation AVAudioFile { NSData *_bytes; const uint8_t *_samples; FILE *_out; UInt32 _bits, _frame; BOOL _float; }
/// Finds the samples of a WAVE file.
- (BOOL)parse:(NSData *)d {
  const uint8_t *p = d.bytes; NSUInteger n = d.length;
  if (n < 12 || memcmp(p, "RIFF", 4) || memcmp(p + 8, "WAVE", 4)) return NO;
  UInt32 kind = 0, channels = 0, rate = 0;
  for (NSUInteger at = 12; at + 8 <= n;) {
    NSUInteger size = LE32(p + at + 4), body = at + 8, there = MIN(size, n - body);
    if (!memcmp(p + at, "fmt ", 4) && there >= 16) {
      kind = LE16(p + body); channels = LE16(p + body + 2); rate = LE32(p + body + 4); _bits = LE16(p + body + 14);
      if (kind == 0xFFFE && there >= 26) kind = LE16(p + body + 24);
    } else if (!memcmp(p + at, "data", 4) && kind) {
      _float = kind == 3;
      if (!channels || !rate || !(_float ? _bits == 32 || _bits == 64 : kind == 1 && (_bits == 8 || _bits == 16 || _bits == 24 || _bits == 32))) return NO;
      _frame = channels * _bits / 8; _bytes = d; _samples = p + body; _length = there / _frame;
      AudioStreamBasicDescription s = { rate, kAudioFormatLinearPCM, (_float ? kFloat : _bits == 8 ? 0 : kSigned) | kPacked, _frame, 1, _frame, channels, _bits, 0 };
      _fileFormat = [[AVAudioFormat alloc] initWithStreamDescription:&s];
      return YES;
    }
    at = body + size + (size & 1);
  }
  return NO;
}
- (instancetype)initWithBytes:(NSData *)d { return (self = [super init]) && [self parse:d] ? self : nil; }
- (instancetype)initForReading:(NSURL *)u error:(NSError **)e { return [self initForReading:u commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:e]; }
- (instancetype)initForReading:(NSURL *)u commonFormat:(AVAudioCommonFormat)f interleaved:(BOOL)i error:(NSError **)e {
  if (!(self = [super init])) return nil;
  NSData *d = [NSData dataWithContentsOfURL:u];
  if (!d || ![self parse:d]) { Fail(e, d ? kUnsupportedFile : kNoFile); return nil; }
  _url = u;
  _processingFormat = [[AVAudioFormat alloc] initWithCommonFormat:f sampleRate:_fileFormat.sampleRate channels:_fileFormat.channelCount interleaved:i];
  return self;
}
- (instancetype)initForWriting:(NSURL *)u settings:(NSDictionary *)s error:(NSError **)e { return [self initForWriting:u settings:s commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:e]; }
- (instancetype)initForWriting:(NSURL *)u settings:(NSDictionary *)s commonFormat:(AVAudioCommonFormat)f interleaved:(BOOL)i error:(NSError **)e {
  if (!(self = [super init])) return nil;
  NSMutableDictionary *whole = [s mutableCopy];
  [whole removeObjectForKey:AVLinearPCMIsNonInterleaved];
  _fileFormat = [[AVAudioFormat alloc] initWithSettings:whole];
  if (_fileFormat.commonFormat == AVAudioOtherFormat || _fileFormat.sampleRate <= 0 || !(_processingFormat = [[AVAudioFormat alloc] initWithCommonFormat:f sampleRate:_fileFormat.sampleRate channels:_fileFormat.channelCount interleaved:i])) { Fail(e, kBadFormat); return nil; }
  if (!(_out = fopen(u.path.fileSystemRepresentation, "wb"))) { Fail(e, kNoFile); return nil; }
  _url = u; _bits = _fileFormat.streamDescription->mBitsPerChannel; _frame = _fileFormat.streamDescription->mBytesPerFrame; _float = _fileFormat.commonFormat <= AVAudioPCMFormatFloat64;
  [self head];
  return self;
}
- (void)head {
  UInt32 data = (UInt32)_length * _frame, c = _fileFormat.channelCount, rate = _fileFormat.sampleRate;
  uint8_t h[44] = "RIFF    WAVEfmt ";
#define P(at, v, n) for (int i = 0; i < n; i++) h[at + i] = (UInt32)(v) >> (8 * i)
  P(4, 36 + data, 4); P(16, 16, 4); P(20, _float ? 3 : 1, 2); P(22, c, 2); P(24, rate, 4); P(28, rate * _frame, 4); P(32, _frame, 2); P(34, _bits, 2);
  memcpy(h + 36, "data", 4); P(40, data, 4);
#undef P
  fseek(_out, 0, SEEK_SET); fwrite(h, 1, 44, _out); fseek(_out, 0, SEEK_END); fflush(_out);
}
- (void)dealloc { if (_out) fclose(_out); }
- (BOOL)readIntoBuffer:(AVAudioPCMBuffer *)b error:(NSError **)e { return [self readIntoBuffer:b frameCount:b.frameCapacity error:e]; }
- (BOOL)readIntoBuffer:(AVAudioPCMBuffer *)b frameCount:(AVAudioFrameCount)want error:(NSError **)e {
  if (!_samples || ![b.format isEqual:_processingFormat]) return Fail(e, -50);
  b.frameLength = 0;
  if (_framePosition >= _length) return Fail(e, kEndOfFile);
  UInt32 n = MIN(MIN((int64_t)want, (int64_t)b.frameCapacity), _length - _framePosition), channels = _fileFormat.channelCount, w = _bits / 8;
  b.frameLength = n;
  for (UInt32 i = 0; i < n; i++) for (UInt32 c = 0; c < channels; c++) {
    const uint8_t *p = _samples + (_framePosition + i) * _frame + c * w;
    float v; double wide;
    if (_float && w == 4) memcpy(&v, p, 4);
    else if (_float) memcpy(&wide, p, 8), v = wide;
    else if (w == 1) v = (p[0] - 128) / 128.0f;
    else if (w == 2) v = (int16_t)LE16(p) / 32768.0f;
    else if (w == 3) v = (int32_t)((UInt32)p[0] << 8 | p[1] << 16 | (UInt32)p[2] << 24) / 2147483648.0f;
    else v = (int32_t)LE32(p) / 2147483648.0f;
    Put(b, c, i, v);
  }
  _framePosition += n;
  return YES;
}
- (BOOL)writeFromBuffer:(const AVAudioPCMBuffer *)buffer error:(NSError **)e {
  AVAudioPCMBuffer *b = (AVAudioPCMBuffer *)buffer;
  if (!_out || ![b.format isEqual:_processingFormat]) return Fail(e, -50);
  AVAudioFormat *f = [[AVAudioFormat alloc] initWithCommonFormat:_fileFormat.commonFormat sampleRate:_fileFormat.sampleRate channels:_fileFormat.channelCount interleaved:YES];
  AVAudioPCMBuffer *t = [[AVAudioPCMBuffer alloc] initWithPCMFormat:f frameCapacity:b.frameLength];
  t.frameLength = b.frameLength;
  for (UInt32 i = 0; i < b.frameLength; i++) for (UInt32 c = 0; c < f.channelCount; c++) Put(t, c, i, Get(b, c, i));
  if (fwrite(t->_list->mBuffers[0].mData, _frame, b.frameLength, _out) != b.frameLength) return Fail(e, -34);
  _length += b.frameLength; _framePosition = _length;
  [self head];
  return YES;
}
@end

// MARK: Player
@implementation AVAudioPlayer { AVAudioFile *_file; NSTimeInterval _from; NSDate *_since; NSUInteger _turn; }
- (instancetype)initWithContentsOfURL:(NSURL *)u error:(NSError **)e { return [self initWithContentsOfURL:u fileTypeHint:nil error:e]; }
- (instancetype)initWithContentsOfURL:(NSURL *)u fileTypeHint:(NSString *)h error:(NSError **)e {
  NSData *d = [NSData dataWithContentsOfURL:u];
  if (!d) { Fail(e, kNoFile); return nil; }
  if (self = [self initWithData:d fileTypeHint:h error:e]) _url = u, _data = nil;
  return self;
}
- (instancetype)initWithData:(NSData *)d error:(NSError **)e { return [self initWithData:d fileTypeHint:nil error:e]; }
- (instancetype)initWithData:(NSData *)d fileTypeHint:(NSString *)h error:(NSError **)e {
  if (!(self = [super init])) return nil;
  if (!d.length) { Fail(e, kUnsupportedFile); return nil; }
  _data = d; _volume = _rate = 1;
  _file = [[AVAudioFile alloc] initWithBytes:d];
  _duration = _file ? _file.length / _file.fileFormat.sampleRate : 0;
  _numberOfChannels = _file ? _file.fileFormat.channelCount : 2;
  return self;
}
- (NSTimeInterval)deviceCurrentTime { return NSProcessInfo.processInfo.systemUptime; }
- (double)speed { return _enableRate && _rate > 0 ? _rate : 1; }
- (NSTimeInterval)currentTime {
  if (!_playing) return _from;
  NSTimeInterval t = _from - _since.timeIntervalSinceNow * self.speed;
  return _duration > 0 ? fmod(t, _duration) : 0;
}
- (void)setCurrentTime:(NSTimeInterval)t { _from = MAX(0, MIN(t, _duration)); if (_playing) [self go]; }
- (void)go {
  _since = [NSDate date];
  NSUInteger turn = ++_turn;
  if (_numberOfLoops < 0) return;
  __weak AVAudioPlayer *weak = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((_duration * (_numberOfLoops + 1) - _from) / self.speed * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [weak finish:turn]; });
}
- (void)finish:(NSUInteger)turn {
  if (turn != _turn || !_playing) return;
  _playing = NO; _from = 0;
  if ([_delegate respondsToSelector:@selector(audioPlayerDidFinishPlaying:successfully:)]) [_delegate audioPlayerDidFinishPlaying:self successfully:YES];
}
- (BOOL)prepareToPlay { return YES; }
- (BOOL)play { if (!_playing) { _playing = YES; [self go]; } return YES; }
- (void)pause { if (_playing) { _from = self.currentTime; _playing = NO; _turn++; } }
- (void)stop { [self pause]; }
- (void)setVolume:(float)v fadeDuration:(NSTimeInterval)d { _volume = v; }
- (void)updateMeters {}
- (float)averagePowerForChannel:(NSUInteger)c { return -160; }
- (float)peakPowerForChannel:(NSUInteger)c { return -160; }
@end

// MARK: Engine
@implementation AVAudioTime
- (instancetype)initWithSampleTime:(AVAudioFramePosition)t atRate:(double)r { if (self = [super init]) _sampleTime = t, _sampleRate = r; return self; }
- (BOOL)isSampleTimeValid { return YES; }
@end
@interface AVAudioNode ()
@property(nonatomic, readwrite, weak) AVAudioEngine *engine;
@end
@implementation AVAudioNode
- (NSUInteger)numberOfInputs { return 1; }
- (NSUInteger)numberOfOutputs { return 1; }
- (AVAudioFormat *)inputFormatForBus:(AVAudioNodeBus)b { return [self outputFormatForBus:b]; }
- (AVAudioFormat *)outputFormatForBus:(AVAudioNodeBus)b { return [[AVAudioFormat alloc] initStandardFormatWithSampleRate:48000 channels:[self isKindOfClass:AVAudioInputNode.class] ? 1 : 2]; }
- (void)installTapOnBus:(AVAudioNodeBus)b bufferSize:(AVAudioFrameCount)n format:(AVAudioFormat *)f block:(AVAudioNodeTapBlock)t {}
- (void)removeTapOnBus:(AVAudioNodeBus)b {}
- (void)reset {}
@end
@implementation AVAudioMixerNode
- (instancetype)init { if (self = [super init]) _outputVolume = _volume = 1; return self; }
@end
@implementation AVAudioIONode
- (NSTimeInterval)presentationLatency { return 0; }
- (BOOL)setVoiceProcessingEnabled:(BOOL)on error:(NSError **)e { _voiceProcessingEnabled = on; return YES; }
@end
@implementation AVAudioInputNode @end
@implementation AVAudioOutputNode @end
@implementation AVAudioPlayerNode { NSMutableArray *_queue; NSUInteger _turn; }  // pairs of seconds and a completion block
- (instancetype)init { if (self = [super init]) _queue = [NSMutableArray new], _volume = 1; return self; }
- (void)add:(NSTimeInterval)seconds done:(dispatch_block_t)done { @synchronized(self) { [_queue addObject:@[ @(seconds), (id)[done copy] ?: (id)^{} ]]; if (_playing && _queue.count == 1) [self next]; } }
- (void)next {
  NSArray *one = _queue.firstObject; NSUInteger turn = ++_turn;
  if (!one) return;
  __weak AVAudioPlayerNode *weak = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)([one[0] doubleValue] * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{ [weak ended:turn]; });
}
- (void)ended:(NSUInteger)turn {
  dispatch_block_t done;
  @synchronized(self) {
    if (turn != _turn || !_playing) return;
    done = _queue[0][1]; [_queue removeObjectAtIndex:0]; [self next];
  }
  done();
}
- (void)scheduleBuffer:(AVAudioPCMBuffer *)b completionHandler:(dispatch_block_t)done { [self scheduleBuffer:b atTime:nil options:0 completionHandler:done]; }
- (void)scheduleBuffer:(AVAudioPCMBuffer *)b atTime:(AVAudioTime *)t options:(AVAudioPlayerNodeBufferOptions)o completionHandler:(dispatch_block_t)done {
  [self add:o & AVAudioPlayerNodeBufferLoops ? 1e8 : b.frameLength / b.format.sampleRate done:done];
}
- (void)scheduleFile:(AVAudioFile *)f atTime:(AVAudioTime *)t completionHandler:(dispatch_block_t)done { [self add:f.length / f.fileFormat.sampleRate done:done]; }
- (void)play { @synchronized(self) { if (!_playing) { _playing = YES; [self next]; } } }
- (void)playAtTime:(AVAudioTime *)t { [self play]; }
- (void)pause { @synchronized(self) { _playing = NO; _turn++; } }
- (void)stop {
  NSArray *left;
  @synchronized(self) { _playing = NO; _turn++; left = [_queue copy]; [_queue removeAllObjects]; }
  for (NSArray *one in left) ((dispatch_block_t)one[1])();
}
@end
@implementation AVAudioEngine { NSMutableSet *_nodes; }
- (instancetype)init {
  if (!(self = [super init])) return nil;
  _nodes = [NSMutableSet new];
  _mainMixerNode = [AVAudioMixerNode new]; _inputNode = [AVAudioInputNode new]; _outputNode = [AVAudioOutputNode new];
  _mainMixerNode.engine = _inputNode.engine = _outputNode.engine = self;
  return self;
}
- (NSSet *)attachedNodes { return [_nodes copy]; }
- (void)attachNode:(AVAudioNode *)n { [_nodes addObject:n]; n.engine = self; }
- (void)detachNode:(AVAudioNode *)n { [_nodes removeObject:n]; n.engine = nil; }
- (void)connect:(AVAudioNode *)a to:(AVAudioNode *)b format:(AVAudioFormat *)f {}
- (void)connect:(AVAudioNode *)a to:(AVAudioNode *)b fromBus:(AVAudioNodeBus)x toBus:(AVAudioNodeBus)y format:(AVAudioFormat *)f {}
- (void)disconnectNodeInput:(AVAudioNode *)n {}
- (void)disconnectNodeOutput:(AVAudioNode *)n {}
- (void)prepare {}
- (BOOL)startAndReturnError:(NSError **)e { _running = YES; return YES; }
- (void)pause { _running = NO; }
- (void)stop { _running = NO; }
- (void)reset {}
@end
