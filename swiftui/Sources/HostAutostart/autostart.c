#include "autostart.h"

extern void swiftui_sim_host_install(void);
__attribute__((constructor)) static void install(void) { swiftui_sim_host_install(); }
