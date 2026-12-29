// Checks XCTest with XCTest.
#import <XCTest/XCTest.h>

@interface OrderTests : XCTestCase @end
@implementation OrderTests { NSMutableString *_order; }
static NSString *last;
+ (void)tearDown { if (![last isEqual:@"sutbbr"]) { printf("wrong order: %s\n", last.UTF8String); exit(1); } }
- (void)setUp { _order = [NSMutableString stringWithString:@"su"]; }
- (void)testOrder {
  NSMutableString *order = _order;
  [self addTeardownBlock:^{ [order appendString:@"b"]; }];
  [self addTeardownBlock:^{ [order appendString:@"b"]; }];
  [_order appendString:@"t"];
}
- (void)tearDown { [_order appendString:@"r"]; last = _order; }
- (void)testWithArgument:(int)x { XCTFail(@"not a test"); }
@end

@interface AssertionTests : XCTestCase @end
@implementation AssertionTests
- (void)testPassing {
  XCTAssertTrue(1 < 2, @"with %d", 1);
  XCTAssertFalse(NO);
  XCTAssertEqual(1, 1u);
  XCTAssertEqual((NSUInteger)3, (@[ @1, @2, @3 ]).count, @"count");
  XCTAssertNotEqual(1.5, 2);
  XCTAssertEqualObjects(@"a", [@"A" lowercaseString]);
  XCTAssertEqualObjects(nil, nil);
  XCTAssertNotEqualObjects(@1, nil);
  XCTAssertNil(nil); XCTAssertNotNil(@"");
  XCTAssertGreaterThan(2, 1); XCTAssertLessThanOrEqual(2, 2);
  XCTAssertEqualWithAccuracy(0.1 + 0.2, 0.3, 1e-9);
  XCTAssertThrows([@[] objectAtIndex:1]);
  XCTAssertNoThrow([@[ @1 ] objectAtIndex:0]);
}
- (void)testDescriptions {
  int i = -3; double d = 0.5; NSString *s = @"x";
  XCTAssertEqualObjects(SIMTestDescribe(@encode(int), &i), @"-3");
  XCTAssertEqualObjects(SIMTestDescribe(@encode(double), &d), @"0.5");
  XCTAssertEqualObjects(SIMTestDescribe(@encode(NSString *), &s), @"x");
}
@end
