#import <CoreImage/CoreImage.h>
#import <SpriteKit/SpriteKit.h>
#import <SceneKit/SceneKit.h>
#import <GameKit/GameKit.h>
#import <GameplayKit/GameplayKit.h>
NS_ASSUME_NONNULL_BEGIN
/// A node of a game, written in Objective-C as the games before Swift are
@interface Ship : SKSpriteNode
@property (nonatomic) NSInteger shots;
@property (nonatomic, copy, nullable) void (^onGone)(void);
@end
@interface Flock : SKNode
@property (nonatomic) CGFloat asked;
@end
@interface GameScene : SKScene <SKPhysicsContactDelegate>
@property (nonatomic, strong, readonly) Ship *ship;
@property (nonatomic) NSInteger updates, actions, physics, sizes;
@property (nonatomic, strong, nullable) SKView *shownIn;
@end
/// What an enemy does, in states and components
@interface Chase : GKState
@property (nonatomic) NSInteger entered;
@end
@interface Rest : GKState
@property (nonatomic, weak, nullable) GKState *before;
@end
@interface Health : GKComponent
@property (nonatomic) double points;
@end
BOOL SIMPlayKinds(void);
BOOL SIMPictureKinds(void);
/// Tile maps, lights and shaders, made with the methods of their classes
@interface Board : SKTileMapNode
@end
/// The same for SceneKit's classes
@interface Rocket : SCNNode
@property (nonatomic) NSInteger fuel, moves;
@end
@interface Space : SCNScene
@property (nonatomic, strong, nullable) Rocket *rocket;
@end
BOOL SIMSpaceKinds(void);
BOOL SIMGameKinds(void);
BOOL SIMTileKinds(void);
BOOL SIMGameCenterKinds(void);
BOOL SIMOldScene(NSString *path);
NS_ASSUME_NONNULL_END
