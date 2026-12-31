// SceneKit's shaders inside its library: as text, for materials with shader modifiers, and built.
#include "bridge.h"
__asm__(".section .rodata\n.balign 16\n"
        "scn_text_start: .incbin \"" SCN_SOURCE "\"\nscn_text_end:\n.balign 16\n"
        "scn_library_start: .incbin \"" SCN_LIBRARY "\"\nscn_library_end:\n.text\n");
extern const uint8_t scn_text_start[], scn_text_end[], scn_library_start[], scn_library_end[];
const uint8_t *scn_shaders_source(void) { return scn_text_start; }
int64_t scn_shaders_source_size(void) { return scn_text_end - scn_text_start; }
const uint8_t *scn_shaders_library(void) { return scn_library_start; }
int64_t scn_shaders_library_size(void) { return scn_library_end - scn_library_start; }
bool scn_shaders_fit(void) {
#if defined(__x86_64__)
  return __builtin_cpu_supports("avx2") && __builtin_cpu_supports("fma") && __builtin_cpu_supports("bmi2");
#else
  return true;
#endif
}
