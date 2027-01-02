#pragma once
#include <endian.h>
#include <stdint.h>
static inline uint16_t EndianU16_BtoN(uint16_t v) { return be16toh(v); }
static inline uint16_t EndianU16_NtoB(uint16_t v) { return htobe16(v); }
static inline uint16_t EndianU16_LtoN(uint16_t v) { return le16toh(v); }
static inline uint16_t EndianU16_NtoL(uint16_t v) { return htole16(v); }
static inline uint32_t EndianU32_BtoN(uint32_t v) { return be32toh(v); }
static inline uint32_t EndianU32_NtoB(uint32_t v) { return htobe32(v); }
static inline uint32_t EndianU32_LtoN(uint32_t v) { return le32toh(v); }
static inline uint32_t EndianU32_NtoL(uint32_t v) { return htole32(v); }
static inline uint64_t EndianU64_BtoN(uint64_t v) { return be64toh(v); }
static inline uint64_t EndianU64_NtoB(uint64_t v) { return htobe64(v); }
static inline uint64_t EndianU64_LtoN(uint64_t v) { return le64toh(v); }
static inline uint64_t EndianU64_NtoL(uint64_t v) { return htole64(v); }
