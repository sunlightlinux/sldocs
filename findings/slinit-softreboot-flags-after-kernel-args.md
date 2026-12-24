# Soft reboot lost all operator state: its flags were appended after the kernel command-line words, where `flag.Parse` stops

**Found:** 2026-10-21, on an installed test VM running slinit v3.4.2,
by comparing it with the development VM · **Fixed in:**
[`697009a`](https://github.com/sunlightlinux/slinit/commit/697009a4c28906af162cf5934e1c80960eb03310),
released in v3.4.3 (2026-10-22)

## Symptom

In the order it was seen on the installed VM, after one or more
`slinitctl soft-reboot`s:

- global environment set with `slinitctl setenv` before the soft reboot
  was gone after it, as were manual activations, pins and triggers.
  Services came back only because they are in the boot graph;
- `slinitctl boot-time` reported 696 s and then 743 s of "kernel" time.
  That is the machine's uptime, growing by one generation each time —
  an impossible figure for a kernel boot, and the first real signal;
- the "Soft reboot #N" line never appeared;
- `/run` and `/proc` collected one extra mount per generation (six
  after a few soft reboots);
- nothing in any log said that anything had failed.

## Cause

`injectFlag` in `pkg/shutdown/softreboot.go` **appended**
`--restore-from-snapshot=...` and `--run-mode=keep` to slinit's argv
before the re-exec. As PID 1, slinit's argv also carries the kernel
command-line words the kernel did not consume (`quiet`, `loglevel=3`,
...), as positional arguments. Go's `flag` package stops parsing at
the first non-flag argument, so both injected flags ended up in
`flag.Args()` and were never read: `restore-from-snapshot` parsed as
`""` and `run-mode` as its default `mount`.

### What the one cause explains, and what it does not

That one cause explains every symptom above except the `/proc` mounts:
no snapshot restore (state, soft-reboot counter and original kernel
boot time all lost), `/run` re-staged as a fresh tmpfs (the `/run`
mount growth), and silence, because the code that would have logged
"No snapshot at ..." was never reached.

The `/proc` half of the mount growth was a separate defect. At boot,
and so on every soft reboot, `mountEarlyFS` mounted a procfs on `/proc`
whether or not one was already there, flags or no flags. It was fixed
only in v4.0.3
([`6580a92`](https://github.com/sunlightlinux/slinit/commit/6580a929ef5825e3efbcbfa42ab3d24520034eb9)).
The fix for this finding, `697009a`, attributes the six stacked mounts
on "/run and /proc" to the flag bug in its message; for `/proc` that
attribution was wrong.

### The fix

The fix inserts the flags at index 1, directly after `argv[0]`, and
drops a stale copy from the previous generation instead of rewriting
it in place. "Before the first positional" would have been wrong: a
word not starting with `-` may be the value of the preceding flag
(`-log-level info`).

## Why it was not caught earlier

- **The development VM was the one environment where it could not
  happen.** The development VM boots slinit with no positional
  arguments at all, so the flags were parsed there. Only an installed
  system, with a real bootloader command line, put words in front of
  them.
- **Two unit tests pinned the broken layout.** One was named
  `TestSoftRebootArgvAppendsFlags`, and its comment already explained
  why `--run-mode=keep` mattered. The tests asserted where the flags
  were placed, not that the new generation could parse them.
- **`quiet` on the kernel command line silenced the diagnostics.** As
  PID 1, `quiet` sets slinit's console level to error, so the Info
  lines one would look for were not printed. `slinit.debug` turns them
  back on.
- **Two success paths look like failures.** `applySnapshot` logs nothing
  on success, and the snapshot file is deleted after a successful
  restore, so "no log line" and "no file" were both consistent with
  the code working.
- **The journal and `catch-all.log` do not survive a soft reboot**
  (the latter lives on `/run`), so the evidence of the shutdown half
  vanished with it.

## Wrong hypotheses along the way

Recorded in the [working notes](../README.md#conventions); none of
them survived a measurement:

1. The shutdown hook was at fault — it was not involved.
2. A missing `mountpoint` binary broke the `/run` handling.
3. slinit was mounting `/run` itself in the wrong place.
4. The new tmpfs was shadowing a correctly written snapshot. Half
   right: the shadowing was real, but it was a consequence of the
   ignored `--run-mode=keep`, not a cause.

What settled the snapshot side was a watcher loop copying the snapshot
to a persistent path during shutdown: the write and its content were
fine all along. A related wrong prediction from the verification: a
cold boot has **two** `/run` mounts (one from the initramfs, one from
staging), not one. The invariant worth testing is that the count does
not grow, not its absolute value.

## What would have found it faster

- Running the real argument vector through `flag.Parse`. The rewritten
  tests (`TestSoftRebootArgvFlagsAreParseable`,
  `TestSoftRebootArgvKeepsKernelPositionals`,
  `TestSoftRebootArgvDoesNotDuplicateFlags` in
  [`pkg/shutdown/shutdown_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.1.0/pkg/shutdown/shutdown_test.go))
  parse the result the way `cmd/slinit` does, across three argv shapes
  including an installed system's bootloader command line; restoring
  the append makes them fail with exactly the `""` / `mount` seen on
  the VM.
- A differential between the environment where it works and the one
  where it does not. That comparison is what cracked it.

### The same rule, a second bug

**The same rule hid a second bug for another month.** Option parsing
that stops at the first naked word also meant `splash -t rescue` on the
kernel command line booted the default target, and one argument shape
(`-s auto -s`) made PID 1 exit and the kernel panic.

That was fixed in
[`1c36f97`](https://github.com/sunlightlinux/slinit/commit/1c36f973ec62053ccc7f66963f966c714a16904e)
(v4.0.4), which reads the PID-1 command line with dinit's
`process_commandline_arg` rules: every word starting with `-` is an
option wherever it appears. Functional cases 298-302 guard it. A Go
program that is PID 1 cannot use `flag`'s default stopping rule on the
kernel's argv.
