// Hardware addresses of network interfaces, as sysctl gives them on Apple's systems. Here it has none (ENOENT), so apps find no address.
#pragma once
#include <net/if.h>
#include <sys/socket.h>
#include <sys/types.h>
#define AF_LINK 18
#define CTL_NET 4
#define NET_RT_IFLIST 3
struct sockaddr_dl {
  unsigned char sdl_len, sdl_family;
  unsigned short sdl_index;
  unsigned char sdl_type, sdl_nlen, sdl_alen, sdl_slen;
  char sdl_data[12];
};
#define LLADDR(s) ((char *)((s)->sdl_data + (s)->sdl_nlen))
struct if_msghdr { unsigned short ifm_msglen; unsigned char ifm_version, ifm_type; int ifm_addrs, ifm_flags; unsigned short ifm_index; };
