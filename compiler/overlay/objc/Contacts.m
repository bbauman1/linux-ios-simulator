// The class of a contact's phone numbers and addresses. Its declaration is in Contacts.h.
#import <Foundation/Foundation.h>
#ifndef NS_SWIFT_NAME
#define NS_SWIFT_NAME(...)
#endif
#ifndef NS_SWIFT_UNAVAILABLE
#define NS_SWIFT_UNAVAILABLE(...)
#endif
#include "Contacts.h"
@implementation NSString (ContactsKeys)
@end
@implementation CNLabeledValue
@synthesize identifier = _identifier, label = _label, value = _value;
+ (instancetype)labeledValueWithLabel:(NSString *)label value:(id)value { return [[[self alloc] initWithLabel:label value:value] autorelease]; }
- (instancetype)initWithLabel:(NSString *)label value:(id)value { return [self initWithIdentifier:[[NSUUID UUID] UUIDString] label:label value:value]; }
- (instancetype)initWithIdentifier:(NSString *)identifier label:(NSString *)label value:(id)value {
  if ((self = [super init])) { _identifier = [identifier copy]; _label = [label copy]; _value = [value copy]; }
  return self;
}
- (void)dealloc { [_identifier release]; [_label release]; [_value release]; [super dealloc]; }
- (instancetype)labeledValueBySettingLabel:(NSString *)label { return [self labeledValueBySettingLabel:label value:_value]; }
- (instancetype)labeledValueBySettingValue:(id)value { return [self labeledValueBySettingLabel:_label value:value]; }
- (instancetype)labeledValueBySettingLabel:(NSString *)label value:(id)value { return [[[[self class] alloc] initWithIdentifier:_identifier label:label value:value] autorelease]; }
+ (NSString *)localizedStringForLabel:(NSString *)label {
  if (![label hasPrefix:@"_$!<"] || ![label hasSuffix:@">!$_"]) return label;
  NSString *name = [label substringWithRange:NSMakeRange(4, [label length] - 8)];
  NSString *special = [[NSDictionary dictionaryWithObjectsAndKeys:@"home fax", @"HomeFAX", @"work fax", @"WorkFAX", @"other fax", @"OtherFAX", @"homepage", @"HomePage", nil] objectForKey:name];
  return special ? special : [name lowercaseString];
}
- (id)copyWithZone:(NSZone *)zone { return [self retain]; }
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_identifier forKey:@"identifier"]; [coder encodeObject:_label forKey:@"label"]; [coder encodeObject:_value forKey:@"value"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { return [self initWithIdentifier:[coder decodeObjectForKey:@"identifier"] label:[coder decodeObjectForKey:@"label"] value:[coder decodeObjectForKey:@"value"]]; }
- (BOOL)isEqual:(id)object {
  if (object == self) return YES;
  if (![object isKindOfClass:[CNLabeledValue class]]) return NO;
  NSString *label = [(CNLabeledValue *)object label];
  return (label == _label || [label isEqual:_label]) && [(NSObject *)_value isEqual:[(CNLabeledValue *)object value]];
}
- (NSUInteger)hash { return [(NSObject *)_value hash]; }
- (NSString *)description { return [NSString stringWithFormat:@"<CNLabeledValue: %p: identifier=%@, label=%@, value=%@>", self, _identifier, _label, _value]; }
@end
