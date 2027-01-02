#pragma once
// Names of Apple's C library that C and C++ files find in headers that Linux has too. simbuild gives this to the files that use one.
#include <SimDarwin/Darwin.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <pthread.h>
#include <string.h>
#include <sys/socket.h>
#ifndef TCP_KEEPALIVE
#define TCP_KEEPALIVE TCP_KEEPIDLE  // seconds without traffic until the connection is checked
#endif
#ifndef SO_NOSIGPIPE
#define SO_NOSIGPIPE 0x1022  // setsockopt refuses it, and needn't know: SIGPIPE is ignored in every app
#endif
// BSD's socket addresses begin with their own length, see SIMFoundation.h.
#ifndef sa_len
static const unsigned char sim_sa_lengths[256] __attribute__((unused)) = {[AF_UNIX] = 110, [AF_INET] = 16, [AF_INET6] = 28, [AF_PACKET] = 20};
#define sa_len sa_family[sim_sa_lengths]
#endif
#ifdef SIM_OWN_IFREQ  // The file describes BSD's request itself, and Linux has the name of its first field as a macro.
#include <net/if.h>
#undef ifr_name
#endif
/// Apple's names the calling thread. Linux keeps 15 letters and refuses longer names, so the rest is left out.
static inline int sim_name_thread(const char *name) {
  char text[16];
  strncpy(text, name ? name : "", sizeof text - 1); text[sizeof text - 1] = 0;
#if defined(__USE_GNU) || defined(__cplusplus)
  return pthread_setname_np(pthread_self(), text);
#else
  extern int pthread_setname_np(pthread_t, const char *);
  return pthread_setname_np(pthread_self(), text);
#endif
}
#ifdef __cplusplus
static inline int pthread_setname_np(const char *name) { return sim_name_thread(name); }
#else
#define pthread_setname_np(name) sim_name_thread(name)
#endif
