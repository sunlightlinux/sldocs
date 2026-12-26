# Logging in on Sunlight does not depend on elogind

**Status:** partially met.

The packages put `pam_slinit.so` on every login path this page names,
and the base system depends on a package that conflicts with elogind.
What keeps the status at "partially met" is the evidence: no automated
test logs in through a display manager or on a real VT, the only
installed system on record is one demo VM in November 2026, and since
2026-12-26 there is a second base system the requirement may or may not
be meant to cover.

Re-read on 2026-12-26 (UTC) at these refs:

| Repository | Ref |
|------------|-----|
| slpam | tag `v1.16.0` (2026-12-18) and `main` at `c22fbb5` |
| slinit | tag `v4.24.1` (2026-12-26) |
| slpkgs | `next` at `dcb005bf8cc8` (2026-12-26) |
| slinstaller, sldist | tag `v2.12.0`; `main` at `7e2f141` |

Everything below was read from those trees with `git show` and
`git grep`. Nothing was installed, booted or logged in to for this
page, xbps was not run, and no CI result was read (see
[CI results](#ci-results-were-not-read)).

## What is required

The requirement has two levels.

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

Whether "a Sunlight system" includes one built from the
`sunlight-base-lts` base is open; see
[Open: the LTS base](#open-the-lts-base).

## Who needs it, and why

Sunlight runs slinit as PID 1 and slinit-logind as the login1 daemon:
`slinit-services` ships the `logind` service and its bus policy
(`files/services/logind`, `files/dbus/slinit-logind.conf` on slpkgs'
`next`). A second login1 implementation installed beside the one in
use, with the desktop packages depending on it, is what this
requirement removes.

slpam's
[DESIGN.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/DESIGN.md#why-this-repository-exists)
states the problem, and slinit's
[roadmap](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/roadmap.md)
records the module as shipped ("no elogind code runs at login") and
the rest as distribution work.

When this conflicts with other requirements, security comes first. The
login path is the only way into the machine, so a migration step that
could lock users out or make a session wrongly "active" waits.

## How it is verified

### Level 1 in slpam's tests

What each suite runs is described in slpam's
[TESTING.md](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md);
this table only says which login path has a test.

| Path | What proves it | Tested | Where |
|------|----------------|--------|-------|
| Module calls, fallbacks, failure paths | a PAM application against a mock login1 | yes | `make e2e`; CI job `e2e` |
| Module against the real slinit-logind | the same cases, daemon built from `SLINIT_TAG` | yes | CI job `real-daemon` |
| Module against elogind (half-migrated system) | the same cases, Alpine 3.22's elogind | yes | CI job `elogind` |
| `login(1)` on a pty | `login -f` with the module in `/etc/pam.d/login` | yes | `make integration`; `real-daemon` |
| `sshd` | `ssh` to a local `sshd`, module in `/etc/pam.d/sshd` | yes | `make integration`; `real-daemon` |
| What a display manager asks of slinit-logind | greeter on seat0's VT, then the user on it | yes | `real-daemon` |
| Console login on a real VT | nothing | **no** | |
| A display manager itself | nothing | **no** | |
| X display to VT lookup against a real server | nothing | **no** | |

The three **no** rows are slpam's own statement:
[TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md#what-none-of-it-shows)
says those "take Sunlight on hardware or a VM", and that a display
manager's "own PAM stacks and its VT switching are not" covered. The
section is the same on `main`
(`git diff v1.16.0 slgh/main -- docs/TESTING.md` touches only "In CI").
The display-manager row that says yes is the case
`test_a_display_manager_hands_its_vt_to_the_user` in
`tests/e2e/run.py`: it plays the display manager's calls, it does not
run one.

### The CI jobs, and the slinit they test against

`.github/workflows/tests.yml` at v1.16.0 has nine jobs: `build`,
`static-analysis`, `e2e`, `real-daemon`, `elogind`,
`libelogind-differential`, `audit-differential`, `fuzz` and `musl`
(the keys under `jobs:` in the file; what each runs is in
[TESTING.md, "In CI"](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/TESTING.md#in-ci)).
On `main` at `c22fbb5` there is a tenth, `triage`, which runs only
when another job failed and is, in TESTING.md's words, "advice, not a
gate".

The `real-daemon` job builds slinit-logind from a pinned tag:

```
$ git grep -n 'SLINIT_TAG:' v1.16.0 slgh/main -- .github/workflows
v1.16.0:.github/workflows/tests.yml:189:      SLINIT_TAG: v4.11.0
slgh/main:.github/workflows/tests.yml:189:      SLINIT_TAG: v4.11.0
```

slinit's newest tag is v4.24.1. Between the two,
`git rev-list --count v4.11.0..v4.24.1 -- cmd/slinit-logind` counts
179 commits to slinit-logind, none of which slpam's CI runs. The "yes"
rows against the real daemon are therefore about slinit-logind 4.11.0,
not about the one Sunlight ships.

### CI results were not read

Whether the jobs passed on the v1.16.0 commit (`ea784a4`) or on `main`
is not claimed here. On 2026-12-26 `gh run list -R sunlightlinux/slpam`
returned an empty list and the check-runs API returned
`total_count: 0` for both commits. slpam's
[CHANGELOG, 1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/CHANGELOG.md)
says the real-daemon cases "passed in CI on the commit before the cut"
and that "No login on an installed system was made for this release."

### Level 1 in the packages

What the packages on slpkgs' `next` at `dcb005bf8cc8` install on each
path. All of it is read from templates, patches and files in
`srcpkgs/`; no built package was unpacked.

| Path | Package (version) | What it does to its PAM files |
|------|-------------------|-------------------------------|
| Console, ssh | `pam-base` 0.4_5 | `system-login` has `-session optional pam_slinit.so` |
| SDDM | `sddm` 0.21.0_6 | rewrites the `pam_elogind.so` line of `sddm-greeter` to `pam_slinit.so` |
| GDM | `gdm` 48.0_5 | in every file: `pam_systemd.so` becomes `pam_slinit.so`, `pam_elogind.so` lines are deleted |
| LightDM | `lightdm` 1.33.1_6 | patch adds `pam_slinit.so` to `lightdm`, `lightdm-autologin`, `lightdm-greeter` |
| xdm | `xdm` 1.1.17_3 | ships its own `xdm.pam` ending in `pam_slinit.so` |

Details the table leaves out:

- **Console and ssh.**
  [`system-login`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/pam-base/files/system-login)
  is the only file under `srcpkgs/pam-base` that names the module
  (line 18), and none there names `pam_elogind.so` or
  `pam_dumb_runtime_dir.so`. `system-local-login` and
  `system-remote-login` include it; `util-linux`'s `login.pam`
  includes the first and `openssh`'s `sshd.pam` the second.
- **SDDM.** The
  [template](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/sddm/template)
  changes only the greeter's file. What SDDM's own `sddm` and
  `sddm-autologin` files contain comes from its source and was not
  read here.
- **GDM.** The
  [template](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/gdm/template)'s
  comment says the user stacks reach the module through
  `system-local-login`; those files are GDM's own and were not read
  here.
- **LightDM.** The
  [patch](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/lightdm/patches/pam-modules.patch)
  keeps a `-session optional pam_systemd.so` line after the new one.
- **The whole tree.** `git grep -l pam_elogind dcb005bf8cc8 -- srcpkgs`
  lists three files: the sddm and gdm templates, where it is the text
  being replaced, and a gdm patch whose context line names it.

Every one of these lines is `-session optional`, so a system without
the module logs in with no session and no message. The module comes
from the `slpam` package, and `sunlight-base` does not depend on it:
`git grep -w slpam` over the templates finds it in the `depends` of
the seven desktop metapackages (see level 2) and otherwise only in
comments. It gets
onto a system without a desktop because the installers name it:
slinstaller v2.12.0 has it in `defaultPackages`
([`main.go`](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/cmd/slinstaller/main.go),
with a test whose comment says "without slpam a login opens no session
at all, silently"), and sldist's `live-minimal` and `live-kde-minimal`
[images](https://github.com/sunlightlinux/sldist/tree/7e2f141b03696523cd7c4e3ff223eeaef92b92bc/images)
list it beside `sunlight-base`. A system assembled by hand from
`sunlight-base` alone would not meet level 1 on the console.

Build-time use of elogind's headers (`elogind-devel` in the
`makedepends` of sddm, gdm, gnome-shell and cinnamon-session, and
gdm's `-Dlogind-provider=elogind`) is outside this requirement.

### Level 1 on an installed system

The check is the one in slpam's
[MIGRATING.md, step 3](https://github.com/sunlightlinux/slpam/blob/v1.16.0/docs/MIGRATING.md#3-check):

- `slpam-audit` prints no note about `pam_elogind.so`;
- `XDG_SESSION_ID` is set in a new login and appears in `ListSessions`.

Run `grep -rl pam_elogind /etc/pam.d` to find any stack still naming
the old module.

The one installed system on record is the demo VM of
[the plan, Progress](../plans/slpam-dropping-the-elogind-package.md#progress-2026-11-28):
SDDM, GDM, LightDM, ssh and `login(1)` logins each got a session
there. slpam's
[README, Status](https://github.com/sunlightlinux/slpam/blob/v1.16.0/README.md#status)
cites the same VM and no other. No second machine is recorded in
either place, and none was tried for this page.

### Level 2

Read from the templates on slpkgs' `next` at `dcb005bf8cc8`:

- [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/sunlight-base/template)
  0.1_8 depends on `libslinit-login-elogind`.
- That is a subpackage of
  [`slpam`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/slpam/template)
  1.16.0_1. It installs `libelogind.so.0` as a link to
  `libslinit-login.so.0` and declares `replaces="libelogind>=0"` and
  `conflicts="elogind>=0 ..."`.
- `slpam` itself depends on `slinit>=4.3.0_1`.
- Seven desktop metapackages have `slpam` in `depends` and no
  `elogind`: gnome-shell, kde-plasma, xfce4, mate, lxqt,
  budgie-desktop and cinnamon-session.
- `slinit-loginctl`, a subpackage of `slinit` 4.24.1_1, also declares
  `conflicts="elogind>=0"`.

If xbps honours the conflict as the slpam template's comment expects
("xbps therefore refuses it on a system where something would
break"), a system with `sunlight-base` cannot also have the elogind
package. That was not tried here. The `elogind` template (252.39_2)
is still in the tree, so the package can still be built.

On a running system level 2 has been met once: on the demo VM,
`xbps-remove elogind` succeeded and the logins above were made after
it
([the plan, Step 4](../plans/slpam-dropping-the-elogind-package.md#step-4-on-one-machine)).
No automated check of level 2 exists, and the three logins are
recorded on no second system.

### Open: the LTS base

Since 2026-12-26 slpkgs' `next` has a second base,
[`sunlight-base-lts`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/sunlight-base-lts/template)
0.1_1, with `slinit-lts` 4.0.7_1 and `slinit-lts-services`
20261226_1. Neither level can hold on it as written:

- Its `depends` has neither `slpam` nor `libslinit-login-elogind`.
  The template's comment gives the reasons: "this line starts no
  slinit-logind", and slpam "needs slinit>=4.3.0", which xbps refuses
  beside slinit 4.0.x.
- `slinit-lts-services` takes the `logind` service out. Its comment:
  "A login here is a plain PAM login: no seat, no session, no
  /run/user/<uid>."
- Nothing in that base declares a conflict with the elogind package,
  and its comment says a package that wants libelogind "gets Void's,
  by name, as on Void".
- The same comment calls it "a base for a server or a console
  machine": the seven desktop metapackages cannot be installed on it.

So on that base no elogind code runs at login either (no stack in
`pam-base` names it), but no session is registered, which level 1
asks for; and nothing keeps the elogind package off, which level 2
asks for.

**This is a decision for the owner, not made here:** either the
requirement is scoped to the base with slinit's feature line, and says
so, or it covers the LTS base and is unmet there by design. No
document read for this page decides it. The status above is given for
`sunlight-base`.

### A caveat on "works"

Session resource limits set through `pam_set_data()` are enforced by
slinit-logind from v4.9.0 (2026-11-30; "Session limits" in slinit's
CHANGELOG at v4.24.1, under 4.9.0). An older slinit-logind accepts
and ignores them
([spec, Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)).
This does not affect logging in.

## Related

- [Spec: login sessions over login1](../specs/slpam-login-session-architecture.md)
- [Plan: dropping the elogind package](../plans/slpam-dropping-the-elogind-package.md)
- [Requirement: the slinit 4.0 line takes fixes only](slinit-lts-fixes-only.md),
  the line the LTS base is built on
- Findings showing level 1 was not met, now fixed:
  [the session FIFO closed under elogind](../findings/slpam-closed-fifo-ended-elogind-sessions.md),
  [a wedged bus hung every login](../findings/slpam-wedged-dbus-hung-every-login.md),
  [untrusted strings and bus address](../findings/slpam-untrusted-strings-and-bus-address.md)

## What changed in this page

Statements of earlier versions that stopped holding or were wrong.
The earlier text and its dated notes are in this file's git history
up to sldocs commit `8ab6441`.

| Earlier statement | Now | Since |
|-------------------|-----|-------|
| The gdm and lightdm greeters use `pam_elogind.so` | gdm, lightdm and xdm name `pam_slinit.so` | slpkgs `next` of 2026-11-29 |
| The elogind package is installed and required | no desktop metapackage depends on it; the base depends on a package that conflicts with it | 2026-11-29; conflict read 2026-12-24 |
| Level 2 was not met | met once, on one demo VM | 2026-11-29 |
| sddm is 0.21.0_3 (later 0.21.0_5) | 0.21.0_6, same rewrite of the greeter line | `next` at `dcb005bf8cc8` |
| CI pins `SLINIT_TAG: v4.0.6` (later v4.9.0) | v4.11.0 | slpam `91621cb`, in v1.15.0 |
| slinit-logind has 23 + 1 commits since v4.23.1 that CI does not run | counted from the pin instead: 179 from v4.11.0 to v4.24.1 | this rewrite |
| Session limits are not enforced by a released slinit-logind | enforced | slinit v4.9.0, 2026-11-30 |
| slinit's roadmap records the package as still needed | it records the rest as distribution work | roadmap at v4.24.1 |
| The level-1 table had seven rows, two of them "no" | nine rows, three "no": the X display lookup is its own row, the display-manager calls against the real daemon are a "yes" row | slpam v1.13.0 for the new case |

Added in this rewrite, not in any earlier version: that `sunlight-base`
does not itself depend on `slpam`, and the per-package table of PAM
files. Dropped: the date (2026-11-30) of the commit "sunlight-base: depend
on libslinit-login-elogind". `next` is force-pushed, and at
`dcb005bf8cc8` that commit carries the date of the last rebase
(`be6bc1ca71c`, 2026-12-26), so the original date cannot be read
there.
