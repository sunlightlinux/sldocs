# Sunlight Linux as a professional audio/video distribution and an enterprise server

**Status:** active · **Horizon:** the first supported release, not yet
dated; that release is then supported for three years. State as of
2026-12-01: neither target is met, and no release of the distribution
as a whole has been cut.

The direction was stated by the maintainer on 2026-12-01: a
**low-latency audio/video workstation** on x86_64 with JACK and
PipeWire, and an **enterprise server**, the first variant supported for
**three years**. No public file recorded it before this one.

This plan records what exists towards each target today, with the
evidence, and the order in which the gaps close. It does not restate the
projects' own documents; it links to them at the commit that was read.

## Goal

When this plan is done:

- **Audio/video.** An x86_64 machine installed from Sunlight runs JACK
  applications and PipeWire with a small buffer without xruns under
  load, and the latency is a measured number published with its method,
  not a configuration someone believes is fast.
- **Enterprise server.** A named Sunlight release receives security
  fixes for three years from its release date: its package set, its
  kernel and its init system, each on a line that is maintained for that
  long, and the commitment is written down where users will find it.

### What exists towards it today

| Area | State on 2026-12-01 | Evidence |
|---|---|---|
| Kernel preemption | Full preemption (`CONFIG_PREEMPT=y`, `PREEMPT_DYNAMIC`, `HZ=1000`) in the built 7.3.0 kernels; not `PREEMPT_RT` | [slkernel README, Configuration](https://github.com/sunlightlinux/slkernel/blob/45ee791c1cbbddc010a1f7990310ecfddc6aef02/README.md#configuration) |
| Kernel config | Void's dotconfig, adapted; it still sets `CONFIG_DEBUG_PREEMPT=y` (line 11864) and `CONFIG_NO_HZ_FULL=y`, `CONFIG_CPU_ISOLATION=y`, `CONFIG_IRQ_FORCED_THREADING=y` | [x86_64-dotconfig on slpkgs `next`](https://github.com/sunlightlinux/slpkgs/blob/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs/linux-next/files/x86_64-dotconfig) |
| Real-time scheduling per service | slinit sets `sched-policy` (fifo, rr, deadline), `sched-priority`, `cpu-affinity` and `rlimit-rtprio` on a service (*incomplete: see the update of 2026-12-09 below*) | [slinit-service(5) at v4.11.0](https://github.com/sunlightlinux/slinit/blob/v4.11.0/doc/man/slinit-service.5.md) |
| Audio packages | PipeWire 1.6.12 (with `libjack-pipewire`), WirePlumber 0.5.19, JACK 1.9.22, rtkit 0.14 are templates on slpkgs `next`; whether each is built and on the mirror was not checked | [srcpkgs on slpkgs `next`](https://github.com/sunlightlinux/slpkgs/tree/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs) |
| Audio services | rtkit ships a slinit service (`rtkit.slinit`); PipeWire and WirePlumber ship only Void's runit and desktop-autostart files, no slinit user service (*wrong in part: see the update of 2026-12-09 below*) | [rtkit files](https://github.com/sunlightlinux/slpkgs/tree/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs/rtkit/files), [pipewire files](https://github.com/sunlightlinux/slpkgs/tree/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs/pipewire/files) |
| Real-time limits for users | JACK installs `limits.d/jack.conf` (`@audio rtprio 99`, `memlock unlimited`) and pam-base's `system-auth` runs `pam_limits.so`; whether the limits reach a PipeWire started by slinit's user manager was not checked | [jack-limitsd.conf](https://github.com/sunlightlinux/slpkgs/blob/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs/jack/files/jack-limitsd.conf), [system-auth](https://github.com/sunlightlinux/slpkgs/blob/61da2d4eaf2b1b7222f0183322b96c925a572eeb/srcpkgs/pam-base/files/system-auth) |
| Init system support line | slinit 4.0.x is long-term support "until six months after the next LTS line is released"; no end date, and no three-year commitment | [slinit SECURITY.md at v4.11.0](https://github.com/sunlightlinux/slinit/blob/v4.11.0/SECURITY.md#supported-versions), [the 4.0 LTS plan](release-slinit-4x-lts.md) |
| Kernel support line | slkernel follows AOSP `android-mainline`, which moves to each new Linux release; there is no long-term kernel line | [slkernel README](https://github.com/sunlightlinux/slkernel/blob/45ee791c1cbbddc010a1f7990310ecfddc6aef02/README.md) |
| Package set | slpkgs `next` is Void's `master` plus the Sunlight delta, merged forward continuously; there is no frozen release branch | [slpkgs README on `main`](https://github.com/sunlightlinux/slpkgs/blob/03aa7380e0923f2e8e92b59cfa276a3911951ce0/README.md) |

No latency has been measured on any Sunlight kernel. No three-year
commitment exists for any component.

> **Update 2026-12-09.** Every row was read again against slpkgs `next` at
> [`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs),
> slkernel `main` at [`2913b09`](https://github.com/sunlightlinux/slkernel/blob/2913b09b8f664193621841059c60b14b91134179/README.md)
> and slinit [v4.16.0](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md);
> nothing in it has moved towards either target. Two rows were wrong or
> incomplete, two are answered elsewhere now, and the last bullets record
> what is new around them:
>
> - The default kernel is now `linux-next-full` (tag `nf7`,
>   `7.3.0-lowlatency-sunlight-nf7`); its dotconfig is byte-identical to
>   `linux-next`'s (`git diff` of the two files at `0311c30` is empty), so
>   the kernel-config row applies to both, at the same line numbers.
> - **Preemption, now observed.** The row was derived (the dotconfig
>   sets `CONFIG_PREEMPT_VOLUNTARY=y` and `make olddefconfig` on 7.3.0
>   turns it into `CONFIG_PREEMPT=y`). The configuration of the published
>   `linux-next-full` package has since been read, and it has
>   `CONFIG_PREEMPT=y`: see
>   [the workloads plan, The kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured).
>   The row holds. Step 1 should still read `/proc/config.gz` on the
>   machine it measures.
> - **The scheduling row was incomplete.** It lists `fifo`, `rr` and
>   `deadline`; at v4.11.0 `sched-policy` already took `batch`, `idle` and
>   `other` too, and `sched-runtime`, `sched-deadline`, `sched-period` and
>   `sched-reset-on-fork` existed (slinit-service(5) at v4.11.0, lines
>   2660-2680). Nothing was added since; at v4.16.0 they are lines
>   3017-3037.
> - **The audio services row was wrong.** It said PipeWire and
>   WirePlumber "ship only Void's runit and desktop-autostart files". At
>   `0311c30`, WirePlumber has no runit file at all; PipeWire's runit
>   directory is installed only as an example, under
>   `/usr/share/examples/sv`; and both install their `.desktop` files into
>   `/usr/share/applications`, not an autostart directory
>   ([pipewire/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/pipewire/template),
>   lines 68-71;
>   [wireplumber/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/wireplumber/template),
>   line 22). So nothing starts either of them by itself; the rest of the
>   row stands: no slinit user service.
> - **The audio packages row's "not checked"** is answered in
>   [the workloads plan's package table](distribution-workloads.md#packages-template-mirror-or-void).
> - JACK's limits file and `pam_limits.so` in `system-auth` are
>   unchanged.
> - No measurement has been published: no `cyclictest` or xrun figure
>   exists in this repository or in slkernel's README. Step 1 has not
>   started.
> - **A second way to do step 3.** slinit's user instance reads systemd
>   user units, and slinit's guide uses PipeWire's own units as its worked
>   example: `pipewire.service` with `pipewire.socket`, reaching the
>   session bus through `dbus.service`
>   ([doc/user-services.md, A worked example](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/user-services.md#a-worked-example)).
>
>   Sunlight's `pipewire` template builds with
>   `-Dsystemd-user-service=disabled`, as Void's does
>   ([pipewire/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/pipewire/template),
>   line 15), and neither the published `pipewire` nor `wireplumber`
>   installs a file with `systemd` in its path
>   (`xbps-query -M -i -R --repository=<mirror> -f pipewire`, and the
>   same for `wireplumber`, on 2026-12-09). `wireplumber`'s template sets
>   no systemd option (line 7), so what keeps its unit out was not
>   established.
>
>   So step 3 can either write `.slinit-user` services, as `mpd` has, or
>   turn the upstream units on in Sunlight's delta and let slinit run
>   them. Whether the units build with `-Dlibsystemd=disabled`, and run
>   unchanged, was not tried.

> **Update 2026-12-24.** Read again against slpkgs `next` at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> slkernel `main` at
> [`5d64fdd`](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md),
> the Sunlight mirror, slinit v4.23.1 and slinstaller v2.12.0. Neither
> target is met, and no latency figure was found: `cyclictest` appears
> nowhere in this repository's `config/` or in slkernel's README. What
> moved:
>
> - **The kernel configuration is no longer Void's, for the default
>   kernel.** The byte-identity in the first bullet of 2026-12-09 no
>   longer holds: the two dotconfigs were identical until 2026-12-14,
>   and since tag
>   `nf10` `linux-next-full` has a 7.3.0 configuration of its own
>   ([slkernel README, Configuration](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md#configuration)).
>   So the kernel-config row describes `linux-next`'s file only; at
>   `362e7f2` that file still has `CONFIG_DEBUG_PREEMPT=y` at line
>   11864. `linux-next-full`'s
>   [file](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/files/x86_64-dotconfig)
>   sets the same four symbols, `CONFIG_DEBUG_PREEMPT=y` (12895),
>   `CONFIG_NO_HZ_FULL=y` (136), `CONFIG_CPU_ISOLATION=y` (189) and
>   `CONFIG_IRQ_FORCED_THREADING=y` (108), and the built configuration
>   has them too (the next bullet).
> - **Preemption and the tick, as built.** The published
>   `linux-next-full-7.3.0_21` package (tag `nf18`) has
>   `CONFIG_PREEMPT=y`, `CONFIG_PREEMPT_DYNAMIC=y` and
>   `# CONFIG_PREEMPT_RT is not set`, as the row says, but
>   `CONFIG_HZ=858`, not 1000. `CONFIG_DEBUG_PREEMPT=y` is still set in
>   it (built config line 12897). The lines and the method are in
>   [the workloads plan's note of this date](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured).
> - **Something does start PipeWire on a desktop install, and it is
>   not slinit.** The package rows stand (same versions at `362e7f2`
>   and on the mirror, no slinit user service, no systemd unit option
>   changed in the `pipewire` template). But slinstaller's
>   `kde-minimal` edition links `/etc/xdg/autostart/pipewire.desktop`
>   to the file the package ships, and PipeWire's WirePlumber and
>   PulseAudio configuration into `/etc/pipewire/pipewire.conf.d`
>   ([pkg/controller/desktop.go](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/controller/desktop.go),
>   lines 22-34; the same link is in v2.11.0, so this was already so
>   on 2026-12-09). On such an install PipeWire is started by the
>   desktop session's autostart, outside slinit's user manager, which
>   is what step 3 sets out to change.
> - Unchanged where checked: `sched-policy`, `sched-priority`,
>   `cpu-affinity` and `rlimit-rtprio` in slinit-service(5) at v4.23.1;
>   slinit's SECURITY.md at v4.23.1 words the 4.0.x line as before;
>   slkernel still follows `android-mainline`; slpkgs has no release
>   branch (`git ls-remote --heads`: `main`, `mainline-check`, `next`
>   and one `fix/` branch). Not checked: JACK's limits file and
>   `system-auth`.

> **Update 2026-12-26.** Read again at slinit v4.24.1 and slpkgs
> `next` `dcb005b`. The four scheduling settings are in
> slinit-service(5) as before, SECURITY.md is the same file as at
> v4.23.1, and the preemption values are the same in the published
> `nf19` configuration ([the workloads plan](distribution-workloads.md)).
> Two things moved:
>
> - **The 4.0 line is packaged.** Since 2026-12-26 slpkgs `next` has
>   `slinit-lts` 4.0.7_1, `slinit-lts-services` 20261226_1 and
>   `sunlight-base-lts` 0.1_1, and slinit has tag v4.0.7. By its
>   template's comment the LTS base is "a base for a server or a
>   console machine": no slinit-logind, no slpam, no desktop. That is
>   a first piece of the enterprise-server half that exists as
>   packages. It does not change the rows above on commitments: the
>   support line has no end date, `sunlight-base-lts` depends on the
>   same rolling `linux-next-full`, and the package set is still
>   `next`.
> - **slpkgs' branches.** `git ls-remote --heads` now gives `main`,
>   `mainline-check`, `next` and two `sync/next-...` branches; no `fix/` branch. There is
>   still no release branch.

## Order of work, and why that order

The two targets share the base and differ in what they need from it:
the workstation needs the base to be *fast*, the server needs it to
*stand still*. Speed can be worked on while everything rolls; standing
still for three years is a decision that changes how every repository
branches, so it is taken early and executed last.

1. **Measure before tuning.** On at least one x86_64 machine, record
   `cyclictest` maximum latency under a stress load and the xrun count of
   JACK and PipeWire at a fixed quantum and rate (for example 64 frames
   at 48 kHz), on the current `linux-next`. Publish the numbers and the
   method under `config/`. Every later kernel change is judged against
   this baseline; without it, step 2 is guesswork.
2. **A Sunlight kernel config for latency.** The dedicated config the
   slkernel README already announces, starting with what costs latency
   for no benefit on a production kernel (`CONFIG_DEBUG_PREEMPT` first),
   then the choice between full preemption and `PREEMPT_RT`, which
   mainline Linux carries in-tree. Decided by step 1's measurements, not
   by reputation.

   > **Update 2026-12-24.** A configuration of Sunlight's own exists
   > for `linux-next-full` since tag `nf10`, with full preemption and
   > `CONFIG_HZ=858`; `CONFIG_DEBUG_PREEMPT=y` is still in it (the note
   > of this date above). It was made before any step 1 measurement
   > was published, so nothing here records that it was decided by
   > one. `linux-next` still builds from the adapted Void file, and
   > slkernel's README says a dedicated configuration for it is still
   > to come.

3. **The audio stack under slinit.** PipeWire, WirePlumber and the
   PipeWire JACK library as user services started by slinit's user
   manager; rtkit as the system service it already is; the `audio` group
   limits checked to reach those processes. Ends with step 1's test
   passing on an installed system, not in a chroot.
4. **Decide the support contract.** Before any server work: which
   release is the first supported one, what "supported" covers
   (security fixes for which packages), and the three lines it needs:
   - a **frozen package branch** in slpkgs, cut from `next` and
     receiving only fixes;
   - a **long-term kernel** in slkernel, since `android-mainline` will
     not stay on one Linux version for three years;
   - an **init-system line** that lasts three years: either the 4.0 LTS
     given a fixed end date at least that far out, or a later LTS line.

   This step comes fourth because it needs no code but blocks all that
   follows, and because steps 1-3 tell us which kernel version the
   workstation wants before it is frozen.
5. **Cut the branches and the CI around them.** The release branch in
   each repository, CI that builds and tests the frozen set, and a
   written way to bring a security fix from `next` into it.
6. **Installer profiles.** A workstation profile (the audio group, the
   user services, the latency kernel) and a server profile (no desktop,
   hardened defaults; *2026-12-09:* see
   [the hardened profile](distribution-hardened-profile.md)) in
   slinstaller, both installing from the frozen branch.
7. **Publish the commitment.** The release, its three-year end date and
   what is covered, in SECURITY.md of each project and on the
   organization's profile.

## What is deliberately not in scope

- **Architectures other than x86_64.** Both targets are x86_64 only for
  now.
- **Certification** (FIPS, Common Criteria, vendor hardware
  certification). A supported release comes first; certification is a
  separate decision.
- **A commercial support offering.** This plan provides the technical
  basis for one; the offering itself is not planned here.
- **Packaging applications** (DAWs, video editors) beyond what Void
  already carries. The workstation target is the platform's latency, not
  an application catalogue.
- **Out-of-tree real-time patches.** If `PREEMPT_RT` is chosen, it is the
  in-tree option.
- **Supporting more than one release at a time** for the first variant.

## Known risks

- **The package base is rolling.** Void has no stable branches; a
  three-year Sunlight release means Sunlight alone backports security
  fixes into a frozen set that Void has long left behind. This is likely
  the largest cost in the plan and is not yet estimated.
- **The kernel upstream is rolling.** `android-mainline` has no long-term
  line; a long-term kernel means a second source (a kernel.org longterm
  branch or an AOSP release branch) and a second set of Sunlight patches
  to keep applied.
- **Latency depends on the machine.** Firmware SMIs, power management
  and drivers can dominate a measurement; a number from one board does
  not transfer. Step 1 needs more than one machine before step 2 is
  decided.
- **One maintainer.** Three years of backports across a package set, a
  kernel and an init system is a staffing question before it is a
  technical one.
- **slinit's LTS rule has no date.** "Six months after the next LTS
  line" can end the 4.0 line well before three years; the commitment
  needs a date, not a rule relative to a future event.
