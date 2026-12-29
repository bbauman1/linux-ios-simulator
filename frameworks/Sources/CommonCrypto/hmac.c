#include <CommonCrypto/CommonCrypto.h>
#include <string.h>
#include <sys/random.h>
#include <time.h>

typedef union { CC_MD5_CTX md5; CC_SHA1_CTX sha1; CC_SHA256_CTX sha256; CC_SHA512_CTX sha512; } AnyHash;
typedef struct { uint32_t algorithm; uint8_t outerKey[128]; AnyHash inner; } State;
_Static_assert(sizeof(State) <= sizeof(CCHmacContext), "the HMAC state must fit in the public context");

static const struct { uint8_t size, block; } info[] = {{20, 64}, {16, 64}, {32, 64}, {48, 128}, {64, 128}, {28, 64}};

static void start(uint32_t a, AnyHash *h) {
  switch (a) {
    case kCCHmacAlgSHA1: CC_SHA1_Init(&h->sha1); break;
    case kCCHmacAlgMD5: CC_MD5_Init(&h->md5); break;
    case kCCHmacAlgSHA256: CC_SHA256_Init(&h->sha256); break;
    case kCCHmacAlgSHA384: CC_SHA384_Init(&h->sha512); break;
    case kCCHmacAlgSHA512: CC_SHA512_Init(&h->sha512); break;
    case kCCHmacAlgSHA224: CC_SHA224_Init(&h->sha256); break;
  }
}
static void add(uint32_t a, AnyHash *h, const void *data, size_t n) {
  const uint8_t *p = data;
  do {  // the digest functions take 32-bit lengths
    CC_LONG part = n > 1u << 30 ? 1u << 30 : (CC_LONG)n;
    switch (a) {
      case kCCHmacAlgSHA1: CC_SHA1_Update(&h->sha1, p, part); break;
      case kCCHmacAlgMD5: CC_MD5_Update(&h->md5, p, part); break;
      case kCCHmacAlgSHA256: case kCCHmacAlgSHA224: CC_SHA256_Update(&h->sha256, p, part); break;
      default: CC_SHA512_Update(&h->sha512, p, part); break;
    }
    p += part; n -= part;
  } while (n);
}
static void finish(uint32_t a, AnyHash *h, uint8_t *out) {
  switch (a) {
    case kCCHmacAlgSHA1: CC_SHA1_Final(out, &h->sha1); break;
    case kCCHmacAlgMD5: CC_MD5_Final(out, &h->md5); break;
    case kCCHmacAlgSHA256: CC_SHA256_Final(out, &h->sha256); break;
    case kCCHmacAlgSHA384: CC_SHA384_Final(out, &h->sha512); break;
    case kCCHmacAlgSHA512: CC_SHA512_Final(out, &h->sha512); break;
    case kCCHmacAlgSHA224: CC_SHA224_Final(out, &h->sha256); break;
  }
}

void CCHmacInit(CCHmacContext *ctx, CCHmacAlgorithm a, const void *key, size_t keyLength) {
  State *s = (State *)ctx;
  uint8_t block[128] = {0};
  if (a > kCCHmacAlgSHA224) __builtin_trap();  // there is no way to report an error, and a wrong MAC is worse
  s->algorithm = a;
  if (keyLength > info[a].block) {
    start(a, &s->inner);
    add(a, &s->inner, key, keyLength);
    finish(a, &s->inner, block);
  } else if (keyLength) {
    memcpy(block, key, keyLength);
  }
  for (int i = 0; i < 128; i++) { s->outerKey[i] = block[i] ^ 0x5c; block[i] ^= 0x36; }
  start(a, &s->inner);
  add(a, &s->inner, block, info[a].block);
  explicit_bzero(block, sizeof block);
}
void CCHmacUpdate(CCHmacContext *ctx, const void *data, size_t n) {
  State *s = (State *)ctx;
  add(s->algorithm, &s->inner, data, n);
}
void CCHmacFinal(CCHmacContext *ctx, void *macOut) {
  State *s = (State *)ctx;
  uint32_t a = s->algorithm;
  uint8_t digest[64];
  AnyHash outer;
  finish(a, &s->inner, digest);
  start(a, &outer);
  add(a, &outer, s->outerKey, info[a].block);
  add(a, &outer, digest, info[a].size);
  finish(a, &outer, macOut);
  explicit_bzero(ctx, sizeof *ctx);
}
void CCHmac(CCHmacAlgorithm a, const void *key, size_t keyLength, const void *data, size_t n, void *macOut) {
  CCHmacContext c;
  CCHmacInit(&c, a, key, keyLength);
  CCHmacUpdate(&c, data, n);
  CCHmacFinal(&c, macOut);
}

int CCKeyDerivationPBKDF(CCPBKDFAlgorithm algorithm, const char *password, size_t passwordLen, const uint8_t *salt,
                         size_t saltLen, CCPseudoRandomAlgorithm prf, unsigned rounds, uint8_t *out, size_t outLen) {
  static const uint8_t algs[] = {0, kCCHmacAlgSHA1, kCCHmacAlgSHA224, kCCHmacAlgSHA256, kCCHmacAlgSHA384, kCCHmacAlgSHA512};
  if (algorithm != kCCPBKDF2 || prf < 1 || prf > 5 || !rounds || !out || !outLen || (!password && passwordLen) || (!salt && saltLen))
    return kCCParamError;
  uint32_t a = algs[prf];
  size_t size = info[a].size;
  CCHmacContext keyed, c;
  CCHmacInit(&keyed, a, password, passwordLen);
  for (uint32_t block = 1; outLen; block++) {
    uint8_t u[64], t[64];
    uint32_t number = __builtin_bswap32(block);
    c = keyed;
    CCHmacUpdate(&c, salt, saltLen);
    CCHmacUpdate(&c, &number, 4);
    CCHmacFinal(&c, u);
    memcpy(t, u, size);
    for (unsigned r = 1; r < rounds; r++) {
      c = keyed;
      CCHmacUpdate(&c, u, size);
      CCHmacFinal(&c, u);
      for (size_t i = 0; i < size; i++) t[i] ^= u[i];
    }
    size_t take = outLen < size ? outLen : size;
    memcpy(out, t, take);
    out += take; outLen -= take;
  }
  explicit_bzero(&keyed, sizeof keyed);
  return kCCSuccess;
}

unsigned CCCalibratePBKDF(CCPBKDFAlgorithm algorithm, size_t passwordLen, size_t saltLen, CCPseudoRandomAlgorithm prf,
                          size_t derivedKeyLen, uint32_t msec) {
  uint8_t password[128] = {1}, salt[128] = {2}, out[256];
  if (passwordLen > 128) passwordLen = 128;
  if (saltLen > 128) saltLen = 128;
  if (derivedKeyLen > 256) derivedKeyLen = 256;
  for (unsigned rounds = 10000;; rounds *= 4) {
    struct timespec a, b;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &a);
    if (CCKeyDerivationPBKDF(algorithm, (char *)password, passwordLen, salt, saltLen, prf, rounds, out, derivedKeyLen)) return 0;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &b);
    double ms = (b.tv_sec - a.tv_sec) * 1e3 + (b.tv_nsec - a.tv_nsec) / 1e6;
    if (ms >= 10) {
      double n = rounds / ms * msec;
      return n < 1 ? 1 : n > 4e9 ? 4000000000u : (unsigned)n;
    }
  }
}

CCRNGStatus CCRandomGenerateBytes(void *bytes, size_t count) {
  uint8_t *p = bytes;
  if (!bytes && count) return kCCParamError;
  while (count) {
    ssize_t n = getrandom(p, count, 0);
    if (n < 0) return kCCRNGFailure;
    p += n; count -= (size_t)n;
  }
  return kCCSuccess;
}
