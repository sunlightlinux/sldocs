# sldocs

Documentation for [Sunlight Linux](https://github.com/sunlightlinux) —
what the system is required to do, how it is specified, what is planned,
the configuration known to work, and what has been learned from things
going wrong.

Checked out at `docs/` by the [repo
manifest](https://github.com/sunlightlinux/slmanifests), in a default
`repo sync`: these documents are meant to be read beside the code they
describe.

## Layout

| Directory | Holds |
|-----------|-------|
| `requirements/` | What the system must do, and for whom. Stated so that a reader can tell whether it is met. |
| `specs/` | How a requirement is met — interfaces, formats, protocols, state machines. |
| `plans/` | What is being done next and in what order, including release planning. |
| `config/` | The known-good distribution configuration — kernel config, package sets, service trees, and the reasoning behind the choices. |
| `ai/` | How AI agents are used on this codebase: what they are given, what they are trusted to do alone, and what they must not do. |
| `findings/` | One document per investigation: the bug, the fix, and what was learned. |

## Why `findings/` is one directory and not three

Bugs, fixes and discoveries were going to be separate places. They are
not separate things.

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
- **Say when something is not true yet.** A requirement that is not met,
  a spec that describes an intention, a config that is aspirational —
  all fine, provided the document says so. Sunlight's repository
  descriptions do this (`Early development`, `Beta stopgap`), and the
  habit is worth more here than anywhere.
- **Record the evidence, not just the conclusion.** A measured number
  with the command that produced it survives; a remembered one decays.
- **Link rather than restate.** A number copied into a second document
  is a number that will disagree with itself.

## Status

First content written on 2026-11-28, against slinit v4.1.0 / v4.0.6,
slpam v1.11.0, slinstaller v2.3.1 and slkernel `nf5`. Each document
states its own status in its first lines; this index does not repeat
them, so it cannot disagree with them.

Large parts of the system are not yet documented here. Where a
document could not establish something (the kernel `.config`, any
install-and-boot of a 2.x installer, display-manager logins), it says
so rather than guessing.

## Index

| | requirements | specs | plans | config | findings |
|---|---|---|---|---|---|
| **slinit** | [task limits](requirements/slinit-pid1-survives-task-limits.md), [signals](requirements/slinit-pid1-survives-signals.md), [LTS fixes only](requirements/slinit-lts-fixes-only.md) | [service manager](specs/slinit-service-manager.md) | [4.0 LTS and 4.1](plans/release-slinit-4x-lts.md) | | 9: `findings/slinit-*` |
| **slpam** | [login without elogind](requirements/slpam-login-without-elogind.md) | [login sessions over login1](specs/slpam-login-session-architecture.md) | [dropping elogind](plans/slpam-dropping-the-elogind-package.md) | | 3: `findings/slpam-*` |
| **slinstaller** | [boots slinit](requirements/slinstaller-installed-system-boots-slinit.md), [Sunlight mirror](requirements/slinstaller-target-updates-from-sunlight-mirror.md) | [install pipeline](specs/slinstaller-install-pipeline.md) | | | 4: `findings/slinstaller-*` |
| **slkernel** | | [release tags](specs/slkernel-release-tags.md) | | [kernel config](config/slkernel-kernel-config.md) | |

Across projects: [open work](plans/project-open-work.md);
[how agents work here](ai/agents-practice.md) and
[what went wrong](ai/agents-lessons.md).
