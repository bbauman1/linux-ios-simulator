// The packets of Core MIDI. They are in C, because Swift can't put a 64-bit time on a multiple of 4, and code reads them by offsets.
#pragma once
#include <stdint.h>
typedef uint64_t MIDITimeStamp;
typedef enum __attribute__((enum_extensibility(open))) MIDIProtocolID : int32_t {
  kMIDIProtocol_1_0 __attribute__((swift_name("_1_0"))) = 1,
  kMIDIProtocol_2_0 __attribute__((swift_name("_2_0"))) = 2,
} MIDIProtocolID;
#pragma pack(push, 4)
typedef struct MIDIPacket { MIDITimeStamp timeStamp; uint16_t length; uint8_t data[256]; } MIDIPacket;
typedef struct MIDIPacketList { uint32_t numPackets; MIDIPacket packet[1]; } MIDIPacketList;
typedef struct MIDIEventPacket { MIDITimeStamp timeStamp; uint32_t wordCount; uint32_t words[64]; } MIDIEventPacket;
typedef struct MIDIEventList { MIDIProtocolID protocol; uint32_t numPackets; MIDIEventPacket packet[1]; } MIDIEventList;
#pragma pack(pop)
