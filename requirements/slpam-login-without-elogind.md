# Logging in on Sunlight does not depend on elogind

**Status:** partially met. Console and ssh logins register their
sessions through `pam_slinit.so` and slinit-logind, with no elogind code
running. Display-manager greeter stacks are only partly migrated, and
the elogind *package* is still installed and still required. As of slpam
v1.11.0 and slinit v4.1.0 / v4.0.6 (2026-11-28).

## What is required

The requirement has two levels. Only the first is close to met.

1. **No elogind code runs at login.** On a Sunlight system, a console
   login, an ssh login and a display-manager login (greeter and user
   session) each register a session through `pam_slinit.so` with
   slinit-logind. `XDG_SESSION_ID` is then set in the session and names
   a session that slinit-logind lists. No PAM stack on those paths
   loads `pam_elogind.so`.
2. **The elogind package is not installed.** The same three logins
   work on a system where `xbps-query elogind` finds nothing. (The
   `libelogind` library is a separate matter; see the
   [plan](../plans/slpam-dropping-the-elogind-package.md).)

## Who needs it, and why

Sunlight runs slinit as PID 1 and slinit-logind as the login1 daemon.
elogind's daemon is already not running on Sunlight. The package stays
only for what it ships besides the daemon: `pam_elogind.so` above all.
That keeps a second login1 implementation installed next to the one in
use, and makes the desktop packages depend on it. The
[slpam README](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#why-this-repository-exists)
states the problem, and slinit's
[roadmap](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md)
records the module as shipped and the package as still needed.

When this conflicts with other requirements, security comes first. The
login path is the only way into the machine, so a migration step that
could lock users out or make a session wrongly "active" waits.

## How it is verified

### Level 1, by login path

| Path | Automated check | Covered? |
|------|-----------------|----------|
| Module calls, fallbacks, exported variables, failure paths | `make e2e` in slpam: a real PAM application against a mock login1 on a private bus | yes |
| Module against the real slinit-logind | `make e2e` with `SLPAM_E2E_LOGIND`, in a privileged container. slpam CI builds slinit-logind from the tag pinned in `.github/workflows/tests.yml` (`SLINIT_TAG: v4.0.6` at slpam v1.11.0) | yes |
| Module against elogind, for half-migrated systems | the same, with `SLPAM_E2E_ELOGIND`. CI uses Alpine 3.22's elogind 252 | yes |
| `login(1)` on a pty | `make integration`: the module installed in `/etc/pam.d/login`, against slinit-logind, in a container | yes |
| `sshd` | `make integration`, `/etc/pam.d/sshd`, `ssh` to a local `sshd` | yes |
| Display manager (greeter, then user session) | none | **no** |
| Console login on a real VT, and the X display to VT lookup against a real server | none | **no** |

slpam's README describes what each suite covers
([Testing](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#testing)).
The CI results for the v1.11.0 commit could not be read from GitHub
when this was written (`gh run list` returned nothing), so this
document does not claim that they passed.

### Level 1 on an installed system

The check is the one in
[MIGRATING.md, step 3](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/MIGRATING.md#3-check):

- `slpam-audit` prints no note about `pam_elogind.so`;
- `XDG_SESSION_ID` is set in a new login and appears in `ListSessions`.

Run `grep -rl pam_elogind /etc/pam.d` to find any stack still naming
the old module.

What is known about the state of installed systems:

- **Console and ssh.** slpam's README
  [Status](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#status)
  says that Sunlight's `pam-base` 0.4 names `pam_slinit.so` in
  `system-login`, so console and ssh logins go through it. The Sunlight
  package change that does this is not yet on a pushed branch of
  [slpkgs](https://github.com/sunlightlinux/slpkgs), so it cannot be
  linked. The pushed `mainline-check` branch still carries Void's stack
  with `pam_elogind.so`
  ([`pam-base/files/system-login`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/pam-base/files/system-login)).
  This was not re-checked on a running machine for this document.
- **Greeters.** Void's greeter stacks name `pam_elogind.so` directly
  (MIGRATING.md lists `gdm-launch-environment`, `lightdm`,
  `lightdm-greeter` and `sddm-greeter`). On the pushed tree, gdm's
  template rewrites `pam_systemd.so` to `pam_elogind.so`
  ([`gdm/template`](https://github.com/sunlightlinux/slpkgs/blob/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs/gdm/template)).
  slpam's README Status and TODO record `sddm-greeter` as still naming
  `pam_elogind.so` on the demo machine. A local, unpushed Sunlight
  change to the sddm package moves its greeter to `pam_slinit.so`. It
  is not yet verifiable from a public source.

### Level 2

Level 2 is not met, and no check exists beyond trying to remove the
package. On the pushed slpkgs tree, `gnome-shell`, `xfce4` and
`kde-plasma` list `elogind` in `depends`, so removing it takes the
desktop with it. Verify with
`grep -n elogind srcpkgs/{gnome-shell,xfce4,kde-plasma}/template` at
[`6dcf0aa`](https://github.com/sunlightlinux/slpkgs/tree/6dcf0aa0ff33fc01cda56d3520b68561876d75e9/srcpkgs).

### A caveat on "works"

Session resource limits set through `pam_set_data()` are sent but not
enforced by slinit-logind
([spec, Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)).
A system that relied on `pam_systemd` enforcing them loses that
silently. This does not affect logging in.

## Related

- [Spec: login sessions over login1](../specs/slpam-login-session-architecture.md)
- [Plan: dropping the elogind package](../plans/slpam-dropping-the-elogind-package.md)
- Findings showing level 1 was not met, now fixed:
  [the session FIFO closed under elogind](../findings/slpam-closed-fifo-ended-elogind-sessions.md),
  [a wedged bus hung every login](../findings/slpam-wedged-dbus-hung-every-login.md),
  [untrusted strings and bus address](../findings/slpam-untrusted-strings-and-bus-address.md)
