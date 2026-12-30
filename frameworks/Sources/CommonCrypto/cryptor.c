// The ciphers themselves come from the BoringSSL copy inside apple/swift-crypto.
#include <CommonCrypto/CommonCrypto.h>
#include <CCryptoBoringSSL.h>
#include <stdlib.h>
#include <string.h>

struct _CCCryptor {
  EVP_CIPHER_CTX *ctx;
  size_t block;
  size_t pending;  // input bytes the cipher is holding back
  bool encrypt, padding, stream;
  bool chained;    // uses an IV
  // Apple's counter mode counts in the last 8 bytes only and starts again at zero there. BoringSSL's carries into the first 8.
  bool counter;
  uint8_t start[8];  // the first 8 bytes of the counter, which stay
  uint64_t number;   // the last 8, for the block that comes next or is partly used
  size_t used;       // bytes of that block
};

static void startCounter(struct _CCCryptor *c, const uint8_t *iv) {
  memcpy(c->start, iv, 8);
  c->number = c->used = 0;
  for (int i = 8; i < 16; i++) c->number = c->number << 8 | iv[i];
}

static const EVP_CIPHER *cipherFor(CCAlgorithm alg, CCMode mode, size_t keyLength, CCCryptorStatus *status) {
  *status = kCCUnimplemented;
  if (alg == kCCAlgorithmAES) {
    int k = keyLength == 16 ? 0 : keyLength == 24 ? 1 : keyLength == 32 ? 2 : -1;
    if (k < 0) { *status = kCCKeySizeError; return NULL; }
    switch (mode) {
      case kCCModeECB: return k == 0 ? EVP_aes_128_ecb() : k == 1 ? EVP_aes_192_ecb() : EVP_aes_256_ecb();
      case kCCModeCBC: return k == 0 ? EVP_aes_128_cbc() : k == 1 ? EVP_aes_192_cbc() : EVP_aes_256_cbc();
      case kCCModeCTR: return k == 0 ? EVP_aes_128_ctr() : k == 1 ? EVP_aes_192_ctr() : EVP_aes_256_ctr();
      case kCCModeOFB: return k == 0 ? EVP_aes_128_ofb() : k == 1 ? EVP_aes_192_ofb() : EVP_aes_256_ofb();
    }
  } else if (alg == kCCAlgorithmDES || alg == kCCAlgorithm3DES) {
    bool triple = alg == kCCAlgorithm3DES;
    if (keyLength != (triple ? 24 : 8)) { *status = kCCKeySizeError; return NULL; }
    if (mode == kCCModeECB) return triple ? EVP_des_ede3_ecb() : EVP_des_ecb();
    if (mode == kCCModeCBC) return triple ? EVP_des_ede3_cbc() : EVP_des_cbc();
  } else if (alg == kCCAlgorithmRC4) {
    if (keyLength < 1 || keyLength > 256) { *status = kCCKeySizeError; return NULL; }
    return EVP_rc4();
  } else if (alg > kCCAlgorithmBlowfish) {
    *status = kCCParamError;
  }
  return NULL;
}

CCCryptorStatus CCCryptorCreateWithMode(CCOperation op, CCMode mode, CCAlgorithm alg, CCPadding padding, const void *iv,
                                        const void *key, size_t keyLength, const void *tweak, size_t tweakLength,
                                        int numRounds, CCModeOptions options, CCCryptorRef *out) {
  CCCryptorStatus status;
  (void)tweak; (void)tweakLength; (void)numRounds; (void)options;
  if (!out || !key || op > kCCDecrypt || padding > ccPKCS7Padding) return kCCParamError;
  *out = NULL;
  const EVP_CIPHER *cipher = cipherFor(alg, mode, keyLength, &status);
  if (!cipher) return status;
  CCCryptorRef c = calloc(1, sizeof *c);
  if (!c || !(c->ctx = EVP_CIPHER_CTX_new())) { free(c); return kCCMemoryFailure; }
  static const uint8_t zero[EVP_MAX_IV_LENGTH];
  c->encrypt = op == kCCEncrypt;
  c->block = EVP_CIPHER_block_size(cipher);
  c->stream = c->block == 1;
  c->padding = padding == ccPKCS7Padding && !c->stream;
  c->chained = EVP_CIPHER_iv_length(cipher) > 0;
  if (!EVP_CipherInit_ex(c->ctx, cipher, NULL, NULL, NULL, c->encrypt) ||
      (alg == kCCAlgorithmRC4 && !EVP_CIPHER_CTX_set_key_length(c->ctx, (unsigned)keyLength)) ||
      !EVP_CipherInit_ex(c->ctx, NULL, NULL, key, iv ? iv : zero, c->encrypt)) {
    CCCryptorRelease(c);
    return kCCUnspecifiedError;
  }
  EVP_CIPHER_CTX_set_padding(c->ctx, c->padding);
  c->counter = mode == kCCModeCTR;
  if (c->counter) startCounter(c, iv ? iv : zero);
  *out = c;
  return kCCSuccess;
}

CCCryptorStatus CCCryptorCreate(CCOperation op, CCAlgorithm alg, CCOptions options, const void *key, size_t keyLength,
                                const void *iv, CCCryptorRef *out) {
  if (options & ~(CCOptions)(kCCOptionPKCS7Padding | kCCOptionECBMode)) return kCCParamError;
  CCMode mode = alg == kCCAlgorithmRC4 ? kCCModeRC4 : options & kCCOptionECBMode ? kCCModeECB : kCCModeCBC;
  return CCCryptorCreateWithMode(op, mode, alg, options & kCCOptionPKCS7Padding ? ccPKCS7Padding : ccNoPadding, iv, key,
                                 keyLength, NULL, 0, 0, 0, out);
}

CCCryptorStatus CCCryptorRelease(CCCryptorRef c) {
  if (c) { EVP_CIPHER_CTX_free(c->ctx); free(c); }
  return kCCSuccess;
}

// How many bytes an update with n more bytes writes. A padded decryption keeps its last whole block for final.
static size_t updateLength(CCCryptorRef c, size_t n) {
  size_t total = c->pending + n;
  if (c->stream) return n;
  if (c->padding && !c->encrypt) return total ? (total - 1) / c->block * c->block : 0;
  return total / c->block * c->block;
}

size_t CCCryptorGetOutputLength(CCCryptorRef c, size_t n, bool final) {
  if (!final) return updateLength(c, n);
  size_t total = c->pending + n;
  return c->padding && c->encrypt ? (total / c->block + 1) * c->block : total;
}

CCCryptorStatus CCCryptorUpdate(CCCryptorRef c, const void *in, size_t n, void *out, size_t available, size_t *moved) {
  if (!c || (!in && n)) return kCCParamError;
  size_t need = updateLength(c, n), done = 0;
  if (moved) *moved = need;
  if (available < need || (need && !out)) return kCCBufferTooSmall;
  c->pending = c->pending + n - need;
  const uint8_t *p = in;
  while (n) {
    int part = n > 1 << 30 ? 1 << 30 : (int)n, written = 0;
    uint64_t left = 0 - c->number;  // blocks until the counter starts again, where 0 stands for 2^64
    bool wraps = c->counter && left && left <= 1 << 26 && (uint64_t)part >= left * 16 - c->used;
    if (wraps) part = (int)(left * 16 - c->used);
    uint8_t scratch[EVP_MAX_BLOCK_LENGTH * 2];  // when nothing is written, out may be NULL
    if (!EVP_CipherUpdate(c->ctx, need ? (uint8_t *)out + done : scratch, &written, p, part)) return kCCUnspecifiedError;
    done += (size_t)written; p += part; n -= (size_t)part;
    if (c->counter) { c->used += (size_t)part; c->number += c->used / 16; c->used %= 16; }
    if (wraps) {
      uint8_t iv[16] = {0};
      memcpy(iv, c->start, 8);
      if (!EVP_CipherInit_ex(c->ctx, NULL, NULL, NULL, iv, -1)) return kCCUnspecifiedError;
    }
  }
  if (moved) *moved = done;
  return kCCSuccess;
}

CCCryptorStatus CCCryptorFinal(CCCryptorRef c, void *out, size_t available, size_t *moved) {
  uint8_t last[EVP_MAX_BLOCK_LENGTH];
  int written = 0;
  if (!c) return kCCParamError;
  if (moved) *moved = 0;
  if (c->stream) return kCCSuccess;
  if (!c->padding) return c->pending ? kCCAlignmentError : kCCSuccess;
  if (c->encrypt && available < c->block) { if (moved) *moved = c->block; return kCCBufferTooSmall; }
  if (!c->encrypt && c->pending != c->block) return c->pending ? kCCAlignmentError : kCCDecodeError;
  if (!EVP_CipherFinal_ex(c->ctx, last, &written)) return kCCDecodeError;
  if (moved) *moved = (size_t)written;
  if ((size_t)written > available) return kCCBufferTooSmall;
  if (written) memcpy(out, last, (size_t)written);
  explicit_bzero(last, sizeof last);
  c->pending = 0;
  return kCCSuccess;
}

CCCryptorStatus CCCryptorReset(CCCryptorRef c, const void *iv) {
  static const uint8_t zero[EVP_MAX_IV_LENGTH];
  if (!c) return kCCParamError;
  if (!c->chained && c->stream) return kCCUnimplemented;  // RC4 would need its key again
  c->pending = 0;
  if (c->counter) startCounter(c, iv ? iv : zero);
  return EVP_CipherInit_ex(c->ctx, NULL, NULL, NULL, !c->chained ? NULL : iv ? iv : zero, -1) ? kCCSuccess : kCCUnspecifiedError;
}

CCCryptorStatus CCCrypt(CCOperation op, CCAlgorithm alg, CCOptions options, const void *key, size_t keyLength, const void *iv,
                        const void *in, size_t n, void *out, size_t available, size_t *moved) {
  CCCryptorRef c;
  size_t first = 0, last = 0;
  CCCryptorStatus status = CCCryptorCreate(op, alg, options, key, keyLength, iv, &c);
  if (status) return status;
  if (!c->stream && !(c->padding && c->encrypt) && n % c->block) {
    status = kCCAlignmentError;
  } else if (c->encrypt && CCCryptorGetOutputLength(c, n, true) > available) {
    first = CCCryptorGetOutputLength(c, n, true);
    status = kCCBufferTooSmall;
  } else if (!(status = CCCryptorUpdate(c, in, n, out, available, &first))) {
    status = CCCryptorFinal(c, (uint8_t *)out + first, available - first, &last);
    if (status == kCCBufferTooSmall) last = c->block;
  }
  if (moved) *moved = status && status != kCCBufferTooSmall ? 0 : first + last;
  CCCryptorRelease(c);
  return status;
}
