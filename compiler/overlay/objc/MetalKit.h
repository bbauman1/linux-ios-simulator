// The names of a texture loader's options, for Swift too.
#import <Foundation/Foundation.h>


typedef NSString *MTKTextureLoaderOption NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *MTKTextureLoaderOrigin NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *MTKTextureLoaderCubeLayout NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *MTKTextureLoaderError NS_TYPED_EXTENSIBLE_ENUM;
extern MTKTextureLoaderOption _Nonnull const MTKTextureLoaderOptionAllocateMipmaps NS_SWIFT_NAME(allocateMipmaps), MTKTextureLoaderOptionGenerateMipmaps NS_SWIFT_NAME(generateMipmaps),
    MTKTextureLoaderOptionSRGB NS_SWIFT_NAME(SRGB), MTKTextureLoaderOptionTextureUsage NS_SWIFT_NAME(textureUsage), MTKTextureLoaderOptionTextureCPUCacheMode NS_SWIFT_NAME(textureCPUCacheMode),
    MTKTextureLoaderOptionTextureStorageMode NS_SWIFT_NAME(textureStorageMode), MTKTextureLoaderOptionCubeLayout NS_SWIFT_NAME(cubeLayout), MTKTextureLoaderOptionOrigin NS_SWIFT_NAME(origin),
    MTKTextureLoaderOptionLoadAsArray NS_SWIFT_NAME(loadAsArray);
extern MTKTextureLoaderOrigin _Nonnull const MTKTextureLoaderOriginTopLeft NS_SWIFT_NAME(topLeft), MTKTextureLoaderOriginBottomLeft NS_SWIFT_NAME(bottomLeft), MTKTextureLoaderOriginFlippedVertically NS_SWIFT_NAME(flippedVertically);
extern MTKTextureLoaderCubeLayout _Nonnull const MTKTextureLoaderCubeLayoutVertical NS_SWIFT_NAME(vertical);
extern MTKTextureLoaderError _Nonnull const MTKTextureLoaderErrorDomain NS_SWIFT_NAME(domain), MTKTextureLoaderErrorKey NS_SWIFT_NAME(key);
