#import "UICollectionViewPrivate.h"

#define IP(i, s) [NSIndexPath indexPathForItem:i inSection:s]

@implementation NSDiffableDataSourceSnapshot {
  NSMutableArray *_sections;
  NSMutableArray<NSMutableArray *> *_items;
  NSMapTable *_where;  // the section of each item; keys are not copied, as identifiers need not support it
  NSMutableArray *_reloaded, *_reconfigured, *_reloadedSections;
}
- (instancetype)init {
  if ((self = [super init])) {
    _sections = [NSMutableArray new]; _items = [NSMutableArray new]; _where = [NSMapTable strongToStrongObjectsMapTable];
    _reloaded = [NSMutableArray new]; _reconfigured = [NSMutableArray new]; _reloadedSections = [NSMutableArray new];
  }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  NSDiffableDataSourceSnapshot *s = [[self class] new];
  [s->_sections addObjectsFromArray:_sections];
  for (NSArray *a in _items) [s->_items addObject:[a mutableCopy]];
  for (id k in _where) [s->_where setObject:[_where objectForKey:k] forKey:k];
  [s->_reloaded addObjectsFromArray:_reloaded]; [s->_reconfigured addObjectsFromArray:_reconfigured]; [s->_reloadedSections addObjectsFromArray:_reloadedSections];
  return s;
}
- (NSInteger)numberOfItems { return (NSInteger)_where.count; }
- (NSInteger)numberOfSections { return (NSInteger)_sections.count; }
- (NSArray *)sectionIdentifiers { return [_sections copy]; }
- (NSArray *)itemIdentifiers { NSMutableArray *a = [NSMutableArray new]; for (NSArray *s in _items) [a addObjectsFromArray:s]; return a; }
- (NSArray *)reloadedItemIdentifiers { return [_reloaded copy]; }
- (NSArray *)reconfiguredItemIdentifiers { return [_reconfigured copy]; }
- (NSArray *)reloadedSectionIdentifiers { return [_reloadedSections copy]; }
- (NSUInteger)need:(id)s {
  NSUInteger i = [_sections indexOfObject:s];
  if (i == NSNotFound) [NSException raise:NSInternalInconsistencyException format:@"Invalid parameter not satisfying: section %@ is not in the snapshot", s];
  return i;
}
- (NSUInteger)home:(id)item {
  id s = [_where objectForKey:item];
  if (!s) [NSException raise:NSInternalInconsistencyException format:@"Invalid parameter not satisfying: item %@ is not in the snapshot", item];
  return [_sections indexOfObject:s];
}
- (NSInteger)numberOfItemsInSection:(id)s { return (NSInteger)_items[[self need:s]].count; }
- (NSArray *)itemIdentifiersInSectionWithIdentifier:(id)s { return [_items[[self need:s]] copy]; }
- (id)sectionIdentifierForSectionContainingItemIdentifier:(id)i { return [_where objectForKey:i]; }
- (NSInteger)indexOfItemIdentifier:(id)i {
  if (![_where objectForKey:i]) return NSNotFound;
  NSUInteger s = [self home:i], n = 0;
  for (NSUInteger k = 0; k < s; k++) n += _items[k].count;
  return (NSInteger)(n + [_items[s] indexOfObject:i]);
}
- (NSInteger)indexOfSectionIdentifier:(id)s { return (NSInteger)[_sections indexOfObject:s]; }
- (void)put:(NSArray *)sections at:(NSUInteger)i {
  for (id s in sections) {
    if ([_sections containsObject:s]) [NSException raise:NSInternalInconsistencyException format:@"Section identifiers must be unique: %@ is already in the snapshot", s];
    [_sections insertObject:s atIndex:i]; [_items insertObject:[NSMutableArray new] atIndex:i++];
  }
}
- (void)appendSectionsWithIdentifiers:(NSArray *)s { [self put:s at:_sections.count]; }
- (void)insertSectionsWithIdentifiers:(NSArray *)s beforeSectionWithIdentifier:(id)o { [self put:s at:[self need:o]]; }
- (void)insertSectionsWithIdentifiers:(NSArray *)s afterSectionWithIdentifier:(id)o { [self put:s at:[self need:o] + 1]; }
- (void)deleteSectionsWithIdentifiers:(NSArray *)gone {
  for (id s in gone) {
    NSUInteger i = [_sections indexOfObject:s];
    if (i == NSNotFound) continue;
    for (id x in _items[i]) [_where removeObjectForKey:x];
    [_sections removeObjectAtIndex:i]; [_items removeObjectAtIndex:i];
  }
}
- (void)move:(id)s to:(id)o after:(NSUInteger)d {
  NSUInteger i = [self need:s];
  NSMutableArray *x = _items[i];
  [_sections removeObjectAtIndex:i]; [_items removeObjectAtIndex:i];
  NSUInteger j = [self need:o] + d;
  [_sections insertObject:s atIndex:j]; [_items insertObject:x atIndex:j];
}
- (void)moveSectionWithIdentifier:(id)s beforeSectionWithIdentifier:(id)o { [self move:s to:o after:0]; }
- (void)moveSectionWithIdentifier:(id)s afterSectionWithIdentifier:(id)o { [self move:s to:o after:1]; }
- (void)reloadSectionsWithIdentifiers:(NSArray *)s { [_reloadedSections addObjectsFromArray:s]; }
- (void)putItems:(NSArray *)items in:(NSUInteger)s at:(NSUInteger)i {
  for (id x in items) {
    if ([_where objectForKey:x]) [NSException raise:NSInternalInconsistencyException format:@"Item identifiers must be unique: %@ is already in the snapshot", x];
    [_items[s] insertObject:x atIndex:i++];
    [_where setObject:_sections[s] forKey:x];
  }
}
- (void)appendItemsWithIdentifiers:(NSArray *)i {
  if (!_sections.count) [NSException raise:NSInternalInconsistencyException format:@"There are currently no sections in the data source. Please add a section first."];
  [self putItems:i in:_sections.count - 1 at:_items.lastObject.count];
}
- (void)appendItemsWithIdentifiers:(NSArray *)i intoSectionWithIdentifier:(id)s { NSUInteger k = [self need:s]; [self putItems:i in:k at:_items[k].count]; }
- (void)insertItemsWithIdentifiers:(NSArray *)i beforeItemWithIdentifier:(id)o { NSUInteger k = [self home:o]; [self putItems:i in:k at:[_items[k] indexOfObject:o]]; }
- (void)insertItemsWithIdentifiers:(NSArray *)i afterItemWithIdentifier:(id)o { NSUInteger k = [self home:o]; [self putItems:i in:k at:[_items[k] indexOfObject:o] + 1]; }
- (void)deleteItemsWithIdentifiers:(NSArray *)gone {
  NSHashTable *set = [NSHashTable hashTableWithOptions:NSPointerFunctionsStrongMemory];
  for (id x in gone) [set addObject:x];
  for (NSMutableArray *a in _items) {
    NSMutableIndexSet *at = [NSMutableIndexSet new];
    [a enumerateObjectsUsingBlock:^(id x, NSUInteger i, BOOL *stop) { if ([set containsObject:x]) [at addIndex:i]; }];
    [a removeObjectsAtIndexes:at];
  }
  for (id x in gone) [_where removeObjectForKey:x];
}
- (void)deleteAllItems { [_sections removeAllObjects]; [_items removeAllObjects]; [_where removeAllObjects]; }
- (void)moveItemWithIdentifier:(id)i beforeItemWithIdentifier:(id)o { [self deleteItemsWithIdentifiers:@[ i ]]; [self insertItemsWithIdentifiers:@[ i ] beforeItemWithIdentifier:o]; }
- (void)moveItemWithIdentifier:(id)i afterItemWithIdentifier:(id)o { [self deleteItemsWithIdentifiers:@[ i ]]; [self insertItemsWithIdentifiers:@[ i ] afterItemWithIdentifier:o]; }
- (void)reloadItemsWithIdentifiers:(NSArray *)i { for (id x in i) [self home:x]; [_reloaded addObjectsFromArray:i]; }
- (void)reconfigureItemsWithIdentifiers:(NSArray *)i { for (id x in i) [self home:x]; [_reconfigured addObjectsFromArray:i]; }
- (void)clearRequests { [_reloaded removeAllObjects]; [_reconfigured removeAllObjects]; [_reloadedSections removeAllObjects]; }
- (id)itemAt:(NSIndexPath *)p { return p && p.section < (NSInteger)_items.count && p.item < (NSInteger)_items[p.section].count ? _items[p.section][p.item] : nil; }
- (NSIndexPath *)pathOf:(id)i { if (!i || ![_where objectForKey:i]) return nil; NSUInteger s = [self home:i]; return IP((NSInteger)[_items[s] indexOfObject:i], (NSInteger)s); }
// Every item's place, for looking up many of them.
- (NSMapTable *)paths {
  NSMapTable *m = [NSMapTable strongToStrongObjectsMapTable];
  for (NSUInteger s = 0; s < _items.count; s++) { NSUInteger i = 0; for (id x in _items[s]) [m setObject:IP((NSInteger)i++, (NSInteger)s) forKey:x]; }
  return m;
}
- (NSInteger)countAt:(NSInteger)s { return (NSInteger)_items[s].count; }
@end
@interface NSDiffableDataSourceSnapshot (SIM)
- (void)clearRequests;
- (id)itemAt:(NSIndexPath *)p;
- (NSIndexPath *)pathOf:(id)i;
- (NSMapTable *)paths;
- (NSInteger)countAt:(NSInteger)s;
@end

#define COMMON \
- (NSDiffableDataSourceSnapshot *)snapshot { return [_now copy]; } \
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)s animatingDifferences:(BOOL)a { [self applySnapshot:s animatingDifferences:a completion:nil]; } \
- (id)itemIdentifierForIndexPath:(NSIndexPath *)p { return [_now itemAt:p]; } \
- (NSIndexPath *)indexPathForItemIdentifier:(id)i { return [_now pathOf:i]; } \
- (id)sectionIdentifierForIndex:(NSInteger)i { NSArray *s = _now.sectionIdentifiers; return i >= 0 && i < (NSInteger)s.count ? s[i] : nil; } \
- (NSInteger)indexForSectionIdentifier:(id)s { return [_now indexOfSectionIdentifier:s]; }

@implementation UICollectionViewDiffableDataSourceReorderingHandlers
- (id)copyWithZone:(NSZone *)z {
  UICollectionViewDiffableDataSourceReorderingHandlers *h = [[self class] new];
  h.canReorderItemHandler = _canReorderItemHandler; h.willReorderHandler = _willReorderHandler; h.didReorderHandler = _didReorderHandler;
  return h;
}
@end
@interface NSDiffableDataSourceSectionTransaction () { @package id _sectionIdentifier; NSDiffableDataSourceSectionSnapshot *_initialSnapshot, *_finalSnapshot; }
@end
@implementation NSDiffableDataSourceSectionTransaction
@end
@interface NSDiffableDataSourceTransaction () { @package NSDiffableDataSourceSnapshot *_initialSnapshot, *_finalSnapshot; NSArray *_sectionTransactions; }
@end
@implementation NSDiffableDataSourceTransaction
@end

@implementation UICollectionViewDiffableDataSource {
  __weak UICollectionView *_view;
  UICollectionViewCell * (^_provider)(UICollectionView *, NSIndexPath *, id);
  NSDiffableDataSourceSnapshot *_now;
  NSMapTable<id, NSDiffableDataSourceSectionSnapshot *> *_trees;  // of the sections that have one
}
- (instancetype)initWithCollectionView:(UICollectionView *)v cellProvider:(UICollectionViewCell * (^)(UICollectionView *, NSIndexPath *, id))p {
  if ((self = [super init])) { _view = v; _provider = [p copy]; _now = [NSDiffableDataSourceSnapshot new]; _trees = [NSMapTable strongToStrongObjectsMapTable]; _sectionSnapshotHandlers = [UICollectionViewDiffableDataSourceSectionSnapshotHandlers new]; _reorderingHandlers = [UICollectionViewDiffableDataSourceReorderingHandlers new]; v.dataSource = self; }
  return self;
}
COMMON
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return _now.numberOfSections; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return [_now countAt:s]; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  UICollectionViewCell *cell = _provider(c, p, [_now itemAt:p]);
  [self show:cell at:p];
  return cell;
}

#pragma mark Moving
- (BOOL)collectionView:(UICollectionView *)c canMoveItemAtIndexPath:(NSIndexPath *)p {
  id i = [_now itemAt:p];
  return i && _reorderingHandlers.canReorderItemHandler && _reorderingHandlers.canReorderItemHandler(i);
}
- (void)collectionView:(UICollectionView *)c moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
  id item = [_now itemAt:from], s1 = [self sectionIdentifierForIndex:from.section], s2 = [self sectionIdentifierForIndex:to.section];
  NSDiffableDataSourceSnapshot *old = _now, *new = [_now copy];
  NSDiffableDataSourceSectionSnapshot *before1 = [self snapshotForSection:s1], *before2 = [self snapshotForSection:s2], *t1 = [before1 copy], *t2 = from.section == to.section ? t1 : [before2 copy];
  NSDiffableDataSourceSectionSnapshot *branch = [t1 snapshotOfParentItem:item includingParentItem:YES];
  [new deleteItemsWithIdentifiers:@[ item ]];
  [t1 deleteItems:@[ item ]];
  // Under the last item of its own folder it stays in there.
  id folder = [before1 parentOfChildItem:item], above = t1 == t2 && folder && to.item > 0 ? [new itemAt:IP(to.item - 1, to.section)] : nil;
  BOOL stays = above && [[t2 parentOfChildItem:above] isEqual:folder];
  if (stays) [t2 insertSnapshot:branch afterItem:above];
  id next = [new itemAt:to], last = [new itemIdentifiersInSectionWithIdentifier:s2].lastObject;
  if (next) { [new insertItemsWithIdentifiers:@[ item ] beforeItemWithIdentifier:next]; if (!stays) [t2 insertSnapshot:branch beforeItem:next]; }
  else {
    [new appendItemsWithIdentifiers:@[ item ] intoSectionWithIdentifier:s2];
    if (stays) {}
    else if (last) [t2 insertSnapshot:branch afterItem:last];
    else { [t2 appendItems:@[ item ]]; [t2 replaceChildrenOfParentItem:item withSnapshot:[branch snapshotOfParentItem:item]]; }
  }
  NSDiffableDataSourceTransaction *t = [NSDiffableDataSourceTransaction new];
  t->_initialSnapshot = [old copy]; t->_finalSnapshot = [new copy];
  NSDiffableDataSourceSectionTransaction *(^part)(id, id, id) = ^(id s, id a, id b) {
    NSDiffableDataSourceSectionTransaction *x = [NSDiffableDataSourceSectionTransaction new];
    x->_sectionIdentifier = s; x->_initialSnapshot = a; x->_finalSnapshot = [b copy];
    return x;
  };
  t->_sectionTransactions = t1 == t2 ? @[ part(s1, before1, t1) ] : @[ part(s1, before1, t1), part(s2, before2, t2) ];
  UICollectionViewDiffableDataSourceReorderingHandlers *h = _reorderingHandlers;
  if (h.willReorderHandler) h.willReorderHandler(t);
  if ([_trees objectForKey:s1]) [_trees setObject:t1 forKey:s1];
  if ([_trees objectForKey:s2]) [_trees setObject:t2 forKey:s2];
  _now = new;
  // An open folder takes along what is in it.
  if ([_trees objectForKey:s2] && ![t2.visibleItems isEqual:[new itemIdentifiersInSectionWithIdentifier:s2]]) dispatch_async(dispatch_get_main_queue(), ^{
    if (self->_now != new) return;
    if (t1 != t2 && [self->_trees objectForKey:s1]) [self applySnapshot:t1 toSection:s1 animatingDifferences:YES];
    [self applySnapshot:t2 toSection:s2 animatingDifferences:YES];
  });
  // Once the collection view has caught up, so that the app may apply another snapshot.
  if (h.didReorderHandler) dispatch_async(dispatch_get_main_queue(), ^{ h.didReorderHandler(t); });
}

#pragma mark Trees
- (NSDiffableDataSourceSectionSnapshot *)treeAt:(NSIndexPath *)p { id s = p ? [self sectionIdentifierForIndex:p.section] : nil; return s ? [_trees objectForKey:s] : nil; }
- (void)show:(UICollectionViewCell *)c at:(NSIndexPath *)p {
  if (![c isKindOfClass:[UICollectionViewListCell class]]) return;
  if (_simBranch) { NSInteger b = _simBranch(p); [(UICollectionViewListCell *)c simShowLevel:b < 0 ? 0 : b / 2 open:b > 0 && b % 2]; return; }
  NSDiffableDataSourceSectionSnapshot *t = [self treeAt:p];
  id i = [_now itemAt:p];
  BOOL has = t && [t containsItem:i];
  [(UICollectionViewListCell *)c simShowLevel:has ? [t levelOfItem:i] : 0 open:has && [t isExpanded:i]];
}
- (NSDiffableDataSourceSectionSnapshot *)snapshotForSection:(id)s {
  NSDiffableDataSourceSectionSnapshot *t = [_trees objectForKey:s];
  if (t) return [t copy];
  t = [NSDiffableDataSourceSectionSnapshot new];
  if ([_now indexOfSectionIdentifier:s] != NSNotFound) [t appendItems:[_now itemIdentifiersInSectionWithIdentifier:s]];
  return t;
}
- (void)applySnapshot:(NSDiffableDataSourceSectionSnapshot *)t toSection:(id)s animatingDifferences:(BOOL)a { [self applySnapshot:t toSection:s animatingDifferences:a completion:nil]; }
- (void)applySnapshot:(NSDiffableDataSourceSectionSnapshot *)t toSection:(id)s animatingDifferences:(BOOL)a completion:(void (^)(void))done {
  NSDiffableDataSourceSnapshot *n = [_now copy];
  if ([n indexOfSectionIdentifier:s] == NSNotFound) [n appendSectionsWithIdentifiers:@[ s ]];
  [n deleteItemsWithIdentifiers:[n itemIdentifiersInSectionWithIdentifier:s]];
  [n appendItemsWithIdentifiers:t.visibleItems intoSectionWithIdentifier:s];
  [_trees setObject:[t copy] forKey:s];
  [self applySnapshot:n animatingDifferences:a completion:done];
}
- (void)simToggleAt:(NSIndexPath *)p {
  if (_simToggle) { _simToggle(p); return; }
  id i = [_now itemAt:p], s = [self sectionIdentifierForIndex:p.section];
  NSDiffableDataSourceSectionSnapshot *t = [[self treeAt:p] copy];
  if (!i || ![t containsItem:i]) return;
  UICollectionViewDiffableDataSourceSectionSnapshotHandlers *h = _sectionSnapshotHandlers;
  if ([t isExpanded:i]) {
    if (h.shouldCollapseItemHandler && !h.shouldCollapseItemHandler(i)) return;
    if (h.willCollapseItemHandler) h.willCollapseItemHandler(i);
    [t collapseItems:@[ i ]];
  } else {
    if (h.shouldExpandItemHandler && !h.shouldExpandItemHandler(i)) return;
    if (h.willExpandItemHandler) h.willExpandItemHandler(i);
    if (h.snapshotForExpandingParentItemHandler) [t replaceChildrenOfParentItem:i withSnapshot:h.snapshotForExpandingParentItemHandler(i, [t snapshotOfParentItem:i])];
    [t expandItems:@[ i ]];
  }
  [self applySnapshot:t toSection:s animatingDifferences:YES];
}
// A tree is forgotten once a plain snapshot gives its section other items.
- (void)pruneTrees {
  for (id s in _trees.keyEnumerator.allObjects)
    if ([_now indexOfSectionIdentifier:s] == NSNotFound || ![[_trees objectForKey:s].visibleItems isEqual:[_now itemIdentifiersInSectionWithIdentifier:s]]) [_trees removeObjectForKey:s];
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)c viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p { return _supplementaryViewProvider ? _supplementaryViewProvider(c, k, p) : nil; }
- (void)applySnapshotUsingReloadData:(NSDiffableDataSourceSnapshot *)s { _now = [s copy]; [_now clearRequests]; [self pruneTrees]; [_view reloadData]; }
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)s animatingDifferences:(BOOL)a completion:(void (^)(void))done {
  NSDiffableDataSourceSnapshot *old = _now;
  UICollectionView *v = _view;
  _now = [s copy];
  [_now clearRequests];
  [self pruneTrees];
  NSMapTable *paths = [_now paths];
  NSHashTable *again = [NSHashTable hashTableWithOptions:NSPointerFunctionsStrongMemory];
  for (id x in s.reloadedItemIdentifiers) [again addObject:x];
  for (id x in s.reloadedSectionIdentifiers) for (id i in [_now itemIdentifiersInSectionWithIdentifier:x]) [again addObject:i];
  NSArray *before = old.sectionIdentifiers;
  NSDiffableDataSourceSnapshot *now = _now;
  [v simChangeItems:^NSIndexPath *(NSIndexPath *p) { id x = [old itemAt:p]; return !x || [again containsObject:x] ? nil : [paths objectForKey:x]; }
           sections:^NSInteger(NSInteger i) { NSInteger k = i < (NSInteger)before.count ? [now indexOfSectionIdentifier:before[i]] : NSNotFound; return k == NSNotFound ? -1 : k; }
           animated:a completion:^(BOOL f) { if (done) done(); }];
  NSMutableArray *fill = [NSMutableArray new];
  for (id x in s.reconfiguredItemIdentifiers) { NSIndexPath *p = [paths objectForKey:x]; if (p) [fill addObject:p]; }
  if (fill.count) [v reconfigureItemsAtIndexPaths:fill];
  if (!_trees.count && !_simBranch) return;
  void (^turn)(void) = ^{ for (UICollectionViewCell *c in v.visibleCells) [self show:c at:[v indexPathForCell:c]]; };
  if (a) [UIView animateWithDuration:0.3 animations:turn]; else turn();
}
@end

@implementation UITableViewDiffableDataSource {
  __weak UITableView *_view;
  UITableViewCell * (^_provider)(UITableView *, NSIndexPath *, id);
  NSDiffableDataSourceSnapshot *_now;
}
- (instancetype)initWithTableView:(UITableView *)v cellProvider:(UITableViewCell * (^)(UITableView *, NSIndexPath *, id))p {
  if ((self = [super init])) { _view = v; _provider = [p copy]; _now = [NSDiffableDataSourceSnapshot new]; _defaultRowAnimation = UITableViewRowAnimationAutomatic; v.dataSource = self; }
  return self;
}
COMMON
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return _now.numberOfSections; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return [_now countAt:s]; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { return _provider(t, p, [_now itemAt:p]); }
- (void)applySnapshotUsingReloadData:(NSDiffableDataSourceSnapshot *)s { _now = [s copy]; [_now clearRequests]; [_view reloadData]; }
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)s animatingDifferences:(BOOL)a completion:(void (^)(void))done {
  NSDiffableDataSourceSnapshot *old = _now, *new = [s copy];
  UITableView *v = _view;
  [new clearRequests];
  NSArray *was = old.sectionIdentifiers, *is = new.sectionIdentifiers;
  NSMutableArray *stay = [was mutableCopy], *stay2 = [is mutableCopy];
  [stay filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id x, NSDictionary *b) { return [is containsObject:x]; }]];
  [stay2 filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id x, NSDictionary *b) { return [was containsObject:x]; }]];
  // Tables can't move sections yet, so a new order starts over.
  if (!v.window || ![stay isEqual:stay2]) { _now = new; [v reloadData]; if (done) done(); return; }
  if (!a) [UIView performWithoutAnimation:^{ [self change:v from:old to:new asked:s done:done]; }];
  else [self change:v from:old to:new asked:s done:done];
}
- (void)change:(UITableView *)v from:(NSDiffableDataSourceSnapshot *)old to:(NSDiffableDataSourceSnapshot *)new asked:(NSDiffableDataSourceSnapshot *)s done:(void (^)(void))done {
  NSMapTable *from = [old paths], *to = [new paths];
  [v beginUpdates];
  [v performBatchUpdates:^{
    NSArray *was = old.sectionIdentifiers, *is = new.sectionIdentifiers;
    NSMutableIndexSet *gone = [NSMutableIndexSet new], *came = [NSMutableIndexSet new];
    [was enumerateObjectsUsingBlock:^(id x, NSUInteger i, BOOL *stop) { if (![is containsObject:x]) [gone addIndex:i]; }];
    [is enumerateObjectsUsingBlock:^(id x, NSUInteger i, BOOL *stop) { if (![was containsObject:x]) [came addIndex:i]; }];
    if (gone.count) [v deleteSections:gone withRowAnimation:self->_defaultRowAnimation];
    if (came.count) [v insertSections:came withRowAnimation:self->_defaultRowAnimation];
    NSMutableArray *del = [NSMutableArray new], *ins = [NSMutableArray new];
    for (id x in old.itemIdentifiers) if (![to objectForKey:x] && ![gone containsIndex:(NSUInteger)[[from objectForKey:x] section]]) [del addObject:[from objectForKey:x]];
    for (id x in new.itemIdentifiers) if (![from objectForKey:x] && ![came containsIndex:(NSUInteger)[[to objectForKey:x] section]]) [ins addObject:[to objectForKey:x]];
    // An item moves when its section changes or when it has fallen behind one that used to come later.
    NSMutableDictionary<NSNumber *, NSNumber *> *furthest = [NSMutableDictionary new];
    for (id x in new.itemIdentifiers) {
      NSIndexPath *f = [from objectForKey:x], *t = [to objectForKey:x];
      if (!f) continue;
      BOOL same = [was[f.section] isEqual:is[t.section]];
      if (!same || (furthest[@(t.section)] && furthest[@(t.section)].integerValue > f.row)) [v moveRowAtIndexPath:f toIndexPath:t];
      else furthest[@(t.section)] = @(f.row);
    }
    if (del.count) [v deleteRowsAtIndexPaths:del withRowAnimation:self->_defaultRowAnimation];
    if (ins.count) [v insertRowsAtIndexPaths:ins withRowAnimation:self->_defaultRowAnimation];
    NSMutableArray *again = [NSMutableArray new];
    for (id x in [s.reloadedItemIdentifiers arrayByAddingObjectsFromArray:s.reconfiguredItemIdentifiers]) if ([from objectForKey:x]) [again addObject:[from objectForKey:x]];
    if (again.count) [v reloadRowsAtIndexPaths:again withRowAnimation:UITableViewRowAnimationNone];
    self->_now = new;
  } completion:nil];
  [v endUpdates];
  if (done) dispatch_async(dispatch_get_main_queue(), done);
}
@end
