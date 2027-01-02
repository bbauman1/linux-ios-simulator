#import "UICollectionViewPrivate.h"
#import "SIMNib.h"
#import "SIMSelectionPan.h"

#define IP(i, s) [NSIndexPath indexPathForItem:i inSection:s]

// Holds the cells of a section that scrolls sideways.
@interface _UICollectionViewOrthogonalScrollView : UIScrollView <UIScrollViewDelegate>
@property(nonatomic, strong) SIMSideways *simInfo;
@property(nonatomic, weak) UICollectionView *simCollection;
@end
@implementation _UICollectionViewOrthogonalScrollView
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.clipsToBounds = NO;
    self.showsHorizontalScrollIndicator = self.showsVerticalScrollIndicator = NO;
    self.alwaysBounceHorizontal = YES;
    self.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.delegate = self;
  }
  return self;
}
// Cells hang over the sides and can still be touched there.
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { CGRect b = self.bounds; return p.y >= CGRectGetMinY(b) && p.y < CGRectGetMaxY(b); }
- (void)scrollViewDidScroll:(UIScrollView *)s { [self.simCollection setNeedsLayout]; }
- (void)scrollViewWillEndDragging:(UIScrollView *)s withVelocity:(CGPoint)v targetContentOffset:(inout CGPoint *)t {
  UICollectionLayoutSectionOrthogonalScrollingBehavior b = _simInfo->_behavior;
  if (b == UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous || !_simInfo->_groups.count) return;
  CGFloat page = self.bounds.size.width, least = -self.contentInset.left, most = MAX(least, self.contentSize.width - page + self.contentInset.right), now = self.contentOffset.x;
  NSMutableArray<NSNumber *> *stops = [NSMutableArray new];
  if (b == UICollectionLayoutSectionOrthogonalScrollingBehaviorPaging) for (CGFloat x = 0; x < self.contentSize.width; x += page) [stops addObject:@(MIN(x, most))];
  else for (NSValue *g in _simInfo->_groups) {
    CGPoint p = g.CGPointValue;
    CGFloat x = b == UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPagingCentered ? p.x + p.y / 2 - page / 2 : p.x;
    [stops addObject:@(MAX(least, MIN(x, most)))];
  }
  BOOL paging = b != UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuousGroupLeadingBoundary;
  if (_simInfo->_flipped) {  // the same stops, counted from the right
    NSMutableArray *turned = [NSMutableArray new];
    for (NSNumber *n in stops.reverseObjectEnumerator) [turned addObject:@(most - n.doubleValue)];
    stops = turned;
  }
  // Paging goes to the stop nearest to where the finger's speed leads.
  CGFloat from = t->x, best = stops[0].doubleValue;
  if (paging && fabs(v.x) > 0.2) {  // a flick goes to the next stop
    if (v.x > 0) { best = stops.lastObject.doubleValue; for (NSNumber *n in stops) if (n.doubleValue > now + 0.5) { best = n.doubleValue; break; } }
    else for (NSNumber *n in stops) if (n.doubleValue < now - 0.5) best = n.doubleValue;
  } else for (NSNumber *n in stops) if (fabs(n.doubleValue - from) < fabs(best - from)) best = n.doubleValue;
  t->x = best;
}
- (NSString *)simAccessibilityRole { return @"scrollView"; }
@end

@implementation UICollectionViewCellRegistration { @public Class _class; void (^_handler)(UICollectionViewCell *, NSIndexPath *, id); NSString *_name; }
+ (instancetype)registrationWithCellClass:(Class)c configurationHandler:(void (^)(__kindof UICollectionViewCell *, NSIndexPath *, id))h {
  UICollectionViewCellRegistration *r = [self new];
  r->_class = c; r->_handler = [h copy]; r->_name = [NSString stringWithFormat:@"UICollectionViewCellRegistration %p", r];
  return r;
}
@end
@implementation UICollectionViewSupplementaryRegistration { @public Class _class; void (^_handler)(UICollectionReusableView *, NSString *, NSIndexPath *); NSString *_name, *_kind; }
+ (instancetype)registrationWithSupplementaryClass:(Class)c elementKind:(NSString *)k configurationHandler:(void (^)(__kindof UICollectionReusableView *, NSString *, NSIndexPath *))h {
  UICollectionViewSupplementaryRegistration *r = [self new];
  r->_class = c; r->_kind = [k copy]; r->_handler = [h copy]; r->_name = [NSString stringWithFormat:@"UICollectionViewSupplementaryRegistration %p", r];
  return r;
}
@end

@interface UICollectionView () <SIMSwipeOwner, SIMSelectsMany>
@end
void SIMAnimateRows(void (^changes)(void), void (^done)(BOOL)) {
  if (SIMSystemVersion() >= 27) [UIView animateWithSpringDuration:2 * M_PI / 21 bounce:0 initialSpringVelocity:0 delay:0 options:0 animations:changes completion:done];
  else [UIView animateWithDuration:0.3 animations:changes completion:done];
}
@implementation UICollectionView {
  SIMSelectionPan *_many;
 UITableViewIndex *_index; BOOL _indexLoaded;
  void (^_interactive)(BOOL, BOOL);
  UIContextMenuInteraction *_held;
  NSIndexPath *_heldItem;
  NSMutableArray<NSNumber *> *_counts;  // nil: not loaded
  NSMutableDictionary<NSIndexPath *, UICollectionViewCell *> *_cells;
  NSMutableDictionary<NSArray *, UICollectionReusableView *> *_others;  // by kind and index path
  NSMutableDictionary<NSString *, NSMutableArray *> *_spare;
  NSMutableArray<UIView *> *_leaving;
  BOOL _reloading;
  NSMutableDictionary<NSString *, id> *_classes;
  NSMutableDictionary<NSNumber *, _UICollectionViewOrthogonalScrollView *> *_scrollers;
  NSMutableSet<NSIndexPath *> *_selected;
  NSIndexPath *_pressed, *_making;
  UICollectionViewLayoutAttributes *_makingAs;
  CGSize _placedSize;
  NSIndexPath *_dragFrom, *_dragTo; CGPoint _dragAt; CGFloat _dragLast; BOOL _gapOnly;  // the item being moved
  NSMutableSet<NSIndexPath *> *_ahead; CGPoint _lastAt; BOOL _backward;  // items told to the prefetcher
  NSMutableDictionary<NSNumber *, NSNumber *> *_movesS;
  NSArray<NSNumber *> *_countsBefore; NSArray<UICollectionViewUpdateItem *> *_updates;
  SIMListRow _makingRow;
  SIMSwipeController *_swipe;
  BOOL _placing, _updating;
  int _nesting;
  NSMutableSet<NSIndexPath *> *_del, *_ins, *_reload; NSMutableIndexSet *_delS, *_insS, *_reloadS; NSMutableArray<NSArray<NSIndexPath *> *> *_moves;
}
@dynamic delegate;
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f collectionViewLayout:[UICollectionViewFlowLayout new]]; }
- (instancetype)initWithFrame:(CGRect)f collectionViewLayout:(UICollectionViewLayout *)l {
  if ((self = [super initWithFrame:f])) {
    if (!l) [NSException raise:NSInvalidArgumentException format:@"UICollectionView must be initialized with a non-nil layout parameter"];
    _cells = [NSMutableDictionary new]; _others = [NSMutableDictionary new]; _spare = [NSMutableDictionary new];
    _classes = [NSMutableDictionary new]; _scrollers = [NSMutableDictionary new]; _selected = [NSMutableSet new];
    _allowsSelection = _prefetchingEnabled = YES;
    _selfSizingInvalidation = UICollectionViewSelfSizingInvalidationEnabled;
    [self addGestureRecognizer:_many = [[SIMSelectionPan alloc] initWithList:self]];
    _ahead = [NSMutableSet new]; _lastAt = CGPointMake(-CGFLOAT_MAX, -CGFLOAT_MAX);
    self.backgroundColor = l.simBackground ?: UIColor.systemBackgroundColor;
    _swipe = [[SIMSwipeController alloc] initWithOwner:self];
    _collectionViewLayout = l;
    [l simAttach:self];
    self.alwaysBounceVertical = [l isKindOfClass:[UICollectionViewCompositionalLayout class]];
  }
  return self;
}
- (void)setCollectionViewLayout:(UICollectionViewLayout *)l { [self setCollectionViewLayout:l animated:NO]; }
- (void)setCollectionViewLayout:(UICollectionViewLayout *)l animated:(BOOL)a completion:(void (^)(BOOL))done {
  [self setCollectionViewLayout:l animated:a];
  if (done) [UIView animateWithDuration:a && self.window ? 0.3 : 0 animations:^{} completion:done];
}
- (UICollectionViewTransitionLayout *)startInteractiveTransitionToCollectionViewLayout:(UICollectionViewLayout *)l completion:(UICollectionViewLayoutInteractiveTransitionCompletion)done {
  id<UICollectionViewDelegate> d = self.simAsked;
  UICollectionViewLayout *old = _collectionViewLayout;
  UICollectionViewTransitionLayout *t = [d respondsToSelector:@selector(collectionView:transitionLayoutForOldLayout:newLayout:)] ? [d collectionView:self transitionLayoutForOldLayout:old newLayout:l] : nil;
  if (!t) t = [[UICollectionViewTransitionLayout alloc] initWithCurrentLayout:old nextLayout:l];
  _interactive = [done copy];
  [self setCollectionViewLayout:t animated:NO];
  return t;
}
- (void)simEndInteractive:(BOOL)completed {
  UICollectionViewTransitionLayout *t = (id)_collectionViewLayout;
  if (![t isKindOfClass:[UICollectionViewTransitionLayout class]]) return;
  void (^done)(BOOL, BOOL) = _interactive;
  _interactive = nil;
  [self setCollectionViewLayout:completed ? t.nextLayout : t.currentLayout animated:YES completion:^(BOOL f) { if (done) done(completed, f); }];
}
- (void)finishInteractiveTransition { [self simEndInteractive:YES]; }
- (void)cancelInteractiveTransition { [self simEndInteractive:NO]; }
- (void)setCollectionViewLayout:(UICollectionViewLayout *)l animated:(BOOL)a {
  if (l == _collectionViewLayout) return;
  UICollectionViewLayout *was = _collectionViewLayout;
  NSArray<UICollectionReusableView *> *shown = was ? [(NSArray *)_cells.allValues arrayByAddingObjectsFromArray:_others.allValues] : @[];
  [was prepareForTransitionToLayout:l];
  [was simAttach:nil];
  _collectionViewLayout = l;
  [l simAttach:self];
  if (was) [l prepareForTransitionFromLayout:was];
  for (UICollectionReusableView *v in shown) [v willTransitionFromLayout:was toLayout:l];
  void (^after)(BOOL) = ^(BOOL f) { for (UICollectionReusableView *v in shown) [v didTransitionFromLayout:was toLayout:l]; };
  if (a && self.window) { _updating = YES; [UIView animateWithDuration:0.3 animations:^{ [self simPlace]; [was finalizeLayoutTransition]; [l finalizeLayoutTransition]; } completion:after]; _updating = NO; }
  else if (was) { [was finalizeLayoutTransition]; [l finalizeLayoutTransition]; after(YES); }
  [self setNeedsLayout];
}
- (void)setDataSource:(id<UICollectionViewDataSource>)d { _dataSource = d; [self simReloadData]; }
- (void)setDelegate:(id<UICollectionViewDelegate>)d {
  [super setDelegate:d];
  if (!_held && ([d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemsAtIndexPaths:point:)] || [d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemAtIndexPath:point:)]))
    [self addInteraction:_held = [[UIContextMenuInteraction alloc] initWithDelegate:(id)self]];
  [_collectionViewLayout invalidateLayout];
}
- (UIContextMenuInteraction *)contextMenuInteraction { return _held; }
- (NSIndexPath *)indexPathForSupplementaryView:(UICollectionReusableView *)v { NSArray *k = [_others allKeysForObject:v].firstObject; return k && !_collectionViewLayout.simDecorations[k[0]] ? k[1] : nil; }
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  id<UICollectionViewDelegate> d = self.simAsked;
  _heldItem = [self indexPathForItemAtPoint:p];
  if ([d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemsAtIndexPaths:point:)]) return [d collectionView:self contextMenuConfigurationForItemsAtIndexPaths:_heldItem ? @[ _heldItem ] : @[] point:p];
  return _heldItem && [d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemAtIndexPath:point:)] ? [d collectionView:self contextMenuConfigurationForItemAtIndexPath:_heldItem point:p] : nil;
}
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c highlightPreviewForItemWithIdentifier:(id)n {
  UIView *cell = _heldItem ? [self cellForItemAtIndexPath:_heldItem] : nil;
  id<UICollectionViewDelegate> d = self.simAsked;
  UITargetedPreview *p = _heldItem && [d respondsToSelector:@selector(collectionView:contextMenuConfiguration:highlightPreviewForItemAtIndexPath:)] ? [d collectionView:self contextMenuConfiguration:c highlightPreviewForItemAtIndexPath:_heldItem] : nil;
  return p ?: cell ? [[UITargetedPreview alloc] initWithView:cell] : nil;
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UICollectionViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(collectionView:willDisplayContextMenuWithConfiguration:animator:)]) [d collectionView:self willDisplayContextMenuWithConfiguration:c animator:a];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UICollectionViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(collectionView:willEndContextMenuInteractionWithConfiguration:animator:)]) [d collectionView:self willEndContextMenuInteractionWithConfiguration:c animator:a];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UICollectionViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(collectionView:willPerformPreviewActionForMenuWithConfiguration:animator:)]) [d collectionView:self willPerformPreviewActionForMenuWithConfiguration:c animator:a];
}
- (void)setBackgroundView:(UIView *)v { if (v == _backgroundView) return; [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) { [self insertSubview:v atIndex:0]; v.frame = self.bounds; } [self setNeedsLayout]; }

#pragma mark Reuse
static NSString *Key(NSString *kind, NSString *name) { return kind ? [NSString stringWithFormat:@"%@\n%@", kind, name] : name; }
- (void)registerClass:(Class)c forCellWithReuseIdentifier:(NSString *)i { _classes[i] = c; }
- (void)registerNib:(UINib *)n forCellWithReuseIdentifier:(NSString *)i { _classes[i] = n; }
- (void)registerClass:(Class)c forSupplementaryViewOfKind:(NSString *)k withReuseIdentifier:(NSString *)i { _classes[Key(k, i)] = c; }
- (void)registerNib:(UINib *)n forSupplementaryViewOfKind:(NSString *)k withReuseIdentifier:(NSString *)i { _classes[Key(k, i)] = n; }
- (id)simDequeue:(NSString *)name kind:(NSString *)kind at:(NSIndexPath *)p {
  NSString *key = Key(kind, name);
  UICollectionReusableView *v = _spare[key].lastObject;
  id made = _classes[key];
  if (v) { [_spare[key] removeLastObject]; [v prepareForReuse]; [v setNeedsLayout]; if ([v isKindOfClass:[UICollectionViewCell class]]) [((UICollectionViewCell *)v).contentView setNeedsLayout]; if (_leaving) [self simTakeBack:v]; }
  else if ([made isKindOfClass:[UINib class]]) {
    for (id x in [(UINib *)made instantiateWithOwner:nil options:nil]) if ([x isKindOfClass:[UICollectionReusableView class]]) { v = x; break; }
  } else if (made) {
    UICollectionViewLayoutAttributes *a = kind ? [_collectionViewLayout layoutAttributesForSupplementaryViewOfKind:kind atIndexPath:p] : [_collectionViewLayout layoutAttributesForItemAtIndexPath:p];
    v = [[(Class)made alloc] initWithFrame:a ? (CGRect){CGPointZero, a.size} : CGRectMake(0, 0, 50, 50)];
  }
  if (!v) [NSException raise:NSInternalInconsistencyException format:@"could not dequeue a view of kind: %@ with identifier %@ - must register a nib or a class for the identifier or connect a prototype cell in a storyboard", kind ?: @"UICollectionElementKindCell", name];
  v.simReuse = name; v.simKind = kind; v.simCollection = self;
  if ([p isEqual:_making]) v.simRow = _makingRow;
  // The view gets its place before the app fills it, as apps shape a mask by the sizes of the views inside.
  if ([p isEqual:_makingAs.indexPath] && (kind ? [kind isEqual:_makingAs.representedElementKind] : _makingAs.representedElementCategory == UICollectionElementCategoryCell)) {
    UICollectionViewLayoutAttributes *a = _makingAs;
    v.simTurned = (CATransform3D){0};
    [UIView performWithoutAnimation:^{ [self simApply:a to:v]; }];
  }
  return v;
}
- (UICollectionViewCell *)dequeueReusableCellWithReuseIdentifier:(NSString *)i forIndexPath:(NSIndexPath *)p { return [self simDequeue:i kind:nil at:p]; }
- (UICollectionReusableView *)dequeueReusableSupplementaryViewOfKind:(NSString *)k withReuseIdentifier:(NSString *)i forIndexPath:(NSIndexPath *)p { return [self simDequeue:i kind:k at:p]; }
- (UICollectionViewCell *)dequeueConfiguredReusableCellWithRegistration:(UICollectionViewCellRegistration *)r forIndexPath:(NSIndexPath *)p item:(id)item {
  _classes[r->_name] = r->_class;
  UICollectionViewCell *c = [self simDequeue:r->_name kind:nil at:p];
  r->_handler(c, p, item);
  return c;
}
- (UICollectionReusableView *)dequeueConfiguredReusableSupplementaryViewWithRegistration:(UICollectionViewSupplementaryRegistration *)r forIndexPath:(NSIndexPath *)p {
  _classes[Key(r->_kind, r->_name)] = r->_class;
  UICollectionReusableView *v = [self simDequeue:r->_name kind:r->_kind at:p];
  r->_handler(v, r->_kind, p);
  return v;
}
// As on iOS, what reloadData throws out stays in the view until the next layout, so that code which runs right after it still finds the old
// rows among the subviews (SkeletonView clears its placeholders from them). Cells hear prepareForReuse while they are still there.
// Measured on iOS 18.0 and 27.2.
- (void)simLeave:(UIView *)v { if (_reloading) [_leaving addObject:v]; else [v removeFromSuperview]; }
- (void)simTakeBack:(UIView *)v { [_leaving removeObjectIdenticalTo:v]; [v removeFromSuperview]; }
- (void)simSendAway { for (UIView *v in _leaving) [v removeFromSuperview]; _leaving = nil; }
- (void)simRecycle:(UICollectionReusableView *)v at:(NSIndexPath *)p {
  [self simLeave:v];
  [_swipe forget:v];
  if (v.simReuse) {
    NSString *k = Key(v.simKind, v.simReuse);
    if (!_spare[k]) _spare[k] = [NSMutableArray new];
    [_spare[k] addObject:v];
  }
  if (p && [v isKindOfClass:[UICollectionViewCell class]] && [self.simAsked respondsToSelector:@selector(collectionView:didEndDisplayingCell:forItemAtIndexPath:)])
    [self.simAsked collectionView:self didEndDisplayingCell:(UICollectionViewCell *)v forItemAtIndexPath:p];
}

#pragma mark Data
- (void)simCount {
  if (_counts) return;
  id<UICollectionViewDataSource> d = self.simSource;
  NSInteger n = !d ? 0 : [d respondsToSelector:@selector(numberOfSectionsInCollectionView:)] ? [d numberOfSectionsInCollectionView:self] : 1;
  _counts = [NSMutableArray new];
  for (NSInteger i = 0; i < n; i++) [_counts addObject:@([d collectionView:self numberOfItemsInSection:i])];
}
- (NSInteger)numberOfSections { [self simCount]; return (NSInteger)_counts.count; }
- (NSInteger)numberOfItemsInSection:(NSInteger)s { [self simCount]; return _counts[s].integerValue; }
- (void)simTextSizeChanged { [super simTextSizeChanged]; [self simReloadData]; }
- (void)reloadData { [self simReloadData]; }
// What UIKit calls by itself: subclasses of apps that override reloadData and set a data source there would loop.
- (void)simReloadData {
  _simPlaceholders = nil;
  _reloading = self.window != nil;
  if (!_leaving) _leaving = [NSMutableArray new];
  for (NSIndexPath *p in _cells.allKeys) [self simRecycle:_cells[p] at:p];
  for (NSArray *k in _others) [self simRecycle:_others[k] at:nil];
  _reloading = NO;
  [_cells removeAllObjects]; [_others removeAllObjects]; [_selected removeAllObjects];
  _indexLoaded = NO;
  _pressed = nil; _counts = nil; _dragFrom = _dragTo = nil; [_ahead removeAllObjects];
  [_collectionViewLayout simMoveItems:^NSIndexPath *(NSIndexPath *p) { return nil; } sections:^NSInteger(NSInteger s) { return -1; }];
  [_collectionViewLayout simInvalidateCounts:YES];
  [self setNeedsLayout];
}

#pragma mark Index
- (void)simLoadIndex {
  id<UICollectionViewDataSource> d = self.simSource;
  NSArray *t = [d respondsToSelector:@selector(indexTitlesForCollectionView:)] ? [d indexTitlesForCollectionView:self] : nil;
  _indexLoaded = YES;
  if (!t.count) { [_index removeFromSuperview]; _index = nil; return; }
  if (!_index) {
    _index = [[UITableViewIndex alloc] initWithFrame:CGRectZero];
    _index.layer.zPosition = 1000;
    __weak UICollectionView *me = self;
    _index.picked = ^(NSInteger i) { [me simIndexPicked:i]; };
    [self addSubview:_index];
  }
  _index.titles = t;
}
- (void)simPlaceIndex {
  if (!_indexLoaded && self.simSource) [self simLoadIndex];
  if (!_index) return;
  UIEdgeInsets e = self.adjustedContentInset;
  CGRect v = self.bounds, f = CGRectMake(CGRectGetMaxX(v) - kIndexWidth - self.safeAreaInsets.right, v.origin.y + e.top, kIndexWidth, MAX(0, v.size.height - e.top - e.bottom));
  if (!CGRectEqualToRect(f, _index.frame)) [UIView performWithoutAnimation:^{ self->_index.frame = f; }];
}
- (void)simIndexPicked:(NSInteger)i {
  id<UICollectionViewDataSource> d = self.simSource;
  if (![d respondsToSelector:@selector(collectionView:indexPathForIndexTitle:atIndex:)]) return;
  NSIndexPath *p = [d collectionView:self indexPathForIndexTitle:_index.titles[(NSUInteger)i] atIndex:i];
  if (p && p.section < self.numberOfSections && p.item < [self numberOfItemsInSection:p.section]) [self scrollToItemAtIndexPath:p atScrollPosition:UICollectionViewScrollPositionTop animated:NO];
}

#pragma mark Layout
- (void)layoutSubviews {
  [super layoutSubviews];
  [self simPlaceItems];
  if (!_placing) [self simSendAway];  // a cell that is being made ready can lay out its list again
}
- (void)simPlaceItems {
  if (self.bounds.size.width <= 0) return;
  [self simPlaceIndex];
  CGSize was = _placedSize, now = self.bounds.size;
  BOOL resized = was.width > 0 && !CGSizeEqualToSize(was, now);
  _placedSize = now;
  // A new frame doesn't come through `setBounds:`.
  if (resized && [_collectionViewLayout shouldInvalidateLayoutForBoundsChange:self.bounds]) [_collectionViewLayout invalidateLayoutWithContext:[_collectionViewLayout invalidationContextForBoundsChange:self.bounds]];
  if (resized) [_collectionViewLayout prepareForAnimatedBoundsChange:(CGRect){self.bounds.origin, was}];
  BOOL moves = _updating || SIMAnimationState.current;
  if (moves) [self simPlace]; else [UIView performWithoutAnimation:^{ [self simPlace]; }];
  if (resized) [_collectionViewLayout finalizeAnimatedBoundsChange];
  if (!moves) [self simPrefetch];
}
// Layouts compare the new size with the one the view still has.
- (void)setFrame:(CGRect)f {
  CGRect b = {self.bounds.origin, f.size};
  if (_placedSize.width > 0 && CGAffineTransformIsIdentity(self.transform) && !CGSizeEqualToSize(f.size, self.bounds.size) && [_collectionViewLayout shouldInvalidateLayoutForBoundsChange:b])
    [_collectionViewLayout invalidateLayoutWithContext:[_collectionViewLayout invalidationContextForBoundsChange:b]];
  [super setFrame:f];
}
- (void)setBounds:(CGRect)b {
  // Before the first layout there is nothing to start over. Layouts that look at the sections when asked would fix their number too early.
  UICollectionViewLayout *l = _placedSize.width > 0 && !CGRectEqualToRect(b, self.bounds) ? _collectionViewLayout : nil;
  // The layout compares the old bounds with the new ones first. When it starts over, the view has the new ones:
  // layouts such as ChatLayout work out there how far the content has to move from where it is now.
  UICollectionViewLayoutInvalidationContext *c = [l shouldInvalidateLayoutForBoundsChange:b] ? [l invalidationContextForBoundsChange:b] : nil;
  [super setBounds:b];
  if (c) [l invalidateLayoutWithContext:c];
}
- (void)simPlace {
  if (_placing) return;
  _placing = YES;
  @try { [self simPlaceNow]; } @finally { _placing = NO; }
}
// The app's code for a cell runs outside of any animation, as in a table.
- (UICollectionReusableView *)simMake:(UICollectionViewLayoutAttributes *)a {
  __block UICollectionReusableView *v;
  [UIView performWithoutAnimation:^{ v = [self simPrepare:a]; }];
  return v;
}
- (UICollectionReusableView *)simPrepare:(UICollectionViewLayoutAttributes *)a {
  NSIndexPath *p = a.indexPath;
  _making = p; _makingAs = a; _makingRow = a.simRow;
  UICollectionReusableView *v = nil;
  switch (a.representedElementCategory) {
    case UICollectionElementCategoryCell: {
      UICollectionViewCell *c = [self.simSource collectionView:self cellForItemAtIndexPath:p];
      if (!c) [NSException raise:NSInternalInconsistencyException format:@"the collection view's data source did not return a valid cell from -collectionView:cellForItemAtIndexPath: for index path %@", p];
      c.selected = [_selected containsObject:p];
      v = c;
      break;
    }
    case UICollectionElementCategorySupplementaryView:
      if (![self.simSource respondsToSelector:@selector(collectionView:viewForSupplementaryElementOfKind:atIndexPath:)])
        [NSException raise:NSInternalInconsistencyException format:@"The collection view's data source must provide a view for supplementary elements of kind %@", a.representedElementKind];
      v = [self.simSource collectionView:self viewForSupplementaryElementOfKind:a.representedElementKind atIndexPath:p];
      if (!v) [NSException raise:NSInternalInconsistencyException format:@"the collection view's data source did not return a valid view for supplementary elements of kind %@ at %@", a.representedElementKind, p];
      break;
    case UICollectionElementCategoryDecorationView: {
      id k = _collectionViewLayout.simDecorations[a.representedElementKind];
      if (!k) [NSException raise:NSInternalInconsistencyException format:@"no class or nib registered for decoration views of kind %@", a.representedElementKind];
      if ([k isKindOfClass:[UINib class]]) {
        for (id x in [(UINib *)k instantiateWithOwner:nil options:nil]) if ([x isKindOfClass:[UICollectionReusableView class]]) { v = x; break; }
        if (!v) [NSException raise:NSInternalInconsistencyException format:@"the nib registered for decoration views of kind %@ has no UICollectionReusableView at its top", a.representedElementKind];
      } else v = [[(Class)k alloc] initWithFrame:(CGRect){CGPointZero, a.size}];
      v.simKind = a.representedElementKind;
    }
  }
  _making = nil; _makingAs = nil;
  v.simCollection = self;
  return v;
}
// On iOS 27 a pinned header with the system background lets 7% of the colours behind it through, blurred. Measured on
// test-apps/13-grids-uikit; only that background was captured, so others stay as the app sets them.
void SIMVeil(UICollectionReusableView *v, BOOL pinned) {
  v.simPinned = pinned;
  pinned = pinned && SIMSystemVersion() >= 26 && [v.backgroundColor isEqual:UIColor.systemBackgroundColor];
  NSInteger veil = !pinned ? 0 : v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 2 : 1;
  if (veil == v.simVeil) return;
  v.simVeil = veil;
  SrMaterial m = {0};
  if (veil) {
    m.blur_radius = 45; m.chroma = 0.07;
    for (int i = 0; i < 9; i++) m.curve[i] = (veil == 2 ? 0.117 : 0.93) + 0.07 * i / 8;
  }
  sr_layer_set(v.layer.srLayer, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
  v.simSheer = veil ? 1 : 0;
}
- (void)simApply:(UICollectionViewLayoutAttributes *)a to:(UICollectionReusableView *)v {
  CGPoint c = a.center;
  if (a.simScroller >= 0) { CGPoint o = _scrollers[@(a.simScroller)].simInfo->_frame.origin; c.x -= o.x; c.y -= o.y; }
  CGRect b = v.bounds;
  b.size = a.size;
  // Only when the layout's own changes: an app may turn a cell while it fills it, as JTAppleCalendar does from right to left.
  if (!CATransform3DEqualToTransform(v.simTurned, a.transform3D)) {
    v.simTurned = a.transform3D;
    if (!CATransform3DEqualToTransform(v.transform3D, a.transform3D)) v.transform3D = a.transform3D;
  }
  if (!CGRectEqualToRect(b, v.bounds)) v.bounds = b;
  if (!CGPointEqualToPoint(c, v.center)) v.center = c;
  if (v.alpha != a.alpha) v.alpha = a.alpha;
  if (a.hidden || v.simHiddenByLayout) v.hidden = v.simHiddenByLayout = a.hidden;  // apps hide views themselves too
  v.layer.zPosition = a.zIndex;
  v.simOrder = a.zIndex;
  SIMListRow r = a.simRow;
  if (r.on) { v.simSeparator = a.simSeparator; v.simRow = r; }
  [v applyLayoutAttributes:a];
  if (a.simPinned || v.simPinned) SIMVeil(v, a.simPinned);
}
- (void)simSizeContent {
  UICollectionViewLayout *l = _collectionViewLayout;
  [l simPrepare];
  CGSize z = l.collectionViewContentSize;
  if (!CGSizeEqualToSize(z, self.contentSize)) {
    CGFloat more = z.width - self.contentSize.width;
    self.contentSize = z;
    // Contents that begin on the right grow to the left.
    if (self.simRTL && l.flipsHorizontallyInOppositeLayoutDirection && z.width > self.bounds.size.width && more != 0) {
      CGFloat most = z.width - self.bounds.size.width + self.adjustedContentInset.right, was = self.contentOffset.x + more;
      [self setContentOffset:CGPointMake(more == z.width || was > most ? most : MAX(was, -self.adjustedContentInset.left), self.contentOffset.y)];
    }
    [self simStayInside];
  }
  NSDictionary<NSNumber *, SIMSideways *> *side = l.simSideways;
  for (NSNumber *n in _scrollers.allKeys) if (!side[n]) { [_scrollers[n] removeFromSuperview]; [_scrollers removeObjectForKey:n]; }
  for (NSNumber *n in side) {
    _UICollectionViewOrthogonalScrollView *s = _scrollers[n];
    if (!s) {
      s = _scrollers[n] = [[_UICollectionViewOrthogonalScrollView alloc] initWithFrame:side[n]->_frame];
      s.simCollection = self;
      [self insertSubview:s atIndex:_backgroundView ? 1 : 0];
    }
    s.simInfo = side[n];
    if (!CGRectEqualToRect(s.frame, side[n]->_frame)) s.frame = side[n]->_frame;
    CGSize c = CGSizeMake(side[n]->_width, side[n]->_frame.size.height);
    if (side[n]->_behavior == UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPagingCentered && side[n]->_groups.count) {
      // The first and the last group rest in the middle too. Measured on iOS 18.0.
      CGFloat first = MAX(0, (s.bounds.size.width - side[n]->_groups.firstObject.CGPointValue.y) / 2), last = MAX(0, (s.bounds.size.width - side[n]->_groups.lastObject.CGPointValue.y) / 2);
      s.contentInset = side[n]->_flipped ? UIEdgeInsetsMake(0, last, 0, first) : UIEdgeInsetsMake(0, first, 0, last);
    }
    if (!CGSizeEqualToSize(c, s.contentSize)) {
      CGFloat left = s.contentSize.width > 0 ? s.contentSize.width - s.bounds.size.width - s.contentOffset.x : -s.contentInset.right;  // still to go to the right
      const BOOL fresh = s.contentSize.width <= 0;
      s.contentSize = c;
      if (fresh && !side[n]->_flipped) s.contentOffset = CGPointMake(-s.contentInset.left, 0);
      if (side[n]->_flipped) s.contentOffset = CGPointMake(MAX(-s.contentInset.left, c.width - s.bounds.size.width - left), 0);
    }
    UICollectionLayoutSectionOrthogonalScrollingProperties *own = side[n]->_properties;
    s.decelerationRate = own.decelerationRate > 0 ? own.decelerationRate : side[n]->_behavior == UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous ? UIScrollViewDecelerationRateNormal : UIScrollViewDecelerationRateFast;
    s.bounces = own.bounce != UICollectionLayoutSectionOrthogonalScrollingBounceNever;
    s.alwaysBounceHorizontal = s.bounces;
  }
}
- (CGFloat)simSidewaysOffset:(NSInteger)s { return _scrollers[@(s)].contentOffset.x; }
- (void)simPlaceNow {
  UICollectionViewLayout *l = _collectionViewLayout;
  _backgroundView.frame = self.bounds;
  NSMutableSet *fresh = [NSMutableSet new], *keepCells = nil, *keepOthers = nil;
  SEL sized = @selector(shouldInvalidateLayoutForPreferredLayoutAttributes:withOriginalAttributes:);
  BOOL again = YES, asks = [l methodForSelector:sized] != [UICollectionViewLayout instanceMethodForSelector:sized];
  // A layout of the app's own may have forgotten the sizes when it started over. ChatLayout does.
  NSMutableSet *toAsk = asks && l.simAskAgain && ![l isKindOfClass:[UICollectionViewFlowLayout class]] ? [NSMutableSet setWithArray:_cells.allValues] : nil;
  l.simAskAgain = NO;
  for (int round = 0; again && round < 40; round++) {
    again = NO;
    [self simSizeContent];
    keepCells = [NSMutableSet new]; keepOthers = [NSMutableSet new];
    for (UICollectionViewLayoutAttributes *place in [l layoutAttributesForElementsInRect:self.bounds]) {
      UICollectionViewLayoutAttributes *a = place;
      BOOL cell = a.representedElementCategory == UICollectionElementCategoryCell;
      if (_dragFrom && cell) a = [self simDragged:a];
      id key = cell ? a.indexPath : a.simKey;
      UICollectionReusableView *v = cell ? _cells[key] : _others[key];
      [cell ? keepCells : keepOthers addObject:key];
      BOOL new = !v;
      if (new) {
        v = [self simMake:a];
        if (cell) _cells[key] = (UICollectionViewCell *)v; else _others[key] = v;
        [fresh addObject:v];
        [UIView performWithoutAnimation:^{
          UIView *into = a.simScroller >= 0 ? self->_scrollers[@(a.simScroller)] : self;
          v.alpha = 1;
          [self simApply:a to:v];
          if (cell || a.zIndex < 0) [into insertSubview:v atIndex:into == self && self->_backgroundView ? 1 : 0]; else [into addSubview:v];
          // NSIntegerMax and the number before it are the same to a layer, so the views have to be in order.
          if (a.zIndex >= 1LL << 53)
            for (UICollectionReusableView *o in into.subviews) if (o != v && [o isKindOfClass:[UICollectionReusableView class]] && o.simOrder > a.zIndex) { [into insertSubview:v belowSubview:o]; break; }
        }];
      }
      const BOOL once = [toAsk containsObject:v];
      if (new || once || a.simSelfWidth || a.simSelfHeight) {
        if (new || once || v.simNeedsMeasure) {
          v.simNeedsMeasure = NO;
          [toAsk removeObject:v];
          UICollectionViewLayoutAttributes *ask = [place copy];
          // A layout of the app's own that asks for sizes gets what the cell's constraints need.
          if (asks && !ask.simSelfWidth && !ask.simSelfHeight && [v isKindOfClass:[UICollectionViewCell class]] && ((UICollectionViewCell *)v).contentView.constraints.count) ask.simSelfWidth = ask.simSelfHeight = YES;
          UICollectionViewLayoutAttributes *want = [v preferredLayoutAttributesFittingAttributes:ask];
          if ([l simTake:want for:place]) { again = YES; continue; }
        }
      }
      if (again) continue;  // everything is placed in the round where nothing changes any more
      if ([fresh containsObject:v]) [UIView performWithoutAnimation:^{ [self simApply:a to:v]; [v layoutIfNeeded]; }];
      else [self simApply:a to:v];
      if (new && cell && [self.simAsked respondsToSelector:@selector(collectionView:willDisplayCell:forItemAtIndexPath:)])
        [self.simAsked collectionView:self willDisplayCell:(UICollectionViewCell *)v forItemAtIndexPath:a.indexPath];
      if (new && a.representedElementCategory == UICollectionElementCategorySupplementaryView && [self.simAsked respondsToSelector:@selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:)])
        [self.simAsked collectionView:self willDisplaySupplementaryView:v forElementKind:a.representedElementKind atIndexPath:a.indexPath];
    }
  }
  if (_dragFrom && _cells[_dragFrom] && ![keepCells containsObject:_dragFrom]) {  // its place may be out of sight
    [keepCells addObject:_dragFrom];
    [self simApply:[self simDragged:[l layoutAttributesForItemAtIndexPath:_dragTo]] to:_cells[_dragFrom]];
  }
  if (_updating) for (UICollectionReusableView *v in fresh) {
    NSIndexPath *p = [v isKindOfClass:[UICollectionViewCell class]] ? [self indexPathForCell:(UICollectionViewCell *)v] : nil;
    NSArray *key = p ? nil : [_others allKeysForObject:v].firstObject;
    UICollectionViewLayoutAttributes *from = p ? [l initialLayoutAttributesForAppearingItemAtIndexPath:p] : key && l.simDecorations[key[0]] ? [l initialLayoutAttributesForAppearingDecorationElementOfKind:key[0] atIndexPath:key[1]] : key ? [l initialLayoutAttributesForAppearingSupplementaryElementOfKind:key[0] atIndexPath:key[1]] : nil;
    UICollectionViewLayoutAttributes *to = p ? [l layoutAttributesForItemAtIndexPath:p] : from && l.simDecorations[key[0]] ? [l layoutAttributesForDecorationViewOfKind:key[0] atIndexPath:key[1]] : from ? [l layoutAttributesForSupplementaryViewOfKind:key[0] atIndexPath:key[1]] : nil;
    CGFloat shown = v.alpha;
    [UIView performWithoutAnimation:^{ if (from) [self simApply:from to:v]; v.alpha = from ? from.alpha : 0; }];
    if (from && to) [self simApply:to to:v];
    v.alpha = shown;
  }
  for (NSIndexPath *p in _cells.allKeys) if (![keepCells containsObject:p]) { UICollectionViewCell *c = _cells[p]; [_cells removeObjectForKey:p]; [self simRecycle:c at:p]; }
  for (NSArray *k in _others.allKeys) if (![keepOthers containsObject:k]) { UICollectionReusableView *v = _others[k]; [_others removeObjectForKey:k]; [self simRecycle:v at:nil];
    if ([self.simAsked respondsToSelector:@selector(collectionView:didEndDisplayingSupplementaryView:forElementOfKind:atIndexPath:)]) [self.simAsked collectionView:self didEndDisplayingSupplementaryView:v forElementOfKind:k[0] atIndexPath:k[1]];
  }
}
#pragma mark Prefetching
- (void)setPrefetchDataSource:(id<UICollectionViewDataSourcePrefetching>)p { _prefetchDataSource = p; [_ahead removeAllObjects]; [self setNeedsLayout]; }
// A layout that makes its sections one by one only now says that it is a sidebar.
- (void)simFoundSidebar {
  if ([self.backgroundColor isEqual:UIColor.systemBackgroundColor]) self.backgroundColor = self.collectionViewLayout.simBackground;
  [self simColumnChanged];
}
// In a column over the page a list has no background of its own.
- (void)simColumnChanged {
  UIColor *own = self.collectionViewLayout.simBackground ?: UIColor.systemBackgroundColor;
  if (SIMInFloatingColumn(self)) { if ([self.backgroundColor isEqual:own]) { self.backgroundColor = nil; objc_setAssociatedObject(self, @selector(simColumnChanged), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC); } }
  else if (objc_getAssociatedObject(self, @selector(simColumnChanged))) { objc_setAssociatedObject(self, @selector(simColumnChanged), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (!self.backgroundColor) self.backgroundColor = own; }
}
- (void)didMoveToWindow { [super didMoveToWindow]; [self simColumnChanged]; if (_prefetchDataSource) [self setNeedsLayout]; }
// Tells about the items in the next screenful, on the side the view is moving to.
- (void)simPrefetch {
  id<UICollectionViewDataSourcePrefetching> d = _prefetchDataSource;
  if (!d || !_prefetchingEnabled || !self.window || _dragFrom) return;
  CGRect v = self.bounds;
  BOOL side = self.contentSize.width > v.size.width && self.contentSize.height <= v.size.height;
  CGFloat was = side ? _lastAt.x : _lastAt.y, is = side ? v.origin.x : v.origin.y, page = side ? v.size.width : v.size.height;
  if (is != was) _backward = is < was;
  _lastAt = v.origin;
  if (_backward) page = -page;
  NSMutableArray *fresh = [NSMutableArray new], *gone = [NSMutableArray new];
  NSMutableSet *now = [NSMutableSet new];
  for (UICollectionViewLayoutAttributes *a in [_collectionViewLayout layoutAttributesForElementsInRect:CGRectOffset(v, side ? page : 0, side ? 0 : page)]) {
    NSIndexPath *p = a.indexPath;
    if (a.representedElementCategory != UICollectionElementCategoryCell || _cells[p]) continue;
    [now addObject:p];
    if (![_ahead containsObject:p]) [fresh addObject:p];
  }
  for (NSIndexPath *p in _ahead) if (![now containsObject:p] && !_cells[p]) [gone addObject:p];
  _ahead = now;
  [fresh sortUsingSelector:@selector(compare:)];
  if (_backward) fresh = [[fresh.reverseObjectEnumerator allObjects] mutableCopy];
  if (gone.count && [d respondsToSelector:@selector(collectionView:cancelPrefetchingForItemsAtIndexPaths:)]) [d collectionView:self cancelPrefetchingForItemsAtIndexPaths:[gone sortedArrayUsingSelector:@selector(compare:)]];
  if (fresh.count) [d collectionView:self prefetchItemsAtIndexPaths:fresh];
}

#pragma mark Moving an item
// Cells keep the index path the data source knows them by; only their places change until the end.
- (NSIndexPath *)simItemAt:(NSIndexPath *)place { return _dragFrom ? Shift(place, _dragTo, _dragFrom) : place; }
// Where p ends up when what is at `from` goes to `to`.
static NSIndexPath *Shift(NSIndexPath *p, NSIndexPath *from, NSIndexPath *to) {
  if ([p isEqual:from]) return to;
  NSInteger i = p.item;
  if (p.section == from.section && i > from.item) i--;
  if (p.section == to.section && i >= to.item) i++;
  return i == p.item ? p : IP(i, p.section);
}
- (UICollectionViewLayoutAttributes *)simDragged:(UICollectionViewLayoutAttributes *)a {
  NSIndexPath *item = [self simItemAt:a.indexPath];
  if ([item isEqual:_dragFrom]) {
    a = [[_collectionViewLayout layoutAttributesForInteractivelyMovingItemAtIndexPath:_dragTo withTargetPosition:_dragAt] copy];
    if (a.simScroller >= 0) a.center = CGPointMake(_dragAt.x + [self simSidewaysOffset:a.simScroller], _dragAt.y);
  } else a = [a copy];
  a.indexPath = item;
  if (_gapOnly && [item isEqual:_dragFrom]) a.alpha = 0;
  return a;
}
- (BOOL)beginInteractiveMovementForItemAtIndexPath:(NSIndexPath *)p {
  id<UICollectionViewDataSource> d = self.simSource;
  if (_dragFrom || !_cells[p] || ![d respondsToSelector:@selector(collectionView:moveItemAtIndexPath:toIndexPath:)]) return NO;
  if ([d respondsToSelector:@selector(collectionView:canMoveItemAtIndexPath:)] && ![d collectionView:self canMoveItemAtIndexPath:p]) return NO;
  if (_swipe.open) [_swipe close];
  [self simUnhighlight:_pressed];
  _pressed = nil;
  _dragAt = [self convertPoint:_cells[p].center fromView:_cells[p].superview];
  _dragFrom = _dragTo = p;
  _dragLast = 0;
  SIMAddFrameClient((id)self);
  return YES;
}
- (void)updateInteractiveMovementTargetPosition:(CGPoint)q {
  if (!_dragFrom) return;
  _dragAt = q;
  id<UICollectionViewDelegate> d = self.simAsked;
  UICollectionViewLayout *l = _collectionViewLayout;
  [l simPrepare];
  NSIndexPath *was = _dragTo, *to = [l targetIndexPathForInteractivelyMovingItem:was withPosition:q];
  if (![to isEqual:was]) {
    if ([d respondsToSelector:@selector(collectionView:targetIndexPathForMoveOfItemFromOriginalIndexPath:atCurrentIndexPath:toProposedIndexPath:)]) to = [d collectionView:self targetIndexPathForMoveOfItemFromOriginalIndexPath:_dragFrom atCurrentIndexPath:was toProposedIndexPath:to];
    else if ([d respondsToSelector:@selector(collectionView:targetIndexPathForMoveFromItemAtIndexPath:toProposedIndexPath:)]) to = [d collectionView:self targetIndexPathForMoveFromItemAtIndexPath:_dragFrom toProposedIndexPath:to];
  }
  if (to && ![to isEqual:was]) {
    [self simCount];
    if (to.section != was.section) {
      _counts[was.section] = @(_counts[was.section].integerValue - 1);
      _counts[to.section] = @(_counts[to.section].integerValue + 1);
    }
    [self simShiftSizes:was to:to];
    _dragTo = to;
    UICollectionViewLayoutInvalidationContext *c = [[[l class] invalidationContextClass] new];
    c.simFrom = @[ was ]; c.simTo = @[ to ]; c.simPoint = q; c.simCounts = to.section != was.section;
    [l invalidateLayoutWithContext:c];
    [UIView animateWithDuration:0.25 animations:^{ [self simPlace]; }];
    return;
  }
  [UIView performWithoutAnimation:^{ [self simApply:[self simDragged:[l layoutAttributesForItemAtIndexPath:self->_dragTo]] to:self->_cells[self->_dragFrom]]; }];
}
// Sizes that cells asked for go along with them.
- (void)simShiftSizes:(NSIndexPath *)from to:(NSIndexPath *)to { [_collectionViewLayout simMoveItems:^NSIndexPath *(NSIndexPath *p) { return Shift(p, from, to); } sections:^NSInteger(NSInteger s) { return s; }]; }
- (void)endInteractiveMovement { [self simEndMovement:YES]; }
- (void)cancelInteractiveMovement { [self simEndMovement:NO]; }
- (void)simEndMovement:(BOOL)keep {
  NSIndexPath *from = _dragFrom, *to = _dragTo;
  if (!from) return;
  BOOL moved = keep && ![from isEqual:to];
  if (moved) [self.simSource collectionView:self moveItemAtIndexPath:from toIndexPath:to];
  [self simShiftSizes:to to:from];  // simMove takes them from where they started
  _dragFrom = _dragTo = nil; _gapOnly = NO;
  _counts = nil;
  [self simMove:^NSIndexPath *(NSIndexPath *p) { return moved ? Shift(p, from, to) : p; } sections:^NSInteger(NSInteger s) { return s; } animated:YES completion:nil];
}
// The others make way, while the item itself is carried by a drag.
- (BOOL)simGapFrom:(NSIndexPath *)p {
  if (_dragFrom || !_cells[p]) return NO;
  _dragAt = [self convertPoint:_cells[p].center fromView:_cells[p].superview];
  _dragFrom = _dragTo = p; _gapOnly = YES;
  return YES;
}
- (NSIndexPath *)simGapTo:(CGPoint)q { [self updateInteractiveMovementTargetPosition:q]; return _dragTo; }
- (void)simGapClose { [self simEndMovement:NO]; }
// Held near an edge, the item scrolls the view.
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_dragFrom || _gapOnly) return [super simFrameAtTime:now];
  CGFloat dt = _dragLast > 0 ? MIN(0.05, now - _dragLast) : 0;
  _dragLast = now;
  UIEdgeInsets i = self.adjustedContentInset;
  CGRect b = self.bounds;
  CGPoint o = b.origin, was = o;
#define PUSH(at, size, before, after, content) ({ CGFloat y_ = at - o_, over = MIN(0, y_ - before - 40) + MAX(0, y_ - (size - after - 40)), most = MAX(-before, content + after - size); MAX(-before, MIN(most, o_ + MAX(-40, MIN(40, over)) * 12 * dt)); })
  { CGFloat o_ = o.y; if (self.contentSize.height > b.size.height - i.top - i.bottom) o.y = PUSH(_dragAt.y, b.size.height, i.top, i.bottom, self.contentSize.height); }
  { CGFloat o_ = o.x; if (self.contentSize.width > b.size.width - i.left - i.right) o.x = PUSH(_dragAt.x, b.size.width, i.left, i.right, self.contentSize.width); }
#undef PUSH
  if (CGPointEqualToPoint(o, was)) return YES;
  self.contentOffset = o;
  [self updateInteractiveMovementTargetPosition:CGPointMake(_dragAt.x + o.x - was.x, _dragAt.y + o.y - was.y)];
  return YES;
}

#pragma mark Editing
- (void)setEditing:(BOOL)e {
  if (e == _editing) return;
  if (_swipe.open) [_swipe close];
  for (NSIndexPath *p in [_selected copy]) [self deselectItemAtIndexPath:p animated:NO];
  _editing = e;
  for (UICollectionViewCell *c in _cells.allValues) { [c setNeedsUpdateConfiguration]; if ([c isKindOfClass:[UICollectionViewListCell class]]) [(UICollectionViewListCell *)c simEditingChanged]; }
  [self setNeedsLayout];
}
- (BOOL)simCanSelect { return _editing ? _allowsSelectionDuringEditing || _allowsMultipleSelectionDuringEditing : _allowsSelection; }
- (BOOL)simMulti { return _editing ? _allowsMultipleSelectionDuringEditing : _allowsMultipleSelection; }
- (NSString *)simAccessibilityRole { return @"scrollView"; }

#pragma mark Queries
- (UICollectionViewCell *)cellForItemAtIndexPath:(NSIndexPath *)p { return _cells[p]; }
- (UICollectionReusableView *)supplementaryViewForElementKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return _others[@[ k, p ]]; }
- (NSArray *)indexPathsForVisibleSupplementaryElementsOfKind:(NSString *)k {
  NSMutableArray *a = [NSMutableArray new];
  for (NSArray *x in _others) if ([x[0] isEqual:k]) [a addObject:x[1]];
  return [a sortedArrayUsingSelector:@selector(compare:)];
}
- (NSArray *)visibleSupplementaryViewsOfKind:(NSString *)k { NSMutableArray *a = [NSMutableArray new]; for (NSIndexPath *p in [self indexPathsForVisibleSupplementaryElementsOfKind:k]) [a addObject:_others[@[ k, p ]]]; return a; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { [_collectionViewLayout simPrepare]; return [_collectionViewLayout layoutAttributesForSupplementaryViewOfKind:k atIndexPath:p]; }
- (NSIndexPath *)indexPathForCell:(UICollectionViewCell *)c { return [_cells allKeysForObject:c].firstObject; }
- (NSArray *)indexPathsForVisibleItems { return [_cells.allKeys sortedArrayUsingSelector:@selector(compare:)]; }
- (NSArray *)visibleCells { NSMutableArray *a = [NSMutableArray new]; for (NSIndexPath *p in self.indexPathsForVisibleItems) [a addObject:_cells[p]]; return a; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p { [_collectionViewLayout simPrepare]; return [_collectionViewLayout layoutAttributesForItemAtIndexPath:p]; }
- (NSIndexPath *)indexPathForItemAtPoint:(CGPoint)q {
  [_collectionViewLayout simPrepare];
  UICollectionViewLayoutAttributes *top = nil;  // of cells that overlap, the one in front
  for (UICollectionViewLayoutAttributes *a in [_collectionViewLayout layoutAttributesForElementsInRect:CGRectMake(q.x, q.y, 1, 1)])
    if (a.representedElementCategory == UICollectionElementCategoryCell && (!top || a.zIndex > top.zIndex) && CGRectContainsPoint(a.frame, CGPointMake(q.x + (a.simScroller >= 0 ? [self simSidewaysOffset:a.simScroller] : 0), q.y))) top = a;
  return top.indexPath;
}
// Right after new data came, the end to scroll to is that of the new content.
- (void)scrollRectToVisible:(CGRect)r animated:(BOOL)animated {
  [self layoutIfNeeded];
  [super scrollRectToVisible:r animated:animated];
}
- (void)scrollToItemAtIndexPath:(NSIndexPath *)p atScrollPosition:(UICollectionViewScrollPosition)at animated:(BOOL)animated {
  [self layoutIfNeeded];
  // Cells on the way may still learn their size, which moves the target.
  for (int i = 0; i < (animated ? 1 : 8); i++) {
    UICollectionViewLayoutAttributes *a = [self layoutAttributesForItemAtIndexPath:p];
    if (!a) return;
    CGRect f = a.frame;
    UIScrollView *side = a.simScroller >= 0 ? _scrollers[@(a.simScroller)] : nil;
    CGPoint was = self.contentOffset;
    if (side) {
      CGFloat x = f.origin.x - side.frame.origin.x, page = side.bounds.size.width, to = x;
      if (at & UICollectionViewScrollPositionCenteredHorizontally) to = x - (page - f.size.width) / 2;
      if (at & UICollectionViewScrollPositionRight) to = x - (page - f.size.width);
      if (at & 56) [side setContentOffset:CGPointMake(MAX(0, MIN(to, MAX(0, side.contentSize.width - page))), 0) animated:animated];
      f.origin.x = was.x;
    }
    if (!(at & 63)) { [self scrollRectToVisible:f animated:animated]; }
    else {
      UIEdgeInsets e = self.adjustedContentInset;
      CGSize v = self.bounds.size;
      CGPoint o = was;
      CGFloat h = v.height - e.top - e.bottom, w = v.width - e.left - e.right;
      if (at & UICollectionViewScrollPositionTop) o.y = f.origin.y - e.top;
      if (at & UICollectionViewScrollPositionCenteredVertically) o.y = f.origin.y - e.top - (h - f.size.height) / 2;
      if (at & UICollectionViewScrollPositionBottom) o.y = CGRectGetMaxY(f) - v.height + e.bottom;
      if (!side) {
        if (at & UICollectionViewScrollPositionLeft) o.x = f.origin.x - e.left;
        if (at & UICollectionViewScrollPositionCenteredHorizontally) o.x = f.origin.x - e.left - (w - f.size.width) / 2;
        if (at & UICollectionViewScrollPositionRight) o.x = CGRectGetMaxX(f) - v.width + e.right;
      }
      o.x = MAX(-e.left, MIN(o.x, MAX(-e.left, self.contentSize.width + e.right - v.width)));
      o.y = MAX(-e.top, MIN(o.y, MAX(-e.top, self.contentSize.height + e.bottom - v.height)));
      [self setContentOffset:o animated:animated];
    }
    if (animated) return;
    [self setNeedsLayout];
    [self layoutIfNeeded];
    if (CGRectEqualToRect([self layoutAttributesForItemAtIndexPath:p].frame, a.frame)) return;
  }
}

#pragma mark Selection
- (NSArray *)indexPathsForSelectedItems { return _selected.count ? [_selected.allObjects sortedArrayUsingSelector:@selector(compare:)] : @[]; }
- (void)selectItemAtIndexPath:(NSIndexPath *)p animated:(BOOL)a scrollPosition:(UICollectionViewScrollPosition)at {
  if (!self.simMulti || !p) for (NSIndexPath *o in [_selected copy]) if (![o isEqual:p]) [self deselectItemAtIndexPath:o animated:a];
  if (!p) return;
  [_selected addObject:p];
  _cells[p].selected = YES;
  if (at) [self scrollToItemAtIndexPath:p atScrollPosition:at animated:a];
}
- (void)deselectItemAtIndexPath:(NSIndexPath *)p animated:(BOOL)a { [_selected removeObject:p]; _cells[p].selected = NO; }
- (void)simUnhighlight:(NSIndexPath *)p {
  if (!p) return;
  _cells[p].highlighted = NO;
  if ([self.simAsked respondsToSelector:@selector(collectionView:didUnhighlightItemAtIndexPath:)]) [self.simAsked collectionView:self didUnhighlightItemAtIndexPath:p];
}
- (void)simCell:(UICollectionViewCell *)c touch:(UITouchPhase)phase {
  NSIndexPath *p = [self indexPathForCell:c];
  id<UICollectionViewDelegate> d = self.simAsked;
  if (phase == UITouchPhaseBegan) {
    _pressed = nil;
    if (_swipe.open) { [_swipe close]; return; }
    if (!p || !self.simCanSelect) return;
    if ([d respondsToSelector:@selector(collectionView:shouldHighlightItemAtIndexPath:)] && ![d collectionView:self shouldHighlightItemAtIndexPath:p]) return;
    _pressed = p;
    c.highlighted = YES;
    if ([d respondsToSelector:@selector(collectionView:didHighlightItemAtIndexPath:)]) [d collectionView:self didHighlightItemAtIndexPath:p];
    return;
  }
  NSIndexPath *pressed = _pressed;
  _pressed = nil;
  if (!pressed) return;
  if (phase != UITouchPhaseEnded || ![pressed isEqual:p]) { [self simUnhighlight:pressed]; return; }
  if ([c isKindOfClass:[UICollectionViewListCell class]] && ((UICollectionViewListCell *)c).simTapToggles) { [self simUnhighlight:p]; [(UICollectionViewListCell *)c simToggle]; return; }
  if (self.simMulti && [_selected containsObject:p]) {
    [self simUnhighlight:p];
    if ([d respondsToSelector:@selector(collectionView:shouldDeselectItemAtIndexPath:)] && ![d collectionView:self shouldDeselectItemAtIndexPath:p]) return;
    [self deselectItemAtIndexPath:p animated:NO];
    if ([d respondsToSelector:@selector(collectionView:didDeselectItemAtIndexPath:)]) [d collectionView:self didDeselectItemAtIndexPath:p];
    return;
  }
  if ([d respondsToSelector:@selector(collectionView:shouldSelectItemAtIndexPath:)] && ![d collectionView:self shouldSelectItemAtIndexPath:p]) { [self simUnhighlight:p]; return; }
  NSArray *before = self.simMulti ? nil : self.indexPathsForSelectedItems;
  [self selectItemAtIndexPath:p animated:NO scrollPosition:UICollectionViewScrollPositionNone];
  [self simUnhighlight:p];
  for (NSIndexPath *o in before) if (![o isEqual:p] && [d respondsToSelector:@selector(collectionView:didDeselectItemAtIndexPath:)]) [d collectionView:self didDeselectItemAtIndexPath:o];
  UICollectionViewCell *picked = [self cellForItemAtIndexPath:p];
  [picked.simSelectTrigger performSelector:@selector(fire:) withObject:picked];
  if ([d respondsToSelector:@selector(collectionView:didSelectItemAtIndexPath:)]) [d collectionView:self didSelectItemAtIndexPath:p];
  if (!_editing && [d respondsToSelector:@selector(collectionView:performPrimaryActionForItemAtIndexPath:)] &&
      (![d respondsToSelector:@selector(collectionView:canPerformPrimaryActionForItemAtIndexPath:)] || [d collectionView:self canPerformPrimaryActionForItemAtIndexPath:p])) [d collectionView:self performPrimaryActionForItemAtIndexPath:p];
}

#pragma mark Selecting many
- (BOOL)simPicksMany { return self.simMulti; }
- (BOOL)simOverCircle:(CGPoint)p {
  if (!_editing) return NO;
  UIEdgeInsets room = self.safeAreaInsets;
  BOOL turned = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  return turned ? p.x > CGRectGetMaxX(self.bounds) - room.right - 52 : p.x < CGRectGetMinX(self.bounds) + room.left + 52;
}
- (NSIndexPath *)simPathAt:(CGPoint)p { return [self indexPathForItemAtPoint:p]; }
- (NSInteger)simCountIn:(NSInteger)s { return [self numberOfItemsInSection:s]; }
- (BOOL)simPicked:(NSIndexPath *)p { return [_selected containsObject:p]; }
// As a tap does it, so that the app hears of each one.
- (void)simToggle:(NSIndexPath *)p {
  id c = _cells[p];
  if (!c) return;
  [self simCell:c touch:UITouchPhaseBegan];
  [self simCell:c touch:UITouchPhaseEnded];
}
- (BOOL)simAskBegin:(NSIndexPath *)p { id d = self.simAsked; return [d respondsToSelector:@selector(collectionView:shouldBeginMultipleSelectionInteractionAtIndexPath:)] && [d collectionView:self shouldBeginMultipleSelectionInteractionAtIndexPath:p]; }
- (void)simBegan:(NSIndexPath *)p { id d = self.simAsked; if ([d respondsToSelector:@selector(collectionView:didBeginMultipleSelectionInteractionAtIndexPath:)]) [d collectionView:self didBeginMultipleSelectionInteractionAtIndexPath:p]; }
- (void)simEnded { id d = self.simAsked; if ([d respondsToSelector:@selector(collectionViewDidEndMultipleSelectionInteraction:)]) [d collectionViewDidEndMultipleSelectionInteraction:self]; }

#pragma mark Swipe actions
- (UIView *)simSwipeCellAt:(CGPoint)q { UICollectionViewCell *c = _cells[[self indexPathForItemAtPoint:q] ?: IP(-1, -1)]; return [c isKindOfClass:[UICollectionViewListCell class]] ? c : nil; }
- (UISwipeActionsConfiguration *)simSwipeActionsFor:(UIView *)c leading:(BOOL)leading { return [_collectionViewLayout simSwipeActionsAt:[self indexPathForCell:(UICollectionViewCell *)c] leading:leading]; }
- (BOOL)simShowsCell:(UIView *)c { return [self indexPathForCell:(UICollectionViewCell *)c] != nil; }
- (void)simOpenActionsOf:(UIView *)c { UISwipeActionsConfiguration *k = [self simSwipeActionsFor:c leading:NO]; if (k) [_swipe openCell:(id)c with:k]; }
- (void)simPerform:(UIContextualAction *)a from:(UIView *)v { [_swipe perform:a from:v]; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { if (_index.tracking) return NO; if (g == _many) return [_many decide]; if ((g == self.panGestureRecognizer || g == _swipe.pan) && [_many decide]) return NO; if (_dragFrom && (g == self.panGestureRecognizer || g == _swipe.pan)) return NO; return g == _swipe.pan ? [_swipe shouldBegin] : [super gestureRecognizerShouldBegin:g]; }

#pragma mark Placeholders
- (id<UICollectionViewDataSource>)simSource { id<UICollectionViewDataSource> d = _dataSource; return _simPlaceholders ? [_simPlaceholders sourceFor:d] : d; }
- (id<UICollectionViewDelegate>)simAsked { id<UICollectionViewDelegate> d = self.simDelegate; return _simPlaceholders ? [_simPlaceholders delegateFor:d] : d; }
- (BOOL)hasUncommittedUpdates { return _nesting > 0 || _simPlaceholders; }
- (NSIndexPath *)dataSourceIndexPathForPresentationIndexPath:(NSIndexPath *)p { return p && _simPlaceholders ? [_simPlaceholders told:p] : p; }
- (NSIndexPath *)presentationIndexPathForDataSourceIndexPath:(NSIndexPath *)p { return p && _simPlaceholders ? [_simPlaceholders shown:p] : p; }

#pragma mark Updates
- (void)simBeginUpdates {
  if (_nesting++) return;
  [self simCount];
  _del = [NSMutableSet new]; _ins = [NSMutableSet new]; _reload = [NSMutableSet new]; _moves = [NSMutableArray new];
  _delS = [NSMutableIndexSet new]; _insS = [NSMutableIndexSet new]; _reloadS = [NSMutableIndexSet new]; _movesS = [NSMutableDictionary new];
}
#define UPDATE(...) [self simBeginUpdates]; __VA_ARGS__; [self simEndUpdates:nil]
- (void)insertSections:(NSIndexSet *)s { UPDATE([_insS addIndexes:s]); }
- (void)deleteSections:(NSIndexSet *)s { UPDATE([_delS addIndexes:s]); }
- (void)reloadSections:(NSIndexSet *)s { UPDATE([_reloadS addIndexes:s]); }
- (void)moveSection:(NSInteger)f toSection:(NSInteger)t { UPDATE(_movesS[@(t)] = @(f)); }
- (void)insertItemsAtIndexPaths:(NSArray *)p { UPDATE([_ins addObjectsFromArray:p]); }
- (void)deleteItemsAtIndexPaths:(NSArray *)p { UPDATE([_del addObjectsFromArray:p]); }
- (void)reloadItemsAtIndexPaths:(NSArray *)p { UPDATE([_reload addObjectsFromArray:p]); }
- (void)moveItemAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)t { UPDATE([_moves addObject:@[ f, t ]]); }
- (void)performBatchUpdates:(void (NS_NOESCAPE ^)(void))u completion:(void (^)(BOOL))done {
  // A layout that hears of the changes needs to know what was there before.
  if (!_nesting && _placedSize.width > 0 && [_collectionViewLayout methodForSelector:@selector(prepareForCollectionViewUpdates:)] != [UICollectionViewLayout instanceMethodForSelector:@selector(prepareForCollectionViewUpdates:)]) { [self simCount]; [_collectionViewLayout simPrepare]; }
  [self simBeginUpdates]; if (u) u(); [self simEndUpdates:done]; }
- (void)simEndUpdates:(void (^)(BOOL))done {
  if (--_nesting) return;
  if (_simPlaceholders) {
    [_simPlaceholders deletes:_del inserts:_ins reloads:_reload moves:_moves sections:_delS.count || _insS.count || _reloadS.count || _movesS.count];
    if (!_simPlaceholders.simAny) _simPlaceholders = nil;
  }
  NSArray<NSNumber *> *old = _counts;
  _counts = nil;
  [self simCount];
  NSInteger n = (NSInteger)_counts.count, was = (NSInteger)old.count;
  if (n != was + (NSInteger)_insS.count - (NSInteger)_delS.count)
    [NSException raise:NSInternalInconsistencyException format:@"Invalid update: invalid number of sections. The number of sections contained in the collection view after the update (%d) must be equal to the number of sections contained in the collection view before the update (%d), plus or minus the number of sections inserted or deleted (%d inserted, %d deleted).", (int)n, (int)was, (int)_insS.count, (int)_delS.count];
  NSMutableDictionary<NSIndexPath *, NSIndexPath *> *map = [NSMutableDictionary new], *moved = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSNumber *> *secs = [NSMutableDictionary new];
  NSMutableSet *arrivals = [NSMutableSet new];
  for (NSArray *m in _moves) { moved[m[0]] = m[1]; [arrivals addObject:m[1]]; }
  NSInteger o = 0;
  for (NSInteger i = 0; i < n; i++) {
    if ([_insS containsIndex:i]) continue;
    NSInteger next = o;
    if (_movesS[@(i)]) o = _movesS[@(i)].integerValue;
    else { while ([_delS containsIndex:o] || [_movesS.allValues containsObject:@(o)]) o++; next = o + 1; }
    secs[@(o)] = @(i);
    if (![_reloadS containsIndex:o]) {
      NSInteger now = _counts[i].integerValue, before = old[o].integerValue, to = 0, gone = 0, came = 0;
      for (NSInteger r = 0; r < now; r++) if ([_ins containsObject:IP(r, i)] || [arrivals containsObject:IP(r, i)]) came++;
      for (NSInteger r = 0; r < before; r++) {
        NSIndexPath *p = IP(r, o);
        if ([_del containsObject:p] || moved[p]) { gone++; continue; }
        while (to < now && ([_ins containsObject:IP(to, i)] || [arrivals containsObject:IP(to, i)])) to++;
        if (to < now) { if (![_reload containsObject:p]) map[p] = IP(to, i); to++; }
      }
      if (now != before - gone + came)
        [NSException raise:NSInternalInconsistencyException format:@"Invalid update: invalid number of items in section %d. The number of items contained in an existing section after the update (%d) must be equal to the number of items contained in that section before the update (%d), plus or minus the number of items inserted or deleted from that section (%d inserted, %d deleted) and plus or minus the number of items moved into or out of that section.", (int)i, (int)now, (int)before, (int)came, (int)gone];
    }
    o = next;
  }
  [map addEntriesFromDictionary:moved];
  NSMutableArray *u = [NSMutableArray new];
#define WHOLE(set, action, before, after) [set enumerateIndexesUsingBlock:^(NSUInteger x, BOOL *stop) { NSIndexPath *w = IP(NSNotFound, (NSInteger)x); [u addObject:[UICollectionViewUpdateItem simItem:action from:before to:after]]; }]
  WHOLE(_delS, UICollectionUpdateActionDelete, w, nil); WHOLE(_insS, UICollectionUpdateActionInsert, nil, w); WHOLE(_reloadS, UICollectionUpdateActionReload, w, w);
  for (NSNumber *t in _movesS) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionMove from:IP(NSNotFound, _movesS[t].integerValue) to:IP(NSNotFound, t.integerValue)]];
  for (NSIndexPath *p in [_del.allObjects sortedArrayUsingSelector:@selector(compare:)]) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionDelete from:p to:nil]];
  for (NSIndexPath *p in [_ins.allObjects sortedArrayUsingSelector:@selector(compare:)]) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionInsert from:nil to:p]];
  for (NSIndexPath *p in [_reload.allObjects sortedArrayUsingSelector:@selector(compare:)]) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionReload from:p to:p]];
  for (NSArray *m in _moves) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionMove from:m[0] to:m[1]]];
  _updates = u;
  [self simMove:^(NSIndexPath *p) { return map[p]; } sections:^NSInteger(NSInteger s) { return secs[@(s)] ? secs[@(s)].integerValue : -1; } animated:YES completion:done];
}
- (void)simChangeItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections animated:(BOOL)a completion:(void (^)(BOOL))done {
  NSArray<NSNumber *> *was = _counts;
  _counts = nil;
  if (!_updates && was && [_collectionViewLayout methodForSelector:@selector(prepareForCollectionViewUpdates:)] != [UICollectionViewLayout instanceMethodForSelector:@selector(prepareForCollectionViewUpdates:)]) {
    // Only a layout that asks pays for this list.
    NSMutableArray *u = [NSMutableArray new];
    NSMutableSet *kept = [NSMutableSet new];
    [self simCount];
    for (NSInteger s = 0; s < (NSInteger)was.count; s++) for (NSInteger r = 0; r < was[s].integerValue; r++) {
      NSIndexPath *p = IP(r, s), *q = items(p);
      if (q) [kept addObject:q]; else [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionDelete from:p to:nil]];
    }
    for (NSInteger s = 0; s < (NSInteger)_counts.count; s++) for (NSInteger r = 0; r < _counts[s].integerValue; r++) if (![kept containsObject:IP(r, s)]) [u addObject:[UICollectionViewUpdateItem simItem:UICollectionUpdateActionInsert from:nil to:IP(r, s)]];
    _updates = u;
  }
  [self simMove:items sections:sections animated:a completion:done];
}
- (void)simMove:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections animated:(BOOL)a completion:(void (^)(BOOL))done {
  NSMutableArray<UICollectionReusableView *> *leaving = [NSMutableArray new];
  NSMapTable *places = [NSMapTable strongToStrongObjectsMapTable];  // where those leaving were
  for (NSIndexPath *p in _cells) [places setObject:p forKey:_cells[p]];
  for (NSArray *k in _others) [places setObject:k forKey:_others[k]];
  if (_dragFrom) [self cancelInteractiveMovement];
  [_ahead removeAllObjects];
  NSMutableDictionary *cells = [NSMutableDictionary new], *others = [NSMutableDictionary new], *scrollers = [NSMutableDictionary new];
  NSMutableSet *selected = [NSMutableSet new];
  for (NSIndexPath *p in _cells) { NSIndexPath *q = items(p); if (q) cells[q] = _cells[p]; else [leaving addObject:_cells[p]]; }
  for (NSArray *k in _others) {
    NSIndexPath *p = k[1];
    NSInteger s = sections(p.section);
    if (s >= 0) others[@[ k[0], IP(p.item, s) ]] = _others[k]; else [leaving addObject:_others[k]];
  }
  for (NSNumber *n in _scrollers) { NSInteger s = sections(n.integerValue); if (s >= 0) scrollers[@(s)] = _scrollers[n]; else [_scrollers[n] removeFromSuperview]; }
  for (NSIndexPath *p in _selected) { NSIndexPath *q = items(p); if (q) [selected addObject:q]; }
  _cells = cells; _others = others; _selected = selected; _scrollers = scrollers;
  if (_pressed) _pressed = items(_pressed);
  [_collectionViewLayout simMoveItems:items sections:sections];
  [_collectionViewLayout simInvalidateCounts:NO];
  for (UIView *v in leaving) { [_swipe forget:v]; [v.superview sendSubviewToBack:v]; }
  if (_backgroundView) [self sendSubviewToBack:_backgroundView];
  BOOL animate = a && self.window && UIView.areAnimationsEnabled && self.bounds.size.width > 0;
  UICollectionViewLayout *l = _collectionViewLayout;
  if (_updates) { [l simPrepare]; [l prepareForCollectionViewUpdates:_updates]; }
  BOOL told = _updates != nil;
  _updates = nil;
  void (^change)(void) = ^{
    if (self.bounds.size.width > 0 && self.window) [self simPlace];
    for (UICollectionReusableView *v in leaving) {
      id at = [places objectForKey:v];
      UICollectionViewLayoutAttributes *e = [at isKindOfClass:[NSIndexPath class]] ? [l finalLayoutAttributesForDisappearingItemAtIndexPath:at] : at && l.simDecorations[at[0]] ? [l finalLayoutAttributesForDisappearingDecorationElementOfKind:at[0] atIndexPath:at[1]] : at ? [l finalLayoutAttributesForDisappearingSupplementaryElementOfKind:at[0] atIndexPath:at[1]] : nil;
      if (e) [self simApply:e to:v]; else v.alpha = 0;
    }
    if (told) [l finalizeCollectionViewUpdates];
  };
  void (^after)(BOOL) = ^(BOOL f) {
    for (UICollectionReusableView *v in leaving) { v.alpha = 1; v.transform3D = CATransform3DIdentity; v.simTurned = (CATransform3D){0}; [self simRecycle:v at:nil]; }
    if (done) done(f);
  };
  _updating = animate;
  if (animate) SIMAnimateRows(change, after);
  else [UIView performWithoutAnimation:^{ change(); after(YES); }];
  _updating = NO;
  [self setNeedsLayout];
}
// Fills the cell again in place.
- (void)reconfigureItemsAtIndexPaths:(NSArray<NSIndexPath *> *)paths {
  for (NSIndexPath *p in paths) {
    UICollectionViewCell *c = _cells[p];
    if (!c) continue;
    if (c.simReuse) { if (!_spare[c.simReuse]) _spare[c.simReuse] = [NSMutableArray new]; [_spare[c.simReuse] addObject:c]; }
    UICollectionViewCell *d = [self.simSource collectionView:self cellForItemAtIndexPath:p];
    if (d != c) { _cells[p] = d; [c.superview insertSubview:d aboveSubview:c]; [c removeFromSuperview]; }
    d.selected = [_selected containsObject:p];
    d.simNeedsMeasure = YES;
  }
  [self setNeedsLayout];
}
- (void)dealloc {}  // its own, for apps that swap it
@end

@interface UICollectionViewController () <UIGestureRecognizerDelegate>
@end
@implementation UICollectionViewController { UICollectionViewLayout *_layout; UILongPressGestureRecognizer *_mover; }
@synthesize collectionView = _collectionView;
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { if ((self = [super initWithNibName:n bundle:b])) _clearsSelectionOnViewWillAppear = _installsStandardGestureForInteractiveMovement = YES; return self; }
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)l { if ((self = [super initWithNibName:nil bundle:nil])) { _layout = l; _clearsSelectionOnViewWillAppear = _installsStandardGestureForInteractiveMovement = YES; } return self; }
- (void)loadView {
  if (SIMNibLoadView(self, self.nibName, self.nibBundle)) return;
  self.collectionView = [[UICollectionView alloc] initWithFrame:SIMWindowBounds() collectionViewLayout:_layout ?: [UICollectionViewFlowLayout new]];
}
- (UICollectionViewLayout *)collectionViewLayout { return self.isViewLoaded ? _collectionView.collectionViewLayout : _layout; }
- (UICollectionView *)collectionView { [self loadViewIfNeeded]; return _collectionView; }
// A storyboard can give the collection view itself as the view, without an outlet.
- (void)setView:(UIView *)v {
  if (_collectionView || ![v isKindOfClass:[UICollectionView class]]) { [super setView:v]; return; }
  [super setView:[[UIView alloc] initWithFrame:v.frame]];
  self.collectionView = (UICollectionView *)v;
}
// Its view holds the collection view.
- (void)setCollectionView:(UICollectionView *)c {
  _collectionView = c;
  if (!self.isViewLoaded) self.view = [[UIView alloc] initWithFrame:SIMWindowBounds()];
  UIView *v = self.view;
  c.frame = v.bounds;
  c.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [v insertSubview:c atIndex:0];
  if (!c.dataSource) c.dataSource = self;
  if (!c.delegate) c.delegate = self;
}
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 0; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p { return nil; }
- (void)simMover {
  UICollectionView *c = _collectionView;
  BOOL want = _installsStandardGestureForInteractiveMovement && [c.dataSource respondsToSelector:@selector(collectionView:moveItemAtIndexPath:toIndexPath:)];
  if (_mover.view && (!want || _mover.view != c)) [_mover.view removeGestureRecognizer:_mover];
  if (!want || _mover.view) return;
  if (!_mover) _mover = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simMove:)];
  [c addGestureRecognizer:_mover];
}
- (void)setInstallsStandardGestureForInteractiveMovement:(BOOL)i { _installsStandardGestureForInteractiveMovement = i; [self simMover]; }
- (void)simMove:(UILongPressGestureRecognizer *)g {
  UICollectionView *c = _collectionView;
  CGPoint q = [g locationInView:c];
  switch (g.state) {
    case UIGestureRecognizerStateBegan: { NSIndexPath *p = [c indexPathForItemAtPoint:q]; if (p && [c beginInteractiveMovementForItemAtIndexPath:p]) [UIView animateWithDuration:0.2 animations:^{ [c updateInteractiveMovementTargetPosition:q]; }]; break; }
    case UIGestureRecognizerStateChanged: [c updateInteractiveMovementTargetPosition:q]; break;
    case UIGestureRecognizerStateEnded: [c endInteractiveMovement]; break;
    default: [c cancelInteractiveMovement];
  }
}
- (void)viewWillAppear:(BOOL)a {
  [super viewWillAppear:a];
  [self simMover];
  if (_clearsSelectionOnViewWillAppear) for (NSIndexPath *p in _collectionView.indexPathsForSelectedItems) [_collectionView deselectItemAtIndexPath:p animated:a];
}
@end
