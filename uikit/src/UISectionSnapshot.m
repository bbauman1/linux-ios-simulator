#import "UICollectionViewPrivate.h"

@implementation UICollectionViewDiffableDataSourceSectionSnapshotHandlers
- (id)copyWithZone:(NSZone *)z {
  UICollectionViewDiffableDataSourceSectionSnapshotHandlers *h = [UICollectionViewDiffableDataSourceSectionSnapshotHandlers new];
  h.shouldExpandItemHandler = _shouldExpandItemHandler; h.willExpandItemHandler = _willExpandItemHandler;
  h.shouldCollapseItemHandler = _shouldCollapseItemHandler; h.willCollapseItemHandler = _willCollapseItemHandler;
  h.snapshotForExpandingParentItemHandler = _snapshotForExpandingParentItemHandler;
  return h;
}
@end

@interface SIMBranch : NSObject {
 @public
  id _item;
  __weak SIMBranch *_parent;
  NSMutableArray<SIMBranch *> *_children;
  BOOL _open;
}
@end
@implementation SIMBranch
- (instancetype)init { if ((self = [super init])) _children = [NSMutableArray new]; return self; }
@end

@implementation NSDiffableDataSourceSectionSnapshot {
  SIMBranch *_root;
  NSMapTable<id, SIMBranch *> *_where;
}
- (instancetype)init { if ((self = [super init])) [self deleteAllItems]; return self; }
- (id)copyWithZone:(NSZone *)z {
  NSDiffableDataSourceSectionSnapshot *s = [[self class] new];
  [s graft:_root->_children to:s->_root at:0];
  return s;
}
- (SIMBranch *)need:(id)i {
  SIMBranch *b = [_where objectForKey:i];
  if (!b) [NSException raise:NSInternalInconsistencyException format:@"Invalid parameter not satisfying: item %@ is not in the section snapshot", i];
  return b;
}
- (SIMBranch *)put:(id)i to:(SIMBranch *)parent at:(NSUInteger)at {
  if ([_where objectForKey:i]) [NSException raise:NSInternalInconsistencyException format:@"Item identifiers must be unique: %@ is already in the section snapshot", i];
  SIMBranch *b = [SIMBranch new];
  b->_item = i; b->_parent = parent;
  [parent->_children insertObject:b atIndex:at];
  [_where setObject:b forKey:i];
  return b;
}
// Copies branches of another snapshot, with everything below them.
- (void)graft:(NSArray<SIMBranch *> *)from to:(SIMBranch *)parent at:(NSUInteger)at {
  for (SIMBranch *b in [from copy]) {
    SIMBranch *mine = [self put:b->_item to:parent at:at++];
    mine->_open = b->_open;
    [self graft:b->_children to:mine at:0];
  }
}
- (void)drop:(SIMBranch *)b {
  for (SIMBranch *c in b->_children) [self drop:c];
  [_where removeObjectForKey:b->_item];
}
static void Walk(SIMBranch *b, BOOL all, NSMutableArray *to) {
  for (SIMBranch *c in b->_children) { [to addObject:c]; if (all || c->_open) Walk(c, all, to); }
}
static NSArray *Items(NSArray<SIMBranch *> *a) { NSMutableArray *r = [NSMutableArray new]; for (SIMBranch *b in a) [r addObject:b->_item]; return r; }
- (NSArray *)walk:(BOOL)all { NSMutableArray *a = [NSMutableArray new]; Walk(_root, all, a); return a; }
- (NSArray *)items { return Items([self walk:YES]); }
- (NSArray *)rootItems { return Items(_root->_children); }
- (NSArray *)visibleItems { return Items([self walk:NO]); }
- (NSArray *)expandedItems { NSMutableArray *a = [NSMutableArray new]; for (SIMBranch *b in [self walk:YES]) if (b->_open) [a addObject:b->_item]; return a; }
- (void)appendItems:(NSArray *)i { [self appendItems:i intoParentItem:nil]; }
- (void)appendItems:(NSArray *)i intoParentItem:(id)p {
  SIMBranch *b = p ? [self need:p] : _root;
  for (id x in i) [self put:x to:b at:b->_children.count];
}
- (void)insert:(NSArray *)i by:(id)o after:(NSUInteger)d {
  SIMBranch *b = [self need:o], *p = b->_parent;
  NSUInteger at = [p->_children indexOfObjectIdenticalTo:b] + d;
  for (id x in i) [self put:x to:p at:at++];
}
- (void)insertItems:(NSArray *)i beforeItem:(id)o { [self insert:i by:o after:0]; }
- (void)insertItems:(NSArray *)i afterItem:(id)o { [self insert:i by:o after:1]; }
- (void)deleteItems:(NSArray *)gone {
  for (id x in gone) {
    SIMBranch *b = [_where objectForKey:x];  // may have gone with its parent
    if (!b) continue;
    SIMBranch *p = b->_parent;
    [self drop:b];
    [p->_children removeObjectIdenticalTo:b];
  }
}
- (void)deleteAllItems { _root = [SIMBranch new]; _root->_open = YES; _where = [NSMapTable strongToStrongObjectsMapTable]; }
- (void)expandItems:(NSArray *)i { for (id x in i) [self need:x]->_open = YES; }
- (void)collapseItems:(NSArray *)i { for (id x in i) [self need:x]->_open = NO; }
- (void)replaceChildrenOfParentItem:(id)p withSnapshot:(NSDiffableDataSourceSectionSnapshot *)s {
  SIMBranch *b = [self need:p];
  for (SIMBranch *c in b->_children) [self drop:c];
  [b->_children removeAllObjects];
  [self graft:s->_root->_children to:b at:0];
}
- (void)insertSnapshot:(NSDiffableDataSourceSectionSnapshot *)s beforeItem:(id)o {
  SIMBranch *b = [self need:o], *p = b->_parent;
  [self graft:s->_root->_children to:p at:[p->_children indexOfObjectIdenticalTo:b]];
}
- (id)insertSnapshot:(NSDiffableDataSourceSectionSnapshot *)s afterItem:(id)o {
  SIMBranch *b = [self need:o], *p = b->_parent;
  [self graft:s->_root->_children to:p at:[p->_children indexOfObjectIdenticalTo:b] + 1];
  SIMBranch *last = s->_root->_children.lastObject;
  return last ? last->_item : o;
}
- (BOOL)isExpanded:(id)i { return [self need:i]->_open; }
- (BOOL)isVisible:(id)i { for (SIMBranch *p = [self need:i]->_parent; p; p = p->_parent) if (!p->_open) return NO; return YES; }
- (BOOL)containsItem:(id)i { return [_where objectForKey:i] != nil; }
- (NSInteger)levelOfItem:(id)i { NSInteger n = -1; for (SIMBranch *p = [self need:i]->_parent; p; p = p->_parent) n++; return n; }
- (NSInteger)indexOfItem:(id)i { SIMBranch *b = [_where objectForKey:i]; return b ? (NSInteger)[[self walk:YES] indexOfObjectIdenticalTo:b] : NSNotFound; }
- (id)parentOfChildItem:(id)i { return [self need:i]->_parent->_item; }
- (NSDiffableDataSourceSectionSnapshot *)snapshotOfParentItem:(id)p { return [self snapshotOfParentItem:p includingParentItem:NO]; }
- (NSDiffableDataSourceSectionSnapshot *)snapshotOfParentItem:(id)p includingParentItem:(BOOL)y {
  NSDiffableDataSourceSectionSnapshot *s = [NSDiffableDataSourceSectionSnapshot new];
  SIMBranch *b = [self need:p];
  [s graft:y ? @[ b ] : b->_children to:s->_root at:0];
  return s;
}
- (NSString *)visualDescription {
  NSMutableString *t = [NSMutableString new];
  for (SIMBranch *b in [self walk:YES])
    [t appendFormat:@"%@%@ %@\n", [@"" stringByPaddingToLength:(NSUInteger)[self levelOfItem:b->_item] * 2 withString:@" " startingAtIndex:0], !b->_children.count ? @"*" : b->_open ? @"-" : @"+", b->_item];
  return t;
}
@end
