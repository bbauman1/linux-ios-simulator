// Plain C++ written for Apple's systems, as the database Realm is: compiled with `-include SIMAppleCxx.h` and the clangFlags of scripts/get-objc-compiler.sh and linked with Core Foundation.
#include <sys/event.h>
#include <cstdio>
#include <string>
#include <thread>
#include <fcntl.h>
#include <unistd.h>

static int failed;
static void check(bool ok, const char *what) { if (!ok) { failed = 1; std::printf("FAIL %s\n", what); } }
static int which(long long) { return 1; }
static int which(unsigned long long) { return 2; }
static int which(int) { return 3; }

static void queues() {
  int q = kqueue(), ends[2];
  check(q >= 0 && pipe(ends) == 0, "kqueue");
  struct kevent change[2], got[4]; timespec now = {0, 0}, soon = {5, 0};
  EV_SET(change, ends[0], EVFILT_READ, EV_ADD, 0, 0, &failed);
  EV_SET(change + 1, ends[1], EVFILT_WRITE, EV_ADD | EV_ONESHOT, 0, 0, 0);
  check(kevent(q, change, 2, got, 4, &now) == 1 && got[0].filter == EVFILT_WRITE && (int)got[0].ident == ends[1], "can be written");
  check(kevent(q, nullptr, 0, got, 4, &now) == 0, "told once");
  std::thread writer([&] { usleep(20000); check(write(ends[1], "abc", 3) == 3, "write"); });
  check(kevent(q, nullptr, 0, got, 4, &soon) == 1 && got[0].filter == EVFILT_READ && got[0].data == 3 && got[0].udata == &failed && !(got[0].flags & EV_EOF), "can be read");
  writer.join();
  check(kevent(q, nullptr, 0, got, 4, &now) == 1, "told until it is read");
  char text[3]; check(read(ends[0], text, 3) == 3 && kevent(q, nullptr, 0, got, 4, &now) == 0, "read");
  close(ends[1]);
  check(kevent(q, nullptr, 0, got, 4, &soon) == 1 && got[0].flags & EV_EOF, "other end closed");
  change[0].flags = EV_DELETE; check(kevent(q, change, 1, nullptr, 0, nullptr) == 0 && kevent(q, nullptr, 0, got, 4, &now) == 0, "delete");
  check(kevent(q, change, 1, nullptr, 0, nullptr) == -1 && errno == ENOENT, "delete twice");
  EV_SET(change, 1, EVFILT_READ - 100, EV_ADD, 0, 0, 0); check(kevent(q, change, 1, got, 4, &now) == 1 && got[0].flags & EV_ERROR && got[0].data == EINVAL, "unknown filter");
  close(ends[0]); close(q);
}

struct Counter { int calls = 0, kept = 0; };
static void sources() {
  Counter counter;
  CFRunLoopSourceContext c = {};
  c.info = &counter;
  c.retain = [](const void *p) { ((Counter *)p)->kept++; return p; };
  c.release = [](const void *p) { ((Counter *)p)->kept--; };
  c.perform = [](void *p) { ((Counter *)p)->calls++; CFRunLoopStop(CFRunLoopGetCurrent()); };
  CFRunLoopSourceRef source = CFRunLoopSourceCreate(kCFAllocatorDefault, 0, &c);
  CFRunLoopRef loop = CFRunLoopGetCurrent();
  CFRunLoopAddSource(loop, source, kCFRunLoopDefaultMode);
  // From another thread, while this one waits
  std::thread other([&] { usleep(50000); CFRunLoopSourceSignal(source); CFRunLoopWakeUp(loop); });
  auto start = std::chrono::steady_clock::now();
  CFRunLoopRunInMode(kCFRunLoopDefaultMode, 5, false);
  check(counter.calls == 1 && std::chrono::steady_clock::now() - start < std::chrono::seconds(3), "source wakes the run loop");
  other.join();
  CFRunLoopSourceInvalidate(source); CFRelease(source);
  check(counter.calls == 1, "invalid source");
  CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, false);
  check(counter.kept == 0, "source lets go of its object");
}

static void strings() {
  check(CFSTR("a") == CFSTR("a") && CFGetRetainCount(CFSTR("a")) > 0, "constant text");
  CFStringRef s = CFStringCreateWithFormat(nullptr, nullptr, CFSTR("%@ %d"), CFSTR("Caf\u00e9"), 7);
  CFRange r = CFStringFind(s, CFSTR("CAFE"), kCFCompareCaseInsensitive | kCFCompareDiacriticInsensitive);
  check(r.location == 0 && r.length == 4, "find");
  check(CFStringFind(s, CFSTR("tea"), 0).location == kCFNotFound, "find nothing");
  check(CFStringCompare(CFSTR("cafe"), CFSTR("CAF\u00c9"), kCFCompareCaseInsensitive | kCFCompareDiacriticInsensitive) == kCFCompareEqualTo, "compare");
  check(CFStringGetMaximumSizeForEncoding(5, kCFStringEncodingUTF8) >= 15, "size");
  CFRelease(s);
  char *bytes = strdup("owned");
  s = CFStringCreateWithCStringNoCopy(nullptr, bytes, kCFStringEncodingUTF8, kCFAllocatorNull);
  check(CFEqual(s, CFSTR("owned")) && bytes[0] == 'o', "text without a copy");
  CFRelease(s); free(bytes);
  CFMutableDictionaryRef d = CFDictionaryCreateMutable(nullptr, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CFDictionaryAddValue(d, CFSTR("k"), CFSTR("one")); CFDictionaryAddValue(d, CFSTR("k"), CFSTR("two"));
  check(CFEqual(CFDictionaryGetValue(d, CFSTR("k")), CFSTR("one")), "add keeps the first");
  CFRelease(d);
}

int main() {
  char path[] = "/tmp/synced-XXXXXX"; int file = mkstemp(path);
  check(write(file, "x", 1) == 1 && fcntl(file, F_FULLFSYNC) == 0 && fcntl(file, F_BARRIERFSYNC) == 0, "a file is written in full");
  close(file); unlink(path);
  check(which(int64_t(1)) == 1 && which(uint64_t(1)) == 2 && which(int_fast64_t(1)) == 1, "64 bits");
  char text[100]; check(strerror_r(ENOENT, text, sizeof text) == 0 && std::string(text) == "No such file or directory", "strerror_r");
  check(pthread_main_np() == 1, "main thread");
  std::thread([] { check(pthread_main_np() == 0 && pthread_setname_np("a name that is far too long") == 0, "thread name"); }).join();
  queues(); sources(); strings();
  if (!failed) std::puts("ok C++ for Apple's systems");
  return failed;
}
