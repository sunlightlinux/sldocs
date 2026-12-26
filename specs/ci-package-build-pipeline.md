# From a template change to a built package: the public pipeline

**Status:** implemented, as read on 2026-12-24 (UTC) in ci at
`b79e1fb` and slpkgs at `main` `7b445e3` and `next` `0a8f65a`. Nothing
was built or run for this document, and the path from a built package
to the mirror is not in the public repositories.

> **Update 2026-12-26.** Read again in ci at `0c8c1fc`, slpkgs `main`
> at `e5b1c26` and `next` at `dcb005b`. slpkgs' workflows and scripts
> are the same files (`compare/7b445e3...e5b1c26` lists only the
> `Jenkinsfile`, a comment), and ci's `Jenkinsfile` and
> `bin/slpkgs-build` are unchanged; ci's README gained one passage,
> noted under the open questions. The statements below that were read
> from GitHub's list of Actions runs (start times of scheduled runs,
> the run of 2026-12-24 20:48 UTC, the three runs with no "Sync next"
> after them) can no longer be read there: the run lists of the
> organization's repositories were cleared on 2026-12-26
> (`gh api repos/sunlightlinux/slpkgs/actions/runs -q .total_count`
> prints 0). They stand as read on 2026-12-24.

The scripts and workflows below were read, not executed. What Jenkins
did on a given day is visible from outside only as commit statuses and
workflow runs on GitHub; where the document uses those, it says so.

## Scope

How a change to `srcpkgs/<package>/template` in
[slpkgs](https://github.com/sunlightlinux/slpkgs) becomes a package
file on a build machine, as far as the public repositories show it:

- the three branches of slpkgs and what moves each;
- what the Jenkins pipeline in
  [ci](https://github.com/sunlightlinux/ci) does when `next` moves;
- which checks every Sunlight repository runs, and where each is
  defined;
- what checks the pipeline itself.

Not covered:

- Signing and publishing. ci's [README][ci-readme] says of the
  pipeline "Nothing in it signs or publishes", and of the rest: "The
  scripts and settings of the machines that build, sign, publish and
  watch the distribution are kept elsewhere, in a private repository."
  This document says nothing about how they work.
- The build machines themselves, the Jenkins controller and its
  address. The public files name two agent labels, `sunlight` and
  `sunlight2`, and that is all that is used here.
- How `xbps-src` builds a package: that is void-packages' `Manual.md`,
  carried on `next`.
- Whether the mirror is current. That is a requirement with its own
  measurements:
  [requirements/slpkgs-mirror-not-behind-next.md](../requirements/slpkgs-mirror-not-behind-next.md).

## The specification

### The branches of slpkgs

| Branch | Holds | Moved by | How |
|---|---|---|---|
| `mainline-check` | void-packages `master`, with Void's commit hashes | the workflow "Sync void-packages" ([`sync-mainline-check.yml`][sync-mc]) | fast-forward only; a commit Void lacks makes the job fail |
| `next` | `mainline-check` plus Sunlight's commits; packages are built from it | people, with one commit per package ([CONTRIBUTING][slpkgs-contrib]), and the workflow "Sync next" ([`sync-next.yml`][sync-next]) | pushes of commits; a rebase onto `mainline-check` and a force-push |
| `main` | documents, the workflows and their scripts; no `srcpkgs/` | people | ordinary commits |

"Sync void-packages" is scheduled at 03:30 and 15:30 UTC and can be
started by hand. "Sync next" starts when a run of it completes,
whatever its result, and can also be started by hand. The schedule is
a request: the scheduled runs GitHub lists for 2026-12-19 to
2026-12-24 (`gh api repos/sunlightlinux/slpkgs/actions/runs`) started
between 09:39 and 11:00 UTC and between 19:11 and 22:40 UTC.

What "Sync next" does to `next`, in the order of its script:

| Step | Rule |
|---|---|
| Compare | if `next` already contains `mainline-check`, stop |
| Rebase | Sunlight's commits are rebased onto `mainline-check`; no merge commits |
| Conflict | `resolve-template-conflict.py` takes the version and revision kind; anything else goes to a model, when its key is configured, whose answer, if it passes the checks, becomes a `sync/next-*` branch and a pull request, never a push to `next` by this job (a person's later `apply` run of the workflow is what pushes such a branch); otherwise the job fails and pushes nothing |
| Revisions | a template Sunlight changes whose `revision=` is not above Void's gets Void's + 1, in a commit titled "srcpkgs: keep revisions above Void's after rebasing on ..." |
| Checks | no conflict marker in a file Sunlight touches; every changed `srcpkgs/*/template` passes `bash -n` |
| Tag | if the push rewrites history, the tip being replaced is tagged first |
| Push | `git push --force-with-lease=next:<the tip the run started from>` |

The lease is what protects a commit pushed during a run. The run of
2026-12-24 20:48 UTC shows it: a commit reached `next` while it was
rebasing, the push was answered `! [rejected] HEAD -> next (stale
info)` (the log's column spacing collapsed), and the job failed without changing the branch. At the time
of reading, `next` was therefore 7 commits behind `mainline-check`
(`gh api .../compare/24bf391...0a8f65a`: `behind_by` 7) until the next
sync.

> **Update 2026-12-26.** `next` is no longer behind:
> `gh api .../compare/mainline-check...next` gives `behind_by` 0
> (`ahead_by` 579), after the sync of 2026-12-26 16:35 UTC.

The README's sections ["What is public today" and "How the mirror
works"][slpkgs-readme] describe the same steps at more length; the
workflow file is the source for the table above.

### The snapshot tags

A rebase gives every Sunlight commit a new hash, and a commit that no
branch or tag holds is removed by GitHub in time. Documents here cite
slpkgs commits by hash, so before a push that rewrites `next` the
workflow tags the tip it replaces:

```
next-<UTC date>-<first 12 hex of that tip>
```

The tag is made only when the old tip is not an ancestor of the new
one, is not made twice, and is never moved or deleted by the
workflow. `git ls-remote` listed 46 such tags on 2026-12-24, the
earliest dated 2026-11-29 (two tags).

> **Update 2026-12-26.** 49 such tags. The three added are
> `next-2026-12-25-0a8f65ab16ec`, `next-2026-12-26-63de9f927240` and
> `next-2026-12-26-40d3d59ccb6a`; the first is what keeps the commit
> this document's links to `next` are pinned to.

Cite the commit, not the tag: the tag only keeps the commit alive.
The tag is pushed before the lease is tested, so a tag can name a tip
that was not replaced after all (`next-2026-12-24-362e7f2fbaea` is
the parent of today's tip).

### What Jenkins does when next moves

The pipeline is ci's [`Jenkinsfile`][ci-jenkinsfile]. It has three
stages:

| Stage | Runs for | Does |
|---|---|---|
| Check | every branch and pull request of ci | `tools/check --strict` |
| Watch slpkgs next | ci's `main` only | a depth-1 checkout of slpkgs `next` into the workspace, used for nothing but the poll |
| Build packages | ci's `main` only | `slpkgs-build --changed`, or `slpkgs-build $PACKAGES` when the `PACKAGES` parameter is set |

- **Trigger.** `pollSCM('H/15 * * * *')`: Jenkins compares the
  repositories the last run checked out, which are ci itself and
  slpkgs `next`, every 15 minutes, and starts a run when either has a
  new commit. No webhook is involved.
- **One at a time**, at most 6 hours a run, the last 50 runs kept.
- **Which machine.** The agent label is the `AGENT` parameter, whose
  choices are `sunlight` and `sunlight2`. A polled run has no one to
  choose, so it takes the first.
- **Which script.** The stage calls `slpkgs-build` from the agent's
  `PATH`, not `bin/slpkgs-build` of the checkout. The README says the
  installed copy is put there by hand after a change.
- **A failed run** sends a message to an ntfy topic held as a Jenkins
  credential, and so does the first good run after it.

One observation from outside, for scale: today's tip of `next` was
committed at 20:53:04 UTC, and Jenkins set a `pending` status on ci's
`main` commit at 21:07:14 and `success` at 21:21:30 (run 126). What
that run built is in its log, which is not public.

### slpkgs-build --changed

[`bin/slpkgs-build`][slpkgs-build] works in `$HOME/slpkgs` of the user
that runs it, under an exclusive lock on `$HOME/.slpkgs-build.lock`;
a second call waits for the first. In `--changed` mode:

1. `git fetch --depth 2 origin next`. Call the fetched tip *new* and
   the commit `refs/slpkgs/last-built` points to *old*.
2. If *old* equals *new*: print "nothing new", exit 0. No reset is
   made; step 6 (the Go cache) still runs.
3. `git reset --hard` to *new*. Anything committed locally in that
   tree is gone, which is why the tree is Jenkins' own.
4. Choose what to build:

   | Case | Built |
   |---|---|
   | *old* exists and its tree is still in the repository | the packages owning the paths of `git diff --name-only old new -- srcpkgs` |
   | that list has more than `SLPKGS_MAX_CHANGED` names (default 15) | only the packages of the tip commit (`git diff new^ new -- srcpkgs`) |
   | no *old*, or its objects are gone | only the packages of the tip commit |

   A path's owner is its directory under `srcpkgs/`; a directory that
   is a symbolic link (a subpackage) is replaced by its target; a name
   with no `template` file, such as a removed package, is dropped.
5. For each package, in sorted order: `./xbps-src clean <pkg>`, then
   `./xbps-src pkg <pkg>`, with no other option. A failure is recorded
   and the loop goes on to the next package.
6. Empty `hostdir/gocache-*` if it is above `SLPKGS_GOCACHE_MAX_GB`
   (default 20; 0 disables).
7. If every build succeeded, or there was nothing to build, set
   `refs/slpkgs/last-built` to *new* and exit 0. If any failed, exit
   with 1 and leave the reference where it was.

Consequences that follow from that text and are easy to miss:

- **Above the limit, the rest is skipped for good.** When more than 15
  packages changed, the tip commit's packages are built, and on
  success the reference moves to *new*. The other changed packages
  are not built by a later `--changed` run either, unless they change
  again. The script's comment gives the reason for the limit: the
  branch "was most likely rebased onto a newer Void".
- **The diff does not know who made a change.** Below the limit, a
  template Void updated and a template Sunlight changed are built
  alike. The tip commit after a sync is the last Sunlight commit, or
  the "keep revisions" commit when the sync made one.
- **Only `srcpkgs/` counts.** A change to `common/`, `etc/` or
  `xbps-src` alone builds nothing.
- **A failure is retried only when a run starts.** The reference
  stays, so the next run builds the same set plus what came after;
  but the poll starts a run only when `next` or ci moves.
- **The reference is per tree.** Each build machine has its own
  `refs/slpkgs/last-built`, so the two do not share what was built.

The other calls:

| Call | Does |
|---|---|
| `slpkgs-build <pkg>...` | fetch (depth 1), reset to `next`, build the named packages |
| `slpkgs-build --no-sync <pkg>...` | build them in the tree as it is |
| `slpkgs-build --prune-cache` | step 6 only |

None of these reads or moves `refs/slpkgs/last-built`.

### What a build leaves behind

| Thing | Where |
|---|---|
| package files, unsigned | under `hostdir/binpkgs/` of the tree; the README and the script's comment say `hostdir/binpkgs/next` |
| the reference | `refs/slpkgs/last-built` in the tree's git repository, on success |
| a log | lines `== START`, `== OK`, `== FAIL` per package, with a time, in the Jenkins run |
| a commit status | `continuous-integration/jenkins/branch` on ci's commit, not on slpkgs' |

The script does not name the output directory. `xbps-src` at `next`
puts packages in `hostdir/binpkgs/<branch>` when the checked-out
branch is not `master` (the block "Set XBPS_REPOSITORY to our current
branch" in [`xbps-src`][xbps-src]), so `binpkgs/next` holds when the
tree's local branch is called `next`.

A status on ci's commit says the run passed, not which slpkgs commit
or packages it was about.

### Exit status of slpkgs-build

| Status | When |
|---|---|
| 0 | every named or changed package built; or nothing new; or nothing to build; or `--prune-cache` done |
| 1 | at least one package failed to build, or was named and has no template |
| 2 | wrong usage, or `SLPKGS_GOCACHE_MAX_GB` is not a whole number |
| other | a command outside the build loop failed (`set -e`): for example the fetch; the status is that command's |

The pipeline stage fails on any non-zero status.

### Checks each repository runs

Read at each repository's `main` on 2026-12-24. "Jenkins" is the
`Jenkinsfile` at the root, which the organization folder runs for
every branch and pull request that carries it; "Actions" is a file
under `.github/workflows/`. Only ci's `Jenkinsfile` has a trigger of
its own or builds a package.

| Repository | File | Starts on | Runs |
|---|---|---|---|
| ci | [`Jenkinsfile`][ci-jenkinsfile] | branch, pull request, poll | `tools/check --strict`; on `main`, the package build |
| ci | no workflows | | |
| slpkgs `main` | [`Jenkinsfile`][slpkgs-jf] | branch, pull request | `check-md.sh` (links, quotes); every `.github/scripts/*.py` parses |
| slpkgs `main` | [`sync-mainline-check.yml`, `sync-next.yml`][slpkgs-wf] | schedule; after the first | move the branches (above); the second checks markers and `bash -n` before its push |
| slpkgs `main` | [`packages-behind.yml`][slpkgs-wf] | Mondays 05:47 UTC | a report: templates against project tags, mirror against templates; never fails on a lag |
| slpkgs `main` | [`ci-triage.yml`][slpkgs-wf] | a sync failed | a model reads the log's end and writes a probable cause in the summary |
| slpkgs `next` | no `Jenkinsfile`; Void's `build.yaml`, `container.yaml`, `cycles.yaml`, `stale.yaml` | see "Deliberate divergences" | nothing observed |
| slkernel | [`Jenkinsfile`][slkernel-jf] | branch, pull request | `check-md.sh`; `shellcheck` on the scripts |
| slkernel | [`sync-android-mainline.yml`, `sync-next.yml`, `ci-triage.yml`][slkernel-wf] | schedule; after the first; on failure | move the kernel branches; no kernel is built |
| slinit | [`Jenkinsfile`][slinit-jf] | branch, pull request | `go vet`, build, unit tests with the race detector |
| slinit | [`tests.yml`][slinit-wf] | pull request; push to `main`, `lts/**`, `release/**` | jobs `unit`, `functional`, `perf`, `udev-eudev`, `container`, `fuzz` (and `vm-image`) |
| slinit | [`soak.yml`, `upstream-watch.yml`][slinit-wf] | nightly; weekly | a container soak; a digest of upstream changes |
| slinit | [`release-notes.yml`, `tarball-verify.yml`, `slsa-goreleaser.yml`][slinit-wf] | a tag; a release | notes check; tarball verification; provenance build |
| slpam | [`Jenkinsfile`][slpam-jf] | branch, pull request | build with warnings as errors, `make check`, unit tests, the same under ASan and UBSan, `slpam-audit` fixtures, the library |
| slpam | [`tests.yml`][slpam-wf] | pull request; push to `main` | jobs `build`, `static-analysis`, `e2e`, `real-daemon`, `elogind`, `libelogind-differential`, `audit-differential`, `fuzz`, `musl` |
| slpam | [`release-notes.yml`, `tarball-verify.yml`][slpam-wf] | a tag | notes check; tarball verification |
| slinstaller | [`Jenkinsfile`][slinstaller-jf] | branch, pull request | `gofmt`, `go vet`, build, unit tests with the race detector |
| slinstaller | [`tests.yml`][slinstaller-wf] | pull request; push to `main` | jobs `unit`, `fuzz`, `govulncheck`, `dry-run`, `loop` |
| slinstaller | [`release-notes.yml`][slinstaller-wf] | a tag | notes check |
| slxbps | [`Jenkinsfile`][slxbps-jf] | branch, pull request | `go vet`, build, build for five other architectures, unit tests with the race detector |
| slxbps | [`tests.yml`][slxbps-wf] | pull request; push to `main`, `dev/**` | jobs `unit`, `fuzz`, `govulncheck`, `container`, `upstream`, `frontend` |
| slxbps | [`release-notes.yml`, `tarball-verify.yml`][slxbps-wf] | a tag | notes check; tarball verification |
| sldist | [`Jenkinsfile`][sldist-jf] | branch, pull request | `gofmt`, `go vet`, build, unit tests with the race detector, `sldist check`, `shellcheck` on overlay scripts; no image is built |
| sldist | no workflows | | |
| slmanifests | [`Jenkinsfile`][slmanifests-jf] | branch, pull request | `xmllint`, `check-manifest.sh` |
| slmanifests | [`check-manifest.yml`][slmanifests-wf] | pull request, push to `main`, weekly | the same check, and a real `repo sync` |
| .github | [`Jenkinsfile`][dotgithub-jf] | branch, pull request | `check-org.sh` |
| .github | [`check-org.yml`, `check-claims.yml`][dotgithub-wf] | `check-org`: pull request, push to `main`, weekly. `check-claims`: push to `main` of the profile or the claims script, weekly | the same check and its `--external` form; the profile against each README |
| sldocs | [`Jenkinsfile`][sldocs-jf] | branch, pull request | `check-docs.sh` |
| sldocs | [`check-docs.yml`, `check-drift.yml`][sldocs-wf] | pull request, push to `main`, weekly; twice a week | the same check and `--external`; documents against the code they cite |

slinit, slpam, slinstaller, slxbps and slkernel also carry a
`ci-triage.yml` that runs after a failed workflow; it is advice in the
run summary and gates nothing.

None of these rows connects to the package build. A project's tests
pass or fail on the project's commit; the package is built from the
template on `next`, when the template changes, whatever the state of
the project's CI. The comment at the top of `packages-behind.yml`
says the same from the other side: a release is tagged "and the
template on next keeps the old version until somebody bumps it".

### What is verified about the pipeline itself

| Check | Covers | Does not cover |
|---|---|---|
| [`tools/check`][ci-check], the Check stage | `bash -n` and ShellCheck on every script under `bin/` and `tools/` whose first line is a shell `#!`; with `--strict` a missing ShellCheck is a failure | behaviour: no script is run |
| the same, on a build machine | prints a note when `/usr/local/bin/slpkgs-build` differs from the repository's copy | it is a note; the run does not fail, and the stage then builds with the installed copy |
| slpkgs' `Jenkinsfile` | the two resolver scripts and `packages-behind.py` parse as Python | what they do |
| "Sync next" with `gemini_selftest` | the fallback, on a synthetic conflict, by hand | the deterministic resolver on real conflicts |

ci has no test of `slpkgs-build`: no file in the repository calls it
with a fixture tree (`git ls-files` at `b79e1fb` lists five files:
`Jenkinsfile`, `LICENSE`, `README.md`, `bin/slpkgs-build`,
`tools/check`). The rules in "slpkgs-build --changed" above are
therefore what the text of the script says, checked by nobody's test,
including this document's author, who did not run it.

## Deliberate divergences

From void-packages, whose tree and tools this pipeline uses:

- **`next` is rebased and force-pushed; Void's `master` only grows.**
  The reason, from `sync-next.yml`: the branch stays "Void, then
  Sunlight" with no merge commits. The cost is that a clone must
  `reset --hard`, that hashes change at every sync that brings
  something, and the snapshot tags above.
- **A Sunlight-changed template keeps `revision=` above Void's.** The
  conflict rule takes one above the higher of the two revisions, "so
  the result never sits below a package on the mirror" (README), and
  the step after each rebase applies the same rule to templates that
  merged cleanly. Why that
  matters to an installed system is in
  [the mirror requirement](../requirements/slpkgs-mirror-not-behind-next.md#who-needs-it-and-why).
- **Void's own workflows are carried, not used.** `next` has Void's
  four workflow files. GitHub's API lists four workflows for slpkgs,
  all from `main`, so none of Void's has run in the repository as it
  is today. Its `build.yaml` has a `pull_request` trigger on
  `srcpkgs/**` with no check of the repository's name; whether a pull
  request against `next` opened by a person would start it was not
  tried (the three pull requests so far were opened by the sync with
  the job's own token, which starts no workflow).
- **No build on a pull request.** A template change is built after it
  is on `next`, not before. `next` carries no `Jenkinsfile`, and ci's
  pipeline builds only from ci's `main`.

  > **Update 2026-12-26.** Five pull requests now
  > (`gh api "repos/sunlightlinux/slpkgs/pulls?state=all"`), all opened
  > by the sync. #1 and #2 were merged; #3, #4 (2026-12-25) and #5
  > (2026-12-26) were closed without being merged, and the `sync/`
  > branches of #4 and #5 still exist, so the `apply` job, which deletes
  > the branch it applies, did not apply them.

From what a reader may expect of a build pipeline:

- **Not everything that changed is built** (the limit of 15, and
  `srcpkgs/` only). Recorded as an open question below, because the
  public repositories do not say what builds the rest.
- **The script that runs is the installed one**, so the text at a
  commit of ci describes the build machines only as far as somebody
  copied it. The reason given is in the README, and `tools/check`
  prints the difference.
- **Pull requests from forks are not built by Jenkins** on any
  repository: the README's setup has "Do not discover pull requests
  from forks", because a check script would run from the fork's tree
  on a build machine.

## Open questions

Not known from the public side:

- **Who or what starts signing and publishing, and when.** The
  pipeline ends at unsigned files on a build machine. The comment at
  the top of `slpkgs-build` calls the rest "a manual step"; nothing
  public says how often it is taken. This is a question of
  responsibility: a package the pipeline built is not served until
  somebody acts.
- **How long a template change takes to reach the mirror.** Up to the
  build it can be bounded from the files: at most 15 minutes for the
  poll, then the build. Past the build there is no public figure. The
  only measurements are point-in-time comparisons of the mirror with
  `next`, in
  [the requirement](../requirements/slpkgs-mirror-not-behind-next.md#how-it-is-verified);
  they show the result, not the delay.
- **What builds the packages `--changed` skips.** A sync that brings
  more than 15 changed packages builds the tip commit's only. The
  requirement's measurement of 2026-12-24 found 2 packages older than
  their template in its first run and none in the next two. If syncs
  do exceed the limit, the skipped packages are built by some route
  that is not in the public repositories. Whether a typical twice-daily
  sync is above or below 15 was not counted.
- **Whether the installed `slpkgs-build` equals the public one** on
  either build machine today. Only a run's log shows the note.
- **Whether the second build machine builds on its own.** By the
  `Jenkinsfile` a polled run goes to `sunlight`; `sunlight2` builds
  when a person starts a run with that choice. Not confirmed from a
  run.
- **Where dependencies come from during a build.** The tree's
  `etc/xbps.d/repos-remote.conf` at `next` names Void's repository; a
  build machine can override it in files git does not track. Not
  known which it does.
- **Runs that are not listed.** Three "Sync void-packages" runs
  (2026-12-21 11:00 and 22:40, 2026-12-22 10:37 UTC) have no "Sync
  next" run after them in GitHub's list. Whether none started or the
  records are gone was not established.

  > **Update 2026-12-26.** ci's README at `0c8c1fc` now says it: after
  > a `--changed` run that built only the tip commit's packages "the
  > other packages that changed are not built by a later run of this
  > mode: they have to be built some other way (`slpkgs-build
  > <package>...`)", and a change outside `srcpkgs/` "starts no build".
  > So the route is named, a build by hand; who runs it and when is
  > still not public. The measurement of 2026-12-26 in
  > [the requirement](../requirements/slpkgs-mirror-not-behind-next.md#the-measurement-of-2026-12-26)
  > shows the case: 382 packages behind their templates 100 minutes
  > after a sync.

Decisions not made, as far as the files show:

- Whether `slpkgs-build` gets a test (a fixture repository with a
  rebased `next` would exercise every row of step 4).
- Whether a run should record which slpkgs commit and packages it
  built somewhere public, since the commit status says neither.

[ci-readme]: https://github.com/sunlightlinux/ci/blob/b79e1fbf640738e86e432335ca4d60168dc70b27/README.md
[ci-jenkinsfile]: https://github.com/sunlightlinux/ci/blob/b79e1fbf640738e86e432335ca4d60168dc70b27/Jenkinsfile
[slpkgs-build]: https://github.com/sunlightlinux/ci/blob/b79e1fbf640738e86e432335ca4d60168dc70b27/bin/slpkgs-build
[ci-check]: https://github.com/sunlightlinux/ci/blob/b79e1fbf640738e86e432335ca4d60168dc70b27/tools/check
[slpkgs-readme]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/README.md
[slpkgs-contrib]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/CONTRIBUTING.md
[sync-mc]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/.github/workflows/sync-mainline-check.yml
[sync-next]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/.github/workflows/sync-next.yml
[slpkgs-jf]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/Jenkinsfile
[slpkgs-wf]: https://github.com/sunlightlinux/slpkgs/tree/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/.github/workflows
[xbps-src]: https://github.com/sunlightlinux/slpkgs/blob/0a8f65ab16ec40d496421138f7453543ea365dbe/xbps-src
[slkernel-jf]: https://github.com/sunlightlinux/slkernel/blob/e9615035f90516141d3ac218e8f2152e97f68c87/Jenkinsfile
[slkernel-wf]: https://github.com/sunlightlinux/slkernel/tree/e9615035f90516141d3ac218e8f2152e97f68c87/.github/workflows
[slinit-jf]: https://github.com/sunlightlinux/slinit/blob/9932628b9ac7cf3d6f9f3da51fd1f591fbb1cc23/Jenkinsfile
[slinit-wf]: https://github.com/sunlightlinux/slinit/tree/9932628b9ac7cf3d6f9f3da51fd1f591fbb1cc23/.github/workflows
[slpam-jf]: https://github.com/sunlightlinux/slpam/blob/c22fbb5fa9fe4059c9c813a7682a0341b972b797/Jenkinsfile
[slpam-wf]: https://github.com/sunlightlinux/slpam/tree/c22fbb5fa9fe4059c9c813a7682a0341b972b797/.github/workflows
[slinstaller-jf]: https://github.com/sunlightlinux/slinstaller/blob/d9d1c23c0910a221878b3e8329f09d5b0fc218c5/Jenkinsfile
[slinstaller-wf]: https://github.com/sunlightlinux/slinstaller/tree/d9d1c23c0910a221878b3e8329f09d5b0fc218c5/.github/workflows
[slxbps-jf]: https://github.com/sunlightlinux/slxbps/blob/e6e9cc8259b3416a68be31ce88f338d0f45fe96c/Jenkinsfile
[slxbps-wf]: https://github.com/sunlightlinux/slxbps/tree/e6e9cc8259b3416a68be31ce88f338d0f45fe96c/.github/workflows
[sldist-jf]: https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/Jenkinsfile
[slmanifests-jf]: https://github.com/sunlightlinux/slmanifests/blob/6b0032cfbd45f1f92150754d6abc09fd3b07e6d3/Jenkinsfile
[slmanifests-wf]: https://github.com/sunlightlinux/slmanifests/tree/6b0032cfbd45f1f92150754d6abc09fd3b07e6d3/.github/workflows
[dotgithub-jf]: https://github.com/sunlightlinux/.github/blob/23b6ec720471e19a8da510a85c341066eebe6ac1/Jenkinsfile
[dotgithub-wf]: https://github.com/sunlightlinux/.github/tree/23b6ec720471e19a8da510a85c341066eebe6ac1/.github/workflows
[sldocs-jf]: https://github.com/sunlightlinux/sldocs/blob/f08808f2fdff2e59193712c1b27ad1b823fe8076/Jenkinsfile
[sldocs-wf]: https://github.com/sunlightlinux/sldocs/tree/f08808f2fdff2e59193712c1b27ad1b823fe8076/.github/workflows
