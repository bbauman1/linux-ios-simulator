// Certificates can be read from a file or a server, but there is no trust object yet, so nothing is ever trusted here. URL loading checks servers by itself.
#pragma once
#include <Security/SecBase.h>
typedef CF_ENUM(uint32_t, SecTrustResultType) {
  kSecTrustResultInvalid = 0, kSecTrustResultProceed = 1, kSecTrustResultDeny = 3, kSecTrustResultUnspecified = 4, kSecTrustResultRecoverableTrustFailure = 5,
  kSecTrustResultFatalTrustFailure = 6, kSecTrustResultOtherError = 7,
};
CF_EXPORT OSStatus SecTrustEvaluate(SecTrustRef trust, SecTrustResultType *result);
CF_EXPORT OSStatus SecTrustSetAnchorCertificates(SecTrustRef trust, CFArrayRef certificates);
CF_EXPORT OSStatus SecTrustSetAnchorCertificatesOnly(SecTrustRef trust, Boolean only);
CF_EXPORT CFIndex SecTrustGetCertificateCount(SecTrustRef trust);
CF_EXPORT SecCertificateRef SecTrustGetCertificateAtIndex(SecTrustRef trust, CFIndex i);
CF_EXPORT SecCertificateRef SecCertificateCreateWithData(CFAllocatorRef a, CFDataRef data) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef SecCertificateCopyData(SecCertificateRef certificate) CF_RETURNS_RETAINED;
/// A sentence for a code of this framework, for logs.
CF_EXPORT CFStringRef SecCopyErrorMessageString(OSStatus status, void *reserved) CF_RETURNS_RETAINED;
