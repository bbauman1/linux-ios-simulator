#pragma once
// For code that looks for the player's class with NSClassFromString, as sign-in packages do. Apps in Swift have the whole framework.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@class UIViewController;
@interface GKBasePlayer : NSObject
@property(nullable, readonly, copy, nonatomic) NSString *displayName;
@property(nullable, readonly, retain, nonatomic) NSString *playerID;
@end
@interface GKPlayer : GKBasePlayer
@property(nonatomic, readonly, copy) NSString *alias, *displayName, *gamePlayerID, *teamPlayerID;
- (BOOL)scopedIDsArePersistent;
@end
@interface GKLocalPlayer : GKPlayer
@property(class, nonatomic, readonly) GKLocalPlayer *local;
+ (GKLocalPlayer *)localPlayer;
@property(nonatomic, readonly, getter=isAuthenticated) BOOL authenticated;
@property(nonatomic, readonly, getter=isUnderage) BOOL underage;
@property(nonatomic, copy, nullable) void (^authenticateHandler)(UIViewController *_Nullable viewController, NSError *_Nullable error);
- (void)fetchItemsForIdentityVerificationSignature:(nullable void (^)(NSURL *_Nullable publicKeyURL, NSData *_Nullable signature, NSData *_Nullable salt, uint64_t timestamp, NSError *_Nullable error))completionHandler;
- (void)generateIdentityVerificationSignatureWithCompletionHandler:(nullable void (^)(NSURL *_Nullable publicKeyUrl, NSData *_Nullable signature, NSData *_Nullable salt, uint64_t timestamp, NSError *_Nullable error))completionHandler;
@end
NS_ASSUME_NONNULL_END
