// The certificate and key operations that Security needs from BoringSSL, as a small C API for its Swift code.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

// Results that vary in size are malloc'ed; the caller frees them.
typedef struct { uint8_t *bytes; size_t count; } SimBytes;

bool sim_random(void *out, size_t count);

typedef struct {
  SimBytes summary, commonName, emails, issuer, subject, serial, publicKey;
  bool publicKeyIsRSA;
  int64_t notBefore, notAfter;
} SimCertificateInfo;
bool sim_certificate_info(const uint8_t *der, size_t count, SimCertificateInfo *info);
void sim_certificate_info_free(SimCertificateInfo *info);
SimBytes sim_pem_to_der(const uint8_t *pem, size_t count);  // every certificate of a PEM file, one after another

typedef struct { const uint8_t *bytes; size_t count; } SimSpan;
typedef enum {
  SimTrustOK, SimTrustNoRoot, SimTrustExpired, SimTrustNotYetValid, SimTrustHostName, SimTrustOther, SimTrustInvalidInput
} SimTrustResult;
// certificates[0] is the leaf. chain receives the DER of the chain that was built.
SimTrustResult sim_trust_evaluate(const SimSpan *certificates, size_t certificateCount, const SimSpan *anchors, size_t anchorCount,
                                  bool isTLS, const char *hostName, int64_t time, SimBytes *chain, size_t *chainCount);

// Keys use Apple's external formats: PKCS #1 for RSA, X9.63 for EC.
SimBytes sim_key_generate(bool rsa, int bits);
bool sim_key_check(bool rsa, bool isPrivate, const uint8_t *key, size_t count, int *bits);
SimBytes sim_key_public(bool rsa, const uint8_t *key, size_t count);
typedef enum { SimPadPKCS1, SimPadPSS, SimPadOAEP, SimPadNone } SimPadding;
SimBytes sim_key_sign(bool rsa, const uint8_t *key, size_t count, SimPadding padding, int sha, const uint8_t *digest, size_t digestCount);
bool sim_key_verify(bool rsa, const uint8_t *key, size_t count, SimPadding padding, int sha, const uint8_t *digest, size_t digestCount,
                    const uint8_t *signature, size_t signatureCount);
SimBytes sim_key_crypt(bool encrypt, const uint8_t *key, size_t count, SimPadding padding, int sha, const uint8_t *in, size_t inCount);
SimBytes sim_key_agree(const uint8_t *key, size_t count, const uint8_t *peer, size_t peerCount);
SimBytes sim_digest(int sha, const uint8_t *in, size_t count);
/// AES-GCM with a tag of 16 bytes behind the text. Nothing when the tag is wrong.
SimBytes sim_gcm(bool seal, const uint8_t *key, size_t keyCount, const uint8_t *nonce, size_t nonceCount, const uint8_t *about, size_t aboutCount, const uint8_t *in, size_t count);

typedef struct { SimBytes key; bool keyIsRSA; SimBytes chain; size_t chainCount; } SimIdentity;
bool sim_pkcs12(const uint8_t *in, size_t count, const char *password, SimIdentity *out);
