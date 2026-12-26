# slkernel release tags: what a tag promises a packager

**Status:** implemented

## Scope

The branch model, the sync workflows and the build steps are written up
in the kernel README ([pinned][readme]); this document does not repeat
them. It records only the contract a packager can rely on when handed a
tag, as checked against the repository on 2026-11-28, and the ways the
naming can mislead.

It does not cover the kernel configuration (see
[../config/slkernel-kernel-config.md](../config/slkernel-kernel-config.md))
or the contents of the patches ([PATCHES.md][patches]).

> **Update 2026-12-24.** The two links above are pinned to slkernel
> `199ffbb` (2026-11-22). Both files have been rewritten since; as of
> `main` `5d64fdd` (2026-12-24) the [README][readme-main] lists every
> tag up to `n5` and `nf18` with its date, and
> [PATCHES.md][patches-main] gives its hashes "as of" `nf18`.

> **Update 2026-12-26.** There is a tag the two files do not know:
> `7.3.0-lowlatency-sunlight-nf19`, on a commit of 2026-12-25. slkernel
> `main` is at `c68149a` (two commits after `5d64fdd`, both to the
> README), and `git show main:README.md | grep -c nf19` and the same on
> `PATCHES.md` both print 0: the README's list ends at `nf18` and
> PATCHES.md still gives its hashes "as of" `nf18`. `nf19` is five
> commits past `nf18` (`git rev-list --count nf18..nf19`): four
> `SUNLIGHT:` patches (two to ALSA, two to the AMD display and GPU
> drivers) and the `localversion` commit. What the patches are is for
> PATCHES.md to say, and it does not yet.

## The specification

Tags are `7.3.0-lowlatency-sunlight-n<N>` on `next` (package
`linux-next`) and `...-nf<N>` on `next-full` (package `linux-next-full`).
Checked against the repository:

- All seven tags (`n1`, `n2`, `nf1`..`nf5`) are lightweight
  (`git cat-file -t <tag>` prints `commit`), each on the commit that
  writes the `localversion` file, and each is reachable from the matching
  branch (`git branch -r --contains <tag>`).

  > **Update 2026-12-02.** two tags have been added since, `n3` and
  > `nf6`, both on commits dated 2026-12-01. Each passes the same
  > checks, read through the GitHub API: `git/ref/tags/<tag>` has
  > object type `commit` (lightweight),
  > `contents/localversion?ref=<tag>` is `-lowlatency-sunlight-n3` and
  > `-nf6`, `contents/Makefile` says `7.3.0`, and `compare/<tag>...next`
  > (`...next-full`) is `behind_by` 0, so each is reachable from its
  > branch.

  > **Update 2026-12-24.** "reachable from the matching branch" no
  > longer holds for `nf1`..`nf13`. The GitHub API's
  > `compare/<tag>...next-full` gives status `diverged` for each of the
  > thirteen, with `behind_by` from 5 (`nf1`) to 148 (`nf13`); for
  > `nf14`..`nf18` it gives `behind_by` 0, and `compare/<tag>...next`
  > gives `behind_by` 0 for `n1`..`n5`. The [README][readme-main]
  > ("Versions and tags") gives the reason: the Sunlight patches on
  > `next-full` were rebuilt by hand for `nf14`, so the branch does not
  > descend from `nf13`. The thirteen tags themselves are still listed
  > by `git ls-remote --tags`.
- At every tag, `git show <tag>:localversion` is
  `-lowlatency-sunlight-<n|nf><N>` and the top of `Makefile` says
  `7.3.0` (`VERSION = 7`, `PATCHLEVEL = 3`, `SUBLEVEL = 0`). The leading
  `7.3.0` of the tag name is the kernel version *of that tree*.
- So `uname -r` of a kernel built from a tag is the tag name. That is the
  invariant the packaging relies on: the template's `_kernver` must equal
  it, or the installed modules directory does not match the kernel.
- `n<N>` and `nf<N>` are independent counters on independent branches.
  `n1`/`nf1` and `n2`/`nf2` share a number and a date (2026-11-15,
  2026-11-22), and `nf3`–`nf5` were also tagged on 2026-11-22; the
  numbers still do not correspond. As of this date `next` has been tagged twice
  and `next-full` five times. An `nf` tag is not "n plus the full
  patches": the two branches merge different upstream branches
  (`android-mainline` versus `android-mainline-desktop`).
- What `nf` stands for is not written down anywhere in the repository.
  "next-full" is the reading the README's branch table supports; treat it
  as that, not as a definition.

  > **Update 2026-12-26.** With `nf19` the reachable range is
  > `nf14`..`nf19`: `git merge-base --is-ancestor <tag> next-full`
  > succeeds for `nf14` and `nf19` and fails for `nf13`, on a checkout
  > whose branches equal `git ls-remote --heads`. `nf19` is the tip of
  > `next-full` (`36cd320`). The README at `main` `c68149a` now says
  > what follows for the thirteen older tags: "no branch contains
  > them, so deleting one of those tags would let the source of a
  > kernel that was shipped be collected." Only `next-full` was tested
  > here, not the repository's other branches.

  > **Update 2026-12-02.** `next` has now been tagged three times and
  > `next-full` six (`git ls-remote --tags` lists `n1`..`n3` and
  > `nf1`..`nf6`); `n3` and `nf6` share a date, and the numbers still
  > do not correspond.

  > **Update 2026-12-24.** `git ls-remote --tags` lists `n1`..`n5` and
  > `nf1`..`nf18`: `next` has been tagged five times and `next-full`
  > eighteen. The newest two of each series were checked the same way
  > as on 2026-12-02 (`n4`, `n5`, `nf17`, `nf18`): each is lightweight,
  > has its own name in `localversion` and `7.3.0` in `Makefile`, and
  > is reachable from its branch (`behind_by` 0). Their commits are
  > dated 2026-12-22 (`n4`), 2026-12-24 (`n5`), 2026-12-23 (`nf17`) and
  > 2026-12-24 (`nf18`). `nf7`..`nf16` were not checked for this
  > update.

  > **Update 2026-12-26.** `git ls-remote --tags` lists 24 tags,
  > `n1`..`n5` and `nf1`..`nf19`: `next-full` has been tagged nineteen
  > times. None of the 24 has a peeled (`^{}`) line, so all are
  > lightweight. `nf19` was checked like the others: `git cat-file -t`
  > prints `commit`, `localversion` is `-lowlatency-sunlight-nf19`,
  > and its commit ("SUNLIGHT: Update next keyword at localversion") is
  > dated 2026-12-25.

### Tags are the only stable name

`next` and `next-full` move on their own: the sync workflows merge
upstream into them twice a day. At the time of writing `next-full` is 8
commits past `nf5`, none carrying a new tag. The branch tip is therefore
not reproducible and not a release; the README builds the source tarball
with `git archive` from the tag for that reason. Anything that records
"the kernel we shipped" should record the tag, not a branch.

> **Update 2026-12-24.** "twice a day" still holds: at slkernel `main`
> `5d64fdd`, `.github/workflows/sync-android-mainline.yml` has two
> `cron` lines, `0 3 * * *` and `0 15 * * *`. The branch tip is less
> stable than this section says: besides moving forward, `next-full`
> was replaced once, for `nf14` (see the 2026-12-24 note under the
> first item of the list above).

### A tag names a Linux version that will go stale

The tag prefix is `7.3.0` because that was the version of the tree when
the scheme began. Upstream keeps moving; a later release will carry
whatever version the tree has then. Nothing in the repository says how
the prefix is advanced across a Linux release, and the single existing
example (the tag series has never changed prefix) cannot show it.

> **Update 2026-12-24.** Still so. The top of `Makefile` on both branch
> tips still says `7.3.0` (`contents/Makefile?ref=next` and
> `?ref=next-full`, read through the GitHub API), every tag has the
> `7.3.0` prefix, and the [README][readme-main] lists "choosing or
> bumping a Linux release" as deliberately out of scope without saying
> what happens to the prefix.

## Deliberate divergences

One, made by two patches recorded in [PATCHES.md][patches] (the
versioning table): `setlocalversion` is patched so that the contents of
`localversion` end the release string, and so that no `+` follows them.
(Until 2026-12-05 this paragraph named the second effect only; the table
had both patches at the pinned commit.)

Note that upstream `setlocalversion` looks for an *annotated* tag
matching the `localversion` contents; these tags are lightweight, so
that lookup does not apply and the suffix comes from the file alone.

## Open questions

- What the number in `n<N>`/`nf<N>` increments on is a convention (one
  per release cut by the maintainer), not enforced: nothing checks that
  a new tag has a new `localversion`, or that the packaging revision
  follows `<N>` as the README says. The slpkgs templates are not in any
  pushed slpkgs branch, so the second part is **not verified**.

  > **Update 2026-11-28.** the templates are now on slpkgs' `next`
  > branch ([`linux-next`][tpl-next],
  > [`linux-next-full`][tpl-next-full]). At `21a8fc3`, `linux-next` has
  > `revision=2`, distfile `...-n2.tar.gz` and
  > `_kernver="7.3.0-lowlatency-sunlight-n2"`; `linux-next-full` has
  > `revision=5`, `...-nf5.tar.gz` and `_kernver` equal to the `nf5`
  > tag. So the current revisions follow `<N>`. Whether earlier
  > revisions did cannot be checked: both templates arrived in slpkgs
  > as one commit, with no history of `n1` or `nf1` .. `nf4`. Nothing
  > enforces the match.

  > **Update 2026-12-02.** at slpkgs `next` [`d081672`][tpl-next-n3],
  > `linux-next` has `revision=3`, distfile `...-n3.tar.gz` and
  > `_kernver="7.3.0-lowlatency-sunlight-n3"`, and
  > [`linux-next-full`][tpl-next-full-nf6] has `revision=6`,
  > `...-nf6.tar.gz` and `_kernver` equal to the `nf6` tag: the
  > revisions still follow `<N>`.

  > **Update 2026-12-24.** they no longer do. At slpkgs `next`
  > [`362e7f2`][tpl-next-n5], `linux-next` has `revision=6`, distfile
  > `...-n5.tar.gz` and `_kernver="7.3.0-lowlatency-sunlight-n5"`, and
  > [`linux-next-full`][tpl-next-full-nf18] has `revision=21`,
  > `...-nf18.tar.gz` and `_kernver` equal to the `nf18` tag. The
  > revision is one ahead of `<N>` in one package and three ahead in
  > the other, so a package revision does not name its tag any more;
  > the tarball name and `_kernver` do. The invariant above is
  > unaffected: in both templates `_kernver` equals the tag the tarball
  > was made from. Where the counts parted was not traced.

  > **Update 2026-12-26.** At slpkgs `next`
  > [`dcb005b`][tpl-next-full-nf19] `linux-next-full` has
  > `revision=22`, `...-nf19.tar.gz` and
  > `_kernver="7.3.0-lowlatency-sunlight-nf19"`; `linux-next` is
  > unchanged (`revision=6`, `n5`). The offsets are as the note above
  > gives them, and the invariant holds. slpkgs `next` was rebased
  > since: `362e7f2` is no longer an ancestor of it and is kept by the
  > tag `next-2026-12-24-362e7f2fbaea`, which the links above rely
  > on.

  > **Update 2026-12-24.** "as the README says" is true of the README
  > at the pinned `199ffbb` only ("The package version stays `7.3.0`
  > and its revision follows `<N>`"). The [README][readme-main] at
  > `main` `5d64fdd` no longer has that sentence; it gives the two
  > revisions beside their tags (`n5`, revision 6; `nf18`, revision 21)
  > and its build steps say only to "bump `revision`".
- Responsibility, not implementation: who decides when `7.3.0` becomes
  the next Linux version, and whether old tags are kept installable.

  > **Update 2026-12-26.** The README at `main` `c68149a` still gives
  > the two revisions as "On 2026-12-24 ... `nf18` (`linux-next-full`
  > 7.3.0, revision 21)". It dates the statement itself, but it is one
  > tag and one revision behind the template (previous note).

[readme]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/README.md
[patches]: https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/PATCHES.md
[readme-main]: https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md
[patches-main]: https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/PATCHES.md
[tpl-next]: https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/linux-next/template
[tpl-next-full]: https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/linux-next-full/template
[tpl-next-n3]: https://github.com/sunlightlinux/slpkgs/blob/d0816728815e1ab09aa555af2d94d74696159e9e/srcpkgs/linux-next/template
[tpl-next-full-nf6]: https://github.com/sunlightlinux/slpkgs/blob/d0816728815e1ab09aa555af2d94d74696159e9e/srcpkgs/linux-next-full/template
[tpl-next-n5]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next/template
[tpl-next-full-nf18]: https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/template
[tpl-next-full-nf19]: https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next-full/template
