# Ctrl+Alt+Del killed PID 1: the shutdown signals were claimed 1600 lines into main

**Found:** 2026-09-21, by a Ctrl+Alt+Del on an installed test machine
that panicked the kernel · **Fixed in:**
[`ab3c58e`](https://github.com/sunlightlinux/slinit/commit/ab3c58e2d2926362553d169c161c2b88962f6ce0)
and
[`a506b36`](https://github.com/sunlightlinux/slinit/commit/a506b36ea6df0ec1f625fac6760a8d1e59d5535e),
host-driven test
[`2d73047`](https://github.com/sunlightlinux/slinit/commit/2d73047abdf41f0a9767a85cf901ec28b8a070b6);
all released in v2.3.6 (2026-09-21)

## Symptom

Pressing Ctrl+Alt+Del during boot gave:

    Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000200
    Comm: slinit
    get_signal -> do_group_exit -> do_exit

Once that was fixed, a second symptom appeared: at either recovery
menu (a service that failed to load, or a boot that collapsed),
Ctrl+Alt+Del did nothing at all. The only way out was the menu's
60-second auto-reboot.

## Cause

The kernel discards a signal sent to PID 1 only when PID 1 has no
handler for it. The Go runtime installs handlers for every signal at
start-up, so from the kernel's side slinit always has one and that
protection never applies. Until `signal.Notify` claims a signal, the
runtime's own disposition governs it, and for SIGINT, SIGTERM and
SIGQUIT that disposition is to exit. slinit disables the kernel's
Ctrl+Alt+Del reboot (`LINUX_REBOOT_CMD_CAD_OFF`), as an init should, so
the key arrives as SIGINT.

`signal.Notify` lived in `EventLoop.Run`, about 1600 lines into `main`.
Mounts, service loading and the start cascade all ran before it,
unprotected.

The second symptom has the same root: **claiming a signal is not
handling it.** Both recovery menus run while the event loop is stopped,
so the now-claimed signal queued and nothing read it. Rescue mode had a
further twist: it loads no boot services, so the loop's "is anything
still active" check read its own empty service set as a collapse,
exited `Run`, and closed the signal channel.

Fixes:

- `eventloop.SetupEarlySignals()` is the first thing `main` does, and
  the loop adopts that channel;
- `rebootOnSignalWhileBlocked` registers its own channel for the two
  windows where the loop is not running; and
- an empty service set in rescue mode is no longer a collapse.

SIGCHLD is deliberately not claimed early: with no reader before
`Run`, orphan reaping would fill os/signal's buffer during boot, and a
full buffer drops sends — including the Ctrl+Alt+Del this exists to
catch.

## Why it was not caught earlier

- **The functional suite cannot see this window.** Its cases run inside
  a guest that has already booted far enough to start a test runner.
  Both failures happen before that point, or at a menu that means the
  boot never got there.
- **The intuition "PID 1 is protected from signals" is true for C
  inits** and false for any Go program, because the runtime installs
  handlers for everything. Nothing in the code made that visible.
- **The first fix was correct and still incomplete**, because the
  failure mode moved from "panics" to "does nothing", which is easy to
  read as the key simply not being pressed hard enough.

## Wrong hypotheses along the way

From the [working notes](../README.md#conventions), each disproved by
a fuller look at evidence already in hand:

1. "PID 1 installs no signal handlers" — from a grep piped through
   `head`, where `cmd/` sorted before `pkg/` and
   `pkg/eventloop/signals.go` was the line cut off.
2. "There is no bug" — built on that truncated grep.
3. The correct explanation (the boot had failed to load a service) was
   dropped because that path prints a message and the reporter had seen
   none. The message was there, further up the console, not yet
   scrolled to.
4. A pasted recovery menu was read as rescue mode, although its own
   option ("[c] continue — retry loading boot") identified the
   load-failure path.
5. "One press stalls, a second escalates" — a single press had not
   yet been tried. It reboots in about two seconds.

The pattern in all five is a partial observation treated as complete.

## What would have found it faster

The host-driven test
[`tests/functional/cad-recovery-test.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cad-recovery-test.sh):
it boots an initramfs whose boot service depends on something that does
not exist, waits for the recovery menu on the console, and sends the
real key combination through QEMU's monitor (`sendkey ctrl-alt-delete`).
With `-no-reboot`, success is "QEMU exits". Against a build before
`ab3c58e` it reproduces the reported `exitcode=0x00000200` (per the
working notes; not re-run for this document).

It is outside `cases/` on purpose, and neither `run-tests.sh` nor CI
runs it: it must be run by hand.

In-guest coverage of the reachable
half is case
[`225-pid1-signal-survival`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/225-pid1-signal-survival.sh)
and the unit test `TestShutdownSignalSet` in `pkg/eventloop`, which
fails if a refactor drops a signal from the claimed set. See
[the requirement](../requirements/slinit-pid1-survives-signals.md).
