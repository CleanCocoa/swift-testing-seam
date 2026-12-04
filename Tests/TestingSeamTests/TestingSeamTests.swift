import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest
import TestingSeamMacros

final class TestingSeamTests: XCTestCase {
    let macros: [String: any Macro.Type] = ["TestingSeam": TestingSeamMacro.self]

    func testExpansionWithInitialValue() {
        assertMacroExpansion(
            """
            final class Loader {
                @TestingSeam var clock: any Clock = SystemClock()
            }
            """,
            expandedSource: """
            final class Loader {
                var clock: any Clock = SystemClock() {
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
            """,
            macros: macros
        )
    }

    func testCustomMessage() {
        assertMacroExpansion(
            """
            struct S {
                @TestingSeam(message: "Tests only") var count: Int
            }
            """,
            expandedSource: """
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
            """,
            macros: macros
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
