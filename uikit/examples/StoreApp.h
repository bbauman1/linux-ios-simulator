// test-apps/06-store-uikit in Objective-C.
#pragma once
#import <UIKit/UIKit.h>
@interface Product : NSObject
@property(nonatomic) NSInteger ident;
@property(nonatomic, copy) NSString *name, *image, *summary;
@property(nonatomic) double price;
@property(nonatomic) BOOL featured;
@end
@implementation Product
+ (NSArray<Product *> *)load:(NSString *)file {
  NSMutableArray *a = [NSMutableArray new];
  NSData *data = [NSData dataWithContentsOfFile:file];
  if (data) for (NSDictionary *d in [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL]) {
    Product *p = [self new];
    p.ident = [d[@"id"] integerValue]; p.name = d[@"name"]; p.image = d[@"image"]; p.summary = d[@"summary"]; p.price = [d[@"price"] doubleValue]; p.featured = [d[@"featured"] boolValue];
    [a addObject:p];
  }
  return a;
}
@end
static NSString *Price(double p) { return [NSString stringWithFormat:@"$%.2f", p]; }

@interface CartLine : NSObject
@property(nonatomic) Product *product;
@property(nonatomic) NSInteger quantity;
@end
@implementation CartLine
@end
@interface Cart : NSObject
@property(nonatomic) NSMutableArray<CartLine *> *lines;
@property(nonatomic) NSMutableArray<void (^)(NSArray<CartLine *> *)> *watchers;
@end
@implementation Cart
- (instancetype)init { if ((self = [super init])) { _lines = [NSMutableArray new]; _watchers = [NSMutableArray new]; } return self; }
- (void)watch:(void (^)(NSArray<CartLine *> *))w { [_watchers addObject:[w copy]]; w(_lines); }
- (void)changed { for (void (^w)(NSArray *) in _watchers) w(_lines); }
- (void)add:(Product *)p quantity:(NSInteger)q {
  for (CartLine *l in _lines) if (l.product == p) { l.quantity += q; [self changed]; return; }
  CartLine *l = [CartLine new];
  l.product = p; l.quantity = q;
  [_lines addObject:l];
  [self changed];
}
- (void)clear { [_lines removeAllObjects]; [self changed]; }
@end

@interface ProductPage : UIViewController
@end
@implementation ProductPage { Product *_product; Cart *_cart; UIStepper *_stepper; UILabel *_quantity; }
- (instancetype)initWithProduct:(Product *)p cart:(Cart *)c {
  if ((self = [super initWithNibName:nil bundle:nil])) { _product = p; _cart = c; self.hidesBottomBarWhenPushed = YES; }
  return self;
}
- (UILabel *)label:(NSString *)t style:(UIFontTextStyle)s { UILabel *l = [UILabel new]; l.text = t; if (s) l.font = [UIFont preferredFontForTextStyle:s]; return l; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = _product.name;
  self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UIImageView *image = [[UIImageView alloc] initWithImage:[UIImage imageNamed:_product.image]];
  image.contentMode = UIViewContentModeScaleAspectFill;
  image.clipsToBounds = YES;
  UILabel *name = [self label:_product.name style:UIFontTextStyleTitle1], *price = [self label:Price(_product.price) style:UIFontTextStyleTitle3], *summary = [self label:_product.summary style:UIFontTextStyleBody];
  name.accessibilityIdentifier = @"productName";
  price.textColor = UIColor.secondaryLabelColor;
  summary.numberOfLines = 0;
  _stepper = [UIStepper new];
  _stepper.minimumValue = 1; _stepper.maximumValue = 10;
  _stepper.accessibilityIdentifier = @"quantity";
  [_stepper addTarget:self action:@selector(quantityChanged) forControlEvents:UIControlEventValueChanged];
  _quantity = [UILabel new];
  _quantity.accessibilityIdentifier = @"quantityLabel";
  [self quantityChanged];
  UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[ _quantity, _stepper ]];
  row.distribution = UIStackViewDistributionEqualSpacing;
  UIStackView *text = [[UIStackView alloc] initWithArrangedSubviews:@[ name, price, summary, row ]];
  text.axis = UILayoutConstraintAxisVertical;
  text.spacing = 12;
  UIScrollView *scroll = [UIScrollView new];
  scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAlways;
  [scroll addSubview:image];
  [scroll addSubview:text];
  UIButtonConfiguration *c = [UIButtonConfiguration borderedProminentButtonConfiguration];
  c.title = @"Add to Cart";
  c.buttonSize = UIButtonConfigurationSizeLarge;
  UIButton *button = [UIButton buttonWithConfiguration:c primaryAction:nil];
  button.accessibilityIdentifier = @"addToCart";
  [button addTarget:self action:@selector(addToCart) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:scroll];
  [self.view addSubview:button];
  for (UIView *v in @[ scroll, button, image, text ]) v.translatesAutoresizingMaskIntoConstraints = NO;
  UILayoutGuide *content = scroll.contentLayoutGuide;
  UIView *v = self.view;
  [NSLayoutConstraint activateConstraints:@[
    [button.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
    [button.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
    [button.bottomAnchor constraintEqualToAnchor:v.safeAreaLayoutGuide.bottomAnchor constant:-8],
    [scroll.topAnchor constraintEqualToAnchor:v.topAnchor],
    [scroll.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
    [scroll.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
    [scroll.bottomAnchor constraintEqualToAnchor:button.topAnchor constant:-8],
    [image.topAnchor constraintEqualToAnchor:content.topAnchor],
    [image.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
    [image.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
    [image.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
    [image.heightAnchor constraintEqualToConstant:320],
    [text.topAnchor constraintEqualToAnchor:image.bottomAnchor constant:16],
    [text.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:16],
    [text.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-16],
    [text.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16],
  ]];
}
- (void)quantityChanged { _quantity.text = [NSString stringWithFormat:@"Quantity: %d", (int)_stepper.value]; }
- (void)addToCart { [_cart add:_product quantity:(NSInteger)_stepper.value]; [self.navigationController popViewControllerAnimated:YES]; }
@end

@interface HeaderLabelView : UICollectionReusableView
@property(nonatomic) UILabel *label;
@end
@implementation HeaderLabelView
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _label = [UILabel new];
    _label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    _label.frame = self.bounds;
    _label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_label];
  }
  return self;
}
@end
@interface ProductCell : UICollectionViewCell
@end
@implementation ProductCell { UIImageView *_image; UILabel *_name, *_price; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _image = [UIImageView new]; _name = [UILabel new]; _price = [UILabel new];
    _image.contentMode = UIViewContentModeScaleAspectFill;
    _image.clipsToBounds = YES;
    _image.layer.cornerRadius = 14;
    _image.layer.cornerCurve = kCACornerCurveContinuous;
    _name.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    _price.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    _price.textColor = UIColor.secondaryLabelColor;
    [_image setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    [_image setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:@[ _image, _name, _price ]];
    s.axis = UILayoutConstraintAxisVertical;
    s.spacing = 4;
    s.frame = self.contentView.bounds;
    s.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.contentView addSubview:s];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
  }
  return self;
}
- (void)show:(Product *)p ident:(NSString *)i {
  _image.image = [UIImage imageNamed:p.image];
  _name.text = p.name;
  _price.text = Price(p.price);
  self.accessibilityLabel = [NSString stringWithFormat:@"%@, %@", p.name, Price(p.price)];
  self.accessibilityIdentifier = i;
}
@end

@interface ShopPage : UICollectionViewController
@end
@implementation ShopPage { Cart *_cart; NSArray<Product *> *_products; NSString *_file; }
- (instancetype)initWithCart:(Cart *)c file:(NSString *)f {
  UICollectionViewLayout *l = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^(NSInteger n, id<NSCollectionLayoutEnvironment> e) {
    BOOL featured = n == 0;
    CGFloat column = (e.container.effectiveContentSize.width - 48) / 2;
    NSCollectionLayoutDimension *full = [NSCollectionLayoutDimension fractionalWidthDimension:1];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:featured ? full : [NSCollectionLayoutDimension absoluteDimension:column] heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]]];
    NSCollectionLayoutGroup *g = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:featured ? [NSCollectionLayoutDimension absoluteDimension:260] : full heightDimension:[NSCollectionLayoutDimension absoluteDimension:featured ? 200 : 230]] repeatingSubitem:item count:featured ? 1 : 2];
    g.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:16];
    NSCollectionLayoutSection *s = [NSCollectionLayoutSection sectionWithGroup:g];
    s.interGroupSpacing = 16;
    s.contentInsets = NSDirectionalEdgeInsetsMake(8, 16, 24, 16);
    if (featured) s.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPaging;
    s.boundarySupplementaryItems = @[ [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:full heightDimension:[NSCollectionLayoutDimension absoluteDimension:30]] elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop] ];
    return s;
  }];
  if ((self = [super initWithCollectionViewLayout:l])) { _cart = c; _file = f; }
  return self;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Shop";
  [self.collectionView registerClass:[ProductCell class] forCellWithReuseIdentifier:@"product"];
  [self.collectionView registerClass:[HeaderLabelView class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"header"];
  dispatch_async(dispatch_get_main_queue(), ^{ self->_products = [Product load:self->_file]; [self.collectionView reloadData]; });
}
- (NSArray<Product *> *)in:(NSInteger)s { return s ? _products : [_products filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"featured == YES"]]; }
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)c { return _products.count ? 2 : 0; }
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return (NSInteger)[self in:s].count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)p {
  ProductCell *cell = [c dequeueReusableCellWithReuseIdentifier:@"product" forIndexPath:p];
  Product *t = [self in:p.section][(NSUInteger)p.item];
  [cell show:t ident:[NSString stringWithFormat:@"%@-%d", p.section ? @"all" : @"featured", (int)t.ident]];
  return cell;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)c viewForSupplementaryElementOfKind:(NSString *)k atIndexPath:(NSIndexPath *)p {
  HeaderLabelView *h = [c dequeueReusableSupplementaryViewOfKind:k withReuseIdentifier:@"header" forIndexPath:p];
  h.label.text = p.section ? @"Everything" : @"Featured";
  return h;
}
- (void)collectionView:(UICollectionView *)c didSelectItemAtIndexPath:(NSIndexPath *)p {
  [self.navigationController pushViewController:[[ProductPage alloc] initWithProduct:[self in:p.section][(NSUInteger)p.item] cart:_cart] animated:YES];
}
@end

@interface CartPage : UITableViewController
@end
@implementation CartPage { Cart *_cart; NSArray<CartLine *> *_lines; }
- (instancetype)initWithCart:(Cart *)c { if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) _cart = c; return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Cart";
  __weak CartPage *me = self;
  [_cart watch:^(NSArray<CartLine *> *l) { CartPage *s = me; if (s) { s->_lines = [l copy]; [s.tableView reloadData]; } }];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return _lines.count ? 3 : 1; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return s == 0 && _lines.count ? (NSInteger)_lines.count : 1; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *cell = [UITableViewCell new];
  UIListContentConfiguration *c = [UIListContentConfiguration valueCellConfiguration];
  if (!_lines.count) { c.text = @"Your cart is empty"; cell.accessibilityIdentifier = @"emptyCart"; }
  else if (p.section == 0) {
    CartLine *l = _lines[(NSUInteger)p.row];
    c = [UIListContentConfiguration subtitleCellConfiguration];
    c.text = l.product.name;
    c.secondaryText = [NSString stringWithFormat:@"%d × %@", (int)l.quantity, Price(l.product.price)];
    c.image = [UIImage imageNamed:l.product.image];
    c.imageProperties.maximumSize = CGSizeMake(44, 44);
    c.imageProperties.cornerRadius = 8;
    cell.accessibilityIdentifier = [NSString stringWithFormat:@"line-%d", (int)l.product.ident];
  } else if (p.section == 1) {
    double sum = 0;
    for (CartLine *l in _lines) sum += l.product.price * l.quantity;
    c.text = @"Total"; c.secondaryText = Price(sum);
    cell.accessibilityIdentifier = @"total";
  } else {
    c.text = @"Check Out"; c.textProperties.color = UIColor.tintColor;
    cell.accessibilityIdentifier = @"checkout";
  }
  cell.selectionStyle = _lines.count && p.section == 2 ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
  cell.contentConfiguration = c;
  return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
  [t deselectRowAtIndexPath:p animated:YES];
  if (p.section != 2) return;
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Order Placed" message:@"This is a test app, so nothing was charged." preferredStyle:UIAlertControllerStyleAlert];
  Cart *cart = _cart;
  [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { [cart clear]; }]];
  [self presentViewController:a animated:YES completion:nil];
}
@end

@interface StoreTabs : UITabBarController
@property(nonatomic, copy) NSString *file;
@end
@implementation StoreTabs { Cart *_cart; }
- (instancetype)initWithFile:(NSString *)f { if ((self = [super initWithNibName:nil bundle:nil])) { _file = f; _cart = [Cart new]; } return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  UINavigationController *shop = [[UINavigationController alloc] initWithRootViewController:[[ShopPage alloc] initWithCart:_cart file:_file]];
  shop.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Shop" image:[UIImage systemImageNamed:@"bag"] tag:0];
  UINavigationController *cart = [[UINavigationController alloc] initWithRootViewController:[[CartPage alloc] initWithCart:_cart]];
  cart.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Cart" image:[UIImage systemImageNamed:@"cart"] tag:1];
  for (UINavigationController *n in @[ shop, cart ]) n.navigationBar.prefersLargeTitles = YES;
  self.viewControllers = @[ shop, cart ];
  __weak UINavigationController *tab = cart;
  [_cart watch:^(NSArray<CartLine *> *lines) {
    NSInteger n = 0;
    for (CartLine *l in lines) n += l.quantity;
    tab.tabBarItem.badgeValue = n ? [NSString stringWithFormat:@"%d", (int)n] : nil;
  }];
}
@end
