// Random bytes work. The keychain and SecKey answer errSecUnimplemented, so apps take their failure paths.
#pragma once
#include <Security/SecBase.h>
#include <Security/SecRandom.h>
#include <Security/SecureTransport.h>
CF_EXPORT const CFStringRef kSecClass, kSecClassKey, kSecClassGenericPassword, kSecClassInternetPassword, kSecClassCertificate, kSecClassIdentity;
CF_EXPORT const CFStringRef kSecAttrAccount, kSecAttrService, kSecAttrServer, kSecAttrAccessGroup, kSecAttrLabel, kSecAttrApplicationTag, kSecAttrAccessible,
    kSecAttrKeyType, kSecAttrKeyTypeRSA, kSecAttrKeyClass, kSecAttrKeyClassPublic, kSecAttrKeyClassPrivate, kSecAttrKeySizeInBits;
CF_EXPORT const CFStringRef kSecAttrAccessibleWhenUnlocked, kSecAttrAccessibleAfterFirstUnlock, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
CF_EXPORT const CFStringRef kSecValueData, kSecValueRef, kSecReturnData, kSecReturnAttributes, kSecReturnRef, kSecReturnPersistentRef, kSecMatchLimit, kSecMatchLimitOne, kSecMatchLimitAll;
CF_EXPORT OSStatus SecItemAdd(CFDictionaryRef attributes, CFTypeRef *result);
CF_EXPORT OSStatus SecItemCopyMatching(CFDictionaryRef query, CFTypeRef *result);
CF_EXPORT OSStatus SecItemUpdate(CFDictionaryRef query, CFDictionaryRef changes);
CF_EXPORT OSStatus SecItemDelete(CFDictionaryRef query);
typedef CF_ENUM(uint32_t, SecPadding) { kSecPaddingNone = 0, kSecPaddingPKCS1 = 1, kSecPaddingOAEP = 2 };
CF_EXPORT size_t SecKeyGetBlockSize(SecKeyRef key);
CF_EXPORT OSStatus SecKeyEncrypt(SecKeyRef key, SecPadding padding, const uint8_t *in, size_t inLength, uint8_t *out, size_t *outLength);
CF_EXPORT OSStatus SecKeyDecrypt(SecKeyRef key, SecPadding padding, const uint8_t *in, size_t inLength, uint8_t *out, size_t *outLength);
