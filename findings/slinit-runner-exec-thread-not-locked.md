# Hardening silently missing: slinit-runner set per-thread state and exec'd from another thread

**Found:** 2026-11-02, while chasing a functional flake first seen in CI
on 2026-10-05 · **Fixed in:**
[`8beac59`](https://github.com/sunlightlinux/slinit/commit/8beac5982faa219cbff0e640639e97b77062c020),
released in v3.7.0 (2026-11-02)

## Symptom

Functional case `81-hardening` failed once in CI with

    clock=writable, host=writable, hostname leaked to host

on a commit that differed from a passing one only in `CHANGELOG.md` and
`README.md`. It did not reproduce in 25 local runs. Six days later the
same shape recurred in case `115-protect-hostname`, on a commit that
touched only the performance suite: `Seccomp: 0` and a hostname the
guarded service had changed. Every `protect-*` filter of the service
was missing at once, and the service had started.

## Cause

`cmd/slinit-runner` — the exec wrapper that applies a service's
seccomp filter, no-new-privs, capability bounding set, ambient caps,
securebits, personality and `setgroups` before `exec` — never called
`runtime.LockOSThread`. All of those are **per-thread** kernel state
(the seccomp filter is installed without TSYNC).

The credential calls in `golang.org/x/sys/unix` do not behave alike:
`Setgroups` issues the raw `setgroups` syscall on the calling thread
only, while `Setresuid` and `Setresgid` delegate to the standard
library's `syscall.Setresuid`/`Setresgid`, which apply the change to
every thread through `syscall.AllThreadsSyscall` (checked in x/sys
v0.41.0, the version slinit v3.7.0's `go.mod` pins, and in
`syscall/syscall_linux.go` of Go 1.27).

`execve` keeps only the calling thread's state. When the Go scheduler
moved the goroutine to another OS thread between setting that state
and `syscall.Exec`, the service ran with none of it.

Measured on the real binary under GC pressure (`GOGC=1`,
`GOMAXPROCS=16`): 3 runs in about 1700 came up with `NoNewPrivs: 0`
although it was asked for. With `func init() { runtime.LockOSThread() }`:
0 in 4000. A demonstration that installs a filter on one thread and
execs from another shows `Seccomp: 0 NoNewPrivs: 0`.

The failure was **fail-open and silent**: no error, a running service,
no hardening.

## Why it was not caught earlier

- **Every error path was correct.** Each seccomp install path returns an
  error that stops the service, and a missing runner fails closed. The
  code looked fail-closed because it was — for every failure it could
  see. The thread migration produced no failure to see.
- **The rate was about 1 in 600 under stress, lower without.** That is a
  flake, and the first occurrence was on a commit with no Go changes, so
  "flake, not regression" was the right call and stopped the search.
- **One test could not fail.** `115-protect-hostname` printed "OK:
  seccomp installed" from both branches of its `case` statement, and
  took an empty stderr from `hostname` as proof the filter worked
  ([`d3bf154`](https://github.com/sunlightlinux/slinit/commit/d3bf1547ea3a08ed56affcf8fbf150ec77b34ec5)).
  The deny action is SIGSYS, so a blocked `hostname` is killed and
  prints nothing — indistinguishable from success by stderr.
- **The instrumentation was in the wrong case.** After the first
  occurrence, `81-hardening` learned to record its own `Seccomp:` and
  `NoNewPrivs:` from inside the service
  ([`3998cf6`](https://github.com/sunlightlinux/slinit/commit/3998cf639c2a70e88ba609e0bbd5207da20b478e)).
  The recurrence landed in 115, which did not have it.

## Wrong hypotheses along the way

Ruled out, per the commits and the [working notes](../README.md#conventions):

1. A regression from the adjacent ad-hoc exec change — CI passed on
   that exact commit.
2. Hardening fail-open (the runner not being used for these
   directives) — `protect-clock` and `protect-hostname` were already
   in the set that forces the runner, and the runner exits on any
   hardening error.
3. A stale VM image — the harness rebuilds when anything under `cmd/`,
   `pkg/` or `lib/` is newer.
4. "`protect-control-groups` was never tested" — from a grep for
   `cgroup|cgroup2|tmpfs` in mountinfo; the real entry is
   `sysfs ro,relatime`. Caught before it was reported.

Two probe-writing traps produced an empty self-report while the filter
worked: slinit's `command =` expands `$1` at parse time, and `\"`
inside `sh -c '...'` reaches the program as a literal backslash.

**Attribution is mechanistic, not observed.** The CI occurrence was
never captured with the thread as the proven cause; the lock is the
mechanism that explains "every per-thread protection missing at once",
and the stress measurement shows it is real.

## What would have found it faster

- Knowing the Go rule: a program that sets per-thread kernel state and
  then execs must lock its OS thread first. Any Go init, runner or
  sandbox helper is exposed to it.
- [`cmd/slinit-runner/threadlock_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit-runner/threadlock_test.go)
  (`TestMainGoroutineIsLockedToItsThread`) now guards the lock. A
  behavioural repro would need thousands of runs, so the guard is
  source-level: it fails if `main.go` loses the line
  `func init() { runtime.LockOSThread() }`. It would not catch the
  same mistake in another binary.
- An assertion that can fail: probes that report from inside the
  service and judge by exit status and effect, not by stderr.
