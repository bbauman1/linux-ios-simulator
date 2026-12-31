// The visual format language: H:|-[a(>=50)]-10@750-[b(a)]-|
#import "UIKitPrivate.h"
#include <ctype.h>

NSDictionary *_NSDictionaryOfVariableBindings(NSString *names, id first, ...) {
  NSMutableDictionary *d = [NSMutableDictionary new];
  va_list all;
  va_start(all, first);
  id v = first;
  for (NSString *part in [names componentsSeparatedByString:@","]) {
    NSString *name = [part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (v) d[name] = v;
    v = va_arg(all, id);
  }
  va_end(all);
  return d;
}

typedef struct { NSLayoutRelation relation; double constant; __unsafe_unretained id item; double priority; } Predicate;
typedef struct { const char *all, *at; __unsafe_unretained NSDictionary *metrics, *views; } Scanner;
static void Fail(Scanner *s, NSString *why) {
  [NSException raise:NSInvalidArgumentException format:@"Unable to parse constraint format:\n%@\n%s\n%*s^", why, s->all, (int)(s->at - s->all), ""];
}
static BOOL Eat(Scanner *s, const char *t) { size_t n = strlen(t); if (strncmp(s->at, t, n)) return NO; s->at += n; return YES; }
static NSString *Name(Scanner *s) {
  const char *from = s->at;
  while (isalnum((unsigned char)*s->at) || *s->at == '_' || (*s->at == '.' && s->at > from)) s->at++;
  if (s->at == from) Fail(s, @"Expected a name or a number here");
  return [[NSString alloc] initWithBytes:from length:s->at - from encoding:NSUTF8StringEncoding];
}
static double Number(Scanner *s) {
  if (isdigit((unsigned char)*s->at) || *s->at == '-' || *s->at == '.') { char *end; double v = strtod(s->at, &end); s->at = end; return v; }
  NSString *n = Name(s);
  if (!s->metrics[n]) Fail(s, [n stringByAppendingString:@" is not a key in the metrics dictionary."]);
  return [s->metrics[n] doubleValue];
}
static Predicate OnePredicate(Scanner *s, BOOL views) {
  Predicate p = {NSLayoutRelationEqual, 0, nil, UILayoutPriorityRequired};
  if (Eat(s, ">=")) p.relation = NSLayoutRelationGreaterThanOrEqual;
  else if (Eat(s, "<=")) p.relation = NSLayoutRelationLessThanOrEqual;
  else Eat(s, "==");
  const char *mark = s->at;
  if (views && (isalpha((unsigned char)*s->at) || *s->at == '_')) {
    NSString *n = Name(s);
    if (!s->metrics[n]) {
      p.item = s->views[n];
      if (!p.item) { s->at = mark; Fail(s, [n stringByAppendingString:@" is not a key in the views dictionary."]); }
    } else s->at = mark;
  }
  if (!p.item) p.constant = Number(s);
  if (Eat(s, "@")) p.priority = Number(s);
  return p;
}
static int Predicates(Scanner *s, Predicate *out, BOOL views) {
  int n = 0;
  do { if (n == 8) Fail(s, @"Too many conditions"); out[n++] = OnePredicate(s, views); } while (Eat(s, ","));
  if (!Eat(s, ")")) Fail(s, @"Expected a ')' here");
  return n;
}

@implementation NSLayoutConstraint (SIMVisualFormat)
+ (NSArray<NSLayoutConstraint *> *)constraintsWithVisualFormat:(NSString *)format options:(NSLayoutFormatOptions)o metrics:(NSDictionary *)metrics views:(NSDictionary *)views {
  NSMutableString *tight = [NSMutableString new];
  for (NSString *w in [format componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]) [tight appendString:w];
  Scanner s = {tight.UTF8String, tight.UTF8String, metrics, views};
  BOOL down = Eat(&s, "V:");
  if (!down) Eat(&s, "H:");
  BOOL left = (o & NSLayoutFormatDirectionMask) == NSLayoutFormatDirectionLeftToRight, back = (o & NSLayoutFormatDirectionMask) == NSLayoutFormatDirectionRightToLeft;
  NSLayoutAttribute start = down ? NSLayoutAttributeTop : left ? NSLayoutAttributeLeft : back ? NSLayoutAttributeRight : NSLayoutAttributeLeading;
  NSLayoutAttribute end = down ? NSLayoutAttributeBottom : left ? NSLayoutAttributeRight : back ? NSLayoutAttributeLeft : NSLayoutAttributeTrailing;
  NSLayoutAttribute size = down ? NSLayoutAttributeHeight : NSLayoutAttributeWidth;
  NSMutableArray *out = [NSMutableArray new], *found = [NSMutableArray new];
  id last = nil;           // the view before
  BOOL lastIsEdge = NO;
  UIView *edge = nil;      // the superview, known once a view is
  Predicate gap[8];
  int gaps = 0;
  BOOL standard = NO, joined = NO;
  if (Eat(&s, "|")) lastIsEdge = YES;
  while (*s.at) {
    // What lies between two things: nothing, a standard space, or a condition.
    gaps = 0; standard = NO; joined = last || lastIsEdge;
    if (Eat(&s, "-")) {
      if (*s.at == '[' || *s.at == '|') standard = YES;
      else {
        if (Eat(&s, "(")) gaps = Predicates(&s, gap, NO); else { gap[0] = OnePredicate(&s, NO); gaps = 1; }
        if (!Eat(&s, "-")) Fail(&s, @"Expected a '-' here");
      }
    }
    if (!gaps) { gap[0] = (Predicate){NSLayoutRelationEqual, standard ? 8 : 0, nil, UILayoutPriorityRequired}; gaps = 1; }
    id next = nil;
    BOOL closing = Eat(&s, "|");
    if (!closing) {
      if (!Eat(&s, "[")) Fail(&s, @"Expected a view here");
      const char *mark = s.at;
      NSString *n = Name(&s);
      next = views[n];
      if (!next) { s.at = mark; Fail(&s, [n stringByAppendingString:@" is not a key in the views dictionary."]); }
      [found addObject:next];
      if (!edge) edge = [next isKindOfClass:[UIView class]] ? [next superview] : [next owningView];
      if (Eat(&s, "(")) {
        Predicate p[8];
        int k = Predicates(&s, p, YES);
        for (int i = 0; i < k; i++) {
          NSLayoutConstraint *c = [self constraintWithItem:next attribute:size relatedBy:p[i].relation toItem:p[i].item
                                                 attribute:p[i].item ? size : NSLayoutAttributeNotAnAttribute multiplier:1 constant:p[i].constant];
          c.priority = p[i].priority;
          [out addObject:c];
        }
      }
      if (!Eat(&s, "]")) Fail(&s, @"Expected a ']' here");
    }
    if (joined) {
      if (!edge && (lastIsEdge || closing)) Fail(&s, @"Unable to interpret '|' character, because the related view doesn't have a superview");
      BOOL outer = lastIsEdge || closing;
      for (int i = 0; i < gaps; i++) {
        // The standard space to a superview's edge is its margin.
        double c = standard && outer ? (down ? (closing ? edge.simOwnMargins.bottom : edge.simOwnMargins.top) : (closing ? edge.simOwnMargins.right : edge.simOwnMargins.left)) : gap[i].constant;
        id a = closing ? edge : next, b = lastIsEdge ? edge : last;
        if (back) c = -c;
        NSLayoutRelation r = gap[i].relation;
        if (back) r = -r;
        NSLayoutConstraint *k = [self constraintWithItem:a attribute:closing ? end : start relatedBy:r toItem:b attribute:lastIsEdge ? start : end multiplier:1 constant:c];
        k.priority = gap[i].priority;
        [out addObject:k];
      }
    }
    last = next; lastIsEdge = NO;
    if (closing) break;
  }
  if (*s.at) Fail(&s, @"Expected the end here");
  static const struct { NSLayoutFormatOptions o; NSLayoutAttribute a; } align[] = {
    {NSLayoutFormatAlignAllLeft, NSLayoutAttributeLeft}, {NSLayoutFormatAlignAllRight, NSLayoutAttributeRight}, {NSLayoutFormatAlignAllTop, NSLayoutAttributeTop},
    {NSLayoutFormatAlignAllBottom, NSLayoutAttributeBottom}, {NSLayoutFormatAlignAllLeading, NSLayoutAttributeLeading}, {NSLayoutFormatAlignAllTrailing, NSLayoutAttributeTrailing},
    {NSLayoutFormatAlignAllCenterX, NSLayoutAttributeCenterX}, {NSLayoutFormatAlignAllCenterY, NSLayoutAttributeCenterY},
    {NSLayoutFormatAlignAllLastBaseline, NSLayoutAttributeLastBaseline}, {NSLayoutFormatAlignAllFirstBaseline, NSLayoutAttributeFirstBaseline}};
  for (size_t i = 0; i < sizeof align / sizeof *align; i++)
    if (o & align[i].o) for (NSUInteger v = 1; v < found.count; v++)
      [out addObject:[self constraintWithItem:found[v - 1] attribute:align[i].a relatedBy:NSLayoutRelationEqual toItem:found[v] attribute:align[i].a multiplier:1 constant:0]];
  return out;
}
@end
