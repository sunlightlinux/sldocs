# Open work across the Sunlight projects

**Status:** active · **Horizon:** none set. A snapshot on 2026-11-28.

This page indexes what is open, not a schedule. It lists only items with
a recorded public source, and each item links to that source rather
than restating it. When an item closes, its row gets a status change
here, not a deletion. Items that exist only in private working notes
are left out on purpose. A row whose source moves on goes stale; check
the linked file at its current tag before acting on a row.

For slinit's release rules and branch workflow, see
[release-slinit-4x-lts.md](release-slinit-4x-lts.md).

## Goal

The installed system matches what each component claims: an
installation verified end to end, logins that need no elogind code,
and an init whose known gaps are written down.

## Items

| # | Item | Status | Source |
|---|------|--------|--------|
| 1 | **slinstaller: install in a VM.** The project's own rule says a VM install under QEMU with OVMF is "the only honest test" for partitioning, `mkfs` and bootloader steps. 2.2.0 and 2.3.0 both state "No install in a VM was made for this release". 2.3.1 changed only the Go toolchain. | **open** | [CHANGELOG.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md) ("What is verified" in 2.3.0 and 2.2.0); [CLAUDE.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md) ("Verification in slinstaller") |
| 2 | **slinstaller on the ISO as a package.** The packaging guide still has the binary built by hand with `go build` and dropped into the ISO. No slinstaller package template is on any pushed slpkgs branch (`git -C pkgs ls-tree slgh/main`). The ISO script the guide names is not in a public repository. | **open**; template not published | [doc/packaging.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md), section 1 |
| 3 | **Installed systems update from the Sunlight mirror.** slinstaller writes the mirror into the target's `/etc/xbps.d/10-sunlight.conf`, so an installed system no longer sees only Void's repository. | **done** in slinstaller v2.1.0 | [`8b2a18f`](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724) (`git tag --contains` gives v2.1.0 first) |
| 4 | **Drop the elogind package.** `pam_slinit.so` replaces `pam_elogind.so` on the login path. The elogind *package* stays, though: `gnome-shell` and `xfce4` depend on it, and the dependency has to change in slpkgs. A display manager's greeter stack may still name `pam_elogind.so`. | **blocked** on distro-side packaging work, which no pushed slpkgs ref contains yet (slpkgs README: "early bootstrap"); the plan is [slpam-dropping-the-elogind-package.md](slpam-dropping-the-elogind-package.md) | [slpam TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md), section 6; [slpam README.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md), "Status"; [slinit roadmap @ v4.1.0](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md) |
| 5 | **slpam on real logins.** No test covers a display manager login, a console login on a real VT, or the X display path. Session limits are sent, but slinit-logind does not apply them to the session's cgroup yet. | **open** | [slpam TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md), sections 1-5 |
| 6 | **slinit's own open items**: three intermittent test failures (recorded there as resolved or quiesced), more transition-harness scenarios (restart and pin paths), and a start failure seen once, only after a soft reboot. | **open** | [doc/roadmap.md @ v4.1.0, "Open now"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md#open-now) |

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

- **Item 1 needs a machine that can run a UEFI VM**, and an install
  takes long enough that it has been skipped for two releases running.
- **Item 4 is two pieces of work in two repositories.** slpam's TODO
  says so: "Plan both halves or elogind stays installed regardless of
  how good the module is."
