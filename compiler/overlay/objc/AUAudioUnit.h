// Audio units as objects, for Objective-C and C++, and for Swift when it reads an app's header. The classes are the Swift module's (AudioUnitsV3.swift and
// Parameters.swift), which gives them these names.
#pragma once
#import <Foundation/Foundation.h>
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#ifdef __swift__
#define SIM_UNIT_CLASS __attribute__((external_source_symbol(language="Swift", defined_in="AudioToolbox", generated_declaration)))
#else
#define SIM_ONLY_C(name)
#define SIM_UNIT_CLASS
#endif
NS_ASSUME_NONNULL_BEGIN
@class AUParameter, AUParameterNode, AUParameterTree, AUAudioUnit;
typedef float AUValue SIM_ONLY_C(AUValue);
typedef uint64_t AUParameterAddress SIM_ONLY_C(AUParameterAddress);
typedef void *AUParameterObserverToken SIM_ONLY_C(AUParameterObserverToken);
typedef OSStatus AUAudioUnitStatus SIM_ONLY_C(AUAudioUnitStatus);
typedef int64_t AUEventSampleTime SIM_ONLY_C(AUEventSampleTime);
typedef uint32_t AUAudioFrameCount SIM_ONLY_C(AUAudioFrameCount), AUAudioChannelCount SIM_ONLY_C(AUAudioChannelCount);
#ifndef __swift__
enum : AUEventSampleTime { AUEventSampleTimeImmediate = (AUEventSampleTime)0xffffffff00000000ull };
typedef NS_ENUM(NSInteger, AUAudioUnitBusType) { AUAudioUnitBusTypeInput = 1, AUAudioUnitBusTypeOutput = 2 };
#endif

typedef AUAudioUnitStatus (^AURenderPullInputBlock)(AudioUnitRenderActionFlags *actionFlags, const AudioTimeStamp *timestamp, AUAudioFrameCount frameCount, NSInteger inputBusNumber, AudioBufferList *inputData) SIM_ONLY_C(AURenderPullInputBlock);
typedef AUAudioUnitStatus (^AURenderBlock)(AudioUnitRenderActionFlags *actionFlags, const AudioTimeStamp *timestamp, AUAudioFrameCount frameCount, NSInteger outputBusNumber, AudioBufferList *outputData,
  AURenderPullInputBlock _Nullable pullInputBlock) SIM_ONLY_C(AURenderBlock);
typedef AUAudioUnitStatus (^AUInternalRenderBlock)(AudioUnitRenderActionFlags *actionFlags, const AudioTimeStamp *timestamp, AUAudioFrameCount frameCount, NSInteger outputBusNumber, AudioBufferList *outputData,
  const AURenderEvent *_Nullable realtimeEventListHead, AURenderPullInputBlock _Nullable __unsafe_unretained pullInputBlock) SIM_ONLY_C(AUInternalRenderBlock);
typedef void (^AURenderObserver)(AudioUnitRenderActionFlags actionFlags, const AudioTimeStamp *timestamp, AUAudioFrameCount frameCount, NSInteger outputBusNumber) SIM_ONLY_C(AURenderObserver);
typedef void (^AUInputHandler)(AudioUnitRenderActionFlags *actionFlags, const AudioTimeStamp *timestamp, AUAudioFrameCount frameCount, NSInteger inputBusNumber) SIM_ONLY_C(AUInputHandler);
typedef void (^AUScheduleParameterBlock)(AUEventSampleTime eventSampleTime, AUAudioFrameCount rampDurationSampleFrames, AUParameterAddress parameterAddress, AUValue value) SIM_ONLY_C(AUScheduleParameterBlock);
typedef void (^AUScheduleMIDIEventBlock)(AUEventSampleTime eventSampleTime, uint8_t cable, NSInteger length, const uint8_t *midiBytes) SIM_ONLY_C(AUScheduleMIDIEventBlock);
typedef OSStatus (^AUMIDIOutputEventBlock)(AUEventSampleTime eventSampleTime, uint8_t cable, NSInteger length, const uint8_t *midiBytes) SIM_ONLY_C(AUMIDIOutputEventBlock);
typedef OSStatus (^AUMIDIEventListBlock)(AUEventSampleTime eventSampleTime, uint8_t cable, const MIDIEventList *eventList) SIM_ONLY_C(AUMIDIEventListBlock);
typedef BOOL (^AUHostMusicalContextBlock)(double *_Nullable currentTempo, double *_Nullable timeSignatureNumerator, NSInteger *_Nullable timeSignatureDenominator, double *_Nullable currentBeatPosition,
  NSInteger *_Nullable sampleOffsetToNextBeat, double *_Nullable currentMeasureDownbeatPosition) SIM_ONLY_C(AUHostMusicalContextBlock);
typedef BOOL (^AUHostTransportStateBlock)(AUHostTransportStateFlags *_Nullable transportStateFlags, double *_Nullable currentSamplePosition, double *_Nullable cycleStartBeatPosition,
  double *_Nullable cycleEndBeatPosition) SIM_ONLY_C(AUHostTransportStateBlock);

typedef void (^AUParameterObserver)(AUParameterAddress address, AUValue value) SIM_ONLY_C(AUParameterObserver);
typedef void (^AUImplementorValueObserver)(AUParameter *param, AUValue value) SIM_ONLY_C(AUImplementorValueObserver);
typedef AUValue (^AUImplementorValueProvider)(AUParameter *param) SIM_ONLY_C(AUImplementorValueProvider);
typedef NSString *_Nonnull (^AUImplementorStringFromValueCallback)(AUParameter *param, const AUValue *_Nullable value) SIM_ONLY_C(AUImplementorStringFromValueCallback);
typedef AUValue (^AUImplementorValueFromStringCallback)(AUParameter *param, NSString *string) SIM_ONLY_C(AUImplementorValueFromStringCallback);
typedef NSString *_Nonnull (^AUImplementorDisplayNameWithLengthCallback)(AUParameterNode *node, NSInteger desiredLength) SIM_ONLY_C(AUImplementorDisplayNameWithLengthCallback);

SIM_UNIT_CLASS @interface AUParameterNode : NSObject
#ifndef __swift__  // Swift reads the members from its own module.
@property(nonatomic, readonly) NSString *identifier, *keyPath, *displayName;
@property(nonatomic, copy) AUImplementorValueObserver implementorValueObserver;
@property(nonatomic, copy) AUImplementorValueProvider implementorValueProvider;
@property(nonatomic, copy) AUImplementorStringFromValueCallback implementorStringFromValueCallback;
@property(nonatomic, copy) AUImplementorValueFromStringCallback implementorValueFromStringCallback;
@property(nonatomic, copy) AUImplementorDisplayNameWithLengthCallback implementorDisplayNameWithLengthCallback;
- (NSString *)displayNameWithLength:(NSInteger)maximumLength;
- (AUParameterObserverToken)tokenByAddingParameterObserver:(AUParameterObserver)observer;
- (void)removeParameterObserver:(AUParameterObserverToken)token;
#endif
@end
SIM_UNIT_CLASS @interface AUParameterGroup : AUParameterNode
#ifndef __swift__
@property(nonatomic, readonly) NSArray<AUParameterNode *> *children;
@property(nonatomic, readonly) NSArray<AUParameter *> *allParameters;
#endif
@end
SIM_UNIT_CLASS @interface AUParameter : AUParameterNode
#ifndef __swift__
@property(nonatomic, readonly) AUValue minValue, maxValue;
@property(nonatomic, readonly) AudioUnitParameterUnit unit;
@property(nonatomic, readonly, copy, nullable) NSString *unitName;
@property(nonatomic, readonly) AudioUnitParameterOptions flags;
@property(nonatomic, readonly) AUParameterAddress address;
@property(nonatomic, readonly, copy, nullable) NSArray<NSString *> *valueStrings;
@property(nonatomic, readonly, copy, nullable) NSArray<NSNumber *> *dependentParameters;
@property(nonatomic) AUValue value;
- (void)setValue:(AUValue)value originator:(nullable AUParameterObserverToken)originator;
- (void)setValue:(AUValue)value originator:(nullable AUParameterObserverToken)originator atHostTime:(uint64_t)hostTime;
- (NSString *)stringFromValue:(const AUValue *_Nullable)value;
- (AUValue)valueFromString:(NSString *)string;
#endif
@end
SIM_UNIT_CLASS @interface AUParameterTree : AUParameterGroup
#ifndef __swift__
- (nullable AUParameter *)parameterWithAddress:(AUParameterAddress)address;
- (nullable AUParameter *)parameterWithID:(AudioUnitParameterID)paramID scope:(AudioUnitScope)scope element:(AudioUnitElement)element;
+ (AUParameter *)createParameterWithIdentifier:(NSString *)identifier name:(NSString *)name address:(AUParameterAddress)address min:(AUValue)min max:(AUValue)max unit:(AudioUnitParameterUnit)unit
  unitName:(nullable NSString *)unitName flags:(AudioUnitParameterOptions)flags valueStrings:(nullable NSArray<NSString *> *)valueStrings dependentParameters:(nullable NSArray<NSNumber *> *)dependentParameters;
+ (AUParameterGroup *)createGroupWithIdentifier:(NSString *)identifier name:(NSString *)name children:(NSArray<AUParameterNode *> *)children;
+ (AUParameterTree *)createTreeWithChildren:(NSArray<AUParameterNode *> *)children;
#endif
@end

SIM_UNIT_CLASS @interface AUAudioUnitPreset : NSObject <NSSecureCoding>
#ifndef __swift__
@property(nonatomic) NSInteger number;
@property(nonatomic, copy) NSString *name;
#endif
@end
SIM_UNIT_CLASS @interface AUAudioUnitBus : NSObject
#ifndef __swift__
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic) BOOL shouldAllocateBuffer;
@property(nonatomic, copy, nullable) NSString *name;
@property(nonatomic, readonly) NSUInteger index;
@property(nonatomic, readonly) AUAudioUnitBusType busType;
@property(nonatomic, readonly) AUAudioUnit *ownerAudioUnit;
@property(nonatomic) AUAudioFrameCount maximumChannelCount;
#endif
@end
SIM_UNIT_CLASS @interface AUAudioUnitBusArray : NSObject
#ifndef __swift__
@property(nonatomic, readonly) NSUInteger count;
@property(nonatomic, readonly) AUAudioUnitBusType busType;
@property(nonatomic, readonly) AUAudioUnit *ownerAudioUnit;
- (AUAudioUnitBus *)objectAtIndexedSubscript:(NSUInteger)index;
#endif
@end
/// For use. Objective-C can't make a subclass of this one yet.
#ifndef __swift__
__attribute__((objc_subclassing_restricted))
#endif
SIM_UNIT_CLASS @interface AUAudioUnit : NSObject
#ifndef __swift__
@property(nonatomic, readonly, copy, nullable) NSString *componentName, *audioUnitName, *manufacturerName, *audioUnitShortName;
@property(nonatomic, readonly) AUAudioUnitBusArray *inputBusses, *outputBusses;
@property(nonatomic, readonly) AURenderBlock renderBlock;
@property(nonatomic, readonly) AUScheduleParameterBlock scheduleParameterBlock;
@property(nonatomic, readonly, nullable) AUScheduleMIDIEventBlock scheduleMIDIEventBlock;
@property(nonatomic) AUAudioFrameCount maximumFramesToRender;
@property(nonatomic, nullable) AUParameterTree *parameterTree;
@property(nonatomic, readonly) BOOL renderResourcesAllocated;
@property(nonatomic, retain, nullable) AUAudioUnitPreset *currentPreset;
@property(nonatomic, readonly, copy, nullable) NSArray<AUAudioUnitPreset *> *factoryPresets;
@property(nonatomic, copy, nullable) NSDictionary<NSString *, id> *fullState, *fullStateForDocument;
@property(nonatomic) BOOL shouldBypassEffect;
@property(nonatomic, readonly) NSTimeInterval latency, tailTime;
- (BOOL)allocateRenderResourcesAndReturnError:(NSError **)outError;
- (void)deallocateRenderResources;
- (void)reset;
#endif
@end
NS_ASSUME_NONNULL_END
