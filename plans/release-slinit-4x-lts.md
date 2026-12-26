# slinit release plan: the 4.0 LTS line and 4.1

**Status:** active · **Horizon:** 4.0.x until six months after the next
LTS line ships (no date set); 4.1.x and later as ordinary releases.

State as of 2026-11-28: v4.1.0 and v4.0.6 cut that day. On 2026-12-01
the feature line is at v4.12.0 and v4.0.6 is still the newest 4.0.x;
on 2026-12-09 the feature line is at v4.16.0 (tagged 2026-12-08) and
v4.0.6 is still the newest 4.0.x; the rest of this document is as of
2026-11-28.

> **Update 2026-12-24.** The feature line is at v4.23.1 (2026-12-20),
> its thirty-fifth tag (`git tag -l 'v4.*' | grep -vc '^v4\.0\.'`);
> v4.0.6 is still the newest 4.0.x. `origin/lts/v4.0` and
> `origin/release/v4.0` are both still at `804884f`, where the table
> below has them: neither branch had had a commit since 2026-11-28
> when this was read. Later the same day `lts/v4.0` received two
> commits, `49273353` and `f7f785bd` (see the notes under step 2 and
> under Known risks); `release/v4.0` is unchanged.
> `origin/main` is at `9932628b`, four commits after v4.23.1 (two to
> tests, two to documentation). What that means for each step and risk
> is in the notes dated 2026-12-24 below; the plan itself is left as
> written.

> **Update 2026-12-25.** `lts/v4.0` is at `03980aeb`, 170 commits over
> v4.0.6: 161 fixes from `main` were brought over that day. Nothing of
> it is released; `release/v4.0` is still at `804884f` and v4.0.6 is
> still the newest 4.0.x. How they were chosen, the behaviour they
> change and what is still to bring is in
> [the 4.0 LTS backports plan](release-slinit-lts-4.0-backports.md).
> Later that day the line took eight more commits and is at
> `ea160726`, 179 over v4.0.6.
> On the evening of 2026-12-26 v4.0.7 was cut from it at `6bbd4d45`
> (312 commits over v4.0.6) and tagged.
> That afternoon it was at `24e33be5`, 279 over v4.0.6
> (`54bbd7eb`, 253, that morning; `82cc617b`, 205, earlier that
> night).
> The feature line is at v4.24.0. The notes dated 2026-12-24 below that
> say no fix has been backported since v4.0.6 are as of that date.

> **Update 2026-12-26.** The feature line is at v4.24.1 (2026-12-26),
> its thirty-seventh tag by the command above; v4.24.0 was tagged on
> 2026-12-25. v4.24.1 is a patch release that changes a default (the
> respawn period of `slinit-supervise-daemon`, 12 s to 120 s), which
> the patch-versus-minor rule does not allow; it is recorded as an
> exception in STABILITY.md's History, as is v4.24.0 (see the note of
> this date under "The patch-vs-minor rule"). `main` is one commit
> past the tag (`0c1dd79e`, a test).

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

The decision dates from 2026-11-20, the day v3.21.1 was cut
(`git log -1 --format=%cs v3.21.1`); no public file records the
decision itself. The public account is the 4.0 section of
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

> **Update 2026-12-24.** "Signed" does not hold for every tag. All 111
> tags from v3.0.0 to v4.23.1 are annotated (`git cat-file -t <tag>`
> prints `tag`), but 14 of them, v3.11.0 to v3.16.2, carry no signature
> block: `git cat-file -p v3.11.0` ends with the message, where v3.10.0
> and v3.17.0 end with an SSH signature. Their tagger dates are
> 2026-11-08 to 2026-11-15, before this document was written. Every
> v4 tag, the 4.0.x ones included, is signed.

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
first released in v4.0.1.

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

> **Update 2026-12-24.** Since v4.0.6 neither kind of backport has
> happened: `git log v4.0.6..origin/lts/v4.0` and
> `git log v4.0.6..origin/release/v4.0` print nothing, so steps 2 and
> 3 had not run since 2026-11-28. (Later on 2026-12-24 step 2 ran
> once, as a cherry-pick with `-x`: `49273353` on `lts/v4.0` is
> main's `c67b9a54`, the start-up thread reserve under a finite
> `RLIMIT_NPROC`, first released in v4.15.0. Step 3 has not run.)
> Step 1 has: in the
> [CHANGELOG at v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/CHANGELOG.md),
> of the 35 feature-line releases from 4.1.0 to 4.23.1, 26 have a
> `### Fixed` section and 10 a `### Security` section (4.6.0, 4.9.0,
> 4.15.0, 4.16.0, 4.17.0, 4.18.0, 4.19.0, 4.21.0, 4.22.0 and 4.23.0).
> Whether any of those fixes applies to the code of v4.0.6 was not
> assessed for this update.
> [SECURITY.md at v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/SECURITY.md#supported-versions)
> still lists 4.0.x as receiving bug and security fixes. Step 4 is
> unchanged: `tests.yml` at v4.23.1 still runs on pushes to `main`,
> `lts/**` and `release/**`.

## The patch-vs-minor rule

[STABILITY.md, "Versioning"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/STABILITY.md#versioning)
holds the rule. In practice, each cut commit counts the CHANGELOG
sections and states the reasoning. Two examples:

- v4.0.6
  ([`804884f`](https://github.com/sunlightlinux/slinit/commit/804884f7438f7a50bdeaba9fda3d6a5701688328)):
  "6 Fixed entries, no Security or Changed, so an ordinary patch
  release". The same message goes on: "The before: fix changes the
  start order of a service that uses it ... the entry says so and names
  after: for a setup that relied on the old order." Counting sections
  is therefore a lower bound on behaviour change, not a measure of it.
- v4.1.0
  ([`c927e39`](https://github.com/sunlightlinux/slinit/commit/c927e39f1a21e1f0be4e36954e89b901e41a62ad)):
  "35 Added, 6 Changed, 16 Fixed. A minor, as STABILITY.md asks for new
  directives and for changes with Compat notes".

A cut entry is never rewritten afterwards. If an entry turns out wrong,
the correction ships in the next release.

**Two deliberate exceptions on the LTS line** (v4.0.3, v4.0.4); the
counts and what changed are in
[the requirement](../requirements/slinit-lts-fixes-only.md#how-it-is-verified).
STABILITY.md's own *History* section, which lists "changes
this policy would not have allowed", does not record them yet (checked
at `main` `e0dcbb7`).

> **Update 2026-12-24.** Still not recorded: the *History* section of
> [STABILITY.md at v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/STABILITY.md#history)
> has nine entries, none about v4.0.3 or v4.0.4.

> **Update 2026-12-26.** Recorded now. The *History* section of
> [STABILITY.md at v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/STABILITY.md#history) has thirteen
> entries (`grep -c '^- \*\*'` over the section; nine at v4.23.1).
> The four new ones: "v4.0.3 and v4.0.4 carried behaviour changes onto
> the LTS line" (slinit `fef607b5`, 2026-12-24), "v4.0.7 brought what
> 4.1 to 4.24 fixed onto the LTS line, in one patch", "v4.24.0 changed
> exit statuses and three other things, in a minor" and "v4.24.1
> changed the default respawn period of `slinit-supervise-daemon`".
> So every exception this plan knows of is in the policy's own
> record.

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
- **The LTS line has already shipped a regression, and the suite that
  catches it is not in CI.** v4.0.4 died at start as a container's
  PID 1 under a small pids limit; v4.0.5 fixed it the same day. The
  timeline and why it was missed are in
  [the finding](../findings/slinit-thread-reserve-killed-container-pid1.md).

  > **Update 2026-12-24.** On `main` the container suite is in CI
  > since v4.15.0 (the `container` job of
  > [`tests.yml`](https://github.com/sunlightlinux/slinit/blob/v4.23.1/.github/workflows/tests.yml);
  > see [the requirement](../requirements/slinit-pid1-survives-task-limits.md)).
  > On the LTS line it is not: `tests.yml` on `origin/lts/v4.0`, which
  > is the file a push to that branch runs, has the jobs `vm-image`,
  > `functional`, `perf`, `unit` and `fuzz` and no `container`, so a
  > push there still does not run container cases 18 and 26. That was
  > so until later the same day: `f7f785bd` on `lts/v4.0` adds main's
  > `container` job, Docker and Podman. Before it, on that branch, the
  > suite passed 34 of 34 under Docker and 31 of 34 under rootless
  > Podman (cases 26, 29 and 31; 26 is the bug `49273353` fixes), and
  > 34 of 34 under both with `49273353`, run by hand on one host. What
  > the job reports in CI was not read for this note.

- **Fix volume on the LTS line is high.** v4.0.3's entry alone runs to
  about 2,200 CHANGELOG lines (the lines between its `## [4.0.3]` and
  `## [4.0.2]` headings in `git show v4.0.6:CHANGELOG.md`). Every fix
  is a chance to change behaviour, which is what the two exceptions
  above already did.
- **Cuts happen while testing is still running**, so a fix and the
  release it is documented for can disagree. v4.0.4 was cut the
  morning its regression was found (see the finding). The same day's
  [`e0689f2`](https://github.com/sunlightlinux/slinit/commit/e0689f2548032ea838d315e4c69f83759faeb8a7)
  had to correct the documentation: "The restart hold is not in 4.0.4:
  slinit(8) says since 4.0.5." Before writing "since 4.0.x" for a
  change, check which tag actually contains it
  (`git tag --contains <commit>`).

  > **Update 2026-12-24.** It happened again on the feature line:
  > v4.18.1 (2026-12-13, the day of v4.18.0) changes no code and exists
  > because "the tarball of 4.18.0 therefore does not pass its own
  > verification", four unit tests failing on the machine that verifies
  > a release
  > ([CHANGELOG at v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/CHANGELOG.md),
  > the 4.18.1 entry).
