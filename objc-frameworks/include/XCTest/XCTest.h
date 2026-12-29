// XCTest for test code in Objective-C: test cases and assertions, no expectations, performance or UI tests yet.
// Clean room, from public documentation. Link XCTest and the tests into a program: XCTest has its main function.
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface XCTest : NSObject
- (void)setUp;
- (void)tearDown;
@end
@interface XCTestCase : XCTest
@property(nonatomic) BOOL continueAfterFailure;
@property(nonatomic, readonly) NSString *name;
+ (void)setUp;
+ (void)tearDown;
- (BOOL)setUpWithError:(NSError **)error;
- (BOOL)tearDownWithError:(NSError **)error;
- (void)addTeardownBlock:(void (^)(void))block;
@end
#ifdef __cplusplus
extern "C"
#endif
void SIMTestFailed(XCTestCase *test, const char *file, int line, NSString *what, NSString *_Nullable format, ...);
NS_ASSUME_NONNULL_END

#define SIM_FAIL(what, ...) SIMTestFailed(self, __FILE__, __LINE__, what, @"" __VA_ARGS__)
#define SIM_TEST(label, ok, ...) do { \
  NSString *simWhat = nil; \
  @try { if (!(ok)) simWhat = @label " failed"; } \
  @catch (NSException *x) { simWhat = [NSString stringWithFormat:@label " raised %@: %@", x.name, x.reason]; } \
  if (simWhat) SIM_FAIL(simWhat, __VA_ARGS__); \
} while (0)
#define SIM_COMPARE(label, a, op, b, ...) do { \
  NSString *simWhat = nil; \
  @try { \
    __typeof__(a) simA = (a); __typeof__(b) simB = (b); \
    if (!(simA op simB)) simWhat = [NSString stringWithFormat:@label ": (%@) " #op " (%@) is false", SIM_BOX(simA), SIM_BOX(simB)]; \
  } @catch (NSException *x) { simWhat = [NSString stringWithFormat:@label " raised %@: %@", x.name, x.reason]; } \
  if (simWhat) SIM_FAIL(simWhat, __VA_ARGS__); \
} while (0)
#define SIM_BOX(x) SIMTestDescribe(@encode(__typeof__(x)), &(x))
#define SIM_OBJECTS(label, a, equal, b, ...) do { \
  NSString *simWhat = nil; \
  @try { \
    id simA = (a), simB = (b); \
    if ((simA == simB || [simA isEqual:simB]) != equal) simWhat = [NSString stringWithFormat:@label ": (%@) and (%@)", simA, simB]; \
  } @catch (NSException *x) { simWhat = [NSString stringWithFormat:@label " raised %@: %@", x.name, x.reason]; } \
  if (simWhat) SIM_FAIL(simWhat, __VA_ARGS__); \
} while (0)
#ifdef __cplusplus
extern "C"
#endif
NSString *_Nonnull SIMTestDescribe(const char *_Nonnull type, const void *_Nonnull value);

#define XCTFail(...) SIM_FAIL(@"XCTFail", __VA_ARGS__)
#define XCTAssert(x, ...) SIM_TEST("XCTAssert(" #x ")", x, __VA_ARGS__)
#define XCTAssertTrue(x, ...) SIM_TEST("XCTAssertTrue(" #x ")", x, __VA_ARGS__)
#define XCTAssertFalse(x, ...) SIM_TEST("XCTAssertFalse(" #x ")", !(x), __VA_ARGS__)
#define XCTAssertNil(x, ...) SIM_TEST("XCTAssertNil(" #x ")", (x) == nil, __VA_ARGS__)
#define XCTAssertNotNil(x, ...) SIM_TEST("XCTAssertNotNil(" #x ")", (x) != nil, __VA_ARGS__)
#define XCTAssertEqual(a, b, ...) SIM_COMPARE("XCTAssertEqual", a, ==, b, __VA_ARGS__)
#define XCTAssertNotEqual(a, b, ...) SIM_COMPARE("XCTAssertNotEqual", a, !=, b, __VA_ARGS__)
#define XCTAssertGreaterThan(a, b, ...) SIM_COMPARE("XCTAssertGreaterThan", a, >, b, __VA_ARGS__)
#define XCTAssertGreaterThanOrEqual(a, b, ...) SIM_COMPARE("XCTAssertGreaterThanOrEqual", a, >=, b, __VA_ARGS__)
#define XCTAssertLessThan(a, b, ...) SIM_COMPARE("XCTAssertLessThan", a, <, b, __VA_ARGS__)
#define XCTAssertLessThanOrEqual(a, b, ...) SIM_COMPARE("XCTAssertLessThanOrEqual", a, <=, b, __VA_ARGS__)
#define XCTAssertEqualObjects(a, b, ...) SIM_OBJECTS("XCTAssertEqualObjects", a, YES, b, __VA_ARGS__)
#define XCTAssertNotEqualObjects(a, b, ...) SIM_OBJECTS("XCTAssertNotEqualObjects", a, NO, b, __VA_ARGS__)
#define XCTAssertEqualWithAccuracy(a, b, by, ...) SIM_TEST("XCTAssertEqualWithAccuracy(" #a ", " #b ")", __builtin_fabs((double)(a) - (double)(b)) <= (by), __VA_ARGS__)
#define XCTAssertThrows(x, ...) do { BOOL simThrew = NO; @try { (void)(x); } @catch (id e) { simThrew = YES; } if (!simThrew) SIM_FAIL(@"XCTAssertThrows(" #x ")", __VA_ARGS__); } while (0)
#define XCTAssertNoThrow(x, ...) do { @try { (void)(x); } @catch (NSException *e) { SIM_FAIL(([NSString stringWithFormat:@"XCTAssertNoThrow raised %@: %@", e.name, e.reason]), __VA_ARGS__); } } while (0)
