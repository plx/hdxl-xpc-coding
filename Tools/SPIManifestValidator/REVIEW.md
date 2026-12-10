# Review instructions: Swift Package Index manifest validator

These checks add to the root `REVIEW.md` for changes under
`Tools/SPIManifestValidator/`. This separate package validates the committed
`.spi.yml` with the same `SPIManifest` parser the Package Index uses, and is
run by `Scripts/verify-swift-package-index-metadata.sh`
(`just release verify-spi-metadata`).

- **The only third-party dependencies in the repository live here.** They are
  pinned with `exact:` versions, and `Package.resolved` is committed and
  resolved with `--disable-automatic-resolution`. A version range, a branch or
  revision dependency, or a manifest change without the matching
  `Package.resolved` change is Important. None of these dependencies may leak
  into the root package, which stays dependency-free.
- **Strictness is the point.** The validator rejects unknown or stale keys and
  requires the exact builder configurations, Swift version, platforms,
  package identity, `XPCCoding` product and target, documentation target, and
  canonical repository URL. Relaxing an exact-set comparison into a subset
  check, or turning an error into a warning, weakens a release gate and is
  Important.
- **Version bumps are policy changes.** Moving `SPIManifest` to a new release
  updates `reference/SwiftPackageIndex.md` (which cites the schema and
  release) and must keep the manifest within the support policy. A new Swift
  version or platform in `.spi.yml` is a support-matrix change, governed by
  `reference/SupportPolicy.md`.
- Expected identity values in `Sources/SPIManifestValidator/main.swift` must
  match `Package.swift`, `.spi.yml`, and `reference/SwiftPackageIndex.md`.
