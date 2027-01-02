import CoreSpotlight
import FoundationAdditions

// The macros of App Intents. A schema makes a type an intent, an entity or an enum of a known kind: its plain variables become
// parameters or properties, and it gets a name if it has none.

@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AppIntent<T: AppSchemaIntent>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AssistantIntent<T: AssistantSchemas.Intent>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")

@attached(memberAttribute) @attached(extension, conformances: AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation))
public macro AppEntity<T: AppSchemaEntity>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")
@attached(memberAttribute) @attached(extension, conformances: AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation))
public macro AssistantEntity<T: AssistantSchemas.Entity>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")

@attached(extension, conformances: AppEnum, AssistantSchemaEnum, names: named(typeDisplayRepresentation))
public macro AppEnum<T: AppSchemaEnum>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EnumMacro")
@attached(extension, conformances: AppEnum, AssistantSchemaEnum, names: named(typeDisplayRepresentation))
public macro AssistantEnum<T: AssistantSchemas.Enum>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EnumMacro")

// MARK: Tools

/// From iOS 27: an intent that Siri's model can call as it sees fit, and an entity that it writes itself, which needs neither an identity nor a query.
/// Here both only say what they are for.
public protocol ToolIntent: AppIntent {}
public protocol GenerableEntity: TransientAppEntity {}
public struct AppIntentTraits: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let tool = Self(rawValue: 1) }
public struct AppEntityTraits: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let generable = Self(rawValue: 1) }
@attached(memberAttribute) @attached(extension, conformances: ToolIntent, AppIntent, names: named(title)) public macro AppIntent(_ traits: AppIntentTraits) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
@attached(memberAttribute) @attached(extension, conformances: GenerableEntity, AppEntity, names: named(typeDisplayRepresentation)) public macro AppEntity(_ traits: AppEntityTraits) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")
@attached(memberAttribute) @attached(extension, conformances: ToolIntent, AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AppIntent<T: AppSchemaIntent>(_ traits: AppIntentTraits, schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
@attached(memberAttribute) @attached(extension, conformances: GenerableEntity, AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation))
public macro AppEntity<T: AppSchemaEntity>(_ traits: AppEntityTraits, schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")

@attached(extension, conformances: AppUnionValue, names: named(Cases), named(_case)) public macro UnionValue() = #externalMacro(module: "AppIntentsMacros", type: "UnionMacro")

extension AppUnionValue {
  /// Apple's examples don't name the type of such an enumeration, so it goes by its own name.
  public static var typeDisplayRepresentation: TypeDisplayRepresentation { TypeDisplayRepresentation(stringLiteral: "\(Self.self)") }
}

@attached(peer, names: prefixed(`$`)) public macro ComputedProperty() = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro ComputedProperty(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil) = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro ComputedProperty(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>) = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro ComputedProperty(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, customIndexingKey: CSCustomAttributeKey) = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro DeferredProperty() = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro DeferredProperty(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil) = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
@attached(peer, names: prefixed(`$`)) public macro DeferredProperty(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>) = #externalMacro(module: "AppIntentsMacros", type: "ComputedMacro")
