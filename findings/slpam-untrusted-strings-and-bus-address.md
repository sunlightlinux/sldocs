# pam_slinit.so trusted strings and a bus address it should not have

**Found:** 2026-11-18; how it was found is not recorded (the commit
records the three defects and their fixes, not what prompted the look) · **Fixed in:**
[`689f14a`](https://github.com/sunlightlinux/slpam/commit/689f14a2d233e4b79fb94fbcc910fe7ca2d3532b),
released in slpam v1.10.2 (2026-11-18). Present in v1.10.0 and v1.10.1.

## Symptom

There were three defects. All of them had been present since the first
version that talked to the bus:

- **A byte could kill `sshd`.** A remote host name (`PAM_RHOST`),
  `XDG_SESSION_DESKTOP` or an inhibit reason that was not valid UTF-8
  made the host process abort. That process is `sshd`, `login` or
  `gdm`.
- **The environment chose the bus.** The module connected with
  `dbus_bus_get_private(DBUS_BUS_SYSTEM)`, which reads
  `DBUS_SYSTEM_BUS_ADDRESS`. A D-Bus address can be
  `unixexec:path=...`, which is a program to run.
- **A symlink answered a question as root.** `$XDG_RUNTIME_DIR/bus` was
  tested with `access()`, which follows symlinks. A user could learn,
  from whether `DBUS_SESSION_BUS_ADDRESS` appeared in their session,
  whether a path of their choosing existed as seen by root.

## Cause

One cause: the module handed outside input to libdbus and to the
filesystem without checking what libdbus and the kernel would do with
it.

- D-Bus strings must be UTF-8. When given one that is not, libdbus
  calls `abort()`; it does not return an error.
- libdbus ignores `DBUS_SYSTEM_BUS_ADDRESS` in a setuid process. In
  libdbus 1.14 it detects that case by comparing the real, effective
  and saved user ids. A setuid program that has made all three root
  while keeping its caller's environment would therefore have run the
  caller's program as root. The fix's commit says it was not
  established whether `sudo`, `doas` or `pkexec` on Sunlight ever reach
  that state. The module no longer depends on the answer.

The fix:

- every outside string goes through `dbus_validate_utf8()`. A string
  that fails is logged and left out, and the login goes on;
- the bus address is compiled in (`SYSTEM_BUS_ADDRESS`), and the
  variable is never read;
- `bus` must itself be a socket.

The resulting rules are in
[README, "What the module does not trust"](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#what-the-module-does-not-trust).

## Why it was not caught earlier

- **No test loaded the module into a PAM application against a bus.**
  v1.10.0 and v1.10.1 had only `tests/test_context.c`, which tests pure
  session rules without PAM or D-Bus (`git ls-tree v1.10.1 tests/`).
  The end-to-end suite arrived in v1.10.3, two commits after the fix.
- **The dangerous behaviour sits inside the library and is not obvious
  from the API.** A string-append call that aborts the whole process,
  and a "get the system bus" call that consults the environment, both
  look harmless at the call site. Neither shows up in a happy-path test.
- **The setuid guard looked sufficient.** libdbus does have a setuid
  check, so the environment variable looked handled. What defeats it is
  the specific way the check tells a setuid process apart.

## Wrong hypotheses along the way

None recorded in the commit or the repository.

## What would have found it faster

- **Treat every string a PAM module receives as attacker-influenced**,
  and every library call that receives one as a place the process can
  die. The end-to-end suite now covers the bad strings, a program named
  in the environment (not run), a symlinked `bus` (ignored), and many
  logins in one process with a flat heap
  ([README, "Testing"](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#testing)).
- A consequence worth knowing: because the address is no longer read
  from the environment, a test build against a private bus must compile
  that bus's address in. slpam's e2e harness does this.
