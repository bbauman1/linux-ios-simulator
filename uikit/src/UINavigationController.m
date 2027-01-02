#import <objc/runtime.h>
#import "SIMTransition.h"
#import "UIZoomTransition.h"
#import "SIMMenu.h"
#import "SIMNib.h"
#import "UIBarAppearancePrivate.h"

// Heights and looks follow published descriptions of iOS 18 and iOS 26. They
// have not been measured against Apple's simulator yet.
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
// A phone on its side, where titles are always small.
static BOOL Low(void) { return SIMSizeClass(YES) == UIUserInterfaceSizeClassCompact; }
// Of the pieces of glass in a bar, not of titles.
static CGFloat BarSide(CGFloat w) { return SIMOnPad() ? 10 : SIMSideMargin(w); }
static CGFloat BarHeight(void) { return Glass() ? 54 : SIMIsPad() ? 50 : 44; }
static const CGFloat kInlineSearch = 240, kActiveSearch = 344 /* with its button */, kInlineGap = 8, kFloatingSearch = 42 /* as far as the top of the field */;
// The field itself, and with the space around it.
static CGFloat FieldHeight(void) { return SIMSystemVersion() >= 26 ? 44 : 36; }
static CGFloat SearchHeight(void) { return SIMSystemVersion() >= 26 ? 54 : 52; }
// Measured at 34 and 48 points on iOS 18.0: the baseline stays 15.9 points above the bar's end, and the bar grows once the title needs it.
static UIFont *LargeFont(void) { return [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleLargeTitle].pointSize weight:UIFontWeightBold]; }
static CGFloat LargeBottom(void) { UIFont *f = LargeFont(); return f.pointSize == 34 ? 23.0 / 3 : MAX(0, SIMIsPad() ? floor((15.9 + f.descender) * 2) / 2 : round((15.9 + f.descender) * 3) / 3); }
static CGFloat LargeHeight(void) { UIFont *f = LargeFont(); return f.pointSize == 34 ? 52 : MAX(52, SIMCeilToPixel(f.lineHeight) + LargeBottom()); }
static CGFloat PxRound(CGFloat v) { CGFloat k = UIScreen.mainScreen.scale; return round(v * k) / k; }
CGFloat SIMSideMargin(CGFloat w) { return w >= 414 ? 20 : 16; }

// Pages come and go on a spring without bounce, at an angular frequency of 18 on iOS 18.0 and of 22 on 27.2. Measured on Apple's simulator, as is how titles move.
static NSTimeInterval PushTime(void) { return 9.2334 / (Glass() ? 22 : 18); }
static void Push(void (^changes)(void), void (^done)(BOOL)) {
  [UIView animateWithDuration:PushTime() delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:changes completion:done];
}

#pragma mark Items

@protocol SIMButtonBar  // navigation bars and toolbars
- (NSDictionary *)simButtonAttributes:(UIControlState)state done:(BOOL)done back:(BOOL)back;
@end
static NSDictionary *ButtonAttributes(UIBarButtonItemAppearance *a, UIControlState s) { return [a simAttributesFor:s] ?: @{}; }
@interface UINavigationBar () <SIMButtonBar, UITextFieldDelegate>
- (void)simStyleTitles;
@property(nonatomic, readonly) UINavigationBarAppearance *simLook;
- (void)simReload;
@property(nonatomic, readonly) CGFloat simLargeSub;
@property(nonatomic) CGFloat simLarge;         // points of large title showing, more than its usual height when pulled
@property(nonatomic, readonly) CGFloat simRow, simTitleRow;
@property(nonatomic, readonly) BOOL simTabSaysTitle, simSearchesInline;
@property(nonatomic, readonly) CGFloat simInlineWidth;
@property(nonatomic) CGFloat simPad;           // space above and below the items, in a sheet
@property(nonatomic) BOOL simShowsBackground;  // content is under the bar
@property(nonatomic, weak) UINavigationController *simOwner;
- (void)simShow:(NSArray<UINavigationItem *> *)items direction:(int)d animated:(BOOL)animated;
- (void)simMove;  // starts what an animated simShow: prepared, once the bar has its new height
- (BOOL)simWantsLarge;
@property(nonatomic, readonly) CGFloat simFixedHeight;  // everything but the large title
@property(nonatomic) BOOL simSearchFolds;
@property(nonatomic) CGFloat simSearchShown;  // of a field that folds away
@property(nonatomic, readonly) BOOL simSearching, simSearchFloats, simSearchInline;  // titles make room for the search field; it is at the bottom of the screen
- (void)simHomeSearch;
@end
@interface UINavigationItem ()
@property(nonatomic, weak) UINavigationBar *simBar;
@end
@interface UIToolbar ()
@property(nonatomic) BOOL simFloats;  // at the bottom of a screen on glass, without a tab bar below
@property(nonatomic) BOOL simClear;   // no background, because nothing lies under it
- (void)simReload;
@end
@interface UIBarButtonItem ()
@property(nonatomic, weak) UINavigationItem *simItem;
@property(nonatomic, weak) UIToolbar *simToolbar;
@property(nonatomic) int simSpace;  // 1 flexible, 2 fixed
@property(nonatomic) BOOL simClose;
@end

@implementation UIBarItem { SIM_SWIFT_HALF NSMutableDictionary<NSNumber *, NSDictionary *> *_attributes; }
- (instancetype)init { if ((self = [super init])) _enabled = YES; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super init])) { _enabled = YES; SIMNibDecode(coder, self); } return self; }
- (void)encodeWithCoder:(NSCoder *)coder { [NSException raise:NSInvalidArgumentException format:@"%@ cannot be archived", [self class]]; }
- (void)simChanged {}
- (void)setTitle:(NSString *)t { _title = [t copy]; [self simChanged]; }
- (void)setImage:(UIImage *)i { _image = i; [self simChanged]; }
- (void)setImageInsets:(UIEdgeInsets)i { _imageInsets = i; [self simChanged]; }
- (void)setTitleTextAttributes:(NSDictionary *)a forState:(UIControlState)s {
  if (!_attributes) _attributes = [NSMutableDictionary new];
  _attributes[@(s)] = [a copy];
  [self simChanged];
}
- (NSDictionary *)titleTextAttributesForState:(UIControlState)s { return _attributes[@(s)]; }
- (NSDictionary *)simTitleAttributesFor:(UIControlState)s in:(UIView *)bar {
  // The proxies' values go to a stand-in, so that they never replace the item's own.
  UIBarItem *general = [[self class] new];
  SIMApplyAppearance(general, bar);
  NSMutableDictionary *all = [NSMutableDictionary new];
  for (UIBarItem *i in @[ general, self ]) [all addEntriesFromDictionary:i->_attributes[@(UIControlStateNormal)] ?: @{}];
  if (s != UIControlStateNormal) for (UIBarItem *i in @[ general, self ]) [all addEntriesFromDictionary:i->_attributes[@(s)] ?: @{}];
  return all;
}
- (void)setEnabled:(BOOL)e { _enabled = e; [self simChanged]; }
@end

@implementation UIBarButtonItemBadge
+ (instancetype)badgeWithString:(NSString *)s { UIBarButtonItemBadge *b = [self new]; b->_stringValue = [s copy]; return b; }
+ (instancetype)badgeWithCount:(NSUInteger)n { return [self badgeWithString:[NSString stringWithFormat:@"%lu", (unsigned long)n]]; }
+ (instancetype)indicatorBadge { return [self new]; }
- (id)copyWithZone:(NSZone *)z { UIBarButtonItemBadge *b = [UIBarButtonItemBadge badgeWithString:_stringValue]; b.foregroundColor = _foregroundColor; b.backgroundColor = _backgroundColor; b.font = _font; return b; }
@end
@implementation UIBarButtonItem { BOOL _simAlone; }
- (CGRect)simPlaceIn:(UIView *)v { UIView *b = v.window ? SIMViewOfBarItem(v.window, self) : nil; return b ? [b simPlaceIn:v] : CGRectNull; }
- (instancetype)init { return [super init]; }
- (instancetype)initWithTitle:(NSString *)t style:(UIBarButtonItemStyle)s target:(id)g action:(SEL)a {
  if ((self = [self init])) { self.title = t; _style = s; _target = g; _action = a; }
  return self;
}
- (instancetype)initWithImage:(UIImage *)i style:(UIBarButtonItemStyle)s target:(id)g action:(SEL)a {
  if ((self = [self initWithTitle:nil style:s target:g action:a])) self.image = i;
  return self;
}
- (void)simBecomeSystemItem:(UIBarButtonSystemItem)n {
  static NSDictionary<NSNumber *, NSArray *> *all; static dispatch_once_t once;  // label, symbol
  dispatch_once(&once, ^{
    all = @{@(UIBarButtonSystemItemAdd) : @[ @"Add", @"plus" ], @(UIBarButtonSystemItemCompose) : @[ @"Compose", @"square.and.pencil" ],
            @(UIBarButtonSystemItemReply) : @[ @"Reply", @"arrowshape.turn.up.left" ], @(UIBarButtonSystemItemAction) : @[ @"Share", @"square.and.arrow.up" ],
            @(UIBarButtonSystemItemOrganize) : @[ @"Organize", @"folder" ], @(UIBarButtonSystemItemBookmarks) : @[ @"Bookmarks", @"book" ],
            @(UIBarButtonSystemItemSearch) : @[ @"Search", @"magnifyingglass" ], @(UIBarButtonSystemItemRefresh) : @[ @"Refresh", @"arrow.clockwise" ],
            @(UIBarButtonSystemItemStop) : @[ @"Stop", @"xmark" ], @(UIBarButtonSystemItemCamera) : @[ @"Camera", @"camera" ],
            @(UIBarButtonSystemItemTrash) : @[ @"Delete", @"trash" ], @(UIBarButtonSystemItemPlay) : @[ @"Play", @"play.fill" ],
            @(UIBarButtonSystemItemPause) : @[ @"Pause", @"pause.fill" ], @(UIBarButtonSystemItemRewind) : @[ @"Rewind", @"backward.fill" ],
            @(UIBarButtonSystemItemFastForward) : @[ @"Fast forward", @"forward.fill" ], @(UIBarButtonSystemItemUndo) : @[ @"Undo", @"arrow.uturn.backward" ],
            @(UIBarButtonSystemItemRedo) : @[ @"Redo", @"arrow.uturn.forward" ], @(UIBarButtonSystemItemClose) : @[ @"Close", @"xmark" ],
            @(UIBarButtonSystemItemSimBack) : @[ @"Back", @"chevron.left" ], @(UIBarButtonSystemItemSimForward) : @[ @"Forward", @"chevron.right" ],
            @(UIBarButtonSystemItemSimUp) : @[ @"Up", @"chevron.up" ], @(UIBarButtonSystemItemSimDown) : @[ @"Down", @"chevron.down" ],
            @(UIBarButtonSystemItemSimLeft) : @[ @"Previous", @"chevron.left" ], @(UIBarButtonSystemItemSimRight) : @[ @"Next", @"chevron.right" ],
            @(UIBarButtonSystemItemDone) : @[ @"Done" ], @(UIBarButtonSystemItemCancel) : @[ @"Cancel" ],
            @(UIBarButtonSystemItemEdit) : @[ @"Edit" ], @(UIBarButtonSystemItemSave) : @[ @"Save" ]};
  });
  NSArray<NSString *> *d = all[@(n)];
  if (d.count == 1) self.title = d[0];
  if (n == UIBarButtonSystemItemDone || n == UIBarButtonSystemItemSave) _style = UIBarButtonItemStyleDone;
  if (d.count == 2) { self.image = [UIImage systemImageNamed:d[1]]; self.accessibilityLabel = d[0]; }
  // iOS 26 shows these two as symbols.
  if (Glass() && n == UIBarButtonSystemItemDone) { self.image = [UIImage systemImageNamed:@"checkmark"]; self.accessibilityLabel = d[0]; }
  if (Glass() && n == UIBarButtonSystemItemCancel) { self.image = [UIImage systemImageNamed:@"xmark"]; self.accessibilityLabel = d[0]; }
  _simClose = n == UIBarButtonSystemItemClose;
  _simSpace = n == UIBarButtonSystemItemFlexibleSpace ? 1 : n == UIBarButtonSystemItemFixedSpace ? 2 : 0;
}
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)n target:(id)g action:(SEL)a {
  if ((self = [self initWithTitle:nil style:UIBarButtonItemStylePlain target:g action:a])) [self simBecomeSystemItem:n];
  return self;
}
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)n primaryAction:(UIAction *)a {
  if ((self = [self initWithBarButtonSystemItem:n target:nil action:NULL])) _primaryAction = [a copy];
  return self;
}
- (instancetype)initWithPrimaryAction:(UIAction *)a {
  if ((self = [self initWithTitle:a.title style:UIBarButtonItemStylePlain target:nil action:NULL])) { self.image = a.image; _primaryAction = [a copy]; }
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  NSNumber *n = SIMNibCreationValue(coder, @"systemItem");
  // Not [self init]: a subclass in Swift has its own, and this is a way in beside it.
  if (!(self = [super init])) return nil;
  if (n) [self simBecomeSystemItem:n.integerValue];
  SIMNibDecode(coder, self);
  return self;
}
- (instancetype)initWithCustomView:(UIView *)v { if ((self = [self init])) _customView = v; return self; }
- (instancetype)initWithImage:(UIImage *)i landscapeImagePhone:(UIImage *)l style:(UIBarButtonItemStyle)s target:(id)g action:(SEL)a { if ((self = [self initWithImage:i style:s target:g action:a])) self.landscapeImagePhone = l; return self; }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i target:(id)g action:(SEL)a menu:(UIMenu *)m {
  if ((self = [self initWithTitle:t style:UIBarButtonItemStylePlain target:g action:a])) { self.image = i; _menu = [m copy]; }
  return self;
}
- (instancetype)initWithTitle:(NSString *)t menu:(UIMenu *)m { if ((self = [self initWithTitle:t style:UIBarButtonItemStylePlain target:nil action:NULL])) _menu = [m copy]; return self; }
- (instancetype)initWithImage:(UIImage *)i menu:(UIMenu *)m { if ((self = [self initWithImage:i style:UIBarButtonItemStylePlain target:nil action:NULL])) _menu = [m copy]; return self; }
- (instancetype)initWithPrimaryAction:(UIAction *)a menu:(UIMenu *)m { if ((self = [self initWithPrimaryAction:a])) _menu = [m copy]; return self; }
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)n menu:(UIMenu *)m { if ((self = [self initWithBarButtonSystemItem:n target:nil action:NULL])) _menu = [m copy]; return self; }
+ (instancetype)flexibleSpaceItem { return [[self alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:NULL]; }
+ (instancetype)fixedSpaceItemOfWidth:(CGFloat)w { UIBarButtonItem *i = [[self alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFixedSpace target:nil action:NULL]; i.width = w; return i; }
- (void)simChanged { [_simItem.simBar simReload]; [_simToolbar simReload]; }
// Not public, but many libraries point a pop-up at the button with value(forKey: "view").
- (UIView *)view { UIView *bar = _simItem.simBar ?: _simToolbar; return _customView ?: bar ? SIMViewOfBarItem(bar, self) : nil; }
+ (instancetype)fixedSpaceItem { return [self fixedSpaceItemOfWidth:0]; }
#define SETTER(type, set, ivar, value) - (void)set:(type)v { ivar = value; [self simChanged]; }
SETTER(UIBarButtonItemBadge *, setBadge, _badge, [v copy])
SETTER(UIBarButtonItemStyle, setStyle, _style, v)
- (BOOL)sharesBackground { return !_simAlone; }
- (void)setSharesBackground:(BOOL)s { _simAlone = !s; [self simChanged]; }
SETTER(BOOL, setHidesSharedBackground, _hidesSharedBackground, v)
SETTER(UIView *, setCustomView, _customView, v)
SETTER(UIMenu *, setMenu, _menu, [v copy])
SETTER(BOOL, setHidden, _hidden, v)
SETTER(CGFloat, setWidth, _width, v)
SETTER(UIColor *, setTintColor, _tintColor, v)
- (void)setAccessibilityIdentifier:(NSString *)i { [super setAccessibilityIdentifier:i]; [self simChanged]; }
#define LOOK(name) [NSString stringWithFormat:@name " %d %d", (int)s, (int)m]
- (void)simKeep:(id)v as:(NSString *)k {
  NSMutableDictionary *d = objc_getAssociatedObject(self, @selector(simKeep:as:));
  if (!d) objc_setAssociatedObject(self, @selector(simKeep:as:), d = [NSMutableDictionary new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  d[k] = v;
}
- (id)simKept:(NSString *)k { return ((NSDictionary *)objc_getAssociatedObject(self, @selector(simKeep:as:)))[k]; }
- (void)setBackgroundImage:(UIImage *)i forState:(UIControlState)s barMetrics:(UIBarMetrics)m { [self simKeep:i as:LOOK("back")]; }
- (UIImage *)backgroundImageForState:(UIControlState)s barMetrics:(UIBarMetrics)m { return [self simKept:LOOK("back")]; }
- (void)setBackButtonBackgroundImage:(UIImage *)i forState:(UIControlState)s barMetrics:(UIBarMetrics)m { [self simKeep:i as:LOOK("button")]; }
- (UIImage *)backButtonBackgroundImageForState:(UIControlState)s barMetrics:(UIBarMetrics)m { return [self simKept:LOOK("button")]; }
- (void)setTitlePositionAdjustment:(UIOffset)o forBarMetrics:(UIBarMetrics)m { int s = 0; [self simKeep:[NSValue valueWithUIOffset:o] as:LOOK("title")]; }
- (UIOffset)titlePositionAdjustmentForBarMetrics:(UIBarMetrics)m { int s = 0; return [[self simKept:LOOK("title")] UIOffsetValue]; }
- (void)setBackButtonBackgroundVerticalPositionAdjustment:(CGFloat)y forBarMetrics:(UIBarMetrics)m { int s = 0; [self simKeep:@(y) as:LOOK("backlift")]; }
- (CGFloat)backButtonBackgroundVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)m { int s = 0; return [[self simKept:LOOK("backlift")] doubleValue]; }
- (void)setBackButtonTitlePositionAdjustment:(UIOffset)o forBarMetrics:(UIBarMetrics)m { int s = 0; [self simKeep:[NSValue valueWithUIOffset:o] as:LOOK("backtitle")]; }
- (UIOffset)backButtonTitlePositionAdjustmentForBarMetrics:(UIBarMetrics)m { int s = 0; return [[self simKept:LOOK("backtitle")] UIOffsetValue]; }
- (void)setBackgroundVerticalPositionAdjustment:(CGFloat)a forBarMetrics:(UIBarMetrics)m { int s = 0; [self simKeep:@(a) as:LOOK("rise")]; }
- (CGFloat)backgroundVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)m { int s = 0; return [[self simKept:LOOK("rise")] doubleValue]; }
- (UIBarButtonItemGroup *)creatingFixedGroup { return [UIBarButtonItemGroup fixedGroupWithRepresentativeItem:nil items:@[ self ]]; }
- (UIBarButtonItemGroup *)creatingMovableGroupWithCustomizationIdentifier:(NSString *)n { return [UIBarButtonItemGroup movableGroupWithCustomizationIdentifier:n representativeItem:nil items:@[ self ]]; }
- (UIBarButtonItemGroup *)creatingOptionalGroupWithCustomizationIdentifier:(NSString *)n inDefaultCustomization:(BOOL)d { return [UIBarButtonItemGroup optionalGroupWithCustomizationIdentifier:n inDefaultCustomization:d representativeItem:nil items:@[ self ]]; }
@end

const CGFloat UINavigationControllerHideShowBarDuration = 0.2;
/// Stands in a toolbar for the search field, which lies over it.
@interface SIMSearchPlace : UIView
@property(nonatomic, copy) void (^placed)(void);
@end
@implementation SIMSearchPlace
@end
@implementation UIBarButtonItemGroup
- (instancetype)initWithBarButtonItems:(NSArray *)b representativeItem:(UIBarButtonItem *)r { if ((self = [super init])) { _barButtonItems = [b copy]; _representativeItem = r; } return self; }
+ (UIBarButtonItemGroup *)fixedGroupWithRepresentativeItem:(UIBarButtonItem *)r items:(NSArray *)b { return [[self alloc] initWithBarButtonItems:b representativeItem:r]; }
+ (UIBarButtonItemGroup *)movableGroupWithCustomizationIdentifier:(NSString *)n representativeItem:(UIBarButtonItem *)r items:(NSArray *)b { return [self fixedGroupWithRepresentativeItem:r items:b]; }
+ (UIBarButtonItemGroup *)optionalGroupWithCustomizationIdentifier:(NSString *)n inDefaultCustomization:(BOOL)in representativeItem:(UIBarButtonItem *)r items:(NSArray *)b {
  UIBarButtonItemGroup *g = [self fixedGroupWithRepresentativeItem:r items:b];
  g.hidden = !in;
  return g;
}
@end
static NSArray<UIBarButtonItem *> *Flat(NSArray<UIBarButtonItemGroup *> *groups) {
  NSMutableArray *all = [NSMutableArray new];
  for (UIBarButtonItemGroup *g in groups) if (!g.hidden) [all addObjectsFromArray:g.barButtonItems];
  return all;
}
@implementation UINavigationItem { UIBarButtonItem *_searchPlace; }
@synthesize leadingItemGroups = _leadingItemGroups, trailingItemGroups = _trailingItemGroups, centerItemGroups = _centerItemGroups;
- (void)setHidesBackButton:(BOOL)h animated:(BOOL)a { self.hidesBackButton = h; }
- (NSArray *)simGroupsOf:(NSArray *)items { return items.count ? @[ [[UIBarButtonItemGroup alloc] initWithBarButtonItems:items representativeItem:nil] ] : @[]; }
- (NSArray *)leadingItemGroups { return _leadingItemGroups ?: [self simGroupsOf:_leftBarButtonItems]; }
- (NSArray *)trailingItemGroups { return _trailingItemGroups ?: [self simGroupsOf:_rightBarButtonItems.reverseObjectEnumerator.allObjects]; }
- (NSArray *)centerItemGroups { return _centerItemGroups ?: @[]; }
- (void)setLeadingItemGroups:(NSArray *)g { self.leftBarButtonItems = Flat(g); _leadingItemGroups = [g copy]; }
- (void)simTrailing {
  NSArray *g = _trailingItemGroups ?: @[];
  UIBarButtonItemGroup *pin = _pinnedTrailingGroup;
  self.rightBarButtonItems = Flat(pin ? [g arrayByAddingObject:pin] : g).reverseObjectEnumerator.allObjects;
  _trailingItemGroups = g;
}
- (void)setTrailingItemGroups:(NSArray *)g { _trailingItemGroups = [g copy]; [self simTrailing]; }
- (void)setPinnedTrailingGroup:(UIBarButtonItemGroup *)g { _trailingItemGroups = self.trailingItemGroups; _pinnedTrailingGroup = g; [self simTrailing]; }
- (void)simAppearanceChanged { [(id<SIMAppearanceOwner>)_simBar simAppearanceChanged]; }
- (instancetype)initWithTitle:(NSString *)t { if ((self = [self init])) _title = [t copy]; return self; }
- (void)simChanged { [_simBar simReload]; }
- (void)setCenterItemGroups:(NSArray *)g { _centerItemGroups = [g copy]; [self simChanged]; }
- (void)setStyle:(UINavigationItemStyle)s { if (s != _style) { _style = s; [self simChanged]; } }
- (void)setAdditionalOverflowItems:(UIDeferredMenuElement *)e { _additionalOverflowItems = e; [self simChanged]; }
- (void)setPreferredSearchBarPlacement:(UINavigationItemSearchBarPlacement)p { if (p != _preferredSearchBarPlacement) { _preferredSearchBarPlacement = p; [self simChanged]; } }
- (UINavigationItemSearchBarPlacement)searchBarPlacement { return [(UINavigationBar *)_simBar simSearchInline] ? UINavigationItemSearchBarPlacementInline : UINavigationItemSearchBarPlacementStacked; }
SETTER(NSString *, setTitle, _title, [v copy])
SETTER(NSString *, setBackButtonTitle, _backButtonTitle, [v copy])
SETTER(NSString *, setPrompt, _prompt, [v copy])
SETTER(UIView *, setTitleView, _titleView, v)
SETTER(NSString *, setLargeTitle, _largeTitle, [v copy])
SETTER(NSString *, setSubtitle, _subtitle, [v copy])
SETTER(NSString *, setLargeSubtitle, _largeSubtitle, [v copy])
SETTER(UIView *, setSubtitleView, _subtitleView, v)
SETTER(UIView *, setLargeSubtitleView, _largeSubtitleView, v)
SETTER(NSAttributedString *, setAttributedTitle, _attributedTitle, [v copy])
SETTER(NSAttributedString *, setAttributedSubtitle, _attributedSubtitle, [v copy])
SETTER(NSAttributedString *, setLargeAttributedSubtitle, _largeAttributedSubtitle, [v copy])
- (SIMSearchPlace *)simSearchPlace { return (SIMSearchPlace *)_searchPlace.customView; }
- (UIBarButtonItem *)searchBarPlacementBarButtonItem {
  if (!_searchPlace) {
    SIMSearchPlace *p = [[SIMSearchPlace alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
    p.userInteractionEnabled = NO;
    __weak UINavigationItem *me = self;
    p.placed = ^{ [(id)me.simBar simKeyboardChanged]; };
    _searchPlace = [[UIBarButtonItem alloc] initWithCustomView:p];
  }
  return _searchPlace;
}
SETTER(id<UINavigationItemRenameDelegate>, setRenameDelegate, _renameDelegate, v)
SETTER(UIDocumentProperties *, setDocumentProperties, _documentProperties, v)
- (void)setTitleMenuProvider:(UIMenu *(^)(NSArray<UIMenuElement *> *))p { _titleMenuProvider = [p copy]; [self simChanged]; }
SETTER(UIBarButtonItem *, setBackBarButtonItem, _backBarButtonItem, v)
SETTER(BOOL, setHidesBackButton, _hidesBackButton, v)
SETTER(UINavigationItemBackButtonDisplayMode, setBackButtonDisplayMode, _backButtonDisplayMode, v)
SETTER(UIAction *, setBackAction, _backAction, [v copy])
SETTER(BOOL, setLeftItemsSupplementBackButton, _leftItemsSupplementBackButton, v)
SETTER(UINavigationItemLargeTitleDisplayMode, setLargeTitleDisplayMode, _largeTitleDisplayMode, v)
// No setter goes through another, because apps swap these methods for their own.
- (void)simSetLeft:(NSArray *)v { _leadingItemGroups = nil; _leftBarButtonItems = [v copy]; for (UIBarButtonItem *b in v) b.simItem = self; [self simChanged]; }
- (void)setLeftBarButtonItems:(NSArray *)v { [self simSetLeft:v]; }
- (void)setLeftBarButtonItems:(NSArray *)v animated:(BOOL)a { [self simSetLeft:v]; }
// Exchanges the first of several and keeps the others, as in Apple's simulator with iOS 18.0 and 27.2.
static NSArray *WithFirst(NSArray *all, UIBarButtonItem *b) {
  if (!b) return nil;
  return all.count > 1 && ![all containsObject:b] ? [@[ b ] arrayByAddingObjectsFromArray:[all subarrayWithRange:NSMakeRange(1, all.count - 1)]] : @[ b ];
}
- (void)setLeftBarButtonItem:(UIBarButtonItem *)b { [self simSetLeft:WithFirst(_leftBarButtonItems, b)]; }
- (void)setLeftBarButtonItem:(UIBarButtonItem *)b animated:(BOOL)a { [self simSetLeft:WithFirst(_leftBarButtonItems, b)]; }
- (void)simSetRight:(NSArray *)v { _trailingItemGroups = nil; _rightBarButtonItems = [v copy]; for (UIBarButtonItem *b in v) b.simItem = self; [self simChanged]; }
- (void)setRightBarButtonItems:(NSArray *)v { [self simSetRight:v]; }
- (void)setRightBarButtonItems:(NSArray *)v animated:(BOOL)a { [self simSetRight:v]; }
- (void)setRightBarButtonItem:(UIBarButtonItem *)b { [self simSetRight:WithFirst(_rightBarButtonItems, b)]; }
- (void)setRightBarButtonItem:(UIBarButtonItem *)b animated:(BOOL)a { [self simSetRight:WithFirst(_rightBarButtonItems, b)]; }
- (UIBarButtonItem *)leftBarButtonItem { return _leftBarButtonItems.firstObject; }
- (UIBarButtonItem *)rightBarButtonItem { return _rightBarButtonItems.firstObject; }
@end

#pragma mark Bar views

typedef NS_ENUM(NSInteger, SIMBarPlace) { SIMBarPlaceEdge, SIMBarPlaceInner, SIMBarPlaceToolbar };
@interface _UIButtonBarButton : UIControl
@property(nonatomic) SIMBarPlace place;  // on iOS 18
@property(nonatomic, readonly) UILabel *simLabel;
@property(nonatomic, readonly) UIView *simArrow;  // of a back button
@property(nonatomic) UIBarButtonItem *item;  // nil for the back button
@property(nonatomic, copy) void (^tapped)(void);
// On glass, neighbouring image buttons share one capsule. Each then has no glass of its own, but these margins around its image.
@property(nonatomic) CGFloat lead, trail;
@property(nonatomic) BOOL grouped, hidesGlass, apart;
@end
// An app's own view in a navigation bar on glass: in the middle of at least 44 points, with 4 around it, and no taller than 36.
// Next to icons and other such views it shares their glass, 8 points apart. Measured on iOS 27.2.
// In toolbars it has 5 around it, is at least 38 wide, and stands 14 from the next.
@interface _UITAMICAdaptorView : UIView
- (instancetype)initWithItem:(UIBarButtonItem *)item inToolbar:(BOOL)t;
@property(nonatomic) BOOL bare;  // without glass, above the keyboard
@property(nonatomic, readonly) BOOL simHasGlass;  // also when it shares that of others
- (void)simFade:(CGFloat)a;
@property(nonatomic) CGFloat lead, trail;  // as of a button
@property(nonatomic) BOOL grouped;
@property(nonatomic, readonly) BOOL simShares;
- (void)simRefit;
@end
@implementation _UITAMICAdaptorView { UIView *_own; SIMGlassView *_glass; BOOL _shares, _toolbar; CGSize _full, _given; }
- (instancetype)initWithItem:(UIBarButtonItem *)item inToolbar:(BOOL)t {
  if (!(self = [super initWithFrame:CGRectZero])) return nil;
  _toolbar = t;
  // A segmented control has no trough there. Its selected part is a little darker, as on glass of its own.
  if ([item.customView isKindOfClass:[UISegmentedControl class]] && !item.hidesSharedBackground) {
    UISegmentedControl *s = (UISegmentedControl *)item.customView;
    s.simOnGlass = YES;
    s.bounds = CGRectMake(0, 0, s.bounds.size.width, MAX(s.bounds.size.height, 48));  // as high as the bar lets it be
  }
  _own = item.customView; _shares = item.sharesBackground && !item.hidesSharedBackground;
  if (!item.hidesSharedBackground) { _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR]; [self addSubview:_glass]; }
  [self addSubview:_own];
  return self;
}
- (BOOL)simShares { return _shares && !_bare; }
- (BOOL)simHasGlass { return _glass && !_bare; }
- (void)setGrouped:(BOOL)g { _grouped = g; _glass.hidden = g || _bare; [self setNeedsLayout]; }
- (void)setBare:(BOOL)b { if (b == _bare) return; _bare = b; _glass.hidden = b || _grouped; [_own simPaintOnGlass]; [self setNeedsLayout]; }
- (void)simFade:(CGFloat)a { _own.alpha = a; }
// How large the app made it. In a bar without enough room it is smaller for a while.
- (CGSize)simFull {
  if (!CGSizeEqualToSize(_own.bounds.size, _given)) _full = _own.bounds.size;
  return _full;
}
- (CGFloat)simEdge { return !self.simHasGlass ? 0 : _toolbar ? 5 : 4; }
// A button next to another has 15 points at that side and 11 at the end of the glass; here they only say where others are.
- (CGFloat)simBefore { return _grouped && _lead == 15 ? _toolbar ? 2 : 4 : 0; }
- (CGFloat)simAfter { return _grouped && _trail == 15 ? _toolbar ? 2 : 4 : 0; }
- (CGSize)sizeThatFits:(CGSize)s { 
  const CGFloat e = self.simEdge, high = _toolbar ? 48 : 44;
  return CGSizeMake(MAX(e > 0 ? high : 0, SIMCeilToPixel(self.simFull.width + 2 * e)) + self.simBefore + self.simAfter, high);
}
// One with constraints follows what it holds, such as a label with a new text.
- (void)simRefit {
  if (_own.superview != self || _own.translatesAutoresizingMaskIntoConstraints) return;
  const CGSize s = [_own systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
  if (s.width <= 0 || s.height <= 0 || fabs(s.width - _own.bounds.size.width) + fabs(s.height - _own.bounds.size.height) < 0.01) return;
  _own.bounds = (CGRect){CGPointZero, s};
  [self.superview setNeedsLayout]; [self setNeedsLayout];
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUITAMICAdaptorView]; }]; }
- (void)simPlaceUITAMICAdaptorView {
  [super layoutSubviews];
  const CGFloat w = self.bounds.size.width, h = self.bounds.size.height, before = self.simBefore, room = w - before - self.simAfter, e = self.simEdge;
  _glass.frame = self.bounds;
  const CGSize full = self.simFull, s = CGSizeMake(MIN(full.width, MAX(0, room - 2 * e)), _bare ? full.height : MIN(full.height, h - 2 * (_toolbar ? 5 : 4)));
  const CGRect f = CGRectMake(before + (room - s.width) / 2, (h - s.height) / 2, s.width, s.height);
  if (!CGRectEqualToRect(f, _own.frame) && _own.superview == self) _own.frame = f;
  _given = _own.bounds.size;
}
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self || v == _glass ? nil : v; }
@end
BOOL SIMIsOnBarGlass(UIView *v) { return [v isKindOfClass:[_UITAMICAdaptorView class]] && ((_UITAMICAdaptorView *)v).simHasGlass; }
static BOOL IsAdaptor(UIView *v) { return [v isKindOfClass:[_UITAMICAdaptorView class]]; }
// A fixed or flexible space on glass: ends the capsule of the buttons before it.
@interface _UIBarButtonSpace : UIView
@end
@implementation _UIBarButtonSpace
@end
UIView *SIMViewOfBarItem(UIView *root, UIBarButtonItem *item) {
  if (item.customView.window) return item.customView;
  if ([root isKindOfClass:[_UIButtonBarButton class]] && ((_UIButtonBarButton *)root).item == item) return root;
  if ([root.layer.name hasPrefix:@"SIMBarItem "] && [root.layer.name substringFromIndex:12].longLongValue == (long long)item.hash) return root;  // PencilKit's tools
  for (UIView *v in root.subviews) { UIView *f = SIMViewOfBarItem(v, item); if (f) return f; }
  return nil;
}
@implementation _UIButtonBarButton { UIView *_dot; UILabel *_count; _UIContextMenuContainerView *_shownMenu; UILabel *_label; UIImageView *_image; UIView *_plate; SIMGlassView *_glass; BOOL _back; }
- (instancetype)initWithItem:(UIBarButtonItem *)item title:(NSString *)title image:(UIImage *)image back:(BOOL)back {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = item; _back = back;
    BOOL done = item.style == UIBarButtonItemStyleDone;
    if (item.tintColor) self.tintColor = item.tintColor;
    if (Glass()) {
      _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
      [self addSubview:_glass];
    }
    if (image) {
      _image = [[UIImageView alloc] initWithImage:SIMTinted(image)];
      _image.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:back ? UIImageSymbolWeightSemibold : done ? UIImageSymbolWeightSemibold : UIImageSymbolWeightMedium scale:UIImageSymbolScaleLarge];
      _image.contentMode = UIViewContentModeCenter;
      [self addSubview:_image];
    }
    if (item.simClose && !Glass()) {  // the round gray button, never in the tint color. Measured on iOS 18.0
      _plate = [UIView new];
      _plate.backgroundColor = UIColor.tertiarySystemFillColor; _plate.layer.cornerRadius = 15; _plate.userInteractionEnabled = NO;
      [self insertSubview:_plate atIndex:0];
      _image.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightHeavy];
    }
    if (title.length && (!image || (back && !Glass()))) {
      _label = [UILabel new];
      _label.text = title;
      _label.font = [UIFont systemFontOfSize:17 weight:done ? UIFontWeightSemibold : Glass() ? UIFontWeightMedium : UIFontWeightRegular];
      _label.isAccessibilityElement = NO;
      [self addSubview:_label];
    }
    if (item.badge) {
      _dot = [UIView new];
      _dot.backgroundColor = item.badge.backgroundColor ?: UIColor.systemRedColor;
      _dot.userInteractionEnabled = NO;
      _count = [UILabel new];
      _count.text = item.badge.stringValue;
      _count.font = item.badge.font ?: [UIFont systemFontOfSize:13];
      _count.textColor = item.badge.foregroundColor ?: UIColor.whiteColor;
      _count.isAccessibilityElement = NO;
      [_dot addSubview:_count];
      [self addSubview:_dot];
      if (item.badge.stringValue) self.accessibilityValue = item.badge.stringValue;
    }
    self.enabled = item ? item.enabled : YES;
    self.accessibilityIdentifier = item.accessibilityIdentifier ?: (back && Glass() ? @"BackButton" : nil);
    self.accessibilityLabel = item.accessibilityLabel ?: (title.length ? title : SIMSpokenSymbol(image) ?: title);
    [self addTarget:self action:@selector(simTap:event:) forControlEvents:UIControlEventTouchUpInside];
    if (item.menu && !self.simMenuFirst) [self addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simHeld:)]];
    [self simStateChanged];
  }
  return self;
}
- (BOOL)simBack { return _back; }
- (BOOL)simDone { return _item.style == UIBarButtonItemStyleDone; }
- (BOOL)simIsSymbol { return _image && !_label && !_back; }
- (UILabel *)simLabel { return _label; }
- (UIView *)simArrow { return _back ? _image : nil; }
// A back button shows the title before, or "Back" when that doesn't fit beside this page's title, or only its arrow.
- (void)simFit:(CGFloat)space {
  if (!_back || !_label) return;
  NSString *back = @"Back";
  for (NSString *t in @[ self.accessibilityLabel ?: back, back, @"" ]) {
    _label.text = t;
    if ([self sizeThatFits:CGSizeZero].width <= space) break;
  }
  [self setNeedsLayout];
}
- (BOOL)simShares { return !_apart && _image && !_label && !_back && _item.style != UIBarButtonItemStyleDone && _item.sharesBackground && !_item.hidesSharedBackground; }
- (void)setGrouped:(BOOL)g { _grouped = g; _glass.hidden = g || _hidesGlass || _item.hidesSharedBackground; }
- (void)setHidesGlass:(BOOL)h { _hidesGlass = h; _glass.hidden = h || _grouped || _item.hidesSharedBackground; }
// The title and the image, which fade by themselves: glass can't.
- (void)simFade:(CGFloat)a { _label.alpha = _image.alpha = a; }
- (void)simOpenMenu {
  if (_shownMenu) return;
  __weak _UIButtonBarButton *me = self;
  UIBarButtonItem *item = _item;
  _shownMenu = SIMShowMenu(item.menu, self, CGRectZero, YES, ^(UIAction *a) { [a simPerformFrom:item]; }, ^{ [me simMenuClosed]; });
  [self simStateChanged];
}
- (void)simMenuClosed { _shownMenu = nil; [self simStateChanged]; }
- (BOOL)simMenuFirst { return _item.menu && !_item.primaryAction && !_item.action; }
- (void)simHeld:(UIGestureRecognizer *)g {
  if (g.state == UIGestureRecognizerStateBegan) [self simOpenMenu];
  else [_shownMenu trackTo:[g locationInView:nil] ended:g.state == UIGestureRecognizerStateEnded];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  if (self.simMenuFirst) { [self simOpenMenu]; [_shownMenu trackTo:[t locationInView:nil] ended:NO]; }
  return [super beginTrackingWithTouch:t withEvent:e];
}
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [_shownMenu trackTo:[t locationInView:nil] ended:NO]; return [super continueTrackingWithTouch:t withEvent:e]; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [_shownMenu trackTo:[t locationInView:nil] ended:YES]; [super endTrackingWithTouch:t withEvent:e]; }
- (void)simTap:(id)s event:(UIEvent *)e {
  if (_tapped) { _tapped(); return; }
  if (_item.primaryAction) [_item.primaryAction simPerformFrom:_item];
  else if (_item.action) {
    // Without a target, the action goes up from the first responder, and then from here: the item itself is no responder.
    id to = _item.target ?: [UIApplication.sharedApplication.simFirstResponder targetForAction:_item.action withSender:_item] ?: [self targetForAction:_item.action withSender:_item];
    [UIApplication.sharedApplication sendAction:_item.action to:to from:_item forEvent:e];
  }
}
- (void)didMoveToSuperview { [super didMoveToSuperview]; [self simStateChanged]; }
- (void)tintColorDidChange { [self simStateChanged]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simStateChanged]; }
- (void)simStateChanged {
  [super simStateChanged];
  BOOL done = _item.style == UIBarButtonItemStyleDone;
  UIColor *c = !self.enabled ? UIColor.tertiaryLabelColor : !Glass() ? self.tintColor : done ? SIMLabelOnTintInBar(self.tintColor, self.traitCollection) : _item.tintColor ?: UIColor.labelColor;
  if (_glass && done) _glass.glassTint = self.enabled ? self.tintColor : SIMOffOnGlass(self.tintColor, self.traitCollection);
  _label.textColor = c;
  _image.tintColor = _plate && self.enabled ? UIColor.secondaryLabelColor : c;
  if (Glass() && SIMIsPad()) _image.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;  // stays black behind a sheet
  if (_label && self.superview) {
    UIControlState s = !self.enabled ? UIControlStateDisabled : self.highlighted ? UIControlStateHighlighted : UIControlStateNormal;
    UIView *bar = self.superview;
    while (bar && ![bar respondsToSelector:@selector(simButtonAttributes:done:back:)]) bar = bar.superview;
    NSMutableDictionary *a = [NSMutableDictionary dictionaryWithDictionary:[(id<SIMButtonBar>)bar simButtonAttributes:s done:done back:_back] ?: @{}];
    [a addEntriesFromDictionary:[_item ?: [UIBarButtonItem new] simTitleAttributesFor:s in:self.superview] ?: @{}];
    UIFont *font = a[NSFontAttributeName];
    if (font && ![font isEqual:_label.font]) { _label.font = font; [self.superview setNeedsLayout]; [self setNeedsLayout]; }
    if (a[NSForegroundColorAttributeName]) _label.textColor = a[NSForegroundColorAttributeName];
  }
  _label.alpha = _image.alpha = _plate.alpha = self.highlighted || _shownMenu ? 0.3 : 1;
}
- (CGSize)sizeThatFits:(CGSize)s {
  CGFloat w = _label.intrinsicContentSize.width + (_image ? _image.intrinsicContentSize.width : 0);
  if (!_label) w = _image ? _image.intrinsicContentSize.width : 0;
  if (_grouped) return CGSizeMake((_label || !SIMIsPad() ? w : MAX(w, 22)) + _lead + _trail, 44);  // 22 measured on iOS 27.2
  if (_apart) return CGSizeMake(44, 44);
  if (_plate) return CGSizeMake(43, 44);
  if (Glass()) return CGSizeMake(MAX(44, SIMCeilToPixel(w + (_label ? 32 : SIMIsPad() ? 14 : 12))), 44);
  // Measured on iOS 18.0: only the outermost button reaches 8 points further out, and in a toolbar each has room at both sides.
  if (_place != SIMBarPlaceEdge && !_back) return CGSizeMake(_label ? w + (_place == SIMBarPlaceToolbar ? 16 : 0) : _place == SIMBarPlaceToolbar ? MAX(44, SIMCeilToPixel(w + 20)) : SIMCeilToPixel(w + 21), 44);
  if (_image && !_label && !_back) return CGSizeMake(SIMCeilToPixel(w + 18), 44);
  return CGSizeMake(_back ? (_label ? 31 + _label.intrinsicContentSize.width : 31) : w + 8, 44);
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIButtonBarButton]; }]; }
- (void)simPlaceUIButtonBarButton {
  [super layoutSubviews];
  [self simPlaceContent];
  if (!_dot) return;
  // At the top right of the picture or title. Size and place are from memory.
  UIView *on = _image ?: _label;
  CGSize i = on.intrinsicContentSize, t = _count.intrinsicContentSize;
  CGFloat tall = _count.text.length ? MAX(18, SIMCeilToPixel(t.height + 2)) : 10, wide = _count.text.length ? MAX(tall, SIMCeilToPixel(t.width + 10)) : 10;
  _dot.frame = CGRectMake(CGRectGetMidX(on.frame) + i.width / 2 - wide / 2 + 2, MAX(1, 22 - i.height / 2 - tall / 2), wide, tall);
  _dot.layer.cornerRadius = tall / 2;
  _count.frame = CGRectMake((wide - t.width) / 2, (tall - t.height) / 2, t.width, t.height);
}
/// The symbol or title without the room around it, where popovers point on iOS 18.
- (CGRect)simInk {
  UIView *v = _image ?: _label;
  if (!v) return self.bounds;
  CGSize i = v.intrinsicContentSize;
  return CGRectMake(CGRectGetMidX(v.frame) - i.width / 2, CGRectGetMidY(v.frame) - i.height / 2, i.width, i.height);
}
- (void)simPlaceContent {
  CGRect b = self.bounds;
  _glass.frame = b;
  CGSize i = _image ? _image.intrinsicContentSize : CGSizeZero, t = _label.intrinsicContentSize;
  if (_label && _image) {  // the iOS 18 back button
    _image.frame = CGRectMake(6.5, 0, i.width, b.size.height);
    CGFloat x = 31;
    _label.frame = CGRectMake(x, (b.size.height - t.height) / 2, MAX(0, b.size.width - x), t.height);
  } else if (_plate) { _plate.frame = CGRectMake(8, 23.0 / 3, 30, 30); _image.frame = _plate.frame; }
  else if (_image) _image.frame = _grouped && b.size.height <= 50 /* not in a bar at the side */ ? CGRectMake(_lead, 0, SIMIsPad() ? b.size.width - _lead - _trail : i.width, b.size.height) : UIEdgeInsetsInsetRect(b, _back ? UIEdgeInsetsZero : _item.imageInsets);
  // iOS 18 keeps the title against the side facing the middle of the bar.
  else _label.frame = CGRectMake(Glass() || _place != SIMBarPlaceEdge ? (b.size.width - t.width) / 2 : [self.superview simAcross:CGRectGetMidX(self.frame)] > self.superview.bounds.size.width / 2 ? (b.size.width - t.width < 5 ? MAX(0, (b.size.width - t.width) / 2) : 0) : b.size.width - t.width, (b.size.height - t.height) / 2, t.width, t.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
@end
@interface _UINavigationBarTitle : UILabel
@end
@implementation _UINavigationBarTitle
- (NSString *)simAccessibilityRole { return @"heading"; }
@end
// Lies over a title that has a menu, and draws the arrow after it.
@interface _UINavigationBarTitleControl : UIControl
@property(nonatomic, copy) UIMenu *(^menu)(void);
@property(nonatomic) CGFloat text;  // the title's width
@end
@implementation _UINavigationBarTitleControl { UIView *_arrow; _UIContextMenuContainerView *_shown; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _arrow = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 18, 18)];
    _arrow.userInteractionEnabled = NO;
    _arrow.backgroundColor = UIColor.tertiarySystemFillColor; _arrow.layer.cornerRadius = 9;
    UIImageView *v = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.down"]];
    v.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:9 weight:UIImageSymbolWeightBold];
    v.tintColor = UIColor.secondaryLabelColor;
    [v sizeToFit];
    v.center = CGPointMake(9, 9.5);
    [_arrow addSubview:v];
    [self addSubview:_arrow];
  }
  return self;
}
- (void)setText:(CGFloat)w { _text = w; [self setNeedsLayout]; }
- (void)layoutSubviews { [self simMirrored:^{ self->_arrow.center = CGPointMake(self->_text + 5 + self->_arrow.bounds.size.width / 2, self.bounds.size.height / 2); }]; }
- (void)simOpen {
  if (_shown) return;
  UIMenu *m = _menu ? _menu() : nil;
  if (!m.children.count) return;
  __weak _UINavigationBarTitleControl *me = self;
  _shown = SIMShowMenu(m, self, CGRectZero, NO, ^(UIAction *a) { [a simPerformFrom:me]; }, ^{ __strong _UINavigationBarTitleControl *c = me; if (c) c->_shown = nil; });
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [self simOpen]; [_shown trackTo:[t locationInView:nil] ended:NO]; return [super beginTrackingWithTouch:t withEvent:e]; }
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [_shown trackTo:[t locationInView:nil] ended:NO]; return [super continueTrackingWithTouch:t withEvent:e]; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [_shown trackTo:[t locationInView:nil] ended:YES]; [super endTrackingWithTouch:t withEvent:e]; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
@end
@implementation UIDocumentProperties { @package NSURL *_url; }
- (instancetype)initWithURL:(NSURL *)u { if ((self = [super init])) _url = u; return self; }
@end
static const CGFloat kTitleArrow = 24;
@interface _UIBarBackground : UIView
@end
@implementation _UIBarBackground
@end
// Buttons next to each other that share one piece of glass, from left to right. An app's own views have the same properties.
static BOOL PadToolbar(void) { return SIMIsPad() && Glass(); }
static NSArray<NSArray<_UIButtonBarButton *> *> *ButtonRuns(NSArray<UIView *> *views, CGFloat side) {
  NSMutableArray *runs = [NSMutableArray new], *run = [NSMutableArray new];
  void (^end)(void) = ^{
    if (run.count > 1) {
      for (_UIButtonBarButton *b in run) {
        b.grouped = YES;
        b.lead = b == run.firstObject ? side : 15;
        b.trail = b == run.lastObject ? side : 15;
      }
      [runs addObject:[run copy]];
    }
    [run removeAllObjects];
  };
  for (UIView *v in views) {
    if (([v isKindOfClass:[_UIButtonBarButton class]] || IsAdaptor(v)) && [(_UIButtonBarButton *)v simShares]) [run addObject:v];
    else end();
  }
  end();
  return runs;
}
static BOOL IsSymbol(UIView *v) { return [v isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)v simIsSymbol]; }
// The parts that belong to one navigation item; a push cross-fades two of them.
@interface _UINavigationBarContentView : UIView
@end
static const CGFloat kLargeSubDrop = 115 / 3.0;
static CGSize SubSize(UIView *v, CGFloat room) {
  CGSize s = [v isKindOfClass:[UILabel class]] ? v.intrinsicContentSize : v.bounds.size;
  if (CGSizeEqualToSize(s, CGSizeZero)) s = [v sizeThatFits:CGSizeMake(room, 44)];
  return CGSizeMake(MIN(s.width, room), s.height);
}
/// The size that an app gave its title view. A bar that is too narrow for a while makes the view smaller, which must not stay.
static char kFitted;
static CGSize TitleViewSize(UIView *v) {
  NSArray<NSValue *> *f = objc_getAssociatedObject(v, &kFitted);
  CGSize s = f && CGSizeEqualToSize(f[1].CGSizeValue, v.bounds.size) ? f[0].CGSizeValue : v.bounds.size;
  // One without a size of its own gets what its text or its constraints ask for.
  if (!v.translatesAutoresizingMaskIntoConstraints || CGSizeEqualToSize(s, CGSizeZero)) {
    CGSize t = [v systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
    if (t.width <= 0 || t.height <= 0) t = [v sizeThatFits:CGSizeMake(CGFLOAT_MAX, 44)];
    if (t.width > 0 && t.height > 0) return CGSizeMake(t.width, MIN(t.height, 44));
  }
  return s;
}
static UIMenuElement *MenuElement(UIBarButtonItem *b);
@implementation _UINavigationBarContentView {
  @package
  UILabel *_title, *_large;
  UIView *_sub, *_largeSub;  // the small text under each
  BOOL _ownSub, _ownLargeSub;  // the app's views, which keep their looks
  UIView *_largeClip, *_titleView;
  _UINavigationBarTitleControl *_opener;
  UITextField *_rename;
  NSArray<UIView *> *_lefts, *_rights;
  CGFloat _margin, _row, _titleRow, _taken;  // `_taken` by a search field at the end
  NSArray<UIView *> *_middles;
  NSArray *_room;  // what the buttons beside an iPad's tabs were chosen for
  BOOL _close, _symbolEnds;  // buttons without the usual gaps, and a search symbol as the last one
  SIMGlassView *_titleGlass;
  int _panel;
  BOOL _leads;  // the title comes first, not in the middle
  BOOL _placing;
  NSArray<UIView *> *_side;  // the buttons in the bar at the side of a folding iPhone, from the top
  NSArray<UIView *> *_dropped;  // those without room there, in the menu of `_dots`
  _UIButtonBarButton *_dots;
  NSMutableArray<NSArray<_UIButtonBarButton *> *> *_groups;  // from left to right
  NSMutableArray<SIMGlassView *> *_groupGlass;
}
// Measured on iOS 27.2 with test-apps/14-glass-uikit: 32 points between two images, 12.33 at the ends. On an iPad 30 and 11.
- (void)simGroup:(NSArray<UIView *> *)views {
  for (NSArray *run in ButtonRuns(views, 11)) {
    if (!_groups) { _groups = [NSMutableArray new]; _groupGlass = [NSMutableArray new]; }
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    [self addSubview:g];
    [_groups addObject:run];
    [_groupGlass addObject:g];
  }
}
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self || v == _largeClip ? nil : v; }
- (void)simPartChanged:(UIView *)v {
  if (_placing) return;
  if (v == _titleView) [self setNeedsLayout];
  else if (IsAdaptor(v)) [(_UITAMICAdaptorView *)v simRefit];
}
- (void)layoutSubviews { _placing = YES; [self simMirrored:^{ [self simPlaceUINavigationBarContentView]; }]; _placing = NO; }
// Buttons with symbols go to the bar at the side. Those with text and an app's own views stay, and the title is at the start.
- (void)simPlaceUINavigationBarContentView {
  NSArray *lefts = _lefts, *rights = _rights;
  UIView *bar = self.superview;
  for (UIView *v in _dropped) v.hidden = NO;
  _side = nil;
  _dots.hidden = YES;
  if (!Glass() || !SIMHasVerticalBar() || !self.window || bar.safeAreaInsets.right < kSideArea - 1 || [self convertPoint:CGPointZero toView:nil].y > 40) { [self simPlaceRow]; return; }
  // A piece of glass goes as a whole.
  BOOL (^moves)(UIView *) = ^BOOL(UIView *v) {
    for (NSArray *g in self->_groups) if ([g containsObject:v]) { for (UIView *o in g) if (!IsSymbol(o)) return NO; return YES; }
    return IsSymbol(v) || ([v isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)v simBack]);
  };
  NSMutableArray<UIView *> *side = [NSMutableArray new], *l = [NSMutableArray new], *r = [NSMutableArray new], *prominent = [NSMutableArray new], *others = [NSMutableArray new];
  for (UIView *v in lefts) [moves(v) ? side : l addObject:v];
  for (UIView *v in rights) if (!moves(v)) [r addObject:v];
  for (UIView *v in rights.reverseObjectEnumerator) if (moves(v)) [((_UIButtonBarButton *)v).simDone ? prominent : others addObject:v];
  [side addObjectsFromArray:prominent]; [side addObjectsFromArray:others];
  const BOOL leads = _leads; const CGFloat margin = _margin;
  _lefts = l; _rights = r; _leads = YES; _margin = 20;
  [self simPlaceRow];
  _lefts = lefts; _rights = rights; _leads = leads; _margin = margin;
  NSArray *(^groupOf)(UIView *) = ^NSArray *(UIView *v) { for (NSArray *g in self->_groups) if ([g containsObject:v]) return g; return nil; };
  const CGFloat top = SIMSideTop(), room = self.window.bounds.size.height - kSideBottom - top - SIMSideTabsHeight(self);
  CGFloat (^height)(NSUInteger) = ^CGFloat(NSUInteger n) {  // of the first n, and the three dots after them if there are more
    CGFloat y = -kSideGap;
    NSArray *last = nil;
    for (NSUInteger i = 0; i < n; i++) { NSArray *g = groupOf(side[i]); y += g && g == last ? kSideStep : kSideSize + kSideGap; last = g; }
    return n == side.count ? y : y + (last ? kSideStep : kSideSize + kSideGap);
  };
  NSUInteger fits = side.count;
  while (fits > 1 && height(fits) > room) fits--;
  NSArray<UIView *> *dropped = [side subarrayWithRange:NSMakeRange(fits, side.count - fits)];
  if (dropped.count) {
    if (!_dots || ![dropped isEqual:_dropped]) {
      [_dots removeFromSuperview];
      NSMutableArray *rows = [NSMutableArray new];
      for (UIView *v in dropped) if (((_UIButtonBarButton *)v).item) [rows addObject:MenuElement(((_UIButtonBarButton *)v).item)];
      UIBarButtonItem *o = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis"] style:UIBarButtonItemStylePlain target:nil action:nil];
      o.accessibilityLabel = @"More";
      o.menu = [UIMenu menuWithChildren:rows];
      _dots = [[_UIButtonBarButton alloc] initWithItem:o title:nil image:o.image back:NO];
      [self addSubview:_dots];
    }
    _dots.hidden = NO;
    for (UIView *v in dropped) v.hidden = YES;
    [side removeObjectsInRange:NSMakeRange(fits, side.count - fits)];
  }
  _dropped = dropped;
  _side = dropped.count ? [side arrayByAddingObject:_dots] : side;
  for (NSUInteger i = 0; i < _groups.count; i++) _groupGlass[i].hidden = [dropped containsObject:_groups[i].firstObject];
  const CGFloat w = self.bounds.size.width, x = self.simRTL ? kSideMiddle - kSideArea - kSideSize / 2 : w + kSideArea - kSideMiddle - kSideSize / 2;
  __block CGFloat y = SIMSideTop() - [self convertPoint:CGPointZero toView:nil].y;
  for (UIView *v in side) {
    NSUInteger at = [_groups indexOfObjectPassingTest:^BOOL(NSArray *g, NSUInteger i, BOOL *stop) { return [g containsObject:v]; }];
    if (at == NSNotFound || !_groups.count) { v.frame = CGRectMake(x, y, kSideSize, kSideSize); y += kSideSize + kSideGap; continue; }
    NSArray *g = _groups[at];
    NSUInteger shown = 0;
    for (UIView *o in g) if (!o.hidden) shown++;
    const BOOL dots = dropped.count && v == side.lastObject;
    const CGFloat tall = kSideStep * (shown + dots) - (kSideStep - kSideSize);
    const NSUInteger i = [g indexOfObjectIdenticalTo:v];
    v.frame = CGRectMake(x, y + kSideStep * i - (kSideStep - kSideSize) / 2, kSideSize, kSideStep);
    if (dots) { _dots.grouped = YES; _dots.frame = CGRectOffset(v.frame, 0, kSideStep); }
    if (v == g.lastObject || dots) { _groupGlass[at].frame = CGRectMake(x, y, kSideSize, tall); y += tall + kSideGap; }
  }
  if (dropped.count && !groupOf(side.lastObject)) { _dots.grouped = NO; _dots.frame = CGRectMake(x, y, kSideSize, kSideSize); }
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e {
  for (UIView *v in _side) if (CGRectContainsPoint(v.frame, p)) return YES;
  return [super pointInside:p withEvent:e];
}
- (void)simPlaceRow {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = BarHeight(), m = _margin ?: SIMSideMargin(w), gap = Glass() ? 12 : 0, between = !Glass() ? 8 : 0 /* symbols */, l = Glass() ? (_panel == 2 ? 16 : BarSide(w)) : m - 8, r = l;
  // The buttons of a window that doesn't fill the screen come first.
  if (SIMHasWindowButtons()) { CGPoint at = [self convertPoint:CGPointZero toView:nil]; if (at.y < 40 && (at.x < 1 || self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft)) l = 78; }
  if (!Glass() && [_lefts.firstObject isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)_lefts.firstObject simBack]) l = 0;
  // A button has its margin in it, a view of the app's own has none.
  if (!Glass()) {
    if (_lefts.count && ![_lefts.firstObject isKindOfClass:[_UIButtonBarButton class]] && l == m - 8) l = m;
    if (_rights.count && ![_rights.firstObject isKindOfClass:[_UIButtonBarButton class]]) r = m;
  }
  if (_taken > 0) r = Glass() ? BarSide(w) + _taken + gap : m + _taken + kInlineGap;
  if (l == 0) {
    CGFloat rest = _large ? 0 : _titleView ? TitleViewSize(_titleView).width : _title.intrinsicContentSize.width;
    if (rest > 0) rest += 8;
    for (UIView *v in _rights) rest += [v isKindOfClass:[_UIButtonBarButton class]] ? [v sizeThatFits:CGSizeZero].width : v.bounds.size.width;
    [(_UIButtonBarButton *)_lefts.firstObject simFit:MIN(w / 2, w - r - rest)];
  }
  // Measured on iOS 18.0: items are 8 points apart, and an app's own view is no taller than the bar.
  const BOOL spaced = !Glass() && !_leads && !SIMIsPad();
  CGFloat most = w / 2;
  if (spaced) { gap = 8; between = 0; }
  for (UIView *v in _lefts) {
    BOOL button = [v isKindOfClass:[_UIButtonBarButton class]];
    if (button) ((_UIButtonBarButton *)v).place = !spaced || v == _lefts.firstObject ? SIMBarPlaceEdge : SIMBarPlaceInner;
    CGSize s = button || IsAdaptor(v) ? [v sizeThatFits:CGSizeMake(w / 2, 44)] : v.bounds.size;
    // On iOS 27.2 an app's own view may take nearly all the room, and leaves "T..." of the title.
    if (IsAdaptor(v)) { most = w - l - r - gap - 30; for (UIView *o in _rights) most -= [o sizeThatFits:CGSizeZero].width + ([self simJoined:o rights:YES] ? 0 : gap); most = MAX(most, w / 2); } else most = w / 2;
    s.width = MIN(s.width, most);
    if (spaced) s.height = MIN(s.height, h);
    v.frame = CGRectMake(l, Glass() ? 0 : (h - s.height) / 2, s.width, s.height);
    l += s.width + ([self simJoined:v rights:NO] ? 0 : gap) + (!_close && IsSymbol(v) ? between : 0);
  }
  CGFloat apart = _leads && !Glass() ? kInlineGap : 0;
  for (UIView *v in _rights) {
    BOOL button = [v isKindOfClass:[_UIButtonBarButton class]];
    if (button) ((_UIButtonBarButton *)v).place = !spaced || v == _rights.firstObject ? SIMBarPlaceEdge : SIMBarPlaceInner;
    CGSize s = button || IsAdaptor(v) ? [v sizeThatFits:CGSizeZero] : v.bounds.size;
    if (spaced) s.height = MIN(s.height, h);
    if (apart > 0) s.width = MAX(s.width, 47);
    const BOOL symbol = _symbolEnds && !Glass() && v == _rights.firstObject;  // it is further from the edge
    if (symbol) { r += 8; s.width = 48; }
    // iOS 18: a title beside a symbol has less room of its own. Measured with one title.
    const BOOL beside = !Glass() && [v isKindOfClass:[_UIButtonBarButton class]] && !IsSymbol(v) && v != _rights.firstObject && IsSymbol(_rights[[_rights indexOfObjectIdenticalTo:v] - 1]);
    if (beside) s.width += spaced ? 3 : -5;
    v.frame = CGRectMake(w - r - s.width, Glass() ? 0 : (h - s.height) / 2, s.width, s.height);
    r += s.width + ([self simJoined:v rights:YES] ? 0 : gap) + (apart ?: IsSymbol(v) || beside ? between : 0);
  }
  if (spaced) { if (_lefts.count) l -= gap; if (_rights.count) r -= gap; }
  if (_middles.count) {  // in the middle, or as far from it as the buttons after them ask for
    CGFloat (^after)(UIView *) = ^CGFloat(UIView *v) { return !Glass() ? kInlineGap : [self simJoined:v rights:NO] ? 0 : gap; };
    CGFloat all = -after(_middles.lastObject);
    for (UIView *v in _middles) all += [self simMiddle:v].width + after(v);
    CGFloat at = MIN((w - all) / 2, w - r + apart - 6 - all);
    for (UIView *v in _middles) { CGSize s = [self simMiddle:v]; v.frame = CGRectMake(at, Glass() ? 0 : (h - s.height) / 2, s.width, s.height); at += s.width + after(v); }
  }
  for (NSUInteger i = 0; i < _groups.count; i++) _groupGlass[i].frame = CGRectUnion(_groups[i].firstObject.frame, _groups[i].lastObject.frame);
  // Centred, unless a button is in the way.
  CGSize given = _titleView ? TitleViewSize(_titleView) : _title.intrinsicContentSize, t = given;
  NSArray<NSValue *> *was = _titleView ? objc_getAssociatedObject(_titleView, &kFitted) : nil;
  const BOOL unsized = CGSizeEqualToSize(was && CGSizeEqualToSize(was[1].CGSizeValue, _titleView.bounds.size) ? was[0].CGSizeValue : _titleView.bounds.size, CGSizeZero);
  // iOS 18 cuts it to the bar's height, measured. On 27.2 it may be higher.
  if (!Glass() && _titleView && _titleRow <= 0) t.height = MIN(t.height, h);
  CGFloat arrow = _opener ? kTitleArrow : 0;
  t.width += arrow;
  CGSize u = _sub ? SubSize(_sub, MAX(0, w - l - r - 8)) : CGSizeZero;
  CGFloat own = t.width;
  t.width = MAX(t.width, u.width);  // the two are placed as one
  // Less than a point too wide for the middle, it moves over by that.
  const CGFloat left = MAX(0, l - (w - t.width) / 2), right = MAX(0, (w + t.width) / 2 - w + r);
  BOOL blocked = Glass() && !_titleView && left + right >= 1;
  if (_titleRow > 0) { l = r = m; blocked = NO; }
  // iOS 27 lets a title that can't be centred come close to the buttons: 12 at its start, measured. The 8 at its end are a guess.
  if (spaced) { l += !_lefts.count ? 8 : [_lefts.firstObject isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)_lefts.firstObject simBack] ? 4 : 6; r += _rights.count ? 6 : 8; }
  else if (blocked && !_leads && _lefts.count && _rights.count) r -= 4;
  else if (!Glass() || !_titleView || SIMIsPad()) { l += 4; r += 4; }  // an app's own title view reaches the gap beside the buttons
  t.width = MIN(t.width, MAX(0, w - l - r)); own = MIN(own, t.width);
  CGFloat x = MIN(MAX((w - t.width) / 2, l), w - r - t.width), k = UIScreen.mainScreen.scale;
  // iOS 27 moves a title that can't be centred to the leading side.
  if (blocked) x = _lefts.count ? l : m;
  else if (Glass() && !_titleView && left + right > 0) x = (w - t.width) / 2 + left - right;
  if (_leads) { x = _lefts.count || l > 77 ? l : _panel ? 16 : m; blocked = YES; }
  CGRect place = CGRectMake(round((x + (blocked ? 0 : (t.width - own) / 2)) * k) / k, floor(((Glass() ? 44 : h) - t.height - u.height) / 2 * k) / k, own, t.height);
  if (_titleRow > 0) place.origin.y = _row - _titleRow + (_titleView ? floor((Glass() ? 22 : 13.5) * k - t.height * k / 2) / k : Glass() ? floor((44 - t.height - u.height) / 2 * k) / k : 3.5);
  _sub.frame = CGRectMake(PxRound(x + (blocked ? 0 : (t.width - u.width) / 2)), CGRectGetMaxY(place), MIN(u.width, t.width), u.height);
  if (_rename) { CGFloat fw = MIN(MAX(0, w - 2 * MAX(l, r)), 280); _rename.frame = CGRectMake(PxRound((w - fw) / 2), PxRound(((Glass() ? 44 : h) - 30) / 2), fw, 30); }
  if (!_titleView && [self.superview isKindOfClass:[UINavigationBar class]]) place.origin.y += [(UINavigationBar *)self.superview titleVerticalPositionAdjustmentForBarMetrics:UIBarMetricsDefault];
  (_titleView ?: _title).frame = CGRectMake(place.origin.x, place.origin.y, MAX(0, own - arrow), t.height);
  _titleGlass.frame = _titleView.frame;
  if (_titleView) objc_setAssociatedObject(_titleView, &kFitted, @[ [NSValue valueWithCGSize:unsized ? CGSizeZero : given], [NSValue valueWithCGSize:_titleView.bounds.size] ], OBJC_ASSOCIATION_RETAIN);
  CGFloat row = MAX(h, _row), shown = self.bounds.size.height - row;
  _largeClip.frame = CGRectMake(0, row, w, MAX(0, shown));
  CGSize g = _large.intrinsicContentSize;
  CGSize gu = _largeSub ? SubSize(_largeSub, w - 2 * m) : CGSizeZero;
  _large.frame = CGRectMake(m, shown - LargeBottom() - g.height - gu.height, MIN(g.width, w - 2 * m), g.height);
  if (_largeSub) {
    // Measured on iOS 27.2 in SwiftUI: 38.33 points from one top to the other. An app's own view is in the middle and has less room under it.
    CGFloat y = shown - (_ownLargeSub ? 8 : 13) - gu.height;
    _largeSub.frame = CGRectMake(_ownLargeSub ? PxRound((w - gu.width) / 2) : m, y, gu.width, gu.height);
    CGRect f = _large.frame; f.origin.y = y - kLargeSubDrop; _large.frame = f;
  }
  if (_opener) {
    // On the title that shows.
    if (_large && _title.alpha == 0) {
      g.width = MIN(g.width, w - 2 * m - arrow);
      CGRect f = _large.frame; f.size.width = g.width; _large.frame = f;
      place = CGRectMake(m, row + f.origin.y, g.width + arrow, g.height);
    }
    _opener.frame = place;
    _opener.text = place.size.width - arrow;
  }
  if (_large) [_largeClip simMirrorParts:_largeSub ? @[ _large, _largeSub ] : @[ _large ]];
}
// A little narrower than elsewhere, when it is only a symbol.
- (CGSize)simMiddle:(UIView *)v { CGSize s = [v sizeThatFits:CGSizeZero]; if (s.width < 44 && !Glass()) s.width = 39; return s; }
// No gap after this one: the next is in the same capsule, or it is a space.
- (BOOL)simJoined:(UIView *)v rights:(BOOL)rights {
  if ([v isKindOfClass:[_UIBarButtonSpace class]]) return YES;
  for (NSArray *g in _groups) if ([g containsObject:v]) return v != (rights ? g.firstObject : g.lastObject);
  return NO;
}
@end

void SIMSetMaterial(CALayer *layer, SrMaterialKind kind, UITraitCollection *t, BOOL on) {
  SrMaterial m = {0};
  BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark;
  if (on) m = sr_material_system(kind, dark);
  // The veil under bars was measured over black. It adds its share of the screen's background, which is gray in a sheet.
  if (on && kind == SR_MATERIAL_SCROLL_EDGE && dark && t.userInterfaceLevel == UIUserInterfaceLevelElevated) {
    double share = 1 - (m.curve[8] - m.curve[0]);
    for (int i = 0; i < 9; i++) m.curve[i] += share * 28 / 255;
  }
  sr_layer_set(layer.srLayer, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
}
// A view without a size gets one that suits it, or else what is inside it by its constraints, such as a stack of views.
static void FitCustomView(UIView *v) {
  CGRect b = v.bounds;
  if (!CGSizeEqualToSize(b.size, CGSizeZero)) return;
  [v sizeToFit];
  if (!CGSizeEqualToSize(v.bounds.size, CGSizeZero)) return;
  b.size = [v systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
  v.bounds = b;
}
// iOS 27.2, under tabs at the top: a page stays sharp beside them. Only behind the status bar it is a little blurred, and mixed with a very
// wide blur of itself. The mix is measured from the store's grid, evenly spaced from the screen's edge to the end of the status bar.
@interface _SIMBackdropView : UIView
@end
@implementation _SIMBackdropView
+ (Class)layerClass { return CABackdropLayer.class; }
@end
@interface SIMStatusFade : UIView
@end
@implementation SIMStatusFade { UIView *_near, *_wide; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.userInteractionEnabled = NO; self.clipsToBounds = YES;
    static const double kMix[] = {0.63, 0.63, 0.63, 0.6, 0.48, 0.29, 0.135, 0.03, 0};
    for (int i = 0; i < 2; i++) {
      UIView *v = [_SIMBackdropView new];
      id blur = SIMFilter(@"gaussianBlur");
      [blur setValue:i ? @25 : @2.5 forKey:@"inputRadius"];
      v.layer.filters = @[ blur ];
      CAGradientLayer *mask = [CAGradientLayer layer];
      NSMutableArray *colors = [NSMutableArray new];
      for (int k = 0; k < 9; k++) [colors addObject:(id)[UIColor colorWithWhite:0 alpha:i ? kMix[k] : MIN(1, kMix[k] / 0.3)].CGColor];
      mask.colors = colors; v.layer.mask = mask;
      [self addSubview:v];
      if (i) _wide = v; else _near = v;
    }
  }
  return self;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  for (UIView *v in @[ _near, _wide ]) { v.frame = self.bounds; v.layer.mask.frame = v.bounds; }
}
@end

@implementation UINavigationBar { CGFloat _titleDrop; UIImage *_backgroundImage; UINavigationItem *_simLast; _UIBarBackground *_back; UIView *_line; SIMStatusFade *_fade; _UINavigationBarContentView *_content; UILabel *_prompt; UISearchBar *_search; BOOL _searching; _UINavigationBarContentView *_leaving; UISearchBar *_searchLeaving; BOOL _searchCame; int _way; }
- (void)setTranslucent:(BOOL)t { if (t != _translucent) { _translucent = t; [self.superview setNeedsLayout]; if (self.window) [self.superview layoutIfNeeded]; } }  // pages move at once
- (void)setHidden:(BOOL)h { if (h == self.hidden) return; [super setHidden:h]; [_simOwner.viewIfLoaded setNeedsLayout]; }
- (UIView *)_backgroundView { return _back; }  // libraries such as KMNavigationBarTransition ask for it by this name
// For bars that an app places by itself. A navigation controller sets the frame of its own.
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, 44 + self.simPrompt); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, 44 + self.simPrompt); }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _translucent = YES;
    _back = [_UIBarBackground new];
    _back.userInteractionEnabled = NO;
    _line = [UIView new];
    _line.backgroundColor = Glass() ? [UIColor.labelColor colorWithAlphaComponent:0.1] : UIColor.separatorColor;
    [self addSubview:_back];
    [_back addSubview:_line];
    [self simBackground];
  }
  return self;
}
- (NSString *)accessibilityIdentifier { return super.accessibilityIdentifier ?: self.topItem.title; }
- (NSArray *)simAccessibilityChildren {
  if (!_content) return @[];
  if (_content.alpha == 0) return _search.superview == self ? _search.simAccessibilityChildren : @[];
  [_content layoutIfNeeded];
  NSMutableArray *a = [NSMutableArray new];
  for (UIView *v in _content->_lefts) [a addObject:v];
  if (_simLarge < 10 && _content->_title.alpha + (_content->_titleView ? 1 : 0) > 0 && (!self.simUnderTabs || self.simTitleRow > 0 || _content->_leads || (self.simTabsAway && !Glass()))) { UIView *t = _content->_titleView ?: _content->_title; if (t) [a addObject:t]; if (_content->_sub) [a addObject:_content->_sub]; }
  for (UIView *v in _content->_middles) [a addObject:v];
  for (UIView *v in _content->_rights) [a addObject:v];
  if (_simLarge >= 10 && _content->_large) { [a addObject:_content->_large]; if (_content->_largeSub) [a addObject:_content->_largeSub]; }
  if (_search.superview == self) [a addObjectsFromArray:_search.simAccessibilityChildren];
  if (_prompt && !_prompt.hidden) [a insertObject:_prompt atIndex:0];
  return a;
}
- (UISearchController *)simSearch { return self.topItem.searchController; }
// On an iPad the field is in the row of the buttons, 240 points wide, and nothing makes room for it.
- (BOOL)simSearchInline {
  return SIMIsPad() && (!Glass() || !self.simSearchInTabs) && _simOwner && self.simSearch && self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassCompact && self.topItem.preferredSearchBarPlacement != UINavigationItemSearchBarPlacementStacked;
}
// The large title goes meanwhile, as on iOS 18.0.
- (BOOL)simSearchesInline { UISearchController *s = self.simSearch; return s.active && s.hidesNavigationBarDuringPresentation && self.simSearchInline; }
- (CGFloat)simInlineWidth { return !self.simSearch.active ? kInlineSearch : Glass() && self.simTabsAway ? 280 : kActiveSearch; }
// The tabs make room for a field that has only its symbol beside them. iOS 18 shows the title and the buttons then, iOS 27 only the field.
- (BOOL)simTabsAway { return self.simSearch.active && self.simSearchIsNarrow; }
// How much room there is on each side of an iPad's tabs, or 0 without tabs in this row.
- (CGFloat)simSideRoom {
  CGFloat start = self.simUnderTabs ? _simOwner.tabBarController.simTabsStart : 0;
  return start > 0 ? start - (Glass() ? BarSide(self.bounds.size.width) : (self.simMargin ?: SIMSideMargin(self.bounds.size.width)) - 8) : 0;
}
// Without room for the field there is only its symbol. Then the field takes the place of all buttons while it is used.
- (BOOL)simSearchIsNarrow { CGFloat side = self.simSearchInline ? self.simSideRoom : 0; return side > 0 && side < kInlineSearch + 52 * self.topItem.rightBarButtonItems.count; }
- (NSArray *)simRoomNow { return @[ @(self.simSideRoom), @(self.simSearchIsNarrow), @(self.simSearchIsNarrow && self.simSearch.active) ]; }
- (BOOL)simSearching { if (self.simSearchInline) return NO; UISearchController *s = self.simSearch; return s.active && s.hidesNavigationBarDuringPresentation; }
// Above a tab bar the field stays under the titles, and where the page says so.
- (BOOL)simSearchFloats {
  if (!self.topItem.searchBarPlacementAllowsToolbarIntegration || self.topItem.preferredSearchBarPlacement == UINavigationItemSearchBarPlacementStacked) return NO;
  return Glass() && _simOwner && self.simSearch && !self.simSearchInline && (!_simOwner.tabBarController || self.simSearchInTabs);
}
// The tab bar turns into the field.
- (BOOL)simSearchInTabs { return [_simOwner.tabBarController simFieldIn:_simOwner]; }
// A line of small text above the titles, measured on iOS 18.0; a phone on its side has no room for it.
- (CGFloat)simPrompt { return self.topItem.prompt.length && !Low() ? 34 : 0; }
- (void)simPlacePrompt {
  CGFloat tall = self.simPrompt;
  if (tall > 0 && !_prompt) {
    _prompt = [UILabel new];
    _prompt.font = [UIFont systemFontOfSize:13]; _prompt.textAlignment = NSTextAlignmentCenter;
    [self addSubview:_prompt];
  }
  _prompt.hidden = tall == 0 || self.simSearching;
  if (_prompt.hidden) return;
  _prompt.text = self.topItem.prompt;
  _prompt.textColor = _barStyle != UIBarStyleDefault ? UIColor.whiteColor : UIColor.labelColor;
  UIEdgeInsets e = self.safeAreaInsets;
  _prompt.frame = CGRectMake(e.left + 16, _simPad + 29.0 / 3, MAX(0, self.bounds.size.width - e.left - e.right - 32), 47.0 / 3);
}
- (CGFloat)simFixedHeight {
  UISearchController *sc = self.simSearch;
  CGFloat search = sc && !self.simSearchInline && !self.simSearchFloats && !_simSearchFolds ? SearchHeight() + sc.searchBar.simScopeHeight : 0;
  return self.simSearching ? search : self.simPrompt + self.simRow + 2 * _simPad + search;
}
- (void)simHomeSearch {
  if (!_search || _search.simLeaving) return;
  BOOL floats = self.simSearchFloats, tabs = floats && self.simSearchInTabs;
  UIView *home = !floats ? self : tabs ? _simOwner.tabBarController.viewIfLoaded : _simOwner.viewIfLoaded;
  [UIView performWithoutAnimation:^{
    self->_search.simFloats = floats;
    if (floats) { self->_search.hidden = NO; if (!self->_search.simComing) self->_search.alpha = 1; }  // it may have been folded away under the titles
    if (home && self->_search.superview != home) [home addSubview:self->_search];
    if (floats) { SIMFollowKeyboard(self); [self simKeyboardChanged]; }
  }];
}
- (void)simKeyboardChanged {
  if (!self.simSearchFloats || _search.simLeaving) return;
  BOOL tabs = self.simSearchInTabs;
  UIView *home = tabs ? _simOwner.tabBarController.viewIfLoaded : _simOwner.viewIfLoaded;
  if (!home) return;
  // Measured on iOS 27.2: 28 points from the sides and from the bottom, on a screen with a home indicator.
  UIEdgeInsets e = home.window ? home.safeAreaInsets : SIMScreenSafeArea();
  CGFloat safe = home.window ? home.safeAreaInsets.bottom : SIMScreenSafeArea().bottom, keys = SIMKeyboardOverlap(home), m = keys > 0 ? 8 : safe > 0 ? 28 : 16;
  CGFloat left = tabs && keys == 0 ? m + 60 : m;  // next to the round button of the last tab
  _search.simTight = tabs && keys > 0;
  CGFloat x = home.simRTL ? m : left;
  UIView *place = self.topItem.simSearchPlace;
  if (place.window && place.window == home.window && keys == 0 && !self.simSearch.active) { _search.frame = [place convertRect:place.bounds toView:home]; return; }
  _search.frame = CGRectMake(e.left + x, home.bounds.size.height - keys - m - 48, home.bounds.size.width - e.left - e.right - left - m, 48);
}
- (UINavigationItem *)topItem { return _items.lastObject; }
- (UINavigationItem *)backItem { return _items.count > 1 ? _items[_items.count - 2] : nil; }
- (void)setItems:(NSArray *)i { [self simShow:i direction:0 animated:NO]; }
- (void)setItems:(NSArray *)i animated:(BOOL)a { [self simShow:i direction:a ? (i.count < _items.count ? -1 : 1) : 0 animated:a]; }
- (UIBarPosition)barPosition { return [_delegate respondsToSelector:@selector(positionForBar:)] ? [_delegate positionForBar:self] : UIBarPositionTop; }
- (void)pushNavigationItem:(UINavigationItem *)i animated:(BOOL)a {
  if ([_delegate respondsToSelector:@selector(navigationBar:shouldPushItem:)] && ![_delegate navigationBar:self shouldPushItem:i]) return;
  [self simShow:[_items ?: @[] arrayByAddingObject:i] direction:1 animated:a];
  if ([_delegate respondsToSelector:@selector(navigationBar:didPushItem:)]) [_delegate navigationBar:self didPushItem:i];
}
- (UINavigationItem *)popNavigationItemAnimated:(BOOL)a {
  UINavigationItem *i = _items.count > 1 ? _items.lastObject : nil;
  if (!i || ([_delegate respondsToSelector:@selector(navigationBar:shouldPopItem:)] && ![_delegate navigationBar:self shouldPopItem:i])) return nil;
  [self simShow:[_items subarrayWithRange:NSMakeRange(0, _items.count - 1)] direction:-1 animated:a];
  if ([_delegate respondsToSelector:@selector(navigationBar:didPopItem:)]) [_delegate navigationBar:self didPopItem:i];
  return i;
}
- (void)setPrefersLargeTitles:(BOOL)p { _prefersLargeTitles = p; [self simReload]; }
- (void)setTitleTextAttributes:(NSDictionary *)a { _titleTextAttributes = [a copy]; [self simReload]; }
- (void)setLargeTitleTextAttributes:(NSDictionary *)a { _largeTitleTextAttributes = [a copy]; [self simReload]; }
- (void)setBarTintColor:(UIColor *)c { _barTintColor = c; [self simBackground]; }
- (void)setBarStyle:(UIBarStyle)s { _barStyle = s; [self simBackground]; [self simStyleTitles]; }
- (void)setBackgroundImage:(UIImage *)i forBarMetrics:(UIBarMetrics)m { if (m == UIBarMetricsDefault) { _backgroundImage = i; [self simBackground]; } }
- (void)setBackgroundImage:(UIImage *)i forBarPosition:(UIBarPosition)p barMetrics:(UIBarMetrics)m { [self setBackgroundImage:i forBarMetrics:m]; }
- (void)setTitleVerticalPositionAdjustment:(CGFloat)y forBarMetrics:(UIBarMetrics)m { if (m == UIBarMetricsDefault && y != _titleDrop) { _titleDrop = y; [_content setNeedsLayout]; } }
- (CGFloat)titleVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)m { return m == UIBarMetricsDefault ? _titleDrop : 0; }
- (UIImage *)backgroundImageForBarMetrics:(UIBarMetrics)m { return _backgroundImage; }
- (void)setShadowImage:(UIImage *)i { _shadowImage = i; [self simBackground]; }
- (void)setBackIndicatorImage:(UIImage *)i { _backIndicatorImage = i; [self simReload]; }
- (UINavigationBarAppearance *)simLook { return (UINavigationBarAppearance *)SIMBarLook(self, self.topItem, _simShowsBackground); }
- (void)simAppearanceChanged { [self simReload]; [self simBackground]; }
- (NSDictionary *)simButtonAttributes:(UIControlState)s done:(BOOL)done back:(BOOL)back {
  UINavigationBarAppearance *a = self.simLook;
  return ButtonAttributes(back ? a.backButtonAppearance : done ? a.doneButtonAppearance : a.buttonAppearance, s);
}
// Titles and buttons in the colours for now, which can change when content goes under the bar.
- (void)simStyleTitles {
  if (!_content) return;  // from a storyboard, before there are any titles
  UINavigationBarAppearance *a = self.simLook;
  __block UIColor *plain = _barStyle != UIBarStyleDefault ? UIColor.whiteColor : UIColor.labelColor;
  void (^style)(UILabel *, NSDictionary *, NSDictionary *, UIFont *) = ^(UILabel *l, NSDictionary *old, NSDictionary *new, UIFont *font) {
    l.font = new[NSFontAttributeName] ?: old[NSFontAttributeName] ?: font;
    l.textColor = new[NSForegroundColorAttributeName] ?: old[NSForegroundColorAttributeName] ?: plain;
  };
  if (_content->_title) style(_content->_title, _titleTextAttributes, a.titleTextAttributes, [UIFont systemFontOfSize:_content->_sub && Glass() ? 15 : 17 weight:UIFontWeightSemibold]);
  if (_content->_large) style(_content->_large, _largeTitleTextAttributes, a.largeTitleTextAttributes, LargeFont());
  plain = _barStyle != UIBarStyleDefault ? [UIColor colorWithWhite:1 alpha:0.6] : UIColor.secondaryLabelColor;
  if (_content->_sub && !_content->_ownSub) style((UILabel *)_content->_sub, nil, a.subtitleTextAttributes, [UIFont systemFontOfSize:12]);
  if (_content->_largeSub && !_content->_ownLargeSub) style((UILabel *)_content->_largeSub, nil, a.largeSubtitleTextAttributes, [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleCaption2].pointSize weight:UIFontWeightMedium]);
  for (UIView *v in [_content->_lefts ?: @[] arrayByAddingObjectsFromArray:_content->_rights ?: @[]]) if ([v isKindOfClass:[_UIButtonBarButton class]]) [(_UIButtonBarButton *)v simStateChanged];
}
- (void)setSimShowsBackground:(BOOL)s { if (s != _simShowsBackground) { _simShowsBackground = s; [self simBackground]; if (SIMBarLook(self, self.topItem, YES) || SIMBarLook(self, self.topItem, NO)) [self simStyleTitles]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simBackground]; }
- (void)simBackground {
  BOOL on = _simShowsBackground, black = _barStyle != UIBarStyleDefault;
  UIBarAppearance *look = self.simLook;
  if (!look && (_backgroundImage || _shadowImage)) {  // the older way to say the same
    look = [UIBarAppearance new];
    if (_backgroundImage) { [look configureWithTransparentBackground]; look.backgroundImage = _backgroundImage.size.width > 0 ? _backgroundImage : nil; look.shadowColor = UIColor.separatorColor; }
    else if (!on) [look configureWithTransparentBackground];
    if (_shadowImage) { look.shadowColor = nil; look.shadowImage = _shadowImage.size.width > 0 ? _shadowImage : nil; }
    look.backgroundColor = _barTintColor;
  }
  UITraitCollection *t = black ? [UITraitCollection simStyle:UIUserInterfaceStyleDark elevated:NO] : self.traitCollection;
  SrMaterialKind kind = Glass() ? SR_MATERIAL_SCROLL_EDGE : SR_MATERIAL_BAR;
  SIMApplyBarLook(_back, _line, look, kind, t);
  if (look) { _fade.hidden = YES; return; }
  _back.backgroundColor = _barTintColor ?: black && !on ? UIColor.blackColor : nil;
  BOOL fades = on && Glass() && self.simUnderTabs && !self.simTitleRow && !_barTintColor;
  if (fades && !_fade) { _fade = [[SIMStatusFade alloc] initWithFrame:CGRectMake(0, _back.frame.origin.y, _back.frame.size.width, -_back.frame.origin.y)]; [self insertSubview:_fade aboveSubview:_back]; }
  _fade.hidden = !fades;
  if (fades) on = NO;
  SIMSetMaterial(_back.layer, kind, t, on && !_barTintColor);
  _line.backgroundColor = Glass() ? [UIColor.labelColor colorWithAlphaComponent:0.1] : UIColor.separatorColor;
  _line.alpha = on ? 1 : 0;
}
- (BOOL)simWantsLarge {
  // With the buttons at the side a large title would be in their row. Ours is small there so far.
  if (!_prefersLargeTitles || Low() || (Glass() && SIMHasVerticalBar()) || self.simPanel || (!Glass() && self.simTabSaysTitle)) return NO;
  for (UINavigationItem *i in _items.reverseObjectEnumerator)  // automatic follows the item below
    if (i.largeTitleDisplayMode != UINavigationItemLargeTitleDisplayModeAutomatic) return i.largeTitleDisplayMode == UINavigationItemLargeTitleDisplayModeAlways;
  return YES;
}
- (void)setSimLarge:(CGFloat)l { _simLarge = l; [self simPlaceTitles]; [self setNeedsLayout]; }
- (void)simPlaceTitles { _content->_title.alpha = _content->_sub.alpha = self.simUnderTabs && !(self.simTabsAway && !Glass()) ? self.simTitleRow > 0 || _content->_leads : _content->_titleView || (_simLarge < 10 && !(self.simSearchesInline && self.simWantsLarge)) ? 1 : 0; }
// Measured on iOS 18.0 with test-apps/06-store-uikit: a title that only repeats its tab is left out, also a large one. iOS 27.2 keeps the large one.
- (BOOL)simTabSaysTitle {
  UINavigationItem *i = self.topItem;
  return self.simUnderTabs && !i.titleView && (!i.title.length || [i.title isEqual:_simOwner.tabBarItem.title]);
}
// Measured on iOS 18.0 and 27.2: a view in the middle always has that row, a small title only after the first page, where it doesn't show.
- (CGFloat)simTitleRow { return self.simUnderTabs && (self.topItem.titleView || (_items.count > 1 && !self.simTabSaysTitle && !self.simWantsLarge)) ? (Glass() ? BarHeight() : 40.5) : 0; }
// The row of the tabs is taller than a bar, and the buttons stay at its top.
- (CGFloat)simRow { return BarHeight() + ((self.simUnderTabs || self.simTallRow) && !Glass() ? SIMTopTabsRow - BarHeight() : 0) + self.simTitleRow; }
- (BOOL)simTallRow { return [objc_getAssociatedObject(self, @selector(simTallRow)) boolValue]; }
- (void)setSimTallRow:(BOOL)t { if (t == self.simTallRow) return; objc_setAssociatedObject(self, @selector(simTallRow), @(t), OBJC_ASSOCIATION_RETAIN_NONATOMIC); _content->_row = self.simRow; _content->_titleRow = self.simTitleRow; [_content setNeedsLayout]; [self simPlaceTitles]; }
- (BOOL)simUnderTabs { return [objc_getAssociatedObject(self, @selector(simUnderTabs)) boolValue]; }
- (void)setSimUnderTabs:(BOOL)u { if (u == self.simUnderTabs) return; objc_setAssociatedObject(self, @selector(simUnderTabs), @(u), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (self.topItem.centerItemGroups.count) [self simReload]; _content->_row = self.simRow; _content->_titleRow = self.simTitleRow; [_content setNeedsLayout]; [self simPlaceTitles]; }
- (void (^)(void))simToggle { return objc_getAssociatedObject(self, @selector(simToggle)); }
- (void)setSimToggle:(void (^)(void))t { objc_setAssociatedObject(self, @selector(simToggle), t, OBJC_ASSOCIATION_COPY_NONATOMIC); [self simReload]; }
- (NSString *)simToggleTitle { return objc_getAssociatedObject(self, @selector(simToggleTitle)); }
- (void)setSimToggleTitle:(NSString *)t { objc_setAssociatedObject(self, @selector(simToggleTitle), t, OBJC_ASSOCIATION_COPY_NONATOMIC); if (self.simToggle) [self simReload]; }
- (NSString *)simToggleLabel { return objc_getAssociatedObject(self, @selector(simToggleLabel)); }
- (void)setSimToggleLabel:(NSString *)t { objc_setAssociatedObject(self, @selector(simToggleLabel), t, OBJC_ASSOCIATION_COPY_NONATOMIC); if (self.simToggle) [self simReload]; }
- (int)simPanel { return [objc_getAssociatedObject(self, @selector(simPanel)) intValue]; }
- (void)setSimPanel:(int)p { if (p == self.simPanel) return; objc_setAssociatedObject(self, @selector(simPanel), @(p), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self simReload]; }
- (CGFloat)simMargin { return [objc_getAssociatedObject(self, @selector(simMargin)) doubleValue]; }
- (void)setSimMargin:(CGFloat)m { if (m == self.simMargin) return; objc_setAssociatedObject(self, @selector(simMargin), @(m), OBJC_ASSOCIATION_RETAIN_NONATOMIC); _content->_margin = m; [_content setNeedsLayout]; }
// What the text under the large title adds to the bar.
- (CGFloat)simLargeSub { UIView *v = [self simWantsLarge] ? _content->_largeSub : nil; return v ? SubSize(v, self.bounds.size.width).height + 58 - LargeHeight() : 0; }
- (void)simReload { [self simShow:_items direction:0 animated:NO]; [_simOwner.viewIfLoaded setNeedsLayout]; }

- (UIView *)simViewFor:(UIBarButtonItem *)b {
  if (b.hidden || (b.simSpace == 1 && !Glass())) return nil;
  if (b.simSpace && Glass()) return [[_UIBarButtonSpace alloc] initWithFrame:CGRectMake(0, 0, b.simSpace == 2 ? b.width : 0, 1)];
  if (b.simSpace == 2) return [[UIView alloc] initWithFrame:CGRectMake(0, 0, b.width, 1)];
  if (b.customView) { FitCustomView(b.customView); return Glass() ? [[_UITAMICAdaptorView alloc] initWithItem:b inToolbar:NO] : b.customView; }
  _UIButtonBarButton *v = [[_UIButtonBarButton alloc] initWithItem:b title:b.title image:Low() && b.landscapeImagePhone ? b.landscapeImagePhone : b.image back:NO];
  if (b.hidesSharedBackground) v.hidesGlass = NO;  // looks at the item
  return v;
}
static UIView *Sub(UIView *view, NSAttributedString *styled, NSString *plain) {
  if (view) return view;
  if (!styled.length && !plain.length) return nil;
  UILabel *l = [UILabel new];
  if (styled) l.attributedText = styled; else l.text = plain;
  return l;
}
- (_UINavigationBarContentView *)simBuild {
  UINavigationItem *top = self.topItem, *under = self.backItem;
  _UINavigationBarContentView *c = [[_UINavigationBarContentView alloc] initWithFrame:self.bounds];
  NSMutableArray *l = [NSMutableArray new], *r = [NSMutableArray new];
  if ((under || top.backAction) && !top.hidesBackButton && (!top.leftBarButtonItems.count || top.leftItemsSupplementBackButton)) {
    NSString *t = under.backBarButtonItem.title ?: under.backButtonTitle ?: under.title;
    if (!t.length && !under.backBarButtonItem.image) t = @"Back";
    if (under.backButtonDisplayMode == UINavigationItemBackButtonDisplayModeGeneric) t = @"Back";
    if (under.backButtonDisplayMode == UINavigationItemBackButtonDisplayModeMinimal) t = nil;
    if (top.backAction.title.length) t = top.backAction.title;
    _UIButtonBarButton *b = [[_UIButtonBarButton alloc] initWithItem:nil title:t image:self.simLook.backIndicatorImage ?: _backIndicatorImage ?: [UIImage systemImageNamed:@"chevron.backward"] back:YES];
    __weak UINavigationBar *me = self;
    if (!t.length) b.accessibilityLabel = @"Back";
    UIAction *own = top.backAction;
    b.tapped = ^{ if (own) [own simPerformFrom:top]; else if (me.simOwner) [me.simOwner popViewControllerAnimated:YES]; else [me popNavigationItemAnimated:YES]; };
    [l addObject:b];
  }
  for (UIBarButtonItem *b in top.leftBarButtonItems) { UIView *v = [self simViewFor:b]; if (v) [l addObject:v]; }
  int panel = c->_panel = self.simPanel;
  c->_margin = self.simMargin; c->_row = self.simRow; c->_titleRow = self.simTitleRow;
  if (self.simToggle && !under && self.simToggleTitle) {
    _UIButtonBarButton *b = [[_UIButtonBarButton alloc] initWithItem:nil title:self.simToggleTitle image:[UIImage systemImageNamed:@"chevron.backward"] back:YES];
    b.tapped = self.simToggle;
    [l insertObject:b atIndex:0];
  } else if (self.simToggle && !under) {
    _UIButtonBarButton *b = [[_UIButtonBarButton alloc] initWithItem:nil title:nil image:[UIImage systemImageNamed:@"sidebar.leading"] back:NO];
    b.accessibilityLabel = self.simToggleLabel ?: @"Toggle Sidebar"; b.accessibilityIdentifier = @"ToggleSidebar";
    b.tapped = self.simToggle;
    b.apart = Glass();
    [panel ? r : l insertObject:b atIndex:0];
  }
  for (UIBarButtonItem *b in top.rightBarButtonItems) { UIView *v = [self simViewFor:b]; if (v) [r addObject:v]; }
  // Beside an iPad's tabs, and on a phone, there is no middle. Its buttons are in a menu there. Measured on iOS 18.0 and 27.2.
  const BOOL regular = SIMIsPad() && self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassCompact;
  NSArray<UIBarButtonItem *> *center = top.style != UINavigationItemStyleNavigator ? Flat(top.centerItemGroups) : nil;
  const BOOL hidden = center.count && (!regular || self.simUnderTabs);
  if (!regular && Glass() && hidden) c->_leads = YES;
  if (hidden) {
    NSMutableArray *rows = [NSMutableArray new];
    for (UIBarButtonItem *b in center) [rows addObject:MenuElement(b)];
    UIBarButtonItem *o = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:Glass() ? @"ellipsis" : @"ellipsis.circle"] style:UIBarButtonItemStylePlain target:nil action:nil];
    o.accessibilityLabel = @"More"; o.accessibilityIdentifier = Glass() ? @"TopOverflowBarButtonItem" : nil;
    o.menu = [UIMenu menuWithChildren:top.additionalOverflowItems ? [rows arrayByAddingObject:top.additionalOverflowItems] : rows];
    UIView *v = [self simViewFor:o];
    if ([v isKindOfClass:[_UIButtonBarButton class]]) ((_UIButtonBarButton *)v).apart = Glass();
    [r insertObject:v atIndex:0];
  }
  if (regular) {
    c->_leads = panel ? _prefersLargeTitles : top.style != UINavigationItemStyleNavigator;
    NSMutableArray *middles = [NSMutableArray new];
    if (!hidden) for (UIBarButtonItem *b in center) { UIView *v = [self simViewFor:b]; if (v) [middles addObject:v]; }
    c->_middles = middles;
    c->_room = self.simRoomNow;
    if (self.simSearchInline) c->_taken = self.simSearchIsNarrow && !self.simSearch.active ? 0 : self.simInlineWidth;
    [self simFit:c lefts:l rights:r];
    UIDeferredMenuElement *more = top.additionalOverflowItems;
    if (c->_leads && !hidden && (more || (!Glass() && middles.count && top.customizationIdentifier))) {
      UIBarButtonItem *o = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis.circle"] style:UIBarButtonItemStylePlain target:nil action:nil];
      o.accessibilityLabel = @"More";
      UIAction *customize = [UIAction actionWithTitle:@"Customize Toolbar" image:[UIImage systemImageNamed:@"wrench.and.screwdriver"] identifier:nil handler:^(UIAction *a) {}];
      customize.attributes = UIMenuElementAttributesDisabled;  // the app's own order stays
      o.menu = [UIMenu menuWithChildren:more ? @[ more ] : @[ customize ]];
      [r insertObject:[self simViewFor:o] atIndex:0];
    }
  }
  c->_lefts = l; c->_rights = r; c->_titleView = top.titleView;
  if (!top.titleView) {
    c->_title = [_UINavigationBarTitle new];
    if (top.attributedTitle) c->_title.attributedText = top.attributedTitle; else c->_title.text = top.title;
    [c addSubview:c->_title];
    c->_sub = Sub(top.subtitleView, top.attributedSubtitle, top.subtitle);
    c->_ownSub = top.subtitleView != nil;
    if (c->_sub) [c addSubview:c->_sub];
  } else {
    // A segmented control is a piece of glass itself: measured on an iPad with iOS 27.2, and seen on iPhones.
    UISegmentedControl *s = [top.titleView isKindOfClass:[UISegmentedControl class]] ? (UISegmentedControl *)top.titleView : nil;
    BOOL glass = Glass();
    if (s && glass != s.simOnGlass) { s.simOnGlass = glass; CGSize fits = [s sizeThatFits:CGSizeZero]; s.bounds = CGRectMake(0, 0, MAX(s.bounds.size.width, fits.width), fits.height); }
    if (s && glass) { c->_titleGlass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR]; [c addSubview:c->_titleGlass]; }
    [c addSubview:top.titleView];
  }
  if ([self simWantsLarge]) {
    c->_largeClip = [UIView new];
    c->_largeClip.clipsToBounds = YES;
    c->_large = [_UINavigationBarTitle new];
    c->_large.text = top.largeTitle ?: top.title ?: top.attributedTitle.string;
    [c->_largeClip addSubview:c->_large];
    c->_largeSub = Sub(top.largeSubtitleView, top.largeAttributedSubtitle ?: (top.largeSubtitle ? nil : top.attributedSubtitle), top.largeSubtitle ?: top.subtitle);
    c->_ownLargeSub = top.largeSubtitleView != nil;
    if (c->_largeSub) [c->_largeClip addSubview:c->_largeSub];
    [c addSubview:c->_largeClip];
  }
  if (!top.titleView && (top.titleMenuProvider || top.documentProperties || top.renameDelegate)) {
    c->_opener = [_UINavigationBarTitleControl new];
    c->_opener.accessibilityLabel = top.title;
    __weak UINavigationBar *me = self;
    c->_opener.menu = ^UIMenu *{ return [me simTitleMenu:top]; };
    [c addSubview:c->_opener];
  }
  if (Glass()) { [c simGroup:l]; [c simGroup:c->_middles]; [c simGroup:r.reverseObjectEnumerator.allObjects]; }
  for (UIView *v in l) [c addSubview:v];
  for (UIView *v in r) [c addSubview:v];
  for (UIView *v in c->_middles) [c addSubview:v];
  return c;
}
#pragma mark Buttons beside an iPad's tabs
static UIMenuElement *MenuElement(UIBarButtonItem *b) {
  NSString *title = b.title.length ? b.title : b.primaryAction.title.length ? b.primaryAction.title : b.accessibilityLabel ?: SIMSpokenSymbol(b.image ?: b.primaryAction.image) ?: @"";
  if (b.menu && !b.primaryAction && !b.action) return [UIMenu menuWithTitle:title image:b.image identifier:nil options:0 children:b.menu.children];
  UIAction *a = [UIAction actionWithTitle:title image:b.image ?: b.primaryAction.image identifier:nil handler:^(UIAction *x) {
    if (b.primaryAction) [b.primaryAction simPerformFrom:b];
    else if (b.action) [UIApplication.sharedApplication sendAction:b.action to:b.target from:b forEvent:nil];
  }];
  if (!b.enabled) a.attributes = UIMenuElementAttributesDisabled;
  return a;
}
static CGFloat WidthOf(NSArray<UIView *> *views) {
  if (Glass()) ButtonRuns(views, 11);
  CGFloat w = 0;
  BOOL joined = NO;
  for (UIView *v in views) {
    BOOL button = [v isKindOfClass:[_UIButtonBarButton class]], own = IsAdaptor(v), shares = (button || own) && [(_UIButtonBarButton *)v grouped];
    if (Glass() && w > 0 && !(joined && shares)) w += 12;
    w += button || own ? [v sizeThatFits:CGSizeZero].width : v.bounds.size.width;
    joined = shares;
  }
  for (UIView *v in views) if ([v isKindOfClass:[_UIButtonBarButton class]] || IsAdaptor(v)) [(_UIButtonBarButton *)v setGrouped:NO];
  return w;
}
// Measured on iOS 18.0 and 27.2. At the start, iOS 18 moves the buttons together and hides those under the tabs, and iOS 27 shows none.
// At the end, iOS 27 puts the last ones into a menu. iOS 18 squeezes some of them until they can't be seen; here the last ones go.
- (void)simFit:(_UINavigationBarContentView *)c lefts:(NSMutableArray<UIView *> *)l rights:(NSMutableArray<UIView *> *)r {
  CGFloat side = self.simSideRoom;
  if (side <= 0) return;
  if (self.simTabsAway) { if (Glass()) { [l removeAllObjects]; [r removeAllObjects]; } return; }
  UIView *back = [l.firstObject isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)l.firstObject simBack] ? l.firstObject : nil;
  CGFloat wide = WidthOf(l) + (Glass() ? 0 : 8.0 * l.count - 8);
  if (wide > side && !Glass()) c->_close = !back;
  if (wide > side) while (l.count > (back ? 1 : 0) && (Glass() || WidthOf(l) > side)) [l removeLastObject];
  __weak UINavigationBar *me = self;
  _UIButtonBarButton *symbol = nil;
  if (self.simSearchIsNarrow) {
    symbol = [[_UIButtonBarButton alloc] initWithItem:nil title:nil image:[UIImage systemImageNamed:@"magnifyingglass"] back:NO];
    symbol.accessibilityLabel = @"Search"; symbol.apart = Glass();
    symbol.tapped = ^{ UISearchController *s = me.simSearch; s.active = YES; [s.searchBar becomeFirstResponder]; };
    side -= Glass() ? 56 : 64;
  }
  NSMutableArray *rest = [NSMutableArray new];
  UIView *more = nil;
  // The first of the array is the last in the bar.
  while (r.count > (more ? 1 : 0) && WidthOf(r) + (Glass() ? 0 : 8.0 * r.count - 8) > side) {
    if (more) [r removeObject:more];
    UIView *last = r.firstObject;
    if ([last isKindOfClass:[_UIButtonBarButton class]] && [(_UIButtonBarButton *)last item]) [rest insertObject:MenuElement([(_UIButtonBarButton *)last item]) atIndex:0];
    [r removeObjectAtIndex:0];
    if (!Glass()) continue;
    UIBarButtonItem *b = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis"] style:UIBarButtonItemStylePlain target:nil action:nil];
    b.accessibilityLabel = @"More";
    b.menu = [UIMenu menuWithChildren:rest];
    [r insertObject:more = [self simViewFor:b] atIndex:0];
  }
  if (symbol) { [r insertObject:symbol atIndex:0]; c->_symbolEnds = YES; }
}
#pragma mark Title menu
- (UIMenu *)simTitleMenu:(UINavigationItem *)item {
  __weak UINavigationBar *me = self;
  NSMutableArray *all = [NSMutableArray new];
  void (^add)(NSString *, NSString *, void (^)(void)) = ^(NSString *title, NSString *image, void (^run)(void)) {
    [all addObject:[UIAction actionWithTitle:title image:[UIImage systemImageNamed:image] identifier:nil handler:^(UIAction *a) { run(); }]];
  };
  UIResponder *from = _simOwner.topViewController ?: (UIResponder *)self;
  NSArray *known = @[ @[ @"duplicate:", @"Duplicate", @"plus.square.on.square" ], @[ @"move:", @"Move", @"folder" ], @[ @"rename:", @"Rename", @"pencil" ], @[ @"export:", @"Export As…", @"arrow.up.forward.square" ], @[ @"print:", @"Print", @"printer" ] ];
  for (NSArray *k in known) {
    SEL s = NSSelectorFromString(k[0]);
    if ([k[0] isEqual:@"rename:"] && item.renameDelegate) { add(k[1], k[2], ^{ [me simRename:item]; }); continue; }
    if ([from targetForAction:s withSender:self]) add(k[1], k[2], ^{ [UIApplication.sharedApplication sendAction:s to:[from targetForAction:s withSender:me] from:me forEvent:nil]; });
  }
  UIDocumentProperties *d = item.documentProperties;
  UIMenu *own = item.titleMenuProvider ? item.titleMenuProvider(all) : [UIMenu menuWithTitle:@"" children:all];
  if (!d) return own;
  NSMutableArray *parts = [NSMutableArray new];
  if (d.activityViewControllerProvider) [parts addObject:[UIAction actionWithTitle:@"Share…" image:[UIImage systemImageNamed:@"square.and.arrow.up"] identifier:nil handler:^(UIAction *a) {
    UIActivityViewController *v = d.activityViewControllerProvider();
    if (v) [me.simOwner presentViewController:v animated:YES completion:nil];
  }]];
  if (own.children.count) [parts addObject:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:own.children]];
  return [UIMenu menuWithTitle:d->_url.lastPathComponent ?: item.title ?: @"" children:parts];
}
- (void)simRename:(UINavigationItem *)item {
  id<UINavigationItemRenameDelegate> d = item.renameDelegate;
  if (_content->_rename || item != self.topItem) return;
  if ([d respondsToSelector:@selector(navigationItemShouldBeginRenaming:)] && ![d navigationItemShouldBeginRenaming:item]) return;
  NSString *t = item.title ?: @"";
  NSRange r = NSMakeRange(0, t.length);
  if ([d respondsToSelector:@selector(navigationItem:willBeginRenamingWithSuggestedTitle:selectedRange:)]) t = [d navigationItem:item willBeginRenamingWithSuggestedTitle:t selectedRange:&r];
  UITextField *f = _content->_rename = [UITextField new];
  f.text = t; f.textAlignment = NSTextAlignmentCenter; f.returnKeyType = UIReturnKeyDone;
  f.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
  f.backgroundColor = UIColor.tertiarySystemFillColor; f.layer.cornerRadius = 8;
  f.accessibilityLabel = @"Title";
  f.delegate = self;
  [_content addSubview:f];
  _content->_title.hidden = _content->_sub.hidden = _content->_opener.hidden = _content->_largeClip.hidden = YES;
  [_content setNeedsLayout]; [_content layoutIfNeeded];
  [f becomeFirstResponder];
  r = NSIntersectionRange(r, NSMakeRange(0, t.length));
  UITextPosition *a = [f positionFromPosition:f.beginningOfDocument offset:r.location], *b = [f positionFromPosition:f.beginningOfDocument offset:NSMaxRange(r)];
  if (a && b) f.selectedTextRange = [f textRangeFromPosition:a toPosition:b];
}
- (BOOL)textFieldShouldReturn:(UITextField *)f { [f resignFirstResponder]; return NO; }
- (BOOL)textFieldShouldEndEditing:(UITextField *)f {
  UINavigationItem *item = self.topItem;
  id<UINavigationItemRenameDelegate> d = item.renameDelegate;
  return ![d respondsToSelector:@selector(navigationItem:shouldEndRenamingWithTitle:)] || [d navigationItem:item shouldEndRenamingWithTitle:f.text ?: @""];
}
- (void)textFieldDidEndEditing:(UITextField *)f {
  if (f != _content->_rename) return;
  UINavigationItem *item = self.topItem;
  NSString *t = f.text ?: @"";
  _content->_rename = nil;
  [f removeFromSuperview];
  item.title = t;  // builds the bar again
  [item.renameDelegate navigationItem:item didEndRenamingWithTitle:t];
}
- (void)simShow:(NSArray<UINavigationItem *> *)items direction:(int)d animated:(BOOL)animated {
  for (UINavigationItem *i in _items) i.simBar = nil;
  _items = [items copy];
  for (UINavigationItem *i in _items) i.simBar = self;
  _UINavigationBarContentView *old = _content;
  _content = [self simBuild];
  [self addSubview:_content];
  [self simStyleTitles];
  [self simPlaceTitles];
  if (SIMBarLook(self, self.topItem, _simShowsBackground) || SIMBarLook(self, _simLast, _simShowsBackground)) [self simBackground];
  _simLast = self.topItem;
  UISearchController *sc = self.simSearch;
  sc.simNav = _simOwner;
  if (_searching) _content.alpha = 0;
  if (sc.searchBar != _search) {
    UISearchBar *gone = _search, *came = _search = sc.searchBar;
    if (came) { came.simComing = YES; [UIView performWithoutAnimation:^{ came.alpha = 0; [self simHomeSearch]; }]; }
    if (animated && !Glass()) {  // it moves with the pages, see simMove
      came.simComing = NO; came.alpha = _simSearchFolds ? MAX(0, MIN(1, (_simSearchShown - 16) / 18 - 1)) : 1;
      _searchLeaving = gone; _searchCame = came != nil;
    } else
    [UIView animateWithDuration:animated ? PushTime() : 0 animations:^{ came.simComing = NO; came.alpha = self->_simSearchFolds && !Glass() ? MAX(0, MIN(1, (self->_simSearchShown - 16) / 18 - 1)) : 1; gone.alpha = 0; } completion:^(BOOL f) { if (gone != self->_search) [gone removeFromSuperview]; }];
  } else if (_search.superview == self) [self bringSubviewToFront:_search];
  if (!animated) { [old removeFromSuperview]; [self setNeedsLayout]; return; }
  [_leaving removeFromSuperview];  // of a change before this one that hasn't ended
  [UIView performWithoutAnimation:^{
    UIEdgeInsets e = self.safeAreaInsets;
    self->_content.frame = CGRectMake(e.left, self->_simPad + self.simPrompt, self.bounds.size.width - e.left - e.right, self.simRow + self->_simLarge);
    self->_content.alpha = 0;
  }];
  old.userInteractionEnabled = NO;
  _leaving = old; _way = d;
  if (!_simOwner) [self simMove];
}
// The part of a label that its text fills, in the bar.
- (CGRect)simTextOf:(UILabel *)l {
  CGFloat w = MIN(l.intrinsicContentSize.width, l.bounds.size.width), x = l.textAlignment == NSTextAlignmentCenter ? (l.bounds.size.width - w) / 2 : self.simRTL ? l.bounds.size.width - w : 0;
  return [l convertRect:CGRectMake(x, 0, w, l.bounds.size.height) toView:self];
}
// What brings a label with its text at `from` to where a text at `to` starts, `k` times as high and `kx` times as wide.
- (CGAffineTransform)simBring:(UILabel *)l from:(CGRect)from to:(CGRect)to wide:(CGFloat)kx scale:(CGFloat)k {
  CGPoint c = [l.superview convertPoint:l.center toView:self];
  CGFloat x = self.simRTL ? CGRectGetMaxX(from) : from.origin.x, tx = self.simRTL ? CGRectGetMaxX(to) : to.origin.x;
  return CGAffineTransformMake(kx, 0, 0, k, tx + kx * (c.x - x) - c.x, CGRectGetMidY(to) + k * (c.y - CGRectGetMidY(from)) - c.y);
}
// Measured on iOS 18.0: buttons fade in place, the upper page's title comes from 0.65 of the width, and the lower page's title turns into the
// back button's text. On 27.2 titles move with their pages.
- (void)simMove {
  _UINavigationBarContentView *old = _leaving, *now = _content, *upper = _way < 0 ? old : now, *lower = _way < 0 ? now : old;
  if (!old || old == now) return;
  const BOOL pop = _way < 0;
  UISearchBar *gone = _searchLeaving, *came = _searchCame ? _search : nil;
  _leaving = nil; _searchLeaving = nil; _searchCame = NO;
  const CGFloat w = [self simTrailing:self.bounds.size.width], side = [self simTrailing:self.bounds.size.width * (Glass() ? 1 : 0.65)];
  _UIButtonBarButton *b = [upper->_lefts.firstObject isKindOfClass:[_UIButtonBarButton class]] ? (id)upper->_lefts.firstObject : nil;
  UILabel *back = !Glass() ? b.simArrow ? b.simLabel : nil : nil;
  __block UILabel *title = nil;
  __block CGAffineTransform there = CGAffineTransformIdentity, here = there;
  [UIView performWithoutAnimation:^{
    [self layoutIfNeeded]; [now layoutIfNeeded]; [b layoutIfNeeded];
    title = lower->_large.text.length && lower->_largeClip.bounds.size.height > 8 ? lower->_large : lower->_title.text.length && !lower->_title.hidden && lower->_title.alpha > 0 ? lower->_title : nil;
    if (!back.text.length) title = nil;
    if (title) {
      CGRect t = [self simTextOf:title], k = [self simTextOf:back];
      CGFloat size = title.font.pointSize / MAX(1, back.font.pointSize);
      // The same text covers itself on the way, though one is bold.
      const CGFloat wide = [title.text isEqualToString:back.text] && t.size.width > 0 && k.size.width > 0 ? t.size.width / k.size.width : size;
      there = [self simBring:title from:t to:k wide:1 / wide scale:1 / size];
      here = [self simBring:back from:k to:t wide:wide scale:size];
      lower->_largeClip.clipsToBounds = NO;
    }
  }];
  // `at` is 0 while the lower page is in front and 1 while the upper one is.
  void (^place)(BOOL) = ^(BOOL up) {
    CGAffineTransform u = up ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(side, 0), l = up ? CGAffineTransformMakeTranslation(-w * 0.3, 0) : CGAffineTransformIdentity;
    upper->_title.transform = upper->_sub.transform = upper->_titleView.transform = u;
    upper->_large.transform = upper->_largeSub.transform = up ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(w, 0);
    if (!title) lower->_title.transform = lower->_large.transform = l;
    if (Glass()) lower->_sub.transform = lower->_largeSub.transform = l;
    if (title) { title.transform = up ? there : CGAffineTransformIdentity; back.transform = up ? CGAffineTransformIdentity : here; }
    upper.alpha = up; lower.alpha = !up;
  };
  UIView *arrow = title ? b.simArrow : nil;
  [UIView performWithoutAnimation:^{
    place(pop);
    if (!pop) arrow.alpha = 0;
    came.transform = CGAffineTransformMakeTranslation(pop ? -w : w, 0);
    if (self->_searching) now.alpha = 0;
  }];
  const BOOL searching = _searching;
  Push(^{
    place(!pop);
    if (searching) now.alpha = 0;
    came.transform = CGAffineTransformIdentity;
    gone.transform = CGAffineTransformMakeTranslation(pop ? w : -w, 0);
  }, ^(BOOL f) {
    [old removeFromSuperview];
    now->_largeClip.clipsToBounds = YES;
    for (UIView *v in @[ old->_titleView ?: old ]) if (v.superview == old) v.transform = CGAffineTransformIdentity;  // the app's view may be shown again
    if (gone) { gone.transform = CGAffineTransformIdentity; if (gone != self->_search && gone.superview == self) [gone removeFromSuperview]; }
  });
  // The arrow is there only for the last tenth of the way.
  if (arrow) [UIView animateWithDuration:pop ? 0.06 : 0.15 delay:pop ? 0 : 0.2 options:0 animations:^{ arrow.alpha = pop ? 0 : 1; } completion:nil];
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUINavigationBar]; }]; }
- (void)simPlaceUINavigationBar {
  [super layoutSubviews];
  // Behind the status bar too, for the bar of a navigation controller and for one whose delegate says that it is attached to the top.
  CGFloat top = _simOwner ? self.frame.origin.y : self.window && self.barPosition == UIBarPositionTopAttached ? MAX(0, [self convertPoint:CGPointZero toView:nil].y) : 0;
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
  _back.frame = CGRectMake(0, -top, w, top + h);
  _fade.frame = CGRectMake(0, -top, w, top);
  CGFloat px = 1 / UIScreen.mainScreen.scale;
  _line.frame = CGRectMake(0, top + h - (Glass() ? px : 0), w, px);
  UIEdgeInsets e = self.safeAreaInsets;  // the sides, on a phone on its side
  CGFloat x = e.left;
  w = MAX(0, w - e.left - e.right);
  if (!_content) return;  // no items yet: only the background
  _content.frame = CGRectMake(x, _simPad + self.simPrompt, w, self.simRow + _simLarge);
  [self simPlacePrompt];
  BOOL searching = _search && self.simSearching;
  if (searching != _searching) { _searching = searching; _content.alpha = searching ? 0 : 1; }
  _content.userInteractionEnabled = !searching;
  // A window that gets narrower or wider moves the field.
  // Asking for the room can lay out the bar, which then gets new content. So that comes first.
  NSArray *room = self.simRoomNow;
  if (_content && _content->_room && ![_content->_room isEqual:room]) { [self simReload]; _content.frame = CGRectMake(x, _simPad + self.simPrompt, w, self.simRow + _simLarge); }
  const BOOL symbol = self.simSearchIsNarrow && !self.simSearch.active;
  _search.simNoClose = Glass() && self.simTabsAway;
  [_simOwner.tabBarController simShowTabs];
  [self simPlaceTitles];
  if (_search.superview == self) _search.hidden = symbol;
  CGFloat taken = self.simSearchInline && !symbol ? self.simInlineWidth : 0;
  if (_content && _content->_taken != taken) { _content->_taken = taken; [_content setNeedsLayout]; }
  // Measured on iOS 18.0: 1 point below the titles, 8 below the top while searching.
  // From memory: a field that folds away gets lower from below, and its text fades first.
  if (self.simSearchInline) {
    _search.frame = CGRectMake(x + w - (Glass() ? BarSide(w) + 16 : 36) - self.simInlineWidth, _simPad + self.simPrompt + (Glass() ? 0 : (BarHeight() - FieldHeight()) / 2), self.simInlineWidth + 32 /* its own margins */, FieldHeight());
    if (_search.alpha < 1 && !_search.simComing) _search.alpha = 1;
  } else if (_simSearchFolds) {
    CGFloat tall = MAX(0, _simSearchShown - (SearchHeight() - FieldHeight()));
    _search.frame = CGRectMake(x, _simPad + self.simPrompt + self.simRow + _simLarge + (Glass() ? 0 : 1), w, tall);
    _search.alpha = Glass() ? tall > 0 : MAX(0, MIN(1, tall / 18 - 1));
  } else if (!self.simSearchFloats) {
    CGFloat tall = FieldHeight() + _search.simScopeHeight;
    _search.frame = CGRectMake(x, Glass() ? (searching ? 0 : h - tall - 10) : searching ? 8 : h - tall - (SearchHeight() - FieldHeight()) + 1, w, tall);
    if (_search.alpha < 1 && !_search.simComing) _search.alpha = 1;
  }
  [_content setNeedsLayout];
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e {
  if (!Glass()) return [super pointInside:p withEvent:e];
  if (_search.superview == self && CGRectContainsPoint(_search.frame, p)) return YES;
  UIView *v = [_content hitTest:[self convertPoint:p toView:_content] withEvent:e];  // glass bars let touches through between buttons
  return v != nil;
}
@end

#pragma mark Controller

UIScrollView *SIMScrollOf(UIViewController *c) {
  UIView *v = c.viewIfLoaded;
  UIScrollView *named = v ? [c contentScrollViewForEdge:NSDirectionalRectEdgeTop] : nil;
  if ([named isDescendantOfView:v]) return named;
  if ([v isKindOfClass:[UIScrollView class]]) return (UIScrollView *)v;
  UIView *first = v.subviews.firstObject;
  return [first isKindOfClass:[UIScrollView class]] ? (UIScrollView *)first : nil;
}

@interface UILayoutContainerView : UIView
@end
@implementation UILayoutContainerView
// The bar comes before what it covers.
- (NSArray *)simAccessibilityChildren { return self.subviews.reverseObjectEnumerator.allObjects; }
@end
@interface UINavigationTransitionView : UIView
/// Takes touches while the pages move and don't.
@property(nonatomic, weak) UIView *simThrough;
@end
@implementation UINavigationTransitionView
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
  UIView *t = _simThrough;
  if (!self.userInteractionEnabled && t && [t isDescendantOfView:self]) return [t hitTest:[t convertPoint:p fromView:self] withEvent:e];
  return [super hitTest:p withEvent:e];
}
@end
@interface UIViewControllerWrapperView : UIView { @package UIEdgeInsets _kept; CGSize _keptFrom; UIView *_dim; }
@property(nonatomic) CGFloat simDim;  // a page under another one is darker, by 10% at 1
- (void)simEndDim;
@end
@implementation UIViewControllerWrapperView
- (CGFloat)simDim { return _dim.alpha; }
- (void)setSimDim:(CGFloat)d {
  if (!_dim) [UIView performWithoutAnimation:^{
    UIView *v = self->_dim = [[UIView alloc] initWithFrame:self.bounds];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    v.backgroundColor = [UIColor colorWithWhite:0 alpha:0.1];
    v.userInteractionEnabled = NO;
    v.alpha = 0;
    [self addSubview:v];
  }];
  _dim.alpha = d;
}
- (void)simEndDim { [_dim removeFromSuperview]; _dim = nil; }
@end

@interface UINavigationController (SIMGestures) <UIGestureRecognizerDelegate>
@end
// Measured on iOS 27.2: 44 high, 10 from the sides and 20 above the bottom. Pages end 10 above it.
static CGFloat ToolbarHeight(void) { return SIMIsPad() ? 50 : 49; }  // measured on iOS 18.0, on phones with a home indicator
@implementation UINavigationController { NSMutableArray<UIViewController *> *_goneUnseen; BOOL _unseen, _starting; NSMutableArray<dispatch_block_t> *_later; UIPanGestureRecognizer *_swipe; UITapGestureRecognizer *_hideTap; BOOL _hidTools;  UIControl *_results; UIViewController *_shownResults;  // of a search, over the page

  NSMutableArray<UIViewController *> *_stack;
  UINavigationTransitionView *_container;
  UIViewControllerWrapperView *_wrapper;   // holds the shown controller's view
  UIViewController *_shown;
  dispatch_block_t _finish;                // ends the running transition now
  UIPanGestureRecognizer *_edge;
  UIViewControllerWrapperView *_under;     // what an edge swipe uncovers
  NSArray<UIViewController *> *_settled;   // the pages before the running transition
}
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) [self simSetUp];
  return self;
}
- (void)simSetUp { _stack = [NSMutableArray new]; self.navigationBar = [UINavigationBar new]; _toolbarHidden = YES; _toolbar = [UIToolbar new]; }
// Read-only for apps, but storyboards name classes for the bars, and apps set them with setValue(_:forKey:).
- (void)setNavigationBar:(UINavigationBar *)b {
  UINavigationBar *old = _navigationBar;
  if (b == old || !b) return;
  _navigationBar = b; old.simOwner = nil; b.simOwner = self;
  if (old.items.count) [b simShow:old.items direction:0 animated:NO];
  [self simPut:b for:old];
}
- (void)setToolbar:(UIToolbar *)b {
  UIToolbar *old = _toolbar;
  if (b == old || !b) return;
  _toolbar = b;
  if (old.items.count) b.items = old.items;
  [self simPut:b for:old];
}
- (void)simPut:(UIView *)b for:(UIView *)old {
  if (!old.superview) return;
  b.frame = old.frame; b.hidden = old.hidden;
  [old.superview insertSubview:b aboveSubview:old];
  [old removeFromSuperview];
  [self.view setNeedsLayout];
}
- (instancetype)initWithNavigationBarClass:(Class)n toolbarClass:(Class)t {
  if ((self = [super initWithNibName:nil bundle:nil])) {
    [self simSetUp];
    if (n) self.navigationBar = [n new];
    if (t) self.toolbar = [t new];
  }
  return self;
}
- (instancetype)initWithRootViewController:(UIViewController *)r { if ((self = [super initWithNibName:nil bundle:nil])) { [self simSetUp]; [self pushViewController:r animated:NO]; } return self; }
- (void)showViewController:(UIViewController *)vc sender:(id)sender { [self pushViewController:vc animated:YES]; }
- (void)loadView {
  UIView *v = [[UILayoutContainerView alloc] initWithFrame:SIMWindowBounds()];
  _container = [[UINavigationTransitionView alloc] initWithFrame:v.bounds];
  _container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  _container.clipsToBounds = YES;
  [v addSubview:_container];
  [v addSubview:_navigationBar];
  _toolbar.hidden = _toolbarHidden;
  [v addSubview:_toolbar];
  _edge = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(simEdge:)];
  _edge.delegate = self;
  [v addGestureRecognizer:_edge];
  self.view = v;
}
- (void)viewDidLoad { [super viewDidLoad]; [self simShowTabs:0 animated:NO]; }
- (UIGestureRecognizer *)interactivePopGestureRecognizer { return _edge; }
- (UIGestureRecognizer *)interactiveContentPopGestureRecognizer { return _edge; }
// The bar decides, by its style; without one, or for hiding, it is the page.
- (UIViewController *)childViewControllerForStatusBarStyle { return self.navigationBarHidden ? self.topViewController : nil; }
- (UIViewController *)childViewControllerForStatusBarHidden { return self.topViewController; }
- (UIStatusBarStyle)preferredStatusBarStyle { return self.navigationBar.barStyle == UIBarStyleBlack ? UIStatusBarStyleLightContent : UIStatusBarStyleDefault; }
- (UIViewController *)topViewController { return _stack.lastObject; }
- (UIViewController *)visibleViewController { return _stack.lastObject; }
- (NSArray *)viewControllers { return [_stack copy]; }
- (void)simFinishNow { if (_finish) _finish(); }
- (void)setViewControllers:(NSArray *)v { [self setViewControllers:v animated:NO]; }
- (void)setViewControllers:(NSArray<UIViewController *> *)v animated:(BOOL)a {
  if (_finish) _finish();
  NSArray *old = [_stack copy];
  for (UIViewController *c in old) if (![v containsObject:c]) [c willMoveToParentViewController:nil];
  int d = [old containsObject:v.lastObject] ? -1 : 1;
  [_stack setArray:v ?: @[]];
  for (UIViewController *c in v) if (![old containsObject:c]) [self addChildViewController:c];
  [self simShowTabs:d animated:a gone:old];
}
- (void)pushViewController:(UIViewController *)c animated:(BOOL)a {
  if ([_stack containsObject:c]) [NSException raise:NSInvalidArgumentException format:@"Pushing the same view controller instance more than once is not supported (%@)", c];
  if (_finish) _finish();
  [self addChildViewController:c];
  [_stack addObject:c];
  [self simShowTabs:1 animated:a];
}
- (UIViewController *)popViewControllerAnimated:(BOOL)a { return _stack.count < 2 ? nil : [self popToViewController:_stack[_stack.count - 2] animated:a].lastObject; }
- (NSArray *)popToRootViewControllerAnimated:(BOOL)a { return _stack.count < 2 ? @[] : [self popToViewController:_stack[0] animated:a]; }
- (NSArray *)popToViewController:(UIViewController *)c animated:(BOOL)a {
  NSUInteger i = [_stack indexOfObjectIdenticalTo:c];
  if (i == NSNotFound) [NSException raise:NSInternalInconsistencyException format:@"Tried to pop to a view controller that doesn't exist."];
  if (_finish) _finish();
  NSArray<UIViewController *> *gone = [_stack subarrayWithRange:NSMakeRange(i + 1, _stack.count - i - 1)];
  for (UIViewController *g in gone) [g willMoveToParentViewController:nil];
  [_stack removeObjectsInArray:gone];
  [self simShowTabs:-1 animated:a gone:gone];
  return gone;
}
- (UIScrollView *)simScrollOf:(UIViewController *)c { return SIMScrollOf(c); }
- (void)simShowTabs:(int)d animated:(BOOL)a { [self simShowTabs:d animated:a gone:nil]; }
// The tab bar's height, unless this page hides it.
- (BOOL)simHidesTabs:(UIViewController *)c {
  NSUInteger n = [_stack indexOfObjectIdenticalTo:c];
  if (n == NSNotFound) return NO;
  for (NSUInteger i = 1; i <= n; i++) if (_stack[i].hidesBottomBarWhenPushed) return YES;
  return NO;
}
- (CGFloat)simTabsFor:(UIViewController *)c { return [self simHidesTabs:c] ? 0 : self.tabBarController.simBarHeight; }
// A page that hides the bars at the bottom can still ask for the toolbar once it is pushed.
static const char kAsksForTools;
- (BOOL)simToolsFor:(UIViewController *)c { return !_toolbarHidden && (![self simHidesTabs:c] || objc_getAssociatedObject(c, &kAsksForTools)); }
- (CGFloat)simBottomFor:(UIViewController *)c {
  if (!c) return 0;
  CGFloat tabs = [self simTabsFor:c];
  return tabs + (![self simToolsFor:c] ? 0 : !Glass() ? ToolbarHeight() : tabs ? 56 : SIMScreenSafeArea().bottom > 0 ? PadToolbar() ? 74 - SIMScreenSafeArea().bottom : 42 : 64 /* as far as the top of the buttons */);
}
// What a page's safe area leaves to the bars. Measured on iOS 18.0 and 27.2: a solid tab bar doesn't count for a page that goes on under it.
- (CGFloat)simRoomFor:(UIViewController *)c {
  CGFloat room = [self simBottomFor:c];
  UITabBarController *t = self.tabBarController;
  return room > 0 && !t.tabBar.translucent && c.extendedLayoutIncludesOpaqueBars && (c.edgesForExtendedLayout & UIRectEdgeBottom) ? room - t.simBarHeight : room;
}
- (UIViewController *)simShown { return _shown; }
- (UIViewControllerWrapperView *)simWrap:(UIViewController *)c {
  UIViewControllerWrapperView *w = [[UIViewControllerWrapperView alloc] initWithFrame:_container.bounds];
  w.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  UIView *v = c.view;
  // Back under the bar as it was, so that a scroll view keeps its place.
  NSValue *last = objc_getAssociatedObject(c, @selector(simWrap:));
  w.simBarInsets = last ? last.UIEdgeInsetsValue : UIEdgeInsetsMake(0, 0, [self simRoomFor:c], 0);
  v.frame = w.bounds;
  v.autoresizingMask = w.autoresizingMask;
  [w addSubview:v];
  [self simFit:c in:w];
  return w;
}
// A page starts below a bar that isn't translucent, and below any bar if it says that it doesn't extend there.
// What its view then doesn't cover is no longer in its safe area.
- (UIEdgeInsets)simKeptFrom:(UIViewController *)c in:(UIViewControllerWrapperView *)w {
  UIEdgeInsets kept = UIEdgeInsetsZero, safe = self.view.window ? self.view.safeAreaInsets : SIMScreenSafeArea();
  BOOL opaque = !c.extendedLayoutIncludesOpaqueBars; UIRectEdge edges = c.edgesForExtendedLayout;
  if (!self.simNoBar && w.simBarInsets.top > 0 && (!(edges & UIRectEdgeTop) || (opaque && !_navigationBar.translucent))) kept.top = safe.top + w.simBarInsets.top;
  BOOL tools = [self simToolsFor:c], tabs = [self simTabsFor:c] > 0;
  BOOL solid = (tools && !_toolbar.translucent) || (tabs && !self.tabBarController.tabBar.translucent);
  if ((tools || tabs) && w.simBarInsets.bottom > 0 && (!(edges & UIRectEdgeBottom) || (opaque && solid))) kept.bottom = safe.bottom + w.simBarInsets.bottom;
  return kept;
}
- (void)simFit:(UIViewController *)c in:(UIViewControllerWrapperView *)w {
  if (!w || c.viewIfLoaded.superview != w) return;
  UIEdgeInsets kept = [self simKeptFrom:c in:w];
  // The first time can come before the window, when there is no size to take the bars from.
  if (UIEdgeInsetsEqualToEdgeInsets(kept, w->_kept) && (UIEdgeInsetsEqualToEdgeInsets(kept, UIEdgeInsetsZero) || CGSizeEqualToSize(w->_keptFrom, w.bounds.size))) return;
  w->_kept = kept; w->_keptFrom = w.bounds.size;
  c.view.frame = UIEdgeInsetsInsetRect(w.bounds, kept);
}
// A page can push another one while it is told that it appears. That waits until this transition has started, and ends it.
- (void)simShowTabs:(int)d animated:(BOOL)a gone:(NSArray<UIViewController *> *)gone {
  __weak UINavigationController *me = self;
  // Off the screen, a page's view is loaded when this one is laid out or appears, and not inside of the call that changed the stack.
  if (_container && !_starting && !self.view.window) {
    _unseen = YES;
    if (!_goneUnseen) _goneUnseen = [NSMutableArray new];
    for (UIViewController *g in gone) {
      if ([_stack containsObject:g]) continue;
      if (g == _shown) [_goneUnseen addObject:g]; else [g removeFromParentViewController];
    }
    [self.view setNeedsLayout];
    return;
  }
  if (_unseen) [self simShowUnseen];
  if (_starting) {
    if (!_later) _later = [NSMutableArray new];
    [_later addObject:^{ UINavigationController *n = me; if (n->_finish) n->_finish(); [n simStartTop:d animated:a gone:gone]; }];
    return;
  }
  _starting = YES;
  [self simStartTop:d animated:a gone:gone];
  while (_later.count) { dispatch_block_t next = _later[0]; [_later removeObjectAtIndex:0]; next(); }
  _starting = NO;
}
- (void)simShowUnseen {
  if (!_unseen || _starting) return;
  NSArray *gone = _goneUnseen;
  _unseen = NO; _goneUnseen = nil;
  _starting = YES;
  [self simStartTop:1 animated:NO gone:gone];
  while (_later.count) { dispatch_block_t next = _later[0]; [_later removeObjectAtIndex:0]; next(); }
  _starting = NO;
}
- (void)simBeginAppear:(BOOL)a { [self simShowUnseen]; [super simBeginAppear:a]; }
- (void)viewWillLayoutSubviews { [self simShowUnseen]; [super viewWillLayoutSubviews]; }
- (void)simStartTop:(int)d animated:(BOOL)a gone:(NSArray<UIViewController *> *)gone {
  UIViewController *to = _stack.lastObject, *from = _shown;
  NSMutableArray *items = [NSMutableArray new];
  for (UIViewController *c in _stack) [items addObject:c.navigationItem];
  if (!_container || to == from) {
    [_navigationBar simShow:items direction:d animated:NO];
    [self.viewIfLoaded setNeedsLayout];
    for (UIViewController *g in gone) if (![_stack containsObject:g]) [g removeFromParentViewController];
    if (d > 0) [to didMoveToParentViewController:self];
    _settled = [_stack copy];
    return;
  }
  a = a && from && to && self.view.window && UIView.areAnimationsEnabled;
  id<UINavigationControllerDelegate> del = _delegate;
  if (to && [del respondsToSelector:@selector(navigationController:willShowViewController:animated:)]) [del navigationController:self willShowViewController:to animated:a];
  SIMPageTransition *x = nil;
  NSArray *before = _settled;
  _settled = [_stack copy];
  if (a && !_under && [del respondsToSelector:@selector(navigationController:animationControllerForOperation:fromViewController:toViewController:)]) {
    id<UIViewControllerAnimatedTransitioning> own = [del navigationController:self animationControllerForOperation:d < 0 ? UINavigationControllerOperationPop : UINavigationControllerOperationPush fromViewController:from toViewController:to];
    if (own) {
      x = [SIMPageTransition new];
      x.container = _container; x.from = from; x.to = to; x.simAnimator = own;
      if ([del respondsToSelector:@selector(navigationController:interactionControllerForAnimationController:)]) x.simInteractor = [del navigationController:self interactionControllerForAnimationController:own];
    }
  }
  SIMZoom *zoom = a && !_under && !x ? [SIMZoom zoomFor:d < 0 ? from : to] : nil;
  if (zoom) {
    x = [SIMPageTransition new];
    x.container = _container; x.from = from; x.to = to; x.simAnimator = zoom; x.simInteractor = zoom.interactor;
  }
  NSTimeInterval time = x ? [x.simAnimator transitionDuration:x] : PushTime();
  BOOL visible = self.view.window != nil;
  if (a) to.simInTransition = from.simInTransition = YES;
  if (d < 0) from.movingFromParentViewController = YES;
  if (visible) { [from simBeginDisappear:a]; }
  SIMTransitionCoordinator *k = [SIMTransitionCoordinator beginIn:_container from:from to:to animated:a duration:time];
  x.simCoordinator = k;
  UIViewControllerWrapperView *old = _wrapper, *now = _under;
  BOOL uncovered = now != nil;
  if (visible && !uncovered) [from.viewIfLoaded endEditing:YES];  // the keyboard leaves with the page
  _under = nil;
  if (to && !uncovered) {
    now = [self simWrap:to];
    if (visible) [to simBeginAppear:a];
    if (x) {} else if (d < 0 && old) [_container insertSubview:now belowSubview:old]; else [_container addSubview:now];
  }
  _wrapper = now; _shown = to;
  [_toolbar setItems:to.toolbarItems animated:a];
  UITabBarController *tabs = self.tabBarController;
  // The tab bar moves with the page that shows it.
  BOOL hides = [self simHidesTabs:to];
  if (a && !uncovered && tabs && hides != tabs.simBarAway) [tabs simCarryBar:hides ? old : now];
  if (!x) [_navigationBar simShow:items direction:d animated:a];
  UIScrollView *s = [self simScrollOf:to];
  [self simScrollOf:from].simBarOwner = nil;
  [self simLayoutBarFor:s fresh:YES];
  if (!x && a) [_navigationBar simMove];
  s.simBarOwner = self;
  __weak UINavigationController *me = self;
  __block BOOL ended = NO;  // the animation reports its end also after the next transition has cut it short
  dispatch_block_t done = ^{
    UINavigationController *n = me;
    if (!n || ended || (a && !n->_finish)) return;
    ended = YES;
    n->_finish = nil;
    if (x) {
      BOOL undo = x.transitionWasCancelled;
      from.view.simBarInsets = to.view.simBarInsets = UIEdgeInsetsZero;
      [(undo ? to : from).view removeFromSuperview];
      UIViewControllerWrapperView *stay = undo ? old : now;
      UIView *v = (undo ? from : to).view;
      v.frame = UIEdgeInsetsInsetRect(stay.bounds, stay->_kept);
      [stay addSubview:v];
      stay.frame = n->_container.bounds;
      [n->_container addSubview:stay];
      if ([x.simAnimator respondsToSelector:@selector(animationEnded:)]) [x.simAnimator animationEnded:!undo];
      if (undo) { [n simUndo:before direction:d from:from to:to wrapper:old]; [tabs simSettleBar]; [k end]; return; }
    }
    [old removeFromSuperview];
    [from.viewIfLoaded removeFromSuperview];
    now.transform = CGAffineTransformIdentity;
    [now simEndDim];
    n->_container.userInteractionEnabled = YES;
    to.simInTransition = from.simInTransition = NO;
    if (a) { [from simEndDisappear]; [to simEndAppear]; }
    [tabs simSettleBar];
    for (UIViewController *g in gone) if (![n->_stack containsObject:g]) [g removeFromParentViewController];
    if (d > 0) [to didMoveToParentViewController:n];
    if (to && [del respondsToSelector:@selector(navigationController:didShowViewController:animated:)]) [del navigationController:n didShowViewController:to animated:a];
    [k end];
  };
  if (!a) { [k run]; done(); return; }
  _finish = done;
  _container.userInteractionEnabled = NO;
  _container.simThrough = tabs && !hides ? tabs.tabBar : nil;  // a tab bar that comes back can be used at once
  if (x) {
    // While both lie in the container themselves, each has the bars' space that its view covers.
    UIEdgeInsets a = old.simBarInsets, b = now.simBarInsets, ka = old->_kept, kb = now->_kept;
    if (ka.top > 0) a.top = 0;
    if (ka.bottom > 0) a.bottom = 0;
    if (kb.top > 0) b.top = 0;
    if (kb.bottom > 0) b.bottom = 0;
    from.view.simBarInsets = a;
    to.view.simBarInsets = b;
    from.view.frame = UIEdgeInsetsInsetRect(_container.bounds, ka);
    x.fromKept = ka; x.toKept = kb;
    [_container addSubview:from.view];
    [old removeFromSuperview];
    x.complete = ^(BOOL f) { done(); };
    UINavigationBar *bar = _navigationBar;
    [x simStart:time alongside:^{ [bar simShow:items direction:d animated:YES]; [bar simMove]; [k run]; }];
    return;
  }
  CGFloat w = [_container simTrailing:_container.bounds.size.width];
  CGAffineTransform right = CGAffineTransformMakeTranslation(w, 0), left = CGAffineTransformMakeTranslation(-w * 0.3, 0);
  if (!uncovered) [UIView performWithoutAnimation:^{ now.transform = d < 0 ? left : right; [now layoutIfNeeded]; if (d < 0) now.simDim = 1; }];
  Push(^{
    now.transform = CGAffineTransformIdentity;
    old.transform = d < 0 ? right : left;
    if (d < 0) now.simDim = 0; else old.simDim = 1;
    [k run];
  }, ^(BOOL f) { done(); });
}

// An interactive transition was given up: everything as it was.
- (void)simUndo:(NSArray<UIViewController *> *)before direction:(int)d from:(UIViewController *)from to:(UIViewController *)to wrapper:(UIViewControllerWrapperView *)old {
  [to simBeginDisappear:YES]; [from simBeginAppear:YES];
  for (UIViewController *c in _stack) if (![before containsObject:c]) { [c willMoveToParentViewController:nil]; [c removeFromParentViewController]; }
  [_stack setArray:before];
  _settled = before;
  _wrapper = old; _shown = from;
  _container.userInteractionEnabled = YES;
  to.simInTransition = from.simInTransition = NO;
  [to simEndDisappear]; [from simEndAppear];
  NSMutableArray *items = [NSMutableArray new];
  for (UIViewController *c in _stack) [items addObject:c.navigationItem];
  [_navigationBar simShow:items direction:-d animated:NO];
  [_toolbar setItems:from.toolbarItems animated:NO];
  UIScrollView *s = [self simScrollOf:from];
  [self simScrollOf:to].simBarOwner = nil;
  [self simLayoutBarFor:s fresh:YES];
  s.simBarOwner = self;
}

#pragma mark Bar layout
// Also when the app hides the bar itself, which keeps the swipe back. Pages then start at the top too. (From memory of iOS, not measured.)
- (BOOL)simNoBar { return _navigationBarHidden || _navigationBar.hidden; }
- (CGFloat)simLargeHeight { return !self.simNoBar && [_navigationBar simWantsLarge] && !_navigationBar.simSearching && !_navigationBar.simSearchesInline ? LargeHeight() + _navigationBar.simLargeSub : 0; }
- (CGFloat)simSearchFold { return !self.simNoBar && _navigationBar.simSearchFolds ? SearchHeight() : 0; }
- (void)simLayoutBarFor:(UIScrollView *)s fresh:(BOOL)fresh {
  if (!_wrapper) return;
  UINavigationItem *item = _navigationBar.topItem;
  _navigationBar.simSearchFolds = s && !_navigationBar.simSearchInline && item.searchController && !item.searchController.active && item.hidesSearchBarWhenScrolling && !_navigationBar.simSearchFloats;
  item.searchController.searchBar.simFoldsAway = item.hidesSearchBarWhenScrolling && !_navigationBar.simSearchInline;
  [self.tabBarController simUpdateField];
  [_navigationBar simHomeSearch];
  CGFloat top = self.view.safeAreaInsets.top, w = self.view.bounds.size.width;
  if (!self.view.window) top = SIMScreenSafeArea().top;
  // Under a tall status bar, iOS 18 starts the bar a little above the safe area.
  CGFloat lift = !Glass() && !self.simNoBar && top > 50 ? 16.0 / 3 : 0;
  // On iOS 27.2 the bar starts 16 points below the top of a sheet, 10 on an iPad.
  if (Glass() && !self.simNoBar && self.view.window && top == 0 && self.traitCollection.userInterfaceLevel == UIUserInterfaceLevelElevated) lift = SIMOnPad() ? -10 : -16;
  top -= lift;
  // Measured on iOS 18.0: in a sheet, 6 points of space above and below the items.
  _navigationBar.simPad = !Glass() && self.view.window && top == 0 && self.traitCollection.userInterfaceLevel == UIUserInterfaceLevelElevated ? (SIMIsPad() ? 3 : 6) : 0;
  CGFloat fixed = _navigationBar.simFixedHeight, h = self.simNoBar ? 0 : fixed, title = self.simLargeHeight, large = title + self.simSearchFold, shown = title;
  // Counted from the top of the wrapper, also when the page starts below the bar.
  CGFloat y = s ? s.contentOffset.y - (s.contentOffset.y != 0 ? _wrapper->_kept.top : 0) : 0;
  // A scroll view that has been placed keeps its position; a new one starts at its top.
  BOOL placed = s && y != 0;
  // One that is at its top, and so far knows only of the status bar, has not been scrolled.
  if (fresh && placed && s.simTopSlack == 0 && s.contentOffset.y <= -s.adjustedContentInset.top + 0.5) placed = NO;
  if (placed) shown = MAX(0, -y - top - h - s.simOwnTop);
  if (!large) shown = 0; else if (!title) shown = MIN(shown, large);
  CGFloat extra = MIN(shown, large);
  s.simTopSlack = large - extra;
  _wrapper.simBarInsets = UIEdgeInsetsMake(h + extra - lift, 0, [self simRoomFor:_shown] + (_navigationBar.simSearchFloats && !self.tabBarController ? kFloatingSearch : 0), 0);
  if (_shown) objc_setAssociatedObject(_shown, @selector(simWrap:), [NSValue valueWithUIEdgeInsets:_wrapper.simBarInsets], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [self simFit:_shown in:_wrapper];
  // Out of sight below the screen when the page has none, so that it slides.
  BOOL tools = [self simToolsFor:_shown];
  CGFloat tabs = [self simTabsFor:_shown];
  CGFloat under = (self.view.window ? self.view.safeAreaInsets.bottom : SIMScreenSafeArea().bottom) + (tools ? tabs : 0);
  // On iOS 27.2 the buttons reach into the safe area at the bottom, like a tab bar's.
  _toolbar.simFloats = Glass() && !(tools ? tabs : self.tabBarController.simBarHeight);
  CGFloat bar = Glass() ? PadToolbar() && _toolbar.simFloats ? 44 : 48 : ToolbarHeight();
  if (!Glass() && SIMIsPad() && tools && !tabs) under = MIN(under, 20);  // measured on iOS 18.0; pages still keep the whole of it free
  if (_toolbar.simFloats) under = under > 0 ? PadToolbar() ? 20 : 28 : 16;
  _toolbar.frame = CGRectMake(0, self.view.bounds.size.height - (tools ? under + bar : -1), w, bar);
  if (SIMIsPad() && !Glass()) _toolbar.simClear = !s || s.contentSize.height - s.contentOffset.y <= s.bounds.size.height - s.adjustedContentInset.bottom + 0.5;
  _navigationBar.frame = CGRectMake(0, _navigationBarHidden ? -fixed - MAX(0, top) : top, w, fixed + shown);
  // Pulling past the top makes room for the title, not for the field.
  _navigationBar.simSearchShown = MAX(0, MIN(self.simSearchFold, shown - title));
  _navigationBar.simLarge = shown - _navigationBar.simSearchShown;
  _navigationBar.simShowsBackground = placed && y > -(top + h) + 0.5 && !s.simVeiledTop;
  [self.tabBarController simUpdateBackground];
}
- (void)simSearchChanged:(UISearchController *)search {
  UIScrollView *s = [self simScrollOf:_shown];
  BOOL resting = !s || s.contentOffset.y <= -s.adjustedContentInset.top + 0.5;
  [UIView animateWithDuration:0.25 animations:^{
    [self simLayoutBarFor:s fresh:NO];
    if (resting && s) { [s setContentOffset:CGPointMake(s.contentOffset.x, -s.adjustedContentInset.top - s.simTopSlack)]; [self simLayoutBarFor:s fresh:NO]; }
    [self->_navigationBar setNeedsLayout];
    [self->_navigationBar layoutIfNeeded];
  }];
  [self simUpdateResults:search];
}
- (void)simUpdateResults:(UISearchController *)search {
  UIViewController *results = search.searchResultsController;
  BOOL on = search.active && search == _shown.navigationItem.searchController, some = search.searchBar.text.length > 0;
  BOOL show = on && results && (search.showsSearchResultsController || (some && search.automaticallyShowsSearchResultsController));
  UIViewController *list = on ? search.simSuggestions : nil;
  if (_results && _shownResults != (list ?: show ? results : nil)) [_shownResults.viewIfLoaded removeFromSuperview];
  _shownResults = nil;
  if (list) { results = list; show = YES; }
  if (show) _shownResults = results;
  BOOL dim = on && !show && search.obscuresBackgroundDuringPresentation;
  if (!show && !dim) {
    UIView *old = _results;
    _results = nil;
    [UIView animateWithDuration:0.25 animations:^{ old.alpha = 0; } completion:^(BOOL f) { [old removeFromSuperview]; }];
    return;
  }
  if (!_results) {
    UIControl *c = [[UIControl alloc] initWithFrame:self.view.bounds];
    [c addTarget:self action:@selector(simEndSearch) forControlEvents:UIControlEventTouchUpInside];
    c.alpha = 0;
    _results = c;
    [self.view insertSubview:c aboveSubview:_container];
    [UIView animateWithDuration:0.25 animations:^{ c.alpha = 1; }];
  }
  // The dimming covers the whole screen, under the search field, and stays while someone types. Measured on iOS 18.
  _results.backgroundColor = dim ? [UIColor colorWithWhite:0 alpha:0.15] : nil;
  CGRect all = self.view.bounds;
  _results.frame = all;
  _results.simBarInsets = _wrapper.simBarInsets;
  if (!show) return;
  if (results.view.superview != _results) { results.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; [_results addSubview:results.view]; }
  results.view.frame = _results.bounds;
  _navigationBar.simShowsBackground = YES;
}
- (void)simEndSearch { _navigationBar.topItem.searchController.active = NO; }
- (void)simContentScrolled:(UIScrollView *)s {
  if (s != [self simScrollOf:_shown]) return;
  [self simLayoutBarFor:s fresh:NO];
  // How far and how fast is from memory.
  if (!_hidesBarsOnSwipe || !s.dragging) return;
  CGFloat by = [s.panGestureRecognizer translationInView:s].y, v = [s.panGestureRecognizer velocityInView:s].y;
  if (by < -20 && v < 0) [self simHideBars:YES]; else if (by > 20 && v > 0) [self simHideBars:NO];
}
- (void)simHideBars:(BOOL)hide {
  if (hide == _navigationBarHidden) return;
  if (hide) _hidTools = !_toolbarHidden;
  [self setNavigationBarHidden:hide animated:YES];
  if (_hidTools) [self setToolbarHidden:hide animated:YES];
}
- (UIPanGestureRecognizer *)barHideOnSwipeGestureRecognizer { return [self simScrollOf:_shown].panGestureRecognizer ?: (_swipe ?: (_swipe = [UIPanGestureRecognizer new])); }
- (UITapGestureRecognizer *)barHideOnTapGestureRecognizer {
  if (!_hideTap) { _hideTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(simTapped)]; _hideTap.cancelsTouchesInView = NO; _hideTap.enabled = _hidesBarsOnTap; [_container addGestureRecognizer:_hideTap]; }
  return _hideTap;
}
- (void)simTapped { [self simHideBars:!_navigationBarHidden]; }
- (void)setHidesBarsOnTap:(BOOL)h { _hidesBarsOnTap = h; if (h) [self loadViewIfNeeded]; if (h || _hideTap) self.barHideOnTapGestureRecognizer.enabled = h; }
- (void)setHidesBarsWhenKeyboardAppears:(BOOL)h {
  if (h == _hidesBarsWhenKeyboardAppears) return;
  _hidesBarsWhenKeyboardAppears = h;
  if (h) [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(simKeyboardCame) name:UIKeyboardWillShowNotification object:nil];
  else [NSNotificationCenter.defaultCenter removeObserver:self name:UIKeyboardWillShowNotification object:nil];
}
- (void)simKeyboardCame { if (self.viewIfLoaded.window) [self simHideBars:YES]; }
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UIScrollView *s = [self simScrollOf:_shown];
  if (s && !s.simBarOwner) s.simBarOwner = self;
  [self simLayoutBarFor:s fresh:NO];
  if (_results) [self simUpdateResults:_navigationBar.topItem.searchController];
}
- (void)setNavigationBarHidden:(BOOL)h { [self setNavigationBarHidden:h animated:NO]; }
- (void)setNavigationBarHidden:(BOOL)h animated:(BOOL)a {
  if (h == _navigationBarHidden) return;
  _navigationBarHidden = h;
  if (!self.viewIfLoaded) return;
  if (!h) _navigationBar.hidden = NO;
  [UIView animateWithDuration:a ? 0.2 : 0 animations:^{
    [self simLayoutBarFor:[self simScrollOf:self->_shown] fresh:NO];
    [self->_navigationBar layoutIfNeeded];
  } completion:^(BOOL f) { self->_navigationBar.hidden = self->_navigationBarHidden; }];
}

- (void)setToolbarHidden:(BOOL)h { [self setToolbarHidden:h animated:NO]; }
- (void)setToolbarHidden:(BOOL)h animated:(BOOL)a {
  UIViewController *top = _stack.lastObject;
  BOOL asked = top && objc_getAssociatedObject(top, &kAsksForTools);
  if (top) objc_setAssociatedObject(top, &kAsksForTools, h ? nil : @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  if (h == _toolbarHidden && (h || asked || ![self simHidesTabs:top])) return;
  _toolbarHidden = h;
  if (!self.viewIfLoaded) return;
  if (!h) { _toolbar.hidden = NO; [_toolbar layoutIfNeeded]; }
  [UIView animateWithDuration:a ? 0.2 : 0 animations:^{
    [self simLayoutBarFor:[self simScrollOf:self->_shown] fresh:NO];
    [self->_wrapper layoutIfNeeded];
  } completion:^(BOOL f) { self->_toolbar.hidden = self->_toolbarHidden; }];
}

#pragma mark Swipe back
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t { return _stack.count > 1 && !_finish && [self.view simAcross:[t locationInView:self.view].x] < 24; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  CGPoint v = [_edge velocityInView:self.view];
  // An app with its own animations brings its own gesture too.
  if ([_delegate respondsToSelector:@selector(navigationController:animationControllerForOperation:fromViewController:toViewController:)]) return NO;
  if ([SIMZoom zoomFor:self.topViewController]) return NO;
  return [self.view simTrailing:v.x] > fabs(v.y) && !_navigationBarHidden && !self.topViewController.navigationItem.hidesBackButton;
}
- (void)simEdge:(UIPanGestureRecognizer *)g {
  CGFloat w = _container.bounds.size.width, x = MAX(0, [self.view simTrailing:[g translationInView:self.view].x]);
  UIViewController *below = _stack.count > 1 ? _stack[_stack.count - 2] : nil;
  if (g.state == UIGestureRecognizerStateBegan && below && !_under) {
    below.simInTransition = YES;
    [below simBeginAppear:YES];
    _under = [self simWrap:below];
    [_container insertSubview:_under belowSubview:_wrapper];
    if (self.tabBarController.simBarAway && ![self simHidesTabs:below]) [self.tabBarController simCarryBar:_under];
  }
  if (!_under) return;
  if (g.state == UIGestureRecognizerStateEnded && (x > w / 2 || [self.view simTrailing:[g velocityInView:self.view].x] > 300)) { [self popViewControllerAnimated:YES]; return; }
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) {
    _wrapper.transform = CGAffineTransformMakeTranslation([_container simTrailing:x], 0);
    _under.transform = CGAffineTransformMakeTranslation([_container simTrailing:-0.3 * (w - x)], 0);
    _under.simDim = w > 0 ? MAX(0, 1 - x / w) : 0;
    return;
  }
  UIViewControllerWrapperView *u = _under;
  _under = nil;
  [below simBeginDisappear:YES];
  [UIView animateWithDuration:0.25 animations:^{
    self->_wrapper.transform = CGAffineTransformIdentity;
    u.transform = CGAffineTransformMakeTranslation([self->_container simTrailing:-0.3 * w], 0);
    u.simDim = 1;
  } completion:^(BOOL f) { [self.tabBarController simSettleBar]; [u removeFromSuperview]; below.simInTransition = NO; [below simEndDisappear]; }];
}
- (void)dealloc {}  // its own, for apps that swap it
@end

@implementation UIViewController (UINavigationControllerItem)
- (UINavigationItem *)navigationItem {
  UINavigationItem *i = objc_getAssociatedObject(self, @selector(navigationItem));
  if (!i) {
    i = [[UINavigationItem alloc] initWithTitle:self.title];
    objc_setAssociatedObject(self, @selector(navigationItem), i, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  return i;
}
- (UINavigationController *)navigationController {
  for (UIViewController *p = self.parentViewController; p; p = p.parentViewController) if ([p isKindOfClass:[UINavigationController class]]) return (id)p;
  return nil;
}
- (NSArray *)toolbarItems { return objc_getAssociatedObject(self, @selector(toolbarItems)); }
- (void)setToolbarItems:(NSArray *)i { [self setToolbarItems:i animated:NO]; }
- (void)setToolbarItems:(NSArray *)i animated:(BOOL)a {
  objc_setAssociatedObject(self, @selector(toolbarItems), i, OBJC_ASSOCIATION_COPY_NONATOMIC);
  UINavigationController *n = self.navigationController;
  if (n.simShown == self) [n.toolbar setItems:i animated:a];
}
@end

#pragma mark UIToolbar

@implementation UIToolbar {
  BOOL _simClear;  // nothing lies under it
  BOOL _simFloats;
  UIImage *_backImage, *_shadowImage;
  BOOL _placing, _simOver;  // above the keyboard
  _UIBarBackground *_back; UIView *_line; NSArray<UIView *> *_views; NSArray<NSArray<UIView *> *> *_groups;
  NSMutableArray<SIMGlassView *> *_groupGlass;
}
- (void)setTranslucent:(BOOL)t { if (t != _translucent) { _translucent = t; [self.superview setNeedsLayout]; } }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _translucent = YES;
    _back = [_UIBarBackground new];
    _back.userInteractionEnabled = NO;
    [self addSubview:_back];
    _line = [UIView new];
    _line.backgroundColor = UIColor.separatorColor;
    _line.hidden = Glass();
    [_back addSubview:_line];
    [self simBackground];
  }
  return self;
}
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: @"Toolbar"; }
- (NSString *)accessibilityIdentifier { return super.accessibilityIdentifier ?: @"Toolbar"; }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, 44); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, 44); }
- (void)setBarTintColor:(UIColor *)c { _barTintColor = c; [self simBackground]; }
- (void)setBackgroundImage:(UIImage *)i forToolbarPosition:(UIBarPosition)p barMetrics:(UIBarMetrics)m { if (m == UIBarMetricsDefault) { _backImage = i; [self simBackground]; } }
- (UIImage *)backgroundImageForToolbarPosition:(UIBarPosition)p barMetrics:(UIBarMetrics)m { return m == UIBarMetricsDefault ? _backImage : nil; }
- (void)setShadowImage:(UIImage *)i forToolbarPosition:(UIBarPosition)p { _shadowImage = i; [self simBackground]; }
- (UIImage *)shadowImageForToolbarPosition:(UIBarPosition)p { return _shadowImage; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simBackground]; }
- (void)simAppearanceChanged { [self simReload]; [self simBackground]; }
- (NSDictionary *)simButtonAttributes:(UIControlState)s done:(BOOL)done back:(BOOL)back {
  UIToolbarAppearance *a = (UIToolbarAppearance *)SIMBarLook(self, nil, YES);
  return ButtonAttributes(done ? a.doneButtonAppearance : a.buttonAppearance, s);
}
- (void)simBackground {
  UIBarAppearance *look = SIMBarLook(self, nil, YES);
  if (!look && (_backImage || _shadowImage)) {  // the older way to say the same
    look = [UIBarAppearance new];
    if (_backImage) { [look configureWithTransparentBackground]; look.backgroundImage = _backImage.size.width > 0 ? _backImage : nil; look.shadowColor = UIColor.separatorColor; }
    if (_shadowImage) { look.shadowColor = nil; look.shadowImage = _shadowImage.size.width > 0 ? _shadowImage : nil; }
    look.backgroundColor = _barTintColor;
  }
  SIMApplyBarLook(_back, _line, look, SR_MATERIAL_BAR, self.traitCollection);
  if (look) return;
  _back.backgroundColor = _barTintColor;
  SIMSetMaterial(_back.layer, SR_MATERIAL_BAR, self.traitCollection, !Glass() && !_barTintColor && !_simClear);
  _line.alpha = _simClear ? 0 : 1;
}
- (BOOL)simClear { return _simClear; }
- (void)setSimClear:(BOOL)c { if (c != _simClear) { _simClear = c; [self simBackground]; } }
- (void)setItems:(NSArray *)i { [self setItems:i animated:NO]; }
- (void)setItems:(NSArray *)items animated:(BOOL)a {
  for (UIBarButtonItem *b in _items) if (b.simToolbar == self) b.simToolbar = nil;
  _items = [items copy];
  for (UIBarButtonItem *b in _items) b.simToolbar = self;
  if (!a || !Glass() || !self.window || !_views.count) { [self simReload]; return; }
  [self layoutIfNeeded];
  NSArray<NSValue *> *from = self.simPieces;
  NSMutableArray<_UIButtonBarButton *> *gone = [NSMutableArray new];
  for (UIView *v in _views) if ([v isKindOfClass:[_UIButtonBarButton class]]) [gone addObject:(id)v];
  [self simReload];
  if (!from.count) return;
  // As on iOS 27.2, each old piece of glass flows into the nearest new one, a new one without any comes out of the nearest old
  // one, and the symbols fade across.
  [UIView performWithoutAnimation:^{
    [self layoutIfNeeded];
    for (_UIButtonBarButton *b in gone) { b.hidesGlass = YES; b.userInteractionEnabled = NO; [self addSubview:b]; }
    [self layoutIfNeeded];  // so that it doesn't undo what follows
  }];
  NSMutableArray *shown = [NSMutableArray new];
  for (UIView *v in _views) if (v.superview) [shown addObject:v];
  NSMutableArray<UIView *> *moving = [_groupGlass mutableCopy];
  for (UIView *v in shown) if ([v isKindOfClass:[_UIButtonBarButton class]] && !((_UIButtonBarButton *)v).grouped) [moving addObject:v];
  for (UIView *v in shown) if (IsAdaptor(v) && !((_UITAMICAdaptorView *)v).grouped && ((_UITAMICAdaptorView *)v).simHasGlass) [moving addObject:v];
  NSMutableArray *to = [NSMutableArray new];
  void (^fade)(UIView *, CGFloat) = ^(UIView *v, CGFloat x) { if ([v isKindOfClass:[_UIButtonBarButton class]] || IsAdaptor(v)) [(_UIButtonBarButton *)v simFade:x]; else v.alpha = x; };
  [UIView performWithoutAnimation:^{
    CGFloat (^far)(CGRect, CGRect) = ^(CGRect a, CGRect b) { return fabs(CGRectGetMidX(a) - CGRectGetMidX(b)); };
    for (UIView *v in moving) [to addObject:[NSValue valueWithCGRect:v.frame]];
    CGRect start[moving.count + 1];
    for (NSUInteger i = 0; i < moving.count; i++) start[i] = CGRectNull;
    for (NSValue *x in from) {
      NSUInteger best = 0;
      for (NSUInteger i = 1; i < moving.count; i++) if (far([to[i] CGRectValue], x.CGRectValue) < far([to[best] CGRectValue], x.CGRectValue)) best = i;
      start[best] = CGRectUnion(start[best], x.CGRectValue);
    }
    for (NSUInteger i = 0; i < moving.count; i++) {
      if (CGRectIsNull(start[i])) {
        CGRect near = from[0].CGRectValue;
        for (NSValue *x in from) if (far(x.CGRectValue, [to[i] CGRectValue]) < far(near, [to[i] CGRectValue])) near = x.CGRectValue;
        start[i] = CGRectInset(near, near.size.width / 8, near.size.height / 4);
      }
      moving[i].frame = start[i];
      [moving[i] layoutIfNeeded];
    }
    for (UIView *v in shown) fade(v, 0);
  }];
  [UIView animateWithSpringDuration:0.35 bounce:0.1 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
    for (NSUInteger i = 0; i < moving.count; i++) { moving[i].frame = [to[i] CGRectValue]; [moving[i] layoutIfNeeded]; }
  } completion:nil];
  [UIView animateWithDuration:0.1 animations:^{ for (UIView *v in gone) fade(v, 0); }];
  [UIView animateWithDuration:0.2 animations:^{
    for (UIView *v in shown) fade(v, 1);
  } completion:^(BOOL f) { for (UIView *v in gone) if (![self->_views containsObject:v]) [v removeFromSuperview]; }];
}
// Where the pieces of glass are.
- (NSArray<NSValue *> *)simPieces {
  NSMutableArray *a = [NSMutableArray new];
  for (UIView *v in _groupGlass) [a addObject:[NSValue valueWithCGRect:v.frame]];
  for (UIView *v in _views) if (IsAdaptor(v) && !((_UITAMICAdaptorView *)v).grouped && ((_UITAMICAdaptorView *)v).simHasGlass) [a addObject:[NSValue valueWithCGRect:v.frame]];
  for (UIView *v in _views) if ([v isKindOfClass:[_UIButtonBarButton class]] && !((_UIButtonBarButton *)v).grouped) [a addObject:[NSValue valueWithCGRect:v.frame]];
  return a;
}
- (BOOL)simFloats { return _simFloats; }
- (void)setSimFloats:(BOOL)f { if (f != _simFloats) { _simFloats = f; [self setNeedsLayout]; } }
- (void)simReload {
  for (UIView *v in _views) [v removeFromSuperview];
  NSMutableArray *all = [NSMutableArray new];
  for (UIBarButtonItem *b in _items) {
    if (b.hidden) continue;
    UIView *v = b.simSpace ? [[UIView alloc] initWithFrame:CGRectMake(0, 0, b.simSpace == 2 ? b.width : -1, 1)]
              : b.customView ?: [[_UIButtonBarButton alloc] initWithItem:b title:b.title image:b.image back:NO];
    if (b.customView) FitCustomView(v);
    if (b.customView && !b.simSpace && Glass() && ![v isKindOfClass:[SIMSearchPlace class]]) { v = [[_UITAMICAdaptorView alloc] initWithItem:b inToolbar:YES]; ((_UITAMICAdaptorView *)v).bare = _simOver; }
    v.tag = b.simSpace == 1 ? -4711 : v.tag;
    [all addObject:v];
    if (!b.simSpace) [self addSubview:v];
  }
  _views = all;
  [self simGroup];
  [self setNeedsLayout];
}
- (void)simGroup {
  for (SIMGlassView *g in _groupGlass) [g removeFromSuperview];
  _groups = Glass() ? ButtonRuns(_views, 13) : nil;
  _groupGlass = [NSMutableArray new];
  for (NSUInteger i = 0; i < _groups.count; i++) {
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    [self insertSubview:g aboveSubview:_back];
    [_groupGlass addObject:g];
  }
}
- (void)simPartChanged:(UIView *)v { if (!_placing && IsAdaptor(v)) [(_UITAMICAdaptorView *)v simRefit]; }
- (void)layoutSubviews { _placing = YES; [self simMirrored:^{ [self simPlaceUIToolbar]; }]; _placing = NO; }
- (void)simPlaceUIToolbar {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height, px = 1 / UIScreen.mainScreen.scale;
  BOOL over = Glass() && self.window && self.window == SIMKeyboardWindow();  // above the keyboard, with larger buttons
  BOOL wide = SIMIsPad() && !Glass() && self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassCompact;
  if (over != _simOver) {
    _simOver = over;
    for (UIView *v in _views) if (IsAdaptor(v)) { ((_UITAMICAdaptorView *)v).grouped = NO; ((_UITAMICAdaptorView *)v).bare = over; } else if ([v isKindOfClass:[_UIButtonBarButton class]]) ((_UIButtonBarButton *)v).grouped = NO;
    [self simGroup];
  }
  // Measured on iOS 27.2: 28 points from the sides at the bottom of a screen.
  CGFloat tall = PadToolbar() && _simFloats && !over ? 44 : 48;
  CGFloat m = over ? 16 : _simFloats ? PadToolbar() ? BarSide(w) : 28 : Glass() ? SIMSideMargin(w) : wide ? 12 : 8, gap = Glass() ? 12 : wide ? 11 : 0, used = 0;
  // At the bottom of the screen the bar's background goes on below it.
  CGFloat under = self.window ? MAX(0, self.window.bounds.size.height - CGRectGetMaxY([self convertRect:self.bounds toView:nil])) : 0;
  _back.frame = CGRectMake(0, 0, w, h + (under <= SIMScreenSafeArea().bottom ? under : 0));
  _line.frame = CGRectMake(0, -px, w, px);
  UIEdgeInsets e = self.safeAreaInsets;
  w -= e.left + e.right;
  // Measured on iOS 18.0: an app's own view starts at the margin, and a button 8 points further out.
  const BOOL plain = !Glass() && !wide;
  CGFloat first = 0, last = 0;
  if (plain) {
    for (UIView *v in _views) if ([v isKindOfClass:[_UIButtonBarButton class]]) ((_UIButtonBarButton *)v).place = SIMBarPlaceToolbar;
    if (_views.firstObject.superview && ![_views.firstObject isKindOfClass:[_UIButtonBarButton class]]) first = 8;
    if (_views.lastObject.superview && ![_views.lastObject isKindOfClass:[_UIButtonBarButton class]]) last = 8;
  }
  int loose = 0;
  NSInteger field = -1;
  CGSize sizes[_views.count + 1];
  for (NSUInteger i = 0; i < _views.count; i++) {
    UIView *v = _views[i];
    BOOL flexible = v.tag == -4711 && !v.superview;
    sizes[i] = flexible ? CGSizeZero : [v isKindOfClass:[_UIButtonBarButton class]] || IsAdaptor(v) ? [v sizeThatFits:CGSizeZero] : v.bounds.size;
    if (IsAdaptor(v)) sizes[i].height = tall;
    else if (Glass() && [v isKindOfClass:[_UIButtonBarButton class]]) sizes[i] = CGSizeMake(over || ((_UIButtonBarButton *)v).grouped ? sizes[i].width : MAX(tall, sizes[i].width - (sizes[i].width > 44 && tall > 44 && ((_UIButtonBarButton *)v).item.image)), tall);
    else if ([v isKindOfClass:[SIMSearchPlace class]]) { field = i; sizes[i] = CGSizeMake(0, tall); }
    loose += flexible;
    used += sizes[i].width + (i + 1 < _views.count ? [self simGapAfter:i in:gap] : 0);
  }
  if (field >= 0) { sizes[field].width = MAX(0, w - 2 * m - used); used = w - 2 * m; }
  CGFloat each = loose ? MAX(0, w - 2 * m - first - last - used) / loose : 0, x = e.left + m + first;
  // On glass, what is between two flexible spaces is in the middle of the bar when there is room for that.
  CGFloat spaces[2] = {each, each};
  if (Glass() && loose == 2 && field < 0) {
    CGFloat before = m, middle = 0;
    int seen = 0;
    for (NSUInteger i = 0; i < _views.count; i++) {
      if (_views[i].tag == -4711 && !_views[i].superview) { if (++seen == 2) break; continue; }
      CGFloat next = sizes[i].width + [self simGapAfter:i in:gap];
      if (seen) middle += next; else before += next;
    }
    if (middle > 0) middle -= gap;
    CGFloat first = (w - middle) / 2 - before;
    if (first >= 0 && first <= 2 * each) { spaces[0] = first; spaces[1] = 2 * each - first; }
  }
  // Without flexible spaces everything is in the middle, as a single button is on iOS 27.2 (test app 14, page flip).
  if (_simFloats && !loose && !over) x = e.left + round((w - used) / 2 / px) * px;
  int space = 0;
  for (NSUInteger i = 0; i < _views.count; i++) {
    UIView *v = _views[i];
    if (v.tag == -4711 && !v.superview) { x += loose == 2 ? spaces[space++] : each; continue; }
    if (plain) sizes[i].height = MIN(sizes[i].height, h);
    if (v.superview) v.frame = CGRectMake(x, (h - sizes[i].height) / 2, sizes[i].width, sizes[i].height);
    x += sizes[i].width + [self simGapAfter:i in:gap];
  }
  if (field >= 0) ((SIMSearchPlace *)_views[field]).placed();
  for (NSUInteger i = 0; i < _groups.count; i++) _groupGlass[i].frame = CGRectUnion(_groups[i].firstObject.frame, _groups[i].lastObject.frame);
}
// None between buttons on one piece of glass, and only one around a space.
- (CGFloat)simGapAfter:(NSUInteger)i in:(CGFloat)gap {
  UIView *v = _views[i];
  if (!v.superview) return 0;
  for (NSArray *g in _groups) if ([g containsObject:v]) return v == g.lastObject ? gap : 0;
  return gap;
}
@end
