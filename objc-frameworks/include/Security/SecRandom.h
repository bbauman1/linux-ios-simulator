#pragma once
#include <Security/SecBase.h>
#include <stddef.h>
typedef const struct __SecRandom *SecRandomRef;
CF_EXPORT const SecRandomRef kSecRandomDefault;
CF_EXPORT int SecRandomCopyBytes(SecRandomRef rnd, size_t count, void *bytes);
