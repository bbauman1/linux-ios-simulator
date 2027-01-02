#pragma once
// What C++ finds on Apple's systems without asking: their <stddef.h> puts this type outside of std as well. simbuild gives this header to every C++ file.
#ifdef __cplusplus
#include <cstddef>
using std::nullptr_t;
#endif
