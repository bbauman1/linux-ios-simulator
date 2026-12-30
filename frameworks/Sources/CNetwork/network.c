#include <sys/epoll.h>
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

__attribute__((visibility("default"))) int sim_poll_create(void) { return epoll_create1(EPOLL_CLOEXEC); }
static void control(int poll, int operation, int fd, uint64_t id, uint32_t events) {
    struct epoll_event event = { .events = events | EPOLLONESHOT, .data.u64 = id };
    epoll_ctl(poll, operation, fd, &event);
}
__attribute__((visibility("default"))) void sim_poll_add(int poll, int fd, uint64_t id) { control(poll, EPOLL_CTL_ADD, fd, id, 0); }
__attribute__((visibility("default"))) void sim_poll_arm(int poll, int fd, uint64_t id, int read, int write) {
    control(poll, EPOLL_CTL_MOD, fd, id, (read ? EPOLLIN : 0) | (write ? EPOLLOUT : 0));
}
__attribute__((visibility("default"))) void sim_poll_remove(int poll, int fd) { epoll_ctl(poll, EPOLL_CTL_DEL, fd, 0); }
__attribute__((visibility("default"))) int sim_poll_wait(int poll, uint64_t *ids, int most) {
    struct epoll_event events[64];
    int n = epoll_wait(poll, events, most < 64 ? most : 64, -1);
    for (int i = 0; i < n; i++) ids[i] = events[i].data.u64;
    return n < 0 ? 0 : n;
}
