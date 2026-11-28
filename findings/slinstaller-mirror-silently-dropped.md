# The Sunlight mirror could vanish from an install without a word

**Found:** 2026-11-15 on an installed system (dbus would not start);
the two later holes on 2026-11-27, by reviewing the base-install path
against xbps's source · **Fixed in:** v2.1.0
([8b2a18f](https://github.com/sunlightlinux/slinstaller/commit/8b2a18fafdea448451cc9722976fb1bcd5986724)),
completed in v2.2.0
([619efb9](https://github.com/sunlightlinux/slinstaller/commit/619efb964a2c74a07f7bd7aaca4727cf9cba014e),
[010f697](https://github.com/sunlightlinux/slinstaller/commit/010f69725132e622f037b417bc764bf30cc0f27c))

## Symptom

On a fresh install, `dbus` and `slinit-logind` started on the first
boot and failed after the system was updated. Running dbus's service
command by hand showed `dbus-daemon` refusing to load
`libdbus-1.so.3`: a private symbol version was missing. The system had
`dbus` 1.16.2 (Sunlight's) and `dbus-libs` 1.16.4 (Void's). dbus's
private symbols are versioned per release, so the two must match
exactly. The versions are recorded in 8b2a18f's message.

## Cause

One cause: **the installed system's package sources were never
guaranteed to include the Sunlight mirror**, and xbps reports nothing
when the mirror is missing. It showed up in three places, fixed in
turn:

1. **Before v2.1.0: nothing recorded.** From
   [764e78d](https://github.com/sunlightlinux/slinstaller/commit/764e78d44f8ba33f1cf5d9d36830a28d656b20a5)
   (after v2.0.0; author date 2026-11-14) the mirror was passed to the
   install as `-R` and its key seeded, but no `/etc/xbps.d` entry was
   left behind; v2.0.0 itself did not layer the mirror (764e78d's
   message: "The installer took one remote repository (--repo, default
   Void)"). The installed system's only repository was Void's, so the
   first `xbps-install -Su` produced the skew above. Fixed before any
   release carried the layering, by `writeTargetRepos` (8b2a18f, first
   in v2.1.0).
2. **v2.1.x: recorded too late.** With `system-upgrade: true`, the
   upgrade ran the target's own `xbps-install`, which reads only the
   target's xbps.d, *before* `10-sunlight.conf` was written. The
   upgrade therefore resolved everything against Void alone, the very
   skew the file was added to prevent. Fixed in v2.2.0 (619efb9).
3. **v2.1.x: silently dropped.** xbps drops a repository it cannot
   sync, and the transaction still succeeds. Only the main `--repo`
   was checked for reachability. With the mirror down or blocked, the
   install "succeeded"
   with dbus and everything else from Void. Fixed in v2.2.0 (010f697):
   every mirror is checked before the wipe, and the default URL moved
   from http (which answered with a 301 redirect) to https.

## Why it was not caught earlier

- **xbps fails open.** An unreachable repository is a warning at most,
  not an error, so the install's exit status was clean. Nothing failed
  until a later update on the installed system, after the installer
  was out of the picture.
- **The unit tests record commands; they never run xbps.** A test can
  check that `-R <mirror>` is on the command line. It cannot see that
  xbps then ignored it, or which repository a package came from. The
  namespace end-to-end test uses stand-in tools for the same reason.
- **The defect needs time and a second source.** At install time the
  mirror and Void agreed on dbus. The skew appeared only once Void
  moved ahead of the Sunlight fork, and only on a system that was then
  updated. Fresh installs that were booted and looked at, which is
  what install testing does, were healthy.
- **`system-upgrade` is off by default.** Hole 2 needs a config that
  turns it on, and none of the demo configs does.
- **The first fix was believed complete.** 8b2a18f closed the visible
  case; the ordering and reachability holes were found twelve days later
  by a review that read xbps's source rather than the installer's
  tests.

## Wrong hypotheses along the way

- **"A higher Void version wins anyway."** 8b2a18f's message, and the
  code comments, said the mirror "does not stop a higher Void version
  from winning". Reading xbps's source (`lib/rpool.c`, `lib/conf.c`)
  showed the opposite: without `bestmatching=true` the first repository
  that has a package supplies it, and `/etc/xbps.d` is read first. The
  mirror therefore *pins* every package it carries, Void's security
  updates included. Corrected in
  [535a7d7](https://github.com/sunlightlinux/slinstaller/commit/535a7d7ef95fceaf9f4b75b8f4c02408deda2ccb)
  (v2.2.0), with no behaviour change. The trade-off is now an open
  question in the
  [spec](../specs/slinstaller-install-pipeline.md#open-questions).

## What would have found it faster

- **Ask the installed system where its packages came from**
  (`xbps-query -L`, `xbps-query -p repository <pkg>`) as part of any
  install check, not only whether it boots.
- **A test that fails when the reachability guard is removed.** There
  is none. Measured 2026-11-28: with the mirror loop in
  `cmd/slinstaller/main.go` disabled, `go test ./cmd/slinstaller/`
  still passes (details in the
  [requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md#how-it-is-verified)).
  The ordering fix does have one: `TestSystemUpgradeSeesTheMirror`.
- **Reading the tool's source when the tool's behaviour is the
  question.** Both the silent drop and first-match precedence were
  settled from xbps's code within one review. The installer's own
  tests could never have settled them.
