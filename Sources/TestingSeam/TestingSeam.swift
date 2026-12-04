/// Turns a stored property into a "testing seam": it stays settable in `DEBUG`
/// builds (so tests can swap in fakes), but its setter is marked
/// `@available(*, unavailable)` in all other builds, making it effectively
/// read-only for production code.
///
/// ```swift
/// final class FeedLoader {
///     @TestingSeam var clock: any Clock = SystemClock()
/// }
///
/// // In a test target (DEBUG):
/// loader.clock = FakeClock()   // OK
///
/// // In a release build:
/// loader.clock = FakeClock()   // error: 'clock' is unavailable: Settable in DEBUG builds only
/// ```
///
/// The macro expands to a private backing store (`_clock`) plus accessors:
///
/// ```swift
/// var clock: any Clock = SystemClock() {
///     @storageRestrictions(initializes: _clock)
///     init(initialValue) { _clock = initialValue }
///     get { _clock }
///     #if !DEBUG
///     @available(*, unavailable, message: "Settable in DEBUG builds only")
///     #endif
///     set { _clock = newValue }
/// }
/// private var _clock: any Clock = SystemClock()
/// ```
///
/// Initializers cannot assign the property in non-DEBUG builds, because that
/// assignment calls the unavailable setter. Give the property an initial value,
/// or assign its backing store (`_clock = …`) in the initializer.
///
/// Because the `#if !DEBUG` check is emitted into the *using* module, it is the
/// using module's build configuration that decides, which is what you want.
///
/// - Parameter message: The message shown by the compiler when the setter is used
///   in a non-DEBUG build. Must be a plain string literal.
@attached(accessor, names: named(init), named(get), named(set))
@attached(peer, names: prefixed(_))
public macro TestingSeam(message: String = "Settable in DEBUG builds only") =
    #externalMacro(module: "TestingSeamMacros", type: "TestingSeamMacro")
