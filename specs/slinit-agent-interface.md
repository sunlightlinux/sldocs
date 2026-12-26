# slinit for programs that act on a system: what an agent reads, and how it may act

**Status:** proposed. Nothing here is implemented as a contract.

The surfaces under "Observation" exist in slinit
[v4.16.0](https://github.com/sunlightlinux/slinit/tree/v4.16.0), and
this document only says which of them an agent uses and on what
promise; everything under "Actuation" is a set of requirements for a
mechanism that does not exist. Drafted 2026-12-09 as step 1 of
[the AI plan](../plans/distribution-ai-on-the-running-system.md#order-of-work-and-why-that-order);
not reviewed by the maintainer.

> **Update 2026-12-10.** Gap O1 is closed in slinit v4.17.0, and
> `/status` no longer gives PIDs to every peer
> ([below](#update-2026-12-10-o1-and-the-metrics-pids-in-v4170)); the
> Observation table still describes v4.16.0.

> **Update 2026-12-24.** Re-read against slinit v4.23.1 (2026-12-20):
> nothing more of this specification has been implemented since
> v4.17.0. O2, O3 and the Actuation requirements are where they were;
> the evidence is [below](#update-2026-12-24-nothing-further-in-v4231).

> **Update 2026-12-26.** Re-read against slinit v4.24.1 (2026-12-26;
> v4.24.0 is of 2026-12-25): still nothing more of this specification
> has been implemented, and two things inside what principle 1 calls
> a promised surface changed. The evidence is
> [below](#update-2026-12-26-v4241).

## Scope

Covered: a program running on a Sunlight system, without root, that
watches the system's services through slinit and, when allowed, starts,
stops or restarts some of them. "Agent" below means such a program,
whether a language model drives it or not: the interface has to be safe
for the worst program that can use it, so it does not depend on how the
program decides.

Not covered:

- how an agent decides, which model it uses, or where that model runs
  (the AI plan, step 4);
- agents that maintain Sunlight's code or packages ([ai/](../ai/agents-practice.md));
- slinit-logind and slinit-hostnamed, which have their own D-Bus and
  Varlink interfaces and their own callers' checks;
- an agent running as root. It can do anything slinitctl can; no
  interface can limit it, so this document has nothing to say to it.

## The specification

### Principles

1. **Read only what slinit promises.** An agent parses only the surfaces
   [STABILITY.md](https://github.com/sunlightlinux/slinit/blob/v4.16.0/STABILITY.md#stable-surfaces)
   lists: the JSON of `slinitctl list --json`, `status --json` and
   `analyze security --json`; the `Key=Value` lines of `slinitctl show`;
   the metric names and `/status` fields of the metrics endpoint;
   `slinitctl`'s exit statuses. Never the text output meant for people,
   which may change in any release.
2. **Observe without privilege.** Every observation an agent needs must
   be available to a user that is not root. Where it is not today, that
   is a gap in slinit (below), not a reason to run the agent as root.
3. **Identity comes from the kernel, never from text.** Service names,
   descriptions, log lines and environment values can be chosen by other
   people: a service's author, and through `/dev/log`, which slinit
   serves by default, any local user
   ([slinit(8), `--syslog-socket`](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit.8.md)).
   An agent treats all of it as data. The only facts about *who* it may
   rely on are the ones the kernel supplies: a journal entry's sender
   uid and pid, a socket peer's credentials.
4. **A closed list, per caller.** What an agent may ask, and what it may
   change, is a list written down in advance; a command added to slinit
   later is not reachable through the agent's channel by default. This
   is the rule slinit already follows for its read-only socket, whose
   loop answers a fixed set of commands "so a command added to the main
   socket can never become reachable here by omission"
   ([pkg/control/rosocket.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/pkg/control/rosocket.go),
   lines 24-26).
5. **Every action leaves a record that names its caller.**

### Observation

| What the agent needs | Surface | Who can use it at v4.16.0 | Promise |
|---|---|---|---|
| Every service's state, and how each last stopped | `/run/slinit-ro.socket`, spoken to in the control protocol: `CmdListServices5` (name, state, target state, type, flags, how it last stopped; no PIDs) | any local user | the control protocol: STABILITY.md, Control protocol |
| The same, as JSON | `slinitctl list --json` | **root only**: a non-root `slinitctl` takes the read-only socket for `list` only when every argument is `--failed`, so `list --json` goes to the main socket and is refused ([cmd/slinitctl/main.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/cmd/slinitctl/main.go), lines 1586-1617) | JSON keys: STABILITY.md, Command line |
| One service's state and description | the read-only socket: `CmdFindService` (a loaded service, never a load), then `CmdServiceStatus5` and `CmdQueryDescription`; as text, `slinitctl --system status <name>` | any local user | the control protocol |
| The same, as JSON | `slinitctl status --json <name>` | **root only**: refused on the read-only socket with "status --json needs the manager's control socket, not its read-only one: run it as root" ([cmd/slinitctl/jsonout.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/cmd/slinitctl/jsonout.go), lines 141-142) | JSON keys |
| Whether the system is up | `slinitctl --system is-system-running` (without `--wait`) | any local user | exit status: STABILITY.md, Command line |
| Counters over time (restarts, start time, failures) | `--metrics-listen`: `/metrics`, and `/status` as JSON | whoever can reach the address; off unless the option is given. A unix socket is created mode 0666, and `/status` includes a service's `pid`, which the read-only socket withholds | metric names and `/status` fields: STABILITY.md, Metrics |
| Logs | `slinit-journalctl --output=json` | root and PID 1's own user only; the read-only socket serves no journal query ([slinit-journalctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-journalctl.8.md), line 501) | the journal files' JSONL fields (STABILITY.md, On-disk formats); the `--output=json` shape is not listed |
| Changes as they happen (a service stopped, pressure crossed a threshold) | the control socket's service events, as `slinit-monitor` uses them | root only (the control socket is mode 0600 and checks the peer's uid; [pkg/control/server.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/pkg/control/server.go), line 30; [connection.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/pkg/control/connection.go), lines 70-77) | the control protocol |

The read-only socket's commands are the closed list in
[pkg/control/rosocket.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/pkg/control/rosocket.go),
lines 26-47; anything else is refused and the connection closed, and
each connection is bounded in number and lifetime.

So, at v4.16.0, a non-root agent can poll states, in a stable form only
by speaking the binary control protocol to the read-only socket; can
read counters if the metrics endpoint is on; and cannot read logs or be
told of a change. A service that fails and is restarted between two
polls shows only as a higher `slinit_service_restarts_total`. **Three
gaps**, each a change in slinit, are part of this specification:

- **O1. JSON for a non-root reader.** `slinitctl list --json` and
  `status --json` are answered over the read-only socket, with the
  fields it already gives and nothing more (no `pid`). The data is
  there; only the routing in `slinitctl` and `status --json`'s refusal
  stand in the way. Without it an agent has to implement the binary
  protocol, which principle 1 allows but which is a larger surface to
  get right than a JSON document.
- **O2. Events for a non-root reader.** The read-only socket, or a
  sibling of it, forwards service state-change events (the ones
  `slinit-monitor` receives) and pressure events, with the same fields
  withheld as for `list`.
- **O3. Journal entries for a non-root reader, by rule.** A user is
  served the entries a stated rule allows, with every entry's
  kernel-supplied sender uid and pid included. Which rule is an open
  question. Log access is its own grant, separate from any grant to act
  (below): reading a service's logs and restarting it are different
  powers.

And one that is smaller: `slinit-monitor` names the pressure events
instead of printing `unknown(5)` to `unknown(7)`
([slinit-monitor(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-monitor.8.md),
line 50).

The metrics endpoint's `/status` gives PIDs to whoever can reach it,
including every local user when it is a unix socket. That is not a gap
this specification closes, but an operator who turns the endpoint on
for an agent should know it serves more than the read-only socket does.

#### Update 2026-12-10: O1 and the metrics PIDs in v4.17.0

The table and the paragraphs above describe v4.16.0 and are left as
written. In [v4.17.0](https://github.com/sunlightlinux/slinit/tree/v4.17.0),
released 2026-12-10, two of their statements no longer hold:

- **O1 is met.** A user's `slinitctl --system list --json` and
  `status --json <name>` go to the read-only socket
  ([cmd/slinitctl/main.go](https://github.com/sunlightlinux/slinit/blob/v4.17.0/cmd/slinitctl/main.go),
  line 1599) and are built from the replies it already gave, so its
  closed list of commands is unchanged. `list --json` has root's keys
  without `pid`; `status --json` has *name*, *description*, *state*,
  *slinit_state*, *target*, *type*, *stop_reason* and *reason*, for
  two services at most, and leaves out what that socket cannot give
  ([jsonout.go](https://github.com/sunlightlinux/slinit/blob/v4.17.0/cmd/slinitctl/jsonout.go), line 163;
  [main.go](https://github.com/sunlightlinux/slinit/blob/v4.17.0/cmd/slinitctl/main.go), line 8472;
  [slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.17.0/doc/man/slinitctl.8.md), lines 541 and 984).
  Container case 36 runs both as `nobody` against slinit as PID 1
  ([tests/container/cases/36-unprivileged-boot-time.sh](https://github.com/sunlightlinux/slinit/blob/v4.17.0/tests/container/cases/36-unprivileged-boot-time.sh),
  line 78); it passed on 2026-12-10 on the code of the release.
- **`/status` gives PIDs only to a unix-socket peer that is root or
  the manager's own user**, the peers the control socket takes; a TCP
  peer never gets them ([pkg/metrics/server.go](https://github.com/sunlightlinux/slinit/blob/v4.17.0/pkg/metrics/server.go),
  lines 169-185; [STABILITY.md](https://github.com/sunlightlinux/slinit/blob/v4.17.0/STABILITY.md), lines 170-172). The
  paragraph above about the metrics endpoint is therefore true of
  v4.16.0 and earlier only.

O2, O3 and every requirement under Actuation are unchanged: nothing in
v4.17.0 addresses them. The packages are on the Sunlight mirror as
`slinit-4.17.0_1`; no installed system is recorded as upgraded.

#### Update 2026-12-24: nothing further in v4.23.1

Checked in [v4.23.1](https://github.com/sunlightlinux/slinit/tree/v4.23.1),
released 2026-12-20, with `git show v4.23.1:<file>`:

- **The read-only socket's closed list is the same seven commands**
  as at v4.17.0: `CmdQueryVersion`, `CmdBootTime`, `CmdListServices`,
  `CmdListServices5`, `CmdFindService`, `CmdServiceStatus5` and
  `CmdQueryDescription`
  ([pkg/control/rosocket.go](https://github.com/sunlightlinux/slinit/blob/v4.23.1/pkg/control/rosocket.go),
  the comment at lines 26-46 and the `case` labels of its loop). The
  test of O1 is still there: container case 36 runs `list --json` as
  `nobody`
  ([line 80](https://github.com/sunlightlinux/slinit/blob/v4.23.1/tests/container/cases/36-unprivileged-boot-time.sh));
  the case was not run for this update.
- **O2 is not met.** No event command is on that list, and
  [slinit-monitor(8)](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/man/slinit-monitor.8.md),
  line 50, still prints the pressure events as `unknown(5)` to
  `unknown(7)`.
- **O3 is not met.**
  [slinit-journalctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.23.1/doc/man/slinit-journalctl.8.md),
  lines 651-652: "Only root and PID 1's own user are served journal
  queries on the control socket; the read-only socket serves none."
- **Actuation: no mechanism exists.** The control socket is still
  mode 0600 and takes root or the manager's own uid
  ([server.go](https://github.com/sunlightlinux/slinit/blob/v4.23.1/pkg/control/server.go), line 31;
  [connection.go](https://github.com/sunlightlinux/slinit/blob/v4.23.1/pkg/control/connection.go), lines 126-128).
  The two searches quoted under Actuation, run on `v4.23.1` in place
  of `v4.16.0`, give the same results: the first prints one line, the
  `polkit-agent-helper` template (now `doc/man/slinit.8.md` line 818),
  and the A9 search prints nothing.

The CHANGELOG entries after 4.17.0 that name the read-only socket are
in 4.18.0, with one in 4.22.0, and none adds a command: a panic
while answering a request on it no longer ends PID 1, its boot report
is built at most four times a second, and (4.22.0) it refuses file
descriptors sent to it (found with
`git show v4.23.1:CHANGELOG.md | grep -n -i -E 'read-only (control )?socket'`;
the list of commands itself was compared in `rosocket.go`).
slinit(8) at v4.23.1 still documents no D-Bus or Varlink interface of
PID 1 (`git show v4.23.1:doc/man/slinit.8.md | grep -i varlink` prints
nothing; `grep -n -i d-bus` gives line 24, what is out of scope, and
line 1385, a D-Bus call of slinit-logind's), so the reasoning under
"Deliberate divergences" stands.

#### Update 2026-12-26: v4.24.1

Checked in [v4.24.1](https://github.com/sunlightlinux/slinit/tree/v4.24.1)
with `git show v4.24.1:<file>`, the same checks as on 2026-12-24:

- **The read-only socket's list is the same seven commands**
  (`grep -c -E '^\s*case .*Cmd'` on
  [pkg/control/rosocket.go](https://github.com/sunlightlinux/slinit/blob/v4.24.1/pkg/control/rosocket.go) prints 7), and
  no CHANGELOG entry of 4.24.0 or 4.24.1 names the socket (the search
  above, limited to those two sections, prints nothing). Container
  case 36 is the same file at both tags; it was not run.
- **O2 and O3 are not met**, by the same two sentences: slinit-monitor(8)
  line 50 still prints `unknown(5)` to `unknown(7)`, and the
  slinit-journalctl(8) sentence is now at lines 678-679.
- **Actuation: no mechanism exists.** The `os.Chmod(path, 0600)` is
  now line 34 of server.go and the peer check lines 130-132 of
  connection.go. The first search still prints one line (the
  `polkit-agent-helper` template, `doc/man/slinit.8.md` line 863), the
  A9 search nothing, and slinit(8) still has no Varlink (`grep -i
  varlink` prints nothing; `d-bus` is at lines 24 and 1464).

What changed inside a promised surface:

- **Exit statuses of `slinitctl`.** v4.24.0 made it exit 1 in four
  cases where it exited 0 "with the work not done", and when its
  output is lost.
  [STABILITY.md, History](https://github.com/sunlightlinux/slinit/blob/v4.24.1/STABILITY.md#history) records it as an
  exception ("v4.24.0 changed exit statuses and three other things,
  in a minor") and lists the cases. A caller that read 0 as success
  in those cases was reading a wrong answer; one that compares exact
  statuses across versions sees a difference.
- **A subscriber that stops reading is disconnected.** CHANGELOG
  4.24.0: past 16 MiB of waiting events in all, a client holding more
  than 256 KiB of them is dropped. This is on the control socket, so
  it concerns O2 only once events are served to unprivileged peers.
- The control protocol is still version 7 with no new command or
  reply number; one reply (`reload-all`'s summary) gained a third
  count.

### Actuation

At v4.16.0 a program that is not root cannot change the system
manager's services at all: the control socket is mode 0600 and
checks its peer (the Observation table's last row), and no narrower
grant was found (`git grep -niE 'socket-(group|mode)|polkit|authoriz'
v4.16.0 -- doc/man/slinit.8.md doc/man/slinitctl.8.md` prints one
line, a socket-activation template named `polkit-agent-helper`). Any
mechanism proposed to give one must meet all of these:

- **A1. The grant is a file root writes** and the agent cannot: an
  identity, and for it a list of services and, per service, the verbs
  allowed, from `start` and `stop` only. Nothing else is grantable
  through this mechanism: not `enable`, `disable`, `pin` or `unpin`,
  editing or reloading a service file, `setenv`, `signal`, shutdown or
  reboot, which change what the system *is* rather than which of its
  services run.
- **A2. A request is checked as a whole, flags included.** Start and
  stop requests carry flags. `--pin`, which keeps a service in the
  state asked for, "persisted intent" included, and `--force`, which
  overrides `refuse-manual-stop` (and for which `slinitctl` sends an
  `unpin` first when the service is pinned started), are never
  grantable ([slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinitctl.8.md),
  lines 123-136). A request with a flag the grant does not allow is
  refused, not stripped.
- **A3. `restart` is not a third verb but both.** `slinitctl restart`
  is a stop then a start (slinitctl(8), lines 236-240), and starts a
  service that was stopped; a grant that allows `restart` allows
  `start` and `stop`. If a narrower restart (only if running) is
  wanted, the mechanism has to perform it itself, as one request.
- **A4. A grant names a resolved service, not a string.** The check is
  made on the service slinit resolves the name to: a `name@argument`
  instance is a different service from its template, and its argument
  is substituted into the template's commands, so a grant on
  `foo@bar` does not cover `foo@baz`, and a grant on a template covers
  no instance ([slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md),
  lines 85-86); an alias registered with `provides=` resolves to the
  service that provides it, and the grant is checked against that. The
  service must already be loaded or loadable from the system's service
  directories; the grant cannot name a path.
- **A5. Everything a granted service runs is root's.** The service file
  and every file it loads (`@include`, overlays and overrides, env
  files) and every executable it names are writable only by root;
  otherwise a `start` grant is a grant to run whatever the writer put
  there. The mechanism checks this at the time of the request, or the
  grant documents it as the operator's duty; which is an open question.
- **A6. Reach is slinit's, not the grant's, and is stated.** A start or
  stop reaches services the grant does not name: starting starts the
  service's dependencies; stopping stops every service with a hard
  dependency on it (slinitctl(8), `stop`, lines 215-219); and
  `part-of`, `conflicts`, `on-success`, `propagates-stop-to` and
  `stop-propagated-from` move other services, some declared in *their*
  files, not the granted one's
  ([slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md),
  lines 799, 813, 837, 889 and 911). A grant cannot be narrower than
  that reach. The mechanism either refuses a request whose reach
  includes a service outside the grant, or the grant's documentation
  says plainly that it grants the reach; which is an open question.
- **A7. A closed list of commands** reaches the mechanism, as on the
  read-only socket (principle 4): a command or flag not on it is
  refused, whatever a future slinit adds.
- **A8. Identity is the peer's credentials, read per request where they
  can change.** A uid is taken from the connection with `SO_PEERCRED`;
  a group grant needs the peer's supplementary groups, which
  `SO_PEERCRED` does not give (`SO_PEERGROUPS`). Credentials are those
  of whoever connected, so a connection handed to another process
  carries the first one's identity: the mechanism records that it
  trusts the connecting process, not the one that writes.
- **A9. Every request is journaled,** accepted or refused, with the
  peer's uid, pid and the pid's start time (a pid alone can be reused),
  the verb, the flags and the resolved service. At v4.16.0 the control
  socket records no caller for an action: a search of `pkg/control` and
  `pkg/service` for a log call naming the peer of a start or stop
  request finds none (`git grep -n -iE
  'logger\.(Info|Notice)\(.*(start|stop).*(request|control)' v4.16.0 --
  pkg/control pkg/service` prints nothing).
- **A10. Refusal is a reply, not silence,** and says that the grant
  refused it, so an agent can tell a missing grant from a failed
  service and does not retry blindly. It does not say whether the
  service exists: an identity that may not act on a service learns
  nothing more about it than the read-only socket already tells it.
- **A11. Requests are rate-limited per identity,** so an agent in a loop
  cannot stop and start a service hundreds of times a minute; slinit's
  own restart limits count the service's failures, not requests.
- **A12. Tested as a boundary.** For each verb, a test that a granted
  request succeeds and that an ungranted service, an ungranted verb, a
  forbidden flag and every command outside the closed list are refused,
  run as a non-root user against PID 1 (the functional or container
  suite, not a unit test).

The user's own instance (`user-manager@uid`, started by slinit-logind)
is out of reach of all this: a user already controls it fully through
its own socket, and an agent running as that user does too.

## Deliberate divergences

The closest model is systemd's: an unprivileged program asks systemd
over D-Bus, and polkit decides per action
(`org.freedesktop.systemd1.manage-units`), with rules that can name a
unit and a verb.

This specification does not require polkit and does not require D-Bus,
because slinit's PID 1 has neither (no D-Bus or Varlink interface of
PID 1 is documented in its manual pages at v4.16.0; the
`org.freedesktop.systemd1` name that slinit-logind registers is a
compatibility stub for per-user activation, not a path to the system's
services,
[slinit-logind(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-logind.8.md),
lines 35 and 53).

systemd uses one action for all of it and passes the unit and the verb
to the rules as details; a polkit-based candidate below would do the
same. What is fixed is A1-A12, whichever mechanism meets them.

## Open questions

- **Which mechanism.** *Responsibility, not only implementation.*
  Candidates: a second restricted socket beside `/run/slinit-ro.socket`
  with the grant file, answered by its own loop as that socket is; a
  polkit action, with the service and verb as details as systemd does,
  checked by a small broker that holds the control socket; a broker
  service with its own socket and no change to PID 1. The first puts
  the security boundary in PID 1's code; the second and third keep it
  out of PID 1 but add a privileged program that has to be right. Who
  maintains and audits that boundary is the decision.
- **Which journal rule (O3).** Entries of granted services only; or also
  entries the reader sent; or per-uid as systemd-journald does for a
  user's own journal. *Responsibility:* it decides what one user may
  read about another's services.
- **Whether root's actions are journaled with their caller too (A9).**
  It would make the agent's record comparable with a human's.
- **Checked or documented (A5, A6).** Whether the mechanism checks file
  ownership and a request's reach at request time, or the grant's
  documentation makes them the operator's duty. Checking is safer and
  costs a walk of the files and the dependency graph per request.
- **Whether this belongs in slinit at all** before an agent exists to
  use it: the AI plan's step 5 (an agent that only observes) needs only
  O1 to O3.
