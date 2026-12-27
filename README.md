# sldocs

[![check docs](https://github.com/sunlightlinux/sldocs/actions/workflows/check-docs.yml/badge.svg?branch=main)](https://github.com/sunlightlinux/sldocs/actions/workflows/check-docs.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

<sub>Part of **[Sunlight Linux](https://github.com/sunlightlinux)** · [slinit](https://github.com/sunlightlinux/slinit) · [slpam](https://github.com/sunlightlinux/slpam) · [slinstaller](https://github.com/sunlightlinux/slinstaller) · [slkernel](https://github.com/sunlightlinux/slkernel) · [slpkgs](https://github.com/sunlightlinux/slpkgs) · [slxbps](https://github.com/sunlightlinux/slxbps) · [sldist](https://github.com/sunlightlinux/sldist) · **sldocs** · [.github](https://github.com/sunlightlinux/.github) · [slmanifests](https://github.com/sunlightlinux/slmanifests) · [ci](https://github.com/sunlightlinux/ci)</sub>

**Documentation for [Sunlight Linux](https://github.com/sunlightlinux):
what the system must do, how it is specified, what is planned, the
configuration known to work, and what was learned when things went
wrong.**

Plain Markdown with no code, build or tests, checked out at `docs/` by the
[repo manifest](https://github.com/sunlightlinux/slmanifests) in a default
`repo sync`, so the documents sit beside the code they describe.

| Project | Details |
|---------|---------|
| Covers | slinit, slpam, slinstaller, slxbps, sldist, slkernel, slpkgs and ci, the base system as a whole, and the distribution's workloads. Each document names the releases it was checked against, so this page does not (first content: 2026-11-28) |
| Contents | Six document kinds, one directory each: requirements, specs, plans, config, ai, findings (see [Layout](#layout)) |
| Checks | Form, links and pinning on every push to `main` and every pull request, by [check-docs](.github/workflows/check-docs.yml); statements against the code twice a week, as advice, by [check-drift](.github/workflows/check-drift.yml). See [Checks](#checks) |
| Not checked | Whether a claim is true: the script checks form, links and pinning, the reviewer reads the evidence |
| Requires | Nothing to read it; `bash` to run `.github/scripts/check-docs.sh` |
| License | Apache 2.0 ([LICENSE](LICENSE)) |

Each document states its own status in its first lines; this page does not
repeat them, so it cannot disagree with them. Large parts of the system are
not yet documented here. Where a document could not establish something
(whether a kernel tag was boot-tested, display-manager logins), it says so
rather than guessing.

**Deliberately out of scope:** a mirror of code comments (explanations that
belong beside the code stay there), a changelog (`git log` holds that), and
findings about defects that have not yet shipped a fix.

> **New here?** Start with the [Index](#index) and pick your project's row:
> its **specs** entry says how the thing works, its **requirements** entries
> say what it must do. Read the [Conventions](#conventions) before trusting a
> citation marked *(working notes)*.

## Layout

| Directory | Holds |
|-----------|-------|
| `requirements/` | What the system must do, and for whom. Stated so that a reader can tell whether it is met. |
| `specs/` | How a requirement is met — interfaces, formats, protocols, state machines. |
| `plans/` | What is being done next and in what order, including release planning. |
| `config/` | The known-good distribution configuration — kernel config, package sets, service trees, and the reasoning behind the choices. |
| `ai/` | How AI agents are used on this codebase: what they are given, what they are trusted to do alone, and what they must not do. |
| `findings/` | One document per investigation: the bug, the fix, and what was learned. |

## Index

| | requirements | specs | plans | config | findings |
|---|---|---|---|---|---|
| **slinit** | [task limits](requirements/slinit-pid1-survives-task-limits.md), [signals](requirements/slinit-pid1-survives-signals.md), [LTS fixes only](requirements/slinit-lts-fixes-only.md) | [service manager](specs/slinit-service-manager.md), [agent interface](specs/slinit-agent-interface.md) | [4.0 LTS and 4.1](plans/release-slinit-4x-lts.md), [4.0 LTS backports](plans/release-slinit-lts-4.0-backports.md) | | [11 findings](#findings) |
| **slpam** | [login without elogind](requirements/slpam-login-without-elogind.md) | [login sessions over login1](specs/slpam-login-session-architecture.md) | [dropping elogind](plans/slpam-dropping-the-elogind-package.md) | | [4 findings](#findings) |
| **slinstaller** | [boots slinit](requirements/slinstaller-installed-system-boots-slinit.md), [Sunlight mirror](requirements/slinstaller-target-updates-from-sunlight-mirror.md) | [install pipeline](specs/slinstaller-install-pipeline.md) | | | [4 findings](#findings) |
| **slkernel** | | [release tags](specs/slkernel-release-tags.md) | | [kernel config](config/slkernel-kernel-config.md) | |
| **slpkgs** | [mirror not behind next](requirements/slpkgs-mirror-not-behind-next.md) | | | | [1 finding](#findings) |
| **slxbps** | | [the xbps tools in Go](specs/slxbps-package-tools.md) | | | |
| **sldist** | | [image builder](specs/sldist-image-builder.md) | | | |
| **ci** | | [package build pipeline](specs/ci-package-build-pipeline.md) | | | |

### Distribution

What a system is made of today, as read from the package templates, the
installer and the image definitions:

- [Base system: packages, init, login, package manager, images](config/distribution-base-system.md)

What Sunlight is being built towards, as plans: each says what exists
today, what is missing and the order of work.

- [Six workloads: what they share](plans/distribution-workloads.md)
- [HPC compute node](plans/distribution-hpc-compute-node.md)
- [Machine learning: GPU compute](plans/distribution-machine-learning-gpu-compute.md)
- [Cloud: guest and host](plans/distribution-cloud-guest-and-host.md)
- [AI on the running system](plans/distribution-ai-on-the-running-system.md)
- [The hardened profile](plans/distribution-hardened-profile.md)
- [Pro audio/video and enterprise server](plans/distribution-pro-audio-video-and-enterprise-server.md)

### Across projects

- [Open work](plans/project-open-work.md)
- [How agents work here](ai/agents-practice.md), and
  [what went wrong](ai/agents-lessons.md)

### Findings

Each finding records why the defect was not caught earlier; the
fix is in a released tag, named in its header.

**slinit**

- [slinit-logind leaked one session cgroup per logout: the rmdir ran from inside the session](findings/slinit-logind-session-scope-leak.md)
- [slinit-logind wrote session strings unquoted into the records polkit reads](findings/slinit-logind-unquoted-session-records.md)
- [Ctrl+Alt+Del killed PID 1: the shutdown signals were claimed 1600 lines into main](findings/slinit-pid1-signals-claimed-late.md)
- [protect-proc changed the host's /proc: procfs options belong to the superblock](findings/slinit-protect-proc-remounted-host-proc.md)
- [PID 1's reaper took children before their waiters did: lost exit codes and a failing service reported STARTED](findings/slinit-reaper-stole-exit-statuses.md)
- [slinit died at start in a rootless container: a finite RLIMIT_NPROC taken for a pids limit that had been read](findings/slinit-rlimit-nproc-taken-for-a-pids-limit.md)
- [Hardening silently missing: slinit-runner set per-thread state and exec'd from another thread](findings/slinit-runner-exec-thread-not-locked.md)
- [Concurrent setenv killed PID 1, and the suite that would have run it stopped halfway, silently](findings/slinit-setenv-map-race-killed-pid1.md)
- [90-second shutdown: a soft dependency counted twice, because slinit's queue is FIFO and dinit's is LIFO](findings/slinit-soft-dependency-counted-twice.md)
- [Soft reboot lost all operator state: its flags were appended after the kernel command-line words, where `flag.Parse` stops](findings/slinit-softreboot-flags-after-kernel-args.md)
- [v4.0.4 died at start as container PID 1: a thread reserve sized by CPUs alone](findings/slinit-thread-reserve-killed-container-pid1.md)

**slpam**

- [pam_slinit.so closed the session FIFO, so elogind ended every session at once](findings/slpam-closed-fifo-ended-elogind-sessions.md)
- [pam_slinit.so passed unchecked input to libdbus: invalid UTF-8 aborted sshd, and the environment chose the bus](findings/slpam-untrusted-strings-and-bus-address.md)
- [A dbus-daemon that stopped answering hung every login, root's included](findings/slpam-wedged-dbus-hung-every-login.md)
- [A dbus-daemon with a full listen queue still hung every login](findings/slpam-full-bus-queue-hung-login.md)

**slpkgs**

- [SDDM's X server kept the display after login: it had started before the second graphics card appeared](findings/slpkgs-sddm-started-before-the-second-gpu.md)

**slinstaller**

- [slinstaller 2.3.0 was built in CI with Go 1.25.0 and 35 reachable stdlib vulnerabilities: setup-go took go.mod's floor as the toolchain](findings/slinstaller-built-with-vulnerable-go.md)
- [The Sunlight mirror could vanish from an install without a word](findings/slinstaller-mirror-silently-dropped.md)
- [skipValidationAll switched off the checks that bound what gets destroyed](findings/slinstaller-skipvalidationall-widened-destruction.md)
- [A terminal query before main stalled the installer for five seconds](findings/slinstaller-terminal-query-stall.md)

## Checks

Nothing here is built or run, so the checks are about form and about
drift. Neither says whether a claim is true: the reviewer reads the
evidence.

| Check | Runs | Looks at |
|---|---|---|
| [check-docs](.github/workflows/check-docs.yml), offline | every push to `main` and every pull request; also on Sunlight's Jenkins | template sections and status lines, every document linked from this page and its finding counts, relative links and the headings they point at, links to Sunlight repositories pinned to a tag or commit, no typographic quotes |
| check-docs, external | pull requests, and weekly | the same, and through the GitHub API that every `github.com/sunlightlinux` link exists |
| [check-drift](.github/workflows/check-drift.yml) | twice a week | every file a document under `specs/`, `requirements/` or `config/` cites, at its pin against the project's development branch. A cited file or heading that is gone is reported as such; for a document whose cited files changed, Claude is asked which statements the diffs contradict. Advice in the run summary, not a gate |

A statement the drift check reports is read again in the code before
anything is written, and then recorded as a dated note beside the
statement it amends (see [CONTRIBUTING.md](CONTRIBUTING.md#updating-an-existing-document)).

## Why `findings/` is one directory and not three

An earlier layout had separate directories for bugs, fixes and
discoveries. They are not separate things.

The soft-reboot state-loss defect is the example. One cause — injected
flags appended where argument parsing never reached them — produced four
symptoms, took four wrong hypotheses to find, and the most valuable
output was neither the bug nor the patch but a set of transferable
lessons: that the development VM was the only environment where the
defect could not appear, and that `quiet` on the kernel command line
silences the diagnostics you would reach for.

Split across three directories, that is three stubs and two
cross-references. As one document it is a thing someone can read.

Splitting later is a `git mv` if this turns out wrong.

## Conventions

- **Markdown, one topic per file**, named for the topic rather than a
  date or a ticket number.
- **Working notes** are private notes kept by the maintainer and by
  agents. They are not public and cannot be checked by a reader.
  Documents cite them only where nothing public records the fact, and
  mark each such claim *(working notes)*.
- Everything else a document must do — checkable claims, an honest
  status, evidence beside each number, one source per fact — is in
  [CONTRIBUTING.md](CONTRIBUTING.md#what-makes-a-document-worth-having).

## Contributing

Contributions are Markdown. [CONTRIBUTING.md](CONTRIBUTING.md) says where a
document goes and what makes one worth having. These scripts help:

| Script | Does |
|---|---|
| `.github/scripts/new-doc.sh <directory> <name> "<title>"` | starts a document from its directory's template, title filled in, everything else left for the author |
| `.github/scripts/status.sh [--older-than DAYS] [directory...]` | lists every document with the status it gives itself and the date of its last change |
| `.github/scripts/mirror-lag.sh SLPKGS-CHECKOUT [REF]` | the measurement of [mirror not behind next](requirements/slpkgs-mirror-not-behind-next.md): every mirror package against its template, and Void's version for each that lags; exits 1 unless all match. Needs git, `xbps-query`, `xbps-uhelper` (a Void or Sunlight machine) and the network |
| `.github/scripts/check-docs.sh [--external]` | the checks CI runs; `--external` also fetches every GitHub link. Run it before opening a pull request |

Vulnerabilities in the system itself go to the repository that holds the
code; see [SECURITY.md](SECURITY.md).
LLM-assisted work follows [CLAUDE.md](CLAUDE.md).

## License

Apache License 2.0; see [LICENSE](LICENSE).
