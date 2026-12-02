# Open work across the Sunlight projects

**Status:** active · **Horizon:** none set. A snapshot on 2026-11-28.

This page indexes what is open, not a schedule. It lists only items with
a recorded public source, and each item links to that source rather
than restating it. When an item closes, it moves to "Closed" with its
evidence; it is not deleted. Items that exist only in private working
notes are left out on purpose. An item whose source moves on goes
stale; check the linked file at its current tag before acting on it.

For slinit's release rules and branch workflow, see
[release-slinit-4x-lts.md](release-slinit-4x-lts.md).

## Goal

The installed system matches what each component claims: an
installation verified end to end, logins that need no elogind code,
and an init whose known gaps are written down.

## Items

| # | Item | Status |
|---|------|--------|
| 2 | [slinstaller on the ISO as a package](#2-slinstaller-on-the-iso-as-a-package) | open |
| 4 | [Drop the elogind package](#4-drop-the-elogind-package) | open |
| 5 | [slpam on real logins](#5-slpam-on-real-logins) | open |
| 6 | [slinit's own open items](#6-slinits-own-open-items) | open |

Items 1 and 3 are closed; see [Closed](#closed). Numbers are kept stable so
that a reference to "item 4" elsewhere stays correct.

### 2. slinstaller on the ISO as a package

**Open; template published, ISO not switched.** The packaging guide
still has the binary built by hand with `go build` and dropped into the
ISO. Until 2026-11-28 no `srcpkgs/slinstaller` existed on a pushed
slpkgs branch (`main` at `99cb146`, `mainline-check` at `6dcf0aa`);
since then slpkgs' `next` branch has
[`srcpkgs/slinstaller`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/slinstaller/template) (2.3.1_1, `build_style=go`,
`CGO_ENABLED=0`). What remains is the ISO build using that package. The
ISO script the guide names is not in a public repository, so whether it
does cannot be checked.

Source:
[doc/packaging.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md),
section 1.

### 4. Drop the elogind package

**Open, steps 1-4 done on one machine.** **Update 2026-12-01.** The plan's steps
1-4 were published on 2026-11-29 and `xbps-remove elogind` succeeded on
a demo VM (see [the plan](slpam-dropping-the-elogind-package.md)); whether
to close this item is the maintainer's call. Listed as blocked until 2026-11-28, because no pushed slpkgs
ref carried the Sunlight packages; slpkgs' `next` branch now does, so
the plan's steps have a tree to land in. How far the login path
is off elogind today is in
[the requirement](../requirements/slpam-login-without-elogind.md); the
packages that still depend on elogind, and the order of work, are in
[the plan](slpam-dropping-the-elogind-package.md).

Sources:
[slpam TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md),
section 6;
[slpam README.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md),
"Status";
[slinit roadmap @ v4.1.0](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md).

### 5. slpam on real logins

**Open, one gap left.** Two gaps were described in the session spec:
limits that are sent but not applied (closed: slinit-logind applies
them since v4.9.0, and slpam's CI runs the limit cases against it)
([Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)),
and no automated test of a display-manager login, a console login on a
real VT or the X display path
([Open questions](../specs/slpam-login-session-architecture.md#open-questions)).
slpam records the same in
[TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md),
section 5.

**Update 2026-12-02.** Re-read at slpam v1.14.0: the gap is the same.
[TODO.md @ v1.14.0](https://github.com/sunlightlinux/slpam/blob/v1.14.0/TODO.md),
section 5, adds that CI now covers the VT hand-off a display manager asks
of slinit-logind, and still lists a display manager itself, a console
login on a real VT and the X display path as covered nowhere. The same
section still calls moving the `RealDaemon` pin for the limit cases a
to-do, but
[tests.yml @ v1.14.0](https://github.com/sunlightlinux/slpam/blob/v1.14.0/.github/workflows/tests.yml)
already runs them against `SLINIT_TAG: v4.9.0`; the TODO is behind its
own CI, not the other way round. slpam's main corrected the TODO after the
tag (`4ce6e5b`), so this holds for v1.14.0 only.

### 6. slinit's own open items

**Open.** A `VirtualTTY` close hang seen once in CI and not reproduced
since (the other two intermittent failures are recorded as resolved),
more transition-harness scenarios (restart and pin paths), and a start
failure seen once, only after a soft reboot.

Source:
[doc/roadmap.md @ v4.1.0, "Open now"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md#open-now).

**Update 2026-12-02.** The "Open now" section is unchanged, word for
word, at
[v4.13.0](https://github.com/sunlightlinux/slinit/blob/v4.13.0/doc/roadmap.md#open-now).

### Closed

- **1. slinstaller: install in a VM.** Listed as open because the
  changelogs of 2.2.0 and 2.3.0 say no VM install was made before the
  cut. That was wrong about what had been done: the maintainer makes VM
  installs routinely, including with 2.3.x, and installed an Intel NUC
  on bare metal with v2.1.0 on 2026-11-21 (reported 2026-11-28). What
  remains is recording each install with its release; see
  [the requirement](../requirements/slinstaller-installed-system-boots-slinit.md#how-it-is-verified).
- **3. Installed systems update from the Sunlight mirror.** slinstaller
  writes the mirror into the target's `/etc/xbps.d/10-sunlight.conf`,
  so an installed system no longer sees only Void's repository. Done in
  slinstaller v2.1.0
  ([`8b2a18f`](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724);
  `git tag --contains` gives v2.1.0 first). It closed before this page
  existed; the
  [requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md)
  records what is still partial.

## Order of work, and why that order

Item 2 changes what is on the medium, so it wants a VM install of the
resulting ISO to check it, as item 1's manual installs do today.

4 depended on slpkgs carrying the Sunlight packages at all; since
2026-11-28 its `next` branch does, and the elogind dependency changes
there. Item 5 can
run in parallel; it is about the module, not the package.

## What is deliberately not in scope

- Kernel work. slkernel's state is described in its own
  [README](https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/README.md)
  and
  [PATCHES.md](https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/PATCHES.md)
  (pinned to `main` on 2026-11-28) and is not repeated here.
- New slinit features. They follow the 4.1 rules in the release plan.

## Known risks

- **Item 1 needs a machine that can run a UEFI VM**; none was made for
  2.2.0 or 2.3.0.
  **Update 2026-12-02.** Item 1 is closed, and the second half of this
  risk was wrong for the same reason it was (see [Closed](#closed)).
  The need for a UEFI VM now falls on item 2, whose ISO wants a VM
  install to check it.
- **Item 4 is two pieces of work in two repositories.** slpam's TODO
  says so: "Plan both halves or elogind stays installed regardless of
  how good the module is."
