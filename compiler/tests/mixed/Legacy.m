#import "Legacy.h"
#import "Mixed-Swift.h"
@implementation LegacyStore
- (instancetype)initWithName:(NSString *)name { if ((self = [super init])) { _name = [name copy]; } return self; }
- (int)saves { return _saves; }
- (BOOL)saveValue:(NSString *)value error:(NSError **)error {
  if (value.length == 0) {
    if (error) *error = [NSError errorWithDomain:@"Legacy" code:42 userInfo:@{NSLocalizedDescriptionKey: @"empty value"}];
    return NO;
  }
  _saves++; return YES;
}
- (NSArray *)items { return @[@"a", @"b"]; }
- (void)fetchWithCompletion:(void (^)(NSString *, NSInteger))completion { completion(_name, 7); }
- (dispatch_queue_t)same:(dispatch_queue_t)queue { return queue; }
- (void)saveInGroup:(dispatch_group_t)group { dispatch_group_async(group, self.queue, ^{ self->_saves++; }); }
- (NSString *)describe { return [NSString stringWithFormat:@"<%@>", self.name]; }
@end

@interface Listener : NSObject <CounterDelegate> { @public NSInteger last; } @end
@implementation Listener
- (void)counter:(Counter *)counter didChangeTo:(NSInteger)value { last = value; }
@end

static int bad = 0;
static void check(BOOL ok, const char *what) { if (!ok) bad++; printf("%s %s\n", ok ? "ok  " : "FAIL", what); }
// +load runs before main, when the Swift classes of the program are there already.
static NSInteger early;
@interface LegacyStore (Early) @end
@implementation LegacyStore (Early)
+ (void)load { early = [[Counter alloc] initWithStart:5].value; }
@end
int runObjCSide(void) {
  check(early == 5, "+load uses a Swift class");
  Counter *c = [[Counter alloc] initWithStart:3];
  Listener *l = [Listener new];
  c.delegate = l;
  [c increment];
  check(c.value == 4 && l->last == 4, "ObjC creates and calls a Swift class");
  check([[Counter makeDefault] value] == 100, "ObjC calls a Swift class method");
  check([[Unnamed word] isEqual:@"unnamed"] && [[Unnamed new] isKindOfClass:[Unnamed class]], "ObjC uses a Swift class without a name for it");
  c.onChange = ^(NSInteger v) { l->last = v * 10; };
  [c increment];
  check(l->last == 50, "Swift calls a block stored by ObjC");
  check([c.labels isEqual:@[@"one", @"two"]], "Swift array property read by ObjC");
  NSError *e = nil;
  check(![c failWithCode:9 error:&e] && e.code == 9, "Swift throw becomes NSError");
  check([c respondsToSelector:@selector(increment)] && [Counter class] != Nil, "class object");
  check(ModeFast == 1, "Swift enum in ObjC");
  LegacyStore *s = [Fancy new];
  check([[s describe] isEqual:@"<fancy>"], "ObjC base method reaches the Swift override");
  return bad;
}

NSUInteger hashOf(NSObject *o) { return [o hash]; }
