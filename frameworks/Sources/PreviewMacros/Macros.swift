import SwiftSyntax
import SwiftSyntaxMacros
/// Previews are for Xcode's canvas, and an app never shows them. The code in them is still checked, but none of it is built.
public struct PreviewMacro: DeclarationMacro {
  public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
public struct PreviewableMacro: PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
