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
