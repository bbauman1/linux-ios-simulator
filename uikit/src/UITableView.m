#import "UIKitPrivate.h"
#import "SIMSelectionPan.h"
#import "SIMNib.h"
#import "SIMSwipe.h"

const CGFloat UITableViewAutomaticDimension = -1;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"  // Foundation declares some of these but has no code for them
@implementation NSIndexPath (UIKitAdditions)
+ (instancetype)indexPathForRow:(NSInteger)r inSection:(NSInteger)s { NSUInteger i[] = {(NSUInteger)s, (NSUInteger)r}; return [NSIndexPath indexPathWithIndexes:i length:2]; }
+ (instancetype)indexPathForItem:(NSInteger)i inSection:(NSInteger)s { return [self indexPathForRow:i inSection:s]; }
- (NSInteger)section { return (NSInteger)[self indexAtPosition:0]; }
- (NSInteger)row { return (NSInteger)[self indexAtPosition:1]; }
- (NSInteger)item { return self.row; }
@end
#pragma clang diagnostic pop
#define IP(r, s) [NSIndexPath indexPathForRow:r inSection:s]

// One section's measurements. Rows not yet shown have an estimated height.
@interface SIMSection : NSObject { @public CGFloat y, pad, header, footer, end; NSInteger count; double *height, *rowY; BOOL *measured; UIView *headerView, *footerView; BOOL titlesLoaded; }
@end
@implementation SIMSection
- (void)resize:(NSInteger)n { count = n; free(height); free(rowY); free(measured); height = calloc(n + 1, 8); rowY = calloc(n + 1, 8); measured = calloc(n + 1, sizeof(BOOL)); }
- (void)dealloc { free(height); free(rowY); free(measured); }
@end

// The letters down the side of a plain table.
NSString *const UITableViewIndexSearch = @"{search}";
NSNotificationName const UITableViewSelectionDidChangeNotification = @"UITableViewSelectionDidChangeNotification";
@implementation UITableViewIndex { NSArray<NSNumber *> *_shown; NSInteger _last; CGSize _made; }  // which titles fit; -1 is a dot
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) _last = -1; return self; }
- (CGFloat)line { return 41.0 / 3; }  // measured on iOS 18
- (void)setTitles:(NSArray *)t { _titles = [t copy]; [self remake]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self remake]; }
- (void)remake { _made = CGSizeZero; [self setNeedsLayout]; }
- (void)layoutSubviews {
  [super layoutSubviews];
  if (CGSizeEqualToSize(_made, self.bounds.size)) return;
  _made = self.bounds.size;
  for (UIView *v in self.subviews) [v removeFromSuperview];
  self.backgroundColor = self.tracking && _touched ? _touched : _rest ?: UIColor.clearColor;
  NSInteger n = (NSInteger)_titles.count, room = MAX(1, (NSInteger)floor(self.bounds.size.height / [self line]));
  NSMutableArray *a = [NSMutableArray new];
  if (n <= room) for (NSInteger i = 0; i < n; i++) [a addObject:@(i)];
  else {  // letters and dots in turn, first and last kept
    NSInteger letters = MAX(2, (room + 1) / 2);
    for (NSInteger i = 0; i < letters; i++) { if (i) [a addObject:@(-1)]; [a addObject:@((NSInteger)round((double)i * (n - 1) / (letters - 1)))]; }
  }
  _shown = a;
  CGFloat y = [self top];
  for (NSNumber *i in a) {
    UIView *v;
    NSString *t = i.integerValue < 0 ? @"\u2022" : _titles[i.integerValue];
    if ([t isEqual:UITableViewIndexSearch]) {
      UIImageView *m = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"]];
      m.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:10 weight:UIImageSymbolWeightSemibold];
      m.contentMode = UIViewContentModeCenter;
      v = m;
    } else {
      UILabel *l = [UILabel new];
      l.text = t; l.textAlignment = NSTextAlignmentCenter; l.textColor = self.tintColor;
      l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
      v = l;
    }
    v.frame = CGRectMake(0, y, self.bounds.size.width, [self line]);
    [self addSubview:v];
    y += [self line];
  }
}
- (CGFloat)top { return floor((self.bounds.size.height - _shown.count * [self line]) / 2); }
- (void)pick:(UITouch *)t {
  NSInteger n = (NSInteger)_titles.count;
  CGFloat h = _shown.count * [self line], at = ([t locationInView:self].y - [self top]) / MAX(1, h);
  NSInteger i = MAX(0, MIN(n - 1, (NSInteger)floor(at * n)));
  if (i == _last || !n) return;
  _last = i;
  _picked(i);
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { _last = -1; self.backgroundColor = _touched ?: _rest ?: UIColor.clearColor; [self pick:t]; return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [self pick:t]; return YES; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { self.backgroundColor = _rest ?: UIColor.clearColor; }
- (void)cancelTrackingWithEvent:(UIEvent *)e { self.backgroundColor = _rest ?: UIColor.clearColor; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return @"Section index"; }
@end

@interface UITableView () <UIGestureRecognizerDelegate, SIMSelectsMany>
@end
@implementation UITableView { BOOL _simCleared;
  SIMSelectionPan *_many;
  UIContextMenuInteraction *_held;
  NSIndexPath *_heldRow;
  NSMutableArray<SIMSection *> *_sections;  // nil: not loaded
  NSMutableDictionary<NSIndexPath *, UITableViewCell *> *_cells;
  NSMutableDictionary<NSString *, NSMutableArray *> *_spare, *_spareHeaders;
  NSMutableArray<UIView *> *_leaving;
  BOOL _reloading;
  NSMutableDictionary<NSString *, Class> *_classes, *_headerClasses;
  NSMutableSet<NSIndexPath *> *_selected;
  NSIndexPath *_pressed;
  CGFloat _width;
  int _nesting;
  NSMutableSet *_del, *_ins, *_reload; NSMutableIndexSet *_delS, *_insS, *_reloadS; NSMutableArray<NSArray<NSIndexPath *> *> *_moves;
  BOOL _updating, _instant, _placing, _late;
  SIMSwipeController *_swipe;
  UITableViewIndex *_index;
  NSMutableSet<NSIndexPath *> *_ahead; CGFloat _lastTop; BOOL _upward;  // rows told to the prefetcher
  UITableViewCell *_again;  // being filled again in place
  BOOL _hasInset;
  NSMutableDictionary<NSNumber *, NSNumber *> *_movesS;
  UITableViewCell *_drag; NSIndexPath *_dragFrom, *_dragTo; CGFloat _dragGrip, _dragAt, _dragLast; BOOL _gapOnly;  // the row being moved
}
@dynamic delegate;
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f style:UITableViewStylePlain]; }
- (instancetype)initWithFrame:(CGRect)f style:(UITableViewStyle)s {
  if ((self = [super initWithFrame:f])) {
    _style = s;
    _cells = [NSMutableDictionary new]; _spare = [NSMutableDictionary new]; _spareHeaders = [NSMutableDictionary new];
    _classes = [NSMutableDictionary new]; _headerClasses = [NSMutableDictionary new]; _selected = [NSMutableSet new];
    _rowHeight = _estimatedRowHeight = _sectionHeaderHeight = _sectionFooterHeight = _sectionHeaderTopPadding = UITableViewAutomaticDimension;
    _separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    _allowsSelection = _prefetchingEnabled = _insetsContentViewsToSafeArea = YES;
    _estimatedSectionHeaderHeight = _estimatedSectionFooterHeight = _fillerRowHeight = UITableViewAutomaticDimension;
    _selfSizingInvalidation = UITableViewSelfSizingInvalidationEnabled;
    [self addGestureRecognizer:_many = [[SIMSelectionPan alloc] initWithList:self]];
    _ahead = [NSMutableSet new]; _lastTop = -CGFLOAT_MAX;
    self.alwaysBounceVertical = YES;
    self.backgroundColor = s == UITableViewStylePlain ? UIColor.systemBackgroundColor : UIColor.systemGroupedBackgroundColor;
    _swipe = [[SIMSwipeController alloc] initWithOwner:(id)self];
  }
  return self;
}
// In a column over the page the list has no background of its own.
- (void)simColumnChanged {
  UIColor *own = _style == UITableViewStylePlain ? UIColor.systemBackgroundColor : UIColor.systemGroupedBackgroundColor;
  if (SIMInFloatingColumn(self)) { if ([self.backgroundColor isEqual:own]) { self.backgroundColor = nil; _simCleared = YES; [self simReloadData]; } }
  else if (_simCleared) { _simCleared = NO; if (!self.backgroundColor) self.backgroundColor = own; [self simReloadData]; }
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(initWithFrame:style:);
  self = ((id(*)(id, SEL, CGRect, UITableViewStyle))SIMSystemMethod(self, s))(self, s, SIMNibFrame(coder), [SIMNibCreationValue(coder, @"style") integerValue]);
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)setSeparatorInset:(UIEdgeInsets)i { _separatorInset = i; _hasInset = YES; for (UITableViewCell *c in _cells.allValues) [c setNeedsLayout]; }
- (NSValue *)simSeparatorInset { return _hasInset ? [NSValue valueWithUIEdgeInsets:_separatorInset] : nil; }
- (UIColor *)separatorColor { return _separatorColor ?: UIColor.separatorColor; }
- (void)setDataSource:(id<UITableViewDataSource>)d { _dataSource = d; [self simReloadData]; }
- (void)setDelegate:(id<UITableViewDelegate>)d {
  [super setDelegate:d];
  if (!_held && [d respondsToSelector:@selector(tableView:contextMenuConfigurationForRowAtIndexPath:point:)]) [self addInteraction:_held = [[UIContextMenuInteraction alloc] initWithDelegate:(id)self]];
  [self simReloadData];
}
- (UIContextMenuInteraction *)contextMenuInteraction { return _held; }
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  id<UITableViewDelegate> d = self.simAsked;
  _heldRow = [self indexPathForRowAtPoint:p];
  return _heldRow && [d respondsToSelector:@selector(tableView:contextMenuConfigurationForRowAtIndexPath:point:)] ? [d tableView:self contextMenuConfigurationForRowAtIndexPath:_heldRow point:p] : nil;
}
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c highlightPreviewForItemWithIdentifier:(id)n {
  id<UITableViewDelegate> d = self.simAsked;
  UITargetedPreview *p = [d respondsToSelector:@selector(tableView:previewForHighlightingContextMenuWithConfiguration:)] ? [d tableView:self previewForHighlightingContextMenuWithConfiguration:c] : nil;
  UIView *cell = [self cellForRowAtIndexPath:_heldRow];
  return p ?: cell ? [[UITargetedPreview alloc] initWithView:cell] : nil;
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UITableViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(tableView:willDisplayContextMenuWithConfiguration:animator:)]) [d tableView:self willDisplayContextMenuWithConfiguration:c animator:a];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UITableViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(tableView:willEndContextMenuInteractionWithConfiguration:animator:)]) [d tableView:self willEndContextMenuInteractionWithConfiguration:c animator:a];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)c animator:(id)a {
  id<UITableViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(tableView:willPerformPreviewActionForMenuWithConfiguration:animator:)]) [d tableView:self willPerformPreviewActionForMenuWithConfiguration:c animator:a];
}
- (void)setRowHeight:(CGFloat)h { _rowHeight = h; [self simReloadData]; }
- (void)setTableHeaderView:(UIView *)v { [_tableHeaderView removeFromSuperview]; _tableHeaderView = v; if (v) [self addSubview:v]; [self simPosition]; [self setNeedsLayout]; }
- (void)setTableFooterView:(UIView *)v { [_tableFooterView removeFromSuperview]; _tableFooterView = v; if (v) [self addSubview:v]; [self simPosition]; [self setNeedsLayout]; }
- (void)setBackgroundView:(UIView *)v { [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) [self insertSubview:v atIndex:0]; [self setNeedsLayout]; }

#pragma mark Reuse
- (void)registerClass:(Class)c forCellReuseIdentifier:(NSString *)i { _classes[i] = c; }
- (void)registerNib:(UINib *)n forCellReuseIdentifier:(NSString *)i { _classes[i] = (id)n; }
- (void)registerClass:(Class)c forHeaderFooterViewReuseIdentifier:(NSString *)i { _headerClasses[i] = c; }
- (void)registerNib:(UINib *)n forHeaderFooterViewReuseIdentifier:(NSString *)i { _headerClasses[i] = (id)n; }
- (UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)i {
  UITableViewCell *c = [self simDequeue:i];
  if (SIMIsPad() || Narrow(self.bounds.size.width)) c.simTextMargin = self.simCellMargin;  // before the app asks for the usual look
  return c;
}
- (UITableViewCell *)simDequeue:(NSString *)i {
  if (_again && [_again.reuseIdentifier isEqual:i]) { UITableViewCell *a = _again; _again = nil; return a; }
  UITableViewCell *c = _spare[i].lastObject;
  if (c) { [_spare[i] removeLastObject]; [c prepareForReuse]; [c setNeedsLayout]; [c.contentView setNeedsLayout];  // apps may have moved what constraints place
    if (_leaving) [self simTakeBack:c]; return c; }
  if ([_classes[i] isKindOfClass:[UINib class]]) {
    for (UITableViewCell *made in [(UINib *)_classes[i] instantiateWithOwner:nil options:nil]) if ([made isKindOfClass:[UITableViewCell class]]) { made.simReuse = i; return made; }
    [NSException raise:NSInternalInconsistencyException format:@"The nib registered for %@ must hold one table view cell", i];
  }
  return _classes[i] ? [[_classes[i] alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:i] : nil;
}
- (UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)i forIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [self dequeueReusableCellWithIdentifier:i];
  if (!c) [NSException raise:NSInternalInconsistencyException format:@"unable to dequeue a cell with identifier %@ - must register a nib or a class for the identifier or connect a prototype cell in a storyboard", i];
  return c;
}
- (UITableViewHeaderFooterView *)dequeueReusableHeaderFooterViewWithIdentifier:(NSString *)i {
  UITableViewHeaderFooterView *v = _spareHeaders[i].lastObject;
  if (v) { [_spareHeaders[i] removeLastObject]; [v prepareForReuse]; if (_leaving) [self simTakeBack:v]; return v; }
  if ([_headerClasses[i] isKindOfClass:[UINib class]]) {
    for (UITableViewHeaderFooterView *made in [(UINib *)_headerClasses[i] instantiateWithOwner:nil options:nil]) if ([made isKindOfClass:[UITableViewHeaderFooterView class]]) { made.simReuse = i; return made; }
    [NSException raise:NSInternalInconsistencyException format:@"The nib registered for %@ must hold one header or footer view", i];
  }
  return _headerClasses[i] ? [[_headerClasses[i] alloc] initWithReuseIdentifier:i] : nil;
}
// As on iOS, what reloadData throws out stays in the view until the next layout, so that code which runs right after it still finds the old
// rows among the subviews (SkeletonView clears its placeholders from them). Cells hear prepareForReuse while they are still there.
// Measured on iOS 18.0 and 27.2.
- (void)simLeave:(UIView *)v { if (_reloading) [_leaving addObject:v]; else [v removeFromSuperview]; }
- (void)simTakeBack:(UIView *)v { [_leaving removeObjectIdenticalTo:v]; [v removeFromSuperview]; }
- (void)simSendAway { for (UIView *v in _leaving) [v removeFromSuperview]; _leaving = nil; }
- (void)simRecycle:(UITableViewCell *)c at:(NSIndexPath *)p {
  [self simLeave:c];
  [_swipe forget:c];
  if (c.reuseIdentifier) {
    if (!_spare[c.reuseIdentifier]) _spare[c.reuseIdentifier] = [NSMutableArray new];
    [_spare[c.reuseIdentifier] addObject:c];
  }
  if (p && [self.simAsked respondsToSelector:@selector(tableView:didEndDisplayingCell:forRowAtIndexPath:)]) [self.simAsked tableView:self didEndDisplayingCell:c forRowAtIndexPath:p];
}
- (void)simRecycleHeader:(UIView *)v {
  if (v) [self simLeave:v];
  NSString *i = [v isKindOfClass:[UITableViewHeaderFooterView class]] ? ((UITableViewHeaderFooterView *)v).reuseIdentifier : nil;
  if (!i) return;
  if (!_spareHeaders[i]) _spareHeaders[i] = [NSMutableArray new];
  [_spareHeaders[i] addObject:v];
}

#pragma mark Data
- (BOOL)simGrouped { return _style != UITableViewStylePlain; }
// The parts of the screen beside the content of a phone on its side: rows run under them, and inset groups stop before them.
- (UIEdgeInsets)simEdges {
  UIEdgeInsets s = self.safeAreaInsets, a = self.adjustedContentInset;
  return _insetsContentViewsToSafeArea ? UIEdgeInsetsMake(0, MAX(0, s.left - a.left), 0, MAX(0, s.right - a.right)) : UIEdgeInsetsZero;
}
- (void)setInsetsContentViewsToSafeArea:(BOOL)i { _insetsContentViewsToSafeArea = i; [self setNeedsLayout]; }
// On iOS 18 what is at most 320 wide has smaller margins, as the small window of old apps (measured with SwiftUI's lists).
static BOOL Narrow(CGFloat w) { return SIMSystemVersion() < 26 && !SIMIsPad() && w > 0 && w <= 320; }
- (BOOL)simSmallMargins { return _style == UITableViewStyleInsetGrouped || SIMIsPad() || Narrow(self.bounds.size.width); }
// Inside rows. In an iPad's narrow columns and cards it is smaller.
- (CGFloat)simCellMargin { if (Narrow(self.simRowWidth)) return 16; if (SIMIsPad() && SIMSystemVersion() >= 26) { UIEdgeInsets e = self.simEdges; return self.bounds.size.width - e.left - e.right < 414 ? 16 : 20; } return SIMSystemVersion() >= 26 ? (_style == UITableViewStyleInsetGrouped ? 20 : 16) : SIMIsPad() && (_style == UITableViewStyleInsetGrouped || self.bounds.size.width < 414) ? 16 : 20; }
- (CGFloat)simRowWidth { UIEdgeInsets e = self.simEdges; return MAX(0, self.bounds.size.width - e.left - e.right - 2 * self.simSide); }
- (CGFloat)simSide { return _style != UITableViewStyleInsetGrouped ? 0 : SIMSystemVersion() < 26 ? (Narrow(self.bounds.size.width) ? 16 : 20) : SIMSideMargin(self.bounds.size.width); }
// On iOS 18 headers and footers of inset groups run the whole width.
- (CGFloat)simTitleSide { return SIMSystemVersion() < 26 ? 0 : self.simSide; }
- (void)reloadData { [self simReloadData]; }
// What UIKit calls by itself: subclasses of apps that override reloadData and set a data source there would loop.
- (void)simReloadData {
  _simPlaceholders = nil;
  _reloading = self.window != nil;
  if (!_leaving) _leaving = [NSMutableArray new];
  for (NSIndexPath *p in _cells.allKeys) [self simRecycle:_cells[p] at:p];
  [_cells removeAllObjects];
  for (SIMSection *s in _sections) { [self simRecycleHeader:s->headerView]; [self simRecycleHeader:s->footerView]; }
  _reloading = NO;
  _sections = nil;
  [_ahead removeAllObjects];
  [_selected removeAllObjects];
  _pressed = nil;
  [self setNeedsLayout];
}
- (void)simTextSizeChanged { [super simTextSizeChanged]; [self simReloadData]; }
- (NSInteger)simAskSections {
  id<UITableViewDataSource> d = self.simSource;
  return !d ? 0 : [d respondsToSelector:@selector(numberOfSectionsInTableView:)] ? [d numberOfSectionsInTableView:self] : 1;
}
- (CGFloat)simEstimate:(NSIndexPath *)p {
  id<UITableViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(tableView:estimatedHeightForRowAtIndexPath:)]) return [d tableView:self estimatedHeightForRowAtIndexPath:p];
  return _estimatedRowHeight > 0 ? _estimatedRowHeight : SIMSystemVersion() >= 26 ? 53 : 44 + 1.0 / 3;
}
- (void)simFillHeight:(SIMSection *)s row:(NSInteger)r section:(NSInteger)n {
  id<UITableViewDelegate> d = self.simAsked;
  CGFloat h = [d respondsToSelector:@selector(tableView:heightForRowAtIndexPath:)] ? [d tableView:self heightForRowAtIndexPath:IP(r, n)] : _rowHeight;
  s->measured[r] = h >= 0;
  s->height[r] = h >= 0 ? h : [self simEstimate:IP(r, n)];
}
- (void)simLoad {
  if (_sections) return;
  _sections = [NSMutableArray new];
  NSInteger n = [self simAskSections];
  for (NSInteger i = 0; i < n; i++) {
    SIMSection *s = [SIMSection new];
    [s resize:[self.simSource tableView:self numberOfRowsInSection:i]];
    for (NSInteger r = 0; r < s->count; r++) [self simFillHeight:s row:r section:i];
    [_sections addObject:s];
  }
  [self simLoadTitles];
  [self reloadSectionIndexTitles];
  [self simPosition];
  [self simStayInside];  // the new content may be shorter
}
// Headers and footers are made for every section at once.
- (UIView *)simTitle:(NSInteger)i footer:(BOOL)foot height:(CGFloat *)out {
  id<UITableViewDelegate> d = self.simAsked;
  id<UITableViewDataSource> ds = self.simSource;
  UIView *v = nil;
  if (!foot && [d respondsToSelector:@selector(tableView:viewForHeaderInSection:)]) v = [d tableView:self viewForHeaderInSection:i];
  if (foot && [d respondsToSelector:@selector(tableView:viewForFooterInSection:)]) v = [d tableView:self viewForFooterInSection:i];
  BOOL made = NO;
  if (!v) {
    NSString *t = nil;
    if (!foot && [ds respondsToSelector:@selector(tableView:titleForHeaderInSection:)]) t = [ds tableView:self titleForHeaderInSection:i];
    if (foot && [ds respondsToSelector:@selector(tableView:titleForFooterInSection:)]) t = [ds tableView:self titleForFooterInSection:i];
    if (t) {
      UITableViewHeaderFooterView *h = [[UITableViewHeaderFooterView alloc] initWithReuseIdentifier:nil];
      h.simGrouped = self.simGrouped;
      // On iOS 18 titles start where the text of the rows does.
      if (self.simSmallMargins || (self.simGrouped && SIMSystemVersion() < 26)) h.simTextMargin = self.simCellMargin + self.simSide - self.simTitleSide;
      // On iOS 27.2 a title beside a sidebar has no margin at all, unlike the rows below it.
      if (SIMIsPad() && SIMSystemVersion() >= 26 && _style == UITableViewStylePlain && self.simEdges.left + self.simEdges.right > 0) h.simTextMargin = 0;
      UIListContentConfiguration *c = foot && self.simGrouped ? [UIListContentConfiguration groupedFooterConfiguration] : h.defaultContentConfiguration;
      if (foot && self.simGrouped) c.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(8, 16, 8, 16);
      c.text = !foot && self.simGrouped && SIMSystemVersion() < 26 ? t.uppercaseString : t;
      if (foot && h.simTextMargin > 0) { NSDirectionalEdgeInsets m = c.directionalLayoutMargins; m.leading = m.trailing = h.simTextMargin; c.directionalLayoutMargins = m; }
      // Measured on iOS 18.0, and on an iPad with iOS 27.2: the first title is 17.33 points lower, except under a large title.
      if (!foot && i == 0 && self.simGrouped && (SIMSystemVersion() < 26 || SIMIsPad()) && self.simViewController.navigationController.simLargeHeight <= 0) { NSDirectionalEdgeInsets m = c.directionalLayoutMargins; m.top += 52 / 3.0; c.directionalLayoutMargins = m; }
      h.contentConfiguration = c;
      v = h; made = YES;
    }
  }
  CGFloat h = foot ? _sectionFooterHeight : _sectionHeaderHeight;
  if (!foot && [d respondsToSelector:@selector(tableView:heightForHeaderInSection:)]) h = [d tableView:self heightForHeaderInSection:i];
  if (foot && [d respondsToSelector:@selector(tableView:heightForFooterInSection:)]) h = [d tableView:self heightForFooterInSection:i];
  // Storyboards give every table heights for its titles: 28 in plain ones, where sections without a title still have none, and 10 or 18 in grouped ones,
  // whose titles take the place that they need.
  BOOL own = foot ? ![d respondsToSelector:@selector(tableView:heightForFooterInSection:)] : ![d respondsToSelector:@selector(tableView:heightForHeaderInSection:)];
  if (own && h > 0 && !v && !self.simGrouped) h = 0;
  CGFloat least = own && h > 0 && v && self.simGrouped && made ? h : 0;
  if (h < 0 || least > 0) {
    UIEdgeInsets edges = self.simEdges;
    CGFloat w = MAX(0, self.bounds.size.width - edges.left - edges.right - 2 * self.simTitleSide);
    if ([v isKindOfClass:[UITableViewHeaderFooterView class]]) h = [(UITableViewHeaderFooterView *)v simHeightForWidth:w];
    else if (v) h = v.bounds.size.height > 0 ? v.bounds.size.height : [v systemLayoutSizeFittingSize:CGSizeMake(w, 0) withHorizontalFittingPriority:1000 verticalFittingPriority:50].height;
    else if (!foot && i == 0 && self.simGrouped) {
      // Measured on iOS 18.0: right under a large title, a table that never has headers starts at once.
      UIViewController *c = self.simViewController;
      SEL title = @selector(tableView:titleForHeaderInSection:);
      BOOL own = [ds isKindOfClass:[UITableViewController class]] && !_simStaticSections && [(NSObject *)ds methodForSelector:title] == [UITableViewController instanceMethodForSelector:title];
      BOOL asks = ([ds respondsToSelector:title] && !own) || [d respondsToSelector:@selector(tableView:viewForHeaderInSection:)];
      h = !asks && c.navigationController.simLargeHeight > 0 ? 0 : 35;
    } else h = self.simGrouped ? 17.5 : 0;
    if (v && made && self.simGrouped && SIMIsPad() && SIMSystemVersion() < 26) { CGFloat k = UIScreen.mainScreen.scale; h = floor(h * k + 0.01) / k; }  // 38 points on an iPad too
    else if (v) h = SIMCeilToPixel(h);
    h = MAX(h, least);
  }
  *out = h;
  return v;
}
- (void)simLoadTitles {
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    if (s->titlesLoaded) continue;
    s->titlesLoaded = YES;
    s->headerView = [self simTitle:i footer:NO height:&s->header];
    s->footerView = [self simTitle:i footer:YES height:&s->footer];
    s->pad = !self.simGrouped && s->headerView ? (_sectionHeaderTopPadding >= 0 ? _sectionHeaderTopPadding : 22) : 0;
  }
}
- (void)simPosition {
  if (!_sections) return;
  CGFloat y = _tableHeaderView.frame.size.height;
  for (SIMSection *s in _sections) {
    s->y = y;
    y += s->pad + s->header;
    if (self.simGrouped) { CGFloat k = UIScreen.mainScreen.scale; y = floor(y * k + 1e-6) / k; }  // rows start on a pixel
    for (NSInteger r = 0; r < s->count; r++) { s->rowY[r] = y; y += s->height[r]; }
    y += s->footer;
    s->end = y;
  }
  if (self.simGrouped && SIMSystemVersion() >= 26) y += 20;  // measured on iOS 27.2 with test app 04
  y += _tableFooterView.frame.size.height;
  CGSize z = CGSizeMake(self.bounds.size.width, y);
  if (!CGSizeEqualToSize(z, self.contentSize)) self.contentSize = z;
}

#pragma mark Index
- (void)reloadSectionIndexTitles {
  id<UITableViewDataSource> d = self.simSource;
  NSInteger rows = 0;
  for (SIMSection *s in _sections) rows += s->count;
  NSArray *t = _style == UITableViewStylePlain && rows >= _sectionIndexMinimumDisplayRowCount && [d respondsToSelector:@selector(sectionIndexTitlesForTableView:)] ? [d sectionIndexTitlesForTableView:self] : nil;
  if (!t.count) { [_index removeFromSuperview]; _index = nil; }
  else {
    if (!_index) {
      _index = [[UITableViewIndex alloc] initWithFrame:CGRectZero];
      _index.layer.zPosition = 3;
      __weak UITableView *me = self;
      _index.picked = ^(NSInteger i) { [me simIndexPicked:i]; };
      [self addSubview:_index];
    }
    _index.titles = t;
    [self simColorIndex];
  }
  for (UITableViewCell *c in _cells.allValues) c.simEndRoom = _index ? kIndexWidth : 0;
  [self setNeedsLayout];
}
- (void)simColorIndex { _index.tintColor = _sectionIndexColor; _index.rest = _sectionIndexBackgroundColor; _index.touched = _sectionIndexTrackingBackgroundColor; [_index remake]; }
- (void)setSectionIndexColor:(UIColor *)c { _sectionIndexColor = c; [self simColorIndex]; }
- (void)setSectionIndexBackgroundColor:(UIColor *)c { _sectionIndexBackgroundColor = c; [self simColorIndex]; }
- (void)setSectionIndexTrackingBackgroundColor:(UIColor *)c { _sectionIndexTrackingBackgroundColor = c; [self simColorIndex]; }
- (void)setSectionIndexMinimumDisplayRowCount:(NSInteger)n { _sectionIndexMinimumDisplayRowCount = n; if (_sections) [self reloadSectionIndexTitles]; }
- (void)simIndexPicked:(NSInteger)i {
  id<UITableViewDataSource> d = self.simSource;
  NSInteger s = [d respondsToSelector:@selector(tableView:sectionForSectionIndexTitle:atIndex:)] ? [d tableView:self sectionForSectionIndexTitle:_index.titles[i] atIndex:i] : i;
  if (s < 0 || s >= (NSInteger)_sections.count) return;
  UIEdgeInsets e = self.adjustedContentInset;
  CGFloat most = MAX(-e.top, self.contentSize.height + e.bottom - self.bounds.size.height);
  [self setContentOffset:CGPointMake(self.contentOffset.x, MAX(-e.top, MIN(most, _sections[s]->y + _sections[s]->pad - e.top))) animated:NO];
}

#pragma mark Prefetching
- (void)setPrefetchDataSource:(id<UITableViewDataSourcePrefetching>)p { _prefetchDataSource = p; [_ahead removeAllObjects]; [self setNeedsLayout]; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simColumnChanged]; if (_prefetchDataSource) [self setNeedsLayout]; }
// Tells about the rows in the next screenful, on the side the table is moving to.
- (void)simPrefetch {
  id<UITableViewDataSourcePrefetching> d = _prefetchDataSource;
  if (!d || !_prefetchingEnabled || !self.window) return;
  CGRect v = self.bounds;
  if (v.origin.y != _lastTop) _upward = v.origin.y < _lastTop;
  _lastTop = v.origin.y;
  CGRect next = CGRectOffset(v, 0, _upward ? -v.size.height : v.size.height);
  NSMutableArray *fresh = [NSMutableArray new], *gone = [NSMutableArray new];
  NSMutableSet *now = [NSMutableSet new];
  for (NSIndexPath *p in [self indexPathsForRowsInRect:next]) if (!_cells[p]) { [now addObject:p]; if (![_ahead containsObject:p]) [fresh addObject:p]; }
  for (NSIndexPath *p in _ahead) if (![now containsObject:p] && !_cells[p]) [gone addObject:p];
  _ahead = now;
  if (_upward) fresh = [[fresh.reverseObjectEnumerator allObjects] mutableCopy];
  if (gone.count && [d respondsToSelector:@selector(tableView:cancelPrefetchingForRowsAtIndexPaths:)]) [d tableView:self cancelPrefetchingForRowsAtIndexPaths:[gone sortedArrayUsingSelector:@selector(compare:)]];
  if (fresh.count) [d tableView:self prefetchRowsAtIndexPaths:fresh];
}

#pragma mark Layout
- (CGRect)simRowRect:(SIMSection *)s row:(NSInteger)r {
  if (_style != UITableViewStyleInsetGrouped) return CGRectMake(0, s->rowY[r], self.bounds.size.width, s->height[r]);
  return CGRectMake(self.simSide + self.simEdges.left, s->rowY[r], self.simRowWidth, s->height[r]);
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUITableView]; }]; }
- (void)simPlaceUITableView {
  [super layoutSubviews];
  [self simPlaceRows];
  if (!_placing) [self simSendAway];  // a cell that is being made ready can lay out its list again
}
- (void)simPlaceRows {
  if (self.bounds.size.width <= 0) return;
  CGFloat width = self.simRowWidth;
  if (_width != width) {
    BOOL first = _width == 0;
    _width = width;
    if (!first) {
      // A storyboard's table is often 320 wide before it gets its place.
      if (!SIMIsPad() && SIMSystemVersion() < 26) {
        for (UITableViewCell *c in _cells.allValues) c.simTextMargin = self.simCellMargin;
        for (SIMSection *s in _sections) for (id h in s->footerView ? @[ s->headerView ?: NSNull.null, s->footerView ] : s->headerView ? @[ s->headerView ] : @[])
          if ([h isKindOfClass:[UITableViewHeaderFooterView class]] && ((UITableViewHeaderFooterView *)h).simTextMargin > 0) ((UITableViewHeaderFooterView *)h).simTextMargin = self.simCellMargin + self.simSide - self.simTitleSide;
      }
      [self simRemeasure];
    }
  }
  [self simLoad];
  if (_updating) { [self simPlace]; return; }
  // Scrolling and new rows move at once, even inside someone else's animation.
  if (SIMAnimationState.current) { [self simPlace]; return; }
  [UIView performWithoutAnimation:^{ [self simPlace]; }];
  [self simPrefetch];
}
- (void)simRemeasure {
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    for (NSInteger r = 0; r < s->count; r++) [self simFillHeight:s row:r section:i];
  }
  [self simPosition];
}
// As on iOS, the app's code for a cell runs outside of any animation, also in a list that grows inside one.
- (UITableViewCell *)simMakeCell:(NSIndexPath *)p {
  __block UITableViewCell *c;
  [UIView performWithoutAnimation:^{ c = [self simPrepareCell:p]; }];
  return c;
}
- (UITableViewCell *)simPrepareCell:(NSIndexPath *)p {
  UITableViewCell *c = [self.simSource tableView:self cellForRowAtIndexPath:p];
  if (!c) [NSException raise:NSInternalInconsistencyException format:@"UITableView (%@) failed to obtain a cell from its dataSource (%@)", self, self.simSource];
  c.simTable = self;
  c.simEndRoom = _index ? kIndexWidth : 0;
  if ([self.simAsked respondsToSelector:@selector(tableView:indentationLevelForRowAtIndexPath:)]) c.indentationLevel = [self.simAsked tableView:self indentationLevelForRowAtIndexPath:p];
  if (_editing) [self simEditCell:c at:p animated:NO];
  if (self.simSmallMargins) c.simTextMargin = self.simCellMargin;
  if (_simCleared && [c.backgroundColor isEqual:UIColor.systemBackgroundColor]) c.backgroundColor = nil;
  if (_style != UITableViewStylePlain && [c.backgroundColor isEqual:UIColor.systemBackgroundColor]) c.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
  [c setSelected:[_selected containsObject:p] animated:NO];
  return c;
}
- (void)simEachRowElsewhere:(void (^)(UITableViewCell *, CGRect))block {
  if (_updating || _placing || _drag || !self.simSource) return;
  [self layoutIfNeeded];
  NSInteger left = 1000;
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    for (NSInteger r = 0; r < s->count && left > 0; r++) {
      NSIndexPath *p = IP(r, i);
      if (_cells[p]) continue;
      left--;
      [UIView performWithoutAnimation:^{
        UITableViewCell *c = [self simMakeCell:p];
        CGRect f = [self simRowRect:s row:r];
        c.simEdges = _style == UITableViewStyleInsetGrouped ? UIEdgeInsetsZero : self.simEdges;
        c.frame = (CGRect){CGPointZero, f.size};
        [self simStyle:c row:r of:s];
        [c layoutIfNeeded];
        if (!c.superview) block(c, f);
        // A static table has the same cell for a row each time.
        if (c.reuseIdentifier && !_cells[p] && !self.simStaticSections) [self simRecycle:c at:nil];
      }];
    }
  }
}
// Laying out a new cell can come back here through the table; once is enough.
- (void)simPlace {
  if (_placing) return;
  _placing = YES;
  @try { [self simPlaceNow]; } @finally { _placing = NO; }
}
- (void)simPlaceNow {
  CGRect v = self.bounds;
  CGFloat top = CGRectGetMinY(v), bottom = CGRectGetMaxY(v);
  _backgroundView.frame = v;
  if (_tableHeaderView) { CGRect f = _tableHeaderView.frame; f.origin = CGPointZero; f.size.width = v.size.width; _tableHeaderView.frame = f; }
  NSMutableSet *keep = [NSMutableSet new];
  id<UITableViewDelegate> d = self.simAsked;
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    if (s->end < top) continue;
    if (s->y > bottom) break;
    // Binary search for the first visible row.
    NSInteger lo = 0, hi = s->count;
    while (lo < hi) { NSInteger m = (lo + hi) / 2; if (s->rowY[m] + s->height[m] <= top) lo = m + 1; else hi = m; }
    for (NSInteger r = lo; r < s->count && s->rowY[r] < bottom; r++) {
      NSIndexPath *p = IP(r, i);
      UITableViewCell *c = _cells[p];
      BOOL fresh = !c;
      if (fresh) { c = [self simMakeCell:p]; _cells[p] = c; }
      c.simEdges = _style == UITableViewStyleInsetGrouped ? UIEdgeInsetsZero : self.simEdges;
      if (!s->measured[r]) {
        s->measured[r] = YES;
        CGFloat h = [c simHeightForWidth:self.simRowWidth];
        if (h != s->height[r]) { s->height[r] = h; [self simPosition]; }
      }
      [keep addObject:p];
      CGRect f = [self simRowRect:s row:r];
      if (_drag) f.origin.y += [self simShiftOf:p];
      if (c == _drag) continue;
      if (fresh) [UIView performWithoutAnimation:^{ c.frame = f; [self simStyle:c row:r of:s]; }];
      else { c.frame = f; [self simStyle:c row:r of:s]; }
      if (fresh) {
        if (d && [d respondsToSelector:@selector(tableView:willDisplayCell:forRowAtIndexPath:)]) [d tableView:self willDisplayCell:c forRowAtIndexPath:p];
        [self insertSubview:c atIndex:_backgroundView ? 1 : 0];
        if (_updating) {
          [UIView performWithoutAnimation:^{ c.alpha = 0; [c layoutIfNeeded]; }];
          c.alpha = 1;
        }
      }
    }
  }
  for (NSIndexPath *p in _cells.allKeys)
    if (![keep containsObject:p] && _cells[p] != _drag) { UITableViewCell *c = _cells[p]; [_cells removeObjectForKey:p]; [self simRecycle:c at:p]; }
  CGFloat stick = top + self.adjustedContentInset.top;
  NSInteger number = -1;
  for (SIMSection *s in _sections) {
    number++;
    BOOL on = s->end >= top && s->y <= bottom;
    for (int k = 0; k < 2; k++) {
      UIView *h = k ? s->footerView : s->headerView;
      if (!h) continue;
      if (!on) {
        if (!h.superview) continue;
        [h removeFromSuperview];
        if (!k && [d respondsToSelector:@selector(tableView:didEndDisplayingHeaderView:forSection:)]) [d tableView:self didEndDisplayingHeaderView:h forSection:number];
        if (k && [d respondsToSelector:@selector(tableView:didEndDisplayingFooterView:forSection:)]) [d tableView:self didEndDisplayingFooterView:h forSection:number];
        continue;
      }
      CGFloat hh = k ? s->footer : s->header, y = k ? s->end - hh : s->y + s->pad;
      if (self.simGrouped) { CGFloat z = UIScreen.mainScreen.scale; y = floor(y * z + 1e-6) / z; }
      if (_drag) {
        NSInteger n = (NSInteger)[_sections indexOfObjectIdenticalTo:s], a = _dragFrom.section, z = _dragTo.section;
        CGFloat dh = _drag.bounds.size.height;
        if (k ? a <= n && n < z : a < n && n <= z) y -= dh;
        if (k ? z <= n && n < a : z < n && n <= a) y += dh;
      }
      BOOL stuck = NO;
      if (!k && !self.simGrouped && y < stick) { y = MIN(stick, s->end - hh); stuck = YES; }  // plain headers stay in view
      else if (!k && !self.simGrouped && y == stick && stick > 0.5) stuck = YES;
      CGFloat hx = self.simTitleSide;
      CGRect f = CGRectMake(hx, y, v.size.width - 2 * hx, hh);
      BOOL fresh = h.superview != self;
      if (fresh) {
        [UIView performWithoutAnimation:^{ h.frame = f; }];
        if (!k && [d respondsToSelector:@selector(tableView:willDisplayHeaderView:forSection:)]) [d tableView:self willDisplayHeaderView:h forSection:number];
        if (k && [d respondsToSelector:@selector(tableView:willDisplayFooterView:forSection:)]) [d tableView:self willDisplayFooterView:h forSection:number];
        [self addSubview:h];
      } else h.frame = f;
      if ([h isKindOfClass:[UITableViewHeaderFooterView class]]) ((UITableViewHeaderFooterView *)h).simEdges = self.simEdges;
      if ([h isKindOfClass:[UITableViewHeaderFooterView class]] && !self.simGrouped && !h.layer.zPosition) h.layer.zPosition = 1;
      if (!self.simGrouped && SIMSystemVersion() < 26 && [h isKindOfClass:[UITableViewHeaderFooterView class]]) [self simBackHeader:h stuck:stuck];
    }
  }
  if (_index) {
    UIEdgeInsets e = self.adjustedContentInset;
    CGRect f = CGRectMake(CGRectGetMaxX(v) - kIndexWidth - self.safeAreaInsets.right, top + e.top, kIndexWidth, MAX(0, v.size.height - e.top - e.bottom - (SIMSystemVersion() < 26 && self.safeAreaInsets.bottom > 0 ? 100.0 / 3 : 0)));  // it ends above the safe area on iOS 18
    if (!CGRectEqualToRect(f, _index.frame)) [UIView performWithoutAnimation:^{ self->_index.frame = f; }];
  }
  if (_tableFooterView) {
    CGRect f = _tableFooterView.frame;
    f.origin = CGPointMake(0, _sections.lastObject ? _sections.lastObject->end : _tableHeaderView.frame.size.height);
    f.size.width = v.size.width;
    _tableFooterView.frame = f;
  }
}
- (void)simStyle:(UITableViewCell *)c row:(NSInteger)r of:(SIMSection *)s {
  BOOL last = r == s->count - 1, inset = _style == UITableViewStyleInsetGrouped;
  // iOS 18 also draws a line under each header of a plain table, and above its very first row.
  c.simTopSeparator = r == 0 && (s->headerView || s == _sections.firstObject) && !self.simGrouped && _separatorStyle != UITableViewCellSeparatorStyleNone && (SIMSystemVersion() < 26 || _simStartsWithLine);
  c.simSeparatorHidden = _separatorStyle == UITableViewCellSeparatorStyleNone || (inset && last);
  if (!inset) return;
  c.layer.cornerRadius = r == 0 || last ? (SIMSystemVersion() >= 26 ? 26 : 10) : 0;
  c.layer.cornerCurve = kCACornerCurveContinuous;
  c.layer.maskedCorners = (r == 0 ? kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner : 0) | (last ? kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner : 0);
}

// A header held at the top takes the bar's material.
- (void)simBackHeader:(UIView *)h stuck:(BOOL)on {
  SIMSetMaterial(h.layer, SR_MATERIAL_BAR, self.traitCollection, on);
}
- (NSString *)simAccessibilityRole { return @"scrollView"; }
#pragma mark Queries
- (NSInteger)numberOfSections { [self simLoad]; return (NSInteger)_sections.count; }
- (NSInteger)numberOfRowsInSection:(NSInteger)s { [self simLoad]; return _sections[s]->count; }
- (CGRect)rectForRowAtIndexPath:(NSIndexPath *)p {
  [self simLoad];
  if (p.section >= (NSInteger)_sections.count || p.row >= _sections[p.section]->count) return CGRectZero;
  return [self simRowRect:_sections[p.section] row:p.row];
}
- (CGRect)rectForSection:(NSInteger)i { [self simLoad]; SIMSection *s = _sections[i]; return CGRectMake(0, s->y, self.bounds.size.width, s->end - s->y); }
- (CGRect)rectForHeaderInSection:(NSInteger)i { [self simLoad]; SIMSection *s = _sections[i]; return CGRectMake(0, s->y + s->pad, self.bounds.size.width, s->header); }
- (CGRect)rectForFooterInSection:(NSInteger)i { [self simLoad]; SIMSection *s = _sections[i]; return CGRectMake(0, s->end - s->footer, self.bounds.size.width, s->footer); }
- (NSArray *)indexPathsForRowsInRect:(CGRect)q {
  [self simLoad];
  NSMutableArray *a = [NSMutableArray new];
  CGFloat top = CGRectGetMinY(q), bottom = CGRectGetMaxY(q);
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    if (s->end <= top) continue;
    if (s->y >= bottom) break;
    NSInteger lo = 0, hi = s->count;
    while (lo < hi) { NSInteger m = (lo + hi) / 2; if (s->rowY[m] + s->height[m] <= top) lo = m + 1; else hi = m; }
    for (NSInteger r = lo; r < s->count && s->rowY[r] < bottom; r++) [a addObject:IP(r, i)];
  }
  return a;
}
- (UITableViewHeaderFooterView *)footerViewForSection:(NSInteger)s {
  UIView *v = s >= 0 && s < (NSInteger)_sections.count ? _sections[s]->footerView : nil;
  return v.superview && [v isKindOfClass:[UITableViewHeaderFooterView class]] ? (UITableViewHeaderFooterView *)v : nil;  // others have it from their delegate
}
- (void)scrollToNearestSelectedRowAtScrollPosition:(UITableViewScrollPosition)at animated:(BOOL)a {
  CGFloat middle = CGRectGetMidY(self.bounds), best = CGFLOAT_MAX;
  NSIndexPath *to = nil;
  for (NSIndexPath *p in _selected) { CGFloat d = fabs(CGRectGetMidY([self rectForRowAtIndexPath:p]) - middle); if (d < best) { best = d; to = p; } }
  if (to) [self scrollToRowAtIndexPath:to atScrollPosition:at animated:a];
}
- (NSIndexPath *)indexPathForRowAtPoint:(CGPoint)q {
  [self simLoad];
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    for (NSInteger r = 0; q.y >= s->y && q.y < s->end && r < s->count; r++) if (q.y >= s->rowY[r] && q.y < s->rowY[r] + s->height[r]) return IP(r, i);
  }
  return nil;
}
- (NSIndexPath *)indexPathForCell:(UITableViewCell *)c { return [_cells allKeysForObject:c].firstObject; }
- (UITableViewCell *)cellForRowAtIndexPath:(NSIndexPath *)p { return _cells[p]; }
- (UITableViewHeaderFooterView *)headerViewForSection:(NSInteger)s {
  UIView *v = s >= 0 && s < (NSInteger)_sections.count ? _sections[s]->headerView : nil;
  return v.superview && [v isKindOfClass:[UITableViewHeaderFooterView class]] ? (UITableViewHeaderFooterView *)v : nil;  // others have it from their delegate
}
// After reloadData they are the new rows at once, unlike in a collection view (measured on iOS 18.0 and 27.2).
- (NSArray *)indexPathsForVisibleRows {
  if (_leaving && !_reloading && !_placing && !_updating && self.window) [self simPlaceUITableView];
  return [_cells.allKeys sortedArrayUsingSelector:@selector(compare:)];
}
- (NSArray *)visibleCells { NSMutableArray *a = [NSMutableArray new]; for (NSIndexPath *p in self.indexPathsForVisibleRows) [a addObject:_cells[p]]; return a; }
- (void)scrollToRowAtIndexPath:(NSIndexPath *)p atScrollPosition:(UITableViewScrollPosition)at animated:(BOOL)a {
  [self layoutIfNeeded];
  CGRect r = [self rectForRowAtIndexPath:p];
  if (at == UITableViewScrollPositionNone) { [self scrollRectToVisible:r animated:a]; return; }
  UIEdgeInsets i = self.adjustedContentInset;
  CGFloat view = self.bounds.size.height - i.top - i.bottom, y = r.origin.y - i.top;
  if (at == UITableViewScrollPositionMiddle) y -= (view - r.size.height) / 2;
  if (at == UITableViewScrollPositionBottom) y -= view - r.size.height;
  CGFloat most = MAX(-i.top, self.contentSize.height + i.bottom - self.bounds.size.height);
  [self setContentOffset:CGPointMake(self.contentOffset.x, MAX(-i.top, MIN(most, y))) animated:a];
}

#pragma mark Selection
- (NSArray *)indexPathsForSelectedRows { return _selected.count ? [_selected.allObjects sortedArrayUsingSelector:@selector(compare:)] : nil; }
- (NSIndexPath *)indexPathForSelectedRow { return self.indexPathsForSelectedRows.firstObject; }
- (void)selectRowAtIndexPath:(NSIndexPath *)p animated:(BOOL)a scrollPosition:(UITableViewScrollPosition)at {
  if (!self.simMulti || !p) for (NSIndexPath *o in [_selected copy]) if (![o isEqual:p]) [self deselectRowAtIndexPath:o animated:a];
  if (!p) return;
  [_selected addObject:p];
  [_cells[p] setSelected:YES animated:a];
  if (at != UITableViewScrollPositionNone) [self scrollToRowAtIndexPath:p atScrollPosition:at animated:a];
}
- (void)deselectRowAtIndexPath:(NSIndexPath *)p animated:(BOOL)a { [_selected removeObject:p]; [_cells[p] setSelected:NO animated:a]; }
- (BOOL)simMulti { return _editing ? _allowsMultipleSelectionDuringEditing : _allowsMultipleSelection; }
- (void)simCell:(UITableViewCell *)c touch:(UITouchPhase)phase {
  NSIndexPath *p = [self indexPathForCell:c];
  id<UITableViewDelegate> d = self.simAsked;
  if (phase == UITouchPhaseBegan) {
    _pressed = nil;
    if (_swipe.open) { [_swipe close]; return; }
    if (!p || !(_editing ? _allowsSelectionDuringEditing || _allowsMultipleSelectionDuringEditing : _allowsSelection)) return;
    if ([d respondsToSelector:@selector(tableView:shouldHighlightRowAtIndexPath:)] && ![d tableView:self shouldHighlightRowAtIndexPath:p]) return;
    _pressed = p;
    [c setHighlighted:YES animated:NO];
    if ([d respondsToSelector:@selector(tableView:didHighlightRowAtIndexPath:)]) [d tableView:self didHighlightRowAtIndexPath:p];
    return;
  }
  NSIndexPath *pressed = _pressed;
  _pressed = nil;
  if (!pressed) return;
  if (phase == UITouchPhaseEnded && [pressed isEqual:p]) {
    if (self.simMulti && [_selected containsObject:p]) {
      [self simUnhighlight:c at:pressed];
      if ([d respondsToSelector:@selector(tableView:willDeselectRowAtIndexPath:)] && !(p = [d tableView:self willDeselectRowAtIndexPath:p])) return;
      [self deselectRowAtIndexPath:p animated:NO];
      if ([d respondsToSelector:@selector(tableView:didDeselectRowAtIndexPath:)]) [d tableView:self didDeselectRowAtIndexPath:p];
      return;
    }
    NSIndexPath *to = [d respondsToSelector:@selector(tableView:willSelectRowAtIndexPath:)] ? [d tableView:self willSelectRowAtIndexPath:p] : p;
    if (to) {
      NSArray *before = self.simMulti ? nil : self.indexPathsForSelectedRows;
      if ([d respondsToSelector:@selector(tableView:willDeselectRowAtIndexPath:)]) {
        NSMutableArray *leave = [NSMutableArray new];
        for (NSIndexPath *o in before) if (![o isEqual:to]) { NSIndexPath *q = [d tableView:self willDeselectRowAtIndexPath:o]; if (q) [leave addObject:q]; }
        before = leave;
      }
      [self selectRowAtIndexPath:to animated:NO scrollPosition:UITableViewScrollPositionNone];
      [self simUnhighlight:c at:pressed];
      for (NSIndexPath *o in before)
        if (![o isEqual:to] && [d respondsToSelector:@selector(tableView:didDeselectRowAtIndexPath:)]) [d tableView:self didDeselectRowAtIndexPath:o];
      UITableViewCell *picked = [self cellForRowAtIndexPath:to];
      [picked.simSelectTrigger performSelector:@selector(fire:) withObject:picked];
      if ([d respondsToSelector:@selector(tableView:didSelectRowAtIndexPath:)]) [d tableView:self didSelectRowAtIndexPath:to];
      if (!self.editing && [d respondsToSelector:@selector(tableView:performPrimaryActionForRowAtIndexPath:)] &&
          (![d respondsToSelector:@selector(tableView:canPerformPrimaryActionForRowAtIndexPath:)] || [d tableView:self canPerformPrimaryActionForRowAtIndexPath:to])) [d tableView:self performPrimaryActionForRowAtIndexPath:to];
      return;
    }
  }
  [self simUnhighlight:c at:pressed];
}
- (void)simUnhighlight:(UITableViewCell *)c at:(NSIndexPath *)p {
  [c setHighlighted:NO animated:NO];
  id<UITableViewDelegate> d = self.simAsked;
  if ([d respondsToSelector:@selector(tableView:didUnhighlightRowAtIndexPath:)]) [d tableView:self didUnhighlightRowAtIndexPath:p];
}
- (void)simAccessoryTapped:(UITableViewCell *)c {
  NSIndexPath *p = [self indexPathForCell:c];
  if (p && [self.simAsked respondsToSelector:@selector(tableView:accessoryButtonTappedForRowWithIndexPath:)]) [self.simAsked tableView:self accessoryButtonTappedForRowWithIndexPath:p];
}

#pragma mark Selecting many
- (BOOL)simPicksMany { return self.simMulti; }
- (BOOL)simOverCircle:(CGPoint)p {
  if (!_editing) return NO;
  UIEdgeInsets room = self.safeAreaInsets;
  BOOL turned = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  return turned ? p.x > CGRectGetMaxX(self.bounds) - room.right - 52 : p.x < CGRectGetMinX(self.bounds) + room.left + 52;
}
- (NSIndexPath *)simPathAt:(CGPoint)p { return [self indexPathForRowAtPoint:p]; }
- (NSInteger)simCountIn:(NSInteger)s { return [self numberOfRowsInSection:s]; }
- (BOOL)simPicked:(NSIndexPath *)p { return [_selected containsObject:p]; }
// As a tap does it, so that the app hears of each one.
- (void)simToggle:(NSIndexPath *)p {
  id c = _cells[p];
  if (!c) return;
  [self simCell:c touch:UITouchPhaseBegan];
  [self simCell:c touch:UITouchPhaseEnded];
}
- (BOOL)simAskBegin:(NSIndexPath *)p { id d = self.simAsked; return [d respondsToSelector:@selector(tableView:shouldBeginMultipleSelectionInteractionAtIndexPath:)] && [d tableView:self shouldBeginMultipleSelectionInteractionAtIndexPath:p]; }
- (void)simBegan:(NSIndexPath *)p { id d = self.simAsked; if ([d respondsToSelector:@selector(tableView:didBeginMultipleSelectionInteractionAtIndexPath:)]) [d tableView:self didBeginMultipleSelectionInteractionAtIndexPath:p]; }
- (void)simEnded { id d = self.simAsked; if ([d respondsToSelector:@selector(tableViewDidEndMultipleSelectionInteraction:)]) [d tableViewDidEndMultipleSelectionInteraction:self]; }

#pragma mark Swipe actions
- (UISwipeActionsConfiguration *)simActionsAt:(NSIndexPath *)p {
  id<UITableViewDelegate> d = self.simAsked;
  id<UITableViewDataSource> ds = self.simSource;
  if ([ds respondsToSelector:@selector(tableView:canEditRowAtIndexPath:)] && ![ds tableView:self canEditRowAtIndexPath:p]) return nil;
  if ([d respondsToSelector:@selector(tableView:trailingSwipeActionsConfigurationForRowAtIndexPath:)]) return [d tableView:self trailingSwipeActionsConfigurationForRowAtIndexPath:p];
  if ([d respondsToSelector:@selector(tableView:editActionsForRowAtIndexPath:)]) {
    NSArray<UITableViewRowAction *> *old = [d tableView:self editActionsForRowAtIndexPath:p];
    if (old) {
      __weak UITableView *me = self;
      NSMutableArray *a = [NSMutableArray new];
      for (UITableViewRowAction *o in old) {
        UIContextualAction *x = [UIContextualAction contextualActionWithStyle:o.style == UITableViewRowActionStyleNormal ? UIContextualActionStyleNormal : UIContextualActionStyleDestructive title:o.title handler:^(UIContextualAction *y, UIView *v, void (^done)(BOOL)) {
          UITableView *t = me;
          UITableViewCell *c = t ? (UITableViewCell *)t->_swipe.open : nil;
          [o simRunAt:(c ? [t indexPathForCell:c] : nil) ?: p];  // these stay open until the app closes them
        }];
        if (o.backgroundColor) x.backgroundColor = o.backgroundColor;
        [a addObject:x];
      }
      UISwipeActionsConfiguration *all = [UISwipeActionsConfiguration configurationWithActions:a];
      all.performsFirstActionWithFullSwipe = NO;
      return a.count ? all : nil;
    }
  }
  if (![ds respondsToSelector:@selector(tableView:commitEditingStyle:forRowAtIndexPath:)]) return nil;
  if (!_editing && [d respondsToSelector:@selector(tableView:editingStyleForRowAtIndexPath:)] && [d tableView:self editingStyleForRowAtIndexPath:p] != UITableViewCellEditingStyleDelete) return nil;
  NSString *t = [d respondsToSelector:@selector(tableView:titleForDeleteConfirmationButtonForRowAtIndexPath:)] ? [d tableView:self titleForDeleteConfirmationButtonForRowAtIndexPath:p] : nil;
  __weak UITableView *me = self;
  return [UISwipeActionsConfiguration configurationWithActions:@[ [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:t ?: @"Delete"
      handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        UITableView *t = me;
        UITableViewCell *c = t ? (UITableViewCell *)t->_swipe.open : nil;
        NSIndexPath *now = c ? [t indexPathForCell:c] : nil;
        if (now) [t.dataSource tableView:t commitEditingStyle:UITableViewCellEditingStyleDelete forRowAtIndexPath:now];
        done(now != nil);
      }] ]];
}
- (UIView *)simSwipeCellAt:(CGPoint)q { NSIndexPath *p = [self indexPathForRowAtPoint:q]; return p ? _cells[p] : nil; }
- (UISwipeActionsConfiguration *)simSwipeActionsFor:(UIView *)c leading:(BOOL)leading {
  id<UITableViewDelegate> d = self.simAsked;
  if (leading) return !_editing && [d respondsToSelector:@selector(tableView:leadingSwipeActionsConfigurationForRowAtIndexPath:)] ? [d tableView:self leadingSwipeActionsConfigurationForRowAtIndexPath:[self indexPathForCell:(UITableViewCell *)c]] : nil;
  return _editing ? nil : [self simActionsAt:[self indexPathForCell:(UITableViewCell *)c]];
}
- (void)simSwiped:(UIView *)c open:(BOOL)open {
  id<UITableViewDelegate> d = self.simAsked;
  NSIndexPath *p = [self indexPathForCell:(UITableViewCell *)c];
  if (open && p && [d respondsToSelector:@selector(tableView:willBeginEditingRowAtIndexPath:)]) [d tableView:self willBeginEditingRowAtIndexPath:p];
  if (!open && [d respondsToSelector:@selector(tableView:didEndEditingRowAtIndexPath:)]) [d tableView:self didEndEditingRowAtIndexPath:p];
}
- (BOOL)simShowsCell:(UIView *)c { return [self indexPathForCell:(UITableViewCell *)c] != nil; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { if (_drag || _index.tracking) return NO; if (g == _many) return [_many decide]; if ((g == self.panGestureRecognizer || g == _swipe.pan) && [_many decide]) return NO; return g == _swipe.pan ? [_swipe shouldBegin] : [super gestureRecognizerShouldBegin:g]; }
- (void)simPerform:(UIContextualAction *)a from:(UIView *)source { [_swipe perform:a from:source]; }

#pragma mark Editing
- (void)setEditing:(BOOL)e { [self setEditing:e animated:NO]; }
- (void)setEditing:(BOOL)e animated:(BOOL)a {
  if (e == _editing) return;
  if (_swipe.open) [_swipe close];
  for (NSIndexPath *p in [_selected copy]) [self deselectRowAtIndexPath:p animated:NO];
  _editing = e;
  void (^change)(void) = ^{
    for (NSIndexPath *p in self->_cells) { UITableViewCell *c = self->_cells[p]; [self simEditCell:c at:p animated:a]; [c layoutIfNeeded]; }
  };
  if (a && self.window) [UIView animateWithDuration:0.3 animations:change]; else change();
}
- (void)simEditCell:(UITableViewCell *)c at:(NSIndexPath *)p animated:(BOOL)a {
  id<UITableViewDataSource> ds = self.simSource;
  id<UITableViewDelegate> d = self.simAsked;
  BOOL can = ![ds respondsToSelector:@selector(tableView:canEditRowAtIndexPath:)] || [ds tableView:self canEditRowAtIndexPath:p];
  c.simPicks = can && _allowsMultipleSelectionDuringEditing;
  c.simEditStyle = !can ? UITableViewCellEditingStyleNone : [d respondsToSelector:@selector(tableView:editingStyleForRowAtIndexPath:)] ? [d tableView:self editingStyleForRowAtIndexPath:p] : UITableViewCellEditingStyleDelete;
  c.simStaysPut = [d respondsToSelector:@selector(tableView:shouldIndentWhileEditingRowAtIndexPath:)] && ![d tableView:self shouldIndentWhileEditingRowAtIndexPath:p];
  c.simMoves = [ds respondsToSelector:@selector(tableView:moveRowAtIndexPath:toIndexPath:)] && (![ds respondsToSelector:@selector(tableView:canMoveRowAtIndexPath:)] || [ds tableView:self canMoveRowAtIndexPath:p]);
  [c setEditing:_editing animated:a];
}
- (void)simEditTapped:(UITableViewCell *)c {
  NSIndexPath *p = [self indexPathForCell:c];
  if (!p) return;
  if (_swipe.open) { [_swipe close]; return; }
  if (c.simEditStyle == UITableViewCellEditingStyleDelete) [_swipe openCell:(id)c with:[self simActionsAt:p]];
  else if ([self.simSource respondsToSelector:@selector(tableView:commitEditingStyle:forRowAtIndexPath:)]) [self.simSource tableView:self commitEditingStyle:c.simEditStyle forRowAtIndexPath:p];
}

#pragma mark Moving a row
// How far the row at p makes way for the one being moved.
- (CGFloat)simShiftOf:(NSIndexPath *)p {
  NSComparisonResult from = [p compare:_dragFrom], to = [p compare:_dragTo];
  CGFloat h = _drag.bounds.size.height;
  BOOL here = p.section == _dragTo.section && _dragFrom.section == _dragTo.section;
  if (from == NSOrderedDescending && (to == NSOrderedAscending || (here && to == NSOrderedSame))) return -h;
  if (from == NSOrderedAscending && to != NSOrderedAscending) return h;
  return 0;
}
// Where the row would land, by where its middle is over the rows as they were.
- (NSIndexPath *)simDropAt:(CGFloat)y {
  NSIndexPath *best = _dragTo;
  for (NSInteger i = 0; i < (NSInteger)_sections.count; i++) {
    SIMSection *s = _sections[i];
    if (y < s->y && i > 0) break;
    if (y >= s->end && i < (NSInteger)_sections.count - 1) continue;
    BOOL own = i == _dragFrom.section;
    NSInteger last = own ? s->count - 1 : s->count, r = 0;
    while (r < last && y >= s->rowY[r] + s->height[r] * (own ? 1 : 0.5)) r++;
    best = IP(r, i);
    break;
  }
  id<UITableViewDelegate> d = self.simAsked;
  return [d respondsToSelector:@selector(tableView:targetIndexPathForMoveFromRowAtIndexPath:toProposedIndexPath:)] ? [d tableView:self targetIndexPathForMoveFromRowAtIndexPath:_dragFrom toProposedIndexPath:best] : best;
}
- (void)simDragTo:(CGFloat)y {
  CGPoint c = _drag.center;
  c.y = y - _dragGrip;
  _drag.center = c;
  NSIndexPath *to = [self simDropAt:c.y];
  if ([to isEqual:_dragTo]) return;
  _dragTo = to;
  [UIView animateWithDuration:0.25 animations:^{ [self simPlace]; }];
}
- (void)simDrag:(UITableViewCell *)c by:(UITouch *)t {
  CGFloat y = [t locationInView:self].y;
  if (t.phase == UITouchPhaseBegan) {
    NSIndexPath *p = [self indexPathForCell:c];
    if (_drag || !p) return;
    if (_swipe.open) [_swipe close];
    _drag = c; _dragFrom = _dragTo = p;
    _dragGrip = y - c.center.y;
    _dragAt = [t locationInView:nil].y;
    c.layer.zPosition = 2;
    c.clipsToBounds = NO;
    c.layer.shadowOffset = CGSizeMake(0, 2); c.layer.shadowRadius = 8;
    [UIView animateWithDuration:0.2 animations:^{ c.layer.shadowOpacity = 0.25; c.alpha = 0.95; }];
    _dragLast = 0;
    SIMAddFrameClient((id)self);
    return;
  }
  if (c != _drag) return;
  _dragAt = [t locationInView:nil].y;
  if (t.phase == UITouchPhaseMoved) { [self simDragTo:y]; return; }
  if (t.phase != UITouchPhaseEnded && t.phase != UITouchPhaseCancelled) return;
  NSIndexPath *from = _dragFrom, *to = t.phase == UITouchPhaseEnded ? _dragTo : from;
  _drag = nil; _dragFrom = _dragTo = nil;
  if (![from isEqual:to]) {
    [self.simSource tableView:self moveRowAtIndexPath:from toIndexPath:to];
    [self moveRowAtIndexPath:from toIndexPath:to];
    for (NSIndexPath *p in [_cells copy]) [self simEditCell:_cells[p] at:p animated:NO];
  } else [UIView animateWithDuration:0.25 animations:^{ [self simPlace]; }];
  [UIView animateWithDuration:0.25 animations:^{ c.layer.shadowOpacity = 0; c.alpha = 1; } completion:^(BOOL f) { if (c != self->_drag) { c.layer.zPosition = 0; c.clipsToBounds = YES; } }];
}
// The others make way, while the row itself is carried by a drag.
- (BOOL)simGapFrom:(NSIndexPath *)p {
  UITableViewCell *c = _cells[p];
  if (_drag || !c) return NO;
  if (_swipe.open) [_swipe close];
  _drag = c; _dragFrom = _dragTo = p; _dragGrip = 0; _gapOnly = YES;
  c.alpha = 0;
  return YES;
}
- (NSIndexPath *)simGapTo:(CGPoint)q { [self simDragTo:q.y]; return _dragTo; }
- (void)simGapClose {
  if (!_gapOnly) return;
  _drag.alpha = 1;
  _drag = nil; _dragFrom = _dragTo = nil; _gapOnly = NO;
  [UIView animateWithDuration:0.25 animations:^{ [self simPlace]; }];
}
// Held near the top or bottom, the row scrolls the table.
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_drag || _gapOnly) return [super simFrameAtTime:now];
  CGFloat dt = _dragLast > 0 ? MIN(0.05, now - _dragLast) : 0, y = _dragAt - [self convertPoint:self.bounds.origin toView:nil].y;
  _dragLast = now;
  UIEdgeInsets i = self.adjustedContentInset;
  CGFloat over = MIN(0, y - i.top - 50) + MAX(0, y - (self.bounds.size.height - i.bottom - 50));
  if (over == 0) return YES;
  CGFloat most = MAX(-i.top, self.contentSize.height + i.bottom - self.bounds.size.height), was = self.contentOffset.y;
  CGFloat at = MAX(-i.top, MIN(most, was + MAX(-50, MIN(50, over)) * 10 * dt));
  if (at == was) return YES;
  self.contentOffset = CGPointMake(self.contentOffset.x, at);
  [self simDragTo:_dragAt - [self convertPoint:CGPointZero toView:nil].y];
  return YES;
}

#pragma mark Placeholders
- (id<UITableViewDataSource>)simSource { id<UITableViewDataSource> d = _dataSource; return _simPlaceholders ? [_simPlaceholders sourceFor:d] : d; }
- (id<UITableViewDelegate>)simAsked { id<UITableViewDelegate> d = self.simDelegate; return _simPlaceholders ? [_simPlaceholders delegateFor:d] : d; }
- (BOOL)hasUncommittedUpdates { return _nesting > 0 || _simPlaceholders; }
- (NSIndexPath *)dataSourceIndexPathForPresentationIndexPath:(NSIndexPath *)p { return p && _simPlaceholders ? [_simPlaceholders told:p] : p; }
- (NSIndexPath *)presentationIndexPathForDataSourceIndexPath:(NSIndexPath *)p { return p && _simPlaceholders ? [_simPlaceholders shown:p] : p; }

#pragma mark Updates
- (void)beginUpdates {
  if (_nesting++) return;
  _late = !_sections;
  [self simLoad];
  _del = [NSMutableSet new]; _ins = [NSMutableSet new]; _reload = [NSMutableSet new]; _moves = [NSMutableArray new];
  _delS = [NSMutableIndexSet new]; _insS = [NSMutableIndexSet new]; _reloadS = [NSMutableIndexSet new]; _movesS = [NSMutableDictionary new];
  _instant = NO;
}
#define UPDATE(...) [self beginUpdates]; if (a == UITableViewRowAnimationNone) _instant = YES; __VA_ARGS__; [self endUpdates]
- (void)insertSections:(NSIndexSet *)s withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_insS addIndexes:s]); }
- (void)deleteSections:(NSIndexSet *)s withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_delS addIndexes:s]); }
- (void)reloadSections:(NSIndexSet *)s withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_reloadS addIndexes:s]); }
- (void)insertRowsAtIndexPaths:(NSArray *)p withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_ins addObjectsFromArray:p]); }
- (void)deleteRowsAtIndexPaths:(NSArray *)p withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_del addObjectsFromArray:p]); }
- (void)reloadRowsAtIndexPaths:(NSArray *)p withRowAnimation:(UITableViewRowAnimation)a { UPDATE([_reload addObjectsFromArray:p]); }
- (void)moveRowAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)t { [self beginUpdates]; [_moves addObject:@[ f, t ]]; [self endUpdates]; }
- (void)moveSection:(NSInteger)f toSection:(NSInteger)t { [self beginUpdates]; _movesS[@(t)] = @(f); [self endUpdates]; }
- (void)reconfigureRowsAtIndexPaths:(NSArray<NSIndexPath *> *)paths {
  for (NSIndexPath *p in paths) {
    UITableViewCell *c = _cells[p];
    if (!c) continue;
    SIMSection *s = _sections[p.section];
    _again = c;
    UITableViewCell *n = [self simMakeCell:p];
    _again = nil;
    if (n != c) { n.frame = c.frame; [self insertSubview:n aboveSubview:c]; _cells[p] = n; [self simRecycle:c at:nil]; }
    [self simStyle:n row:p.row of:s];
    if (_rowHeight < 0 && ![self.simAsked respondsToSelector:@selector(tableView:heightForRowAtIndexPath:)]) s->measured[p.row] = NO;
  }
  [self setNeedsLayout];
}
- (void)performBatchUpdates:(void (NS_NOESCAPE ^)(void))u completion:(void (^)(BOOL))done {
  [self beginUpdates];
  if (u) u();
  [self simEndUpdates:done];
}
- (void)endUpdates { [self simEndUpdates:nil]; }
/// The table asked for its rows only when these updates began, and the app may have added the new ones before that. iOS doesn't mind then.
/// (A chat app puts its first message in this way, in viewDidLoad.)
- (BOOL)simLateUpdates:(void (^)(BOOL))done {
  if (!_late) return NO;
  [self reloadData];
  if (done) done(YES);
  return YES;
}
- (void)simEndUpdates:(void (^)(BOOL))done {
  if (_nesting == 0 || --_nesting) return;
  if (_simPlaceholders) {
    [_simPlaceholders deletes:_del inserts:_ins reloads:_reload moves:_moves sections:_delS.count || _insS.count || _reloadS.count || _movesS.count];
    if (!_simPlaceholders.simAny) _simPlaceholders = nil;
  }
  NSArray<SIMSection *> *old = _sections;
  NSInteger n = [self simAskSections], was = (NSInteger)old.count;
  if (n != was + (NSInteger)_insS.count - (NSInteger)_delS.count) {
    if ([self simLateUpdates:done]) return;
    [NSException raise:NSInternalInconsistencyException format:@"Invalid update: invalid number of sections. The number of sections contained in the table view after the update (%d) must be equal to the number of sections contained in the table view before the update (%d), plus or minus the number of sections inserted or deleted (%d inserted, %d deleted).", (int)n, (int)was, (int)_insS.count, (int)_delS.count];
  }
  NSMutableDictionary<NSIndexPath *, NSIndexPath *> *map = [NSMutableDictionary new];  // old to new, for rows that stay
  NSMutableDictionary<NSIndexPath *, NSIndexPath *> *moved = [NSMutableDictionary new];
  NSMutableSet *arrivals = [NSMutableSet new];
  for (NSArray *m in _moves) { moved[m[0]] = m[1]; [arrivals addObject:m[1]]; }
  NSMutableArray<SIMSection *> *fresh = [NSMutableArray new];
  NSInteger o = 0;
  for (NSInteger i = 0; i < n; i++) {
    SIMSection *s = [SIMSection new];
    [s resize:[self.simSource tableView:self numberOfRowsInSection:i]];
    for (NSInteger r = 0; r < s->count; r++) [self simFillHeight:s row:r section:i];
    if (![_insS containsIndex:i]) {
      NSInteger next = o;
      if (_movesS[@(i)]) o = _movesS[@(i)].integerValue;
      else { while ([_delS containsIndex:o] || [_movesS.allValues containsObject:@(o)]) o++; next = o + 1; }
      SIMSection *b = old[o];
      if (![_reloadS containsIndex:o]) {
        NSInteger to = 0, gone = 0, came = 0;
        for (NSInteger r = 0; r < s->count; r++) if ([_ins containsObject:IP(r, i)] || [arrivals containsObject:IP(r, i)]) came++;
        for (NSInteger r = 0; r < b->count; r++) {
          NSIndexPath *p = IP(r, o);
          if ([_del containsObject:p] || moved[p]) { gone++; continue; }
          while (to < s->count && ([_ins containsObject:IP(to, i)] || [arrivals containsObject:IP(to, i)])) to++;
          if (to < s->count) { map[p] = IP(to, i); to++; }
        }
        if (s->count != b->count - gone + came) {
          if ([self simLateUpdates:done]) return;
          [NSException raise:NSInternalInconsistencyException format:@"Invalid update: invalid number of rows in section %d. The number of rows contained in an existing section after the update (%d) must be equal to the number of rows contained in that section before the update (%d), plus or minus the number of rows inserted or deleted from that section (%d inserted, %d deleted) and plus or minus the number of rows moved into or out of that section.", (int)i, (int)s->count, (int)b->count, (int)came, (int)gone];
        }
        s->headerView = b->headerView; s->footerView = b->footerView; s->header = b->header; s->footer = b->footer; s->pad = b->pad;
        s->titlesLoaded = YES;
        b->headerView = b->footerView = nil;
      }
      o = next;
    }
    [fresh addObject:s];
  }
  [map addEntriesFromDictionary:moved];
  for (NSIndexPath *p in map) {
    NSIndexPath *q = map[p];
    SIMSection *b = old[p.section], *s = fresh[q.section];
    if (b->measured[p.row] && !s->measured[q.row] && ![_reload containsObject:p]) { s->measured[q.row] = YES; s->height[q.row] = b->height[p.row]; }
  }
  NSMutableArray<UIView *> *leaving = [NSMutableArray new];
  NSMutableDictionary *cells = [NSMutableDictionary new];
  for (NSIndexPath *p in _cells) {
    NSIndexPath *q = map[p];
    if (q && ![_reload containsObject:p]) cells[q] = _cells[p]; else [leaving addObject:_cells[p]];
  }
  for (SIMSection *b in old) { if (b->headerView.superview) [leaving addObject:b->headerView]; if (b->footerView.superview) [leaving addObject:b->footerView]; }
  NSMutableSet *selected = [NSMutableSet new];
  for (NSIndexPath *p in _selected) if (map[p]) [selected addObject:map[p]];
  _selected = selected; _cells = cells; _sections = fresh;
  _pressed = nil;
  if (_swipe.open && [leaving containsObject:_swipe.open]) [_swipe forget:_swipe.open];
  [self simLoadTitles];
  [self reloadSectionIndexTitles];
  [_ahead removeAllObjects];
  BOOL animate = !_instant && self.window && UIView.areAnimationsEnabled;
  for (UIView *v in leaving) [self sendSubviewToBack:v];
  _updating = animate;
  void (^change)(void) = ^{
    [self simPosition];
    // Deleting near the end can leave the table scrolled past it.
    UIEdgeInsets i = self.adjustedContentInset;
    CGFloat most = MAX(-i.top, self.contentSize.height + i.bottom - self.bounds.size.height);
    if (self.contentOffset.y > most && !self.dragging) self.contentOffset = CGPointMake(self.contentOffset.x, most);
    [self simPlace];
    for (UIView *v in leaving) v.alpha = 0;
  };
  void (^after)(BOOL) = ^(BOOL f) {
    for (UIView *v in leaving) {
      [v removeFromSuperview];
      v.alpha = 1;
      if ([v isKindOfClass:[UITableViewCell class]]) [self simRecycle:(UITableViewCell *)v at:nil]; else [self simRecycleHeader:v];
    }
    if (done) done(f);
  };
  if (animate) SIMAnimateRows(change, after);
  else [UIView performWithoutAnimation:^{ change(); after(YES); }];
  _updating = NO;
  [self setNeedsLayout];
}
- (void)dealloc {}  // its own, for apps that swap it
@end

@implementation UITableViewController { UITableViewStyle _style; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { if ((self = [super initWithNibName:n bundle:b])) _clearsSelectionOnViewWillAppear = YES; return self; }
- (instancetype)initWithStyle:(UITableViewStyle)s { if ((self = [super initWithNibName:nil bundle:nil])) { _style = s; _clearsSelectionOnViewWillAppear = YES; } return self; }
- (void)loadView {
  if (SIMNibLoadView(self, self.nibName, self.nibBundle)) {
    UITableView *t = self.tableView;
    if ([t isKindOfClass:[UITableView class]]) { if (!t.dataSource) t.dataSource = self; if (!t.delegate) t.delegate = self; }
    [self simPlaceRefreshControl];
    return;
  }
  self.tableView = [[UITableView alloc] initWithFrame:SIMWindowBounds() style:_style];
}
- (void)setEditing:(BOOL)e animated:(BOOL)a { [super setEditing:e animated:a]; [self.tableView setEditing:e animated:a]; }
- (UITableView *)tableView { return (UITableView *)self.view; }
- (void)setTableView:(UITableView *)t { self.view = t; if (!t.dataSource) t.dataSource = self; if (!t.delegate) t.delegate = self; [self simPlaceRefreshControl]; }
// Static cells from a storyboard.
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return t.simStaticSections ? (NSInteger)t.simStaticSections.count : 1; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)[t.simStaticSections[s][@"cells"] count]; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p { return t.simStaticSections[p.section][@"cells"][p.row]; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return t.simStaticSections[s][@"header"]; }
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s { return t.simStaticSections[s][@"footer"]; }
- (CGFloat)tableView:(UITableView *)t heightForRowAtIndexPath:(NSIndexPath *)p {
  return t.simStaticSections ? [t.simStaticSections[p.section][@"heights"][p.row] doubleValue] : t.rowHeight;
}
// As Apple's: the end of the table and the field being edited stay clear of the keyboard.
- (void)simKeyboardChanged {
  UITableView *t = self.viewIfLoaded ? self.tableView : nil;
  if (![t isKindOfClass:[UITableView class]] || !t.window) return;
  t.simKeyboardInset = SIMKeyboardOverlap(t);
  UIView *f = (UIView *)UIApplication.sharedApplication.simFirstResponder;
  if (t.simKeyboardInset > 0 && [f isKindOfClass:[UIView class]] && [f isDescendantOfView:t]) [t scrollRectToVisible:[f convertRect:f.bounds toView:t] animated:NO];
  else [t simStayInside];
}
- (void)viewWillAppear:(BOOL)a {
  [super viewWillAppear:a];
  SIMFollowKeyboard(self);
  if (_clearsSelectionOnViewWillAppear) for (NSIndexPath *p in self.tableView.indexPathsForSelectedRows) [self.tableView deselectRowAtIndexPath:p animated:a];
}
@end
