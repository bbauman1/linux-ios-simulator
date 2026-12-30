#import "include/StateMachine.h"

@interface GKState ()
@property (nonatomic, weak, nullable) GKStateMachine *stateMachine;
@end
@implementation GKState
+ (instancetype)state { return [self new]; }
- (BOOL)isValidNextState:(Class)c { return YES; }
- (void)didEnterWithPreviousState:(GKState *)s {}
- (void)updateWithDeltaTime:(NSTimeInterval)t {}
- (void)willExitWithNextState:(GKState *)s {}
@end

@implementation GKStateMachine { NSArray<GKState *> *_states; }
+ (instancetype)stateMachineWithStates:(NSArray *)states { return [[self alloc] initWithStates:states]; }
- (instancetype)initWithStates:(NSArray<GKState *> *)states {
  if ((self = [super init])) { _states = [states copy]; for (GKState *s in _states) s.stateMachine = self; }
  return self;
}
- (GKState *)stateForClass:(Class)c {
  for (GKState *s in _states) if ([s class] == c) return s;
  return nil;
}
- (BOOL)canEnterState:(Class)c { return [self stateForClass:c] && (!_currentState || [_currentState isValidNextState:c]); }
- (BOOL)enterState:(Class)c {
  if (![self canEnterState:c]) return NO;
  GKState *next = [self stateForClass:c], *previous = _currentState;
  [previous willExitWithNextState:next];
  _currentState = next;
  [next didEnterWithPreviousState:previous];
  return YES;
}
- (void)updateWithDeltaTime:(NSTimeInterval)t { [_currentState updateWithDeltaTime:t]; }
@end
