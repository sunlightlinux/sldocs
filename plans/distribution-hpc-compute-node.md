# Sunlight Linux as an HPC compute node

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.
The target below is not met: no Sunlight system has joined a Slurm
cluster, and no MPI job over an RDMA fabric has been run on one.

This is the HPC plan of [the six workloads](distribution-workloads.md).
The kernel, the package mirror, the services table, slinit's resource
controls and the installer's kernel profiles are described there once;
this page links to them and adds only what is specific to HPC. Packages
are read from slpkgs at
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs),
slinit at v4.16.0 and slinstaller at v2.11.0.

## Goal

A node installed from Sunlight joins a Slurm cluster and runs a job:

- `munged` authenticates it to the cluster, with a key distributed by
  a documented method;
- `slurmd` runs under slinit and registers with a controller;
- an MPI job runs across two or more such nodes over InfiniBand or
  RoCE, using Open MPI built against a fabric library;
- home directories come from NFS;
- the result is measured with a stated benchmark, and the number and
  the method are recorded under `config/`.

Today none of the five holds as a whole. The next section says which
parts exist.

### What exists towards it today

A template is not a package on the mirror, and a package on the mirror
is not a working service: see
[packages](distribution-workloads.md#packages-template-mirror-or-void)
and
[services](distribution-workloads.md#services-voids-runit-files-and-sunlights-slinit-files)
for the three states. Versions come from `version=` in each template;
whether a binary package was built was not checked unless a row says so.

| Area | State on 2026-12-09 | Evidence |
|---|---|---|
| Scheduler | `slurm-wlm` 19.05.5.1 revision 5, a Void template. It has no `files/` directory, so no `slurmd`, `slurmctld` or `slurmdbd` service of any kind, runit or slinit. Not on the Sunlight mirror ([table](distribution-workloads.md#packages-template-mirror-or-void)). Its `XXX` comment lists `ofed` among what is not built in. The release date of this version was not verified. | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/slurm-wlm/template); `git ls-tree -r --name-only 0311c30 srcpkgs/slurm-wlm` lists `template`, `update` and four musl patches |
| Authentication | `munge` has a slinit service (`munged -F`, runs as `munge:munge`). It is "Not started by default". The key is not generated: the README tells the administrator to create `/etc/munge/munge.key` by hand, owned by `munge`, mode 600. There is no method to give every node the same key. | [munge.slinit](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/munge/files/munge.slinit), [README.voidlinux](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/munge/files/README.voidlinux) |
| MPI | `openmpi` 5.0.11 revision 1, with `--with-pmix=internal --with-prrte=internal`. Its `configure_args` name no `--with-ucx`, `--with-ofi` and no verbs option, and there is no `ucx` or `libfabric` template. So the built package very likely has no fabric component; **this was not checked** (no built package was opened). `mpich`, `mvapich*`, an MPI benchmark package (OSU, IMB, `perftest`) and `flux` have no template. | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/openmpi/template); `git ls-tree --name-only 0311c30 srcpkgs/ \| grep -iE '^srcpkgs/(ucx\|libfabric\|mpich\|perftest)'` prints nothing |
| RDMA userspace | `rdma-core` 65.0 revision 3. Its `rdma` slinit service loads the modules named in `/etc/rdma/modules/` (`rdma.conf`, `infiniband.conf`, `roce.conf`, `iwarp.conf`) and is enabled at install (`vslinit rdma enable`). `rdma-ndd` has a service, not started by default. Maintainer in the template: "Orphaned". Whether it ships `ibstat`, `ibv_devinfo` and the like was not checked. | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/rdma-core/template) line 46, [rdma.slinit](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/rdma-core/files/rdma.slinit) |
| Subnet manager | `opensm` 3.3.24 revision 1: a template, no service, not on the mirror. | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/opensm/template) |
| RDMA kernel | Built kernel (`linux-next-full-7.3.0_7`, see [the built kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)): `CONFIG_INFINIBAND=m` (built config line 9046), `INFINIBAND_USER_ACCESS=m` (9048), `MLX4_INFINIBAND=m` (9063), `MLX5_INFINIBAND=m` (9064), `RDMA_RXE=m`, soft-RoCE (9072), `# CONFIG_RDMA_SIW is not set` (9073), `INFINIBAND_IPOIB=m` (9074), `SUNRPC_XPRT_RDMA=m`, NFS over RDMA (11308). No `IRDMA` symbol appears in the file at all, so Intel's `irdma` driver (E810, X722) is not built; a gap if those NICs are the target. | `grep -nE 'IRDMA\|CONFIG_(INFINIBAND\|RDMA_RXE\|RDMA_SIW\|SUNRPC_XPRT_RDMA)[ =]' boot/config-7.3.0-lowlatency-sunlight-nf7` from the package, extracted as in the umbrella |
| NFS | `nfs-utils` services exist, including `nfs-server`, which is "Not started by default". The default `rpc.nfsd` thread count in its run script is 4. The mirror has an older `nfs-utils` than the template: see [the table](distribution-workloads.md#packages-template-mirror-or-void). Kernel: `NFS_FS=m` (11264), `NFSD=m` (11283). | [nfs-server.slinit-run](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/nfs-utils/files/nfs-server.slinit-run), [rpcbind.slinit](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/rpcbind/files/rpcbind.slinit) |
| Topology, numerics | `numactl` 2.0.19, `hwloc` 2.13.0, `openblas` 0.3.34 (`USE_OPENMP=1`, and on x86_64 `DYNAMIC_ARCH=1`, so the CPU is chosen at run time), reference `lapack` 3.12.1, `fftw` 3.3.11, `hdf5` 1.14.6. Templates only; no performance was measured. | [openblas](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/openblas/template), [hwloc](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/hwloc/template) |
| Containers | `charliecloud` 0.45.2, a Void template, not on the mirror, no service. `podman` 6.1.4 has slinit services. `apptainer` and `singularity` have no template. | [charliecloud](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/charliecloud/template) |
| Environment modules | No `lmod` or `environment-modules` template. | `git ls-tree --name-only 0311c30 srcpkgs/ \| grep -iE '^srcpkgs/(lmod\|environment-modules)'` prints nothing |
| slinit placement | The controls are in [the umbrella table](distribution-workloads.md#slinit-the-resource-controls-every-workload-uses). Beyond it, in [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md): `numa-nodes` (line 3142, required with every `numa-mempolicy` except `local` and `default`), `rlimit-memlock` (2944), `cpuset-partition` (4862, `root`, `isolated` or `member`). They have not been exercised with `slurmd`; the manual does not mention Slurm. | `git show v4.16.0:doc/man/slinit-service.5.md \| sed -n 2944p` and the other lines |
| Installer | `HPC / Compute` kernel profile: `mitigations=off nowatchdog nmi_watchdog=0 processor.max_cstate=1 intel_idle.max_cstate=0 cpufreq.default_governor=performance transparent_hugepage=always`. It is not flagged `isolate` or `huge`, so it does not compute `isolcpus` or hugepages, as the Telco/RAN profiles do. `slinstaller --apply` takes a config that "may also be an `https://` URL". There is no PXE or netboot, and no HPC edition. The installer was not run for this page. | [fullscreen_kernel.go](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/pkg/tui/fullscreen_kernel.go) lines 195-229, [README.md](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/README.md) "unattended install"; `git grep -niE 'pxe\|netboot\|slurm' v2.11.0` finds no provisioning feature |

> **Update 2026-12-24.** The table was read again against slpkgs `next`
> at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> the Sunlight mirror and the built config of the published
> `linux-next-full-7.3.0_21` package (tag `nf18`); how each was read,
> and the mirror's dates, are in the workloads plan's notes of this date
> under [the kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)
> and [packages](distribution-workloads.md#packages-template-mirror-or-void).
> The rows that moved:
>
> - **Scheduler.** The template is revision 6, and
>   `slurm-wlm-19.05.5.1_6` is on the Sunlight mirror. It still has no
>   service: the template's directory holds `template`, `update` and
>   the four musl patches as before, and the published package has no
>   file under `usr/lib/slinit.d` or `etc/sv` (`bsdtar -tf`).
> - **Subnet manager.** `opensm-3.3.24_1` is on the mirror. Still no
>   service, in the template's directory or in the published package.
> - **RDMA kernel.** `CONFIG_INFINIBAND_IRDMA=m` (built config line
>   9792): Intel's `irdma` driver is built now, and so is
>   `CONFIG_RDMA_SIW=m` (9804). The other values are as in the row, at
>   new lines: `INFINIBAND=m` (9774), `INFINIBAND_USER_ACCESS=m` (9776),
>   `MLX4_INFINIBAND=m` (9794), `MLX5_INFINIBAND=m` (9795), `RDMA_RXE=m`
>   (9803), `INFINIBAND_IPOIB=m` (9805), `SUNRPC_XPRT_RDMA=m` (12017).
> - **NFS.** The mirror's `nfs-utils` is 3.2.1_2, its template's
>   version. Kernel: `NFS_FS=m` (11971), `NFSD=m` (11991).
> - **Containers.** `charliecloud-0.45.2_1` is on the mirror.
>
> What was checked and holds: `openmpi` 5.0.11_1 with the same
> `configure_args` (template lines 8-10, no fabric option); no `ucx`,
> `libfabric`, `mpich`, `mvapich*`, `perftest`, `lmod`,
> `environment-modules`, `apptainer` or `singularity` template; `munge`
> 0.5.15_4 and `rdma-core` 65.0_3 at the same revisions; `numa-nodes`,
> `rlimit-memlock` and `cpuset-partition` in slinit-service(5) at
> v4.23.1, which still does not mention Slurm; the `HPC / Compute`
> profile with the same arguments in slinstaller v2.12.0, and no PXE,
> netboot or Slurm in its source. Not opened for this update: the
> built `openmpi` package, and the `munge`, `rdma-core` and `nfs-utils`
> service files.

> **Update 2026-12-26.** Run again at slinit v4.24.1 and slpkgs `next`
> `dcb005b`: nothing this plan says about what exists today moved.
> `slurm-wlm` and `opensm` still ship no service file, and `git grep -il slurm
> v4.24.1 -- doc README.md` prints nothing.
> The kernel package is now `linux-next-full-7.3.0_22` (tag `nf19`);
> the values quoted here are at the same lines of its configuration
> ([the workloads plan](distribution-workloads.md)).

## Order of work, and why that order

1. **Decide which Slurm.** Void's `slurm-wlm` is 19.05.5.1. Whether to
   keep it, patch it or write a new template for a current release is
   a decision for the maintainer, and every later step depends on it:
   the service files, the `slurm.conf` shape and the MPI launch
   integration (PMIx) differ by release. This page does not assess
   what upstream ships today; that is part of the decision.
2. **Services.** `slurmd`, `slurmctld` and `slurmdbd`, and `opensm`,
   as slinit files beside the runit ones, following what `munge` and
   `nfs-utils` already do (`vsv` and `vslinit`). Then the munge story:
   one key for the cluster, a way to put it on every node with mode
   600, and a decision on whether munge is enabled by default.

   Needs step 1, because a service file describes a particular daemon.
   Test on one node with a controller and a compute daemon together;
   no RDMA hardware is needed yet.
3. **MPI fabric.** `ucx` and `libfabric` templates, Open MPI rebuilt
   against one of them, and a check of the built package for the
   fabric components (the check not done here). Verify with a two-node
   ping-pong benchmark; the OSU micro-benchmarks and Intel MPI
   Benchmarks are candidates, neither is packaged.

   Needs RDMA hardware, or soft-RoCE (`RDMA_RXE=m`) as a functional
   test only. Soft-RoCE says nothing about performance. This step does
   not need step 2 to start, because daemons can be started by hand on
   a test node; it needs step 2 to be done before step 4.
4. **A two-node test cluster, recorded under `config/`.** `slurm.conf`,
   munge key handling, `rdma`, NFS home, the benchmark command and its
   result with the commit of every package involved. This is the
   evidence the Goal asks for, and it needs 1 to 3. Nothing is called
   working before it exists.
5. **Many nodes.** `slinstaller --apply` from an `https://` URL exists
   and is the only provisioning path today. PXE and netboot do not
   exist, and are only worth building once step 4 shows what a node
   needs at first boot (the key, the node name, the kernel arguments).
6. **An HPC edition,** a named set of packages and services as the
   installer's `server` edition is, only after step 4. An edition
   written before a working cluster would list what we hope is needed.

The kernel profile is not a step: it exists, and what it should
contain (it does not compute `isolcpus`, and sets `mitigations=off`)
is judged by the measurement in step 4, not before it.

## What is deliberately not in scope

- Parallel file-system servers and clients such as Lustre and BeeGFS.
  No template exists, and the built config has no `LUSTRE` or `BEEGFS`
  option.
- GPU partitions and GPU-aware MPI. A GPU node is the
  [machine-learning plan](distribution-machine-learning-gpu-compute.md)'s
  subject; joining several to a cluster is out of scope there too.
- Schedulers other than Slurm (PBS, Flux, HTCondor): no templates.
- A realtime kernel. `PREEMPT_RT` is not in the built config, and an
  HPC node does not need it.
- Cluster management software above the node (provisioning databases,
  monitoring). `pdsh` has a template; nothing else was assessed.

## Known risks

- **The Slurm version and its security history are not assessed.** The
  shipped template is 19.05.5.1. Nobody has checked whether that
  version has known vulnerabilities or what the upgrade path costs.
  Until step 1 is done, nothing should be exposed to an untrusted
  network.
- **One maintainer, and inherited templates.** `rdma-core` is marked
  "Orphaned" in its template; `openmpi` and `slurm-wlm` carry Void
  maintainers. Which Sunlight edits exist beyond the `.slinit` files
  was not diffed against Void's packages.
- **RDMA hardware is needed to test most of this.** Soft-RoCE tests
  function, not performance. A step 3 result without real NICs must
  say so. The built kernel has no `IRDMA`, so some NICs are out until
  that is changed.

  > **Update 2026-12-24.** That is changed: the built config of the
  > published `linux-next-full-7.3.0_21` has
  > `CONFIG_INFINIBAND_IRDMA=m` (line 9792). No such NIC was tested.

- **`mitigations=off` is a security trade-off.** The profile turns off
  CPU-vulnerability mitigations. That may be acceptable on a closed
  cluster and is not on a shared one. The profile's own note says so;
  the plan has not measured what it buys.
- **The mirror lags.** `nfs-utils` on the mirror is older than its
  template, and `slurm-wlm` and `opensm` are absent. A test on an
  installed system tests the mirror, not `next`
  ([the mirror requirement](../requirements/slpkgs-mirror-not-behind-next.md)).

  > **Update 2026-12-24.** For these three it no longer lags:
  > `nfs-utils` 3.2.1_2, `slurm-wlm` 19.05.5.1_6 and `opensm` 3.3.24_1
  > are on the mirror at their templates' versions (the note under the
  > table above). The last sentence holds for any later change.
