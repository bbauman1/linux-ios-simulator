// The configurations' properties by name. Dynamic members do for `configuration.title`, but not for a plain `title` in an app's own extension of
// the struct. Mastodon has such a one. Those of buttons and backgrounds are in Configurations.swift.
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
