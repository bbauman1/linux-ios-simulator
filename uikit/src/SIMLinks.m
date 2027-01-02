// GNUstep refuses a link where ? or # follows the host at once, as in trip://paris?day=2, because it takes both for a part of
// the host. Apple's NSURL reads them. Here such a link is read with a slash after the host, and then keeps its own text.
// It refuses letters where a port goes as well, as in ssh://git@host:folder/file, and a host with signs, as in a&b. Both are kept, and
// a port that isn't a number reads as nil, as on iOS.
// It also gives a relative link the query of its base: "next" from a.com/b?x=1 is a.com/next, not a.com/next?x=1.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

typedef __attribute__((ns_returns_retained)) id (*Init)(__attribute__((ns_consumed)) id, SEL, NSString *, NSURL *);
static Init gOld;
// The start of what NSURL keeps in _data. See parsedURL in GNUstep's NSURL.m.
typedef struct {
  void *absolute;
  char *scheme, *user, *password, *host, *port, *path, *parameters, *query, *fragment;
  BOOL pathIsAbsolute, emptyPath, hasNoPath;
} Parsed;

// Where the slash is missing, or NSNotFound.
static NSUInteger EndOfHost(NSString *s) {
  if (![s isKindOfClass:NSString.class]) return NSNotFound;
  NSRange slashes = [s rangeOfString:@"//"];
  if (slashes.location == NSNotFound) return NSNotFound;
  if (slashes.location) {
    NSString *scheme = [s substringToIndex:slashes.location];
    if (![scheme hasSuffix:@":"] || [scheme rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/?#"]].length) return NSNotFound;
    if ([@[ @"file:", @"data:", @"mailto:" ] containsObject:scheme.lowercaseString]) return NSNotFound;
  }
  NSUInteger start = NSMaxRange(slashes);
  NSRange end = [s rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/?#"] options:0 range:NSMakeRange(start, s.length - start)];
  return end.length && [s characterAtIndex:end.location] != '/' ? end.location : NSNotFound;
}

// Where the host and the port of a link are. NSNotFound without them, and for a host that is a number in brackets.
static void FindHost(NSString *s, NSRange *host, NSRange *port) {
  *host = *port = NSMakeRange(NSNotFound, 0);
  NSCharacterSet *ends = [NSCharacterSet characterSetWithCharactersInString:@"/?#"];
  NSRange slashes = [s isKindOfClass:NSString.class] ? [s rangeOfString:@"//"] : *host;
  if (slashes.location == NSNotFound || slashes.location < 2 || [s characterAtIndex:slashes.location - 1] != ':') return;
  if ([s rangeOfCharacterFromSet:ends].location < slashes.location) return;
  NSUInteger start = NSMaxRange(slashes), end = [s rangeOfCharacterFromSet:ends options:0 range:NSMakeRange(start, s.length - start)].location;
  if (end == NSNotFound) end = s.length;
  NSRange name = [s rangeOfString:@"@" options:NSBackwardsSearch range:NSMakeRange(start, end - start)];
  if (name.length) start = NSMaxRange(name);
  if (start >= end || [s characterAtIndex:start] == '[') return;
  for (NSUInteger i = start; i < end; i++) {
    unichar c = [s characterAtIndex:i];
    if (c <= ' ' || c > '~' || strchr("\"<>\\^`{|}%", c)) return;  // Not in any part of a link, or GNUstep reads it itself.
  }
  NSRange colon = [s rangeOfString:@":" options:0 range:NSMakeRange(start, end - start)];
  *host = NSMakeRange(start, (colon.length ? colon.location : end) - start);
  if (colon.length) *port = NSMakeRange(NSMaxRange(colon), end - NSMaxRange(colon));
}
// The link with a stand-in of the same length for a part that has other characters than GNUstep allows there.
static NSString *Covered(NSString *s, NSRange *part, NSString *allowed, NSString *cover) {
  BOOL odd = part->length && [s rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:allowed] invertedSet] options:0 range:*part].length;
  if (!odd) { part->length = 0; return s; }
  return [s stringByReplacingCharactersInRange:*part withString:[@"" stringByPaddingToLength:part->length withString:cover startingAtIndex:0]];
}
static void Uncover(char *kept, NSString *s, NSRange part) {
  if (part.length && kept && strlen(kept) == part.length) memcpy(kept, [s substringWithRange:part].UTF8String, part.length);
}

static void *Slot(id object, const char *name) {
  Ivar i = object ? class_getInstanceVariable(NSURL.class, name) : NULL;
  return i ? (char *)(__bridge void *)object + ivar_getOffset(i) : NULL;
}
static Parsed *Parts(id url) { Parsed **p = Slot(url, "_data"); return p ? *p : NULL; }

static __attribute__((ns_returns_retained)) id Read(__attribute__((ns_consumed)) id url, SEL sel, NSString *text, NSURL *base) {
  NSUInteger at = EndOfHost(text);
  NSRange host, port;
  FindHost(text, &host, &port);
  NSString *known = Covered(text, &port, @"0123456789", @"0");
  known = Covered(known, &host, @"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.!~*'()", @"x");
  NSURL *made = gOld(url, sel, at == NSNotFound ? known : [known stringByReplacingCharactersInRange:NSMakeRange(at, 0) withString:@"/"], base);
  Parsed *p = Parts(made);
  if (!p) return made;
  Uncover(p->port, text, port);
  Uncover(p->host, text, host);
  if (at != NSNotFound) p->hasNoPath = YES;
  if (at != NSNotFound || port.length || host.length) {
    void **own = Slot(made, "_urlString");
    void *before = *own;
    *own = (__bridge_retained void *)[text copy];
    if (before) (void)(__bridge_transfer id)before;
  }
  // What was taken over from the base is the same memory.
  Parsed *from = base && text.length ? Parts(made.baseURL) : NULL;
  if (from) {
    unichar first = [text characterAtIndex:0];
    if (p->fragment == from->fragment) p->fragment = NULL;
    if (p->query == from->query && first != '#') p->query = NULL;
    if (p->parameters == from->parameters && first != '#' && first != '?') p->parameters = NULL;
  }
  return made;
}

static NSNumber *(*gPort)(id, SEL);
static NSNumber *Port(id url, SEL sel) {
  Parsed *p = Parts(url);
  return p && p->port && strspn(p->port, "0123456789") != strlen(p->port) ? nil : gPort(url, sel);
}

@interface SIMLinks : NSObject
@end
@implementation SIMLinks
+ (void)load {
  Method m = class_getInstanceMethod(NSURL.class, @selector(initWithString:relativeToURL:));
  gOld = (Init)method_getImplementation(m);
  method_setImplementation(m, (IMP)Read);
  m = class_getInstanceMethod(NSURL.class, @selector(port));
  gPort = (NSNumber * (*)(id, SEL)) method_getImplementation(m);
  method_setImplementation(m, (IMP)Port);
}
@end
