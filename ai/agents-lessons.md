# What went wrong with agents, and what it cost

**Status:** a record, as of 2026-11-28; one entry added 2026-12-09.

Each entry below is checked
against the git history of the code repository it concerns, and the
commits are cited. Commits carry no co-author trailer, so git cannot
show that an agent introduced a defect. That attribution comes from the
commit messages themselves, several of which say "I", or from the
maintainer's private working notes, marked *(working notes)*.

For what agents are given and allowed to do, see
[agents-practice.md](agents-practice.md).

## What agents are given

See [agents-practice.md](agents-practice.md#what-agents-are-given).

## What they are trusted to do alone

See [agents-practice.md](agents-practice.md#what-they-are-trusted-to-do-alone).

## What they must not do without a human

See [agents-practice.md](agents-practice.md#what-they-must-not-do-without-a-human).

## What went wrong, and what it cost

The entries share one theme. Most are a measuring apparatus that could
not produce a negative result, or a negative result that was believed
without checking the apparatus.

### A test harness that could not fail, twice

slinit's QEMU functional harness reported every case as PASS twice.
The first time,
[`e1673d4`](https://github.com/sunlightlinux/slinit/commit/e1673d46e699711a3f6f5eaeb1880073facdc4fe)
(April 2026) found that `_output=$(...) || true` made the status always
0. The second time, an agent change,
[`ca92c45`](https://github.com/sunlightlinux/slinit/commit/ca92c45b6f8c17d878608c0a28cacb7f592b7d18),
streamed output through `| tee` and then read `$?`, which is the exit
status of `tee`.

- **Cost:** v2.7.0 was cut on a harness that measured nothing
  (`git tag --contains ca92c45` starts at v2.7.0; the fix starts at
  v2.7.1). The agent had also offered three green CI runs as evidence
  that a case was fine. The fix's message says so: "those measured
  nothing and I should not have offered them as evidence"
  ([`d6a8da1`](https://github.com/sunlightlinux/slinit/commit/d6a8da1be423dbc5dcdba6fe5d02b710f4d30945)).
- **Guard:** `tests/functional/selftest.sh`, added in `d6a8da1`, boots
  cases whose verdicts are known in advance (must pass, must fail,
  must skip) and checks what the harness reports for each.
- **Same class, later:** on 2026-11-25 an audit found cases that passed
  with their feature switched off. They were fixed with a mutant
  written for each case
  ([`1840bcf`](https://github.com/sunlightlinux/slinit/commit/1840bcf7345ddf91fd8b9798dca6476905b47c85),
  [`1b737c8`](https://github.com/sunlightlinux/slinit/commit/1b737c861044d76163825d0a04dca442acf8401f)).
  Making case 190 able to fail exposed a real bug: `exec-search-path`
  never reached the child in the ordinary case. The fix is in v4.0.3.
- **Signal that would have caught it:** a run that comes out green
  right after you changed the thing doing the verifying. Mutate the
  subject until it must fail, and check that the apparatus says so.

### A perf case that timed an error reply

Perf case 750 built a 100-deep dependency chain, but `MaxDepDepth` is
32. The tip never loaded, the case discarded `slinitctl start`'s error,
and then it timed `status` against the "could not be loaded" reply.
Because an error reply is cheaper than a real status, 100-deep "beat"
10-deep on every run.

- **Duration:** about five weeks. The case was added in
  [`da180dc`](https://github.com/sunlightlinux/slinit/commit/da180dce5abfe3994d0cfb066bfc0395f565f08b)
  on 2026-09-06 and rewritten in
  [`14387bf`](https://github.com/sunlightlinux/slinit/commit/14387bfb98d33bab35e6117c8cae0de85fab50aa)
  on 2026-10-10 (`git log --diff-filter=A` on the case file).
- **What found it:** the result was physically impossible. More work
  cannot cost less. The same commit fixed two other cases that showed
  the same impossibility. One was a single sample of a 1.2 ms command.
  The other measured a ring buffer that is already full and cannot
  grow.
- **What it cost afterwards:** four more passes over the same cases on
  the same day
  ([`215c037`](https://github.com/sunlightlinux/slinit/commit/215c037554cafba694714e1b8756742a0a4d29e6),
  [`724ce0a`](https://github.com/sunlightlinux/slinit/commit/724ce0a9a2e72eba1e16bdf403097fefae1a7796),
  [`52cd0ec`](https://github.com/sunlightlinux/slinit/commit/52cd0ecc1eee736528c9122e6722496992f54821),
  [`82b6a48`](https://github.com/sunlightlinux/slinit/commit/82b6a48b019b36d84c1bfdf613ee381ddd6c06bd)).
  Each pass was driven by a new measurement that contradicted the claim
  before it. On the way, the agent introduced a min-of-two estimator on
  one arm only, which manufactured the very effect under test
  *(working notes)*. The suite settled on interleaved baselines
  measured on both sides of the large arm, taking each arm's minimum,
  with the spread printed.
- **Rule:** scan perf output for ratios below 1.0 and for negative
  deltas first. Never discard a setup command's status.

### A test that copied the logic tested the copy

`cmd/slinit-logind/cgroup_test.go` kept its own transcription of the
session-from-cgroup parser, with a comment saying it "mirrors the
body". The transcription was correct. The original skipped an
existence check on its systemd branch, and no test ever ran the
original.

- **Cost:** `GetSessionByPID` returned a path for a session that does
  not exist, for any process on a systemd host. CI found it, and it
  cannot reproduce from a desktop terminal. The fix,
  [`7a02b82`](https://github.com/sunlightlinux/slinit/commit/7a02b82691e9eba7683bc023ebab19fb7943652e)
  (v2.4.1), moves the parsing into `sessionFromCgroup(content, exists)`
  so the test drives the real code.
- **Rule:** if a test file holds a copy of production logic, treat
  that as a defect report about the production code's shape. Split
  out the pure part and inject the impure one.

### A negative result through a broken path

From reading code, an agent claimed that slinit leaked a cgroup
directory per `slinitctl run --slice=X`. A run on the demo VM left no
directories behind. The agent took that as a disproof and wrote "don't
re-raise it" *(working notes)*.

- **What was actually happening:** `slice=` was being dropped by the
  loader whenever `cgroup=` was absent, so no directory was ever
  created
  ([`6f1ff40`](https://github.com/sunlightlinux/slinit/commit/6f1ff40411a39fd51aac39a58b9c183bdb9f22d8)).
  With that fixed, the leak was real and measured, and it was fixed in
  [`b1237aa`](https://github.com/sunlightlinux/slinit/commit/b1237aa1ec0dbead3c5953529c078fa38527fce9).
  Both fixes shipped in v2.3.9.
- **Cost:** a correct suspicion was very nearly filed as closed.
- **Rule:** before accepting a negative, confirm that the mechanism
  under test ran at all. When a fix unblocks a path, re-run the tests
  that path had made meaningless.

### Three wrong theories from reading the state machine

A reboot after the perf suite took the full 90 s emergency timeout.
An agent produced three confident causes from reading the code, each
wrong *(working notes)*:

- a missing `service_inactive` call, argued from a dinit comment that
  dinit's own code contradicts;
- a leak in self-terminating services;
- a leak through `Require`, which the control layer cannot even reach.

A randomised probe then found a different, real leak. Finally a
20-line shell harness, timing `slinitctl shutdown halt` against a
user-mode daemon, reproduced the actual bug on its first run: a service
parked on its restart-delay timer stayed counted as active
([`f4e859e`](https://github.com/sunlightlinux/slinit/commit/f4e859e6ab53cb3dbaf4af95917fcfe81c6c905f),
v3.0.3).

- **Cost:** a session of wrong turns, plus one fake clean result from a
  stray probe daemon still sharing the socket.
- **Rule:** build the cheap end-to-end oracle first, and bisect the
  lifecycle against it before opening the source.

### Overnight runs: reviews found regressions in almost every round

The bug-hunting runs of 2026-11-24 to 11-28 paired each batch of fixes
with a fresh review of the whole branch, and the reviews kept finding
regressions in the agent's own fixes. Commit messages on slinit `main`
name reviews from the second to the tenth (`git log --since=2026-11-24
--format=%B | grep -i 'branch review'`). Fixes that were reverted
because a later review measured an outage or a hang:

- [`a565515`](https://github.com/sunlightlinux/slinit/commit/a56551597586a6317b56db7594640024d1e542ec)
  reverted applying stop pins before boot. With a needed service
  pinned, boot itself failed, and as PID 1 that is the rescue menu.
- [`50598d2`](https://github.com/sunlightlinux/slinit/commit/50598d288bec756b691a92c2dc8a58bda8d45f56)
  reverted `!clear` in the global env-file. It cleared slinit's own
  environment.
- [`f03883c`](https://github.com/sunlightlinux/slinit/commit/f03883c4efce097c50c88d91b952feba969ccffb)
  reverted two state-machine fixes that "opened new hangs". It names
  them "too much state-machine change to land unreviewed on 4.0.x".
- [`37627db`](https://github.com/sunlightlinux/slinit/commit/37627db65caef870bcb47be9be42b71cd08c3b1b)
  reverted scanning the whole kernel command line. A stray `-s` turned
  every word on the command line into a boot service.

`git tag --contains` puts each of these reverts in the same first tag
as the commit it reverts, so none of them shipped. slinstaller's runs
look the same: its 2026-11-27/28 commits name a ninth review
([`5ea07d6`](https://github.com/sunlightlinux/slinstaller/commit/5ea07d6ae91a66609e284de50b87476c061299aa)).

- **Cost:** four fixes written and then undone, each because a later
  review measured an outage or a hang. Review time was not measured.
  What it bought is the line above: none of the four shipped.
- **Rule:** for agent-written fixes in this codebase, a fresh review
  after every batch is not optional.

### What review did not catch: v4.0.4 died in containers

An overnight change reserved runtime threads at start-up
([`cf61810`](https://github.com/sunlightlinux/slinit/commit/cf618109d00c981f700d0f5f941390e164334e89)).
v4.0.4 was cut that morning with the reserve; the fixes that size it
to the task limits were written in the hours after the cut. As a
container's PID 1 under `--pids-limit 25`, slinit exited at
start. The overnight validation had run the unit suite, QEMU cases,
`-race` stress and fuzzing, but not the container suite
*(working notes)*. `tests.yml` states in its header that the container
tier is not in CI.

> **Update 2026-12-24.** That header has changed: the container tier
> is in CI now.
> [`tests.yml` @ v4.23.1](https://github.com/sunlightlinux/slinit/blob/v4.23.1/.github/workflows/tests.yml)
> begins "Unit (with -race) + functional (QEMU) + perf + fuzz +
> container suites, on every push and pull request", has a `container`
> job, and says in its header that the tier was left out "until
> 2026-12-06". The job was added by slinit `632a9ef` ("ci: run the
> container suite, under Docker and rootless Podman", 2026-12-06);
> `git tag --contains` gives v4.15.0 first.

- **Cost:** a broken LTS release, fixed in v4.0.5 the same day
  ([`705063f`](https://github.com/sunlightlinux/slinit/commit/705063f438170be9f34b22562a158be6d0dbfae0)
  and follow-ups; `tests/container` case 18 is the check).
- **Finding:**
  [../findings/slinit-thread-reserve-killed-container-pid1.md](../findings/slinit-thread-reserve-killed-container-pid1.md).
- **Rule:** a change to PID-1 runtime behaviour (threads, reaping,
  signals, argv, start-up) runs `tests/container/run.sh` before it
  ships.

### A heredoc ended a gated `&&` chain

In slinstaller, an agent ran one shell command in which a gate
(`go test` and the rest, joined by `&&`) led into a heredoc edit, with
`git commit` on the line after the heredoc terminator. A heredoc ends
the `&&` chain at that terminator line, so the commit ran whatever the
tests returned.

- **Cost:**
  [`e03475b`](https://github.com/sunlightlinux/slinstaller/commit/e03475b81f015ca9011b8ace04790e7aacc413d1)
  was pushed to the run's branch with `TestNetworkFailures` failing.
  The branch stayed red for 26 minutes, until
  [`7eb06c2`](https://github.com/sunlightlinux/slinstaller/commit/7eb06c26550ee50f81a45d75aac3ce3d373030cd)
  (whose message records the cause). Both commits are in v2.3.0's
  history; the failure was fixed before the tag.
- **Rule:** edit files in one call, and gate and commit in a separate
  call. Print a marker before the commit so you can see that the gate
  passed.

### Characters nobody typed

A save hook on the workstation rewrites the shell idiom `'\''` in Go
comments into a curly double quote (U+201D). It was caught before it
was committed: `git log -S` with that character finds nothing in
`pkg/config/openrc_confd.go`. An invisible character did get through,
though. A zero-width space (U+200B) sits inside a commit hash in the
pushed message of slinit
[`0065237`](https://github.com/sunlightlinux/slinit/commit/0065237a4a996031a394e193e78108b664bdfe89),
which is part of v4.1.0.

- **Cost:** permanent. Published history is not rewritten, so that
  hash in the message will never match a search.
- **Rule:** scan both the staged diff and the commit message for
  non-ASCII bytes before pushing.

### A tag rewritten after it was pushed

While cutting v3.1.6, an agent checked that the tag had not been
pushed, then rewrote its message three more times without checking
again. The maintainer had pushed it in between, so the agent's next
push was rejected *(working notes)*.

- **Cost:** none in the end. The remote and local tags point at the
  same commit, `82b69af` (`git ls-remote --tags` shows it). Only the
  message differed, and the local tag was aligned to the remote rather
  than the reverse. The same mistake happened twice more with
  `--amend` on commits that had already been pushed. Both were undone
  without loss *(working notes)*.
- **Rule:** run `git ls-remote` immediately before any retag, amend or
  rebase, not earlier in the session.

### Same class: an isolation test that looked only from inside

protect-proc's test checked `/proc` from inside the service only, and
so passed while the feature changed the host's `/proc`; no agent's
part in it is recorded. See
[the finding](../findings/slinit-protect-proc-remounted-host-proc.md).

### The agent's own notes drift

Writing this page turned up three of the agent's working notes that
were stale:

- a note that perf case 750 had timed an error reply "for years"; git
  shows about five weeks (see the perf entry above);
- a note that `tests.yml` runs only on `main` (it was widened the same
  day the LTS branches appeared; see
  [../plans/release-slinit-4x-lts.md](../plans/release-slinit-4x-lts.md));
- a description of backports as cherry-picks, when three LTS releases
  were made by merging `main`.

**Rule:** a note is a lead. Check it against git before it becomes a
sentence anyone acts on.

### Documents checked by their writer, and wrong anyway

*Added 2026-12-09.* On the night of 2026-12-09, an agent wrote six
distribution plans, a requirement and a spec in sldocs, citing pinned
sources for its facts (the commits on `dev/features-20261210`).

> **Update 2026-12-24.** sldocs no longer has a branch of that name:
> `git ls-remote` lists only `main`. The four commits linked below,
> and `e7e3246`, are on `main` (`git branch -r --contains`).

Independent reviews, each a fresh agent given the documents, the pinned
sources and one instruction (a verdict for every claim: right, wrong,
unsupported, overstated), then found wrong, unsupported or overstated
claims in every one; in the requirement only in its wording, its counts
held. The corrections are in the commits, with what was wrong:

- [`aef956d`](https://github.com/sunlightlinux/sldocs/commit/aef956dfa6f6b8c37cc35ea1276686c3879af230):
  four wrong claims in two plans, and overstated ones in a third. Among
  them: slinit's three CI workflows were said to share one action, when
  only one uses it, and a grep was said to find "only socket activation
  and logind" when it printed one unrelated line.
- [`2c2880c`](https://github.com/sunlightlinux/sldocs/commit/2c2880cc029a3a68a958d6fe4ed0217dcdcca17b):
  a directive set said to have grown since v4.11.0 was already all
  there in v4.11.0, and a row of the audio/video plan, on `main` since
  2026-12-01, was wrong (PipeWire's runit and autostart files). The
  branch had re-read that row 22 minutes earlier (by commit time), in
  [`e7e3246`](https://github.com/sunlightlinux/sldocs/commit/e7e32468d84c4a652be4dbd2e88d3c5458172915),
  and written that "every row still holds".
- [`d894057`](https://github.com/sunlightlinux/sldocs/commit/d8940576793d6b60df4a869fc7b6416cb2415757):
  the hardened-profile plan, reviewed before it was committed, had
  listed two LSMs as present that the kernel configuration names but
  does not build.
- [`497d0b1`](https://github.com/sunlightlinux/sldocs/commit/497d0b101e0f53422354da93e4b81140a97da5f4):
  a review of the whole branch for consistency, not facts, found the
  same figures stated in two or three documents, against the rule that
  each fact has one source.

The draft of the agent-interface spec also said that a user without
root could run `slinitctl list --json` over the read-only socket,
reasoning that `--json` only changes the output. The review built
slinit and showed that the command goes to the root-only socket. That
draft was never committed, so the claim rests on this account alone.

- **Signal:** a re-read by the writer confirms the claim it is
  re-reading. The errors were in claims the writer had checked: the
  check followed its own reasoning to the source and stopped where the
  source agreed.
- **Cost:** a review per document, run after the writing; review time
  was not measured.
- **Rule (proposed; not yet adopted by the maintainer):** in sldocs, a
  document an agent writes is reviewed by another agent before it is
  merged. The reviewer gets the sources and a verdict to give for each
  claim, and not the writer's reasoning. A document already on `main`
  that a review finds wrong gets a dated correction, not a quiet edit.

