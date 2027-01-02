// Core Data for Objective-C. The classes are Swift ones, and CoreData-Swift.h is what the compiler wrote about them.
#import <Foundation/Foundation.h>

#import <CoreData/CoreDataRequests.h>
@class NSOrderedCollectionDifference;  // of Swift's Foundation
#import <CoreData/CoreData-Swift.h>

#ifndef __swift__  // Swift has these from its own module.
#define NSErrorMergePolicy (NSMergePolicy.errorMergePolicy)
#define NSRollbackMergePolicy (NSMergePolicy.rollbackMergePolicy)
#define NSOverwriteMergePolicy (NSMergePolicy.overwriteMergePolicy)
#define NSMergeByPropertyObjectTrumpMergePolicy (NSMergePolicy.mergeByPropertyObjectTrumpMergePolicy)
#define NSMergeByPropertyStoreTrumpMergePolicy (NSMergePolicy.mergeByPropertyStoreTrumpMergePolicy)
// STRINGS
#endif
