# Review instructions: `XPCCoding` library sources

These checks add to the root `REVIEW.md` for changes under
`Sources/XPCCoding/`. The `Decoding/` and `Encoding/` subdirectories have
their own files on top of this one.

## Organization

- Public facades, strategies, and limits live in `Encoding/XPCEncoder*.swift`,
  `Decoding/XPCDecoder*.swift`, and `XPCCodec*.swift`. The `Encoder` and
  `Decoder` machinery lives under `Encoding/Details/` and `Decoding/Details/`
  and stays `internal`. Shared helpers belong in `Support/`, and XPC
  conversion protocols in `Protocols/`. A misplaced internal type is a Nit; a
  `public` declaration under `Details/` is Important if it widens the API.
- Strategies exist in three parallel families (`XPCCodec`, `XPCEncoder`, and
  `XPCDecoder`), connected by `encodingStrategy` and `decodingStrategy`
  mappings. A new or changed case must update every relevant family, its
  `allCases`, the mapping, and the strategy-compatibility table in
  `reference/WireFormat.md`.
- Existing mixed style is known (`reference/ProjectHistory.md`). New code
  should match its surrounding "hdxl style": explicit `internal`, `// MARK:`
  sections, one labelled argument per line in multi-line calls, and doc
  comments on internal helpers that carry an invariant.

## Visibility and API surface

- Every new `public` declaration is a source-API commitment. Check that it
  belongs on a facade, codec, or protocol rather than exposing implementation,
  and that its doc comment states what it throws, its preconditions, and any
  ownership or lifetime rules.
- `@usableFromInline` widens ABI exposure; it is not an optimization hint.
  It is allowed only within the measured closure recorded in
  `.inlining-annotations.allowlist` (see `reference/InliningPolicy.md`).
  Error construction, diagnostics, validation, and container orchestration
  stay non-inlinable unless a new measurement justifies them, and each
  retained cluster keeps its adjacent "Inlining audit rationale" comment.
- The public protocols `XPCEnhancedUnkeyedEncodingContainer` and
  `XPCEnhancedSingleValueEncodingContainer` can be adopted by other modules.
  Adding a requirement without a default implementation breaks source.
  Changing a documented requirement contract breaks behavior even when it
  compiles. Making an internal conversion protocol (`XPCObjectExtractable`,
  `LosslessXPCObjectConvertible`, `XPCBinaryDataRepresentationConvertible`)
  public is a new API commitment and needs the full source-API steps.

## Concurrency and state

- `XPCCodec`, `XPCCodec.Configuration`, every strategy enum, and
  `XPCDecoder.ResourceLimits` are `Sendable` value types. `XPCEncoder`,
  `XPCDecoder`, the internal coders, and the containers are deliberately
  non-`Sendable` and scoped to one operation. Thread safety comes from
  snapshotting immutable configuration and creating fresh per-operation state,
  so flag any cache, lock, global, static mutable state, `@unchecked Sendable`,
  or `nonisolated(unsafe)`.
- Each top-level operation copies facade properties (strategies, `userInfo`,
  `resourceLimits`) into locals before doing any work. Mutating a facade
  between operations must never affect an operation in progress, and copies of
  a codec must never share state.
- `userInfo` reaches every nested and super coder unchanged and is never
  serialized into the XPC object.

## Traps versus thrown errors

- `preconditionFailure` and `fatalError` are acceptable for internal
  invariants, for documented preconditions on configuration initializers (for
  example `ResourceLimits` fields being nonnegative), and for misuse that the
  non-throwing `Encoder` container APIs cannot report (for example switching
  container kinds on one encoder). A trap reachable from decoder input, or
  from a value supplied during an encode or decode (pointer/count pairs,
  strings, numeric ranges), must be a thrown `DecodingError` or
  `EncodingError` instead; that is Important.
- `infalliblyUnwrap(_:explanation:)` documents a `nil` that cannot happen. Its
  explanation must name a real invariant. Using it where `nil` depends on
  input, or on libxpc legitimately failing for an unusual object, is
  Important.
- A `swiftlint:disable` comment in `Sources/` needs a stated reason on the
  same or preceding line.

## Unsafe memory and libxpc

- Never perform a typed load from XPC-managed storage. Check the exact length
  first, then use `loadUnaligned` or copy the bytes; XPC data pointers carry no
  alignment guarantee.
- Read XPC string values by `xpc_string_get_length`, not `strlen`. Bound
  dictionary-key scans with `strnlen` at the remaining string budget.
- A pointer obtained inside `withCString`, `withUnsafeBytes`,
  `span.withUnsafeBytes`, or a similar closure must not escape it. XPC must
  copy the bytes before the public method returns, and the library must never
  retain a caller's pointer.
- `Data(bytesNoCopy:count:deallocator:)` must pair with a deallocator that
  matches the allocation, and every early return must free what was
  allocated.
- Every public pointer/count entry point calls `validateUnsafePointerCount`
  (count at least zero; a non-nil pointer whenever count is positive) before
  reading the pointer, before calling libxpc, and before writing anything into
  the container. The XPC fast path and the fallback path for other encoders
  (which encodes an equivalent `Data`) must enforce identical contracts and
  produce interchangeable results. A new overload should be offered
  consistently across the keyed, unkeyed, and single-value extension families,
  or the pull request should say why one family does not apply.

## Numeric and `Data` representation

- Signed integers up to 64 bits encode as `XPC_TYPE_INT64`, and unsigned ones
  as `XPC_TYPE_UINT64`. Decoding never coerces between the two kinds, and it
  range-checks the requested type (out of range is `dataCorrupted`).
- `Float16` and `Float` widen exactly to `XPC_TYPE_DOUBLE`. Decoding narrows
  only when exact (signed zero, subnormals, and infinities preserved; any NaN
  accepted as a NaN) and otherwise rejects.
- `Int128` and `UInt128` are exactly 16 target-native bytes in one
  `XPC_TYPE_DATA`, with no byte swapping. Decoding checks the 16-byte length
  before reading.
- `Data` is one `XPC_TYPE_DATA` at every generic boundary (root, keyed,
  unkeyed, single-value, and nested generic positions). Any path where `Data`
  falls through to its standard unkeyed byte-array `Codable` implementation is
  a representation regression.

## Strings

On top of the root file's string rules:

- The percent-escape preallocation scans in `Support/String+Support.swift` and
  the key setter in `Support/xpc_object+Support.swift` are part of the
  measured inlined closure. Changes there need release benchmark evidence for
  the short-key and 4 KiB-key string-key scenarios.
- `.throwOnDiscovery` throws `EncodingError.invalidValue` before any XPC object
  is created.
- Data-backed strings delegate to Foundation's `.utf8`, `.utf16`, and `.utf32`
  conversions without adding BOM handling or byte-order normalization.
