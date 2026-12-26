# A hardened Sunlight system: what the installer's "Hardened (AppArmor)" profile does, and what it should

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.
Not met: no installed system has been shown to run with AppArmor
confining anything, and with the packages as they are, none can:
AppArmor's userspace cannot be installed beside Sunlight's init
(measured, below).

The installer offers a kernel profile named *Hardened (AppArmor)*.
[The audio/video and server plan](distribution-pro-audio-video-and-enterprise-server.md)
names "hardened defaults" for the server edition in its order of work,
and the cloud plan leaves hardening out of its scope and points here
([its scope](distribution-cloud-guest-and-host.md#what-is-deliberately-not-in-scope)).
This is the plan for it. It is about mandatory access control and the
kernel's own protections on a whole system; slinit's per-service
sandboxing is a means here, not the subject.

## Goal

When this plan is done:

1. **A profile does what its name says.** Choosing *Hardened* in the
   installer gives a system on which AppArmor is the active LSM, a
   stated set of profiles is loaded at every boot, before the services
   they confine start, and `aa-status` on the booted system shows them
   in enforce mode. Recorded under `config/`, with the commands.
2. **Sunlight's own services carry their confinement.** The services
   Sunlight ships (slinit-services and the `.slinit` files of the
   delta) have a recorded `slinitctl analyze security` result, and the
   ones that face the network or parse untrusted input have a
   documented reason for each hardening directive they lack.
3. **Lockdown and module signing are consistent.** A system booted with
   `lockdown=integrity` loads every in-tree module it needs, and the
   documentation says plainly what happens to out-of-tree modules
   (NVIDIA through DKMS).

### What exists towards it today

Packages at slpkgs `next`
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs);
the installer at [v2.11.0](https://github.com/sunlightlinux/slinstaller/tree/v2.11.0);
slinit at [v4.16.0](https://github.com/sunlightlinux/slinit/tree/v4.16.0);
the kernel as built, read from the published `linux-next-full`
7.3.0_7 package (how, in
[the workloads plan](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)).

| Area | State on 2026-12-09 | Evidence |
|---|---|---|
| The profile | *Hardened (AppArmor)* adds kernel arguments only: `apparmor=1 security=apparmor lockdown=integrity mitigations=auto audit=1`. It installs no package; a search of slinstaller at v2.11.0 for `apparmor` outside tests finds only this profile, its description, a CI workflow and the CHANGELOG | [pkg/tui/fullscreen_kernel.go](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/pkg/tui/fullscreen_kernel.go), lines 225 and 253 |
| AppArmor in the kernel | `SECURITY_APPARMOR=y` (11427), but not in `CONFIG_LSM`, which is `"landlock,yama,loadpin,safesetid,integrity"` (11454), and not the default (`# CONFIG_DEFAULT_SECURITY_APPARMOR is not set`, 11452). Whether `security=apparmor` makes it active with that `CONFIG_LSM` was not checked against the 7.3 source, and no booted system's `/sys/kernel/security/lsm` was read | built config, lines 11427, 11452, 11454 |
| AppArmor userspace | `apparmor` 4.1.8_1 is on the Sunlight mirror. It depends on `runit-void-apparmor` (on the mirror, 20250212_4), whose only content is runit's core-service `/etc/runit/core-services/09-apparmor.sh`: the script that loads `/etc/apparmor.d` with `apparmor_parser -a` at boot | [apparmor/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/apparmor/template), line 14; [runit-void/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/runit-void/template), lines 39 and 48-52 |
| Installing it on Sunlight | **Refused.** `runit-void-apparmor` depends on `runit-void` itself, and `slinit-services` declares `conflicts="runit-void"` (both own `/usr/bin/init` and the shutdown commands). Asking for both in one transaction: `CONFLICT: slinit-services-20261108_17 with runit-void-20250212_4 in transaction (matched by runit-void)`, `ERROR: Transaction aborted due to conflicting packages.` | [slinit-services/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/slinit-services/template), lines 10-21; runit-void/template, line 50. Measured 2026-12-09 on a Void build host: `xbps-install -S` then `xbps-install -n -r <empty dir> -R <Sunlight mirror> -R <Void> slinit-services apparmor` |
| Loading the profiles under slinit | **Nothing does**, even if the package could be installed. slinit does not run runit's core-services; Sunlight's `slinit-services` ports the ones it needs by name (00-02 and part of 05 in `early-setup`, 03-04 in `filesystems`, 05, 08 and 99 in `misc`; `rdma-core` ports its own 09-rdma), and 09-apparmor is not among them. A search for `apparmor` in `slinit-services`, `sunlight-base`, `slinit` and every `*.slinit*` file under `srcpkgs/` finds nothing | `git grep -n -i apparmor 0311c30 -- srcpkgs/slinit-services srcpkgs/sunlight-base srcpkgs/slinit 'srcpkgs/*/files/*.slinit*'` prints nothing; the ports are named in the comments at the top of [early-setup](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/slinit-services/files/libexec/early-setup), `filesystems` and `misc` |
| `securityfs` | Mounted by `early-setup` at `/sys/kernel/security`, which `apparmor_parser` needs | early-setup, line 17 |
| Per-service AppArmor in slinit | `apparmor-load` (a profile loaded with `apparmor_parser -r` before the service starts; a failure fails the start) and `apparmor-switch` (the profile the service execs into) exist; no Sunlight service file uses them (the search above) | [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md), lines 3209-3225 |
| Other LSMs and kernel protections | Landlock and Yama are built and in `CONFIG_LSM`; LoadPin and SafeSetID are named in `CONFIG_LSM` but not built; the lockdown LSM is built as an early LSM, so it runs without being in the list; BPF LSM is built in; SELinux, IMA and EVM are not set. `STACKPROTECTOR_STRONG`, `RANDOMIZE_KSTACK_OFFSET_DEFAULT`, `INIT_ON_ALLOC_DEFAULT_ON`, `FORTIFY_SOURCE` and `HARDENED_USERCOPY_DEFAULT_ON` are set | built config, lines 11454, 11435-11444, 157, 11424, 11449-11451, 969, 1023, 11469, 11478, 11480 |
| Module signing | `MODULE_SIG=y`, not forced (1077-1078), `MODULE_SIG_ALL` not set (1079); the package signs every in-tree module itself, in `files/mv-debug`, with the build's own key, through `SIGN_FILE` | [linux-next-full/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/linux-next-full/template), line 311; [files/mv-debug](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/linux-next-full/files/mv-debug) |
| Lockdown | Built with `LOCK_DOWN_KERNEL_FORCE_NONE` (11440), so it is off unless asked for; the profile asks for `integrity`. In that mode the kernel refuses a module without a valid signature from a trusted key, and also refuses hibernation, `kexec_load` and some debug interfaces (the kernel's documented lockdown behaviour, not checked against the 7.3 source). Trusted keys: the system keyring holds the build's own key; `SECONDARY_TRUSTED_KEYRING` is not set (11735) and `SYSTEM_TRUSTED_KEYS` is empty (11733), and the signing key is not in any package, so a DKMS-built module (the NVIDIA driver) cannot be signed with a key this kernel trusts. See also [the machine-learning plan's Secure Boot risk](distribution-machine-learning-gpu-compute.md#known-risks) | built config |
| Auditing a service's hardening | `slinitctl analyze security [--json MODE]` scores a service's directives as `systemd-analyze security` does, and needs no daemon. No result for Sunlight's services is recorded | [slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinitctl.8.md), lines 904-907 |

> **Update 2026-12-24.** The table was read again against slpkgs `next`
> at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> the Sunlight mirror's index and packages, and the built config of
> the published `linux-next-full-7.3.0_21` package (tag `nf18`); how
> they were read is in the workloads plan's notes of this date under
> [the kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)
> and [packages](distribution-workloads.md#packages-template-mirror-or-void).
> No installed system was observed for this note either. The rows
> that moved:
>
> - **AppArmor in the kernel.** `CONFIG_SECURITY_APPARMOR=y` (line
>   12156) is now also in the list,
>   `CONFIG_LSM="lockdown,yama,integrity,apparmor"` (12195), and the
>   default, `CONFIG_DEFAULT_SECURITY_APPARMOR=y` (12193). No booted
>   system's `/sys/kernel/security/lsm` was read, as before. This is
>   `linux-next-full`; `linux-next`'s configuration file at `362e7f2`
>   still has the old list (its line 11197).
> - **Installing it on Sunlight.** The conflict the row quotes is no
>   longer declared. `slinit-services` 20261108_19 has
>   `conflicts="sunlight-slinit-services"` and nothing else, in the
>   [template](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/slinit-services/template)
>   (line 10) and in the mirror's index; it and `runit-void`
>   20250212_5 now both provide `/usr/bin/init` and the shutdown
>   commands as the `init` group of xbps-alternatives, and the
>   template's comment (lines 20-28) says the two can be installed
>   together and the first installed keeps the group. `apparmor`
>   4.1.8_1 still depends on `runit-void-apparmor` (template line 14),
>   which still depends on `runit-void`, so asking for `apparmor`
>   still brings runit's base package in. **The transaction was not
>   run again**: the host of this update has no xbps, so "refused" is
>   neither confirmed nor replaced by a measured result.
> - **Other LSMs and kernel protections.** Changed: Landlock is built
>   (12172) but no longer in `CONFIG_LSM`; LoadPin and SafeSetID are
>   still not built (12164, 12166) and no longer named in it; the
>   lockdown LSM is built as an early LSM (12167-12168) and is now
>   named in the list too; SELinux, TOMOYO and EVM are built
>   (`CONFIG_SECURITY_SELINUX=y`, 12140; `CONFIG_SECURITY_TOMOYO=y`,
>   12149; `CONFIG_EVM=y`, 12187), none of them in the list;
>   `# CONFIG_INIT_ON_ALLOC_DEFAULT_ON is not set` (12211) and
>   `# CONFIG_HARDENED_USERCOPY_DEFAULT_ON is not set` (12222, with
>   `CONFIG_HARDENED_USERCOPY=y` at 12221). Unchanged: BPF LSM built in
>   (157), Yama (12165), `# CONFIG_IMA is not set` (12185),
>   `STACKPROTECTOR_STRONG` (1027), `RANDOMIZE_KSTACK_OFFSET_DEFAULT`
>   (1081) and `FORTIFY_SOURCE` (12220) set.
> - **Module signing.** `CONFIG_MODULE_SIG_ALL=y` now (1144), with
>   `MODULE_SIG=y` (1142) still not forced (1143). The template still
>   exports `SIGN_FILE` at line 311 and runs `files/mv-debug` (313).
> - **Lockdown.** `LOCK_DOWN_KERNEL_FORCE_NONE=y` (12169) as before.
>   `CONFIG_SECONDARY_TRUSTED_KEYRING=y` now (12489), and
>   `CONFIG_INTEGRITY_MACHINE_KEYRING=y` (12180);
>   `CONFIG_SYSTEM_TRUSTED_KEYS=""` (12487) as before. What these two
>   keyrings change for a DKMS-built module under `integrity` was not
>   tested, so the row's last conclusion is neither confirmed nor
>   withdrawn.
>
> Checked and unchanged: the profile's arguments and description at
> lines 225 and 253 of `fullscreen_kernel.go` in slinstaller v2.12.0,
> with `apparmor` elsewhere only in a test, a CI workflow and the
> CHANGELOG; `apparmor` 4.1.8_1 and `runit-void-apparmor` on the mirror,
> the second holding only `etc/runit/core-services/09-apparmor.sh`;
> nothing under slinit loading the profiles, as far as it was searched
> (the published `slinit-services` package has no file containing
> `apparmor`, and the `apparmor` template calls no `vslinit`; the
> search across every `*.slinit*` file of `srcpkgs/` was not repeated);
> `securityfs` mounted at line 17 of `early-setup` in that package;
> `apparmor-load` and `apparmor-switch` in slinit-service(5) and
> `analyze security` in slinitctl(8) at v4.23.1.

>
> **Update 2026-12-26.** `slinit-services` is 20261108_20 on `next`
> (`dcb005b`); its `conflicts` line is the same, and `git grep -n -i
> apparmor next -- srcpkgs/slinit-services srcpkgs/sunlight-base
> srcpkgs/slinit` still prints nothing. The transaction was again not
> run. v4.24.0 adds two hardening settings, `restrict-network-interfaces`
> and `bind-network-interface` (slinit-service(5) at v4.24.1, "since
> 4.24.0"); Goal 2 asks for a reason for each hardening directive a
> service lacks, so the set it ranges over grew by two. No Sunlight
> service uses them. The LSM and keyring values quoted here are the
> same in the published `nf19` configuration
> ([the workloads plan](distribution-workloads.md)).

So, on a system installed with the *Hardened* profile today: if the
kernel arguments do make AppArmor active, it is active with no profile
loaded. The profile does not install `apparmor`; a user who tries is
refused, because the package's boot script comes in a package that
needs runit as init; and if that were solved, the script is one slinit
never runs. The profile's name promises confinement; what it delivers
is lockdown and audit.

> **Update 2026-12-24.** Two links of this chain moved (the note under
> the table): the published kernel names AppArmor in its LSM list and
> as its default, and the packages no longer declare the conflict that
> refused the install, though the install was not tried again. The
> other links are as they were: the profile installs nothing, and
> nothing under slinit loads a profile.

## Order of work, and why that order

1. **Observe one installed system.** Install with the *Hardened*
   profile in a VM, then record `/sys/kernel/security/lsm`,
   `/sys/module/apparmor/parameters/enabled`,
   `/sys/kernel/security/lockdown`, and whether every module the system
   loads at boot loaded (`aa-status` is in the `apparmor` package, which
   cannot be installed yet). First, because the table above is read
   from sources, and the profile's real effect decides how urgent step
   2 is.
2. **Make `apparmor` installable, and load its policy under slinit.**
   In Sunlight's delta, `apparmor` drops its dependency on
   `runit-void-apparmor` (the conflict above) and ships instead a
   scripted slinit service that runs what 09-apparmor.sh runs, early
   enough to come before every service a profile confines (after
   `filesystems`, before `local.target`, the place `rdma` holds for the
   same reason; the `rdma` service is the pattern, replacing a runit
   core-service the same way).

   Two things it must get right:

   - **order**, since `before: local.target` does not put it ahead of
     udevd, dbus, slinit-logind, the journal or a `boot.d` service that
     declares no dependency, so it has to be placed before the services
     it confines explicitly, and the boot checked; and
   - **failure**: a profile that does not parse is logged as an error
     and the boot goes on, without that profile.

   It loads with `apparmor_parser -r`, as slinit's own `apparmor-load`
   does, so a restart of the service reloads instead of failing, and
   with `-C` (complain mode) until step 5 moves profiles to enforce;
   Void's script loads them in the mode each declares, which this
   service does not copy. Small, and without it nothing else in this
   plan has effect.

   > **Update 2026-12-24.** The conflict is no longer declared between
   > the packages (the note under the table), but nothing of this step
   > exists: at slpkgs `next` `362e7f2` `apparmor` still depends on
   > `runit-void-apparmor`, and its template installs no slinit
   > service.

3. **Make the profile install what it promises.** The *Hardened* profile
   installs `apparmor` and enables that service, or its name and
   description stop saying AppArmor. That is slinstaller's decision; the
   point is that the name and the result agree.
4. **Record `slinitctl analyze security` for Sunlight's services** on
   the system from step 1, under `config/`, and give each
   network-facing one either the directives it lacks or the reason it
   cannot have them. Independent of steps 2-3.
5. **Decide what to confine first.** The published `apparmor` 4.1.8_1
   installs 315 files under `/etc/apparmor.d` (upstream's profiles,
   abstractions and tunables, plus five Void adds), and Void's boot
   script loads the whole directory.

   Whether Sunlight does the same, or loads a chosen set, and whether
   through `apparmor-load` per service or the boot-time load, has to be
   decided with step 2, since step 2's service embodies the answer;
   until then it loads what Void loads. Whatever is loaded starts in
   complain mode and moves to enforce one profile at a time, each after
   a boot that shows its service working.
   (`xbps-query -R -f apparmor | grep -c '^/etc/apparmor.d/'`.)
6. **Out-of-tree modules under lockdown**, before step 3 ships the
   profile to real users: a decision on keys (a secondary or machine
   keyring, or an enrolled key a user can sign with), since today no
   DKMS module can load under `integrity`. Recorded with the
   machine-learning plan's step 1.
7. **AppArmor in `CONFIG_LSM`.** Once step 1 shows what `security=`
   does, the kernel configuration names `apparmor` in `CONFIG_LSM` (off
   by default with `apparmor=0`, or on), so the profile does not depend
   on a legacy boot argument. An slkernel change, after step 1.

   > **Update 2026-12-24.** For `linux-next-full` this is in the
   > published kernel already: `CONFIG_LSM` names `apparmor` and it is
   > the default LSM (the note under the table). It came before step
   > 1, which has no recorded result, so what `security=` did with the
   > old list was never observed. `linux-next`'s configuration file
   > still has the old list.

8. **`audit=1` with something to read it.** The profile turns kernel
   auditing on. `audit` 4.2.2_2 is on the Sunlight mirror and ships
   slinit services for `auditd` and `auditctl`, not enabled on install
   ([audit/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/audit/template),
   lines 36-39); the profile installs neither. It should install and
   enable them, or drop the argument.

## What is deliberately not in scope

- **SELinux, IMA and EVM.** Not built; choosing them is a different
  plan, not an addition to this one.

  > **Update 2026-12-24.** SELinux and EVM are built in the published
  > `linux-next-full-7.3.0_21` (`CONFIG_SECURITY_SELINUX=y`, built
  > config line 12140; `CONFIG_EVM=y`, 12187); IMA is still not set
  > (12185). SELinux is not in `CONFIG_LSM` and is not the default
  > (`# CONFIG_DEFAULT_SECURITY_SELINUX is not set`, 12191). The scope
  > is unchanged.

- **Secure Boot as a chain** (a signed shim, a signed kernel, enrolled
  keys). Lockdown's module rule is in scope; the boot chain is not.
- **Hardening that slinit's services already document.** The directives
  themselves are slinit-service(5)'s; this plan only records which ones
  Sunlight's services use.

## Known risks

- **A profile that breaks a service on boot.** A profile in enforce mode
  that is wrong stops a daemon from working, and at boot that can be
  the network or the login. Step 5 starts every profile in complain
  mode, and step 2's service must not stop the boot when one profile
  fails to parse; it must say so.
- **The order of the boot.** A profile loaded after its service has
  started does not confine that running process. Step 2's position in
  the boot is the whole point, and has to be checked on a booted
  system, not reasoned about.
- **This reading can be wrong in one place that matters.** Whether
  `security=apparmor` activates AppArmor with this `CONFIG_LSM` was not
  checked against the kernel's source; step 1 settles it.

  > **Update 2026-12-24.** `CONFIG_LSM` has another value in the
  > published `linux-next-full` and includes `apparmor` (the note under
  > the table), so the question no longer arises in this form for that
  > kernel. That AppArmor is active on a booted system is still not
  > observed.

- **Delta on a Void package.** Replacing `runit-void-apparmor` in the
  `apparmor` template is a Sunlight change Void will not carry, and has
  to survive every rebase of `next`, like the other changes of the
  delta.
