# 90-second shutdown: a soft dependency counted twice, because slinit's queue is FIFO and dinit's is LIFO

**Found:** 2026-11-21, on a GNOME demo VM whose reboot took about 100
seconds after GDM was enabled · **Fixed in:**
[`fdbe607`](https://github.com/sunlightlinux/slinit/commit/fdbe6075121183df6a54204da2c019ac45d39fc2),
released in v3.21.4 (2026-11-21)

## Symptom

After GDM was added to the boot through `boot.d`, a reboot took about
100 seconds. At shutdown, polkitd, slinit-logind, dbus and early-setup
never received a stop: they were still targeting "start" while
everything else stopped, and slinit waited out its 90-second emergency
shutdown timeout before rebooting anyway.

## Cause

Minimal graph: `boot waits-for: gdm, polkitd` and `gdm waits-for:
polkitd`, with gdm ordered before polkitd (alphabetically, as `boot.d`
orders them).

1. boot's propagation requires gdm and polkitd. gdm starts and queues
   its own propagation.
2. polkitd starts. Its `doStart` re-attaches soft dependents that are
   still STARTING — gdm — and takes that hold: `requiredBy` = 2.
3. gdm's queued propagation then ran `Require()` on polkitd
   unconditionally: `requiredBy` = 3, for two dependents.

Shutdown releases two holds; polkitd stays at 1, never stops, and keeps
its own dependencies up. The fix: propagation skips a dependency it
already holds (`HoldingAcq` already true). A second hold on one edge is
never right, whatever the order.

**dinit has the same `do_start` / `do_propagation` logic and is not
affected.** Its `prop_queue` and `stop_queue` are an `slist` whose
`insert` puts an element at the front and whose processing takes
`pop_front` — last in, first out
([`dinit-ll.h`](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/src/includes/dinit-ll.h),
[`service.h` `process_queues`](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/src/includes/service.h)).
So in dinit gdm's require runs before polkitd starts and step 2 finds
the hold already taken.

slinit's `propQueue` and `stopQueue` (`pkg/service/set.go`) append and
are drained from the front — first in, first out. A fresh build of
upstream dinit stops the same graph cleanly (per the commit message).

The queues were deliberately **not** reordered to match dinit: every
transition depends on their order, and an order-independent guard
removes the bug without changing anything else.

## Why it was not caught earlier

- **The port copied dinit's code but not its data structure's
  semantics.** A singly linked list with insert-at-front became a Go
  slice with append, which reads as a neutral translation. The code was
  right only because of an ordering property nobody had written down.
- **It needs a specific graph shape and order:** two dependents
  soft-waiting on the same service, one of which waits on it too, and
  ordered so that the dependent starts first. No test graph had it
  until a real desktop install produced one.
- **The symptom is a slow reboot, not a failure.** The emergency
  timeout rescued every shutdown, so the machine always rebooted; it
  just took 90 seconds longer.

## Wrong hypotheses along the way

None about the mechanism are recorded: it was found by measurement
rather than by reading the state machine.

- A per-second `slinitctl list` trace over a session that survived
  into shutdown showed which services kept target "start";
- the same graph replayed locally in user mode with `sleep` in place
  of the daemons hung 6 runs in 6;
- delta minimisation reduced it to the three-service case above.

Reading the state machine first had produced
[wrong theories on earlier bugs of this kind](../ai/agents-lessons.md#three-wrong-theories-from-reading-the-state-machine),
which is why the trace came first here.

## What would have found it faster

- `TestStopAllServicesSharedWaitsFor` in
  [`pkg/service/waitsfor_shutdown_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/pkg/service/waitsfor_shutdown_test.go)
  checks the count is 2, not 3, and that `StopAllServices` stops all
  three services. It fails on the old line.
- The FIFO/LIFO difference is a general divergence from dinit, recorded
  in the [overview spec](../specs/slinit-service-manager.md). For a
  "count off by one" or "service never stops" symptom, it is the first
  thing to suspect: other ordering-sensitive bookkeeping may hide the
  same class of bug. **No audit of the other order-dependent paths is
  recorded.**
