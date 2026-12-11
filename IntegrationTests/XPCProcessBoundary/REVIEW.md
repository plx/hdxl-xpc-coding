# Review instructions: same-host XPC process-boundary fixture

These checks add to the root `REVIEW.md` and `IntegrationTests/REVIEW.md` for
changes under `IntegrationTests/XPCProcessBoundary/`. The fixture proves that
XPCCoding's documented object trees survive libxpc serialization across a real
local process boundary inside an application-owned request/reply protocol.

- **The application owns the envelope.** Outer request and reply dictionaries,
  operation names, and error replies belong to
  `Sources/XPCCodingXPCIntegrationProtocol`. XPCCoding roots travel beneath
  the fixture's own keys. A change that adds a library-owned envelope, a
  reserved key, a format version, or negotiation metadata contradicts the
  representation contract.
- **Physical shapes are checked on the peer.** The service verifies the XPC
  kinds it receives before decoding, and the client verifies peer-observed
  kinds against `reference/WireFormat.md`. A change to a payload must keep both
  checks and keep them in step with the contract; asserting only decoded
  values is not enough.
- **Co-built and co-deployed.** Client and service depend on the same local
  checkout, build in one SwiftPM invocation, and ship in one temporary
  application bundle. Do not introduce separately built peers, version skew,
  or persisted payloads.
- **Bounded and deterministic.** Every request keeps its five-second deadline
  with a timeout message that names the failing operation. Every client
  connection is cancelled deterministically. The interrupted-service case
  must produce `XPC_ERROR_CONNECTION_INTERRUPTED` without killing or hanging
  the client. Coverage of missing operations and wrong root shapes (bounded
  application-error replies) stays.
- **Process identity.** The client checks that the service's declared PID and
  the libxpc-observed PID agree and differ from its own, so the test cannot
  pass in-process.
- **Minimal privilege.** The service stays an application-private XPC service
  (`xpc_connection_create`/`xpc_main`) with no entitlements, sandboxing, Mach
  service, or privileged helper. `Scripts/run-xpc-integration.sh` validates
  both property lists, ad-hoc signs the nested service before the application,
  verifies both signatures, and removes the temporary bundle. Keep that
  order, and keep the bundle identifier in `Resources/Service-Info.plist` in
  step with the client's connection name.
