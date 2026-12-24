# slinstaller 2.3.0 was built in CI with Go 1.25.0 and 35 reachable stdlib vulnerabilities: setup-go took go.mod's floor as the toolchain

**Found:** 2026-11-28, the day 2.3.0 was tagged, by running
`govulncheck` on a binary built the way CI builds it · **Fixed in:**
v2.3.1
([58125e5](https://github.com/sunlightlinux/slinstaller/commit/58125e52cd445b416f203332984005c18cd912ec))

## Symptom

`govulncheck` on a development machine, using Go 1.27.4, was clean.
The same check on a binary built with Go 1.25.0, which is what CI used,
reported 35 standard-library vulnerabilities reachable from
slinstaller. Among them were `crypto/x509` certificate validation and
`crypto/tls` handshake handling, on the path that fetches configs,
images and the package mirror (figures from 58125e5's message and the
[2.3.1 changelog](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/CHANGELOG.md#231---2026-11-28);
not re-measured here).

## Cause

`go.mod`'s `go 1.25.0` line is the *minimum* language version, and it
was meant as one: slinit uses the same floor so the module builds in
older build roots. But CI's `actions/setup-go` is configured with
`go-version-file: go.mod`, and with no `toolchain` line that installs
exactly the `go` version. So CI built and tested slinstaller with Go
1.25.0, and so would any default build that resolved its toolchain from
`go.mod`.

The fix adds `toolchain go1.27.4` and keeps `go 1.25.0` as the floor
(58125e5 records that a build with `GOTOOLCHAIN=local` on 1.25.0 still
works).

## Why it was not caught earlier

- **The developer's environment could not show it.** Local builds and
  local `govulncheck` used the newer Go installed on the machine, so
  every check the maintainer ran was clean. Only CI used the floor
  version, and CI did not scan.
- **No vulnerability scan in CI.** The unit, fuzz, dry-run and loop
  jobs all passed on Go 1.25.0, as they should: the vulnerabilities do
  not change behaviour that tests observe.
- **The `go` line reads like "the Go we use".** Its meaning as a floor,
  and setup-go's use of it as an exact version, only meet in CI.
- **A sibling repository already had the guard.** slinit's `go.mod`
  pairs the same `go 1.25.0` floor with `toolchain go1.26.11`, added
  two days earlier in
  [718746c](https://github.com/sunlightlinux/slinit/commit/718746ca5c4c3c19191213f5eb811b46f36feb49)
  ("build: pin a supported Go toolchain for releases", first in
  v4.0.4). slinstaller had the floor without the toolchain line.

## Wrong hypotheses along the way

None recorded.

## What would have found it faster

- **A `govulncheck` CI job.** One now exists
  ([c594002](https://github.com/sunlightlinux/slinstaller/commit/c5940023a870cbf67f27a7bbb0a0375cb8c1fa9c),
  pinned scanner, fails on reachable findings). When this was
  written it was not in a release yet;

  > **Update 2026-12-01.** it shipped in v2.4.0 (2026-11-29).

- **Scanning what ships, not the source tree.**
  `govulncheck -mode=binary` on the artifact reports the Go that
  actually built it.

The `toolchain` line does not reach every build. A distribution
package built with `GOTOOLCHAIN=local` uses the build root's Go,
whatever `go.mod` says; the 2.3.1 changelog and
[doc/packaging.md](https://github.com/sunlightlinux/slinstaller/blob/v2.3.1/doc/packaging.md)
say so. Which Go built the slinstaller binary on the current live ISO
is **not verified** here: neither the ISO build nor the slinstaller
xbps template is in a pushed repository.

> **Update 2026-12-24.** Both are public now, and the answer can be
> read. The template is on slpkgs `next`
> ([`srcpkgs/slinstaller/template`](https://github.com/sunlightlinux/slpkgs/blob/0a8f65ab16ec40d496421138f7453543ea365dbe/srcpkgs/slinstaller/template),
> 2.12.0_1) and the ISO build is
> [sldist](https://github.com/sunlightlinux/sldist/tree/0ea77f32c09cc491ff5c80aa5c0830123736371b),
> whose live images install that package. The manifests of the two
> images published on the mirror (version 2026.12.2, built 2026-12-19)
> list `slinstaller` 2.12.0_1. The package of that version on the
> mirror (`slinstaller-2.12.0_1.x86_64.xbps`, sha256 `41020a44...`,
> read on this date) holds a binary that `go version` reports as built
> with go1.27.5, the version this finding's fix names. The binary was
> taken from the package, not from an ISO; that the ISO holds the same
> file follows from the manifest's version and was not checked by
> opening an image.
