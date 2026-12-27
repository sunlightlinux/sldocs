# Dropping the elogind package from Sunlight

**Status:** active; steps 1–4 done on a demo machine and published on
2026-11-29 (see [Progress, 2026-11-28](#progress-2026-11-28)) ·
**Horizon:** none. No release or date is recorded for it in any
repository.

## Goal

A Sunlight desktop installation that does not have the `elogind` xbps
package installed, with console, ssh and display-manager logins working
through `pam_slinit.so` and slinit-logind. That is level 2 of
[the requirement](../requirements/slpam-login-without-elogind.md).

The aim is recorded in two places. The slpam
[README](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#why-this-repository-exists)
and [TODO.md, section 6](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md)
say that shipping the module does not remove elogind, and that the
package side has to be planned as well ("Plan both halves or elogind
stays installed"). slinit's
[roadmap](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md)
calls what remains "distribution work". This document orders that work.
It adds no new commitment.

## Order of work, and why that order

1. **Every PAM stack on a login path names `pam_slinit.so`.** If the
   package goes while any stack still loads `pam_elogind.so`, that
   login gets no session: no `XDG_SESSION_ID`, no seat, nothing for an
   "active session" rule to match. The step can be checked:
   `slpam-audit` reports every stack that still reaches
   `pam_elogind.so`, with the services that use it
   ([MIGRATING.md](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/MIGRATING.md)).
   State:
   - `pam-base` `system-login`: done. Until 2026-11-28 this was only
     in Sunlight's unpublished package delta; it is now on slpkgs'
     `next` branch: `pam-base` 0.4_5 names `pam_slinit.so` and drops
     both `pam_elogind.so` and the `pam_dumb_runtime_dir.so` line that
     slpam's
     [TODO.md, section 5](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md)
     records as undoing an area's runtime directory
     ([`pam-base/files/system-login`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/pam-base/files/system-login)).

     `mainline-check` still carries Void's stack with `pam_elogind.so`
     ([at `6dcf0aa`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/pam-base/files/system-login)).
   - `sddm-greeter`: done on slpkgs' `next` (sddm 0.21.0_3). The
     template rewrites the generated `session optional pam_elogind.so`
     line to `-session optional pam_slinit.so`
     ([`sddm/template`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/sddm/template), `post_install`). The
     pattern was checked to match the line sddm v0.21.0's
     `services/sddm-greeter.pam.in` produces with `USE_ELOGIND`; it was
     not checked in a built package or on a machine. slpam's TODO at
     v1.11.0 still lists it as open on the demo machine.
   - gdm: not done. The template rewrites its stacks to
     `pam_elogind.so`
     ([`gdm/template`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/gdm/template)).
   - lightdm, xdm, slim, mate-screensaver: their stacks, patches or
     templates on the pushed tree name `pam_elogind.so`
     (`git grep -l pam_elogind 6dcf0aa -- 'srcpkgs/*/files/*'
     'srcpkgs/*/patches/*' 'srcpkgs/*/template'`; lightdm's comes from
     `srcpkgs/lightdm/patches/pam-modules.patch`). Whether Sunlight
     ships them at all has not been checked.

   Publishing the slpkgs delta came first within this step; it was
   pushed as slpkgs' `next` branch on 2026-11-28, so the done items
   above can now be reviewed there.

2. **Replace what else the `elogind` package provides that a Sunlight
   system uses.** The package is everything elogind builds except what
   is split out into `libelogind` and `elogind-devel`
   ([`elogind/template`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/elogind/template)).
   One piece is known to matter: slinit-logind leaves a device plugged
   in after login to "udev's own **uaccess** rule, such as elogind's"
   ([slinit-logind(8), DEVICE ACCESS](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit-logind.8.md#device-access)).
   The same template also installs `elogind-uaccess-command` into the
   initramfs through a dracut snippet.

   Removing the package without a replacement would break hotplugged
   devices for the active user (sound, cameras, game controllers)
   without any error message. A full inventory of the package's files
   that Sunlight relies on (udev rules, `loginctl`, the polkit action
   file) has **not** been done or recorded. Doing it is the first task
   of this step.

3. **Drop `elogind` from `depends` of the desktop meta-packages.** On
   the pushed tree these are `gnome-shell`, `xfce4` and `kde-plasma`
   (`grep -n elogind srcpkgs/{gnome-shell,xfce4,kde-plasma}/template`
   at
   [`6dcf0aa`](https://github.com/sunlightlinux/slpkgs/tree/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs)).
   This comes last because it is what lets `xbps-remove elogind`
   succeed. Done before steps 1 and 2, it turns the gaps above into
   broken installs.

4. **Verify level 2.** Run a desktop install with the package absent.
   Log in on the console, over ssh and through the display manager, and
   check each as in the requirement. No automated test covers the
   display manager
   ([spec, Open questions](../specs/slpam-login-session-architecture.md#open-questions)),
   so this step means a VM or hardware.

## What is deliberately not in scope

- **`libelogind`.** This is a separate package. polkit, gdm, mutter,
  NetworkManager, pulseaudio and others link against it, and on the
  pushed tree polkit is built with `-Dsession_tracking=elogind` and gdm
  with `-Dlogind-provider=elogind`. Rebuilding those without it is a
  larger project. Each package needs checking for whether it has a
  login1-over-D-Bus path, or loses session tracking entirely. The
  roadmap calls it distribution work. It does not block removing the
  `elogind` package.

  > **Update 2026-12-24.** This was taken up outside the plan, and by
  > another route than rebuilding. slpam ships `libslinit-login` since
  > v1.12.0 (2026-11-29): the sd-login, sd-daemon and journal-writer
  > calls libelogind 252 exports, answered from slinit-logind's records
  > ([LIBSLINIT-LOGIN.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/LIBSLINIT-LOGIN.md),
  > which also says what it leaves out: sd-bus and sd-event). On
  > slpkgs' `next` at `4bc29a2` the
  > [`slpam` template](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/slpam/template)
  > has a subpackage `libslinit-login-elogind` that installs
  > `libelogind.so.0` as a link to it and replaces the `libelogind`
  > package, and `sunlight-base` depends on that subpackage. At the
  > same commit polkit is still built with
  > `-Dsession_tracking=elogind` and gdm with
  > `-Dlogind-provider=elogind`: they were not rebuilt without
  > libelogind, they are given another library under its name. What
  > is recorded of that on a running system is one line in slpam's
  > [CHANGELOG, 1.12.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/CHANGELOG.md):
  > "On a Sunlight VM, polkitd ran on the library in place of
  > libelogind and took the same 56 decisions". Nothing read for this
  > update records gdm, mutter, NetworkManager or pulseaudio on it.
- **Enforcing session resource limits in slinit-logind.** elogind
  refuses limits too, so dropping it loses nothing here. (Since done, and
  released in slinit v4.9.0 on 2026-11-30.)
- **Moving slinit-logind to systemd's nested cgroup layout.** The flat
  layout exists for libelogind's parser
  ([spec, Deliberate divergences](../specs/slpam-login-session-architecture.md#deliberate-divergences)).
  It can change only after the libelogind work, not as part of this
  plan.

## Known risks

- **The display-manager path is untested by anything automated.** A
  greeter that gets no session fails visibly, but only on a machine
  running that display manager.
- **The package delta is reapplied each time Sunlight re-imports
  Void's void-packages tree.** Sunlight's changes to `pam-base` and
  `sddm` are a delta on top of Void's templates. A Void change to the
  line that the delta rewrites could quietly undo the migration.
  `slpam-audit` on a freshly built image is the check that would catch
  it.

  The sddm template's `vsed` does **not** fail the build when its pattern no longer matches:
  xbps-src's `vsed` (`common/environment/setup/vsed.sh`) only warns
  that the file did not change, unless `XBPS_STRICT` is set. So a Void
  change to that line would ship a greeter back on `pam_elogind.so`
  with only a build warning.
- **Half-migrated systems.** While elogind is installed, its daemon can
  own `org.freedesktop.login1` if slinit-logind does not. The module
  now behaves correctly against elogind
  ([finding](../findings/slpam-closed-fifo-ended-elogind-sessions.md)),
  but sessions then go to elogind. MIGRATING.md's first check exists
  for this reason.
- **Step 2's inventory is unknown in size.** If the package provides
  more that Sunlight uses than the uaccess helper, step 2 grows. That is
  why it is listed as a separate step from step 3, and not folded into
  it.

## Progress, 2026-11-28

The sections above are the plan as written before this date and are
left as they were. This is what was done against it, and how each part
was checked.

### slinit side, published

What step 2 called the inventory came out
as three files the elogind package provided and slinit-logind used: the
`org.freedesktop.login1` bus policy, the `org.freedesktop.login1.chvt`
polkit action, and the uaccess/seat udev rules with
`elogind-uaccess-command`. slinit ships its own since
[v4.3.0](https://github.com/sunlightlinux/slinit/blob/v4.3.0/CHANGELOG.md),
with a `slinit-logind uaccess-device` helper for hotplugged devices, and
[v4.4.0](https://github.com/sunlightlinux/slinit/blob/v4.4.0/CHANGELOG.md)
adds `slinit-loginctl` in place of elogind's `loginctl`.

The bus policy turned out to be a blocker the plan did not name: the only other login1
policy on the demo machine let non-root callers read and nothing else,
so without elogind's file a desktop session could not call
`TakeControl` or `Inhibit`.

### Package side, published 2026-11-29

On slpkgs `next` as of
[b7a77e0](https://github.com/sunlightlinux/slpkgs/commit/b7a77e033a24afb6455d2c3f60da264ec8f8a05c),
and the packages built from those templates (slinit, slinit-loginctl and
slinit-openrc-shims 4.4.0_1, slpam 1.11.0_2, and every package steps 1
and 3 below name) on the Sunlight mirror. Packages the same build
rebuilt only as dependencies (dbus, elogind, polkit and others) were not
published:

- step 1: gdm, lightdm and xdm name `pam_slinit.so`; slim and
  mate-screensaver drop their `pam_elogind.so` line (slim already
  includes `system-local-login`; a screen locker opens no session).
  Checked by applying the gdm and lightdm changes to their upstream
  sources (gdm 48.0, lightdm 1.33.1) and by reading `/etc/pam.d` in the
  built packages.
- step 3: kde-plasma, xfce4, gnome-shell, mate, lxqt, budgie-desktop and
  cinnamon-session depend on `slpam` instead of `elogind`. xorg-server
  was left alone: its `elogind` build option is off by default. `slpam`
  depends on `slinit>=4.3.0`, so the package cannot go while an slinit
  without the policy and rules stays.
- `loginctl` is a subpackage, `slinit-loginctl`, which conflicts with
  elogind: elogind owns `/usr/bin/loginctl` and `loginctl(1)` as well.

### Step 4, on one machine

On the demo VM (Plasma with SDDM), with the packages above installed
from a local repository, `xbps-remove elogind` succeeded, the initramfs
was regenerated, and after a reboot:

- the SDDM greeter had an active session and the ACLs on the card,
  sound and rfkill nodes;
- an ssh login and a `login(1)` login (started outside any session)
  each got a session with `XDG_SESSION_ID` and its own cgroup;
- a device whose ACL was cleared got it back from `udevadm trigger`
  through `73-slinit-seat-late.rules`;
- a Plasma Wayland session through a temporary SDDM autologin got the
  card and input devices in KWin, polkit's `allow_active` and
  `CanPowerOff`=yes;
- `slpam-audit` reported nothing.

What remains of elogind there is `libelogind`, outside this plan.

### GDM and LightDM on the same VM

GDM and GNOME were then installed on the same VM from the same branch
(gdm 48.0, gnome-shell 48.7; 82 packages, elogind not among them) and
started in place of SDDM for the test. The GDM greeter got a greeter
session on seat0 with the card and sound ACLs, and a GNOME Wayland
session through a temporary GDM autologin got an active session, the
card ACL and the card and input devices in gnome-shell.

The session's `Desktop` stayed empty: GDM opens the PAM session before it sends
`XDG_SESSION_DESKTOP` (gdm 48.0, `daemon/gdm-session.c`, where
`set_up_session_environment` runs in the start-program step), so a
module reading it at `pam_open_session`, as this one does, cannot see
it. Whether elogind's module fares differently was not checked.

LightDM (1.33.1 from the branch, with Void's GTK greeter) was tried the
same way: the greeter got a greeter session with the card ACL, and an
autologin into Plasma Wayland an active session with the card ACL and
KWin running. Its sessions show the tty as `tty/7`: LightDM's
`src/wayland-session.c` (1.33.1) formats the tty as `/dev/tty/%d`; the
VT number itself comes through as 7.

GDM, GNOME and LightDM were removed again and SDDM put back. XFCE, xdm
and slim were not tried, and no machine other than that VM.

> **Update 2026-12-24.** Where each step stands, as read on slpkgs'
> `next` at commit `4bc29a2` (tagged `next-2026-12-24-4bc29a263925`),
> slpam v1.16.0 and slinit v4.23.1. Only templates and repositories
> were read; no machine was looked at.
>
> - **Step 1, in the packages.**
>   [`pam-base`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/pam-base/files/system-login)
>   0.4_5 has `-session optional pam_slinit.so` in `system-login`;
>   [`sddm`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/sddm/template)
>   0.21.0_6 still rewrites the greeter's line with `vsed`;
>   [`gdm`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/gdm/template)
>   48.0_5 turns `pam_systemd.so` into `pam_slinit.so` and deletes the
>   `pam_elogind.so` lines in its `post_install`; lightdm 1.33.1_6
>   names `pam_slinit.so` in `patches/pam-modules.patch`, and xdm
>   1.1.17_3 in `files/xdm.pam`. mate-screensaver's stack was not read
>   again. The risk recorded under "Known risks" stands: the sddm and
>   gdm rewrites are still `vsed` calls.
> - **Step 2, in slinit.** The
>   [`slinit` template](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/slinit/template)
>   (4.23.1_1) installs slinit's bus policies, polkit actions and udev
>   rules, and its `slinit-loginctl` subpackage still conflicts with
>   `elogind`.
> - **Step 3, and past it.** The seven desktop packages named above
>   have `slpam` and no `elogind` in `depends`. Beyond what this plan
>   asked for,
>   [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/sunlight-base/template)
>   0.1_8 depends on `libslinit-login-elogind` (since 2026-11-30),
>   whose template declares `conflicts="elogind>=0 ..."`: the base
>   system is declared not to install beside the elogind package. The
>   `elogind` template itself is still in the tree, and the tree was
>   not searched as a whole for other packages that depend on it.
> - **Step 4, unchanged.** No verification after the one on the demo
>   VM is recorded: slpam's README at v1.16.0 still cites that VM, and
>   the 1.16.0 entry of its CHANGELOG says "No login on an installed
>   system was made for this release." Whether display-manager logins
>   work on any system other than that VM is therefore neither
>   confirmed nor refuted by anything read here.
>
> The status stays "active": the goal names logins that work, and
> what would show that on more than one machine, or automatically,
> does not exist yet
> ([requirement](../requirements/slpam-login-without-elogind.md)).

> **Update 2026-12-26.** Read again on slpkgs' `next` at
> `dcb005bf8cc8` (rebased since the note above; the tag
> `next-2026-12-24-4bc29a263925` still resolves, so the links above
> hold) and slinit v4.24.1. Of the eighteen templates this plan cites,
> three differ from `4bc29a2`: `slinit`, `slinit-services` and
> `sunlight-base` (`git diff --stat 4bc29a263925 next -- srcpkgs/<each>`).
>
> - **Step 1.** mate-screensaver, not read on 2026-12-24, was read:
>   the plan's own search,
>   `git grep -l pam_elogind next -- 'srcpkgs/*/files/*' 'srcpkgs/*/patches/*' 'srcpkgs/*/template'`,
>   prints three files (`gdm/patches/pam-turnstile-elogind.patch`,
>   `gdm/template`, `sddm/template`) and nothing under
>   mate-screensaver or slim. The two template hits are the rewrite
>   lines themselves; the gdm patch file was not read.
> - **Step 2.** The `slinit` template is 4.24.1_1 (was 4.23.1_1); it
>   still installs the bus policies, polkit actions and udev rules,
>   and `slinit-loginctl` still has `conflicts="elogind>=0"`. One gap
>   in what slinit took over was closed in v4.24.0 and was in no
>   inventory here: the static device nodes udev lists under
>   `/run/udev/static_node-tags/uaccess` (`/dev/snd/seq`,
>   `/dev/snd/timer`) now go to the user at the seat
>   ([slinit-logind(8) at v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/man/slinit-logind.8.md),
>   "since 4.24.0"; `cmd/slinit-logind/uaccess.go`).
> - **Step 3.** Unchanged for `sunlight-base` (0.1_8, same `depends`).
>   New on 2026-12-26: `sunlight-base-lts` 0.1_1, a base on slinit's
>   4.0 line, depends on neither `slpam` nor
>   `libslinit-login-elogind`, so the conflict with the elogind
>   package is declared by nothing on a system built from it. What
>   that means for the requirement is noted
>   [there](../requirements/slpam-login-without-elogind.md#open-the-lts-base).
> - **Step 4.** Unchanged: slpam has no release after v1.16.0 and its
>   README on `main` still cites the demo VM only.

> **Update 2026-12-27.** slpam v1.17.0, v1.17.1 and v1.17.2 were
> released on this date, so the last sentence above, that slpam has no
> release after v1.16.0, no longer holds. Read at slpam v1.17.2
> (`main` is the same commit, `58991a4`) and slpkgs' `next` at
> [`55db179`](https://github.com/sunlightlinux/slpkgs/tree/55db179adc71066df403616c9b988b9fad1f37e2).
> `next` was not rebased since `dcb005bf8cc8`: three templates differ,
> `slinit`, `slpam` and `slxbps` (`git diff --stat dcb005bf8cc8 next`).
>
> - **Step 1.** Unchanged: none of the PAM stacks and templates is
>   among the three, and the search for `pam_elogind` prints the same
>   three files. For whoever uses `slpam-audit` as the check this plan
>   relies on: 1.17.0 and 1.17.1 give a false warning, "libpam cannot be
>   read", on every Void or Sunlight system; 1.17.2 does not
>   ([CHANGELOG, 1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/CHANGELOG.md)).
> - **Step 2.** The
>   [`slinit` template](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/slinit/template)
>   is 4.25.0_1 (was 4.24.1_1); its lines that install the bus
>   policies, polkit actions and udev rules, and the
>   `conflicts="elogind>=0"` of `slinit-loginctl`, are as before.
>   slinit's own changes in 4.25.0 were not read for this note.
> - **Step 3.** The seven desktop packages, `sunlight-base` and
>   `sunlight-base-lts` are unchanged. The
>   [`slpam` template](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/slpam/template)
>   is 1.17.2_1 (was 1.16.0_1) with the same `depends`, and
>   `libslinit-login-elogind` has the same `conflicts`. The mirror's
>   index, fetched at 12:15 UTC, has 1.17.2_1 of `slpam` and its three
>   subpackages, and no package in it depends on `elogind` at run time.
> - **Step 4.** slpam's
>   [README](https://github.com/sunlightlinux/slpam/blob/v1.17.2/README.md#status)
>   still cites a demo VM only, and says that "no test suite covers a
>   display manager or a console login on a real VT". New is a manual
>   test on one demo VM on this date (kernel `nf19`, slinit 4.24.2),
>   recorded in a session log outside the repositories: a console
>   login on a VT (`login -f`, no password asked) and a restarted SDDM
>   greeter each got a session with 1.17.2_1, and so did an ssh login:
>   listed with class `user`, absent from the next listing (its details,
>   `Service=sshd` and `Remote=yes`, were printed on 1.17.1_1 only).
>   Whether the elogind package is installed on that VM was not checked
>   that day, as the log says.
>
>   Added later the same day: this note first said that nobody logged
>   in through the display manager as a user, and that no second
>   machine was shown. At 12:33 UTC a user logged in at
>   SDDM's greeter on a laptop, with slpam 1.17.2_1 and slinit
>   4.25.0_1, and got an active session of class `user`; the output,
>   pasted into the same log by the system's owner, is in
>   [the requirement](../requirements/slpam-login-without-elogind.md#level-1-on-an-installed-system).
>   It does not complete this step on a second machine: no console or
>   ssh login is recorded there, and whether the elogind package is
>   installed was not checked. There is still no automated check. How
>   this bears on the open items is in
>   [open work, item 5](project-open-work.md#5-slpam-on-real-logins).
>
>   Also later that day, `next` moved to
>   [`9814825`](https://github.com/sunlightlinux/slpkgs/tree/981482536d50d231853d5f73ed14b147042838b7),
>   which changes sddm only (0.21.0_6 to 0.21.0_7): its sessions now
>   carry a desktop name. The PAM files are the same, so step 1 is
>   unaffected.
>
>   Later still, `next` reached
>   [`5539538`](https://github.com/sunlightlinux/slpkgs/tree/5539538a820c45a659877f40fda2de22ee4fa0e0):
>   sddm 0.21.0_9, gdm 48.0_6 and lightdm 1.33.1_7 wait for every
>   graphics card before they start
>   ([the finding](../findings/slpkgs-sddm-started-before-the-second-gpu.md)).
>   Their PAM files are again the same (`diff -r` of the published
>   packages), so step 1 is unaffected.
>
> On `libelogind`, outside this plan:
> [LIBSLINIT-LOGIN.md at v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/LIBSLINIT-LOGIN.md)
> still leaves out sd-bus and sd-event. The same session log has
> polkitd, restarted on 1.17.1_1 with `libelogind.so.0` linked to the
> library, starting and answering `pkcheck`.
>
> The status stays "active", for the reason given on 2026-12-24.
