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

@implementation Board
@end

BOOL SIMTileKinds(void) {
  SKTileDefinition *grass = [SKTileDefinition tileDefinitionWithTexture:[SKTexture textureWithImageNamed:@"grass"] size:CGSizeMake(8, 8)]; grass.name = @"grass";
  SKTileGroup *field = [SKTileGroup tileGroupWithTileDefinition:grass];
  SKTileGroup *edge = [SKTileGroup tileGroupWithRules:@[[SKTileGroupRule tileGroupRuleWithAdjacency:SKTileAdjacencyAll tileDefinitions:@[grass]]]];
  SKTileSet *set = [SKTileSet tileSetWithTileGroups:@[field, edge] tileSetType:SKTileSetTypeGrid];
  Board *board = [Board tileMapNodeWithTileSet:set columns:4 rows:3 tileSize:CGSizeMake(8, 8)];
  if (![board isKindOfClass:Board.class] || board.numberOfColumns != 4 || board.mapSize.width != 32) return NO;
  [board setTileGroup:field forColumn:1 row:2];
  if (![[board tileDefinitionAtColumn:1 row:2].name isEqualToString:@"grass"] || [board tileGroupAtColumn:0 row:0]) return NO;
  if (![[SKTileMapNode tileMapNodeWithTileSet:set columns:2 rows:2 tileSize:CGSizeMake(8, 8) fillWithTileGroup:field] tileGroupAtColumn:1 row:1]) return NO;

  SKShader *shader = [SKShader shaderWithSource:@"void main() { gl_FragColor = vec4(u_amount); }" uniforms:@[[SKUniform uniformWithName:@"u_amount" float:0.5]]];
  shader.attributes = @[[SKAttribute attributeWithName:@"a_age" type:SKAttributeTypeFloat]];
  board.shader = shader; [board setValue:[SKAttributeValue valueWithFloat:3] forAttributeNamed:@"a_age"];
  if ([shader uniformNamed:@"u_amount"].floatValue != 0.5f || [board valueForAttributeNamed:@"a_age"].floatValue != 3 || ![SKShader shader]) return NO;
  if ([SKUniform uniformWithName:@"p" vectorFloat3:simd_make_float3(1, 2, 3)].vectorFloat3Value.z != 3) return NO;

  SKLightNode *lamp = [SKLightNode node]; lamp.falloff = 2; lamp.categoryBitMask = 4; lamp.ambientColor = UIColor.grayColor; board.lightingBitMask = 4;
  SKFieldNode *pull = [SKFieldNode radialGravityField]; [pull runAction:[SKAction strengthTo:5 duration:0]];
  vector_float2 bent[] = {{0, 0}, {1, 0}, {0, 2}, {1, 1}};
  SKWarpGeometryGrid *grid = [SKWarpGeometryGrid gridWithColumns:1 rows:1 sourcePositions:NULL destPositions:bent];
  if ([grid destPositionAtIndex:2].y != 2 || [grid sourcePositionAtIndex:2].y != 1 || [[SKWarpGeometryGrid grid] gridByReplacingDestPositions:bent].vertexCount != 4) return NO;
  SKConstraint *near = [SKConstraint distance:[SKRange rangeWithLowerLimit:1 upperLimit:2] toNode:lamp];
  return near.enabled && lamp.enabled && [lamp isEqualToNode:lamp] && ![SKNode nodeWithFileNamed:@"nothing"] && [SKReferenceNode referenceNodeWithFileNamed:@"nothing"].children.count == 0;
}

@implementation Chase
- (BOOL)isValidNextState:(Class)next { return next == Rest.class; }
- (void)didEnterWithPreviousState:(GKState *)previous { self.entered += 1; }
@end
@implementation Rest
- (void)didEnterWithPreviousState:(GKState *)previous { self.before = previous; }
@end
@implementation Health
- (void)updateWithDeltaTime:(NSTimeInterval)seconds { self.points += seconds; }
@end

BOOL SIMPlayKinds(void) {
  Chase *chase = [Chase state]; Rest *rest = [Rest state]; GKStateMachine *mind = [GKStateMachine stateMachineWithStates:@[chase, rest]];
  if (![mind enterState:Chase.class] || [mind enterState:Chase.class] || ![mind enterState:Rest.class] || chase.entered != 1 || rest.before != chase || mind.currentState != rest) return NO;
  if ([mind stateForClass:Chase.class] != chase || rest.stateMachine != mind) return NO;

  GKEntity *enemy = [GKEntity entity]; Health *health = [Health new]; [enemy addComponent:health]; [enemy updateWithDeltaTime:2];
  GKComponentSystem<Health *> *all = [[GKComponentSystem alloc] initWithComponentClass:Health.class]; [all addComponentWithEntity:enemy]; [all updateWithDeltaTime:1];
  if (health.points != 3 || [enemy componentForClass:Health.class] != health || all.components.count != 1 || all[0] != health) return NO;
  [enemy removeComponentForClass:Health.class]; if (enemy.components.count) return NO;

  GKGridGraph<GKGridGraphNode *> *grid = [GKGridGraph graphFromGridStartingAt:(vector_int2){0, 0} width:3 height:3 diagonalsAllowed:NO];
  GKGridGraphNode *from = [grid nodeAtGridPosition:(vector_int2){0, 0}], *to = [grid nodeAtGridPosition:(vector_int2){2, 0}];
  if ([from findPathToNode:to].count != 3) return NO;
  [grid removeNodes:@[[grid nodeAtGridPosition:(vector_int2){1, 0}]]];
  if ([grid findPathFromNode:from toNode:to].count != 5 || grid.nodes.count != 8 || [grid nodeAtGridPosition:(vector_int2){1, 0}]) return NO;

  vector_float2 square[] = {{4, 4}, {4, 6}, {6, 6}, {6, 4}}; GKPolygonObstacle *wall = [GKPolygonObstacle obstacleWithPoints:square count:4];
  GKObstacleGraph *around = [GKObstacleGraph graphWithObstacles:@[wall] bufferRadius:0.5];
  GKGraphNode2D *a = [GKGraphNode2D nodeWithPoint:(vector_float2){0, 5}], *b = [GKGraphNode2D nodeWithPoint:(vector_float2){10, 5}];
  [around connectNodeUsingObstacles:a]; [around connectNodeUsingObstacles:b];
  if (wall.vertexCount != 4 || [around findPathFromNode:a toNode:b].count < 3) return NO;

  GKQuadtree<NSString *> *tree = [GKQuadtree quadtreeWithBoundingQuad:(GKQuad){{0, 0}, {10, 10}} minimumCellSize:1]; [tree addElement:@"here" withPoint:(vector_float2){1, 1}];
  if ([tree elementsInQuad:(GKQuad){{0, 0}, {2, 2}}].count != 1 || [tree elementsInQuad:(GKQuad){{5, 5}, {9, 9}}].count) return NO;

  GKRuleSystem *rules = [GKRuleSystem new]; __block int asked = 0;
  [rules addRule:[GKRule ruleWithBlockPredicate:^BOOL(GKRuleSystem *s) { asked += 1; return YES; } action:^(GKRuleSystem *s) { [s assertFact:@"near" grade:0.5]; }]]; [rules evaluate];
  if (!asked || [rules gradeForFact:@"near"] != 0.5f) return NO;
  GKRandomDistribution *die = [GKRandomDistribution d6]; for (int i = 0; i < 50; i++) { NSInteger n = [die nextInt]; if (n < 1 || n > 6) return NO; }
  if ([[GKMersenneTwisterRandomSource alloc] initWithSeed:5].nextInt != [[GKMersenneTwisterRandomSource alloc] initWithSeed:5].nextInt) return NO;
  GKAgent2D *hunter = [GKAgent2D new], *prey = [GKAgent2D new]; prey.position = (vector_float2){100, 0}; hunter.maxSpeed = 10; hunter.maxAcceleration = 10;
  hunter.behavior = [GKBehavior behaviorWithGoal:[GKGoal goalToSeekAgent:prey] weight:1]; for (int i = 0; i < 30; i++) [hunter updateWithDeltaTime:0.1];
  return hunter.position.x > 1;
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

BOOL SIMPictureKinds(void) {
  // Core Image as older Objective-C code calls it
  CIImage *red = [[CIImage imageWithColor:[CIColor colorWithString:@"1 0 0"]] imageByCroppingToRect:CGRectMake(0, 0, 4, 4)];
  CIFilter *turn = [CIFilter filterWithName:@"CIHueAdjust" keysAndValues:kCIInputImageKey, red, kCIInputAngleKey, @2, nil];
  if ([[turn valueForKey:kCIInputAngleKey] doubleValue] != 2 || turn.outputImage.extent.size.width != 4 || [CIFilter filterWithName:@"Nothing" keysAndValues:nil]) return NO;
  CIVector *v = [CIVector vectorWithString:@"[1 2.5]"]; if (v.Y != 2.5 || ![v.stringRepresentation isEqualToString:@"[1 2.5]"]) return NO;
  if ([CIVector vectorWithCGAffineTransform:CGAffineTransformMakeTranslation(3, 4)].CGAffineTransformValue.ty != 4) return NO;
  if (![[red imageBySettingProperties:@{@"a": @1}].properties[@"a"] isEqual:@1] || [red imageByInsertingIntermediate].extent.size.height != 4) return NO;
  CISampler *near = [CISampler samplerWithImage:red keysAndValues:kCISamplerFilterMode, kCISamplerFilterNearest, nil]; if (near.extent.size.width != 4) return NO;
  CIImageAccumulator *sum = [CIImageAccumulator imageAccumulatorWithExtent:CGRectMake(0, 0, 4, 4) format:kCIFormatRGBA8]; [sum setImage:red]; return sum.image.extent.size.width == 4;
}
