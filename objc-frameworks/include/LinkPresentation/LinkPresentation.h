#pragma once
// Previews of web links. Nothing is fetched here: a request ends with LPErrorMetadataFetchFailed.
#import <CoreGraphics/SIMAppleMacros.h>
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
extern NSErrorDomain const LPErrorDomain;
typedef NS_ERROR_ENUM(LPErrorDomain, LPErrorCode) {
    LPErrorUnknown = 1, LPErrorMetadataFetchFailed, LPErrorMetadataFetchCancelled, LPErrorMetadataFetchTimedOut, LPErrorMetadataFetchNotAllowed,
};
@interface LPLinkMetadata : NSObject <NSCopying>
@property(nullable, nonatomic, retain) NSURL *originalURL;
@property(nullable, nonatomic, retain) NSURL *URL;
@property(nullable, nonatomic, copy) NSString *title;
#ifndef __swift__  // Swift has an NSItemProvider of its own
@property(nullable, nonatomic, retain) NSItemProvider *iconProvider;
@property(nullable, nonatomic, retain) NSItemProvider *imageProvider;
@property(nullable, nonatomic, retain) NSItemProvider *videoProvider;
#endif
@property(nullable, nonatomic, retain) NSURL *remoteVideoURL;
@end
@interface LPMetadataProvider : NSObject
- (void)startFetchingMetadataForURL:(NSURL *)URL completionHandler:(void (^)(LPLinkMetadata *_Nullable metadata, NSError *_Nullable error))completionHandler;
- (void)startFetchingMetadataForRequest:(NSURLRequest *)request completionHandler:(void (^)(LPLinkMetadata *_Nullable metadata, NSError *_Nullable error))completionHandler;
- (void)cancel;
@property(nonatomic) BOOL shouldFetchSubresources;
@property(nonatomic) NSTimeInterval timeout;
@end
/// Shows the title and the host.
@interface LPLinkView : UIView
- (instancetype)initWithURL:(NSURL *)URL;
- (instancetype)initWithMetadata:(LPLinkMetadata *)metadata;
@property(nonatomic, copy) LPLinkMetadata *metadata;
@end
NS_ASSUME_NONNULL_END
