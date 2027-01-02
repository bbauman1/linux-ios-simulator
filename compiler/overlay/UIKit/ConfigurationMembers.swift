// The configurations' properties by name. Dynamic members do for `configuration.title`, but not for a plain `title` in an app's own extension of
// the struct. Mastodon has such a one.
extension _UIButtonConfigurationValue {
  public var background: UIBackgroundConfiguration { get { self[dynamicMember: \.background] } set { self[dynamicMember: \.background] = newValue } }
  public var cornerStyle: CornerStyle { get { self[dynamicMember: \.cornerStyle] } set { self[dynamicMember: \.cornerStyle] = newValue } }
  public var buttonSize: Size { get { self[dynamicMember: \.buttonSize] } set { self[dynamicMember: \.buttonSize] = newValue } }
  public var baseForegroundColor: UIColor? { get { self[dynamicMember: \.baseForegroundColor] } set { self[dynamicMember: \.baseForegroundColor] = newValue } }
  public var baseBackgroundColor: UIColor? { get { self[dynamicMember: \.baseBackgroundColor] } set { self[dynamicMember: \.baseBackgroundColor] = newValue } }
  public var image: UIImage? { get { self[dynamicMember: \.image] } set { self[dynamicMember: \.image] = newValue } }
  public var preferredSymbolConfigurationForImage: UIImage.SymbolConfiguration? { get { self[dynamicMember: \.preferredSymbolConfigurationForImage] } set { self[dynamicMember: \.preferredSymbolConfigurationForImage] = newValue } }
  public var showsActivityIndicator: Bool { get { self[dynamicMember: \.showsActivityIndicator] } set { self[dynamicMember: \.showsActivityIndicator] = newValue } }
  public var title: String? { get { self[dynamicMember: \.title] } set { self[dynamicMember: \.title] = newValue } }
  public var subtitle: String? { get { self[dynamicMember: \.subtitle] } set { self[dynamicMember: \.subtitle] = newValue } }
  public var contentInsets: NSDirectionalEdgeInsets { get { self[dynamicMember: \.contentInsets] } set { self[dynamicMember: \.contentInsets] = newValue } }
  public var imagePlacement: NSDirectionalRectEdge { get { self[dynamicMember: \.imagePlacement] } set { self[dynamicMember: \.imagePlacement] = newValue } }
  public var imagePadding: CGFloat { get { self[dynamicMember: \.imagePadding] } set { self[dynamicMember: \.imagePadding] = newValue } }
  public var titlePadding: CGFloat { get { self[dynamicMember: \.titlePadding] } set { self[dynamicMember: \.titlePadding] = newValue } }
  public var titleAlignment: TitleAlignment { get { self[dynamicMember: \.titleAlignment] } set { self[dynamicMember: \.titleAlignment] = newValue } }
  public var titleLineBreakMode: NSLineBreakMode { get { self[dynamicMember: \.titleLineBreakMode] } set { self[dynamicMember: \.titleLineBreakMode] = newValue } }
  public var subtitleLineBreakMode: NSLineBreakMode { get { self[dynamicMember: \.subtitleLineBreakMode] } set { self[dynamicMember: \.subtitleLineBreakMode] = newValue } }
  public var automaticallyUpdateForSelection: Bool { get { self[dynamicMember: \.automaticallyUpdateForSelection] } set { self[dynamicMember: \.automaticallyUpdateForSelection] = newValue } }
  public var indicator: Indicator { get { self[dynamicMember: \.indicator] } set { self[dynamicMember: \.indicator] = newValue } }
}
extension UIBackgroundConfiguration {
  public var customView: UIView? { get { self[dynamicMember: \.customView] } set { self[dynamicMember: \.customView] = newValue } }
  public var image: UIImage? { get { self[dynamicMember: \.image] } set { self[dynamicMember: \.image] = newValue } }
  public var imageContentMode: UIView.ContentMode { get { self[dynamicMember: \.imageContentMode] } set { self[dynamicMember: \.imageContentMode] = newValue } }
  public var cornerRadius: CGFloat { get { self[dynamicMember: \.cornerRadius] } set { self[dynamicMember: \.cornerRadius] = newValue } }
  public var backgroundInsets: NSDirectionalEdgeInsets { get { self[dynamicMember: \.backgroundInsets] } set { self[dynamicMember: \.backgroundInsets] = newValue } }
  public var edgesAddingLayoutMarginsToBackgroundInsets: NSDirectionalRectEdge { get { self[dynamicMember: \.edgesAddingLayoutMarginsToBackgroundInsets] } set { self[dynamicMember: \.edgesAddingLayoutMarginsToBackgroundInsets] = newValue } }
  public var backgroundColor: UIColor? { get { self[dynamicMember: \.backgroundColor] } set { self[dynamicMember: \.backgroundColor] = newValue } }
  public var strokeColor: UIColor? { get { self[dynamicMember: \.strokeColor] } set { self[dynamicMember: \.strokeColor] = newValue } }
  public var strokeWidth: CGFloat { get { self[dynamicMember: \.strokeWidth] } set { self[dynamicMember: \.strokeWidth] = newValue } }
  public var strokeOutset: CGFloat { get { self[dynamicMember: \.strokeOutset] } set { self[dynamicMember: \.strokeOutset] = newValue } }
  public var visualEffect: UIVisualEffect? { get { self[dynamicMember: \.visualEffect] } set { self[dynamicMember: \.visualEffect] = newValue } }
}
extension UICollectionLayoutListConfiguration {
  public var appearance: Appearance { get { self[dynamicMember: \.appearance] } set { self[dynamicMember: \.appearance] = newValue } }
  public var showsSeparators: Bool { get { self[dynamicMember: \.showsSeparators] } set { self[dynamicMember: \.showsSeparators] = newValue } }
  public var separatorConfiguration: UIListSeparatorConfiguration { get { self[dynamicMember: \.separatorConfiguration] } set { self[dynamicMember: \.separatorConfiguration] = newValue } }
  public var backgroundColor: UIColor? { get { self[dynamicMember: \.backgroundColor] } set { self[dynamicMember: \.backgroundColor] = newValue } }
  public var headerMode: HeaderMode { get { self[dynamicMember: \.headerMode] } set { self[dynamicMember: \.headerMode] = newValue } }
  public var footerMode: FooterMode { get { self[dynamicMember: \.footerMode] } set { self[dynamicMember: \.footerMode] = newValue } }
  public var headerTopPadding: CGFloat { get { self[dynamicMember: \.headerTopPadding] } set { self[dynamicMember: \.headerTopPadding] = newValue } }
}
extension UIListContentConfiguration {
  public var image: UIImage? { get { self[dynamicMember: \.image] } set { self[dynamicMember: \.image] = newValue } }
  public var text: String? { get { self[dynamicMember: \.text] } set { self[dynamicMember: \.text] = newValue } }
  public var secondaryText: String? { get { self[dynamicMember: \.secondaryText] } set { self[dynamicMember: \.secondaryText] = newValue } }
  public var attributedText: NSAttributedString? { get { self[dynamicMember: \.attributedText] } set { self[dynamicMember: \.attributedText] = newValue } }
  public var secondaryAttributedText: NSAttributedString? { get { self[dynamicMember: \.secondaryAttributedText] } set { self[dynamicMember: \.secondaryAttributedText] = newValue } }
  public var prefersSideBySideTextAndSecondaryText: Bool { get { self[dynamicMember: \.prefersSideBySideTextAndSecondaryText] } set { self[dynamicMember: \.prefersSideBySideTextAndSecondaryText] = newValue } }
  public var directionalLayoutMargins: NSDirectionalEdgeInsets { get { self[dynamicMember: \.directionalLayoutMargins] } set { self[dynamicMember: \.directionalLayoutMargins] = newValue } }
  public var imageToTextPadding: CGFloat { get { self[dynamicMember: \.imageToTextPadding] } set { self[dynamicMember: \.imageToTextPadding] = newValue } }
  public var textToSecondaryTextHorizontalPadding: CGFloat { get { self[dynamicMember: \.textToSecondaryTextHorizontalPadding] } set { self[dynamicMember: \.textToSecondaryTextHorizontalPadding] = newValue } }
  public var textToSecondaryTextVerticalPadding: CGFloat { get { self[dynamicMember: \.textToSecondaryTextVerticalPadding] } set { self[dynamicMember: \.textToSecondaryTextVerticalPadding] = newValue } }
  public var alpha: CGFloat { get { self[dynamicMember: \.alpha] } set { self[dynamicMember: \.alpha] = newValue } }
}
extension UICellConfigurationState {
  public var isDisabled: Bool { get { self[dynamicMember: \.isDisabled] } set { self[dynamicMember: \.isDisabled] = newValue } }
  public var isHighlighted: Bool { get { self[dynamicMember: \.isHighlighted] } set { self[dynamicMember: \.isHighlighted] = newValue } }
  public var isSelected: Bool { get { self[dynamicMember: \.isSelected] } set { self[dynamicMember: \.isSelected] = newValue } }
  public var isFocused: Bool { get { self[dynamicMember: \.isFocused] } set { self[dynamicMember: \.isFocused] = newValue } }
  public var isEditing: Bool { get { self[dynamicMember: \.isEditing] } set { self[dynamicMember: \.isEditing] = newValue } }
  public var isSwiped: Bool { get { self[dynamicMember: \.isSwiped] } set { self[dynamicMember: \.isSwiped] = newValue } }
  public var isPinned: Bool { get { self[dynamicMember: \.isPinned] } set { self[dynamicMember: \.isPinned] = newValue } }
  public var isExpanded: Bool { get { self[dynamicMember: \.isExpanded] } set { self[dynamicMember: \.isExpanded] = newValue } }
  public var isReordering: Bool { get { self[dynamicMember: \.isReordering] } set { self[dynamicMember: \.isReordering] = newValue } }
  public var cellDragState: DragState { get { self[dynamicMember: \.cellDragState] } set { self[dynamicMember: \.cellDragState] = newValue } }
  public var cellDropState: DropState { get { self[dynamicMember: \.cellDropState] } set { self[dynamicMember: \.cellDropState] = newValue } }
}
extension UIViewConfigurationState {
  public var isDisabled: Bool { get { self[dynamicMember: \.isDisabled] } set { self[dynamicMember: \.isDisabled] = newValue } }
  public var isHighlighted: Bool { get { self[dynamicMember: \.isHighlighted] } set { self[dynamicMember: \.isHighlighted] = newValue } }
  public var isSelected: Bool { get { self[dynamicMember: \.isSelected] } set { self[dynamicMember: \.isSelected] = newValue } }
  public var isFocused: Bool { get { self[dynamicMember: \.isFocused] } set { self[dynamicMember: \.isFocused] = newValue } }
  public var isPinned: Bool { get { self[dynamicMember: \.isPinned] } set { self[dynamicMember: \.isPinned] = newValue } }
}
