# A dbus-daemon with a full listen queue still hung every login

**Found:** 2026-11-30, by an independent read-only review of slpam (an
agent given the code, not a hypothesis), proven with a harness ·
**Fixed in:**
[`9a551e2`](https://github.com/sunlightlinux/slpam/commit/9a551e2),
released in slpam v1.13.0 (2026-11-30). Present in v1.11.0 and v1.12.0,
which bounded the bus handshake; before them nothing was bounded at all
([the earlier finding](slpam-wedged-dbus-hung-every-login.md)).

## Symptom

A login through `pam_slinit.so` waited for ever when the system bus's
dbus-daemon had stopped accepting connections and its listen queue was
full. The reviewer's harness built the module's bus code against a
socket that listened with a backlog of 0 and already had one connection
queued: `timeout 40` killed it (exit 124), and `/proc/<pid>/wchan` read
`unix_wait_for_peer`. The same harness against a socket whose queue had
room returned after the ten-second bound, as designed. On a real system
the queue fills by itself: every login that gives up leaves its
connection queued.

## Cause

libdbus connects to a unix socket with a blocking `connect()` inside
`dbus_connection_open_private()`, and only then makes the socket
non-blocking. v1.11.0's fix bounded what came after the connect, the
SASL handshake and `Hello`, which the module drives itself; the connect
before it had no bound, and libdbus offers no way to hand it a socket
the module connected itself.

The fix connects first, without blocking, to the same socket: a unix
socket whose queue is full answers `EAGAIN` at once, and the module fails
the call there. libdbus then connects on its own; a queue that fills
between the two still blocks, and `TODO.md` says so.

## Why it was not caught earlier

- **The test of the earlier fix could not reach it.** v1.11.0's e2e case
  stops the dbus-daemon with `SIGSTOP`. A stopped daemon's listen queue
  still has room, so the kernel completes the connect and only the
  handshake waits: the case exercised exactly the layer the fix covered,
  and passed.
- **The design note said more than the code did.** DESIGN.md read "gives
  up after ten seconds", with no word on the connect, so nothing invited
  a second look at it.

## Wrong hypotheses along the way

- **"The old code returns at once too."** The first measurements of the
  fix showed the old and the new module both failing in 0 s. The test
  socket's path, in the session's scratch directory, was 103 bytes long:
  libdbus gave up on it without trying to connect (`strace` showed no
  `connect()` from it), and Python could not even bind the longer ones
  ("AF_UNIX path too long"). Under `/tmp/claude-1000/` the old code waited past 15
  s and the new one returned at once. A measurement that shows no
  difference may not have reached the code at all.

## What would have found it faster

Filling the queue instead of stopping the daemon. The e2e case
`test_a_bus_whose_queue_is_full_does_not_hold_the_login` (slpam
[`71e27c5`](https://github.com/sunlightlinux/slpam/commit/71e27c5),
after v1.13.0, on branch `dev/features-20261201`, not yet released) builds a module whose bus is a socket nobody accepts on,
fills its queue and requires the login to fail in under five seconds;
with the probe removed it waits out its 60-second limit.
