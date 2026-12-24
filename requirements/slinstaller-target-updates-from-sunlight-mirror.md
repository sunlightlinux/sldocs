# An installed system updates from the Sunlight mirror, not from Void alone

**Status:** partially met.

Since slinstaller v2.2.0 the code does what is required, and unit and
namespace tests check it, but no run of the check list below on an
installed system is recorded, and one of the guards that makes it hold
is not pinned by any test (see "How it is verified"). Systems installed
by v2.0.0 or earlier do not have it at all; nothing in the installer
can fix those after the fact.

> **Update 2026-12-24.** Still partially met at slinstaller v2.12.0,
> for the same two reasons; the measurement was repeated (see "How it
> is verified").

## What is required

After an install, the target's own xbps configuration names the
Sunlight package mirror, searched ahead of Void, so that a plain
`xbps-install -Su` on the installed system takes Sunlight's packages
from Sunlight. And the install itself takes them from the mirror: an
install that silently fell back to Void must not complete.

Checkable on an installed system:

- `/etc/xbps.d/10-sunlight.conf` exists and names the mirror;
- `xbps-query -L` lists the mirror before Void's repository.

## Who needs it, and why

Anyone who installs Sunlight and then updates it. Without it, the
installed system's only repository is Void's, and an update mixes
versions from two sources.

That happened: on the first installs, an update pulled Void's
`dbus-libs` 1.16.4 beside Sunlight's `dbus` 1.16.2, and since dbus's
private symbols are versioned per release, `dbus-daemon` stopped
starting, and everything that needs D-Bus with it (recorded in
[8b2a18f](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724)).

The trade-off this requirement accepts: **precedence is first match,
not highest version**, so the mirror pins every package it carries,
Void's own security updates included, until it republishes. Keeping
the mirror current is therefore the other half of this requirement,
and not the installer's.

- Evidence and history:
  [finding, wrong hypotheses](../findings/slinstaller-mirror-silently-dropped.md#wrong-hypotheses-along-the-way);
- the open decision on `bestmatching`:
  [spec, open questions](../specs/slinstaller-install-pipeline.md#open-questions).

How the installer meets it today, commit by commit, is in
[the spec](../specs/slinstaller-install-pipeline.md#the-two-decisions-that-make-it-sunlight);
the three holes that were closed on the way are in
[the finding](../findings/slinstaller-mirror-silently-dropped.md).

## How it is verified

Measured 2026-11-28 against `main` as it was that day (c594002; `git
diff --stat v2.3.1 c594002` names only the CI workflow, CHANGELOG and
tests/README), Go 1.27.4:

- `go test -count=1 -run 'TestSystemUpgradeSeesTheMirror|TestTargetReposRecordedWithoutFetching|TestSystemUpgrade$' ./pkg/controller/`
  passes. `TestSystemUpgradeSeesTheMirror` is the test 619efb9 added
  for the ordering.
- **The reachability guard is not pinned.** With the check on the
  mirrors disabled (the `if` in the `for _, r := range extraRepos` loop
  in `cmd/slinstaller/main.go` made `false`, in a copy outside the
  repository), `go test -count=1 ./cmd/slinstaller/` still passed, its
  user-namespace test `TestApplyAsRootInAUserNamespace` included. The
  only nearby test checks the opposite case (a resume past
  base-install must *not* wait for the mirror). The helper itself,
  `network.WaitForConnectivity`, is unit-tested.
- **Not recorded on an installed system.** Systems are installed with
  2.2.0 and later (VM installs with 2.3.x, per the maintainer; see
  [the boot requirement, "How it is verified"](slinstaller-installed-system-boots-slinit.md#how-it-is-verified)),
  but no run of the check list under "What is required" on one of them
  is recorded. An earlier version of this document said no such
  system existed; that was wrong.

> **Update 2026-12-24.** Measured again at slinstaller v2.12.0
> (`32f6ce0`), Go 1.27.5, on a copy of the tag's tree outside the
> repository (`git archive v2.12.0`):
>
> - The three tests named in the first item pass (`go test -count=1 -v
>   -run` with the same pattern, `./pkg/controller/`).
> - **The reachability guard is still not pinned.** With `false &&` put
>   at the head of the `if` inside the `for _, r := range extraRepos`
>   loop that waits for each mirror in `cmd/slinstaller/main.go` (the
>   tag has two loops over `extraRepos`; the other refuses plain http),
>   `go test -count=1 -v ./cmd/slinstaller/` still passes: 83 tests
>   pass, none fails, none is skipped (`grep -c '^--- PASS'` over the
>   output prints 83, the same for `FAIL` and `SKIP` prints 0), and
>   `TestApplyAsRootInAUserNamespace` is among those that pass. The
>   nearest case is still the opposite one, in
>   `cmd/slinstaller/apply_ns_test.go`: a `--resume-from bootloader`
>   with an unreachable `--extra-repo` must not wait for the mirror.
> - **Still not recorded on an installed system.** Neither
>   `10-sunlight.conf` nor `xbps-query -L` appears in slinstaller's
>   CHANGELOG or tests/README at v2.12.0 (`grep`); the 2.12.0 entry
>   records an install booted in a UEFI virtual machine, without this
>   check list.
>
> Both conditions below are therefore still open.

To move this to "met": an install of the current release, then the two
checks above and an `xbps-install -Sun` on the installed system showing
the Sunlight packages resolve from the mirror; and a test that fails
when the mirror reachability check is removed.

## Related

- [Finding: the mirror could vanish from an install](../findings/slinstaller-mirror-silently-dropped.md)
- [The install pipeline](../specs/slinstaller-install-pipeline.md)
- slinstaller's [README](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/README.md)
  ("Interim" note: repository order) and
  [doc/packaging.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md)
  section 7 (offline and hybrid installs).

  > **Update 2026-12-05.** the "Interim" note left the README in v2.4.0
  > (`b1371a5`); the link above stays on v2.3.1, where it can be read.
