// GameplayKit's states in Objective-C, as on Apple's systems: Swift allows `@MainActor override func didEnter(from:)` only for
// methods that come from Objective-C.
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@class GKStateMachine;
@interface GKState : NSObject
@property (nonatomic, readonly, weak, nullable) GKStateMachine *stateMachine;
+ (instancetype)state;
- (BOOL)isValidNextState:(Class)stateClass __attribute__((swift_name("isValidNextState(_:)")));
- (void)didEnterWithPreviousState:(nullable GKState *)previousState __attribute__((swift_name("didEnter(from:)")));
- (void)updateWithDeltaTime:(NSTimeInterval)seconds __attribute__((swift_name("update(deltaTime:)")));
- (void)willExitWithNextState:(GKState *)nextState __attribute__((swift_name("willExit(to:)")));
@end
@interface GKStateMachine : NSObject
@property (nonatomic, readonly, nullable) GKState *currentState;
+ (instancetype)stateMachineWithStates:(NSArray<GKState *> *)states;
- (instancetype)initWithStates:(NSArray<GKState *> *)states __attribute__((objc_designated_initializer));
- (instancetype)init __attribute__((unavailable));
- (nullable GKState *)stateForClass:(Class)stateClass __attribute__((swift_private));
- (BOOL)canEnterState:(Class)stateClass __attribute__((swift_name("canEnterState(_:)")));
- (BOOL)enterState:(Class)stateClass __attribute__((swift_name("enter(_:)")));
- (void)updateWithDeltaTime:(NSTimeInterval)seconds __attribute__((swift_name("update(deltaTime:)")));
@end
NS_ASSUME_NONNULL_END
