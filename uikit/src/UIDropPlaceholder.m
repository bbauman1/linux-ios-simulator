// A list with placeholders asks stand-ins for its data source and delegate. They count the placeholders' rows, answer for them, and
// pass everything else on with the index paths that the app knows.
#import "UIKitPrivate.h"
#import "UICollectionViewPrivate.h"
#import <UIKit/UIDropPlaceholder.h>
#import <objc/runtime.h>

@interface UITableViewPlaceholder () { @public NSIndexPath *path; NSString *reuse; CGFloat height; }
@end
@implementation UITableViewPlaceholder
- (instancetype)initWithInsertionIndexPath:(NSIndexPath *)p reuseIdentifier:(NSString *)r rowHeight:(CGFloat)h { if ((self = [super init])) { path = p; reuse = [r copy]; height = h; } return self; }
@end
@implementation UITableViewDropPlaceholder
@end
@interface UICollectionViewPlaceholder () { @public NSIndexPath *path; NSString *reuse; }
@end
@implementation UICollectionViewPlaceholder
- (instancetype)initWithInsertionIndexPath:(NSIndexPath *)p reuseIdentifier:(NSString *)r { if ((self = [super init])) { path = p; reuse = [r copy]; } return self; }
@end
@implementation UICollectionViewDropPlaceholder
@end

// One placeholder: it sits before item `gap` of the app's data.
@interface SIMHeldPlace : NSObject <UITableViewDropPlaceholderContext, UICollectionViewDropPlaceholderContext> { @public
  __weak UIScrollView *list; __weak SIMPlaceholders *owner;
  id<UIDragAnimating> landing;
  NSInteger section, gap; BOOL fresh, ended; NSString *reuse; CGFloat height; void (^update)(id);
}
@property(nonatomic) UIDragItem *dragItem;
@end

@interface SIMStandIn : NSObject { @public __weak id real; __weak SIMPlaceholders *owner; }
@end

@interface SIMPlaceholders ()
@property(nonatomic, readonly) NSMutableArray<SIMHeldPlace *> *places;  // in the order they are shown
- (SIMHeldPlace *)placeAt:(NSIndexPath *)shown;
- (UIView *)cellFor:(SIMHeldPlace *)place at:(NSIndexPath *)shown;
- (NSIndexPath *)pathOf:(SIMHeldPlace *)place;
- (SIMHeldPlace *)addAt:(NSIndexPath *)path reuse:(NSString *)reuse height:(CGFloat)height update:(void (^)(id))update;
- (void)refresh:(SIMHeldPlace *)place;
- (BOOL)end:(SIMHeldPlace *)place adding:(void (^)(NSIndexPath *))add;
@end

@implementation SIMStandIn
- (BOOL)respondsToSelector:(SEL)s { return [super respondsToSelector:s] || [real respondsToSelector:s]; }
- (BOOL)conformsToProtocol:(Protocol *)p { return [super conformsToProtocol:p] || [real conformsToProtocol:p]; }
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [real methodSignatureForSelector:s] ?: [super methodSignatureForSelector:s]; }
- (void)forwardInvocation:(NSInvocation *)i {
  NSMethodSignature *m = i.methodSignature;
  NSUInteger n = m.numberOfArguments;
  BOOL own = NO, extra = [NSStringFromSelector(i.selector) containsString:@"SupplementaryView"] || [NSStringFromSelector(i.selector) containsString:@"SupplementaryElement"];
  NSMutableArray *kept = [NSMutableArray new];  // an invocation doesn't hold what is put into it
  for (NSUInteger k = 2; k < n; k++) {
    if ([m getArgumentTypeAtIndex:k][0] != '@') continue;
    __unsafe_unretained id x = nil;
    [i getArgument:&x atIndex:k];
    if ([x isKindOfClass:[NSIndexPath class]]) {
      NSIndexPath *p = [owner told:x];
      if (!p && extra) continue;  // a header has the path of a first row, whoever's that is
      if (!p) { own = YES; continue; }
      [kept addObject:p];
      x = p; [i setArgument:&x atIndex:k];
    } else if ([x isKindOfClass:[NSArray class]] && [[x firstObject] isKindOfClass:[NSIndexPath class]]) {
      NSMutableArray *a = [NSMutableArray new];
      for (NSIndexPath *q in x) { NSIndexPath *p = [owner told:q]; if (p) [a addObject:p]; }
      if (!a.count) own = YES;
      [kept addObject:a];
      x = a; [i setArgument:&x atIndex:k];
    }
  }
  NSUInteger size = m.methodReturnLength;
  if (own) {  // nobody but us knows this row: no, nothing and zero
    if (size) { void *zero = calloc(1, size); [i setReturnValue:zero]; free(zero); }
    return;
  }
  [i invokeWithTarget:real];
  if (size && m.methodReturnType[0] == '@') {
    __unsafe_unretained id x = nil;
    [i getReturnValue:&x];
    if (![x isKindOfClass:[NSIndexPath class]]) return;
    NSIndexPath *p = [owner shown:x];
    objc_setAssociatedObject(owner, _cmd, p, OBJC_ASSOCIATION_RETAIN);
    x = p; [i setReturnValue:&x];
  }
}
#pragma mark Rows
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return [real tableView:t numberOfRowsInSection:s] + [owner countIn:s]; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  SIMHeldPlace *h = [owner placeAt:p];
  return h ? (UITableViewCell *)[owner cellFor:h at:p] : [real tableView:t cellForRowAtIndexPath:[owner told:p]];
}
// Always asked while there are placeholders, because their height may differ from the others.
- (CGFloat)tableView:(UITableView *)t heightForRowAtIndexPath:(NSIndexPath *)p {
  SIMHeldPlace *h = [owner placeAt:p];
  if (h) return h->height;
  return [real respondsToSelector:_cmd] ? [real tableView:t heightForRowAtIndexPath:[owner told:p]] : t.rowHeight;
}
#pragma mark Items
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return [real collectionView:c numberOfItemsInSection:s] + [owner countIn:s]; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  SIMHeldPlace *h = [owner placeAt:p];
  return h ? (UICollectionViewCell *)[owner cellFor:h at:p] : [real collectionView:c cellForItemAtIndexPath:[owner told:p]];
}
@end

@implementation SIMPlaceholders { __weak UIScrollView *_list; SIMStandIn *_source, *_delegate; }
- (instancetype)initWithList:(UIScrollView *)l {
  if ((self = [super init])) {
    _list = l; _places = [NSMutableArray new];
    _source = [SIMStandIn new]; _delegate = [SIMStandIn new];
    _source->owner = _delegate->owner = self;
  }
  return self;
}
- (id)sourceFor:(id)d { _source->real = d; return d ? _source : nil; }
- (id)delegateFor:(id)d { _delegate->real = d; return _delegate; }
- (BOOL)simAny { return _places.count > 0; }
- (NSInteger)countIn:(NSInteger)s { NSInteger n = 0; for (SIMHeldPlace *h in _places) if (h->section == s) n++; return n; }
- (SIMHeldPlace *)placeAt:(NSIndexPath *)p {
  NSInteger k = 0;
  for (SIMHeldPlace *h in _places) if (h->section == p.section && h->gap + k++ == p.item) return h;
  return nil;
}
- (NSIndexPath *)pathOf:(SIMHeldPlace *)x {
  NSInteger k = 0;
  for (SIMHeldPlace *h in _places) { if (h == x) return [NSIndexPath indexPathForItem:h->gap + k inSection:h->section]; if (h->section == x->section) k++; }
  return nil;
}
- (NSIndexPath *)told:(NSIndexPath *)p {
  NSInteger k = 0;
  for (SIMHeldPlace *h in _places) {
    if (h->section != p.section) continue;
    NSInteger at = h->gap + k;
    if (at == p.item) return nil;
    if (at > p.item) break;
    k++;
  }
  return k ? [NSIndexPath indexPathForItem:p.item - k inSection:p.section] : p;
}
- (NSIndexPath *)shown:(NSIndexPath *)p {
  NSInteger k = 0;
  for (SIMHeldPlace *h in _places) if (h->section == p.section && h->gap <= p.item) k++;
  return k ? [NSIndexPath indexPathForItem:p.item + k inSection:p.section] : p;
}
- (UIView *)cellFor:(SIMHeldPlace *)h at:(NSIndexPath *)p {
  UIScrollView *l = _list;
  UIView *c = [l isKindOfClass:[UITableView class]] ? [(UITableView *)l dequeueReusableCellWithIdentifier:h->reuse forIndexPath:p] : [(UICollectionView *)l dequeueReusableCellWithReuseIdentifier:h->reuse forIndexPath:p];
  if (h->update) h->update(c);
  return c;
}
// Turns a list's updates, which are in the app's index paths, into those that count placeholders, and moves the placeholders along.
- (void)deletes:(NSMutableSet *)del inserts:(NSMutableSet *)ins reloads:(NSMutableSet *)reload moves:(NSMutableArray *)moves sections:(BOOL)sections {
  NSArray<SIMHeldPlace *> *all = [_places copy];
  NSMutableArray<SIMHeldPlace *> *old = [NSMutableArray new];
  for (SIMHeldPlace *h in all) if (!h->fresh) [old addObject:h];
  NSMutableSet *gone = [NSMutableSet new], *came = [NSMutableSet new], *from = [NSMutableSet new], *to = [NSMutableSet new];
  for (NSArray *m in moves) { [from addObject:m[0]]; [to addObject:m[1]]; }
  NSSet *leave = [del setByAddingObjectsFromSet:from];
  NSArray<NSIndexPath *> *arrive = [[ins setByAddingObjectsFromSet:to].allObjects sortedArrayUsingSelector:@selector(compare:)];
  _places = old;
  for (SIMHeldPlace *h in old) if (h->ended || sections) [gone addObject:[self pathOf:h]];
  for (NSIndexPath *p in del) [gone addObject:[self shown:p]];
  NSMutableArray *again = [NSMutableArray new], *starts = [NSMutableArray new];
  for (NSIndexPath *p in reload) [again addObject:[self shown:p]];
  for (NSArray *m in moves) [starts addObject:[self shown:m[0]]];

  NSMutableArray<SIMHeldPlace *> *now = [NSMutableArray new];
  SIMHeldPlace *filled = nil;
  for (SIMHeldPlace *h in all) if (h->ended) filled = h;
  NSUInteger at = filled ? [all indexOfObject:filled] : 0;
  [all enumerateObjectsUsingBlock:^(SIMHeldPlace *h, NSUInteger i, BOOL *stop) {
    if (h->ended || (sections && !h->fresh)) return;
    if (!h->fresh) {
      NSInteger less = 0;
      for (NSIndexPath *p in leave) if (p.section == h->section && p.item < h->gap) less++;
      h->gap -= less;
      // What takes the place of a placeholder goes between those before and after it.
      for (NSIndexPath *p in arrive) if (p.section == h->section && (p.item < h->gap || (p.item == h->gap && !(filled && i < at)))) h->gap++;
    }
    [now addObject:h];
  }];
  _places = now;
  for (NSIndexPath *p in ins) [came addObject:[self shown:p]];
  for (SIMHeldPlace *h in now) if (h->fresh) { [came addObject:[self pathOf:h]]; h->fresh = NO; }
  for (NSUInteger i = 0; i < moves.count; i++) moves[i] = @[ starts[i], [self shown:moves[i][1]] ];
  [del setSet:gone]; [ins setSet:came]; [reload removeAllObjects]; [reload addObjectsFromArray:again];
}
- (void)update:(void (NS_NOESCAPE ^)(void))u {
  UIScrollView *l = _list;
  if ([l isKindOfClass:[UITableView class]]) [(UITableView *)l performBatchUpdates:u completion:nil]; else [(UICollectionView *)l performBatchUpdates:u completion:nil];
}
- (SIMHeldPlace *)addAt:(NSIndexPath *)p reuse:(NSString *)r height:(CGFloat)height update:(void (^)(id))f {
  UIScrollView *l = _list;
  SIMHeldPlace *h = [SIMHeldPlace new];
  h->list = l; h->owner = self; h->section = p.section; h->reuse = r; h->height = height; h->update = f; h->fresh = YES;
  NSInteger n = ([l isKindOfClass:[UITableView class]] ? [(UITableView *)l numberOfRowsInSection:p.section] : [(UICollectionView *)l numberOfItemsInSection:p.section]) - [self countIn:p.section];
  h->gap = MAX(0, MIN(p.item, n));
  [self update:^{
    NSUInteger i = 0;
    while (i < self->_places.count && (self->_places[i]->section < h->section || (self->_places[i]->section == h->section && self->_places[i]->gap <= h->gap))) i++;
    [self->_places insertObject:h atIndex:i];
  }];
  return h;
}
- (BOOL)end:(SIMHeldPlace *)h adding:(void (^)(NSIndexPath *))add {
  if (![_places containsObject:h] || h->ended) return NO;
  NSIndexPath *p = [NSIndexPath indexPathForItem:h->gap inSection:h->section];
  UIScrollView *l = _list;
  [self update:^{
    h->ended = YES;
    if (!add) return;
    add(p);
    if ([l isKindOfClass:[UITableView class]]) [(UITableView *)l insertRowsAtIndexPaths:@[ p ] withRowAnimation:UITableViewRowAnimationAutomatic]; else [(UICollectionView *)l insertItemsAtIndexPaths:@[ p ]];
  }];
  return YES;
}
- (void)refresh:(SIMHeldPlace *)h {
  NSIndexPath *p = [self pathOf:h];
  UICollectionViewCell *c = p ? [(UICollectionView *)_list cellForItemAtIndexPath:p] : nil;
  if (c && h->update) h->update(c);
}
@end

@implementation SIMHeldPlace
- (BOOL)commitInsertionWithDataSourceUpdates:(void (NS_NOESCAPE ^)(NSIndexPath *))u { return [owner end:self adding:u]; }
- (BOOL)deletePlaceholder { return [owner end:self adding:nil]; }
- (void)setNeedsCellUpdate { [owner refresh:self]; }
- (void)addAnimations:(void (^)(void))a { [landing addAnimations:a]; }
- (void)addCompletion:(void (^)(UIViewAnimatingPosition))c { [landing addCompletion:c]; }
@end

id SIMDropPlaceholder(UIScrollView *l, SIMPlaceholders *k, UIDragItem *item, id p, id<UIDragAnimating> (^land)(NSIndexPath *shown, UIDragPreviewParameters *(^look)(id))) {
  SIMHeldPlace *h;
  UIDragPreviewParameters *(^look)(id) = nil;
  if ([l isKindOfClass:[UITableView class]]) {
    UITableViewDropPlaceholder *t = p;
    h = [k addAt:t->path reuse:t->reuse height:t->height update:t.cellUpdateHandler];
    look = t.previewParametersProvider;
  } else {
    UICollectionViewDropPlaceholder *c = p;
    h = [k addAt:c->path reuse:c->reuse height:0 update:c.cellUpdateHandler];
    look = c.previewParametersProvider;
  }
  if (!h) h = [SIMHeldPlace new];  // never shown; committing it says no
  h.dragItem = item;
  h->landing = land([k pathOf:h], look);
  return h;
}
