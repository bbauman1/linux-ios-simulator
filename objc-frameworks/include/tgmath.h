// The compiler's tgmath.h brings glibc's meaning of __nonnull back, see SIMFoundation.h. Where that header wasn't read, as in the module of
// glibc that Swift builds, glibc's meaning has to stay.
#include_next <tgmath.h>
#ifdef SIM_APPLE_NONNULL
#undef __nonnull
#define __nonnull _Nonnull
#endif
