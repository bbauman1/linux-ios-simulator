#import "UICollectionViewPrivate.h"

typedef NS_ENUM(NSInteger, Dim) { DimWidth, DimHeight, DimPoints, DimEstimated };
@implementation NSCollectionLayoutDimension { @public Dim _kind; }
static NSCollectionLayoutDimension *MakeDimension(Dim k, CGFloat v) { NSCollectionLayoutDimension *d = [NSCollectionLayoutDimension new]; d->_kind = k; d->_dimension = v; return d; }
+ (instancetype)fractionalWidthDimension:(CGFloat)f { return MakeDimension(DimWidth, f); }
+ (instancetype)fractionalHeightDimension:(CGFloat)f { return MakeDimension(DimHeight, f); }
+ (instancetype)absoluteDimension:(CGFloat)p { return MakeDimension(DimPoints, p); }
+ (instancetype)estimatedDimension:(CGFloat)p { return MakeDimension(DimEstimated, p); }
+ (instancetype)uniformAcrossSiblingsWithEstimate:(CGFloat)p { NSCollectionLayoutDimension *d = MakeDimension(DimEstimated, p); d->_isUniformAcrossSiblings = YES; return d; }
- (BOOL)isFractionalWidth { return _kind == DimWidth; }
- (BOOL)isFractionalHeight { return _kind == DimHeight; }
- (BOOL)isAbsolute { return _kind == DimPoints; }
- (BOOL)isEstimated { return _kind == DimEstimated; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
static CGFloat Resolve(NSCollectionLayoutDimension *d, CGSize in) { return d->_kind == DimWidth ? d.dimension * in.width : d->_kind == DimHeight ? d.dimension * in.height : d.dimension; }

@implementation NSCollectionLayoutSize
+ (instancetype)sizeWithWidthDimension:(NSCollectionLayoutDimension *)w heightDimension:(NSCollectionLayoutDimension *)h { NSCollectionLayoutSize *s = [self new]; s->_widthDimension = w; s->_heightDimension = h; return s; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation NSCollectionLayoutSpacing
+ (instancetype)fixedSpacing:(CGFloat)p { NSCollectionLayoutSpacing *s = [self new]; s->_spacing = p; s->_isFixedSpacing = YES; return s; }
+ (instancetype)flexibleSpacing:(CGFloat)p { NSCollectionLayoutSpacing *s = [self new]; s->_spacing = p; s->_isFlexibleSpacing = YES; return s; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation NSCollectionLayoutEdgeSpacing
+ (instancetype)spacingForLeading:(NSCollectionLayoutSpacing *)l top:(NSCollectionLayoutSpacing *)t trailing:(NSCollectionLayoutSpacing *)r bottom:(NSCollectionLayoutSpacing *)b {
  NSCollectionLayoutEdgeSpacing *e = [self new];
  e->_leading = l; e->_top = t; e->_trailing = r; e->_bottom = b;
  return e;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation NSCollectionLayoutAnchor
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)e { return [self layoutAnchorWithEdges:e absoluteOffset:CGPointZero]; }
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)e absoluteOffset:(CGPoint)o { NSCollectionLayoutAnchor *a = [self new]; a->_edges = e; a->_offset = o; return a; }
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)e fractionalOffset:(CGPoint)o { NSCollectionLayoutAnchor *a = [self layoutAnchorWithEdges:e absoluteOffset:o]; a->_isFractionalOffset = YES; return a; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@interface NSCollectionLayoutItem ()
- (instancetype)initWithLayoutSize:(NSCollectionLayoutSize *)size;
- (void)simSetExtras:(NSArray *)a;
@end
@implementation NSCollectionLayoutItem
- (void)simSetExtras:(NSArray *)a { _supplementaryItems = [a copy] ?: @[]; }
- (instancetype)initWithLayoutSize:(NSCollectionLayoutSize *)s { if ((self = [super init])) { _layoutSize = s; _supplementaryItems = @[]; } return self; }
+ (instancetype)itemWithLayoutSize:(NSCollectionLayoutSize *)s { return [[self alloc] initWithLayoutSize:s]; }
+ (instancetype)itemWithLayoutSize:(NSCollectionLayoutSize *)s supplementaryItems:(NSArray *)i { NSCollectionLayoutItem *e = [[self alloc] initWithLayoutSize:s]; e->_supplementaryItems = [i copy]; return e; }
- (id)copyWithZone:(NSZone *)z {
  NSCollectionLayoutItem *i = [[[self class] alloc] initWithLayoutSize:_layoutSize];
  i->_supplementaryItems = _supplementaryItems; i->_contentInsets = _contentInsets; i->_edgeSpacing = _edgeSpacing;
  return i;
}
@end
@implementation NSCollectionLayoutGroupCustomItem
+ (instancetype)customItemWithFrame:(CGRect)f { return [self customItemWithFrame:f zIndex:0]; }
+ (instancetype)customItemWithFrame:(CGRect)f zIndex:(NSInteger)z { NSCollectionLayoutGroupCustomItem *i = [self new]; i->_frame = f; i->_zIndex = z; return i; }
@end
@implementation NSCollectionLayoutGroup {
 @public
  BOOL _down, _split;  // items one below the other; items share the space equally
  NSInteger _count;    // 0: repeat the subitems until the group is full
  NSArray<NSCollectionLayoutGroupCustomItem *> * (^_provider)(id<NSCollectionLayoutEnvironment>);
}
@dynamic supplementaryItems;
- (void)setSupplementaryItems:(NSArray *)a { [self simSetExtras:a]; }
static NSCollectionLayoutGroup *Group(NSCollectionLayoutSize *s, NSArray *items, NSInteger n, BOOL down, BOOL split) {
  NSCollectionLayoutGroup *g = [[NSCollectionLayoutGroup alloc] initWithLayoutSize:s];
  g->_subitems = [items copy]; g->_count = n; g->_down = down; g->_split = split;
  return g;
}
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)s repeatingSubitem:(NSCollectionLayoutItem *)i count:(NSInteger)n { return Group(s, @[ i ], n, NO, NO); }
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)s subitem:(NSCollectionLayoutItem *)i count:(NSInteger)n { return Group(s, @[ i ], n, NO, YES); }
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)s subitems:(NSArray *)i { return Group(s, i, 0, NO, NO); }
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)s repeatingSubitem:(NSCollectionLayoutItem *)i count:(NSInteger)n { return Group(s, @[ i ], n, YES, NO); }
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)s subitem:(NSCollectionLayoutItem *)i count:(NSInteger)n { return Group(s, @[ i ], n, YES, YES); }
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)s subitems:(NSArray *)i { return Group(s, i, 0, YES, NO); }
+ (instancetype)customGroupWithLayoutSize:(NSCollectionLayoutSize *)s itemProvider:(NSArray<NSCollectionLayoutGroupCustomItem *> * (^)(id<NSCollectionLayoutEnvironment>))p { NSCollectionLayoutGroup *g = Group(s, @[], 0, NO, NO); g->_provider = [p copy]; return g; }
- (id)copyWithZone:(NSZone *)z {
  NSCollectionLayoutGroup *g = [super copyWithZone:z];
  g->_subitems = _subitems; g->_count = _count; g->_down = _down; g->_split = _split; g->_provider = _provider; g->_interItemSpacing = _interItemSpacing;
  return g;
}
@end
@implementation NSCollectionLayoutSupplementaryItem
+ (instancetype)supplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)s elementKind:(NSString *)k containerAnchor:(NSCollectionLayoutAnchor *)a {
  NSCollectionLayoutSupplementaryItem *i = [[self alloc] initWithLayoutSize:s];
  i->_elementKind = [k copy]; i->_containerAnchor = a; i->_zIndex = 1;
  return i;
}
+ (instancetype)supplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)s elementKind:(NSString *)k containerAnchor:(NSCollectionLayoutAnchor *)a itemAnchor:(NSCollectionLayoutAnchor *)b {
  NSCollectionLayoutSupplementaryItem *i = [self supplementaryItemWithLayoutSize:s elementKind:k containerAnchor:a];
  i->_itemAnchor = b;
  return i;
}
// Where it lies on an item or group with this frame.
static CGPoint AnchorPoint(NSCollectionLayoutAnchor *k, CGRect r) {
  CGPoint p = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
  if (k.edges & NSDirectionalRectEdgeLeading) p.x = r.origin.x; else if (k.edges & NSDirectionalRectEdgeTrailing) p.x = CGRectGetMaxX(r);
  if (k.edges & NSDirectionalRectEdgeTop) p.y = r.origin.y; else if (k.edges & NSDirectionalRectEdgeBottom) p.y = CGRectGetMaxY(r);
  return p;
}
- (CGRect)simFrameOn:(CGRect)r size:(CGSize)z {
  CGRect own = CGRectMake(0, 0, z.width, z.height);
  NSCollectionLayoutAnchor *k = _containerAnchor, *b = _itemAnchor ?: k;  // without its own, it lies inside at the same edge
  CGPoint to = AnchorPoint(k, r), from = AnchorPoint(b, own);
  own.origin = CGPointMake(to.x - from.x + k.offset.x * (k.isFractionalOffset ? z.width : 1), to.y - from.y + k.offset.y * (k.isFractionalOffset ? z.height : 1));
  if (_itemAnchor) { own.origin.x -= b.offset.x * (b.isFractionalOffset ? z.width : 1); own.origin.y -= b.offset.y * (b.isFractionalOffset ? z.height : 1); }
  return own;
}
- (id)copyWithZone:(NSZone *)z { NSCollectionLayoutSupplementaryItem *i = [super copyWithZone:z]; i->_itemAnchor = _itemAnchor; i->_elementKind = _elementKind; i->_containerAnchor = _containerAnchor; i->_zIndex = _zIndex; return i; }
@end
@implementation NSCollectionLayoutBoundarySupplementaryItem
+ (instancetype)boundarySupplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)s elementKind:(NSString *)k alignment:(NSRectAlignment)a { return [self boundarySupplementaryItemWithLayoutSize:s elementKind:k alignment:a absoluteOffset:CGPointZero]; }
+ (instancetype)boundarySupplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)s elementKind:(NSString *)k alignment:(NSRectAlignment)a absoluteOffset:(CGPoint)o {
  NSCollectionLayoutBoundarySupplementaryItem *i = [self supplementaryItemWithLayoutSize:s elementKind:k containerAnchor:[NSCollectionLayoutAnchor layoutAnchorWithEdges:NSDirectionalRectEdgeNone]];
  i->_alignment = a; i->_offset = o; i->_extendsBoundary = YES;
  return i;
}
- (id)copyWithZone:(NSZone *)z {
  NSCollectionLayoutBoundarySupplementaryItem *i = [super copyWithZone:z];
  i->_alignment = _alignment; i->_offset = _offset; i->_extendsBoundary = _extendsBoundary; i->_pinToVisibleBounds = _pinToVisibleBounds;
  return i;
}
@end
@implementation NSCollectionLayoutDecorationItem
+ (instancetype)backgroundDecorationItemWithElementKind:(NSString *)k { NSCollectionLayoutDecorationItem *i = [self itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:MakeDimension(DimWidth, 1) heightDimension:MakeDimension(DimHeight, 1)]]; i->_elementKind = [k copy]; i->_zIndex = -1; return i; }
- (id)copyWithZone:(NSZone *)z { NSCollectionLayoutDecorationItem *i = [super copyWithZone:z]; i->_elementKind = _elementKind; i->_zIndex = _zIndex; return i; }
@end
const NSDirectionalEdgeInsets UIListSeparatorAutomaticInsets = {CGFLOAT_MAX, CGFLOAT_MAX, CGFLOAT_MAX, CGFLOAT_MAX};
@implementation UIListSeparatorConfiguration { UICollectionLayoutListAppearance _look; }
- (instancetype)initWithListAppearance:(UICollectionLayoutListAppearance)a { if ((self = [super init])) { _look = a; _topSeparatorInsets = _bottomSeparatorInsets = UIListSeparatorAutomaticInsets; } return self; }
- (UIColor *)color { return _color ?: UIColor.separatorColor; }
- (UIColor *)multipleSelectionColor { return _multipleSelectionColor ?: self.color; }
- (id)copyWithZone:(NSZone *)z {
  UIListSeparatorConfiguration *c = [[UIListSeparatorConfiguration alloc] initWithListAppearance:_look];
  c->_topSeparatorVisibility = _topSeparatorVisibility; c->_bottomSeparatorVisibility = _bottomSeparatorVisibility; c->_topSeparatorInsets = _topSeparatorInsets; c->_bottomSeparatorInsets = _bottomSeparatorInsets;
  c->_color = _color; c->_multipleSelectionColor = _multipleSelectionColor;
  return c;
}
@end
@implementation UICollectionLayoutListConfiguration
- (UIListSeparatorConfiguration *)separatorConfiguration { return _separatorConfiguration ?: [[UIListSeparatorConfiguration alloc] initWithListAppearance:_appearance]; }
// Nil: as the list does by itself.
- (UIListSeparatorConfiguration *)simSeparatorAt:(NSIndexPath *)p {
  if (!_showsSeparators || (!_separatorConfiguration && !_itemSeparatorHandler)) return nil;
  return _itemSeparatorHandler ? _itemSeparatorHandler(p, [self.separatorConfiguration copy]) : _separatorConfiguration;
}
- (instancetype)initWithAppearance:(UICollectionLayoutListAppearance)a { if ((self = [super init])) { _appearance = a; _showsSeparators = a < UICollectionLayoutListAppearanceSidebar; _headerTopPadding = -1; } return self; }
- (id)copyWithZone:(NSZone *)z {
  UICollectionLayoutListConfiguration *c = [[UICollectionLayoutListConfiguration alloc] initWithAppearance:_appearance];
  c->_separatorConfiguration = [_separatorConfiguration copy]; c.itemSeparatorHandler = _itemSeparatorHandler;
  c.showsSeparators = _showsSeparators; c.backgroundColor = _backgroundColor; c.headerMode = _headerMode; c.footerMode = _footerMode; c.headerTopPadding = _headerTopPadding;
  c.leadingSwipeActionsConfigurationProvider = _leadingSwipeActionsConfigurationProvider;
  c.trailingSwipeActionsConfigurationProvider = _trailingSwipeActionsConfigurationProvider;
  return c;
}
- (BOOL)grouped { return _appearance == UICollectionLayoutListAppearanceGrouped || _appearance == UICollectionLayoutListAppearanceInsetGrouped; }
@end

@implementation UICollectionLayoutSectionOrthogonalScrollingProperties
- (id)copyWithZone:(NSZone *)z { UICollectionLayoutSectionOrthogonalScrollingProperties *p = [[self class] new]; p.decelerationRate = _decelerationRate; p.bounce = _bounce; return p; }
@end
/// What lies behind a section of a list, in place of the collection view's own background color.
@interface SIMListBackground : UICollectionReusableView
@end
@implementation SIMListBackground
- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)a { [super applyLayoutAttributes:a]; self.backgroundColor = a.simColor; }
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { return NO; }
@end
@interface UICollectionViewLayoutAttributes (SIMVisibleItem) <NSCollectionLayoutVisibleItem>
@end
@implementation UICollectionViewLayoutAttributes (SIMVisibleItem)
- (NSString *)name { return self.representedElementKind ?: @""; }
@end
static BOOL Now(void) { return SIMSystemVersion() >= 26; }
@implementation NSCollectionLayoutSection { @public NSCollectionLayoutGroup *_group; UICollectionLayoutListConfiguration *_list; }
- (instancetype)init { if ((self = [super init])) { _boundarySupplementaryItems = @[]; _decorationItems = @[]; _supplementariesFollowContentInsets = YES; _orthogonalScrollingProperties = [UICollectionLayoutSectionOrthogonalScrollingProperties new]; } return self; }
+ (instancetype)sectionWithGroup:(NSCollectionLayoutGroup *)g { NSCollectionLayoutSection *s = [self new]; s->_group = g; return s; }
+ (instancetype)sectionWithListConfiguration:(UICollectionLayoutListConfiguration *)c layoutEnvironment:(id<NSCollectionLayoutEnvironment>)e {
  NSCollectionLayoutSize *row = [NSCollectionLayoutSize sizeWithWidthDimension:MakeDimension(DimWidth, 1) heightDimension:MakeDimension(DimEstimated, Now() ? 52 : 44)];
  NSCollectionLayoutSection *s = [self sectionWithGroup:Group(row, @[ [NSCollectionLayoutItem itemWithLayoutSize:row] ], 1, YES, NO)];
  s->_list = [c copy];
  NSMutableArray *ends = [NSMutableArray new];
  NSCollectionLayoutSize *title = [NSCollectionLayoutSize sizeWithWidthDimension:MakeDimension(DimWidth, 1) heightDimension:MakeDimension(DimEstimated, 28)];
  if (c.headerMode == UICollectionLayoutListHeaderModeSupplementary) {
    NSCollectionLayoutBoundarySupplementaryItem *h = [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:title elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop];
    h.pinToVisibleBounds = c.appearance == UICollectionLayoutListAppearancePlain;
    [ends addObject:h];
  }
  if (c.footerMode == UICollectionLayoutListFooterModeSupplementary)
    [ends addObject:[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:title elementKind:UICollectionElementKindSectionFooter alignment:NSRectAlignmentBottom]];
  s.boundarySupplementaryItems = ends;
  // The same spacing as grouped tables.
  if ([c grouped]) {
    CGFloat side = c.appearance == UICollectionLayoutListAppearanceInsetGrouped ? (Now() ? SIMSideMargin(e.container.contentSize.width) : 20) : 0;
    s.contentInsets = NSDirectionalEdgeInsetsMake(c.headerMode == UICollectionLayoutListHeaderModeSupplementary ? 0 : 17.5, side, c.footerMode == UICollectionLayoutListFooterModeSupplementary ? 0 : 17.5, side);
  }
  if (c.appearance == UICollectionLayoutListAppearanceSidebar && SIMIsPad()) s.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 10, 16);
  return s;
}
- (id)copyWithZone:(NSZone *)z {
  NSCollectionLayoutSection *s = [NSCollectionLayoutSection new];
  s->_group = _group; s->_list = _list; s->_contentInsets = _contentInsets; s->_interGroupSpacing = _interGroupSpacing; s->_orthogonalScrollingBehavior = _orthogonalScrollingBehavior;
  s->_boundarySupplementaryItems = _boundarySupplementaryItems; s->_decorationItems = _decorationItems; s->_supplementariesFollowContentInsets = _supplementariesFollowContentInsets;
  s->_orthogonalScrollingProperties = [_orthogonalScrollingProperties copy]; s->_visibleItemsInvalidationHandler = _visibleItemsInvalidationHandler;
  s->_contentInsetsReference = _contentInsetsReference; s->_supplementaryContentInsetsReference = _supplementaryContentInsetsReference;
  return s;
}
@end
@implementation UICollectionViewCompositionalLayoutConfiguration
- (instancetype)init { if ((self = [super init])) _boundarySupplementaryItems = @[]; return self; }
- (id)copyWithZone:(NSZone *)z { UICollectionViewCompositionalLayoutConfiguration *c = [UICollectionViewCompositionalLayoutConfiguration new]; c.scrollDirection = _scrollDirection; c.interSectionSpacing = _interSectionSpacing; c.boundarySupplementaryItems = _boundarySupplementaryItems; c.contentInsetsReference = _contentInsetsReference; return c; }
@end

@interface SIMLayoutEnvironment : NSObject <NSCollectionLayoutEnvironment, NSCollectionLayoutContainer> { @public CGSize _size; }
@property(nonatomic) UITraitCollection *traitCollection;
@end
@implementation SIMLayoutEnvironment
- (id<NSCollectionLayoutContainer>)container { return self; }
- (CGSize)contentSize { return _size; }
- (CGSize)effectiveContentSize { return _size; }
- (NSDirectionalEdgeInsets)contentInsets { return NSDirectionalEdgeInsetsMake(0, 0, 0, 0); }
- (NSDirectionalEdgeInsets)effectiveContentInsets { return NSDirectionalEdgeInsetsMake(0, 0, 0, 0); }
@end

@interface SIMCompositionalSection : NSObject {
 @public
  NSCollectionLayoutSection *_section;
  CGFloat _start, _end;
  NSMutableArray<UICollectionViewLayoutAttributes *> *_items, *_others;
  NSMutableArray<UICollectionViewLayoutAttributes *> *_pinned;
}
@end
@implementation SIMCompositionalSection
- (instancetype)init { if ((self = [super init])) { _items = [NSMutableArray new]; _others = [NSMutableArray new]; _pinned = [NSMutableArray new]; } return self; }
@end

#pragma mark Layout
@implementation UICollectionViewCompositionalLayout {
  UICollectionViewCompositionalLayoutSectionProvider _provider;
  NSMutableArray<SIMCompositionalSection *> *_sections;
  SIMCompositionalSection *_whole;  // what lies around all sections
  NSMutableDictionary<NSArray *, NSValue *> *_asked;  // sizes that views chose
  NSMutableDictionary<NSNumber *, SIMSideways *> *_sideways;
  UICollectionLayoutListConfiguration *_wholeList;
  BOOL _sidebar;  // the first section turned out to be one
  NSMutableArray<UICollectionViewLayoutAttributes *> *_backs;  // behind the sections of lists
  CGSize _content;
  CGFloat _width;
  SIMLayoutEnvironment *_environment;
}
- (instancetype)initWithSection:(NSCollectionLayoutSection *)s { return [self initWithSection:s configuration:[UICollectionViewCompositionalLayoutConfiguration new]]; }
- (instancetype)initWithSection:(NSCollectionLayoutSection *)s configuration:(UICollectionViewCompositionalLayoutConfiguration *)c {
  s = [s copy];
  return [self initWithSectionProvider:^(NSInteger i, id<NSCollectionLayoutEnvironment> e) { return s; } configuration:c];
}
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)p { return [self initWithSectionProvider:p configuration:[UICollectionViewCompositionalLayoutConfiguration new]]; }
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)p configuration:(UICollectionViewCompositionalLayoutConfiguration *)c {
  if ((self = [super init])) { _provider = [p copy]; _configuration = [c copy]; _asked = [NSMutableDictionary new]; [self registerClass:[SIMListBackground class] forDecorationViewOfKind:@"SIMListBackground"]; }
  return self;
}
+ (instancetype)layoutWithListConfiguration:(UICollectionLayoutListConfiguration *)c {
  c = [c copy];
  UICollectionViewCompositionalLayout *l = [[self alloc] initWithSectionProvider:^(NSInteger i, id<NSCollectionLayoutEnvironment> e) { return [NSCollectionLayoutSection sectionWithListConfiguration:c layoutEnvironment:e]; }];
  l->_wholeList = c;
  return l;
}
- (void)setConfiguration:(UICollectionViewCompositionalLayoutConfiguration *)c { _configuration = [c copy]; [self invalidateLayout]; }
- (UIColor *)simBackground {
  if (!_wholeList) return _sidebar ? UIColor.systemGroupedBackgroundColor : nil;
  return _wholeList.backgroundColor ?: [_wholeList grouped] || _wholeList.appearance == UICollectionLayoutListAppearanceSidebar ? UIColor.systemGroupedBackgroundColor : UIColor.systemBackgroundColor;
}
- (UISwipeActionsConfiguration *)simSwipeActionsAt:(NSIndexPath *)p leading:(BOOL)leading {
  if (p.section >= (NSInteger)_sections.count) return nil;
  UICollectionLayoutListConfiguration *l = _sections[p.section]->_section->_list;
  if (leading) return l.leadingSwipeActionsConfigurationProvider ? l.leadingSwipeActionsConfigurationProvider(p) : nil;
  return l.trailingSwipeActionsConfigurationProvider ? l.trailingSwipeActionsConfigurationProvider(p) : nil;
}

static CGFloat Pixel(CGFloat v) { CGFloat k = UIScreen.mainScreen.scale; return round(v * k) / k; }
static CGRect PixelRect(CGRect r) {
  CGFloat x = Pixel(r.origin.x), y = Pixel(r.origin.y);
  return CGRectMake(x, y, Pixel(CGRectGetMaxX(r)) - x, Pixel(CGRectGetMaxY(r)) - y);
}
- (void)place:(UICollectionViewLayoutAttributes *)a size:(NSCollectionLayoutSize *)s at:(CGRect)r {
  a.simSelfWidth = s.widthDimension.isEstimated; a.simSelfHeight = s.heightDimension.isEstimated;
  a.frame = r;
}
- (CGSize)sizeOf:(NSCollectionLayoutSize *)s in:(CGSize)c key:(NSArray *)key {
  CGSize z = CGSizeMake(Resolve(s.widthDimension, c), Resolve(s.heightDimension, c));
  NSValue *v = s.widthDimension.isEstimated || s.heightDimension.isEstimated ? _asked[key] : nil;
  if (v && s.widthDimension.isEstimated) z.width = v.CGSizeValue.width;
  if (v && s.heightDimension.isEstimated) z.height = v.CGSizeValue.height;
  return z;
}
static CGFloat Fixed(NSCollectionLayoutSpacing *s) { return s.spacing; }
static void Shift(SIMCompositionalSection *s, NSUInteger item, NSUInteger other, NSUInteger itemEnd, NSUInteger otherEnd, CGFloat x, CGFloat y) {
  for (NSUInteger i = item; i < itemEnd; i++) { CGPoint t = s->_items[i].center; s->_items[i].center = CGPointMake(t.x + x, t.y + y); }
  for (NSUInteger i = other; i < otherEnd; i++) { CGPoint t = s->_others[i].center; s->_others[i].center = CGPointMake(t.x + x, t.y + y); }
}
// The same with the space around it. Across the direction in which items follow each other, flexible sides share the room at once;
// along it, the group does that when it knows what is left.
- (CGSize)add:(NSCollectionLayoutItem *)item at:(CGPoint)o in:(CGSize)c force:(CGFloat)main down:(BOOL)down index:(NSInteger *)n count:(NSInteger)count to:(SIMCompositionalSection *)s section:(NSInteger)si {
  NSCollectionLayoutEdgeSpacing *e = item.edgeSpacing;
  if (!e) return [self addBare:item at:o in:c force:main down:down index:n count:count to:s section:si];
  CGFloat l = Fixed(e.leading), t = Fixed(e.top), r = Fixed(e.trailing), b = Fixed(e.bottom);
  NSUInteger item0 = s->_items.count, other0 = s->_others.count;
  CGSize z = [self addBare:item at:CGPointMake(o.x + l, o.y + t) in:c force:main < 0 ? main : MAX(0, main - (down ? t + b : l + r)) down:down index:n count:count to:s section:si];
  z.width += l + r; z.height += t + b;
  NSCollectionLayoutSpacing *near = down ? e.leading : e.top, *far = down ? e.trailing : e.bottom;
  CGFloat left = down ? c.width - z.width : c.height - z.height;
  if (left > 0 && near.isFlexibleSpacing) {
    CGFloat by = far.isFlexibleSpacing ? left / 2 : left;
    Shift(s, item0, other0, s->_items.count, s->_others.count, down ? by : 0, down ? 0 : by);
  }
  return z;
}
// Adds one item, or a group with everything in it, at `o`. Returns the space it takes.
- (CGSize)addBare:(NSCollectionLayoutItem *)item at:(CGPoint)o in:(CGSize)c force:(CGFloat)main down:(BOOL)down index:(NSInteger *)n count:(NSInteger)count to:(SIMCompositionalSection *)s section:(NSInteger)si {
  NSDirectionalEdgeInsets e = item.contentInsets;
  NSCollectionLayoutSize *ls = item.layoutSize;
  if (![item isKindOfClass:[NSCollectionLayoutGroup class]]) {
    NSIndexPath *p = [NSIndexPath indexPathForItem:(*n)++ inSection:si];
    UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:p];
    CGSize z = [self sizeOf:ls in:c key:a.simKey];
    if (main >= 0) { if (down) z.height = main; else z.width = main; }
    if (ls.widthDimension.isEstimated) e.leading = e.trailing = 0;
    if (ls.heightDimension.isEstimated) e.top = e.bottom = 0;
    CGRect r = CGRectMake(o.x + e.leading, o.y + e.top, MAX(0, z.width - e.leading - e.trailing), MAX(0, z.height - e.top - e.bottom));
    [self place:a size:ls at:r];
    [s->_items addObject:a];
    for (NSCollectionLayoutSupplementaryItem *x in item.supplementaryItems) {
      UICollectionViewLayoutAttributes *b = [UICollectionViewLayoutAttributes layoutAttributesForSupplementaryViewOfKind:x.elementKind withIndexPath:p];
      CGSize q = [self sizeOf:x.layoutSize in:r.size key:b.simKey];
      [self place:b size:x.layoutSize at:[x simFrameOn:r size:q]];
      b.zIndex = x.zIndex;
      [s->_others addObject:b];
    }
    return z;
  }
  NSCollectionLayoutGroup *g = (NSCollectionLayoutGroup *)item;
  CGSize z = CGSizeMake(Resolve(ls.widthDimension, c), Resolve(ls.heightDimension, c));
  if (main >= 0) { if (down) z.height = main; else z.width = main; }
  CGSize in = CGSizeMake(MAX(0, z.width - e.leading - e.trailing), MAX(0, z.height - e.top - e.bottom));
  CGPoint q = CGPointMake(o.x + e.leading, o.y + e.top);
  if (g->_provider) {
    SIMLayoutEnvironment *env = [SIMLayoutEnvironment new];
    env->_size = in; env.traitCollection = _environment.traitCollection;
    for (NSCollectionLayoutGroupCustomItem *x in g->_provider(env)) {
      if (*n >= count) break;
      UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:(*n)++ inSection:si]];
      a.frame = CGRectOffset(x.frame, q.x, q.y); a.zIndex = x.zIndex;
      [s->_items addObject:a];
    }
    return z;
  }
  BOOL v = g->_down;
  BOOL open = v ? ls.heightDimension.isEstimated : ls.widthDimension.isEstimated;  // as long as its contents
  CGFloat room = v ? in.height : in.width, gap = g.interItemSpacing.spacing, at = 0, cross = 0, each = -1;
  NSArray<NSCollectionLayoutItem *> *subs = g.subitems;
  if (g->_count > 0 && !open) {
    NSCollectionLayoutDimension *d = v ? subs[0].layoutSize.heightDimension : subs[0].layoutSize.widthDimension;
    CGFloat one = Resolve(d, in);
    // Items that would not fit side by side share the space.
    if (!d.isEstimated && (g->_split || one * g->_count + gap * (g->_count - 1) > room + 1e-6)) each = (room - gap * (g->_count - 1)) / g->_count;
  }
  NSUInteger firstItem = s->_items.count, firstOther = s->_others.count;
  NSMutableArray<NSValue *> *marks = [NSMutableArray new];
  NSInteger k = 0;
  for (; subs.count && *n < count && (g->_count == 0 || k < g->_count); k++) {
    NSCollectionLayoutItem *sub = subs[k % subs.count];
    if (g->_count == 0 && k > 0) {
      if (open) { if (k >= (NSInteger)subs.count) break; }
      else {
        NSIndexPath *next = [NSIndexPath indexPathForItem:*n inSection:si];
        CGSize want = [self sizeOf:sub.layoutSize in:in key:@[ @"", next ]];
        NSCollectionLayoutEdgeSpacing *es = sub.edgeSpacing;
        CGFloat around = v ? Fixed(es.top) + Fixed(es.bottom) : Fixed(es.leading) + Fixed(es.trailing);
        if (at + (v ? want.height : want.width) + around > room + 0.01) break;
      }
    }
    [marks addObject:[NSValue valueWithCGPoint:CGPointMake(s->_items.count, s->_others.count)]];
    CGSize took = [self add:sub at:v ? CGPointMake(q.x, q.y + at) : CGPointMake(q.x + at, q.y) in:in force:each down:v index:n count:count to:s section:si];
    at += (v ? took.height : took.width) + gap;
    cross = MAX(cross, v ? took.width : took.height);
  }
  // Those that are to be as large as their siblings, across the direction of the group
  CGFloat most = 0;
  for (int pass = 0; pass < 2; pass++) for (NSUInteger m = 0; m < marks.count; m++) {
    NSCollectionLayoutItem *sub = subs[m % subs.count];
    if (!(v ? sub.layoutSize.widthDimension : sub.layoutSize.heightDimension).isUniformAcrossSiblings || [sub isKindOfClass:[NSCollectionLayoutGroup class]]) continue;
    UICollectionViewLayoutAttributes *a = s->_items[(NSUInteger)marks[m].CGPointValue.x];
    CGRect f = a.frame;
    if (!pass) most = MAX(most, v ? f.size.width : f.size.height);
    else { if (v) f.size.width = most; else f.size.height = most; a.frame = f; }
  }
  CGFloat used = MAX(0, at - gap);
  if (!open && used < room) {
    // Every flexible space gets an equal part of what is left.
    BOOL between = g.interItemSpacing.isFlexibleSpacing;
    NSInteger shares = between ? k - 1 : 0;
    for (NSInteger m = 0; m < k; m++) { NSCollectionLayoutEdgeSpacing *es = subs[m % subs.count].edgeSpacing; shares += (v ? es.top : es.leading).isFlexibleSpacing + (v ? es.bottom : es.trailing).isFlexibleSpacing; }
    CGFloat more = shares > 0 ? (room - used) / shares : 0, by = 0;
    for (NSUInteger m = 0; more > 0 && m < marks.count; m++) {
      NSCollectionLayoutEdgeSpacing *es = subs[m % subs.count].edgeSpacing;
      if (m && between) by += more;
      if ((v ? es.top : es.leading).isFlexibleSpacing) by += more;
      BOOL end = m + 1 == marks.count;
      Shift(s, (NSUInteger)marks[m].CGPointValue.x, (NSUInteger)marks[m].CGPointValue.y, end ? s->_items.count : (NSUInteger)marks[m + 1].CGPointValue.x, end ? s->_others.count : (NSUInteger)marks[m + 1].CGPointValue.y, v ? 0 : by, v ? by : 0);
      if ((v ? es.bottom : es.trailing).isFlexibleSpacing) by += more;
    }
  }
  if (open) { if (v) z.height = used + e.top + e.bottom; else z.width = used + e.leading + e.trailing; }
  if (v && ls.widthDimension.isEstimated) z.width = cross + e.leading + e.trailing;
  if (!v && ls.heightDimension.isEstimated) z.height = cross + e.top + e.bottom;
  for (NSCollectionLayoutSupplementaryItem *x in g.supplementaryItems) if (s->_items.count > firstItem) {
    UICollectionViewLayoutAttributes *b = [UICollectionViewLayoutAttributes layoutAttributesForSupplementaryViewOfKind:x.elementKind withIndexPath:s->_items[firstItem].indexPath];
    CGSize w = [self sizeOf:x.layoutSize in:z key:b.simKey];
    [self place:b size:x.layoutSize at:[x simFrameOn:CGRectMake(o.x, o.y, z.width, z.height) size:w]];
    b.zIndex = x.zIndex;
    [s->_others addObject:b];
  }
  (void)firstOther;
  return z;
}
// What a phone on its side has beside its content, unless the scroll view already keeps clear of it.
- (UIEdgeInsets)simEdges {
  UICollectionView *v = self.collectionView;
  UIEdgeInsets s = v.safeAreaInsets, a = v.adjustedContentInset;
  return UIEdgeInsetsMake(0, MAX(0, s.left - a.left), 0, MAX(0, s.right - a.right));
}
- (CGFloat)addEdges:(BOOL)top at:(CGFloat)y width:(CGFloat)w to:(SIMCompositionalSection *)s section:(NSInteger)si {
  NSCollectionLayoutSection *sec = s->_section;
  NSDirectionalEdgeInsets c = sec.contentInsets;
  UIContentInsetsReference ref = sec.supplementaryContentInsetsReference;
  if (ref == UIContentInsetsReferenceLayoutMargins || ref == UIContentInsetsReferenceReadableContent) {
    UIEdgeInsets m = self.collectionView.layoutMargins;
    c.leading = m.left; c.trailing = m.right;
  } else if (ref != UIContentInsetsReferenceAutomatic) c.leading = c.trailing = 0;
  if (!sec.supplementariesFollowContentInsets || (sec->_list && !Now() && sec->_list.appearance != UICollectionLayoutListAppearanceInsetGrouped)) c.leading = c.trailing = 0;  // the titles of other lists run the whole width on iOS 18
  if (ref == UIContentInsetsReferenceAutomatic || ref == UIContentInsetsReferenceSafeArea) { UIEdgeInsets e = self.simEdges; c.leading += e.left; c.trailing += e.right; }
  CGFloat start = y;
  for (NSCollectionLayoutBoundarySupplementaryItem *x in sec.boundarySupplementaryItems) {
    NSRectAlignment k = x.alignment;
    BOOL low = k == NSRectAlignmentBottomLeading || k == NSRectAlignmentBottom || k == NSRectAlignmentBottomTrailing;
    if (low == top) continue;
    UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForSupplementaryViewOfKind:x.elementKind withIndexPath:[NSIndexPath indexPathForItem:0 inSection:si]];
    CGFloat room = w - c.leading - c.trailing;
    CGSize z = [self sizeOf:x.layoutSize in:CGSizeMake(room, _environment->_size.height) key:a.simKey];
    CGFloat left = c.leading;
    if (k == NSRectAlignmentTop || k == NSRectAlignmentBottom) left += (room - z.width) / 2;
    if (k == NSRectAlignmentTopTrailing || k == NSRectAlignmentTrailing || k == NSRectAlignmentBottomTrailing) left += room - z.width;
    CGFloat at = x.extendsBoundary ? y : top ? start : start - z.height;
    NSDirectionalEdgeInsets e = x.contentInsets;
    CGRect r = CGRectMake(left + x.offset.x + e.leading, at + x.offset.y + e.top, z.width - e.leading - e.trailing, z.height - e.top - e.bottom);
    [self place:a size:x.layoutSize at:PixelRect(r)];
    a.zIndex = MAX(x.zIndex, x.pinToVisibleBounds ? 2 : 1);
    if (sec->_list) a.simRow = (SIMListRow){.on = YES, .header = top, .footer = !top, .look = sec->_list.appearance};
    [(x.pinToVisibleBounds ? s->_pinned : s->_others) addObject:a];
    if (x.extendsBoundary) y += z.height;
  }
  return y;
}
// One section of a layout that scrolls sideways: groups go from left to right, and headers sit above and footers below, as wide as the section.
- (CGFloat)addAcross:(SIMCompositionalSection *)s at:(CGFloat)x section:(NSInteger)i count:(NSInteger)count insets:(NSDirectionalEdgeInsets)c {
  NSCollectionLayoutSection *sec = s->_section;
  CGSize all = _environment->_size;
  SIMCompositionalSection *trial = [SIMCompositionalSection new];  // the edges' heights are needed before the section's width is known
  trial->_section = sec;
  CGFloat top = [self addEdges:YES at:0 width:all.width to:trial section:i], low = [self addEdges:NO at:0 width:all.width to:trial section:i], start = x;
  CGSize in = CGSizeMake(all.width, MAX(0, all.height - top - low - c.top - c.bottom));
  x += c.leading;
  for (NSInteger n = 0; n < count;) {
    NSInteger before = n;
    CGSize z = [self add:sec->_group at:CGPointMake(x, top + c.top) in:in force:-1 down:NO index:&n count:count to:s section:i];
    if (n == before) break;
    x += z.width + (n < count ? sec.interGroupSpacing : 0);
  }
  x += c.trailing;
  for (UICollectionViewLayoutAttributes *e in s->_items) e.frame = PixelRect(e.frame);
  NSUInteger own = s->_others.count;
  [self addEdges:YES at:0 width:x - start to:s section:i];
  [self addEdges:NO at:all.height - low width:x - start to:s section:i];
  for (NSUInteger k = own; k < s->_others.count; k++) s->_others[k].center = CGPointMake(s->_others[k].center.x + start, s->_others[k].center.y);
  for (UICollectionViewLayoutAttributes *e in s->_pinned) e.center = CGPointMake(e.center.x + start, e.center.y);
  s->_start = start; s->_end = x;
  return x;
}
- (void)prepareLayout {
  UICollectionView *v = self.collectionView;
  BOOL across = _configuration.scrollDirection == UICollectionViewScrollDirectionHorizontal;
  UIEdgeInsets a = v.adjustedContentInset;
  CGFloat w = v.bounds.size.width - a.left - a.right, y = 0;
  if (w != _width) { _width = w; [_asked removeAllObjects]; }
  _environment = [SIMLayoutEnvironment new];
  _environment->_size = CGSizeMake(w, MAX(0, v.bounds.size.height - a.top - a.bottom));
  _environment.traitCollection = v.traitCollection;
  _sections = [NSMutableArray new]; _sideways = [NSMutableDictionary new]; _backs = [NSMutableArray new];
  NSInteger total = v.numberOfSections;
  _whole = nil;
  if (!across && _configuration.boundarySupplementaryItems.count) {
    _whole = [SIMCompositionalSection new];
    _whole->_section = [NSCollectionLayoutSection new];
    _whole->_section.boundarySupplementaryItems = _configuration.boundarySupplementaryItems;
    y = [self addEdges:YES at:0 width:w to:_whole section:0];
  }
  for (NSInteger i = 0; i < total; i++) {
    SIMCompositionalSection *s = [SIMCompositionalSection new];
    NSCollectionLayoutSection *sec = s->_section = _provider(i, _environment);
    if (!sec) [NSException raise:NSInternalInconsistencyException format:@"Invalid section definition. Please specify a valid section definition when content is to be rendered for a section. This is a client error."];
    NSInteger count = [v numberOfItemsInSection:i], n = 0;
    NSDirectionalEdgeInsets c = sec.contentInsets;
    UIContentInsetsReference ref = sec.contentInsetsReference ?: _configuration.contentInsetsReference;
    if (ref == UIContentInsetsReferenceLayoutMargins || ref == UIContentInsetsReferenceReadableContent) { UIEdgeInsets m = v.layoutMargins; c.leading += m.left; c.trailing += m.right; }
    if (!across && (ref == UIContentInsetsReferenceAutomatic || ref == UIContentInsetsReferenceSafeArea)) { UIEdgeInsets e = self.simEdges; c.leading += e.left; c.trailing += e.right; }
    if (across) y = [self addAcross:s at:y section:i count:count insets:c];
    if (!across) {
    if (i == 0 && [sec->_list grouped] && c.top > 0) c.top *= 2;  // the first group has no footer above it
    const CGFloat behind = y;
    // Measured on iOS 18.0: a plain list keeps this above each title. With iOS 27 it isn't measured.
    if (sec->_list.headerMode != UICollectionLayoutListHeaderModeNone && sec->_list.appearance == UICollectionLayoutListAppearancePlain)
      y += sec->_list.headerTopPadding >= 0 ? sec->_list.headerTopPadding : Now() ? 0 : 22;
    s->_start = y;
    y = [self addEdges:YES at:y width:w to:s section:i] + c.top;
    CGSize in = CGSizeMake(MAX(0, w - c.leading - c.trailing), _environment->_size.height);
    BOOL side = sec.orthogonalScrollingBehavior != UICollectionLayoutSectionOrthogonalScrollingBehaviorNone;
    CGFloat x = c.leading, tall = 0;
    SIMSideways *sw = side ? [SIMSideways new] : nil;
    if (sw) sw->_groups = [NSMutableArray new];
    while (n < count) {
      NSInteger before = n;
      CGSize z = [self add:sec->_group at:CGPointMake(x, y) in:in force:-1 down:!side index:&n count:count to:s section:i];
      if (n == before) break;  // a group without items would never end
      if (side) {
        [sw->_groups addObject:[NSValue valueWithCGPoint:CGPointMake(x - c.leading, z.width)]];
        x += z.width + sec.interGroupSpacing;
        tall = MAX(tall, z.height);
      } else y += z.height + (n < count ? sec.interGroupSpacing : 0);
    }
    if (side) {
      sw->_frame = CGRectMake(c.leading, y, in.width, tall);
      sw->_width = MAX(0, x - sec.interGroupSpacing - c.leading);
      sw->_behavior = sec.orthogonalScrollingBehavior;
      sw->_properties = sec.orthogonalScrollingProperties;
      if (count) _sideways[@(i)] = sw;
      for (UICollectionViewLayoutAttributes *e in s->_items) e.simScroller = i;
      for (UICollectionViewLayoutAttributes *e in s->_others) if (![e.representedElementKind isEqual:UICollectionElementKindSectionHeader] && CGRectIntersectsRect(e.frame, CGRectMake(c.leading, y, x, tall))) e.simScroller = i;
      y += tall;
    }
    for (UICollectionViewLayoutAttributes *e in s->_items) e.frame = PixelRect(e.frame);
    if (sec->_list) {
      NSInteger last = (NSInteger)s->_items.count - 1;
      BOOL inset = sec->_list.appearance == UICollectionLayoutListAppearanceInsetGrouped, lead = sec->_list.headerMode == UICollectionLayoutListHeaderModeFirstItemInSection;
      for (NSInteger r = 0; r <= last; r++)
        s->_items[r].simRow = (SIMListRow){.on = YES, .first = r == (lead ? 1 : 0), .last = r == last, .header = lead && r == 0, .headed = lead && r > 0 && sec->_list.appearance >= UICollectionLayoutListAppearanceSidebar, .look = sec->_list.appearance,
          .separator = sec->_list.showsSeparators && !(lead && r == 0) && !(inset && r == last),
          .topSeparator = !Now() && sec->_list.showsSeparators && r == (lead ? 1 : 0) &&
                          (sec->_list.appearance == UICollectionLayoutListAppearanceGrouped || (sec->_list.appearance == UICollectionLayoutListAppearancePlain && sec->_list.headerMode != UICollectionLayoutListHeaderModeNone))};
      for (UICollectionViewLayoutAttributes *e in s->_items) e.simSeparator = [sec->_list simSeparatorAt:e.indexPath];
    }
    y = [self addEdges:NO at:y + c.bottom width:w to:s section:i];
    s->_end = y;
    if (i == 0 && !_wholeList && !_sidebar && sec->_list.appearance >= UICollectionLayoutListAppearanceSidebar) { _sidebar = YES; [v simFoundSidebar]; }
    // It covers the collection view's color, also far above the first section and below the last one.
    UIColor *behindColor = !sec->_list || sec->_list.appearance >= UICollectionLayoutListAppearanceSidebar ? nil : sec->_list.backgroundColor ?: [sec->_list grouped] ? UIColor.systemGroupedBackgroundColor : UIColor.systemBackgroundColor;
    if (behindColor) {
      UICollectionViewLayoutAttributes *b = [UICollectionViewLayoutAttributes layoutAttributesForDecorationViewOfKind:@"SIMListBackground" withIndexPath:[NSIndexPath indexPathForItem:0 inSection:i]];
      const CGFloat far = 2 * v.bounds.size.height, up = i ? 0 : far, down = i + 1 < total ? _configuration.interSectionSpacing : far;
      b.frame = CGRectMake(-a.left, behind - up, v.bounds.size.width, y - behind + up + down);
      b.zIndex = -10000;
      b.simColor = behindColor;
      [_backs addObject:b];
    }
    }
    NSInteger di = 0;
    for (NSCollectionLayoutDecorationItem *x2 in sec.decorationItems) {
      UICollectionViewLayoutAttributes *b = [UICollectionViewLayoutAttributes layoutAttributesForDecorationViewOfKind:x2.elementKind withIndexPath:[NSIndexPath indexPathForItem:di++ inSection:i]];
      NSDirectionalEdgeInsets e = x2.contentInsets;
      b.frame = across ? CGRectMake(s->_start + e.leading, e.top, y - s->_start - e.leading - e.trailing, _environment->_size.height - e.top - e.bottom)
                       : CGRectMake(e.leading, s->_start + e.top, w - e.leading - e.trailing, y - s->_start - e.top - e.bottom);
      b.zIndex = x2.zIndex;
      [s->_others addObject:b];
    }
    if (i + 1 < total) y += _configuration.interSectionSpacing;
    [_sections addObject:s];
  }
  if (_whole) y = _whole->_end = [self addEdges:NO at:y width:w to:_whole section:0];
  _content = across ? CGSizeMake(y, _environment->_size.height) : CGSizeMake(w, y);
  if (v.simRTL && self.flipsHorizontallyInOppositeLayoutDirection) [self simFlip:across];
}
- (BOOL)flipsHorizontallyInOppositeLayoutDirection { return YES; }
// Everything was placed from left to right; now the first column is on the right.
- (void)simFlip:(BOOL)across {
  CGFloat w = _content.width;
  NSInteger i = -1;
  for (SIMCompositionalSection *s in _sections) {
    i++;
    SIMSideways *sw = _sideways[@(i)];
    CGFloat inside = 0;
    if (sw) {
      sw->_flipped = YES;
      sw->_width = MAX(sw->_width, sw->_frame.size.width);
      // Its items are placed as if it hadn't been scrolled, so they are mirrored in its contents and moved with it.
      inside = sw->_frame.origin.x + sw->_width;
      sw->_frame.origin.x = w - CGRectGetMaxX(sw->_frame);
      inside += sw->_frame.origin.x;
    }
    for (NSArray<UICollectionViewLayoutAttributes *> *list in @[ s->_items, s->_others, s->_pinned ])
      for (UICollectionViewLayoutAttributes *e in list) e.center = CGPointMake((e.simScroller >= 0 ? inside : w) - e.center.x, e.center.y);
    if (across) { CGFloat a = s->_start; s->_start = w - s->_end; s->_end = w - a; }
  }
  if (_whole) for (NSArray<UICollectionViewLayoutAttributes *> *list in @[ _whole->_others, _whole->_pinned ])
    for (UICollectionViewLayoutAttributes *e in list) e.center = CGPointMake(w - e.center.x, e.center.y);
}
- (NSDictionary *)simSideways { return _sideways; }
- (CGSize)collectionViewContentSize { return _content; }
- (UICollectionViewLayoutAttributes *)pin:(UICollectionViewLayoutAttributes *)e in:(SIMCompositionalSection *)s {
  UICollectionView *v = self.collectionView;
  CGRect f = e.frame, b = UIEdgeInsetsInsetRect(v.bounds, v.adjustedContentInset);
  if (_configuration.scrollDirection == UICollectionViewScrollDirectionHorizontal) {
    if (v.simRTL) f.origin.x = MIN(s->_end - f.size.width, MAX(MIN(f.origin.x, CGRectGetMaxX(b) - f.size.width), s->_start));
    else f.origin.x = MAX(s->_start, MIN(MAX(f.origin.x, b.origin.x), s->_end - f.size.width));
    e = [e copy];
    e.frame = f;
    return e;
  }
  BOOL low = f.origin.y - s->_start > (s->_end - s->_start) / 2 && (s->_items.count || s == _whole);
  f.origin.y = low ? MAX(MIN(f.origin.y, CGRectGetMaxY(b) - f.size.height), s->_start) : MIN(MAX(f.origin.y, b.origin.y), s->_end - f.size.height);
  BOOL moved = !CGPointEqualToPoint(f.origin, e.frame.origin);
  e = [e copy];
  e.frame = f;
  e.simPinned = moved;
  return e;
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r {
  NSMutableArray *a = [NSMutableArray new];
  UICollectionView *v = self.collectionView;
  NSInteger i = -1;
  for (UICollectionViewLayoutAttributes *e in _backs) if (CGRectIntersectsRect(e.frame, r)) [a addObject:e];
  BOOL across = _configuration.scrollDirection == UICollectionViewScrollDirectionHorizontal;
  for (SIMCompositionalSection *s in _sections) {
    i++;
    if (s->_start > (across ? CGRectGetMaxX(r) : CGRectGetMaxY(r))) { if (across && v.simRTL) continue; break; }
    if (s->_end < (across ? CGRectGetMinX(r) : CGRectGetMinY(r))) continue;
    CGFloat dx = _sideways[@(i)] ? [v simSidewaysOffset:i] : 0;
    CGRect moved = CGRectOffset(r, dx, 0);
    NSUInteger before = a.count;
    for (UICollectionViewLayoutAttributes *e in s->_items) if (CGRectIntersectsRect(e.frame, moved)) [a addObject:e];
    for (UICollectionViewLayoutAttributes *e in s->_others) if (CGRectIntersectsRect(e.frame, e.simScroller >= 0 ? moved : r)) [a addObject:e];
    for (UICollectionViewLayoutAttributes *e in s->_pinned) { UICollectionViewLayoutAttributes *p = [self pin:e in:s]; if (CGRectIntersectsRect(p.frame, r)) [a addObject:p]; }
    // What is in sight now, which the app may change. Other rectangles are only questions about places.
    NSCollectionLayoutSectionVisibleItemsInvalidationHandler h = s->_section.visibleItemsInvalidationHandler;
    if (h && a.count > before && CGRectEqualToRect(r, v.bounds)) {
      NSRange own = NSMakeRange(before, a.count - before);
      NSArray *seen = [[NSArray alloc] initWithArray:[a subarrayWithRange:own] copyItems:YES];
      h(seen, _sideways[@(i)] ? CGPointMake(dx, 0) : v.contentOffset, _environment);
      [a replaceObjectsInRange:own withObjectsFromArray:seen];
    }
  }
  if (_whole) {
    for (UICollectionViewLayoutAttributes *e in _whole->_others) if (CGRectIntersectsRect(e.frame, r)) [a addObject:e];
    for (UICollectionViewLayoutAttributes *e in _whole->_pinned) { UICollectionViewLayoutAttributes *p = [self pin:e in:_whole]; if (CGRectIntersectsRect(p.frame, r)) [a addObject:p]; }
  }
  return a;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p {
  return p.section < (NSInteger)_sections.count && p.item < (NSInteger)_sections[p.section]->_items.count ? _sections[p.section]->_items[p.item] : nil;
}
- (UICollectionViewLayoutAttributes *)find:(NSString *)k at:(NSIndexPath *)p {
  if (_whole && !p.section && !p.item) {
    for (UICollectionViewLayoutAttributes *e in _whole->_others) if ([e.representedElementKind isEqual:k]) return e;
    for (UICollectionViewLayoutAttributes *e in _whole->_pinned) if ([e.representedElementKind isEqual:k]) return [self pin:e in:_whole];
  }
  if (p.section >= (NSInteger)_sections.count) return nil;
  SIMCompositionalSection *s = _sections[p.section];
  for (UICollectionViewLayoutAttributes *e in s->_others) if ([e.representedElementKind isEqual:k] && [e.indexPath isEqual:p]) return e;
  for (UICollectionViewLayoutAttributes *e in s->_pinned) if ([e.representedElementKind isEqual:k] && [e.indexPath isEqual:p]) return [self pin:e in:s];
  return nil;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return [self find:k at:p]; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForDecorationViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  for (UICollectionViewLayoutAttributes *e in _backs) if ([e.representedElementKind isEqual:k] && [e.indexPath isEqual:p]) return e;
  return [self find:k at:p];
}
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b { return !CGSizeEqualToSize(b.size, self.collectionView.bounds.size); }
- (BOOL)simTake:(UICollectionViewLayoutAttributes *)p for:(UICollectionViewLayoutAttributes *)o {
  if (!(o.simSelfWidth || o.simSelfHeight)) return NO;
  CGSize was = _asked[o.simKey] ? _asked[o.simKey].CGSizeValue : o.size;
  if (fabs(was.width - p.size.width) < 0.01 && fabs(was.height - p.size.height) < 0.01) { if (!_asked[o.simKey]) _asked[o.simKey] = [NSValue valueWithCGSize:p.size]; return NO; }
  _asked[o.simKey] = [NSValue valueWithCGSize:p.size];
  [self invalidateLayout];
  return YES;
}
- (void)simMoveItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections {
  [super simMoveItems:items sections:sections];
  NSMutableDictionary *now = [NSMutableDictionary new];
  for (NSArray *k in _asked) {
    NSIndexPath *p = k[1], *q;
    if ([k[0] length]) { NSInteger s = sections(p.section); q = s < 0 ? nil : [NSIndexPath indexPathForItem:p.item inSection:s]; } else q = items(p);
    if (q) now[@[ k[0], q ]] = _asked[k];
  }
  _asked = now;
}
@end
