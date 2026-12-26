# Open work across the Sunlight projects

**Status:** active · **Horizon:** none set. A snapshot on 2026-11-28.

This page indexes what is open, not a schedule. It lists only items with
a recorded public source, and each item links to that source rather
than restating it. When an item closes, it moves to "Closed" with its
evidence; it is not deleted. Items that exist only in private working
notes are left out on purpose. An item whose source moves on goes
stale; check the linked file at its current tag before acting on it.

For slinit's release rules and branch workflow, see
[release-slinit-4x-lts.md](release-slinit-4x-lts.md).

## Goal

The installed system matches what each component claims: an
installation verified end to end, logins that need no elogind code,
and an init whose known gaps are written down.

## Items

| # | Item | Status |
|---|------|--------|
| 2 | [slinstaller on the ISO as a package](#2-slinstaller-on-the-iso-as-a-package) | open |
| 4 | [Drop the elogind package](#4-drop-the-elogind-package) | open |
| 5 | [slpam on real logins](#5-slpam-on-real-logins) | open |
| 6 | [slinit's own open items](#6-slinits-own-open-items) | open |

Items 1 and 3 are closed; see [Closed](#closed). Numbers are kept stable so
that a reference to "item 4" elsewhere stays correct.

> **Update 2026-12-24.** Each open item below was looked up again in
> the projects' repositories as they are today, and carries a note of
> this date saying what was found. The Status column above was not
> changed: none of the items could be shown closed from the
> repositories alone, and for items 2 and 4 closing is the maintainer's
> call. What the projects' own documents list as open beyond these four
> is in [a note after item 6](#what-the-projects-own-documents-list-as-open).

### 2. slinstaller on the ISO as a package

**Open; template published, ISO not switched.** The packaging guide
still has the binary built by hand with `go build` and dropped into the
ISO.

Until 2026-11-28 no `srcpkgs/slinstaller` existed on a pushed
slpkgs branch (`main` at `99cb146`, `mainline-check` at `6dcf0aa`);
since then slpkgs' `next` branch has
[`srcpkgs/slinstaller`](https://github.com/sunlightlinux/slpkgs/blob/21a8fc38ba87061cb9328e69643749ba6e5f66a6/srcpkgs/slinstaller/template) (2.3.1_1, `build_style=go`,
`CGO_ENABLED=0`).

What remains is the ISO build using that package. The
ISO script the guide names is not in a public repository, so whether it
does cannot be checked.

Source:
[doc/packaging.md @ v2.3.1](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md),
section 1.

> **Update 2026-12-24.** Partly done: an ISO build that uses the
> package is now public, and the guide has not followed.
>
> - The organization now has a public image builder,
>   [sldist](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/README.md)
>   (its first commit is dated 2026-12-12).
>   Its two live ISO definitions,
>   [`live-minimal`](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/live-minimal/image.yaml)
>   and
>   [`live-kde-minimal`](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/images/live-kde-minimal/image.yaml),
>   name `slinstaller` under `packages`, installed with `xbps-install`
>   from the repositories the definition lists; nothing in them builds
>   the installer with `go build`.
> - The template is still on slpkgs' `next`: at `362e7f2`,
>   [`srcpkgs/slinstaller`](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/slinstaller/template)
>   has `version=2.12.0`, `revision=1`, `build_style=go`.
> - The guide is unchanged on this point.
>   [doc/packaging.md @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/packaging.md),
>   section 1, still gives the `go build` command first and calls
>   installing the package "the alternative"; its section 3a still says
>   that Sunlight's own ISO build script "is not in a public
>   repository", and it does not mention sldist.
>
> Could not be established from the repositories: which tool built the
> ISO images Sunlight offers for download, and whether an ISO built
> from these definitions was installed from in a VM (sldist's README
> says its Jenkins job "builds no image"). The item stays open on that.
>
> Read later the same day: the two images on the mirror each come with
> a manifest whose fields are the ones sldist writes, and both list the
> `slinstaller` package (2.12.0_1). That fits sldist and the package
> route; it does not prove which tool or commit built them. See
> [the sldist spec](../specs/sldist-image-builder.md).

### 4. Drop the elogind package

**Open, steps 1-4 done on one machine.**

> **Update 2026-12-01.** The plan's steps 1-4 were published on
> 2026-11-29 and `xbps-remove elogind` succeeded on a demo VM (see
> [the plan](slpam-dropping-the-elogind-package.md)); whether to close
> this item is the maintainer's call.

Listed as blocked until 2026-11-28, because no pushed slpkgs
ref carried the Sunlight packages; slpkgs' `next` branch now does, so
the plan's steps have a tree to land in.

How far the login path
is off elogind today is in
[the requirement](../requirements/slpam-login-without-elogind.md); the
packages that still depend on elogind, and the order of work, are in
[the plan](slpam-dropping-the-elogind-package.md).

Sources:
[slpam TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md),
section 6;
[slpam README.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/README.md),
"Status";
[slinit roadmap @ v4.1.0](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md).

> **Update 2026-12-24.** Unchanged as an item; its sources now say
> "done" for the packaging half.
> [slpam TODO.md @ v1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/TODO.md),
> section 6, begins "Done on slpkgs' `next` since 2026-11-29", and
> [slpam README.md @ v1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/README.md),
> "Status", says "the elogind package is no longer needed". Read at
> slpkgs `next` `362e7f2`: the `gnome-shell`, `xfce4` and `kde-plasma`
> templates have `slpam` in `depends` and no `elogind` there
> (`gnome-shell` still has `elogind-devel` among its build
> dependencies). Whether any other template still depends on elogind,
> and whether a newly installed system has the package, was not
> checked for this update; [the plan](slpam-dropping-the-elogind-package.md)
> is where that is tracked, and its status is still "active".

### 5. slpam on real logins

**Open, one gap left.** Two gaps were described in the session spec:

- limits that are sent but not applied (closed: slinit-logind applies
  them since v4.9.0, and slpam's CI runs the limit cases against it)
  ([Resource limits](../specs/slpam-login-session-architecture.md#resource-limits)),
- and no automated test of a display-manager login, a console login on a
  real VT or the X display path
  ([Open questions](../specs/slpam-login-session-architecture.md#open-questions)).

slpam records the same in
[TODO.md @ v1.11.0](https://github.com/sunlightlinux/slpam/blob/v1.11.0/TODO.md),
section 5.

> **Update 2026-12-02.** Re-read at slpam v1.14.0: the gap is the same.
> [TODO.md @ v1.14.0](https://github.com/sunlightlinux/slpam/blob/v1.14.0/TODO.md),
> section 5, adds that CI now covers the VT hand-off a display manager
> asks of slinit-logind, and still lists a display manager itself, a
> console login on a real VT and the X display path as covered nowhere.
> The same section still calls moving the `RealDaemon` pin for the
> limit cases a to-do, but
> [tests.yml @ v1.14.0](https://github.com/sunlightlinux/slpam/blob/v1.14.0/.github/workflows/tests.yml)
> already runs them against `SLINIT_TAG: v4.9.0`; the TODO is behind
> its own CI, not the other way round. slpam's main corrected the TODO
> after the tag (`4ce6e5b`), so this holds for v1.14.0 only.

> **Update 2026-12-24.** Unchanged: re-read at slpam v1.16.0, the
> newest tag, the gap is the same.
> [TODO.md @ v1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/TODO.md),
> section 5, still says "Still not covered anywhere: a display manager
> itself (its stacks, its VT switch), a console login on a real VT, and
> the X display path against a server that is in fact on a VT", and
> its section 8 repeats the first of the three. On the limits, the
> same section 5 still has "Still to do: a login on a real system with
> a limit set"; its section 7 records the CI pin as done, and
> [tests.yml @ v1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/.github/workflows/tests.yml)
> has `SLINIT_TAG: v4.11.0`.

### 6. slinit's own open items

**Open.** Three things:

- a `VirtualTTY` close hang seen once in CI and not reproduced
  since (the other two intermittent failures are recorded as resolved),
- more transition-harness scenarios (restart and pin paths),
- and a start failure seen once, only after a soft reboot.

Source:
[doc/roadmap.md @ v4.1.0, "Open now"](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/roadmap.md#open-now).

> **Update 2026-12-02.** The "Open now" section is unchanged, word for
> word, at
> [v4.13.0](https://github.com/sunlightlinux/slinit/blob/v4.13.0/doc/roadmap.md#open-now).

> **Update 2026-12-24.** Re-read at
> [v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/roadmap.md#open-now),
> the newest tag (`diff` of the section at v4.13.0 and v4.23.1; the
> section is the same on `main` today):
>
> - The `VirtualTTY` close hang: unchanged, the same words.
> - The restart and pin scenarios: done. The entry has a paragraph
>   dated 2026-12-02 saying that more scenarios now cover them, in
>   `pkg/service/transition_restart_pin_test.go`, and that one of them
>   found a defect, since fixed. The file was added by slinit `51c17a9`
>   (2026-12-02); `git tag --contains` gives v4.14.0 first. The entry
>   names no further scenarios as wanted.
> - The start failure after a soft reboot: unchanged, the same words.
> - The section has a fourth entry that v4.13.0 did not have,
>   "`private-users` beside `protect-proc`": what needs privilege
>   over the host is refused beside `private-users`, and the entry
>   says what doing it in systemd's order would take.

> **Update 2026-12-26.** Re-read at
> [v4.24.1](https://github.com/sunlightlinux/slinit/blob/v4.24.1/doc/roadmap.md#open-now), the newest tag: the "Open
> now" section is the same text as at v4.23.1 (`diff` of the section
> at the two tags prints nothing), with the same four entries. The
> item stays open.

### What the projects' own documents list as open

> **Update 2026-12-24.** This page was written when the organization
> had fewer public repositories, and items 2 to 6 come from three of
> them. For a reader who wants the whole of what is recorded as open
> today, these are the projects' own lists, each read at the tag or
> commit linked; nothing here is this page's judgement, and none of it
> was checked beyond reading the document.
>
> - **slinit:** the "Open now" section of
>   [doc/roadmap.md @ v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/roadmap.md#open-now)
>   (item 6 above, with its fourth entry).
> - **slpam:**
>   [TODO.md @ v1.16.0](https://github.com/sunlightlinux/slpam/blob/v1.16.0/TODO.md),
>   sections 7 and 8. Besides item 5's gap: `pam_systemd_loadkey` is
>   not ported; a `connect()` that can block after the probe; per-user
>   limits from user records ("A layout decision, not taken"); a user
>   record's `homeDirectory` is not used, which the document calls
>   deliberate.
> - **slinstaller:** "What's left" in
>   [doc/port-status.md @ v2.12.0](https://github.com/sunlightlinux/slinstaller/blob/v2.12.0/doc/port-status.md#whats-left)
>   lists three things as portable and not done: installing into an
>   image file, clr-installer's advanced validation mode, and a
>   temporary PAM configuration during account creation.
> - **slxbps:**
>   [doc/roadmap.md @ v1.54.0](https://github.com/sunlightlinux/slxbps/blob/v1.54.0/doc/roadmap.md)
>   gives all seven phases of the port as done and, under "After the
>   port", every addition as done but one it marks "not planned"
>   (components and delta packages). Its "Proposed" table has one
>   entry: one multicall binary for the tools and `slxbps`.
> - **sldist:** no tag yet; its
>   [README](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/README.md)
>   at `0ea77f3` has no list of open work.
> - **slpkgs:** no list as such. Its
>   [README](https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/README.md)
>   ("What is public today") names one branch of unfinished work,
>   `fix/build-repairs-20261212`, which "holds build repairs for 37
>   packages that are still to be checked before they go onto `next`".
>   What is behind on the mirror is
>   [a requirement](../requirements/slpkgs-mirror-not-behind-next.md).
> - **slkernel** is out of scope here (see below).

### Closed

- **1. slinstaller: install in a VM.** Listed as open because the
  changelogs of 2.2.0 and 2.3.0 say no VM install was made before the
  cut. That was wrong about what had been done: the maintainer makes VM
  installs routinely, including with 2.3.x, and installed an Intel NUC
  on bare metal with v2.1.0 on 2026-11-21 (reported 2026-11-28). What
  remains is recording each install with its release; see
  [the requirement](../requirements/slinstaller-installed-system-boots-slinit.md#how-it-is-verified).
- **3. Installed systems update from the Sunlight mirror.** slinstaller
  writes the mirror into the target's `/etc/xbps.d/10-sunlight.conf`,
  so an installed system no longer sees only Void's repository. Done in
  slinstaller v2.1.0
  ([`8b2a18f`](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724);
  `git tag --contains` gives v2.1.0 first). It closed before this page
  existed; the
  [requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md)
  records what is still partial.

## Order of work, and why that order

Item 2 changes what is on the medium, so it wants a VM install of the
resulting ISO to check it, as item 1's manual installs do today.

4 depended on slpkgs carrying the Sunlight packages at all; since
2026-11-28 its `next` branch does, and the elogind dependency changes
there.

Item 5 can run in parallel; it is about the module, not the package.

## What is deliberately not in scope

- Kernel work. slkernel's state is described in its own
  [README](https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/README.md)
  and
  [PATCHES.md](https://github.com/sunlightlinux/slkernel/blob/199ffbb2262230be3186607e14f647cd2af80b06/PATCHES.md)
  (pinned to `main` on 2026-11-28) and is not repeated here.

  > **Update 2026-12-24.** Both files have changed a great deal since
  > that pin; read them at slkernel `main` `5d64fdd` (2026-12-24):
  > [README](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md),
  > [PATCHES.md](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/PATCHES.md).
- New slinit features. They follow the 4.1 rules in the release plan.

## Known risks

- **Item 1 needs a machine that can run a UEFI VM**; none was made for
  2.2.0 or 2.3.0.

  > **Update 2026-12-02.** Item 1 is closed, and the second half of
  > this risk was wrong for the same reason it was (see
  > [Closed](#closed)). The need for a UEFI VM now falls on item 2,
  > whose ISO wants a VM install to check it.
- **Item 4 is two pieces of work in two repositories.** slpam's TODO
  says so: "Plan both halves or elogind stays installed regardless of
  how good the module is."
