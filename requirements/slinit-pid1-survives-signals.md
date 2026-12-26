# A signal sent to slinit as PID 1 is acted on, never fatal, at any point of boot

**Status:** met as of v2.3.6 for the in-guest checks below. The check
for the boot-failure window (the recovery prompts) exists but is **run
by hand only**, and the repository keeps no record of when it last
ran.

Re-read on 2026-12-26 (UTC) at slinit v4.24.1: the checks below are
the files they were at v4.1.0, where the links point. `git diff --stat
v4.1.0 v4.24.1` over `pkg/eventloop/signals.go`, the two test files
and case 225 prints nothing, and `cad-recovery-test.sh` differs in one
redirection. The four unit tests pass on `main` at `0c1dd79e`, one
test-only commit after the tag (`go test ./pkg/eventloop`). The
recovery-prompt script is still called by nothing (`git grep -n
cad-recovery v4.24.1 -- .github Makefile tests/functional/run-tests.sh`
prints nothing), so "run by hand only" stands. Neither it nor case 225
was run for this re-read.

## What is required

From the first instruction of `main` onwards, every signal a local
root or the keyboard can send to slinit as PID 1 — in particular
SIGINT from Ctrl+Alt+Del, SIGTERM, SIGQUIT, SIGUSR1/2, SIGHUP, SIGPIPE
— has a deliberate meaning (an orderly shutdown or reboot, a socket
reopen, or nothing) and never makes PID 1 exit.

This includes the windows in which the event loop is not running:
early boot, and the load-failure and collapse recovery prompts, where
Ctrl+Alt+Del reboots.

## Who needs it, and why

Everyone who boots Sunlight. A PID 1 that exits panics the kernel
("Attempted to kill init!"). The operator at a broken boot is the one
most likely to press Ctrl+Alt+Del, and the one least able to recover
from a panic.

A Go PID 1 is exposed because the Go runtime installs a handler for
every signal at start-up, so the kernel's "drop signals PID 1 has no
handler for" protection never applies, and the runtime's default for
SIGINT/SIGTERM/SIGQUIT is to exit.

## How it is verified

| Check | What it covers | Run by |
|---|---|---|
| `TestShutdownSignalSet`, `TestShutdownSignalSetExcludesSIGCHLD` in [`pkg/eventloop/signals_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/pkg/eventloop/signals_test.go) | no signal is dropped from the claimed set; SIGCHLD is not claimed early | CI (unit) |
| `TestRescueModeEmptyServiceSetIsNotACollapse`, `TestEmptyServiceSetIsStillACollapseOutsideRescue` in `pkg/eventloop/rescue_test.go` | an empty service set is a collapse except in rescue mode | CI (unit) |
| [`tests/functional/cases/225-pid1-signal-survival.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cases/225-pid1-signal-survival.sh) | the "keep running" half: USR1, HUP, PIPE, KILL, STOP leave PID 1 up and supervising | CI (functional) |
| [`tests/functional/cad-recovery-test.sh`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/tests/functional/cad-recovery-test.sh) | a real Ctrl+Alt+Del (QEMU `sendkey`) at a recovery prompt reboots | **hand**; not called by `run-tests.sh` or CI |

The signals whose meaning is "shut down" (TERM, INT, QUIT, USR2) are
not sent by case 225, because doing so reboots the VM mid-suite; their
staying claimed is what the unit test checks.

### What was run for this document

Not verified for this document: the hand-run test was not run (it
needs QEMU; running VM suites was out of scope here). The unit tests
above were run and pass at slinit `0bc90bb`. The functional case runs
in CI on every push to `main`, `lts/**` and `release/**`.

## Related

- [Finding: Ctrl+Alt+Del killed PID 1](../findings/slinit-pid1-signals-claimed-late.md)
  — how this was not met before v2.3.6.
- [Requirement: survives task limits](slinit-pid1-survives-task-limits.md)
  — the other way a Go PID 1 exits.
- [slinit(8)](https://github.com/sunlightlinux/slinit/blob/v4.1.0/doc/man/slinit.8.md)
  documents what each signal does.
