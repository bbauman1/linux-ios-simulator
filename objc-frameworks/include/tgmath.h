// The compiler's tgmath.h brings glibc's meaning of __nonnull back, see SIMFoundation.h.
#include_next <tgmath.h>
#undef __nonnull
#define __nonnull _Nonnull
