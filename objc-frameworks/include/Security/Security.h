// Random bytes and the keychain work. SecKey answers errSecUnimplemented, so apps take their failure paths.
#pragma once
#include <Security/SecBase.h>
#include <Security/SecRandom.h>
#include <Security/SecureTransport.h>
#include <Security/SecPolicy.h>
CF_EXPORT const CFStringRef kSecClass, kSecClassKey, kSecClassGenericPassword, kSecClassInternetPassword, kSecClassCertificate, kSecClassIdentity;
CF_EXPORT const CFStringRef kSecUseDataProtectionKeychain, kSecAttrAccount, kSecAttrSynchronizable, kSecAttrService, kSecAttrServer, kSecAttrAccessGroup, kSecAttrLabel, kSecAttrApplicationTag, kSecAttrAccessible,
    kSecAttrKeyType, kSecAttrKeyTypeRSA, kSecAttrKeyClass, kSecAttrKeyClassPublic, kSecAttrKeyClassPrivate, kSecAttrKeySizeInBits, kSecAttrGeneric, kSecAttrDescription, kSecAttrComment, kSecAttrCreator, kSecAttrType, kSecAttrIsInvisible,
    kSecAttrCreationDate, kSecAttrModificationDate, kSecAttrProtocol, kSecAttrPort, kSecAttrPath, kSecAttrSecurityDomain, kSecAttrAuthenticationType;
CF_EXPORT const CFStringRef kSecAttrAccessibleWhenUnlocked, kSecAttrAccessibleAfterFirstUnlock, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
CF_EXPORT const CFStringRef kSecValueData, kSecValueRef, kSecReturnData, kSecReturnAttributes, kSecReturnRef, kSecReturnPersistentRef, kSecMatchLimit, kSecMatchLimitOne, kSecMatchLimitAll;
CF_EXPORT const CFStringRef kSecAttrAccessibleAlways, kSecAttrAccessibleAlwaysThisDeviceOnly, kSecAttrSynchronizableAny, kSecAttrApplicationLabel, kSecAttrIsNegative, kSecAttrIssuer,
    kSecAttrSerialNumber, kSecAttrSubject, kSecAttrPublicKeyHash, kSecAttrEffectiveKeySize, kSecAttrCanEncrypt, kSecAttrCanDecrypt,
    kSecAttrCanSign, kSecAttrCanVerify, kSecAttrProtocolHTTP, kSecAttrProtocolHTTPS, kSecAttrAuthenticationTypeDefault, kSecAttrAuthenticationTypeHTTPBasic,
    kSecAttrAuthenticationTypeHTMLForm, kSecValuePersistentRef, kSecMatchCaseInsensitive, kSecMatchItemList, kSecUseAuthenticationUI, kSecUseAuthenticationUIAllow,
    kSecUseAuthenticationUIFail, kSecUseAuthenticationUISkip, kSecUseNoAuthenticationUI;
#pragma clang arc_cf_code_audited begin  // so that ARC takes (CFDictionaryRef)dictionary
CF_EXPORT OSStatus SecItemAdd(CFDictionaryRef attributes, CFTypeRef CF_RETURNS_RETAINED *result);
CF_EXPORT OSStatus SecItemCopyMatching(CFDictionaryRef query, CFTypeRef CF_RETURNS_RETAINED *result);
CF_EXPORT OSStatus SecItemUpdate(CFDictionaryRef query, CFDictionaryRef changes);
CF_EXPORT OSStatus SecItemDelete(CFDictionaryRef query);
#pragma clang arc_cf_code_audited end
/// The system's library checks a server before an app is asked, and there is no trust object then. Without one the answer is no.
CF_EXPORT bool SecTrustEvaluateWithError(SecTrustRef trust, CFErrorRef CF_RETURNS_RETAINED *error);
typedef CF_ENUM(uint32_t, SecTrustResultType) {
  kSecTrustResultInvalid = 0, kSecTrustResultProceed = 1, kSecTrustResultDeny = 3, kSecTrustResultUnspecified = 4,
  kSecTrustResultRecoverableTrustFailure = 5, kSecTrustResultFatalTrustFailure = 6, kSecTrustResultOtherError = 7,
};
CF_EXPORT OSStatus SecTrustEvaluate(SecTrustRef trust, SecTrustResultType *result);
#ifndef __swift__  // Swift has these from its own module.
// Trust objects made by hand, as networking libraries do to pin certificates. Nothing is verified here: evaluating one always reports a failure, and keys are not read.
CF_EXPORT SecCertificateRef SecCertificateCreateWithData(CFAllocatorRef a, CFDataRef data) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef SecCertificateCopyData(SecCertificateRef certificate) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef SecCertificateCopySubjectSummary(SecCertificateRef certificate) CF_RETURNS_RETAINED;
CF_EXPORT CFDictionaryRef SecTrustCopyResult(SecTrustRef trust) CF_RETURNS_RETAINED;
CF_EXPORT OSStatus SecTrustCreateWithCertificates(CFTypeRef certificates, CFTypeRef policies, SecTrustRef CF_RETURNS_RETAINED *trust);
CF_EXPORT CFIndex SecTrustGetCertificateCount(SecTrustRef trust);
CF_EXPORT SecCertificateRef SecTrustGetCertificateAtIndex(SecTrustRef trust, CFIndex i);
CF_EXPORT CFArrayRef SecTrustCopyCertificateChain(SecTrustRef trust) CF_RETURNS_RETAINED;
CF_EXPORT SecKeyRef SecTrustCopyPublicKey(SecTrustRef trust) CF_RETURNS_RETAINED;
CF_EXPORT SecKeyRef SecTrustCopyKey(SecTrustRef trust) CF_RETURNS_RETAINED;
CF_EXPORT OSStatus SecTrustSetPolicies(SecTrustRef trust, CFTypeRef policies);
CF_EXPORT OSStatus SecTrustSetAnchorCertificates(SecTrustRef trust, CFArrayRef certificates);
CF_EXPORT OSStatus SecTrustSetAnchorCertificatesOnly(SecTrustRef trust, Boolean only);
#endif
/// A sentence for a code of this framework, for logs.
CF_EXPORT CFStringRef SecCopyErrorMessageString(OSStatus status, void *reserved) CF_RETURNS_RETAINED;
typedef CF_ENUM(uint32_t, SecPadding) { kSecPaddingNone = 0, kSecPaddingPKCS1 = 1, kSecPaddingOAEP = 2 };
CF_EXPORT size_t SecKeyGetBlockSize(SecKeyRef key);
CF_EXPORT OSStatus SecKeyEncrypt(SecKeyRef key, SecPadding padding, const uint8_t *in, size_t inLength, uint8_t *out, size_t *outLength);
CF_EXPORT OSStatus SecKeyDecrypt(SecKeyRef key, SecPadding padding, const uint8_t *in, size_t inLength, uint8_t *out, size_t *outLength);

// Keys that never leave the device need its secure chip, so none can be made: these return NULL and an error.
typedef struct SIM_CF(id) __SecAccessControl *SecAccessControlRef;
typedef CF_OPTIONS(CFOptionFlags, SecAccessControlCreateFlags) { kSecAccessControlUserPresence = 1u << 0, kSecAccessControlBiometryAny = 1u << 1, kSecAccessControlBiometryCurrentSet = 1u << 3, kSecAccessControlDevicePasscode = 1u << 4, kSecAccessControlPrivateKeyUsage = 1u << 30 };
typedef CFStringRef SecKeyAlgorithm;
CF_EXPORT const CFStringRef kSecAttrKeyTypeEC, kSecAttrKeyTypeECSECPrimeRandom, kSecAttrTokenID, kSecAttrTokenIDSecureEnclave, kSecPrivateKeyAttrs, kSecPublicKeyAttrs, kSecAttrIsPermanent, kSecAttrAccessControl, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, kSecUseOperationPrompt, kSecUseAuthenticationContext;
CF_EXPORT const SecKeyAlgorithm kSecKeyAlgorithmECIESEncryptionCofactorX963SHA256AESGCM;
CF_EXPORT SecAccessControlRef SecAccessControlCreateWithFlags(CFAllocatorRef a, CFTypeRef protection, SecAccessControlCreateFlags flags, CFErrorRef *error) CF_RETURNS_RETAINED;
CF_EXPORT SecKeyRef SecKeyCreateRandomKey(CFDictionaryRef parameters, CFErrorRef *error) CF_RETURNS_RETAINED;
CF_EXPORT SecKeyRef SecKeyCopyPublicKey(SecKeyRef key) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef SecKeyCopyExternalRepresentation(SecKeyRef key, CFErrorRef *error) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef SecKeyCreateEncryptedData(SecKeyRef key, SecKeyAlgorithm algorithm, CFDataRef data, CFErrorRef *error) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef SecKeyCreateDecryptedData(SecKeyRef key, SecKeyAlgorithm algorithm, CFDataRef data, CFErrorRef *error) CF_RETURNS_RETAINED;
CF_EXPORT Boolean SecKeyIsAlgorithmSupported(SecKeyRef key, CFIndex operation, SecKeyAlgorithm algorithm);
