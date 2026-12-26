# The Sunlight mirror is not behind the templates on slpkgs next

**Status:** met when last measured, 2026-12-24: none of the 14935
packages on the mirror was older than its template on `next`. Nothing
keeps it so between measurements.

> **Update 2026-12-26.** Not met when measured on 2026-12-26, 18:15 to
> 18:23 UTC: 382 of the 14939 packages on the mirror were older than
> their template on `next`, and for 367 of them Void's repository
> already had the newer version. `next` had been rebased onto a newer
> Void 100 minutes earlier. The status line above is the measurement
> of 2026-12-24 and is kept as made; the new one is under
> [The measurement of 2026-12-26](#the-measurement-of-2026-12-26).

> **Update 2026-12-24.** Until this date the status read: "not met.
> Measured on 2026-12-09: 73 of the 5269 packages on the mirror were
> older than their template on `next`, and for 37 of them Void's
> repository already had the newer version, which an installed Sunlight
> system does not take." That measurement stands as made, below; the
> one that replaced it is under
> [The measurement of 2026-12-24](#the-measurement-of-2026-12-24).

## What is required

Every package on the Sunlight mirror is at the version and revision of
its template on slpkgs `next`, except while that template is being
built and published. Checkable by the comparison under "How it is
verified": its count of older packages is zero, or every package it
lists has a build of the template's version under way.

## Who needs it, and why

Everyone who installs Sunlight and updates it. An installed system
searches the Sunlight mirror ahead of Void's repository, and **the first
repository that has a package wins, not the highest version**; the
requirement that sets this up records the trade-off and says that
keeping the mirror current is its "other half", not the installer's
([the mirror requirement, Who needs it](slinstaller-target-updates-from-sunlight-mirror.md#who-needs-it-and-why)).

So a package the mirror carries at an old version is held there for
every Sunlight system, even when Void has published the new one: on the
measured day a plain Void system would have installed `libgcrypt`
1.12.4 and `xz` 5.8.5, and a Sunlight system installed 1.12.2 and
5.8.4.

Whether any of these updates fixes a vulnerability was not checked.
`libgcrypt`, `xz`, `firefox` and `nfs-utils` are among them; for
packages like those, a version held back is the case this requirement
exists to prevent.

### The trade-off is not reopened

The trade-off is not reopened here: `bestmatching` (take the highest
version across repositories) would hide the lag instead of removing it,
and would also let Void's builds replace Sunlight's changed ones. The
decision is recorded as open in
[the install pipeline spec](../specs/slinstaller-install-pipeline.md#open-questions).

## How it is verified

### The measurement of 2026-12-09

Measured on 2026-12-09, about 21:50 UTC:

- the mirror: `https://repo-default.ionutnechita.ro/current`, whose
  `x86_64-repodata` was last modified 2026-12-09 20:00:41 GMT, listed
  with `xbps-query -M -i -R --repository=<mirror> -s ''` (5269
  packages);
- the templates: slpkgs `next` at
  [`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs),
  committed 2026-12-09 22:00 +0200;
- for each mirror package, its template is `srcpkgs/<name>/template`,
  following the symbolic link a subpackage's directory is (`git-netrc`
  links to `git/`); `version=` and `revision=` are read from it, and the
  two versions are ordered with `xbps-uhelper cmpver`;
- for each older one, Void's version from
  `xbps-query -M -i -R --repository=https://repo-default.voidlinux.org/current -p pkgver <name>`,
  ordered the same way.

| Result | Packages |
|---|---|
| same version and revision as the template | 5196 |
| older than the template | 73 |
| newer than the template | 0 |
| older than the template, and older than Void's | 37 |

### Which packages

The 73 belong to 31 templates (subpackages such as `-devel` folded into
their template): `3proxy`, `AppStream`, `bash-completion`, `benchmark`,
`cups`, `cyrus-sasl`, `djvulibre`, `expect`, `firefox`, `ghostscript`,
`libdeflate`, `libgcrypt`, `libmarkdown2`, `libpaper`,
`libunwind`, `libusb`, `libvirt`, `ltrace`, `mono`, `nfs-utils`,
`oath-toolkit`, `openjdk11`, `pmbootstrap`, `procmail`, `snappy`,
`tailscale`, `transmission`, `valkey`, `wol`, `xz`, `yajl`.

Of those, Void had the newer version of 18: `3proxy`, `bash-completion`,
`benchmark`, `djvulibre`, `firefox`, `ghostscript`, `libdeflate`,
`libgcrypt`, `libpaper`, `libusb`, `libvirt`, `nfs-utils`,
`pmbootstrap`, `snappy`, `tailscale`, `transmission`, `valkey`, `xz`.

For example:

| Package | Sunlight mirror | Template on `next` | Void |
|---|---|---|---|
| `libgcrypt` | 1.12.2_1 | 1.12.4_1 | 1.12.4_1 |
| `xz` | 5.8.4_1 | 5.8.5_1 | 5.8.5_1 |
| `firefox` | 161.0.1_1 | 162.0_1 | 162.0_1 |
| `tailscale` | 1.104.7_2 | 1.106.4_2 | 1.106.4_1 |

`nfs-utils` and `libvirt`, which workloads depend on, are in
[the workloads plan's table](../plans/distribution-workloads.md#packages-template-mirror-or-void),
from the same repodata.

The other lagging ones differ from Void only by revision, where
Sunlight's template raises the revision above Void's (seven commits on
`next` titled "srcpkgs: keep revisions above Void's after rebasing on
<sha>" do this, for `cups` and `openjdk11` among others); there Void's
build is not newer, and the mirror is only behind its own template.

> **Update 2026-12-24.** Raising those revisions is no longer only a
> commit somebody makes after a rebase. slpkgs' README at `main`
> [`7b445e3`][slpkgs-readme] ("How the mirror works") describes the
> "Sync next" workflow as doing it: its conflict resolver sets
> `revision=` to Void's + 1 when Void updates a package whose revision
> Sunlight raised, and a "Revisions" step after the rebase gives a
> template Sunlight changes whose revision is not above Void's "Void's
> + 1, in a commit of its own". Whether the seven commits counted above
> were made by hand or by that workflow was not checked.

### What is not known

How long each has lagged is not known: `next` is rebased onto Void,
so the commit dates of the template changes (2026-12-07 to 2026-12-09
for those above) are when they were last rebased, not when they first
appeared. Whether a build of any of them was under way at the time
was not checked; the build pipeline is in
[sunlightlinux/ci](https://github.com/sunlightlinux/ci/blob/d67b18247b30123b69684667f882fd981238ff56/README.md).

> **Update 2026-12-24.** How a package reaches the mirror, as the two
> public READMEs give it today. Building: ci's README at `main`
> [`b79e1fb`][ci-readme] says Jenkins polls slpkgs' `next` every 15
> minutes and builds the packages whose `srcpkgs/` directory changed
> (`slpkgs-build --changed`), leaving unsigned packages on the build
> machine; "Nothing in it signs or publishes", and when more than 15
> packages changed (the branch "was most likely rebased onto a newer
> Void") only the packages of the tip commit are built. Signing and
> publishing: the same README says the scripts for that "are kept
> elsewhere, in a private repository", so they are not described here.
> So a template that changed on `next` is not built by this pipeline in
> every case, and a built package is not yet a published one; both are
> ways for the lag this requirement measures to open. The mirror's
> address is unchanged, and slpkgs' [README][slpkgs-readme]
> ("Building") gives its subrepositories as `nonfree`, `debug` and
> `bootstrap`; the measurement above listed `/current` only.

### The measurement of 2026-12-24

`mirror-lag.sh` ([below](#the-comparison-as-a-command)), run on a Sunlight build machine against a
fresh clone of slpkgs `next` at `362e7f2fbae` and the public mirror,
three times:

| When (UTC) | Packages | Same as template | Older | Older than Void's | Newer | No template |
|---|---|---|---|---|---|---|
| 20:44 to 20:46 | 14935 | 14925 | 2 | 0 | 0 | 8 |
| 20:49 to 20:51 | 14935 | 14927 | 0 | 0 | 0 | 8 |
| 21:16 to 21:18 | 14935 | 14928 | 0 | 0 | 0 | 7 |

The third run is of the script as corrected below, against `next` at
`0a8f65ab16e` (one commit later, a comment in one template).

The two older ones in the first run were `gizmo-docs` (`0.1.1_1` on
the mirror, `0.1.1_2` in the template) and `gotify-server` (`2.4.0_4`,
`2.4.0_5`); Void had neither newer. Both were built from the templates
and published between the first two runs, which is the whole difference
between them.

What this does and does not show:

- The count the requirement names, packages older than their template,
  is zero, so the requirement held at 20:51 UTC. The mirror has almost
  three times the packages it had on 2026-12-09 (5269 then).
- The script still exits 1, because it also prints the packages that
  have no template on `next`. There are seven: `gtk-sharp`,
  `gtksourceview2`, `gtksourceview2-devel`, `libgnomecanvas`,
  `libgnomecanvas-devel`, `libgnomecanvasmm` and
  `libgnomecanvasmm-devel`. The requirement's wording says nothing
  about a package with no template; whether those are taken off the
  mirror or get a template is not decided here.
- The eighth of the first two runs, `rtx`, was the script's error and
  not the mirror's: `srcpkgs/rtx` is a link to `./mise`, and the
  script looked up the link's text as it stood, `./` included, found
  no such name and printed `NOTEMPLATE`. `rtx` is the only link in the
  tree written that way. The script now drops a leading `./`, and the
  third run counts `rtx-2026.10.17_1` as the same as its template.
  Whether the measurement of 2026-12-09 had the same error was not
  checked.
- It is one moment. `next` moves twice a day with Void, and no routine
  runs this comparison (see
  [The comparison as a command](#the-comparison-as-a-command)), so the
  status above is true of the measurement, not a promise.
- The subrepositories (`nonfree`, `debug`, `bootstrap`) were not
  measured: the script lists `/current` only.


### The measurement of 2026-12-26

`mirror-lag.sh`, run once on a Sunlight build machine against a fresh
clone of slpkgs `next` at `dcb005bf8cc` and the public mirror:

| When (UTC) | Packages | Same as template | Older | Older than Void's | Newer | No template |
|---|---|---|---|---|---|---|
| 18:15 to 18:23 | 14939 | 14550 | 382 | 367 | 0 | 7 |

What this does and does not show:

- The requirement did not hold at that time. The count it names is
  382, and for 367 of them an installed Sunlight system, which takes
  the first repository that has a package, stays on the older one
  while Void's users get the newer.
- The lag opened with a sync, as "Who needs it" describes. The second
  commit below the tip of `next` is "srcpkgs: keep revisions above
  Void's after rebasing on 09a3668d1c0", committed at 16:35:58 UTC
  the same day: the templates Void changed arrived on `next` then, and
  the mirror's index is of 16:55:32 UTC (`Last-Modified` of
  `x86_64-repodata`), a publication of three packages built from the
  tip commit. No build of the other 382 was looked for, so whether one
  was "under way", the exception the requirement allows, is not
  established.
- None of the packages Sunlight itself maintains is among the 382
  (`grep -E ' (slinit|linux-next|sunlight|slpam|slxbps|slinstaller)'`
  over the `LAG` lines prints nothing). Fifteen of the 382 are
  templates whose revision the sync raised above Void's and which
  Void does not have newer (`void-not-newer`), among them
  `libboost_container` and `snapper`.
- One run is one moment. It was not repeated, so how long the lag
  lasted is not known.

### The comparison as a command

> **Update 2026-12-09.** the comparison is now a command,
> `.github/scripts/mirror-lag.sh SLPKGS-CHECKOUT [REF]`. It prints a
> line for each package not at its template's version (`LAG`, with
> Void's version; `AHEAD`; `NOTEMPLATE`; `UNCOMPARED`), then a summary,
> and exits 1 when it printed any, 0 when the requirement holds. Checked
> on the same build host against slpkgs `f0e2bcc26b7` (an older `next`,
> committed 2026-12-09 09:21 +0200, the one checked out there) and the
> same mirror listing: 5215 same, 53 `LAG`, 1 `AHEAD`, and those 54
> names were exactly the ones an independent count (a short Python
> program reading the same tree) found to differ.

What would make the check part of the routine, rather than a
measurement someone remembers to repeat, is still open: it needs an
slpkgs checkout and `xbps-uhelper`, which a Sunlight build machine has,
and the publishing step is the natural place to run it.

> **Update 2026-12-24.** A related check does run on a schedule, in
> slpkgs and not here: [`packages-behind.yml`][behind-yml] (cron
> `47 5 * * 1`, weekly; added by slpkgs commit `f0a4fba`, dated
> 2026-12-05, four days before this document) fetches the templates of `next` and the
> mirror's `x86_64-repodata` and writes to the run summary, among other
> things, which packages the mirror serves older than their template.
> It is not this document's measurement: its script orders version
> strings by a rule of its own ("Not xbps's full rules", in
> [`packages-behind.py`][behind-py]), it does not ask Void's
> repository, a run reports and does not fail on a lag, and a run that
> cannot fetch the mirror's index reports only the templates against
> the projects' tags. What its runs have reported was not read for this
> update. Running `mirror-lag.sh` as part of publishing is still open
> as far as the public repositories show.

## Related

- [The mirror requirement](slinstaller-target-updates-from-sunlight-mirror.md),
  whose second half this is.
- [The workloads plan](../plans/distribution-workloads.md#packages-template-mirror-or-void),
  which found `nfs-utils` and `libvirt` pinned this way and asks for
  them to be republished first.
- [The finding on the dropped mirror](../findings/slinstaller-mirror-silently-dropped.md),
  where first-match precedence was first measured.

[slpkgs-readme]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/README.md
[ci-readme]: https://github.com/sunlightlinux/ci/blob/b79e1fbf640738e86e432335ca4d60168dc70b27/README.md
[behind-yml]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/.github/workflows/packages-behind.yml
[behind-py]: https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/.github/scripts/packages-behind.py
