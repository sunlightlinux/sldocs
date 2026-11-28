# Dropping the elogind package from Sunlight

**Status:** active; step 1 partly done · **Horizon:** none. No release
or date is recorded for it in any repository.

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
   - `pam-base` `system-login`: done in Sunlight's package delta (slpam
     README, Status). That delta is not on a pushed slpkgs branch yet;
     the pushed `mainline-check` still carries Void's stack with
     `pam_elogind.so`
     ([`pam-base/files/system-login`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/pam-base/files/system-login)).
     slpam's
     [TODO.md, section 5](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md)
     records a second pam-base item: a `pam_dumb_runtime_dir.so` line
     after the module, which undoes an area's runtime directory where
     that module is installed.
   - `sddm-greeter`: changed in a local, unpushed sddm package revision.
     slpam's TODO still lists it as open on the demo machine.
   - gdm: not done. The template rewrites its stacks to
     `pam_elogind.so`
     ([`gdm/template`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/gdm/template)).
   - lightdm, xdm, slim, mate-screensaver: their stacks, patches or
     templates on the pushed tree name `pam_elogind.so`
     (`git grep -l pam_elogind 6dcf0aa -- 'srcpkgs/*/files/*'
     'srcpkgs/*/patches/*' 'srcpkgs/*/template'`; lightdm's comes from
     `srcpkgs/lightdm/patches/pam-modules.patch`). Whether Sunlight ships them at all has not
     been checked.

   Pushing the slpkgs delta comes first within this step. Until it is
   pushed, none of this step is reviewable.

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
- **Enforcing session resource limits in slinit-logind.** elogind
  refuses limits too, so dropping it loses nothing here.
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
  Void's void-packages tree.**
  Sunlight's changes to `pam-base` and `sddm` are a delta on top of
  Void's templates. A Void change to the line that the delta rewrites
  could quietly undo the migration. `slpam-audit` on a freshly built
  image is the check that would catch it. Whether the sddm template's
  `vsed` fails the build when its pattern no longer matches has not
  been checked.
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
