# Logging in on Sunlight does not depend on elogind

**Status:** partially met.

The packages put `pam_slinit.so` on every login path this page names,
and the base system depends on a package that conflicts with elogind.
What keeps the status at "partially met" is the evidence:

- no automated test logs in through a display manager or on a real VT;
- every login on an installed system that is on record was made by
  hand: on one demo VM in November 2026 and on 2026-12-27, and on a
  laptop on 2026-12-27;
- one login by a user at a display manager's greeter is on record, on
  that laptop, through SDDM. The console and ssh logins are not
  recorded there, nor whether the elogind package is installed;
- since 2026-12-26 there is a second base system the requirement may or
  may not be meant to cover.

Re-read on 2026-12-27 (UTC) at these refs:

| Repository | Ref |
|------------|-----|
| slpam | tag `v1.17.2` (2026-12-27), which is also `main` (`58991a4`) |
| slinit | tag `v4.25.0` (2026-12-27) |
| slpkgs | `next` at `5539538a820c` (2026-12-27), read in three steps, see below |
| slinstaller, sldist | tag `v2.12.0`; `main` at `7e2f141` (both unchanged since the last re-read) |
| Sunlight mirror | `x86_64-repodata` last modified 2026-12-27 16:00:10 GMT (12:52:51 GMT at the second step) |

slpkgs was read at `55db179adc71`, and `next` moved by one commit later
the same day. `git diff --stat 55db179adc71 981482536d50` shows two
files, both under `srcpkgs/sddm`, so only sddm was read again; the
links to the other templates stay at the first commit.

Third step, the same day: `next` was rebased by the sync with Void and
then got six commits of Sunlight's (slinit twice, sddm twice, gdm and
lightdm), ending at `5539538a820c`. For the packages this page reads
(`git diff --stat 981482536d50 5539538a820c -- srcpkgs/pam-base
srcpkgs/sddm srcpkgs/gdm srcpkgs/lightdm srcpkgs/xdm
srcpkgs/sunlight-base srcpkgs/slpam srcpkgs/util-linux
srcpkgs/openssh`) the difference is eight files under `srcpkgs/sddm`,
`srcpkgs/gdm` and `srcpkgs/lightdm`: their start scripts, lightdm's
service, one new file and three revisions. It is about when the display
manager starts, not about PAM;
[the finding](../findings/slpkgs-sddm-started-before-the-second-gpu.md) has the reason. The rest of the tree was not compared, so
the links to `55db179adc71` and `981482536d50` below stay where they
were, and statements about other packages are as of those commits.

The repositories were read with `git show` and `git grep`. From the
public mirror the index and eleven packages were downloaded and
unpacked, not installed. No machine was touched for this page: the
logins of 2026-12-27 are quoted from a session log (see
[Level 1 on an installed system](#level-1-on-an-installed-system)).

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
[DESIGN.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/DESIGN.md#why-this-repository-exists)
states the problem, and slinit's
[roadmap](https://github.com/sunlightlinux/slinit/blob/v4.25.0/doc/roadmap.md)
records the module as shipped ("no elogind code runs at login") and
the rest as distribution work.

When this conflicts with other requirements, security comes first. The
login path is the only way into the machine, so a migration step that
could lock users out or make a session wrongly "active" waits.

## How it is verified

### Level 1 in slpam's tests

What each suite runs is described in slpam's
[TESTING.md](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md);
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
[TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md#what-none-of-it-shows)
says those "take Sunlight on hardware or a VM", and that a display
manager's "own PAM stacks and its VT switching are not" covered. The
section is word for word the one of v1.16.0. "No" here means no
automated test; what was done by hand is under
[Level 1 on an installed system](#level-1-on-an-installed-system).
The display-manager row that says yes is the case
`test_a_display_manager_hands_its_vt_to_the_user` in
`tests/e2e/run.py`: it plays the display manager's calls, it does not
run one.

### The CI jobs, and the slinit they test against

`.github/workflows/tests.yml` at v1.17.2 has ten jobs: `build`,
`static-analysis`, `e2e`, `real-daemon`, `elogind`,
`libelogind-differential`, `audit-differential`, `fuzz`, `musl` and
`triage` (the keys under `jobs:` in the file; what each runs is in
[TESTING.md, "In CI"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md#in-ci)).
`triage` runs only when another job failed and is, in TESTING.md's
words, "advice, not a gate".

The `real-daemon` job builds slinit-logind from a pinned tag:

```
$ git grep -n 'SLINIT_TAG:' v1.17.2 -- .github/workflows
v1.17.2:.github/workflows/tests.yml:210:      SLINIT_TAG: v4.24.2
```

That is one release behind slinit's newest tag, v4.25.0, which is also
what the mirror ships (`slinit-4.25.0_1`). Between the two,
`git rev-list --count v4.24.2..v4.25.0 -- cmd/slinit-logind` counts 29
commits to slinit-logind that slpam's CI does not run. The "yes" rows
against the real daemon are therefore about slinit-logind 4.24.2.

### CI results

Read on 2026-12-27 with `gh run list -R sunlightlinux/slpam` and
`gh api repos/sunlightlinux/slpam/actions/runs/<id>/jobs`. On the
commit tagged v1.17.2 (`58991a4`):

- "slpam tests", run 52102752942: every job succeeded, and `triage` was
  skipped, as it is when nothing failed.
- "Tarball verification", run 52104822791, on the tag: succeeded.

In the `real-daemon` job's log the end-to-end cases end with
"Ran 219 tests" and "OK (skipped=15)", with
`test_a_display_manager_hands_its_vt_to_the_user` among those that ran,
and the `login(1)` and `sshd` cases with "Ran 8 tests" and "OK".

### Level 1 in the packages

What the packages install on each path, read twice: from templates,
patches and files in `srcpkgs/` on slpkgs' `next` at `981482536d50`,
and from `/etc/pam.d` inside the packages of the same versions on the
public mirror (`tar xf <package>.xbps './etc/pam.d/*'`). The two agree.
The versions in the table are those at `5539538a820c`; for sddm, gdm
and lightdm, `/etc/pam.d` in the package published at that commit is
the same as in the one read first (`diff -r`: sddm 0.21.0_7 and
0.21.0_9, gdm 48.0_5 and 48.0_6, lightdm 1.33.1_6 and 1.33.1_7).

| Path | Package (version) | What it does to its PAM files |
|------|-------------------|-------------------------------|
| Console, ssh | `pam-base` 0.4_5 | `system-login` has `-session optional pam_slinit.so` |
| SDDM | `sddm` 0.21.0_9 | rewrites the `pam_elogind.so` line of `sddm-greeter` to `pam_slinit.so` |
| GDM | `gdm` 48.0_6 | in every file: `pam_systemd.so` becomes `pam_slinit.so`, `pam_elogind.so` lines are deleted |
| LightDM | `lightdm` 1.33.1_7 | patch adds `pam_slinit.so` to `lightdm`, `lightdm-autologin`, `lightdm-greeter` |
| xdm | `xdm` 1.1.17_3 | ships its own `xdm.pam` ending in `pam_slinit.so` |

Details the table leaves out:

- **Console and ssh.**
  [`system-login`](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/pam-base/files/system-login)
  is the only file under `srcpkgs/pam-base` that names the module
  (line 18), and none there names `pam_elogind.so` or
  `pam_dumb_runtime_dir.so`. `system-local-login` and
  `system-remote-login` include it; `/etc/pam.d/login` (util-linux
  2.41.4_3) includes the first and `/etc/pam.d/sshd` (openssh 10.6p2_3)
  the second.
- **SDDM.** The
  [template](https://github.com/sunlightlinux/slpkgs/blob/981482536d50d231853d5f73ed14b147042838b7/srcpkgs/sddm/template)
  changes the session module only in the greeter's file. In the
  published package, `sddm` includes `system-login` and
  `sddm-autologin` includes `system-local-login`, so the user's session
  reaches the module through `pam-base`. The files in `/etc/pam.d` are
  the same in 0.21.0_6 and 0.21.0_7, and in 0.21.0_7 and 0.21.0_9
  (`diff -r` of the published packages; 0.21.0_8 was not unpacked).
- **SDDM and the session's desktop.** Up to 0.21.0_6 a session started
  by SDDM was registered with no desktop. SDDM v0.21.0 sets
  `XDG_SESSION_DESKTOP` only
  [under `#ifdef HAVE_SYSTEMD`](https://github.com/sddm/sddm/blob/v0.21.0/src/daemon/Display.cpp#L443-L445),
  and the template builds it with `-DNO_SYSTEMD=ON -DUSE_ELOGIND=ON`,
  which defines `HAVE_ELOGIND` instead. The module takes the desktop
  from that variable or from its `desktop=` argument
  ([pam_slinit(8)](https://github.com/sunlightlinux/slpam/blob/v1.17.2/man/pam_slinit.8)).
  0.21.0_7 adds
  [`xdg-session-desktop.patch`](https://github.com/sunlightlinux/slpkgs/blob/981482536d50d231853d5f73ed14b147042838b7/srcpkgs/sddm/patches/xdg-session-desktop.patch),
  which sets the variable in both builds. The published binaries agree:
  `strings -el` finds the name in 0.21.0_7 and not in 0.21.0_6. The
  session log has both tried on the demo VM with a temporary autologin
  into Plasma: no desktop with 0.21.0_6; `Desktop=KDE`, and
  `XDG_SESSION_DESKTOP=KDE` in the session's processes, with 0.21.0_7.
- **GDM.** The
  [template](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/gdm/template)'s
  comment says the user stacks reach the module through
  `system-local-login`. In the published package they do:
  `gdm-password`, `gdm-autologin`, `gdm-fingerprint` and
  `gdm-smartcard` include it, and `gdm-launch-environment`, the
  greeter's, names `pam_slinit.so` itself.
- **LightDM.** The
  [patch](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/lightdm/patches/pam-modules.patch)
  keeps a `-session optional pam_systemd.so` line after the new one.
- **The whole tree.** `git grep -l pam_elogind 981482536d50 -- srcpkgs`
  lists three files, and the same three at `5539538a820c`: the sddm and gdm templates, where it is the text
  being replaced, and a gdm patch whose context line names it. None of
  the PAM files read from the published packages names it.
- **What was not read.** Only the packages named here were unpacked;
  other display managers in the tree were not looked at.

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
[MIGRATING.md, step 3](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/MIGRATING.md#3-check):

- `slpam-audit` prints no note about `pam_elogind.so`;
- `XDG_SESSION_ID` is set in a new login and appears in `ListSessions`.

Run `grep -rl pam_elogind /etc/pam.d` to find any stack still naming
the old module.

Two installed systems are on record: a demo VM, twice, and a laptop,
once.

**2026-12-27, the demo VM, the published 1.17.2_1 packages**, with
slinit 4.24.2 and a 7.3.0 kernel. The record is the log of the session
that made the release. It is in no repository, so a reader cannot check
it, and the test was done by hand.

| Path | What was done | What was seen |
|------|---------------|---------------|
| ssh | a login | a session, listed with class `user`; released (absent from the next listing) |
| Console | `login -f` for an ordinary user on VT 5 | `Class=user`, `Seat=seat0`, `VTNr=5`, `XDG_*` right; session and cgroup gone at logout |
| Display manager | SDDM restarted | a new active greeter session (`Class=greeter`, `Type=x11`); the old one released |
| `slpam-audit` | run on the system | no error, warning or note |

What that test does not show:

- Nobody logged in through the display manager on the VM in that test.
  The laptop's login, below, is the one on record.
- `login -f` asks for no password, and it was started by hand, not by
  the getty.
- GDM, LightDM and xdm were not started.
- The details of the ssh session were not printed on 1.17.2_1.
  `Service=sshd` and `Remote=yes` were seen for an ssh login on
  1.17.1_1 only, earlier the same day.
- Whether the elogind package is installed on the VM was not checked
  that day.
- slinit 4.25.0, which the mirror has since, was not on the VM for
  that test.

**2026-12-27, 12:33 UTC, a laptop, a user's login through SDDM.** A
second installed system. It was updated from the public
mirror: `slpam`, `libslinit-login` and `libslinit-login-elogind` from
1.16.0_1 to 1.17.2_1, `slinit` from 4.24.2_1 to 4.25.0_1; then
rebooted. SDDM's own version was not printed; it was not 0.21.0_7,
which reached the mirror at 12:52 UTC. The user logged in at the
greeter, into Plasma on Wayland; how they authenticated there was not
recorded. The record is the same
session log, into which the system's owner pasted the output of the
commands:

| Command | What was seen |
|---------|---------------|
| `slinit-loginctl list-sessions` | one session, the user's: class `user`, `seat0`, `tty3`; no greeter session left |
| `slinit-loginctl show-session` | `Service=sddm`, `Type=wayland`, `Class=user`, `Remote=no`, `Active=yes`, `State=active`, `Seat=seat0`, `VTNr=3`, `Scope=/sys/fs/cgroup/c2`; no `Desktop=` |
| `env` in the session | `XDG_SESSION_ID=c2`, `XDG_SEAT=seat0`, `XDG_VTNR=3`, `XDG_SESSION_CLASS=user`, `XDG_SESSION_TYPE=wayland`, `XDG_RUNTIME_DIR=/run/user/1000`; no `XDG_SESSION_DESKTOP` |
| `cat /proc/self/cgroup` | `0::/c2` |
| `slpam-audit` | "27 services, 10 with pam_slinit.so: 0 errors, 0 warnings, 0 notes" |
| `slinit-journalctl -b`, searched for `pam_slinit` | nothing |

`Service=sddm` is what tells this login from an autologin: SDDM opens
that one as `sddm-autologin`
([`PamBackend.cpp` at v0.21.0](https://github.com/sddm/sddm/blob/v0.21.0/src/helper/backend/PamBackend.cpp#L220-L225)).
The missing desktop is SDDM's, explained under
[Level 1 in the packages](#level-1-in-the-packages).

What that login does not show:

- It is one login by one person, by hand; nothing repeats it.
- No console login and no ssh login is recorded on that system.
- Whether the elogind package is installed there was not queried.
- The package versions are those the update printed; they were not
  printed again after the reboot.
- Logging out and in again, suspend, the screen lock and a polkit
  action were not tried on the record.
- It was not repeated there with sddm 0.21.0_7. Later that day the
  laptop had sddm 0.21.0_8 and six logins in a row went through
  ([the finding](../findings/slpkgs-sddm-started-before-the-second-gpu.md)); the session's properties were not printed
  again, so the desktop name set since 0.21.0_7 was not seen there.
- An empty search of the journal is weak evidence: no line of the
  module was shown to reach that journal.

**November 2026, slpam 1.11.0**, in
[the plan, Progress](../plans/slpam-dropping-the-elogind-package.md#progress-2026-11-28):
ssh and `login(1)` logins got a session, and so did the greeter and a
user under SDDM, GDM and LightDM. The user sessions were autologins.
slpam's
[README, Status](https://github.com/sunlightlinux/slpam/blob/v1.17.2/README.md#status)
cites that test and not those of 2026-12-27.

xdm was tried in none of these tests, and GDM and LightDM only in
November 2026, with autologin.

### Level 2

Read from the templates on slpkgs' `next` at `55db179adc71`, unchanged
at `981482536d50`; `srcpkgs/sunlight-base` and `srcpkgs/slpam` are also
unchanged at `5539538a820c`:

- [`sunlight-base`](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/sunlight-base/template)
  0.1_8 depends on `libslinit-login-elogind`.
- That is a subpackage of
  [`slpam`](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/slpam/template)
  1.17.2_1. It installs `libelogind.so.0` as a link to
  `libslinit-login.so.0`, depends on `libslinit-login` of the same
  version and revision, and declares `replaces="libelogind>=0"` and
  `conflicts="elogind>=0 ..."`.
- `slpam` itself depends on `slinit>=4.3.0_1`.
- Seven desktop metapackages have `slpam` in `depends` and no
  `elogind`: gnome-shell, kde-plasma, xfce4, mate, lxqt,
  budgie-desktop and cinnamon-session.
- `slinit-loginctl`, a subpackage of `slinit` 4.25.0_1, also declares
  `conflicts="elogind>=0"`.

The public mirror has the same. On 2026-12-27 its index
(`https://repo-default.ionutnechita.ro/current/x86_64-repodata`,
`index.plist` inside) listed `slpam`, `libslinit-login`,
`libslinit-login-devel` and `libslinit-login-elogind` at `1.17.2_1`,
with the dependencies and conflicts above. `slpam`, `libslinit-login`
and `libslinit-login-elogind` were downloaded: their sha256 sums are
the index's, and they hold `pam_slinit.so`, `libslinit-login.so.0` and
the `libelogind.so.0` link. The signatures were not checked. No package
in that index has `elogind` in its `run_depends`; `elogind-252.39_2`
itself is still published.

If xbps honours the conflict as the slpam template's comment expects
("xbps therefore refuses it on a system where something would
break"), a system with `sunlight-base` cannot also have the elogind
package. That was not tried here.

On a running system level 2 has been met once: on the demo VM,
`xbps-remove elogind` succeeded and the logins of November 2026 were
made after it
([the plan, Step 4](../plans/slpam-dropping-the-elogind-package.md#step-4-on-one-machine)).
On 2026-12-27 it was not checked whether the elogind package is
installed there, so that day's logins say nothing about level 2. The
same goes for the laptop: its update installed
`libslinit-login-elogind`, which declares the conflict above, but
nobody asked the package database for `elogind`. No automated check of
level 2 exists, and no second system has all three logins on record.

### Open: the LTS base

Since 2026-12-26 slpkgs' `next` has a second base,
[`sunlight-base-lts`](https://github.com/sunlightlinux/slpkgs/blob/55db179adc71066df403616c9b988b9fad1f37e2/srcpkgs/sunlight-base-lts/template)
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
CHANGELOG at v4.25.0, under 4.9.0). An older slinit-logind accepts
and ignores them
([spec, Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)).
This does not affect logging in.

### What is still missing for "met"

- An automated test, or a repeated and recorded one, for the display
  manager and for a console login on a real VT. A user's login at a
  greeter is on record once, with SDDM.
- On a second system: a console login, an ssh login, and a check that
  the elogind package is absent. The laptop has the display-manager
  login only.
- The owner's decision on the [LTS base](#open-the-lts-base).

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
| sddm is 0.21.0_3 (later 0.21.0_5, 0.21.0_6, 0.21.0_7) | 0.21.0_9, same rewrite of the greeter line; patch for `XDG_SESSION_DESKTOP` since 0.21.0_7; since 0.21.0_8 its start script waits for every graphics card | `next` at `5539538a820c`, 2026-12-27 |
| gdm is 48.0_5 and lightdm 1.33.1_6 | 48.0_6 and 1.33.1_7, same PAM files; their start scripts wait for every graphics card | `next` at `5539538a820c`, 2026-12-27 |
| CI pins `SLINIT_TAG: v4.0.6` (later v4.9.0, v4.11.0) | v4.24.2 | slpam `0363b0b`, in v1.17.0 |
| slinit-logind has 23 + 1 commits since v4.23.1 that CI does not run; later, 179 from the pin v4.11.0 to v4.24.1 | 29, from the pin v4.24.2 to v4.25.0 | slpam v1.17.0, slinit v4.25.0 |
| Session limits are not enforced by a released slinit-logind | enforced | slinit v4.9.0, 2026-11-30 |
| slinit's roadmap records the package as still needed | it records the rest as distribution work | roadmap at v4.24.1, the same at v4.25.0 |
| The level-1 table had seven rows, two of them "no" | nine rows, three "no": the X display lookup is its own row, the display-manager calls against the real daemon are a "yes" row | slpam v1.13.0 for the new case |
| The only installed system on record is one demo VM in November 2026 | the VM was tested again with 1.17.2_1 (ssh, console, the SDDM greeter), and a laptop has one login through SDDM | 2026-12-27 |
| SDDM, GDM and LightDM "logins" each got a session on that VM | the user sessions there were autologins | was imprecise; the plan said so all along |
| Nobody is recorded as having logged in at a display manager's greeter; no second machine is recorded | a user did, at SDDM's, on a laptop | 2026-12-27, 12:33 UTC; the page said so for part of that day |
| CI results could not be read (`gh run list` was empty) | read: every job succeeded on the v1.17.2 commit | 2026-12-27 |
| `tests.yml` has nine jobs, ten on `main` | ten at the tag | slpam v1.17.0 |
| slpam is 1.16.0_1 and slinit 4.24.1_1 on `next` | 1.17.2_1 and 4.25.0_1 | `next` at `55db179adc71` |
| The sddm template changes only the greeter's file | only there does it change the session module; it also deletes the `tally` lines of `sddm-autologin` | was wrong |
| SDDM's and GDM's user stacks were not read | read in the published packages: they include `system-login` or `system-local-login` | this re-read |

Added on 2026-12-26: that `sunlight-base` does not itself depend on
`slpam`, and the per-package table of PAM files. Added on 2026-12-27:
what the public mirror has, the list of what is still missing, and,
later that day, the laptop's login and SDDM's missing desktop.
Dropped on 2026-12-26: the date (2026-11-30) of the commit
"sunlight-base: depend on libslinit-login-elogind". `next` is
force-pushed, and at `dcb005bf8cc8` that commit carries the date of the
last rebase (`be6bc1ca71c`, 2026-12-26), so the original date cannot be
read there.
