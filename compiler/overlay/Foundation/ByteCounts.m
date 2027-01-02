// Sizes in bytes as Apple's systems write them. GNUstep rounds up to whole numbers, or gives eight decimals, and knows no bytes.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSString *const kUnits[] = {@"bytes", @"KB", @"MB", @"GB", @"TB", @"PB", @"EB", @"ZB", @"YB"};

static NSString *SIMBytes(NSByteCountFormatter *f, SEL _cmd, long long bytes) {
  NSUInteger allowed = f.allowedUnits ?: 0xffff;
  double base = f.countStyle == NSByteCountFormatterCountStyleMemory || f.countStyle == NSByteCountFormatterCountStyleBinary ? 1024 : 1000, size = fabs((double)bytes), value = size;
  int unit = -1, digits = 0;
  // The largest unit that the size fills, or the smallest that is allowed
  for (int i = 0; i < 9; i++) if (allowed >> i & 1 && (unit < 0 || size >= pow(base, i))) { unit = i; value = size / pow(base, i); }
  if (unit < 0) { unit = 0; value = size; }
  if (bytes == 0 && (f.allowsNonnumericFormatting || !f.allowedUnits)) unit = 1;  // "Zero KB", whatever is allowed
  if (unit > 0) digits = f.isAdaptive ? (unit == 1 ? 0 : unit == 2 ? 1 : 2) : value >= 100 ? 0 : value >= 10 ? 1 : 2;
  NSNumberFormatter *number = [NSNumberFormatter new]; number.numberStyle = NSNumberFormatterDecimalStyle;
  number.maximumFractionDigits = digits; number.minimumFractionDigits = f.zeroPadsFractionDigits ? digits : 0;
  number.roundingMode = NSNumberFormatterRoundHalfEven;
  NSString *count = bytes == 0 && f.allowsNonnumericFormatting ? @"Zero" : [number stringFromNumber:@(bytes < 0 ? -value : value)];
  NSString *name = unit == 0 && (bytes == 1 || bytes == -1) ? @"byte" : kUnits[unit], *text;
  if (!f.includesCount) text = f.includesUnit ? name : @"";
  else text = f.includesUnit ? [NSString stringWithFormat:@"%@ %@", count, name] : count;
  if (!f.includesActualByteCount || unit == 0) return text;
  number.maximumFractionDigits = number.minimumFractionDigits = 0;
  NSString *all = [number stringFromNumber:@(bytes)];
  return [text stringByAppendingFormat:f.includesUnit ? (bytes == 1 || bytes == -1 ? @" (%@ byte)" : @" (%@ bytes)") : @" (%@)", all];
}
__attribute__((constructor)) static void SIMWriteBytes(void) {
  Class c = NSByteCountFormatter.class;
  method_setImplementation(class_getInstanceMethod(c, @selector(stringFromByteCount:)), (IMP)SIMBytes);
  Method m = class_getInstanceMethod(c, @selector(init)); id (*was)(id, SEL) = (void *)method_getImplementation(m);
  class_replaceMethod(c, @selector(init), imp_implementationWithBlock(^id(__attribute__((ns_consumed)) id me) { NSByteCountFormatter *f = was(me, @selector(init)); f.includesCount = YES; return f; }), method_getTypeEncoding(m));
}
