// test-apps/13-grids-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface GridTileCell : UICollectionViewCell
@end
@implementation GridTileCell { UILabel *_label; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.contentView.layer.cornerRadius = 12;
    _label = [[UILabel alloc] initWithFrame:self.contentView.bounds];
    _label.textColor = UIColor.whiteColor;
    _label.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    _label.textAlignment = NSTextAlignmentCenter;
    _label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.contentView addSubview:_label];
  }
  return self;
}
- (void)show:(NSInteger)n name:(NSString *)name {
  _label.text = [NSString stringWithFormat:@"%d", (int)n];
  _label.accessibilityIdentifier = [NSString stringWithFormat:@"%@-%d", name, (int)n];
  self.contentView.backgroundColor = @[ UIColor.systemBlueColor, UIColor.systemGreenColor, UIColor.systemOrangeColor, UIColor.systemPurpleColor, UIColor.systemTealColor ][n % 5];
}
@end
@interface GridLabelView : UICollectionReusableView
@property(nonatomic, readonly) UILabel *label;
@end
@implementation GridLabelView
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) { _label = [UILabel new]; [self addSubview:_label]; } return self; }
- (void)layoutSubviews { [super layoutSubviews]; _label.frame = _label.textAlignment == NSTextAlignmentCenter ? self.bounds : CGRectInset(self.bounds, 16, 0); }
@end

@interface GridSectionsController : UIViewController
@end
@implementation GridSectionsController { UICollectionViewDiffableDataSource *_source; }
static NSCollectionLayoutSize *GridSize(NSCollectionLayoutDimension *w, NSCollectionLayoutDimension *h) { return [NSCollectionLayoutSize sizeWithWidthDimension:w heightDimension:h]; }
static NSCollectionLayoutSection *GridSection(NSInteger i) {
#define W(f) [NSCollectionLayoutDimension fractionalWidthDimension:f]
#define H(f) [NSCollectionLayoutDimension fractionalHeightDimension:f]
#define P(f) [NSCollectionLayoutDimension absoluteDimension:f]
  NSCollectionLayoutSection *s;
  if (i == 0) {
    s = [NSCollectionLayoutSection sectionWithGroup:[NSCollectionLayoutGroup horizontalGroupWithLayoutSize:GridSize(P(280), P(140)) subitems:@[ [NSCollectionLayoutItem itemWithLayoutSize:GridSize(W(1), H(1))] ]]];
    s.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPaging;
  } else if (i == 1) {
    NSCollectionLayoutSupplementaryItem *badge = [NSCollectionLayoutSupplementaryItem supplementaryItemWithLayoutSize:GridSize(P(22), P(22)) elementKind:@"badge"
        containerAnchor:[NSCollectionLayoutAnchor layoutAnchorWithEdges:NSDirectionalRectEdgeTop | NSDirectionalRectEdgeTrailing absoluteOffset:CGPointMake(6, -6)]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:GridSize(W(1 / 3.0), H(1)) supplementaryItems:@[ badge ]];
    NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:GridSize(W(1), P(100)) repeatingSubitem:item count:3];
    g.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:12];
    s = [NSCollectionLayoutSection sectionWithGroup:g];
  } else {
    NSCollectionLayoutItem *large = [NSCollectionLayoutItem itemWithLayoutSize:GridSize(W(0.6), H(1))];
    large.contentInsets = NSDirectionalEdgeInsetsMake(0, 0, 0, 12);
    NSCollectionLayoutGroup *column = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:GridSize(W(0.4), H(1)) repeatingSubitem:[NSCollectionLayoutItem itemWithLayoutSize:GridSize(W(1), H(0.5))] count:2];
    column.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:12];
    s = [NSCollectionLayoutSection sectionWithGroup:[NSCollectionLayoutGroup horizontalGroupWithLayoutSize:GridSize(W(1), P(200)) subitems:@[ large, column ]]];
  }
  s.interGroupSpacing = 12;
  s.contentInsets = NSDirectionalEdgeInsetsMake(8, 16, 24, 16);
  NSCollectionLayoutBoundarySupplementaryItem *h = [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:GridSize(W(1), P(44)) elementKind:@"header" alignment:NSRectAlignmentTop];
  h.pinToVisibleBounds = YES;
  h.zIndex = 2;
  s.boundarySupplementaryItems = @[ h ];
  s.supplementaryContentInsetsReference = UIContentInsetsReferenceNone;
  return s;
#undef W
#undef H
#undef P
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Sections";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UICollectionViewCompositionalLayout *layout = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^(NSInteger i, id<NSCollectionLayoutEnvironment> e) { return GridSection(i); }];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  v.accessibilityIdentifier = @"sections";
  [self.view addSubview:v];
  UICollectionViewCellRegistration *cell = [UICollectionViewCellRegistration registrationWithCellClass:[GridTileCell class] configurationHandler:^(GridTileCell *c, NSIndexPath *p, NSNumber *item) {
    [c show:item.integerValue % 100 name:@[ @"card", @"tile", @"mixed" ][p.section]];
  }];
  UICollectionViewSupplementaryRegistration *header = [UICollectionViewSupplementaryRegistration registrationWithSupplementaryClass:[GridLabelView class] elementKind:@"header" configurationHandler:^(GridLabelView *h, NSString *k, NSIndexPath *p) {
    h.backgroundColor = UIColor.systemBackgroundColor;
    h.label.text = @[ @"Cards", @"Three Columns", @"Mixed Sizes" ][p.section];
    h.label.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    h.label.accessibilityIdentifier = [NSString stringWithFormat:@"header-%d", (int)p.section];
  }];
  UICollectionViewSupplementaryRegistration *badge = [UICollectionViewSupplementaryRegistration registrationWithSupplementaryClass:[GridLabelView class] elementKind:@"badge" configurationHandler:^(GridLabelView *b, NSString *k, NSIndexPath *p) {
    b.hidden = p.item % 4 != 0;
    b.backgroundColor = UIColor.systemRedColor;
    b.layer.cornerRadius = 11;
    b.label.text = @"!";
    b.label.textColor = UIColor.whiteColor;
    b.label.textAlignment = NSTextAlignmentCenter;
    b.label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
  }];
  _source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:v cellProvider:^(UICollectionView *c, NSIndexPath *p, id item) { return [c dequeueConfiguredReusableCellWithRegistration:cell forIndexPath:p item:item]; }];
  _source.supplementaryViewProvider = ^(UICollectionView *c, NSString *k, NSIndexPath *p) { return [c dequeueConfiguredReusableSupplementaryViewWithRegistration:[k isEqual:@"badge"] ? badge : header forIndexPath:p]; };
  NSDiffableDataSourceSnapshot *s = [NSDiffableDataSourceSnapshot new];
  int counts[] = {6, 15, 15};
  for (int i = 0; i < 3; i++) {
    [s appendSectionsWithIdentifiers:@[ @(i) ]];
    for (int k = 0; k < counts[i]; k++) [s appendItemsWithIdentifiers:@[ @(i * 100 + k) ]];
  }
  [_source applySnapshot:s animatingDifferences:NO];
}
@end

static const CGFloat kFallHeights[] = {120, 180, 90, 150, 210, 100, 160, 130, 190, 110, 140, 170, 95, 200, 125, 155};
@interface GridWaterfallLayout : UICollectionViewLayout
@end
@implementation GridWaterfallLayout { NSMutableArray<UICollectionViewLayoutAttributes *> *_places; CGFloat _height; }
- (void)prepareLayout {
  [super prepareLayout];
  CGFloat w = (self.collectionView.bounds.size.width - 16 * 2 - 12) / 2, bottoms[2] = {16, 16};
  _places = [NSMutableArray new];
  for (NSInteger i = 0; i < [self.collectionView numberOfItemsInSection:0]; i++) {
    int c = bottoms[0] <= bottoms[1] ? 0 : 1;
    UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:i inSection:0]];
    a.frame = CGRectMake(16 + c * (w + 12), bottoms[c], w, kFallHeights[i]);
    bottoms[c] = CGRectGetMaxY(a.frame) + 12;
    [_places addObject:a];
  }
  _height = MAX(bottoms[0], bottoms[1]) + 4;
}
- (CGSize)collectionViewContentSize { return CGSizeMake(self.collectionView.bounds.size.width, _height); }
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)r { NSMutableArray *a = [NSMutableArray new]; for (UICollectionViewLayoutAttributes *p in _places) if (CGRectIntersectsRect(p.frame, r)) [a addObject:p]; return a; }
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)p { return _places[p.item]; }
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)b { return b.size.width != self.collectionView.bounds.size.width; }
@end
@interface GridWaterfallController : UIViewController <UICollectionViewDataSource>
@end
@implementation GridWaterfallController
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Waterfall";
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:[GridWaterfallLayout new]];
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [v registerClass:[GridTileCell class] forCellWithReuseIdentifier:@"tile"];
  v.dataSource = self;
  [self.view addSubview:v];
}
- (NSInteger)collectionView:(UICollectionView *)v numberOfItemsInSection:(NSInteger)s { return 16; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)v cellForItemAtIndexPath:(NSIndexPath *)p {
  GridTileCell *c = [v dequeueReusableCellWithReuseIdentifier:@"tile" forIndexPath:p];
  [c show:p.item name:@"fall"];
  return c;
}
@end

@interface GridOutlineController : UIViewController
@property(nonatomic, readonly) UICollectionViewDiffableDataSource *source;
@end
@implementation GridOutlineController
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Outline";
  NSArray *folders = @[ @"Fruit", @"Vegetables", @"Drinks" ], *names = @[ @[ @"Apple", @"Banana", @"Cherry" ], @[ @"Carrot", @"Leek" ], @[ @"Coffee", @"Tea", @"Water" ] ];
  UICollectionView *v = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:[UICollectionViewCompositionalLayout layoutWithListConfiguration:[[UICollectionLayoutListConfiguration alloc] initWithAppearance:UICollectionLayoutListAppearanceInsetGrouped]]];
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:v];
  UICollectionViewCellRegistration *row = [UICollectionViewCellRegistration registrationWithCellClass:[UICollectionViewListCell class] configurationHandler:^(UICollectionViewListCell *c, NSIndexPath *p, NSString *name) {
    UIListContentConfiguration *content = [c defaultContentConfiguration];
    content.text = name;
    c.contentConfiguration = content;
    UICellAccessoryOutlineDisclosure *a = [UICellAccessoryOutlineDisclosure new];
    a.style = UICellAccessoryOutlineDisclosureStyleHeader;
    c.accessories = [folders containsObject:name] ? @[ a ] : @[];
    c.accessibilityIdentifier = [@"row-" stringByAppendingString:name];
  }];
  _source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:v cellProvider:^(UICollectionView *c, NSIndexPath *p, id item) { return [c dequeueConfiguredReusableCellWithRegistration:row forIndexPath:p item:item]; }];
  NSDiffableDataSourceSectionSnapshot *s = [NSDiffableDataSourceSectionSnapshot new];
  for (NSUInteger i = 0; i < 3; i++) { [s appendItems:@[ folders[i] ]]; [s appendItems:names[i] intoParentItem:folders[i]]; }
  [s expandItems:@[ @"Fruit" ]];
  [_source applySnapshot:s toSection:@0 animatingDifferences:NO];
}
@end
