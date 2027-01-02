#include "include/CSecurity.h"
#include <CCryptoBoringSSL.h>
#include <CCryptoBoringSSL_x509v3.h>
#include <CCryptoBoringSSL_pkcs12.h>
#include <stdlib.h>
#include <string.h>
#include <sys/random.h>

bool sim_random(void *out, size_t count) {
  for (uint8_t *p = out; count;) {
    ssize_t n = getrandom(p, count, 0);
    if (n < 0) return false;
    p += n; count -= (size_t)n;
  }
  return true;
}

static SimBytes copyOf(const void *p, size_t n) {
  SimBytes b = {malloc(n ? n : 1), n};
  if (b.bytes && n) memcpy(b.bytes, p, n);
  return b;
}
// Takes a buffer that BoringSSL allocated.
static SimBytes take(uint8_t *p, int n) {
  if (!p || n < 0) return (SimBytes){0};
  SimBytes b = copyOf(p, (size_t)n);
  OPENSSL_free(p);
  return b;
}

static SimBytes derOf(X509 *x) { uint8_t *p = NULL; int n = i2d_X509(x, &p); return take(p, n); }
static X509 *parse(const uint8_t *der, size_t count) {
  const uint8_t *p = der;
  X509 *x = d2i_X509(NULL, &p, (long)count);
  if (x && p != der + count) { X509_free(x); x = NULL; }
  return x;
}
static SimBytes nameEntry(X509 *x, int nid) {
  X509_NAME *name = X509_get_subject_name(x);
  int last = -1;
  for (int i; (i = X509_NAME_get_index_by_NID(name, nid, last)) >= 0;) last = i;  // the most specific one is last
  if (last < 0) return (SimBytes){0};
  uint8_t *text = NULL;
  int n = ASN1_STRING_to_UTF8(&text, X509_NAME_ENTRY_get_data(X509_NAME_get_entry(name, last)));
  return take(text, n);
}
static SimBytes nameDER(X509_NAME *name) { uint8_t *p = NULL; int n = i2d_X509_NAME(name, &p); return take(p, n); }

// The key in Apple's external format.
static SimBytes external(EVP_PKEY *key, bool isPrivate) {
  RSA *rsa = EVP_PKEY_get0_RSA(key);
  EC_KEY *ec = EVP_PKEY_get0_EC_KEY(key);
  uint8_t *p = NULL;
  if (rsa) {
    int n = isPrivate ? i2d_RSAPrivateKey(rsa, &p) : i2d_RSAPublicKey(rsa, &p);
    return take(p, n);
  }
  if (!ec) return (SimBytes){0};
  uint8_t out[1 + 3 * 66];
  const EC_GROUP *group = EC_KEY_get0_group(ec);
  size_t n = EC_POINT_point2oct(group, EC_KEY_get0_public_key(ec), POINT_CONVERSION_UNCOMPRESSED, out, sizeof out, NULL);
  if (!n) return (SimBytes){0};
  if (isPrivate) {
    size_t half = (n - 1) / 2;
    if (!EC_KEY_get0_private_key(ec) || !BN_bn2bin_padded(out + n, half, EC_KEY_get0_private_key(ec))) return (SimBytes){0};
    n += half;
  }
  SimBytes b = copyOf(out, n);
  OPENSSL_cleanse(out, sizeof out);
  return b;
}

static EVP_PKEY *load(bool rsa, const uint8_t *in, size_t count, bool *isPrivate) {
  EVP_PKEY *key = EVP_PKEY_new();
  if (rsa) {
    const uint8_t *p = in;
    RSA *r = d2i_RSAPrivateKey(NULL, &p, (long)count);
    *isPrivate = r != NULL;
    if (!r) { p = in; r = d2i_RSAPublicKey(NULL, &p, (long)count); }
    if (r && p == in + count && EVP_PKEY_assign_RSA(key, r)) return key;
    if (r && p != in + count) RSA_free(r);
  } else if (count && in[0] == 4) {
    static const struct { int nid; size_t size; } curves[] = {
      {NID_X9_62_prime256v1, 32}, {NID_secp384r1, 48}, {NID_secp521r1, 66}};
    for (int i = 0; i < 3; i++) {
      size_t size = curves[i].size, public = 1 + 2 * size;
      if (count != public && count != public + size) continue;
      EC_KEY *ec = EC_KEY_new_by_curve_name(curves[i].nid);
      *isPrivate = count > public;
      bool ok = ec && EC_KEY_oct2key(ec, in, public, NULL) && (!*isPrivate || EC_KEY_oct2priv(ec, in + public, size)) &&
                EC_KEY_check_key(ec) && EVP_PKEY_assign_EC_KEY(key, ec);
      if (ok) return key;
      EC_KEY_free(ec);
    }
  }
  EVP_PKEY_free(key);
  return NULL;
}

bool sim_certificate_info(const uint8_t *der, size_t count, SimCertificateInfo *info) {
  memset(info, 0, sizeof *info);
  X509 *x = parse(der, count);
  if (!x) return false;
  info->commonName = nameEntry(x, NID_commonName);
  static const int order[] = {NID_commonName, NID_organizationalUnitName, NID_organizationName, NID_pkcs9_emailAddress};
  for (int i = 0; i < 4 && !info->summary.bytes; i++) info->summary = nameEntry(x, order[i]);
  info->issuer = nameDER(X509_get_issuer_name(x));
  info->subject = nameDER(X509_get_subject_name(x));
  const ASN1_INTEGER *serial = X509_get0_serialNumber(x);
  info->serial = copyOf(ASN1_STRING_get0_data(serial), (size_t)ASN1_STRING_length(serial));
  STACK_OF(OPENSSL_STRING) *emails = X509_get1_email(x);
  size_t total = 0;
  for (size_t i = 0; i < sk_OPENSSL_STRING_num(emails); i++) total += strlen(sk_OPENSSL_STRING_value(emails, i)) + 1;
  info->emails = (SimBytes){calloc(1, total + 1), 0};
  for (size_t i = 0; i < sk_OPENSSL_STRING_num(emails); i++) {  // separated by line breaks
    const char *e = sk_OPENSSL_STRING_value(emails, i);
    memcpy(info->emails.bytes + info->emails.count, e, strlen(e));
    info->emails.count += strlen(e);
    info->emails.bytes[info->emails.count++] = '\n';
  }
  X509_email_free(emails);
  ASN1_TIME_to_posix(X509_get0_notBefore(x), &info->notBefore);
  ASN1_TIME_to_posix(X509_get0_notAfter(x), &info->notAfter);
  EVP_PKEY *key = X509_get_pubkey(x);
  if (key) {
    info->publicKey = external(key, false);
    info->publicKeyIsRSA = EVP_PKEY_id(key) == EVP_PKEY_RSA;
    EVP_PKEY_free(key);
  }
  X509_free(x);
  return true;
}
void sim_certificate_info_free(SimCertificateInfo *i) {
  free(i->summary.bytes); free(i->commonName.bytes); free(i->emails.bytes); free(i->issuer.bytes);
  free(i->subject.bytes); free(i->serial.bytes); free(i->publicKey.bytes);
}

static void append(SimBytes *all, X509 *x) {
  SimBytes der = derOf(x);
  uint8_t *bigger = realloc(all->bytes, all->count + der.count);
  if (bigger) {
    memcpy(bigger + all->count, der.bytes, der.count);
    *all = (SimBytes){bigger, all->count + der.count};
  }
  free(der.bytes);
}

SimBytes sim_pem_to_der(const uint8_t *pem, size_t count) {
  SimBytes all = {0};
  BIO *bio = BIO_new_mem_buf(pem, (ossl_ssize_t)count);
  for (X509 *x; (x = PEM_read_bio_X509(bio, NULL, NULL, NULL)); X509_free(x)) append(&all, x);
  ERR_clear_error();
  BIO_free(bio);
  return all;
}

SimTrustResult sim_trust_evaluate(const SimSpan *certificates, size_t certificateCount, const SimSpan *anchors, size_t anchorCount,
                                  bool isTLS, const char *hostName, int64_t time, SimBytes *chain, size_t *chainCount) {
  SimTrustResult result = SimTrustInvalidInput;
  *chain = (SimBytes){0}; *chainCount = 0;
  X509 *leaf = certificateCount ? parse(certificates[0].bytes, certificates[0].count) : NULL;
  X509_STORE *store = X509_STORE_new();
  X509_STORE_CTX *ctx = X509_STORE_CTX_new();
  STACK_OF(X509) *others = sk_X509_new_null();
  if (!leaf || !store || !ctx || !others) goto done;
  for (size_t i = 1; i < certificateCount; i++) {
    X509 *x = parse(certificates[i].bytes, certificates[i].count);
    if (x && !sk_X509_push(others, x)) X509_free(x);
  }
  for (size_t i = 0; i < anchorCount; i++) {
    X509 *x = parse(anchors[i].bytes, anchors[i].count);
    if (x) { X509_STORE_add_cert(store, x); X509_free(x); }
  }
  if (!X509_STORE_CTX_init(ctx, store, leaf, others)) goto done;
  X509_VERIFY_PARAM *param = X509_STORE_CTX_get0_param(ctx);
  X509_VERIFY_PARAM_set_flags(param, X509_V_FLAG_PARTIAL_CHAIN);  // Apple accepts any certificate as an anchor
  X509_VERIFY_PARAM_set_time_posix(param, time);
  if (isTLS) X509_VERIFY_PARAM_set_purpose(param, X509_PURPOSE_SSL_SERVER);
  if (hostName && !X509_VERIFY_PARAM_set1_ip_asc(param, hostName) && !X509_VERIFY_PARAM_set1_host(param, hostName, strlen(hostName))) goto done;
  bool ok = X509_verify_cert(ctx) == 1;
  int error = X509_STORE_CTX_get_error(ctx);
  if (ok) result = SimTrustOK;
  else switch (error) {
    case X509_V_ERR_UNABLE_TO_GET_ISSUER_CERT: case X509_V_ERR_UNABLE_TO_GET_ISSUER_CERT_LOCALLY:
    case X509_V_ERR_DEPTH_ZERO_SELF_SIGNED_CERT: case X509_V_ERR_SELF_SIGNED_CERT_IN_CHAIN:
    case X509_V_ERR_UNABLE_TO_VERIFY_LEAF_SIGNATURE: result = SimTrustNoRoot; break;
    case X509_V_ERR_CERT_HAS_EXPIRED: result = SimTrustExpired; break;
    case X509_V_ERR_CERT_NOT_YET_VALID: result = SimTrustNotYetValid; break;
    case X509_V_ERR_HOSTNAME_MISMATCH: case X509_V_ERR_IP_ADDRESS_MISMATCH: result = SimTrustHostName; break;
    default: result = SimTrustOther;
  }
  STACK_OF(X509) *built = X509_STORE_CTX_get0_chain(ctx);
  for (size_t i = 0; built && i < sk_X509_num(built); i++, ++*chainCount) append(chain, sk_X509_value(built, i));
done:
  sk_X509_pop_free(others, X509_free);
  X509_STORE_CTX_free(ctx);
  X509_STORE_free(store);
  X509_free(leaf);
  ERR_clear_error();
  return result;
}

SimBytes sim_key_generate(bool rsa, int bits) {
  SimBytes out = {0};
  EVP_PKEY *key = EVP_PKEY_new();
  bool ok = false;
  if (rsa) {
    RSA *r = RSA_new();
    BIGNUM *e = BN_new();
    ok = BN_set_word(e, RSA_F4) && RSA_generate_key_ex(r, bits, e, NULL) && EVP_PKEY_set1_RSA(key, r);
    BN_free(e); RSA_free(r);
  } else {
    int nid = bits == 256 ? NID_X9_62_prime256v1 : bits == 384 ? NID_secp384r1 : bits == 521 ? NID_secp521r1 : 0;
    EC_KEY *ec = nid ? EC_KEY_new_by_curve_name(nid) : NULL;
    ok = ec && EC_KEY_generate_key(ec) && EVP_PKEY_set1_EC_KEY(key, ec);
    EC_KEY_free(ec);
  }
  if (ok) out = external(key, true);
  EVP_PKEY_free(key);
  ERR_clear_error();
  return out;
}

bool sim_key_check(bool rsa, bool isPrivate, const uint8_t *in, size_t count, int *bits) {
  bool found = false;
  EVP_PKEY *key = load(rsa, in, count, &found);
  if (key) *bits = EVP_PKEY_bits(key);
  EVP_PKEY_free(key);
  ERR_clear_error();
  return key && found == isPrivate;
}

SimBytes sim_key_public(bool rsa, const uint8_t *in, size_t count) {
  bool isPrivate;
  EVP_PKEY *key = load(rsa, in, count, &isPrivate);
  SimBytes out = key ? external(key, false) : (SimBytes){0};
  EVP_PKEY_free(key);
  ERR_clear_error();
  return out;
}

static const EVP_MD *md(int sha) {
  switch (sha) {
    case 1: return EVP_sha1();
    case 224: return EVP_sha224();
    case 256: return EVP_sha256();
    case 384: return EVP_sha384();
    case 512: return EVP_sha512();
  }
  return NULL;
}
SimBytes sim_digest(int sha, const uint8_t *in, size_t count) {
  uint8_t out[EVP_MAX_MD_SIZE];
  unsigned n = 0;
  return EVP_Digest(in, count, out, &n, md(sha), NULL) ? copyOf(out, n) : (SimBytes){0};
}

static bool configure(EVP_PKEY_CTX *ctx, bool rsa, SimPadding padding, int sha) {
  if (sha && !EVP_PKEY_CTX_set_signature_md(ctx, md(sha))) return false;
  if (!rsa) return true;
  if (padding == SimPadNone) return EVP_PKEY_CTX_set_rsa_padding(ctx, RSA_NO_PADDING);
  if (padding != SimPadPSS) return EVP_PKEY_CTX_set_rsa_padding(ctx, RSA_PKCS1_PADDING);
  return EVP_PKEY_CTX_set_rsa_padding(ctx, RSA_PKCS1_PSS_PADDING) && EVP_PKEY_CTX_set_rsa_pss_saltlen(ctx, -1);  // as long as the digest
}

SimBytes sim_key_sign(bool rsa, const uint8_t *in, size_t count, SimPadding padding, int sha, const uint8_t *digest, size_t digestCount) {
  bool isPrivate;
  EVP_PKEY *key = load(rsa, in, count, &isPrivate);
  EVP_PKEY_CTX *ctx = key && isPrivate ? EVP_PKEY_CTX_new(key, NULL) : NULL;
  uint8_t out[2048];
  size_t n = sizeof out;
  bool ok = ctx && EVP_PKEY_sign_init(ctx) && configure(ctx, rsa, padding, sha) && EVP_PKEY_sign(ctx, out, &n, digest, digestCount);
  EVP_PKEY_CTX_free(ctx);
  EVP_PKEY_free(key);
  ERR_clear_error();
  return ok ? copyOf(out, n) : (SimBytes){0};
}

bool sim_key_verify(bool rsa, const uint8_t *in, size_t count, SimPadding padding, int sha, const uint8_t *digest, size_t digestCount,
                    const uint8_t *signature, size_t signatureCount) {
  bool isPrivate;
  EVP_PKEY *key = load(rsa, in, count, &isPrivate);
  EVP_PKEY_CTX *ctx = key ? EVP_PKEY_CTX_new(key, NULL) : NULL;
  bool ok = ctx && EVP_PKEY_verify_init(ctx) && configure(ctx, rsa, padding, sha) &&
            EVP_PKEY_verify(ctx, signature, signatureCount, digest, digestCount);
  EVP_PKEY_CTX_free(ctx);
  EVP_PKEY_free(key);
  ERR_clear_error();
  return ok;
}

SimBytes sim_key_crypt(bool encrypt, const uint8_t *in, size_t count, SimPadding padding, int sha, const uint8_t *data, size_t dataCount) {
  bool isPrivate;
  EVP_PKEY *key = load(true, in, count, &isPrivate);
  EVP_PKEY_CTX *ctx = key && (encrypt || isPrivate) ? EVP_PKEY_CTX_new(key, NULL) : NULL;
  uint8_t out[2048];
  size_t n = sizeof out;
  int pad = padding == SimPadOAEP ? RSA_PKCS1_OAEP_PADDING : padding == SimPadPKCS1 ? RSA_PKCS1_PADDING : RSA_NO_PADDING;
  bool ok = ctx && (encrypt ? EVP_PKEY_encrypt_init(ctx) : EVP_PKEY_decrypt_init(ctx)) && EVP_PKEY_CTX_set_rsa_padding(ctx, pad) &&
            (padding != SimPadOAEP || (EVP_PKEY_CTX_set_rsa_oaep_md(ctx, md(sha)) && EVP_PKEY_CTX_set_rsa_mgf1_md(ctx, md(sha)))) &&
            (encrypt ? EVP_PKEY_encrypt(ctx, out, &n, data, dataCount) : EVP_PKEY_decrypt(ctx, out, &n, data, dataCount));
  EVP_PKEY_CTX_free(ctx);
  EVP_PKEY_free(key);
  ERR_clear_error();
  return ok ? copyOf(out, n) : (SimBytes){0};
}

SimBytes sim_key_agree(const uint8_t *in, size_t count, const uint8_t *peerBytes, size_t peerCount) {
  bool isPrivate = false, peerPrivate;
  EVP_PKEY *key = load(false, in, count, &isPrivate), *peer = load(false, peerBytes, peerCount, &peerPrivate);
  EVP_PKEY_CTX *ctx = key && peer && isPrivate ? EVP_PKEY_CTX_new(key, NULL) : NULL;
  uint8_t out[66];
  size_t n = sizeof out;
  bool ok = ctx && EVP_PKEY_derive_init(ctx) && EVP_PKEY_derive_set_peer(ctx, peer) && EVP_PKEY_derive(ctx, out, &n);
  EVP_PKEY_CTX_free(ctx);
  EVP_PKEY_free(key);
  EVP_PKEY_free(peer);
  ERR_clear_error();
  return ok ? copyOf(out, n) : (SimBytes){0};
}

bool sim_pkcs12(const uint8_t *in, size_t count, const char *password, SimIdentity *out) {
  memset(out, 0, sizeof *out);
  CBS cbs;
  CBS_init(&cbs, in, count);
  EVP_PKEY *key = NULL;
  STACK_OF(X509) *certificates = sk_X509_new_null();
  bool ok = PKCS12_get_key_and_certs(&key, certificates, &cbs, password) && key && sk_X509_num(certificates);
  // The certificate that belongs to the key comes first.
  for (int pass = 0; ok && pass < 2; pass++) {
    for (size_t i = 0; i < sk_X509_num(certificates); i++) {
      X509 *x = sk_X509_value(certificates, i);
      if ((X509_check_private_key(x, key) == 1) == (pass == 0)) { append(&out->chain, x); out->chainCount++; }
    }
    if (pass == 0 && !out->chainCount) ok = false;
  }
  if (ok) { out->key = external(key, true); out->keyIsRSA = EVP_PKEY_id(key) == EVP_PKEY_RSA; ok = out->key.bytes != NULL; }
  EVP_PKEY_free(key);
  sk_X509_pop_free(certificates, X509_free);
  ERR_clear_error();
  return ok;
}

SimBytes sim_gcm(bool seal, const uint8_t *key, size_t keyCount, const uint8_t *nonce, size_t nonceCount, const uint8_t *about, size_t aboutCount, const uint8_t *in, size_t count) {
  EVP_AEAD_CTX *ctx = EVP_AEAD_CTX_new(keyCount == 32 ? EVP_aead_aes_256_gcm() : EVP_aead_aes_128_gcm(), key, keyCount, 16);
  SimBytes out = {malloc(count + 16), 0};
  bool ok = ctx && out.bytes &&
            (seal ? EVP_AEAD_CTX_seal(ctx, out.bytes, &out.count, count + 16, nonce, nonceCount, in, count, about, aboutCount)
                  : EVP_AEAD_CTX_open(ctx, out.bytes, &out.count, count + 16, nonce, nonceCount, in, count, about, aboutCount));
  EVP_AEAD_CTX_free(ctx);
  ERR_clear_error();
  if (ok) return out;
  free(out.bytes);
  return (SimBytes){0};
}
