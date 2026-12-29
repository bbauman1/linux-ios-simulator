// frameworks/Sources/CommonCrypto calls ciphers through swift-crypto's copy of BoringSSL. Here the system's OpenSSL has the same functions.
#pragma once
#include <openssl/evp.h>
