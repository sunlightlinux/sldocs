# slkernel (linux-next, linux-next-full) — kernel configuration

**Applies to:** `linux-next-full` 7.3.0 revision 22 (tag
`7.3.0-lowlatency-sunlight-nf19`) and `linux-next` 7.3.0 revision 6
(tag `-n5`) · **Verified on:** no machine; the two input files and the
two published packages were read on 2026-12-26 (UTC), nothing was
built, installed or booted — see "How it was verified"

**Status: this document gives the configuration's source and the
values that matter, not a copy of it.** It was re-read on 2026-12-26
against slpkgs `next` at `dcb005bf8cc8072d5d839319e0cb388df2264488`,
slkernel `main` at `c68149a8ea8ca428e9a71d22f9046dc424472ae5`, the
slkernel tags `n5` and `nf19`, and the two packages on the public
mirror. Not done: no kernel build, no `make olddefconfig`, no boot, no
`/proc/config.gz` of a running system.

## The configuration

Sunlight ships two kernel packages, each configured from its own file
on slpkgs' `next` branch:

- [`srcpkgs/linux-next-full/files/x86_64-dotconfig`][dotconfig-full],
  a "Linux/x86_64 7.3.0 Kernel Configuration" of 13173 lines;
- [`srcpkgs/linux-next/files/x86_64-dotconfig`][dotconfig], a
  "Linux/x86_64 6.18.32 Kernel Configuration" of 12106 lines.

(The quoted text is line 3 of each file; the counts are `wc -l`.) The
two differ in 6179 lines (`git diff` of the two blobs, counting lines
that begin with one `+` or `-`). No copy is made here: that would be a
second source for files a reader can open.

`linux-next-full` is the kernel a new installation gets:
[`sunlight-base`][base-tpl] revision 8 depends on `linux-next-full`
and `linux-base` on x86_64, and its comment calls it "the default for
the whole distro since revision 8 (linux-next before that)". The
mirror's index on 2026-12-26 lists `sunlight-base-0.1_8`,
`linux-next-full-7.3.0_22` and `linux-next-7.3.0_6`.

### The input file is not the built configuration

Both templates' `do_configure` copy the file to `.config` and run
`make olddefconfig` in the tag's tree (lines 89-92 of
[the `linux-next-full` template][tpl-full]; the `linux-next` one has
the same lines), and `do_install` puts the resulting `.config` in the
package as `/boot/config-<release>` (line 138). So the file is the
input, and the package holds what the build made of it. Both are given
below.

### What the input files have

Read with `git show <ref>:<path> | grep -n` at slpkgs `dcb005bf8cc`.
"not set" stands for a `# CONFIG_... is not set` line, "absent" for no
line at all.

| Option (`CONFIG_`) | `linux-next-full` file | `linux-next` file |
|---|---|---|
| `PREEMPT_VOLUNTARY` | absent | `y` |
| `PREEMPT` | `y` | not set |
| `PREEMPT_LAZY` | not set | not set |
| `PREEMPT_DYNAMIC` | `y` | `y` |
| `HZ` | `858` | `1000` |
| `NO_HZ_FULL` | `y` | `y` |
| `SCHED_BORE` | `y` | absent |
| `CPU_IDLE_GOV_ADAPTIVE` | `y` | absent |
| `CPU_IDLE_PSD` | `y` | absent |
| `LOCALVERSION` | `""` | `""` |
| `EFI`, `EFI_STUB` | `y` | `y` |
| `EFIVAR_FS` | `m` | `y` |
| `EXT4_FS`, `SATA_AHCI` | `m` | `m` |
| `XFS_FS`, `BTRFS_FS`, `F2FS_FS`, `VFAT_FS` | `y` | `m` |
| `BLK_DEV_NVME`, `BLK_DEV_INITRD` | `y` | `y` |
| `IKCONFIG_PROC` | `y` | `y` |

`SCHED_BORE`, `CPU_IDLE_GOV_ADAPTIVE`, `CPU_IDLE_PSD` and the 858 Hz
choice exist only in the `next-full` tree: they come from Sunlight
patches (`grep` for `HZ_858` in `kernel/Kconfig.hz` and for
`CPU_IDLE_PSD` in `drivers/cpuidle/Kconfig` finds them at tag `nf19`
and not at `n5`).

### What the built packages have

The same options, read with `grep -n` from the `/boot/config-*` file
of the two packages downloaded from the mirror on 2026-12-26. Both
files begin "Linux/x86_64 7.3.0 Kernel Configuration" and name the
compiler as `gcc (GCC) 14.2.1 20250405`.

| Option (`CONFIG_`) | `linux-next-full-7.3.0_22` | `linux-next-7.3.0_6` |
|---|---|---|
| `PREEMPT_VOLUNTARY` | absent | absent |
| `PREEMPT` | `y` | `y` |
| `PREEMPT_LAZY` | not set | not set |
| `PREEMPT_DYNAMIC` | `y` | `y` |
| `HZ` | `858` | `1000` |
| `NO_HZ_FULL` | `y` | `y` |
| `SCHED_BORE` | `y` | absent |
| `CPU_IDLE_GOV_ADAPTIVE` | `y` | absent |
| `CPU_IDLE_PSD` | `y` | absent |
| `LOCALVERSION` | `""` | `""` |
| `EFI`, `EFI_STUB` | `y` | `y` |
| `EFIVAR_FS` | `m` | `y` |
| `EXT4_FS`, `SATA_AHCI` | `m` | `m` |
| `XFS_FS`, `BTRFS_FS`, `F2FS_FS`, `VFAT_FS` | `y` | `m` |
| `BLK_DEV_NVME`, `BLK_DEV_INITRD` | `y` | `y` |
| `IKCONFIG_PROC` | `y` | `y` |

So for these options the build changed one thing: in `linux-next` the
file's voluntary preemption became `CONFIG_PREEMPT=y` (why is under
"Why these values"). For `linux-next-full` every row is as in the
file.

How far each built configuration is from its input file, by `diff` of
the file at slpkgs `dcb005bf8cc` against the packaged one:

| Package | `diff \| wc -l` | Lines beginning `<` or `>` |
|---|---|---|
| `linux-next-full-7.3.0_22` | 8 | 4 |
| `linux-next-7.3.0_6` | 1377 | 899 |

The four lines for `linux-next-full` are
`CONFIG_HAVE_RELIABLE_STACKTRACE=y`, `# CONFIG_I2C_NT72676 is not set`
and `CONFIG_GENERIC_PINCTRL=y` added, and
`# CONFIG_STACK_VALIDATION is not set` removed. The 899 for
`linux-next` are what `olddefconfig` does to a 6.18.32 file in a 7.3.0
tree; they were not gone through one by one.

`CONFIG_IKCONFIG_PROC=y` means a running kernel offers the same text
as `/proc/config.gz`; that was not read on any machine today.

### Where the two files come from

- **`linux-next`:** Void's `srcpkgs/linux6.18/files/x86_64-dotconfig`
  as of void-packages commit `c1c64954f37` ("linux6.18: update to
  6.18.32.", 2026-05-17) with two lines changed: `diff` of that file
  against today's prints `CONFIG_LOCALVERSION="_1"` to `""` (line 35)
  and `# CONFIG_LEDS_BRIGHTNESS_HW_CHANGED is not set` to `=y` (line
  8755), nothing else.
- **`linux-next-full`:** a 7.3.0 configuration of its own since `nf10`.
  The slpkgs commit on `next` that introduced it ("linux-next-full:
  update to 7.3.0-lowlatency-sunlight-nf10.", `a33bf2c651a` in today's
  history) describes it as "the kernel default plus
  sunlight-config.sh, with XFS, Btrfs, F2FS and NVMe built in".
  In today's history the two files are the same blob at `94ec9592136`
  (the `LEDS_BRIGHTNESS_HW_CHANGED` commit) and part ways at the next
  one, `32d67c7f02c` ("linux-next-full: disable SCHED_AUTOGROUP,
  enable the adaptive cpuidle governor.", still a 6.18.32 file); the
  `linux-next-full` file last changed in the `nf15` update
  (`c5f3ffb00eb`). The kernel [README][readme]
  ("Configuration") says they were byte-identical until 2026-12-14;
  slpkgs `next` is rebased, so that date cannot be read from today's
  history and is the README's.

The `next-full` tree also carries a configuration file,
`sunlight/gcc/config-sunlight-lowlatency`. The package does not use
it: the template copies only its own `files/x86_64-dotconfig`, as
[PATCHES.md][patches] also says. The two are not the same file: `diff`
of the tree's file at `nf19` (13971 lines) against the slpkgs file
prints 4068 lines beginning `<` or `>`; for instance the tree's file
has `CONFIG_XFS_FS=m` and `CONFIG_EFIVAR_FS=y`.

## Why these values

The kernel README states the intent in its "Configuration" section
([pinned][readme]). Against the files and the packages above:

- **Low latency:** both built kernels have `CONFIG_PREEMPT=y` with
  `CONFIG_PREEMPT_DYNAMIC=y`. With those, `preempt_dynamic_init()` in
  `kernel/sched/core.c` starts in full mode and prints "Dynamic
  Preempt: full", and `sched_dynamic_mode()` accepts `preempt=full`
  and `preempt=lazy` (read at tags `n5` and `nf19`; `nf19` adds `rt`
  under `CONFIG_PREEMPT_RT`, which the package does not set). The
  timer tick is 858 Hz in `linux-next-full` and 1000 Hz in
  `linux-next`; the help text of `HZ_858` at `nf19` calls it "a
  balance between latency and performance, with more focus on
  latency". No latency was measured for this document.
- **Why the `linux-next` file's voluntary setting does not survive:**
  in the 7.3.0 tree `PREEMPT_VOLUNTARY` has `depends on
  !ARCH_HAS_PREEMPT_LAZY` (`kernel/Kconfig.preempt`, line 40 at both
  tags) and `arch/x86/Kconfig` selects `ARCH_HAS_PREEMPT_LAZY` (line
  99), so voluntary preemption is not selectable on x86 and the built
  package has `CONFIG_PREEMPT=y`. Setting or clearing
  `CONFIG_PREEMPT_VOLUNTARY` in the file changes nothing on these
  kernels.
- **Storage and the initramfs:** ext4 and AHCI are modules in both
  packages, so an initramfs is needed to mount an ext4 root or reach a
  SATA disk. `linux-next-full` has XFS, Btrfs, F2FS, VFAT and NVMe
  built in; `linux-next` has those four filesystems as modules and
  NVMe built in. Sunlight's base reaches dracut through `linux-base`:
  `sunlight-base` depends on it ([template][base-tpl], line 54) and
  `srcpkgs/linux-base/template` at the same commit has
  `depends="dracut alsa-firmware linux-firmware-network"`.
- **UEFI boot:** `CONFIG_EFI` and `CONFIG_EFI_STUB` are `y` in both;
  `CONFIG_EFIVAR_FS` is a module in `linux-next-full` and built in in
  `linux-next`. The kernel repository's [`CLAUDE.md`][kclaude] lists
  what must not be turned off (`CONFIG_EFI`, `CONFIG_EFI_STUB`,
  `CONFIG_EFIVAR_FS`, the root/boot filesystems, block and initramfs
  support, the low-latency preemption profile).
- **`CONFIG_LOCALVERSION=""`:** the release suffix comes from the
  tracked `localversion` file (`-lowlatency-sunlight-nf19` at `nf19`,
  `-lowlatency-sunlight-n5` at `n5`), so the release equals the tag,
  which is also the template's `_kernver` and the name of the packaged
  `/boot/config-*` file. Void's `"_1"` would add `_1` after `7.3.0`.
  The contract is in
  [the release-tag spec](../specs/slkernel-release-tags.md).
- **`CONFIG_CPU_IDLE_PSD=y`:** the symbol is added by a Sunlight patch
  first shipped in `nf7`, with `default y` (`drivers/cpuidle/Kconfig`
  line 141 at `nf19`). The `linux-next-full` file names it explicitly
  (line 837) and the built package has it. What it does and what it
  costs is in [PATCHES.md][patches] (`c04ab6b`), which also says that
  only the `menu` cpuidle governor honours it; which governor a booted
  system uses was not checked.

The patches the Sunlight kernel carries, and why, are in
[PATCHES.md][patches]. Some of them add configuration symbols (the
three named under the first table), so the patch list and the
configuration are not independent on `next-full`. Two patches change a
default that can be set back without a kernel build: the timer slack,
per service with slinit's `timer-slack-nsec`, and the socket buffer
sizes, with the `net.core.{r,w}mem_default` sysctls; PATCHES.md says
so.

PATCHES.md and the README at slkernel `main` `c68149a8ea8c` stop at
`nf18`: neither names `nf19` (`grep -c nf19` prints 0 for both), and
the README's "Latest release" row gives `nf18`. For the configuration
that gap is small: `git diff --name-only` between the tags `nf18` and
`nf19` lists no `Kconfig` file.

### Correction (2026-11-28): the preemption question

The first version of this document (sldocs `e87265b`) recorded the
README's `CONFIG_PREEMPT=y` as not matching the file, which set
`CONFIG_PREEMPT_VOLUNTARY=y`, and guessed that either the file had
been edited or the README overstated. Neither was right: the README
was right about the kernel and the file was unedited; the build turns
voluntary into `CONFIG_PREEMPT=y`. That version also said such a
kernel "boots voluntary and can be switched to full with
`preempt=full`"; it cannot, `preempt=` has no `voluntary` on x86 in
this tree. Today the built `linux-next` package shows the result
directly (second table above).

## What was tried and rejected

No experiment with the kernel configuration is recorded in the
repositories read for this document. What they do record:

- The README ends its "Configuration" section with "`linux-next` still
  builds from the adapted Void file; a dedicated Sunlight config for
  it is still to come" ([pinned][readme]). So the `linux-next`
  configuration is a stopgap by the project's own account;
  `linux-next-full` has had its own since `nf10`.
- `sunlight/gcc/config-sunlight-lowlatency`, in the `next-full` tree,
  is not what the package is built from (above). Whether it should be
  is not stated in either repository.

## How it was verified

Everything below was run on 2026-12-26 (UTC).

- **Input files:** `git show
  dcb005bf8cc8072d5d839319e0cb388df2264488:srcpkgs/<pkg>/files/x86_64-dotconfig`
  for both packages, then `wc -l`, `sed -n 3p` and `grep -nE` for the
  options in the table. Their git blobs are `6d9c21cf37f8`
  (`linux-next-full`) and `fa8e80119475` (`linux-next`). `dcb005bf8cc`
  is the tip of slpkgs' `next` (`git rev-parse slgh/next`).
- **Templates:** the same `git show` for the two `template` files, for
  `sunlight-base/template` and for `linux-base/template`.
- **Origin of the `linux-next` file:** `git show
  c1c64954f37:srcpkgs/linux6.18/files/x86_64-dotconfig | diff -`
  against it.
- **Built configurations:** each package was fetched with `curl` from
  `https://repo-default.ionutnechita.ro/current/`, and
  `./boot/config-<release>` extracted with `bsdtar -xf` (an xbps
  package is a zstd-compressed tar), then the same `grep -nE` and
  `diff` against the input file. Sizes in bytes and `sha256sum`:

  ```
  linux-next-full-7.3.0_22.x86_64.xbps   171226806
    95d4759d51173ce6485735641951468a66f141d0aabfc1786e1cbc210d90b112
  boot/config-7.3.0-lowlatency-sunlight-nf19   323881 (13175 lines)
    159093cb3386c731f87356247f19f54c0fda26bd06b9917b285f7b0ad92f5edb

  linux-next-7.3.0_6.x86_64.xbps         171540546
    d26dc48a02fb441f96246b33905e93655a7ba5d7ae612ded4e1c09e353bf8cb2
  boot/config-7.3.0-lowlatency-sunlight-n5     298178 (12369 lines)
    5fa8ec101cc062005c1b2a34769e128db25e8fe2365519ba2d90f21d1e13c609
  ```

  The packages' signatures were not checked (no xbps tools on the
  machine used), and `props.plist` in each names the expected
  `pkgver`.
- **Mirror index:** `x86_64-repodata` from the same URL, `index.plist`
  extracted with `bsdtar`, `grep` for the three `pkgver` strings.
- **The Kconfig and scheduler reasons:** `git show <tag>:<file>` for
  `kernel/Kconfig.preempt`, `arch/x86/Kconfig`, `kernel/Kconfig.hz`,
  `drivers/cpuidle/Kconfig`, `kernel/sched/core.c` and `localversion`
  at the tags `7.3.0-lowlatency-sunlight-n5` and `-nf19`.
- **README, PATCHES.md, CLAUDE.md of slkernel:** read at
  `c68149a8ea8ca428e9a71d22f9046dc424472ae5`, the tip of its `main`.

Not done: no kernel was built, `make olddefconfig` was not run, no
package was installed and no kernel was booted for this document. The
packaged `/boot/config-*` shows what was built; it does not show that
the kernel boots. On a running system,
`zcat /proc/config.gz | grep -E 'CONFIG_PREEMPT[=_ ]'` and the
`Dynamic Preempt:` line in `dmesg` confirm the preemption result.

The README's instruction is to boot every new kernel in QEMU with
OVMF before publishing ([pinned][readme], the warning under "Building
a release"); whether that was done for `nf19` or `n5` is **not
verified** by anything read here. A statement that a given tag "boots"
must be sourced to a run someone can repeat, not to this file.

## What changed in this page

Statements of earlier versions that were wrong or stopped holding. The
earlier text and its dated notes are in the file's git history up to
sldocs commit `8ab6441`.

| Earlier statement | Now | Since |
|---|---|---|
| One input file; the `linux-next-full` copy is byte-identical | Two different files, 6179 lines apart | just before `nf10` (2026-12-14 by the kernel README) |
| The file is Void's 6.18.32 one with one line changed | True of `linux-next` only, and with two lines changed | `LEDS_BRIGHTNESS_HW_CHANGED` commit on slpkgs `next` |
| `CONFIG_PREEMPT_LAZY` is absent from the file | Wrong when written: it was `not set` (line 138 at slpkgs `21a8fc3`) | always |
| `CONFIG_HZ=1000`, `EFIVAR_FS=y`, filesystems all modules | For `linux-next-full`: 858, `m`, four filesystems built in | `nf10` |
| `linux-next` is the default kernel (implied) | `linux-next-full` is | `sunlight-base` revision 8 |
| No Sunlight patch is a configuration change | Patches add `CPU_IDLE_PSD`, `HZ_858`, `SCHED_BORE`, the adaptive governor | `nf7` for `CPU_IDLE_PSD` |
| `CPU_IDLE_PSD` not in the file; built value not recorded | `=y` in the `linux-next-full` file and in the built package | file: `nf10`; package: read 2026-12-26 |
| "After `olddefconfig`" measured on `n2` and `nf5`, host GCC 16.2 | Replaced by the built configuration of the published packages | 2026-12-26 |
| No built configuration was read | Both packages' `/boot/config-*` read | 2026-12-26 |
| Nothing about the configuration is recorded in the repositories | PATCHES.md and the README describe both files and the tree's own config file | slkernel `main` `c68149a8ea8c` |
| The whole configuration is a stopgap (README) | The README says that of `linux-next` only | slkernel `main` `c68149a8ea8c` |

The `olddefconfig` run of 2026-11-28 (tags `n2` and `nf5`, the shared
file of slpkgs `21a8fc3`) was not repeated; its result for the
preemption options is the one the built `linux-next` package shows
today. The section "How it was verified" no longer describes that run.

[dotconfig-full]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next-full/files/x86_64-dotconfig
[dotconfig]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next/files/x86_64-dotconfig
[tpl-full]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next-full/template
[base-tpl]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/sunlight-base/template
[readme]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/README.md
[patches]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/PATCHES.md
[kclaude]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/CLAUDE.md
