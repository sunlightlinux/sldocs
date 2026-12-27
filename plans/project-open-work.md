# Open work across the Sunlight projects

**Status:** active · **Horizon:** none set.

Re-read on 2026-12-26 (UTC) against the refs in the table below. It
was done by reading the linked files, the package templates and the
mirror's index and image manifests. Nothing was installed, built,
booted or logged into for this page, and no test suite was run.

On 2026-12-27 (UTC) only the parts about slpam were read again, at
slpam v1.17.2 and slpkgs `next` `55db179`: its row below, items 4, 5
and 11, and the lines about them in the closing sections. The rest is
as read on 2026-12-26.

This page indexes what is open, not a schedule. It lists only items
with a recorded public source, and each item links to that source
rather than restating it. When an item closes, it moves to
[Closed](#closed) with its evidence; it is not deleted. Items that
exist only in private working notes are left out on purpose. An item
whose source moves on goes stale; check the linked file at its current
tag before acting on it.

For slinit's release rules and branch workflow, see
[release-slinit-4x-lts.md](release-slinit-4x-lts.md).

| Project | Ref read | How the ref was found |
|---|---|---|
| slinit | `v4.24.1`, `v4.0.7` | newest tags, `git tag --sort=-creatordate` |
| slpam | `v1.17.2` | newest tag on 2026-12-27; `main` is the same commit, `58991a4` |
| slinstaller | `v2.12.0`, `main` `f2121f6` | newest tag; `main` is one docs commit on for the guide |
| slxbps | `v1.54.0`, `main` `f7d3132` | newest tag; `README.md` differs on `main` |
| sldist | `main` `7e2f141` | no tags (`git ls-remote --tags` prints nothing) |
| slkernel | `main` `c68149a8`, tag `nf19` | `git ls-remote` |
| slpkgs | `next` `dcb005bf8cc`, `main` `e5b1c26`; for item 4 `next` `55db179` | `git ls-remote --heads`; `git fetch` on 2026-12-27 |

`nf19` is short for `7.3.0-lowlatency-sunlight-nf19`. slpkgs' `next`
is force-pushed; a commit cited here stays reachable through a
`next-<date>-<12 hex>` tag only.

## Goal

The installed system matches what each component claims: an
installation verified end to end, logins that need no elogind code,
and an init whose known gaps are written down.

## Items

| # | Item | Project | Status |
|---|------|---------|--------|
| 2 | [slinstaller on the ISO as a package](#2-slinstaller-on-the-iso-as-a-package) | slinstaller, sldist | open; looks done, owner to close |
| 4 | [Drop the elogind package](#4-drop-the-elogind-package) | slpam, slpkgs | open; done on one machine, owner to close |
| 5 | [slpam on real logins](#5-slpam-on-real-logins) | slpam | open |
| 6 | [slinit's own open items](#6-slinits-own-open-items) | slinit | open, three entries |
| 7 | [slkernel's documents stop at nf18](#7-slkernels-documents-stop-at-nf18) | slkernel | open |
| 8 | [The mirror is behind slpkgs next](#8-the-mirror-is-behind-slpkgs-next) | slpkgs | open when measured |
| 9 | [slinit 4.0 LTS: what is still to bring](#9-slinit-40-lts-what-is-still-to-bring) | slinit, slpkgs | open |
| 10 | [Does the elogind requirement cover the LTS base?](#10-does-the-elogind-requirement-cover-the-lts-base) | sldocs | owner decision |
| 11 | [slpam: the rest of its TODO](#11-slpam-the-rest-of-its-todo) | slpam | open |
| 12 | [slinstaller: portable, not done](#12-slinstaller-portable-not-done) | slinstaller | open |
| 13 | [slxbps: use on real systems](#13-slxbps-use-on-real-systems) | slxbps | open |
| 14 | [slpkgs: build repairs for 37 packages](#14-slpkgs-build-repairs-for-37-packages) | slpkgs | not verified |

Items 1 and 3 are closed; see [Closed](#closed). Numbers are kept
stable so that a reference to "item 4" elsewhere stays correct. Items
7 to 14 were added on 2026-12-26. No item was closed on that date:
where the repositories suggest an item is done, the evidence is given
and closing is left to the maintainer.

### 2. slinstaller on the ISO as a package

**Open; the repositories suggest it is done. Closing is the
maintainer's call.**

The item was: the ISO carries slinstaller as a package from slpkgs,
not as a binary built by hand with `go build`. What can be read today:

- The package exists. On slpkgs `next`,
  [`srcpkgs/slinstaller/template`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/slinstaller/template)
  has `version=2.12.0`, `revision=1`, `build_style=go`, and the
  mirror's index has `slinstaller-2.12.0_1`.
- The ISO build is public and uses it. sldist's two live definitions,
  [`live-minimal`](https://github.com/sunlightlinux/sldist/blob/7e2f141b03696523cd7c4e3ff223eeaef92b92bc/images/live-minimal/image.yaml)
  and
  [`live-kde-minimal`](https://github.com/sunlightlinux/sldist/blob/7e2f141b03696523cd7c4e3ff223eeaef92b92bc/images/live-kde-minimal/image.yaml),
  list `slinstaller` under `packages` (`git grep -n slinstaller
  main -- images`).
- The guide says so, on `main` only. In
  [doc/packaging.md](https://github.com/sunlightlinux/slinstaller/blob/f2121f635d157a28a6864ef943d0bd90961a26c9/doc/packaging.md),
  section 1 still gives the `go build` command first and then says
  that installing the package "is what Sunlight's own images do";
  section 3a says "Sunlight's ISO build is public since 2026-12-12: it
  is sldist". The newest tag, v2.12.0, does not have either sentence.
- The published images carry the package. The manifests of the two
  images under `https://repo-default.ionutnechita.ro/iso/` (version
  2026.12.2, `built` 2026-12-19) each list `slinstaller` 2.12.0_1
  (fetched and read with `python3`, 2026-12-26).

Not established: which sldist commit built those images (the manifest
does not name one; sldist's
[README](https://github.com/sunlightlinux/sldist/blob/7e2f141b03696523cd7c4e3ff223eeaef92b92bc/README.md)
says its Jenkins job "builds no image"), and whether an install from
one of them is recorded. The manifest fields are described in
[the sldist spec](../specs/sldist-image-builder.md).

### 4. Drop the elogind package

**Open; done on one machine. Closing is the maintainer's call.**

The steps, what was done for each and on which machine are in
[the plan](slpam-dropping-the-elogind-package.md), whose status is
still "active"; how far the login path is off elogind is in
[the requirement](../requirements/slpam-login-without-elogind.md),
"partially met". This page adds only what its own sources say today:

- [slpam TODO.md @ v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/TODO.md),
  section 6, begins "Done on slpkgs' `next` since 2026-11-29".
- [slpam README.md @ v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/README.md#status),
  "Status", says "the elogind package is no longer needed; a demo VM
  ran SDDM, GDM and LightDM sessions without it".
- On slpkgs `next` at `55db179` the `gnome-shell`, `xfce4` and
  `kde-plasma` templates have `slpam` in `depends`. Among the 43
  templates that contain the word `elogind`, one names it in a
  run-time `depends`: `xorg-server`, behind its `elogind` build
  option, which is not in a `build_options_default` there. Five more
  name it among build or check dependencies. (`git grep -l -w
  elogind`, then each `*depends*=` assignment read by a script, at
  `dcb005bf8cc`; at `55db179` the same grep prints the same 43 files'
  lines, unchanged.)
- The `elogind` template is still in the tree and `elogind-252.39_2`
  is still in the mirror's index (fetched 2026-12-27, 12:15 UTC). No
  package in that index has `elogind` in its run-time dependencies.

What the sources do not record: all three logins (console, ssh,
display manager) checked on a second machine, and an automated check.
The manual logins of 2026-12-27 described under
[item 5](#5-slpam-on-real-logins) were on one VM and, through the
display manager only, on a laptop. Whether the elogind package is
installed was checked that day on neither.

### 5. slpam on real logins

**Open.** Read at
[TODO.md @ v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/TODO.md),
sections 5 and 8. Between v1.16.0 and v1.17.2 neither of the two things
left was struck off (`git diff v1.16.0 v1.17.2 -- TODO.md` changes the
CI pin and the wording of one entry of item 11):

- **No test of a real login path.** "Still not covered anywhere: a
  display manager itself (its stacks, its VT switch), a console login
  on a real VT, and the X display path against a server that is in
  fact on a VT." CI does cover the VT hand-off a display manager asks
  of slinit-logind.
  [TESTING.md, "What none of it shows"](https://github.com/sunlightlinux/slpam/blob/v1.17.2/docs/TESTING.md#what-none-of-it-shows)
  says the same of the suites. The spec lists the same under
  [Open questions](../specs/slpam-login-session-architecture.md#open-questions).
- **No login on a real system with a limit set.** The limits
  themselves are applied: slinit-logind does it from v4.9.0
  ([Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)),
  and slpam's
  [tests.yml @ v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/.github/workflows/tests.yml)
  runs the limit cases against `SLINIT_TAG: v4.24.2`. The TODO still
  has "Still to do: a login on a real system with a limit set."

**Manual logins on 2026-12-27** covered part of the first point by
hand, on one demo VM (kernel `nf19`, slinit 4.24.2) and on a laptop
(slinit 4.25.0). The record is a session log kept outside the
repositories, the laptop's part pasted into it by the system's owner,
so a reader cannot check it from here. It says:

| Login | slpam package | Seen |
|---|---|---|
| ssh | 1.17.2_1 | a session of class `user`, listed, and absent from the next listing; its details (`Service=sshd`, `Remote=yes`) were printed on 1.17.1_1 only |
| Console, tty5 | 1.17.2_1 | a session of class `user` on seat0, VT 5; session and cgroup gone at logout |
| Greeter, SDDM restarted | 1.17.2_1 | a new active session of class `greeter`, type `x11`; the old one released |
| Laptop: a user at SDDM's greeter, into Plasma | 1.17.2_1 | one active session of class `user`, type `wayland`, on seat0, VT 3; no greeter session left ([details](../requirements/slpam-login-without-elogind.md#level-1-on-an-installed-system)) |

The first three rows are the VM's. What this changes: a login on a real
VT, a real greeter and a user's login through a display manager have
now been seen with this release. What it does not:

- The login through the display manager was made once, with SDDM. A
  logout and a second login are not on record, nor is a console or ssh
  login on the laptop.
- The console login was `login -f` started on the VT by the tester, so
  no `getty` prompt and no password were part of it.
- No limit is mentioned, so the second point is untouched.
- It was all done by hand. The first point is about tests, and no
  suite gained a case from it; slpam's own documents do not mention it.

### 6. slinit's own open items

**Open, three entries.** Source:
[doc/roadmap.md @ v4.24.1, "Open now"](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/roadmap.md#open-now).
The section has four entries; the same text is on `main` `0c1dd79e`
(`diff` of the section at the two refs prints nothing).

| Entry | State in the roadmap |
|---|---|
| `VirtualTTY` close that hung once in CI | not reproduced; wants a goroutine dump if it recurs |
| Transition harness: restart and pin scenarios | done 2026-12-02, 26 scenarios, in v4.14.0 and later |
| Start failure seen once after a soft reboot | open; three explanations ruled out |
| `private-users` beside `protect-proc` | refused today; the entry says what lifting it takes |

The second entry names no further scenarios as wanted, so three of the
four are open. Its scenarios are in
`pkg/service/transition_restart_pin_test.go`, added by slinit
`51c17a9` (`git tag --contains` gives v4.14.0 first). The fourth entry
is in the roadmap from v4.21.0 on (first tag whose "Open now" has it).

### 7. slkernel's documents stop at nf18

**Open.** slpkgs `next` packages the tag `nf19`: the
[`linux-next-full` template](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/linux-next-full/template)
is 7.3.0 revision 22 and fetches `linux-next-full-7.3.0-nf19.tar.gz`,
and the mirror's index has `linux-next-full-7.3.0_22`. slkernel's
[README](https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/README.md)
and
[PATCHES.md](https://github.com/sunlightlinux/slkernel/blob/c68149a8ea8ca428e9a71d22f9046dc424472ae5/PATCHES.md)
on `main` give `nf18` as the latest `linux-next-full` release and do
not contain the string `nf19` (`grep -c nf19` prints 0 for both).
`main` was last committed on 2026-12-24; the tag is of 2026-12-25.

### 8. The mirror is behind slpkgs next

**Open when last measured.** On 2026-12-26, 382 of the 14939 packages
on the mirror were older than their template on `next`. The
measurement, its method and what it does not show are in
[the requirement](../requirements/slpkgs-mirror-not-behind-next.md);
it was not repeated for this page. The mirror's index still had 14939
packages when fetched at 18:34 UTC that day.

### 9. slinit 4.0 LTS: what is still to bring

**Open.** v4.0.7 is tagged and packaged: slpkgs `next` has
`slinit-lts` (4.0.7_1), `slinit-lts-openrc-shims`,
`slinit-lts-services` and `sunlight-base-lts`, and the mirror's index
has `slinit-lts-4.0.7_1`, `slinit-lts-services-20261226_1` and
`sunlight-base-lts-0.1_1`. What its sources list as not done:

- The fixes still to bring to the line after 4.0.7 are listed in
  [the backport plan](release-slinit-lts-4.0-backports.md).
- The package is not the tag unmodified:
  [`srcpkgs/slinit-lts`](https://github.com/sunlightlinux/slpkgs/tree/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/slinit-lts)
  carries `patches/sunlight-log-type-journal-as-buffer.patch`.
  Whether that change goes into a 4.0.8 is recorded as open in the
  same plan. An owner decision.
- slinstaller and sldist do not know the LTS stack (`git grep -i -E
  'slinit-lts|base-lts'` on each `main` prints nothing).
- Two templates ask to be kept in step by hand:
  [`sunlight-base-lts`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/sunlight-base-lts/template)
  with `sunlight-base`'s `depends`, and
  [`slinit-lts-services`](https://github.com/sunlightlinux/slpkgs/blob/dcb005bf8cc8072d5d839319e0cb388df2264488/srcpkgs/slinit-lts-services/template)
  with the boot scripts of `slinit-services`.

### 10. Does the elogind requirement cover the LTS base?

**Undecided; an owner decision.** `sunlight-base-lts` depends on
neither `slpam` nor `libslinit-login-elogind`, and its template says
slpam cannot be installed beside slinit 4.0.x, so nothing on such a
system registers a session or declares a conflict with the elogind
package.
[The requirement](../requirements/slpam-login-without-elogind.md)
was written for the base on slinit's feature line. Its section "Open:
the LTS base" (as that page stood on 2026-12-26) gives the two
choices, scope it to the feature-line base or have it cover the LTS
base and be unmet there by design, and says no document decides it.
Items 4 and 5 are about the feature-line base only until that is
settled.

### 11. slpam: the rest of its TODO

**Open.** Besides item 5,
[TODO.md @ v1.17.2](https://github.com/sunlightlinux/slpam/blob/v1.17.2/TODO.md),
sections 7 and 8, lists the same three entries as at v1.16.0:

- `pam_systemd_loadkey` is not ported ("Port it with whatever starts
  to" put the key in root's keyring).
- A `connect()` that can block after the probe. Since v1.17.0 the probe
  waits for the bus to answer, which "narrows the window to a bus that
  stops just then; it does not close it"; closing it means connecting
  without libdbus.
- Per-user limits from user records are applied by neither the module
  nor the daemon: "A layout decision, not taken."

The same section says a user record's `homeDirectory` is not used and
calls that deliberate; it is not open work.

### 12. slinstaller: portable, not done

**Open.**
["What's left" in doc/port-status.md @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/port-status.md#whats-left)
lists three things under "Portable, not done": installing into an
image file, clr-installer's advanced validation mode, and a temporary
PAM configuration during account creation. The list is the same on
`main` `f2121f6` (`git diff v2.12.0 main -- doc/port-status.md`
changes the snapshot line only).

### 13. slxbps: use on real systems

**Open.** The
[README on `main`](https://github.com/sunlightlinux/slxbps/blob/f7d31325b5019e4c177c32fdb494f43f6a3f2520/README.md)
has a paragraph "Not there yet: use on real systems": outside
containers the tools run on one test VM, and "no system has been
installed with them". (At v1.54.0 the paragraph said none had been
used outside containers.)

[doc/roadmap.md @ v1.54.0](https://github.com/sunlightlinux/slxbps/blob/v1.54.0/doc/roadmap.md)
gives all seven phases of the port as done. Its "Proposed" table has
one entry, one multicall binary for the tools and `slxbps`; a proposal
is not committed work. One addition is marked "not planned"
(components and delta packages).

### 14. slpkgs: build repairs for 37 packages

**Not verified.** slpkgs'
[README on `main`](https://github.com/sunlightlinux/slpkgs/blob/e5b1c26006691ea1b25de3da2d64a55b77753ecb/README.md),
"What is public today", says the branch `fix/build-repairs-20261212`
"holds build repairs for 37 packages that are still to be checked
before they go onto `next`". On 2026-12-26 the repository has no
branch of that name (`git ls-remote --heads` lists `main`,
`mainline-check`, `next` and two `sync/next-*` branches). Whether the
repairs went onto `next` or the README is behind was not established.

### Projects with no list of open work

sldist has no tag and its
[README](https://github.com/sunlightlinux/sldist/blob/7e2f141b03696523cd7c4e3ff223eeaef92b92bc/README.md)
at `7e2f141` has no section on open work (its headings, by `grep -n
'^#'`). It does say that the images are not signed and that the
container and WSL images are not published on the mirror; it does not
call either a to-do.

### Closed

- **1. slinstaller: install in a VM.** Listed as open because the
  changelog entries of 2.2.0 and 2.3.0 say no VM install was made
  before the cut. That was wrong about what had been done; the
  maintainer's report of manual installs, and what is still missing,
  are in
  [the requirement](../requirements/slinstaller-installed-system-boots-slinit.md#how-it-is-verified).
  What remains is recording each install with its release:
  [CHANGELOG.md @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/CHANGELOG.md)
  has the same kind of sentence under 2.10.0 to 2.10.3, 2.11.0 and
  2.11.1 (`grep -n -i 'no vm install\|no install in a vm'`).
- **3. Installed systems update from the Sunlight mirror.** slinstaller
  writes the mirror into the target's `/etc/xbps.d/10-sunlight.conf`
  (`pkg/controller/controller.go` at v2.12.0), so an installed system
  no longer sees only Void's repository. Done in
  [`8b2a18f`](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724);
  `git tag --contains` gives v2.1.0 first. It closed before this page
  existed; the
  [requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md)
  records what is still partial.

## Order of work, and why that order

Only the dependencies between items are given; no item has a date.

1. **Items 2 and 4 wait on a decision, not on work.** Both have their
   evidence above. Item 2 changes what is on the medium, so the check
   that would settle it is an install in a UEFI VM from a published
   image, recorded with the image's version.
2. **Item 10 comes before more work on items 4 and 5 for the LTS
   base.** Until it is decided, "no elogind code at login" has no
   stated meaning there.
3. **Item 9's four points depend on each other in one place:** teaching
   slinstaller and sldist about the LTS stack is worth doing once the
   4.0.8 question is settled, since that decides whether the package
   keeps its patch.
4. **Item 8 follows every sync of `next`.** A rebase onto a newer Void
   opens the lag; it is closed by building and publishing, and shown
   closed only by the measurement.
5. **Items 5, 6, 7, 11, 12 and 13 are independent** of the others and
   of each other. Item 5 is about the module's tests, not the package;
   by hand, a login with a limit set is still to be done. A user's
   login through a display manager has been made once, on 2026-12-27.
6. **Item 14 needs a look, not work:** find where the repairs went,
   then correct the README or this page.

## What is deliberately not in scope

- Kernel work: patches, configuration, releases. slkernel's state is
  in its own README and PATCHES.md, linked under item 7, and is not
  repeated here. Item 7 is only that those two files lag the packaged
  tag.
- New slinit features. They follow the rules in
  [the release plan](release-slinit-4x-lts.md).
- Proposals and deliberate omissions in the projects' documents
  (slxbps' multicall binary, slpam's `homeDirectory`). They are
  mentioned beside the item they sit next to, not counted as items.
- Anything recorded only in private notes.

## Known risks

- **This page copies status from other documents.** Each item is as
  current as its source at the ref cited. Items 4, 8, 9 and 10 lean on
  other sldocs pages, which have their own dates.
- **Items 2 and 4 rest on one machine or on none.** Item 4's logins
  were made on one demo VM; the manual logins under item 5 add a
  laptop, but only for the display manager and without a check for the
  elogind package. For item 2 no install from a published
  image is recorded. Closing either on the repositories alone would
  repeat the mistake item 1 records, in the other direction.
- **Item 4 is two pieces of work in two repositories.** slpam's TODO
  (section 6, v1.17.2) says so: "Plan both halves or elogind stays
  installed regardless of how good the module is."
- **slpkgs `next` is force-pushed.** Every template fact above is of
  `dcb005bf8cc`, item 4's of `55db179`; a rebase can change a
  revision without changing the item.
- **A list that only grows.** Eight items were added in one day from
  the projects' own lists. If none is closed or dropped, the page
  stops showing what matters; the Status column is the part to keep
  true.

## What changed in this page

The statements of earlier versions that stopped holding or were wrong.
The earlier text and its dated notes are in the file's git history up
to sldocs commit `8ab6441`.

| Statement | Was | Now | Since |
|---|---|---|---|
| Header | "A snapshot on 2026-11-28" | re-read 2026-12-26 at the refs listed | 2026-12-26 |
| Item 2: the ISO build | "not in a public repository", cannot be checked | sldist is public; its live definitions list `slinstaller` | sldist's first commit, 2026-12-12 |
| Item 2: the guide | builds by hand, does not mention sldist | says the images install the package; on `main`, not in a tag | slinstaller `f2121f6`, 2026-12-24 |
| Item 2: the template | 2.3.1_1 | 2.12.0_1 | slpkgs `next` `dcb005bf8cc` |
| Item 4: its sources | slpam v1.11.0: package "still installed" | v1.16.0, and still v1.17.2: packaging half "Done", package "no longer needed" | slpkgs `next` of 2026-11-29 |
| Item 4: blocked | no pushed slpkgs ref had the packages | `next` has them | 2026-11-28 |
| Item 5: limits | sent but not applied | applied by slinit-logind; CI runs the cases | slinit v4.9.0 |
| Item 5: slpam TODO | behind its own CI on the pin (v1.14.0) | records the pin as done | slpam v1.16.0 |
| Items 4, 5 and 11: refs | slpam v1.16.0, `main` `c22fbb5`; `next` `dcb005bf8cc` | slpam v1.17.2; `next` `55db179`; no entry closed by its source | 2026-12-27 |
| Item 5: CI pin | `SLINIT_TAG: v4.11.0` | `v4.24.2` | slpam v1.17.0 |
| Item 5: logins by hand | none cited | ssh, console and greeter on one VM; a user through SDDM on a laptop, once (until later that day this row said no user had) | 2026-12-27 |
| Item 11: the probe before `connect()` | narrowed the window; the TODO called it a "full-queue probe" | waits for the bus to answer; window narrower, not closed | slpam v1.17.0 |
| Item 6: entries | three, restart and pin scenarios wanted | four; scenarios done, `private-users` added | v4.14.0; v4.21.0 |
| Known risk on item 1 | no UEFI VM install made for 2.2.0, 2.3.0 | wrong: installs were made, not recorded | corrected 2026-12-02 |
| Kernel | wholly out of scope; files pinned at `199ffbb` | document lag is item 7; files read at `c68149a8` | 2026-12-26 |
| slpkgs repairs branch | quoted from the README as existing | not on the remote; item 14 | 2026-12-26 |

Two structural changes. The section "What the projects' own documents
list as open", a note of 2026-12-24, is gone: its contents are items
7 to 14 and "Projects with no list of open work". The table of items
gained a Project column and eight rows.
