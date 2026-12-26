# Logging in on Sunlight does not depend on elogind

**Status:** partially met.

Sunlight's `pam-base` 0.4_5 puts `pam_slinit.so` on the console and ssh
login path
([`system-login`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/pam-base/files/system-login)),
so those logins register with slinit-logind and no elogind code runs;
sddm 0.21.0_3 does the same for its greeter
([`sddm/template`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/sddm/template)).

Both are on slpkgs' `next` branch since 2026-11-28 (until then this
line said the change was on no public branch, which was true); neither
was re-checked on a running machine. The gdm and lightdm greeters still
use `pam_elogind.so`. The elogind *package* is still installed and
still required. As of slpam v1.11.0 and slinit v4.1.0 / v4.0.6
(2026-11-28).

> **Update 2026-12-01.** The paragraph above is out of date in two
> places. Since 2026-11-29 the gdm, lightdm and xdm stacks on slpkgs'
> `next` name `pam_slinit.so` as well, and the desktop packages depend
> on `slpam` instead of elogind; on one demo VM `xbps-remove elogind`
> succeeded and SDDM, GDM, LightDM, ssh and `login(1)` logins each got
> a session
> ([the plan, Progress](../plans/slpam-dropping-the-elogind-package.md#progress-2026-11-28)).
> Both levels have therefore been met on one machine. The status stays
> "partially met": no automated check covers either level, and nothing
> records them on a second machine.

> **Update 2026-12-05.** The sddm revision named in the first paragraph
> is the one that was read, not the current one: on slpkgs' `next` at
> `1458fe5` the
> [template](https://github.com/sunlightlinux/slpkgs/blob/1458fe54e3dc4ebfbe657f61f3496f9fcd33ce42/srcpkgs/sddm/template)
> is 0.21.0_5 and still rewrites the greeter's session line to
> `pam_slinit.so` (its `vsed` line). Not re-checked on a running
> machine.

> **Update 2026-12-24.** Re-read at slpam v1.16.0 (2026-12-18), slinit
> v4.23.1 and slpkgs' `next` as tagged `next-2026-12-24-4bc29a263925`
> (commit `4bc29a2`). The status stays "partially met", for the reason
> the note of 2026-12-01 gives: slpam's
> [TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md#what-none-of-it-shows)
> still lists a display manager itself and a console login on a real
> VT as covered by no test, and the
> [1.16.0 entry](https://github.com/sunlightlinux/slpam/blob/v1.16.0/CHANGELOG.md)
> of its CHANGELOG says "No login on an installed system was made for
> this release." No record of either level on a second machine was
> found in slpam's README, TODO.md or CHANGELOG at that tag.
>
> What did change is on the package side, and it bears on level 2: the
> base system depends on a package that declares a conflict with
> elogind. See the note under "Level 2".

> **Update 2026-12-26.** slinit's newest tag is now
> [v4.24.1](https://github.com/sunlightlinux/slinit/tree/v4.24.1)
> (2026-12-26; v4.24.0 is of 2026-12-25); slpam's is still v1.16.0, and
> the three commits on its `main` since change no code
> (`git diff --stat v1.16.0 main -- src lib include tools tests Makefile`
> prints nothing). The status stays "partially met": the section of
> TESTING.md quoted above is untouched on slpam's `main`
> (`git diff v1.16.0 main -- docs/TESTING.md`). slpkgs' `next` was
> rebased twice since the note above and is at `dcb005bf8cc8`; what
> that changes is in the notes of this date below.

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
use, and makes the desktop packages depend on it.

The
[slpam DESIGN.md](https://github.com/sunlightlinux/slpam/blob/v1.12.0/docs/DESIGN.md#why-this-repository-exists)
states the problem (until 2026-12-05 this linked the same section in the
README at v1.11.0; it moved in v1.12.0, which adds `kde-plasma` to the
packages it names), and slinit's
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

> **Update 2026-12-02.** Re-read at slpam v1.14.0. The real-daemon job
> in
> [tests.yml](https://github.com/sunlightlinux/slpam/blob/v1.14.0/.github/workflows/tests.yml)
> now pins `SLINIT_TAG: v4.9.0` and adds the session-limit cases
> (`SLPAM_E2E_LIMITS=1`). What a display manager asks of slinit-logind
> is now covered against the real daemon
> (`test_a_display_manager_hands_its_vt_to_the_user`: greeter on seat0's
> VT, the user's session beside it, a second session refused); the
> display manager's own PAM stacks and VT switching are not
> ([TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.14.0/docs/TESTING.md#what-none-of-it-shows)).
> The two **no** rows above therefore still stand.

> **Update 2026-12-24.** Re-read at slpam v1.16.0. The two **no** rows
> still stand (TESTING.md, same section, at v1.16.0). The real-daemon
> job in
> [tests.yml](https://github.com/sunlightlinux/slpam/blob/v1.16.0/.github/workflows/tests.yml)
> pins `SLINIT_TAG: v4.11.0` (since slpam `91621cb`, first in v1.15.0),
> so the Varlink cases run there; slinit's newest tag is v4.23.1, and
> what slinit-logind changed after 4.11.0 is not run by slpam's CI.
> The jobs added since the table was written, among them
> `libelogind-differential` (libslinit-login against Void's libelogind
> 252.39) and `musl`, are listed in
> [TESTING.md, "In CI"](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md#in-ci).
> Whether those jobs passed on the v1.16.0 commit was not read for
> this update.

> **Update 2026-12-26.** The pin is the same on slpam's `main`
> (`git grep -n 'SLINIT_TAG:' main -- .github/workflows` gives
> `tests.yml:189: SLINIT_TAG: v4.11.0`), and slinit's newest tag is
> v4.24.1, so the distance has grown: `cmd/slinit-logind` has 23
> commits between v4.23.1 and v4.24.0 and one more to v4.24.1
> (`git rev-list --count <a>..<b> -- cmd/slinit-logind`), none of them
> run by slpam's CI. On slpam's `main` the "In CI" table has one more
> row than at v1.16.0, `triage` (it runs only when another job failed
> and writes a reading of the logs into the run's summary; "advice,
> not a gate"), and the text below it now also says `make fuzz-gcc` is
> not run. Whether the jobs passed was again not read.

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

What is known about installed systems rests on the packages, not on
a running machine. slpam's README
[Status](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md#status)
says that Sunlight's `pam-base` names `pam_slinit.so` in
`system-login`, so console and ssh logins go through it.

Since 2026-11-28 the package change can be read: `pam-base` 0.4_5 on slpkgs'
`next` has `-session optional pam_slinit.so` in
[`system-login`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/pam-base/files/system-login) and no
`pam_elogind.so` or `pam_dumb_runtime_dir.so` line (`git show` of the
file at `21a8fc3`). It was not re-checked on a running machine for
this document. The per-stack state, greeters
included, with sources, is in
[the plan, step 1](../plans/slpam-dropping-the-elogind-package.md#order-of-work-and-why-that-order).

### Level 2

Level 2 was not met when this was written.

> **Update 2026-12-01.** It has been met on one demo VM since
> 2026-11-29 (see the Status); no check exists beyond trying to remove
> the package.

The desktop packages whose `depends` block it, with the command that
lists them, are in
[the plan, step 3](../plans/slpam-dropping-the-elogind-package.md#order-of-work-and-why-that-order).

> **Update 2026-12-24.** On slpkgs' `next` (commit `4bc29a2`, tagged
> `next-2026-12-24-4bc29a263925`) the templates now declare a conflict
> between a package the base system depends on and the elogind package.
> This is read from the templates; no install was made and xbps was
> not run for this update.
>
> - [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/sunlight-base/template)
>   0.1_8 depends on `libslinit-login-elogind` (since the commit
>   "sunlight-base: depend on libslinit-login-elogind" of 2026-11-30).
> - That is a subpackage of
>   [`slpam`](https://github.com/sunlightlinux/slpkgs/blob/4bc29a263925abbef1ba4f6c8c2cd9aaac94c302/srcpkgs/slpam/template)
>   1.16.0_1. It installs `libelogind.so.0` as a link to slpam's
>   `libslinit-login.so.0`, and declares `replaces="libelogind>=0"` and
>   `conflicts="elogind>=0 ..."`.
> - The same template's `slpam` depends on `slinit>=4.3.0_1`, and the
>   seven desktop packages the plan's Progress names still have `slpam`
>   and no `elogind` in their `depends` (their templates at the same
>   commit).
>
> If xbps honours that conflict as its template comment expects, a
> system with `sunlight-base` cannot also have the elogind package.
> What is still recorded nowhere is the three logins of level 2 checked
> on a second system, and no automated check of it exists.

> **Update 2026-12-26.** The statement above is about `sunlight-base`
> and still holds for it on `next` at `dcb005bf8cc8`: version and
> `depends` are unchanged (0.1_8; only its header comment differs from
> `4bc29a2`). Since 2026-12-26 the tree has a second base package for
> which it does not hold. `sunlight-base-lts` 0.1_1 (with `slinit-lts`
> 4.0.7_1 and `slinit-lts-services` 20261226_1) has neither `slpam` nor
> `libslinit-login-elogind` in its `depends`; its template comment
> says why: "this line starts no slinit-logind", and slpam "needs
> slinit>=4.3.0", which xbps refuses beside slinit 4.0.x. On a system
> built from that base nothing declares a conflict with the elogind
> package, and `pam_slinit.so` cannot be installed. This requirement
> was written for the base with slinit's feature line; whether it is
> meant to cover the LTS base is not decided in any document read
> here. Read with `git show next:srcpkgs/sunlight-base-lts/template`;
> no install was made.

### A caveat on "works"

Session resource limits set through `pam_set_data()` are sent but not
enforced by a released slinit-logind (the enforcement was on slinit
`main` after v4.8.0 when this was written)
([spec, Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)).

> **Update 2026-12-01.** it was released on 2026-11-30 in v4.9.0

A system that relied on `pam_systemd` enforcing them loses that
silently. This does not affect logging in.

## Related

- [Spec: login sessions over login1](../specs/slpam-login-session-architecture.md)
- [Plan: dropping the elogind package](../plans/slpam-dropping-the-elogind-package.md)
- Findings showing level 1 was not met, now fixed:
  [the session FIFO closed under elogind](../findings/slpam-closed-fifo-ended-elogind-sessions.md),
  [a wedged bus hung every login](../findings/slpam-wedged-dbus-hung-every-login.md),
  [untrusted strings and bus address](../findings/slpam-untrusted-strings-and-bus-address.md)
