#import <CoreFoundation/CoreFoundation.h>
#include <unicode/ubrk.h>
#include <unicode/uchar.h>
#include <unicode/ustring.h>

// CFStringTokenizer over ICU's break iterators.
@interface SIMStringTokenizer : NSObject {
@public
  UBreakIterator *_breaks;
  UChar *_text;        // the part of the string being split
  int32_t _length;
  CFIndex _offset;     // where that part starts in the string
  int32_t _start, _end;  // the current token, or -1
  CFOptionFlags _unit;
  NSString *_locale;
}
@end
@implementation SIMStringTokenizer
- (void)dealloc {
  if (_breaks) ubrk_close(_breaks);
  free(_text);
  [_locale release];
  [super dealloc];
}
@end

static void SetText(SIMStringTokenizer *t, NSString *string, CFRange r) {
  if (t->_breaks) ubrk_close(t->_breaks);
  free(t->_text);
  t->_breaks = NULL, t->_text = NULL, t->_length = 0, t->_offset = r.location, t->_start = t->_end = -1;
  if (r.location < 0 || r.length < 0 || r.location > (CFIndex)string.length || r.length > (CFIndex)string.length - r.location || r.length > INT32_MAX) return;
  t->_length = (int32_t)r.length;
  t->_text = malloc((r.length + 1) * sizeof(UChar));
  [string getCharacters:t->_text range:NSMakeRange(r.location, r.length)];
  if (t->_unit == kCFStringTokenizerUnitParagraph) return;
  UBreakIteratorType type = t->_unit == kCFStringTokenizerUnitSentence ? UBRK_SENTENCE : t->_unit == kCFStringTokenizerUnitLineBreak ? UBRK_LINE : UBRK_WORD;
  UErrorCode e = U_ZERO_ERROR;
  t->_breaks = ubrk_open(type, t->_locale.UTF8String ?: "", t->_text, t->_length, &e);
  if (U_FAILURE(e)) t->_breaks = NULL;
}

static BOOL IsParagraphEnd(UChar c) { return c == '\n' || c == '\r' || c == 0x2029; }
/// The next piece after `from`, whether or not it counts as a token.
static int32_t PieceEnd(SIMStringTokenizer *t, int32_t from) {
  if (from >= t->_length) return -1;
  if (t->_unit != kCFStringTokenizerUnitParagraph) {
    int32_t end = t->_breaks ? ubrk_following(t->_breaks, from) : UBRK_DONE;
    return end == UBRK_DONE ? -1 : end;
  }
  int32_t i = from;
  while (i < t->_length && !IsParagraphEnd(t->_text[i])) i++;
  if (i < t->_length) i += t->_text[i] == '\r' && i + 1 < t->_length && t->_text[i + 1] == '\n' ? 2 : 1;
  return i;
}
/// Only words leave pieces out: spaces and punctuation.
static BOOL IsToken(SIMStringTokenizer *t, int32_t end) {
  if (t->_unit != kCFStringTokenizerUnitWord) return YES;
  ubrk_isBoundary(t->_breaks, end);
  return ubrk_getRuleStatus(t->_breaks) >= UBRK_WORD_NONE_LIMIT;
}
static CFStringTokenizerTokenType Kind(SIMStringTokenizer *t) {
  CFStringTokenizerTokenType kind = kCFStringTokenizerTokenNormal;
  if (t->_unit != kCFStringTokenizerUnitWord && t->_unit != kCFStringTokenizerUnitWordBoundary) return kind;
  for (int32_t i = t->_start; i < t->_end;) {
    UChar32 c;
    U16_NEXT(t->_text, i, t->_end, c);
    if (u_isdigit(c)) kind |= kCFStringTokenizerTokenHasHasNumbersMask;
    if (!u_isalpha(c)) kind |= kCFStringTokenizerTokenHasNonLettersMask;
    if (u_hasBinaryProperty(c, UCHAR_IDEOGRAPHIC) || (c >= 0x3040 && c <= 0x30FF)) kind |= kCFStringTokenizerTokenIsCJWordMask;
  }
  return kind;
}

CFStringTokenizerRef CFStringTokenizerCreate(CFAllocatorRef a, CFStringRef string, CFRange range, CFOptionFlags options, CFLocaleRef locale) {
  SIMStringTokenizer *t = [SIMStringTokenizer new];
  t->_unit = options & 0xFFFF;
  t->_locale = [[(NSLocale *)locale localeIdentifier] copy];
  SetText(t, (NSString *)string, range);
  return (CFStringTokenizerRef)t;
}
void CFStringTokenizerSetString(CFStringTokenizerRef r, CFStringRef string, CFRange range) { SetText((SIMStringTokenizer *)r, (NSString *)string, range); }

CFStringTokenizerTokenType CFStringTokenizerAdvanceToNextToken(CFStringTokenizerRef r) {
  SIMStringTokenizer *t = (SIMStringTokenizer *)r;
  int32_t from = t->_end < 0 ? 0 : t->_end;
  for (int32_t end; (end = PieceEnd(t, from)) > from; from = end) {
    if (!IsToken(t, end)) continue;
    t->_start = from, t->_end = end;
    return Kind(t);
  }
  t->_start = -1, t->_end = t->_length;
  return kCFStringTokenizerTokenNone;
}
CFStringTokenizerTokenType CFStringTokenizerGoToTokenAtIndex(CFStringTokenizerRef r, CFIndex index) {
  SIMStringTokenizer *t = (SIMStringTokenizer *)r;
  index -= t->_offset;
  if (index < 0 || index >= t->_length) return kCFStringTokenizerTokenNone;
  int32_t from = 0;
  if (t->_breaks) {
    from = ubrk_isBoundary(t->_breaks, (int32_t)index) ? (int32_t)index : ubrk_preceding(t->_breaks, (int32_t)index);
    if (from == UBRK_DONE) from = 0;
  } else {
    for (int32_t end; (end = PieceEnd(t, from)) > 0 && end <= index;) from = end;
  }
  int32_t end = PieceEnd(t, from);
  if (end <= from || !IsToken(t, end)) return kCFStringTokenizerTokenNone;
  t->_start = from, t->_end = end;
  return Kind(t);
}
CFRange CFStringTokenizerGetCurrentTokenRange(CFStringTokenizerRef r) {
  SIMStringTokenizer *t = (SIMStringTokenizer *)r;
  return t->_start < 0 ? CFRangeMake(kCFNotFound, 0) : CFRangeMake(t->_offset + t->_start, t->_end - t->_start);
}
CFTypeRef CFStringTokenizerCopyCurrentTokenAttribute(CFStringTokenizerRef r, CFOptionFlags attribute) {
  SIMStringTokenizer *t = (SIMStringTokenizer *)r;
  if (t->_start < 0 || attribute != kCFStringTokenizerAttributeLatinTranscription) return NULL;
  NSMutableString *s = [[NSMutableString alloc] initWithCharacters:t->_text + t->_start length:t->_end - t->_start];
  if (s && CFStringTransform((CFMutableStringRef)s, NULL, kCFStringTransformToLatin, false)) return (CFTypeRef)s;
  [s release];
  return NULL;
}

CFLocaleRef CFLocaleCopyCurrent(void) { return (CFLocaleRef)[[NSLocale currentLocale] retain]; }
CFLocaleRef CFLocaleCreate(CFAllocatorRef a, CFStringRef identifier) { return (CFLocaleRef)[[NSLocale alloc] initWithLocaleIdentifier:(NSString *)identifier]; }
CFStringRef CFLocaleGetIdentifier(CFLocaleRef locale) { return (CFStringRef)[(NSLocale *)locale localeIdentifier]; }
