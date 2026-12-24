# slinstaller's install pipeline

**Status:** implemented (as read at v2.3.1; the stage list is unchanged
at v2.6.0, which adds a refusal of bad `services:` names before the
wipe in 2.4.0 and a hostonly initramfs in 2.6.0, not described here).

The stages, their order and the safety gates below are what the code
does and what its tests check. What happens past the mount (bootloader,
first boot) is tested automatically only with recorded commands and in
a user namespace; the result is booted in manual VM and bare-metal
installs, which are not recorded per release; see
[requirements/slinstaller-installed-system-boots-slinit.md](../requirements/slinstaller-installed-system-boots-slinit.md).

> **Update 2026-12-02.** re-read at v2.9.0. `allStages()` is unchanged
> from v2.6.0 (`diff` of the function between the two tags), as are
> `defaultPackages` and the four directories `bootsSlinit` looks in, and
> `system.IsSlinitSystem` still looks only in `/usr/lib/slinit.d` (the
> second open question stands). Not described here, per slinstaller's
> CHANGELOG: 2.7.0 builds the generic initramfs without graphics drivers
> and gives the layouts slinstaller writes a 1G ESP; 2.8.0 adds
> `networkManager`, which sets the target up on NetworkManager instead
> of dhcpcd, so the `network` row below is the default case only; 2.9.0
> adds `edition`, which can install more than the default package set.

> **Update 2026-12-24.** Re-read at v2.12.0 (2026-12-19), the newest
> tag. `allStages()` has one stage more, `verify` (see the note under
> the stage table). The rest of what the note above lists reads at
> v2.12.0 as this document states it: `defaultPackages`, the four
> directories of `bootsSlinit`, `system.IsSlinitSystem` looking only in
> `/usr/lib/slinit.d` (`pkg/system/system.go`), and the resume rule
> (`resumeFirst = 4`, `base-install`, in `pkg/controller/controller.go`).
> All three open questions stand; for the third, the jobs of
> `.github/workflows/tests.yml` on slinstaller's `main` at `d9d1c23`
> are `unit`, `fuzz`, `govulncheck`, `dry-run`, `loop` and `triage`,
> and none boots an installed disk.
>
> Not described here, per slinstaller's
> [CHANGELOG at v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md):
>
> - 2.11.0: the interactive installers refuse a guessable password or
>   LUKS passphrase, and encrypt the swap partition beside an encrypted
>   root (a config file that leaves it plain installs as before, with a
>   warning in the plan); `image-sha256` and `disk-image-sha256` check an
>   image before it is used; the `--edition` flag names the edition as
>   the config's `edition` does (`minimal-server`, `server`,
>   `kde-minimal` in `pkg/config/edition.go`), and the dry run prints
>   the edition and the package set after the partition commands.
> - 2.11.1: the daily update the installer sets up, and its
>   `systemUpgrade` step, no longer replace slxbps with the C xbps when
>   slxbps has no newer version.
> - 2.12.0: the wheel group's sudoers rule is written as
>   `/etc/sudoers.d/00-wheel`.

## Scope

Covers: the order of the install stages, which of them can be resumed
or stopped at, the gates that stand between a config and a wiped disk,
and the decisions that make the target a Sunlight system (slinit as
init, the mirror in its xbps.d).

Does not cover, and links instead to slinstaller's own documents:

- the config format, field by field, and the validation rules:
  [doc/config.md, "The format" and "Validation rules"](https://github.com/sunlightlinux/slinstaller/blob/v2.4.0/doc/config.md#the-format),
  and the keys beyond clr-installer's format in
  ["Beyond clr-installer's format"](https://github.com/sunlightlinux/slinstaller/blob/v2.4.0/doc/config.md#beyond-clr-installers-format);
- the package structure and the front-end/core boundary:
  [doc/architecture.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/architecture.md);
- what is ported from clr-installer, package by package:
  [doc/port-status.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/port-status.md);
- what the live ISO must carry:
  [doc/packaging.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md);
- kernel command-line profiles:
  [doc/config.md, "Kernel settings"](https://github.com/sunlightlinux/slinstaller/blob/v2.4.0/doc/config.md#kernel-settings).

> **Update 2026-12-05.** the three config links above pointed at
> sections of the README at v2.3.1. From v2.4.0 (`b1371a5`) the README
> is a landing page and those sections are in doc/config.md, where the
> links now go. Compared word by word between the two tags, "Validation
> rules" and "Kernel settings" are unchanged, "The config" (now "The
> format") differs in two relative links, and "Beyond clr-installer's
> format" gains the `services` key that 2.4.0 added.

> **Update 2026-12-24.** One more of slinstaller's own documents belongs
> in the list above. Since v2.11.0 the gates, what reaches a shell, how
> secrets are handled, how packages and images are verified, and what
> is not protected are written down in
> [doc/security.md](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/security.md)
> (its "Destructive scope" section is the installer's own account of
> the gates below). The section headings the three config links name
> are still in doc/config.md at v2.12.0 (`grep '^## '`); their text was
> not compared again.

slinstaller has no man page; `slinstaller --help` and the README are
the reference for flags.

## The specification

### One document, three producers, one consumer

Every install is driven by one config (YAML, clr-installer's schema).
Three front-ends produce it — a config file, the full-screen wizard,
the plain prompt flow for serial consoles — and `controller.Install`
consumes it. A front-end performs no install step. This boundary is
stated in doc/architecture.md and is what makes the interactive and
unattended paths the same path.

### Before any stage: the gates

In this order, in `cmd/slinstaller/main.go` and `config.Plan`:

1. **Load, Validate, Plan.** Validate refuses a config that would fail
   after the wipe or install an unbootable system. `skipValidationAll`
   (clr-installer's switch) turns Validate off, but since v2.2.0 the
   checks that keep the plan on the disks it names, and that keep
   config values out of shell and config-file syntax, live in `Plan`
   and in the file writers, which no switch skips (see the
   [finding](../findings/slinstaller-skipvalidationall-widened-destruction.md)).
2. **Dry run by default.** Without `--apply` the plan is printed and
   nothing is touched. The printed plan is the partition stage's
   command list, `controller.PartitionCommands`; a test checks the
   stage runs that list and nothing else. A dry run also says whether
   `--apply` would refuse.
3. **Preflight.** Tools present on the live system, disks exist and are
   not in use or shared with a disk outside the plan, the main
   repository and every Sunlight mirror reachable (one minute each),
   and the package set resolved by an `xbps-install` dry run against
   them. A failure here refuses before the wipe.

   > **Update 2026-12-05.** that sentence is too strong for the last
   > check. A package that does not resolve refuses; a dry run that
   > fails for another reason prints "could not check that the packages
   > resolve" and the install goes on, at v2.3.1 as at v2.10.2.
   > [`a4c7b0a`](https://github.com/sunlightlinux/slinstaller/commit/a4c7b0a),
   > released in v2.10.3 a few hours after this note first called it
   > unreleased, takes one such failure as resolved: xbps aborting only
   > on the free space of the scratch directory the dry run uses, which
   > the commit says every desktop install hit on the live medium.

   > **Update 2026-12-24.** Which runs get which check, as read at
   > v2.12.0 in `cmd/slinstaller/main.go`: the tool, repository, mirror
   > and package checks sit under `if through == ""`, so a run staged
   > with `--through` skips them (when it partitions, it checks the
   > partition stage's tools only). The package check is also skipped
   > under `skipValidationAll` and for an install from an image. The
   > disk checks run on every install, staged or not.
4. **Confirmation.** `--apply` needs root and the operator retypes the
   target disk path; the prompt shows size and model and defaults to
   Cancel.
5. **Re-check at the partition stage.** The disk listing the checks ran
   on is passed in (`Options.Confirmed`); the partition stage refuses a
   disk whose serial, WWN, model or size changed since the
   confirmation (v2.3.0,
   [19e0c1c](https://github.com/sunlightlinux/slinstaller/commit/19e0c1c3295099c4fa3e844035ebd9284d1a197f)).

### The stages

From `allStages()` in
[pkg/controller/controller.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/pkg/controller/controller.go);
names are the ones `--through` and `--resume-from` take.

| # | Stage | What it leaves behind | Resumable at |
|---|-------|-----------------------|--------------|
| 0 | `pre-install` | config's pre-install hooks run | no |
| 1 | `partition` | GPT + ESP via `parted`; LUKS, mdadm, LVM; `mkfs.*`/`mkswap` | no |
| 2 | `mount` | target mounted under `--root` (default `/mnt`), parent first; resume mark `/.slinstaller-in-progress` written | always re-run |
| 3 | `meta-fs` | `/proc`, `/sys`, `/dev` bound for chroot | always re-run |
| 4 | `base-install` | packages via `xbps-install` (or an image unpacked); mirror recorded in `/etc/xbps.d/10-sunlight.conf`; optional `system-upgrade` | yes |
| 5 | `fstab` | `/etc/fstab` by UUID, `/etc/crypttab` | yes |
| 6 | `swapfile` | swap file if `swapFileSize` | yes |
| 7 | `bootloader` | `grub-install` (EFI, registers the firmware entry) + `grub-mkconfig`; kernel command line incl. `init=` | yes |
| 8 | `first-boot` | hostname, machine-id, timezone, keymap, locale, accounts, slinit services | yes |
| 9 | `network` | `dhcpcd` configuration | yes |
| 10 | `save-config` | the effective config saved as the target's `/root/slinstaller.yaml` (mode 0600) | yes |
| 11 | `post-install` | config's post-install hooks run | yes |

After the last stage a full run unmounts the target (`finish`); a run
staged with `--through` leaves it mounted for inspection. After each
stage the config's `stage-hooks` for that stage run.

> **Update 2026-12-24.** the table is short by one stage since v2.11.0
> ([e9e7a80](https://github.com/sunlightlinux/slinstaller/commit/e9e7a80)).
> At [v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/controller/controller.go)
> `allStages()` ends with a thirteenth entry, `verify` (12), after
> `post-install`; the twelve above are unchanged in name and order. Per
> slinstaller's CHANGELOG (2.11.0), `verify` runs no command: it reads
> the boot chain back from the target (the loader on the ESP, the
> default GRUB entry, its kernel and initramfs, its `root=UUID=` against
> the fstab, its `init=`) and fails an install that could not boot.
> `--through` and `--resume-from` accept `verify`, and `stage-hooks`
> cannot follow it, so "after each stage" above holds for the first
> twelve only. The checks themselves were not read against the code for
> this update.

Control transitions:

- **Failure** in any stage: best-effort cleanup (the target's own
  `resolv.conf` put back, mounts released), then the error names the
  stage.
- **Stop** (`Options.Stop`, wired to Ctrl+C/SIGTERM in the text path):
  the running stage finishes — a half-run `mkfs` or `xbps` leaves worse
  than one allowed to finish — then cleanup, and the error says which
  stage it can resume from. Since v2.3.0 a shrink's `resize2fs`,
  `ntfsresize`, btrfs resize and `sfdisk` run under `setsid -w`, so a
  terminal Ctrl+C does not kill them mid-move
  ([4fa002a](https://github.com/sunlightlinux/slinstaller/commit/4fa002a9154455af4fbf42fb4d2d10ac5b6a6844)).
- **Resume** (`--resume`, `--resume-from <stage>`): needs the mark
  written at `mount`; runs `mount` and `meta-fs` again, then continues
  from the named stage. `partition` and earlier are never resumed.

### The two decisions that make it Sunlight

- **slinit as PID 1.** The default package set is
  `sunlight-base,grub-x86_64-efi,slpam` (`defaultPackages` in
  `cmd/slinstaller/main.go`). The bootloader stage appends
  `init=/usr/bin/slinit` when the target has a regular
  `/usr/bin/slinit` **and** a slinit `boot` service in one of
  `usr/lib/slinit.d`, `etc/slinit.d`, `lib/slinit.d`,
  `usr/local/lib/slinit.d` (`bootsSlinit`), unless the config lists
  that argument under `kernel-arguments: remove` or adds an `init=` of
  its own (the kernel takes the last `init=`).

  > **Update 2026-12-24.** since v2.12.0
  > ([27d5607](https://github.com/sunlightlinux/slinstaller/commit/27d5607))
  > there is a third exception, and it is the common case: nothing is
  > appended where the target's `/sbin/init` is already slinit
  > (`initIsSlinit`: the same file as `/usr/bin/slinit` through the
  > target's own links), as on a default install, where the
  > `slinit-services` package provides it. The CHANGELOG (2.12.0) gives
  > the reason: an `init=/usr/bin/slinit` there would outlast a switch
  > of that alternative to another init. Where `/sbin/init` is another
  > program the argument is appended as before.

- **The Sunlight mirror** is layered ahead of Void for the install and
  recorded in the target, for the reasons in
  [the requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md).
  The code is `writeTargetRepos` in
  [pkg/controller/controller.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/pkg/controller/controller.go)
  and the reachability loop in
  [cmd/slinstaller/main.go](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/cmd/slinstaller/main.go)
  (search for "the Sunlight mirror is needed"). It arrived in steps:

  > **Update 2026-12-24.** Both functions read the same at v2.12.0:
  > `writeTargetRepos` writes one `repository=` line per mirror to the
  > target's `/etc/xbps.d/10-sunlight.conf` before the `system-upgrade`
  > step, and the loop waits up to a minute for each http mirror of a
  > run that reaches `base-install`. No test pins that loop yet; the
  > [requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md#how-it-is-verified)
  > has the measurement, repeated at v2.12.0.

| Since | What | Commit |
|-------|------|--------|
| v2.1.0 | the mirror is layered over Void for the install (`--extra-repo`, on by default, its signing key built in and seeded into the target) | [764e78d](https://github.com/sunlightlinux/slinstaller/commit/764e78d44f8ba33f1cf5d9d36830a28d656b20a5) |
| v2.1.0 | `/etc/xbps.d/10-sunlight.conf` is written into the target | [8b2a18f](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724) |
| v2.2.0 | written **before** `system-upgrade` runs, not after | [619efb9](https://github.com/sunlightlinux/slinstaller/commit/619efb964a2c74a07f7bd7aaca4727cf9cba014e) |
| v2.2.0 | the mirror is checked to be reachable before the wipe, and its default URL is https | [010f697](https://github.com/sunlightlinux/slinstaller/commit/010f69725132e622f037b417bc764bf30cc0f27c) |
| v2.2.0 | offline and image installs record the mirror too | [43f1468](https://github.com/sunlightlinux/slinstaller/commit/43f14687003decfc1edb015ecbb556c6fbc62202) |

### How to test against this

- `slinstaller config.yaml` (no `--apply`) prints the partition stage's
  commands; they must be exactly what `--apply` runs.
- `--apply --through <stage>` stops after that stage with the target
  mounted.
- In the repository: `go test ./...` (includes the user-namespace
  install through every stage, `pkg/controller/e2e_ns_test.go`);
  `sudo tests/loop/run.sh ./slinstaller` for the storage stages on
  loop devices; `demo/vm` for a whole install under OVMF. See
  [tests/README.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/tests/README.md).

## Deliberate divergences

### From clr-installer: same config format, independent code

clr-installer is GPL-3.0 (GitHub reports `GPL-3.0`, checked
2026-11-28 with `gh api repos/clearlinux/clr-installer`; the repository
is archived). slinstaller is Apache-2.0. A GPL-3.0 work cannot be
relicensed by rewriting it with the source open, so clr-installer is
read as a design reference and its config schema is implemented, but
its code is not used: the first commit
([b54aac8](https://github.com/sunlightlinux/slinstaller/commit/b54aac8fe80e91c2ac7214e5f49112808b70a576))
states the rule ("GPL-3.0-only and is a design reference only").

Checked 2026-11-28 on `main`: no `clearlinux` module in `go.mod`/
`go.sum`, and no "Intel Corporation" or GPL SPDX line in any `.go` or
module file (`grep -rln`). Whether every line was in fact written with
the reference closed cannot be checked from the repository and is not
claimed here.

The slinstaller docs call the core "a port" (README,
doc/architecture.md); they mean the mechanisms and semantics, and say
"reimplemented (not copied)". Its CLAUDE.md, however, tells
contributors to check clr-installer "for both *behavior* and
*structure*", which sits uneasily with the clean-room rule above; that
inconsistency had not been raised in the slinstaller repository when
this was written.

> **Update 2026-12-01.** It was settled there in `85442de`, first
> released in v2.4.0: CLAUDE.md now says not to mirror clr-installer's
> package structure, type names or function layout.

> **Update 2026-12-05.** The first sentence of this paragraph describes
> the documents up to v2.3.1. Since v2.4.0 the README no longer uses
> the word, and
> [doc/architecture.md](https://github.com/sunlightlinux/slinstaller/blob/v2.10.1/doc/architecture.md)
> says "Older commits and documents call the core "a port"; they mean
> the mechanisms and semantics, not the code."

### What is replaced or not ported

Other divergences, each recorded in doc/port-status.md:

- `xbps` replaces `swupd`;
- telemetry, the GTK GUI and ISO generation are not ported;
- `dhcpcd` replaces systemd-networkd;
- UEFI only (no BIOS/MBR);
- slinit, not systemd, on the target.

### Toward safety, against clr-installer's literal behaviour

A config
that clr-installer would install but that fails after the wipe or
cannot boot may be refused before the wipe. STABILITY.md permits this.

## Open questions

- **xbps `bestmatching`.** The mirror pins every package it carries,
  Void's security updates included, until it republishes. Setting
  `bestmatching=true` would let a newer Void version win and bring
  back version skew. *Responsibility:* whoever runs the mirror owns
  keeping it current; that is a commitment, not a code change.
- **Two definitions of "a slinit system".** `bootsSlinit` (bootloader)
  looks for a `boot` service in four directories;
  `system.IsSlinitSystem` (first-boot, network) looks only in
  `/usr/lib/slinit.d`. A target with its boot service only under
  `/etc/slinit.d` gets `init=/usr/bin/slinit`, but the network stage
  treats it as a runit system (links via `rc.local`, no `sshd` or
  update service enabled). Not verified whether any shipped base produces
  that case.
- **No automated install-and-boot test.** Nothing in CI boots an
  installed disk. *Responsibility:* deciding which release gate
  requires a VM install is a release-process decision.
