# slxbps: the xbps package tools in Go

**Status:** implemented (read on 2026-12-24 at v1.54.0, tagged 2026-12-10; the comparison
with the C tools runs in containers on x86_64 glibc; the package is on
the mirror but nothing in the base, the installer or the images installs
it by name; see "Open questions" for what was not established).

> **Update 2026-12-26.** v1.54.0 is still the newest tag, but `main`
> (`f7d3132`) is no longer the tag's code: one commit of 2026-12-25
> adds notices to the front end (under "The front end" below), in the
> CHANGELOG under "Unreleased". The README sentence on real use was
> corrected on `main` the evening of 2026-12-24 (note under "Is it
> used on a real system?").

slxbps is a Go port of [XBPS](https://github.com/void-linux/xbps), the
package system of Void Linux that Sunlight uses, plus one command of
its own, `slxbps`. Everything below was read on 2026-12-24 (UTC) from
the refs listed under [What was read](#what-was-read). For this
document one binary was built (`go build ./cmd/slxbps`) and its help
printed; no test suite was run, nothing was installed and nothing was
booted.

## Scope

Covers: which programs slxbps ships, what it promises about being
interchangeable with the C xbps and how that promise is checked, where
it knowingly differs, and how it reaches a Sunlight system today.

Does not cover, and links instead:

- the commands of the `slxbps` front end, its history and its JSON:
  [doc/slxbps.md][fe-doc] and [slxbps(1)][fe-man];
- each divergence in full: [doc/divergences.md][div];
- the options of the ported tools: upstream's man pages, kept
  unmodified in [doc/man/][man];
- how trust in a repository key is decided and what unpacking refuses:
  [SECURITY.md][sec];
- the base system's package manager and repositories as installed:
  [the base system](../config/distribution-base-system.md#the-package-manager-and-its-repositories).

## The specification

### What is shipped

`cmd/` at v1.54.0 has 17 directories, each one static binary (no cgo;
the template and the Makefile build with `CGO_ENABLED=0`):

| Binary | Origin |
|---|---|
| `xbps-alternatives`, `xbps-checkvers`, `xbps-create`, `xbps-dgraph`, `xbps-digest`, `xbps-fbulk`, `xbps-fetch`, `xbps-install`, `xbps-pkgdb`, `xbps-query`, `xbps-reconfigure`, `xbps-remove`, `xbps-rindex`, `xbps-uchroot`, `xbps-uhelper`, `xbps-uunshare` | ports of the 16 tools of XBPS, under upstream's names |
| `slxbps` | not part of XBPS; a front end that runs the tools above |

There is no shared library. `lib/` is reserved for a C-ABI `libxbps`
and holds only a README; a program linked against `libxbps.so` still
needs the C library's package.

The 16 tools take no subcommands of their own beyond upstream's. The
front end has 51, in five groups (`slxbps help`, built from the tag's
code; the same count comes from the `name:` fields registered in
`cmd/slxbps/*.go`):

| Group | Commands |
|---|---|
| Packages (14) | `autoremove`, `downgrade`, `export`, `fetch`, `hold`, `import`, `install`, `mark`, `remove`, `remove-orphans`, `repolock`, `repounlock`, `unhold`, `upgrade` |
| Queries (17) | `blame`, `depends`, `files`, `info`, `list-available`, `list-installed`, `list-newest`, `list-pending`, `list-upgrades`, `needs-restart`, `provides`, `rdepends`, `search`, `search-file`, `show-file`, `versions`, `why` |
| Repositories (10) | `add-repo`, `disable-repo`, `enable-repo`, `index`, `list-keys`, `list-repo`, `remove-key`, `remove-repo`, `repo-priority`, `update-repo` |
| History (1) | `history` (with `--undo`, `--takeback`, `--revert`, `--package`) |
| Maintenance (9) | `alternatives`, `check`, `config`, `configure-pending`, `delete-cache`, `help`, `merge-conf`, `repack`, `status` |

The front end finds a tool in `SLXBPS_TOOLS` if set, else beside its
own binary, else in `PATH` (`toolPath` in [backend.go][backend]), so it
works over the C tools as well. Its own state is under
`<rootdir>/var/db/slxbps/` (the history, kept package files, a lock)
and in `<rootdir>/etc/slxbps.conf`.

> **Update 2026-12-26.** On `main`, not in a release, the front end
> also reads a third place under the root:
> `<rootdir>/usr/share/slxbps/notices/<NAME>`
> (`noticeDir` in `cmd/slxbps/notices.go`). Before `install` and
> `upgrade` run `xbps-install`, it prints that file for each package
> a dry run says is installed anew; an update prints nothing, and by
> the code's own comment a package new to the repositories since the
> last index is installed without its notice. It only reads there.
> The one file a Sunlight package puts in that directory is
> `runit-void`, installed by `slinit-services` (line 86 of its
> template on slpkgs `next`), which is in the base whether or not
> slxbps is installed.

### The compatibility promise

The contract is [STABILITY.md][stab]; the signature and package rows
below are from the README and `pkg/xbps/verify.go`. In short:

| Interface | Promise | Where it is in the code |
|---|---|---|
| Reference version | XBPS 0.60.7, API 20250629; `xbps-uhelper -V` and `slxbps -V` print it | `UpstreamVersion`, `APIVersion` in [handle.go][handle] |
| Command line | options, stdout, stderr and exit status of each of the 16 tools are the C tool's; a difference is a bug unless listed as a divergence | `internal/getopt` and the tools |
| Package database | `<metadir>/pkgdb-0.38.plist`, read and written by either implementation; property lists written byte for byte as proplib writes them | `PkgdbFile`, `pkg/plist` |
| Repository data | `<arch>-repodata` holding `index.plist`, `index-meta.plist` and `stage.plist` | `RepodataIndex`, `RepodataMeta`, `RepodataStage` |
| Signatures | a detached `<file>.sig2`, RSA PKCS#1 v1.5 over SHA-256, checked against a key the user accepted | [verify.go][verify] |
| Binary packages | written as libarchive writes them; with `--compression none` the bytes are the C tool's | `xbps-create` |

The promise is made for x86_64 with glibc, the build of XBPS the
suites run beside. The tools compile for five more architectures, and
STABILITY.md says no suite has compared them with a C build there.

Three things are outside the promise, in STABILITY.md's own words: the
`slxbps` command (new, compared with nothing, may change between
releases; its `--json` fields and its history format are kept), the Go
packages under `pkg/` (not a public API), and `main` between two tags.

### How the promise is checked

| Suite | What it compares | Runs where |
|---|---|---|
| `go test ./...` | unit tests, among them upstream's C test programs ported to Go, and the seeds of the fuzz targets | GitHub (`unit`, with `-race`); Jenkins on a Sunlight build machine |
| [tests/container][t-cont] | each line of `cases/*.cases` is a shell command run once with the C tools and once with the Go tools in a Void Linux container; stdout, stderr and exit status must be identical. A line marked `! ` is a documented divergence and must differ | GitHub (`container`), the `*.pcases` in a privileged container |
| `tests/container/selftest.sh` | that the suite still reports a difference | GitHub, before the suite |
| [tests/upstream][t-up] | upstream's own shell tests (a copy of `tests/xbps/` at upstream commit `b8345365`), run with the C tools and with the Go tools first in `PATH`; each test must end the same way | GitHub (`upstream`) |
| `tests/frontend` | the `slxbps` command, step by step, over the Go tools and over the C tools | GitHub (`frontend`) |
| fuzz | every `Fuzz*` target for 20 s | GitHub (`fuzz`) |
| [tests/real][t-real] | real Void packages installed, updated and removed with both; the two roots must be the same file for file; `xbps-src` builds with both | by hand, needs Void's mirror; not in CI |

The workflow is [tests.yml][ci]; it also runs `gofmt`, `go vet`, the
build for the other architectures and `govulncheck`. The counts
(tests, cases, steps) are printed by `go run ./tools/stats` in the
slxbps tree and are not repeated here.

What the record shows for this code:

- The `slxbps tests` run on `main` at `e6e9cc8` (2026-12-24) ended
  with `unit`, `fuzz`, `govulncheck`, `container`, `upstream` and
  `frontend` all successful (`gh api .../actions/runs/<id>/jobs`).
  `git diff v1.54.0 e6e9cc8 --stat` lists only documentation and
  workflow files, so that run tested the code of v1.54.0.
- The tag's own commit, `96458e7`, has one status context on GitHub,
  Jenkins, whose last state is success. No Actions run for it was listed on the day of reading.

  > **Update 2026-12-26.** `git diff v1.54.0 main --stat` now lists
  > code too (`cmd/slxbps/cmd_pkgs.go`, `notices.go`,
  > `notices_test.go`), so a run on `main` no longer tests the code of
  > v1.54.0. The run cited above cannot be read again: the
  > repository's list of Actions runs was cleared on 2026-12-26
  > (`gh api repos/sunlightlinux/slxbps/actions/runs -q .total_count`
  > prints 0), and whether the workflow ran on `f7d3132` is not
  > recorded there. That commit's Jenkins status is `success`.

Two limits of the comparison follow from how it is built, not from a
failure:

- The reference is not pinned. The container image is
  `void-glibc-full:latest` with `xbps-install -Syu xbps`
  ([Dockerfile][dockerfile]), so "the C tools" are whatever Void
  ships on the day of the run, while the code states 0.60.7.
- `tests/real`, the only suite with real packages and real signatures,
  is run by hand. No per-release record of a run was found in the
  CHANGELOG after the entries that added the scripts.

### How it reaches a Sunlight system

**The package.** slpkgs has a [template][tpl] on `next`: `slxbps`
1.54.0 revision 1, `build_style=go`, all 17 commands, with

```
replaces="xbps>=0"
provides="xbps-0.60.7_1"
depends="ca-certificates xbps-triggers"
```

It installs the tools at the paths of the `xbps` package, upstream's
man pages, completions, `xbps.conf` and Void's repository key, and its
[INSTALL][tpl-install] script makes `xbps-uchroot` setuid root, mode
4750, group `xbuilder`, as the `xbps` package's script does. The
template was added on 2026-12-09 at 1.51.0 and moved to 1.54.0 on
2026-12-10 (`gh api` commit list for the path).

**The mirror.** The Sunlight mirror's `x86_64-repodata`, fetched on
2026-12-24 at 21:25 UTC, has `slxbps-1.54.0_1` with that `provides`
and `replaces`, and also a real `xbps-0.60.7_1`. No other entry of the
index names `slxbps` in a dependency (`grep` of the unpacked
`index.plist`).

**Who installs it.** Nobody by name:

| Consumer | What it names | Evidence |
|---|---|---|
| `sunlight-base` 0.1_8 | `xbps` in `depends` | [template][tpl-base] |
| slinstaller v2.12.0 | default packages `sunlight-base,grub-x86_64-efi,slpam`; `slxbps` appears in no Go file except one comment | `git grep -i slxbps v2.12.0` |
| sldist at `0ea77f3` | `xbps` in the image definitions that list it; `slxbps` appears only in the README's project line | `git grep -i slxbps` |

slinstaller runs `xbps-install`, `xbps-remove` and `xbps-reconfigure`,
and sldist `xbps-install` and `xbps-query`, by name from `PATH`, so
they use whichever implementation the host has.

A dependency on `xbps` is satisfied by either package. Which one a
fresh install gets was not tried here; slinstaller's commit
[`a01d221`][inst-fix] cites XBPS's `trans_find_pkg()` as taking a real
package of a name over a virtual one. The Sunlight mirror carries a
real `xbps` (above), and Void's repository does by the same commit's
account. On that reading a default install gets the C xbps, and slxbps
arrives only when someone installs it.

**Is it used on a real system?** The two projects' records disagree.

- slxbps's [README][readme] at v1.54.0 says: "**Not there yet:** use on
  real systems. Every tool is ported and released; none has been used
  outside containers." SECURITY.md at the same tag says the tools
  "have not yet installed a system that boots". Neither sentence has
  changed on `main` at `e6e9cc8`.
- slinstaller's commit [`a01d221`][inst-fix] (2026-12-10, in v2.11.1)
  says that on one of the project's test machines the `sunlight-autoupdate` service
  ran at 00:00 UTC on 12-10 and its journal showed
  "slxbps-1.52.0_2: removed successfully" then "xbps-0.60.7_1:
  installed successfully". A package cannot be removed from a system
  it was not installed on, and the service is one slinit runs on a
  booted system. The fix is the subject of the
  [2.11.1 changelog entry][inst-cl]; the same commit says it was tried
  "in throwaway roots with the Go tools".

So by slinstaller's record slxbps 1.52.0 was the installed package
manager of one booted Sunlight machine until 00:00 UTC on 2026-12-10,
hours before v1.54.0 was tagged with the README sentence in it. This
is a contradiction between the documents, and the README is the one
the record does not support. What the record does not show is narrower than the README's
claim and still true as far as was read: no system has been
*installed* with the Go tools (slinstaller's changelog says no VM
install was made for 2.11.1), and nothing puts slxbps on a system by
default.

> **Update 2026-12-26.** The README was corrected on `main`
> (`7745241`, 2026-12-24): "Outside containers they run on one
> machine, a test VM of the project that has had slxbps as its package
> manager since 2026-12-10; no system has been installed with them."
> SECURITY.md says the same beside its "have not yet installed a
> system that boots". The contradiction is resolved in the direction
> this document read it; the correction is not in a release. The
> README's date and slinstaller's record (1.52.0 on that machine
> before 00:00 UTC on 12-10) were not reconciled.

The episode also shows a property of the packaging worth knowing:
with `provides="xbps-..."`, the command `xbps-install -u xbps` on a
system that has slxbps replaces it with the C xbps whenever slxbps
has no newer version. slinstaller from v2.11.1 no longer writes that
command; a system installed earlier keeps it in
`/etc/slinit.d/sunlight-autoupdate`, and anyone typing it by hand gets
the same result.

## Deliberate divergences

The list is [doc/divergences.md][div]: 15 entries at v1.54.0, plus one
"not implemented" item (`ftp://` is refused as an invalid scheme).
They fall into four kinds:

| Kind | Entries | Reason given |
|---|---|---|
| The C tool loses data or hides an error | a corrupt package database is an error, not "no database"; a server that ignores `Range` does not corrupt a resumed download; `xbps-fbulk` builds what became ready last; `xbps-create --alternatives` with a malformed entry is an error, not a crash | a write after the misread would replace good data; a reported success must be the remote file |
| The C tool is unsafe on hostile input | nothing outside the root is touched before a member is extracted; a package's INSTALL and REMOVE scripts are taken from the signed package, never from the unsigned index; a member whose name does not start with `./` is refused | each is a way to change files outside the root or run a script as root |
| Output that is not the same on every run of the C tool | `xbps-pkgdb -a`, `xbps-remove -O`, conflicts, `xbps-rindex -c` and `-r`, `xbps-checkvers` error text | the C tools print from several threads or from a stale `errno`; slxbps prints in the database's order |
| What a Go process cannot do as C does | no libfetch connection trace from `xbps-fetch -v` and `xbps-uhelper fetch`; ignored signals other than SIGHUP and SIGINT are not inherited by `xbps-uchroot` and `xbps-uunshare`; `xbps-uunshare` runs the command as a child | slxbps uses neither libfetch nor OpenSSL; the Go runtime installs handlers and has several threads |

STABILITY.md's rule is that a divergence is allowed where upstream's
behaviour "is an accident that loses data or hides an error, never for
taste", and that each has a `! ` case. At v1.54.0 the case files hold
14 such lines (`grep -c '^! '` over `cases/*`), which cover 8 of the
15 entries. Of the other seven, six say why in divergences.md (the
Range entry is held by a unit test, the `xbps-fbulk` one by nothing,
and the four ordering entries by cases that sort or compare sets),
and the `xbps-uunshare` entry about the command being a child of the
tool names no case. The "each" of STABILITY.md is therefore not
literally true.

Behaviour upstream has only on its `master` is not adopted until
Void's package has it, because the suites compare with the packaged
binaries. The larger difference is not in the tools at all: everything
XBPS does not have went into the separate `slxbps` command, so that
the 16 tools take no option the C ones lack.

## Open questions

- **Which document is right about use on real systems** (responsibility).
  The README and SECURITY.md of slxbps say no use outside containers;
  slinstaller's commit records slxbps as the installed package manager
  of one test machine on 2026-12-09. On that machine, asked over ssh
  on 2026-12-24, `xbps-query -p pkgver slxbps` prints `slxbps-1.54.0_1`
  (install date 2026-12-10 08:00 UTC), `xbps-query -p pkgver xbps`
  prints nothing, and `xbps-install -V` reports `GIT: slxbps-1.54.0`:
  slxbps is its package manager today. Whether any other machine has
  it was not checked. The README sentence needs a correction or a
  narrower wording; none is on slxbps `main` at `e6e9cc8`.
- **Is slxbps meant to become the default package manager**
  (responsibility)? The template can stand in for `xbps`, and the base
  depends on the name `xbps`, which a real package satisfies first.
  No document read states an intention or a condition for the switch.
- **Does a fresh install or image ever get slxbps without being asked?**
  Reasoned above from slinstaller's citation of the C source, not
  tried: no install and no image build was made for this document.
- **Was the mirror's repository built or signed with the Go
  `xbps-rindex`?** SECURITY.md at v1.54.0 says no repository anybody
  installs from has been. The publish tooling was not read.
- **Has `tests/real` been run on the code of v1.54.0?** It is outside
  CI by design and no record of a run per release was found.
- **Which C xbps did the last green run compare against?** The image
  is unpinned; the run's log was not read for the version.
- **musl and the other architectures.** STABILITY.md reports that
  `tests/real` leaves the same root on Void's musl image (run by
  hand, per `tests/real/README.md`) and none of the comparison suites
  elsewhere. Not re-established here.
- **STABILITY.md says the front end "changes the system only through
  the `xbps-*` tools and through files of `xbps.d`".** At v1.54.0
  `remove-key`, `delete-cache` and `merge-conf` call `os.Remove` or
  `os.Rename` on a key, on cached packages and on configuration files
  themselves (`cmd/slxbps/cmd_keys.go`, `cmd_cache.go`,
  `cmd_merge.go`). Whether the sentence or the code is the intended
  one is the project's to say.

### What was read

- **slxbps** at tag `v1.54.0` (commit `96458e7`), and `main` at
  `e6e9cc8` for the diff and the CI run; `cmd/`, `pkg/xbps/handle.go`,
  `verify.go`, `cmd/slxbps/main.go` and `backend.go`, the workflow, the
  Jenkinsfile, the test READMEs, STABILITY.md, SECURITY.md,
  doc/divergences.md, CHANGELOG.md.
- **slpkgs** at `0a8f65a` (`next`): `srcpkgs/slxbps`, `srcpkgs/xbps`,
  `srcpkgs/sunlight-base`.
- **slinstaller** at tag `v2.12.0`: `pkg/system/system.go`,
  `cmd/slinstaller/main.go`, CHANGELOG.md; commits `a01d221` and
  `e79475c` (both in v2.11.1).
- **sldist** at `0ea77f3` (`main`; no tags): `images/`, `pkg/build/`.
- The mirror's `x86_64-repodata` as served on 2026-12-24.

[fe-doc]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/doc/slxbps.md
[fe-man]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/doc/slxbps.1
[div]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/doc/divergences.md
[man]: https://github.com/sunlightlinux/slxbps/tree/v1.54.0/doc/man
[sec]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/SECURITY.md
[stab]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/STABILITY.md
[readme]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/README.md
[backend]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/cmd/slxbps/backend.go
[handle]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/pkg/xbps/handle.go
[verify]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/pkg/xbps/verify.go
[t-cont]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/tests/container/README.md
[t-up]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/tests/upstream/README.md
[t-real]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/tests/real/README.md
[ci]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/.github/workflows/tests.yml
[dockerfile]: https://github.com/sunlightlinux/slxbps/blob/v1.54.0/tests/container/Dockerfile
[tpl]: https://github.com/sunlightlinux/slpkgs/blob/0a8f65ab16ec40d496421138f7453543ea365dbe/srcpkgs/slxbps/template
[tpl-install]: https://github.com/sunlightlinux/slpkgs/blob/0a8f65ab16ec40d496421138f7453543ea365dbe/srcpkgs/slxbps/INSTALL
[tpl-base]: https://github.com/sunlightlinux/slpkgs/blob/0a8f65ab16ec40d496421138f7453543ea365dbe/srcpkgs/sunlight-base/template
[inst-fix]: https://github.com/sunlightlinux/slinstaller/commit/a01d221ba791630e350caca36e306439135061bb
[inst-cl]: https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md
