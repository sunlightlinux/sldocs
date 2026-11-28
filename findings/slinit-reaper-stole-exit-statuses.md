# PID 1's reaper took children before their waiters did: lost exit codes and a failing service reported STARTED

**Found:** 2026-10-03 and 2026-10-05, from two intermittent functional
cases (`220-nosystemd-dep-failure`, `163-env-generator`) · **Fixed in:**
[`3bf9115`](https://github.com/sunlightlinux/slinit/commit/3bf91152d29ca512f442eb5b36301363169906a9)
(service processes, v2.7.0) and
[`b7c7e66`](https://github.com/sunlightlinux/slinit/commit/b7c7e6680bac4d4469156f03724c0f9151cafd3c)
(every other command the daemon runs, v3.0.4)

## Symptom

Two flaky tests, months apart in appearance and two days apart in
diagnosis:

- `220-nosystemd-dep-failure`: a `type = scripted` service running
  `/bin/false` was sometimes reported **STARTED**. Its dependents then
  started and `slinitctl start` on them exited 0 — a failing
  dependency stopped blocking anything. The case's diagnostic showed
  `State: STARTED, Target: start, Exit: -1` against a green baseline of
  `STOPPED/stop`.
- `163-env-generator`: "SLINIT_EG_TEST missing from env", once in CI
  and about 2 runs in 13 locally. The generator was never at fault.

## Cause

One cause. As PID 1 (or in container mode) slinit reaps orphans on
SIGCHLD with `Wait4(-1, WNOHANG)` in a loop, which collects *any*
zombie — including a child some other goroutine is about to wait for.

- For service processes, the pid was registered with the exit router
  just *after* `cmd.Start()` (there is no pid before the fork; the
  router's own doc claimed "registers its pid before fork", which was
  never possible). A child that exited at once could be reaped in that
  gap. `Route` found no entry and discarded the status; `cmd.Wait()`
  returned ECHILD, which was flattened to a zero status — "exited
  cleanly". Fix: the router holds an unclaimed status for one second
  (with a hard cap), and a late `Register` collects it. An expired entry
  is never replayed: pids are reused and a stale exit is worse than a
  lost one.
- Every other `exec.Command` in the daemon — env-generator,
  ready-check, health-check, cron, hooks, exec-conditions, rc.local,
  ifup and more, about 25 sites — used plain `cmd.Run()` / `Output()` /
  `Wait()` with no router at all. A stolen child gave ECHILD for a
  command that succeeded. The env-generator then discarded the stdout it
  already had, so the service came up without its variables. Fix: the
  `RunAdhoc` / `OutputAdhoc` / `CombinedOutputAdhoc` / `WaitAdhoc`
  helpers in `pkg/process/adhoc.go`, which register before waiting.

Measured: a reaper racing every start lost the real exit code about 6
times in 3000 starts; plain `cmd.Output()` under a tight reaper loop
lost 397 of 400 children, `OutputAdhoc` none.

## Why it was not caught earlier

- **The failure rate reads as a flaky test.** 6 in 3000, or 2 in 13 for
  a case that runs once per CI shard, is easy to retry past.
- **Four call sites had already met this race and papered over it** by
  absorbing ECHILD (cron, finish-command, hooks, ifup), each trading a
  spurious error line for a lost exit code. Cron's comment said so
  outright. The workaround was copied instead of the cause being
  looked for.
- **The first fix was scoped to the symptom.** `3bf9115` guarded
  `StartProcess`, the path case 220 exercised. The same hazard in every
  other exec site waited for a second flaky case to surface it.
- **The CI artifacts that would have shown the state were not being
  uploaded** until
  [`3f143f6`](https://github.com/sunlightlinux/slinit/commit/3f143f65def0561c0053c7c75d01e2cb49f9bf6c)
  ("upload the console logs the workflow has been silently not
  uploading"), the day before. The first red run after that answered
  the question.

## Wrong hypotheses along the way

1. **Case 220 was a timeout-budget problem.** All eight shards went
   green after the budget fix
   ([`42670ab`](https://github.com/sunlightlinux/slinit/commit/42670ab08e0d03017058540f79bd7729b5b065bf)).
   The case then failed again on a CHANGELOG-only commit (per the
   [working notes](../README.md#conventions)), which proved
   the budget was never the cause. A green run after a fix is not
   evidence the fix was for that failure.
2. **"The holding table is not enough; there is a second cause."** The
   probe still showed losses after the right fix. The remaining losses
   were a bug in the rewritten waiter, which dropped
   `status = res.status`, so the common path reported zero; the probe's
   hot reaper took the other branch and masked it. An experiment whose
   result surprises you may be measuring your own mistake.
3. Two further changes in `3bf9115` (registering before
   `applyPostForkAttrs`, and `cmd.Wait()` no longer inventing a zero)
   were kept on merit but measured **not** load-bearing: reverting the
   holding table alone brings 3 losses in 3000 back; reverting the other
   two alone stays clean. The commit says so rather than claiming them.

The attribution of case 163 is mechanistic: the error string can only
come from this path and the mechanism was proven in isolation, but a
live failure with the new diagnostics was never captured (it passed
40/40 once hardened, per the working notes).

## What would have found it faster

- A reaper stress loop next to the code under test. `adhoc_test.go` and
  `exitrouter_test.go` in
  [`pkg/process`](https://github.com/sunlightlinux/slinit/tree/v4.1.0/pkg/process)
  keep one; the first test in `adhoc_test.go` asserts the hazard itself
  and skips if a future Go makes `os/exec` immune.
- The rule the fix leaves behind: in the daemon, never call bare
  `cmd.Run()` / `Output()` / `Wait()`. A test reaper must also call
  `DefaultExitRouter.Route`, or a stolen status goes nowhere and the
  helpers look broken. If a fifth site that "absorbs ECHILD" turns up,
  it is this bug.
