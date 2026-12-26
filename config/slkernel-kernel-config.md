# slkernel (linux-next, linux-next-full) — kernel configuration

**Applies to:** `7.3.0-lowlatency-sunlight-n1` .. `n2` (linux-next) and
`nf1` .. `nf5` (linux-next-full) · **Verified on:** the configuration
step only, run on 2026-11-28 against tags `n2` and `nf5` with the
slpkgs file at `21a8fc3`; no built kernel was booted for this document
— see "How it was verified"

> **Update 2026-12-02.** tags `n3` and `nf6` were cut on 2026-12-01 and
> are not covered: the configuration step was not re-run against them.
> The input file is unchanged; its git blob is `c80d1dd` for both
> packages at `21a8fc3` and at slpkgs `next` `d081672`, whose templates
> build `n3` and `nf6`. What `olddefconfig` makes of it in those trees
> was not checked.

> **Update 2026-12-05.** tag `nf7` (its commit is dated 2026-12-04) is
> not covered either, and it changes more than the two before it. One of
> its three patches, `3f97af2`, adds a Kconfig symbol,
> `CONFIG_CPU_IDLE_PSD`, default `y` ([PATCHES.md at
> `nf7`][patches-nf7]). The input file does not name the symbol: `grep
> -c CPU_IDLE_PSD` on [the file][dotconfig-nf7] at slpkgs `next`
> `1458fe5`, whose template builds `nf7`, gives 0, and its blob is still
> `c80d1dd`. What the built kernel gets is therefore whatever
> `olddefconfig` chooses; the configuration step was not run against
> `nf7`, so the value is not recorded here.

> **Update 2026-12-24.** the two packages no longer share one input
> file, so "byte-identical" below and the table's "In the file" column
> describe `21a8fc3` only. At slpkgs `next` `362e7f2`, whose templates
> build `n5` and `nf18`, [the `linux-next` file][dotconfig-n5] is blob
> `fa8e801` and still begins "Linux/x86_64 6.18.32 Kernel
> Configuration"; [the `linux-next-full` file][dotconfig-nf18] is blob
> `6d9c21c`, begins "Linux/x86_64 7.3.0 Kernel Configuration", and
> `diff` of the two prints 6231 changed lines. Of the symbols in the
> table, the `linux-next-full` file now has `CONFIG_PREEMPT=y` and no
> `CONFIG_PREEMPT_VOLUNTARY` line, `CONFIG_HZ=858` (the `linux-next`
> file keeps `1000`) and `CONFIG_EFIVAR_FS=m` (`y` in the `linux-next`
> file); the others are as the table gives them in both. So for
> `linux-next-full` the file is no longer Void's 6.18 one with a line
> changed. The configuration step was not re-run against any tag after
> `nf5`: what `olddefconfig` makes of either file today is not recorded
> here.

> **Update 2026-12-26.** slpkgs `next` is at `dcb005b` and its
> `linux-next-full` template builds `nf19` (revision 22); `linux-next`
> still builds `n5`. Both input files are unchanged: `git diff 362e7f2
> next -- srcpkgs/linux-next-full/files/x86_64-dotconfig
> srcpkgs/linux-next/files/x86_64-dotconfig` prints nothing, and the
> blobs are still `fa8e801` and `6d9c21c`. So every value the note
> above gives stands. `nf19` adds no configuration symbol
> (`git diff --name-only nf18 nf19 | grep -c Kconfig` prints 0), and
> the configuration step was again not run.
>
> One thing the notes of 2026-12-05 and 2026-12-24 leave open can be
> closed for the input file: `CONFIG_CPU_IDLE_PSD`, which the file did
> not name at `nf7`, is in the `linux-next-full` file as
> `CONFIG_CPU_IDLE_PSD=y` (`grep -n CPU_IDLE_PSD`, line 837; the same
> blob at `362e7f2`), and is not in the `linux-next` file. That is the
> value in the input, not what `olddefconfig` produces.

> **Update 2026-12-24.** Which of the two packages is installed by
> default has changed since this document was written. At slpkgs `next`
> `362e7f2`, [`srcpkgs/sunlight-base/template`][base-tpl] (revision 8)
> depends on `linux-next-full` and `linux-base` on x86_64, and its
> comment says `linux-next-full` is "the default for the whole distro
> since revision 8 (linux-next before that)". So the package a new
> installation gets is the one whose input file changed (the note
> above), and the "After `olddefconfig`" column below, measured with
> the shared file of `21a8fc3`, does not describe it.

**Status: this document gives the configuration's source, not a copy of
it.** The `.config` is a file in slpkgs, published on its `next` branch
on 2026-11-28; until then it was on no public branch, and the first
version of this document (also 2026-11-28) could say only where it was
said to live. What the build makes of that file differs from the file
in one respect that matters, preemption; see below.

## The configuration

The source is one file,
[`srcpkgs/linux-next/files/x86_64-dotconfig`][dotconfig] on slpkgs'
`next` branch. `linux-next-full` carries a byte-identical copy
(`diff` of the two files at `21a8fc3` is empty). No copy is made here:
that would be a second source for a file a reader can now open.

The file is the input, not the kernel's configuration. Both templates'
`do_configure` copy it to `.config` and run `make olddefconfig` in the
tag's tree, so the kernel gets what `olddefconfig` makes of the file
for Linux 7.3.0. The values that matter, before and after:

| Symbol | In the file | After `olddefconfig` on `n2` and `nf5` |
|---|---|---|
| `CONFIG_PREEMPT_VOLUNTARY` | `y` | absent (not selectable) |
| `CONFIG_PREEMPT` | `# ... is not set` | `y` |
| `CONFIG_PREEMPT_LAZY` | absent | `# ... is not set` |
| `CONFIG_PREEMPT_DYNAMIC` | `y` | `y` |
| `CONFIG_HZ` | `1000` | `1000` |
| `CONFIG_LOCALVERSION` | `""` | `""` |
| `CONFIG_EFI`, `CONFIG_EFI_STUB`, `CONFIG_EFIVAR_FS` | `y` | `y` |
| `CONFIG_EXT4_FS`, `CONFIG_SATA_AHCI` | `m` | `m` |
| `CONFIG_BLK_DEV_NVME` | `y` | `y` |

> **Update 2026-12-24.** The `CONFIG_PREEMPT_LAZY` row is wrong in its
> "In the file" column, and was when written: the file is not without
> the symbol, it has `# CONFIG_PREEMPT_LAZY is not set` at line 138
> (both packages' files at `21a8fc3`, and `linux-next`'s at `362e7f2`;
> line 163 in `linux-next-full`'s own file). The note of this date
> near the top, "the others are as the table gives them in both",
> holds with that row read so.

The file's origin can be pinned exactly: it is Void's
`srcpkgs/linux6.18/files/x86_64-dotconfig` as of void-packages commit
`c1c64954f37` ("linux6.18: update to 6.18.32", 2026-05-17, an ancestor
of slpkgs' `mainline-check`), with one line changed,
`CONFIG_LOCALVERSION="_1"` to `""`. Its header still reads
"Linux/x86_64 6.18.32 Kernel Configuration".

> **Update 2026-12-24.** "one line changed" describes the file at
> `21a8fc3`. `diff` of the `linux-next` file at `21a8fc3` and at slpkgs
> `next` `362e7f2` prints one changed line (8755):
> `# CONFIG_LEDS_BRIGHTNESS_HW_CHANGED is not set` became
> `CONFIG_LEDS_BRIGHTNESS_HW_CHANGED=y`. So today's `linux-next` file is
> Void's with two lines changed. It was not diffed against Void's file
> again, and what `olddefconfig` makes of the new line was not run. The
> kernel [README][readme-5d64fdd] ("Configuration") dates the second
> line to 2026-12-13.

## Why these values

The kernel README states the intent ([pinned][readme-config]). Against
the file and the `olddefconfig` result above:

- **Low latency:** full preemption by default, `CONFIG_HZ=1000`. In the
  7.3.0 tree `PREEMPT_VOLUNTARY` depends on `!ARCH_HAS_PREEMPT_LAZY`,
  and `arch/x86/Kconfig` selects `ARCH_HAS_PREEMPT_LAZY`, so the file's
  voluntary setting cannot survive `olddefconfig`; the choice resolves
  to `CONFIG_PREEMPT=y`. With `PREEMPT_DYNAMIC`, `preempt_dynamic_init()`
  in `kernel/sched/core.c` then starts in full mode ("Dynamic Preempt:
  full"), and `preempt=` accepts only `full` and `lazy`
  (`sched_dynamic_mode()`).
- **Modular storage:** disk controllers and filesystems are modules, so
  an initramfs is mandatory. Sunlight's base reaches dracut through
  `linux-base`.

  > **Update 2026-12-24.** For `linux-next-full` "filesystems are
  > modules" is no longer true of every filesystem: its file at slpkgs
  > `next` `362e7f2` has `CONFIG_XFS_FS=y`, `CONFIG_BTRFS_FS=y`,
  > `CONFIG_F2FS_FS=y` and `CONFIG_VFAT_FS=y` (all four are `m` in the
  > `linux-next` file), with `CONFIG_EXT4_FS=m` and `CONFIG_SATA_AHCI=m`
  > as before (`grep` on the two files). The dracut sentence holds:
  > `sunlight-base` depends on `linux-base` on x86_64
  > ([template][base-tpl]) and `srcpkgs/linux-base/template` at the same
  > commit has `depends="dracut ..."`.
- **UEFI boot:** the EFI options and the installer's filesystems stay
  enabled. The kernel repository's `CLAUDE.md` lists the symbols that
  must not be turned off (`CONFIG_EFI`, `CONFIG_EFI_STUB`,
  `CONFIG_EFIVAR_FS`, the root/boot filesystems, block and initramfs
  support).
- **`CONFIG_LOCALVERSION=""`:** the release suffix comes from the
  tracked `localversion` file, so `uname -r` equals the tag. Void's
  `"_1"` would produce `7.3.0_1-lowlatency-sunlight-n1`, and the
  template's `_kernver` would stop matching the installed modules
  directory. This is the file's only change from Void's.

The patches the Sunlight kernel carries, and why, are in
[PATCHES.md][patches]. None of them is a configuration change; that
holds for the patches up to `nf5`, and no longer from `nf7` on (see the
2026-12-05 update at the top). Two of them change a *default* that a
sysctl or a per-service setting can override (socket buffers, timer
slack); PATCHES.md says which.

### Correction (2026-11-28): the preemption question

The first version of this document (sldocs `e87265b`) recorded the
README's `CONFIG_PREEMPT=y` as not matching its stated origin, because
Void's file sets `CONFIG_PREEMPT_VOLUNTARY=y`, and offered two
explanations: the linux-next file was edited to set `PREEMPT`, or the
README overstated. Neither was right. The linux-next file was not
edited (it differs from Void's only in `CONFIG_LOCALVERSION`), and the
README was right about the kernel: `olddefconfig` turns the file's
voluntary setting into `CONFIG_PREEMPT=y` on this tree.

That version also said a voluntary-preemption dynamic kernel "boots
voluntary and can be switched to full with `preempt=full`". That is not
true of these kernels: on x86 in the 7.3.0 tree voluntary is not a
selectable model at all, and `preempt=` takes only `full` or `lazy`.

Consequence for anyone editing the file: setting or clearing
`CONFIG_PREEMPT_VOLUNTARY` there changes nothing on these kernels.
Check a symbol in the `olddefconfig` result, not in the file.

## What was tried and rejected

Nothing about the kernel configuration is recorded in the repositories.

> **Update 2026-12-24.** that is no longer so for `next-full`:
> slkernel's [PATCHES.md][patches-main] lists a patch that adds a
> configuration file to the kernel tree,
> `sunlight/gcc/config-sunlight-lowlatency` (`816e3b5`), and describes
> it. Whether the slpkgs file for `linux-next-full` was made from it was
> not checked. The README sentence quoted next is still in the
> [README][readme-main].

> **Update 2026-12-24.** The note above read the README at `08bad4b`
> (2026-12-19). At slkernel `main` `5d64fdd` (2026-12-24) the sentence
> is narrower: "`linux-next` still builds from the adapted Void file; a
> dedicated Sunlight config for it is still to come". The same
> [README][readme-5d64fdd] ("Configuration") now says that the two
> slpkgs files were byte-identical until 2026-12-14 and that since
> `nf10` `linux-next-full` has a 7.3.0 configuration of its own, and
> lists that file's values; it also says what `olddefconfig` makes of
> them "was not measured here". So "a stopgap by the project's own
> account" now applies to `linux-next` only.

The README ends with "A dedicated Sunlight config, in place of the
adapted Void one, is still to come", which makes the present
configuration a stopgap by the project's own account; that it is
Void's 6.18.32 file with one line changed (above) agrees.

## How it was verified

- **Source and identity:** `git show 21a8fc3:srcpkgs/linux-next/files/x86_64-dotconfig`,
  `diff` against the `linux-next-full` copy (empty), and `grep` for the
  symbols in the table. `21a8fc3` is the tip of slpkgs' `next` on
  GitHub (`git ls-remote`).
- **Origin:** for every commit touching Void's
  `srcpkgs/linux6.18/files/x86_64-dotconfig` whose header names 6.18.31
  to 6.18.33, `diff` against the linux-next file; at `c1c64954f37` the
  only difference is the `CONFIG_LOCALVERSION` line.
- **After `olddefconfig`:** `git archive` of tags
  `7.3.0-lowlatency-sunlight-n2` and `-nf5` from the kernel repository,
  the file copied to `.config`, `make ARCH=x86_64 olddefconfig` (exit
  0, as the template runs it), then the same `grep`. Both tags gave the
  values in the table; `n1` and `nf1` .. `nf4` were not run. The host
  compiler (GCC 16.2) is not the build chroot's; no symbol in the table
  depends on the compiler.
- **The Kconfig reasons:** `kernel/Kconfig.preempt`, `arch/x86/Kconfig`
  and `kernel/sched/core.c` read at both tags.

Not done: no built linux-next or linux-next-full kernel was booted, and
no `/proc/config.gz` was read, for this document. On a running kernel,
`zcat /proc/config.gz | grep -E 'CONFIG_PREEMPT[=_ ]'` and the
`Dynamic Preempt:` line in `dmesg` confirm the result.

The README's instruction is to boot every new kernel in QEMU with OVMF
before publishing; whether that was done for each tag is **not
verified** by anything in git. Any statement that a given tag "boots"
must be sourced to a run someone can repeat, not to this file.

[readme-config]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/README.md#configuration
[patches]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/PATCHES.md
[patches-nf7]: https://github.com/sunlightlinux/slkernel/blob/1595a33799c001996ff7f7f3e89d670d755db203/PATCHES.md
[dotconfig-nf7]: https://github.com/sunlightlinux/slpkgs/blob/1458fe54e3dc4ebfbe657f61f3496f9fcd33ce42/srcpkgs/linux-next-full/files/x86_64-dotconfig
[dotconfig]: https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/linux-next/files/x86_64-dotconfig
[dotconfig-n5]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next/files/x86_64-dotconfig
[dotconfig-nf18]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/files/x86_64-dotconfig
[patches-main]: https://github.com/sunlightlinux/slkernel/blob/08bad4b6759121a7a3432a1ed905e609f9b443ee/PATCHES.md
[readme-5d64fdd]: https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md
[base-tpl]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/sunlight-base/template
[readme-main]: https://github.com/sunlightlinux/slkernel/blob/08bad4b6759121a7a3432a1ed905e609f9b443ee/README.md
