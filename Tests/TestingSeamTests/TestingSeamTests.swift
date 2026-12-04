import SwiftParser
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest
import TestingSeamMacros

final class TestingSeamTests: XCTestCase {
    let macros: [String: any Macro.Type] = ["TestingSeam": TestingSeamMacro.self]

    /// Expands `source` without `assertMacroExpansion`'s re-parse, which rejects the
    /// `#if` around the setter's attribute although the compiler accepts it.
    func expanded(_ source: String) -> String {
        let context = BasicMacroExpansionContext()
        return Parser.parse(source: source)
            .expand(macros: self.macros, contextGenerator: { _ in context })
            .description
    }

    func testExpansionWithInitialValue() {
        XCTAssertEqual(
            self.expanded("""
            final class Loader {
                @TestingSeam var clock: any Clock = SystemClock()
            }
            """),
            """
            final class Loader {
                var clock: any Clock {
                    @storageRestrictions(initializes: _clock)
                    init(initialValue) {
                        _clock = initialValue
                    }
                    get {
                        _clock
                    }
                    #if !DEBUG
                    @available(*, unavailable, message: "Settable in DEBUG builds only")
                    #endif
                    set {
                        _clock = newValue
                    }
                }

                private var _clock: any Clock = SystemClock()
            }
            """
        )
    }

    func testCustomMessage() {
        XCTAssertEqual(
            self.expanded("""
            struct S {
                @TestingSeam(message: "Tests only") var count: Int
            }
            """),
            """
            struct S {
                var count: Int {
                    @storageRestrictions(initializes: _count)
                    init(initialValue) {
                        _count = initialValue
                    }
                    get {
                        _count
                    }
                    #if !DEBUG
                    @available(*, unavailable, message: "Tests only")
                    #endif
                    set {
                        _count = newValue
                    }
                }

                private var _count: Int
            }
            """
        )
    }

    func testRejectsLet() {
        assertMacroExpansion(
            """
            @TestingSeam let x = 1
            """,
            expandedSource: """
            let x = 1
            """,
            diagnostics: [
                DiagnosticSpec(message: "@TestingSeam can only be applied to a 'var' property", line: 1, column: 1),
            ],
            macros: macros
        )
    }

    func testRejectsComputedProperty() {
        assertMacroExpansion(
            """
            @TestingSeam var x: Int { 1 }
            """,
            expandedSource: """
            var x: Int { 1 }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@TestingSeam can only be applied to a stored property, not a computed one", line: 1, column: 18),
            ],
            macros: macros
        )
    }
}
