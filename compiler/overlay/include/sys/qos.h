#pragma once
// Classes of work. The queues of libdispatch know them by the same numbers.
#include <pthread.h>
#include <unistd.h>
#include <sys/syscall.h>
// One type, so that Swift has `qos_class_t` with its rawValue.
typedef enum : unsigned int {
  QOS_CLASS_USER_INTERACTIVE = 0x21, QOS_CLASS_USER_INITIATED = 0x19, QOS_CLASS_DEFAULT = 0x15,
  QOS_CLASS_UTILITY = 0x11, QOS_CLASS_BACKGROUND = 0x09, QOS_CLASS_UNSPECIFIED = 0x00,
} qos_class_t;
#define QOS_MIN_RELATIVE_PRIORITY (-15)
static inline qos_class_t qos_class_main(void) { return QOS_CLASS_USER_INTERACTIVE; }
/// Linux threads have no class: the main thread's is known, and the others count as default.
static inline qos_class_t qos_class_self(void) { return syscall(SYS_gettid) == getpid() ? QOS_CLASS_USER_INTERACTIVE : QOS_CLASS_DEFAULT; }
static inline int pthread_set_qos_class_self_np(qos_class_t qos, int priority) { (void)qos; (void)priority; return 0; }
static inline int pthread_attr_set_qos_class_np(pthread_attr_t *attributes, qos_class_t qos, int priority) { (void)attributes; (void)qos; (void)priority; return 0; }
