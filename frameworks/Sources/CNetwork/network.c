#include "CNetwork.h"
#include <linux/rtnetlink.h>
#include <sys/socket.h>
#include <unistd.h>

int sim_network_changes(void) {
  int fd = socket(AF_NETLINK, SOCK_RAW | SOCK_CLOEXEC | SOCK_NONBLOCK, NETLINK_ROUTE);
  struct sockaddr_nl address = {.nl_family = AF_NETLINK, .nl_groups = RTMGRP_LINK | RTMGRP_IPV4_IFADDR | RTMGRP_IPV6_IFADDR};
  if (fd >= 0 && bind(fd, (struct sockaddr *)&address, sizeof address)) { close(fd); return -1; }
  return fd;
}
