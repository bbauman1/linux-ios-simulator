import Foundation

// MARK: What an intent offers for the parameters it is likely to be run with
public protocol PredictableIntent: AppIntent {
  associatedtype Prediction: IntentPredictionConfiguration
  @IntentPredictionsBuilder<Self> static var predictionConfiguration: Prediction { get }
}
public protocol IntentPredictionConfiguration<Intent> {
  associatedtype Intent: AppIntent
  /// The words for this intent as it is filled in now: the first prediction whose parameters all have a value.
  func _display(for intent: Intent) -> DisplayRepresentation?
}
private func filled<I: AppIntent, V>(_ intent: I, _ path: KeyPath<I, IntentParameter<V>>) -> V? {
  let parameter = intent[keyPath: path]
  return parameter._hasValue ? parameter.wrappedValue : nil
}
public struct IntentPrediction<Intent: AppIntent>: IntentPredictionConfiguration {
  private let display: (Intent) -> DisplayRepresentation?
  public init(displayRepresentation: @escaping () -> DisplayRepresentation) { display = { _ in displayRepresentation() } }
  public init<A>(parameters: KeyPath<Intent, IntentParameter<A>>, displayRepresentation: @escaping (A) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters) { return displayRepresentation(a) }; return nil }
  }
  public init<A, B>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>), displayRepresentation: @escaping (A, B) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1) { return displayRepresentation(a, b) }; return nil }
  }
  public init<A, B, C>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>), displayRepresentation: @escaping (A, B, C) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2) { return displayRepresentation(a, b, c) }; return nil }
  }
  public init<A, B, C, D>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>), displayRepresentation: @escaping (A, B, C, D) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3) { return displayRepresentation(a, b, c, d) }; return nil }
  }
  public init<A, B, C, D, E>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>), displayRepresentation: @escaping (A, B, C, D, E) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4) { return displayRepresentation(a, b, c, d, e) }; return nil }
  }
  public init<A, B, C, D, E, F>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>, KeyPath<Intent, IntentParameter<F>>), displayRepresentation: @escaping (A, B, C, D, E, F) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4), let f = filled(intent, parameters.5) { return displayRepresentation(a, b, c, d, e, f) }; return nil }
  }
  public init<A, B, C, D, E, F, G>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>, KeyPath<Intent, IntentParameter<F>>, KeyPath<Intent, IntentParameter<G>>), displayRepresentation: @escaping (A, B, C, D, E, F, G) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4), let f = filled(intent, parameters.5), let g = filled(intent, parameters.6) { return displayRepresentation(a, b, c, d, e, f, g) }; return nil }
  }
  public init<A, B, C, D, E, F, G, H>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>, KeyPath<Intent, IntentParameter<F>>, KeyPath<Intent, IntentParameter<G>>, KeyPath<Intent, IntentParameter<H>>), displayRepresentation: @escaping (A, B, C, D, E, F, G, H) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4), let f = filled(intent, parameters.5), let g = filled(intent, parameters.6), let h = filled(intent, parameters.7) { return displayRepresentation(a, b, c, d, e, f, g, h) }; return nil }
  }
  public init<A, B, C, D, E, F, G, H, I>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>, KeyPath<Intent, IntentParameter<F>>, KeyPath<Intent, IntentParameter<G>>, KeyPath<Intent, IntentParameter<H>>, KeyPath<Intent, IntentParameter<I>>), displayRepresentation: @escaping (A, B, C, D, E, F, G, H, I) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4), let f = filled(intent, parameters.5), let g = filled(intent, parameters.6), let h = filled(intent, parameters.7), let i = filled(intent, parameters.8) { return displayRepresentation(a, b, c, d, e, f, g, h, i) }; return nil }
  }
  public init<A, B, C, D, E, F, G, H, I, J>(parameters: (KeyPath<Intent, IntentParameter<A>>, KeyPath<Intent, IntentParameter<B>>, KeyPath<Intent, IntentParameter<C>>, KeyPath<Intent, IntentParameter<D>>, KeyPath<Intent, IntentParameter<E>>, KeyPath<Intent, IntentParameter<F>>, KeyPath<Intent, IntentParameter<G>>, KeyPath<Intent, IntentParameter<H>>, KeyPath<Intent, IntentParameter<I>>, KeyPath<Intent, IntentParameter<J>>), displayRepresentation: @escaping (A, B, C, D, E, F, G, H, I, J) -> DisplayRepresentation) {
    display = { intent in if let a = filled(intent, parameters.0), let b = filled(intent, parameters.1), let c = filled(intent, parameters.2), let d = filled(intent, parameters.3), let e = filled(intent, parameters.4), let f = filled(intent, parameters.5), let g = filled(intent, parameters.6), let h = filled(intent, parameters.7), let i = filled(intent, parameters.8), let j = filled(intent, parameters.9) { return displayRepresentation(a, b, c, d, e, f, g, h, i, j) }; return nil }
  }
  public func _display(for intent: Intent) -> DisplayRepresentation? { display(intent) }
}
public struct TupleIntentPrediction<Intent: AppIntent>: IntentPredictionConfiguration {
  let all: [IntentPrediction<Intent>]
  public func _display(for intent: Intent) -> DisplayRepresentation? { for one in all { if let words = one._display(for: intent) { return words } }; return nil }
}
@resultBuilder public enum IntentPredictionsBuilder<Intent: AppIntent> {
  public static func buildExpression(_ prediction: IntentPrediction<Intent>) -> IntentPrediction<Intent> { prediction }
  public static func buildBlock(_ prediction: IntentPrediction<Intent>) -> IntentPrediction<Intent> { prediction }
  public static func buildBlock(_ first: IntentPrediction<Intent>, _ second: IntentPrediction<Intent>, _ rest: IntentPrediction<Intent>...) -> TupleIntentPrediction<Intent> { TupleIntentPrediction(all: [first, second] + rest) }
}

// MARK: Measurements, and lists whose length depends on a widget's size
extension IntentParameter {
  public convenience init<U: Dimension>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, defaultValue: Double? = nil, defaultUnit: U? = nil, defaultUnitAdjustForLocale: Bool = false,
    supportsNegativeNumbers: Bool = true, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) where Value == Measurement<U> {
    self.init(title, description, defaultValue.map { Measurement(value: $0, unit: defaultUnit ?? U.baseUnit()) })
  }
  public convenience init<U: Dimension>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, defaultValue: Double? = nil, defaultUnit: U? = nil, defaultUnitAdjustForLocale: Bool = false,
    supportsNegativeNumbers: Bool = true, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) where Value == Measurement<U>? {
    self.init(title, description, defaultValue.map { .some(Measurement(value: $0, unit: defaultUnit ?? U.baseUnit())) })
  }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, size: [IntentWidgetFamily: IntentCollectionSize],
    requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, defaultValue) }
}
extension AppIntent {
  // The person agrees, as with the plain form.
  public func requestConfirmation<R: IntentResult>(result: R, confirmationActionName: ConfirmationActionName = .`continue`, showPrompt: Bool = true) async throws {}
  public func requestConfirmation<R: IntentResult>(output: R, confirmationActionName: ConfirmationActionName = .`continue`, showPrompt: Bool = true) async throws {}
  public func requestConfirmation(conditions: ConfirmationConditions = ConfirmationConditions(), actionName: ConfirmationActionName = .`continue`, dialog: IntentDialog) async throws {}
  public func requestConfirmation<Content>(conditions: ConfirmationConditions = ConfirmationConditions(), actionName: ConfirmationActionName = .`continue`, dialog: IntentDialog? = nil, showDialogAsPrompt: Bool = true, content: () -> Content) async throws {}
  public func requestConfirmation<Snippet: AppIntent>(conditions: ConfirmationConditions = ConfirmationConditions(), actionName: ConfirmationActionName = .`continue`, dialog: IntentDialog? = nil, showDialogAsPrompt: Bool = true, snippetIntent: Snippet) async throws {}
}
