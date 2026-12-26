# The slinit 4.0 line takes fixes only and breaks nothing a 3.22 setup relies on

**Status:** partially met.

Through v4.0.6 the 4.0 line added no directive, option,
control-protocol command or reply (measured below). But two of its six
patch releases, v4.0.3 and v4.0.4, carry behaviour changes a working
setup could notice — 23 and 13 `Changed` entries by their own
CHANGELOG headers — released as declared exceptions to the rule.

Counting `Changed` headings misses behaviour changes filed under
*Fixed*: v4.0.6's `before:` fix changes start order (804884f's message
says so), so the count of releases that changed behaviour is a lower
bound. No automated check enforces the rule; it is kept by review.

> **Update 2026-12-24.** v4.0.6 is still the newest 4.0.x release, so
> what is measured below covers the whole line as it stands:
> `git tag -l 'v4.0.*'` in slinit ends at v4.0.6, and the branches
> `origin/lts/v4.0` and `origin/release/v4.0` are both at `804884f`,
> the commit v4.0.6 names (`git log v4.0.6..origin/lts/v4.0` prints
> nothing; later the same day `lts/v4.0` received one backported fix
> and a CI job, `49273353` and `f7f785bd`, neither released). On the
> feature line, at v4.23.1 (2026-12-20),
> [`pkg/control/protocol.go`](https://github.com/sunlightlinux/slinit/blob/v4.23.1/pkg/control/protocol.go)
> still has `CPVersion` 7 and `MinCompatVersion` 1 (lines 66-67).
> Whether a 3.22 setup works unchanged on the feature releases after
> v4.1.0, the rest of (2) below, was not assessed for this update.

> **Update 2026-12-26.** For the feature line: at v4.24.1, its newest
> tag,
> [`pkg/control/protocol.go`](https://github.com/sunlightlinux/slinit/blob/v4.24.1/pkg/control/protocol.go) still has
> `CPVersion` 7 and `MinCompatVersion` 1 (lines 66-67). On the second
> half of (2), [STABILITY.md's History](https://github.com/sunlightlinux/slinit/blob/v4.24.1/STABILITY.md#history) at
> that tag now has entries for v4.24.0 and v4.24.1, each a change of
> behaviour that by its own words waits for a major by the letter of
> the rules; they are the project's record of where a setup from an
> earlier 4.x may see a difference. The assessment itself was still
> not made.

> **Update 2026-12-25.** This covers the releases, and the newest is
> still v4.0.6. The branch is no longer where the note above has it:
> `lts/v4.0` took 161 fixes from `main` that day, unreleased, and six
> of them change behaviour a working setup could notice. Whether a
> 4.0.7 cut from it meets this requirement is step 1 of
> [the 4.0 LTS backports plan](../plans/release-slinit-lts-4.0-backports.md);
> the measurements below were not repeated on the branch.
> That evening eight more commits followed, with four more such
> changes; the plan has them under its step 3.
>
> **Update 2026-12-26.** v4.0.7 is released from that branch, with
> all of it. Its notes open with a Compat paragraph; the plan's last
> section says which of its changes are not security fixes.

## What is required

As written in slinit's
[STABILITY.md, Long-term support](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#long-term-support)
(the single source; summarised here only to make it checkable):

1. A 4.0.x release contains bug fixes and security fixes only — no new
   directive, option, command, flag or subsystem, not even an additive
   one.
2. 4.0 is 3.22 frozen: a service file, script or `slinitctl` that works
   with 3.22 works with every 4.x, and the control protocol stays at
   `CPVersion` 7 / `MinCompatVersion` 1.
3. The line is supported until six months after the next LTS line is
   released.

Changes that break (2) are allowed only under STABILITY.md's
[Exceptions](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#exceptions):
security fixes, and behaviour that loses data or takes the machine
down — each with a `Compat` note.

## Who needs it, and why

Distributions and image builders who pin a version — Sunlight first —
and need upgrades within the line to be safe without re-reading every
service file. The trade-off it decides: a real bug whose fix changes
visible behaviour waits for 4.1, unless it is a security or
machine-down fault.

## How it is verified

**No test or CI job checks (1) or (2).** `TestNewDirectivesCarrySinceMarker`
checks that a new directive is documented with a `(since X.Y.Z)` marker,
not that none was added on an LTS line. The checks below were run by
hand for this document.

### Surface unchanged across the line

`go run ./tools/stats` on an extracted tree of each tag
(`git archive <tag> | tar -x`), 2026-11-28:

| Tag | Directives | Service options | `Cmd*` | `Rply*` |
|---|---|---|---|---|
| v3.22.1 | 308 | 13 | 65 | 49 |
| v4.0.0 | 308 | 14 | 65 | 49 |
| v4.0.6 | 310 | 14 | 65 | 49 |
| v4.1.0 (feature line, for contrast) | 344 | 14 | 66 | 50 |

The two extra directives at v4.0.6 are **not new**: they are
`exec-condition` and `assert-exec-condition`, which v4.0.0 already
parsed (`pkg/config/parser.go`, matched before the directive switch)
and documented, but which the discovery tool could not see until a 4.0.x
fix made it find them (CHANGELOG, v4.0.3 Fixed). Found by diffing the
discovered names of the two tags.

The service-options change from v3.22.1 to v4.0.0 (13 to 14) is not a
new option either: `stops-last` was accepted by the parser from 3.22.0
but missing from the hand-maintained table in
`pkg/features/provenance.go` that `tools/stats` counts. v4.0.0
([`e593d8f`](https://github.com/sunlightlinux/slinit/commit/e593d8f6e6f6881708b41dc9739cf34027a37b4f))
added it there, with the guard test
`TestEveryParserOptionIsInTheFeatureTable`; the 4.0.0 CHANGELOG
records the correction under *Fixed*.

### Behaviour changes

Section headings of the CHANGELOG at
[v4.0.6](https://github.com/sunlightlinux/slinit/blob/v4.0.6/CHANGELOG.md):

| Release | Date | Sections |
|---|---|---|
| 4.0.1, 4.0.2 | 2026-11-22 | Fixed |
| 4.0.3 | 2026-11-26 | Security, Changed (23 by the header), Fixed |
| 4.0.4 | 2026-11-27 | Security, Fixed, Changed (13 by the header) |
| 4.0.5 | 2026-11-27 | Fixed |
| 4.0.6 | 2026-11-28 | Fixed |

The 4.0.3 entry opens by calling itself "a deliberate exception to its
own rule", and 4.0.4 "the same deliberate exception as 4.0.3": the
changes "remove real bugs from the line people run", each with a
`Compat` note. Two examples of what changed:

- `""` in a command became an empty argument (as in dinit), and
- start hooks of a `run-as` service stopped running as root, with
  systemd's `+` prefix accepted to ask for root again — new accepted
  syntax on an LTS line, listed under 4.0.3's Security section as the
  escape hatch for that fix.

Whether each of those 36 entries falls under STABILITY.md's Exceptions
was **not assessed** for this document.

## Related

- [Overview spec](../specs/slinit-service-manager.md), which links the
  compatibility surfaces.
- [Finding: v4.0.4's thread-reserve regression](../findings/slinit-thread-reserve-killed-container-pid1.md)
  — a fix on the LTS line that broke start-up, and how the CHANGELOG
  recorded it without rewriting the shipped entry.
- slinit's [SECURITY.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/SECURITY.md)
  lists the supported lines.
