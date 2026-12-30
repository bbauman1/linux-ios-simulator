#pragma once
#import <UIKit/UIKit.h>
// What tables and collections tell the gesture that selects many rows.
@protocol SIMSelectsMany
@property(nonatomic, readonly) BOOL simPicksMany;  // being edited, with several rows allowed
- (BOOL)simOverCircle:(CGPoint)p;
- (NSIndexPath *)simPathAt:(CGPoint)p;
- (NSInteger)simCountIn:(NSInteger)section;
- (BOOL)simPicked:(NSIndexPath *)p;
- (void)simToggle:(NSIndexPath *)p;
- (BOOL)simAskBegin:(NSIndexPath *)p;
- (void)simBegan:(NSIndexPath *)p;
- (void)simEnded;
@end
@interface SIMSelectionPan : UIPanGestureRecognizer
- (instancetype)initWithList:(UIScrollView<SIMSelectsMany> *)list;
/// Whether this touch selects rows rather than scrolls. Asks the app once for each touch.
- (BOOL)decide;
@end
