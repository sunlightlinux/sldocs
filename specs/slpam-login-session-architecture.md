# Login sessions: pam_slinit.so and slinit-logind over login1

**Status:** partial.

Sessions are registered, tracked and released end to end. No automated
test covers a display-manager login or a console login on a real VT.
As of slpam v1.11.0 and slinit v4.1.0 / v4.0.6 (2026-11-28). Resource
limits are sent by the module and applied by slinit-logind from v4.9.0
(`5597057f`); the same work adds systemd's CreateSession checks (see
Open questions). Both were released on 2026-11-30, in slinit v4.9.0 and
slpam v1.13.0. (Until 2026-12-01 this paragraph also called that work
unreleased, as it was a few hours before the cut.)

> **Update 2026-12-05.** the links to slpam's reasoning pointed at
> sections of its README at v1.11.0. From v1.12.0 (`5d17788`) the
> README is a landing page and the reasoning is in docs/DESIGN.md,
> where the links now go, at v1.12.0. The five sections cited are word
> for word the same in the two files (`diff` of each section,
> whitespace aside). The links to the README's "Testing" section stay
> on v1.11.0.

> **Update 2026-12-24.** Re-read at slpam v1.16.0 (2026-12-18) and
> slinit v4.23.1 (2026-12-20), the newest tags. The status stays
> "partial" for the reason its second sentence gives: slpam's
> [TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md#what-none-of-it-shows)
> still lists a display manager itself, a console login on a real VT
> and the X display path against a server on a VT as covered by no
> test. Statements below that have a note of this date:
>
> - when a second session on a VT is refused ("Seat, VT and nesting");
> - which Varlink failure is retried ("The calls");
> - which release first carries the scope fix on the 4.x line
>   ("Cgroups and runtime directory");
> - which library reads the flat cgroup layout on Sunlight, and that
>   the daemon asks polkit for some calls ("Deliberate divergences");
> - that the display manager's half of the test is released ("Open
>   questions").
>
> Also compared with the two tags and found as written: the module's
> library set (`make check` still wants `libc libdbus-1 libpam`),
> `sessionFD` in `syscalls_linux.go`, `busyReason` and `seatFromTTY` in
> `session.go`, and the flat `c<N>` scope. The rest of the document
> was not read against the code again for this update.

> **Update 2026-12-26.** slinit's newest tag is now
> [v4.24.1](https://github.com/sunlightlinux/slinit/tree/v4.24.1)
> (2026-12-26), after v4.24.0 (2026-12-25); slpam's is still v1.16.0.
> The four functions this document describes by name (`busyReason`,
> `seatFromTTY`, `releaseEndedOnVT`, `leaderExited`) are the same text
> at v4.23.1 and v4.24.1 (`git grep -h -W <name> <tag> --
> cmd/slinit-logind`, compared), and `syscalls_linux.go` and
> `varlinklogin.go` have no difference between the two tags. Three
> things v4.24.0 changed are inside this document's scope and have a
> note of this date: what is stored for an empty type and class (under
> "Open questions"), a leader that could not be watched, and a section
> the manual gained, both just below. The status stays "partial".
>
> - **A leader that could not be watched is tried again.** The
>   lifetime rule here is that a session ends when its leader exits.
>   Until v4.24.0 a session whose leader could not be watched at login
>   (no descriptor free) stayed listed after that process was killed,
>   until the daemon was restarted; since v4.24.0 the watch is tried
>   again every five seconds (`leaderWatchRetry` in
>   [session.go at v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/cmd/slinit-logind/session.go);
>   CHANGELOG 4.24.0, "a session no longer stays behind because its
>   leader could not be watched").
> - **The manual now lists the differences from elogind itself.**
>   [slinit-logind(8) at v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit-logind.8.md#what-differs-from-elogind)
>   has a section "What differs from elogind" that v4.23.1 did not
>   have (`git show v4.23.1:doc/man/slinit-logind.8.md | grep -c
>   'differs from elogind'` prints 0). Among its entries: "A session
>   ends with its leader. elogind keeps it until the descriptor
>   *CreateSession* returned is closed." It is the project's own
>   statement of what this document calls deliberate divergences; where
>   the two disagree, the manual at the tag is the source.

**Registration over Varlink: released on 2026-12-01, in slpam 1.14.0
and slinit 4.11.0.** The module registers over systemd's Varlink
interface `io.systemd.Login` first and over login1 when the daemon does
not serve it, and applies systemd JSON user records at login; the
daemon serves the interface (so a login gets a session with the
dbus-daemon stopped), its List calls, and grants a session's
`ExtraDeviceAccess` to udev `xaccess-<ID>` devices.

slinit 4.10.0, cut the same night from another branch, has none of the
daemon's half; against it, and against 4.9.0 and elogind, slpam 1.14.0
registers over login1 as before. slinit-logind(8), "VARLINK INTERFACE", says how far
systemd's own `pam_systemd.so` was tested against it.

## Scope

This document covers the path that turns a login into a session:
`pam_slinit.so`, loaded by `login`, `sshd`, `su` or a display manager,
calls `org.freedesktop.login1` on the system bus, and slinit-logind
records the session, places its leader in a cgroup and creates the
runtime directory. It also covers which side owns which responsibility.

It does not cover the rest of login1 (seats, activity, device access,
sleep, inhibitor rules, who may call what). Those are in
[slinit-logind(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-logind.8.md).
It does not cover authentication: the module has only session hooks. It
does not cover the libelogind clients (polkit, gdm, mutter, ...) that
read session state afterwards.

> **Update 2026-12-24.** Those clients have a document of their own
> since slpam v1.12.0:
> [docs/LIBSLINIT-LOGIN.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/LIBSLINIT-LOGIN.md)
> describes `libslinit-login`, the library that answers their sd-login
> calls from slinit-logind's records (see the note under "Flat cgroup
> layout" below). It is still outside this document. So are the user
> records the module applies at login,
> [docs/USER-RECORDS.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/USER-RECORDS.md),
> and what each suite covers,
> [docs/TESTING.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md).

The module's own behaviour is documented in its repository. This page
links there and does not repeat it:

| What | Where |
|------|-------|
| Why the module exists, its decisions, every rule it applies, where it differs from `pam_systemd` | [slpam README](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md) |
| Source layout, what is kept between open and close | [docs/ARCHITECTURE.md](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/ARCHITECTURE.md) |
| Moving a system from `pam_elogind.so`, and back | [docs/MIGRATING.md](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/MIGRATING.md) |
| Every log message | [docs/TROUBLESHOOTING.md](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/TROUBLESHOOTING.md) |
| Arguments, variables, return values | [pam_slinit(8)](https://github.com/sunlightlinux/slpam/blob/v1.11.0/man/pam_slinit.8), [slpam-audit(8)](https://github.com/sunlightlinux/slpam/blob/v1.11.0/man/slpam-audit.8) |
| The daemon's side of sessions | [slinit-logind(8), SESSION LIFETIME](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-logind.8.md#session-lifetime) |

## The specification

### Components

- **pam_slinit.so** (repository slpam, `src/pam` in the manifest). This
  is a C shared object with two exported functions, linked against
  libpam, libdbus-1 and libc only. `make check` in slpam asserts that
  symbol set and that library set.
- **slinit-logind** (repository slinit, `cmd/slinit-logind`). This is a
  Go daemon that owns `org.freedesktop.login1`. It runs as an ordinary
  slinit service, not inside PID 1.
- **The system bus.** The module never reads `DBUS_SYSTEM_BUS_ADDRESS`;
  the bus address is fixed at build time
  ([DESIGN.md, "What the module does not trust"](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#what-the-module-does-not-trust)).

### The calls

| Call | Made by the module | slinit-logind |
|------|--------------------|---------------|
| `CreateSessionWithPIDFD` | First choice at open. The leader is given as a pidfd. | Since 3.16.0. Root only (since 3.15.0). `flags` must be 0. |
| `CreateSession` | Used only when the call above fails with `UnknownMethod`. | Root only. Same signature and same return tuple as systemd's. |
| `ReleaseSession` | At close, and only for a session this PAM handle created. | Allowed from inside the session it names, or from root. |
| `Inhibit` | Only with `inhibit=` or `XDG_SESSION_INHIBIT`. | Rules in slinit-logind(8), "Who may call what". |

Since slpam 1.14.0 the module first tries
`io.systemd.Login.CreateSession` on `/run/systemd/io.systemd.Login`,
when it has no resource limits to send (the Varlink interface has no
field for them, as in `pam_systemd`), and falls back to the calls above
when the socket is absent or the method unknown. A failure after the
request was sent is not retried over D-Bus, since the daemon may already
have created the session.

> **Update 2026-12-24.** One such failure is retried since slpam
> v1.16.0: a connection reset before any reply (`ECONNRESET`, or
> `EPIPE` while writing). The kernel answers that when the other end
> closed with the call still unread, as a login daemon that was killed
> or crashed leaves it, so that call cannot have created a session.
> The module makes it again, over Varlink or D-Bus, and waits for the
> daemon that replaces the dead one for at most eight seconds
> (`SLPAM_RESTART_TIMEOUT_MS` in `src/login1.h`). A call that was read
> and not answered still fails the login, as the sentence above says.
> The conditions are in
> [DESIGN.md at v1.16.0, the same section](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/DESIGN.md#varlink-first-then-d-bus),
> and the release's reasons in the 1.16.0 entry of slpam's CHANGELOG.

The rules are in
[slpam's DESIGN.md, "Varlink first, then D-Bus"](https://github.com/sunlightlinux/slpam/blob/v1.14.0/docs/DESIGN.md#varlink-first-then-d-bus);
slpam's integration suite logs in through `login -f` and sshd against
slinit-logind 4.11.0 with the dbus-daemon stopped by `SIGSTOP`
(`tests/integration/run.py`, class `Varlink`), in CI too since slpam
`91621cb`, and skips those cases against a daemon without the socket
(4.10.0 and before).

Sources: the module's calls are in
[`src/login1.c`](https://github.com/sunlightlinux/slpam/blob/v1.11.0/src/login1.c).
The daemon's methods are in
[`cmd/slinit-logind/session.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit-logind/session.go)
(`CreateSessionWithPIDFD`, `CreateSession`, `ReleaseSession`). The
authorization rules are in the man page linked above.

### Who owns session lifetime

The contract is systemd's since v258. A session ends when its leader
exits, which slinit-logind watches through a pidfd. It also ends when
`ReleaseSession` is called. The file descriptor that `CreateSession`
returns plays no part in it:

- slinit-logind (3.16.0 and later) returns a placeholder there. It is
  one eventfd shared by all sessions
  ([`syscalls_linux.go`, `sessionFD`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit-logind/syscalls_linux.go)).
- The module closes a placeholder at once. A FIFO is kept until close,
  because a logind older than v258, elogind included, ends the session
  as soon as its FIFO closes. The module talks to whichever daemon owns
  the bus name, and on a half-migrated system that can still be
  elogind. For how this was got wrong in slpam v1.10.x, see
  [the finding](../findings/slpam-closed-fifo-ended-elogind-sessions.md).

So the session's end is decided by the daemon, through the pidfd. The
module's release is an earlier end, used when the login finishes before
the leader exits.

This was not always the design. When slpam was first committed,
[`TODO.md` section 4](https://github.com/sunlightlinux/slpam/blob/fbd45bedd4ed28f9f6d9f2e7b4a74b841b76eaf7/TODO.md)
left the FIFO question open. The option it preferred was for
slinit-logind to start watching the FIFO ("Phase C"), with the module
holding it open.

That option was dropped when slinit-logind 3.16.0
adopted the v258 pidfd contract instead
([slinit CHANGELOG, 3.16.0](https://github.com/sunlightlinux/slinit/blob/v4.1.0/CHANGELOG.md#3160--2026-11-13);
slpam commit
[`c199141`](https://github.com/sunlightlinux/slpam/commit/c199141e0308693b19a6b3d15636da7297484b0c)
records it as closed: "systemd v258 ends a session with its leader's
pidfd and returns a placeholder fd; slinit-logind 3.16 does the same").
Phase C would have built the daemon around a contract systemd itself
had just left.

### Seat, VT and nesting

These decide whether a session counts as "active and local", which is
what polkit-style `allow_active` rules grant privileges to. Both sides
check them:

- **The module** takes seat and VT from `XDG_SEAT` and `XDG_VTNR`. For a
  tty login it leaves both unset. For an X display without `XDG_VTNR` it
  asks the X server for its VT, and accepts the answer only when the
  server's peer is root or the user logging in. The reason is that any
  user can bind the abstract socket name of an unserved display
  ([DESIGN.md, "What the module sends"](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#what-the-module-sends)).
- **slinit-logind** (3.16.0 and later):
  - It puts a virtual-console tty or `console` on `seat0` and reads the
    VT number from the tty. It refuses a contradicting seat or VT with
    `InvalidArgs`.
  - It refuses with `SessionBusy` when the leader is already inside a
    session (`su` or `sudo` run from a session), or when a session that
    is not a greeter already holds the VT on `seat0`. The functions are
    `seatFromTTY` and `busyReason` in
    [`session.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit-logind/session.go#L133).
  - The two `SessionBusy` messages are word for word systemd's.
    Verified by comparing `busyReason` with
    [systemd v262 `logind-dbus.c`](https://github.com/systemd/systemd/blob/v262/src/login/logind-dbus.c#L1236).

  > **Update 2026-12-24.** Since slinit v4.23.0
  > ([`e9fda594`](https://github.com/sunlightlinux/slinit/commit/e9fda594a2fb1bcf72db1afdf5fc32aada223c38))
  > the second refusal has a step in front of it. `createSession` in
  > [`session.go` at v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/cmd/slinit-logind/session.go#L456)
  > calls `releaseEndedOnVT(seatID, vtnr, sessionClass)` before it takes
  > the session lock and before it calls `busyReason`. For a request
  > that is not a greeter's, on `seat0`, with a VT number, that function
  > releases every recorded non-greeter session on the same VT whose
  > leader has already exited (`leaderExited`: the pidfd cannot be
  > opened because the process is gone, names another process than the
  > one recorded, or reads as exited, reaped or not).
  >
  > `busyReason` itself is unchanged, so what is refused now is a new
  > non-greeter session on a VT that a non-greeter session **whose
  > leader is still running** holds; one whose record names no leader
  > also still holds it (`leaderwatch_test.go`, "no leader on record").
  > Sessions on other VTs are left to their own leader watch. The
  > nesting refusal and the two messages are as described above.
  >
  > The commit gives the reason: a getty that logs a user in by itself
  > asks for the next session within milliseconds of the last one's
  > end and could arrive before the daemon's leader watch, be refused,
  > and, since the module takes `SessionBusy` as nothing to open, log
  > the user in without a session. Whether systemd does the same was
  > not compared. Both transports reach this code: the Varlink
  > `CreateSession` in `varlinklogin.go` goes through the same
  > `createSession`, and answers the two cases as
  > `io.systemd.Login.VirtualTerminalAlreadyTaken` and
  > `AlreadySessionMember`.
- **The module treats `SessionBusy` as success** with nothing to open,
  as `pam_systemd` does.

The module cannot tell a display manager's `XDG_*` value from one the
user set. Keeping user-controlled input out of those variables is
therefore the job of the PAM stack and `sshd_config`. `slpam-audit`
checks for this
([DESIGN.md, "The environment is input, so guard it"](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#the-environment-is-input-so-guard-it)).

### Cgroups and runtime directory

slinit-logind places the session leader, and the ancestors of the
calling process, in `/sys/fs/cgroup/c<N>`, where `c<N>` is the session
id. This is elogind's flat layout, not systemd's
`user.slice/.../session-<id>.scope`. See the divergences below. It
creates `/run/user/<uid>` itself.

A scope that is still in use at `ReleaseSession` is removed once it has
emptied. That fix shipped in slinit v4.0.6 and is **not in v4.1.0**,
which was cut earlier the same day. On slinit main it is commit
`0bc90bb`, unreleased as of 2026-11-28. Checked with
`git tag --contains 094d99a` (lts/v4.0: `v4.0.6` only) and
`git show v4.1.0:cmd/slinit-logind/scopereaper.go` (absent).

> **Update 2026-12-26.** The same command now prints two tags,
> `v4.0.6` and `v4.0.7`: the second 4.0.x release with the fix was
> tagged on 2026-12-26.

> **Update 2026-12-24.** On the 4.x line the first release with
> `0bc90bb` is v4.1.1 (`git tag --contains 0bc90bb | sort -V | head
> -1`); slpam's README at v1.16.0 gives the same two versions under
> "Compatibility".

Before
the fix, every logout through either PAM module leaked one empty
cgroup. The slinit documentation records the defect itself
([v4.0.6 CHANGELOG](https://github.com/sunlightlinux/slinit/blob/v4.0.6/CHANGELOG.md)),
and [the finding](../findings/slinit-logind-session-scope-leak.md)
records why it was not caught earlier.

### Resource limits

The module sends `MemoryMax`/`MemoryMaxScale`, `TasksMax`, `CPUWeight`,
`IOWeight` and `RuntimeMaxUSec` as `CreateSession` properties. They come
from `pam_set_data()` under `systemd.*`, as with `pam_systemd`.
**slinit-logind accepted the array and ignored it** at v4.0.6, at v4.1.0
and at commit `0bc90bb` (the tip of main on 2026-11-28); it applies the
limits from v4.9.0, as the next paragraph says.

Method, at those three refs:
`git grep -n properties <ref> -- cmd/slinit-logind/session.go` gives
five lines at each ref. All are the type comment, the two signatures
and the pass-through from `CreateSessionWithPIDFD` to `CreateSession`.
None of them read the values.

A limit set this way therefore does not
hold on a slinit released before v4.9.0 (the next paragraph; until
2026-12-05 this sentence said "on a released slinit", which stopped
being true with that release). The module's own text said so too
([DESIGN.md](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#where-it-still-differs-from-pam_systemd)).

Slinit commit
[`b0cbceec`](https://github.com/sunlightlinux/slinit/commit/b0cbceec83f394ad148da80ced0432c2ad383279)
(released in slinit v4.9.0, the first release after v4.8.0, which is
why slpam's README and man page say "slinit-logind after 4.8.0")
applies them to the session's
`c<N>` cgroup: `memory.max`, `pids.max`, `cpu.weight` (or `cpu.idle`
for `idle`), `io.weight`, and a `RuntimeMaxUSec` timer that terminates
the session.

A limit the kernel will not take is logged and the
others hold, as systemd applies a scope's attributes (changed after
review in
[`e6452b61`](https://github.com/sunlightlinux/slinit/commit/e6452b61);
the first version refused the whole session, and the module then
registered it with no limits at all).

slpam's
real-daemon e2e checks the files while a login is held open
(`SLPAM_E2E_LIMITS=1`), and passed against that build on 2026-11-30.

### What is inherited, and from where

| Behaviour | Source |
|-----------|--------|
| Method signatures, return tuple, `CreateSessionWithPIDFD` | systemd `logind-dbus.c` (v262 checked) |
| `SessionBusy` for nesting and an occupied VT, seat/VT from the tty | systemd `logind-dbus.c`, `manager_create_session_by_bus` (v262) |
| Session ends with leader pidfd; placeholder fd | systemd v258 |
| Keep the fd only if it is a FIFO | `pam_systemd` after systemd commit [`49f7149947`](https://github.com/systemd/systemd/commit/49f7149947e963a94d15c51e4505d2ddd24b872d) (first tag containing it: v260-rc1, per `git tag --contains` in a systemd clone) |
| What a session is registered as (type, class, cron/ssh ttys, X displays) | `pam_systemd.c` (v262), via slpam's `src/context.c` |
| Session id shape `c<N>`, flat cgroup, `/run/systemd/sessions` records | elogind, because the libelogind clients read them |

systemd and elogind are LGPL, and slpam and slinit are Apache-2.0. They
were used as references for behaviour; their code was not copied. slpam
commit
[`c199141`](https://github.com/sunlightlinux/slpam/commit/c199141e0308693b19a6b3d15636da7297484b0c)
says this ("read for behaviour, not copied").

## Deliberate divergences

These are the ones that cross the boundary between module and daemon.
The module's own list is in
[DESIGN.md, "Where it still differs from `pam_systemd`"](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#where-it-still-differs-from-pam_systemd).

- **The module is in C, not Go.** A PAM module is loaded with `dlopen`
  into `login`, `sshd`, `gdm` and `su`. A Go shared object would put the
  Go runtime, with its threads and garbage collector, into every one of
  those processes, and they fork. The decision is recorded in the
  [manifest](https://github.com/sunlightlinux/slmanifests/blob/b0ffa0b914abb71df8d1013b50d8835e3142ef67/default.xml)
  comment on `slpam`. The measurement behind it is in the
  [slpam DESIGN.md, "C, not Go"](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#c-not-go).
- **libdbus-1, not sd-bus.** sd-bus comes from libsystemd or libelogind,
  which is what the module exists to remove (same README).
- **Flat cgroup layout.** Void's libelogind, linked by polkit,
  gnome-shell and others, takes the first path component as the session
  id. A nested systemd layout would make `sd_pid_get_session()` fail for
  every session process. This is recorded in the comment above "Session
  scope layout" in `session.go` at
  [v4.1.0](https://github.com/sunlightlinux/slinit/blob/v4.1.0/cmd/slinit-logind/session.go#L292).
  It follows from serving clients Sunlight does not build itself, and
  should be revisited once those clients are rebuilt.

  > **Update 2026-12-24.** The layout is still flat at slinit v4.23.1,
  > and the comment is unchanged
  > ([`session.go`](https://github.com/sunlightlinux/slinit/blob/v4.23.1/cmd/slinit-logind/session.go#L487)).
  > What changed is the library that reads it. On slpkgs' `next` at
  > `4bc29a2` (tagged `next-2026-12-24-4bc29a263925`),
  > [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/sunlight-base/template)
  > depends on `libslinit-login-elogind`, which installs
  > `libelogind.so.0` as a link to slpam's `libslinit-login`. That
  > library keeps the same rule on purpose, "A process's session is the
  > first component of its cgroup path"
  > ([LIBSLINIT-LOGIN.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/LIBSLINIT-LOGIN.md)),
  > so the clients were not rebuilt, and the condition this item names
  > for revisiting the layout is not what happened. slpam's
  > [TODO.md, section 8](https://github.com/sunlightlinux/slpam/blob/v1.16.0/TODO.md)
  > records nesting sessions under the user's slice as "A layout
  > decision, not taken".
- **The module releases only a session it created.** `pam_systemd`
  releases whatever `XDG_SESSION_ID` names. slinit-logind lets root
  release any session, so a module running as root must not release
  someone else's.
- **A refused properties array does not refuse the login.** The module
  retries once without the properties. `pam_systemd` fails the login
  instead. elogind 252 refuses any non-empty array with `EBUSY`, so a
  stack that set `systemd.tasks_max` would otherwise lock every user out
  on a half-migrated system. slpam commit
  [`dc594b2`](https://github.com/sunlightlinux/slpam/commit/dc594b2ed1d547746e7355a0519f2191e1f159b9)
  found and fixed this in testing, before any release shipped the
  limits.
- **No polkit in the daemon.** slinit-logind checks callers by uid,
  using the rules systemd-logind applies when built without polkit
  (slinit-logind(8), "Who may call what").

  > **Update 2026-12-24.** No longer true as a heading. The uid rules
  > are still the base, but
  > [slinit-logind(8) at v4.23.1, "Who may call what"](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/man/slinit-logind.8.md#who-may-call-what)
  > adds: "The VT switches, and since 4.5.0 the power and sleep calls,
  > ask polkitd as well", and lists further calls as "Root, or whom
  > polkit allows". `CreateSession` and `CreateSessionWithPIDFD`, the
  > calls this document is about, are listed there as root only.

## Open questions

- **Who enforces session limits, and on which cgroup?** Answered in
  slinit v4.9.0 (`5597057f`): slinit-logind,
  on the flat `c<N>` cgroup (see Resource limits above). The user's
  `user-<uid>.slice` carries no limits.
- **How much input validation belongs in the daemon?** In
  `manager_create_session_by_bus`, systemd v262 checks four things
  before it creates a session. slinit-logind at v4.1.0 checks none of
  them:
  - session type against its enum;
  - session class against its enum, refusing `none`;
  - `desktop` for unsafe characters;
  - that a named seat exists, and the VT number's range on a seat with
    VTs.

  It stores type and class as given. `CreateSession` is root-only, so
  the input comes from a PAM module running as root. But `class=greeter`
  is what allows a session to share a VT, and the module takes the class
  from the environment.

  > **Update 2026-12-26.** "As given" no longer holds for an empty
  > type or class. Since v4.24.0 `createSession` fills them in before
  > storing (`defaultTypeClass` in
  > [createargs.go at v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/cmd/slinit-logind/createargs.go),
  > absent at v4.23.1): type *x11* with a display, *tty* with a
  > terminal, else *unspecified*; class *background* for an unspecified
  > type, else *user*. CHANGELOG 4.24.0 gives the reason ("They were
  > stored empty, so `sd_session_get_class()` failed for the session")
  > and says that pam_slinit always sends both, so a login through
  > slpam is stored as before.

  **Answered on 2026-11-30** (slinit
  [`3b129008`](https://github.com/sunlightlinux/slinit/commit/3b129008),
  released in v4.9.0): all of systemd's
  checks, with its error names (`NoSuchSeat` for an unregistered seat).
  The same change found a worse gap behind this one: the daemon wrote
  these strings into `/run/systemd/sessions/<id>` unquoted, so a desktop
  of `x\nUID=0\nACTIVE=1` gave the session root's uid and made it active
  to anything asking sd-login, polkit included. They are now quoted as
  systemd's `env_file_fputs_assignment()` quotes them.
- **The display-manager path is untested.** slpam's suites cover
  `login(1)` and `sshd` against the real daemon in a container, and the
  module through a mock. Nothing automated covers a greeter handing its
  VT to a user session
  ([slpam README, "Testing"](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#testing)).

  Since 2026-11-30, on slpam `main` after v1.12.0 (`ea383ac`, not
  released), the daemon's half is covered against the real
  slinit-logind: a greeter holding seat0's VT, the user's session opening
  on it, a second non-greeter session refused with `SessionBusy`
  (`test_a_display_manager_hands_its_vt_to_the_user`), and elogind 252's
  own `pam_elogind.so` getting a session for a greeter and for the user
  on its VT (`tests/integration/pam-elogind.sh`). A display manager
  itself is still not run anywhere.

  > **Update 2026-12-24.** `ea383ac` is released: the first tag with it
  > is slpam v1.13.0 (`git tag --contains ea383ac`). At v1.16.0 the
  > last sentence still holds; see the Status note of this date.
