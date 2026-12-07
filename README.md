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

## Limitations

- In release builds an initializer cannot assign the property, because the assignment calls the unavailable setter. Give the property an initial value, or assign the backing store (`self._retries = …`) in the initializer.
- swift-syntax's parser rejects `#if` around an accessor attribute, although the compiler accepts it. `assertMacroExpansion` re-parses its output, so the expansion tests compare the expanded text directly instead.
- Every client builds swift-syntax, which is slow, especially in release.

## Installation

Requires a Swift 6.2 toolchain or later.

```swift
dependencies: [
    .package(url: "https://github.com/ChristianTietze/swift-testing-seam.git", branch: "main"),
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
