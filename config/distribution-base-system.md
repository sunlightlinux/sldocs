# Distribution base system — what a Sunlight Linux system is made of

**Applies to:** `sunlight-base` 0.1_8 on slpkgs `next` at `362e7f2`,
slinstaller v2.12.0, sldist at `0ea77f3` · **Verified on:** nothing was
installed or booted; templates, image definitions and code were read on
2026-12-24 and `sldist check` was run (see "How it was verified")

> **Update 2026-12-26.** Read again on slpkgs `next` at
> [`dcb005b`](https://github.com/sunlightlinux/slpkgs/tree/dcb005bf8cc8072d5d839319e0cb388df2264488)
> (`next` was rebased since; `362e7f2` is kept by the tag
> `next-2026-12-24-362e7f2fbaea`, on which this page's links rely).
> `sunlight-base` is still 0.1_8 with the same `depends`. What moved
> in the packages this page names:
>
> - `linux-next-full` is 7.3.0 revision 22 and builds slkernel tag
>   `nf19` (was revision 21, `nf18`); its configuration file is the
>   same blob.
> - `slinit` is 4.24.1_1 (was 4.23.1_1) and `slinit-services` is
>   20261108_20 (was `_19`; the change is in `files/libexec/filesystems`,
>   "let a soft reboot pass fsck with /home or /var mounted"). The
>   alternatives, the `depends` line and the sixteen service files of
>   `slinit-services` are unchanged.
> - **A second base exists.** Since 2026-12-26 `next` has
>   `sunlight-base-lts` 0.1_1, `slinit-lts` 4.0.7_1 and
>   `slinit-lts-services` 20261226_1. By its template's comment the
>   LTS base is this page's list with `slinit-lts-services` in place
>   of `slinit-services` and without `libslinit-login-elogind`; it
>   starts no slinit-logind and cannot take `slpam` or a desktop
>   metapackage, and `slinit-lts` conflicts with `slinit`. Everything
>   below about the init's services, the login path and elogind
>   describes `sunlight-base` only. slinstaller v2.12.0 still installs
>   `sunlight-base` by default (`defaultPackages` in
>   `cmd/slinstaller/main.go`), so nothing here changes for a default
>   install.
> - sldist `main` is at `7e2f141`; `git diff 0ea77f3 main -- images
>   pkg/build/iso.go` prints nothing, so the four definitions are as
>   read. slinstaller, slpam and slxbps have no newer tag.
>
> The published media are the same files (`iso/` on the mirror still
> lists version 2026.12.2 only), so the distance between what a medium
> boots (`nf14`, slinit 4.22.0, by its manifest) and what it installs
> from the mirror has grown.

> **Update 2026-12-27.** Only what this page says about slpam was read
> again: the section [The login path](#the-login-path) and the two
> sentences on `pam_slinit.so` under "Why these values", at slpam
> v1.17.2 (which is newer than the note above knows) and slpkgs `next`
> at [`55db179`](https://github.com/sunlightlinux/slpkgs/tree/55db179adc71066df403616c9b988b9fad1f37e2).
> That section is rewritten in place;
> [What changed in this page](#what-changed-in-this-page) says what it
> said before. Everything else keeps the refs and dates above.

**Status: a reading of the sources, not a tested configuration.** This
page says which packages, which init, which login path, which package
manager and which images make up the system, each from the file that
defines it. Whether the result boots is recorded elsewhere:
[the installed system boots slinit](../requirements/slinstaller-installed-system-boots-slinit.md).

## The configuration

### The package set

The base is one meta package,
[`sunlight-base`][tpl-base] (version 0.1, revision 8). An install with
slinstaller's defaults asks for three packages, `sunlight-base`,
`grub-x86_64-efi` and `slpam` (`defaultPackages` in
[`cmd/slinstaller/main.go`][inst-main]).

`sunlight-base` depends on 53 packages in one list, then on
`libslinit-login-elogind`, a C library and the kernel:

| Group | Members named in the template |
|---|---|
| Init and services | `slinit-services`, `eudev`, `kmod`, `dbus`, `acpid`, `chrony`, `cronie`, `qemu-ga` |
| Kernel (x86_64) | `linux-next-full`, `linux-base` |
| Login | `shadow`, `sudo`, `libslinit-login-elogind` |
| Package manager | `xbps` |
| Filesystems | `e2fsprogs`, `btrfs-progs`, `xfsprogs`, `f2fs-tools`, `dosfstools` |
| Network | `openssh`, `dhcpcd`, `iproute2`, `iputils`, `iw`, `wpa_supplicant`, `traceroute`, `ethtool` |
| Hardware | `pciutils`, `usbutils`, `wifi-firmware`, `kbd` |
| Userland | `base-files`, `coreutils`, `bash`, `dash`, `util-linux`, `procps-ng`, `nvi`, `man-pages`; the rest is in the template |
| C library | `glibc-locales`, or `musl` on a musl target |

The kernel is `linux-next-full` on x86_64, with `linux-base`; on i686
and ppc the template names Void's `linux`. At this ref the
[`linux-next-full` template][tpl-kernel] is 7.3.0 revision 21 and
builds slkernel tag `nf18`. Its configuration is a document of its own:
[kernel config](slkernel-kernel-config.md).

Against Void's [`base-system`][tpl-void-base] at the same ref (0.114
revision 2), the first list differs in six names: `runit-void` is gone,
and `slinit-services`, `dbus`, `chrony`, `cronie` and `qemu-ga` are
added.

### What makes it boot slinit

- **`/sbin/init`.** [`slinit-services`][tpl-services] declares
  `alternatives=` with `init:init:/usr/bin/slinit` and, for `halt`,
  `poweroff`, `reboot` and `shutdown`, `/usr/bin/slinit-shutdown`: the
  "init" group of xbps-alternatives. It depends on `slinit`, whose
  [template][tpl-slinit] builds the binaries and leaves those links to
  `slinit-services`.
- **Service descriptions.** The same package installs its
  `files/services/*` to `/usr/lib/slinit.d` (16 files at this ref,
  among them `boot`, `system`, `udevd`, `filesystems`, `network`,
  `logind`, `journald`, `getty`). Its template says daemons of other
  packages ship their own service file; that was not checked package
  by package.
- **No `init=`.** Since v2.12.0 slinstaller writes no `init=` on the
  kernel command line where the installed `/sbin/init` is slinit
  already ([CHANGELOG, 2.12.0][inst-changelog]).
- **What the installer enables.** Its network stage links `sshd`, the
  edition's services and the config's into `/etc/slinit.d/boot.d`, and
  installs the daily `sunlight-autoupdate` service
  ([`pkg/controller/controller.go`][inst-controller], function
  `network`; `autoUpdate` in [doc/config.md][inst-config]).

The installer's `--edition` (the config's `edition`) adds packages and
services on top of the base
([`pkg/config/edition.go`][inst-edition]):

| Edition | Adds | Services enabled |
|---|---|---|
| `minimal-server` (default) | nothing | none of its own |
| `server` | editors, monitoring, storage and network tools, `linux-firmware` | none of its own |
| `kde-minimal` | a Plasma desktop with SDDM, PipeWire, Firefox, Bluetooth; NetworkManager is implied | `polkitd`, `sddm`, `bluetoothd`, `power-profiles-daemon` |

The stages of an install are in
[the install pipeline](../specs/slinstaller-install-pipeline.md).

### The login path

`pam_slinit.so`, from the `slpam` package, registers each login with
slinit-logind ([slpam README, v1.17.2][slpam-readme]). This section was
read on 2026-12-27 at slpkgs `next` `55db179`, slinstaller v2.12.0 and
sldist `7e2f141`. Three pieces put it on a system:

- `slpam` is in the installer's default set and in both live images;
  `sunlight-base` does not depend on it. The
  [`slpam` template][tpl-slpam] (1.17.2 revision 1, since slpkgs
  `73e5448`) depends on `slinit>=4.3.0_1`. The mirror's index has
  `slpam-1.17.2_1`.
- `pam-base` 0.4 revision 5 carries the line
  `-session optional pam_slinit.so` in
  [`system-login`][tpl-pam-login]. `sunlight-base` brings it in through
  [`shadow`][tpl-shadow], which depends on `pam`, which depends on
  [`pam-base>=0.4_1`][tpl-pam]. In the mirror's index `pam` is the only
  package of the base's closure that needs `pam-base`.
- `sunlight-base` depends on `libslinit-login-elogind`, a subpackage
  of `slpam` that provides `libelogind.so.0` and declares
  `conflicts="elogind>=0 ..."`.

**elogind.** No `depends` line names `elogind` in the templates read
for this page (`sunlight-base`, `slinit-services`, `slinit`, `slpam`,
`pam-base`, `linux-base`, `xbps`, `slxbps`). The whole closure was
followed in the mirror's index instead: from `sunlight-base`, 158
packages counting itself, and neither `elogind` nor `libelogind` is
among them. Those are the declared dependencies of what was published
that day; no install was made to confirm it. How the login path works is in
[login sessions over login1](../specs/slpam-login-session-architecture.md).

### The package manager and its repositories

`sunlight-base` depends on `xbps`. The [`xbps` template][tpl-xbps] at
this ref is Void's C XBPS, 0.60.7 revision 1; it writes Void's
repository to `/usr/share/xbps.d/00-repository-main.conf`.

slinstaller adds `/etc/xbps.d/10-sunlight.conf` with one `repository=`
line per Sunlight mirror (`writeTargetRepos` in
[`controller.go`][inst-controller]; [doc/packaging.md][inst-packaging],
section 7). The default is
`https://repo-default.ionutnechita.ro/current` (`defaultExtraRepo`),
which slpkgs' [README][slpkgs-readme] gives as the Sunlight mirror,
with `nonfree`, `debug` and `bootstrap` subrepositories. Only the main
one is written by default. What must hold afterwards is a requirement:
[updates from the Sunlight mirror](../requirements/slinstaller-target-updates-from-sunlight-mirror.md).

**slxbps**, the Go port, has a [template][tpl-slxbps] on `next` (1.54.0
revision 1) with `replaces="xbps>=0"` and `provides="xbps-0.60.7_1"`.
Nothing read for this page depends on it by name: not `sunlight-base`,
not the installer's defaults or editions, not an image definition. Its
[README at v1.54.0][slxbps-readme] says: "**Not there yet:** use on
real systems. Every tool is ported and released; none has been used
outside containers." slinstaller's changelog for 2.11.1 speaks of "a
system where slxbps is installed in xbps's place"
([CHANGELOG][inst-changelog]). The two were not reconciled here.

### The images

sldist builds four images, one [`image.yaml`][dist-images] each.
`sldist check images/*` printed the names and package counts; a count
is the definition's own list, not the resolved dependencies.

| Image | Type | Version | Packages | Base | Services listed | Users listed |
|---|---|---|---|---|---|---|
| `live-minimal` | iso | 2026.12.2 | 10 | `sunlight-base`, `slpam`, `slinstaller` and its tools | none | none |
| `live-kde-minimal` | iso | 2026.12.2 | 47 | the same, plus the Minimal KDE edition and `NetworkManager` | `polkitd`, `sddm`, `bluetoothd`, `power-profiles-daemon`, `NetworkManager` | `live`, empty password |
| `container-base` | oci | 2026.12.0 | 21 | userland and `xbps`, listed one by one | none | none |
| `wsl-base` | wsl | 2026.12.0 | 31 | the container's list plus `slinit`, `slinit-services`, `sudo`, `openssh` and a few tools | none | none |

All four name the Sunlight mirror first and Void's repository second.

**What a live ISO boots.** Neither ISO definition names a kernel
package; it comes with `sunlight-base`. The GRUB entries sldist writes
carry `root=live:CDLABEL=...`, the consoles and the definition's
`cmdline` and `args`, and no `init=`
([`pkg/build/iso.go`][dist-iso], `grubConfig`). With `slinit-services`
providing the "init" group, `/sbin/init` should then be slinit. That is
read from the sources, not observed on a booted medium.

`container-base` has no kernel and no init. In `wsl-base` WSL's own
init is PID 1 and slinit starts beside it (the definition's header
comment, and sldist's [README][dist-readme]).

## Why these values

Only reasons a public document states are given.

- **`sunlight-base` in place of Void's `base-system`.** `runit-void`
  and slinit both owned `/usr/bin/init` and the shutdown family; the
  requirement document cites the two slinstaller commits and what went
  wrong ([boots slinit](../requirements/slinstaller-installed-system-boots-slinit.md#who-needs-it-and-why)).
  The template says the list is `base-system`'s, to be kept in step.
- **`linux-base` beside the kernel.** The template: "the modular kernel
  needs an initramfs to find root", and `linux-base` pulls dracut and
  firmware ([template][tpl-base]).
- **`linux-next-full` as the default kernel.** The template and
  slkernel's [README][slkernel-readme] record that it is the default
  (the README: "since 2026-12-06"; `linux-next` before). No reason is
  recorded in either.
- **`libslinit-login-elogind` up front.** The template: anything that
  later wants libelogind "finds it already provided, instead of xbps
  pulling Void's libelogind by name".
- **No `init=` on a default install.** "an `init=/usr/bin/slinit`
  there would outlast a switch of that group to `runit-void`"
  ([CHANGELOG, 2.12.0][inst-changelog]).
- **`pam_slinit.so`, and in C.** slpam's README: it exists "so a system
  can log users in without `pam_elogind.so`", and it is written in C
  against `libdbus-1` "because it is `dlopen`ed into privileged
  processes that fork" ([README][slpam-readme]).
- **The mirror ahead of Void.** The comment on `writeTargetRepos`
  records the version skew that a Void-only configuration caused
  ([`controller.go`][inst-controller]); a finding tells it in full:
  [the mirror could vanish from an install](../findings/slinstaller-mirror-silently-dropped.md).
- **Images from xbps packages only.** sldist's README states the rule
  and its consequence, "The build host needs `xbps` and nothing else"
  ([README][dist-readme]). It gives no further reason.
- **`chrony`, `cronie`, `qemu-ga`, `dbus` in the base.** For `dbus`,
  the `slinit-services` template says logind needs the bus. For the
  other three no reason is recorded in the templates read.

## What was tried and rejected

Little is recorded publicly, and what is recorded lives in other
documents; it is linked, not restated.

- **Void's `base-system` with runit kept as a fallback.** Tried, failed
  at install; see
  [boots slinit](../requirements/slinstaller-installed-system-boots-slinit.md#who-needs-it-and-why).
  Since then `runit-void` can be installed beside `slinit-services`
  through the "init" alternatives group, and slinit stays the default
  (the comment in the [`slinit-services` template][tpl-services]).
- **The elogind package.** See
  [dropping elogind](../plans/slpam-dropping-the-elogind-package.md)
  and [login without elogind](../requirements/slpam-login-without-elogind.md).
- **`linux-next` as the default kernel.** It was the default before
  revision 8 of `sunlight-base` (the template's comment). Why it was
  replaced is not recorded.

Nothing else was found on record: no rejected package set, edition or
image layout.

## How it was verified

By reading, on 2026-12-24 (UTC):

- **Templates**, each fetched at slpkgs `362e7f2fbaea` (the tip of
  `next` by `git ls-remote` when read; `0a8f65ab16ec` followed it the
  same evening and corrects the comment of the `sunlight-base`
  template, which said `runit-void` "cannot stay alongside" and named
  `slinit-services` as the only addition) with
  `gh api "repos/sunlightlinux/slpkgs/contents/srcpkgs/<pkg>/template?ref=<sha>"`:
  `sunlight-base`, `base-system`, `slinit-services`, `slinit`, `slpam`,
  `pam-base` (and its `files/system-login`), `linux-base`,
  `linux-next-full`, `xbps`, `slxbps`. The comparison with
  `base-system` is `diff` of the two sorted `depends` lists.
- **slinstaller** at tag `v2.12.0`: `git show v2.12.0:<file>` for the
  files linked above.
- **slpam** README at `v1.16.0` (at `v1.17.2` on 2026-12-27, see the
  end of this section), **slxbps** README at `v1.54.0`,
  **slkernel** README at `5d64fdd`, **slpkgs** README at `7b445e3`
  (both `main`).
- **sldist** at `0ea77f3` (`main`; the repository has no tags): the
  four definitions, `pkg/build/iso.go`, and

  ```
  $ go build -o sldist ./cmd/sldist && ./sldist check images/*
  ok images/container-base: oci container-base-2026.12.0-x86_64, 21 packages
  ok images/live-kde-minimal: iso live-kde-minimal-2026.12.2-x86_64, 47 packages
  ok images/live-minimal: iso live-minimal-2026.12.2-x86_64, 10 packages
  ok images/wsl-base: wsl wsl-base-2026.12.0-x86_64, 31 packages
  ```

Not done:

- No package was installed, no image built, nothing booted. `check`
  validates a definition; it does not resolve packages.
- The mirror was not queried: whether it carries these versions is the
  subject of
  [mirror not behind next](../requirements/slpkgs-mirror-not-behind-next.md).
- The dependency closure of the base was not computed, so "what is
  installed" is known here only one level deep. (On 2026-12-27 it was
  followed for the login path only, below.)
- Which sldist commit built the published images, and which slinstaller
  version they carry, was not established.

  > **Update 2026-12-24.** The second half can be read: by
  > the manifests beside the two images on the mirror (`https://repo-default.ionutnechita.ro/iso/`, version 2026.12.2, built 2026-12-19),
  > both carry `slinstaller` 2.12.0_1, `slinit` 4.22.0_1,
  > `sunlight-base` 0.1_8 and `linux-next-full` 7.3.0_17. So a medium
  > of that version boots the `nf14` kernel and slinit 4.22.0, while
  > what it installs comes from the mirror at install time. The
  > manifest does not name the sldist commit; see
  > [the sldist spec](../specs/sldist-image-builder.md).

The login path, on 2026-12-27 (UTC), again by reading:

- `git fetch` of slpkgs `next`, then `git show 55db179:srcpkgs/<pkg>/template`
  for the eight packages named under "elogind", `shadow` and `pam`, and
  `pam-base`'s `files/system-login`; `grep -w elogind` on the eight
  finds comments, `conflicts` lines and the name
  `libslinit-login-elogind`, no dependency on `elogind`.
- `defaultPackages` in slinstaller v2.12.0 (still its newest tag) and
  the `packages` of the four sldist definitions at `7e2f141`.
- The mirror's index, `current/x86_64-repodata`, fetched at 12:15 UTC
  (14939 packages): `run_depends` followed from `sunlight-base` by a
  script, taking a provider where a name is only provided.

## What changed in this page

Kept from 2026-12-27, for the login path only; earlier changes are in
the dated notes.

| Statement | Was | Now | Since |
|---|---|---|---|
| slpam, README and template | v1.16.0; 1.16.0 revision 1 | v1.17.2; 1.17.2 revision 1, same `depends` | slpkgs `73e5448`, 2026-12-27 |
| What brings `pam-base` into the base | "was not traced" | `shadow`, then `pam` | traced 2026-12-27; not a change in the packages |
| elogind in the base's closure | not a statement about the whole closure | neither `elogind` nor `libelogind`, by the mirror's index | measured 2026-12-27 |

[tpl-base]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/sunlight-base/template
[tpl-void-base]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/base-system/template
[tpl-kernel]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/template
[tpl-services]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/slinit-services/template
[tpl-slinit]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/slinit/template
[tpl-slpam]: https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/slpam/template
[tpl-pam-login]: https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/pam-base/files/system-login
[tpl-shadow]: https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/shadow/template
[tpl-pam]: https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/pam/template
[tpl-xbps]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/xbps/template
[tpl-slxbps]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/slxbps/template
[slpkgs-readme]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/README.md
[inst-main]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/cmd/slinstaller/main.go
[inst-edition]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/config/edition.go
[inst-controller]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/controller/controller.go
[inst-config]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/config.md
[inst-packaging]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/packaging.md
[inst-changelog]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md
[slpam-readme]: https://github.com/sunlightlinux/slpam/blob/v1.17.2/README.md
[slxbps-readme]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/README.md
[slkernel-readme]: https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md
[dist-images]: https://github.com/sunlightlinux/sldist/tree/0ea77f32c09cc491ff5c80aa5c0830123736371b/images
[dist-iso]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/iso.go
[dist-readme]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/README.md
