# slinit: a dinit-compatible service manager and init

**Status:** implemented - re-read on 2026-12-26 (UTC) at slinit
v4.24.1 (`4dff2c80`, tagged 2026-12-26), the newest feature release,
and at dinit commit `26a689c` (2026-11-24) for the dinit side.

This document is an overview: it says what slinit inherits, from where,
and where it deliberately differs. The reference for every directive,
option and command is slinit's own manual, linked below, and is not
restated here.

How it was re-read: every statement below was checked against the
files of the v4.24.1 tree (`git archive v4.24.1 | tar -x`) and of the
dinit checkout at the pinned commit. Nothing was installed, booted or
run except slinit's own `go run ./tools/stats`. The long-term-support
line (newest: v4.0.7, 2026-12-26) was not re-read in full; what was
checked there is under [The 4.0 line](#the-40-line).

## Scope

Covers slinit the daemon (PID 1, system manager, per-user manager,
container init), its service-description format, its control protocol
and `slinitctl`, in terms of what is compatible with what.

Does **not** cover:

- the directive, option and command lists - see
  [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit-service.5.md),
  [slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit.8.md),
  [slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinitctl.8.md)
  and the generated
  [doc/features.md](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/features.md);
- the compatibility promises between slinit versions - see
  [STABILITY.md](https://github.com/sunlightlinux/slinit/blob/v4.24.1/STABILITY.md)
  and the requirement
  [slinit-lts-fixes-only](../requirements/slinit-lts-fixes-only.md);
- the companion daemons (slinit-logind, slinit-journald, the
  `timedate1` / `hostname1` / `locale1` daemons) and the converters,
  beyond naming them - see
  [doc/tools.md](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/tools.md);
- how Sunlight's own service tree is configured (that belongs in
  `config/`).

## The specification

### Measured size

Printed by slinit's own counter, run in an extracted tree:

```
git archive <ref> | tar -x -C <new dir>
cd <new dir> && GOTOOLCHAIN=auto go run ./tools/stats
```

Both columns were produced on 2026-12-26. The first is the commit this
page was first measured at on 2026-11-28 (`0bc90bb`, one commit after
v4.1.0); re-running it today prints the figures recorded then.

| What `tools/stats` counts | `0bc90bb` | v4.24.1 |
|---|---|---|
| Directives the parser accepts | 344 | 425 |
| Control-protocol commands (`Cmd*`) | 66 | 70 |
| Control-protocol replies (`Rply*`) | 50 | 53 |
| Binary directories under `cmd/` | 52 | 62 |
| Man pages under `doc/man/` | 53 | 63 |
| Unit tests (`func Test*`) | 4281 | 7899 |
| Functional (QEMU) cases | 344 | 467 |
| Acceptance (SSH) cases | 218 | 218 |

The acceptance suite has 219 files on disk at both refs; the tool
reports 218 of them as cases. The functional suite has as many files
as cases.

The directive count is slinit's own surface. It is a different number
from "the 437 directives systemd defines" for the units slinit loads,
each of which the
[README](https://github.com/sunlightlinux/slinit/blob/v4.24.1/README.md)
says slinit either reads or reports as unsupported; that figure is the
README's and was not measured here.

### Inherited from dinit

slinit began as a Go port of [dinit](https://github.com/davmac314/dinit)
and keeps its model. The dinit side was read at commit
[`26a689c`](https://github.com/davmac314/dinit/tree/26a689c6aeab39be18e75365f8588db9c351cc4b)
(2026-11-24, five commits after dinit's v0.23.0 by `git describe`).
dinit's master has moved on since; nothing newer was read.

**Service-description format.** One file per service, `key = value`
lines. `=` and `:` are interchangeable on every setting since slinit
3.21.0 (before, the other one was a parse error); dinit's
[dinit-service(5)](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/doc/manpages/dinit-service.5.m4)
says "There is currently no functional difference between either form
of assignment". The dinit spellings `termsignal`, `rlimit-addrspace`
and `run-in-cgroup` are kept as aliases, and STABILITY.md promises
they stay.

**Service types and dependency kinds.** The types `process`,
`bgprocess`, `scripted`, `internal` and `triggered`; the dependencies
`depends-on`, `depends-ms`, `waits-for`, `before`, `after`, and the
`.d` directory forms of the first three (slinit-service(5), SERVICE
TYPES and DEPENDENCIES).

**State machine.** Two-phase transitions driven by a propagation queue
and a transition queue. The propagation queue is emptied, including
what the propagations themselves queue, before one transition runs, as
in dinit's `service_set::process_queues`
([`service.h`](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/src/includes/service.h),
line 1164; slinit `pkg/service/set.go`, line 1186). The order inside
each queue differs; see [From dinit](#from-dinit).

**Activation model.** A service started explicitly is marked active;
one started because a dependent needs it stops when it is no longer
needed (slinit(8), SERVICE ACTIVATION MODEL). `slinitctl reload`
re-reads a service description from disk and tells the process
nothing. `slinitctl enable` adds a `waits-for` edge from a source
service (the boot service by default), keeps it as a symlink, and
starts the service through that edge when the source is up. Both are
as
[dinitctl(8)](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/doc/manpages/dinitctl.8.m4)
describes them. Two details from the `enable` entry of slinitctl(8):

- it starts nothing when the source is not up or the edge is already
  there, so a service enabled and then stopped on purpose stays
  stopped;
- since 4.15.0 `enable` and `disable` take `--now`, and every service
  named is handled, not only the first.

**PID-1 command line.** Since 4.0.4 every word starting with `-` is an
option wherever it appears, "as in dinit", and a naked word is a
service name only after `-m` / `-o`, or when it is `single` (slinit(8),
KERNEL COMMAND LINE; dinit's `process_commandline_arg` in
`src/dinit.cc`). See
[the soft-reboot finding](../findings/slinit-softreboot-flags-after-kernel-args.md)
for why this matters for a Go PID 1.

**`failure-conditions`** (since 3.8.0), adapted from the dinit setting
of the same name, which dinit released in 0.23.0 (dinit `NEWS` at the
pin). One difference is listed under [From dinit](#from-dinit).

### Control-protocol numbering

Read from
[`pkg/control/protocol.go`](https://github.com/sunlightlinux/slinit/blob/v4.24.1/pkg/control/protocol.go)
at v4.24.1 and dinit's `src/includes/control-cmds.h` at the pin.

| Range | Whose | What |
|---|---|---|
| 0-30 | dinit's | commands (`cp_cmd`), all 31 |
| 35-73 | slinit's | commands, all 39 |
| 50-79 | dinit's | replies (`cp_rply`); 56 and 57 unused in both |
| 90-99, 110-124 | slinit's | replies, 25 |
| 100-102 | dinit's | information packets (`cp_info`) |

- `CPVersion` is 7 and `MinCompatVersion` is 1 (lines 66-67).
  STABILITY.md says both stay so throughout 4.x.
- Commands 29 and 30 are dinit's `ENABLE_SERVICE_V7` and `REM_DEP_V7`;
  slinit has them as `CmdEnableServiceV7` and `CmdRmDepV7` (lines 109
  and 116).
- The totals agree with the size table: 31 + 39 = 70 commands, 28 + 25
  = 53 replies.
- A reply can grow without a new number: `RplyReloadAllResult` (98)
  carries a third count since 4.24.0, which per the CHANGELOG an older
  `slinitctl` ignores.

Same numbers are not the same wire format; see
[From dinit](#from-dinit).

### Taken from elsewhere

Features layered on from runit, s6-linux-init, OpenRC, upstart, finit,
launchd, immortal, sysvinit and systemd's service-manager subset are
listed per upstream in the README's
[Where each upstream shows up](https://github.com/sunlightlinux/slinit/blob/v4.24.1/README.md#where-each-upstream-shows-up)
table. doc/features.md records the provenance of each name where it
has been traced: at v4.24.1 it says "Provenance is curated for 320 of
509 entries", and the README calls that "about three in five".

Version 4.24.0 added eight service settings; its entry in the
[CHANGELOG](https://github.com/sunlightlinux/slinit/blob/v4.24.1/CHANGELOG.md)
names them in its opening paragraph.

### Foreign formats that load directly

From the FOREIGN SERVICE FORMATS section of slinit(8) at v4.24.1. A
name with no native description falls back, in this order, to an
init.d script and then to a systemd unit. A native description always
wins.

| Format | What loads | Since |
|---|---|---|
| SysV/LSB init script | the script under the init.d directories | not checked |
| OpenRC script | runs without OpenRC installed | 4.24.0 |
| systemd `foo.service` | the unit and its drop-ins | not checked |
| `foo.socket`, `foo.timer` | read with `foo.service` | not checked |
| `foo.path` | read with `foo.service` | 4.14.0 |
| template instance `foo@bar` | from `foo@.service` | 4.22.0 |

- Before 4.24.0 only an OpenRC script's own `start` and `stop` were
  called; one that set `command` and had neither did not start.
- "Only *.service* units load": `.timer`, `.socket`, `.path`, `.mount`
  and `.target` units on their own are not loaded. A service's own
  socket, timer and path units become directives on the one service.
- A unit is read only when something names it. A directory is never
  enumerated, so installing a package that ships units adds nothing to
  the boot graph.
- The unit is translated in memory; nothing is written to disk.

The converters (`slinit-systemd-convert` and the others) are the
other route, and are out of scope here.

### The 4.0 line

The page describes the feature line. At v4.0.7 these were checked
(`git show v4.0.7:<file>`), and no more:

- `CPVersion` 7 and `MinCompatVersion` 1; commands 29 and 30 are
  present, though the comment and STABILITY.md there still say "0-28";
  slinit's own numbers end at command 68 and reply 120.
- slinit(8) there says "Only *.service* units load." with no path
  unit, template instance or OpenRC-without-OpenRC text; `enable` has
  no `--now`.
- The `dependency-fails` token and "PID 1 must boot" are there.

## Deliberate divergences

Each with the reason slinit records for it. Where no reason is
recorded, that is said.

### From dinit

**Packet framing.** The control protocol "keeps dinit's command and
reply numbers but frames packets its own way, so the two daemons'
clients are not interchangeable as such"
([slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit.8.md),
DESCRIPTION). dinit has no length prefix
([STABILITY.md, Control protocol](https://github.com/sunlightlinux/slinit/blob/v4.24.1/STABILITY.md#control-protocol)).
Since 3.17.0 `slinitctl` detects a dinit daemon and speaks dinit's
format to it. Reason: **none recorded** for the framing choice itself
(searched for "framing" and "length prefix" in README, STABILITY.md
and `doc/*.md`).

**Queue order.** slinit's two queues are first-in first-out: appended
to, and read from the front (`pkg/service/set.go`, lines 1147-1208).
dinit's are last-in first-out: its `slist` inserts at the front and
pops the front (`src/includes/dinit-ll.h`, line 119). Reason: the
order was kept when it exposed a double-counted dependency, because
every transition depends on it; the bug was fixed with an
order-independent guard instead (slinit
[`fdbe607`](https://github.com/sunlightlinux/slinit/commit/fdbe6075121183df6a54204da2c019ac45d39fc2),
first released in v3.21.4; see the
[finding](../findings/slinit-soft-dependency-counted-twice.md)). The
difference is in that commit message, not in the manual.

**`failure-conditions`.** In dinit 0.23.0 "Dependency failure is now
always considered to be a failure of the dependent" (`NEWS`). In
slinit that needs the `dependency-fails` token, which is off by
default. Reason: "slinit never marked a dependent failed when a
running dependency died" (CHANGELOG 3.8.0); without the token the
stop reason stays *normal*, "as it always was"
([slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit-service.5.md),
`failure-conditions`).

**Errors on the PID-1 command line.** An unknown option, an option
left without its value, a value that does not parse, or an empty word
is reported and ignored, and the rest of the line is still read. dinit
exits (`src/dinit.cc`: `process_commandline_arg` returns 1 and `main`
returns). Reason: "dinit refuses these, but PID 1 must boot"
(slinit(8), KERNEL COMMAND LINE).

**Additions.** The `prepared-by` dependency and the settings taken
from other upstreams are not in dinit. They are additive: a dinit
description does not use them.

### From systemd

The operator-facing ones are in the operator's guide, under
[Coming from systemd](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/operators-guide.md#coming-from-systemd)
("The five differences that actually matter"). In summary:

1. **No targets.** Ordering is by dependencies between services; the
   boot milestone is a service called `boot`. A unit's
   `After=network.target` is dropped on conversion, with a note,
   because a dependency on a service named `network` would make the
   unit fail to load wherever no such service exists.
2. **`reload` re-reads the description**; it is not `systemctl
   reload`. Telling the daemon to reload is `reload-signal`.
3. **`enable` starts the service**, like `systemctl enable --now`.
   Inherited from dinit, with the limits given under
   [Inherited from dinit](#inherited-from-dinit).
4. **No `.socket` / `.timer` / `.path` objects.** These are directives
   on the service: "One file per service, always." A systemd unit's
   own socket, timer and path units are read into them (see
   [Foreign formats that load directly](#foreign-formats-that-load-directly)).
5. **Running is not the same as enabled.** A service can be up because
   a dependent needs it without being marked active.

Two more, from the README:

- **Runlevels, where present, are aliases over the dependency graph.**
  slinit "does not carry a second state machine or config format to
  accommodate them".
- **Out of scope:** "systemd's unit object model on D-Bus", and
  networkd, resolved and homed.

### Where a divergence was a bug

STABILITY.md treats a change that brings slinit closer to dinit (where
it claims dinit compatibility) or to an interface another project owns
(login1, `timedate1`, the OpenRC shims) as a fix, called out under
`Changed` when visible. Examples in the CHANGELOG: `slinitctl start`
waiting for the outcome (2.3.5), `""` in a command being an empty
argument (4.0.3). Such parity fixes are not deliberate divergences
and are not listed above.

## Open questions

- **Should the FIFO/LIFO queue difference be documented in the manual
  and audited?** It hid one real bug; whether other order-dependent
  bookkeeping hides more is not recorded as checked. This is a
  responsibility question: who owns dinit-parity audits now that
  upstream syncs are periodic rather than continuous.
- **The framing divergence has no recorded reason.** If the reason is
  lost, a future "make it wire-compatible" change cannot be judged.
- **The provenance of 189 of 509 accepted names is untraced** at
  v4.24.1 (509 - 320; doc/features.md has 189 "TODO: annotate
  provenance" rows), so "compatible with X" cannot be checked name by
  name for those.
- **The dinit pin is a month old.** The comparison above is with dinit
  as of 2026-11-24. Whether this page follows dinit's master or stays
  at a named commit until someone re-reads it is not decided.

## What changed in this page

Statements of earlier versions that were wrong or stopped holding. The
earlier text and its dated notes are in this file's git history up to
sldocs commit 8ab6441.

| Statement | Was | Now | Since |
|---|---|---|---|
| Refs the page is read at | v4.1.0 and v4.0.6 | v4.24.1; v4.0.7 in part | 2026-12-26 |
| Directives | 344 | 425 | grew with each release |
| Commands / replies | 66 / 50 | 70 / 53 | by v4.23.1 |
| Binary directories / man pages | 52 / 53 | 62 / 63 | by v4.23.1 |
| Unit tests | 4281 | 7899 | v4.24.1 |
| Functional cases | 344 | 467 | v4.24.1 |
| dinit's command numbers | 0-28 | 0-30 | wrong from the start |
| Provenance traced | "about half" | 320 of 509 | README reworded by v4.23.1 |
| systemd units that load | `.service`, `.socket`, `.timer` | also `.path`, template instances | 4.14.0, 4.22.0 |
| OpenRC scripts | not mentioned | run without OpenRC | 4.24.0 |
| `enable` "adds an edge and starts" | unconditional | only when the source is up | manual wording; `--now` since 4.15.0 |

Notes on the table:

- "0-28" was the wording of slinit's own comment and STABILITY.md;
  slinit corrected both in `fef607b5` (2026-12-24, in v4.24.0). The
  constants 29 and 30 were in the file at v4.1.0 already.
- The intermediate measurement of 2026-12-24 (417 directives, 7271
  unit tests, 443 functional cases, at slinit `9932628b`) is dropped
  from the size table; it was not re-run today.
- The dinit divergences table became prose under the same heading;
  no divergence was removed. The control-protocol numbering and the
  foreign formats, which were bullets and notes, are sections of
  their own.
- New in this version: the 4.0-line section, and the open question
  about the age of the dinit pin.
