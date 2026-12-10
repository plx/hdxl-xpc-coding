# Review instructions: decoding

These checks add to the root `REVIEW.md` and `Sources/XPCCoding/REVIEW.md` for
changes under `Sources/XPCCoding/Decoding/`.

Treat every `xpc_object_t` given to the decoder as hostile. XPC input can
cross a privilege or trust boundary between processes on one host, and the
same-build compatibility scope never relaxes malformed-input handling.

## Resource accounting

- `_XPCDecoder.decode` creates exactly one `_XPCDecodingState` per top-level
  operation, and every child decoder, container, and super decoder of that
  operation shares it. Flag a path that creates a fresh state mid-operation,
  shares state across top-level operations, or bypasses it.
- Every child traversal calls `prepareToVisitChild` (or `prepareToVisit`) with
  `depth + 1` *before* recursing, constructing a nested container, or
  extracting a value. A recursive generic single-value decode of the same
  object counts as another transition. A missing visit or depth increment is
  Important: it reopens cycle and deep-graph exhaustion.
- Container element counts are checked before enumeration. String,
  data-backed string, data, and dictionary-key byte counts are checked before
  bytes are copied or Swift strings allocated. Cumulative accounting must not
  overflow: compare against `maximum - current`, never compute
  `current + count` first.
- There is deliberately no graph prewalk, object-identity set, or cycle
  detector. Budgets measure work, so shared acyclic children are valid input,
  and cycles are bounded by the nesting limit. Adding identity tracking is a
  design change, not a fix.
- A resource-limit failure is `DecodingError.dataCorrupted` whose description
  names the exact public `ResourceLimits` property. Error text must never call
  `xpc_copy_description` or otherwise describe the hostile graph.
- Changing `ResourceLimits.standard` changes documented behavior. It must
  update `README.md`, the limits table in `reference/WireFormat.md`, and the
  fuzzing `budgets` corpus together.

## Keyed containers

- Every key is measured with a bounded `strnlen`, budget-checked, strictly
  decoded as UTF-8, and un-escaped when the throwing keyed container is
  created. `allKeys` only maps those cached strings to `Key`, and `CodingKey`
  construction is deferred until it is requested. Per-key work that can fail
  or allocate in `allKeys`, `contains(_:)`, or another non-throwing member is
  Important.
- A valid decoded key that the caller's `CodingKey` type cannot represent is
  omitted from `allKeys`; it is not an error.
- Lookups apply the same key transform the encoder applied.
  `decodeNil(forKey:)` on an absent key throws `keyNotFound`, and checking a
  present key consumes a visit.
- Coding-path pushes and pops go through `withTransientCodingKey`, so every
  thrown error reports a path that includes the failing key.

## Unkeyed containers

- `currentIndex` advances only after a successful decode (including
  `decodeNil()` returning `true`). Decoding at the end throws rather than
  returning a default, and `count` comes from the validated array count.

## Error taxonomy

The root file defines the taxonomy. Look specifically for these mistakes:

- XPC null where a nonoptional value or a keyed or unkeyed container is
  requested must be `valueNotFound`, not `typeMismatch`. This includes `Data`
  and container requests.
- The wrong XPC kind is `typeMismatch` even when a lenient coercion looks
  harmless (`XPC_TYPE_UINT64` for an `Int`, `XPC_TYPE_DOUBLE` for an integer,
  an unkeyed byte array for `Data`). The decoder accepts only the shapes the
  same revision emits.
- Correct kind with invalid content is `dataCorrupted`, never `typeMismatch`.
- Internal error types such as `XPCStringExtractionError` never escape a public
  call; they may appear only as `underlyingError`. A `catch` that converts an
  arbitrary error must not swallow errors thrown by a caller's `Decodable`
  implementation.
