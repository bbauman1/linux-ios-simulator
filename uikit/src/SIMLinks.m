// GNUstep refuses a link where ? or # follows the host at once, as in trip://paris?day=2, because it takes both for a part of
// the host. Apple's NSURL reads them. Here such a link is read with a slash after the host, and then keeps its own text.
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

static void *Slot(id object, const char *name) {
  Ivar i = object ? class_getInstanceVariable(NSURL.class, name) : NULL;
  return i ? (char *)(__bridge void *)object + ivar_getOffset(i) : NULL;
}
static Parsed *Parts(id url) { Parsed **p = Slot(url, "_data"); return p ? *p : NULL; }

static __attribute__((ns_returns_retained)) id Read(__attribute__((ns_consumed)) id url, SEL sel, NSString *text, NSURL *base) {
  NSUInteger at = EndOfHost(text);
  NSURL *made = gOld(url, sel, at == NSNotFound ? text : [text stringByReplacingCharactersInRange:NSMakeRange(at, 0) withString:@"/"], base);
  Parsed *p = Parts(made);
  if (!p) return made;
  if (at != NSNotFound) {
    p->hasNoPath = YES;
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

@interface SIMLinks : NSObject
@end
@implementation SIMLinks
+ (void)load {
  Method m = class_getInstanceMethod(NSURL.class, @selector(initWithString:relativeToURL:));
  gOld = (Init)method_getImplementation(m);
  method_setImplementation(m, (IMP)Read);
}
@end
