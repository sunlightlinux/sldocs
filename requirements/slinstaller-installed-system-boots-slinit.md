# The installer turns a blank UEFI disk into a system that boots slinit

**Status:** met, by manual installs the maintainer reports: VM
installs under UEFI are made routinely, including with 2.3.x, and an
Intel NUC7i5BNH was installed on bare metal from a USB stick with
v2.1.0 on 2026-11-21 and boots slinit as PID 1. No automated test
covers it and no install is recorded per release (see "How it is
verified").

> **Update 2026-12-05.** "No install is recorded per release" held up
> to 2.8.0. The
> [2.9.0 entry](https://github.com/sunlightlinux/slinstaller/blob/v2.9.0/CHANGELOG.md#290---2026-12-01)
> records one: "Minimal KDE installed from the live KDE medium in QEMU
> boots to SDDM and into Plasma." It is one release and one edition,
> and the entry does not name the firmware or what runs as PID 1;
> 2.10.0 and 2.10.1 were not read for this. Still no automated test.

> **Update 2026-12-24.** The entries from 2.10.0 to 2.12.0 were read in
> the
> [CHANGELOG at v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md).
> 2.10.0, 2.10.1, 2.10.2, 2.10.3, 2.11.0 and 2.11.1 each say no VM
> install was made before the cut; 2.11.2 (a newer Go only) says
> nothing either way. 2.12.0 records one: its two changes "were checked
> by installing the demo config into a UEFI virtual machine and booting
> it." That entry names the firmware; it does not say what ran as
> PID 1, and none of the three checks below is written down with it.
> So two releases, 2.9.0 and 2.12.0, record an install that was booted.
> Still no automated test: see the spec's note of the same date.

**Correction (2026-11-28).** The first version of this document said
"partially met" because no 2.x release had been verified by an install
that was then booted. That was inferred from what the repositories
record (each recent changelog says no VM install was made before the
cut) and it was wrong: the installs were made, they were not
recorded.

## What is required

Booted from the Sunlight live ISO on a UEFI machine, slinstaller
partitions a disk, installs the Sunlight base system onto it and sets
up GRUB, so that the disk then boots on its own, with no live medium,
to a login prompt with **slinit as PID 1** (not runit, not systemd).

Checkable on the installed machine:

- `cat /proc/1/comm` prints `slinit`;
- `/proc/cmdline` carries `init=/usr/bin/slinit` (unless the config
  removed it on purpose, see the spec);

  > **Update 2026-12-24.** not on a default install since slinstaller
  > v2.12.0, which adds no `init=` where the installed `/sbin/init` is
  > slinit already (see the spec's update of the same date). There the
  > check is that `/sbin/init` resolves to `/usr/bin/slinit`; the first
  > check, `/proc/1/comm`, is unchanged and is the one that decides.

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
  records it and added `init=/usr/bin/slinit`).

  The follow-up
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

### The test, and its harness

slinstaller's own
[CLAUDE.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md)
calls an install in a VM under UEFI firmware (OVMF) "the only honest
test" for partitioning, `mkfs` and bootloader steps, and
[tests/README.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/tests/README.md)
agrees; for this requirement the test is that install followed by
booting the installed disk.

[demo/vm](https://github.com/sunlightlinux/slinstaller/tree/v2.3.1/demo/vm)
is the harness (it boots a Void live ISO and hands in the binary over a
9p share, so it exercises the installer, not the Sunlight ISO itself).

There is **no automated test of this requirement**: no CI job boots an
installed disk.

### What each release recorded

What each release did verify, in its own words:

- [2.1.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#211---2026-11-18):
  "Everything past the mount — the bootloader, a first boot, `kexec`,
  [...] — is unit-tested only and still wants a VM."
- [2.2.0](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#220---2026-11-27):
  "No install in a VM was made for this release: the bootloader, a
  first boot, `kexec` and Secure Boot are unit- and namespace-tested
  only."
- [2.3.0](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#230---2026-11-28):
  "No install in a VM was made for this release." 2.3.1 changes only
  the Go toolchain.

### What runs in CI

What does run in CI, on pull requests and on pushes to `main` (see
tests/README.md for the list; until 2026-12-05 this said "on every
push", which the workflow's triggers were not at v2.1.0, at v2.3.1 or
at v2.10.1: `pull_request`, `push` to `main` and a manual run): the
unit suite; a whole install through every stage in a user namespace
with real mounts and stand-in tools
(`pkg/controller/e2e_ns_test.go`); and the `loop` job, which runs the
partition and mount stages on real loop devices. None of them runs
GRUB, a real `xbps-install` or a first boot.

### Manual installs

Manual installs, reported by the maintainer on 2026-11-28 and not
recorded in any public repository:

- **In a VM under UEFI**, routinely, including with 2.3.x.
- **On bare metal**: an Intel NUC7i5BNH installed from a USB stick with
  v2.1.0 on 2026-11-21. It runs slinit as PID 1.

The changelog quotations above describe what was verified before each
release was cut; installs of a release made after its cut do not
appear in them. Whether the binary on the current ISO is 2.3.1 is not
verified: the ISO build is not in a public repository.

> **Update 2026-12-24.** An ISO build is in a public repository since
> 2026-12-12: [sldist](https://github.com/sunlightlinux/sldist/tree/0ea77f32c09cc491ff5c80aa5c0830123736371b)
> builds the live ISOs from YAML definitions, and
> [`images/live-minimal/image.yaml`](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/live-minimal/image.yaml)
> lists `slinstaller` among its packages with no version, so a medium
> carries whichever slinstaller package its repositories held when it
> was built. sldist's README says each build writes a
> `<name>-<version>-<arch>.manifest.json` with every package in the
> image and its version; none was read for this update, so which
> slinstaller is on a published ISO is still not verified.
>
> Read later the same day: the manifests beside the two images on the mirror (`https://repo-default.ionutnechita.ro/iso/`, version 2026.12.2, built 2026-12-19)
> both list `slinstaller` 2.12.0_1, with `slinit` 4.22.0_1,
> `sunlight-base` 0.1_8 and `linux-next-full` 7.3.0_17 (kernel
> `7.3.0-lowlatency-sunlight-nf14`). That is what the media carry, by
> their manifests; no medium was booted or installed from.

### What is still missing

What is still missing is the record, not the install: the three checks
above, run on the installed system and written down with each
release, and ideally an automated install-and-boot test.

## Related

- [The install pipeline](../specs/slinstaller-install-pipeline.md):
  the stages, and where `init=/usr/bin/slinit` is decided.
- [Updates from the Sunlight mirror](slinstaller-target-updates-from-sunlight-mirror.md):
  what the installed system updates from afterwards.
