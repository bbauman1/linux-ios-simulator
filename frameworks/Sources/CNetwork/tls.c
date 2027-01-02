#include "CNetwork.h"
#include <dlfcn.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

// TLS through the system's OpenSSL 3, which is loaded when the first connection asks for it. The few
// functions and constants used here are declared below, so that building needs no OpenSSL headers.
#define FUNCTIONS(F) \
  F(void *, TLS_client_method, (void)) F(void *, SSL_CTX_new, (const void *)) F(void, SSL_CTX_free, (void *)) \
  F(int, SSL_CTX_set_default_verify_paths, (void *)) F(void, SSL_CTX_set_verify, (void *, int, void *)) \
  F(long, SSL_CTX_ctrl, (void *, int, long, void *)) \
  F(void *, SSL_new, (void *)) F(void, SSL_free, (void *)) F(void, SSL_set_bio, (void *, void *, void *)) \
  F(long, SSL_ctrl, (void *, int, long, void *)) F(void *, SSL_get0_param, (void *)) \
  F(int, SSL_set_alpn_protos, (void *, const unsigned char *, unsigned)) F(void, SSL_get0_alpn_selected, (const void *, const unsigned char **, unsigned *)) \
  F(int, SSL_connect, (void *)) F(int, SSL_get_error, (const void *, int)) F(long, SSL_get_verify_result, (const void *)) \
  F(int, SSL_read, (void *, void *, int)) F(int, SSL_write, (void *, const void *, int)) F(int, SSL_shutdown, (void *)) \
  F(int, SSL_version, (const void *)) F(void *, SSL_get_peer_cert_chain, (const void *)) \
  F(int, OPENSSL_sk_num, (const void *)) F(void *, OPENSSL_sk_value, (const void *, int)) F(int, i2d_X509, (const void *, unsigned char **)) \
  F(void *, BIO_new, (const void *)) F(const void *, BIO_s_mem, (void)) F(int, BIO_read, (void *, void *, int)) \
  F(int, BIO_write, (void *, const void *, int)) F(size_t, BIO_ctrl_pending, (void *)) F(void, ERR_clear_error, (void)) \
  F(void *, TLS_server_method, (void)) F(void, SSL_set_accept_state, (void *)) F(void, SSL_set_connect_state, (void *)) F(int, SSL_do_handshake, (void *)) \
  F(void *, d2i_X509, (void *, const unsigned char **, long)) F(void, X509_free, (void *)) F(int, SSL_CTX_use_certificate, (void *, void *)) \
  F(void *, d2i_AutoPrivateKey, (void *, const unsigned char **, long)) F(void, EVP_PKEY_free, (void *)) F(int, SSL_CTX_use_PrivateKey, (void *, void *)) \
  F(int, SSL_CTX_check_private_key, (const void *)) F(void *, SSL_get0_peer_certificate, (const void *)) \
  F(void, SSL_CTX_set_alpn_select_cb, (void *, int (*)(void *, const unsigned char **, unsigned char *, const unsigned char *, unsigned, void *), void *)) \
  F(int, X509_VERIFY_PARAM_set1_host, (void *, const char *, size_t)) F(int, X509_VERIFY_PARAM_set1_ip_asc, (void *, const char *))
#define DECLARE(type, name, parameters) static type (*p_##name) parameters;
FUNCTIONS(DECLARE)

enum { VERIFY_PEER = 1, VERIFY_MUST = 2, ADD_CHAIN = 14, SET_MIN_VERSION = 123, SET_MAX_VERSION = 124, SET_HOST_NAME = 55, WANT_READ = 2, WANT_WRITE = 3, ZERO_RETURN = 6 };
#define EXPORT __attribute__((visibility("default")))

static int loaded;
static void load(void) {
  void *library = dlopen("libssl.so.3", RTLD_NOW | RTLD_LOCAL);
  if (!library) return;
  // Connections still close on other threads while the app ends, so OpenSSL has to keep what they use. 0x80000: no cleanup at the end.
  int (*start)(uint64_t, const void *) = (int (*)(uint64_t, const void *))dlsym(library, "OPENSSL_init_crypto");
  if (start) start(0x80000, NULL);
  loaded = 1;  // libcrypto's functions are found through libssl, which depends on it
#define LOOK(type, name, parameters) if (!(p_##name = (type (*) parameters)dlsym(library, #name))) loaded = 0;
  FUNCTIONS(LOOK)
}

struct sim_tls { void *context, *ssl, *in, *out; int serves; unsigned length; uint8_t protocols[]; };

static int accept_all(int ok, void *store) { (void)ok; (void)store; return 1; }
/// The first of the server's protocols that the client has too. Without one, the connection goes on without a protocol.
static int choose(void *ssl, const unsigned char **out, unsigned char *size, const unsigned char *theirs, unsigned count, void *own) {
  (void)ssl; struct sim_tls *t = own;
  for (unsigned i = 0; i < t->length; i += 1 + t->protocols[i])
    for (unsigned k = 0; k + theirs[k] < count; k += 1 + theirs[k])
      if (theirs[k] == t->protocols[i] && !memcmp(theirs + k + 1, t->protocols + i + 1, theirs[k])) { *out = theirs + k + 1; *size = theirs[k]; return 0; }
  return 3;  // SSL_TLSEXT_ERR_NOACK
}


/// The certificates that this side shows, its own first, and the key that belongs to it. 0 if they don't fit.
static int identify(struct sim_tls *t, const struct sim_tls_identity *who) {
  for (int i = 0; i < who->count; i++) {
    const unsigned char *at = who->certificates[i];
    void *one = p_d2i_X509(0, &at, who->lengths[i]);
    if (!one) return 0;
    int ok = i ? p_SSL_CTX_ctrl(t->context, ADD_CHAIN, 0, one) > 0 : p_SSL_CTX_use_certificate(t->context, one);
    if (!ok || !i) p_X509_free(one);  // the context owns the ones of the chain
    if (!ok) return 0;
  }
  const unsigned char *at = who->key;
  void *key = p_d2i_AutoPrivateKey(0, &at, who->key_length);
  if (!key) return 0;
  int ok = p_SSL_CTX_use_PrivateKey(t->context, key) == 1 && p_SSL_CTX_check_private_key(t->context) == 1;
  p_EVP_PKEY_free(key);
  return ok;
}

EXPORT struct sim_tls *sim_tls_create(const char *host, int is_address, int verify, const uint8_t *protocols, unsigned length, int least, int most, const struct sim_tls_identity *who) {
  int serves = !host;
  static pthread_once_t once = PTHREAD_ONCE_INIT;
  pthread_once(&once, load);
  if (!loaded) return 0;
  struct sim_tls *t = calloc(1, sizeof *t + length);
  if (!t || !(t->context = p_SSL_CTX_new(serves ? p_TLS_server_method() : p_TLS_client_method()))) { free(t); return 0; }
  t->serves = serves; t->length = length;
  if (length) memcpy(t->protocols, protocols, length);
  if (who && !identify(t, who)) { p_SSL_CTX_free(t->context); free(t); return 0; }
  if (serves && length) p_SSL_CTX_set_alpn_select_cb(t->context, choose, t);
  p_SSL_CTX_set_default_verify_paths(t->context);
  p_SSL_CTX_set_verify(t->context, verify ? VERIFY_PEER | (serves ? VERIFY_MUST : 0) : 0, verify == 2 ? (void *)accept_all : 0);
  p_SSL_CTX_ctrl(t->context, SET_MIN_VERSION, least ? least : 0x0303, 0);
  if (most) p_SSL_CTX_ctrl(t->context, SET_MAX_VERSION, most, 0);
  t->ssl = p_SSL_new(t->context); t->in = p_BIO_new(p_BIO_s_mem()); t->out = p_BIO_new(p_BIO_s_mem());
  p_SSL_set_bio(t->ssl, t->in, t->out);
  int ok = 1;
  if (serves) { p_SSL_set_accept_state(t->ssl); return t; }
  p_SSL_set_connect_state(t->ssl);
  if (is_address) ok = p_X509_VERIFY_PARAM_set1_ip_asc(p_SSL_get0_param(t->ssl), host);
  else ok = p_X509_VERIFY_PARAM_set1_host(p_SSL_get0_param(t->ssl), host, 0) && p_SSL_ctrl(t->ssl, SET_HOST_NAME, 0, (void *)host);
  if (length && p_SSL_set_alpn_protos(t->ssl, protocols, length)) ok = 0;
  if (!ok) { sim_tls_free(t); return 0; }
  return t;
}
EXPORT void sim_tls_free(struct sim_tls *t) { p_SSL_free(t->ssl); p_SSL_CTX_free(t->context); free(t); }

EXPORT int sim_tls_handshake(struct sim_tls *t) {
  p_ERR_clear_error();
  int result = p_SSL_do_handshake(t->ssl);
  if (result == 1) return 1;
  int error = p_SSL_get_error(t->ssl, result);
  return error == WANT_READ || error == WANT_WRITE ? 0 : -1;
}
EXPORT long sim_tls_verify_result(struct sim_tls *t) { return p_SSL_get_verify_result(t->ssl); }
/// The length of one of the other side's certificates, its own first, or 0. Written to `bytes` if there is room.
EXPORT int sim_tls_certificate(struct sim_tls *t, int index, uint8_t *bytes, int room) {
  void *chain = p_SSL_get_peer_cert_chain(t->ssl), *own = t->serves ? p_SSL_get0_peer_certificate(t->ssl) : 0;
  if (own && index-- == 0) {  // a server's list leaves out the client's own certificate
    int length = p_i2d_X509(own, 0);
    if (length > 0 && length <= room) p_i2d_X509(own, &bytes);
    return length;
  }
  if (!chain || index >= p_OPENSSL_sk_num(chain)) return 0;
  void *one = p_OPENSSL_sk_value(chain, index);
  int length = p_i2d_X509(one, 0);
  if (length > 0 && length <= room) p_i2d_X509(one, &bytes);
  return length;
}
EXPORT int sim_tls_version(struct sim_tls *t) { return p_SSL_version(t->ssl); }
EXPORT unsigned sim_tls_protocol(struct sim_tls *t, const uint8_t **name) { unsigned n = 0; p_SSL_get0_alpn_selected(t->ssl, name, &n); return n; }
EXPORT int sim_tls_feed(struct sim_tls *t, const void *bytes, int count) { return p_BIO_write(t->in, bytes, count); }
EXPORT int sim_tls_drain(struct sim_tls *t, void *bytes, int most) { return p_BIO_ctrl_pending(t->out) ? p_BIO_read(t->out, bytes, most) : 0; }
/// Bytes read, 0 if more has to arrive first, -1 for an error, -2 once the other side has said that it is done
EXPORT int sim_tls_read(struct sim_tls *t, void *bytes, int most) {
  p_ERR_clear_error();
  int n = p_SSL_read(t->ssl, bytes, most);
  if (n > 0) return n;
  int error = p_SSL_get_error(t->ssl, n);
  return error == WANT_READ || error == WANT_WRITE ? 0 : error == ZERO_RETURN ? -2 : -1;
}
/// The memory it writes to grows as needed, so everything is taken at once.
EXPORT int sim_tls_write(struct sim_tls *t, const void *bytes, int count) { p_ERR_clear_error(); return p_SSL_write(t->ssl, bytes, count) == count; }
EXPORT void sim_tls_finish(struct sim_tls *t) { p_ERR_clear_error(); p_SSL_shutdown(t->ssl); }
