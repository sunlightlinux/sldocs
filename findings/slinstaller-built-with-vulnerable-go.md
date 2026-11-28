# slinstaller 2.3.0 was built and tested with the Go its go.mod named, 1.25.0

**Found:** 2026-11-28, the day 2.3.0 was tagged, by running
`govulncheck` on a binary built the way CI builds it · **Fixed in:**
v2.3.1
([58125e5](https://github.com/sunlightlinux/slinstaller/commit/58125e52cd445b416f203332984005c18cd912ec))

## Symptom

`govulncheck` on the maintainer's machine, using Go 1.27.4, was clean.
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
- **No vulnerability scan in CI.** The unit, fuzz and loop jobs all
  passed on Go 1.25.0, as they should: the vulnerabilities do not
  change behaviour that tests observe.
- **The `go` line reads like "the Go we use".** Its meaning as a floor,
  and setup-go's use of it as an exact version, only meet in CI.

## Wrong hypotheses along the way

None recorded.

## What would have found it faster

- **A `govulncheck` CI job.** One now exists
  ([c594002](https://github.com/sunlightlinux/slinstaller/commit/c5940023a870cbf67f27a7bbb0a0375cb8c1fa9c),
  pinned scanner, fails on reachable findings). Note that it is **not
  in a release yet**: it is in the `[Unreleased]` section of the
  changelog, after v2.3.1.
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
