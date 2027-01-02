// What a certificate is checked for. There are no trust objects here (see Security.h), so a policy is only a name.
#pragma once
#include <Security/SecBase.h>
CF_EXPORT const CFStringRef kSecPolicyAppleX509Basic, kSecPolicyAppleSSL;
CF_EXPORT SecPolicyRef SecPolicyCreateBasicX509(void) CF_RETURNS_RETAINED;
CF_EXPORT SecPolicyRef SecPolicyCreateSSL(Boolean server, CFStringRef hostname) CF_RETURNS_RETAINED;
