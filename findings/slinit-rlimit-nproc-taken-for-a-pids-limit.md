# slinit died at start in a rootless container: a finite RLIMIT_NPROC taken for a pids limit that had been read

**Found:** 2026-12-06, by the container suite (case 26) run for the
first time under rootless Podman · **Fixed in:** v4.15.0, commit
[`c67b9a5`](https://github.com/sunlightlinux/slinit/commit/c67b9a542a79bf5e7dfecae0dcf5df93aa4ce57b);
on the 4.0 line in
[`4927335`](https://github.com/sunlightlinux/slinit/commit/49273353471ad8e64654d28dd2fc1f765d328fc8)
on `lts/v4.0` (2026-12-24), in no 4.0.x release yet · **Present
since:**
[`559c1ff`](https://github.com/sunlightlinux/slinit/commit/559c1ffd45d7aa8421e38924313a8eec21a361c7),
first shipped in v4.0.5

This is the second defect in the same few lines. The first is
[the thread reserve sized by CPUs alone](slinit-thread-reserve-killed-container-pid1.md);
the commit that repaired it carried this one.

## Symptom

`podman run --pids-limit 25 --tmpfs /sys/fs/cgroup` as an ordinary
user, slinit as PID 1 of the container (container case 26), on a 6-CPU
host. slinit stopped before its first service:

    runtime: failed to create new OS thread (have 27 already; errno=11)

exit status 2. The same case passed under Docker on the same code, and
had passed there since it was written on 2026-11-27.

Measured again on 2026-12-24 for the backport, on `lts/v4.0` at
v4.0.6 (`804884f`), rootless Podman 6.1, AlmaLinux 10, 6 CPUs:

| Code | Docker 29.10 | rootless Podman 6.1 |
|---|---|---|
| v4.0.6 | 34 of 34 | 31 of 34: cases 26, 29 and 31 fail |
| v4.0.6 with the fix | 34 of 34 | 34 of 34 |

Case 26 failed with "boot reached STARTED" not met and "stops cleanly
(exit 2, 67ms)". Cases 29 and 31 failed for reasons of the suite, not
of slinit (below).

## Cause

At start slinit reserves OS threads, and sizes the reserve to the task
limits it can read. When it can read none and is not PID 1 of a
machine, it is meant to reserve 8 threads and no more, because a
container can hide its cgroup while the limit still applies.

Whether a limit "could be read" was computed as

    known := machinePID1 || pidsSeen || nprocOK

`nprocOK` is true when `RLIMIT_NPROC` is finite. That limit says how
many tasks the user may have; it says nothing about a pids cgroup. So
with the cgroup hidden and a roomy `RLIMIT_NPROC` (29989 on that
host), slinit took the limits as known, found nothing that capped the
reserve, and asked for GOMAXPROCS+16 threads under a pids limit of 25.

The fix drops `nprocOK` from the condition. The rlimit still caps the
reserve when it is the smaller number; it no longer stands in for the
cgroup.

## Why it was not caught earlier

Three things, each sufficient.

- **Root under Docker is exempt from the limit.** slinit's
  `nprocLimit` reports the rlimit only "when it binds this process",
  and for uid 0 with an identity uid map (root that is root on the
  host, as under Docker) it reports none. The faulty term was then
  false and case 26 took the right path. Root of a rootless container
  is an ordinary uid on the host: the limit binds, and the term was
  true. Every recorded run of the suite before 2026-12-06 was under
  Docker; the suite's README of that time records one earlier Podman
  run, before case 26 existed.
- **The suite could not run under rootless Podman on that host at
  all.** With SELinux enforcing, `container_t` may not read the
  service directories the cases bind-mount from `/tmp`, so every
  container exited 1 at once and case after case failed without
  saying anything about slinit. Seen again on 2026-12-24 on the 4.0
  line, whose copy of the suite did not yet switch labelling off (the
  first 14 cases all failed before the run was stopped). A suite that fails
  everywhere is as silent as one that is not run.
- **The suite was not in CI.** The workflow got its `container` job,
  for both runtimes, on 2026-12-06
  ([`632a9ef`](https://github.com/sunlightlinux/slinit/commit/632a9ef677d6967e9adca7b1f755087067b9efd6),
  first in v4.15.0), the day this was found. On `lts/v4.0` it got the
  job on 2026-12-24.

The unit test could not see it either. `TestCapThreadReserve` tests
`capThreadReserve`, which takes `known` as an argument; the faulty
expression is one line above, in `sizeThreadReserve`, which reads the
real limits and has no test. Every row of the table with a finite
rlimit passed `known` as true, the same assumption the code made. The
fix adds two rows with a finite rlimit and `known` false, one with the
29989 of the host that showed the fault.

## Wrong hypotheses along the way

None is recorded for the fault itself: the runtime's message names
the thread count, and case 26's header already described this death
for the earlier defect. What had to be cleared first was the suite:
two other cases failed under Podman and looked like slinit faults.

- Case 29, "the workload runs as uid 1000 (got 'almalinu')": Podman
  adds the host user's passwd entry to the container, so `ps -o user`
  printed a name. The case now reads the numeric uid from `/proc`.
- Case 31, "the service's terminal is /dev/console (got
  '/dev/pts/0')": under Podman `/dev/console` is a link to the pty.
  The case now accepts the pty the link points to.

## What would have found it faster

Running the container suite under the second runtime. Docker and
rootless Podman are not two ways of doing the same test: under the
second, the container's root is a mapped uid with no real
`CAP_SYS_ADMIN`, to which rlimits apply. The guard is the `container`
job's matrix, `runtime: [docker, podman]`, in
[`tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.15.0/.github/workflows/tests.yml),
with `fail-fast: false` so that each leg reports on its own. On the
first run of that job on `lts/v4.0` (2026-12-24, with the backport)
both legs passed.

Without a container: a test of the line that computes `known`, not
only of the function that receives it. The table would have needed a
row saying what "cgroup hidden, rlimit finite" means, and writing that
row is where the wrong assumption would have had to be stated.
