# ReMusic core — Rattle design reference

This directory holds the reference behaviour for the revamp. The Flutter app's
pure helpers and the 36-moment catalog are projections of this crate.

| file | role |
|---|---|
| `remusic_core/src/lib.rt` | the 36-moment catalog, free-tier gate, clamp rules and forgotten-library ranking |
| `remusic_core/specs/Lib.antt` | named limits used by the design |
| `remusic_core/proofs/Lib.antt` | default proof tactic |
| `remusic_core/BUILD.bazel` | library target for a Rattle workspace |

## Verdict on this host

**UNVERIFIED (Rattle toolchain absent).** `rattle`, `bazel`/`bazelisk` and
the x86-64 Linux environment required by the Rattle compiler are not available
on this Windows machine. The crate was authored before the Dart port and is
kept beside it as the design record; no proof claim is made.

To verify on a supported host, place this crate inside a Rattle module and run
`bazel build //remusic_core:remusic_core` (or the equivalent target in the
workspace that mounts it). The Dart tests in `test/unit/priority_formula_test.dart`
and `test/widget/ui_moments_test.dart` assert the contracts and catalog parity.
