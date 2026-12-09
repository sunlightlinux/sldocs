# AI on the running system: models as services, and an init system an agent can read and drive

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.
Not met: no model runs as a service on a Sunlight system, and no agent
reads or drives one. The pieces below exist; the contract between them
does not.

AI is one of the workloads named in [the workloads plan](distribution-workloads.md),
which also holds what it shares with the others.
Three things are easy to confuse, and this plan is only the third:

- **Agents that maintain the code**: how Claude and other agents are
  used on the Sunlight repositories. That is [ai/](../ai/agents-practice.md).
- **GPU compute for models**: drivers, runtimes, frameworks. That is the
  [machine-learning plan](distribution-machine-learning-gpu-compute.md).
- **AI on a running Sunlight system**: a model served as a service, and
  a program (an agent) that observes the system and acts on it through
  slinit. That is this plan.

The second half rests on a property of Sunlight that most distributions
do not have: its init system, its login manager and its installer are
its own, so the surface an agent would use can be designed for that use
instead of scraped from tools written for people. The idea is recorded
in the maintainer's working notes of 2026-11-14 *(working notes)*; this
plan is its first public form.

## Goal

When this plan is done:

1. **A model is a service.** A speech-to-text or a language model runs
   as a slinit service on an installed system, from packages on the
   Sunlight mirror, with its devices, memory and CPU bounded by the
   service's settings, and its latency on a fixed input recorded under
   `config/`.
2. **An agent can observe without privilege.** Every fact an agent
   needs to judge a system's state (services and their states, why one
   stopped, pressure, boot time, the journal) is available in a
   machine-readable form whose stability is written down, to a user
   that is not root.
3. **An agent acts only through a scoped grant, and leaves a record.**
   An agent can be allowed to start, stop or restart named services and
   nothing else, without being root, and every action it takes is in the
   journal with its identity.

### What exists towards it today

slinit at [v4.16.0](https://github.com/sunlightlinux/slinit/tree/v4.16.0);
packages at slpkgs `next`
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs),
with the repository each installs from in
[the workloads plan's table](distribution-workloads.md#packages-template-mirror-or-void).

| Area | State on 2026-12-09 | Evidence |
|---|---|---|
| Models as packages | `whisper.cpp` 1.9.6 is built with its HTTP server (`-DWHISPER_BUILD_SERVER=ON`) on the system `ggml` 1.2.0, whose only GPU backend is Vulkan. Neither is on the Sunlight mirror; both are on Void's. No model file is packaged (the package's README points to a download). `llama.cpp`, `ollama`, `onnxruntime` have no template. No slinit service runs a model | [whisper.cpp/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/whisper.cpp/template), [README.voidlinux](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/whisper.cpp/files/README.voidlinux) |
| Bounding a service | Memory, CPU, device and pressure controls per service: [the workloads plan's table](distribution-workloads.md#slinit-the-resource-controls-every-workload-uses) | slinit-service(5) |
| Observing without root | `/run/slinit-ro.socket` (since 4.12.0): any local user may connect; it answers the boot-time report and, since 4.14.0, the service list, `is-system-running` and a loaded service's state: names, states, types and how each service last stopped, no PIDs, no command line, environment, log or file | [slinit(8), FILES](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit.8.md#files) |
| Machine-readable state | `slinitctl list --json` and `status --json` (since 4.15.0), one object per service; the keys are a stable surface (not removed or renamed, new ones may appear). The metrics endpoint's `/status` serves JSON as well, with the fields of `/metrics`, not those of `list --json` | [slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinitctl.8.md), [STABILITY.md, Command line and Metrics](https://github.com/sunlightlinux/slinit/blob/v4.16.0/STABILITY.md#command-line) |
| Metrics | `--metrics-listen` serves Prometheus metrics (boot time, services by state, per service up, last start failed, start duration, restarts); empty by default, so off unless configured. A unix socket is created mode 0666 | [slinit(8), `--metrics-listen`](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit.8.md) |
| Events | `slinit-monitor` subscribes to a service's push notifications and runs a command on each; it connects to the control socket, so for the system manager it runs as root. Pressure events (`memory-pressure-watch` and the CPU and I/O ones) are emitted, and `slinit-monitor` prints them as `unknown(5)`, `unknown(6)`, `unknown(7)`: it does not name them yet | [slinit-monitor(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-monitor.8.md), [slinit-service(5), pressure](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md) |
| Journal | `slinit-journalctl --output=json` (and `json-pretty`). Only root and PID 1's own user are served journal queries; the read-only socket serves none. STABILITY.md's promise (JSONL fields added, never removed or retyped) is about the journal files on disk, not this output | [slinit-journalctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-journalctl.8.md), [STABILITY.md, On-disk formats](https://github.com/sunlightlinux/slinit/blob/v4.16.0/STABILITY.md#on-disk-formats) |
| Acting | The control socket `/run/slinit.socket` is root's alone ([slinitctl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinitctl.8.md) on `boot-time`); the protocol is version 7 (`CPVersion`, [pkg/control/protocol.go](https://github.com/sunlightlinux/slinit/blob/v4.16.0/pkg/control/protocol.go), line 66) and a stable surface. No way to grant a non-root program control of some services only was found: a search of slinit(8) and slinitctl(8) for a control-socket group, mode or polkit action finds none. slinit-logind's `org.freedesktop.systemd1` is a compatibility stub for per-user activation, not a way to drive system services | `git grep -niE 'socket-(group\|mode)\|polkit\|authoriz' v4.16.0 -- doc/man/slinit.8.md doc/man/slinitctl.8.md` prints one line, slinit.8.md:748, a socket-activation template named `polkit-agent-helper`; [slinit-logind(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-logind.8.md), lines 35 and 53 |
| Varlink | slinit-logind answers Varlink (since 4.11.0); no Varlink interface of PID 1 is documented in slinit's manual pages | [slinit-logind(8), VARLINK INTERFACE](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-logind.8.md) |
| Models used today | Only in slinit's CI, three workflows (failure triage, a CHANGELOG check at release, a weekly upstream watch), each sending text to the API and getting text back: the release check through the `ask-claude` action, the other two with their own `curl`. That is maintenance, described under [ai/](../ai/agents-practice.md) | [.github/actions/ask-claude](https://github.com/sunlightlinux/slinit/tree/v4.16.0/.github/actions/ask-claude); [ci-triage.yml](https://github.com/sunlightlinux/slinit/blob/v4.16.0/.github/workflows/ci-triage.yml) line 220, [upstream-watch.yml](https://github.com/sunlightlinux/slinit/blob/v4.16.0/.github/workflows/upstream-watch.yml) line 262 |

So a non-root program can see the service list and states, through
the read-only socket, in a stable form only if it speaks the binary
control protocol (`list --json` and `status --json` are root's), and
the metrics if they are switched on; it cannot read the journal or
follow events. The details, and the gaps, are in
[the agent interface spec](../specs/slinit-agent-interface.md#observation). A model can be packaged but
is not a service. Acting is all-or-nothing (root or nothing).

## Order of work, and why that order

1. **Write the agent contract as a spec** (`specs/`, status *proposed*;
   drafted as [slinit for programs that act on a system](../specs/slinit-agent-interface.md)):
   which of the surfaces above an agent reads, what each promises
   (linking STABILITY.md rather than restating it), what an agent must
   never be given (the read-write control socket as a whole, the
   environment and command lines that the read-only socket withholds on
   purpose), and how an action is attributed. First, because steps 2-5
   are each a piece of it, and a piece built before the whole is
   designed gets designed by accident.
2. **Close the observation gaps** the table shows: a way for a
   non-root reader to get the journal and the events it is allowed to
   see (today only root and PID 1's user can); `slinit-monitor` names
   the pressure events; one documented way to follow every service's
   events, not one subscription per service. Small, in slinit,
   and useful to people as well as agents.
3. **Scoped actuation**, as a security design before any code: a
   non-root identity allowed `start`, `stop`, `restart` on a named set of
   services and nothing else, with the threat model written down (an
   agent's input includes log lines, and any local user can write to
   the journal through `/dev/log`, which slinit serves by default). Candidates to compare: a second socket with a
   per-service allow list, a polkit action per verb, a broker service.
   Before step 5, because acting with root is the default this plan
   exists to avoid.
4. **A model as a service**: `whisper.cpp`'s server as a slinit service,
   on the Sunlight mirror, with `device-policy = closed` and only the
   render node allowed for Vulkan, a memory limit and a pressure watch;
   its latency on a fixed clip recorded on CPU and on Vulkan. Independent
   of steps 1-3, and the smallest end-to-end proof that the service
   controls fit a model. A language model (a `llama.cpp` template) comes
   after, by the same pattern.
5. **A first agent that only observes**: it reads the contract's
   surfaces and writes what it would do, to a human; it never acts.
   Run on a test machine for long enough to see what it gets wrong.
6. **Acting agents**, only through step 3's grant, with each action
   journaled under the agent's identity, and only for actions step 5
   showed it judges well.

## What is deliberately not in scope

- **Training and GPU stacks**: the machine-learning plan.
- **Agents that maintain the code or the packages**: [ai/](../ai/agents-practice.md)
  and the projects' own CI.
- **Shipping a model, or a remote model API, by default.** An installed
  system runs no model and calls no service unless its owner sets one
  up; this plan makes that possible, not the default.
- **An agent with root.** Every step is designed so that it is never
  needed; a design that needs it is a failed design for this plan.

## Known risks

- **Prompt injection through the system's own data.** Service names,
  log lines and environment values can be chosen by whoever controls a
  service, and any local user can put a line in the journal through
  `/dev/log` ([slinit(8), `--syslog-socket`](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit.8.md)).
  An agent that reads them and acts can be steered by them. The
  contract (step 1) has to treat what an agent reads as data: trust the
  sender's uid and pid, which the kernel supplies, never the text. That
  the CI workflows give their model no tools is no precedent here: it
  stops output from acting, which an acting agent by definition does.
- **A stable surface is a promise.** Each surface an agent relies on
  binds slinit's future versions (STABILITY.md); the contract should use
  the stable surfaces that exist and add few.
- **Model licences and sizes.** Model weights have their own licences
  and are gigabytes; packaging them is a separate decision from
  packaging the runtime.
- **One maintainer.** Steps 1-3 are design and security work in slinit,
  which competes with the 4.x line's own work; step 4 does not, and can
  go first if the others wait.
