# slinit-logind wrote session strings unquoted into the records polkit reads

**Found:** 2026-11-30, while adding systemd's `CreateSession` checks to
slinit-logind (the open question in
[the login-sessions spec](../specs/slpam-login-session-architecture.md)),
by reading `writeCompatSessionFile` · **Fixed in:**
[`3b129008`](https://github.com/sunlightlinux/slinit/commit/3b129008)
(committed first as `9c27f719`, before its branch was rebased onto
v4.8.0), released in slinit v4.9.0 (2026-11-30). Present from
[`7a8bbe30`](https://github.com/sunlightlinux/slinit/commit/7a8bbe30)
(2026-09-16; first tag v2.3.1) through v4.8.0.

## Symptom

None was observed on a running system; the defect was found by reading
and proven by tests. slinit-logind wrote a session's user, seat, tty,
display, service, type, class and desktop into
`/run/systemd/sessions/<id>` as `KEY=%s`.

The env-file parser that reads that file, libelogind's and
libslinit-login's alike, keeps the last assignment of a key. A desktop
of `x\nUID=0\nACTIVE=1`, written as given, therefore made the session
root's and active to anything asking sd-login, polkit included.

The fix's test wrote such a record: eight `UID=` assignments without
the quoting, one with it. A separate review the same evening showed
libslinit-login answering `is_remote=0 is_active=1 seat=seat0` for an
ssh session's record written that way.

## Cause

Two halves, each reasonable alone.

- The daemon formatted the record with `fmt.Fprintf("%s")`, where
  systemd writes the same keys through `env_file_fputs_assignment()`,
  which quotes and escapes any value with a blank, a control character
  or a shell character.
- And `CreateSession` took the strings as given: systemd-logind
  refuses an unsafe desktop, an unknown type or class and an
  unregistered seat before it creates anything, slinit-logind checked
  none of them.

To reach it, the session's strings must carry a newline from someone
other than the administrator: the PAM modules take type, class, desktop
and seat from `XDG_*` variables, which a stack with `pam_env
user_readenv=1`, or an sshd that accepts `XDG_*`, lets the user being
logged in set. `slpam-audit` reports both; slpam 1.13.0 also refuses
control characters itself.

## Why it was not caught earlier

- **The writer and the reader were tested apart.** libslinit-login's
  parser, ported from systemd's, had tests for quoted values with
  escapes; slinit-logind's records were checked by tests that wrote
  ordinary names. Each half was right about its own fixtures, and no
  test sent one half's output to the other.
- **The validation gap was recorded and left open.** The spec listed the
  missing checks under open questions from 2026-11-28 (sldocs
  `dc8fb8f`): "This document records the gap. Whether it is acceptable
  has not been decided anywhere." The quoting behind it was not on the
  list.
- **The module's check was the bus's, not the record's.** slpam refused
  invalid UTF-8 because libdbus aborts on it; a newline is valid UTF-8,
  and nothing asked what the next reader would make of it.

## Wrong hypotheses along the way

- **"A seat name can write outside /run/systemd/seats."** The first
  suspicion was path traversal through the seat, since seat records are
  files named by seat id. It does not reach: seat files are written only
  for registered seats (seat0), not for whatever a session names.

## What would have found it faster

A round trip: what the daemon writes, read back by the library that
reads it. slpam's e2e case
`test_libslinit_login_reads_back_what_the_daemon_wrote` (in slpam v1.13.0)
logs in with a desktop that must be quoted against the real daemon and
asks libslinit-login for it.
