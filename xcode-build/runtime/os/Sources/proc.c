#include "os/proc.h"
#include <stdio.h>

size_t os_proc_available_memory(void) {
    FILE *file = fopen("/proc/meminfo", "r");
    if (!file) return 0;
    char line[128];
    size_t kilobytes = 0;
    while (fgets(line, sizeof line, file) && sscanf(line, "MemAvailable: %zu", &kilobytes) != 1) {}
    fclose(file);
    return kilobytes * 1024;
}
