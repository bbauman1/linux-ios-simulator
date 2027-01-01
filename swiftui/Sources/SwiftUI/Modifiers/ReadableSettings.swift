import Foundation

// Settings that views can read back from the environment, whether or not something here goes by them.

private struct ButtonRepeatBehaviorSettingKey: EnvironmentKey { static var defaultValue: ButtonRepeatBehavior { .automatic } }
private struct ButtonSizingSettingKey: EnvironmentKey { static var defaultValue: ButtonSizing { .automatic } }
private struct SpringLoadingBehaviorSettingKey: EnvironmentKey { static var defaultValue: SpringLoadingBehavior { .automatic } }
private struct WritingToolsBehaviorSettingKey: EnvironmentKey { static var defaultValue: WritingToolsBehavior? { nil } }
private struct MaterialActiveAppearanceSettingKey: EnvironmentKey { static var defaultValue: MaterialActiveAppearance { .automatic } }
private struct SymbolColorRenderingModeSettingKey: EnvironmentKey { static var defaultValue: SymbolColorRenderingMode? { nil } }
private struct SymbolVariableValueModeSettingKey: EnvironmentKey { static var defaultValue: SymbolVariableValueMode? { nil } }
private struct AllowedDynamicRangeSettingKey: EnvironmentKey { static var defaultValue: Image.DynamicRange? { nil } }
private struct ToolbarTitleAlignmentSettingKey: EnvironmentKey { static var defaultValue: ToolbarTitleAlignment { .automatic } }
extension EnvironmentValues {
    public internal(set) var buttonRepeatBehavior: ButtonRepeatBehavior { get { self[ButtonRepeatBehaviorSettingKey.self] } set { self[ButtonRepeatBehaviorSettingKey.self] = newValue } }
    public internal(set) var buttonSizing: ButtonSizing { get { self[ButtonSizingSettingKey.self] } set { self[ButtonSizingSettingKey.self] = newValue } }
    public internal(set) var springLoadingBehavior: SpringLoadingBehavior { get { self[SpringLoadingBehaviorSettingKey.self] } set { self[SpringLoadingBehaviorSettingKey.self] = newValue } }
    public internal(set) var writingToolsBehavior: WritingToolsBehavior? { get { self[WritingToolsBehaviorSettingKey.self] } set { self[WritingToolsBehaviorSettingKey.self] = newValue } }
    public var materialActiveAppearance: MaterialActiveAppearance { get { self[MaterialActiveAppearanceSettingKey.self] } set { self[MaterialActiveAppearanceSettingKey.self] = newValue } }
    public var symbolColorRenderingMode: SymbolColorRenderingMode? { get { self[SymbolColorRenderingModeSettingKey.self] } set { self[SymbolColorRenderingModeSettingKey.self] = newValue } }
    public var symbolVariableValueMode: SymbolVariableValueMode? { get { self[SymbolVariableValueModeSettingKey.self] } set { self[SymbolVariableValueModeSettingKey.self] = newValue } }
    public var allowedDynamicRange: Image.DynamicRange? { get { self[AllowedDynamicRangeSettingKey.self] } set { self[AllowedDynamicRangeSettingKey.self] = newValue } }
    public var toolbarTitleAlignment: ToolbarTitleAlignment { get { self[ToolbarTitleAlignmentSettingKey.self] } set { self[ToolbarTitleAlignmentSettingKey.self] = newValue } }
    /// Whether the Dynamic Island takes room from what is beside it. Only Live Activities ask.
    public var isDynamicIslandLimitedInWidth: Bool { false }
}
