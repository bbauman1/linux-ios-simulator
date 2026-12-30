#import "UIKitPrivate.h"

@implementation NSAttributedString (SIMEnumeration)
// Runs from one change to the next. `at` gives the value at a place and the run around it within a range.
- (void)simEnumerate:(NSRange)range reverse:(BOOL)reverse at:(id(NS_NOESCAPE ^)(NSUInteger i, NSRange within, NSRange *run))at block:(void(NS_NOESCAPE ^)(id value, NSRange run, BOOL *stop))block {
  if (NSMaxRange(range) > self.length) [NSException raise:NSRangeException format:@"%@ is outside a string of %lu characters", NSStringFromRange(range), (unsigned long)self.length];
  BOOL stop = NO;
  NSUInteger from = range.location, to = NSMaxRange(range);
  while (from < to && !stop) {
    NSRange run;
    id value = at(reverse ? to - 1 : from, NSMakeRange(from, to - from), &run);
    NSUInteger before = self.length;
    block(value, run, &stop);
    // A block that edits the string moves the end along with it.
    if (reverse) { to = MIN(run.location, self.length); continue; }
    NSInteger grown = (NSInteger)self.length - (NSInteger)before;
    from = NSMaxRange(run) + grown; to += grown;
  }
}
- (void)enumerateAttributesInRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(NSDictionary *, NSRange, BOOL *))block {
  [self simEnumerate:range reverse:(options & NSAttributedStringEnumerationReverse) != 0
                  at:^id(NSUInteger i, NSRange within, NSRange *run) { return [self attributesAtIndex:i longestEffectiveRange:run inRange:within]; } block:block];
}
- (void)enumerateAttribute:(NSAttributedStringKey)name inRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(id, NSRange, BOOL *))block {
  [self simEnumerate:range reverse:(options & NSAttributedStringEnumerationReverse) != 0
                  at:^id(NSUInteger i, NSRange within, NSRange *run) { return [self attribute:name atIndex:i longestEffectiveRange:run inRange:within]; } block:block];
}
@end
