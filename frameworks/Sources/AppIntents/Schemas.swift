import CoreSpotlight
import FoundationAdditions

// The macros of App Intents. A schema makes a type an intent, an entity or an enum of a known kind: its plain variables become
// parameters or properties, and it gets a name if it has none.

@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AppIntent<T: AppSchemaIntent>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
/// From iOS 27, for what belongs to no kind of app: `@AppIntent(.tool)` is an action that Siri may use as it sees fit.
@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AppIntent<T: AppSchemaIntent>(_ schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AppIntent<T: AppSchemaIntent>(_ kind: _AppSchemaIntent, schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")
@attached(memberAttribute) @attached(extension, conformances: AppIntent, AssistantSchemaIntent, ShowInAppSearchResultsIntent, OpenIntent, DeleteIntent, AudioPlaybackIntent, names: named(title))
public macro AssistantIntent<T: AssistantSchemas.Intent>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "IntentMacro")

@attached(memberAttribute) @attached(extension, conformances: AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation))
public macro AppEntity<T: AppSchemaEntity>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")
/// `@AppEntity(.generable)` is a value that Siri writes itself, so it needs neither an identity nor a query.
@attached(memberAttribute) @attached(extension, conformances: AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation), named(id), named(defaultQuery))
public macro AppEntity<T: AppSchemaEntity>(_ schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")
@attached(memberAttribute) @attached(extension, conformances: AppEntity, AssistantSchemaEntity, names: named(typeDisplayRepresentation))
public macro AssistantEntity<T: AssistantSchemas.Entity>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EntityMacro")

@attached(extension, conformances: AppEnum, AssistantSchemaEnum, names: named(typeDisplayRepresentation))
public macro AppEnum<T: AppSchemaEnum>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EnumMacro")
@attached(extension, conformances: AppEnum, AssistantSchemaEnum, names: named(typeDisplayRepresentation))
public macro AssistantEnum<T: AssistantSchemas.Enum>(schema: T) = #externalMacro(module: "AppIntentsMacros", type: "EnumMacro")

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
