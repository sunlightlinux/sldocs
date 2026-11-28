# An installed system updates from the Sunlight mirror, not from Void alone

**Status:** partially met. Since slinstaller v2.2.0 the code does what
is required, and unit and namespace tests check it, but it has not been
checked on a system actually installed by a 2.x release, and one of the
guards that makes it hold is not pinned by any test (see "How it is
verified"). Systems installed by v2.0.0 or earlier do not have it at
all; nothing in the installer can fix those after the fact.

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
versions from two sources. That happened: on the first installs, an
update pulled Void's `dbus-libs` 1.16.4 beside Sunlight's `dbus`
1.16.2, and since dbus's private symbols are versioned per release,
`dbus-daemon` stopped starting, and everything that needs D-Bus with
it (recorded in
[8b2a18f](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724)).

The trade-off this requirement accepts is described in the next
section: the mirror wins for every package it carries, Void's own
included.

## How it holds today (v2.3.1)

Three holes were closed one at a time. Two of them shipped in tagged
releases and were found later; the
[finding](../findings/slinstaller-mirror-silently-dropped.md) has the
detail.

| Since | What | Commit |
|-------|------|--------|
| v2.1.0 | the mirror is layered over Void for the install (`--extra-repo`, on by default, its signing key built in and seeded into the target) | [764e78d](https://github.com/sunlightlinux/slinstaller/commit/764e78d44f8ba33f1cf5d9d36830a28d656b20a5) |
| v2.1.0 | `/etc/xbps.d/10-sunlight.conf` is written into the target | [8b2a18f](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724) |
| v2.2.0 | written **before** `system-upgrade` runs, not after | [619efb9](https://github.com/sunlightlinux/slinstaller/commit/619efb964a2c74a07f7bd7aaca4727cf9cba014e) |
| v2.2.0 | the mirror is checked to be reachable before the wipe, and its default URL is https | [010f697](https://github.com/sunlightlinux/slinstaller/commit/010f69725132e622f037b417bc764bf30cc0f27c) |
| v2.2.0 | offline and image installs record the mirror too | [43f1468](https://github.com/sunlightlinux/slinstaller/commit/43f14687003decfc1edb015ecbb556c6fbc62202) |

The code is `writeTargetRepos` in
[pkg/controller/controller.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/pkg/controller/controller.go)
and the reachability loop in
[cmd/slinstaller/main.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/cmd/slinstaller/main.go)
(search for "the Sunlight mirror is needed").

**Precedence is first match, not highest version.** Without
`bestmatching=true`, xbps takes a package from the first repository
that has it, and `/etc/xbps.d` is read before Void's
`/usr/share/xbps.d`. So the mirror pins every package it carries -
Void's own, security updates included - until the mirror republishes.
This was established by reading xbps's source
([535a7d7](https://github.com/sunlightlinux/slinstaller/commit/535a7d7ef95fceaf9f4b75b8f4c02408deda2ccb));
the earlier commit message and code comments said a higher Void version
would win, which was wrong. Whether to set `bestmatching` is an open
decision. Keeping the mirror current is therefore the other half of
this requirement, and it is not the installer's.

## How it is verified

Measured 2026-11-28 against `main` (c594002, which differs from v2.3.1
only in the CI workflow, CHANGELOG and tests/README), Go 1.27.4:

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
- **Not verified on an installed system.** The 2.2.0 and 2.3.0
  changelogs say no install in a VM was made; the check list under
  "What is required" has not been run on a system installed by 2.2.0
  or later. See
  [slinstaller-installed-system-boots-slinit.md](slinstaller-installed-system-boots-slinit.md).

To move this to "met": an install of the current release, then the two
checks above and an `xbps-install -Sun` on the installed system showing
the Sunlight packages resolve from the mirror; and a test that fails
when the mirror reachability check is removed.

## Related

- [findings/slinstaller-mirror-silently-dropped.md](../findings/slinstaller-mirror-silently-dropped.md)
- [specs/slinstaller-install-pipeline.md](../specs/slinstaller-install-pipeline.md)
- slinstaller's [README](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/README.md)
  ("Interim" note: repository order) and
  [doc/packaging.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md)
  section 7 (offline and hybrid installs).
