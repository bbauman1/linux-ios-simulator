#pragma once
#include <CommonCrypto/CommonCryptoError.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef CCCryptorStatus CCRNGStatus;
CCRNGStatus CCRandomGenerateBytes(void *bytes, size_t count);
#ifdef __cplusplus
}
#endif
