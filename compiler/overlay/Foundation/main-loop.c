// A program whose main function is async ends up here once main has to wait. Dispatch alone would end the main thread and serve the
// main queue from others. On Apple's systems the run loop serves it, so that timers fire and a nested run loop works.
extern void *swift_task_asyncMainDrainQueue_hook;
extern void sim_run_main_loop(void); // MoreNames.swift
static __attribute__((swiftcall)) void drain(void *original, void *override) { sim_run_main_loop(); }
__attribute__((constructor)) static void install(void) { if (!swift_task_asyncMainDrainQueue_hook) swift_task_asyncMainDrainQueue_hook = (void *)drain; }

// fcntl takes a variable number of arguments, which Swift can't call.
#include <fcntl.h>
int sim_fcntl(int fd, int what, int value) { return fcntl(fd, what, value); }
