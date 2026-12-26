# slkernel release tags: what a tag promises a packager

**Status:** implemented

Re-read on 2026-12-26 (UTC) against slkernel `main`
`c68149a8ea8ca428e9a71d22f9046dc424472ae5`, its 24 tags, `next`
(`047fe45e9f12`) and `next-full` (`36cd3202510b`), slpkgs `next`
`dcb005bf8cc8072d5d839319e0cb388df2264488`, and the public mirror's
index and `sources/` directory. Everything below was read with `git`
and `curl`; no kernel was built, installed or booted for this page, so
`uname -r` is derived from the source, not observed.

## Scope

The branch model, the sync workflows and the build steps are written up
in the slkernel [README][readme]; this document does not repeat them.
It records the contract a packager can rely on when handed a tag, the
state of every tag today, and the ways the naming can mislead.

It does not cover the kernel configuration (see
[../config/slkernel-kernel-config.md](../config/slkernel-kernel-config.md))
or the contents of the patches ([PATCHES.md][patches]).

The README and PATCHES.md are one release behind the repository: at
`main` `c68149a8` neither mentions `nf19`
(`git show slgh/main:README.md | grep -c nf19` prints 0, and so does
the same on `PATCHES.md`). The README's tag list ends at `nf18` and
PATCHES.md gives its hashes "as of `7.3.0-lowlatency-sunlight-nf18`".

## The specification

### The contract

A tag is `7.3.0-lowlatency-sunlight-n<N>` on `next` (package
`linux-next`) or `7.3.0-lowlatency-sunlight-nf<N>` on `next-full`
(package `linux-next-full`). For each of the 24 tags the following was
checked in a clone whose remote refs equal `git ls-remote slgh`:

- The tag is lightweight: `git cat-file -t <tag>` prints `commit`, and
  `git ls-remote --tags slgh` has no peeled (`^{}`) line.
- The tagged commit changes one file, `localversion`
  (`git show --format= --name-only <tag>`).
- `git show <tag>:localversion` is `-lowlatency-sunlight-<n|nf><N>`,
  the tag name without its `7.3.0`.
- Lines 2 to 4 of `git show <tag>:Makefile` are `VERSION = 7`,
  `PATCHLEVEL = 3`, `SUBLEVEL = 0`. The leading `7.3.0` of the tag
  name is the kernel version of that tree.

From these, `uname -r` of a kernel built from a tag is the tag name.
The last line of `scripts/setlocalversion` at `nf19` (the file is
identical at `n5`) is:

```
echo "${KERNELVERSION}${config_localversion}${LOCALVERSION}${scm_version}${file_localversion}"
```

`KERNELVERSION` is `7.3.0`, `file_localversion` is the `localversion`
file, and both slpkgs dotconfigs set `CONFIG_LOCALVERSION=""`. The
other two terms were not traced through a build.

That equality is what the packaging relies on. Both slpkgs templates
([`linux-next`][tpl-next], [`linux-next-full`][tpl-next-full]) carry a
`_kernver` that names `/usr/lib/modules/${_kernver}`, the files in
`/boot` and the `depmod` call; if it differs from `uname -r` the
installed modules directory does not match the kernel. Nothing in
either repository compares the two (see Open questions).

### Every tag today

Commit dates are committer dates in UTC
(`TZ=UTC git log -1 --date=format-local:%Y-%m-%d --format=%cd <tag>`).
"On its branch" is `git merge-base --is-ancestor <tag> slgh/next`
(`slgh/next-full` for `nf` tags). "Revision" is the `revision=` of the
slpkgs template in each commit of
`git log dcb005bf8cc -- srcpkgs/<pkg>/template` whose `_kernver` is
that tag; `-` means no commit in that history names the tag.

| Tag | Commit date | On its branch | Revision |
|---|---|---|---|
| `n1` | 2026-11-15 | yes | - |
| `n2` | 2026-11-22 | yes | 2 |
| `n3` | 2026-12-01 | yes | 3, 4 |
| `n4` | 2026-12-22 | yes | 5 |
| `n5` | 2026-12-24 | yes, the tip | 6 |
| `nf1` | 2026-11-15 | no | - |
| `nf2` | 2026-11-22 | no | - |
| `nf3` | 2026-11-22 | no | - |
| `nf4` | 2026-11-22 | no | - |
| `nf5` | 2026-11-22 | no | 5 |
| `nf6` | 2026-12-01 | no | 6 |
| `nf7` | 2026-12-04 | no | 7, 8 |
| `nf8` | 2026-12-13 | no | 9 |
| `nf9` | 2026-12-13 | no | 10, 11 |
| `nf10` | 2026-12-15 | no | 13 |
| `nf11` | 2026-12-16 | no | 14 |
| `nf12` | 2026-12-16 | no | 15 |
| `nf13` | 2026-12-17 | no | 16 |
| `nf14` | 2026-12-19 | yes | 17 |
| `nf15` | 2026-12-20 | yes | 18 |
| `nf16` | 2026-12-21 | yes | 19 |
| `nf17` | 2026-12-23 | yes | 20 |
| `nf18` | 2026-12-24 | yes | 21 |
| `nf19` | 2026-12-25 | yes, the tip | 22 |

`nf19` is five commits past `nf18`
(`git rev-list --count <nf18>..<nf19>`): four `SUNLIGHT:` patches, two
to ALSA and two to the AMD display and GPU drivers, and the
`localversion` commit. What the patches are is for PATCHES.md to say,
and it does not yet.

### Thirteen tags are on no branch

`nf1` to `nf13` are not ancestors of `next-full`, nor of any of the
other five branches `git ls-remote --heads slgh` lists (`main`, `next`,
`mainline-check`, `mainline-check-full`, `features+optimization`; the
same `--is-ancestor` test against each). The tags are the only refs
that hold those commits.

The README ("Versions and tags") gives the reason: the Sunlight patches
on `next-full` were rebuilt by hand for `nf14`, so the branch does not
descend from `nf13`. The ancestry agrees: each `nf` tag is an ancestor
of the next one from `nf1` to `nf13` and again from `nf14` to `nf19`,
and `nf13` is not an ancestor of `nf14`. The README states the
consequence: "deleting one of those tags would let the source of a
kernel that was shipped be collected."

On `next` nothing of the kind happened: `n1` to `n5` each descend from
the one before and all are ancestors of the branch.

### The two counters are independent

`n<N>` and `nf<N>` count separately, one per branch: `next` has been
tagged 5 times and `next-full` 19. Equal numbers do not correspond;
`n3` and `nf6` share a date, `n5` and `nf18` share another. An `nf`
tag is not "n plus the full patches" either: the branches are fed from
different AOSP branches (`android-mainline` and
`android-mainline-desktop`, README "Branches").

No document at slkernel `main` says what `nf` stands for
(`git grep -i 'stands for' slgh/main -- '*.md'` finds nothing). The
subject of the `nf1` commit is "SUNLIGHT: Append next-full keyword at
localversion", which supports reading it as "next-full".

### A tag, not a branch, names a shipped kernel

`next` and `next-full` move on their own. The workflow
`.github/workflows/sync-android-mainline.yml` at `main` `c68149a8` has
two schedules, `0 3 * * *` and `0 15 * * *`, and the README describes
the second workflow that carries each merge into `next` and
`next-full`. `next-full` has also been replaced once, for `nf14`.

Today both tips happen to sit on a tag: `git ls-remote --heads slgh`
gives `047fe45e9f12` for `next`, which is `n5`, and `36cd3202510b` for
`next-full`, which is `nf19`. The next upstream merge ends that.
Anything that records "the kernel we shipped" should record the tag.

### A package revision does not name its tag

The table above shows the slpkgs `revision` running ahead of `<N>`.
At slpkgs `next` `dcb005bf8cc`:

| Template | `revision` | `_kernver` suffix | Tarball suffix |
|---|---|---|---|
| [`linux-next`][tpl-next] | 6 | `n5` | `-n5.tar.gz` |
| [`linux-next-full`][tpl-next-full] | 22 | `nf19` | `-nf19.tar.gz` |

The `version` is `7.3.0` in both. The two counts parted because a
revision is also bumped for a change that is not a new tag: `n3` and
`nf7` each got a second revision from the commit "linux-next,
linux-next-full: enable LEDS_BRIGHTNESS_HW_CHANGED", `nf9` a second
one from a config commit, and the `nf10` commit goes from 11 to 13,
saying "Revision 12 was a test build that was never published."

The mirror agrees with the templates: in the index fetched on
2026-12-26 (`current/x86_64-repodata`, 14939 packages) `linux-next` is
`7.3.0_6` and `linux-next-full` is `7.3.0_22`.

To learn which tag a package was built from, read `_kernver` or the
distfile name in the template at that revision, not the revision
number. slpkgs `next` is force-pushed, so the commit hashes of the
history above change with each rebase; a past state stays reachable
only through a `next-<date>-<12hex>` tag of slpkgs.

### Only seven source tarballs are on the mirror

The templates fetch
`https://repo-default.ionutnechita.ro/sources/<pkg>-7.3.0-<n|nf><N>.tar.gz`.
A `curl -I` of that URL for each of the 24 tags on 2026-12-26 returned
200 for `n4`, `n5`, `nf14`, `nf16`, `nf17`, `nf18` and `nf19`, and 404
for the other seventeen. An older template revision therefore cannot
fetch its distfile from the mirror; the README's `git archive` command
can produce a tarball from the tag, but whether it reproduces the
recorded `checksum` was not tested.

### The prefix names a Linux version that will go stale

The prefix is `7.3.0` because that is the version of the tree: the
`Makefile` at every tag and at both branch tips says so. Upstream
keeps moving, and nothing in the repository says how the prefix is
advanced across a Linux release. The README lists "choosing or bumping
a Linux release" as deliberately out of scope, and the tag series has
never changed prefix, so there is no example to read it from.

## Deliberate divergences

One, made by two patches listed in [PATCHES.md][patches] (the
"Versioning" table) and present on both branches
(`git log <n5> -- scripts/setlocalversion`):

- "SUNLIGHT: scripts/setlocalversion: Move localversion* files to the
  end" puts `${file_localversion}` last in the `echo` quoted above, so
  the contents of `localversion` end the release string.
- "SUNLIGHT: scripts/setlocalversion: remove "+" tag for git repo
  short version" deletes the `echo "+"` in `scm_version()`, so no `+`
  follows the version when the tree is not at an annotated tag.

The script's `try_tag()` accepts a tag only if `git cat-file -t`
prints `tag`, that is an annotated one. These tags are lightweight, so
that lookup never matches and the suffix comes from the file alone.

## Open questions

- What `<N>` increments on is a convention, one per release cut by
  the maintainer ([CONTRIBUTING.md][contributing], "Cutting a
  release"), and is not enforced. At slkernel `main` the three
  workflows, the two scripts under `.github/scripts` and the
  `Jenkinsfile` mention neither `localversion` nor `revision`
  (`git grep -i -E 'localversion|revision' slgh/main -- .github
  Jenkinsfile` finds only a checkbox in the pull request template).
  Nothing checks that a new tag has a new `localversion`, or that a
  template's `_kernver` equals the tag its tarball was made from.
- The slkernel README still says, dated 2026-12-24, that the templates
  name `nf18` at revision 21. It is one tag and one revision behind.
  Whether the README should carry that figure at all, given that it
  goes stale with every release, is for its owner.
- Responsibility, not implementation: who decides when `7.3.0` becomes
  the next Linux version, and what the tag prefix does then.
- Responsibility, not implementation: whether old tags are kept
  installable. Today the tags `nf1` to `nf13` are kept but are on no
  branch, and seventeen of the 24 source tarballs are not on the
  mirror. No document states a retention rule for either.

## What changed in this page

Statements of earlier versions that were wrong or stopped holding. The
earlier text and its dated notes are in this file's git history up to
sldocs commit `8ab6441`.

| Earlier statement | Now | Since |
|---|---|---|
| Seven tags (`n1`, `n2`, `nf1`..`nf5`) | 24 tags (`n1`..`n5`, `nf1`..`nf19`) | `nf19`, 2026-12-25 |
| Every tag is reachable from its branch | `nf1`..`nf13` are on no branch | `nf14`, 2026-12-19 |
| `next-full` is 8 commits past its last tag | both branch tips are on a tag | read 2026-12-26 |
| The branch tip only moves forward | `next-full` was replaced once | `nf14`, 2026-12-19 |
| The package revision follows `<N>` | it does not: 6 for `n5`, 22 for `nf19` | revision 4 (`n3`), 8 (`nf7`) |
| "Where the counts parted was not traced" | traced, see the revision section | 2026-12-26 |
| Templates are in no pushed slpkgs branch | they are on slpkgs `next` | noted 2026-11-28 |
| README and PATCHES.md pinned to `199ffbb` | pinned to `c68149a8` | 2026-12-26 |
| The README says the revision follows `<N>` | true at `199ffbb` only; gone at `c68149a8` | by 2026-12-24 |
| Divergence: only the missing `+` was named | two patches, two effects | corrected 2026-12-05 |
| `nf` is written down nowhere | no document; the `nf1` commit subject says "next-full keyword" | 2026-12-26 |

Added on 2026-12-26, because the facts made the old scope incomplete:
the per-tag table and the count of source tarballs on the mirror. The
per-revision links to slpkgs commits `21a8fc3`, `d081672` and `362e7f2`
were dropped; the table's revision column replaces them.

[readme]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/README.md
[patches]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/PATCHES.md
[contributing]: https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/CONTRIBUTING.md
[tpl-next]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next/template
[tpl-next-full]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next-full/template
