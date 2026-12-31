// Names from before Swift 4.2. The compiler offers them only to targets that still build as Swift 4, as Apple's do.
@available(swift, obsoleted: 4.2, renamed: "UISwipeGestureRecognizer.Direction") public typealias UISwipeGestureRecognizerDirection = UISwipeGestureRecognizer.Direction
@available(swift, obsoleted: 4.2, renamed: "UIGestureRecognizer.State") public typealias UIGestureRecognizerState = UIGestureRecognizer.State
@available(swift, obsoleted: 4.2, renamed: "UIView.AnimationOptions") public typealias UIViewAnimationOptions = UIView.AnimationOptions
@available(swift, obsoleted: 4.2, renamed: "UIView.AnimationCurve") public typealias UIViewAnimationCurve = UIView.AnimationCurve
@available(swift, obsoleted: 4.2, renamed: "UIView.ContentMode") public typealias UIViewContentMode = UIView.ContentMode
@available(swift, obsoleted: 4.2, renamed: "UIView.AutoresizingMask") public typealias UIViewAutoresizing = UIView.AutoresizingMask
@available(swift, obsoleted: 4.2, renamed: "UIApplication.LaunchOptionsKey") public typealias UIApplicationLaunchOptionsKey = UIApplication.LaunchOptionsKey
@available(swift, obsoleted: 4.2, renamed: "UIApplication.OpenURLOptionsKey") public typealias UIApplicationOpenURLOptionsKey = UIApplication.OpenURLOptionsKey
@available(swift, obsoleted: 4.2, renamed: "UIApplication.State") public typealias UIApplicationState = UIApplication.State
@available(swift, obsoleted: 4.2, renamed: "UIControl.Event") public typealias UIControlEvents = UIControl.Event
@available(swift, obsoleted: 4.2, renamed: "UIControl.State") public typealias UIControlState = UIControl.State
@available(swift, obsoleted: 4.2, renamed: "UIButton.ButtonType") public typealias UIButtonType = UIButton.ButtonType
@available(swift, obsoleted: 4.2, renamed: "UIImage.RenderingMode") public typealias UIImageRenderingMode = UIImage.RenderingMode
@available(swift, obsoleted: 4.2, renamed: "UITableView.Style") public typealias UITableViewStyle = UITableView.Style
@available(swift, obsoleted: 4.2, renamed: "UITableView.ScrollPosition") public typealias UITableViewScrollPosition = UITableView.ScrollPosition
@available(swift, obsoleted: 4.2, renamed: "UITableView.RowAnimation") public typealias UITableViewRowAnimation = UITableView.RowAnimation
@available(swift, obsoleted: 4.2, renamed: "UITableViewCell.CellStyle") public typealias UITableViewCellStyle = UITableViewCell.CellStyle
@available(swift, obsoleted: 4.2, renamed: "UITableViewCell.AccessoryType") public typealias UITableViewCellAccessoryType = UITableViewCell.AccessoryType
@available(swift, obsoleted: 4.2, renamed: "UITableViewCell.SelectionStyle") public typealias UITableViewCellSelectionStyle = UITableViewCell.SelectionStyle
@available(swift, obsoleted: 4.2, renamed: "UITableViewCell.EditingStyle") public typealias UITableViewCellEditingStyle = UITableViewCell.EditingStyle
@available(swift, obsoleted: 4.2, renamed: "UICollectionView.ScrollDirection") public typealias UICollectionViewScrollDirection = UICollectionView.ScrollDirection
@available(swift, obsoleted: 4.2, renamed: "UICollectionView.ScrollPosition") public typealias UICollectionViewScrollPosition = UICollectionView.ScrollPosition
@available(swift, obsoleted: 4.2, renamed: "UIAlertController.Style") public typealias UIAlertControllerStyle = UIAlertController.Style
@available(swift, obsoleted: 4.2, renamed: "UIAlertAction.Style") public typealias UIAlertActionStyle = UIAlertAction.Style
@available(swift, obsoleted: 4.2, renamed: "UIActivityIndicatorView.Style") public typealias UIActivityIndicatorViewStyle = UIActivityIndicatorView.Style
@available(swift, obsoleted: 4.2, renamed: "UITextField.BorderStyle") public typealias UITextBorderStyle = UITextField.BorderStyle
@available(swift, obsoleted: 4.2, renamed: "UIBlurEffect.Style") public typealias UIBlurEffectStyle = UIBlurEffect.Style
@available(swift, obsoleted: 4.2, renamed: "NSAttributedString.Key") public typealias NSAttributedStringKey = NSAttributedString.Key
@available(swift, obsoleted: 4.2, renamed: "NSLayoutConstraint.Axis") public typealias UILayoutConstraintAxis = NSLayoutConstraint.Axis
@available(swift, obsoleted: 4.2, renamed: "NSLayoutConstraint.Attribute") public typealias NSLayoutAttribute = NSLayoutConstraint.Attribute
@available(swift, obsoleted: 4.2, renamed: "NSLayoutConstraint.Relation") public typealias NSLayoutRelation = NSLayoutConstraint.Relation
@available(swift, obsoleted: 4.2, renamed: "UITableView.automaticDimension") @MainActor public var UITableViewAutomaticDimension: CGFloat { UITableView.automaticDimension }

extension UIView {
    @available(swift, obsoleted: 4.2, renamed: "bringSubviewToFront(_:)") public func bringSubview(toFront view: UIView) { bringSubviewToFront(view) }
    @available(swift, obsoleted: 4.2, renamed: "sendSubviewToBack(_:)") public func sendSubview(toBack view: UIView) { sendSubviewToBack(view) }
}
extension UIViewController {
    @available(swift, obsoleted: 4.2, renamed: "addChild(_:)") public func addChildViewController(_ child: UIViewController) { addChild(child) }
    @available(swift, obsoleted: 4.2, renamed: "removeFromParent()") public func removeFromParentViewController() { removeFromParent() }
    @available(swift, obsoleted: 4.2, renamed: "didMove(toParent:)") public func didMove(toParentViewController parent: UIViewController?) { didMove(toParent: parent) }
    @available(swift, obsoleted: 4.2, renamed: "willMove(toParent:)") public func willMove(toParentViewController parent: UIViewController?) { willMove(toParent: parent) }
    @available(swift, obsoleted: 4.2, renamed: "children") public var childViewControllers: [UIViewController] { children }
}
extension UIApplication {
    @available(iOS, introduced: 2.0, deprecated: 10.0, renamed: "open(_:options:completionHandler:)")
    @discardableResult public func openURL(_ url: URL) -> Bool { guard canOpenURL(url) else { return false }; open(url); return true }
}

// Core Animation's constants, once plain names
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFillMode.forwards") public let kCAFillModeForwards = CAMediaTimingFillMode.forwards
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFillMode.backwards") public let kCAFillModeBackwards = CAMediaTimingFillMode.backwards
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFillMode.both") public let kCAFillModeBoth = CAMediaTimingFillMode.both
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFillMode.removed") public let kCAFillModeRemoved = CAMediaTimingFillMode.removed
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFunctionName.linear") public let kCAMediaTimingFunctionLinear = CAMediaTimingFunctionName.linear
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFunctionName.easeIn") public let kCAMediaTimingFunctionEaseIn = CAMediaTimingFunctionName.easeIn
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFunctionName.easeOut") public let kCAMediaTimingFunctionEaseOut = CAMediaTimingFunctionName.easeOut
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFunctionName.easeInEaseOut") public let kCAMediaTimingFunctionEaseInEaseOut = CAMediaTimingFunctionName.easeInEaseOut
@available(swift, obsoleted: 4.2, renamed: "CAMediaTimingFunctionName.default") public let kCAMediaTimingFunctionDefault = CAMediaTimingFunctionName.default
@available(swift, obsoleted: 4.2, renamed: "CAAnimationCalculationMode.linear") public let kCAAnimationLinear = CAAnimationCalculationMode.linear
@available(swift, obsoleted: 4.2, renamed: "CAAnimationCalculationMode.discrete") public let kCAAnimationDiscrete = CAAnimationCalculationMode.discrete
@available(swift, obsoleted: 4.2, renamed: "CAAnimationCalculationMode.paced") public let kCAAnimationPaced = CAAnimationCalculationMode.paced
@available(swift, obsoleted: 4.2, renamed: "CAAnimationCalculationMode.cubic") public let kCAAnimationCubic = CAAnimationCalculationMode.cubic
@available(swift, obsoleted: 4.2, renamed: "CAAnimationCalculationMode.cubicPaced") public let kCAAnimationCubicPaced = CAAnimationCalculationMode.cubicPaced
@available(swift, obsoleted: 4.2, renamed: "CAAnimationRotationMode.rotateAuto") public let kCAAnimationRotateAuto = CAAnimationRotationMode.rotateAuto
@available(swift, obsoleted: 4.2, renamed: "CAAnimationRotationMode.rotateAutoReverse") public let kCAAnimationRotateAutoReverse = CAAnimationRotationMode.rotateAutoReverse
@available(swift, obsoleted: 4.2, renamed: "CATransitionType.fade") public let kCATransitionFade = CATransitionType.fade
@available(swift, obsoleted: 4.2, renamed: "CATransitionType.moveIn") public let kCATransitionMoveIn = CATransitionType.moveIn
@available(swift, obsoleted: 4.2, renamed: "CATransitionType.push") public let kCATransitionPush = CATransitionType.push
@available(swift, obsoleted: 4.2, renamed: "CATransitionType.reveal") public let kCATransitionReveal = CATransitionType.reveal
@available(swift, obsoleted: 4.2, renamed: "CATransitionSubtype.fromRight") public let kCATransitionFromRight = CATransitionSubtype.fromRight
@available(swift, obsoleted: 4.2, renamed: "CATransitionSubtype.fromLeft") public let kCATransitionFromLeft = CATransitionSubtype.fromLeft
@available(swift, obsoleted: 4.2, renamed: "CATransitionSubtype.fromTop") public let kCATransitionFromTop = CATransitionSubtype.fromTop
@available(swift, obsoleted: 4.2, renamed: "CATransitionSubtype.fromBottom") public let kCATransitionFromBottom = CATransitionSubtype.fromBottom
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.resize") public let kCAGravityResize = CALayerContentsGravity.resize
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.resizeAspect") public let kCAGravityResizeAspect = CALayerContentsGravity.resizeAspect
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.resizeAspectFill") public let kCAGravityResizeAspectFill = CALayerContentsGravity.resizeAspectFill
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.center") public let kCAGravityCenter = CALayerContentsGravity.center
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.top") public let kCAGravityTop = CALayerContentsGravity.top
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.bottom") public let kCAGravityBottom = CALayerContentsGravity.bottom
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.left") public let kCAGravityLeft = CALayerContentsGravity.left
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.right") public let kCAGravityRight = CALayerContentsGravity.right
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.topLeft") public let kCAGravityTopLeft = CALayerContentsGravity.topLeft
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.topRight") public let kCAGravityTopRight = CALayerContentsGravity.topRight
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.bottomLeft") public let kCAGravityBottomLeft = CALayerContentsGravity.bottomLeft
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsGravity.bottomRight") public let kCAGravityBottomRight = CALayerContentsGravity.bottomRight
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsFilter.nearest") public let kCAFilterNearest = CALayerContentsFilter.nearest
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsFilter.linear") public let kCAFilterLinear = CALayerContentsFilter.linear
@available(swift, obsoleted: 4.2, renamed: "CALayerContentsFilter.trilinear") public let kCAFilterTrilinear = CALayerContentsFilter.trilinear
@available(swift, obsoleted: 4.2, renamed: "CAGradientLayerType.axial") public let kCAGradientLayerAxial = CAGradientLayerType.axial
@available(swift, obsoleted: 4.2, renamed: "CATextLayerTruncationMode.none") public let kCATruncationNone = CATextLayerTruncationMode.none
@available(swift, obsoleted: 4.2, renamed: "CATextLayerTruncationMode.start") public let kCATruncationStart = CATextLayerTruncationMode.start
@available(swift, obsoleted: 4.2, renamed: "CATextLayerTruncationMode.end") public let kCATruncationEnd = CATextLayerTruncationMode.end
@available(swift, obsoleted: 4.2, renamed: "CATextLayerTruncationMode.middle") public let kCATruncationMiddle = CATextLayerTruncationMode.middle
@available(swift, obsoleted: 4.2, renamed: "CATextLayerAlignmentMode.natural") public let kCAAlignmentNatural = CATextLayerAlignmentMode.natural
@available(swift, obsoleted: 4.2, renamed: "CATextLayerAlignmentMode.left") public let kCAAlignmentLeft = CATextLayerAlignmentMode.left
@available(swift, obsoleted: 4.2, renamed: "CATextLayerAlignmentMode.right") public let kCAAlignmentRight = CATextLayerAlignmentMode.right
@available(swift, obsoleted: 4.2, renamed: "CATextLayerAlignmentMode.center") public let kCAAlignmentCenter = CATextLayerAlignmentMode.center
@available(swift, obsoleted: 4.2, renamed: "CATextLayerAlignmentMode.justified") public let kCAAlignmentJustified = CATextLayerAlignmentMode.justified
@available(swift, obsoleted: 4.2, renamed: "CAScrollLayerScrollMode.none") public let kCAScrollNone = CAScrollLayerScrollMode.none
@available(swift, obsoleted: 4.2, renamed: "CAScrollLayerScrollMode.vertically") public let kCAScrollVertically = CAScrollLayerScrollMode.vertically
@available(swift, obsoleted: 4.2, renamed: "CAScrollLayerScrollMode.horizontally") public let kCAScrollHorizontally = CAScrollLayerScrollMode.horizontally
@available(swift, obsoleted: 4.2, renamed: "CAScrollLayerScrollMode.both") public let kCAScrollBoth = CAScrollLayerScrollMode.both
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerFillRule.nonZero") public let kCAFillRuleNonZero = CAShapeLayerFillRule.nonZero
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerFillRule.evenOdd") public let kCAFillRuleEvenOdd = CAShapeLayerFillRule.evenOdd
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineCap.butt") public let kCALineCapButt = CAShapeLayerLineCap.butt
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineCap.round") public let kCALineCapRound = CAShapeLayerLineCap.round
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineCap.square") public let kCALineCapSquare = CAShapeLayerLineCap.square
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineJoin.miter") public let kCALineJoinMiter = CAShapeLayerLineJoin.miter
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineJoin.round") public let kCALineJoinRound = CAShapeLayerLineJoin.round
@available(swift, obsoleted: 4.2, renamed: "CAShapeLayerLineJoin.bevel") public let kCALineJoinBevel = CAShapeLayerLineJoin.bevel
