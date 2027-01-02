// Private. What UIKit's own classes know about each other.
#pragma once
#import <UIKit/UIKit.h>
#import "CALayerPrivate.h"
#pragma clang diagnostic ignored "-Wnullability-completeness"
#pragma clang diagnostic ignored "-Wobjc-property-implicit-mismatch"

// Nothing has focus, so a view or view controller only says what it would like.
#define SIM_FOCUS(empty) \
  - (NSArray *)preferredFocusEnvironments { return empty; } \
  - (UIView *)preferredFocusedView { id first = self.preferredFocusEnvironments.firstObject; return [first isKindOfClass:[UIView class]] ? first : nil; } \
  - (void)setNeedsFocusUpdate {} \
  - (void)updateFocusIfNeeded {} \
  - (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)c { return YES; } \
  - (void)didUpdateFocusInContext:(UIFocusUpdateContext *)c withAnimationCoordinator:(UIFocusAnimationCoordinator *)a {}

/// Something that needs a call every frame while it is registered.
@protocol SIMFrameClient <NSObject>
/// Return NO to be unregistered.
- (BOOL)simFrameAtTime:(NSTimeInterval)now;
@optional
/// Runs for as long as the app wants, so nothing waits for it to end.
- (BOOL)simNeverSettles;
@end
extern void SIMAddFrameClient(id<SIMFrameClient> client);
/// Runs after the current frame's layout, on the main thread.
extern void SIMAfterLayout(dispatch_block_t block);
extern void SIMRunFrameClients(NSTimeInterval now);
extern void SIMRunAfterLayout(void);
/// Nothing is scrolling, no gesture is undecided and no callback is waiting.
extern BOOL SIMFrameWorkIsIdle(void);

/// Calls a target-action method taking 0, 1 or 2 arguments.
@interface UIMenuSystem (SIM)
/// Everything in the app's main menu that isn't a menu itself.
@property(nonatomic, readonly) NSArray<UIMenuElement *> *simElements;
@end
/// Sends a command up the responder chain, by default from the view controller in front.
extern BOOL SIMSendCommand(UICommand *command, UIResponder *from);
// A copy as the responder that would run it wants it shown, disabled when there is none.
extern UICommand *SIMValidated(UICommand *command);
/// Runs the key command for a key that no text input took. Keys are named as in simlink.h, or are one character.
extern UIResponder *SIMKeyResponder(void);  // who gets keys first
extern BOOL SIMPressKey(NSString *key, UIKeyModifierFlags flags);
extern BOOL SIMPressSwiftUIKey(NSString *key, UIKeyModifierFlags flags);
@interface UIView (SIMSwiftUIKeys)
- (BOOL)simPressKeyNamed:(NSString *)name;  // only views that show SwiftUI have it
@end
/// Sends a press up the responder chain. NO when the first responder kept the key for itself.
extern BOOL SIMSendPress(NSString *key, UIKeyModifierFlags flags);
typedef NS_ENUM(NSInteger, SIMUndoStep) { SIMUndoRegister, SIMUndoForget, SIMUndoBack, SIMUndoAgain };
extern BOOL SIMUndo(UIResponder *r, SIMUndoStep step, NSString *name, dispatch_block_t run);
/// Hands what is on the pasteboard to a responder with a `pasteConfiguration`, or only asks whether it takes that.
extern BOOL SIMPasteItems(UIResponder *r, BOOL paste);
@protocol SIMUndoableText
- (NSAttributedString *)simUndoText;
- (NSRange)simUndoSelection;
- (void)simSetUndoText:(NSAttributedString *)text selection:(NSRange)selection;
@end
/// Makes what is typed into a text undoable.
extern void SIMEndTypingSteps(void);
@interface SIMTextUndo : NSObject
@property(nonatomic, weak) UIResponder<SIMUndoableText> *text;
@property(nonatomic) BOOL used;
- (instancetype)initWithText:(UIResponder<SIMUndoableText> *)text;
- (void)willReplace:(NSRange)range with:(NSString *)string;
- (void)keep:(NSString *)name;  // makes a step out of the text as it is now
- (void)forget;  // the app set another text
@end
extern void SIMPerform(id target, SEL action, id sender, UIEvent *event);
extern CGFloat SIMCeilToPixel(CGFloat v);

/// +1. nil or infinite limits are written as 0.
/// The container that text is laid out for, and where in the storage that text begins, for the pictures in it.
extern __thread __unsafe_unretained NSTextContainer *SIMLaidOutContainer;
extern __thread NSUInteger SIMLaidOutFrom;
// How wide a text is with the spaces at the ends of its paragraphs, which sr_text_layout_size leaves out. Measured on
// iOS 27.2: they count in full. In a paragraph that wraps, only text views and layout managers count the ones at its end
// (`always`), while the space at which a line wraps counts everywhere; on iOS 18 it did only in attributed text.
// `limit` is the widest it may get, or 0.
extern double SIMTextWidth(const SrTextLayout *l, NSString *s, double limit, BOOL always);
extern SrTextLayout *SIMCreateTextLayout(NSAttributedString *text, CGSize limit, NSInteger lines,
                                         NSTextAlignment align, NSLineBreakMode lineBreak);

/// The appearance set for the whole device.
extern UIUserInterfaceStyle SIMSystemStyle(void);
/// The iOS version being imitated: what SIM_IOS says, or else 18 on the iPhone 16 and 27 on others.
extern int SIMSystemVersion(void);
/// Rows that come, go or move: ease in and out on iOS 18, a spring on 27, both measured.
extern void SIMAnimateRows(void (^changes)(void), void (^_Nullable done)(BOOL finished));
/// Does the work of an object's method, and calls `changed` on the main thread when an @Observable model that it read is about to
/// change, once for each time that it ran. SIMTrackModel skips methods that are UIKit's own. See SIMModels.m.
extern void SIMTrackModel(NSObject *owner, SEL method, void (^work)(void), void (^changed)(void));
extern void SIMTrackModelAlways(NSObject *owner, SEL method, void (^work)(void), void (^changed)(void));
/// Runs `updateProperties` where it was asked for, without a layout.
extern void SIMUpdateStaleProperties(void);
/// Whether a popover knows what it belongs to.
extern BOOL SIMHasSource(UIPopoverPresentationController *p);
/// index.json of the bundle's asset catalog plus "root", its folder. Empty when there is none.
extern NSDictionary *SIMAssets(NSBundle *bundle);
/// The accent color of the app's asset catalog, or else blue.
extern UIColor *SIMAccentColor(void);
extern NSDictionary *SIMPickAsset(NSArray<NSDictionary *> *variants, UITraitCollection *traits, CGFloat scale);

extern void SIMSetMaterial(CALayer *layer, SrMaterialKind kind, UITraitCollection *traits, BOOL on);
/// Turns the view's own rounded rectangle into Liquid Glass. Call again when its traits change.
extern UIColor *SIMCaretColor(UIView *view);
extern void SIMSetGlass(UIView *view, SrGlass kind, UIColor *tint);
/// Lets the light of the glass below through: for coloured labels, or (fill) the capsule that marks a selection.
/// Call again when the traits change.
extern void SIMBlendOnGlass(UIView *view, BOOL on, BOOL fill);
/// How a colour mixes with the glass that the view lies on. SR_BLEND_NORMAL if it isn't one of the system's, or there is no glass.
extern SrBlendMode SIMGlassBlend(UIView *view, UIColor *color);
extern BOOL SIMIsOnBarGlass(UIView *v);  // whether it holds an app's own view of a bar, on glass
/// A CAFilter, which has its type as its name.
extern id SIMFilter(NSString *type);
/// Grows and lights up a view with interactive glass while a finger is on it.
extern void SIMReactToTouch(UIView *view, BOOL down, CGFloat radius, CGFloat tint);
// The gray of a disabled button whose glass has this tint (UIButton.m).
extern UIColor *SIMOffOnGlass(UIColor *tint, UITraitCollection *t);
extern UIColor *SIMLabelOnTintInBar(UIColor *tint, UITraitCollection *t);
/// A piece of glass for UIKit's own bars and buttons: a capsule, except for the frosted kind.
// The tabs of a wide window: names in a row at the top, or a list in a sidebar.
@class UITabBarItem, UITab, UITabBarController;
extern CGFloat SIMTopRow(void);
#define SIMTopTabsRow SIMTopRow()
NSString *SIMSpokenSymbol(UIImage *image);  // for buttons without a name
@interface SIMTopTabs : UIView
- (void)showItems:(NSArray<UITabBarItem *> *)items icons:(NSArray<UITabBarItem *> *)icons;  // those without their names
@property(nonatomic) UITabBarItem *selectedItem;
@property(nonatomic, copy) void (^tapped)(UITabBarItem *item);
@property(nonatomic, copy) dispatch_block_t toggle;  // opens the sidebar; nil without one
@property(nonatomic, copy) dispatch_block_t moved;   // the capsule with the tabs starts at another place
@property(nonatomic, readonly) CGFloat simStart;
@end
@interface SIMTabSidebar : UIView
@property(class, nonatomic, readonly) CGFloat width;
@property(nonatomic) BOOL covers;  // lies over the page
- (void)showTabs:(NSArray<UITab *> *)tabs selected:(UITab *)selected;
- (void)simForget;  // makes the rows again next time, also where the tabs are the same
@property(nonatomic, weak) UITabBarController *owner;
- (void)simEnds;  // the views above, below and at the bottom changed
- (void)simScrollTo:(CGFloat)y animated:(BOOL)animated;
- (void)simScrollToTab:(UITab *)tab animated:(BOOL)animated;
@property(nonatomic, copy) void (^tapped)(UITab *tab);
@property(nonatomic, copy) dispatch_block_t toggle;
@end
// The columns of a split view in a wide window.
@class UISplitViewController;
@interface SIMSplitColumns : UIView
- (instancetype)initWithOwner:(UISplitViewController *)owner;
- (void)put:(UIViewController *)vc in:(int)column;
- (UIViewController *)simIn:(int)column;
- (void)show:(int)column;
- (void)hide:(int)column;
- (void)next;
- (BOOL)shows:(int)column;
- (CGFloat)widthOf:(int)column;  // 3 is the one on the right
@property(nonatomic) BOOL inspects;
- (void)setInspects:(BOOL)on animated:(BOOL)animated;
@property(nonatomic) NSInteger chosen;  // a UISplitViewControllerDisplayMode, or 0 for the split view's own wish
@property(nonatomic, readonly) NSInteger mode, behavior;
- (void)setChosen:(NSInteger)mode animated:(BOOL)animated;
- (void)setChosen:(NSInteger)mode from:(UISplitViewControllerDisplayMode)before animated:(BOOL)animated;
@end
/// Whether the view is in a column that lies over the last one. Lists are clear there, on the column's material.
/// Of readableContentGuide at the usual text size.
extern CGFloat SIMReadableWidth(void);
extern UIColor *SIMSidebarColor(void);  // of iOS 27, beside a page
extern void SIMSetSidebar(UIView *view, BOOL over);  // the same as a background, or see-through over a page
UIColor *SIMSidebarHeaderColor(void);
extern BOOL SIMInFloatingColumn(UIView *view);
@interface SIMPanelShadow : UIView
@property(nonatomic) CGFloat strength;  // 1 for a menu
- (void)around:(UIBezierPath *)shape in:(CGRect)frame;
- (void)green;  // of a card on iOS 27
- (void)small;  // of a chosen row
@end
@interface UINavigationBar (SIMToggle)
@property(nonatomic, copy) NSString *simToggleTitle;   // the button looks like one that goes back to this page
@property(nonatomic) CGFloat simMargin;                // of titles and buttons; 0 for the usual one
@property(nonatomic, copy) NSString *simToggleLabel;   // for VoiceOver
@property(nonatomic) int simPanel;                     // the bar of a sidebar on iOS 27, beside the page (1) or over it (2)
@property(nonatomic, copy) void (^simToggle)(void);  // shows and hides the columns of a split view
@property(nonatomic) BOOL simTallRow;                  // as high as the row of the tabs, which are in a sidebar now
@property(nonatomic) BOOL simUnderTabs;                // tabs are in the middle of its row, instead of the title
@property(nonatomic, readonly) BOOL simTabsAway;       // a search field takes their place now
@end
@interface SIMGlassView : UIView
- (instancetype)initWithKind:(SrGlass)kind;
@property(nonatomic, readonly) SrGlass kind;
@property(nonatomic, strong) UIColor *glassTint;
/// Below zero, the default, for a capsule.
@property(nonatomic) CGFloat radius;
/// Of the two bottom corners; below zero, the default, for the same as the others.
@property(nonatomic) CGFloat bottomRadius;
/// An arrow outside the bounds, with its tip at `along` on that side.
- (void)pointTo:(UIPopoverArrowDirection)side along:(CGFloat)along height:(CGFloat)height;
@end

@interface UIImage ()
- (UIImage *)simImageForTraits:(UITraitCollection *)traits;
/// The filled version of a symbol that has one, or the image itself.
@property(nonatomic, readonly) UIImage *simFilled;
@property(nonatomic, readonly) UIColor *simTint;
@property(nonatomic, readonly) SrImage *simUpright;  // what gets drawn
@property(nonatomic, readonly) BOOL simResizable;
@end

@interface NSTextAttachment ()
/// The image, coloured as the text around it if it is a template, and its box above the baseline.
/// `width` is that of the line: pictures may size themselves by it.
- (UIImage *)simImageWithFont:(UIFont *)font color:(UIColor *)color width:(CGFloat)width in:(nullable NSTextContainer *)container at:(NSUInteger)index box:(CGRect *)box;
@end
extern BOOL SIMAnyOverrides;  // some view or controller has had trait overrides
UITraitOverrides *SIMOverridesOf(id owner, BOOL make);
NSString *SIMTraitKey(Class trait);
NSInteger SIMSystemSizeIndex(void), SIMSizeIndex(UIContentSizeCategory category);
UIContentSizeCategory SIMSizeCategoryAt(NSInteger index);
/// Whether the person chose one of the five accessibility text sizes, where lists stack what is side by side.
BOOL SIMAccessibilitySizes(void);
UIFont *SIMPreferredFont(UIFontTextStyle style, UITraitCollection *traits), *SIMFontIn(UIFont *font, UITraitCollection *traits);
@interface UIView (SIMTextSize)
/// The text size setting changed while the app runs.
- (void)simTextSizeChanged;
@end
@interface UIFont ()
@property(nonatomic, readonly) SrFont *srFont;
+ (UIFont *)simFontWithRenderer:(const SrFont *)font;
/// Text styles put more space between lines than the font itself does.
@property(nonatomic) CGFloat simLineGap;
/// Set on fonts that follow the text size setting; nil from it means no change.
@property(nonatomic, copy) UIFont * (^simForSize)(NSInteger size);
- (UIFont *)simFontIn:(UITraitCollection *)traits;
@end

@interface UITouch ()
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic) UITouchPhase phase;
@property(nonatomic) NSUInteger tapCount;
@property(nonatomic, strong) UIWindow *window;
@property(nonatomic, strong) UIView *view;
@property(nonatomic, copy) NSArray<UIGestureRecognizer *> *gestureRecognizers;
@property(nonatomic) CGPoint simLocation, simPrevious;  // window coordinates
@property(nonatomic) BOOL simViewCancelled;
@end
@interface UIEvent ()
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic, copy) NSSet<UITouch *> *allTouches;
@end

@interface UIGestureRecognizer ()
@property(nullable, nonatomic, weak) UIView *view;
@property(nonatomic, readonly) NSMutableArray<UITouch *> *simTouches;
@property(nonatomic, readonly) NSTimeInterval simNow;
@property(nonatomic) BOOL simInSequence;
@property(nonatomic) CGPoint simLast;
@property(nonatomic, readonly) BOOL simFinished;
- (CGPoint)simConvert:(CGPoint)p to:(UIView *)v;  // from window coordinates
- (void)simDeliver:(UITouch *)touch event:(UIEvent *)event;
- (void)simTouchGone:(UITouch *)touch;
/// Called every frame while the recognizer is part of a touch sequence.
- (void)simTick:(NSTimeInterval)now;
@end

@class SIMReadInsets;
/// Auto Layout state, made only for views that take part.
@interface SIMLayoutState : NSObject {
 @public
  NSMutableArray<NSLayoutConstraint *> *_constraints;
  NSMutableArray<UILayoutGuide *> *_guides;
  UILayoutPriority _hugging[2], _compression[2];
  BOOL _translates, _used, _needsUpdate, _hasSolved;
  BOOL _wasAsked;  // for its constraints, at least once
  BOOL _dirty;    // on a root: solve again
  BOOL _alone;    // on a root: has been solved as one
  CGPoint _between;  // and how far it lay from a whole pixel then
  BOOL _crossed;  // a constraint from further up reaches into this view, so it can't be solved alone
  NSArray<SIMReadInsets *> *_read;  // on a root: the insets that its solution depends on
  NSUInteger _changes;  // on the window or what is topmost: how often anything in it became dirty
  CGRect _solved;
}
@end

@interface UITraitCollection ()
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)style elevated:(BOOL)elevated;
/// `size` counts the categories from extra small, 0, to the largest, 11; -1 leaves it unspecified.
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)style elevated:(BOOL)elevated size:(NSInteger)size;
@property(nonatomic, readonly) NSDictionary<NSString *, id> *simSpecified;
- (UITraitCollection *)simWith:(NSDictionary<NSString *, id> *)values;
@end
@interface UIView ()
// In the header these are in categories, which make no variables.
@property(nonatomic) CGRect frame;
@property(nonatomic) CGRect bounds;
@property(nonatomic) CGPoint center;
@property(nonatomic) CGAffineTransform transform;
@property(nonatomic) CATransform3D transform3D;
@property(nonatomic) CGPoint anchorPoint;
@property(nonatomic) CGFloat contentScaleFactor;
@property(nonatomic, getter=isMultipleTouchEnabled) BOOL multipleTouchEnabled;
@property(nonatomic, getter=isExclusiveTouch) BOOL exclusiveTouch;
@property(nonatomic) BOOL autoresizesSubviews;
@property(nonatomic) UIViewAutoresizing autoresizingMask;
@property(nonatomic, readonly, nullable) UIView *superview;
@property(nonatomic, readonly, copy) NSArray<__kindof UIView *> *subviews;
@property(nonatomic, readonly, nullable) UIWindow *window;
@property(nonatomic) UIEdgeInsets layoutMargins;
@property(nonatomic) NSDirectionalEdgeInsets directionalLayoutMargins;
@property(nonatomic) BOOL preservesSuperviewLayoutMargins;
@property(nonatomic) BOOL insetsLayoutMarginsFromSafeArea;
@property(nullable, nonatomic, strong) UIView *maskView;
@property(nonatomic) BOOL clipsToBounds;
@property(nonatomic, copy, nullable) UIColor *backgroundColor;
@property(nonatomic) CGFloat alpha;
@property(nonatomic, getter=isOpaque) BOOL opaque;
@property(nonatomic) BOOL clearsContextBeforeDrawing;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic) UIViewContentMode contentMode;
@property(null_resettable, nonatomic, strong) UIColor *tintColor;
@property(nonatomic) UIViewTintAdjustmentMode tintAdjustmentMode;
/// Calls `updateProperties` of the view and of its controller until nobody asks for it again.
- (void)simUpdateProperties;
/// Whether `updateProperties` has run since it was last asked for.
@property(nonatomic) BOOL simPropertiesSet;
/// The contents of a sheet.
@property(nonatomic) BOOL simElevated;
/// How much of the background colour is left out, 0 to 1: a sheet that is not at full height shows its glass instead.
@property(nonatomic) CGFloat simSheer;
/// Whether the background colour changes with the glass below.
@property(nonatomic, readonly) BOOL simChangesOnGlass;
/// Looks again at which colours in here and further inside change with the glass below.
- (void)simPaintOnGlass;
/// The same for the view's own colours other than the background.
- (void)simPaintColors;
@property(nonatomic, strong) SIMLayoutState *simLayoutIfLoaded;
/// Whether this gives its subviews their frames, whatever they say about constraints.
@property(nonatomic, readonly) BOOL simPlacesSubviews;
- (UIView *)simLayoutSuperview;  // nil for a mask, whose layout has nothing to do with the view that it masks
@property(nonatomic) BOOL simWaits;       // here or further inside, constraints have to be solved again
@property(nonatomic) BOOL simReads;       // here or further inside, a solution depends on insets
@property(nonatomic) BOOL simInsetsMoved;  // on the topmost view: those may have changed
@property(nonatomic, weak) UIViewController *simViewController;
@property(nonatomic, readonly) NSString *simAccessibilityRole;
@property(nonatomic, readonly, nullable) NSString *simTestDetails;  // JSON with more fields for UI tests, from views that stand for a SwiftUI element
@property(nonatomic, readonly) NSString *simActivation;  // where a tap works, as "{x, y}", if that is not the middle
/// Content depends on size, so a resize must redraw.
@property(nonatomic, readonly) BOOL simRedrawsOnResize;
- (void)simSetWindow:(UIWindow *)window;
- (void)simLeaveReleasedWindow:(UIViewController *)page;
- (BOOL)simFocusInWindow;  // takes the keyboard once it is in a window, and returns NO
/// Notices a new light or dark setting, here and below.
- (void)simUpdateTraits;
- (void)simContentStyleChanged;  // the page inside asks for light or dark
/// Space that bars over this view take from its safe area.
@property(nonatomic, readonly, nullable) NSArray<UIView *> *simAccessibilityChildren;
// Whether this view keeps fingers from what lies behind it until it is closed: an alert, a sheet, a menu.
@property(nonatomic, readonly) BOOL simBlocksBehind;
/// The frame to report, in own coordinates; the bounds unless a control says otherwise.
@property(nonatomic, readonly) CGRect simAccessibilityRect;
@property(nonatomic) UIEdgeInsets simBarInsets;
- (void)simSafeAreaChanged;
- (UIEdgeInsets)simOwnMargins;  // without those of the superview
@end

@interface UIView (SIMLayoutEngine)
@property(nonatomic, readonly) SIMLayoutState *simLayout;
- (void)simMarkLayoutDirty;
/// The constraints in a subview that is solved alone have to be solved again. A view that gives it its size may have to do so again.
- (void)simPartChanged:(UIView *)part;
- (void)simLayoutJoined:(UIView *)v;  // `v` is a new subview
- (void)simLayoutMaskChanged;
- (void)simInsetsMayMove;  // a view with solutions that depend on insets lies elsewhere now
- (NSUInteger)simLayoutChanges;  // grows with every change to the layout of its window
- (void)simSolveIfNeeded;
- (void)simLookAtPlace;  // before a layout
- (void)simApplySolvedFrames;
- (void)simDropOutsideConstraints;
@property(nonatomic, readonly) UIEdgeInsets simEffectiveMargins;
@property(nonatomic, readonly) NSDirectionalEdgeInsets simPlateMargins;
@property(nonatomic, readonly) CGSize simLayoutIntrinsicSize;
@property(nonatomic, readonly) CGFloat simFirstBaseline;  // from the top
@property(nonatomic, readonly) CGFloat simLastBaseline;   // from the bottom
/// For views that keep their text in the middle, whatever their height: how far the baseline is below the center.
- (BOOL)simBaseline:(CGFloat *)below last:(BOOL)last;
/// Tells a label its width. YES when that changes its height.
- (BOOL)simSetLayoutWidth:(CGFloat)w;
- (CGFloat)simGivenWidth;  // the last one it was told
- (BOOL)simWrapsText;  // over several lines, where its width allows less than one
@end
@interface UIView (SIMSafeArea)
- (UIEdgeInsets)simSafeAreaAt:(CGRect)frame in:(CGRect)bounds with:(UIEdgeInsets)parentSafeArea;
@end
@interface UIViewController ()
/// Appearance callbacks, each sent once per change however often these are called.
- (void)simBeginAppear:(BOOL)animated;
- (void)simEndAppear;
- (void)simBeginDisappear:(BOOL)animated;
- (void)simEndDisappear;
/// A container is animating this controller and sends the End calls itself.
@property(nonatomic) BOOL simInTransition;
/// Each is cleared when the appearance change it describes ends.
@property(nonatomic, getter=isBeingPresented) BOOL beingPresented;
@property(nonatomic, getter=isBeingDismissed) BOOL beingDismissed;
@property(nonatomic, getter=isMovingToParentViewController) BOOL movingToParentViewController;
@property(nonatomic, getter=isMovingFromParentViewController) BOOL movingFromParentViewController;
/// Just before the view of this controller lays out.
- (void)simWillLayout;
@end
@interface UIViewController (SIMUnavailable)
/// The "nothing here" page follows the size of the view.
- (void)simPlaceUnavailable;
@end
/// Runs what was registered for the traits that differ.
void SIMSceneTraitsChanged(void);
void SIMTraitsChanged(id<UITraitEnvironment> who, UITraitCollection *old, UITraitCollection *now);
/// A navigation or tab bar controller whose bars follow a scroll view.
@protocol SIMBarOwner <NSObject>
- (void)simContentScrolled:(UIScrollView *)s;
@property(nonatomic, readonly) CGFloat simLargeHeight;
/// The search field above the content that folds away before the large title does.
@property(nonatomic, readonly) CGFloat simSearchFold;
@end
/// The scroll view that fills a controller's view, if any.
UIScrollView *SIMScrollOf(UIViewController *c);
@interface UIScrollView () <SIMFrameClient, UIGestureRecognizerDelegate>
@property(nonatomic, readonly) id simDelegate;  // the stored one: apps override `delegate` to hide a delegate of their own, which is still asked
/// Something inside is tied to what stays in place, such as the safe area, and is placed again on each move.
@property(nonatomic) BOOL simHasPinned;
/// Zooms what it draws itself, as PencilKit's canvas does, and never asks its delegate for a view.
@property(nonatomic) BOOL simZoomsItself;
/// Moves back at once when the content has become too short for the offset.
- (CGFloat)simStiffWithin;
- (void)simStayInside;
/// A navigation bar follows this scroll view.
@property(nonatomic, weak) UIViewController<SIMBarOwner> *simBarOwner;
/// How much further the bar above can grow when the content is pulled down.
@property(nonatomic) CGFloat simTopSlack;
// A bar of SwiftUI's veils what scrolls under it, up to the top of the page, so the navigation bar doesn't.
@property(nonatomic, readonly) BOOL simVeiledTop;
- (void)simVeil;
/// How much room a page keeps free at the top besides that under the bar. A large title is whole while that is in sight.
- (CGFloat)simOwnTop;
/// What the keyboard covers, in a table controller's table.
@property(nonatomic) CGFloat simKeyboardInset;
@property(nonatomic, strong) UIRefreshControl *simRefresh;
/// Changes the insets without the content jumping under the finger.
- (void)simKeepPlace:(void (^)(void))change;
- (void)simRefreshRoomChanged:(BOOL)back;
@end
@interface UIRefreshControl ()
@property(nonatomic, readonly) CGFloat simRoom;
@property(nonatomic, readonly) CGFloat simFreeRoom;  // while it isn't refreshing
- (void)simFollow;
- (void)simDragged;
@end
@interface UIView (SIMTint)
@property(nonatomic, readonly) UIColor *simSetTint;  // nil when it comes from above
@end
/// `count` of 8 spokes in a circle; turning ones fade away behind the one at `turn`.
/// The eight spokes of a spinner, the first pointing up, each with its own alpha.
void SIMDrawSpokes(CGContextRef c, CGFloat inner, CGFloat outer, CGFloat width, UIColor *color, double turned, const CGFloat alphas[_Nonnull 8]);
@interface UISplitViewController ()
- (void)simSetFromNib:(UIViewController *)vc column:(UISplitViewControllerColumn)c;
@end
@interface UINavigationController () <SIMBarOwner>
@property(nonatomic, readonly) UIViewController *simShown;
- (BOOL)simHidesTabs:(UIViewController *)c;
/// Ends a transition that is running, at its end.
- (void)simFinishNow;
- (CGFloat)simBottomFor:(UIViewController *)c;
@end
@interface UIBarItem ()
- (void)simChanged;
@end
@interface UITabBarController () <SIMBarOwner>
@property(nonatomic, readonly) BOOL simTopShows;        // its tabs are at the top of a wide window
- (void)simShowTabs;
@property(nonatomic, readonly) CGFloat simTabsStart;     // where those begin, or 0
@property(nonatomic, readonly) CGFloat simBarHeight;  // without the home indicator's space
@property(nonatomic, readonly) BOOL simBarAway;
/// Puts the bar into a page that is about to move, and back again.
- (void)simCarryBar:(UIView *)page;
- (void)simSettleBar;
- (void)simUpdateBackground;
/// The page has another search controller, or none.
- (void)simUpdateField;
- (BOOL)simFieldIn:(UINavigationController *)n;
- (void)simScrolled:(UIScrollView *)scrollView by:(CGFloat)distance;  // under a finger, or by its own speed after that
@end
@interface UIViewController ()
@property(nonatomic, readonly) UITabBarItem *simTabItem;  // nil until someone asks for it
@end
/// Shows `menu` next to `from` and calls back with what was picked. `title` is the control's text, which the rows line up with.
@class _UIContextMenuContainerView;
@interface UIControl (SIMMenus)
- (NSValue *)simMenuPointFor:(UIContextMenuConfiguration *)c;
@end
@interface UIContextMenuConfiguration (SIMMenus)
@property(nonatomic, readonly) UIMenu *simMenu;
@end
_UIContextMenuContainerView *SIMShowMenu(UIMenu *menu, UIControl *from, CGRect title, BOOL reversible, void (^chosen)(UIAction *action), void (^closing)(void));
@interface UIContextMenuInteraction ()
- (void)simStandFor:(UIView *)view;  // without a gesture of its own
/// A menu that its control opened: tells the delegate, here and when it closes.
- (void)simOpened:(_UIContextMenuContainerView *)menu;
- (void)simOpened:(_UIContextMenuContainerView *)menu configuration:(UIContextMenuConfiguration *)configuration;  // the control's own
- (void)simClosed;
@end
@interface UIMenu ()
@property(nonatomic, readonly) NSArray<UIAction *> *simActions;
@end
@interface UIAction ()
- (void)simPerformFrom:(id)sender;
@end
@interface SIMPlaceholders : NSObject
- (instancetype)initWithList:(UIScrollView *)list;
- (id)sourceFor:(id)dataSource;
- (id)delegateFor:(id)delegate;
- (NSInteger)countIn:(NSInteger)section;
@property(nonatomic, readonly) BOOL simAny;
/// From an index path in the list to the app's, nil for a placeholder, and back.
- (nullable NSIndexPath *)told:(NSIndexPath *)shown;
- (NSIndexPath *)shown:(NSIndexPath *)told;
- (void)deletes:(NSMutableSet *)del inserts:(NSMutableSet *)ins reloads:(NSMutableSet *)reload moves:(NSMutableArray *)moves sections:(BOOL)sections;
@end
extern id SIMDropPlaceholder(UIScrollView *list, SIMPlaceholders *places, UIDragItem *item, id placeholder, id<UIDragAnimating> (^land)(NSIndexPath *shown, UIDragPreviewParameters *(^look)(id)));
@interface UITextView ()
/// Whether the app lets its tap happen together with the one that places the cursor.
- (BOOL)simTapsAlongWith:(UIGestureRecognizer *)g;
- (BOOL)simHoldsItemAt:(CGPoint)point;
@end
@interface UITableView ()
/// Whether a plain table has a line above its first row on iOS 26 too, as the list of the More tab does.
@property(nonatomic) BOOL simStartsWithLine;
/// Placeholders for what was dropped; nil unless there are some. See UIDropPlaceholder.m.
@property(nonatomic, strong, nullable) SIMPlaceholders *simPlaceholders;
/// Makes room for a dragged item that starts at `path`; `simGapTo:` gives where it would land.
- (BOOL)simGapFrom:(NSIndexPath *)path;
- (NSIndexPath *)simGapTo:(CGPoint)point;
- (void)simGapClose;
/// For UI tests: makes the cells of the rows that are not on the screen, one after the other, up to a thousand.
- (void)simEachRowElsewhere:(void (^)(UITableViewCell *cell, CGRect row))block;
/// Cells from a storyboard: dictionaries with header, footer, cells and heights.
@property(nonatomic, copy) NSArray<NSDictionary *> *simStaticSections;
- (void)simCell:(UITableViewCell *)cell touch:(UITouchPhase)phase;
- (void)simAccessoryTapped:(UITableViewCell *)cell;
@property(nonatomic, readonly) NSValue *simSeparatorInset;  // nil: not set
- (void)simEditTapped:(UITableViewCell *)cell;
- (void)simDrag:(UITableViewCell *)cell by:(UITouch *)touch;
- (void)simPerform:(UIContextualAction *)action from:(UIView *)source;
@end
@interface UITableViewController (SIMRefresh)
- (void)simPlaceRefreshControl;  // one that was given before the table was there
@end
@interface UITableViewCell ()
@property(nonatomic, copy) NSString *simReuse;
/// Room for the index bar.
@property(nonatomic) CGFloat simEndRoom;
@property(nonatomic) UIEdgeInsets simEdges;  // of a row that runs under the sides of a phone on its side
/// Has fire:, for a segue from the cell.
@property(nonatomic, strong) id simSelectTrigger;
@property(nonatomic) CGFloat simTextMargin;
@property(nonatomic) CGFloat simSwipe;
@property(nonatomic, copy) NSArray<UIContextualAction *> *simActions;
@property(nonatomic) BOOL simSeparatorHidden, simTopSeparator;
/// What the table says about this row in editing mode. Picks: a circle to select it with.
@property(nonatomic) UITableViewCellEditingStyle simEditStyle;
@property(nonatomic) BOOL simPicks, simMoves, simStaysPut;
@property(nonatomic, weak) UITableView *simTable;
- (CGFloat)simHeightForWidth:(CGFloat)w;
@end
@interface UITableViewRowAction ()
- (void)simRunAt:(NSIndexPath *)path;
@end
@interface UITableViewHeaderFooterView ()
@property(nonatomic) UIEdgeInsets simEdges;
@property(nonatomic, copy) NSString *simReuse;
@property(nonatomic) BOOL simGrouped;
@property(nonatomic) CGFloat simTextMargin;
- (CGFloat)simHeightForWidth:(CGFloat)w;
@end
/// Fills `into` with whatever the configuration makes, reusing `old` when it can.
@interface UIGraphicsRendererFormat ()
@property(nonatomic) CGRect bounds;
@end
@interface UIGraphicsRendererContext ()
@property(nonatomic) UIGraphicsRendererFormat *format;
@end
@interface UIGraphicsRenderer ()
@property(nonatomic) UIGraphicsRendererFormat *format;
@end
UIColor *SIMHighlightColor(NSDictionary *attributes);
/// The content for a cell's state, for content that follows it.
id SIMUpdatedContent(id configuration, id state);
/// The view that draws a cell's background, nil for no configuration. Goes behind everything else in `into`.
UIView *SIMInstallBackground(UIView *old, UIBackgroundConfiguration *configuration, UIView *into);
void SIMPlaceBackground(UIView *plate, UIBackgroundConfiguration *configuration, CGRect bounds);
UIView<UIContentView> *SIMInstallContent(UIView<UIContentView> *old, id<UIContentConfiguration> configuration, UIView *into);
UIColor *SIMKeyboardColor(void);
CGFloat SIMFitHeight(UIView *content, CGFloat width);
@interface UIListContentView ()
@property(nonatomic, readonly) CGFloat simTextLeading;
@property(nonatomic) BOOL simPicked;  // in a chosen row of a sidebar
@end
@interface UIContextualAction ()
@property(nonatomic, copy) void (^simHandler)(UIContextualAction *, UIView *, void (^)(BOOL));
@end
@interface UITransitionView : UIView
@end
@interface UIDropShadowView : UIView
/// A sheet that takes this drag instead of the scroll view inside it.
@property(nonatomic, copy) BOOL (^simWants)(UIScrollView *, CGPoint velocity);
@end
/// What transitionCoordinator returns while a screen comes or goes.
@interface SIMTransitionCoordinator : NSObject <UIViewControllerTransitionCoordinator>
@property(class, nonatomic, readonly) SIMTransitionCoordinator *current;
- (void)simInteractionStarted;
- (void)simInteractionEnded:(BOOL)cancelled;
+ (instancetype)beginIn:(UIView *)container from:(UIViewController *)from to:(UIViewController *)to animated:(BOOL)a duration:(NSTimeInterval)d;
- (BOOL)concerns:(UIViewController *)vc;
- (void)run;  // inside the animation
- (void)end;
@property(nonatomic, readonly, getter=isAnimated) BOOL animated;
@property(nonatomic, readonly) NSTimeInterval transitionDuration;
@property(nonatomic) UIModalPresentationStyle presentationStyle;
@property(nonatomic) CGFloat percentComplete;
@property(nonatomic) CGAffineTransform targetTransform;
@end
/// The view that shows a bar button item, or nil.
UIView *SIMViewOfBarItem(UIView *root, UIBarButtonItem *item);
UIView *SIMViewOfTab(id tab);  // a UITab or UITabBarItem
/// Lets touches through where it has no subview.
@interface SIMPassThrough : UIView
@end
@interface UIWindow ()
- (void)endEditingForPresentation;
@end
@interface UITab ()
/// Its button in the bar, for popovers.
- (UIView *)simButton;
@end
@interface UITextField ()
@property(nonatomic) BOOL simInAlert;
@end
@interface UIAlertController ()
- (void)simTappedOutside;
/// A question of the system, in the system's language and not in the app's.
@property(nonatomic) BOOL simIsSystems;
/// Shown as a popover beside its source (action sheets on iOS 26 and later).
@property(nonatomic, readonly) BOOL simInPopover;
@property(nonatomic, readonly) NSArray<UIView *> *simParts;
@end
/// What the host's keyboard sends.
@interface UIBackgroundConfiguration ()
- (UIBackgroundConfiguration *)simInGroups:(BOOL)grouped;
/// The custom view, or a view with the image.
@property(nullable, nonatomic, readonly) UIView *simContent;
@end
@protocol SIMKeyboardClient
- (void)simType:(NSString *)text;
- (void)simKey:(NSString *)name;
@property(nonatomic, readonly) BOOL simWantsKeyboard;
/// Up to 60 characters.
@property(nonatomic, readonly) NSString *simBeforeCaret;
- (NSRange)simWordRangeAt:(NSUInteger)index;
/// The delegate's edit menu, or nil.
- (UIMenu *)simEditMenuFor:(NSRange)range suggested:(NSArray<UIMenuElement *> *)actions;
@end
/// The bubble with Cut, Copy and Paste. One is open at a time.
@interface SIMEditMenu : NSObject
+ (instancetype)showElements:(NSArray<UIMenuElement *> *)elements at:(CGRect)targetInWindow in:(UIView *)view arrow:(UIEditMenuArrowDirection)direction closed:(void (^)(void))closed;
/// What the responder can do now, with the app's UIMenuController items.
+ (NSArray<UIMenuElement *> *)standardActionsFor:(UIResponder *)responder;
+ (SIMEditMenu *)open;
+ (NSTimeInterval)closedAt;
/// A touch anywhere else closes it, and still does what it does.
+ (void)touchBeganAt:(CGPoint)point;
@property(nonatomic, readonly) UIView *view, *panel;
@property(nonatomic, readonly) CGRect frame;
- (void)move:(CGRect)targetInWindow;
- (void)close;
@end
@interface UIColor ()
@property(nonatomic, readonly) UIImage *simPattern;
/// Whether this is one of the system's colours as it is, which change on glass.
@property(nonatomic, readonly) BOOL simFollowsGlass;
@end
extern UIColor *SIMSelectionColor(UIView *view);
/// Selection handles, holding to place the caret, and the edit menu of a text field or text view.
/// The end of a selection, which a finger can drag. It sits in the window, so that nothing cuts it off.
@interface _UITextHandle : UIView <UITextSelectionHandleView>
@property(nonatomic) BOOL start;
@property(nonatomic, copy) void (^moved)(_UITextHandle *handle, UITouch *touch);
/// `caret` in the coordinates of the window.
- (void)simShow:(CGRect)caret color:(UIColor *)color;
@end
@interface SIMTextSelection : NSObject
- (instancetype)initWithView:(UIView<UITextInput> *)view;
- (void)update;
- (void)showMenu;
/// After a tap: the menu opens if the caret was there already.
- (void)tapped:(BOOL)sameCaret;
@end
@interface UISpringLoadedInteraction (SIMDragging)
- (BOOL)simHeldAt:(CGPoint)windowPoint time:(NSTimeInterval)now;
- (void)simLeave;
@end
@class UIDragInteraction, UIDropInteraction;
@protocol UITextDragDelegate, UITextDropDelegate;
/// Drags the selected text of a text field or text view, and takes text that is dropped.
@interface SIMTextDrag : NSObject <UIDragInteractionDelegate, UIDropInteractionDelegate>
- (instancetype)initWithView:(UIView<UITextInput> *)view menu:(SIMTextSelection *)menu;
/// Whether a held finger there would lift the selection.
- (BOOL)selectionAt:(CGPoint)point;
@property(nonatomic, readonly) UIDragInteraction *drag;
@property(nonatomic, readonly) UIDropInteraction *drop;
@property(nonatomic, weak) id<UITextDragDelegate> dragDelegate;
@property(nonatomic, weak) id<UITextDropDelegate> dropDelegate;
@property(nonatomic, readonly) BOOL dragging, dropping;
@property(nonatomic) NSInteger options;
@property(nonatomic, readonly, weak) SIMTextSelection *menu;
@end
@interface SIMTextSelection ()
@property(nonatomic, readonly) SIMTextDrag *drags;
@end
@protocol SIMReplacing
- (BOOL)simReplace:(NSRange)range with:(NSString *)text;
@end
@interface UITextView (SIMTextDragging)
@property(nonatomic, readonly) SIMTextDrag *simTextDrag;
@end
@interface UITextField (SIMTextDragging)
@property(nonatomic, readonly) SIMTextDrag *simTextDrag;
@end
/// How much of the screen the keyboard and the view above it take, and how much of a view they cover.
extern CGFloat SIMKeyboardHeight(void), SIMKeyboardOverlap(UIView *view);
/// The view is laid out again, animated, when the keyboard comes or goes. An object with simKeyboardChanged gets that instead.
extern void SIMFollowKeyboard(id view);
extern UIWindow *SIMKeyboardWindow(void);
/// The first responder wants another keyboard than before.
extern void SIMReloadKeyboard(void);
extern void SIMDropBarOf(UIResponder *owner);  // its page leaves
/// Notification banners: the window above everything, and what shows one. `answer` gets the identifier of a tapped one.
extern UIWindow *SIMBannerWindow(void);
extern void SIMShowBanner(NSString *identifier, NSString *title, NSString *subtitle, NSString *body, NSDictionary *details, void (^answer)(NSString *identifier, NSString *action, NSString *text));
/// Shows the banners that UserNotifications asks for, if the app has that framework.
/// Typed text with `looks` over it, if that has the same words.
extern NSAttributedString *SIMStyled(NSString *s, NSDictionary *typing, NSAttributedString *_Nullable looks);
extern NSDictionary *SIMStyling(NSAttributedString *text, NSDictionary *typing, UITextPosition *p, UITextStorageDirection d);
extern void SIMListenForBanners(void);
extern UIWindow *_Nullable SIMQuestionWindow(void);
extern void SIMShowQuestion(NSString *title, NSString *message, NSString *refuse, NSString *allow, void (^answer)(BOOL allowed));
extern void SIMShowReview(void (^answer)(NSInteger stars));  // 0 without a rating
/// The status bar, see SIMStatusBar.m.
extern void SIMStatusBarChanged(void);  // the app is asked again before the next frame
extern void SIMUpdateStatusBar(CALayer *screen);
extern BOOL SIMStatusBarFollows(const void *pixels, int64_t bytesPerRow);
extern UIViewController *SIMStatusBarPage(UIWindow *window, SEL child);
extern UIStatusBarStyle SIMAppStatusBarStyle(void), SIMOwnStatusBarStyle(void);
extern BOOL SIMAppStatusBarHidden(void), SIMOwnStatusBarHidden(void);
extern void SIMSetAppStatusBar(UIStatusBarStyle style, BOOL hidden);
/// The app's icon, from its asset catalog.
extern UIImage *SIMAppIcon(void);
BOOL SIMHardwareKeyboard(void);  // connected, so none is on the screen
static inline BOOL SIMKeyboardIsNumeric(UIKeyboardType t) { return t == UIKeyboardTypeNumberPad || t == UIKeyboardTypePhonePad || t == UIKeyboardTypeDecimalPad || t == UIKeyboardTypeASCIICapableNumberPad; }
@protocol SIMKeyboardFollower
- (void)simKeyboardChanged;
@end
@interface UITextField () <SIMKeyboardClient>
@property(nonatomic, readonly) UIColor *simPlaceholderColor, *simClearColor;
@property(nonatomic, readonly) UIView *simEditor;  // draws the text
@end
@interface UISegmentedControl ()
/// In a piece of glass that its owner draws, with the selection blended into it (iOS 27).
@property(nonatomic) BOOL simOnGlass;
@end
@interface UISearchBar ()
/// Looks like a piece of glass at the bottom of the screen, as on iOS 26 and later.
@property(nonatomic) BOOL simFloats;
/// In a tab bar that turns into the field (iOS 27): narrower space before the close button above the keyboard.
@property(nonatomic) BOOL simTight;
@property(nonatomic) BOOL simNoClose;  // iOS 27, in place of an iPad's tabs: no button to end it, the keyboard does
/// The round search button the field grows out of and shrinks back into, in its coordinates. CGRectNull once it is a field.
@property(nonatomic) CGRect simButton;
/// The tab bar controller moves it back into the button; the navigation bar leaves it alone.
@property(nonatomic) BOOL simLeaving;
/// Fading in with its page.
@property(nonatomic) BOOL simComing;
/// Room for the scope buttons, 0 without.
@property(nonatomic) BOOL simFoldsAway;
@property(nonatomic, readonly) CGFloat simScopeHeight;
@end
@interface UITextPosition () { @public NSInteger _at; }
@end
@interface UITextRange () <NSCopying>
@property(nonatomic) NSRange simRange;
@end
UITextPosition *SIMPosition(NSInteger i);
@interface SIMSelectionRect : UITextSelectionRect
@property(nonatomic) CGRect rect;
@property(nonatomic) BOOL containsStart, containsEnd;
@end
NSArray *SIMSelectionRects(NSArray<NSValue *> *rects);
UITextRange *SIMTextRange(NSRange r);
@interface NSTextContainer ()
@property(nonatomic, weak) NSLayoutManager *layoutManager;
@property(nonatomic, weak) UITextView *simView;
@property(nonatomic, readonly) BOOL simShapesLines;  // a subclass chooses where lines go
@end
@interface NSLayoutManager ()
/// Text views show the bullets and numbers of NSTextList; plain TextKit 1 leaves them to the app.
@property(nonatomic) BOOL simDrawsLists;
- (void)simStorageChanged;
@property(nonatomic, weak) NSTextStorage *simStorage;
// In the container's coordinates
- (CGRect)simCaretAt:(NSUInteger)index;
/// Where the attachment at an index is shown, in its container.
- (CGRect)simAttachmentFrame:(NSUInteger)index room:(NSTextAttachment *)attachment;
- (NSRange)simWordAt:(NSUInteger)index;
- (NSUInteger)simIndexAt:(CGPoint)point in:(NSTextContainer *)container;
@end
@interface UITextView () <SIMKeyboardClient>
- (void)simTextChanged;
- (NSAttributedString *)simShown:(NSAttributedString *)text;
@end
NSString *SIMCapitalizeTyped(NSString *typed, NSString *before, UITextAutocapitalizationType t);
@interface UINavigationItem (SIMChange)
- (void)simChanged;
@end
@interface UISearchController ()
/// The round close button of a field in the tab bar.
@property(nonatomic, copy) void (^simClosed)(void);
- (nullable UIViewController *)simSuggestions;
@property(nonatomic, weak) UINavigationController *simNav;
@end
@interface UINavigationController (SIMSearch)
- (void)simSearchChanged:(UISearchController *)search;
/// Shows, hides or dims for the text there is now.
- (void)simUpdateResults:(UISearchController *)search;
@end

/// The system's side margin: 16 points, or 20 on the wider phones.
/// One of the system materials as the layer's backdrop, or none. Clear the background colour too.
void SIMSetMaterial(CALayer *_Nonnull layer, SrMaterialKind kind, UITraitCollection *_Nonnull t, BOOL on);
extern CGFloat SIMSideMargin(CGFloat width);

@interface UIStackView ()
- (void)simSubviewHiddenChanged;
@end

@interface UIControl ()
- (void)simStateChanged;
@property(nonatomic, readonly) BOOL simPrimaryOnTap;
/// Whether the control shows a menu right now.
@property(nonatomic, readonly) BOOL simMenuOpen;
- (void)simPrimary:(UIAction *)action;
- (void)simValueChanged;  // by the person, not by the app
@end

@interface UIApplication ()
/// The scene of an app that knows nothing of scenes, or nil
@property (nonatomic, readonly) UIWindowScene *simOwnScene;
- (void)simWindow:(UIWindow *)window visible:(BOOL)visible;
- (void)simMakeKey:(UIWindow *)window;
- (void)simFindKeyWindow;  // after the key window went away
@property(nonatomic, weak) UIWindow *simNextKeyWindow;  // while it appears, before it is told
@property(nonatomic, weak) UIResponder *simFirstResponder;
// The window with the first responder, while another one is key. The field keeps the caret, but the keyboard is away until its window is key.
@property(nonatomic, weak) UIWindow *simSetAside;
// The last window that was touched since the key window changed. A field that a finger asks for makes its window key.
@property(nonatomic, weak) UIWindow *simTouched;
@property(nonatomic, readonly) NSArray<UIWindow *> *simWindows;  // with the keyboard's
@property(nonatomic) UIApplicationState applicationState;
- (void)simSetActive:(BOOL)active;
- (void)simSetInBackground:(BOOL)away;
@property(nonatomic, readonly) BOOL simHasTasks;
@property(nonatomic, readonly) CALayer *simScreenLayer;
@end

extern UIEdgeInsets SIMScreenSafeArea(void);
extern CGFloat SIMStatusBarHeight(void);  // as apps are told; a little less than the safe area under a Dynamic Island
/// Turning. The device can be held sideways while the app stays upright.
extern BOOL SIMHeldSideways(void);
extern void SIMTurnIfNeeded(void);
extern BOOL SIMAskToTurnTo(UIInterfaceOrientationMask m);
/// Whether the app has a wide window on an iPad. In a narrow one it looks as it does on an iPhone.
extern BOOL SIMIsPad(void);
extern BOOL SIMOnPad(void);
/// How far a folding iPhone is open, in degrees from 0 to 180. Negative on other devices.
extern CGFloat SIMHinge(void);
/// Whether it shows the display inside.
extern BOOL SIMIsOpen(void);
/// Whether the bars are at the trailing side, as on a folding iPhone except where it is open and held upright.
extern BOOL SIMHasVerticalBar(void);
// Its parts, from the pictures of a catalog app by others (iPhone-Duo-by-Examples). Nothing is measured on Apple's simulator yet. swiftui's SideBar.swift does the same.
static const CGFloat kSideSize = 48, kSideStep = 52, kSideGap = 12, kSideBottom = 24, kSideMiddle = 48.3 /* from the screen's edge */, kSideArea = 84, kSideTabStep = 50, kSideTabPill = 58;
/// What a tab bar at the side takes there, with the gap above it. Zero without one around the view.
extern CGFloat SIMSideTabsHeight(UIView *v);
static inline CGFloat SIMSideTop(void) { return SIMIsOpen() ? 120 : 170; }
extern void SIMHingeMoved(void);
extern void SIMHingeFrame(void);
// A value of the app's Info.plist, where a key that ends in ~iphone or ~ipad goes first.
extern id SIMInfo(NSString *key);
extern BOOL SIMTurnsAllWays(void);  // all four orientations are in Info.plist
/// What the app has of the screen. Its windows start in the corner of it.
extern CGRect SIMWindowBounds(void);
/// The device's own, which differ from the window's only for an app in a small window.
extern CGSize SIMWholeScreen(void);
extern UIEdgeInsets SIMWholeSafeArea(void);
extern BOOL SIMInSmallWindow(void);
/// iOS 26 and later: whether the app's window is narrower than the iPad's screen. It then has three buttons at its leading end and no status bar.
extern BOOL SIMHasWindowButtons(void);
/// After the window became wide or narrow: what is presented over this page takes the form that fits, such as a sheet for a popover.
extern void SIMAdaptPresentations(UIViewController *_Nullable below);
extern void SIMUnshrink(UIViewController *_Nullable below);
extern UIInterfaceOrientation SIMOrientation(void);
extern UIInterfaceOrientation SIMSceneOrientation(void);  // ahead of the windows while the device turns
extern UIUserInterfaceSizeClass SIMSizeClass(BOOL vertical);

@interface UIView (SIMAnimate)
+ (void)simAnimate:(SIMAnimationState *)state duration:(NSTimeInterval)duration delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)options
        animations:(void (^)(void))animations completion:(void (^)(BOOL finished))completion;
@end
/// Sends what was set on the class's appearance proxies, once per view.
extern void SIMApplyAppearance(id object, UIResponder *container);
@interface UIBarItem (SIM)
/// The item's own attributes over those of its appearance proxies.
- (NSDictionary *)simTitleAttributesFor:(UIControlState)state in:(UIView *)bar;
@end

@interface UITraitOverrides ()
@property(nonatomic, weak) id simOwner;
@property(nonatomic, readonly) NSDictionary<NSString *, id> *simValues;
@end
@interface UIViewController (SIMTraits)
/// Before traitCollectionDidChange, for UIKit's own containers: apps may override that one without calling super.
- (void)simWidthClassChanged;
- (void)simUpdateTraits;
@end
// The letters down the side of a plain table or of a collection view.
static const CGFloat kIndexWidth = 15;
@interface UITableViewIndex : UIControl
@property(nonatomic, copy) NSArray<NSString *> *titles;
@property(nonatomic, copy) void (^picked)(NSInteger index);
@property(nonatomic, strong) UIColor *rest, *touched;
- (void)remake;
@end
@class NSTextAttachmentViewProvider;
/// An empty attachment that takes the place of one that a view shows.
extern NSTextAttachment *SIMRoomForView(NSTextAttachmentViewProvider *provider, NSDictionary *attributes, NSTextContainer *_Nullable container);

#pragma mark Right to left
extern BOOL SIMAppIsRightToLeft(void);
/// What the app set for isAccessibilityElement, or else `usual`.
extern BOOL SIMSpeaks(id view, BOOL usual);
@interface UIView (SIMRightToLeft)
@property(nonatomic, readonly) BOOL simRTL;
/// For views that place their parts by hand, counting from the left. Runs `layout`, then mirrors the subviews that it placed
/// if the view goes from right to left. Subviews that the app placed stay where they are.
- (void)simMirrored:(void (NS_NOESCAPE ^)(void))layout;
/// A distance to the right, turned into one towards the trailing side.
- (CGFloat)simTrailing:(CGFloat)x;
/// A place across the view, counted from the leading side.
- (CGFloat)simAcross:(CGFloat)x;
/// Mirrors parts that sit inside another part, right after they were placed. Call it on the part that holds them.
- (void)simMirrorParts:(NSArray<UIView *> *)parts;
@end

/// Sets the layer's corners from the view's `cornerConfiguration`, and has that done again after a move.
void SIMRoundCorners(UIView *_Nonnull v);
void SIMMovedCorners(UIView *_Nonnull v);
/// The first words in a view.
NSString *_Nullable SIMFirstText(UIView *_Nonnull v);
/// The image as bars, tabs and segments show it: in their own color, unless it asks to keep its colors.
static inline UIImage *_Nullable SIMTinted(UIImage *_Nullable i) {
  return i && !i.symbolImage && i.renderingMode == UIImageRenderingModeAutomatic ? [i imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : i;
}
@interface UISplitViewController (SIMPages)
- (void)simTellColumn:(UISplitViewControllerColumn)column shows:(BOOL)shows did:(BOOL)did;
@property(nonatomic, readonly) BOOL simCarriesPages;
@end

