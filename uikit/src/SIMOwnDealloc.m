// Libraries exchange a class's dealloc with one of their own, to clean up after it. At Apple each of these classes has one, so that the exchange
// concerns only its own instances. With an inherited dealloc it would concern every view, and stop the app at the first one that isn't a text view.
// These do nothing themselves: with ARC, the superclass's follows.
#import <UIKit/UIKit.h>
#define OWN(name) @implementation name (SIMOwnDealloc) - (void)dealloc {} @end
OWN(UIControl) OWN(UILabel) OWN(UIImageView) OWN(UIButton) OWN(UITextField) OWN(UITextView) OWN(UISearchBar) OWN(UISlider) OWN(UISwitch) OWN(UIPageControl)
OWN(UIScrollView) OWN(UITableView) OWN(UICollectionView) OWN(UITableViewCell) OWN(UICollectionViewCell) OWN(UIStackView) OWN(UIVisualEffectView)
OWN(UIActivityIndicatorView) OWN(UINavigationBar) OWN(UIGestureRecognizer)
OWN(UIViewController) OWN(UINavigationController) OWN(UITabBarController) OWN(UIAlertController) OWN(UIPageViewController)
