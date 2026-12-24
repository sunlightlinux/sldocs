# A terminal query before main stalled the installer for five seconds

**Found:** 2026-11-27, by timing the text flow on a pty that never
answers terminal queries · **Fixed in:** v2.2.0
([d7d1d28](https://github.com/sunlightlinux/slinstaller/commit/d7d1d28da20ce1deb943d6fdd799721a0e7b1b0e))

## Symptom

On a terminal that does not answer queries, such as a QEMU serial
console (and, per d7d1d28, many real ones), slinstaller printed nothing
for about five seconds after it started (measured 5.01 s to the first
output).

It then left `\e]11;?\e\\\e[6n` on the screen. A reply that
arrived late was read as part of the operator's first answer. This
happened in the plain `--text` flow too, which never draws anything
with bubbletea.

## Cause

bubbletea v1's `tea_init.go` has a package `init()` that asks the
terminal for its background colour (OSC 11, then a cursor-position
request) and waits for termenv's timeout if no reply comes. A Go
`init()` runs before `main`, in every code path, so merely linking
bubbletea made every start of the installer pay for the query.
slinstaller pinned bubbletea v1.2.4; per d7d1d28, v1.3.10 still has the
`init()` and upstream drops it in v2.

The fix vendors bubbletea v1.2.4 unchanged except for `tea_init.go`
and its tests
([third_party/bubbletea](https://github.com/sunlightlinux/slinstaller/tree/v2.3.1/third_party/bubbletea),
MIT, wired in with a `replace` in `go.mod`). The query is now made
explicitly, just before each full-screen program starts. Measured with
a silent pty, the first output now comes after 0.01 s, with no escape
bytes.

## Why it was not caught earlier

- **Every development terminal answers.** A desktop terminal emulator
  replies to OSC 11 at once, so the query costs nothing and leaves
  nothing on screen. The defect appears only on the terminals the
  serial text flow exists for, the ones the developer was not sitting
  at.
- **It happens before `main`.** No slinstaller code runs before the
  stall, so no log line, timer or test inside slinstaller could see
  it. A unit test of the text flow calls functions; it never starts
  the binary on a silent terminal.
- **The text flow "does not use bubbletea".** It does not draw with
  it, which made bubbletea an unlikely suspect for a text-mode delay.
  But it is linked into the same binary, and that is enough for its
  `init()` to run.

## Wrong hypotheses along the way

None recorded in the commit.

## What would have found it faster

- **Time the binary's first output on a pty that never answers.**
  That is the measurement that found it (5.01 s before, 0.01 s
  after). It is cheap enough to keep as a check, but no test does it
  today: d7d1d28 added no test, and no test in `pkg/` or `cmd/`
  mentions the query (checked with grep on `main`, 2026-11-28).

  The only guard is that the vendored copy lacks `tea_init.go`
  (`git ls-tree v2.3.1 third_party/bubbletea/`); a bubbletea upgrade
  that drops the `replace` would bring the stall back silently.
- **List what runs before `main`.** For a program that must start on a
  serial console, the `init()` functions of its dependencies are part
  of its startup path, and the place a terminal query would hide.
