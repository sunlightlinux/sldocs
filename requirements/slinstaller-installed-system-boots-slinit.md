# The installer turns a blank UEFI disk into a system that boots slinit

**Status:** partially met. The install path is implemented and its
logic is tested through every stage, but no 2.x release (2.0.0 to
2.3.1) has been verified by an actual install that was then booted.
Each recent changelog says so in its own words (see "How it is
verified").

## What is required

Booted from the Sunlight live ISO on a UEFI machine, slinstaller
partitions a disk, installs the Sunlight base system onto it and sets
up GRUB, so that the disk then boots on its own, with no live medium,
to a login prompt with **slinit as PID 1** (not runit, not systemd).

Checkable on the installed machine:

- `cat /proc/1/comm` prints `slinit`;
- `/proc/cmdline` carries `init=/usr/bin/slinit` (unless the config
  removed it on purpose, see the spec);
- the firmware boot entry the installer registered is the one that
  booted (`efibootmgr -v`).

## Who needs it, and why

- **Anyone installing Sunlight.** The installer is the only supported
  route from the ISO to a disk; a system that installs but comes up
  under another init is not Sunlight. That is a real failure mode, not
  a theoretical one: an earlier install from the ISO came up as runit
  because the default package set was Void's `base-system` and no
  `init=` was set
  ([f815a96](https://github.com/sunlightlinux/slinstaller/commit/f815a96019d26d22f8afc8b0cb4ad295b91a4603)
  records it and added `init=/usr/bin/slinit`). The follow-up
  ([2a911e1](https://github.com/sunlightlinux/slinstaller/commit/2a911e1a18ed700fcbe90a6e09c135d170102440),
  first in v1.10.55) made `sunlight-base` the default; its message
  records why runit cannot stay beside slinit as a fallback (both own
  `/usr/bin/init` and the shutdown family, and xbps checks overlapping
  files only within one transaction).
- **slinit itself.** Sunlight exists in part to prove slinit as PID 1
  on real installs; an installer that cannot produce one removes the
  proving ground.

When this conflicts with other wishes (more layouts, more front-ends),
this one wins: a layout that installs but does not boot is refused
before the wipe. That trade is the rule
[STABILITY.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/STABILITY.md)
writes down.

## How it is verified

The only honest test is an install in a VM under UEFI firmware (OVMF),
then booting the installed disk. slinstaller's own
[CLAUDE.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md)
and
[tests/README.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/tests/README.md)
say this, and
[demo/vm](https://github.com/sunlightlinux/slinstaller/tree/v2.3.1/demo/vm)
is the harness (it boots a Void live ISO and hands in the binary over a
9p share, so it exercises the installer, not the Sunlight ISO itself).
There is **no automated test of this requirement**: no CI job boots an
installed disk.

What each release did verify, in its own words:

- [2.1.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#211---2026-11-18):
  "Everything past the mount - the bootloader, a first boot, ... - is
  unit-tested only and still wants a VM."
- [2.2.0](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#220---2026-11-27):
  "No install in a VM was made for this release: the bootloader, a
  first boot, `kexec` and Secure Boot are unit- and namespace-tested
  only."
- [2.3.0](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#230---2026-11-28):
  "No install in a VM was made for this release." 2.3.1 changes only
  the Go toolchain.

What does run on every push (see tests/README.md for the list): the
unit suite; a whole install through every stage in a user namespace
with real mounts and stand-in tools
(`pkg/controller/e2e_ns_test.go`); and the `loop` job, which runs the
partition and mount stages on real loop devices. None of them runs
GRUB, a real `xbps-install` or a first boot.

The last end-to-end install from the Sunlight ISO that booted slinit
as PID 1 is recorded only in the maintainer's working notes, not in
the repository: 2026-10-31, with slinstaller at
[2a911e1](https://github.com/sunlightlinux/slinstaller/commit/2a911e1a18ed700fcbe90a6e09c135d170102440).
Treat it as **not verified** here. Whether the binary on the current
ISO is 2.3.1 is also not verified: the ISO build is not in a public
repository.

To close this requirement: an install of the current release from the
current ISO in a VM under OVMF, the installed disk booted alone, and
the three checks above recorded with the release.

## Related

- [specs/slinstaller-install-pipeline.md](../specs/slinstaller-install-pipeline.md)
  : the stages, and where `init=/usr/bin/slinit` is decided.
- [requirements/slinstaller-target-updates-from-sunlight-mirror.md](slinstaller-target-updates-from-sunlight-mirror.md)
  : what the installed system updates from afterwards.
