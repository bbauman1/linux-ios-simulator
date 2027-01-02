// An app that starts from a storyboard. The files in Board.app are written by hand in the format of
// contracts/compiled-nibs.md. Usage: Board [output folder for screenshots]
#import <SIMHost.h>

static int gFailures, gChecks;
#define CHECK(cond) do { gChecks++; if (!(cond)) { gFailures++; fprintf(stderr, "FAIL line %d: %s\n", __LINE__, #cond); } } while (0)
static NSMutableArray *gLog;

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
@end
// Has a window of its own class ready and ignores the one it is given, as Vocable's does.
@interface ReadyWindow : UIWindow @end
@implementation ReadyWindow @end
@interface ReadyDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation ReadyDelegate { ReadyWindow *_own; }
- (UIWindow *)window { if (!_own) _own = [[ReadyWindow alloc] initWithFrame:UIScreen.mainScreen.bounds]; return _own; }
- (void)setWindow:(UIWindow *)w { [gLog addObject:@"ignored"]; }
@end
@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)x options:(UISceneConnectionOptions *)o { [gLog addObject:self.window.rootViewController ? @"window" : @"no window"]; }
@end
// A property of UIView declared again gets its own variable, as SVProgressHUD expects.
@interface OwnColorView : UIView @property(nonatomic, strong) UIColor *backgroundColor; @end
@implementation OwnColorView
- (BOOL)keepsOwnColor { self.backgroundColor = UIColor.redColor; return _backgroundColor == UIColor.redColor && !self.layer.backgroundColor; }
@end
@interface MarkView : UIView
@property(nonatomic) NSInteger mark;
@end
@implementation MarkView
- (instancetype)initWithFrame:(CGRect)f { [gLog addObject:@"initWithFrame"]; return [super initWithFrame:f]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) [gLog addObject:@"initWithCoder"]; return self; }
- (void)awakeFromNib { [super awakeFromNib]; [gLog addObject:[NSString stringWithFormat:@"awake %d", (int)_mark]]; }
@end
@interface HomeController : UIViewController
@property(nonatomic, weak) IBOutlet UILabel *countLabel;
@property(nonatomic, weak) IBOutlet MarkView *mark;
@property(nonatomic, strong) IBOutletCollection(UIButton) NSArray *buttons;
@end
@implementation HomeController { int _count; }
- (void)viewDidLoad { [super viewDidLoad]; CHECK(_countLabel && _mark && _buttons.count == 2); [gLog addObject:@"viewDidLoad"]; }
- (IBAction)increment:(id)s { _countLabel.text = [NSString stringWithFormat:@"Count: %d", ++_count]; }
- (IBAction)unwindHome:(UIStoryboardSegue *)s { [gLog addObject:s.identifier]; }
- (void)prepareForSegue:(UIStoryboardSegue *)s sender:(id)x { [gLog addObject:s.identifier]; }
@end
@interface OwnBar : UINavigationBar
@end
@implementation OwnBar
@end
// An action that every controller has, as IBAnimatable and many apps write it.
@interface UIViewController (Back)
- (IBAction)goBack:(UIStoryboardSegue *)s;
@end
@implementation UIViewController (Back)
- (IBAction)goBack:(UIStoryboardSegue *)s { [gLog addObject:[NSString stringWithFormat:@"to %@", self.title]]; }
@end
@interface RowCell : UITableViewCell
@property(nonatomic, weak) IBOutlet UILabel *rowLabel;
@end
@implementation RowCell
@end
@interface ListController : UITableViewController
@end
@implementation ListController
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 30; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  RowCell *c = (RowCell *)[t dequeueReusableCellWithIdentifier:@"row" forIndexPath:p];
  c.rowLabel.text = [NSString stringWithFormat:@"Row %d", (int)p.row];
  return c;
}
@end
@interface SheetController : UITableViewController
@end
@implementation SheetController
@end
@interface BadgeViewController : UIViewController
@property(nonatomic, weak) IBOutlet UILabel *badge;
@end
@implementation BadgeViewController
- (instancetype)init { return [super initWithNibName:nil bundle:nil]; }  // as Swift apps do; must not call itself
@end

static void Tap(NSString *name) {
  NSArray *f = SIMHostFindElement(name)[@"frame"];
  CHECK(f);
  SIMHostTap(CGPointMake([f[0] doubleValue] + [f[2] doubleValue] / 2, [f[1] doubleValue] + [f[3] doubleValue] / 2));
  SIMHostAdvance(1);
}
@interface UIApplication (Opening)
- (UIWindow *)simOpen:(UIStoryboard *)board scene:(UIWindowScene *)scene for:(id)delegate;
@end
int main(int argc, char **argv) {
  @autoreleasepool {
    NSString *dir = argc > 1 ? @(argv[1]) : @"/tmp/uikit-out";
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    gLog = [NSMutableArray new];
    SIMHostLaunch(@"AppDelegate");
    SIMHostAdvance(0.1);
    NSArray *want = @[ @"window", @"initWithCoder", @"awake 7", @"viewDidLoad" ];
    CHECK([gLog isEqual:want]);
    CHECK([[OwnColorView new] keepsOwnColor]);
    if (![gLog isEqual:want]) NSLog(@"%@", gLog);
    UIWindow *w = UIApplication.sharedApplication.windows.firstObject;
    UINavigationController *n = (UINavigationController *)w.rootViewController;
    CHECK([n isKindOfClass:[UINavigationController class]] && [n.topViewController isKindOfClass:[HomeController class]]);
    CHECK(((HomeController *)n.topViewController).mark.layer.cornerRadius == 5);
    CHECK([n.navigationBar.standardAppearance.backgroundColor isEqual:[UIColor colorWithRed:1 green:0 blue:0 alpha:1]]);
    CHECK([n.navigationBar.titleTextAttributes[NSForegroundColorAttributeName] isEqual:[UIColor colorWithRed:0 green:1 blue:0 alpha:1]]);
    CHECK([SIMHostFindElement(@"Two")[@"value"] isEqual:@"1"] && [SIMHostFindElement(@"sw")[@"value"] isEqual:@"1"]);
    Tap(@"Add one"); Tap(@"Add one");
    CHECK([SIMHostFindElement(@"count")[@"label"] isEqual:@"Count: 2"]);
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"board-home.png"]);

    Tap(@"Open list");
    CHECK([gLog.lastObject isEqual:@"open"] && n.viewControllers.count == 2);
    // A new page knows the segue of its row template, though it has no row yet.
    UIViewController *fresh = [[UIStoryboard storyboardWithName:@"Main" bundle:nil] instantiateViewControllerWithIdentifier:@"List"];
    [fresh loadViewIfNeeded]; [n pushViewController:fresh animated:NO];
    [fresh performSegueWithIdentifier:@"again" sender:nil]; SIMHostAdvance(1);
    CHECK(n.viewControllers.count == 4);
    [n popToViewController:n.viewControllers[1] animated:NO]; SIMHostAdvance(0.5);
    UITableView *t = ((UITableViewController *)n.topViewController).tableView;
    CHECK([t.visibleCells.firstObject isKindOfClass:[RowCell class]] && SIMHostFindElement(@"Row 3"));
    CHECK(fabs([t rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].size.height - 60.5) < 1.5);  // decided by its constraints
    SIMHostSwipe(CGPointMake(200, 700), CGPointMake(200, 200), 0.3);
    SIMHostAdvance(2);
    CHECK(!SIMHostFindElement(@"Row 0"));
    // Every controller has the action, the navigation controller too. The page before is the one that gets it.
    n.viewControllers[0].title = @"Home"; n.title = @"Bars";
    [n.topViewController performSegueWithIdentifier:@"up" sender:nil];
    SIMHostAdvance(1);
    CHECK([gLog.lastObject isEqual:@"to Home"] && n.viewControllers.count == 1);
    // At the root of a presented navigation controller, it goes back to the page that presented it.
    UINavigationController *own = [[UINavigationController alloc] initWithRootViewController:[[UIStoryboard storyboardWithName:@"Main" bundle:nil] instantiateViewControllerWithIdentifier:@"List"]];
    own.title = @"Own"; [n presentViewController:own animated:NO completion:nil]; SIMHostAdvance(0.5);
    [own.topViewController performSegueWithIdentifier:@"up" sender:nil]; SIMHostAdvance(1);
    CHECK([gLog.lastObject isEqual:@"to Home"] && !n.presentedViewController);

    Tap(@"Add");
    CHECK([n.presentedViewController isKindOfClass:[SheetController class]]);
    CHECK(SIMHostFindElement(@"Version") && SIMHostFindElement(@"1.0"));
    SIMHostWritePNG([dir stringByAppendingPathComponent:@"board-sheet.png"]);
    Tap(@"Done");
    CHECK([gLog.lastObject isEqual:@"back"] && !n.presentedViewController);
    // The same where the page that takes the unwind is two levels down, in a navigation controller inside a tab bar.
    [gLog removeAllObjects];
    CHECK([n.navigationBar isKindOfClass:[OwnBar class]] && n.navigationBar.window && n.navigationBar.items.count == 1);
    UITabBarController *tabs = [UITabBarController new];
    w.rootViewController = tabs;
    tabs.viewControllers = @[ n ];
    SIMHostAdvance(0.1);
    Tap(@"Add");
    CHECK(tabs.presentedViewController);
    Tap(@"Done");
    CHECK([gLog.lastObject isEqual:@"back"] && !tabs.presentedViewController);

    UIStoryboard *s = [UIStoryboard storyboardWithName:@"Main" bundle:nil];
    CHECK([[s instantiateViewControllerWithIdentifier:@"List"] isKindOfClass:[ListController class]]);
    // Pages have the screen's size in viewDidLoad, whatever size they were designed in.
    UIViewController *list = [s instantiateViewControllerWithIdentifier:@"List"]; list.view.hidden = NO;
    CHECK(CGSizeEqualToSize(list.view.frame.size, UIScreen.mainScreen.bounds.size));
    BadgeViewController *b = [BadgeViewController new];
    [b loadViewIfNeeded];
    CHECK([b.badge.text isEqual:@"Badge"] && b.view.bounds.size.width == 120);
    CHECK(b.badge.userInteractionEnabled);  // unless the file says no
    UIVisualEffectView *blur = (UIVisualEffectView *)b.view.subviews.lastObject;
    CHECK([blur isKindOfClass:[UIVisualEffectView class]] && [blur.effect isEqual:[UIBlurEffect effectWithStyle:UIBlurEffectStyleLight]] && blur.frame.origin.x == 60);
    // A page from a storyboard in a framework, whose own view says that constraints place it, fills the container that holds it.
    UIViewController *holder = [[UIStoryboard storyboardWithName:@"Holder" bundle:nil] instantiateInitialViewController];
    w.rootViewController = holder; SIMHostAdvance(0.1);
    UIViewController *part = holder.childViewControllers.firstObject;
    CHECK([part.title isEqual:@"From the framework"] && CGRectEqualToRect([part.view convertRect:part.view.bounds toView:holder.view], CGRectMake(20, 300, 200, 40)));
    // A main storyboard goes into the window that the delegate has ready.
    ReadyDelegate *ready = [ReadyDelegate new]; UIStoryboard *board = [UIStoryboard storyboardWithName:@"Main" bundle:nil];
    UIWindow *opened = [UIApplication.sharedApplication simOpen:board scene:nil for:ready];
    CHECK(opened == ready.window && [opened isKindOfClass:[ReadyWindow class]] && opened.rootViewController && ![gLog.lastObject isEqual:@"ignored"]);
    printf("%d checks, %d failed\n", gChecks, gFailures);
  }
  return gFailures != 0;
}
