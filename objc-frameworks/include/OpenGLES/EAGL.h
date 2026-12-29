// OpenGL ES contexts, drawn by Mesa on the CPU. Clean room, from public documentation.
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSUInteger, EAGLRenderingAPI) { kEAGLRenderingAPIOpenGLES1 = 1, kEAGLRenderingAPIOpenGLES2, kEAGLRenderingAPIOpenGLES3 };

@interface EAGLSharegroup : NSObject
@property(nullable, copy) NSString *debugLabel;
@end

@interface EAGLContext : NSObject
- (instancetype)init __attribute__((unavailable));
/// nil for OpenGL ES 1.
- (nullable instancetype)initWithAPI:(EAGLRenderingAPI)api;
- (nullable instancetype)initWithAPI:(EAGLRenderingAPI)api sharegroup:(EAGLSharegroup *)sharegroup;
+ (BOOL)setCurrentContext:(nullable EAGLContext *)context;
+ (nullable EAGLContext *)currentContext;
@property(readonly) EAGLRenderingAPI API;
@property(readonly) EAGLSharegroup *sharegroup;
@property(nullable, copy) NSString *debugLabel;
@property(getter=isMultiThreaded) BOOL multiThreaded;
@end
NS_ASSUME_NONNULL_END
