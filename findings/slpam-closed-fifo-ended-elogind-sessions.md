# pam_slinit.so closed the session FIFO, so elogind ended every session at once

**Found:** 2026-11-27, during the work that added elogind to slpam's
real-daemon test suite · **Fixed in:**
[`6f5a367`](https://github.com/sunlightlinux/slpam/commit/6f5a3671ca70b48990e079b156c2011db3b87a04)
and
[`6ffb121`](https://github.com/sunlightlinux/slpam/commit/6ffb121c4852664788508bc2a4d4849d6ceb64ac),
released in slpam v1.11.0 (2026-11-28). Present in v1.10.0 through
v1.10.3.

## Symptom

Login completes, but a session the module opened is gone before the
login shell has started. This happens on a system where elogind, not
slinit-logind, owns `org.freedesktop.login1`, a state that
[MIGRATING.md](https://github.com/sunlightlinux/slpam/blob/v1.11.0/docs/MIGRATING.md#before-you-start)
warns about because a half-migrated system can be in it.

The bug was not reported from a running system. The case that shows it
was added in
[`dc594b2`](https://github.com/sunlightlinux/slpam/commit/dc594b2ed1d547746e7355a0519f2191e1f159b9):
the session must still be listed while the login is open (`pamapp
--pause`). Its commit message records that against elogind 252 the
case passes with the fix, and the session is gone without it.

## Cause

`CreateSession` returns a file descriptor. In slpam v1.10.x the module
closed it at once, whatever it was
([v1.10.3 `src/pam_slinit.c`](https://github.com/sunlightlinux/slpam/blob/v1.10.3/src/pam_slinit.c#L638-L644)).
That is correct for slinit-logind 3.16.0 and later and for systemd v258
and later, which return a placeholder and end a session when its leader
exits. It is wrong for any logind older than v258, elogind included.
There the descriptor is a FIFO, and the session ends when it is closed.
The module answers to whichever daemon owns the bus name, not to
slinit-logind in particular.

The fix keeps a FIFO, and only a FIFO, until `pam_sm_close_session`. It
is duplicated above stdio, close-on-exec, and not cleaned up at
`pam_end`, so that an application ending the handle in a child does not
end the session. The FIFO is closed after `ReleaseSession`, and also
when the release cannot reach the bus, since closing it is what ends
the session for an old logind. A placeholder is closed as before.
`6ffb121`, from a review of the first fix, closes the FIFO for a session
the daemon reported as `existing`, and when a second open on the same
handle stores a new one.

## Why it was not caught earlier

- **The decision was reasoned about only against the daemon it was
  written for.** slpam's first `TODO.md` (at
  [`fbd45be`](https://github.com/sunlightlinux/slpam/blob/fbd45bedd4ed28f9f6d9f2e7b4a74b841b76eaf7/TODO.md))
  framed the FIFO question entirely as slinit-logind's. Its preferred
  option was for slinit-logind to start watching the FIFO. When
  slinit-logind 3.16.0 adopted the v258 placeholder instead,
  [`c199141`](https://github.com/sunlightlinux/slpam/commit/c199141e0308693b19a6b3d15636da7297484b0c)
  declared the question closed ("the module closes whatever fd it
  gets"). That was true of both daemons it had in mind. elogind was the
  daemon that real systems would run during migration, and it was not
  considered.
- **The mock returned a FIFO and never watched it.**
  `tests/e2e/mock_login1.py` handed out `os.pipe()`, which is a FIFO
  ([v1.10.3](https://github.com/sunlightlinux/slpam/blob/v1.10.3/tests/e2e/mock_login1.py#L43)).
  So for one release the suite gave the module an old logind's answer,
  without an old logind's behaviour. The fix's commit message says so:
  "the suite had been testing the old daemon's answer all along". The
  mock now returns an eventfd, as slinit-logind does, and has a "fifo"
  mode that reports at `ReleaseSession` whether the module still holds
  the descriptor.
- **The only real daemon tested was slinit-logind**, which cannot show
  the defect because it no longer cares about the descriptor.

## Wrong hypotheses along the way

- **"The FIFO question is closed"** (`c199141`, and README's lifetime
  section at v1.10.x: "The module closes it at once"). This was the
  belief that the descriptor is irrelevant since v258. It is irrelevant
  to a v258 daemon, but the module's caller decides which daemon it
  meets. Testing against elogind disproved it.
- **systemd made the same mistake.** `pam_systemd` in v258 stopped
  keeping the FIFO and had to start again in
  [`49f7149947`](https://github.com/systemd/systemd/commit/49f7149947e963a94d15c51e4505d2ddd24b872d)
  ("fix regression introduced in v258 by preserving the FIFO fd"). Their
  reason was the same in a different form: logind is not restarted
  during an upgrade, so a new PAM module meets an old daemon. The
  upstream fix had already shipped (first tag containing it in
  systemd's tree: v260-rc1) when slpam made the same decision. Reading
  upstream's later history, not only the version being matched, would
  have caught it.

## What would have found it faster

- **A real-daemon test against the other daemon.** slpam's CI now runs
  the real-daemon cases against Alpine's elogind 252 as well as against
  slinit-logind (`.github/workflows/tests.yml`, job `elogind`). That
  run, on its first pass, also found that elogind refuses any
  properties array.
- **A mock that answers like the current daemon, with a mode for the
  old one.** The old mock pinned the wrong behaviour while looking like
  coverage.
- Both new e2e cases fail against the module without the fix: the FIFO
  is not kept, or it is kept and never closed.
