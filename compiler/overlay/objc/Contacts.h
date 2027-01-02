#import <Foundation/Foundation.h>
/// Names a property to fetch. Property names are strings.
@protocol CNKeyDescriptor <NSObject, NSSecureCoding, NSCopying>
@end
@interface NSString (ContactsKeys) <CNKeyDescriptor>
@end
/// A phone number, an address and so on, with what it is for. Swift has no classes whose kind of value Objective-C knows too, so this one isn't written in it.
__attribute__((swift_attr("@Sendable")))
@interface CNLabeledValue<ValueType: id<NSCopying, NSSecureCoding>> : NSObject <NSCopying, NSSecureCoding>
@property (readonly, copy, nonatomic, nonnull) NSString *identifier;
@property (readonly, copy, nonatomic, nullable) NSString *label;
@property (readonly, copy, nonatomic, nonnull) ValueType value;
+ (nonnull instancetype)labeledValueWithLabel:(nullable NSString *)label value:(nonnull ValueType)value NS_SWIFT_UNAVAILABLE("");
- (nonnull instancetype)initWithLabel:(nullable NSString *)label value:(nonnull ValueType)value;
- (nonnull instancetype)initWithIdentifier:(nonnull NSString *)identifier label:(nullable NSString *)label value:(nonnull ValueType)value;
- (nonnull instancetype)labeledValueBySettingLabel:(nullable NSString *)label NS_SWIFT_NAME(settingLabel(_:));
- (nonnull instancetype)labeledValueBySettingValue:(nonnull ValueType)value NS_SWIFT_NAME(settingValue(_:));
- (nonnull instancetype)labeledValueBySettingLabel:(nullable NSString *)label value:(nonnull ValueType)value NS_SWIFT_NAME(settingLabel(_:value:));
+ (nonnull NSString *)localizedStringForLabel:(nonnull NSString *)label NS_SWIFT_NAME(localizedString(forLabel:));
@end
