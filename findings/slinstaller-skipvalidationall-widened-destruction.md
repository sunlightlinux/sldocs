# skipValidationAll switched off the checks that bound what gets destroyed

**Found:** 2026-11-27, in the RAID-name case first (how is not
recorded in the commit); a property check then added to the fuzz target
found two more variants within a minute · **Fixed in:** v2.2.0
([bfdcf67](https://github.com/sunlightlinux/slinstaller/commit/bfdcf67311730f694d61801c542e4993f80a7afb),
[297ea93](https://github.com/sunlightlinux/slinstaller/commit/297ea93a2c9cbe36e4f189a960002ccc5b0a2cd3),
[d8d6616](https://github.com/sunlightlinux/slinstaller/commit/d8d6616b3b51cd910ffc9772e6425f6c1869c05f))

## Symptom

With `skipValidationAll: true`, the dry run of a RAID layout whose
array was named `../sdz` planned `mkfs.ext4 ... /dev/md/../sdz`, which
is `/dev/sdz`: a disk the confirmation prompt never named. The same
happened with a disk named `../sdz` (parted and mkfs on `/dev/sdz`). A
nameless disk planned `parted -s /dev/ mklabel gpt`, and a nameless
logical volume planned mkfs on `/dev/vg/`.

The same switch let an interface name such as `br0;cmd` go unquoted
into `/etc/rc.local`, run by sh as root at every boot. It also let a
line break in a network field start a new directive in `dhcpcd.conf`
(whose `script` names what dhcpcd runs as root), and one in the
hostname add an `/etc/hosts` entry.

## Cause

One cause: **the checks that keep the plan on the confirmed disks, and
keep config values out of shell and file syntax, lived in `Validate`,
and `skipValidationAll` turns `Validate` off as a whole.** The switch
comes from clr-installer, where it exists to force an unusual layout
through. Here it also removed every guard that was not about the
layout.

The fix moved those checks to `Plan` and to the file writers, which no
switch skips. A layout that `Validate` would refuse still goes
through, which is what the switch is for: the test drops the ESP and
the layout is still planned. Per d8d6616, none of
clr-installer's 54 test configs, each forced with `skipValidationAll`,
is refused by the moved checks.

## Why it was not caught earlier

- **The fuzz target checked only for panics.** `FuzzLoadValidatePlan`
  ([f404cb4](https://github.com/sunlightlinux/slinstaller/commit/f404cb460c2010b76f8d06497911e0937ec18226),
  earlier the same day) ran "8.4 million executions" and "found no panic".
  That was read as a clean result. A planned `mkfs` on the wrong disk
  is not a panic, so no number of executions could find it.
- **The fuzz target ran with `Validate` in front.** Inputs that
  `Validate` refused never reached `Plan`, so the plan was fuzzed only
  on configs that had already passed the checks the switch removes.
  The property check added in 297ea93 plans every input a second time
  with `skipValidationAll` set, and requires every `/dev/` path to be
  clean and every `parted` to name a listed disk. It found the
  nameless-disk and nameless-LV cases "within a minute".
- **The switch is an opt-out, and opt-outs are tested for what they
  allow, not for what they must still forbid.** Tests checked that a
  forced layout installs. None checked that a forced config still
  cannot leave the disks it names.
- **"Is this check a layout rule or a safety rule?" was never asked
  when a check was added.** Every new check went into `Validate`,
  because that is where checks go.

## Wrong hypotheses along the way

None recorded. The fix and the property that found the bug were
written together.

## What would have found it faster

- **A property, not just "no panic":** every device path a plan
  touches is clean and on a disk the plan lists. This is now in
  [pkg/config/fuzz_test.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/pkg/config/fuzz_test.go)
  (`checkPlan`), and CI fuzzes every target on each push.
- **A placement rule for new checks:** a check that bounds destructive
  scope or keeps a value out of shell syntax belongs where no switch
  reaches (`Plan`, or the writer that emits the file), not in
  `Validate`. slinstaller's
  [CLAUDE.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md)
  states the general form ("Never widen what gets destroyed"); this
  placement rule is not written down there.
