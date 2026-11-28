# Concurrent setenv killed PID 1, and the suite that would have run it stopped halfway, silently

**Found:** 2026-09-25, when eight concurrent `slinitctl setenv` calls on
one service panicked the kernel of a test VM running v2.4.2 · **Fixed
in:**
[`b7faaad`](https://github.com/sunlightlinux/slinit/commit/b7faaadf64d74c5beee8e1340357a9f9da106fc5),
released in v2.4.3 (2026-09-25)

## Symptom

Performance case `470-concurrent-setenv-8` killed PID 1 -- a kernel
panic -- the first time it ever ran. It had been in the suite before
that; it had simply never executed.

## Cause

`ServiceRecord.extraEnv` was a bare `map[string]string`. Each control
connection is served on its own goroutine, and `CmdSetEnv` reaches the
map through `SetEnvVar` / `UnsetEnvVar` **without** taking the
ServiceSet mutex. Concurrent writes to a Go map are a runtime *fatal
error*, not a recoverable panic: the process exits, and when the
process is PID 1 the kernel panics.

Fix: an `envMu` taken only in the leaf accessors (`SetEnvVar`,
`UnsetEnvVar`, `ResetEnv`, `GetAllEnv`, `BuildEnvSlice`); the composite
builders go through `BuildEnvSlice`, so the lock cannot nest. `show.go`,
which ranged over the map directly from a connection goroutine, goes
through `GetAllEnv`.

## Why it was not caught earlier

**The performance suite had been silently truncated at case 46 of 92.**
Case `430-slinitctl-add-rm-dep-cycle` ended with a best-effort `rm-dep`
cleanup without `|| true`. Redirecting its output hid the message but
not the exit status, and a sourced case's status is its last command's,
so `run.sh`'s `set -e` aborted the whole run there and printed nothing.
Case 470 sits past that point. Case 380 had the identical latent
pattern. `run.sh` now names the failing case instead of just stopping.

Two further reasons:

- **"ServiceSet is mutex-protected, therefore control is safe" was not
  true for every path.** Per-service state reached from a connection
  goroutine without the set's lock had no protection at all. The same
  class had already been fixed once, in the directory loader
  ([`cfe16ab`](https://github.com/sunlightlinux/slinit/commit/cfe16ab2a45c67bcb721d0c05dc5951ae1fb9784),
  v2.2.7), without a sweep for other instances.
- **No CI ran any test suite on a push at the time.** The tests
  workflow first appeared on 2026-10-01 (`dea2337`) and its unit job,
  with `-race`, on 2026-10-12
  ([`9162f4c`](https://github.com/sunlightlinux/slinit/commit/9162f4c2eebf5e01b9cdebe0ea5bb5a2704df609));
  see the header of
  [`tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/.github/workflows/tests.yml).

## Wrong hypotheses along the way

None recorded: the panic and the code path were unambiguous once the
case ran. The wrong belief was about the suite -- that a run that ended
without an error message had run everything.

## What would have found it faster

- A harness that can fail loudly. A suite that stops without naming the
  case it stopped on is indistinguishable from a suite that finished.
  The same lesson came back for the functional harness a week later,
  when it was found reporting **every** case as PASS
  ([`d6a8da1`](https://github.com/sunlightlinux/slinit/commit/d6a8da1be423dbc5dcdba6fe5d02b710f4d30945)),
  and `tests/functional/selftest.sh` now checks that the harness can
  still fail.
- `TestServiceRecord_ConcurrentEnvMutation` and
  `TestServiceRecord_ConcurrentResetEnv` in
  [`pkg/service/env_race_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/pkg/service/env_race_test.go),
  both run under `-race` and both failing without the fix.
- **The same class was still open after this fix:** `add-dep` /
  `rm-dep` appended to shared dependency slices from connection
  goroutines with no lock. Serialising dependency-graph mutation on the
  control path came separately, in
  [`983bfa2`](https://github.com/sunlightlinux/slinit/commit/983bfa2e01155325906a1ca58e03c369638d3d23)
  (v2.7.1).
