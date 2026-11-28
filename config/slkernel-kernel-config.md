# slkernel (linux-next, linux-next-full) — kernel configuration

**Applies to:** `7.3.0-lowlatency-sunlight-n1` .. `n2` (linux-next) and
`nf1` .. `nf5` (linux-next-full) · **Verified on:** not verified — see
"How it was verified"

**Status: this document cannot give you the configuration.** The kernel
`.config` is not in the kernel repository and, as of 2026-11-28, the
template that carries it is not in any pushed branch of slpkgs either.
What follows records where the configuration is said to live, what the
kernel repository claims about it, and one claim that checking turned
into a question.

## The configuration

There is no copy-pasteable configuration here, on purpose. Copying one
into this repository would create a second source for something whose
first source cannot currently be read.

Where it is, according to the kernel README
([pinned][readme-config]): slpkgs,
`srcpkgs/linux-next*/files/x86_64-dotconfig`, started from
void-packages' `linux6.18` config and brought up to the tree's version
with `make olddefconfig` at build time. The kernel branches do not carry
a `.config`; `next-full` has no config file at the tree top, only
`localversion` (checked with `git ls-tree` on `next-full` at tag nf5).

What can be checked today:

```
git -C pkgs ls-tree -r --name-only <ref> | grep srcpkgs/linux-next
```

returned nothing for both branches slpkgs has on GitHub (`main` at
`99cb146`, `mainline-check` at `6dcf0aa`), and for three local branches
that have not been pushed; `git log --all -- srcpkgs/linux-next
srcpkgs/linux-next-full` is empty as well.
The only config in slpkgs that can be read is the Void original,
`srcpkgs/linux6.18/files/x86_64-dotconfig`. Whether the linux-next
templates sit uncommitted in a build tree, or were committed and not
pushed, is not something the repositories can say.

## Why these values

The kernel README states a profile ([pinned][readme-config]); each item
is a claim of the README, not something this document re-measured:

- **Low latency:** full preemption selectable at runtime
  (`PREEMPT_DYNAMIC`) and `CONFIG_HZ=1000`.
- **Modular storage:** disk controllers and filesystems are modules, so
  an initramfs is mandatory. Sunlight's base reaches dracut through
  `linux-base`.
- **UEFI boot:** the EFI options and the installer's filesystems stay
  enabled. The kernel repository's `CLAUDE.md` lists the symbols that
  must not be turned off (`CONFIG_EFI`, `CONFIG_EFI_STUB`,
  `CONFIG_EFIVAR_FS`, the root/boot filesystems, block and initramfs
  support).
- **`CONFIG_LOCALVERSION=""`:** the release suffix comes from the
  tracked `localversion` file, so `uname -r` equals the tag. Void's
  dotconfig has `CONFIG_LOCALVERSION="_1"` (checked below); leaving it
  would produce `7.3.0_1-lowlatency-sunlight-n1`, and the template's
  `_kernver` would stop matching the installed modules directory.

The patches the Sunlight kernel carries, and why, are in
[PATCHES.md][patches]. None of them is a configuration change. Two of
them change a *default* that a sysctl or a per-service setting can
override (socket buffers, timer slack); PATCHES.md says which.

### One claim that does not match its stated origin

The README says the profile is `CONFIG_PREEMPT=y` with
`PREEMPT_DYNAMIC`. The config it says it started from says otherwise:

```
git -C pkgs show 6dcf0aa:srcpkgs/linux6.18/files/x86_64-dotconfig \
  | grep -E '^(# )?CONFIG_(PREEMPT|HZ)(_VOLUNTARY|_DYNAMIC)?[= ]'
```

gives `CONFIG_PREEMPT_VOLUNTARY=y`, `# CONFIG_PREEMPT is not set`,
`CONFIG_PREEMPT_DYNAMIC=y` and `CONFIG_HZ=1000` (`6dcf0aa` is the tip of
slpkgs' `mainline-check` on GitHub at the time of writing;
[the file at that commit](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/linux6.18/files/x86_64-dotconfig)).
A voluntary-preemption
dynamic kernel boots voluntary and can be switched to full with
`preempt=full`; it is not `CONFIG_PREEMPT=y`. So either the linux-next
dotconfig was edited to set `PREEMPT`, in which case the README is right
and the delta from Void's config is undocumented, or the README
overstates. A running linux-next kernel answers it: `zcat
/proc/config.gz | grep -E 'CONFIG_PREEMPT[=_]'`, or the `PREEMPT` /
`PREEMPT_DYNAMIC` words in `uname -v`. That was not done for this
document. **Not verified.**

## What was tried and rejected

Nothing about the kernel configuration is recorded in the repositories.
The README ends with "A dedicated Sunlight config, in place of the
adapted Void one, is still to come", which makes the present
configuration a stopgap by the project's own account.

## How it was verified

The repositories record no boot test of a built linux-next or
linux-next-full kernel, no `make olddefconfig` diff, and no recorded
`/proc/config.gz`. The README's instruction is to boot every new kernel
in QEMU with OVMF before publishing; whether that was done for each tag
is **not verified** by anything in git. Any statement that a given tag
"boots" must be sourced to a run someone can repeat, not to this file.

[readme-config]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/README.md#configuration
[patches]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/PATCHES.md
