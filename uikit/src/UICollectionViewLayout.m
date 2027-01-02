#import "UICollectionViewPrivate.h"
#import "SIMNib.h"

NSString *const UICollectionElementKindSectionHeader = @"UICollectionElementKindSectionHeader";
NSString *const UICollectionElementKindSectionFooter = @"UICollectionElementKindSectionFooter";
const CGSize UICollectionViewFlowLayoutAutomaticSize = {1.7976931348623157e308, 1.7976931348623157e308};

@implementation SIMSideways
@end

@implementation UICollectionViewLayoutAttributes
+ (instancetype)make:(UICollectionElementCategory)c kind:(NSString *)k path:(NSIndexPath *)p {
  UICollectionViewLayoutAttributes *a = [self new];
  a->_representedElementCategory = c; a->_representedElementKind = [k copy]; a->_indexPath = p;
  return a;
}
+ (instancetype)layoutAttributesForCellWithIndexPath:(NSIndexPath *)p { return [self make:UICollectionElementCategoryCell kind:nil path:p]; }
+ (instancetype)layoutAttributesForSupplementaryViewOfKind:(NSString *)k withIndexPath:(NSIndexPath *)p { return [self make:UICollectionElementCategorySupplementaryView kind:k path:p]; }
+ (instancetype)layoutAttributesForDecorationViewOfKind:(NSString *)k withIndexPath:(NSIndexPath *)p { return [self make:UICollectionElementCategoryDecorationView kind:k path:p]; }
- (instancetype)init {
  if ((self = [super init])) { _alpha = 1; _transform3D = CATransform3DIdentity; _simScroller = -1; }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  UICollectionViewLayoutAttributes *a = [[self class] new];
  a->_representedElementCategory = _representedElementCategory; a->_representedElementKind = _representedElementKind; a->_indexPath = _indexPath;
  a->_center = _center; a->_size = _size; a->_transform3D = _transform3D; a->_alpha = _alpha; a->_zIndex = _zIndex; a->_hidden = _hidden;
  a->_simSelfWidth = _simSelfWidth; a->_simSelfHeight = _simSelfHeight; a->_simPinned = _simPinned; a->_simScroller = _simScroller; a->_simRow = _simRow; a->_simSeparator = _simSeparator; a->_simColor = _simColor;
  return a;
}
- (BOOL)isEqual:(id)o {
  if (o == self) return YES;
  if (![o isKindOfClass:[UICollectionViewLayoutAttributes class]]) return NO;
  UICollectionViewLayoutAttributes *b = o;
  return _representedElementCategory == b->_representedElementCategory && (_representedElementKind == b->_representedElementKind || [_representedElementKind isEqual:b->_representedElementKind])
    && (_indexPath == b->_indexPath || [_indexPath isEqual:b->_indexPath]) && CGPointEqualToPoint(_center, b->_center) && CGSizeEqualToSize(_size, b->_size)
    && CATransform3DEqualToTransform(_transform3D, b->_transform3D) && _alpha == b->_alpha && _zIndex == b->_zIndex && _hidden == b->_hidden;
}
- (NSUInteger)hash { return _indexPath.hash ^ _representedElementKind.hash; }
- (CGAffineTransform)transform { return CATransform3DGetAffineTransform(_transform3D); }
- (void)setTransform:(CGAffineTransform)t { _transform3D = CATransform3DMakeAffineTransform(t); }
- (CGRect)bounds { return CGRectMake(0, 0, _size.width, _size.height); }
- (void)setBounds:(CGRect)b { _size = b.size; }
- (CGRect)frame {
  CGRect r = CGRectApplyAffineTransform(CGRectMake(-_size.width / 2, -_size.height / 2, _size.width, _size.height), self.transform);
  return CGRectOffset(r, _center.x, _center.y);
}
- (void)setFrame:(CGRect)f { _size = f.size; _center = CGPointMake(CGRectGetMidX(f), CGRectGetMidY(f)); }
- (NSArray *)simKey { return @[ _representedElementKind ?: @"", _indexPath ]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@ %@ %@ %@>", [self class], _representedElementKind ?: @"cell", _indexPath, NSStringFromCGRect(self.frame)]; }
@end

@implementation UICollectionViewLayoutInvalidationContext {
  NSMutableArray<NSIndexPath *> *_items;
  NSMutableDictionary<NSString *, NSMutableArray<NSIndexPath *> *> *_views, *_decorations;
}
- (BOOL)invalidateEverything { return _simEverything; }
- (BOOL)invalidateDataSourceCounts { return _simCounts; }
static void Add(NSMutableDictionary<NSString *, NSMutableArray<NSIndexPath *> *> *__strong *d, NSString *k, NSArray *p) { if (!*d) *d = [NSMutableDictionary new]; if (!(*d)[k]) (*d)[k] = [NSMutableArray new]; [(*d)[k] addObjectsFromArray:p]; }
- (void)invalidateItemsAtIndexPaths:(NSArray *)p { if (!_items) _items = [NSMutableArray new]; [_items addObjectsFromArray:p]; }
- (void)invalidateSupplementaryElementsOfKind:(NSString *)k atIndexPaths:(NSArray *)p { Add(&_views, k, p); }
- (void)invalidateDecorationElementsOfKind:(NSString *)k atIndexPaths:(NSArray *)p { Add(&_decorations, k, p); }
- (NSArray *)invalidatedItemIndexPaths { return [_items copy]; }
- (NSDictionary *)invalidatedSupplementaryIndexPaths { return [_views copy]; }
- (NSDictionary *)invalidatedDecorationIndexPaths { return [_decorations copy]; }
- (NSArray *)previousIndexPathsForInteractivelyMovingItems { return _simFrom; }
- (NSArray *)targetIndexPathsForInteractivelyMovingItems { return _simTo; }
- (CGPoint)interactiveMovementTarget { return _simPoint; }
@end
@implementation UICollectionViewFlowLayoutInvalidationContext
- (instancetype)init { if ((self = [super init])) _invalidateFlowLayoutDelegateMetrics = _invalidateFlowLayoutAttributes = YES; return self; }
@end
@implementation UICollectionViewUpdateItem
+ (instancetype)simItem:(UICollectionUpdateAction)a from:(NSIndexPath *)f to:(NSIndexPath *)t { UICollectionViewUpdateItem *u = [self new]; u->_updateAction = a; u->_indexPathBeforeUpdate = f; u->_indexPathAfterUpdate = t; return u; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@ %d %@ %@>", [self class], (int)_updateAction, _indexPathBeforeUpdate, _indexPathAfterUpdate]; }
@end

@implementation UICollectionViewLayout { BOOL _ready, _simCounting; }
+ (Class)layoutAttributesClass { return [UICollectionViewLayoutAttributes class]; }
- (instancetype)init { if ((self = [super init])) _simDecorations = [NSMutableDictionary new]; return self; }
- (instancetype)initWithCoder:(NSCoder *)c {
  SEL s = @selector(init);
  self = ((id(*)(id, SEL))SIMSystemMethod(self, s))(self, s);
  if (self) SIMNibDecode(c, self);
  return self;
}
- (void)encodeWithCoder:(NSCoder *)c { [NSException raise:NSInvalidArgumentException format:@"%@ cannot be archived", [self class]]; }
- (void)simAttach:(UICollectionView *)v { _collectionView = v; _ready = NO; }
+ (Class)invalidationContextClass { return [UICollectionViewLayoutInvalidationContext class]; }
- (void)invalidateLayout {
  UICollectionViewLayoutInvalidationContext *c = [[[self class] invalidationContextClass] new];
  c.simEverything = YES;
  c.simCounts = _simCounting;
  _simAskAgain = YES;
  [self invalidateLayoutWithContext:c];
}
- (void)simInvalidateCounts:(BOOL)everything {
  if (!everything && [self methodForSelector:@selector(invalidateLayoutWithContext:)] != [UICollectionViewLayout instanceMethodForSelector:@selector(invalidateLayoutWithContext:)]) {
    // Items came and went. Layouts that keep their own list, such as ChatLayout, change it in prepareForCollectionViewUpdates:, and only make a new one for invalidateEverything.
    UICollectionViewLayoutInvalidationContext *c = [[[self class] invalidationContextClass] new];
    c.simCounts = YES;
    [self invalidateLayoutWithContext:c];
    return;
  }
  _simCounting = YES;
  [self invalidateLayout];
  _simCounting = NO;
}
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)c {
  _ready = NO;
  UICollectionView *v = _collectionView;
  CGPoint by = c.contentOffsetAdjustment;
  if (by.x != 0 || by.y != 0) v.contentOffset = CGPointMake(v.contentOffset.x + by.x, v.contentOffset.y + by.y);
  [v setNeedsLayout];
}
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForBoundsChange:(CGRect)b { return [[[self class] invalidationContextClass] new]; }
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)p withOriginalAttributes:(UICollectionViewLayoutAttributes *)o {
  UICollectionViewLayoutInvalidationContext *c = [[[self class] invalidationContextClass] new];
  if (o.representedElementCategory == UICollectionElementCategoryCell) [c invalidateItemsAtIndexPaths:@[ o.indexPath ]];
  else if (o.representedElementCategory == UICollectionElementCategorySupplementaryView) [c invalidateSupplementaryElementsOfKind:o.representedElementKind atIndexPaths:@[ o.indexPath ]];
  return c;
}
- (void)prepareForCollectionViewUpdates:(NSArray *)u {}
- (void)finalizeCollectionViewUpdates {}
- (UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingDecorationElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingDecorationElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (void)prepareForAnimatedBoundsChange:(CGRect)b {}
- (void)finalizeAnimatedBoundsChange {}
- (void)prepareForTransitionToLayout:(UICollectionViewLayout *)l {}
- (void)prepareForTransitionFromLayout:(UICollectionViewLayout *)l {}
- (void)finalizeLayoutTransition {}
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForInteractivelyMovingItems:(NSArray *)to withTargetPosition:(CGPoint)q previousIndexPaths:(NSArray *)from previousPosition:(CGPoint)was {
  UICollectionViewLayoutInvalidationContext *c = [[[self class] invalidationContextClass] new];
  c.simFrom = from; c.simTo = to; c.simPoint = q;
  [c invalidateItemsAtIndexPaths:[from arrayByAddingObjectsFromArray:to]];
  return c;
}
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForEndingInteractiveMovementOfItemsToFinalIndexPaths:(NSArray *)to previousIndexPaths:(NSArray *)from movementCancelled:(BOOL)c {
  return [self invalidationContextForInteractivelyMovingItems:to withTargetPosition:CGPointZero previousIndexPaths:from previousPosition:CGPointZero];
}
- (NSArray *)indexPathsToDeleteForSupplementaryViewOfKind:(NSString *)k { return @[]; }
- (NSArray *)indexPathsToDeleteForDecorationViewOfKind:(NSString *)k { return @[]; }
- (NSArray *)indexPathsToInsertForSupplementaryViewOfKind:(NSString *)k { return @[]; }
- (NSArray *)indexPathsToInsertForDecorationViewOfKind:(NSString *)k { return @[]; }
- (UIUserInterfaceLayoutDirection)developmentLayoutDirection { return UIApplication.sharedApplication.userInterfaceLayoutDirection; }
- (NSIndexPath *)targetIndexPathForInteractivelyMovingItem:(NSIndexPath *)p withPosition:(CGPoint)q { return [_collectionView indexPathForItemAtPoint:q] ?: p; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForInteractivelyMovingItemAtIndexPath:(NSIndexPath *)p withTargetPosition:(CGPoint)q {
  UICollectionViewLayoutAttributes *a = [[self layoutAttributesForItemAtIndexPath:p] copy];
  a.center = q; a.zIndex = 1000;
  return a;
}
- (BOOL)flipsHorizontallyInOppositeLayoutDirection { return NO; }
- (CGPoint)targetContentOffsetForProposedContentOffset:(CGPoint)p { return p; }
- (void)simPrepare {
  if (_ready) return;
  _ready = YES;
  BOOL outer = _simPreparing;
  _simPreparing = YES; [self prepareLayout]; _simPreparing = outer;
}
- (void)prepareLayout {}
- (CGSize)collectionViewContentSize { return CGSizeZero; }
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r { return nil; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForDecorationViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingItemAtIndexPath:(NSIndexPath *)p { return nil; }
- (UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingItemAtIndexPath:(NSIndexPath *)p { return nil; }
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b { return NO; }
- (BOOL)shouldInvalidateLayoutForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)p withOriginalAttributes:(UICollectionViewLayoutAttributes *)o { return NO; }
- (CGPoint)targetContentOffsetForProposedContentOffset:(CGPoint)p withScrollingVelocity:(CGPoint)v { return p; }
- (void)registerClass:(Class)c forDecorationViewOfKind:(NSString *)k { _simDecorations[k] = c; }
- (void)registerNib:(UINib *)n forDecorationViewOfKind:(NSString *)k { _simDecorations[k] = n; }
- (NSDictionary *)simSideways { return nil; }
- (BOOL)simTake:(UICollectionViewLayoutAttributes *)p for:(UICollectionViewLayoutAttributes *)o {
  if (![self shouldInvalidateLayoutForPreferredLayoutAttributes:p withOriginalAttributes:o]) return NO;
  [self invalidateLayoutWithContext:[self invalidationContextForPreferredLayoutAttributes:p withOriginalAttributes:o]];
  _ready = NO;
  return YES;
}
- (void)simMoveItems:(NSIndexPath * (^)(NSIndexPath *))i sections:(NSInteger (^)(NSInteger))s { _ready = NO; }
- (UIColor *)simBackground { return nil; }
- (UISwipeActionsConfiguration *)simSwipeActionsAt:(NSIndexPath *)p leading:(BOOL)leading { return nil; }
@end

#pragma mark Flow
@implementation UICollectionViewFlowLayout {
  NSMutableArray<NSMutableArray<UICollectionViewLayoutAttributes *> *> *_items;
  NSMutableArray<UICollectionViewLayoutAttributes *> *_edges;  // headers and footers
  NSMutableArray<NSValue *> *_extents;                          // start and end of each section
  NSMutableDictionary<NSIndexPath *, NSValue *> *_asked;
  CGSize _content;
  CGFloat _breadth;
  BOOL _stale;
  UICollectionViewLayoutAttributes *_sizing;  // the item whose size the delegate is asked for
}
- (instancetype)init {
  if ((self = [super init])) { _minimumLineSpacing = _minimumInteritemSpacing = 10; _itemSize = CGSizeMake(50, 50); _asked = [NSMutableDictionary new]; }
  return self;
}
// Layouts often set their sizes in prepareLayout, before or after calling super. That counts at once and doesn't ask for another layout.
#define CHANGED(type, name, set) \
  - (void)set:(type)v { \
    if (!memcmp(&name, &v, sizeof v)) return; \
    name = v; \
    if (self.simPreparing) _stale = YES; else [self invalidateLayout]; \
  }
CHANGED(CGFloat, _minimumLineSpacing, setMinimumLineSpacing) CHANGED(CGFloat, _minimumInteritemSpacing, setMinimumInteritemSpacing)
CHANGED(CGSize, _itemSize, setItemSize) CHANGED(CGSize, _estimatedItemSize, setEstimatedItemSize)
CHANGED(CGSize, _headerReferenceSize, setHeaderReferenceSize) CHANGED(CGSize, _footerReferenceSize, setFooterReferenceSize)
CHANGED(UIEdgeInsets, _sectionInset, setSectionInset) CHANGED(UICollectionViewFlowLayoutSectionInsetReference, _sectionInsetReference, setSectionInsetReference) CHANGED(UICollectionViewScrollDirection, _scrollDirection, setScrollDirection)
+ (Class)invalidationContextClass { return [UICollectionViewFlowLayoutInvalidationContext class]; }
- (BOOL)selfSizing { return _estimatedItemSize.width > 0 || _estimatedItemSize.height > 0 || _itemSize.width == UICollectionViewFlowLayoutAutomaticSize.width; }
- (void)prepareLayout { [super prepareLayout]; [self simArrange]; }
- (void)simArrange {
  _stale = NO;
  UICollectionView *v = self.collectionView;
  id<UICollectionViewDelegateFlowLayout> d = (id)v.delegate;
  BOOL side = _scrollDirection == UICollectionViewScrollDirectionHorizontal, own = [self selfSizing];
  UIEdgeInsets a = v.adjustedContentInset;
  CGFloat breadth = side ? v.bounds.size.height - a.top - a.bottom : v.bounds.size.width - a.left - a.right, y = 0;
  if (breadth != _breadth) { _breadth = breadth; [_asked removeAllObjects]; }
  _items = [NSMutableArray new]; _edges = [NSMutableArray new]; _extents = [NSMutableArray new];
  CGFloat k = UIScreen.mainScreen.scale;
  UIEdgeInsets more = _sectionInsetReference == UICollectionViewFlowLayoutSectionInsetFromSafeArea ? v.safeAreaInsets : _sectionInsetReference == UICollectionViewFlowLayoutSectionInsetFromLayoutMargins ? v.simEffectiveMargins : UIEdgeInsetsZero;
  // What the content inset already keeps free isn't kept free twice.
  more = side ? UIEdgeInsetsMake(MAX(0, more.top - a.top), 0, MAX(0, more.bottom - a.bottom), 0) : UIEdgeInsetsMake(0, MAX(0, more.left - a.left), 0, MAX(0, more.right - a.right));
  // Laid out as if scrolling down; `R` turns it around for sideways layouts.
#define R(x, y, w, h) (side ? CGRectMake(y, x, h, w) : CGRectMake(x, y, w, h))
#define PX(v) (round((v) * k) / k)
  for (NSInteger s = 0; s < v.numberOfSections; s++) {
    UIEdgeInsets i = [d respondsToSelector:@selector(collectionView:layout:insetForSectionAtIndex:)] ? [d collectionView:v layout:self insetForSectionAtIndex:s] : _sectionInset;
    i = UIEdgeInsetsMake(i.top + more.top, i.left + more.left, i.bottom + more.bottom, i.right + more.right);
    CGFloat line = [d respondsToSelector:@selector(collectionView:layout:minimumLineSpacingForSectionAtIndex:)] ? [d collectionView:v layout:self minimumLineSpacingForSectionAtIndex:s] : _minimumLineSpacing;
    CGFloat gap = [d respondsToSelector:@selector(collectionView:layout:minimumInteritemSpacingForSectionAtIndex:)] ? [d collectionView:v layout:self minimumInteritemSpacingForSectionAtIndex:s] : _minimumInteritemSpacing;
    CGSize head = [d respondsToSelector:@selector(collectionView:layout:referenceSizeForHeaderInSection:)] ? [d collectionView:v layout:self referenceSizeForHeaderInSection:s] : _headerReferenceSize;
    CGSize foot = [d respondsToSelector:@selector(collectionView:layout:referenceSizeForFooterInSection:)] ? [d collectionView:v layout:self referenceSizeForFooterInSection:s] : _footerReferenceSize;
    CGFloat start = y, before = side ? i.left : i.top, after = side ? i.right : i.bottom, lead = side ? i.top : i.left, trail = side ? i.bottom : i.right;
    NSIndexPath *zero = [NSIndexPath indexPathForItem:0 inSection:s];
    CGFloat h = side ? head.width : head.height;
    if (h > 0) {
      UICollectionViewLayoutAttributes *e = [[self class].layoutAttributesClass layoutAttributesForSupplementaryViewOfKind:UICollectionElementKindSectionHeader withIndexPath:zero];
      e.frame = R(0, y, breadth, h); e.zIndex = 10;
      [_edges addObject:e];
      y += h;
    }
    y += before;
    NSInteger n = [v numberOfItemsInSection:s];
    NSMutableArray<UICollectionViewLayoutAttributes *> *items = [NSMutableArray new];
    BOOL even = YES;
    CGFloat w0 = 0, room = breadth - lead - trail;
    for (NSInteger r = 0; r < n; r++) {
      NSIndexPath *p = [NSIndexPath indexPathForItem:r inSection:s];
      UICollectionViewLayoutAttributes *e = [[self class].layoutAttributesClass layoutAttributesForCellWithIndexPath:p];
      NSIndexPath *told = [d respondsToSelector:@selector(collectionView:layout:sizeForItemAtIndexPath:)] ? [v dataSourceIndexPathForPresentationIndexPath:[v simItemAt:p]] : nil;  // nil for a placeholder too
      _sizing = e;
      CGSize z = told ? [d collectionView:v layout:self sizeForItemAtIndexPath:told] : _itemSize;
      _sizing = nil;
      if (own) {
        e.simSelfWidth = e.simSelfHeight = YES;
        BOOL automatic = _estimatedItemSize.width == UICollectionViewFlowLayoutAutomaticSize.width;
        z = _asked[p] ? _asked[p].CGSizeValue : !automatic && _estimatedItemSize.width > 0 ? _estimatedItemSize : _itemSize.width == UICollectionViewFlowLayoutAutomaticSize.width ? CGSizeMake(50, 50) : _itemSize;
      }
      e.size = z;
      CGFloat w = side ? z.height : z.width;
      if (r == 0) w0 = w; else if (fabs(w - w0) > 1e-6) even = NO;
      [items addObject:e];
    }
    NSInteger across = even && w0 > 0 ? MAX(1, (NSInteger)floor((room + gap + 1e-6) / (w0 + gap))) : 0;
    for (NSInteger r = 0; r < n;) {
      CGFloat used = 0, tall = 0;
      NSInteger e = r;
      for (; e < n; e++) {
        CGSize z = items[e].size;
        CGFloat w = side ? z.height : z.width;
        if (e > r && used + gap + w > room + 1e-6) break;
        used += w + (e > r ? gap : 0);
        tall = MAX(tall, side ? z.width : z.height);
      }
      NSInteger c = e - r;
      CGFloat x = lead, space = gap;
      if (across > 1) space = (room - w0 * across) / (across - 1);         // the last line keeps the columns
      else if (e < n && c > 1) space = gap + (room - used) / (c - 1);
      else if (c == 1 && (e < n || across == 1)) x = lead + (room - used) / 2;
      for (; r < e; r++) {
        CGSize z = items[r].size;
        CGFloat w = side ? z.height : z.width, t = side ? z.width : z.height;
        items[r].frame = R(PX(x), PX(y + (tall - t) / 2), w, t);
        x += w + space;
      }
      y += tall + (e < n ? line : 0);
    }
    y += after;
    [_items addObject:items];
    h = side ? foot.width : foot.height;
    if (h > 0) {
      UICollectionViewLayoutAttributes *e = [[self class].layoutAttributesClass layoutAttributesForSupplementaryViewOfKind:UICollectionElementKindSectionFooter withIndexPath:zero];
      e.frame = R(0, y, breadth, h); e.zIndex = 10;
      [_edges addObject:e];
      y += h;
    }
    [_extents addObject:[NSValue valueWithCGPoint:CGPointMake(start, y)]];
  }
  _content = side ? CGSizeMake(y, breadth) : CGSizeMake(breadth, y);
  if (v.simRTL && self.flipsHorizontallyInOppositeLayoutDirection) {
    for (NSArray<UICollectionViewLayoutAttributes *> *list in [_items arrayByAddingObject:_edges]) for (UICollectionViewLayoutAttributes *e in list) e.center = CGPointMake(_content.width - e.center.x, e.center.y);
    if (side) for (NSUInteger k = 0; k < _extents.count; k++) { CGPoint p = _extents[k].CGPointValue; _extents[k] = [NSValue valueWithCGPoint:CGPointMake(_content.width - p.y, _content.width - p.x)]; }
  }
#undef R
#undef PX
}
- (CGSize)collectionViewContentSize {
  if (self.collectionView && !self.simPreparing) [self simPrepare];  // apps ask for it right after new data came
  if (_stale) [self simArrange];
  return _content;
}
- (UICollectionViewLayoutAttributes *)pinned:(UICollectionViewLayoutAttributes *)e {
  BOOL head = [e.representedElementKind isEqual:UICollectionElementKindSectionHeader];
  if (!(head ? _sectionHeadersPinToVisibleBounds : _sectionFootersPinToVisibleBounds)) return e;
  UICollectionView *v = self.collectionView;
  UIEdgeInsets a = v.adjustedContentInset;
  CGRect f = e.frame, b = UIEdgeInsetsInsetRect(v.bounds, a);
  CGPoint x = _extents[e.indexPath.section].CGPointValue;
  if (_scrollDirection == UICollectionViewScrollDirectionHorizontal) f.origin.x = head ? MIN(MAX(f.origin.x, b.origin.x), x.y - f.size.width) : MAX(MIN(f.origin.x, CGRectGetMaxX(b) - f.size.width), x.x);
  else f.origin.y = head ? MIN(MAX(f.origin.y, b.origin.y), x.y - f.size.height) : MAX(MIN(f.origin.y, CGRectGetMaxY(b) - f.size.height), x.x);
  BOOL moved = !CGPointEqualToPoint(f.origin, e.frame.origin);
  e = [e copy];
  e.frame = f;
  e.simPinned = moved;
  return e;
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r {
  if (_stale) [self simArrange];
  NSMutableArray *a = [NSMutableArray new];
  for (NSArray *s in _items) for (UICollectionViewLayoutAttributes *e in s) if (CGRectIntersectsRect(e.frame, r)) [a addObject:e];
  for (UICollectionViewLayoutAttributes *e in _edges) { UICollectionViewLayoutAttributes *p = [self pinned:e]; if (CGRectIntersectsRect(p.frame, r)) [a addObject:p]; }
  return a;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p {
  if (_stale || (!_items && self.collectionView)) [self simArrange];
  return p.section < (NSInteger)_items.count && p.item < (NSInteger)_items[p.section].count ? _items[p.section][p.item] : [_sizing.indexPath isEqual:p] ? _sizing : nil;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  if (_stale) [self simArrange];
  for (UICollectionViewLayoutAttributes *e in _edges) if ([e.representedElementKind isEqual:k] && [e.indexPath isEqual:p]) return [self pinned:e];
  return nil;
}
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b {
  CGSize now = self.collectionView.bounds.size;
  return _scrollDirection == UICollectionViewScrollDirectionHorizontal ? b.size.height != now.height : b.size.width != now.width;
}
- (BOOL)simTake:(UICollectionViewLayoutAttributes *)p for:(UICollectionViewLayoutAttributes *)o {
  if (!o.simSelfHeight || CGSizeEqualToSize(p.size, o.size)) return [super simTake:p for:o];
  _asked[o.indexPath] = [NSValue valueWithCGSize:p.size];
  [self invalidateLayout];
  return YES;
}
- (void)simMoveItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections {
  [super simMoveItems:items sections:sections];
  NSMutableDictionary *now = [NSMutableDictionary new];
  for (NSIndexPath *p in _asked) { NSIndexPath *q = items(p); if (q) now[q] = _asked[p]; }
  _asked = now;
}
@end

@implementation UICollectionViewTransitionLayout { NSMutableDictionary<NSString *, NSNumber *> *_values; }
- (instancetype)initWithCurrentLayout:(UICollectionViewLayout *)a nextLayout:(UICollectionViewLayout *)b {
  if ((self = [super init])) { _currentLayout = a; _nextLayout = b; _values = [NSMutableDictionary new]; }
  return self;
}
- (void)simAttach:(UICollectionView *)v { [super simAttach:v]; [_currentLayout simAttach:v]; [_nextLayout simAttach:v]; }
- (void)setTransitionProgress:(CGFloat)p { _transitionProgress = p; [self invalidateLayout]; }
- (void)updateValue:(CGFloat)v forAnimatedKey:(NSString *)k { _values[k] = @(v); }
- (CGFloat)valueForAnimatedKey:(NSString *)k { return _values[k].doubleValue; }
- (void)prepareLayout { [super prepareLayout]; [_currentLayout simPrepare]; [_nextLayout simPrepare]; }
static CGFloat Mix(CGFloat a, CGFloat b, CGFloat t) { return a + (b - a) * t; }
- (CGSize)collectionViewContentSize {
  CGSize a = _currentLayout.collectionViewContentSize, b = _nextLayout.collectionViewContentSize;
  return CGSizeMake(Mix(a.width, b.width, _transitionProgress), Mix(a.height, b.height, _transitionProgress));
}
- (UICollectionViewLayoutAttributes *)simMix:(UICollectionViewLayoutAttributes *)a with:(UICollectionViewLayoutAttributes *)b {
  if (!a || !b) return a ?: b;
  UICollectionViewLayoutAttributes *m = [a copy];
  CGFloat t = _transitionProgress;
  CATransform3D p = a.transform3D, q = b.transform3D;
  m.size = CGSizeMake(Mix(a.size.width, b.size.width, t), Mix(a.size.height, b.size.height, t));
  m.center = CGPointMake(Mix(a.center.x, b.center.x, t), Mix(a.center.y, b.center.y, t));
  for (int i = 0; i < 16; i++) ((CGFloat *)&p)[i] = Mix(((CGFloat *)&p)[i], ((CGFloat *)&q)[i], t);
  m.transform3D = p;
  m.alpha = Mix(a.alpha, b.alpha, t);
  m.zIndex = t < 0.5 ? a.zIndex : b.zIndex;
  return m;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p {
  return [self simMix:[_currentLayout layoutAttributesForItemAtIndexPath:p] with:[_nextLayout layoutAttributesForItemAtIndexPath:p]];
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  return [self simMix:[_currentLayout layoutAttributesForSupplementaryViewOfKind:k atIndexPath:p] with:[_nextLayout layoutAttributesForSupplementaryViewOfKind:k atIndexPath:p]];
}
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r {
  // What either layout shows there, or shows on the way.
  NSMutableArray *out = [NSMutableArray new];
  NSMutableSet *seen = [NSMutableSet new];
  for (UICollectionViewLayout *l in @[ _currentLayout, _nextLayout ])
    for (UICollectionViewLayoutAttributes *a in [l layoutAttributesForElementsInRect:CGRectInset(r, -r.size.width, -r.size.height)]) {
      NSArray *key = @[ @(a.representedElementCategory), a.representedElementKind ?: @"", a.indexPath ];
      if ([seen containsObject:key] || a.representedElementCategory == UICollectionElementCategoryDecorationView) continue;
      [seen addObject:key];
      UICollectionViewLayoutAttributes *m = a.representedElementCategory == UICollectionElementCategoryCell ? [self layoutAttributesForItemAtIndexPath:a.indexPath]
          : [self layoutAttributesForSupplementaryViewOfKind:a.representedElementKind atIndexPath:a.indexPath];
      if (m && CGRectIntersectsRect(m.frame, r)) [out addObject:m];
    }
  return out;
}
@end
