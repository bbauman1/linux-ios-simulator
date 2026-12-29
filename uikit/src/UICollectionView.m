#import "UICollectionViewPrivate.h"
#import "SIMNib.h"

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
  CGFloat page = self.bounds.size.width, most = MAX(0, self.contentSize.width - page), now = self.contentOffset.x;
  NSMutableArray<NSNumber *> *stops = [NSMutableArray new];
  if (b == UICollectionLayoutSectionOrthogonalScrollingBehaviorPaging) for (CGFloat x = 0; x < self.contentSize.width; x += page) [stops addObject:@(MIN(x, most))];
  else for (NSValue *g in _simInfo->_groups) {
    CGPoint p = g.CGPointValue;
    CGFloat x = b == UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPagingCentered ? p.x + p.y / 2 - page / 2 : p.x;
    [stops addObject:@(MAX(0, MIN(x, most)))];
  }
  BOOL paging = b != UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuousGroupLeadingBoundary;
  CGFloat from = paging ? now : t->x, best = stops[0].doubleValue;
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

@interface UICollectionView () <SIMSwipeOwner>
@end
@implementation UICollectionView {
  void (^_interactive)(BOOL, BOOL);
  UIContextMenuInteraction *_held;
  NSIndexPath *_heldItem;
  NSMutableArray<NSNumber *> *_counts;  // nil: not loaded
  NSMutableDictionary<NSIndexPath *, UICollectionViewCell *> *_cells;
  NSMutableDictionary<NSArray *, UICollectionReusableView *> *_others;  // by kind and index path
  NSMutableDictionary<NSString *, NSMutableArray *> *_spare;
  NSMutableDictionary<NSString *, id> *_classes;
  NSMutableDictionary<NSNumber *, _UICollectionViewOrthogonalScrollView *> *_scrollers;
  NSMutableSet<NSIndexPath *> *_selected;
  NSIndexPath *_pressed, *_making;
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
    _allowsSelection = YES;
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
  id<UICollectionViewDelegate> d = self.delegate;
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
  [_collectionViewLayout simAttach:nil];
  _collectionViewLayout = l;
  [l simAttach:self];
  if (a && self.window) { _updating = YES; [UIView animateWithDuration:0.3 animations:^{ [self simPlace]; }]; _updating = NO; }
  [self setNeedsLayout];
}
- (void)setDataSource:(id<UICollectionViewDataSource>)d { _dataSource = d; [self reloadData]; }
- (void)setDelegate:(id<UICollectionViewDelegate>)d {
  [super setDelegate:d];
  if (!_held && ([d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemsAtIndexPaths:point:)] || [d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemAtIndexPath:point:)]))
    [self addInteraction:_held = [[UIContextMenuInteraction alloc] initWithDelegate:(id)self]];
  [_collectionViewLayout invalidateLayout];
}
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  id<UICollectionViewDelegate> d = self.delegate;
  _heldItem = [self indexPathForItemAtPoint:p];
  if ([d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemsAtIndexPaths:point:)]) return [d collectionView:self contextMenuConfigurationForItemsAtIndexPaths:_heldItem ? @[ _heldItem ] : @[] point:p];
  return _heldItem && [d respondsToSelector:@selector(collectionView:contextMenuConfigurationForItemAtIndexPath:point:)] ? [d collectionView:self contextMenuConfigurationForItemAtIndexPath:_heldItem point:p] : nil;
}
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c highlightPreviewForItemWithIdentifier:(id)n {
  UIView *cell = _heldItem ? [self cellForItemAtIndexPath:_heldItem] : nil;
  return cell ? [[UITargetedPreview alloc] initWithView:cell] : nil;
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UICollectionViewDelegate> d = self.delegate;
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
  if (v) { [_spare[key] removeLastObject]; [v prepareForReuse]; }
  else if ([made isKindOfClass:[UINib class]]) {
    for (id x in [(UINib *)made instantiateWithOwner:nil options:nil]) if ([x isKindOfClass:[UICollectionReusableView class]]) { v = x; break; }
  } else if (made) {
    UICollectionViewLayoutAttributes *a = kind ? [_collectionViewLayout layoutAttributesForSupplementaryViewOfKind:kind atIndexPath:p] : [_collectionViewLayout layoutAttributesForItemAtIndexPath:p];
    v = [[(Class)made alloc] initWithFrame:a ? (CGRect){CGPointZero, a.size} : CGRectMake(0, 0, 50, 50)];
  }
  if (!v) [NSException raise:NSInternalInconsistencyException format:@"could not dequeue a view of kind: %@ with identifier %@ - must register a nib or a class for the identifier or connect a prototype cell in a storyboard", kind ?: @"UICollectionElementKindCell", name];
  v.simReuse = name; v.simKind = kind; v.simCollection = self;
  if ([p isEqual:_making]) v.simRow = _makingRow;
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
- (void)simRecycle:(UICollectionReusableView *)v at:(NSIndexPath *)p {
  [v removeFromSuperview];
  [_swipe forget:v];
  if (v.simReuse) {
    NSString *k = Key(v.simKind, v.simReuse);
    if (!_spare[k]) _spare[k] = [NSMutableArray new];
    [_spare[k] addObject:v];
  }
  if (p && [v isKindOfClass:[UICollectionViewCell class]] && [self.delegate respondsToSelector:@selector(collectionView:didEndDisplayingCell:forItemAtIndexPath:)])
    [self.delegate collectionView:self didEndDisplayingCell:(UICollectionViewCell *)v forItemAtIndexPath:p];
}

#pragma mark Data
- (void)simCount {
  if (_counts) return;
  id<UICollectionViewDataSource> d = _dataSource;
  NSInteger n = !d ? 0 : [d respondsToSelector:@selector(numberOfSectionsInCollectionView:)] ? [d numberOfSectionsInCollectionView:self] : 1;
  _counts = [NSMutableArray new];
  for (NSInteger i = 0; i < n; i++) [_counts addObject:@([d collectionView:self numberOfItemsInSection:i])];
}
- (NSInteger)numberOfSections { [self simCount]; return (NSInteger)_counts.count; }
- (NSInteger)numberOfItemsInSection:(NSInteger)s { [self simCount]; return _counts[s].integerValue; }
- (void)simTextSizeChanged { [super simTextSizeChanged]; [self reloadData]; }
- (void)reloadData {
  for (NSIndexPath *p in _cells.allKeys) [self simRecycle:_cells[p] at:p];
  for (NSArray *k in _others) [self simRecycle:_others[k] at:nil];
  [_cells removeAllObjects]; [_others removeAllObjects]; [_selected removeAllObjects];
  _pressed = nil; _counts = nil;
  [_collectionViewLayout simMoveItems:^NSIndexPath *(NSIndexPath *p) { return nil; } sections:^NSInteger(NSInteger s) { return -1; }];
  [_collectionViewLayout invalidateLayout];
  [self setNeedsLayout];
}

#pragma mark Layout
- (void)layoutSubviews {
  [super layoutSubviews];
  if (self.bounds.size.width <= 0) return;
  if (_updating || SIMAnimationState.current) { [self simPlace]; return; }
  [UIView performWithoutAnimation:^{ [self simPlace]; }];
}
- (void)setBounds:(CGRect)b {
  if (_collectionViewLayout && !CGRectEqualToRect(b, self.bounds) && [_collectionViewLayout shouldInvalidateLayoutForBoundsChange:b]) [_collectionViewLayout invalidateLayout];
  [super setBounds:b];
}
- (void)simPlace {
  if (_placing) return;
  _placing = YES;
  @try { [self simPlaceNow]; } @finally { _placing = NO; }
}
- (UICollectionReusableView *)simMake:(UICollectionViewLayoutAttributes *)a {
  NSIndexPath *p = a.indexPath;
  _making = p; _makingRow = a.simRow;
  UICollectionReusableView *v = nil;
  switch (a.representedElementCategory) {
    case UICollectionElementCategoryCell: {
      UICollectionViewCell *c = [_dataSource collectionView:self cellForItemAtIndexPath:p];
      if (!c) [NSException raise:NSInternalInconsistencyException format:@"the collection view's data source did not return a valid cell from -collectionView:cellForItemAtIndexPath: for index path %@", p];
      c.selected = [_selected containsObject:p];
      v = c;
      break;
    }
    case UICollectionElementCategorySupplementaryView:
      if (![_dataSource respondsToSelector:@selector(collectionView:viewForSupplementaryElementOfKind:atIndexPath:)])
        [NSException raise:NSInternalInconsistencyException format:@"The collection view's data source must provide a view for supplementary elements of kind %@", a.representedElementKind];
      v = [_dataSource collectionView:self viewForSupplementaryElementOfKind:a.representedElementKind atIndexPath:p];
      if (!v) [NSException raise:NSInternalInconsistencyException format:@"the collection view's data source did not return a valid view for supplementary elements of kind %@ at %@", a.representedElementKind, p];
      break;
    case UICollectionElementCategoryDecorationView: {
      Class k = _collectionViewLayout.simDecorations[a.representedElementKind];
      if (!k) [NSException raise:NSInternalInconsistencyException format:@"no class registered for decoration views of kind %@", a.representedElementKind];
      v = [[k alloc] initWithFrame:(CGRect){CGPointZero, a.size}];
      v.simKind = a.representedElementKind;
    }
  }
  _making = nil;
  v.simCollection = self;
  return v;
}
- (void)simApply:(UICollectionViewLayoutAttributes *)a to:(UICollectionReusableView *)v {
  CGPoint c = a.center;
  if (a.simScroller >= 0) { CGPoint o = _scrollers[@(a.simScroller)].simInfo->_frame.origin; c.x -= o.x; c.y -= o.y; }
  CGRect b = v.bounds;
  b.size = a.size;
  if (!CATransform3DEqualToTransform(v.transform3D, a.transform3D)) v.transform3D = a.transform3D;
  if (!CGRectEqualToRect(b, v.bounds)) v.bounds = b;
  if (!CGPointEqualToPoint(c, v.center)) v.center = c;
  if (v.alpha != a.alpha) v.alpha = a.alpha;
  if (a.hidden || v.simHiddenByLayout) v.hidden = v.simHiddenByLayout = a.hidden;  // apps hide views themselves too
  v.layer.zPosition = a.zIndex;
  SIMListRow r = a.simRow;
  if (r.on) v.simRow = r;
  [v applyLayoutAttributes:a];
}
- (void)simSizeContent {
  UICollectionViewLayout *l = _collectionViewLayout;
  [l simPrepare];
  CGSize z = l.collectionViewContentSize;
  if (!CGSizeEqualToSize(z, self.contentSize)) { self.contentSize = z; [self simStayInside]; }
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
    if (!CGSizeEqualToSize(c, s.contentSize)) s.contentSize = c;
    s.decelerationRate = side[n]->_behavior == UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous ? UIScrollViewDecelerationRateNormal : UIScrollViewDecelerationRateFast;
  }
}
- (CGFloat)simSidewaysOffset:(NSInteger)s { return _scrollers[@(s)].contentOffset.x; }
- (void)simPlaceNow {
  UICollectionViewLayout *l = _collectionViewLayout;
  _backgroundView.frame = self.bounds;
  NSMutableSet *fresh = [NSMutableSet new], *keepCells = nil, *keepOthers = nil;
  BOOL again = YES;
  for (int round = 0; again && round < 40; round++) {
    again = NO;
    [self simSizeContent];
    keepCells = [NSMutableSet new]; keepOthers = [NSMutableSet new];
    for (UICollectionViewLayoutAttributes *a in [l layoutAttributesForElementsInRect:self.bounds]) {
      BOOL cell = a.representedElementCategory == UICollectionElementCategoryCell;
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
        }];
      }
      if (new || a.simSelfWidth || a.simSelfHeight) {
        if (new || v.simNeedsMeasure) {
          v.simNeedsMeasure = NO;
          UICollectionViewLayoutAttributes *want = [v preferredLayoutAttributesFittingAttributes:[a copy]];
          if ([l simTake:want for:a]) { again = YES; continue; }
        }
      }
      if (again) continue;  // everything is placed in the round where nothing changes any more
      if ([fresh containsObject:v]) [UIView performWithoutAnimation:^{ [self simApply:a to:v]; [v layoutIfNeeded]; }];
      else [self simApply:a to:v];
      if (new && cell && [self.delegate respondsToSelector:@selector(collectionView:willDisplayCell:forItemAtIndexPath:)])
        [self.delegate collectionView:self willDisplayCell:(UICollectionViewCell *)v forItemAtIndexPath:a.indexPath];
    }
  }
  if (_updating) for (UICollectionReusableView *v in fresh) {
    NSIndexPath *p = [v isKindOfClass:[UICollectionViewCell class]] ? [self indexPathForCell:(UICollectionViewCell *)v] : nil;
    UICollectionViewLayoutAttributes *from = p ? [l initialLayoutAttributesForAppearingItemAtIndexPath:p] : nil, *to = p ? [l layoutAttributesForItemAtIndexPath:p] : nil;
    CGFloat shown = v.alpha;
    [UIView performWithoutAnimation:^{ if (from) [self simApply:from to:v]; v.alpha = from ? from.alpha : 0; }];
    if (from && to) [self simApply:to to:v];
    v.alpha = shown;
  }
  for (NSIndexPath *p in _cells.allKeys) if (![keepCells containsObject:p]) { UICollectionViewCell *c = _cells[p]; [_cells removeObjectForKey:p]; [self simRecycle:c at:p]; }
  for (NSArray *k in _others.allKeys) if (![keepOthers containsObject:k]) { UICollectionReusableView *v = _others[k]; [_others removeObjectForKey:k]; [self simRecycle:v at:nil]; }
}
- (NSString *)simAccessibilityRole { return @"scrollView"; }

#pragma mark Queries
- (UICollectionViewCell *)cellForItemAtIndexPath:(NSIndexPath *)p { return _cells[p]; }
- (UICollectionReusableView *)supplementaryViewForElementKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return _others[@[ k, p ]]; }
- (NSIndexPath *)indexPathForCell:(UICollectionViewCell *)c { return [_cells allKeysForObject:c].firstObject; }
- (NSArray *)indexPathsForVisibleItems { return [_cells.allKeys sortedArrayUsingSelector:@selector(compare:)]; }
- (NSArray *)visibleCells { NSMutableArray *a = [NSMutableArray new]; for (NSIndexPath *p in self.indexPathsForVisibleItems) [a addObject:_cells[p]]; return a; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p { [_collectionViewLayout simPrepare]; return [_collectionViewLayout layoutAttributesForItemAtIndexPath:p]; }
- (NSIndexPath *)indexPathForItemAtPoint:(CGPoint)q {
  [_collectionViewLayout simPrepare];
  for (UICollectionViewLayoutAttributes *a in [_collectionViewLayout layoutAttributesForElementsInRect:CGRectMake(q.x, q.y, 1, 1)])
    if (a.representedElementCategory == UICollectionElementCategoryCell && CGRectContainsPoint(a.frame, CGPointMake(q.x + (a.simScroller >= 0 ? [self simSidewaysOffset:a.simScroller] : 0), q.y))) return a.indexPath;
  return nil;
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
  if (!_allowsMultipleSelection || !p) for (NSIndexPath *o in [_selected copy]) if (![o isEqual:p]) [self deselectItemAtIndexPath:o animated:a];
  if (!p) return;
  [_selected addObject:p];
  _cells[p].selected = YES;
  if (at) [self scrollToItemAtIndexPath:p atScrollPosition:at animated:a];
}
- (void)deselectItemAtIndexPath:(NSIndexPath *)p animated:(BOOL)a { [_selected removeObject:p]; _cells[p].selected = NO; }
- (void)simUnhighlight:(NSIndexPath *)p {
  if (!p) return;
  _cells[p].highlighted = NO;
  if ([self.delegate respondsToSelector:@selector(collectionView:didUnhighlightItemAtIndexPath:)]) [self.delegate collectionView:self didUnhighlightItemAtIndexPath:p];
}
- (void)simCell:(UICollectionViewCell *)c touch:(UITouchPhase)phase {
  NSIndexPath *p = [self indexPathForCell:c];
  id<UICollectionViewDelegate> d = self.delegate;
  if (phase == UITouchPhaseBegan) {
    _pressed = nil;
    if (_swipe.open) { [_swipe close]; return; }
    if (!p || !_allowsSelection) return;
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
  if (_allowsMultipleSelection && [_selected containsObject:p]) {
    [self simUnhighlight:p];
    if ([d respondsToSelector:@selector(collectionView:shouldDeselectItemAtIndexPath:)] && ![d collectionView:self shouldDeselectItemAtIndexPath:p]) return;
    [self deselectItemAtIndexPath:p animated:NO];
    if ([d respondsToSelector:@selector(collectionView:didDeselectItemAtIndexPath:)]) [d collectionView:self didDeselectItemAtIndexPath:p];
    return;
  }
  if ([d respondsToSelector:@selector(collectionView:shouldSelectItemAtIndexPath:)] && ![d collectionView:self shouldSelectItemAtIndexPath:p]) { [self simUnhighlight:p]; return; }
  NSArray *before = _allowsMultipleSelection ? nil : self.indexPathsForSelectedItems;
  [self selectItemAtIndexPath:p animated:NO scrollPosition:UICollectionViewScrollPositionNone];
  [self simUnhighlight:p];
  for (NSIndexPath *o in before) if (![o isEqual:p] && [d respondsToSelector:@selector(collectionView:didDeselectItemAtIndexPath:)]) [d collectionView:self didDeselectItemAtIndexPath:o];
  if ([d respondsToSelector:@selector(collectionView:didSelectItemAtIndexPath:)]) [d collectionView:self didSelectItemAtIndexPath:p];
}

#pragma mark Swipe actions
- (UIView *)simSwipeCellAt:(CGPoint)q { UICollectionViewCell *c = _cells[[self indexPathForItemAtPoint:q] ?: IP(-1, -1)]; return [c isKindOfClass:[UICollectionViewListCell class]] ? c : nil; }
- (UISwipeActionsConfiguration *)simSwipeActionsFor:(UIView *)c leading:(BOOL)leading { return [_collectionViewLayout simSwipeActionsAt:[self indexPathForCell:(UICollectionViewCell *)c] leading:leading]; }
- (BOOL)simShowsCell:(UIView *)c { return [self indexPathForCell:(UICollectionViewCell *)c] != nil; }
- (void)simPerform:(UIContextualAction *)a from:(UIView *)v { [_swipe perform:a from:v]; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { return g == _swipe.pan ? [_swipe shouldBegin] : [super gestureRecognizerShouldBegin:g]; }

#pragma mark Updates
- (void)simBeginUpdates {
  if (_nesting++) return;
  [self simCount];
  _del = [NSMutableSet new]; _ins = [NSMutableSet new]; _reload = [NSMutableSet new]; _moves = [NSMutableArray new];
  _delS = [NSMutableIndexSet new]; _insS = [NSMutableIndexSet new]; _reloadS = [NSMutableIndexSet new];
}
#define UPDATE(...) [self simBeginUpdates]; __VA_ARGS__; [self simEndUpdates:nil]
- (void)insertSections:(NSIndexSet *)s { UPDATE([_insS addIndexes:s]); }
- (void)deleteSections:(NSIndexSet *)s { UPDATE([_delS addIndexes:s]); }
- (void)reloadSections:(NSIndexSet *)s { UPDATE([_reloadS addIndexes:s]); }
- (void)insertItemsAtIndexPaths:(NSArray *)p { UPDATE([_ins addObjectsFromArray:p]); }
- (void)deleteItemsAtIndexPaths:(NSArray *)p { UPDATE([_del addObjectsFromArray:p]); }
- (void)reloadItemsAtIndexPaths:(NSArray *)p { UPDATE([_reload addObjectsFromArray:p]); }
- (void)moveItemAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)t { UPDATE([_moves addObject:@[ f, t ]]); }
- (void)performBatchUpdates:(void (NS_NOESCAPE ^)(void))u completion:(void (^)(BOOL))done { [self simBeginUpdates]; if (u) u(); [self simEndUpdates:done]; }
- (void)simEndUpdates:(void (^)(BOOL))done {
  if (--_nesting) return;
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
    while ([_delS containsIndex:o]) o++;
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
    o++;
  }
  [map addEntriesFromDictionary:moved];
  [self simMove:^(NSIndexPath *p) { return map[p]; } sections:^NSInteger(NSInteger s) { return secs[@(s)] ? secs[@(s)].integerValue : -1; } animated:YES completion:done];
}
- (void)simChangeItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections animated:(BOOL)a completion:(void (^)(BOOL))done {
  _counts = nil;
  [self simMove:items sections:sections animated:a completion:done];
}
- (void)simMove:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections animated:(BOOL)a completion:(void (^)(BOOL))done {
  NSMutableArray<UICollectionReusableView *> *leaving = [NSMutableArray new];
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
  [_collectionViewLayout invalidateLayout];
  for (UIView *v in leaving) { [_swipe forget:v]; [v.superview sendSubviewToBack:v]; }
  if (_backgroundView) [self sendSubviewToBack:_backgroundView];
  BOOL animate = a && self.window && UIView.areAnimationsEnabled && self.bounds.size.width > 0;
  void (^change)(void) = ^{ if (self.bounds.size.width > 0 && self.window) [self simPlace]; for (UIView *v in leaving) v.alpha = 0; };
  void (^after)(BOOL) = ^(BOOL f) {
    for (UICollectionReusableView *v in leaving) { v.alpha = 1; [self simRecycle:v at:nil]; }
    if (done) done(f);
  };
  _updating = animate;
  if (animate) [UIView animateWithDuration:0.3 animations:change completion:after];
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
    UICollectionViewCell *d = [_dataSource collectionView:self cellForItemAtIndexPath:p];
    if (d != c) { _cells[p] = d; [c.superview insertSubview:d aboveSubview:c]; [c removeFromSuperview]; }
    d.selected = [_selected containsObject:p];
    d.simNeedsMeasure = YES;
  }
  [self setNeedsLayout];
}
@end

@implementation UICollectionViewController { UICollectionViewLayout *_layout; }
@synthesize collectionView = _collectionView;
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { if ((self = [super initWithNibName:n bundle:b])) _clearsSelectionOnViewWillAppear = YES; return self; }
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)l { if ((self = [super initWithNibName:nil bundle:nil])) { _layout = l; _clearsSelectionOnViewWillAppear = YES; } return self; }
- (void)loadView {
  if (SIMNibLoadView(self, self.nibName, self.nibBundle)) return;
  self.collectionView = [[UICollectionView alloc] initWithFrame:UIScreen.mainScreen.bounds collectionViewLayout:_layout ?: [UICollectionViewFlowLayout new]];
}
- (UICollectionViewLayout *)collectionViewLayout { return self.isViewLoaded ? _collectionView.collectionViewLayout : _layout; }
- (UICollectionView *)collectionView { [self loadViewIfNeeded]; return _collectionView; }
// Its view holds the collection view.
- (void)setCollectionView:(UICollectionView *)c {
  _collectionView = c;
  if (!self.isViewLoaded) self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
  UIView *v = self.view;
  c.frame = v.bounds;
  c.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [v insertSubview:c atIndex:0];
  if (!c.dataSource) c.dataSource = self;
  if (!c.delegate) c.delegate = self;
}
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return 0; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p { return nil; }
- (void)viewWillAppear:(BOOL)a {
  [super viewWillAppear:a];
  if (_clearsSelectionOnViewWillAppear) for (NSIndexPath *p in _collectionView.indexPathsForSelectedItems) [_collectionView deselectItemAtIndexPath:p animated:a];
}
@end
