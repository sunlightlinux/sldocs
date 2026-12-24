# slinit-logind leaked one session cgroup per logout: the rmdir ran from inside the session

**Found:** 2026-11-28, by slpam's end-to-end test suite against a real
slinit-logind · **Fixed in:**
[`094d99a`](https://github.com/sunlightlinux/slinit/commit/094d99a5b6d7b7ffcb573a4597cdbbc0004daa44),
released in v4.0.6 (2026-11-28). The same change is on `main` as
[`0bc90bb`](https://github.com/sunlightlinux/slinit/commit/0bc90bb060f8cb9e33c665868b2e5e0ad433e054),
which is after v4.1.0 and was not yet in a 4.1.x tag when this was
written.

> **Update 2026-12-01.** It is in v4.1.1, tagged 2026-11-28.

This document covers the slinit-logind daemon. The PAM module's side
of the same test belongs to slpam.

## Symptom

Every logout through `ReleaseSession`, and every `TerminateSession`,
left the session's cgroup `/sys/fs/cgroup/c<N>` behind, empty, for the
life of the machine. Only sessions ended by their leader's exit were
cleaned up. Present through v4.0.5 on the LTS line, and in v4.1.0
(the fix reached `main` after that tag); slinit-logind's code was the
same on both lines.

## Cause

`ReleaseSession` is called from inside the session: pam_slinit.so and
pam_elogind.so call it from the session's leader at logout. The
leader is still in the scope at that moment, so the scope's `rmdir`
failed with EBUSY. The code at v4.0.5 was

    _ = os.Remove(rec.Scope) // rmdir; EBUSY tolerated

and the comment above it said the scope would be left "for the
reaper". There was no reaper. `TerminateSession` leaked the same way:
its SIGKILL through `cgroup.kill` landed after the `rmdir`.

### The fix

The fix (`cmd/slinit-logind/scopereaper.go`) watches a scope that could
not be removed through its `cgroup.events` (inotify `IN_MODIFY`, which
the kernel raises when the scope empties) and removes it then, child
cgroups first, as systemd's `cg_trim` does. A start-up sweep removes
the scopes of sessions that no longer exist. Only paths of the form
`<cgroup root>/<valid session id>` are accepted: a session record
naming a slice would otherwise have had every empty cgroup below it
removed.

## Why it was not caught earlier

- **The error was discarded and the comment promised a mechanism that
  did not exist.** `_ = os.Remove(...)` with "EBUSY tolerated" reads as
  a considered decision. A reader trusts the comment; nothing checked
  it.
- **No test exercised scope removal.** slinit-logind's cgroup tests at
  v4.0.5 cover parsing `/proc/<pid>/cgroup` to find a session, not
  creating or removing a scope on a real cgroupfs, where a populated
  directory refuses `rmdir`.
- **The leak is silent and cheap.** An empty cgroup costs little, logs
  nothing, and breaks nothing a desktop user would notice. Only a test
  that counts cgroups after logouts sees it.
- **slinit's own suites do not drive a PAM login.** The path needs a
  PAM session opened and closed against the running daemon; slpam's
  end-to-end suite is the first thing that did that repeatedly.

## Wrong hypotheses along the way

None recorded. The failing assertion (`test_the_session_cgroup_is_removed_after_logout`
in slpam) named the leak directly, and the missing reaper was visible
in the code once looked for.

## What would have found it faster

- A cross-repository end-to-end test. slpam's
  [`tests/e2e/run.py`](https://github.com/sunlightlinux/slpam/blob/47931da8645524ca76c7e6d3ad9a9e98bfd666f4/tests/e2e/run.py)
  runs the real daemon; it first carried the test as an expected
  failure, and since
  [slpam `47931da`](https://github.com/sunlightlinux/slpam/commit/47931da8645524ca76c7e6d3ad9a9e98bfd666f4)
  (in slpam v1.11.0) it tests against slinit-logind v4.0.6 and fails on
  v4.0.5.
- In slinit,
  [`cmd/slinit-logind/scopereaper_test.go`](https://github.com/sunlightlinux/slinit/blob/v4.0.6/cmd/slinit-logind/scopereaper_test.go)
  covers removal once emptied, a scope that stays populated, one that
  empties before the watch is armed, the start-up sweep, and the path
  check. The commit reports the change verified in a privileged
  container on a real cgroupfs (after three `ReleaseSession` logouts no
  scope remains; before the fix, all three did) — not re-run for this
  document.
- A habit: a comment that names a mechanism ("the reaper", "the
  watcher") is a claim worth one grep.
