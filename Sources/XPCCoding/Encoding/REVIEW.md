# Review instructions: encoding

These checks add to the root `REVIEW.md` and `Sources/XPCCoding/REVIEW.md` for
changes under `Sources/XPCCoding/Encoding/`.

## Container state machine

- `_XPCEncoder` tracks one top-level container through `ContainerState`.
  Requesting the same keyed or unkeyed container kind again continues the
  existing XPC object; `super.encode(to:)` reusing one encoder depends on that.
  Switching kinds, or continuing a single-value container, traps because the
  `Encoder` container APIs cannot throw. A change must keep both halves: reuse
  never replaces or drops earlier entries, and an illegal transition never
  silently succeeds.
- A single-value container encodes exactly one value; a second encode throws
  `EncodingError.invalidValue`.
- A root `encode(to:)` that requests no container throws
  `EncodingError.invalidValue`, and `withTransientEncoder` throws
  `TransientEncoderError.noEncodingOccurred`. Neither may return an empty or
  default object.

## Referencing and super encoders

- `_XPCDictionaryReferencingEncoder` and `_XPCArrayReferencingEncoder`
  override only `insertIntoOutputDestination`; all container state stays in the
  shared base class. Repeated container requests through a referencing encoder
  write into the same reserved slot and never overwrite neighboring values.
- Keyed `superEncoder()` stores the superclass beneath the key `"super"`
  (passed through the active key strategy); `superEncoder(forKey:)` uses the
  caller's key; an unkeyed super encoder reserves exactly one element at its
  index. Changing any of these is a representation change.
- Nested and super encoders inherit the parent's strategies and `userInfo`
  and extend the coding path by exactly the key or index they write to.
- An array-referencing write outside the reserved index range throws rather
  than calling `xpc_array_set_value` out of bounds.

## Keys and values

- Every dictionary write goes through the key-strategy-aware helpers in
  `Sources/XPCCoding/Support/xpc_object+Support.swift`
  (`setValue(_:forKey:strategy:)`,
  `setNil`, and their overloads). A direct `xpc_dictionary_set_value` with a
  raw `withCString` key elsewhere bypasses `.percentEscape` and is Important.
- `[String: V]` and `[Int: V]` become XPC dictionaries (`Int` keys as decimal
  strings), and other key types become alternating key/value arrays. That
  behavior comes from Swift's `Dictionary` `Codable` implementation; do not
  special-case it in the encoder.
- `Data` short-circuits to one `XPC_TYPE_DATA` in `_XPCEncoder.encode` and in
  every container's generic encode path. Keep the special case at each generic
  entry point.
- Errors thrown during encoding carry the coding path of the key or index
  being encoded (covered by
  `Tests/XPCCodingTests/Suites/EncodingCodingPathTests.swift`).
- Errors thrown by a caller's `encode(to:)` propagate unchanged. Do not catch
  and wrap them in `EncodingError`
  (`Tests/XPCCodingTests/Suites/EncodingErrorSemanticsTests.swift`).

## Performance-sensitive paths

The generic `XPCEncoder.encode` entry point and its internal
`_XPCEncoder.encode`, keyed `Int` encoding, the per-key strategy read, the
direct dictionary setter, and direct `Data` conversion form the measured
inlined closure. Changes to `Details/XPCKeyedEncodingContainer.swift`, the
entry points in `XPCEncoder.swift` and `Details/_XPCEncoder.swift`, or the
setter should include `collections/large-dictionary/encode` release benchmark
evidence. Any annotation change must update `.inlining-annotations.allowlist`.
