# v4.0.4 died at start as container PID 1: a thread reserve sized by CPUs alone

**Found:** 2026-11-27, by the Docker container suite (case 18), run
after the overnight validation had passed · **Fixed in:** v4.0.5
(2026-11-27), commits
[`705063f`](https://github.com/sunlightlinux/slinit/commit/705063f438170be9f34b22562a158be6d0dbfae0),
[`559c1ff`](https://github.com/sunlightlinux/slinit/commit/559c1ffd45d7aa8421e38924313a8eec21a361c7),
[`d34df0c`](https://github.com/sunlightlinux/slinit/commit/d34df0c3e4c724fe89a8094b938e2868edeea1a6),
[`480850f`](https://github.com/sunlightlinux/slinit/commit/480850f48aebdcbd52faedec3a522da8101c9654),
[`18e85d8`](https://github.com/sunlightlinux/slinit/commit/18e85d8616bb14dcd906040ecd2ab5455ed8e8e7)
· **Introduced by:**
[`cf61810`](https://github.com/sunlightlinux/slinit/commit/cf618109d00c981f700d0f5f941390e164334e89),
first shipped in v4.0.4

This is a regression shipped on the long-term-support line, by a change
that was itself a PID 1 robustness fix.

## Symptom

`docker run --pids-limit 25` with slinit as PID 1 (container case 18)
failed on every run on a 12-CPU host. slinit died before starting its
first service:

    runtime: failed to create new OS thread (have 30 already; errno=11)
    fatal error: newosproc

exit status 2, about 12 ms after start. v4.0.3 passed the same case.

## Cause

`cf61810` made slinit create GOMAXPROCS+16 OS threads at start-up and
let them idle. The reason was sound: under task exhaustion (a fork bomb,
`RLIMIT_NPROC`, a cgroup's `pids.max`) the Go runtime creates threads
lazily, and one requested after the limit was hit aborts the process —
a kernel panic for PID 1. With a reserve of parked threads the runtime
never needs a new one. Its own harness showed the reserve working
(runs dying under a tight `RLIMIT_NPROC`: 13/30 before, 0/20 after).

But the reserve was sized by the host's CPU count alone: 28 threads on
12 CPUs, 80 on 64. In a container with `--pids-limit 25`, making the
reserve was itself the task exhaustion it was meant to survive.

### The fix

The fix caps the reserve by what the limits leave: at most a quarter of
the tasks the pids cgroup still allows (v2, or the v1 controller), and
where `RLIMIT_NPROC` binds, an eighth of it or a quarter of what it
leaves the uid. GOMAXPROCS is lowered with it. Outside PID 1 of a
machine, where no limit can be read, the reserve is a fixed 8. The
[v4.0.5 CHANGELOG entry](https://github.com/sunlightlinux/slinit/blob/v4.0.5/CHANGELOG.md)
gives the full rule; a limit set above the container's cgroup namespace
(Kubernetes `podPidsLimit`) is not visible and cannot be honoured.

## Why it was not caught earlier

- **The validation that cleared `cf61810` never ran the container
  suite** (`705063f`: "Found by running tests/container, which last
  night's validation did not"). Per the
  [working notes](../README.md#conventions) it ran the full unit
  suite, about 50 QEMU functional cases, a `-race` stress run and the
  fuzzers, and all passed. None runs slinit under a small pids limit
  with many CPUs visible.
- **CI does not run the container suite.**
  [`tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/.github/workflows/tests.yml)
  says so in its header: the acceptance, container and k8s tiers "need
  a live target" and are "run downstream". The nightly soak runs
  `tests/container/soak.sh`, not the numbered cases.
- **The release was cut while the testing was still going on.** v4.0.4
  was cut at 10:33 on 2026-11-27, before the container suite had been
  run on the reserve. The first sizing fix was written 58 minutes later
  (`705063f`, author date 11:31; its committer date, 21:39, is from a
  later rebase).
- **The harness that proved the reserve measured the case it was built
  for.** It set `RLIMIT_NPROC` generously above the uid's task count
  (margins of 100 and 800), which a CPU-sized reserve fits under. The
  sized-too-big failure needs the opposite shape: a small limit and
  many CPUs.

## Wrong hypotheses along the way

None recorded for the regression itself: case 18's error message named
the cause directly. The wrong assumption was upstream of it — that a
change making PID 1 *more* robust under task limits could not make it
*less* robust under one.

## What would have found it faster

Running `tests/container/run.sh` (about 1.5 minutes for the suite at
the time) before cutting any release that touches PID 1 start-up,
threads, reaping, signals or argv. Guards that exist now:

- `TestCapThreadReserve` in
  [`cmd/slinit/threadbudget_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit/threadbudget_test.go)
  tests the arithmetic (`--pids-limit 25` with 6 tasks gives 4). Runs
  in CI.
- Functional case
  [`327-user-instance-low-nproc`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/327-user-instance-low-nproc.sh):
  a user instance under `ulimit -u 20`. Runs in CI.
- Container cases
  [`18-pids-limit`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/container/cases/18-pids-limit.sh)
  and
  [`26-pids-limit-cgroup-hidden`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/container/cases/26-pids-limit-cgroup-hidden.sh)
  (the limit applies but slinit cannot read it). **Not in CI** —
  this is still the gap that let the regression ship. See
  [the requirement](../requirements/slinit-pid1-survives-task-limits.md).

  > **Update 2026-12-24.** The gap is closed on `main`: the workflow
  > has a `container` job since v4.15.0
  > ([tests.yml](https://github.com/sunlightlinux/slinit/blob/v4.15.0/.github/workflows/tests.yml);
  > v4.14.1 has none). On the long-term-support branch the job was
  > added the same day, by `f7f785bd` on `lts/v4.0`; no 4.0.x release
  > has been cut with it. See
  > [the release plan](../plans/release-slinit-4x-lts.md#known-risks).

The [4.0.4] CHANGELOG entry was deliberately left as shipped, and the
fix is recorded under 4.0.5 as a fix for 4.0.4's start-up failure
([`e0689f2`](https://github.com/sunlightlinux/slinit/commit/e0689f2548032ea838d315e4c69f83759faeb8a7)).
