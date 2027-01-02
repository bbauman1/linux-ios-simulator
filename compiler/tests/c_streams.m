// What old sound libraries load with: HTTP streams, run loops, data without a copy and Accelerate, all from C. Run by swift.sh.
#import <Foundation/Foundation.h>
#import <CFNetwork/CFNetwork.h>
#import <Accelerate/Accelerate.h>
#import <AudioToolbox/AudioToolbox.h>
#include <arpa/inet.h>
#include <math.h>
#include <pthread.h>
#include <sys/socket.h>
static int failed, passed;
#define CHECK(what, ok) do { if (ok) passed++; else { failed++; printf("FAILED %s (line %d)\n", what, __LINE__); } } while (0)

// Answers one request at a time with its own first line and headers, then 100,000 bytes
static int server; static char request[4096];
static void *serve(void *unused) {
  for (;;) {
    int c = accept(server, NULL, NULL); if (c < 0) return NULL;
    size_t n = 0; ssize_t got; memset(request, 0, sizeof request);
    while (n < sizeof request - 1 && !strstr(request, "\r\n\r\n") && (got = read(c, request + n, sizeof request - 1 - n)) > 0) n += got;
    const char *head = "HTTP/1.1 206 Partial Content\r\nContent-Type: audio/mpeg\r\nicy-name: Test\r\nContent-Length: 100000\r\nConnection: close\r\n\r\n";
    write(c, head, strlen(head)); char part[1000];
    for (int i = 0; i < 100; i++) { memset(part, i, sizeof part); write(c, part, sizeof part); if (i == 50) usleep(50000); }
    close(c);
  }
}
static int opened, ended, wrong; static NSUInteger total; static BOOL order = YES; static int status; static NSString *type;
static void event(CFReadStreamRef stream, CFStreamEventType kind, void *user) {
  if (user != &total) wrong++;
  if (kind == kCFStreamEventOpenCompleted) opened++;
  if (kind == kCFStreamEventErrorOccurred) { wrong++; CFRunLoopStop(CFRunLoopGetCurrent()); }
  if (kind == kCFStreamEventEndEncountered) { ended++; CFRunLoopStop(CFRunLoopGetCurrent()); }
  if (kind != kCFStreamEventHasBytesAvailable) return;
  if (!status) {
    CFHTTPMessageRef answer = (CFHTTPMessageRef)CFReadStreamCopyProperty(stream, kCFStreamPropertyHTTPResponseHeader);
    status = (int)CFHTTPMessageGetResponseStatusCode(answer); type = CFBridgingRelease(CFHTTPMessageCopyHeaderFieldValue(answer, CFSTR("Content-Type"))); CFRelease(answer);
  }
  UInt8 bytes[3000]; CFIndex n = CFReadStreamRead(stream, bytes, sizeof bytes);
  for (CFIndex i = 0; i < n; i++) if (bytes[i] != (total + i) / 1000) order = NO;
  if (n > 0) total += n;
}
static int fired; static void tick(CFRunLoopTimerRef timer, void *user) { fired++; CFRunLoopStop(CFRunLoopGetCurrent()); }
static int freed; static void release(void *p, void *info) { freed++; free(p); }

int main(void) { @autoreleasepool {
  setvbuf(stdout, NULL, _IONBF, 0);
  struct sockaddr_in a = { .sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK) }; socklen_t size = sizeof a; pthread_t thread;
  server = socket(AF_INET, SOCK_STREAM, 0); bind(server, (struct sockaddr *)&a, size); listen(server, 4); getsockname(server, (struct sockaddr *)&a, &size); pthread_create(&thread, NULL, serve, NULL);
  NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"http://127.0.0.1:%d/song.mp3", ntohs(a.sin_port)]];

  CFHTTPMessageRef message = CFHTTPMessageCreateRequest(NULL, CFSTR("GET"), (__bridge CFURLRef)url, kCFHTTPVersion1_1);
  CFHTTPMessageSetHeaderFieldValue(message, CFSTR("Range"), CFSTR("bytes=500-"));
  CFReadStreamRef stream = CFReadStreamCreateForHTTPRequest(NULL, message); CFRelease(message);
  CFReadStreamSetProperty(stream, kCFStreamPropertyHTTPShouldAutoredirect, kCFBooleanTrue);
  CFStreamClientContext context = { 0, &total };
  CHECK("a client", CFReadStreamSetClient(stream, kCFStreamEventOpenCompleted | kCFStreamEventHasBytesAvailable | kCFStreamEventEndEncountered | kCFStreamEventErrorOccurred, event, &context));
  CFReadStreamScheduleWithRunLoop(stream, CFRunLoopGetCurrent(), kCFRunLoopCommonModes);
  CHECK("opens", CFReadStreamOpen(stream));
  CHECK("the run loop was stopped", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 10, false) == kCFRunLoopRunStopped);
  CHECK("everything came, in order", total == 100000 && order && opened == 1 && ended == 1 && !wrong);
  CHECK("the answer's status and headers", status == 206 && [type isEqual:@"audio/mpeg"]);
  CHECK("the request's line and header", strstr(request, "GET /song.mp3") && strcasestr(request, "Range: bytes=500-"));
  CFReadStreamSetClient(stream, 0, NULL, NULL); CFReadStreamUnscheduleFromRunLoop(stream, CFRunLoopGetCurrent(), kCFRunLoopCommonModes); CFReadStreamClose(stream); CFRelease(stream);

  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"c-streams-test"]; [[NSData dataWithBytes:"hello stream" length:12] writeToFile:path atomically:YES];
  stream = CFReadStreamCreateWithFile(NULL, (__bridge CFURLRef)[NSURL fileURLWithPath:path]); UInt8 text[20] = {0};
  CHECK("a file's stream", CFReadStreamOpen(stream) && CFReadStreamRead(stream, text, 5) == 5 && !memcmp(text, "hello", 5)); CFReadStreamClose(stream); CFRelease(stream);

  CFRunLoopTimerRef timer = CFRunLoopTimerCreate(NULL, CFAbsoluteTimeGetCurrent() + 0.05, 0, 0, 0, tick, NULL); CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, kCFRunLoopDefaultMode);
  CFRunLoopRun(); CHECK("CFRunLoopRun ends when it's stopped", fired == 1); CFRelease(timer);
  CHECK("a run loop's time is up", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.05, false) != kCFRunLoopRunStopped);

  static const UInt8 fixed[4] = {1, 2, 3, 4}; CFDataRef data = CFDataCreateWithBytesNoCopy(NULL, fixed, 4, kCFAllocatorNull);
  CHECK("data without a copy", CFDataGetBytePtr(data) == fixed && CFDataGetLength(data) == 4); CFRelease(data);
  CFAllocatorContext own = { .deallocate = release }; CFAllocatorRef allocator = CFAllocatorCreate(NULL, &own); data = CFDataCreateWithBytesNoCopy(NULL, calloc(4, 1), 4, allocator); CFRelease(data); CHECK("an allocator of one's own", freed == 1);

  float x[1024], re[512], im[512], peak; vDSP_Length at; for (int i = 0; i < 1024; i++) x[i] = sinf(2 * M_PI * 32 * i / 1024);
  DSPSplitComplex split = { re, im }; FFTSetup setup = vDSP_create_fftsetup(10, kFFTRadix2); vDSP_ctoz((DSPComplex *)x, 2, &split, 1, 512);
  vDSP_fft_zrip(setup, &split, 1, 10, FFT_FORWARD); vDSP_zvmags(&split, 1, re, 1, 512); vDSP_maxvi(re, 1, &peak, &at, 512); vDSP_destroy_fftsetup(setup);
  CHECK("a tone's frequency", at == 32 && fabsf(sqrtf(peak) - 1024) < 1);

  UInt32 size32 = 0; OSStatus s = AudioFileGetGlobalInfoSize(kAudioFileGlobalInfo_ReadableTypes, 0, NULL, &size32); UInt32 types[64]; BOOL wave = NO;
  if (!s && size32 <= sizeof types) { s = AudioFileGetGlobalInfo(kAudioFileGlobalInfo_ReadableTypes, 0, NULL, &size32, types); for (UInt32 i = 0; i < size32 / 4; i++) wave |= types[i] == kAudioFileWAVEType; }
  CHECK("kinds of sound files", !s && wave);
  printf("c_streams: %d passed, %d failed\n", passed, failed); return failed != 0;
} }
