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
| 1 | [slinstaller: install in a VM](#1-slinstaller-install-in-a-vm) | open |
| 2 | [slinstaller on the ISO as a package](#2-slinstaller-on-the-iso-as-a-package) | open |
| 4 | [Drop the elogind package](#4-drop-the-elogind-package) | blocked |
| 5 | [slpam on real logins](#5-slpam-on-real-logins) | open |
| 6 | [slinit's own open items](#6-slinits-own-open-items) | open |

Item 3 is closed; see [Closed](#closed). Numbers are kept stable so
that a reference to "item 4" elsewhere stays correct.

### 1. slinstaller: install in a VM

**Open.** No install in a VM was made for 2.2.0 or 2.3.0, and 2.3.1
changed only the Go toolchain. slinstaller's own CLAUDE.md calls a VM
install under OVMF "the only honest test" of its partitioning and
bootloader steps. Evidence:
[requirement, "How it is verified"](../requirements/slinstaller-installed-system-boots-slinit.md#how-it-is-verified).

### 2. slinstaller on the ISO as a package

**Open; template not published.** The packaging guide still has the
binary built by hand with `go build` and dropped into the ISO. No
`srcpkgs/slinstaller` exists on either pushed slpkgs branch, `main`
(`99cb146`) or `mainline-check` (`6dcf0aa`). The ISO script the guide
names is not in a public repository.

Source:
[doc/packaging.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md),
section 1.

### 4. Drop the elogind package

**Blocked** on distro-side packaging work that no pushed slpkgs ref
contains yet (slpkgs README: "early bootstrap"). How far the login path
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

**Open.** Two gaps, both described in the session spec: limits that
are sent but not applied
([Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)),
and no automated test of a display-manager login, a console login on a
real VT or the X display path
([Open questions](../specs/slpam-login-session-architecture.md#open-questions)).
slpam records the same in
[TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md),
section 5.

### 6. slinit's own open items

**Open.** A `VirtualTTY` close hang seen once in CI and not reproduced
since (the other two intermittent failures are recorded as resolved),
more transition-harness scenarios (restart and pin paths), and a start
failure seen once, only after a soft reboot.

Source:
[doc/roadmap.md @ v4.1.0, "Open now"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md#open-now).

### Closed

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

1 comes before 2. Making the ISO install slinstaller from a package
changes what is on the medium, and that change wants the VM install
from item 1 to check it. Item 1 is also the slinstaller project's own
condition for its partitioning and bootloader code.

4 depends on slpkgs carrying the Sunlight packages at all. Until then
there is no tree in which to change the elogind dependency. Item 5 can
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
- **Item 4 is two pieces of work in two repositories.** slpam's TODO
  says so: "Plan both halves or elogind stays installed regardless of
  how good the module is."
