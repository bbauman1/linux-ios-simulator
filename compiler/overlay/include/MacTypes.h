// Apple's old names for number types.
#pragma once
#include <stdint.h>
#ifdef __swift__ // Swift programs use the names that Swift has
#define SIM_NOT_IN_SWIFT __attribute__((swift_private))
#else
#define SIM_NOT_IN_SWIFT
#endif
typedef uint8_t UInt8 SIM_NOT_IN_SWIFT;
typedef int8_t SInt8 SIM_NOT_IN_SWIFT;
typedef uint16_t UInt16 SIM_NOT_IN_SWIFT;
typedef int16_t SInt16 SIM_NOT_IN_SWIFT;
typedef uint32_t UInt32 SIM_NOT_IN_SWIFT;
typedef int32_t SInt32 SIM_NOT_IN_SWIFT;
typedef uint64_t UInt64 SIM_NOT_IN_SWIFT;
typedef int64_t SInt64 SIM_NOT_IN_SWIFT;
typedef float Float32 SIM_NOT_IN_SWIFT;
typedef double Float64 SIM_NOT_IN_SWIFT;
typedef unsigned char Boolean SIM_NOT_IN_SWIFT;
typedef UInt8 Byte SIM_NOT_IN_SWIFT;
typedef SInt8 SignedByte SIM_NOT_IN_SWIFT;
typedef SInt16 OSErr SIM_NOT_IN_SWIFT;
typedef SInt32 OSStatus SIM_NOT_IN_SWIFT;
typedef UInt32 FourCharCode SIM_NOT_IN_SWIFT;
typedef FourCharCode OSType SIM_NOT_IN_SWIFT;
typedef unsigned long ByteCount SIM_NOT_IN_SWIFT;
typedef unsigned long ItemCount SIM_NOT_IN_SWIFT;
typedef SInt32 Fixed SIM_NOT_IN_SWIFT;
typedef UInt32 UTF32Char SIM_NOT_IN_SWIFT;
typedef UInt16 UniChar SIM_NOT_IN_SWIFT;
typedef UInt16 UTF16Char SIM_NOT_IN_SWIFT;
typedef UInt8 UTF8Char SIM_NOT_IN_SWIFT;
typedef unsigned long UniCharCount SIM_NOT_IN_SWIFT;
