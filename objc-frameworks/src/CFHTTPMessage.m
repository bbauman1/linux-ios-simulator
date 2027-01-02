// HTTP messages and Bonjour's names in C. See CFNetwork/CFNetwork.h. frameworks/Sources/CFNetwork/HTTPMessage.swift is the same for Swift.
#import <SIMFoundation.h>
#import <CFNetwork/CFNetwork.h>
const CFStringRef kCFHTTPVersion1_0 = CFSTR("HTTP/1.0"), kCFHTTPVersion1_1 = CFSTR("HTTP/1.1"), kCFHTTPVersion2_0 = CFSTR("HTTP/2");

@interface SIMHTTPMessage : NSObject {
 @public BOOL _isRequest, _isComplete; NSString *_method, *_version, *_line; NSURL *_url; NSInteger _status; NSMutableArray<NSString *> *_names, *_values;
  NSMutableData *_head, *_body;  // _head: what came while the empty line after the fields was missing
}
@end
@implementation SIMHTTPMessage
- (instancetype)init {
  if ((self = [super init])) { _version = @"HTTP/1.1"; _method = @""; _line = @""; _names = NSMutableArray.new; _values = NSMutableArray.new; _head = NSMutableData.new; _body = NSMutableData.new; }
  return self;
}
- (NSUInteger)placeOf:(NSString *)name {
  for (NSUInteger i = 0; i < _names.count; i++) if ([_names[i] caseInsensitiveCompare:name] == NSOrderedSame) return i;
  return NSNotFound;
}
- (NSString *)field:(NSString *)name { NSUInteger i = [self placeOf:name]; return i == NSNotFound ? nil : _values[i]; }
- (void)setField:(NSString *)name to:(NSString *)value {
  NSUInteger i = [self placeOf:name];
  if (i != NSNotFound) { if (value) _values[i] = value.copy; else { [_names removeObjectAtIndex:i]; [_values removeObjectAtIndex:i]; } }
  else if (value) { [_names addObject:name.copy]; [_values addObject:value.copy]; }
}
- (void)addField:(NSString *)name value:(NSString *)value {
  NSString *old = [self field:name]; [self setField:name to:old ? [NSString stringWithFormat:@"%@, %@", old, value] : value];
}
static NSString *Text(const char *bytes, NSUInteger n) {
  return [[NSString alloc] initWithBytes:bytes length:n encoding:NSUTF8StringEncoding] ?: [[NSString alloc] initWithBytes:bytes length:n encoding:NSISOLatin1StringEncoding];
}
- (BOOL)append:(const void *)bytes count:(NSUInteger)count {
  if (_isComplete) { [_body appendBytes:bytes length:count]; return YES; }
  [_head appendBytes:bytes length:count];
  const char *all = _head.bytes; NSUInteger n = _head.length, at = 0, end = 0;
  NSMutableArray<NSString *> *lines = NSMutableArray.new;
  for (NSUInteger i = 0; i < n && !end; i++) {
    if (all[i] != '\n') continue;
    NSUInteger size = i - at; if (size && all[i - 1] == '\r') size--;  // lines end with CR LF, or only LF
    if (!size && at) end = i + 1; else [lines addObject:Text(all + at, size)];
    at = i + 1;
  }
  if (!end) { NSString *first = lines.firstObject; return !first || (_isRequest ? first.length > 0 : [first hasPrefix:@"H"]); }
  NSString *top = lines[0]; NSArray<NSString *> *parts = [top componentsSeparatedByString:@" "];
  if (_isRequest) {
    if (parts.count != 3 || ![parts[2] hasPrefix:@"HTTP/"]) return NO;
    _method = parts[0]; _version = parts[2]; _url = [NSURL URLWithString:parts[1]];
  } else {
    if (parts.count < 2 || ![parts[0] hasPrefix:@"HTTP/"] || !parts[1].integerValue) return NO;
    _version = parts[0]; _status = parts[1].integerValue; _line = top;
  }
  NSCharacterSet *space = NSCharacterSet.whitespaceCharacterSet;
  for (NSUInteger i = 1; i < lines.count; i++) {
    NSString *line = lines[i];
    if (([line hasPrefix:@" "] || [line hasPrefix:@"\t"]) && _values.count) {  // goes on from the line before
      _values[_values.count - 1] = [NSString stringWithFormat:@"%@ %@", _values.lastObject, [line stringByTrimmingCharactersInSet:space]]; continue;
    }
    NSUInteger colon = [line rangeOfString:@":"].location; if (colon == NSNotFound) return NO;
    [self addField:[line substringToIndex:colon] value:[[line substringFromIndex:colon + 1] stringByTrimmingCharactersInSet:space]];
  }
  [_body appendBytes:all + end length:n - end]; _head.length = 0; _isComplete = YES;
  NSString *host = [self field:@"Host"];
  if (_isRequest && host && _url && !_url.host) _url = [NSURL URLWithString:[NSString stringWithFormat:@"http://%@%@", host, _url.absoluteString]] ?: _url;
  return YES;
}
- (NSData *)text {
  NSMutableString *out = NSMutableString.new;
  if (_isRequest) {
    // What stands after the host, as it was written
    NSString *whole = _url.absoluteString ?: @"/", *path = whole; NSRange scheme = [whole rangeOfString:@"://"];
    if (scheme.length) {
      NSUInteger from = NSMaxRange(scheme); NSRange slash = [whole rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/?#"] options:0 range:NSMakeRange(from, whole.length - from)];
      path = slash.length ? [whole substringFromIndex:slash.location] : @"/";
    }
    path = [path componentsSeparatedByString:@"#"][0]; if (![path hasPrefix:@"/"]) path = [@"/" stringByAppendingString:path];
    [out appendFormat:@"%@ %@ %@\r\n", _method, path, _version];
    if (![self field:@"Host"] && _url.host) [out appendFormat:@"Host: %@%@\r\n", _url.host, _url.port ? [NSString stringWithFormat:@":%@", _url.port] : @""];
  } else [out appendFormat:@"%@\r\n", _line];
  for (NSUInteger i = 0; i < _names.count; i++) [out appendFormat:@"%@: %@\r\n", _names[i], _values[i]];
  [out appendString:@"\r\n"];
  NSMutableData *data = [[out dataUsingEncoding:NSUTF8StringEncoding] mutableCopy]; [data appendData:_body]; return data;
}
@end

static SIMHTTPMessage *M(CFHTTPMessageRef m) { return (__bridge SIMHTTPMessage *)(void *)m; }
static CFHTTPMessageRef Made(SIMHTTPMessage *m) CF_RETURNS_RETAINED { return (CFHTTPMessageRef)(void *)CFBridgingRetain(m); }
#define GIVE(type, value) (type)CFBridgingRetain(value)
CFHTTPMessageRef CFHTTPMessageCreateEmpty(CFAllocatorRef a, Boolean isRequest) { SIMHTTPMessage *m = SIMHTTPMessage.new; m->_isRequest = isRequest; return Made(m); }
CFHTTPMessageRef CFHTTPMessageCreateRequest(CFAllocatorRef a, CFStringRef method, CFURLRef url, CFStringRef version) {
  SIMHTTPMessage *m = SIMHTTPMessage.new; m->_isRequest = m->_isComplete = YES;
  m->_method = [(__bridge NSString *)method copy]; m->_url = (__bridge NSURL *)url; m->_version = [(__bridge NSString *)version copy]; return Made(m);
}
static NSString *Reason(CFIndex status) {
  static NSDictionary *known; static dispatch_once_t once;
  dispatch_once(&once, ^{ known = @{@100: @"Continue", @101: @"Switching Protocols", @200: @"OK", @201: @"Created", @202: @"Accepted", @204: @"No Content", @206: @"Partial Content", @301: @"Moved Permanently",
    @302: @"Found", @303: @"See Other", @304: @"Not Modified", @307: @"Temporary Redirect", @308: @"Permanent Redirect", @400: @"Bad Request", @401: @"Unauthorized", @403: @"Forbidden", @404: @"Not Found",
    @405: @"Method Not Allowed", @409: @"Conflict", @410: @"Gone", @416: @"Range Not Satisfiable", @429: @"Too Many Requests", @500: @"Internal Server Error", @501: @"Not Implemented", @502: @"Bad Gateway",
    @503: @"Service Unavailable", @504: @"Gateway Timeout"}; });
  return known[@(status)] ?: [NSHTTPURLResponse localizedStringForStatusCode:status];
}
CFHTTPMessageRef CFHTTPMessageCreateResponse(CFAllocatorRef a, CFIndex status, CFStringRef description, CFStringRef version) {
  SIMHTTPMessage *m = SIMHTTPMessage.new; m->_isComplete = YES; m->_status = status; m->_version = [(__bridge NSString *)version copy];
  m->_line = [NSString stringWithFormat:@"%@ %ld %@", m->_version, (long)status, description ? (__bridge NSString *)description : Reason(status)]; return Made(m);
}
CFHTTPMessageRef CFHTTPMessageCreateCopy(CFAllocatorRef a, CFHTTPMessageRef message) {
  SIMHTTPMessage *m = SIMHTTPMessage.new, *o = M(message);
  m->_isRequest = o->_isRequest; m->_isComplete = o->_isComplete; m->_method = o->_method; m->_version = o->_version; m->_line = o->_line; m->_url = o->_url; m->_status = o->_status;
  m->_names = o->_names.mutableCopy; m->_values = o->_values.mutableCopy; m->_head = o->_head.mutableCopy; m->_body = o->_body.mutableCopy; return Made(m);
}
Boolean CFHTTPMessageAppendBytes(CFHTTPMessageRef m, const UInt8 *bytes, CFIndex count) { return [M(m) append:bytes count:count]; }
Boolean CFHTTPMessageIsHeaderComplete(CFHTTPMessageRef m) { return M(m)->_isComplete; }
Boolean CFHTTPMessageIsRequest(CFHTTPMessageRef m) { return M(m)->_isRequest; }
CFStringRef CFHTTPMessageCopyVersion(CFHTTPMessageRef m) { return GIVE(CFStringRef, M(m)->_version); }
CFStringRef CFHTTPMessageCopyRequestMethod(CFHTTPMessageRef m) { return M(m)->_isRequest && M(m)->_isComplete ? GIVE(CFStringRef, M(m)->_method) : NULL; }
CFURLRef CFHTTPMessageCopyRequestURL(CFHTTPMessageRef m) { return M(m)->_isRequest && M(m)->_url ? GIVE(CFURLRef, M(m)->_url) : NULL; }
CFIndex CFHTTPMessageGetResponseStatusCode(CFHTTPMessageRef m) { return M(m)->_status; }
CFStringRef CFHTTPMessageCopyResponseStatusLine(CFHTTPMessageRef m) { return M(m)->_isRequest || !M(m)->_isComplete ? NULL : GIVE(CFStringRef, M(m)->_line); }
CFDataRef CFHTTPMessageCopyBody(CFHTTPMessageRef m) { return M(m)->_isComplete ? GIVE(CFDataRef, M(m)->_body.copy) : NULL; }
void CFHTTPMessageSetBody(CFHTTPMessageRef m, CFDataRef body) { M(m)->_body = [(__bridge NSData *)body mutableCopy] ?: NSMutableData.new; }
CFStringRef CFHTTPMessageCopyHeaderFieldValue(CFHTTPMessageRef m, CFStringRef name) {
  NSString *value = [M(m) field:(__bridge NSString *)name]; return value ? GIVE(CFStringRef, value) : NULL;
}
CFDictionaryRef CFHTTPMessageCopyAllHeaderFields(CFHTTPMessageRef m) {
  return M(m)->_isComplete ? GIVE(CFDictionaryRef, [NSDictionary dictionaryWithObjects:M(m)->_values forKeys:M(m)->_names]) : NULL;
}
void CFHTTPMessageSetHeaderFieldValue(CFHTTPMessageRef m, CFStringRef name, CFStringRef value) { [M(m) setField:(__bridge NSString *)name to:(__bridge NSString *)value]; }
CFDataRef CFHTTPMessageCopySerializedMessage(CFHTTPMessageRef m) { return M(m)->_isComplete ? GIVE(CFDataRef, M(m).text) : NULL; }

#pragma mark Bonjour
@interface SIMNetService : NSObject { @public NSString *_domain, *_type, *_name; NSData *_text; SInt32 _port; }
@end
@implementation SIMNetService
@end
static SIMNetService *S(CFNetServiceRef s) { return (__bridge SIMNetService *)(void *)s; }
static Boolean Unable(CFStreamError *error) { if (error) { error->domain = kCFStreamErrorDomainNetServices; error->error = kCFNetServicesErrorUnknown; } return false; }
CFNetServiceRef CFNetServiceCreate(CFAllocatorRef a, CFStringRef domain, CFStringRef type, CFStringRef name, SInt32 port) {
  SIMNetService *s = SIMNetService.new; s->_domain = [(__bridge NSString *)domain copy]; s->_type = [(__bridge NSString *)type copy]; s->_name = [(__bridge NSString *)name copy]; s->_port = port;
  return (CFNetServiceRef)(void *)CFBridgingRetain(s);
}
CFNetServiceRef CFNetServiceCreateCopy(CFAllocatorRef a, CFNetServiceRef s) {
  return CFNetServiceCreate(a, (__bridge CFStringRef)S(s)->_domain, (__bridge CFStringRef)S(s)->_type, (__bridge CFStringRef)S(s)->_name, S(s)->_port);
}
CFStringRef CFNetServiceGetDomain(CFNetServiceRef s) { return (__bridge CFStringRef)S(s)->_domain; }
CFStringRef CFNetServiceGetType(CFNetServiceRef s) { return (__bridge CFStringRef)S(s)->_type; }
CFStringRef CFNetServiceGetName(CFNetServiceRef s) { return (__bridge CFStringRef)S(s)->_name; }
CFStringRef CFNetServiceGetTargetHost(CFNetServiceRef s) { return NULL; }
SInt32 CFNetServiceGetPortNumber(CFNetServiceRef s) { return S(s)->_port; }
CFArrayRef CFNetServiceGetAddressing(CFNetServiceRef s) { return NULL; }
// A text record is a row of entries, `key=value` or only `key`, each after a byte with its length.
CFDataRef CFNetServiceCreateTXTDataWithDictionary(CFAllocatorRef a, CFDictionaryRef values) {
  NSDictionary *all = (__bridge NSDictionary *)values; NSMutableData *text = NSMutableData.new;
  for (NSString *key in [all.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
    NSMutableData *entry = [key dataUsingEncoding:NSUTF8StringEncoding].mutableCopy; id value = all[key];
    if ([value isKindOfClass:NSString.class]) value = [value dataUsingEncoding:NSUTF8StringEncoding];
    if ([value isKindOfClass:NSData.class]) { [entry appendBytes:"=" length:1]; [entry appendData:value]; }
    if (!key.length || entry.length > 255) return NULL;
    UInt8 length = (UInt8)entry.length; [text appendBytes:&length length:1]; [text appendData:entry];
  }
  return GIVE(CFDataRef, text);
}
CFDictionaryRef CFNetServiceCreateDictionaryWithTXTData(CFAllocatorRef a, CFDataRef data) {
  NSData *text = (__bridge NSData *)data; const UInt8 *p = text.bytes, *end = p + text.length; NSMutableDictionary *all = NSMutableDictionary.new;
  while (p < end) {
    NSUInteger length = *p++; if (length > (NSUInteger)(end - p)) return NULL;
    const UInt8 *equals = length ? memchr(p, '=', length) : NULL;
    NSString *key = [[NSString alloc] initWithBytes:p length:equals ? (NSUInteger)(equals - p) : length encoding:NSUTF8StringEncoding];
    if (key.length && !all[key]) all[key] = equals ? [NSData dataWithBytes:equals + 1 length:length - (equals + 1 - p)] : (id)NSData.data;
    p += length;
  }
  return GIVE(CFDictionaryRef, all);
}
Boolean CFNetServiceSetTXTData(CFNetServiceRef s, CFDataRef data) { S(s)->_text = [(__bridge NSData *)data copy]; return true; }
CFDataRef CFNetServiceGetTXTData(CFNetServiceRef s) { return (__bridge CFDataRef)S(s)->_text; }
Boolean CFNetServiceSetClient(CFNetServiceRef s, CFNetServiceClientCallBack callback, CFNetServiceClientContext *context) { return true; }
Boolean CFNetServiceRegisterWithOptions(CFNetServiceRef s, CFOptionFlags options, CFStreamError *error) { return Unable(error); }
Boolean CFNetServiceResolveWithTimeout(CFNetServiceRef s, CFTimeInterval timeout, CFStreamError *error) { return Unable(error); }
void CFNetServiceCancel(CFNetServiceRef s) {}
void CFNetServiceScheduleWithRunLoop(CFNetServiceRef s, CFRunLoopRef loop, CFStringRef mode) {}
void CFNetServiceUnscheduleFromRunLoop(CFNetServiceRef s, CFRunLoopRef loop, CFStringRef mode) {}
