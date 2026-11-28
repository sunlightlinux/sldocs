# slinit release plan: the 4.0 LTS line and 4.1

**Status:** active · **Horizon:** 4.0.x until six months after the next
LTS line ships (no date set); 4.1.x and later as ordinary releases.
State as of 2026-11-28: v4.1.0 and v4.0.6 cut that day.

The rules themselves live in slinit's own
[STABILITY.md, "Long-term support"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#long-term-support)
and the supported-versions table in
[SECURITY.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/SECURITY.md#supported-versions).
What each release contains is in
[CHANGELOG.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/CHANGELOG.md).
This document does not restate either. It records the plan around them:
the order, the branch workflow (which slinit's own docs do not describe
anywhere except a comment in `tests.yml`), and how the workflow has
actually been followed.

## Goal

A 4.0 line that a distribution can run without being surprised, while
features keep arriving on 4.1 and later.

The decision was taken on 2026-11-20, the day v3.21.1 was cut
(`git log -1 --format=%cs v3.21.1`; the date comes from the
maintainer's private working notes and does not appear in a public
file). Those notes give the reason: the sessions before it kept finding
real defects in basic, documented paths, and the surface had grown
faster than its verification. The public account is the 4.0 section of
[doc/roadmap.md](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md#40-the-first-long-term-support-release):
by 3.22 "the last releases were fixes for defects found there rather
than new surface". So:

- **3.x was the development line**; it closed at v3.22.1.
- **4.0 is 3.22 frozen**: no protocol, directive or command change.
- **4.0.x takes bug and security fixes only.** No new directive, option,
  command or flag, not even an additive one. This is stricter than the
  ordinary patch rule, which allows additive changes.
- **Features resume in 4.1**, systemd service-manager surface first.

## State on 2026-11-28

Measured with `git ls-remote --tags` and `git branch -r` in the slinit
checkout:

| Ref | Commit | What |
|-----|--------|------|
| `v4.0.0` | [`0fc6b05`](https://github.com/sunlightlinux/slinit/commit/0fc6b057bddc9d4979eaf98e6d2bf6e4c302d803) | 2026-11-21; all three branches started here |
| `v4.1.0` | [`c927e39`](https://github.com/sunlightlinux/slinit/commit/c927e39f1a21e1f0be4e36954e89b901e41a62ad) | cut on `main` |
| `v4.0.6` | [`804884f`](https://github.com/sunlightlinux/slinit/commit/804884f7438f7a50bdeaba9fda3d6a5701688328) | cut on `release/v4.0` |
| `lts/v4.0`, `release/v4.0` | `804884f` | both at v4.0.6 |
| `main` | [`e0dcbb7`](https://github.com/sunlightlinux/slinit/commit/e0dcbb7ef6de35f7aca1e96192d8e3e9691f9e08) | v4.0.6's CHANGELOG entry recorded on main |

Six 4.0.x patches in eight days: v4.0.1 and v4.0.2 on 11-22, v4.0.3 on
11-26, v4.0.4 and v4.0.5 on 11-27, v4.0.6 on 11-28
(`git log -1 --format=%cs <tag>`). Every tag from v3.0.0 on is annotated
and signed (`git cat-file -p v4.1.0` shows the signature block).

## Order of work, and why that order

**1. Fix on `main` first.** Every fix lands on `main`, so the next
feature release never lacks a fix the LTS line has.

**2. Backport to `lts/v4.0`.** Fixes only. The CHANGELOG check is
mechanical: no 4.0.x section has an `### Added` heading
(`git show v4.0.6:CHANGELOG.md`, sections 4.0.0 to 4.0.6 carry only
Fixed, Security, Changed and Documentation).

**3. Cut on `release/v4.0`.** The 4.0.x CHANGELOG entry is written
there, tagged, and the cut commit is then cherry-picked back to `main`
so main's CHANGELOG holds every 4.0.x entry too (for example
[`16ccb17`](https://github.com/sunlightlinux/slinit/commit/16ccb174ffdd42fa7f61c7de9ec45c7d043e062c),
"CHANGELOG: cut v4.0.5", cherry-picked from the release branch).

**4. Tests on all three branches.** `.github/workflows/tests.yml` runs
on pushes to `main`, `lts/**` and `release/**` since
[`a9a3488`](https://github.com/sunlightlinux/slinit/commit/a9a348807b3b3e176cf3c8664f9761a2e6728cd6)
(2026-11-21), backported to the LTS line as
[`3a8e64b`](https://github.com/sunlightlinux/slinit/commit/3a8e64b2d7e274267328c10217cbef67c0002580),
first released in v4.0.1. Earlier notes saying the workflow ran only on
`main` describe the hours between the branches appearing and that
commit; they are stale.

### How the workflow was actually followed

Step 2 was not always a cherry-pick. Measured with
`git log --merges v4.0.0..v4.0.6` and
`git log --grep='cherry picked from' v4.0.0..v4.0.6`:

- **v4.0.1, v4.0.2**: individual `cherry-pick -x` backports.
- **2026-11-25 to 11-27 (v4.0.3, v4.0.4, v4.0.5)**: `main` was merged
  wholesale into `lts/v4.0` eight times. That was sound only because
  `main` then held nothing but fixes. The 4.1 feature work had not yet
  landed; it reached `main` after the last merge,
  [`4d54565`](https://github.com/sunlightlinux/slinit/commit/4d54565b68d7a7ffec2a8afebf20d8abeea8d649)
  (the first feature commit after the branches' merge base is
  [`b56faad`](https://github.com/sunlightlinux/slinit/commit/b56faadabc944a0b5bd0bb8148bf56ea5aef527b),
  the systemd directive registry).
- **v4.0.6**: twelve commits after that merge, three of them
  `cherry-pick -x` from `main`, the rest re-applied from the 4.1 feature
  branch (one names its origin, for example "Backported from
  dev/features-20261128 (67e3f97)").

So `lts/v4.0` holds 782 commits since v4.0.0
(`git log --oneline v4.0.0..v4.0.6 | wc -l`). Now that `main` carries
4.1 features, merging it into `lts/v4.0` again would bring features
onto the LTS line. From here on, step 2 has to be a cherry-pick.

## The patch-vs-minor rule

[STABILITY.md, "Versioning"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#versioning)
holds the rule. In practice, each cut commit counts the CHANGELOG
sections and states the reasoning. Two examples:

- v4.0.6
  ([`804884f`](https://github.com/sunlightlinux/slinit/commit/804884f7438f7a50bdeaba9fda3d6a5701688328)):
  "6 Fixed entries, no Security or Changed, so an ordinary patch
  release".
- v4.1.0
  ([`c927e39`](https://github.com/sunlightlinux/slinit/commit/c927e39f1a21e1f0be4e36954e89b901e41a62ad)):
  "35 Added, 6 Changed, 16 Fixed. A minor, as STABILITY.md asks for new
  directives and for changes with Compat notes".

A cut entry is never rewritten afterwards. If an entry turns out wrong,
the correction ships in the next release.

**Two deliberate exceptions on the LTS line.** v4.0.3 carries 23
entries under *Changed* and v4.0.4 carries 13. Each changes behaviour a
working setup could notice, and each has a *Compat* note. Both
CHANGELOG entries open by calling themselves "a deliberate exception"
to the fixes-only rule, justified as removing real bugs from the line
people run. STABILITY.md's own *History* section, which lists "changes
this policy would not have allowed", does not record them yet (checked
at `main` `e0dcbb7`).

## What is deliberately not in scope

- New directives, options, commands or flags on 4.0.x, additive or not.
- Supervisor isolation and other deferred features. They are planned
  after 4.0, not in it. No 4.1.x date is set for them.
- Changing the control protocol version. CPVersion stays 7 for all of
  4.x, per STABILITY.md.
- A fixed end date for 4.0. Support ends six months after the next LTS
  line, which has no date.

## Known risks

- **A merge from `main` onto `lts/v4.0` now imports features.** It was
  the routine for three releases. See "How the workflow was actually
  followed".
- **The LTS line has already shipped a regression.** v4.0.4 shipped a
  start-up thread reserve
  ([`cf61810`](https://github.com/sunlightlinux/slinit/commit/cf618109d00c981f700d0f5f941390e164334e89))
  without its sizing fixes. slinit then exited at start as a
  container's PID 1 under a small pids limit. v4.0.5 fixed it the same
  day. The container suite that catches it (`tests/container`, case
  18) is not part of CI: `tests.yml` says so in its header. See
  [../findings/slinit-thread-reserve-killed-container-pid1.md](../findings/slinit-thread-reserve-killed-container-pid1.md)
  and [../ai/agents-lessons.md](../ai/agents-lessons.md).
- **Fix volume on the LTS line is high.** v4.0.3's entry alone runs to
  about 2,200 CHANGELOG lines (the lines between its `## [4.0.3]` and
  `## [4.0.2]` headings in `git show v4.0.6:CHANGELOG.md`). Every fix is a chance to change
  behaviour, which is what the two exceptions above already did.
- **Cuts happen while testing is still running.** v4.0.4 was cut at
  10:33 on 11-27 (`git log -1 --format=%ci v4.0.4`). The first fix for
  its regression was committed at 11:31 on a test branch that is no
  longer on GitHub. The fix that shipped in v4.0.5 is
  [`705063f`](https://github.com/sunlightlinux/slinit/commit/705063f438170be9f34b22562a158be6d0dbfae0).
  Before writing "since 4.0.x" in an entry, check for a cut made the
  same day.
