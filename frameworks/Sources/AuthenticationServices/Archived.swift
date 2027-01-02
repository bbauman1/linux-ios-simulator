// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension ASAuthorizationAccountCreationPlatformPublicKeyCredential: _SimArchived, _SimCopied {}
extension ASAuthorizationAppleIDCredential: _SimArchived, _SimCopied {}
extension ASAuthorizationPlatformPublicKeyCredentialAssertion: _SimArchived, _SimCopied {}
extension ASAuthorizationPlatformPublicKeyCredentialDescriptor: _SimArchived, _SimCopied {}
extension ASAuthorizationPlatformPublicKeyCredentialRegistration: _SimArchived, _SimCopied {}
extension ASAuthorizationPublicKeyCredentialParameters: _SimArchived, _SimCopied {}
extension ASAuthorizationRequest: _SimArchived, _SimCopied {}
extension ASAuthorizationSecurityKeyPublicKeyCredentialAssertion: _SimArchived, _SimCopied {}
extension ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor: _SimArchived, _SimCopied {}
extension ASAuthorizationSecurityKeyPublicKeyCredentialRegistration: _SimArchived, _SimCopied {}
extension ASAuthorizationSingleSignOnCredential: _SimArchived, _SimCopied {}
extension ASCredentialServiceIdentifier: _SimArchived, _SimCopied {}
extension ASGeneratePasswordsRequest: _SimArchived, _SimCopied {}
extension ASGeneratedPassword: _SimArchived, _SimCopied {}
extension ASOneTimeCodeCredential: _SimArchived, _SimCopied {}
extension ASOneTimeCodeCredentialIdentity: _SimArchived, _SimCopied {}
extension ASOneTimeCodeCredentialRequest: _SimArchived, _SimCopied {}
extension ASPasskeyAssertionCredential: _SimArchived, _SimCopied {}
extension ASPasskeyCredentialIdentity: _SimArchived, _SimCopied {}
extension ASPasskeyCredentialRequest: _SimArchived, _SimCopied {}
extension ASPasskeyCredentialRequestParameters: _SimArchived, _SimCopied {}
extension ASPasskeyRegistrationCredential: _SimArchived, _SimCopied {}
extension ASPasswordCredential: _SimArchived, _SimCopied {}
extension ASPasswordCredentialIdentity: _SimArchived, _SimCopied {}
extension ASPasswordCredentialRequest: _SimArchived, _SimCopied {}
extension ASSavePasswordRequest: _SimArchived, _SimCopied {}
#endif
