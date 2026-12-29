#import <XCTest/XCTest.h>
#import <objc/runtime.h>
#import <stdatomic.h>

@interface SIMTestStopped : NSObject @end
@implementation SIMTestStopped @end
static atomic_int failures;

@implementation XCTest
- (void)setUp {}
- (void)tearDown {}
@end
@implementation XCTestCase { @public NSMutableArray *_blocks; NSThread *_thread; }
+ (void)setUp {}
+ (void)tearDown {}
- (BOOL)setUpWithError:(NSError **)error { return YES; }
- (BOOL)tearDownWithError:(NSError **)error { return YES; }
- (void)addTeardownBlock:(void (^)(void))block { @synchronized(self) { if (!_blocks) _blocks = [NSMutableArray new]; [_blocks addObject:[block copy]]; } }
- (instancetype)initWithName:(NSString *)name { if ((self = [super init])) { _name = name; _continueAfterFailure = YES; _thread = NSThread.currentThread; } return self; }
@end

void SIMTestFailed(XCTestCase *test, const char *file, int line, NSString *what, NSString *format, ...) {
  va_list l;
  va_start(l, format);
  NSString *more = [[NSString alloc] initWithFormat:format arguments:l];
  va_end(l);
  atomic_fetch_add(&failures, 1);
  printf("%s:%d: error: %s : %s%s%s\n", file, line, test.name.UTF8String, what.UTF8String, more.length ? " - " : "", more.UTF8String);
  if (!test.continueAfterFailure && NSThread.currentThread == test->_thread) @throw [SIMTestStopped new];
}
NSString *SIMTestDescribe(const char *type, const void *p) {
  while (strchr("rnNoORVA", *type)) type++;
#define KIND(c, T, f) if (*type == c) return [NSString stringWithFormat:f, *(const T *)p];
  KIND('B', bool, @"%d") KIND('c', char, @"%d") KIND('C', unsigned char, @"%u") KIND('s', short, @"%d") KIND('S', unsigned short, @"%u") KIND('i', int, @"%d")
  KIND('I', unsigned, @"%u") KIND('l', long, @"%ld") KIND('L', unsigned long, @"%lu") KIND('q', long long, @"%lld") KIND('Q', unsigned long long, @"%llu")
  KIND('f', float, @"%g") KIND('d', double, @"%g") KIND('^', void *, @"%p") KIND('*', char *, @"%s") KIND('#', void *, @"%p")
  if (*type == '@') return [NSString stringWithFormat:@"%@", *(__unsafe_unretained id const *)p];
  return @"?";
}

static bool Guard(XCTestCase *t, void (^block)(void)) {
  @try { block(); return true; }
  @catch (SIMTestStopped *s) {}
  @catch (NSException *e) { SIMTestFailed(t, "<unknown>", 0, [NSString stringWithFormat:@"uncaught %@: %@", e.name, e.reason], @""); }
  return false;
}
/// usage: program [Class or Class/testMethod ...]
int main(int argc, char **argv) {
  setvbuf(stdout, NULL, _IOLBF, 0);
  int ran = 0, failed = 0;
  unsigned n = 0;
  Class *all = objc_copyClassList(&n);
  NSMutableArray<Class> *cases = [NSMutableArray array];
  for (unsigned i = 0; i < n; i++)
    for (Class c = class_getSuperclass(all[i]); c; c = class_getSuperclass(c))
      if (c == XCTestCase.class) [cases addObject:all[i]];
  free(all);
  [cases sortUsingComparator:^NSComparisonResult(Class a, Class b) { return [NSStringFromClass(a) compare:NSStringFromClass(b)]; }];
  for (Class c in cases) {
    NSMutableSet<NSString *> *names = [NSMutableSet set];
    for (Class k = c; k != XCTestCase.class; k = class_getSuperclass(k)) {
      unsigned m = 0;
      Method *list = class_copyMethodList(k, &m);
      for (unsigned i = 0; i < m; i++) {
        NSString *s = NSStringFromSelector(method_getName(list[i]));
        char type[8];
        method_getReturnType(list[i], type, sizeof type);
        if ([s hasPrefix:@"test"] && ![s hasSuffix:@":"] && *type == 'v') [names addObject:s];
      }
      free(list);
    }
    NSMutableArray<NSString *> *chosen = [NSMutableArray array];
    for (NSString *s in [names.allObjects sortedArrayUsingSelector:@selector(compare:)]) {
      NSString *full = [NSString stringWithFormat:@"%@/%@", NSStringFromClass(c), s];
      bool wanted = argc < 2;
      for (int i = 1; i < argc; i++) wanted |= [@(argv[i]) isEqual:full] || [@(argv[i]) isEqual:NSStringFromClass(c)];
      if (wanted) [chosen addObject:s];
    }
    if (!chosen.count) continue;
    [c setUp];
    for (NSString *s in chosen) @autoreleasepool {
      XCTestCase *t = [[c alloc] initWithName:[NSString stringWithFormat:@"-[%@ %@]", NSStringFromClass(c), s]];
      int before = atomic_load(&failures);
      NSDate *start = NSDate.date;
      printf("Test Case '%s' started.\n", t.name.UTF8String);
      __block NSError *error = nil;
      bool ready = Guard(t, ^{
        if (![t setUpWithError:&error]) SIMTestFailed(t, "<unknown>", 0, [NSString stringWithFormat:@"setUpWithError: %@", error], @"");
        else [t setUp];
      });
      if (ready && !error) Guard(t, ^{ ((void (*)(id, SEL))objc_msgSend)(t, NSSelectorFromString(s)); });
      while (t->_blocks.count) { void (^b)(void) = t->_blocks.lastObject; [t->_blocks removeLastObject]; Guard(t, b); }
      Guard(t, ^{ [t tearDown]; });
      Guard(t, ^{ NSError *e = nil; if (![t tearDownWithError:&e]) SIMTestFailed(t, "<unknown>", 0, [NSString stringWithFormat:@"tearDownWithError: %@", e], @""); });
      bool ok = atomic_load(&failures) == before;
      ran++; failed += !ok;
      printf("Test Case '%s' %s (%.3f seconds).\n", t.name.UTF8String, ok ? "passed" : "failed", -start.timeIntervalSinceNow);
    }
    [c tearDown];
  }
  printf("Executed %d tests, with %d failures in %d tests\n", ran, atomic_load(&failures), failed);
  return failed || !ran;
}
