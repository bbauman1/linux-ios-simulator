#pragma once
#include <stdint.h>
/// A netlink socket that becomes readable when a link or an address changes, or -1.
int sim_network_changes(void);

// epoll, which Swift's Glibc module leaves out. Each call of sim_poll_arm allows one event for `id`.
int sim_poll_create(void);
void sim_poll_add(int poll, int fd, uint64_t id);
void sim_poll_arm(int poll, int fd, uint64_t id, int read, int write);
void sim_poll_remove(int poll, int fd);
/// Waits, then writes the ids of sockets that have an event. Returns how many, or 0.
int sim_poll_wait(int poll, uint64_t *ids, int most);

struct sim_tls;
/// Certificates and a private key, in DER
struct sim_tls_identity { const uint8_t *const *certificates; const long *lengths; int count; const uint8_t *key; long key_length; };
/// A client of `host`, or a server if that is NULL. `verify`: 0 not at all, 1 as usual, 2 asks for a certificate and takes any.
/// `who` may be NULL. `protocols` is ALPN's list, each name after its length. Versions are TLS's own numbers, 0 for the default.
/// NULL if there is no OpenSSL 3, or if the key and the certificate don't belong together.
struct sim_tls *sim_tls_create(const char *host, int is_address, int verify, const uint8_t *protocols, unsigned length, int least, int most, const struct sim_tls_identity *who);
void sim_tls_free(struct sim_tls *);
int sim_tls_handshake(struct sim_tls *);  // 1 done, 0 needs more bytes, -1 failed
long sim_tls_verify_result(struct sim_tls *);
int sim_tls_certificate(struct sim_tls *, int index, uint8_t *bytes, int room);
int sim_tls_version(struct sim_tls *);
unsigned sim_tls_protocol(struct sim_tls *, const uint8_t **name);
int sim_tls_feed(struct sim_tls *, const void *bytes, int count);
int sim_tls_drain(struct sim_tls *, void *bytes, int most);
int sim_tls_read(struct sim_tls *, void *bytes, int most);
int sim_tls_write(struct sim_tls *, const void *bytes, int count);
void sim_tls_finish(struct sim_tls *);
