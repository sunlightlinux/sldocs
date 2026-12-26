# slinit 4.0 LTS: the fixes brought over from main, and what is still to bring

**Status:** active · **Horizon:** the next 4.0.x release (4.0.7, not
cut, no date set) for steps 1 and 2; no date for the rest.

> **Update 2026-12-26, evening.** v4.0.7 is cut and tagged from this
> line: see "The 4.0.7 release" at the end. What follows is kept as
> it was written while the line was being filled.

State as of 2026-12-25. On that day `lts/v4.0` went from three commits
over v4.0.6 to 170: 161 fixes from `main` (releases 4.1.0 to 4.24.0)
plus their changelog and test corrections. Nothing of it is released:
`release/v4.0` is still at `804884f`, the commit v4.0.6 names, and no
4.0.7 exists. This document records how the 161 were chosen, what was
left out and why, and the order in which the rest could follow.

> **Update 2026-12-25, evening.** `lts/v4.0` is at `ea160726`, 179
> commits over v4.0.6: step 3 below was done for two of its three
> items, eight more commits from `main` and their changelog. The line's
> [CHANGELOG.md](https://github.com/sunlightlinux/slinit/blob/ea16072619489a4f631680b4105558ed297fcbd8/CHANGELOG.md)
> now lists ten behaviour changes, not six. `ef68ca08` and `5f25bb32`
> are on the line with their companions, so their rows in the two
> tables of what was left out no longer hold; the note under step 3
> has the detail. Still nothing released.

> **Update 2026-12-26, night.** `lts/v4.0` is at `82cc617b`, 205
> commits over v4.0.6: steps 4 and 5 below were worked through, each
> fix rewritten for the line or left out with its reason, and the man
> pages' version numbers of step 2 were set to 4.0.7. The line's
> [CHANGELOG.md](https://github.com/sunlightlinux/slinit/blob/82cc617b4a1fedffafb34f2aebb6e8cd640ff100/CHANGELOG.md)
> lists the behaviour changes of each batch in its introduction; there
> are five batches now. The notes under steps 4 and 5 have the detail.
> Still nothing released.

> **Update 2026-12-26, morning.** `lts/v4.0` is at `54bbd7eb`, 253
> commits over v4.0.6, after a sixth batch of 47 corrections: see
> "Corrections of what was brought" below. The line's
> [CHANGELOG.md](https://github.com/sunlightlinux/slinit/blob/54bbd7eb9ebcbc029e814ad7fd26cdf6aa1b2f8f/CHANGELOG.md)
> has six batches. GitHub Actions run 51861690028 on `54bbd7eb`
> passed in every job. Still nothing released.

> **Update 2026-12-26, afternoon.** `lts/v4.0` is at `24e33be5`, 279
> commits over v4.0.6, after a seventh batch of 25 commits: the
> sandbox mounts of `slinit-runner`, which step 4 had left out. See
> the note under step 4. The line's
> [CHANGELOG.md](https://github.com/sunlightlinux/slinit/blob/24e33be531aab1aa78aecb5747f882b037038cd9/CHANGELOG.md)
> has seven batches. GitHub Actions run 51939090535 on `24e33be5`
> passed in every job. Still nothing released.

> **Update 2026-12-26, evening.** `lts/v4.0` took an eighth batch of
> 31 commits, the directories and the UID of a `dynamic-user`
> service, and stood at `c692049a`, 311 commits over v4.0.6 (GitHub
> Actions run 51951642360 passed in every job). The owner then closed
> the line for this release and v4.0.7 was cut from it.

The rules for the line are in slinit's own STABILITY.md and SECURITY.md
and in [the 4.0 LTS release plan](release-slinit-4x-lts.md); the
requirement the line is held to is
[fixes only](../requirements/slinit-lts-fixes-only.md). What is on the
line, entry by entry, is in its
[CHANGELOG.md, under Unreleased](https://github.com/sunlightlinux/slinit/blob/03980aeb9a0e9ebd55fc879ec387c41ff8237021/CHANGELOG.md).
This document does not restate those entries.

## Goal

A 4.0.7 that carries the fixes `main` has made since 2026-11-28 to
defects 4.0 also has, with every behaviour change it brings named, and
a known list of what it still lacks.

## How the fixes were chosen

`main`'s CHANGELOG from 4.1.0 to 4.24.0 was read in eleven slices, one
agent per slice. For each entry under *Security* and *Fixed* the agent
looked for the code on the 4.0 line, read it where the fix touched it,
found the commit on `main`, and tried `git cherry-pick -n` on the line
for the security entries and the gravest ones. Each entry got a
severity:

- **A**: security; PID 1 dies, hangs or stops reaping; the machine
  does not boot or shut down; data loss; a service reported up when it
  is down, or the reverse.
- **B**: a misbehaviour met in normal use of a 4.0 feature.
- **C**: cosmetic, a rare corner, tests or documentation only.

1038 entries were read; 682 were judged to apply to 4.0. By severity
and by how the patch met the line:

| | applies clean | small conflict | needs a rewrite | not settled |
|---|---|---|---|---|
| A | 23 | 51 | 24 | 1 |
| B | 104 | 132 | 80 | 33 |
| C | 69 | 98 | 50 | 17 |

The other 356 were judged not to apply (the code came after 4.0, the
defect was introduced after 4.0, or the entry is a behaviour change
filed under *Changed*) or were left unsettled; 46 of the unsettled
ones are in the second half of 4.22.0, where the code exists on 4.0
but the defect was not confirmed there.

The rows themselves, one per applicable entry with the commit on `main`
and the place in the 4.0 source, are kept as the agents wrote them:
[s01](release-slinit-lts-4.0-backports/s01.md) (4.1.0 to 4.13.0),
[s02](release-slinit-lts-4.0-backports/s02.md) (4.14.0 to 4.17.4,
without 4.15.0),
[s03](release-slinit-lts-4.0-backports/s03.md) (4.15.0),
[s04](release-slinit-lts-4.0-backports/s04.md) (4.18.0),
[s05](release-slinit-lts-4.0-backports/s05.md) (4.18.1 to 4.20.0),
[s06](release-slinit-lts-4.0-backports/s06.md) (4.21.0, 4.21.1),
[s07](release-slinit-lts-4.0-backports/s07.md) and
[s08](release-slinit-lts-4.0-backports/s08.md) (4.22.0),
[s09](release-slinit-lts-4.0-backports/s09.md) (4.23.0, 4.23.1),
[s10](release-slinit-lts-4.0-backports/s10.md) and
[s11](release-slinit-lts-4.0-backports/s11.md) (4.24.0 and what was
unreleased after it).

These counts are the agents' triage, not a measurement. Two of the 51
"small conflict" A rows turned out wrong when the fix was actually
adapted and run on the line:

- `bf0e632c` (a systemd unit whose `User=` expands to nothing ran as
  root): on 4.0 `User=%i` is taken literally and the start is refused,
  so nothing runs as root. The triage had counted the fix's test
  failing on 4.0 as proof; it fails there because the unit loads, and
  the refusal comes at start.
- `bf98f207` (a FIFO in the place of an `env-dir` blocks PID 1): 4.0
  reads the directory with `os.ReadDir`, which does not block on a
  FIFO. Only the `pkg/pathwatch` half of the commit fixes something on
  4.0.

The rows of the table that were not acted on (all of B and C beyond
"applies clean" for B, every "rewrite") have had no such second look.

## What is on the line

Two batches, both on 2026-12-25. Each commit keeps its author and date
and names its origin with `(cherry picked from commit ...)`.

**First batch, 107 fixes.** The A and B rows that apply clean, taken
one by one in `main`'s order; a pick stayed only if no source file
conflicted and the tree built and vetted. Of 119 tried, eleven did not
stay and one was reverted after CI:

| commit on main | why it is not on the line |
|---|---|
| `08a684ab` | source conflict |
| `25656cbc` | applies, does not build on 4.0 |
| `9cca2919` | nothing left to apply on 4.0 but the changelog |
| `68ef5a86` | source conflict |
| `5f25bb32` | needs `68ef5a86`, or it leaks descriptors in PID 1 |
| `c93a0f90`, `9b3e637a`, `f518f8c8`, `6e42e89e` | their own tests fail on 4.0 |
| `7702dcdc` | its test needs `f518f8c8` |
| `a351ddbc` | behaviour change (journal files removed at the first start), not security |
| `30a5fdda` | its functional case fails on 4.0 before it reaches the fix; reverted as `25c5714f` |

**Second batch, 54 fixes.** The A rows with a small conflict, adapted
by hand by six agents, one area each (shutdown and crash path; the
service state machine; process launching, descriptors and logs; links
planted by a service's user; the sandbox; logind, tmpfiles, watchdog,
journal). Each commit ends with a paragraph `On lts/v4.0:` that says
what differs from the commit on `main`. Several are partial. Of the 63
commits the 51 rows name, nine are not on the line:

| commit on main | why it is not on the line |
|---|---|
| `ef68ca08` | passes the service's directories to the runner by path, which `main` later found unsafe (`cb1a9240`); 4.0 does not have that hole now |
| `f9e29489` | changes what a stop does to `exit-type = cgroup`; first of seven commits on `main`, the other six not brought; not security |
| `d3142b55` | behaviour change, not security; worse on 4.0, which still unmounts `/dev`, `/run`, `/proc`, `/sys` in that pass |
| `dedacb32`, `156ce62f`, `53be80fb` | rewrites of the sd_notify descriptor path, the socket-open path and the log path |
| `6557332a` | assumes no step of the main loop takes a minute; on 4.0 `runPreShutdown` holds it for up to 90 s |
| `bf0e632c` | the defect is not in 4.0 (above) |
| `03a056a8` | switch-root; its tests could not be shown failing before the change, since the old code deletes the root before the move |

What was run before the line was left where it is, at `03980aeb`:
`go vet ./...`; the unit tests with the race detector; the container
suite under Docker, 34 of 34; and GitHub Actions run 51830599698 on
`03980aeb`, which passed in every job (unit, container under Docker
and Podman, fuzz, perf, the VM image, eight functional shards). Two
earlier runs on the day failed and were corrected by new commits, not
by rewriting the branch: a functional case that came with `30a5fdda`,
and, after the second batch, a load-sensitive test whose repair on
`main` (`78c957f7`) had not been picked, with a functional case that
read PID 1's name as "slinit" where the 4.0 line, booted through
`/sbin/init`, says "init".

## Order of work, and why that order

1. **Decide what 4.0.7 may change, before cutting it.** The second
   batch brings six changes a working 4.0.6 setup can notice, listed
   at the top of the line's CHANGELOG: console shells are `sulogin`
   only; a service directory, log file or `lock-file` behind a link
   the service's user could have planted is refused; a `dynamic-user`
   service gets its UID from its name and its directories belong to
   root while it is stopped; `temporary-filesystem` mounts are mode
   0755 without `mode=`; a capability outside
   `capability-bounding-set` is not passed on; `slinit-logind` refuses
   a seat name not of the form `seat[A-Za-z0-9_-]*`. All six came with
   security fixes, which SECURITY.md promises to the line; all six
   also go against
   [fixes only](../requirements/slinit-lts-fixes-only.md), as the
   exceptions of v4.0.3 and v4.0.4 did. This comes first because it
   decides whether step 2 is a patch release or needs commits taken
   back out, and taking one out is cheap only while nothing is
   released.

2. **Close what was not tested, then cut.** Two things reached the
   line unexercised: the logind change against slpam's own suite (the
   seat-name refusal answers `NoSuchSeat` to pam_slinit; the original
   commit's "76 end-to-end cases pass" was said of `main`, not of this
   cut), and the hardware watchdog change `b38448be` on a real device.
   The `dynamic-user` series, about 1900 lines, has unit tests and the
   functional suite behind it but no run aimed at it on 4.0. After
   that: `lts/v4.0` into `release/v4.0`, the CHANGELOG cut there, the
   tag, as the release plan describes. The man pages brought over say
   "since 4.15.0", "since 4.18.0" and "since 4.22.0" in places and
   "until 4.0.6" in others; they want 4.0 numbers before the cut.

   > **Update 2026-12-25, later.** The slpam half is done. The three
   > suites of slpam's `real-daemon` CI job were run locally, in the
   > same privileged Docker containers, with slpam at `c22fbb5` against
   > `slinit-logind` built from `lts/v4.0` at `03980aeb` and, for
   > comparison, from v4.0.6. Both daemons gave the same result case by
   > case: `make e2e` 138 run, none failed, 18 skipped; the logins
   > through `login` and `sshd` 8 run, none failed, 2 skipped;
   > `pam-elogind.sh` 6 of 6. The skips are the same on both: 9 are for
   > elogind, 7 need Varlink (4.11.0), 3 are the session-limit cases
   > (`SLPAM_E2E_LIMITS=1` was left off; 4.0 has no such limits), 1
   > does not run as root. No case of the suite sends a seat name that
   > the new check refuses, so the refusal itself is covered by slinit's
   > unit tests only. The watchdog on a real device is still not done.
   >
   > **Update 2026-12-26.** Run again with `slinit-logind` built from
   > `54bbd7eb`, since the sixth batch changed the daemon (a bound on
   > the reply descriptors that wait for a stalled bus, and one log
   > line). Same slpam commit, same containers, same counts, and again
   > the same result as v4.0.6 case by case.

3. **The fixes that wait for a companion.** Cheap once the pair is
   taken together, wrong if taken apart:
   - `ef68ca08` with `cb1a9240` and its three follow-ups
     (`protect-system = strict` leaves `/run` writable on 4.0 today);
   - `5f25bb32` with `68ef5a86` (a journal sender named by a reused
     pid);
   - `03a056a8`, ready as a patch, once its tests can be run against
     the old `switchroot.go` somewhere a deleted root does no harm.

   > **Update 2026-12-25, evening.** Two of the three are on the line,
   > each as a group that was to go in whole or not at all.
   >
   > *Sandbox*, six commits: `ef68ca08`, `cb1a9240`, `5fe26199`,
   > `a280607f`, `b018ecbc`, and between the last two the runner half
   > of `9bf5b8e9`, which was not in the list above. Without it an
   > administrator's link directly in the base (`/var/lib/foo` pointing
   > elsewhere), which PID 1 on 4.0 follows, failed the start under
   > `protect-system`. The commit from `a280607f` also carries the
   > `temporary-filesystem` part of `9087f5c3`, without which a service
   > directory below a `:ro` temporary file system failed the start
   > where 4.0.6 started the service. Of `cb1a9240` only the runner
   > half was taken; "strict for `DynamicUser=`" in the converter was
   > not. That the hole `ef68ca08` opens alone is closed was shown by
   > two tests of `cmd/slinit-runner` that fail when the bind by
   > descriptor is turned back into a bind by path.
   >
   > *Journal*, two commits: `5f25bb32` and `68ef5a86`. The second has
   > no straight form on 4.0; a 56-line copy of `main`'s closer lives in
   > `pkg/journal/fdcloser.go`. This is the weakest trade of the day: a
   > severity B fix (a wrong process name in the journal when a PID is
   > reused) for about 470 added lines, some 310 of them tests, on PID
   > 1's syslog path, and for descriptors that the kernel used to drop
   > now arriving in PID 1 to be closed there. Taking both commits out
   > leaves the line as it was.
   >
   > What a 4.0.6 setup can notice, added to the six of step 1: `/run`
   > is read-only under `protect-system = strict` (a `pid-file` or
   > socket written directly there needs a `runtime-directory` or
   > `read-write-paths`); a link below the base of a service directory,
   > or a read-only bind that covers one from a tree without it, fails
   > the start in the runner too; `slinit` and `slinit-runner` must be
   > of the same release, in both directions, which a 4.0.7 release
   > note has to say and which was not tested; descriptors sent to
   > `/dev/log` arrive and are closed.
   >
   > Run on the joined tree: `go vet ./...`, the unit tests with the
   > race detector (102 packages, none failed), the container suite
   > under Docker (34 of 34), and GitHub Actions run 51843482652 on
   > `ea160726`, every job passed. Not run anywhere: acceptance case
   > 19, which the sandbox group edits; the journal changes on a kernel
   > older than 6.5, where there is no `SO_PASSPIDFD`; a bind or
   > temporary file system over `/proc` together with a service
   > directory, which three later commits of `main` on the same file
   > (`0bbe3569`, `2f836010`, `d4fb905b`) deal with and 4.0 does not
   > have.
   >
   > `03a056a8` is still out, for the reason in the table above.

4. **The security fixes that need a rewrite.** In this order because
   the later ones stand on the earlier:
   - `0bbe3569`, then `5dd5f543`: a service's user redirects the
     sandbox's mounts with a symlink (a tmpfs or bind over `/etc`),
     and a mount below a read-only tree is left writable by a rename.
     4.0 mounts by path, as root.
   - `095adcd9`, `42d1f122`: `socket-listen` follows a service user's
     link. The log-file and lock-file halves of the same series are on
     the line; the socket half is not.
   - `2eb92c1e`: the user of a delegated service (`delegate` with
     `run-as`) can freeze the cgroup PID 1 forks into.
   - `d35b9dce`, `64a37e47`: two more `dynamic-user` holes, to go on
     top of the series now on the line.
   - `e28005bc` (`namespace-user`), `e4026d5a` and its three
     companions (bounds on what cleaning up after a service may cost),
     `77cf35f0` and `5440f77e` (bash completion runs what a service
     name says).
   - `caa378ac` is bound to a feature added after 4.0 and has no 4.0
     form yet.

   > **Update 2026-12-26.** Worked through on the night of 2026-12-25.
   > A fix went in only if a test first showed the defect on 4.0, and
   > only if it could be had in about 400 lines without a package of
   > `main`'s.
   >
   > *On the line:* `095adcd9` and `42d1f122` (`socket-listen`), with
   > `134114fc` brought first as what they stand on; `d35b9dce`,
   > `64a37e47` and `e28005bc` (`dynamic-user`, `namespace-user`);
   > `2eb92c1e` and the four of `e4026d5a`; `77cf35f0` and `5440f77e`
   > (completion; run with bash only, zsh and fish were not installed).
   >
   > *Narrower on 4.0 than the triage said:* `2eb92c1e`. Plain
   > `delegate` with `run-as` is not exposed here, because
   > `cgroup.freeze` stays root's; only an explicit `cgroup` inside a
   > tree another user controls is.
   >
   > *Not on the line:* `0bbe3569` and `5dd5f543`, with `2f836010` and
   > `d4fb905b`. Both defects were reproduced on 4.0 (a tmpfs and a
   > bind landing on a directory of root's through a user's link; a
   > submount left writable in 7 of 300 starts while two directories
   > are exchanged). The four commits are about 1450 lines without
   > tests, the first alone refuses setups that work on 4.0.6, and
   > `main` needed some ten more commits to get them right, one of
   > which repairs a case where the first fix started the service with
   > nothing applied. What 4.0 would need is `main`'s end state, two
   > blocks of 1500 to 2000 lines together; that was not done in a
   > night run. Until it is, these are two known issues of the line: a
   > `run-as` user can redirect a sandbox mount with a link in a
   > directory it owns, and can leave a mount below a read-only tree
   > writable. `caa378ac` was not looked at again.
   >
   > *To follow up:* `main` corrected `d35b9dce` six times afterwards;
   > one of those (`08008dcd`) is about a UID released when the cgroup
   > cannot be read. An audit of later corrections for everything on
   > the line was started the same night.
   >
   > **Update 2026-12-26, afternoon.** The sandbox block is on the
   > line, at the owner's request and without the 400-line limit: 25
   > commits, one for each commit of `main`, in `main`'s order, about
   > 2200 lines without tests. They are `0bbe3569`, `8f59047f`,
   > `c0ecdec0`, `2f836010`, `c7345ce3`, `d4fb905b`, `edcfd6c8`,
   > `4db654a5` and `5ea25898` for the links; `5dd5f543`, `6d6034b5`,
   > `1e9f2488`, `66613784`, `e1592b1c` and `5991d4ad` for the
   > remount; and ten that a search of `main` for later corrections
   > added (`ee43fc3a`, `2777834b`, `2a7d2d8f`, `d3358984`,
   > `649be42c`, `fa4b6870`, `dac460f4`, `0928511e`, the runner's part
   > of `15871e79` and of `16a28bcb`).
   >
   > The probe of the night, with a fifth case for a setting that
   > hides `/proc`, fails in all five on `54bbd7eb` (the exchange left
   > the submount writable in 49 of 300 rounds this time) and passes
   > in all five at the tip. The two known issues named above are
   > closed, and so is the start that failed under `protect-system`
   > with `/proc` hidden.
   >
   > *Left out:* what stands on settings 4.0 lacks (`exec-paths`,
   > `no-exec-paths`, `private-devices`, the network namespace,
   > `private-users`), the new slinit-check warnings (`ee1cf006`,
   > `c8345124`), `caa378ac`, and the rest of `16a28bcb` outside the
   > runner.
   >
   > *Not exercised:* the rule for a user's FUSE mount ran on made-up
   > mount tables only, its real test is skipped where it was run;
   > the remount on kernels before 5.12 ran through its test seam
   > only; autofs not at all, as on `main`. About half of the commits
   > have no test of their own seen failing on the old code, because
   > the tests need the new internals; for those the probe is the
   > evidence.
   >
   > *What a 4.0.6 setup can notice* is in the seventh batch's
   > introduction in the CHANGELOG. The widest change: a sandbox path
   > follows only links that root owns, so a service whose path goes
   > through a user's own link no longer starts.

5. **The PID 1 fixes that need a rewrite.** Each is its own piece of
   work; grouped by what must be done as one:
   - the shutdown group `5db1aa0e` and `1bb5d200`: swap turned off
     before the unmounts, a single unmount pass, loop devices not
     detached, mdmon and iscsid killed with the rest. Two parts of it
     (`e29b954b`, `3cd9f3cc`) are on the line already, adapted to
     stand alone;
   - `5f86e1a4` and `87945fc7`: a panic on any goroutine but main ends
     PID 1 with nothing synced. On `main` this is `internal/crashguard`,
     74 files. The second batch replaced `crashguard.Go` with a plain
     `go` in every fix that used it, so bringing crashguard later means
     going back over those;
   - `f800231e` with `938f43d1`, `9053b8ea` and `156ce62f`: a lookup
     that gets no answer (a user name, a path on NFS, a mount-point
     check, DNS for `socket-listen`) holds up all of slinit;
   - `4b98d4ee` (`tty-path` on a serial line without carrier blocks
     every start and stop), `422a54da` (removing a runtime directory
     deletes what is mounted inside it), `ba5bcc40` with `d7047f67`
     (logind stops every login while the bus daemon does not read),
     `90f80c27`, `44e33757`;
   - `6557332a` only after an audit of what holds the 4.0 loop for
     more than a minute.

   > **Update 2026-12-26.** Worked through on the night of 2026-12-25,
   > under the same two conditions as step 4.
   >
   > *On the line:* the shutdown group, as a batch of its own so that it
   > can be reverted alone: `f193c388` first (the rounds need `/proc`,
   > `/sys` and `/dev` to stay), `5db1aa0e` rewritten on 4.0's unmount
   > pass, and `1bb5d200` with `5e2788ec`, which no table of the triage
   > had and which holds the code `1bb5d200` uses. Left out of
   > `5db1aa0e`: the read-only remount before each unmount, which
   > stands on `d3142b55`, and the changes for containers. Also on the
   > line: `90f80c27` (only the action fired before the loop; a machine
   > with `failure-action = reboot` on a boot service that cannot start
   > now reboots, as configured), `422a54da`, `4b98d4ee` (a `tty-path`
   > service no longer waits for carrier; no real serial line was
   > tried), `44e33757`, and of `f800231e` only the half that kept a
   > stop-command from running as slinit's own user.
   >
   > *Not on the line:* the look-ups that hold up slinit (`f800231e`'s
   > other half, `938f43d1`, `9053b8ea`). `main` moves them off the
   > lock through hooks that only one service type has on 4.0. What
   > was written instead bounds each look-up to 30 seconds under the
   > lock; it turns a start that was slow into one that fails, is a
   > design `main` does not have, and was kept as a branch for a
   > decision, not put on the line. `156ce62f`: a name in
   > `socket-listen` held the lock 40 seconds with a resolver that
   > does not answer; a bound does not help there. `ba5bcc40` with
   > `d7047f67`: the defect could not be shown on 4.0, which has no
   > Varlink, and the fix can drop ordinary signals. `5f86e1a4` and
   > `87945fc7` (crashguard) and `6557332a` were not attempted.
   >
   > *How it was checked:* each batch with `go vet`, the unit tests
   > with the race detector (102 packages) and the container suite (34
   > of 34) before it was pushed, then GitHub Actions: runs
   > 51852176480 on `c9d28825` and 51854090281 on `82cc617b`, every
   > job passed, the functional VM suite among them. The shutdown
   > changes were never run on a real machine: no loop device, swap
   > file, md array or iSCSI root was behind any test, only fakes and
   > the functional VMs.

6. **B, then C.** 132 B rows with a small conflict, 80 that need a
   rewrite, 33 not settled; 217 C rows. None has been looked at a
   second time. Last because nothing here is security or PID 1, and
   because each adapted commit moves the line further from `main` (see
   the risks).

## Corrections of what was brought

Added 2026-12-26. A fix that comes over without the commit that later
corrected it on `main` is worse than no fix. It happened twice before
anyone looked: a test of the first batch failed in CI until `78c957f7`
was brought, and `430337e9` of the first batch made a tmpfiles `z` or
`Z` line that changes an owner and names no mode leave setuid and
setgid on the file, which 4.0.6 did not do.

So on the night of 2026-12-25 each of the 195 origin commits then on
the line was looked up on `main`: the commits that name it, the ones
that later changed the lines it added, and a pass by keyword over the
commits on its files. A correction was classed as already on the line,
not needed (what it corrects did not come over), or needed; the needed
ones that were small were brought, each with its test seen failing on
the line first. A correction that does none of the three things the
search looked for would have been missed.

For 115 of the 195 origins no correction was found. 47 commits were
brought; they are the sixth batch in the line's CHANGELOG. Among them
`b57d835d`, which undoes the tmpfiles regression, `08008dcd` and five
more for `dynamic-user`, `7f657ed8` (no sync inside PID 1 when the
sync child cannot be started), four for descriptors in D-Bus replies,
and `fa892ff3` with `6c427f9d` for a start that waited for good on a
dependency stopped while held. Those two are in PID 1's state machine
and were validated on `main` by a model check that 4.0 does not have;
here they have their own tests and the package's suite behind them.

One finding reads the other way. A scenario of `main`'s tests passes
on the line before `1bbf7c44` and fails after it, which looked like a
regression from the backport. Traced on v4.0.6, it is not: 4.0.6
already wedges there with a plain stop, and passed with a forced stop
only because a forced stop of a woken dependency did not stay a stop.
`1bbf7c44` fixes that, and stays.

Needed on the line and not brought, each too large for the method or
standing on code 4.0 lacks:

- the sandbox block of step 4 (`0bbe3569` and what corrects it), and
  with it `d4fb905b`: since the third batch, under `protect-system`
  with a service directory, a `temporary-filesystem` or bind on
  `/proc` fails the start where 4.0.6 started the service. Read from
  the code, not run. It fails closed.
  **Update 2026-12-26, afternoon:** brought, see the note under
  step 4. The failed start was then shown by a test on `54bbd7eb`
  and passes at `24e33be5`.
- `dynamic-user`: `8a577f93` with `5ebef813`, `d9eba1f4`, `764b179e`,
  `f342ef1b`, `a19bedbb`, `c4d3896b`. On the line a start still
  re-owns a running service's nested or shared directory, a re-own
  crosses a mount point inside the tree, and a UID can be given back
  after the `cgroup` setting was changed and reloaded while processes
  run in the old one.
  **Update 2026-12-26, evening:** brought, at the owner's request, as
  the eighth batch: 31 commits, about 1400 lines without tests, one
  per commit of `main`. Besides the seven named here it holds their
  later corrections (`7e58d3ff`, `b57d0b23`, `5fa4d281`, `9ba8d7e6`,
  `26f2d0e7`, `b2f77fd4`, `34543e5d`, `aee63f93`, `208a50a0`,
  `2495a5c6`, `5276bf11`, `50e0ebf6`, `1a845d3e`, `bc870614`,
  `0632a518`), `main`'s form of the hard-link rule `ed888d57` in
  place of the hand-made one, and `8fa6c70c`, the cgroup a run was
  started in, which `c4d3896b` stands on. `8fa6c70c` is the one
  commit written by hand for this line, and it changes the stop of
  any service whose `cgroup` a reload changed. Left out: the new
  slinit-check warnings, `fdb9eb58`, `4032d245`, `0b849645`,
  `cfe00869`, `bb5cc1a1`. Two things for whoever updates a machine: a
  start without `dynamic-user` takes over a directory owned by a UID
  in 61184 to 65519, an administrator's account in that range
  included, and this line has no slinit-check warning for it; and
  between the revert of the hand-made hard-link rule and `main`'s
  there are ten commits without the rule, so a build is made from
  the tip.
- the state machine: seven scenarios of `main`'s
  `transition_restart_pin_test.go` fail on the line, all of them on
  the commit before `1bbf7c44` too. `main` fixed them with the series
  of 2026-12-07 (thirteen commits that correct one another) and some
  forty later ones. Also `519d8003`, `bf69bbd8`, `afa21579`.
- `5a117dc3` (656 lines): on 4.0 a reload whose `run-as` look-up
  fails, for any reason, ends the run of a service under smooth
  recovery.
- `45ccfce1` (a forced stop removes a pin), `0b5b924c` (a stop waits
  up to five seconds under the lock for a stuck health check; before
  the second batch that wait had no bound), `1707c5bb` (`remove-ipc`
  after a reload that changes `run-as`; no test seam, so a test would
  remove the machine's real IPC objects), `3c78ddae`, `a49a536a`,
  `16a28bcb`.
- tests only: `0e2db0df` and `c8dfb008` do not apply as they are. With
  umask 002 the unit tests of `pkg/shutdown`, `pkg/rng` and
  `cmd/slinit` fail on the line on the modes of their own fixtures,
  as they did before any of this.

## What is deliberately not in scope

- Features, and fixes to code 4.0 does not have: the eleven commands
  that exist only on `main`, Varlink, the `systemctl`-style verbs, the
  directives added since 4.1.0.
- Behaviour changes that are not security fixes, however small. Three
  were turned away on that ground (`a351ddbc`, `f9e29489`, `d3142b55`).
- Cutting 4.0.7, and anything on `release/v4.0`. Both are the owner's.
  (2026-12-26: done at the owner's word, see the end.)
- Rewording the brought-over CHANGELOG entries. They are `main`'s
  words with the release and commit they came from; an entry of the
  second batch may describe more than the line received, and points at
  the commit that says what differs.
- Backports to anything older than 4.0.

## Known risks

- **The triage is not a measurement.** Two A rows of 51 were wrong
  when run (above). The same share among the rows not yet acted on
  would mean dozens of entries listed as applying that do not, and
  nothing says the error runs only that way: an entry judged "not
  applicable" was never run at all.
- **A fix that is on the line and wrong.** 54 commits were adapted by
  hand in code that runs as PID 1. For each, the fix's test was seen
  failing without the change, but not always against the old code:
  where the new tests do not compile against it, "without the change"
  was the new code with the fix logic taken out (six of the eight
  commits in the process group, by its own report; the other groups
  used the same method in places and were not counted). For two of the
  `dynamic-user` commits, the ones adapted from `bfc6f8ec` and
  `5528370e`, not every new test was shown to fail.
- **The line no longer takes `main`'s patches as they are.** Before
  2026-12-25 a later fix either applied to 4.0 or did not. Now 54
  commits differ from their originals, several are partial, and
  `crashguard.Go` is a plain `go` wherever a fix used it. A fix made
  on `main` tomorrow in the same places will conflict, and the person
  resolving it has to know what 4.0 left out.
- **Tests carry `main`'s assumptions.** Two functional cases and one
  unit test that came with fixes failed on 4.0 for reasons that had
  nothing to do with the fix. More may be waiting in cases that pass
  for the wrong reason.
- **The container probe on 4.0 is the weaker one.** `main`'s is a
  later port of systemd's. The part of `e29b954b` that lets a
  container's PID 1 exit when the reboot call is refused was left out
  for that reason, so a container without `CAP_SYS_BOOT` behaves at
  shutdown as it did on 4.0.6. Which containers the 4.0 probe misses
  was not measured.
- **One test fails under load on the 4.0 base itself.**
  `TestForwardOnlyLoopSurvivesALongLine` in `pkg/service` failed 3 of
  8 runs under twelve CPU hogs on `25c5714f` and 3 of 8 on the
  adapted branch. A red unit job naming it is not evidence against a
  backport.
- **The per-entry tables are raw.** The eleven files under
  [release-slinit-lts-4.0-backports/](release-slinit-lts-4.0-backports/s01.md)
  are the agents' output as written, read against `482dd01f`: they do
  not say what has been brought over since, and the rows found wrong
  are corrected in this document only. Line numbers in them are
  those of `main`'s CHANGELOG.md as it was read that day, a few
  commits after v4.24.0.

## The 4.0.7 release

Added 2026-12-26. The owner closed the line at `c692049a` and asked
for the release. The cut is `6bbd4d45` on `release/v4.0`, with
`lts/v4.0` brought to the same commit, and the tag `v4.0.7` is
annotated and signed, like every tag since v3.0.0. The cut touches the
CHANGELOG, the README and the roadmap only, so the test run on
`c692049a` is the one that covers it.

The release has 43 entries under Security, 267 under Fixed and 2 under
Changed; it adds no directive, option, command or flag, and the
control protocol stays at version 7. It is not an ordinary patch
release, and its
[CHANGELOG section](https://github.com/sunlightlinux/slinit/blob/6bbd4d45311f5a76224c1bb77628a86e681b742e/CHANGELOG.md)
says so first: a Compat note lists the changes a 4.0.6 setup is most
likely to meet, and each batch's introduction lists the rest.

Step 1 of the order of work asked for a decision on what 4.0.7 may
change before it was cut. The decision taken is that everything on the
line ships. Most of the changes come with security fixes, which
STABILITY.md lets a patch release carry with a Compat note. Some do
not: the precedence of environment values, `failure-action` firing
for a boot service that cannot start, a start that brings a
dependency up again, and a reload of `cgroup` taking effect at the
next start. They are in the Compat note with the others. Whether the
"History" section of STABILITY.md should name them, as it names the
exceptions of earlier releases, is open.

> **Update 2026-12-26, late.** It names them now:
> [STABILITY.md, History](https://github.com/sunlightlinux/slinit/blob/1b872188b555689b0bb0722526cba16c3da01ae5/STABILITY.md#history)
> has an entry for v4.0.7 with six changes that are not security
> fixes (the four above, a `tty-path` service that no longer waits for
> the carrier, and the take-over of a directory owned by a UID of the
> dynamic pool). The entry is on `main` and, as `a4837ca3`, on
> `lts/v4.0`, one commit after the tag.

Not tried before the release, and said in its notes: the shutdown
changes on real hardware, the hardware watchdog on a device, a
`tty-path` service on a real serial line, the zsh and fish
completions, a user's FUSE mount under a sandbox path, and kernels
before 5.12 for the read-only remount.

Still needed on the line after 4.0.7, from the lists above: the state
machine series, `5a117dc3`, `45ccfce1`, `0b5b924c`, `1707c5bb`,
`3c78ddae`, `a49a536a`, the rest of `16a28bcb`, the bounded look-ups
that were written and kept off the line, and all of step 6.

### The packages

Added 2026-12-26, late. The release is packaged for Sunlight as its
own stack, beside the one the distribution runs (slinit 4.24.0), in
[slpkgs at `63de9f927240`](https://github.com/sunlightlinux/slpkgs/tree/63de9f92724044071af8d818680a9cab001087bc/srcpkgs)
and on the mirror since 14:29 UTC:

| Package | Version | What it is |
|---|---|---|
| `slinit-lts` | 4.0.7_1 | slinit v4.0.7; conflicts with `slinit`, so no update moves a system from one to the other |
| `slinit-lts-openrc-shims` | 4.0.7_1 | the OpenRC names, as `slinit-openrc-shims` |
| `slinit-lts-services` | 20261226_1 | the boot services of `slinit-services` 20261108_20 without `logind` and `user-manager`; conflicts with `slinit-services` |
| `sunlight-base-lts` | 0.1_1 | `sunlight-base` with `slinit-lts-services`, without `libslinit-login-elogind` |

It could not be one package. `slinit-services` needs slinit 4.17 or
later, slpam needs 4.3.0, and 498 of the 549 service files in the
packaging tree set `log-type = journal`, which is a 4.1.1 setting:
slinit-check built from v4.0.7 refused 500 of the 549, all for that
line, and accepted all of them without it.

So `slinit-lts` carries one patch that is not in v4.0.7, named
`sunlight-log-type-journal-as-buffer.patch`: `log-type = journal` is
accepted and the output is kept in the in-memory buffer, read with
`slinitctl catlog`. The buffer holds the first 8192 bytes since the
service started. `slinit --version` still says v4.0.7. Whether the
same change should go into a 4.0.8, so that the package is the tag
unmodified, is open.

Booted in a virtual machine (QEMU/KVM, UEFI, ext4, installed with
xbps from the mirror, 164 packages): slinit v4.0.7 as PID 1, 21
services started and none failed, DHCP and sshd up, a reboot, a second
boot with the root mounted without recovery, and a poweroff; both
shutdowns ended within about a second. This is also the first time the
release's shutdown path ran outside tests. Not tried: real hardware,
BIOS boot, LUKS, LVM, btrfs, swap, a soft reboot, a shutdown with busy
mounts, and moving an installed system between the two stacks.

What a system installed from `sunlight-base-lts` does not have: login
sessions (no slinit-logind, no `pam_slinit`, no `/run/user/<uid>`), and
so no desktop, since slpam cannot be installed beside `slinit-lts`;
the services of gdm, lightdm, sddm and polkitd, which depend on
`logind` and do not load; `loginctl`, the coredump handler,
`systemd-detect-virt` and the other tools added between 4.4 and 4.24;
service output in the journal. It is a server and console flavour.
slinstaller and sldist do not know it yet: the install was made by
hand.

