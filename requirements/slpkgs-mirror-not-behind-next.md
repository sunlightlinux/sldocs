# The Sunlight mirror is not behind the templates on slpkgs next

**Status:** not met. Measured on 2026-12-09: 73 of the 5269 packages
on the mirror were older than their template on `next`, and for 37 of
them Void's repository already had the newer version, which an
installed Sunlight system does not take.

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

The trade-off is not reopened here: `bestmatching` (take the highest
version across repositories) would hide the lag instead of removing it,
and would also let Void's builds replace Sunlight's changed ones. The
decision is recorded as open in
[the install pipeline spec](../specs/slinstaller-install-pipeline.md#open-questions).

## How it is verified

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
<sha>" do this, for `cups` and `openjdk11` among others); there Void's build is
not newer, and the mirror is only behind its own template.

How long each has lagged is not known: `next` is rebased onto Void,
so the commit dates of the template changes (2026-12-07 to 2026-12-09
for those above) are when they were last rebased, not when they first
appeared. Whether a build of any of them was under way at the time
was not checked; the build pipeline is in
[sunlightlinux/ci](https://github.com/sunlightlinux/ci/blob/d67b18247b30123b69684667f882fd981238ff56/README.md).

*Added 2026-12-09:* the comparison is now a command,
`.github/scripts/mirror-lag.sh SLPKGS-CHECKOUT [REF]`. It prints a line
for each package not at its template's version (`LAG`, with Void's
version; `AHEAD`; `NOTEMPLATE`; `UNCOMPARED`), then a summary, and exits
1 when it printed any, 0 when the requirement holds. Checked on the same
build host against slpkgs `f0e2bcc26b7` (an older `next`, committed
2026-12-09 09:21 +0200, the one checked out there) and the same mirror
listing: 5215 same, 53 `LAG`, 1 `AHEAD`, and those 54 names were
exactly the ones an independent count (a short Python program reading
the same tree) found to differ.

What would make the check part of the routine, rather than a
measurement someone remembers to repeat, is still open: it needs an
slpkgs checkout and `xbps-uhelper`, which a Sunlight build machine has,
and the publishing step is the natural place to run it.

## Related

- [The mirror requirement](slinstaller-target-updates-from-sunlight-mirror.md),
  whose second half this is.
- [The workloads plan](../plans/distribution-workloads.md#packages-template-mirror-or-void),
  which found `nfs-utils` and `libvirt` pinned this way and asks for
  them to be republished first.
- [The finding on the dropped mirror](../findings/slinstaller-mirror-silently-dropped.md),
  where first-match precedence was first measured.
