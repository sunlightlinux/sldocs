# Login sessions: pam_slinit.so and slinit-logind over login1

**Status:** partial.

Sessions are registered, tracked and released end to end. The status is
"partial" because no automated test covers a display manager itself, a
console login on a real VT, or the X display path against a server on a
VT (see [Open questions](#open-questions)).

Re-read on 2026-12-27 (UTC) against slpam
[v1.17.2](https://github.com/sunlightlinux/slpam/tree/v1.17.2) and
slinit
[v4.25.0](https://github.com/sunlightlinux/slinit/tree/v4.25.0), both
tagged that day. Every statement below about the code was read in `git
show <tag>:<path>` of those two tags unless another ref is named.

Not done for this re-read: nothing was built, installed, booted or
logged into, and no test suite was run. What the tests cover is taken
from their source and from slpam's docs/TESTING.md. No test suite is
known to have run the two tags together: slpam's CI at v1.17.2 runs
against slinit-logind v4.24.2 (`SLINIT_TAG` in
`.github/workflows/tests.yml`). One login by hand with the packages of
both is on record (see [Open questions](#open-questions)).

## Scope

This document covers the path that turns a login into a session:
`pam_slinit.so`, loaded by `login`, `sshd`, `su` or a display manager,
asks slinit-logind for a session; slinit-logind records it, places its
leader in a cgroup and prepares the runtime directory. It also covers
which side owns which responsibility.

Not covered, with where each is:

| Topic | Where |
|-------|-------|
| The rest of login1: activity, devices, sleep, inhibitors, polkit | [slinit-logind(8)](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md) |
| Why the module exists, every rule it applies | [slpam DESIGN.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md) |
| The module's source layout, what is kept from open to close | [ARCHITECTURE.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/ARCHITECTURE.md) |
| Arguments, variables, return values | [pam_slinit(8)](https://github.com/sunlightlinux/slpam/blob/v1.17.2/man/pam_slinit.8) |
| Every log message of the module | [TROUBLESHOOTING.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TROUBLESHOOTING.md) |
| Moving a system from `pam_elogind.so`, and back | [MIGRATING.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/MIGRATING.md) |
| The sd-login clients (polkit, gdm, mutter) and the library that answers them | [LIBSLINIT-LOGIN.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/LIBSLINIT-LOGIN.md) |
| JSON user records applied at login, and what is left of one whose uid cannot be checked | [USER-RECORDS.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/USER-RECORDS.md) |
| What each test suite covers, and which CI runs | [TESTING.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md) |

Authentication is not covered either: the module has session hooks
only. The requirement this serves is
[Logging in on Sunlight does not depend on elogind](../requirements/slpam-login-without-elogind.md),
and the package work is in
[Dropping the elogind package](../plans/slpam-dropping-the-elogind-package.md).

## The specification

### Components

- **pam_slinit.so** (repository slpam, `src/pam` in the manifest). A C
  shared object. `make check` asserts its exported symbols are
  `pam_sm_close_session pam_sm_open_session` and its libraries
  `libc libdbus-1 libpam` (two `want=` lines of the `check` target in
  the Makefile).
- **slinit-logind** (repository slinit, `cmd/slinit-logind`). A Go
  daemon that owns `org.freedesktop.login1` on the system bus and, since
  v4.11.0, serves systemd's Varlink interface `io.systemd.Login` on
  `/run/systemd/io.systemd.Login`
  ([slinit-logind(8), "VARLINK INTERFACE"](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md#varlink-interface)).
- **The system bus address** is a constant in the module
  (`SLPAM_SYSTEM_BUS_ADDRESS` in `src/login1.c`);
  `DBUS_SYSTEM_BUS_ADDRESS` is never read
  ([DESIGN.md, "What the module does not trust"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#what-the-module-does-not-trust)).
  The Varlink socket's path is a constant in the same way
  (`SLPAM_VARLINK_LOGIN_ADDRESS` in `src/varlink.c`).

### The calls the module makes

The module tries the calls in the order of the table. Sources:
`src/varlink.c`, `src/login1.c` (`call_create`) and `src/pam_slinit.c`
(`register_session`, `release_session`) in slpam; `session.go` and
`varlinklogin.go` in `cmd/slinit-logind`.

| Call | When the module makes it | What the daemon does |
|------|--------------------------|----------------------|
| Varlink `CreateSession` | At open, when there are no resource limits to send | Same path as the D-Bus call (`createSession`) |
| `CreateSessionWithPIDFD` | At open, when Varlink is not used | Reads the pid from the pidfd, then as `CreateSession` |
| `CreateSession` | When the call above answers `UnknownMethod`, or no pidfd can be had or sent | Checks, makes the session, watches the leader |
| `ReleaseSession` | At close, and at open when the login fails; only for a session this login created | Ends the session now |
| `Inhibit` | Only with `inhibit=` or `XDG_SESSION_INHIBIT` | See slinit-logind(8), "Inhibitors" |

Who may call:

- Both create calls are root only on D-Bus; `CreateSessionWithPIDFD`
  also requires `flags` to be 0. The Varlink call is root only by the
  peer's uid.
- D-Bus `ReleaseSession` is allowed to root, and to a caller whose own
  session is the one named and belongs to the caller's user. Since
  slinit v4.25.0 (commit `a7e076de`) `""`, `self` and `auto` name the
  caller's own session there; the module never sends them. Varlink
  `ReleaseSession` is honoured only from inside the session it names,
  root included.
- The full table is
  [slinit-logind(8), "Who may call what"](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md#who-may-call-what).

How the module chooses and retries:

- **Varlink first** (since slpam v1.14.0). D-Bus is used when the socket
  is absent, nothing listens, its queue is full, the request could not
  be written whole, or the interface is not on it. A session with limits
  always goes over D-Bus: `io.systemd.Login` has no field for them.
- **The Varlink socket must be root's** (since slpam v1.17.0). Before it
  sends anything the module asks the kernel who listens (`SO_PEERCRED`).
  Unless that is root, or the user the module runs as, it logs a warning
  and uses D-Bus. A socket bind-mounted into a user namespace shows as
  another uid and is therefore not used.
- **The bus is probed before libdbus connects** (`bus_accepting`). A full
  listen queue fails the call at once. Since slpam v1.17.0 the probe
  also waits for the bus to answer, within the ten seconds the
  handshake has. What can still hold a login is a bus that stops between
  the probe and libdbus's own connect, with its listen queue filled by
  others
  ([TODO.md, section 7](https://github.com/sunlightlinux/slpam/blob/v1.17.2/TODO.md#7-after-the-2026-11-30-work-1130)).
- **A `CreateSession` that was sent and not answered fails the login**,
  on both transports, because the daemon may have created the session.
  The module waits 25 seconds (`SLPAM_CALL_TIMEOUT_MS`).
- **One unanswered call is repeated, over Varlink only** (since slpam
  v1.16.0): a `CreateSession` whose connection was reset before any
  reply (`ECONNRESET`, or `EPIPE` while writing), which means the call
  was never read. The module then waits at most eight seconds for the
  next daemon (`create_after_restart`; `SLPAM_RESTART_TIMEOUT_MS` is
  8000 in `src/login1.h`). A `ReleaseSession` left unread the same way
  goes to D-Bus at once.
- **A reply that has arrived is taken even when the 25 seconds are
  over**, on both transports: a login process that was stopped can find
  the time gone and the reply waiting. The module then looks once more,
  without waiting. Until slpam v1.17.0 there was one
  exception, over Varlink: when a signal the process handles had ended
  the wait, the reply was not looked at. The login failed and its
  session stayed until the process ended (`wait_for` in `src/varlink.c`;
  commit
  [`efb809c`](https://github.com/sunlightlinux/slpam/commit/efb809ccf5c871f9b77013a4b887fa0d11e0ac99)).
- **No `CreateSession` over D-Bus without room for the reply** (since
  slpam v1.17.0). The reply carries a file descriptor, and libdbus
  closes the connection when the process can have no more, so the
  session's id is lost. `call_login1` therefore holds a spare descriptor
  until there is something to read; without one the login fails before a
  session is made. In a program with threads another thread can still
  take the descriptor in between. `Inhibit`, whose reply carries one
  too, has no such guard.
- **Over D-Bus at most four attempts** (`call_create`): with the
  pidfd, with the pid, as the class a refused class falls back to, and
  without the properties. Over Varlink at most three: the call, the
  fallback class, and without the extra devices.
- **A session is released the way it was created**: over Varlink if
  created there, over D-Bus if the Varlink service has gone since, or
  if there is no memory for the Varlink call.

Every condition, with its reason, is in
[DESIGN.md, "Varlink first, then D-Bus"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#varlink-first-then-d-bus)
and "What the module does not trust" after it.

### When the login fails after the session was made

The `out:` part of `pam_sm_open_session` and `register_session`, both in
`src/pam_slinit.c`:

- **The session is released**, the inhibitor lock dropped, and
  `XDG_SESSION_ID`, `XDG_SEAT`, `XDG_VTNR`, `XDG_RUNTIME_DIR` and
  `DBUS_SESSION_BUS_ADDRESS` are removed from the PAM environment. Type,
  class and desktop stay: they say what was asked for.
- **A reply the module cannot use** fails the login too. Whether the
  session it names is released depends on what is wrong with it:

  | What is wrong | Over Varlink | Over D-Bus |
  |---------------|--------------|------------|
  | The session id is malformed | Released, since slpam v1.17.0 | Released, since slpam v1.17.0 |
  | Another field is missing or wrong | Released, since slpam v1.17.0 | Not released: the reply has another signature, and its id is not read (`reply_session_id`) |
  | No memory to read it | Read once more, since slpam v1.17.0; if that fails too, not released | Released, since slpam v1.17.0; this includes no free descriptor for the one in the reply |
  | No memory to copy what was read | Released, also before v1.17.0 | Released, also before v1.17.0 |

  An id is sent back only when it can be: an empty one, `self` and
  `auto` never are, since a logind reads them as the caller's own
  session.
- **What is not released** (the cases above, and a session whose reply
  never came, since its id is not known) ends with its leader, the login
  process.
- **What restricts the user is applied all the same**: the capability
  sets of the module's line and the user record, because with `optional`
  the login goes on
  ([DESIGN.md, "What the module sends"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#what-the-module-sends)).

### What CreateSession does, in order

`createSession` in
[`session.go` at v4.25.0](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/session.go#L502)
serves both transports. A refusal at steps 1 to 6 leaves nothing
behind, not even a used session id.

1. Places a console tty on `seat0` (`seatFromTTY`; see the next
   section).
2. Checks uid, type, class, desktop, seat and VT number
   (`checkCreateSessionArgs`).
3. Fills in an empty type and class (`defaultTypeClass`).
4. Refuses pid 1 and its own pid as leader; parses the resource limits.
5. Takes the D-Bus caller as leader when the pid is 0.
6. Releases ended sessions on the same VT, then applies the two
   `SessionBusy` rules, `SessionsMax`, and refuses a leader that has
   exited.
7. Allocates the id `c<N>`, makes the cgroups, writes the limits,
   prepares `/run/user/<uid>`.
8. Writes the session record, then moves the leader into the scope.
9. Writes the sd-login record under `/run/systemd/sessions` and the
   user record.
10. Exports the session object, announces the user's first login as
    `UserNew`, then `SessionNew`.
11. Starts the user's service manager when the class calls for one,
    arms the leader watch and the runtime limit.

Each transport then asks whether the pid still belongs to the leader it
was given (`leaderStillPinned`). If the leader has exited and been
reaped meanwhile, the session is ended again and the call refused. One
that has exited and is not reaped yet keeps its pid and passes; the
leader watch then ends the session. `CreateSession` with a bare pid
makes this check since v4.25.0 (commit `9f27b6ca`); the other two calls
did before.

What it refuses:

| Case | D-Bus error | Varlink error |
|------|-------------|---------------|
| Caller is not root | `AccessDenied` | `PermissionDenied` |
| Bad uid, type, class, desktop, VT number, tty against seat or VT | `InvalidArgs` | `InvalidParameter` |
| Class `none` | `InvalidArgs` | `InvalidParameter` |
| Leader is pid 1 or the daemon | `InvalidArgs` | `InvalidParameter` |
| Unknown property, or a limit out of systemd's range | `InvalidArgs` | no properties there |
| Seat not registered | `login1.NoSuchSeat` | `NoSuchSeat` |
| Caller's process cannot be learnt (no pid given) | `Failed` | `NoSessionPIDFD` |
| Leader already in a session | `login1.SessionBusy` | `AlreadySessionMember` |
| VT held by a non-greeter session | `login1.SessionBusy` | `VirtualTerminalAlreadyTaken` |
| `SessionsMax` reached | `LimitsExceeded` | `TooManySessions` |
| Leader has exited | `UnixProcessIdUnknown` | `InvalidParameter` when reaped before the call, else `io.systemd.System` `ESRCH` |
| Session cannot be recorded, such as a full `/run` | by errno, such as `System.Error.ENOSPC` | `io.systemd.System` with that errno; `EIO` until v4.25.0 |

The D-Bus names without a prefix are under
`org.freedesktop.DBus.Error.`; the Varlink ones are under
`io.systemd.Login.` except `PermissionDenied` and `InvalidParameter`
(`org.varlink.service.`), and `io.systemd.System`. The mapping is
`varlinkCreateError` in `varlinklogin.go`, and `createSession` there for
the leader and the caller.

When each check arrived (`git tag --contains <commit> | grep '^v' |
sort -V | head -1` in slinit):

| Behaviour | First release | Commit |
|-----------|---------------|--------|
| Pidfd call, placeholder fd, seat from the tty | v3.16.0 | `9b84b477` |
| The two `SessionBusy` rules | v3.16.0 | `301412a0` |
| systemd's argument checks, quoted sd-login records | v4.9.0 | `3b129008` |
| Ended holder of a VT released first | v4.23.0 | `e9fda594` |
| Exited leader refused; only the leader moved | v4.23.0 | `340c7678` |
| Empty type and class filled in; `UserNew` first | v4.24.0 | `d4b8fc39` |
| A process with an exited leader's pid is not refused as busy | v4.25.0 | `a0045b37` |

Notes on single steps:

- **Type and class.** An empty type becomes `x11` with a display, `tty`
  with a terminal, else `unspecified`; an empty class becomes
  `background` for an unspecified type, else `user`. Until v4.24.0 they
  were stored empty. pam_slinit always sends both, so a login through
  slpam is stored as before
  ([CHANGELOG 4.24.0](https://github.com/sunlightlinux/slinit/blob/v4.25.0/CHANGELOG.md#4240--2026-12-25)).
- **The argument checks** are systemd's, with its error names. They
  matter although the caller is root: the module takes type, class,
  desktop, seat and VT from `XDG_*` variables, and `class=greeter` is
  what lets a session share a VT. The same change quoted the strings
  written to `/run/systemd/sessions`; what went wrong before is in
  [the finding](../findings/slinit-logind-unquoted-session-records.md).
- **Only the leader is moved** into the scope. Until v4.23.0 the
  processes above the leader were tried when the leader was not in the
  scope afterwards (commit message of `340c7678`).
- **Signal order.** `exportSessionObject`, then `registerUserObject`
  for a user's first session, then `announceSession`, so `UserNew`
  precedes the first `SessionNew`. A user's `Slice` property is the
  unit name (`user-1000.slice`, `sliceName` in `objects.go`); the user
  record still holds the cgroup path.

### Who owns session lifetime

The daemon does. A session ends when its leader exits, which
slinit-logind watches through a pidfd, or when `ReleaseSession` is
called. This is systemd's contract since v258
([slinit-logind(8), "SESSION LIFETIME"](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md#session-lifetime)).
The module's release is the earlier end, for a login that finishes
while its leader lives on (a display manager's worker, a session that
left a process behind).

The file descriptor `CreateSession` returns plays no part:

- slinit-logind (v3.16.0 and later) returns a placeholder, one eventfd
  shared by all sessions (`sessionFD` in
  [`syscalls_linux.go`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/syscalls_linux.go#L26)).
- The module closes a placeholder at once and keeps a FIFO until close
  (`S_ISFIFO` test in `src/login1.c`). A logind older than v258,
  elogind included, ends the session when its FIFO closes, and the
  module talks to whichever daemon owns the bus name. How this was got
  wrong in slpam v1.10.x is in
  [the finding](../findings/slpam-closed-fifo-ended-elogind-sessions.md).
- The module releases only a session its own login created: the one the
  PAM handle remembers (`release_created` returns at once when it holds
  no session id), or one just made whose reply is of no use. The daemon
  always answers `existing` as false.

The leader watch (`armLeaderWatch`, `rewatchLeader`, `reapDeadSessions`
in `session.go`):

- **The leader is a process, not a number.** The record keeps the
  leader's pidfd inode (Linux 6.9 and later); a pid that now names
  another process counts as an exited leader. Since v4.25.0 the check
  whether a new leader is in a session already compares the inode too.
- **A leader that cannot be watched is tried again** every five seconds
  ([`leaderWatchRetry`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/session.go#L1029)),
  since v4.24.0 (commit `6e0ed3e4`). Before, a session whose leader
  could not be watched at login (no descriptor free) stayed listed
  after that process was killed, until the daemon was restarted.
- **A restarted daemon** ends every recorded session whose leader is
  gone and watches the rest. Records are in `/run` and outlast it. Since
  v4.25.0 it also finishes a `TerminateSession` that the last daemon had
  begun, and drops a record it cannot use (commits `7970bca2`,
  `0d1664e6`, `e1176c5b`).

The alternative design, the daemon watching a FIFO the module holds
open, was dropped when slinit-logind v3.16.0 took the pidfd contract.
slpam commit
[`c199141`](https://github.com/sunlightlinux/slpam/commit/c199141e0308693b19a6b3d15636da7297484b0c)
records the question as closed.

### Seat, VT and nesting

These decide whether a session counts as active and local, which is
what a polkit `allow_active` rule grants privileges to.

**What the module sends.** Seat and VT come from `XDG_SEAT` and
`XDG_VTNR`. For a tty login it leaves both to the daemon. For an X
display without `XDG_VTNR` it asks the X server for its VT and accepts
the answer only when the server's peer is root or the user logging in
([DESIGN.md, "What the module sends"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#what-the-module-sends)).
With class `none` it does not ask, since there is no session.
The module cannot tell a display manager's `XDG_*` value from one the
user set; keeping user input out of those variables is the job of the
PAM stack and `sshd_config`, which `slpam-audit` checks
([DESIGN.md, "The environment is input, so guard it"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#the-environment-is-input-so-guard-it)).

**Local or remote.** The session is sent as remote when `PAM_RHOST` names
a host other than `localhost`, a name below it, or either with
`.localdomain` (`slpam_is_localhost` in `src/context.c`). Since slpam
v1.17.0 a login from `127.0.0.1` or `::1` is remote: an ssh tunnel or a
proxy on the machine connects from there. Before, it was registered as
local.

**A user's service manager is not a login.** For the PAM service
`systemd-user` the module sends type `unspecified`, no tty, and class
`manager`, or `manager-early` for root, uid 65534 and system or dynamic
users, unless a class was asked for (since slpam v1.17.0).
slinit-logind accepts both classes and starts no service manager for
them (`sessionClasses` in `createargs.go`, `wantsUserManager` in
`usermanager.go`).

**Where the daemon places a session**
([`seatFromTTY`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/session.go#L324),
then `checkCreateSessionArgs` in `createargs.go`; a `/dev/` prefix on
the tty is dropped first):

| tty sent | Placed on | Refused with `InvalidArgs` when |
|----------|-----------|---------------------------------|
| `console` | `seat0`, VT as sent | a seat other than `seat0` was sent |
| `ttyN`, N from 1 | `seat0`, VT N | another seat, or another VT number, was sent |
| anything else | seat and VT as sent | never by this step |

Then, for a session that has a seat:

| Seat | VT number must be | Otherwise |
|------|-------------------|-----------|
| not registered | any | `NoSuchSeat` |
| `seat0`, machine has `/dev/tty0` | 1 to 63 | `InvalidArgs` |
| a seat without VTs | 0 | `InvalidArgs` |

**When a new session is refused as busy**
([`busyReason`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/session.go#L260),
after `releaseEndedOnVT` at L285):

| New session | State found | Result |
|-------------|-------------|--------|
| any class | leader leads or sits in a session | `SessionBusy` |
| `greeter`, on a VT of `seat0` | anything on that VT | accepted |
| other class, on a VT of `seat0` | only greeters on that VT | accepted |
| other class, on a VT of `seat0` | non-greeter there, leader exited | old one released, accepted |
| other class, on a VT of `seat0` | non-greeter there, leader running | `SessionBusy` |
| no seat, another seat, or VT 0 | anything | VT rule not applied |

- The first row is `su` or `sudo` run from a session. The module takes
  `SessionBusy` as success with nothing to open, as `pam_systemd` does.
- The fifth row is success with no session too: the login goes on, and
  nothing in it counts as active on the console. Over Varlink the module
  failed such a login until slpam v1.17.0, where D-Bus let it through.
- A greeter may share a VT either way round, which is how a display
  manager hands its VT to the user's session.
- A non-greeter session whose record names no leader still holds its VT
  (`leaderExited` returns false for pid 0; case "no leader on record"
  in `leaderwatch_test.go`).
- The fourth row exists since v4.23.0. The reason in the commit message
  of `e9fda594`: a getty that logs a user in by itself asks for the
  next session within milliseconds of the last one's end and could
  arrive before the leader watch. Whether systemd does the same was not
  compared.
- The two messages are `Already running in a session or user slice`
  and `Virtual terminal already occupied by a session`, the same
  strings as in
  [systemd v262 `logind-dbus.c`](https://github.com/systemd/systemd/blob/v262/src/login/logind-dbus.c#L1236)
  (lines 1236 and 1238; `git grep` in a systemd clone at tag v262).

**A seat without VTs has one active session** since v4.24.0 (commit
`ff969871`,
[`novt.go`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/novt.go)).
On a kernel without VTs, or in a container, the session that opens on
`seat0` comes to the front, `ActivateSession` brings another there, and
when the one in front ends none is active. Before, every session on
such a seat was active at once. A machine with VTs is not concerned:
there the foreground VT decides.

### Cgroups and runtime directory

**Layout.** The session's scope is `/sys/fs/cgroup/c<N>`, where `c<N>`
is the session id (`sessionScopePath`; `sessionCgroupPrefix` is `""`).
This is elogind's flat layout, not systemd's
`user.slice/user-<uid>.slice/session-<id>.scope`; see
[Deliberate divergences](#deliberate-divergences). The daemon also
makes `/sys/fs/cgroup/user.slice/user-<uid>.slice` and removes it at
the user's last logout; in `session.go` nothing is moved into it and no
limit is written to it.

**Runtime directory.** `/run/user/<uid>`, mode 0700, owned by the user.
On the user's first session the daemon mounts a tmpfs there when the
directory is empty and not already a mount point; where the mount is
refused it stays a plain directory (`makeRuntimeDir`). It is not
removed at the last logout.

**Reaping.** A scope still populated when its session ends cannot be
removed at once (`EBUSY`), which is the usual case: the module calls
`ReleaseSession` from the leader, inside the scope. The daemon then
watches the scope's `cgroup.events` and removes it once it has emptied;
at start it removes the scopes of sessions that no longer exist, and
since v4.25.0 stops again one that was being stopped (`removeScope`,
`sweepOrphanScopes` in
[`scopereaper.go`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/scopereaper.go)).

Releases with the reaper:

| Line | First release | Commit |
|------|---------------|--------|
| LTS 4.0.x | v4.0.6 | `094d99a` |
| 4.1 and later | v4.1.1 | `0bc90bb` |

```sh
git tag --contains 094d99a | sort -V   # v4.0.6 v4.0.7
git tag --contains 0bc90bb | grep '^v' | sort -V | head -1   # v4.1.1
git show v4.1.0:cmd/slinit-logind/scopereaper.go  # fatal: not in v4.1.0
```

v4.1.0 does not have it. A daemon without the reaper leaves one empty
cgroup per logout; why that was not caught earlier is in
[the finding](../findings/slinit-logind-session-scope-leak.md).

### Resource limits

slinit-logind enforces a session's limits, on the session's flat `c<N>`
cgroup, since v4.9.0 (commit
[`b0cbceec`](https://github.com/sunlightlinux/slinit/commit/b0cbceec83f394ad148da80ced0432c2ad383279);
`git tag --contains b0cbceec | grep '^v' | sort -V | head -1`). v4.8.0 and earlier
accept the array and do nothing with it, and the module cannot tell
which it is talking to.

- **The module** sends `MemoryMax`/`MemoryMaxScale`, `TasksMax`,
  `CPUWeight`, `IOWeight` and `RuntimeMaxUSec` as `CreateSession`
  properties, from the PAM data `pam_systemd` reads (`systemd.*`).
- **The daemon** writes them to the scope while it is still empty and
  ends the session when `RuntimeMaxUSec` has passed. Which file each
  property goes to is in
  [slinit-logind(8), "Resource limits"](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md#resource-limits).
- **A property the daemon does not know, or a value out of systemd's
  range,** refuses the call before anything is made. The module then
  opens the session once more without the properties and logs a
  warning.
- **A limit the kernel will not take** is logged and the others hold
  (`applySessionLimits` in `limits.go`).

slpam's end-to-end suite has two cases for this: one reads the cgroup
files while a login is held open, one waits for a session to end when
its run time is up. They run only with `SLPAM_E2E_LIMITS=1`
(`tests/e2e/run.py`), which the `real-daemon` CI job sets.

### What is inherited, and from where

| Behaviour | Source |
|-----------|--------|
| Method signatures, return tuple, `CreateSessionWithPIDFD` | systemd `logind-dbus.c` |
| `SessionBusy` rules, seat and VT from the tty, argument checks | systemd `manager_create_session_by_bus` |
| Session ends with the leader's pidfd; placeholder fd | systemd v258 |
| Keep the fd only if it is a FIFO | systemd commit [`49f7149947`](https://github.com/systemd/systemd/commit/49f7149947e963a94d15c51e4505d2ddd24b872d) |
| Varlink `io.systemd.Login` | systemd |
| What a session is registered as (type, class, cron and ssh ttys) | `pam_systemd.c`, via slpam's `src/context.c` |
| Id shape `c<N>`, flat cgroup, `/run/systemd/sessions` records | elogind |

Only the two `SessionBusy` strings were compared with systemd's source
for this re-read; the other rows are what the comments in slinit's and
slpam's source name as their model. The oldest tags that contain
`49f7149947` are v260-rc1 and v260 (`git tag --contains` in a systemd
clone).

slpam and slinit are under the Apache License 2.0 (their `LICENSE`
files). systemd and elogind were read for behaviour, not copied; the
commit message of slpam `c199141` says so in those words.

## Deliberate divergences

One source per list. This section names only what crosses the boundary
between module and daemon and links to the list that holds the rest.

**The daemon against elogind.** The list is
[slinit-logind(8), "What differs from elogind"](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/man/slinit-logind.8.md#what-differs-from-elogind),
a section the manual has since v4.24.0. Four of its entries are about
this path: a session ends with its leader, root may release any session
by its id, the runtime directory stays after the last logout, and a
session's `Scope` is the path of its cgroup. Where this page and the
manual disagree, the manual at the tag is the source.

**The daemon against systemd.**

- **Flat cgroup layout.** A libelogind takes the first component of a
  process's cgroup path as its session id, so a nested layout would
  make `sd_pid_get_session()` fail for every session process (comment
  above "Session scope layout" in
  [`session.go`](https://github.com/sunlightlinux/slinit/blob/v4.25.0/cmd/slinit-logind/session.go#L576)).
  On Sunlight the reader is now slpam's own library:
  [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/sunlight-base/template)
  depends on `libslinit-login-elogind`, which installs `libelogind.so.0`
  as a link to `libslinit-login.so.0`, and that library keeps the same
  first-component rule
  ([LIBSLINIT-LOGIN.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/LIBSLINIT-LOGIN.md#compatible-with-libelogind-oddities-included)).
  Whether to nest is open; see below.
- **A released session ends at once.** systemd-logind keeps it listed
  as closing; the manual states the difference under "VARLINK
  INTERFACE".
- **Session ids stay `c<N>`**, where systemd names a session after its
  audit session (the manual, "D-BUS INTERFACE").

**The module against `pam_systemd`.** The list is
[DESIGN.md, "Where it still differs from `pam_systemd`"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#where-it-still-differs-from-pam_systemd).
Those that depend on the daemon:

- **The module releases only a session it created.** `pam_systemd`
  releases whatever `XDG_SESSION_ID` names. slinit-logind lets root
  release any session, so a module running as root must not release
  someone else's.
- **A VT that is taken lets the login through on either transport.**
  `pam_systemd` fails it over Varlink and lets it through over D-Bus.
- **Who serves the Varlink socket is checked.** `pam_systemd` does not
  check. This and the entry above are from "Varlink first, then D-Bus"
  and "What the module does not trust" in the same file; systemd's
  source was not read for them.
- **A refused properties array does not refuse the login.** The module
  retries once without it; `pam_systemd` fails the login. The comment
  in `src/login1.c` gives the case: elogind answers any non-empty array
  with `EBUSY` (not checked against elogind's source for this page), so
  a stack that set a limit would otherwise lock every user out on a
  half-migrated system. The retry is slpam commit
  [`dc594b2`](https://github.com/sunlightlinux/slpam/commit/dc594b2ed1d547746e7355a0519f2191e1f159b9),
  first released in v1.11.0.

**The module's construction.**

- **C, not Go.** A PAM module is loaded with `dlopen` into `login`,
  `sshd`, `gdm` and `su`; a Go shared object would put the Go runtime
  in every one of them. Recorded in the comment on `slpam` in the
  [manifest](https://github.com/sunlightlinux/slmanifests/blob/6b0032cfbd45f1f92150754d6abc09fd3b07e6d3/default.xml);
  the measurement is in
  [DESIGN.md, "C, not Go"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#c-not-go).
- **libdbus-1, not sd-bus.** sd-bus comes from libsystemd or
  libelogind, which the module exists to remove (the next section of
  the same file).

## Open questions

- **The display-manager path has no automated test** (implementation). Covered
  against the real daemon, per
  [TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md#what-none-of-it-shows):
  a greeter holding a VT of `seat0`, the user's session opening on it,
  a second non-greeter session refused, a greeter allowed back
  (`test_a_display_manager_hands_its_vt_to_the_user` in
  `tests/e2e/run.py`, in slpam releases since v1.13.0). Not covered by
  any test: a display manager itself with its PAM stacks and VT
  switching, a console login on a real VT, and the X display path
  against a server on a VT. Those need Sunlight on hardware or in a VM.
  The targets added in v1.17.0 do not change this: `e2e-san` and
  `e2e-faults` run the module against the mock daemon, `soak` runs
  logins against a real slinit-logind but is in no CI job, and
  `test-build` is about compiler flags.

  Tried by hand on 2026-12-27 (UTC) with the slpam 1.17.2 packages, on
  one VM (slinit 4.24.2, kernel 7.3.0) and on a laptop (slinit 4.25.0).
  The record is a session log outside the repositories, the laptop's
  part pasted into it by the system's owner, so a reader cannot check
  it:

  | Where | Tried | Seen |
  |-------|-------|------|
  | VM | `login -f` on tty5 | Session of class `user` on `seat0`, VT 5; session and cgroup gone after logout |
  | VM | sddm restarted | New active session of class `greeter`, type `x11`; the old one released |
  | Laptop | A user's login at SDDM's greeter, into Plasma | One session, active: class `user`, type `wayland`, `seat0`, VT 3, in its own cgroup `/c2`; no greeter session left |

  So the result of the hand-over from the greeter to a user's session
  has been seen once. The full output, and what that login does not
  show, are in
  [the requirement](../requirements/slpam-login-without-elogind.md#level-1-on-an-installed-system). Not
  seen on the laptop: the logout, a second login, and a console login.
  `login -f` on the VM asks for no password. Manual runs are not a test
  that runs again, so the status stays "partial".

  The laptop's session had no desktop. That was SDDM's build, which did
  not set `XDG_SESSION_DESKTOP`, not the module; slpkgs' sddm sets it
  since 0.21.0_7 (0.21.0_9 is current at this page's last edit)
  ([the requirement](../requirements/slpam-login-without-elogind.md#level-1-in-the-packages)).
- **Should sessions be nested under the user's slice?**
  (responsibility: it decides which side can apply per-user limits, and
  every sd-login client has to read the new layout). slpam's
  [TODO.md, section 8](https://github.com/sunlightlinux/slpam/blob/v1.17.2/TODO.md)
  calls it "A layout decision, not taken". The daemon reports the
  prefix in force as the `SessionCgroupPrefix` property and ignores a
  non-empty `SessionCgroupPrefix=` key (the manual, "CONFIGURATION").
  Until it is decided, a user's slice carries no limits.

Answered, and now in the body:

| Question | Answer | Since |
|----------|--------|-------|
| Who enforces session limits, on which cgroup? | slinit-logind, on `c<N>` | slinit v4.9.0 |
| How much input validation belongs in the daemon? | All of systemd's checks | slinit v4.9.0 |
| What is stored for an empty type or class? | systemd's defaults | slinit v4.24.0 |
| FIFO watched by the daemon, or the pidfd contract? | The pidfd contract | slinit v3.16.0 |

## What changed in this page

### 2026-12-27: slpam v1.17.2 and slinit v4.25.0

The page named slpam v1.16.0 and slinit v4.24.1 before (sldocs commit
`e2695a3`). Statements that expired:

| Earlier statement | Now | Since |
|-------------------|-----|-------|
| D-Bus is used when the Varlink socket is absent, nothing listens, or the interface is not on it | Also when neither root nor the module's own user listens | slpam v1.17.0 |
| A session made over Varlink is released over D-Bus if the Varlink service has gone since | Also if there is no memory for the Varlink call | slpam v1.17.0 |
| A restarted daemon ends the sessions whose leader is gone and watches the rest | It also finishes an interrupted `TerminateSession`, stops again a scope that was being stopped, and drops a record it cannot use | slinit v4.25.0 |
| D-Bus `ReleaseSession` from a caller that is not root must name the session | `""`, `self` and `auto` mean the caller's own | slinit v4.25.0 |

Expired later the same day (they stood in sldocs commit `d4c2f78`):

| Earlier statement | Now | Since |
|-------------------|-----|-------|
| Nobody logged in through the display manager as a user | One login on record, through SDDM on a laptop | 2026-12-27, 12:33 UTC |
| slpam v1.17.2 and slinit v4.25.0 have not been tested together as far as this page knows | Not by a test suite; that login used the packages of both | 2026-12-27, 12:33 UTC |

Statements that were wrong or incomplete when written:

| Earlier statement | What holds |
|-------------------|------------|
| D-Bus is used when the Varlink socket is absent, nothing listens, or the interface is not on it | Also when its listen queue is full or the request could not be written whole |
| A request that was sent and not answered is retried in one case | Only a Varlink `CreateSession` is |
| The module releases only a session its own PAM handle created | Also one just made that the handle could not be made to remember |
| `CreateSession` is called only after `UnknownMethod` | Also when no pidfd can be opened or sent over the bus |
| `ReleaseSession` is called at close | Also at open, when the login fails after the session was made |
| `SessionBusy` is success with nothing to open | Over Varlink a taken VT failed the login until slpam v1.17.0 |
| Three limit cases read the cgroup files | One does; one waits for the run time to end; the third is about libslinit-login reading a record |
| The Varlink error for a caller whose pid is unknown: "not read" | `NoSessionPIDFD` |
| An exited leader is `ESRCH` over Varlink | `InvalidParameter` when it had been reaped before the call |

### 2026-12-26: the rewrite

The page was rewritten on 2026-12-26 (UTC). The earlier text and its
dated notes are in this file's git history up to sldocs commit
`8ab6441`. Statements of earlier versions that were wrong or stopped
holding:

| Earlier statement | Now | Since |
|-------------------|-----|-------|
| The leader and the ancestors of the caller are placed in the scope | Only the leader | slinit v4.23.0 |
| A second non-greeter session on a VT is always refused | Not when the holder's leader has exited | slinit v4.23.0 |
| Type and class are stored as given | An empty one is filled in | slinit v4.24.0 |
| The daemon makes none of systemd's four argument checks | It makes them | slinit v4.9.0 |
| Limits are accepted and ignored by a released slinit | Applied | slinit v4.9.0 |
| The scope fix is in v4.0.6 only, unreleased on main | v4.1.1 on the feature line; v4.0.7 has it too | 2026-11-28, 2026-12-26 |
| A Varlink call that was sent is never retried | A reset before any reply is | slpam v1.16.0 |
| "No polkit in the daemon" | It asks polkit for some calls; the create calls stay root only | slinit v4.0.3 (VT switches) |
| The flat layout is to be revisited once the clients are rebuilt | Clients were not rebuilt; the library was replaced | read at slpkgs `dcb005bf8cc` |
| The display manager's half of the test is not released | Released | slpam v1.13.0 |
| The module's reasoning is in slpam's README | In docs/DESIGN.md | slpam v1.12.0 |

Removed without replacement:

- The paragraphs on how slpam's first TODO.md weighed the FIFO option
  ("Phase C"); one sentence and the commit remain.
- The statement that slpam's limit cases passed against a slinit build
  on 2026-11-30: no record of that run was found today, and the cases
  were not run again.
- The account of which commit first refused a whole session over one
  limit; the behaviour of today is stated instead.
- "No polkit in the daemon" as a divergence: it stopped being one, and
  the create calls were never polkit's.
- The opening paragraphs on the Varlink release night (which of slinit
  4.9.0, 4.10.0 and 4.11.0 had which half). What holds: the daemon's
  half is in slinit since v4.11.0, the module's in slpam since v1.14.0.
