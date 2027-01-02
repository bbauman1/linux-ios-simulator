// EAGL and GLKit over EGL. Mesa's surfaceless platform needs neither a GPU nor a display.
#import <CoreFoundation/CoreFoundation.h>
#import <GLKit/GLKit.h>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>

NSString *const kEAGLDrawablePropertyRetainedBacking = @"EAGLDrawablePropertyRetainedBacking", *const kEAGLDrawablePropertyColorFormat = @"EAGLDrawablePropertyColorFormat";
NSString *const kEAGLColorFormatRGBA8 = @"EAGLColorFormatRGBA8", *const kEAGLColorFormatRGB565 = @"EAGLColorFormat565", *const kEAGLColorFormatSRGBA8 = @"EAGLColorFormatSRGBA8";

static EGLDisplay Display(void) {
  static EGLDisplay d; static dispatch_once_t once;
  dispatch_once(&once, ^{
    PFNEGLGETPLATFORMDISPLAYEXTPROC get = (void *)eglGetProcAddress("eglGetPlatformDisplayEXT");
    d = get ? get(EGL_PLATFORM_SURFACELESS_MESA, EGL_DEFAULT_DISPLAY, NULL) : EGL_NO_DISPLAY;
    if (!d || !eglInitialize(d, NULL, NULL)) { d = EGL_NO_DISPLAY; NSLog(@"OpenGL ES needs Mesa's EGL driver (package libegl-mesa0)"); }
    eglBindAPI(EGL_OPENGL_ES_API);
  });
  return d;
}

@interface EAGLSharegroup () { @public EGLContext _root; }  // its objects live as long as this context
@end
@implementation EAGLSharegroup
- (void)dealloc { if (_root) eglDestroyContext(Display(), _root); }
@end

static EGLContext Make(EGLContext shared) {
  EGLDisplay d = Display();
  if (!d) return EGL_NO_CONTEXT;
  eglBindAPI(EGL_OPENGL_ES_API);  // per thread
  EGLint wants[] = {EGL_SURFACE_TYPE, 0, EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_NONE}, n = 0;
  EGLConfig config;
  if (!eglChooseConfig(d, wants, &config, 1, &n) || !n) return EGL_NO_CONTEXT;
  // An ES 3 context runs ES 2 code too, and GLKView needs ES 3's multisampling.
  return eglCreateContext(d, config, shared, (EGLint[]){EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE});
}

static _Thread_local void *current;  // retained
@implementation EAGLContext { EGLContext _egl; GLuint _shown; NSMapTable *_layers; }
- (instancetype)init { return nil; }
- (instancetype)initWithAPI:(EAGLRenderingAPI)api { return [self initWithAPI:api sharegroup:[EAGLSharegroup new]]; }
- (instancetype)initWithAPI:(EAGLRenderingAPI)api sharegroup:(EAGLSharegroup *)group {
  if (api == kEAGLRenderingAPIOpenGLES1 || !(self = [super init])) return nil;
  if (!group->_root) group->_root = Make(EGL_NO_CONTEXT);
  _egl = group->_root ? Make(group->_root) : EGL_NO_CONTEXT;
  if (!_egl) return nil;
  _API = api; _sharegroup = group;
  return self;
}
- (void)dealloc { if (_egl) eglDestroyContext(Display(), _egl); }
+ (EAGLContext *)currentContext { return (__bridge EAGLContext *)current; }
+ (BOOL)setCurrentContext:(EAGLContext *)c {
  if (c == (__bridge id)current) return YES;
  if (!eglMakeCurrent(Display(), EGL_NO_SURFACE, EGL_NO_SURFACE, c ? c->_egl : EGL_NO_CONTEXT)) return NO;
  void *old = current;
  current = (__bridge_retained void *)c;
  if (old) { id gone = (__bridge_transfer id)old; (void)gone; }
  return YES;
}
#pragma mark Layers
- (BOOL)renderbufferStorage:(NSUInteger)target fromDrawable:(id<EAGLDrawable>)drawable {
  if (![(id)drawable isKindOfClass:CALayer.class]) return NO;
  CALayer *l = (CALayer *)drawable;
  GLint name = 0;
  glGetIntegerv(GL_RENDERBUFFER_BINDING, &name);
  glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, MAX(1, (GLsizei)round(l.bounds.size.width * l.contentsScale)), MAX(1, (GLsizei)round(l.bounds.size.height * l.contentsScale)));
  if (!_layers) _layers = [NSMapTable strongToWeakObjectsMapTable];
  [_layers setObject:l forKey:@(name)];
  return glGetError() == GL_NO_ERROR;
}
- (BOOL)presentRenderbuffer:(NSUInteger)target;
{
  GLint name = 0, w = 0, h = 0;
  glGetIntegerv(GL_RENDERBUFFER_BINDING, &name);
  CALayer *l = [_layers objectForKey:@(name)];
  if (!l) return NO;
  glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_WIDTH, &w);
  glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_HEIGHT, &h);
  GLint before = 0;
  glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &before);
  if (!_shown) glGenFramebuffers(1, &_shown);
  glBindFramebuffer(GL_READ_FRAMEBUFFER, _shown);
  glFramebufferRenderbuffer(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, name);
  extern CGImageRef SIMReadFramebuffer(GLint w, GLint h, BOOL opaque) CF_RETURNS_RETAINED;
  CGImageRef i = SIMReadFramebuffer(w, h, l.opaque);
  glBindFramebuffer(GL_READ_FRAMEBUFFER, before);
  l.contents = (__bridge_transfer id)i;
  return i != NULL;
}
@end

@implementation CAEAGLLayer
@synthesize drawableProperties = _drawableProperties;
@end

/// The bound read framebuffer, the right way up. OpenGL's first row is the bottom one.
CGImageRef SIMReadFramebuffer(GLint w, GLint h, BOOL opaque) {
  size_t stride = (size_t)w * 4;
  uint8_t *px = malloc(stride * h), *up = malloc(stride * h);
  GLint pack = 4, buffer = 0;
  glGetIntegerv(GL_PACK_ALIGNMENT, &pack);
  glGetIntegerv(GL_PIXEL_PACK_BUFFER_BINDING, &buffer);
  glPixelStorei(GL_PACK_ALIGNMENT, 4);
  glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
  glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, px);
  glPixelStorei(GL_PACK_ALIGNMENT, pack);
  glBindBuffer(GL_PIXEL_PACK_BUFFER, buffer);
  for (GLint y = 0; y < h; y++) memcpy(up + y * stride, px + (h - 1 - y) * stride, stride);
  free(px);
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGDataProviderRef data = CGDataProviderCreateWithData(NULL, up, stride * h, NULL);
  CGImageRef i = CGImageCreate(w, h, 8, 32, stride, rgb, (CGBitmapInfo)(opaque ? kCGImageAlphaNoneSkipLast : kCGImageAlphaPremultipliedLast), data, NULL, false, kCGRenderingIntentDefault);
  CGDataProviderRelease(data);
  CGColorSpaceRelease(rgb);
  free(up);  // the image has a copy
  return i;
}

@implementation GLKView { GLuint _drawInto, _color, _depth, _resolved, _texture; CGSize _size; }
+ (Class)layerClass { return CAEAGLLayer.class; }
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f context:(EAGLContext *_Nonnull)nil]; }
- (instancetype)initWithFrame:(CGRect)f context:(EAGLContext *)c {
  if ((self = [super initWithFrame:f])) { _context = c; _enableSetNeedsDisplay = YES; self.opaque = YES; }
  return self;
}
- (void)dealloc { [self deleteDrawable]; }
- (CGSize)pixels {
  CGFloat scale = self.window.screen.scale ?: UIScreen.mainScreen.scale;
  return CGSizeMake(MAX(1, round(self.bounds.size.width * scale)), MAX(1, round(self.bounds.size.height * scale)));
}
- (NSInteger)drawableWidth { return _drawInto ? _size.width : 0; }
- (NSInteger)drawableHeight { return _drawInto ? _size.height : 0; }
#define FORMAT(type, get, set) - (void)set:(type)v { if (_##get != v) { _##get = v; [self deleteDrawable]; } }
FORMAT(GLKViewDrawableDepthFormat, drawableDepthFormat, setDrawableDepthFormat)
FORMAT(GLKViewDrawableStencilFormat, drawableStencilFormat, setDrawableStencilFormat)
FORMAT(GLKViewDrawableMultisample, drawableMultisample, setDrawableMultisample)
- (void)setContext:(EAGLContext *)c { if (c != _context) { [self deleteDrawable]; _context = c; } }
- (void)deleteDrawable {
  if (!_drawInto) return;
  EAGLContext *before = EAGLContext.currentContext;
  [EAGLContext setCurrentContext:_context];
  glDeleteFramebuffers(2, (GLuint[]){_drawInto, _resolved});
  glDeleteRenderbuffers(3, (GLuint[]){_color, _depth, _texture});
  _drawInto = _resolved = _color = _depth = _texture = 0;
  if (before != _context) [EAGLContext setCurrentContext:before];
}
- (void)bindDrawable {
  if (!_context) return;
  CGSize size = [self pixels];
  if (_drawInto && !CGSizeEqualToSize(size, _size)) [self deleteDrawable];
  [EAGLContext setCurrentContext:_context];
  if (!_drawInto) {
    _size = size;
    GLsizei w = size.width, h = size.height, samples = _drawableMultisample == GLKViewDrawableMultisample4X ? 4 : 0;
    glGenFramebuffers(1, &_drawInto);
    glBindFramebuffer(GL_FRAMEBUFFER, _drawInto);
    glGenRenderbuffers(1, &_color);
    glBindRenderbuffer(GL_RENDERBUFFER, _color);
    glRenderbufferStorageMultisample(GL_RENDERBUFFER, samples, GL_RGBA8, w, h);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, _color);
    BOOL stencil = _drawableStencilFormat != GLKViewDrawableStencilFormatNone;
    if (stencil || _drawableDepthFormat != GLKViewDrawableDepthFormatNone) {
      glGenRenderbuffers(1, &_depth);
      glBindRenderbuffer(GL_RENDERBUFFER, _depth);
      glRenderbufferStorageMultisample(GL_RENDERBUFFER, samples, stencil ? GL_DEPTH24_STENCIL8 : _drawableDepthFormat == GLKViewDrawableDepthFormat16 ? GL_DEPTH_COMPONENT16 : GL_DEPTH_COMPONENT24, w, h);
      glFramebufferRenderbuffer(GL_FRAMEBUFFER, stencil ? GL_DEPTH_STENCIL_ATTACHMENT : GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, _depth);
    }
    if (samples) {
      glGenFramebuffers(1, &_resolved);
      glBindFramebuffer(GL_FRAMEBUFFER, _resolved);
      glGenRenderbuffers(1, &_texture);
      glBindRenderbuffer(GL_RENDERBUFFER, _texture);
      glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, w, h);
      glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, _texture);
    }
  }
  glBindFramebuffer(GL_FRAMEBUFFER, _drawInto);
  glViewport(0, 0, (GLsizei)_size.width, (GLsizei)_size.height);
}
- (CGImageRef)render CF_RETURNS_RETAINED {
  if (!_context || CGRectIsEmpty(self.bounds)) return NULL;
  [self bindDrawable];
  if (_delegate) [_delegate glkView:self drawInRect:self.bounds]; else [self drawRect:self.bounds];
  GLint w = _size.width, h = _size.height;
  if (_resolved) {
    glBindFramebuffer(GL_READ_FRAMEBUFFER, _drawInto);
    glBindFramebuffer(GL_DRAW_FRAMEBUFFER, _resolved);
    GLboolean scissor = glIsEnabled(GL_SCISSOR_TEST);
    glDisable(GL_SCISSOR_TEST);
    glBlitFramebuffer(0, 0, w, h, 0, 0, w, h, GL_COLOR_BUFFER_BIT, GL_NEAREST);
    if (scissor) glEnable(GL_SCISSOR_TEST);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, _resolved);
  } else {
    glBindFramebuffer(GL_READ_FRAMEBUFFER, _drawInto);
  }
  CGImageRef i = SIMReadFramebuffer(w, h, self.opaque);
  glBindFramebuffer(GL_FRAMEBUFFER, _drawInto);
  return i;
}
- (void)display {
  CGImageRef i = [self render];
  if (i) self.layer.contents = (__bridge_transfer id)i;
}
- (void)displayLayer:(CALayer *)l { [self display]; }
- (void)drawRect:(CGRect)r {}
- (void)setNeedsDisplay { if (_enableSetNeedsDisplay) [super setNeedsDisplay]; }
- (UIImage *)snapshot {
  CGImageRef i = [self render];
  UIImage *image = i ? [UIImage imageWithCGImage:i scale:_size.width / self.bounds.size.width orientation:UIImageOrientationUp] : [UIImage new];
  CGImageRelease(i);
  return image;
}
@end
