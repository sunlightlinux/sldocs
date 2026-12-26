# How agents work on Sunlight

**Status:** describes practice as of 2026-12-26 (first written
2026-11-28). Most of it is standing instructions from the maintainer
to agents, kept in private working notes. Those notes are not public,
so where a rule has a public trace (a `CLAUDE.md`, a commit, a tag) it
is linked or the command that shows it is given. Where it has none,
the rule is marked *(working notes)* and cannot be checked from here.

What went wrong, and what it cost, has its own page:
[agents-lessons.md](agents-lessons.md).

## What agents are given

- **A shell on the maintainer's development workstation**, with the
  repo-manifest checkout of every project. Go, Docker and QEMU are
  available locally, and so are slinit's unit, container
  (`tests/container`) and QEMU functional (`tests/functional`) suites.
  *(working notes)* Where each project sits is public, in slmanifests'
  [`default.xml`](https://github.com/sunlightlinux/slmanifests/blob/6b0032cfbd45f1f92150754d6abc09fd3b07e6d3/default.xml):

  | Project | Path in the checkout |
  |---|---|
  | slinit | `src/init` |
  | slpam | `src/pam` |
  | slinstaller | `src/installer` |
  | slxbps | `src/xbps` |
  | sldist | `src/dist` |
  | slkernel | `kernel` |
  | slpkgs | `pkgs` |
  | slmanifests | `manifests` |
  | sldocs (these docs) | `docs` |
  | `.github` | `org` |

  ci is not in the manifest.
- **A `CLAUDE.md` in most repositories**: behaviour rules adapted from
  a public LLM-pitfalls guide, plus the project's invariants. Not every
  repository has one. On each `main` on 2026-12-26
  (`git ls-tree --name-only <remote>/main | grep -c '^CLAUDE.md$'`; ci
  by `gh api repos/sunlightlinux/ci/contents`):

  | Has a `CLAUDE.md` | Has none |
  |---|---|
  | slinit, slinstaller, slxbps, slkernel, slpkgs, slmanifests, `.github`, sldocs | slpam, sldist, ci |

  Examples:
  [slinit](https://github.com/sunlightlinux/slinit/blob/v4.24.1/CLAUDE.md),
  [slinstaller](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CLAUDE.md),
  [slkernel](https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/CLAUDE.md),
  and [this repository's](../CLAUDE.md). In slpam, sldist and ci an
  agent works from the README and the working notes alone.
- **Persistent working notes** that carry across sessions. They are
  private. They are leads, not facts: they go stale, as
  [agents-lessons.md](agents-lessons.md) shows. *(working notes)*
- **SSH to the project's machines**, by role: the build machines
  (package builds, and from them the signed package mirror), a demo
  VM, and a bare-metal test PC, with least privilege on bare metal.
  *(working notes)*
- **An authenticated `gh`** for reading CI results, issues and pull
  requests. *(working notes)*
- **Subagents.** A lead agent hands work to subagents: on overnight
  runs, patches made in separate worktrees, which the lead reviews
  before committing; on a re-read of these docs, read-only checks
  whose findings the lead runs again before writing them down.
  *(working notes)*

## What they are trusted to do alone

- Read anything in the checkouts, and edit code in a local checkout.
- Run unit tests, single packages, fuzz targets, the container suite,
  and *targeted* functional cases. A full functional run needs a
  request, because it is long. Never run two VM suites at once; they
  share an output directory. *(working notes)*
- Commit locally, after a gate (`gofmt`, `vet`, the tests) passes. On
  an overnight run the maintainer may allow pushing each commit to a
  named `dev/*` branch. *(working notes)*
- Run a read-only check on a VM, or a test against a test VM.

Commits carry the maintainer's `Signed-off-by` and no co-author
trailer, so **the history does not show which commits an agent
wrote**. On each `main` on 2026-12-26
(`git log <remote>/main --format=%B | grep -ci co-authored-by`, and
`git rev-list --count`):

| Repository | Commits | With a co-author trailer |
|---|---|---|
| slinit | 3892 | 0 |
| slinstaller | 624 | 0 |
| slxbps | 207 | 0 |
| slpam | 154 | 0 |
| sldist | 18 | 0 |

## What they must not do without a human

Each of these is done only when the maintainer asks for it, in so many
words, for that one occasion. An earlier go-ahead does not carry over.

- **Push to `main`, `lts/*` or `release/*`, or push a tag.** The
  maintainer decides each release and each push. Before amending or
  rebasing anything, check `git ls-remote`: the maintainer pushes on
  their own schedule, between an agent's turns. *(working notes)*
- **Retag, or rewrite a cut CHANGELOG entry.** A pushed tag is never
  force-updated. If the local tag differs from the remote one, the
  local tag is aligned to the remote. A wrong cut is corrected by
  cutting the next release. See
  [agents-lessons.md](agents-lessons.md#a-tag-rewritten-after-it-was-pushed).
- **Publish to the package mirror.** Publishing means signing and
  syncing, and anyone who updates from the mirror receives the result.
  Packages built on the side as dependencies are not published.
  *(working notes)*
- **Touch a remote machine's boot path**: the bootloader config, the
  default kernel, `init=`. A wrong boot path on the bare-metal test PC
  cannot be fixed remotely. What slinstaller itself writes there is in
  [its CHANGELOG at v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md):
  since 2.12.0 the kernel command line "names no `init=` where the
  installed `/sbin/init` is slinit already, as on a default install",
  and where an `init=` is needed it goes in `GRUB_CMDLINE_LINUX`, which
  survives a regenerated GRUB configuration
  ([`pkg/grub/grub.go` at v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/grub/grub.go),
  the comment at line 198).
- **Remove an SSH host key that has changed.** A changed key is either
  a reinstall or something worse. Only the maintainer can tell which.
  *(working notes)*
- **Run a destructive installer step outside a VM**, or widen what an
  installer change destroys. This rule is public:
  [slinstaller's CLAUDE.md at v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CLAUDE.md),
  "Never widen what gets destroyed".
- **Overwrite uncommitted work** with `git checkout`, `git stash` or
  `git restore`, for example to run a before-and-after comparison.
  Copy the file aside, or use a separate worktree. *(working notes)*

### What a tag does and does not prove

slinit's release tags are annotated, and most are signed, but not all.
Of the 114 `v3.*` and `v4.*` tags on 2026-12-26, all are annotated
(`git cat-file -t <tag>` prints `tag`) and fourteen carry no signature
(`git cat-file -p <tag>` shows no signature block): v3.11.0 to v3.16.2.
Every other one, and every v4 tag, is signed. So "the tag is signed"
is a check to run on the tag in hand, not a property of the series.

## What went wrong, and what it cost

See [agents-lessons.md](agents-lessons.md). The rules on pushing,
retagging, amending and overwriting uncommitted work come from
incidents recorded there; the others are precautions.

## What changed in this page

The text of 2026-11-28 and its dated notes are in this file's git
history up to sldocs commit `8ab6441`. What a reader of an earlier
version may have relied on:

| Earlier statement | What holds on 2026-12-26 |
|---|---|
| "A `CLAUDE.md` in each code repository" | slpam, sldist and ci have none; slpam and sldist never had one |
| "Every slinit tag from v3.0.0 on is signed" | Wrong when written: fourteen tags, v3.11.0 to v3.16.2, are annotated and unsigned |
| The checkout holds slinit, slpam, slinstaller, slkernel, slpkgs, slmanifests and these docs | Also slxbps, sldist and `.github` |
| slinstaller "puts `init=` in `GRUB_CMDLINE_LINUX`" (v2.3.1) | Since v2.12.0 a default install writes no `init=`; where one is needed it still goes there |
| The co-author count named slinit, slpam and slinstaller | Counted again, with slxbps and sldist: 0 in all five |
