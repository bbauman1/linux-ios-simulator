// Records are dictionaries from property to value, and lists of values are arrays of pairs.
#import <AddressBook/AddressBook.h>

const ABPropertyID kABPersonFirstNameProperty = 0, kABPersonLastNameProperty = 1, kABPersonMiddleNameProperty = 6, kABPersonPrefixProperty = 20, kABPersonSuffixProperty = 21, kABPersonNicknameProperty = 19,
    kABPersonOrganizationProperty = 10, kABPersonJobTitleProperty = 18, kABPersonDepartmentProperty = 11, kABPersonEmailProperty = 4, kABPersonBirthdayProperty = 17, kABPersonNoteProperty = 14,
    kABPersonAddressProperty = 5, kABPersonPhoneProperty = 3, kABPersonURLProperty = 22;
#define NAME(k, v) const CFStringRef k = (__bridge const CFStringRef)@v;
NAME(kABPersonAddressStreetKey, "Street") NAME(kABPersonAddressCityKey, "City") NAME(kABPersonAddressStateKey, "State") NAME(kABPersonAddressZIPKey, "ZIP")
NAME(kABPersonAddressCountryKey, "Country") NAME(kABPersonAddressCountryCodeKey, "CountryCode")
NAME(kABWorkLabel, "_$!<Work>!$_") NAME(kABHomeLabel, "_$!<Home>!$_") NAME(kABOtherLabel, "_$!<Other>!$_")
NAME(kABPersonPhoneMobileLabel, "_$!<Mobile>!$_") NAME(kABPersonPhoneMainLabel, "_$!<Main>!$_") NAME(kABPersonPhoneIPhoneLabel, "iPhone")

@interface SIMAddressRecord : NSObject { @public NSMutableDictionary<NSNumber *, id> *values; }
@end
@implementation SIMAddressRecord
@end
static NSMutableDictionary *Values(ABRecordRef r) { return ((__bridge SIMAddressRecord *)r)->values; }
static NSArray<NSArray *> *List(ABMultiValueRef v) { return (__bridge NSArray *)v; }

ABRecordRef ABPersonCreate(void) { SIMAddressRecord *r = [SIMAddressRecord new]; r->values = [NSMutableDictionary dictionary]; return (__bridge_retained CFTypeRef)r; }
CFTypeRef ABRecordCopyValue(ABRecordRef r, ABPropertyID p) { id v = r ? Values(r)[@(p)] : nil; return v ? (__bridge_retained CFTypeRef)v : NULL; }
bool ABRecordSetValue(ABRecordRef r, ABPropertyID p, CFTypeRef v, CFErrorRef *e) { if (e) *e = NULL; Values(r)[@(p)] = (__bridge id)v; return true; }
bool ABRecordRemoveValue(ABRecordRef r, ABPropertyID p, CFErrorRef *e) { return ABRecordSetValue(r, p, NULL, e); }
CFStringRef ABRecordCopyCompositeName(ABRecordRef r) {
  NSMutableArray *words = [NSMutableArray array];
  for (NSNumber *p in @[@(kABPersonPrefixProperty), @(kABPersonFirstNameProperty), @(kABPersonMiddleNameProperty), @(kABPersonLastNameProperty), @(kABPersonSuffixProperty)])
    if (Values(r)[p]) [words addObject:Values(r)[p]];
  NSString *name = words.count ? [words componentsJoinedByString:@" "] : Values(r)[@(kABPersonOrganizationProperty)];
  return name ? (__bridge_retained CFStringRef)name : NULL;
}
ABRecordID ABRecordGetRecordID(ABRecordRef r) { return kABRecordInvalidID; }

ABMutableMultiValueRef ABMultiValueCreateMutable(ABPropertyType t) { return (__bridge_retained CFTypeRef)[NSMutableArray array]; }
bool ABMultiValueAddValueAndLabel(ABMutableMultiValueRef values, CFTypeRef v, CFStringRef label, ABMultiValueIdentifier *identifier) {
  if (!v) return false;
  if (identifier) *identifier = (ABMultiValueIdentifier)List(values).count;
  [(NSMutableArray *)List(values) addObject:@[(__bridge id)v, label ? (__bridge id)label : [NSNull null]]];
  return true;
}
CFIndex ABMultiValueGetCount(ABMultiValueRef v) { return v ? (CFIndex)List(v).count : 0; }
CFTypeRef ABMultiValueCopyValueAtIndex(ABMultiValueRef v, CFIndex i) { return i >= 0 && i < ABMultiValueGetCount(v) ? (__bridge_retained CFTypeRef)List(v)[i][0] : NULL; }
CFStringRef ABMultiValueCopyLabelAtIndex(ABMultiValueRef v, CFIndex i) {
  id label = i >= 0 && i < ABMultiValueGetCount(v) ? List(v)[i][1] : nil;
  return [label isKindOfClass:[NSString class]] ? (__bridge_retained CFStringRef)label : NULL;
}
CFArrayRef ABMultiValueCopyArrayOfAllValues(ABMultiValueRef v) {
  if (!ABMultiValueGetCount(v)) return NULL;
  NSMutableArray *all = [NSMutableArray array];
  for (NSArray *pair in List(v)) [all addObject:pair[0]];
  return (__bridge_retained CFArrayRef)all;
}
ABAuthorizationStatus ABAddressBookGetAuthorizationStatus(void) { return kABAuthorizationStatusDenied; }
ABAddressBookRef ABAddressBookCreateWithOptions(CFDictionaryRef o, CFErrorRef *e) {
  if (e) *e = (__bridge_retained CFErrorRef)[NSError errorWithDomain:@"ABAddressBookErrorDomain" code:1 userInfo:nil];
  return NULL;
}
