// MD2, MD4, MD5, SHA-1 and SHA-2 from RFC 1319, 1320 and 1321 and FIPS 180-4, written so that a context is a plain copyable value.
#include <CommonCrypto/CommonCrypto.h>
#include <string.h>

static uint32_t rol(uint32_t x, int n) { return x << n | x >> (32 - n); }
static uint32_t ror(uint32_t x, int n) { return x >> n | x << (32 - n); }
static uint64_t ror64(uint64_t x, int n) { return x >> n | x << (64 - n); }
static uint32_t be32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return __builtin_bswap32(v); }
static uint64_t be64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return __builtin_bswap64(v); }

static const uint32_t md5K[64] = {
  0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
  0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
  0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
  0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
  0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
  0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
  0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
  0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
};
static const uint8_t md5S[4][4] = {{7, 12, 17, 22}, {5, 9, 14, 20}, {4, 11, 16, 23}, {6, 10, 15, 21}};

static void md5Block(uint32_t *h, const uint8_t *p) {
  uint32_t m[16], a = h[0], b = h[1], c = h[2], d = h[3];
  memcpy(m, p, 64);
  for (int i = 0; i < 64; i++) {
    uint32_t f; int g;
    if (i < 16) { f = (b & c) | (~b & d); g = i; }
    else if (i < 32) { f = (d & b) | (~d & c); g = (5 * i + 1) & 15; }
    else if (i < 48) { f = b ^ c ^ d; g = (3 * i + 5) & 15; }
    else { f = c ^ (b | ~d); g = (7 * i) & 15; }
    uint32_t t = d;
    d = c; c = b;
    b += rol(a + f + md5K[i] + m[g], md5S[i / 16][i & 3]);
    a = t;
  }
  h[0] += a; h[1] += b; h[2] += c; h[3] += d;
}

static void md4Block(uint32_t *h, const uint8_t *p) {
  static const uint8_t shifts[3][4] = {{3, 7, 11, 19}, {3, 5, 9, 13}, {3, 9, 11, 15}};
  static const uint8_t order[3][16] = {{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15},
    {0, 4, 8, 12, 1, 5, 9, 13, 2, 6, 10, 14, 3, 7, 11, 15}, {0, 8, 4, 12, 2, 10, 6, 14, 1, 9, 5, 13, 3, 11, 7, 15}};
  uint32_t m[16], a = h[0], b = h[1], c = h[2], d = h[3];
  memcpy(m, p, 64);
  for (int i = 0; i < 48; i++) {
    uint32_t f = i < 16 ? (b & c) | (~b & d) : i < 32 ? ((b & c) | (b & d) | (c & d)) + 0x5a827999 : (b ^ c ^ d) + 0x6ed9eba1;
    uint32_t t = rol(a + f + m[order[i / 16][i & 15]], shifts[i / 16][i & 3]);
    a = d; d = c; c = b; b = t;
  }
  h[0] += a; h[1] += b; h[2] += c; h[3] += d;
}

static void sha1Block(uint32_t *h, const uint8_t *p) {
  uint32_t w[80], a = h[0], b = h[1], c = h[2], d = h[3], e = h[4];
  for (int i = 0; i < 16; i++) w[i] = be32(p + 4 * i);
  for (int i = 16; i < 80; i++) w[i] = rol(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
  for (int i = 0; i < 80; i++) {
    uint32_t f, k;
    if (i < 20) { f = (b & c) | (~b & d); k = 0x5a827999; }
    else if (i < 40) { f = b ^ c ^ d; k = 0x6ed9eba1; }
    else if (i < 60) { f = (b & c) | (b & d) | (c & d); k = 0x8f1bbcdc; }
    else { f = b ^ c ^ d; k = 0xca62c1d6; }
    uint32_t t = rol(a, 5) + f + e + k + w[i];
    e = d; d = c; c = rol(b, 30); b = a; a = t;
  }
  h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e;
}

// The SHA-256 constants are the high halves of the first 64 SHA-512 constants.
static const uint64_t shaK[80] = {
  0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc,
  0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118,
  0xd807aa98a3030242, 0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2,
  0x72be5d74f27b896f, 0x80deb1fe3b1696b1, 0x9bdc06a725c71235, 0xc19bf174cf692694,
  0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5, 0x240ca1cc77ac9c65,
  0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
  0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4,
  0xc6e00bf33da88fc2, 0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70,
  0x27b70a8546d22ffc, 0x2e1b21385c26c926, 0x4d2c6dfc5ac42aed, 0x53380d139d95b3df,
  0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6, 0x92722c851482353b,
  0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30,
  0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8,
  0x19a4c116b8d2d0c8, 0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8,
  0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb, 0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3,
  0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72, 0x8cc702081a6439ec,
  0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
  0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178,
  0x06f067aa72176fba, 0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b,
  0x28db77f523047d84, 0x32caab7b40c72493, 0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c,
  0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec, 0x6c44198c4a475817,
};

#define SHA2_ROUNDS(T, N, K, S0a, S0b, S0c, S1a, S1b, S1c, E1, E2, E3, A1, A2, A3, R)                          \
  for (int i = 16; i < N; i++) {                                                                                \
    T x = w[i - 15], y = w[i - 2];                                                                              \
    w[i] = w[i - 16] + (R(x, S0a) ^ R(x, S0b) ^ x >> S0c) + w[i - 7] + (R(y, S1a) ^ R(y, S1b) ^ y >> S1c);      \
  }                                                                                                             \
  T s[8];                                                                                                       \
  memcpy(s, h, sizeof s);                                                                                       \
  for (int i = 0; i < N; i++) {                                                                                 \
    T t1 = s[7] + (R(s[4], E1) ^ R(s[4], E2) ^ R(s[4], E3)) + ((s[4] & s[5]) ^ (~s[4] & s[6])) + K + w[i];      \
    T t2 = (R(s[0], A1) ^ R(s[0], A2) ^ R(s[0], A3)) + ((s[0] & s[1]) ^ (s[0] & s[2]) ^ (s[1] & s[2]));         \
    memmove(s + 1, s, 7 * sizeof(T));                                                                           \
    s[4] += t1;                                                                                                 \
    s[0] = t1 + t2;                                                                                             \
  }                                                                                                             \
  for (int i = 0; i < 8; i++) h[i] += s[i];

static void sha256Block(uint32_t *h, const uint8_t *p) {
  uint32_t w[64];
  for (int i = 0; i < 16; i++) w[i] = be32(p + 4 * i);
  SHA2_ROUNDS(uint32_t, 64, (uint32_t)(shaK[i] >> 32), 7, 18, 3, 17, 19, 10, 6, 11, 25, 2, 13, 22, ror)
}

static void sha512Block(uint64_t *h, const uint8_t *p) {
  uint64_t w[80];
  for (int i = 0; i < 16; i++) w[i] = be64(p + 8 * i);
  SHA2_ROUNDS(uint64_t, 80, shaK[i], 1, 8, 7, 19, 61, 6, 14, 18, 41, 28, 34, 39, ror64)
}

// Defines Update and Final for one family.
#define FAMILY(CTX, WORD, BLOCK, LENPAD, FN, BSWAP, LITTLE)                                        \
  static int CTX##_update(CTX *c, const void *data, size_t n) {                                    \
    const uint8_t *p = data;                                                                       \
    size_t have = c->length % BLOCK;                                                               \
    c->length += n;                                                                                \
    if (have) {                                                                                    \
      size_t take = BLOCK - have < n ? BLOCK - have : n;                                           \
      memcpy(c->buffer + have, p, take);                                                           \
      p += take; n -= take;                                                                        \
      if (have + take < BLOCK) return 1;                                                           \
      FN(c->h, c->buffer);                                                                         \
    }                                                                                              \
    for (; n >= BLOCK; p += BLOCK, n -= BLOCK) FN(c->h, p);                                        \
    if (n) memcpy(c->buffer, p, n);                                                                \
    return 1;                                                                                      \
  }                                                                                                \
  static int CTX##_final(unsigned char *md, CTX *c, size_t size) {                                 \
    uint64_t bits = c->length * 8, top = c->length >> 61;                                          \
    size_t have = c->length % BLOCK;                                                               \
    c->buffer[have++] = 0x80;                                                                      \
    if (have > BLOCK - LENPAD) {                                                                   \
      memset(c->buffer + have, 0, BLOCK - have);                                                   \
      FN(c->h, c->buffer);                                                                         \
      have = 0;                                                                                    \
    }                                                                                              \
    memset(c->buffer + have, 0, BLOCK - have);                                                     \
    if (!LITTLE) bits = __builtin_bswap64(bits);                                                   \
    if (LENPAD == 16) c->buffer[BLOCK - 9] = (uint8_t)top;                                         \
    memcpy(c->buffer + BLOCK - 8, &bits, 8);                                                       \
    FN(c->h, c->buffer);                                                                           \
    if (!LITTLE) for (size_t i = 0; i < sizeof c->h / sizeof(WORD); i++) c->h[i] = BSWAP(c->h[i]); \
    memcpy(md, c->h, size);                                                                        \
    memset(c, 0, sizeof *c);                                                                       \
    __asm__ volatile("" : : "r"(c) : "memory");                                                    \
    return 1;                                                                                      \
  }
FAMILY(CC_MD5_CTX, uint32_t, 64, 8, md5Block, __builtin_bswap32, 1)
FAMILY(CC_MD4_CTX, uint32_t, 64, 8, md4Block, __builtin_bswap32, 1)
FAMILY(CC_SHA1_CTX, uint32_t, 64, 8, sha1Block, __builtin_bswap32, 0)
FAMILY(CC_SHA256_CTX, uint32_t, 64, 8, sha256Block, __builtin_bswap32, 0)
FAMILY(CC_SHA512_CTX, uint64_t, 128, 16, sha512Block, __builtin_bswap64, 0)

// Passing NULL as md is not supported; Apple's own version is documented as not thread safe there.
#define DIGEST(NAME, CTX, ...)                                                                     \
  int CC_##NAME##_Init(CTX *c) {                                                                   \
    *c = (CTX){.h = {__VA_ARGS__}};                                                                \
    return 1;                                                                                      \
  }                                                                                                \
  int CC_##NAME##_Update(CTX *c, const void *data, CC_LONG len) { return CTX##_update(c, data, len); } \
  int CC_##NAME##_Final(unsigned char *md, CTX *c) { return CTX##_final(md, c, CC_##NAME##_DIGEST_LENGTH); } \
  unsigned char *CC_##NAME(const void *data, CC_LONG len, unsigned char *md) {                     \
    CTX c;                                                                                         \
    if (!md) return NULL;                                                                          \
    CC_##NAME##_Init(&c);                                                                          \
    CC_##NAME##_Update(&c, data, len);                                                             \
    CC_##NAME##_Final(md, &c);                                                                     \
    return md;                                                                                     \
  }
DIGEST(MD5, CC_MD5_CTX, 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476)
DIGEST(MD4, CC_MD4_CTX, 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476)
DIGEST(SHA1, CC_SHA1_CTX, 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0)
DIGEST(SHA224, CC_SHA256_CTX, 0xc1059ed8, 0x367cd507, 0x3070dd17, 0xf70e5939, 0xffc00b31, 0x68581511, 0x64f98fa7, 0xbefa4fa4)
DIGEST(SHA256, CC_SHA256_CTX, 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19)
DIGEST(SHA384, CC_SHA512_CTX, 0xcbbb9d5dc1059ed8, 0x629a292a367cd507, 0x9159015a3070dd17, 0x152fecd8f70e5939, 0x67332667ffc00b31, 0x8eb44a8768581511, 0xdb0c2e0d64f98fa7, 0x47b5481dbefa4fa4)
DIGEST(SHA512, CC_SHA512_CTX, 0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1, 0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179)

// MD2 works on bytes and ends with a checksum of its own, so it shares nothing with the others.
static const uint8_t md2S[256] = {
  41, 46, 67, 201, 162, 216, 124, 1, 61, 54, 84, 161, 236, 240, 6, 19, 98, 167, 5, 243, 192, 199, 115, 140, 152, 147, 43, 217, 188, 76, 130, 202,
  30, 155, 87, 60, 253, 212, 224, 22, 103, 66, 111, 24, 138, 23, 229, 18, 190, 78, 196, 214, 218, 158, 222, 73, 160, 251, 245, 142, 187, 47, 238, 122,
  169, 104, 121, 145, 21, 178, 7, 63, 148, 194, 16, 137, 11, 34, 95, 33, 128, 127, 93, 154, 90, 144, 50, 39, 53, 62, 204, 231, 191, 247, 151, 3,
  255, 25, 48, 179, 72, 165, 181, 209, 215, 94, 146, 42, 172, 86, 170, 198, 79, 184, 56, 210, 150, 164, 125, 182, 118, 252, 107, 226, 156, 116, 4, 241,
  69, 157, 112, 89, 100, 113, 135, 32, 134, 91, 207, 101, 230, 45, 168, 2, 27, 96, 37, 173, 174, 176, 185, 246, 28, 70, 97, 105, 52, 64, 126, 15,
  85, 71, 163, 35, 221, 81, 175, 58, 195, 92, 249, 206, 186, 197, 234, 38, 44, 83, 13, 110, 133, 40, 132, 9, 211, 223, 205, 244, 65, 129, 77, 82,
  106, 220, 55, 200, 108, 193, 171, 250, 36, 225, 123, 8, 12, 189, 177, 74, 120, 136, 149, 139, 227, 99, 232, 109, 233, 203, 213, 254, 59, 0, 29, 57,
  242, 239, 183, 14, 102, 88, 208, 228, 166, 119, 114, 248, 235, 117, 75, 10, 49, 68, 80, 180, 143, 237, 31, 26, 219, 153, 141, 51, 159, 17, 131, 20,
};
static void md2Block(CC_MD2_CTX *c, const uint8_t *p) {
  uint8_t x[48], last = c->checksum[15], t = 0;
  for (int i = 0; i < 16; i++) {
    x[i] = c->state[i]; x[16 + i] = p[i]; x[32 + i] = p[i] ^ c->state[i];
    last = c->checksum[i] ^= md2S[p[i] ^ last];
  }
  for (int round = 0; round < 18; round++) {
    for (int i = 0; i < 48; i++) t = x[i] ^= md2S[t];
    t += round;
  }
  memcpy(c->state, x, 16);
}
int CC_MD2_Init(CC_MD2_CTX *c) { memset(c, 0, sizeof *c); return 1; }
int CC_MD2_Update(CC_MD2_CTX *c, const void *data, CC_LONG len) {
  for (const uint8_t *p = data; len > 0; len--) {
    c->buffer[c->count++] = *p++;
    if (c->count == 16) { md2Block(c, c->buffer); c->count = 0; }
  }
  return 1;
}
int CC_MD2_Final(unsigned char *md, CC_MD2_CTX *c) {
  uint8_t rest[16], sum[16];
  memset(rest, 16 - c->count, 16);
  CC_MD2_Update(c, rest, 16 - c->count);
  memcpy(sum, c->checksum, 16);
  md2Block(c, sum);
  memcpy(md, c->state, 16);
  CC_MD2_Init(c);
  return 1;
}
unsigned char *CC_MD2(const void *data, CC_LONG len, unsigned char *md) {
  CC_MD2_CTX c;
  if (!md) return NULL;
  CC_MD2_Init(&c); CC_MD2_Update(&c, data, len); CC_MD2_Final(md, &c);
  return md;
}
