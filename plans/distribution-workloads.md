# Six workloads on one base: what they share, and in what order the shared work goes

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09;
every fact below names the commit, tag or package it was read from.

On 2026-12-09 the maintainer named the workloads Sunlight is meant to
carry: **audio/video, AI, machine learning, HPC and cloud**, beside the
**enterprise server** named on 2026-12-01 (see
[the audio/video and server plan](distribution-pro-audio-video-and-enterprise-server.md)).
None of them is met today.

Each has, or will have, a plan of its own; this page holds what they
have in common, so that a fact about the kernel, the package mirror or
slinit is stated once and linked from the plans that need it, and it
sets the order of the work they share.

The plans' own tables repeat a template's version beside a package for
readability; where one disagrees with the table below, the table below
is the one that was measured.

| Workload | Its plan |
|---|---|
| Audio/video workstation, enterprise server | [distribution-pro-audio-video-and-enterprise-server.md](distribution-pro-audio-video-and-enterprise-server.md) |
| HPC: a compute node of a cluster | [distribution-hpc-compute-node.md](distribution-hpc-compute-node.md) |
| AI: models and agents on the running system | [distribution-ai-on-the-running-system.md](distribution-ai-on-the-running-system.md) |
| Machine learning: GPU compute for training and inference | [distribution-machine-learning-gpu-compute.md](distribution-machine-learning-gpu-compute.md) |
| Cloud: guest images, virtualisation and container hosts | [distribution-cloud-guest-and-host.md](distribution-cloud-guest-and-host.md) |

AI and machine learning are two plans and not one on purpose: machine
learning needs a GPU stack (drivers, compute runtimes, frameworks),
while what is specific to AI on Sunlight is how a model or an agent
lives on the running system (as a service, observing and driving the
init system). The first is mostly packaging; the second is mostly
slinit. How agents are used to *maintain* the code is a third thing,
and is in [ai/](../ai/agents-practice.md), not here.

One plan cuts across the workloads rather than being one:
[the hardened profile](distribution-hardened-profile.md), on AppArmor,
lockdown and the kernel's protections, which the server and the cloud
hosts need most.

## Goal

Every workload plan can say, for each piece it needs, which of three
states it is in, and the evidence for it:

1. **a template** on slpkgs `next` (the package can be built);
2. **a package on the Sunlight mirror** (it is built, signed and
   installable, with Sunlight's changes);
3. **a service under slinit** where the piece is a daemon (it starts on
   a Sunlight system without the Void runit files).

And the shared base (the kernel, the mirror, slinit's resource controls,
the installer's profiles) is described here once, measured rather than
read from configuration files where a measurement is possible.

### What the workloads share today

#### The kernel: what is built, not only what is configured

The kernel configuration of record is the file in slpkgs, and
`make olddefconfig` turns it into the configuration of the built kernel
([slkernel README, Configuration](https://github.com/sunlightlinux/slkernel/blob/2913b09b8f664193621841059c60b14b91134179/README.md#configuration)).

The file says `Linux/x86_64 6.18.32 Kernel Configuration` in its header,
because it is Void's 6.18 file; the kernel it configures is 7.3.0. So a
value read from the file is an input, and can differ from the kernel:
the file sets `CONFIG_PREEMPT_VOLUNTARY=y`, the built kernel has
`CONFIG_PREEMPT=y`.

> **Update 2026-12-24.** This paragraph now describes the `linux-next`
> file only. `linux-next-full` has had a 7.3.0 configuration of its own
> since tag `nf10`; the two files were byte-identical until 2026-12-14
> ([slkernel README, Configuration](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/README.md#configuration)).
> At slpkgs `next` `362e7f2` the header of
> [`srcpkgs/linux-next-full/files/x86_64-dotconfig`](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/files/x86_64-dotconfig)
> reads `Linux/x86_64 7.3.0 Kernel Configuration` and the file sets
> `CONFIG_PREEMPT=y` (line 162); `linux-next`'s file at the same commit
> still has the 6.18.32 header and `CONFIG_PREEMPT_VOLUNTARY=y` (line
> 136). Either file is still an input: the
> [template](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/linux-next-full/template)
> runs `make olddefconfig` on it (lines 88 and 92).

On 2026-12-09 (about 21:30 UTC) the built configuration was read from
the published package itself, `linux-next-full-7.3.0_7.x86_64.xbps`
(171477587 bytes, sha256
`d333bbb8a257cb1db3942d4df2d4ff6cb304a6657e061b62d2c2bb618531e5f6`)
on the Sunlight mirror:

```sh
curl -fO https://repo-default.ionutnechita.ro/current/linux-next-full-7.3.0_7.x86_64.xbps
tar -xf linux-next-full-7.3.0_7.x86_64.xbps ./boot/config-7.3.0-lowlatency-sunlight-nf7
grep -nE '^(# )?CONFIG_(PREEMPT|NUMA)[ =]' boot/config-7.3.0-lowlatency-sunlight-nf7
```

Its header reads `Linux/x86_64 7.3.0 Kernel Configuration`. The values
the workload plans rely on, with their lines in that file:

| What | Built kernel (`config-7.3.0-lowlatency-sunlight-nf7`) | Needed by |
|---|---|---|
| Preemption | `CONFIG_PREEMPT=y` (162), `CONFIG_PREEMPT_DYNAMIC=y` (167), `CONFIG_HZ=1000` (549); no `PREEMPT_RT` line | audio/video, HPC |
| Tickless and isolation | `CONFIG_NO_HZ_FULL=y` (135), `CONFIG_CPU_ISOLATION=y` (189), `CONFIG_RCU_NOCB_CPU=y` (206) | audio/video, HPC |
| NUMA | `CONFIG_NUMA=y` (510), `CONFIG_NUMA_BALANCING_DEFAULT_ENABLED=y` (240) | HPC, machine learning |
| Huge pages | `CONFIG_HUGETLBFS=y` (11181), `CONFIG_TRANSPARENT_HUGEPAGE_MADVISE=y` (1312) | HPC, machine learning, cloud |
| Pressure stall information | `CONFIG_PSI=y` (185) | AI (slinit's pressure watches) |
| Device passthrough | `CONFIG_VFIO_PCI=m` (9316), `CONFIG_INTEL_IOMMU=y` (9895), `CONFIG_AMD_IOMMU=y` (9892) | cloud, machine learning |
| Debugging left on | `CONFIG_DEBUG_KERNEL=y` (11970), `CONFIG_SLUB_DEBUG=y` (12035), `CONFIG_PAGE_POISONING=y` (12039), `CONFIG_KFENCE=y` (12072), `CONFIG_DEBUG_PREEMPT=y` (12116) | a cost to every workload until measured |

This settles, for the built package, what slkernel's README could only
derive: full preemption is what ships. It does not say what a machine
runs if its owner installed another kernel; on a running system,
`zcat /proc/config.gz` (slkernel's README gives the command) is the
check.

> **Update 2026-12-24.** The mirror now publishes
> `linux-next-full-7.3.0_21.x86_64.xbps` (171226939 bytes, sha256
> `74e1a96287c4ed3511b898062b0d688ab24b09a3a7d1e1353f2d5165a8f2d71f`,
> `Last-Modified` 2026-12-24 18:38:34 GMT), built from slkernel tag
> `nf18` (`_kernver`, line 32 of the template at `362e7f2`). Its
> `boot/config-7.3.0-lowlatency-sunlight-nf18` was read the same way
> on 2026-12-24 (about 20:45 UTC); the header reads
> `Linux/x86_64 7.3.0 Kernel Configuration`.
>
> Against the table above one value differs: `CONFIG_HZ=858`, not 1000.
> And there is a `PREEMPT_RT` line now, saying it is not set. Every
> other value is the same, most at another line:
>
> | What | Built kernel (`config-7.3.0-lowlatency-sunlight-nf18`) |
> |---|---|
> | Preemption | `CONFIG_PREEMPT=y` (162), `CONFIG_PREEMPT_DYNAMIC=y` (168), `CONFIG_HZ_858=y` (579), `# CONFIG_HZ_1000 is not set` (580), `CONFIG_HZ=858` (581); `# CONFIG_PREEMPT_RT is not set` (164) |
> | Tickless and isolation | `CONFIG_NO_HZ_FULL=y` (136), `CONFIG_CPU_ISOLATION=y` (189), `CONFIG_RCU_NOCB_CPU=y` (216) |
> | NUMA | `CONFIG_NUMA=y` (541), `CONFIG_NUMA_BALANCING_DEFAULT_ENABLED=y` (252) |
> | Huge pages | `CONFIG_HUGETLBFS=y` (11855), `CONFIG_TRANSPARENT_HUGEPAGE_MADVISE=y` (1384) |
> | Pressure stall information | `CONFIG_PSI=y` (185) |
> | Device passthrough | `CONFIG_VFIO_PCI=m` (10054), `CONFIG_INTEL_IOMMU=y` (10592), `CONFIG_AMD_IOMMU=y` (10590) |
> | Debugging left on | `CONFIG_DEBUG_KERNEL=y` (12738), `CONFIG_SLUB_DEBUG=y` (12816), `CONFIG_PAGE_POISONING=y` (12821), `CONFIG_KFENCE=y` (12852), `CONFIG_DEBUG_PREEMPT=y` (12897) |
>
> `diff` of the file in slpkgs at `362e7f2` and this built configuration
> shows four lines that differ (three added, one removed), none of
> them a symbol the plans name. The workload
> plans quote the `nf7` package in their own kernel rows; each has a
> note of this date where a value moved.

> **Update 2026-12-26.** The mirror now publishes
> `linux-next-full-7.3.0_22.x86_64.xbps` (171226806 bytes, sha256
> `95d4759d51173ce6485735641951468a66f141d0aabfc1786e1cbc210d90b112`,
> `Last-Modified` 2026-12-25 14:54:41 GMT), built from slkernel tag
> `nf19`; revision 21 is no longer there (HTTP 404). Its
> `boot/config-7.3.0-lowlatency-sunlight-nf19` was read the same way.
> Nothing in the table or in the note above changes: the header,
> `CONFIG_PREEMPT=y` (line 162), `# CONFIG_PREEMPT_RT is not set`
> (164) and `CONFIG_HZ=858` (581) are at the same lines, and `diff` of
> the file on slpkgs `next` (`dcb005b`, the same blob as at `362e7f2`)
> and this built configuration again shows four lines. `nf19` adds
> four patches (two to ALSA, two to the AMD display and GPU drivers)
> and no configuration symbol. The index (`x86_64-repodata`,
> `Last-Modified` 2026-12-26 16:55:32 GMT) was not compared package by
> package for this note; the measurement of the same day in
> [mirror not behind next](../requirements/slpkgs-mirror-not-behind-next.md)
> covers it.
>
> The other statements of 2026-12-24 in this plan and in the six
> plans under it were run again at slinit v4.24.1 and slpkgs `next`
> `dcb005b`. Among the template directories the plans name, `git diff
> --name-status 362e7f2 next` prints nothing; each plan has a note of
> this date only where something it says moved. v4.24.0's new
> settings and tools (`restrict-network-interfaces`,
> `bind-network-interface`, restart limits, `slinit-sysctl --save`,
> slinit-journald serving systemd-journald's client sockets) close no
> item a plan lists as missing.

#### Packages: template, mirror, or Void

An installed Sunlight system searches the Sunlight mirror first and
Void's repository second, and **the first repository that has a package
wins, not the highest version** (the trade-off is recorded in
[the mirror requirement](../requirements/slinstaller-target-updates-from-sunlight-mirror.md#who-needs-it-and-why)).
So a package is in one of four situations, and they differ:

- on the Sunlight mirror at the version of the template: Sunlight's
  build, with its slinit service if the template has one;
- on the Sunlight mirror at an **older** version than the template:
  the mirror pins the old build, and Void's newer one is not taken;
- absent from the Sunlight mirror, present in Void's: Void's build, with
  Void's runit service and no slinit service;
- in neither: not installable.

The table is the packages the workload plans build their order of work
on; a package a plan names only in passing is not in it, and its
repository state is not recorded unless that plan gives it. Queried on
2026-12-09 against the two repositories as an installed system sees
them (Sunlight's `x86_64-repodata` last modified 2026-12-09 20:00:41
GMT, Void's 19:35:24 GMT):

```sh
S=https://repo-default.ionutnechita.ro/current
V=https://repo-default.voidlinux.org/current
xbps-query -M -i -R --repository=$S -p pkgver <name>   # Sunlight
xbps-query -M -i -R --repository=$V -p pkgver <name>   # Void
xbps-query -M -i -R --repository=$S --repository=$V -p pkgver,repository <name>   # what wins
```

The template column is slpkgs `next` at
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs).

| Package | Template on `next` | Sunlight mirror | Void | Plan |
|---|---|---|---|---|
| `linux-next-full`, `-headers` | 7.3.0_7 | 7.3.0_7 | — | all |
| `pipewire` | 1.6.12_2 | 1.6.12_2 | 1.6.12_2 | audio/video |
| `wireplumber` | 0.5.19_1 | 0.5.19_1 | 0.5.19_1 | audio/video |
| `jack` | 1.9.22_1 | 1.9.22_1 | 1.9.22_1 | audio/video |
| `rtkit` | 0.14_2 | 0.14_2 | 0.14_1 | audio/video |
| `openmpi` | 5.0.11_1 | 5.0.11_1 | 5.0.11_1 | HPC |
| `slurm-wlm` | 19.05.5.1_5 | — | 19.05.5.1_5 | HPC |
| `munge` | 0.5.15_4 | 0.5.15_4 | 0.5.15_3 | HPC |
| `rdma-core` | 65.0_3 | 65.0_3 | 65.0_1 | HPC |
| `opensm` | 3.3.24_1 | — | 3.3.24_1 | HPC |
| `numactl`, `hwloc`, `openblas` | 2.0.19_1, 2.13.0_1, 0.3.34_1 | same | same | HPC, machine learning |
| `nfs-utils` | 3.2.1_2 | **3.1.1_2** | 3.2.1_1 | HPC |
| `tuned` | 2.28.0_1 | 2.28.0_1 | — | HPC |
| `charliecloud` | 0.45.2_1 | — | 0.45.2_1 | HPC |
| `podman` | 6.1.4_3 | 6.1.4_3 | 6.1.4_1 | HPC, cloud |
| `dkms` | 3.3.0_1 | — | 3.3.0_1 | machine learning |
| `nvidia`, `nvidia-dkms` | 620.85.02_2, `repository="nonfree"`; Sunlight's delta adds a slinit service for `nvidia-powerd` | — (the mirror has no `nonfree` repository) | 620.85.02_1 in `nonfree`, Void's build, with the runit service only | machine learning |
| `nvidia-container-toolkit` | 1.17.5_2 | — | 1.17.5_2 | machine learning |
| `ROCm-SMI`, `ocl-icd`, `mesa-opencl` | 7.0.1_1, 2.3.5_1, 26.2.8_1 | same | same | machine learning |
| `python3-numpy`, `jupyterlab` | 2.5.3_1, 4.6.6_1 | same | same | machine learning |
| `ggml`, `whisper.cpp` | 1.2.0_1, 1.9.6_1 | — | 1.2.0_1, 1.9.6_1 | AI, machine learning |
| `qemu` (and `qemu-ga`) | 11.1.3_5 | 11.1.3_5 | 11.1.3_2 | cloud |
| `libvirt` | 12.10.0_2 | **12.9.0_2** | 12.10.0_1 | cloud |
| `cloud-guest-utils` | 0.33_4 | 0.33_4 | 0.33_3 | cloud |
| `shinit` | 0.2.0_2 | 0.2.0_2 | 0.2.0_1 | cloud |
| `containerd`, `moby`, `kubernetes`, `incus` | 2.3.8_2, 29.10.1_3, 1.37.0_3, 7.6.0_2 | same | lower revisions | cloud |
| `cri-o`, `crun` | 1.36.3_2, 1.31_1 | — | 1.36.3_2, 1.31_1 | cloud |
| `cloud-init` | no template | — | — | cloud |

> **Update 2026-12-24.** Both of Sunlight's columns moved; Void's
> repository was not queried for this update, so its column is as it
> was read on 2026-12-09.
>
> - **Templates**, slpkgs `next` at
>   [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs)
>   (`version=` and `revision=` of each template): `linux-next-full`
>   7.3.0_21, `slurm-wlm` 19.05.5.1_6, `nvidia` 620.85.02_3,
>   `mesa-opencl` 26.2.8_2, `ggml` 1.3.0_1, `qemu` 11.1.3_6,
>   `cloud-guest-utils` 0.34_2, `moby` 29.10.2_2, `crun` 1.32_1. The
>   other rows have the version the table gives, and `cloud-init` still
>   has no template.
> - **Sunlight mirror**, from its `x86_64-repodata` (`Last-Modified`
>   2026-12-24 18:39:01 GMT), unpacked with `bsdtar` and its
>   `index.plist` read directly, because the host had no `xbps-query`:
>   every package in the table except `cloud-init` is on the mirror at
>   its template's version at `362e7f2`. That includes the rows that
>   were "—" (`slurm-wlm`, `opensm`, `charliecloud`, `dkms`,
>   `nvidia-container-toolkit`, `ggml`, `whisper.cpp`, `cri-o`, `crun`)
>   and the two in bold (`nfs-utils` 3.2.1_2, `libvirt` 12.10.0_2).
> - **`nonfree`**: `nvidia` and `nvidia-dkms` 620.85.02_3 are in a
>   `nonfree` subrepository of the mirror
>   (`current/nonfree/x86_64-repodata`, `Last-Modified` 2026-12-12
>   18:21:18 GMT), which an installed system does not search by itself:
>   see the note under [Known risks](#known-risks).
> - **Being published gave no daemon a service.** The published
>   `slurm-wlm`, `opensm` and `cri-o` packages hold no file under
>   `usr/lib/slinit.d` or `etc/sv` (`bsdtar -tf` of each), and at
>   `362e7f2` the `pipewire` and `wireplumber` templates still install
>   no slinit file, so the four rows of
>   [the services table](#services-voids-runit-files-and-sunlights-slinit-files)
>   stand.

Two rows are the second situation: `nfs-utils` and `libvirt` are on the
mirror at an older version than their template, so an installed system
gets Sunlight's older build until the mirror republishes them. They
are two of the lagging packages
[the mirror requirement](../requirements/slpkgs-mirror-not-behind-next.md)
lists.

The template's version is what the plans describe; the mirror's is what
a user gets. Where they differ, the plan says so.

> **Update 2026-12-24.** Neither row is in the second situation any
> more: the mirror has `nfs-utils` 3.2.1_2 and `libvirt` 12.10.0_2, the
> versions of their templates (the note above).

#### Services: Void's runit files and Sunlight's slinit files

Void's templates start daemons with runit directories (`files/<name>/run`).
Sunlight's delta adds a `*.slinit` file beside them and installs it with
`vslinit` (the munge, nfs-utils, qemu and libvirt templates at `0311c30`
call both `vsv` and `vslinit` for each daemon).

`vslinit <name>` installs `files/<name>.slinit` as
`/usr/lib/slinit.d/<name>`, with its helper scripts;
`vslinit <name> enable` also links it into `/usr/lib/slinit.d/boot.d`,
which the boot target waits for, and that is what "enabled on install"
means below. A `files/<name>.slinit-user` becomes a user service in
`/usr/lib/slinit.d/user` (`mpd`, `mopidy` and `synergy` have one); the
audio/video plan's PipeWire services would be of that kind
([`_vslinit` in common/environment/setup/install.sh](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/common/environment/setup/install.sh),
lines 38-89).

A package that comes from Void (third situation above) has no slinit
service; neither does a Sunlight template that never got one. Each
workload plan lists the daemons it needs in that state; across the
plans they are:

| Daemon | Package | State at `0311c30` | Plan |
|---|---|---|---|
| `pipewire`, `wireplumber` | pipewire, wireplumber | none, and nothing starts either by itself: [the audio/video plan's update of 2026-12-09](distribution-pro-audio-video-and-enterprise-server.md) | audio/video |
| `slurmd`, `slurmctld`, `slurmdbd` | slurm-wlm | no service of any kind (`files/` does not exist) | HPC |
| `opensm` | opensm | no service of any kind | HPC |
| `crio` | cri-o | no service of any kind | cloud |

#### slinit: the resource controls every workload uses

These are in slinit-service(5) at
[v4.16.0](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md);
the line is where the directive is defined:

| Control | Directive (line) |
|---|---|
| Memory, CPU, I/O and pid limits (cgroup v2) | `cgroup-memory-max` and its siblings (2696), `cgroup-cpuset-cpus`, `cgroup-cpuset-mems` (2745), `cgroup-hugetlb` (2748) |
| Handing a cgroup subtree to a service | `delegate` (2640) |
| Device access through an eBPF cgroup filter | `device-policy` (2073), `device-allow` (2144) |
| CPU and NUMA placement, memory locking | `cpu-affinity` (3001), `numa-mempolicy` (3127), `mlockall` (3080) |
| Scheduling | `sched-policy` (3017), `sched-priority` (3026) |
| Reacting to pressure | `memory-pressure-watch` and the CPU and I/O ones (2769), `oom-policy` (1524) |
| Metrics for a scraper | the daemon's `--metrics-listen` (slinit(8), line 475) |

No directive mounts `hugetlbfs` or sets `vm.nr_hugepages`, and none sets
`isolcpus` or IRQ affinity for the system: those are kernel arguments
(below) or sysctl.

#### The installer: kernel profiles exist for most workloads

slinstaller v2.11.0 writes the kernel command line from a profile
chosen in the full-screen installer or named in an unattended config
(`kernel-profile`, [doc/config.md, Kernel settings](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/doc/config.md#kernel-settings)).
The profiles are in
[`pkg/tui/fullscreen_kernel.go`](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/pkg/tui/fullscreen_kernel.go),
lines 195-229. Among them: *Audio/Video Workstation*, *Realtime*,
*HPC / Compute*, *AMD Instinct (GPU compute)*, *NVIDIA GPU
(proprietary)*, *Virtualization Host (KVM)*, *GPU Passthrough (VFIO)*,
*VM Guest*, *Containers / Cloud*.

The editions (`edition:` in the same document) are `minimal-server`,
`server` and `kde-minimal`; `server` is the enterprise server's, and
none is for the other five.

A profile is a command line, not a tested configuration: no profile
has a recorded run of a workload on it.

## Order of work, and why that order

Shared steps first, because each unblocks several plans; then each plan
in its own order.

1. **Republish what the mirror pins at an old version** (`nfs-utils`,
   `libvirt`), and decide for each absent package in the table whether
   Sunlight builds it or Void's build is the intended one. First,
   because it is cheap and because everything a plan measures later is
   measured on what the mirror ships.

   The rule that makes the second situation possible is the open
   `bestmatching` question in
   [the install pipeline spec](../specs/slinstaller-install-pipeline.md#open-questions);
   this step does not decide it, it removes the two cases among the
   packages these plans name. The mirror lags in more packages than
   these (73 measured, most not in any workload):
   [the mirror requirement](../requirements/slpkgs-mirror-not-behind-next.md)
   owns that, and this step is the workloads' share of it.

   > **Update 2026-12-24.** The two cases are gone, and no package of
   > the table is absent from the mirror except `cloud-init`, which has
   > no template: the note under
   > [the package table](#packages-template-mirror-or-void). That is the
   > mirror's state as read, not a record of the decision per package
   > this step also asks for, and the step is not marked done here.
   > How many packages the mirror lags in today is the mirror
   > requirement's to say and was not re-measured.

2. **One measured baseline on one machine**, shared by all plans: the
   audio/video plan's step 1 (`cyclictest` under load) plus, on the same
   boot, a CPU-bound and a memory-bound benchmark (for example
   `stress-ng --matrix` and `--stream`), recorded under `config/` with
   the kernel's sha256 from the table above. Every later kernel change
   for any workload is judged against it.
3. **Decide the debugging options** in the kernel table, by step 2's
   numbers: each is a cost every workload pays (`DEBUG_PREEMPT` is the
   audio/video plan's first candidate), and some are cheap enough to
   keep (`KFENCE` samples). One decision for all workloads, made once,
   in slpkgs' dotconfig.
4. **Services for the daemons in the table above**: the Slurm and
   OpenSM ones first, because those packages have no service of any
   kind, so a node cannot run them at all; `crio` after, because a
   container host already has `containerd` and `docker` with slinit
   services; PipeWire's in the audio/video plan's step 3.
5. **Each workload plan**, from its own first step.
6. **An edition per workload that has been measured**, in slinstaller:
   an edition is a promise that the package set works, so it comes after
   a plan has a measurement, not before.

## What is deliberately not in scope

- **Anything a single workload needs and no other does.** It is in that
  workload's plan.
- **The `bestmatching` decision itself**: the install pipeline spec
  records it as an open question.
- **Architectures other than x86_64**, as in the audio/video and server
  plan.
- **A support commitment for any workload.** The enterprise server plan
  is the only one that asks for one; the others are about whether the
  workload runs, not for how long.

## Known risks

- **The mirror moves on its own schedule.** The table is true for the
  repodata of 2026-12-09; a republish changes it. It is a snapshot, and
  says so; a reader should run the three commands above before acting
  on a row.
- **Nonfree packages.** The Sunlight mirror has no `nonfree`
  repository, so the NVIDIA driver comes from Void's build, without the
  `nvidia-powerd` slinit service Sunlight's template adds; a
  Sunlight build of it means signing and distributing NVIDIA's binary,
  which is a licensing question before it is a technical one.

  > **Update 2026-12-24.** The mirror has a `nonfree` subrepository now
  > ([slpkgs README](https://github.com/sunlightlinux/slpkgs/blob/7b445e362bb7f8ec27bbd8e70cb9ec770b06b591/README.md):
  > "has `nonfree`, `debug` and `bootstrap` subrepositories"), and
  > Sunlight's build of the driver is in it: the published
  > `nvidia-620.85.02_3` contains `usr/lib/slinit.d/nvidia-powerd`
  > (`bsdtar -tf` of the package, sha256
  > `e27d0955b15a5b850a05b04705d6179f98b79166581f0a279fd5aee79a65e56f`).
  > An installed system does not search that subrepository by itself:
  > [`void-repo-nonfree`](https://github.com/sunlightlinux/slpkgs/blob/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs/void-repo-nonfree/template)
  > at `362e7f2` still writes Void's `nonfree` URL, and slinstaller
  > v2.12.0 has no `nonfree` in its source (`git grep -i nonfree
  > v2.12.0` prints nothing). So a user who enables `nonfree` with that
  > package still gets Void's subrepository; what Void's holds today
  > was not queried. The licensing question is the owner's and is not
  > answered by this note.

- **One maintainer, six workloads.** The order above exists so that work
  done once serves several plans; a plan that needs something no other
  does should expect to wait.
- **The base is rolling.** A package on the mirror today can move under
  a measurement taken on it; step 2 records the kernel's sha256 for that
  reason, and should record the other packages' versions too.
