# How agents work on Sunlight

**Status:** describes practice as of 2026-11-28. Most of it is standing
instructions from the maintainer to agents, kept in private working
notes. Those notes are not public, so where a rule has a public trace
(a `CLAUDE.md`, a commit) it is linked. Where it does not, the rule is
marked *(working notes)*.

What went wrong, and what it cost, has its own page:
[agents-lessons.md](agents-lessons.md).

## What agents are given

- **A shell on the maintainer's development workstation**, with the
  repo-manifest checkout of every project: slinit (`src/init`), slpam
  (`src/pam`), slinstaller (`src/installer`), slkernel (`kernel`),
  slpkgs (`pkgs`), slmanifests and these docs. Go, Docker and QEMU
  are available locally. So are slinit's unit, container
  (`tests/container`) and QEMU functional suites (`tests/functional`).
  *(working notes)*

  > **Update 2026-12-24.** The paths named still hold, and the checkout
  > has grown. slmanifests'
  > [`default.xml`](https://github.com/sunlightlinux/slmanifests/blob/6b0032cfbd45f1f92150754d6abc09fd3b07e6d3/default.xml)
  > today also places slxbps at `src/xbps`, sldist at `src/dist` and
  > the organization's `.github` repository at `org`; these docs are
  > at `docs`. `tests/container` and `tests/functional` exist on
  > slinit's `main`.
- **A `CLAUDE.md` in each code repository**: behaviour rules adapted
  from a public LLM-pitfalls guide, plus project invariants. Examples:
  [slinit](https://github.com/sunlightlinux/slinit/blob/v4.1.0/CLAUDE.md),
  [slinstaller](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md),
  [slkernel](https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/CLAUDE.md).
  sldocs has [its own](../CLAUDE.md).

  > **Update 2026-12-24.** "each code repository" does not hold for
  > all of them. On each repository's `main` today
  > (`git ls-tree --name-only origin/main`), slinit, slinstaller,
  > slxbps, slkernel and slpkgs have a `CLAUDE.md` at the top, as do
  > slmanifests and `.github`; slpam, sldist and ci have none, and for
  > slpam and sldist `git log --all -- CLAUDE.md` is empty, so they
  > never had one.
- **Persistent working notes** that carry across sessions. They are
  private. They are leads, not facts: they go stale, as
  [agents-lessons.md](agents-lessons.md) shows. *(working notes)*
- **SSH to the project's machines**, by role: the build VM (package
  builds and the signed package mirror), a demo VM, and a bare-metal
  test PC, with least privilege on bare metal. *(working notes)*
- **An authenticated `gh`** for reading CI results. *(working notes)*
- **Subagents.** On overnight runs a lead agent hands work to
  subagents in separate worktrees. Each produces a patch, and the lead
  reviews it before committing it. *(working notes)*

## What they are trusted to do alone

- Read anything in the checkouts, and edit code in a local checkout.
- Run unit tests, single packages, fuzz targets, the container suite,
  and *targeted* functional cases. A full functional run needs a
  request, because it is long. Never run two VM suites at once; they
  share an output directory. *(working notes)*
- Commit locally, after a gate (`gofmt`, `vet`, the tests) passes. On
  an overnight run the maintainer may allow pushing each commit to a
  named `dev/*` branch. Commits carry the maintainer's `Signed-off-by`
  and no co-author trailer (`git log --format=%B | grep -ci
  co-authored-by` gives 0 in slinit, slpam and slinstaller), so the
  history does not show which commits an agent wrote.
- Run a read-only check on a VM, or a test against a test VM.

## What they must not do without a human

- **Push to `main`, `lts/*` or `release/*`, or push a tag.** The
  maintainer cuts and pushes releases, and every slinit tag from v3.0.0
  on is signed. Before amending or rebasing anything, check
  `git ls-remote`: the maintainer pushes on their own schedule, between
  an agent's turns. *(working notes)*

  > **Update 2026-12-24.** "Every slinit tag from v3.0.0 on is signed"
  > was wrong when written. All 111 `v3.*` and `v4.*` tags are
  > annotated, but fourteen carry no signature: v3.11.0 to v3.16.2
  > (`git cat-file -p <tag>` shows no signature block). Every other one,
  > and every v4 tag, is signed.
- **Retag, or rewrite a cut CHANGELOG entry.** A pushed signed tag is
  never force-updated. If the local tag differs from the remote one,
  the local tag is aligned to the remote. A wrong cut is corrected by
  cutting the next release. See
  [agents-lessons.md](agents-lessons.md#a-tag-rewritten-after-it-was-pushed).
- **Publish to the package mirror.** Publishing means signing and
  syncing, and anyone who updates from the mirror receives the result.
  Packages built on the side as dependencies are not published.
  *(working notes)*
- **Touch a remote machine's boot path**: the bootloader config, the
  default kernel, `init=`. Regenerating GRUB on an installed system
  drops `init=` unless it is in `/etc/default/grub`. slinstaller now
  puts it in `GRUB_CMDLINE_LINUX` for that reason
  ([`pkg/grub/grub.go` @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/pkg/grub/grub.go)).
  A wrong boot path on the bare-metal test PC cannot be fixed remotely.

  > **Update 2026-12-24.** What slinstaller writes has changed since
  > v2.3.1. Its
  > [CHANGELOG @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md)
  > (2.12.0, 2026-12-19) says the kernel command line "names no `init=`
  > where the installed `/sbin/init` is slinit already, as on a default
  > install", and that `init=/usr/bin/slinit` is added as before where
  > `/sbin/init` is another program. When an `init=` is written it
  > still goes in `GRUB_CMDLINE_LINUX` (the comment on `CmdlineConfig`
  > in
  > [`pkg/grub/grub.go` @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/pkg/grub/grub.go)).
  > The rule itself is not changed by this.
- **Remove an SSH host key that has changed.** A changed key is either
  a reinstall or something worse. Only the maintainer can tell which.
  *(working notes)*
- **Run a destructive installer step outside a VM**, or widen what an
  installer change destroys. This rule is public:
  [slinstaller CLAUDE.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CLAUDE.md),
  "Never widen what gets destroyed".
- **Overwrite uncommitted work** with `git checkout`, `git stash` or
  `git restore`, for example to run a before-and-after comparison.
  Copy the file aside, or use a separate worktree. *(working notes)*

## What went wrong, and what it cost

See [agents-lessons.md](agents-lessons.md). The rules on pushing,
retagging, amending and overwriting uncommitted work come from
incidents recorded there; the others are precautions.
