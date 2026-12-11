# Review instructions: integration test packages

These checks add to the root `REVIEW.md` for changes under
`IntegrationTests/`. Each subdirectory is an independent SwiftPM package with
its own `REVIEW.md` on top of this one.

## Shared rules

- Each package depends on the library only by local path (`path: "../.."`) and
  uses only public API: no `@testable import XPCCoding`, no `@_spi` import, and
  no copying of internal source. A harness that needs internal access is
  testing the wrong thing.
- The packages are development harnesses (the fuzzing, baseline, and
  process-boundary packages are macOS-only). They add no runtime code, public
  API, representation change, version, envelope, or neutral-byte machinery to
  the shipped library. A pull request that changes `Sources/XPCCoding` to
  accommodate a harness needs its own justification.
- None of them is a cross-version, persistence, network, or language-neutral
  interoperability test. Do not accept a check that implies two revisions of
  XPCCoding interoperate.
- Package manifests keep the supported toolchain declarations
  (`// swift-tools-version: 6.3`, Swift 6 language mode, the 26.0 platform
  floor) and add no third-party dependencies.

## Supervised child processes

The fuzzing harness and the baseline probe run every case in a fresh child
process under independent ceilings. Preserve all of them:

- wall clock: the parent sends `SIGKILL` after the deadline, sampling every
  10 ms;
- CPU time: `RLIMIT_CPU`, set by the child on itself;
- memory: the parent kills the child above a physical-footprint ceiling
  measured with `proc_pid_rusage`; and
- core dumps: `RLIMIT_CORE` of zero, set by the child on itself.

`RLIMIT_AS` and `RLIMIT_DATA` stay unused because Darwin rejects them with
`EINVAL`; a harness that "sets" them would report a bound it does not have. A
`setrlimit` failure must end the child with a distinct status, never be
ignored. The child installs its limits before doing any case work (for the
fuzzer, before it even reads the case descriptor). The parent never executes a
case in-process, and there is no in-process debug escape hatch.

## Negative controls

Every harness has controls that prove its own machinery still fails when it
should (the deliberate hanger, the memory-ceiling control, the minimizer
control, and the baseline probe's `control/*` checks). Removing, skipping, or
loosening a control, or letting a control pass for a reason other than the
mechanism it targets, is Important.
