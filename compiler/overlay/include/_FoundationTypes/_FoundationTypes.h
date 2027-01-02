// Types that FoundationEssentials and the Objective-C Foundation headers share.
#pragma once
typedef enum __attribute__((enum_extensibility(closed), swift_name("ComparisonResult"))) NSComparisonResult : long {
  NSOrderedAscending = -1L, NSOrderedSame, NSOrderedDescending
} NSComparisonResult;
#ifdef __cplusplus  // where options are plain numbers, so that | and 0 work
typedef unsigned long NSStringCompareOptions; enum : unsigned long {
#else
typedef enum __attribute__((flag_enum, enum_extensibility(open), swift_name("_StringCompareOptions"))) NSStringCompareOptions : unsigned long {
#endif
  NSCaseInsensitiveSearch __attribute__((swift_name("caseInsensitive"))) = 1,
  NSLiteralSearch __attribute__((swift_name("literal"))) = 2,
  NSBackwardsSearch __attribute__((swift_name("backwards"))) = 4,
  NSAnchoredSearch __attribute__((swift_name("anchored"))) = 8,
  NSNumericSearch __attribute__((swift_name("numeric"))) = 64,
  NSDiacriticInsensitiveSearch __attribute__((swift_name("diacriticInsensitive"))) = 128,
  NSWidthInsensitiveSearch __attribute__((swift_name("widthInsensitive"))) = 256,
  NSForcedOrderingSearch __attribute__((swift_name("forcedOrdering"))) = 512,
  NSRegularExpressionSearch __attribute__((swift_name("regularExpression"))) = 1024,
}
#ifndef __cplusplus
NSStringCompareOptions
#endif
;
