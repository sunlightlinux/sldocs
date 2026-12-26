# AI on the running system: models as services, and an init system an agent can read and drive

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.
Not met: no model runs as a service on a Sunlight system, and no agent
reads or drives one. The pieces below exist; the contract between them
does not.

AI is one of the workloads named in
[the workloads plan](distribution-workloads.md), which also holds what
it shares with the others. Three things are easy to confuse, and this
plan is only the third:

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
| Observing and acting through slinit | What a program without root can read (service states over the read-only socket, metrics if enabled; not the journal, not events, not `--json`; **Update 2026-12-10.** `--json` too since v4.17.0, [per the spec](../specs/slinit-agent-interface.md#update-2026-12-10-o1-and-the-metrics-pids-in-v4170)), what is root's alone (the control socket, so every action), and the promise each surface carries: [the agent interface spec, Observation and Actuation](../specs/slinit-agent-interface.md#observation), which holds these facts with their evidence | slinit v4.16.0, as cited there |
| Models used today | Only in slinit's CI, three workflows (failure triage, a CHANGELOG check at release, a weekly upstream watch), each sending text to the API and getting text back: the release check through the `ask-claude` action, the other two with their own `curl`. That is maintenance, described under [ai/](../ai/agents-practice.md) | [.github/actions/ask-claude](https://github.com/sunlightlinux/slinit/tree/v4.16.0/.github/actions/ask-claude); [ci-triage.yml](https://github.com/sunlightlinux/slinit/blob/v4.16.0/.github/workflows/ci-triage.yml) line 220, [upstream-watch.yml](https://github.com/sunlightlinux/slinit/blob/v4.16.0/.github/workflows/upstream-watch.yml) line 262 |

> **Update 2026-12-24.** Read again against slpkgs `next` at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> the Sunlight mirror (how, in
> [the workloads plan's note of this date](distribution-workloads.md#packages-template-mirror-or-void))
> and slinit v4.23.1. One row moved:
>
> - **Models as packages.** `whisper.cpp` 1.9.6_1 and `ggml` are on the
>   Sunlight mirror now, and `ggml` is 1.3.0 in its template and on the
>   mirror. The rest of the row holds: `whisper.cpp` is still built
>   with `-DWHISPER_BUILD_SERVER=ON` (template line 6) on a `ggml`
>   whose only GPU option is `-DGGML_VULKAN=ON`; its `files/` holds
>   only `README.voidlinux`, so there is still no service and no
>   model; `llama.cpp`, `ollama` and `onnxruntime` still have no
>   template.
>
> Checked and unchanged: at v4.23.1 the same three workflows call the
> API (`ci-triage.yml`, now at line 239, `upstream-watch.yml` at line
> 262, and the release check through `.github/actions/ask-claude`).
> The row on observing and acting is the agent interface spec's, and
> was not re-derived here; slinit's CHANGELOG sections 4.17.0 to
> 4.23.1 were searched by keyword (`non-root`, `unprivileged`, `grant`,
> `read-only socket`, `events`) for a scoped grant or a non-root reader
> of the journal or of events, and none was found.

> **Update 2026-12-26.** Run again at slinit v4.24.1: the control
> protocol has no new command, the read-only socket serves the same
> seven, and no entry of CHANGELOG 4.24.0 or 4.24.1 adds a scoped
> grant or a reader of the journal or of events for a peer that is
> not root ([the agent interface, update of this date](../specs/slinit-agent-interface.md#update-2026-12-26-v4241)).
> No model runtime was packaged (`llama*`, `ollama`, `onnx*`: no
> template on `next` at `dcb005b`).

So observation without root is partial, acting is root or nothing, and
a model can be packaged but is not a service.

## Order of work, and why that order

1. **Write the agent contract as a spec** (`specs/`, status *proposed*;
   drafted as [slinit for programs that act on a system](../specs/slinit-agent-interface.md)):
   which of the surfaces above an agent reads, what each promises
   (linking STABILITY.md rather than restating it), what an agent must
   never be given (the read-write control socket as a whole, the
   environment and command lines that the read-only socket withholds on
   purpose), and how an action is attributed.

   First, because steps 2-5
   are each a piece of it, and a piece built before the whole is
   designed gets designed by accident.
2. **Close the observation gaps**, O1-O3 in
   [the spec](../specs/slinit-agent-interface.md#observation): JSON,
   events and journal entries for a reader without root, and
   `slinit-monitor` naming the pressure events. Small, in slinit, and
   useful to people as well as agents.
3. **Scoped actuation**, as a security design before any code: a
   non-root identity allowed to start and stop a named set of services
   and nothing else, meeting A1-A12 of
   [the spec](../specs/slinit-agent-interface.md#actuation), through a
   mechanism chosen among the ones its open questions compare. Before
   step 5, because acting with root is the default this plan exists to
   avoid.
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

- **Prompt injection through the system's own data.** Much of what an
  agent reads (service names, descriptions, log lines, environment
  values) can have been written by someone else, any local user
  included; an agent that reads it and acts can be steered by it. The
  spec's principle 3 says what to trust instead
  ([the spec, Principles](../specs/slinit-agent-interface.md#principles)).

  That the CI workflows give their model no tools is no precedent here:
  it stops output from acting, which an acting agent by definition does.
- **A stable surface is a promise.** Each surface an agent relies on
  binds slinit's future versions (STABILITY.md); the contract should use
  the stable surfaces that exist and add few.
- **Model licences and sizes.** Model weights have their own licences
  and are gigabytes; packaging them is a separate decision from
  packaging the runtime.
- **One maintainer.** Steps 1-3 are design and security work in slinit,
  which competes with the 4.x line's own work; step 4 does not, and can
  go first if the others wait.
