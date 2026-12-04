import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct TestingSeamPlugin: CompilerPlugin {
    let providingMacros: [any Macro.Type] = [
        TestingSeamMacro.self,
    ]
}
