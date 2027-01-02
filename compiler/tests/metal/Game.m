#import "Game.h"
@implementation Ship { NSMutableArray *_log; }
- (instancetype)initWithTexture:(SKTexture *)texture color:(UIColor *)color size:(CGSize)size {
  if ((self = [super initWithTexture:texture color:color size:size])) { _log = [NSMutableArray array]; _shots = 3; self.name = @"ship"; }
  return self;
}
- (void)setPosition:(CGPoint)position { [super setPosition:position]; [_log addObject:[NSValue valueWithCGPoint:position]]; }
- (void)dealloc { if (_onGone) _onGone(); }
@end
@implementation Flock
- (CGFloat)alpha { _asked += 1; return [super alpha]; }
@end
@implementation GameScene
- (instancetype)initWithSize:(CGSize)size {
  if ((self = [super initWithSize:size])) {
    self.backgroundColor = [SKColor blackColor]; self.physicsWorld.gravity = CGVectorMake(0, -10); self.physicsWorld.contactDelegate = self;
    _ship = [Ship spriteNodeWithColor:[SKColor redColor] size:CGSizeMake(20, 20)];
    _ship.position = CGPointMake(50, 50);
    [self addChild:_ship];
    Flock *flock = [Flock node]; flock.name = @"flock"; flock.position = CGPointMake(10, 10); [self addChild:flock];
    SKSpriteNode *bird = [SKSpriteNode spriteNodeWithColor:[SKColor greenColor] size:CGSizeMake(10, 10)]; bird.name = @"bird"; [flock addChild:bird];
    [_ship runAction:[SKAction sequence:@[[SKAction moveByX:20 y:0 duration:1], [SKAction runBlock:^{ self.actions += 1; }]]] withKey:@"move"];
  }
  return self;
}
- (void)didMoveToView:(SKView *)view { _shownIn = view; }
- (void)didChangeSize:(CGSize)old { _sizes += 1; }
- (void)update:(NSTimeInterval)now { _updates += 1; }
- (void)didSimulatePhysics { _physics += 1; }
@end
BOOL SIMGameKinds(void) {
  Ship *ship = [Ship spriteNodeWithImageNamed:@"nothing"], *plain = [[Ship alloc] init]; GameScene *scene = [GameScene sceneWithSize:CGSizeMake(10, 20)]; Ship *twin = [ship copy];
  return [ship isMemberOfClass:[Ship class]] && ship.shots == 3 && [plain isMemberOfClass:[Ship class]] && plain.shots == 3 && [scene isMemberOfClass:[GameScene class]] && scene.size.height == 20 && scene.ship.scene == scene
      && twin && [[scene childNodeWithName:@"//bird"] inParentHierarchy:scene] && [[SKShapeNode shapeNodeWithCircleOfRadius:5] isMemberOfClass:[SKShapeNode class]];
}

@implementation Rocket
- (instancetype)init { if ((self = [super init])) { _fuel = 7; self.geometry = [SCNBox boxWithWidth:1 height:2 length:1 chamferRadius:0]; } return self; }
- (void)setPosition:(SCNVector3)position { _moves++; super.position = position; }
@end
@implementation Space
- (instancetype)init { if ((self = [super init])) { _rocket = [Rocket node]; _rocket.position = SCNVector3Make(1, 2, 3); [self.rootNode addChildNode:_rocket]; } return self; }
@end
BOOL SIMSpaceKinds(void) {
  __weak Rocket *gone = nil;
  @autoreleasepool {
    Space *space = [Space scene]; Rocket *rocket = space.rocket; gone = rocket;
    if (![space isKindOfClass:Space.class] || ![rocket isKindOfClass:Rocket.class] || rocket.fuel != 7 || rocket.moves != 1) return NO;
    if (rocket.parentNode != space.rootNode || rocket.worldPosition.y != 2 || space.rootNode.childNodes.firstObject != rocket) return NO;
    SCNVector3 low, high; [rocket getBoundingBoxMin:&low max:&high];
    if (low.y != -1 || high.y != 1) return NO;
    low.y = -5; [rocket setBoundingBoxMin:&low max:&high]; SCNVector3 middle; CGFloat radius;
    if (![rocket getBoundingSphereCenter:&middle radius:&radius] || middle.y != -2 || ![rocket.geometry getBoundingBoxMin:&low max:NULL] || low.y != -1) return NO;
    if ([[SCNNode node] getBoundingBoxMin:&low max:&high]) return NO;
    [rocket removeFromParentNode]; if (rocket.parentNode || space.rootNode.childNodes.count) return NO;
  }
  // Names that Swift writes in backticks
  if ([SCNPhysicsBody staticBody].type != SCNPhysicsBodyTypeStatic || [SCNAction repeatAction:[SCNAction waitForDuration:2] count:3].duration != 6) return NO;
  if ([SKAction repeatAction:[SKAction waitForDuration:2] count:3].duration != 6) return NO;
  // simd's values, which are the same structures in both languages
  SCNNode *node = [SCNNode node]; simd_float4x4 m = matrix_identity_float4x4; m.columns[3] = simd_make_float4(1, 2, 3, 1); node.simdTransform = m;
  if (node.position.y != 2 || node.simdWorldTransform.columns[3].z != 3 || node.simdOrientation.vector.w != 1) return NO;
  SCNText *text = [SCNText textWithString:@"A" extrusionDepth:1]; text.font = [UIFont systemFontOfSize:20]; if (text.font.pointSize != 20) return NO;
  // Shapes from plain arrays, as older games make them
  SCNVector3 corners[] = {{0, 0, 0}, {2, 0, 0}, {0, 3, 0}}; uint16_t order[] = {0, 1, 2};
  SCNGeometrySource *source = [SCNGeometrySource geometrySourceWithVertices:corners count:3];
  SCNGeometryElement *face = [SCNGeometryElement geometryElementWithData:[NSData dataWithBytes:order length:sizeof order] primitiveType:SCNGeometryPrimitiveTypeTriangles primitiveCount:1 bytesPerIndex:2];
  SCNVector3 high; if (![[SCNGeometry geometryWithSources:@[source] elements:@[face]] getBoundingBoxMin:NULL max:&high] || high.x != 2 || high.y != 3) return NO;
  return gone == nil;
}

/// Has only two of the methods, as most apps do
@interface Opponent : NSObject <GKMatchDelegate, GKMatchmakerViewControllerDelegate, GKLocalPlayerListener>
@end
@implementation Opponent
- (void)match:(GKMatch *)match didReceiveData:(NSData *)data fromRemotePlayer:(GKPlayer *)player {}
- (void)matchmakerViewControllerWasCancelled:(GKMatchmakerViewController *)controller {}
@end

BOOL SIMGameCenterKinds(void) {
  Opponent *other = [Opponent new]; GKMatch *match = [GKMatch new]; match.delegate = other;
  if (match.delegate != other || [match.delegate respondsToSelector:@selector(match:didFailWithError:)]) return NO;
  NSError *error; if ([match sendDataToAllPlayers:[NSData data] withDataMode:GKMatchSendDataReliable error:&error] || !error) return NO;
  [GKLocalPlayer.localPlayer registerListener:other]; [GKLocalPlayer.localPlayer unregisterListener:other];
  GKTurnBasedMatch *turns = [GKTurnBasedMatch new]; if (turns.status != GKTurnBasedMatchStatusUnknown) return NO;
  GKLeaderboardViewController *board = [GKLeaderboardViewController new]; board.timeScope = GKLeaderboardTimeScopeAllTime;
  return board.timeScope == GKLeaderboardTimeScopeAllTime;
}

/// As Xcode's first template for games reads its scene
BOOL SIMOldScene(NSString *path) {
  NSData *data = [NSData dataWithContentsOfFile:path];
  NSKeyedUnarchiver *reader = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
  [reader setClass:GameScene.class forClassName:@"SKScene"];
  SKScene *scene = [reader decodeObjectForKey:NSKeyedArchiveRootObjectKey]; [reader finishDecoding];
  return [scene isKindOfClass:GameScene.class] && [scene childNodeWithName:@"ship"] && [[NSKeyedUnarchiver unarchiveObjectWithFile:path] isKindOfClass:SKScene.class];
}
