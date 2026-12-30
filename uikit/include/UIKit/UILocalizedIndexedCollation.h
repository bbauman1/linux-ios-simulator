#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
/// Sorts objects under the letters of a table's index: A to Z, then # for the rest. Other alphabets are not split up.
@interface UILocalizedIndexedCollation : NSObject
+ (instancetype)currentCollation;
@property(nonatomic, readonly) NSArray<NSString *> *sectionTitles, *sectionIndexTitles;
- (NSInteger)sectionForSectionIndexTitleAtIndex:(NSInteger)indexTitleIndex NS_SWIFT_NAME(section(forSectionIndexTitle:));
- (NSInteger)sectionForObject:(id)object collationStringSelector:(SEL)selector;
- (NSArray *)sortedArrayFromArray:(NSArray *)array collationStringSelector:(SEL)selector;
@end
NS_ASSUME_NONNULL_END
