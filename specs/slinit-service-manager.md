# slinit: a dinit-compatible service manager and init

**Status:** implemented — read at v4.1.0 (feature line) and v4.0.6
(long-term-support line), both tagged 2026-11-28. On 2026-12-01 the
feature line is at v4.12.0 and v4.0.6 is still the newest 4.0.x. This document
is an overview: it says what slinit inherits, from where, and where it
deliberately differs. The reference for every directive, option and
command is slinit's own manual, linked below, and is not restated here.

*Update 2026-12-02:* v4.13.0 was tagged later on 2026-12-01 (14:09 UTC,
after the sentence above was written) and is the newest feature
release; v4.0.6 is still the newest 4.0.x. Its CHANGELOG entry, and
4.12.0's, add a faster `slinitctl` start and `slinitctl boot-time` for
normal users, nothing this overview describes. At v4.13.0
`pkg/control/protocol.go` still has `CPVersion` 7 and
`MinCompatVersion` 1. The measured sizes below were not re-measured.

*Update 2026-12-09:* the feature line has moved on to v4.16.0
(2026-12-08), through v4.14.0 (2026-12-02), v4.14.1 (2026-12-05) and
v4.15.0 (2026-12-07); v4.0.6 is still the newest 4.0.x. At v4.16.0
`pkg/control/protocol.go` still has `CPVersion` 7 and
`MinCompatVersion` 1. v4.14.0 and v4.15.0 bring more of systemd's
semantics to units loaded directly (their CHANGELOG ledes list what
changes); this overview was not re-read against them, so a statement
below about where slinit differs from systemd may be out of date.

## Scope

Covers slinit the daemon (PID 1, system manager, per-user manager,
container init), its service-description format, its control protocol
and `slinitctl`, in terms of what is compatible with what.

Does **not** cover:

- the directive, option and command lists — see
  [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-service.5.md),
  [slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit.8.md),
  [slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinitctl.8.md)
  and the generated
  [doc/features.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/features.md);
- the compatibility promises between slinit versions — see
  [STABILITY.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md)
  and the requirement
  [slinit-lts-fixes-only](../requirements/slinit-lts-fixes-only.md);
- the companion daemons (slinit-logind, slinit-journald, the
  `timedate1` / `hostname1` / `locale1` daemons) and the converters,
  beyond naming them — see
  [doc/tools.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/tools.md);
- how Sunlight's own service tree is configured (that belongs in
  `config/`).

## The specification

### Measured size

Measured at slinit `0bc90bb` (on `main`, one commit after v4.1.0: the
slinit-logind scope reaper; `main` has moved on since) with
`go run ./tools/stats`, on 2026-11-28:

| What | Count | How `tools/stats` counts it |
|---|---|---|
| Directives the parser accepts | 344 | `features.DiscoverDirectives` over `pkg/config/parser.go` |
| Control-protocol commands / replies | 66 / 50 | `Cmd*` / `Rply*` constants |
| Binary directories under `cmd/` | 52 | directories |
| Man pages | 53 | files under `doc/man/` |
| Unit tests | 4281 | `func Test*` across the tree |
| Functional (QEMU) cases | 344 | cases (344 files on disk) |
| Acceptance (SSH) cases | 218 | as reported ("219 files on disk") |

The directive count is slinit's own surface. It is a different number
from "the 437 directives systemd defines" for `.service`, `.socket`
and `.timer` units that the
[README](https://github.com/sunlightlinux/slinit/blob/v4.1.0/README.md)
says slinit either reads or reports as unsupported; that second figure
was not re-measured here.

### Inherited from dinit

slinit began as a Go port of [dinit](https://github.com/davmac314/dinit)
and keeps its model. dinit references below are pinned to commit
[`26a689c`](https://github.com/davmac314/dinit/tree/26a689c6aeab39be18e75365f8588db9c351cc4b)
of dinit's master branch (2026-11-24).

- **Service-description format.** One file per service, `key = value`
  lines; dinit's settings are accepted under their dinit names where
  slinit has a counterpart, aliases included (`termsignal`,
  `rlimit-addrspace`, `run-in-cgroup`). `=` and `:` are interchangeable
  on every setting, as dinit's
  [dinit-service(5)](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/doc/manpages/dinit-service.5.m4)
  says (since slinit 3.21.0; before, the "wrong" one was a parse error).
- **Service types and dependency kinds.** `process`, `scripted`,
  `bgprocess`, `internal`, `triggered`; `depends-on`, `depends-ms`,
  `waits-for`, `before`, `after`, and their `.d` directory forms.
- **State machine.** Two-phase transitions driven by a propagation
  queue and a transition queue, processed as dinit's
  `service_set::process_queues` does
  ([`service.h`](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/src/includes/service.h)).
  The order in which each queue is drained differs; see below.
- **Activation model.** A service started explicitly is "marked
  active"; one started because a dependent needs it stops when no
  longer needed. `slinitctl enable` adds a `waits-for` edge **and
  starts** the dependency, and `reload` re-reads a service description
  — both as in
  [dinitctl(8)](https://github.com/davmac314/dinit/blob/26a689c6aeab39be18e75365f8588db9c351cc4b/doc/manpages/dinitctl.8.m4).
- **Control-protocol numbering.** Commands 0-28 and replies 50-79 keep
  the numbers of dinit's `cp_cmd` / `cp_rply` enums
  (`src/includes/control-cmds.h`); `CPVersion` is 7 and
  `MinCompatVersion` 1 (`pkg/control/protocol.go`).
- **PID-1 command line.** Since v4.0.4 slinit reads it with the rules of
  dinit's `process_commandline_arg` (`src/dinit.cc`): every word
  starting with `-` is an option wherever it appears, and a naked word
  is a service name only after `-m` / `-o` (or `single`). See
  [the soft-reboot finding](../findings/slinit-softreboot-flags-after-kernel-args.md)
  for why this matters for a Go PID 1.
- **`failure-conditions`**, adapted from dinit 0.23.0, with one
  difference listed below.

### Taken from elsewhere

Features layered on from runit, s6-linux-init, OpenRC, upstart, finit,
launchd, immortal, sysvinit and systemd's service-manager subset are
listed per upstream in the README's
[Where each upstream shows up](https://github.com/sunlightlinux/slinit/blob/v4.1.0/README.md#where-each-upstream-shows-up)
table; doc/features.md records the provenance of each name where it
has been traced (the README says about half so far). systemd
`.service` units, with their drop-ins and their `.socket` / `.timer`
units, load directly.

## Deliberate divergences

Each with the reason slinit records for it. Where no reason is
recorded, that is said.

### From dinit

| Divergence | Recorded reason | Source |
|---|---|---|
| Control-protocol packets carry slinit's own framing (dinit has no length prefix), so the two daemons' clients are not interchangeable as such. `slinitctl` detects a dinit daemon and speaks dinit's framing to it (since 3.17.0). | **No reason recorded** in slinit's docs for the framing choice itself. | [STABILITY.md, Control protocol](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#control-protocol); [slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit.8.md) |
| The propagation and transition queues are drained first-in first-out; dinit's are last-in first-out (`slist` insert-at-front, `pop_front`). | Kept FIFO deliberately when it caused a double-counted dependency, because every transition depends on the order; the bug was fixed with an order-independent guard instead. Recorded in the commit and CHANGELOG, not in the manual. | [`fdbe607`](https://github.com/sunlightlinux/slinit/commit/fdbe6075121183df6a54204da2c019ac45d39fc2); [finding](../findings/slinit-soft-dependency-counted-twice.md) |
| `failure-conditions`: dinit always counts a hard dependency's failure as the dependent's failure; slinit only with the `dependency-fails` token, off by default. | slinit never marked a dependent failed when a running dependency died, and a setup may rely on that. | [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-service.5.md), `failure-conditions` |
| On the PID-1 command line, an unknown option, a missing or bad value, or an empty word is reported and ignored; dinit exits. | "PID 1 must boot." | [slinit(8), KERNEL COMMAND LINE](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit.8.md) |
| Additions dinit does not have: the `prepared-by` dependency, and many settings from other upstreams. | Additive; dinit files still load. | [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-service.5.md) |

### From systemd

The operator-facing ones are collected in the
[operator's guide](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/operators-guide.md#coming-from-systemd)
("The five differences that actually matter"). In summary, with the
reasons recorded there or in the README:

- **No targets.** Ordering is by dependencies between services; the
  boot milestone is a service called `boot`. A unit's
  `After=network.target` is dropped on conversion, because turning it
  into a dependency on a service named `network` would make the unit
  fail to load wherever no such service exists.
- **`reload` and `enable` mean what they mean in dinit**, not systemd:
  `reload` re-reads the description (`reload-signal` signals the
  daemon), and `enable` also starts. Inherited, see above.
- **No separate `.socket` / `.timer` / `.path` objects** — these are
  directives on the service. "One file per service, always."
- **Runlevels, where present, are aliases over the dependency graph.**
  slinit "does not carry a second state machine or config format to
  accommodate them" (README).
- **Out of scope:** systemd's unit object model on D-Bus, and
  networkd, resolved, homed (README, slinit(8)).

### Where a divergence was a bug

STABILITY.md treats a change that brings slinit closer to dinit (where
it claims dinit compatibility) or to an interface another project owns
(login1, `timedate1`, the OpenRC shims) as a fix, called out under
`Changed` when visible. Examples in the CHANGELOG: `slinitctl start`
waiting for the outcome (v2.3.5), `""` in a command being an empty
argument (v4.0.3). Such parity fixes are not deliberate divergences
and are not listed above.

## Open questions

- **Should the FIFO/LIFO queue difference be documented in the manual
  and audited?** It hid one real bug; whether other order-dependent
  bookkeeping hides more is not recorded as checked. This is a
  responsibility question — who owns dinit-parity audits now that
  upstream syncs are periodic rather than continuous.
- **The framing divergence has no recorded reason.** If the reason is
  lost, a future "make it wire-compatible" change cannot be judged.
- **The provenance of about half of the accepted names is untraced**
  (README), so "compatible with X" cannot yet be checked name by name
  for the other half. *Update 2026-12-05:* the README still says "about
  half" at v4.14.1; the count it rests on, in
  [doc/features.md](https://github.com/sunlightlinux/slinit/blob/v4.14.1/doc/features.md),
  is 297 curated of 486 there, which leaves 189, nearer two fifths.
  *Update 2026-12-24:* at v4.23.1 the README says "about three in five"
  traced, and
  [doc/features.md](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/features.md)
  counts 312 curated of 501: the same 189 untraced, of fifteen more
  names.
