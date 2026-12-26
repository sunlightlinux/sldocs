# sldist: images built from YAML definitions

**Status:** implemented (as read at sldist `0ea77f3`, 2026-12-24; the
repository has no tags). Read from the code and its tests. No image was
built or booted for this document, and the test suite was not run.

> **Update 2026-12-26.** sldist `main` is at `7e2f141`, two commits
> on: one adds a "Published images" section to the README, the other
> puts `-keys` in the usage text. `git diff 0ea77f3 main --stat` lists
> `README.md` and `cmd/sldist/main.go` only, so what this document
> says of definitions, the build and the images is unaffected. Three
> statements have a note of this date: the usage text, the commit
> status, and slinstaller's packaging guide.

sldist turns one `image.yaml` into one image: a UEFI live ISO, a
container image as an OCI archive, or a WSL distribution. The schema
and its refusals are unit-tested. The steps that need root and xbps
(installing the root, dracut, squashfs, GRUB, xorriso) are covered by
no automated check in the repository; they are exercised only by real
builds, which the repository does not record.

## Scope

Covers: what `sldist check` and `sldist build` accept, the `image.yaml`
schema as the code validates it, the build steps in the order the code
runs them, the files a build writes, what is guaranteed and what checks
each guarantee, how the live images relate to slinstaller, and what is
published on the mirror.

Does not cover:

- The package lists of the four definitions as a table. That is in
  [config/distribution-base-system.md](../config/distribution-base-system.md#the-images);
  this document adds only what that table does not have.
- What slinstaller does once it runs on a live medium:
  [specs/slinstaller-install-pipeline.md](slinstaller-install-pipeline.md).
- How packages reach the mirror, and the build machines.
- The contents of each overlay file. The files are short and carry
  their own comments: [`overlays/`][overlays].

All paths below are in sldist at
`0ea77f32c09cc491ff5c80aa5c0830123736371b` (`main` on 2026-12-24).

## The specification

### Commands and flags

Three sources say what the binary accepts. They do not agree.

| | Usage text (`const usage`) | Code ([`cmd/sldist/main.go`][main]) | README |
|---|---|---|---|
| `check [image-dir...]` | yes | yes; no flags | yes |
| `build ... image-dir` | yes | yes; exactly one directory | yes |
| `version` | yes | also `--version` | `version` |
| `help` | no | `help`, `-h`, `--help` | `help` |
| `build -work dir` | yes | default `work` | yes |
| `build -out dir` | yes | default `out` | yes |
| `build -repo url` | yes, repeatable | repeatable; an http(s) URL or an absolute path | yes |
| `build -keys dir` | **no** | default `/var/db/xbps/keys` | yes |

The differences: `-keys` is defined in the code and documented in the
README, and is missing from the usage text and from the package
comment at the top of `main.go`. `help` is accepted and is not in the
usage text it prints. `sldist build -h` prints Go's own flag listing,
which does show `-keys`, and exits 2. All of this was observed on a
binary built from `0ea77f3` (`go build ./cmd/sldist`, Go 1.27.5).

> **Update 2026-12-26.** `-keys` is in both now. At `7e2f141` the
> usage text and the package comment read `sldist build [-work dir]
> [-out dir] [-keys dir] [-repo url]... image-dir`
> (`git show main:cmd/sldist/main.go`, lines 4 and 29), so the table's
> **no** is of `0ea77f3`. What is left of "they do not agree" is
> `help`, accepted and not in the usage text.

Exit codes: 0 on success, 1 when a definition does not load or a build
fails, 2 for a usage error.

`check` with no arguments loads every `images/*/image.yaml` under the
current directory, and prints one line per good definition:

```
$ ./sldist check
ok images/container-base: oci container-base-2026.12.0-x86_64, 21 packages
ok images/live-kde-minimal: iso live-kde-minimal-2026.12.2-x86_64, 47 packages
ok images/live-minimal: iso live-minimal-2026.12.2-x86_64, 10 packages
ok images/wsl-base: wsl wsl-base-2026.12.0-x86_64, 31 packages
```

`check` reads the file and stats the overlay directories. It uses no
network and no xbps. It therefore does not establish that a package
exists, that a service named under `services` exists, that an overlay's
symlinks resolve, or that an ISO definition brings a kernel and dracut.
Each of those fails later, during `build`.

`build` refuses to start unless it runs as root (effective uid 0) and
finds `xbps-install`, `xbps-query` and `chroot` on `PATH`
([`pkg/build/build.go`][build], `Build`).

### image.yaml

Decoded by [`pkg/image/image.go`][image] with `gopkg.in/yaml.v3` and
`KnownFields(true)`. A key the struct does not have is an error. So is
a second YAML document in the file, and an empty file. `Validate`
collects every problem it finds and reports them together.

| Key | Required | Rule the code enforces |
|---|---|---|
| `name` | yes | `[a-z0-9][a-z0-9-]*` |
| `description` | yes | not blank |
| `type` | yes | `iso`, `oci` or `wsl` |
| `version` | yes | `[0-9A-Za-z][0-9A-Za-z._+-]*`; for `oci` also a valid tag (no `+`, at most 128 characters) |
| `arch` | yes | `x86_64` only |
| `repos` | yes, not empty | each an `http://` or `https://` URL or an absolute path |
| `packages` | yes, not empty | each `[A-Za-z0-9][A-Za-z0-9._+-]*` |
| `noextract` | no | each an absolute path pattern, optionally after `!`; one line |
| `services` | no | each `[A-Za-z0-9][A-Za-z0-9._@-]*`; refused for `oci` |
| `hostname` | no | as `name`; refused for `oci` and `wsl` |
| `overlays` | no | each a non-empty relative path; `Load` requires each to be a directory |
| `users[]` | no | `name` (a login name, not `root`, not repeated), `password` (`empty` or `locked`, required), optional `fullname` (no `:`, `,` or newline), `groups`, `shell` (absolute; `/bin/bash` when absent) |
| `plasma.dark` | no | boolean; `plasma` is refused for `oci` and `wsl` |
| `iso` | for `iso` only | `label` (`[A-Z0-9_]{1,32}`), optional `cmdline`, `entries` (not empty): `title`, `console` (`vga` or `serial`), optional `args` |
| `oci` | for `oci` only | `repository` (lower-case path, no registry or tag), `entrypoint` and/or `cmd`, optional `env` (`NAME=value`), `workdir` (absolute), `user` (name or `uid[:gid]`), `labels` |
| `wsl` | for `wsl` only | `name` (at most 64 of letters, digits, `. _ -`), optional `oobe` (a path under `/usr/lib/wsl/` or `/usr/libexec/wsl/`), optional `boot` (one line) |

A section of another type (`oci` in an `iso` image, and so on) is an
error. A password hash is not accepted for a user: the comment in the
struct gives the reason, "A live medium has no secret to put here".

Overlay paths are relative to the image's own directory, which is how
the four definitions share the trees under `overlays/`
(`../../overlays/live-console`).

### The build, in the order the code runs it

Common to all three types ([`build.go`][build], [`rootfs.go`][rootfs]):

1. **Directories.** `<work>/<name>/rootfs` and `<work>/<name>/tools`
   are deleted and recreated; `<work>/cache`, the xbps package cache,
   is kept between builds. The delete is refused when
   `/proc/self/mountinfo` shows anything mounted at or under the
   directory ([`mount.go`][mount], `removeAll`).
2. **noextract.** The patterns are written to the empty root as
   `/etc/xbps.d/20-sldist-noextract.conf` before anything is installed,
   so they apply to the build and stay in the image for later installs.
3. **Keys.** Every `*.plist` in the `-keys` directory is copied to the
   root's `/var/db/xbps/keys`. No key there is an error.
4. **Packages.**
   `xbps-install -S -y -i -r <root> -c <cache> -R <repo>... <packages>`
   with `XBPS_ARCH=<arch>` in the environment. The repositories are the
   `-repo` ones first, then the definition's, in order.
5. **Overlays**, in order, a later one over an earlier one. Regular
   files, directories and symlinks only; modes are kept and everything
   becomes `root:root`. Then every absolute symlink in an overlay must
   lead to a file in the root, or the build stops.
6. **sudoers.** Files directly in `/etc/sudoers.d` are set to mode 0440.
7. **Plasma dark** (when `plasma.dark`): `/etc/xdg/kdeglobals` built
   from the image's own `BreezeDark.colors`, and GTK 3 and 4
   `settings.ini`. A file an overlay already put there is kept
   ([`plasma.go`][plasma]).
8. **Users.** `chroot <root> useradd -m -s <shell> ...`, then
   `passwd -d` for `password: empty`.
9. **Services.** A symlink in `/etc/slinit.d/boot.d` to the service in
   `/etc/slinit.d` or `/usr/lib/slinit.d`. A service in neither is an
   error.
10. **Hostname**, when set. Then, for every type: an empty
    `/etc/machine-id` (mode 0444), root's password locked in
    `/etc/shadow`, and `/var/cache/xbps` removed.
11. **Package list.** `xbps-query -r <root> -l`, parsed for the
    manifest. The build time is taken here (UTC, to the second).

Then by type.

**iso** ([`iso.go`][iso]):

1. The kernel is the newest directory of `/usr/lib/modules` that has a
   `/boot/vmlinuz-<version>` beside it. None is an error.
2. dracut runs in the root (with `/dev`, `/proc` and `/sys` bound in):
   `--no-hostonly --no-hostonly-cmdline --add dmsquash-live`, a fixed
   list of 20 storage, bus and filesystem drivers (`liveDrivers`), and
   `--kver`. The packages' own `/boot/initramfs-*.img` are then deleted
   from the root.
3. A second root, the tools root, is installed the same way (steps 3
   and 4 above) with nine packages (`toolPackages`): `base-files`,
   `dash`, `coreutils`, `libgcc`, `squashfs-tools`, `xorriso`, `mtools`,
   `dosfstools`, `grub-x86_64-efi`.
4. Inside the tools root, with the image root bound read-only:
   `mksquashfs` with zstd to `LiveOS/squashfs.img`;
   `grub-mkstandalone --format=x86_64-efi` to `EFI/BOOT/BOOTX64.EFI`,
   with an embedded configuration that finds the medium by its volume
   label and loads `/boot/grub/grub.cfg` from it; a FAT image
   `EFI/efiboot.img` (label `SLBOOT`, the size of the EFI binary
   rounded down to a MiB, plus 4 MiB) holding that binary; and
   `xorriso -as mkisofs -volid <label> -e EFI/efiboot.img
   -no-emul-boot -isohybrid-gpt-basdat`.

The ISO therefore holds `boot/vmlinuz`, `boot/initramfs-live.img`,
`boot/grub/grub.cfg`, `EFI/BOOT/BOOTX64.EFI`, `EFI/efiboot.img` and
`LiveOS/squashfs.img`. `grub.cfg` has a 10 second timeout, the first
entry as default, and input and output on both the serial port (unit
0, 115200) and the console. Each entry's command line is
`root=live:CDLABEL=<label> rd.live.image rd.live.dir=LiveOS
rd.live.squashimg=squashfs.img rd.overlay=1`, the two `console=`
arguments with the entry's own console last, then `iso.cmdline`, then
the entry's `args`.

**oci** ([`oci.go`][oci]): the root is packed by sldist itself as one
gzip'd tar layer (entries in lexical order, numeric owners, hard links
kept, extended attributes kept except `security.selinux`,
`security.ima` and `security.evm`, sockets skipped). The archive is an
OCI image layout in a tar: `oci-layout`, `index.json`, the three blobs,
and a docker-style `manifest.json`. The image is named
`<oci.repository>:<version>`. `PATH` is added to the environment when
the definition sets none. The image carries four
`org.opencontainers.image.*` labels (title, description, version,
created), which the definition's `labels` override.

**wsl** ([`wsl.go`][wsl]): sldist writes `/etc/wsl-distribution.conf`
(always) and `/etc/wsl.conf` (when `wsl.boot` is set), and stops if a
package or an overlay already brought either. `/etc/resolv.conf` is
removed. The root is refused when it holds a kernel, an initramfs or
modules, when `/bin/sh` is not an executable file, or when the `oobe`
program, or the first word of `boot` when that is an absolute path, is
not one. The root is then packed
by the same writer as an OCI layer and named `.wsl`.

### What a build writes

In `-out`, with `<stem>` = `<name>-<version>-<arch>`:

| File | Content |
|---|---|
| `<stem>.iso`, `<stem>.oci.tar` or `<stem>.wsl` | the image; its path is the one line `build` prints on stdout |
| `<stem>.manifest.json` | `name`, `version`, `arch`, `type`, `kernel` (iso), `ref` (oci), `built`, `repos`, `noextract`, `packages` (name and version of every installed package) |
| `<image file>.sha256` | one line in `sha256sum`'s format |

The manifest's `repos` is the definition's list. A repository given
with `-repo` is searched first and is not recorded, so the manifest of
such a build does not say where its packages came from.

### What is guaranteed, and what checks it

The unit tests (35 `Test` functions, counted with `go test -list`; no
fuzz targets) need neither root nor xbps. They were not run for this
document. The [`Jenkinsfile`][jenkinsfile] runs gofmt, `go vet`, a
static build, `go test -race`, `sldist check` and shellcheck on the
overlays' scripts, and builds no image: its header says the agents run
unprivileged so that a branch never runs its own code as root.

| Guarantee | Where in the code | Checked by |
|---|---|---|
| An unknown key, a second document or a bad value is refused | `image.Parse`, `Validate` | `TestParseRefuses` (25 cases: 24 refusals, and one that a bare `2026.12` stays a string), `TestParseTwoDocuments`, and the OCI, WSL and noextract counterparts |
| The four shipped definitions load | | `TestShippedImages`; `sldist check` in Jenkins |
| Only the named repositories are used | `-i` and `-r` on `xbps-install` | nothing automated; see below |
| Packages are verified against the keys the operator named | keys copied from `-keys` | nothing automated |
| UEFI boot only | the xorriso arguments name one boot image, the EFI one | nothing automated; `TestGrubConfig` checks the text of `grub.cfg` only |
| Root cannot log in with a password | `lockRoot` | `TestLockRoot` |
| A work directory with a leftover mount is not deleted | `removeAll` | `TestRemoveAllRefusesMounts` |
| A misspelt service or a dangling overlay symlink stops the build | `enableService`, `checkLinks` | `TestEnableService`, `TestCheckLinks` |
| The layer keeps links, owners and xattrs, and not the host's SELinux label | `writeLayer` | `TestWriteLayer` |
| The archive's digests and names are consistent | `writeOCIArchive` | `TestWriteOCIArchive`, which reads the tar back in Go |
| A WSL root with a kernel or without its programs is refused | `checkWSLRoot` | `TestPrepareWSLRefuses` (`TestBuildWSLArchive` builds from a good root and reads the archive) |

On the repository guarantee: xbps-install's manual says of `-i`,
"Ignore repositories defined in configuration files. Only repositories
specified in the command line via --repository will be used"
([xbps-install.1][xbps-man], read 2026-12-24). `installRoot` passes it
on every install, and no other code path installs packages. No test
runs `installRoot`.

Two limits on the evidence:

- `TestCopyOverlay` skips its assertions about content, mode and
  symlinks unless it runs as root, and the Jenkins agents do not. The
  overlay copy is therefore checked only where someone runs the tests
  as root.
- For commit status, `94786fb` (2026-12-19) has
  `continuous-integration/jenkins/branch: success`, dated 2026-12-20.
  `0ea77f3` had no status when read; the two commits after `94786fb`
  change only the README.

  > **Update 2026-12-26.** `7e2f141` has
  > `continuous-integration/jenkins/branch: success`, dated 2026-12-25
  > (`gh api repos/sunlightlinux/sldist/commits/7e2f141/status`).

**Reproducibility is not provided.** The manifest and the OCI
configuration carry the wall-clock build time, nothing in the code
reads `SOURCE_DATE_EPOCH` or fixes file times, and the four definitions
name packages without versions, so a build takes whatever the
repositories hold that day. This is read from the code; two builds
were not compared.

### The four definitions

The table of types, versions, package counts, services and users is in
[config/distribution-base-system.md](../config/distribution-base-system.md#the-images).
What it does not have:

| Image | Overlays | Type section |
|---|---|---|
| [`live-minimal`][img-min] | `live-console` | label `SUNLIGHT`; `fbcon=nodefer`; four entries: install on VGA (`sldist.installer=tty1`), install on serial (`sldist.installer=ttyS0`), and a shell without the installer on each |
| [`live-kde-minimal`][img-kde] | `live-console`, `live-kde` | label `SUNLIGHT_KDE`; `fbcon=nodefer`; two entries (VGA, serial); `plasma.dark` |
| [`container-base`][img-oci] | `container` | `sunlightlinux/container-base`, `cmd: [/bin/bash]`, `LANG=C.UTF-8`; `noextract` of man, info, doc and locale |
| [`wsl-base`][img-wsl] | `container`, `wsl` | name `SunlightLinux`, `oobe` and `boot` programs from the `wsl` overlay; `noextract` of locale, doc, info and the udev hwdb |

What the overlays do, from their files:

- `live-console`: a `getty` service in `/etc/slinit.d` that logs root
  in without a password, and a `profile.d` script that starts
  `slinstaller` once, on the terminal the kernel command line names
  with `sldist.installer=`.
- `live-kde`: SDDM logs the user `live` into Plasma, a launcher runs
  `sudo slinstaller` in Konsole, `live` has passwordless sudo, no
  screen lock and no automatic suspend, no login prompt on the virtual
  consoles, links that turn on PipeWire's ALSA and PulseAudio
  configuration, and a `dhcpcd` service of type `internal` that shadows the
  package's, since NetworkManager runs the network.
- `container`: one xbps.d file naming the Sunlight mirror.
- `wsl`: a `boot` service that starts the journal and what is in
  `/etc/slinit.d/boot.d`, an empty `filesystems` service, sudo for
  `wheel`, the first-run program that creates uid 1000, and a boot
  script that starts `slinit -m` beside WSL's init.

### Relation to slinstaller

Both live definitions list the `slinstaller` package. Against
slinstaller's [doc/packaging.md at v2.12.0][inst-packaging]:

| packaging.md | On a sldist live image |
|---|---|
| 1: the binary | from the package, not a hand build |
| 2: tools, "Always" | `parted`, `openssl` and `ca-certificates` are listed in the definitions; `util-linux`, `dosfstools`, `e2fsprogs`, `xbps`, `coreutils` and `eudev` are not, and are in both published manifests (below), so they arrive as dependencies |
| 2: per layout | `cryptsetup`, `lvm2`, `mdadm` listed; `btrfs-progs`, `xfsprogs`, `f2fs-tools` present in the manifests; `ntfs-3g`, `kexec-tools`, `squashfs-tools`, `zstd` and `curl` are in neither manifest |
| 3: xbps keys at `/var/db/xbps/keys` | whatever the build host's `-keys` directory held |
| 3a: a local repository at `/usr/share/slinstaller/repo` | not made: nothing in sldist creates it |
| 5: UEFI only | yes |
| 6: autostart, a shell after exit | the `profile.d` script; in KDE, the launcher |

`live-kde-minimal` carries slinstaller's Minimal KDE edition so that
"the live medium is what an install gives" (the definition's comment).
Compared by script on 2026-12-24: the 36 packages of `kde-minimal` in
[`pkg/config/edition.go` at v2.12.0][inst-edition] are all in the
definition, which adds `NetworkManager` and the ten base and installer
packages. Nothing in either repository keeps the two lists in step.

### What is published

`https://repo-default.ionutnechita.ro/iso/` listed six files on
2026-12-24. Only the listing, the two manifests and the two checksum
files were read; no image was downloaded, so no checksum was verified.

| File | Size (bytes) | Last-Modified (UTC) |
|---|---|---|
| `live-minimal-2026.12.2-x86_64.iso` | 1266755584 | 2026-12-19 20:15:43 |
| `live-kde-minimal-2026.12.2-x86_64.iso` | 2303326208 | 2026-12-19 20:15:36 |
| the `.iso.sha256` and `.manifest.json` of each | | 2026-12-19 20:15:43 (20:15:44 for `live-minimal`'s `.iso.sha256`) |

From the two manifests:

| | `live-minimal` | `live-kde-minimal` |
|---|---|---|
| `built` | 2026-12-19T19:42:27Z | 2026-12-19T19:44:00Z |
| `kernel` | `7.3.0-lowlatency-sunlight-nf14` | the same |
| packages | 169 | 800 |
| `slinstaller` | 2.12.0_1 | 2.12.0_1 |
| `slinit` | 4.22.0_1 | 4.22.0_1 |
| `linux-next-full` | 7.3.0_17 | 7.3.0_17 |

The manifests have exactly the fields of sldist's `Manifest` struct,
and the names and versions are those of the two definitions. The
commit that set version 2026.12.2 (`94786fb`) is dated 19:41:49 UTC the
same day, 38 seconds before the first `built` time. That is consistent
with sldist having built them; the manifest does not name the tool or
its commit.

No `.oci.tar` or `.wsl` file is in that directory.

## Deliberate divergences

- **From slinstaller's packaging guide: no local repository on the
  medium.** Section 3a describes `/usr/share/slinstaller/repo` for
  offline installs and as a first source. A sldist medium has none, so
  an install from it is the guide's "Online" mode. No reason is
  recorded in sldist. The same section says Sunlight's ISO build
  script "is not in a public repository" and does not mention sldist,
  which is public.
- **From Void's `base-container`.** `container-base` lists the
  dependencies one by one "without runit-void (and the locales and nvi
  it also brings)" (the definition's comment).
- **From podman or buildah for the container image.** sldist writes the
  layer and the archive itself. The README gives the rule this follows
  from: "The build host needs `xbps` and nothing else."
- **From an installed system, on WSL.** WSL's init is PID 1; slinit
  runs beside it, and the overlay's `boot` replaces slinit-services'
  so that nothing WSL has already done (mounts, udev, network,
  consoles) is started again (the overlay's comments).
- **From an installed Minimal KDE system, on the live medium.**
  Passwordless autologin and sudo for `live`, no lock and no suspend:
  the `powerdevilrc` comment records that Plasma's default suspended
  the machine in the middle of an unattended install.
- **No BIOS boot.** The README: "UEFI only, like Sunlight";
  packaging.md section 5 says why the installer needs it.

  > **Update 2026-12-26.** True of the guide at the tags; on
  > slinstaller's `main` (`f2121f6`, not in a release) section 3a now
  > reads "Sunlight's ISO build is public since 2026-12-12: it is
  > sldist", and says that an install from its images "takes these
  > packages from the mirror and needs the network". The open question
  > below, whether the guide should describe sldist, is answered there
  > the same way.

## Open questions

About responsibility:

- **Who builds and tests an image, and where is it recorded?** Jenkins
  builds none by design. The README names the manual tests (boot the
  ISO in QEMU with OVMF, load the archive with podman, install the
  `.wsl` with WSL). The repository holds no script for them and no
  record of a run.
- **Which commit built a published image?** The repository has no tags
  and no releases, the manifest does not name the builder, and the
  version is a string edited by hand in the definition.
- **Whose are the two package lists for Minimal KDE?** slinstaller's
  and sldist's are equal today by hand.
- **Should slinstaller's packaging guide describe sldist?** It still
  describes a private script and a local repository that sldist does
  not make.

About the implementation:

- **No disk image type.** `type` is `iso`, `oci` or `wsl`; a cloud
  image is discussed in
  [plans/distribution-cloud-guest-and-host.md](../plans/distribution-cloud-guest-and-host.md).
- **`wsl-base` on Windows.** The README gives the commands. Nothing in
  the repository records that the image was installed under WSL, and
  it was not tried for this document.
- **`container-base` in a runtime.** The tests read the archive back in
  Go. Nothing automated loads it with podman, skopeo or docker, and it
  was not tried for this document. Whether it is published in a
  registry was not established (listing the organization's packages
  needs a token scope this reading did not have).
- **Secure Boot.** The code has no signing step and no shim. Whether a
  medium boots with Secure Boot enabled was not tested.
- **`-repo` is not in the manifest**, and `-keys` is not in the usage
  text (both described above).
- **Reproducible builds**: not provided, and not stated as a goal or a
  non-goal anywhere in the repository.
- **Other architectures.** `Validate` accepts `x86_64` only, while
  `goArch` in `oci.go` already maps `aarch64`.
- **The claim "The host's own repository configuration is ignored"**
  rests on xbps's `-i` and `-r`. It was not measured here, for example
  by building on a host whose xbps.d names another repository.

  > **Update 2026-12-26.** The `-keys` half is closed (note under
  > "Commands and flags"); the `-repo` half stands. The README's new
  > section says of the published images what this document did not:
  > "the images are not signed", and the checksum file "shows a damaged
  > download, not a replaced one".

[main]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/cmd/sldist/main.go
[image]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/image/image.go
[build]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/build.go
[rootfs]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/rootfs.go
[mount]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/mount.go
[plasma]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/plasma.go
[iso]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/iso.go
[oci]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/oci.go
[wsl]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/pkg/build/wsl.go
[jenkinsfile]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/Jenkinsfile
[overlays]: https://github.com/sunlightlinux/sldist/tree/0ea77f32c09cc491ff5c80aa5c0830123736371b/overlays
[img-min]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/live-minimal/image.yaml
[img-kde]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/live-kde-minimal/image.yaml
[img-oci]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/container-base/image.yaml
[img-wsl]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/wsl-base/image.yaml
[inst-packaging]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/packaging.md
[inst-edition]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/config/edition.go
[xbps-man]: https://github.com/void-linux/xbps/blob/b8345365a4614c0d343089a37c03b3249723a6f8/bin/xbps-install/xbps-install.1
