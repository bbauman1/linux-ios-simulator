#pragma once
// The old framework for contacts, from before Contacts. People can be made, filled and read. The address book itself can't be opened.
#import <CoreFoundation/CoreFoundation.h>
#import <Foundation/Foundation.h>

CF_ASSUME_NONNULL_BEGIN
#ifdef __cplusplus
extern "C" {
#endif
typedef CFTypeRef ABRecordRef, ABAddressBookRef, ABMultiValueRef, ABMutableMultiValueRef;
typedef int32_t ABPropertyID, ABRecordID, ABMultiValueIdentifier;
typedef CF_ENUM(CFIndex, ABAuthorizationStatus) { kABAuthorizationStatusNotDetermined, kABAuthorizationStatusRestricted, kABAuthorizationStatusDenied, kABAuthorizationStatusAuthorized };
typedef uint32_t ABPropertyType;
enum { kABInvalidPropertyType = 0, kABStringPropertyType = 1, kABDictionaryPropertyType = 5, kABMultiValueMask = 1 << 8, kABMultiStringPropertyType = kABMultiValueMask | 1, kABMultiDictionaryPropertyType = kABMultiValueMask | 5 };
enum { kABRecordInvalidID = -1, kABPropertyInvalidID = -1, kABMultiValueInvalidIdentifier = -1 };
extern const ABPropertyID kABPersonFirstNameProperty, kABPersonLastNameProperty, kABPersonMiddleNameProperty, kABPersonPrefixProperty, kABPersonSuffixProperty, kABPersonNicknameProperty,
    kABPersonOrganizationProperty, kABPersonJobTitleProperty, kABPersonDepartmentProperty, kABPersonEmailProperty, kABPersonBirthdayProperty, kABPersonNoteProperty, kABPersonAddressProperty,
    kABPersonPhoneProperty, kABPersonURLProperty;
extern const CFStringRef kABPersonAddressStreetKey, kABPersonAddressCityKey, kABPersonAddressStateKey, kABPersonAddressZIPKey, kABPersonAddressCountryKey, kABPersonAddressCountryCodeKey;
extern const CFStringRef kABWorkLabel, kABHomeLabel, kABOtherLabel, kABPersonPhoneMobileLabel, kABPersonPhoneMainLabel, kABPersonPhoneIPhoneLabel;

ABRecordRef ABPersonCreate(void) CF_RETURNS_RETAINED;
CFTypeRef _Nullable ABRecordCopyValue(ABRecordRef record, ABPropertyID property) CF_RETURNS_RETAINED;
bool ABRecordSetValue(ABRecordRef record, ABPropertyID property, CFTypeRef _Nullable value, CFErrorRef _Nullable *_Nullable error);
bool ABRecordRemoveValue(ABRecordRef record, ABPropertyID property, CFErrorRef _Nullable *_Nullable error);
CFStringRef _Nullable ABRecordCopyCompositeName(ABRecordRef record) CF_RETURNS_RETAINED;
ABRecordID ABRecordGetRecordID(ABRecordRef record);

ABMutableMultiValueRef ABMultiValueCreateMutable(ABPropertyType type) CF_RETURNS_RETAINED;
bool ABMultiValueAddValueAndLabel(ABMutableMultiValueRef values, CFTypeRef value, CFStringRef _Nullable label, ABMultiValueIdentifier *_Nullable identifier);
/// 0 for NULL, as a person without any phone number gives
CFIndex ABMultiValueGetCount(ABMultiValueRef _Nullable values);
CFTypeRef _Nullable ABMultiValueCopyValueAtIndex(ABMultiValueRef _Nullable values, CFIndex index) CF_RETURNS_RETAINED;
CFStringRef _Nullable ABMultiValueCopyLabelAtIndex(ABMultiValueRef _Nullable values, CFIndex index) CF_RETURNS_RETAINED;
CFArrayRef _Nullable ABMultiValueCopyArrayOfAllValues(ABMultiValueRef _Nullable values) CF_RETURNS_RETAINED;

/// Always denied. Apps of today use Contacts, which works.
ABAuthorizationStatus ABAddressBookGetAuthorizationStatus(void);
ABAddressBookRef _Nullable ABAddressBookCreateWithOptions(CFDictionaryRef _Nullable options, CFErrorRef _Nullable *_Nullable error) CF_RETURNS_RETAINED;
#ifdef __cplusplus
}
#endif
CF_ASSUME_NONNULL_END
