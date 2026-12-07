# TestingSeam

A Swift macro that makes a stored property settable in `DEBUG` builds and read-only everywhere else. Tests can swap in fakes; production code cannot.

This is a teaching example more than a product: it shows a conditional-compilation trick for accessors, and how to wrap it in an attached macro. The trick itself comes from the Swift Forums thread [Conditional compilation of setter](https://forums.swift.org/t/conditional-compilation-of-setter/81533/10).

## Example

```swift
import TestingSeam

final class Loader {
    @TestingSeam(message: "Tests only") var retries: Int = 3
}

let loader = Loader()
loader.retries = 5
// debug build:   OK
// release build: error: setter for 'retries' is unavailable: Tests only
```

The macro rewrites the property into accessors over a private backing store:

```swift
var retries: Int {
    @storageRestrictions(initializes: _retries)
    init(initialValue) {
        _retries = initialValue
    }
    get {
        _retries
    }
    #if !DEBUG
    @available(*, unavailable, message: "Tests only")
    #endif
    set {
        _retries = newValue
    }
}

private var _retries: Int = 3
```

The `#if !DEBUG` lands in the module that uses the macro, so that module's build configuration decides whether the setter is available.

## Caveats

- **Initializers in release:** `self.retries = …` in an `init` calls the unavailable setter, and the `init` accessor does not help; use an initial value or assign `self._retries`.
- **swift-syntax parsing:** swift-syntax rejects `#if` around an accessor attribute that the compiler accepts (still true with 604.0.0).
- **Expansion tests:** `assertMacroExpansion` fails on any swift-syntax parse error and cannot skip that check, so the tests expand with `expand(macros:)` and compare text.
- **Test harness output:** the harness moves `= value` from the property to the backing store, so expected output must not keep it on the property.
- **Duplicate diagnostics:** accessor and peer roles each run validation, so only one role may report errors.
- **DEBUG vs release:** unit tests cannot switch build configurations; `Scripts/verify-build-configurations.sh` builds a real client in both.
- **Build time:** every client builds swift-syntax; a clean release build of the fixture takes about 6 minutes.

## Installation

Requires a Swift 6.2 toolchain or later.

```swift
dependencies: [
    .package(url: "https://github.com/CleanCocoa/swift-testing-seam.git", from: "0.1.0"),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [.product(name: "TestingSeam", package: "swift-testing-seam")]
    ),
]
```

In Xcode, use File > Add Package Dependencies… with the same URL.

## Development

```sh
swift test                                # expansion and diagnostics
Scripts/verify-build-configurations.sh    # real debug and release builds of Fixtures/SeamClient
```
