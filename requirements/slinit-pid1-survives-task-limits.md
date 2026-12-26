# slinit stays up as PID 1 when tasks run out

**Status:** met as of v4.0.5 and v4.1.0, by the cases below — but the
cases that caught the one shipped regression are **not run by CI**, so
a regression of the same kind can again ship unnoticed. v4.0.4 did not
meet it.

> **Update 2026-12-09.** That gap is closed from v4.15.0. Since
> [`632a9ef6`](https://github.com/sunlightlinux/slinit/commit/632a9ef677d6967e9adca7b1f755087067b9efd6)
> (2026-12-06) CI runs the container suite, cases 18 and 26 included,
> under Docker and rootless Podman (the `container` job of
> [`tests.yml` at v4.16.0](https://github.com/sunlightlinux/slinit/blob/v4.16.0/.github/workflows/tests.yml)).
> The statement above, and the "hand" in the table below, were true at
> v4.1.0 and are kept as they were.

> **Update 2026-12-26.** Re-read at v4.24.1: cases 18, 26, 318 and 327
> and `cmd/slinit/threadbudget.go` are the same files as at v4.23.1
> (`git diff --stat` prints nothing), and the `container` job of
> [`tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.24.1/.github/workflows/tests.yml) still runs the suite
> under `runtime: [docker, podman]`. The suite has 38 cases (37 at
> v4.23.1; `38-writable-cgroup.sh` is new). No case was run for this
> update. v4.24.0 also fixed two starts that failed for want of
> threads in `slinit-runner`, the helper that starts a service, not
> in PID 1 (CHANGELOG 4.24.0: `sched-policy = deadline` with
> `sched-reset-on-fork = no`, and a small `cgroup-pids-max`); this
> requirement is about PID 1 and is not touched by them.

## What is required

Running as PID 1 of a machine or a container, or as a user instance,
slinit does not exit when the task limit that applies to it is reached
— a cgroup `pids.max` (including Docker's `--pids-limit`), an
`RLIMIT_NPROC`, or a fork bomb in one of its services. It keeps
supervising what it can, and it still shuts down cleanly when asked.

Concretely, checkable: under `docker run --pids-limit 25` with a
service that forks past the limit, the container is still running
after 6 seconds, and a stop exits 0 in under 8 seconds (container case
18's assertions).

## Who needs it, and why

Anyone running slinit as PID 1: when PID 1 exits, the kernel panics (a
machine) or the container ends (a container), taking every service
with it. Container operators in particular set `--pids-limit` as a
routine hardening knob.

The requirement exists because a Go program is exposed in a way a C
init is not: the Go runtime creates OS threads lazily, and a thread it
cannot create aborts the process.

It conflicts with start-up cost: the mitigation (a reserve of idle
threads made at start) costs threads, and sized wrongly it is itself
the failure — see the finding below.

## How it is verified

| Check | What it covers | Run by |
|---|---|---|
| [`tests/container/cases/18-pids-limit.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/container/cases/18-pids-limit.sh) | container PID 1 under `--pids-limit 25`, a service forking past it | **hand** (`tests/container/run.sh`, needs Docker or Podman) at v4.1.0; **CI** (container, Docker and Podman) from v4.15.0 |
| [`tests/container/cases/26-pids-limit-cgroup-hidden.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/container/cases/26-pids-limit-cgroup-hidden.sh) | the same with the cgroup hidden, so slinit cannot read the limit | **hand** at v4.1.0; **CI** from v4.15.0 |
| [`tests/functional/cases/327-user-instance-low-nproc.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/327-user-instance-low-nproc.sh) | a user instance under `ulimit -u 20` | CI (functional, QEMU) |
| [`tests/functional/cases/318-thread-count-flat.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/318-thread-count-flat.sh) | the thread count does not grow with the number of children, loggers or idle sockets | CI (functional) |
| `TestCapThreadReserve` and neighbours in [`cmd/slinit/threadbudget_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit/threadbudget_test.go) | the reserve-sizing arithmetic | CI (unit) |

### Where the checks run, and what was run for this document

CI is
[`.github/workflows/tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/.github/workflows/tests.yml),
whose header states that the container tier is deliberately not run
there (at v4.1.0; from v4.15.0 it is, see the update at the top).

Results of the hand-run container suite are not recorded anywhere
checkable; the v4.0.5 commits report case 18 passing five times in a
row and the suite passing 24/24 at the time
([`705063f`](https://github.com/sunlightlinux/slinit/commit/705063f438170be9f34b22562a158be6d0dbfae0)).
Not re-run for this document (it needs Docker on a host; none was
used here). The unit test above was run and passes at `0bc90bb`.

### Known limit

Known limit, recorded in the
[v4.0.5 CHANGELOG](https://github.com/sunlightlinux/slinit/blob/v4.0.5/CHANGELOG.md):
a pids limit set above the container's cgroup namespace (Kubernetes
`podPidsLimit`) is not visible to slinit and cannot be taken into
account.

## Related

- [Finding: v4.0.4 died at start as container PID 1](../findings/slinit-thread-reserve-killed-container-pid1.md)
  — the one release that did not meet this.
- [Finding: concurrent setenv killed PID 1](../findings/slinit-setenv-map-race-killed-pid1.md)
  and [signals claimed late](../findings/slinit-pid1-signals-claimed-late.md)
  — other ways PID 1 exited.
- [slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit.8.md)
  documents the task-limit behaviour.
