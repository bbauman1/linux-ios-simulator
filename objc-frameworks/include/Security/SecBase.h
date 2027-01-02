#pragma once
#include <CoreFoundation/CoreFoundation.h>
typedef struct SIM_CF(id) __SecKey *SecKeyRef;
typedef struct SIM_CF(id) __SecCertificate *SecCertificateRef;
typedef struct SIM_CF(id) __SecIdentity *SecIdentityRef;
typedef struct SIM_CF(id) __SecPolicy *SecPolicyRef;
typedef struct SIM_CF(id) __SecTrust *SecTrustRef;
enum {
  errSecSuccess = 0, errSecUnimplemented = -4, errSecIO = -36, errSecParam = -50, errSecUnknownFormat = -25257, errSecAllocate = -108, errSecNotAvailable = -25291,
  errSecDuplicateItem = -25299, errSecItemNotFound = -25300, errSecInteractionNotAllowed = -25308, errSecDecode = -26275, errSecAuthFailed = -25293, errSecUserCanceled = -128, errSecMissingEntitlement = -34018,
};
