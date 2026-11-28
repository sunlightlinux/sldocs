# protect-proc changed the host's /proc: procfs options belong to the superblock

**Found:** 2026-11-03, when `htop`, `free` and `uptime` stopped working
on a test VM after the SSH performance suite · **Fixed in:**
[`3660bc4`](https://github.com/sunlightlinux/slinit/commit/3660bc45903a47368eea9f1d6050366e0b581dbd),
released in v3.10.0 (2026-11-03)

## Symptom

After a performance-suite run against the VM (slinit v3.9.0), the
VM's own `/proc` (the host side, outside the service's namespace) had
lost `meminfo`, `stat` and `uptime`. `htop`, `free`
and `uptime` failed until reboot. The VM's mountinfo showed a second
procfs stacked on `/proc` with `hidepid=invisible,subset=pid`.

## Cause

The suite's heavy-directive case sets `protect-proc = invisible` and
`proc-subset = pid`. slinit-runner applied them by **remounting**
`/proc` (`MS_REMOUNT`) inside the service's own mount namespace.
`CLONE_NEWNS` copies the mount tree but shares the superblocks, and
procfs options such as `hidepid=` and `subset=` are per superblock. The
"private" remount changed `/proc` for the whole system.

The fix mounts a **new** procfs instance for the service, as systemd's
`mount_procfs` does; the host's `/proc` is never touched. It also fixed
an outright failure: newer kernels refuse to change `subset=` on a
remount (EINVAL), so these settings did not work there at all.

## Why it was not caught earlier

- **The test looked from the wrong side.** Functional case
  `153-protect-proc` only ever inspected `/proc` from inside the
  service, where the options were exactly as requested. It never looked
  at the host afterwards, which is where the damage was.
- **A mount namespace looks like isolation.** "Inside its own namespace"
  reads as "cannot affect the host"; that is true for the mount tree
  and false for anything stored on a shared superblock.
- **The damage accumulated only on a long-lived target.** It showed on
  a VM that had run the performance suite more than once — one more
  procfs layer per run, gone only at reboot.

## Wrong hypotheses along the way

From the [working notes](../README.md#conventions):

1. A specific stacked mount was attributed to boot-time mounting by its
   mount id.
2. Then: mount ids are reused, so the id proves nothing either way.

Both were reasoning about ids instead of measuring. A QEMU reproduction
settled it: the old runner produced the same stacked
`hidepid=invisible,subset=pid` mount on the host.

A side observation that is **not** this bug: the VM had two procfs
mounts on `/proc` (and two tmpfs on `/run`) at boot — one from the
initramfs, one from slinit. That is separate; slinit stopped stacking
`/proc` and `/sys` at boot in
[`6580a92`](https://github.com/sunlightlinux/slinit/commit/6580a929ef5825e3efbcbfa42ab3d24520034eb9)
(v4.0.3).

## What would have found it faster

- Checking the host after a sandboxed service runs. Case 153 now runs a
  service shaped like the performance case and checks the host's
  `/proc` afterwards; on the old code that check fails in QEMU with the
  same stacked mount
  ([`153-protect-proc.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/153-protect-proc.sh)).
- The SSH suites now snapshot `/proc` before a case, compare after, and
  repair a leak by mounting a fresh instance
  ([`77745b4`](https://github.com/sunlightlinux/slinit/commit/77745b4d1c068e91f7717dac0d6ace42752b9288)),
  so a recurrence is reported instead of silently breaking the target.
- The general rule: for anything a sandbox does with `MS_REMOUNT` in a
  new mount namespace, ask whether the option lives on the mount or on
  the superblock.
