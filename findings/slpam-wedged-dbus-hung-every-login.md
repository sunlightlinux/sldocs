# A dbus-daemon that stopped answering hung every login, root's included

**Found:** on or before 2026-11-28 (the fix's date), by running a
login with the dbus-daemon stopped (SIGSTOP); what prompted the
experiment is not recorded · **Fixed in:**
[`5f3340f`](https://github.com/sunlightlinux/slpam/commit/5f3340f8d959252b2a1520014aaf3a536f275d28),
released in slpam v1.11.0 (2026-11-28). Present in v1.10.0 through
v1.10.3.

## Symptom

With the system bus's dbus-daemon stopped (SIGSTOP), a login through
`pam_slinit.so` did not return. The fix's commit message records that
it was still waiting after ten minutes. It hung even though the module
is configured `optional`: PAM never gets a return value to ignore. On a
real system this is every login: `login` on the root console, `sshd`,
the display manager. It strikes exactly when someone needs to log in to
find out what is wrong with dbus.

## Cause

libdbus has no timeout on the connection handshake. In v1.10.x the
module connected with `dbus_connection_open_private()` and then called
`dbus_bus_register()`
([v1.10.3 `src/pam_slinit.c`](https://github.com/sunlightlinux/slpam/blob/v1.10.3/src/pam_slinit.c#L332-L340);
v1.10.0 and v1.10.1 used `dbus_bus_get_private()`, which does the same
registration). A backtrace in the fix's commit message shows the wait:
`dbus_bus_register()` -> `dbus_connection_send_with_reply_and_block()`
-> `poll(..., -1)`. libdbus starts a call's timeout only after the
message is sent. Nothing can be sent before the SASL handshake
completes. A bus that accepted the connection and never authenticates
is therefore waited on forever. The kernel accepts the connection into
the listen backlog even when the daemon is stopped.

The fix drives the handshake itself. It calls
`dbus_connection_read_write()` against a ten-second deadline
(`SLPAM_CONNECT_TIMEOUT_MS`) until the connection is authenticated.
Then it sends `Hello` as an ordinary call bounded by what is left of
that deadline, and calls `dbus_bus_set_unique_name()`, which is what
`dbus_bus_register()` would have done. All three uses of the bus
(`CreateSession`, `Inhibit`, `ReleaseSession`) go through this path.

## Why it was not caught earlier

- **The timeouts that existed were real, which made the code look
  bounded.** Every method call carried a timeout. The unbounded wait was
  before the first call, inside a library function that does not take
  one.
- **No test had a bus that accepted connections but did not answer.**
  Until v1.10.3 slpam had no test that loaded the module against a bus
  at all (v1.10.1's tree has only `tests/test_context.c`). The
  end-to-end suite added in v1.10.3 started a working dbus-daemon for
  every case. "Bus absent" fails fast with `ECONNREFUSED` and was
  handled. "Bus present but stuck" was not tried before
  this fix.
- **`optional` hides the expectation.** A stack marks the module
  `optional` so that a failure cannot lock anyone out. That protects
  against a failure. It does nothing against a call that never returns.

## Wrong hypotheses along the way

None recorded. The fix's commit message goes straight from the symptom
to the backtrace.

## What would have found it faster

- **The SIGSTOP case itself.** `tests/e2e/run.py` now stops the suite's
  dbus-daemon for one login. The login must fail between nine and
  twenty seconds, and the login process must survive. Before the fix,
  the same login was still blocked in `poll()` after forty seconds in
  that test (as the commit message records; the manual run in Symptom
  waited ten minutes).
- **A rule worth keeping:** every blocking call on the login path needs
  its own bound, and a library call that takes no timeout is an
  unbounded wait until shown otherwise.
- **What is still unbounded, by the fix's own account:** `connect()` on
  a listening socket whose backlog is full. libdbus's API cannot reach
  it, and it takes thousands of pending connections. It is noted in the
  commit, not fixed.
