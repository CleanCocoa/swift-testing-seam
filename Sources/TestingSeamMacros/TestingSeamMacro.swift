import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

public struct TestingSeamMacro {
    static let defaultMessage = "Settable in DEBUG builds only"

    /// The parts of the annotated stored property that the expansions need.
    private struct StoredProperty {
        let name: String
        let type: TypeSyntax?
        let initializer: InitializerClauseSyntax?

        var storageName: String { "_\(name)" }
    }

    private static func storedProperty(
        from declaration: some DeclSyntaxProtocol,
        attribute: AttributeSyntax
    ) throws -> StoredProperty {
        guard let varDecl = declaration.as(VariableDeclSyntax.self),
              varDecl.bindingSpecifier.tokenKind == .keyword(.var)
        else {
            throw error(at: attribute, "@TestingSeam can only be applied to a 'var' property")
        }

        guard varDecl.bindings.count == 1,
              let binding = varDecl.bindings.first,
              let identifier = binding.pattern.as(IdentifierPatternSyntax.self)
        else {
            throw error(at: varDecl, "@TestingSeam requires a single, named property binding")
        }

        guard binding.accessorBlock == nil else {
            throw error(at: binding, "@TestingSeam can only be applied to a stored property, not a computed one")
        }

        guard binding.typeAnnotation != nil || binding.initializer != nil else {
            throw error(at: binding, "@TestingSeam property needs an explicit type or an initial value")
        }

        return StoredProperty(
            name: identifier.identifier.text,
            type: binding.typeAnnotation?.type.trimmed,
            initializer: binding.initializer?.trimmed
        )
    }

    private static func message(from attribute: AttributeSyntax) throws -> String {
        guard let argument = attribute.arguments?.as(LabeledExprListSyntax.self)?.first else {
            return defaultMessage
        }
        guard let literal = argument.expression.as(StringLiteralExprSyntax.self),
              let value = literal.representedLiteralValue
        else {
            throw error(at: argument, "@TestingSeam 'message' must be a plain string literal")
        }
        return value
    }

    private static func error(at node: some SyntaxProtocol, _ text: String) -> DiagnosticsError {
        DiagnosticsError(diagnostics: [
            Diagnostic(node: Syntax(node), message: MacroExpansionErrorMessage(text)),
        ])
    }
}

// MARK: - Accessors

extension TestingSeamMacro: AccessorMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        // The peer expansion reports invalid declarations; reporting here too would duplicate them.
        guard let property = try? storedProperty(from: declaration, attribute: node) else {
            return []
        }
        let storage = property.storageName
        let message = try message(from: node)

        return [
            // The init accessor lets the property keep its initial value and
            // remain assignable from initializers even though it is now computed.
            """
            @storageRestrictions(initializes: \(raw: storage))
            init(initialValue) {
                \(raw: storage) = initialValue
            }
            """,
            """
            get {
                \(raw: storage)
            }
            """,
            // `#if` is evaluated in the module that uses the macro, so it is
            // that module's DEBUG flag that decides whether the setter is usable.
            """
            #if !DEBUG
            @available(*, unavailable, message: \(literal: message))
            #endif
            set {
                \(raw: storage) = newValue
            }
            """,
        ]
    }
}

// MARK: - Backing storage

extension TestingSeamMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let property = try storedProperty(from: declaration, attribute: node)

        let typeClause = property.type.map { ": \($0)" } ?? ""
        let initClause = property.initializer.map { " = \($0.value)" } ?? ""

        return [
            "private var \(raw: property.storageName)\(raw: typeClause)\(raw: initClause)",
        ]
    }
}
