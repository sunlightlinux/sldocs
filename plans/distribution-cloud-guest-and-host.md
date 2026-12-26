# Sunlight Linux in the cloud: as a guest, a virtualisation host and a container host

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.

None of the three roles below is met as a supported, tested
configuration. Packages and services exist for much of each; no
recorded run shows any role working end to end.

Every fact names the commit or tag it was read from: slpkgs `next` at
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs),
slinit [v4.16.0](https://github.com/sunlightlinux/slinit/tree/v4.16.0),
slinstaller [v2.11.0](https://github.com/sunlightlinux/slinstaller/tree/v2.11.0).

What the kernel, the mirror and slinit's resource controls give every
workload is in [the workloads plan](distribution-workloads.md) and is
not repeated here.

## Goal

Three roles, each with an end state someone can check.

1. **Guest.** A Sunlight image boots on a KVM/QEMU cloud, reads the
   instance's metadata (hostname, SSH keys, network configuration) and
   grows its root filesystem to the disk it was given. Checked by
   booting the image under QEMU with a NoCloud seed and reading the
   hostname, the authorised keys and the size of `/` afterwards.
2. **Virtualisation host.** A Sunlight machine starts a KVM guest
   through libvirt, and one through Incus, from services under slinit,
   with no Void runit file involved.
3. **Container host.** A Sunlight machine runs a container under
   podman, under docker, and a pod under kubelet, from services under
   slinit, with the cgroup controllers each runtime asks for.

### What exists towards it today

| Area | State on 2026-12-09 | Evidence |
|---|---|---|
| Cloud-init | No package. `shinit` 0.2.0_2 is "Minimalist approach to cloud-init style provisioning"; its slinit service runs once per machine, is not enabled by default, and which metadata sources it reads is not verified | [shinit template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/shinit/template), [service](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/shinit/files/shinit.slinit); `git ls-tree --name-only 0311c30 srcpkgs/ \| grep -x srcpkgs/cloud-init` prints nothing |
| Growing the root | `cloud-guest-utils` 0.33_4 has a `resize-root` service, enabled by the template but a no-op unless `ENABLE_ROOT_GROWPART` is set in `/etc/default/growpart`; the shipped line is commented out. It resizes ext, f2fs and xfs; btrfs is not handled | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/cloud-guest-utils/template) (line 18), [`growpart.default`](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/cloud-guest-utils/files/growpart.default) |
| Guest agent | `qemu-ga` is a dependency of `sunlight-base` 0.1_8 and the qemu template enables its service on install. The service starts only if `/dev/virtio-ports/org.qemu.guest_agent.0` exists | [`sunlight-base` template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/sunlight-base/template) (lines 19-26), [qemu template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/qemu/template) (lines 165-166), [`qemu-ga.slinit`](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/qemu/files/qemu-ga.slinit) |
| Seed tooling | `cloud-localds` is in the `cloud-image-utils` subpackage of `cloud-guest-utils` | [template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/cloud-guest-utils/template) (lines 30-34) |
| Image output | slinstaller consumes images: `image:` (tar or squashfs root) with `image-sha256`, and `disk-image:` (a whole-disk image) with `disk-image-sha256`. It does not produce a cloud image and has no cloud-init or seed support; a search of its README, CHANGELOG and `doc/` for `cloud-init`, `cloud image` and `growpart` finds nothing | [doc/config.md, lines 298-307 and 370-380](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/doc/config.md) |
| Provider agents | Packaged, none enabled by default: `GCP-Guest-Environment` (a 2019 snapshot, 20191210_8; whether it works on today's kernel is not verified), `open-vm-tools`, `spice-vdagent`, VirtualBox guest additions | `git ls-tree -r --name-only 0311c30 srcpkgs/GCP-Guest-Environment srcpkgs/open-vm-tools` |
| KVM host | `qemu` 11.1.3_5 (template; the [mirror's version](distribution-workloads.md#packages-template-mirror-or-void) is the same), `libvirt` 12.10.0_2 (the mirror has an older one, see the same table), `swtpm`, `virtiofsd`, `edk2-ovmf`, `virt-manager`; kernel `KVM=m`, `KVM_INTEL=m`, `KVM_AMD=m`, `VHOST_NET=m` | built config, lines 845-847 and 9361; [libvirt template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/libvirt/template) |
| libvirt services | 14 `.slinit` files (`libvirtd` and thirteen `virt*d`); none starts by default (each says "Not started by default"); no run of a guest under them is recorded | `git ls-tree -r --name-only 0311c30 srcpkgs/libvirt/files \| grep -c '\.slinit$'` prints 14 |
| Xen, Incus, LXC | `xen` 4.19.1_4 (3 services), `incus` 7.6.0_2 (2), `lxc` 7.0.0_2 and `lxcfs` (1 each), `lxd` 5.20_4 (1); none starts by default. `qemu` is built with `-Dxen=disabled` | [xen files](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/xen/files), [incus files](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/incus/files); built config line 435 (`XEN_DOM0=y`) |
| Container engines | `podman` 6.1.4_3, `containerd` 2.3.8_2, `moby` 29.10.1_3, `kubernetes` 1.37.0_3, `crun` 1.31_1, `runc` 1.6.0_1. Services: `podman` (API socket) and `podman-docker`, `containerd`, `docker`, and five Kubernetes ones (`kube-apiserver`, `kube-controller-manager`, `kube-scheduler`, `kube-proxy`, `kubelet`). `cri-o` 1.36.3_2 has no service; the umbrella lists it among [the daemons without one](distribution-workloads.md#services-voids-runit-files-and-sunlights-slinit-files) | [moby files](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/moby/files), [kubernetes files](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/kubernetes/files); `git ls-tree -r --name-only 0311c30 srcpkgs/cri-o \| grep files` prints nothing |
| Docker's cgroup | The `docker` service sets `cgroup = /sys/fs/cgroup/docker.service` and `delegate = cpu cpuset io memory pids hugetlb`, because dockerd judges swap-limit support from the cgroup it runs in | [`docker.slinit`](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/moby/files/docker.slinit) |
| slinit inside containers | `slinit -o` is container mode for PID 1 in Docker, LXC or Podman. `tests/container` has 36 case files and `tests/k8s` 10; both run slinit **as the container's** PID 1. They test slinit as a container's init, not Sunlight as a container host | [slinit(8), `--container`](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit.8.md), [tests/container](https://github.com/sunlightlinux/slinit/tree/v4.16.0/tests/container/cases), [tests/k8s](https://github.com/sunlightlinux/slinit/tree/v4.16.0/tests/k8s/cases) |
| Delegation and notify | `delegate` (since 2.6.0), `delegate-subgroup` (since 4.10.0) and `ready-notification = sd-notify` (since 4.1.0) exist. Whether podman or conmon work with slinit's sd_notify is **not tested**; no test or document in slinit v4.16.0 mentions conmon | [slinit-service(5)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-service.5.md) (lines 1934, 2640, 2679), [sd-notify.md](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/sd-notify.md); `git grep -il conmon v4.16.0 -- tests doc README.md` prints nothing |

> **Update 2026-12-24.** The table was read again against slpkgs `next`
> at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> the Sunlight mirror, the built config of the published
> `linux-next-full-7.3.0_21` package (tag `nf18`) and slinit v4.23.1;
> how the first three were read is in the workloads plan's notes of
> this date under
> [the kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)
> and [packages](distribution-workloads.md#packages-template-mirror-or-void).
> No role has a recorded run in this repository. The rows that moved:
>
> - **Growing the root.** `cloud-guest-utils` is 0.34_2, in the
>   template and on the mirror. What the row says of it holds:
>   `vslinit resize-root enable` is still line 18, the
>   `ENABLE_ROOT_GROWPART` line of `growpart.default` is still
>   commented out, and the run script still resizes ext, f2fs and xfs
>   only.
> - **Image output.** A second tool makes images now.
>   [sldist](https://github.com/sunlightlinux/sldist/blob/0ea77f32c09cc491ff5c80aa5c0830123736371b/README.md)
>   builds from an `image.yaml` a live ISO (`live-minimal`,
>   `live-kde-minimal`), a container image as an OCI archive
>   (`container-base`: the base userland and xbps, no kernel and no
>   init) and a WSL distribution (`wsl-base`). Its image types are
>   `iso`, `oci` and `wsl`; none is a disk image for a cloud, and the
>   word `cloud` appears nowhere in its README, definitions, overlays
>   or source (`grep -rni cloud`). So the row's conclusion holds:
>   nothing produces a cloud guest image. `container-base` is Sunlight
>   *as* a container, which is none of this plan's three roles.
> - **KVM host.** `qemu` 11.1.3_6 and `libvirt` 12.10.0_2, each the
>   same in the template and on the mirror, so the mirror's `libvirt`
>   is no longer the older one. Kernel: `KVM=m`, `KVM_INTEL=m`,
>   `KVM_AMD=m` (built config lines 898, 901, 905), `VHOST_NET=m`
>   (10121).
> - **Xen, Incus, LXC.** Same versions; `XEN_DOM0=y` is line 465.
> - **Container engines.** `moby` 29.10.2_2, `crun` 1.32_1, `runc`
>   1.6.1_1; the others as in the row. `cri-o` 1.36.3_2 is on the
>   Sunlight mirror now and still has no service: its template's
>   directory holds only `template`, and the published package has no
>   file under `usr/lib/slinit.d` or `etc/sv` (`bsdtar -tf`).
> - **slinit inside containers.** At v4.23.1 `tests/container/cases`
>   has 37 files and `tests/k8s/cases` 10; they still test slinit as a
>   container's init.
>
> Checked and unchanged: no `cloud-init` template; `shinit` 0.2.0_2,
> not started by default; `qemu-ga` in `sunlight-base` 0.1_8 and
> `vslinit qemu-ga enable` in the qemu template (line 166);
> `cloud-localds` in `cloud-image-utils`; `GCP-Guest-Environment`
> 20191210_8; the 14 libvirt `.slinit` files; `-Dxen=disabled`;
> `docker.slinit`'s `cgroup` and `delegate` lines; `delegate`,
> `delegate-subgroup` and `ready-notification` in slinit-service(5) at
> v4.23.1, where `git grep -il conmon v4.23.1 -- tests doc README.md`
> still prints nothing; what the next paragraph says of `slinit-nspawn`
> and `slinit-machinectl`, in their manuals at v4.23.1; and in
> slinstaller v2.12.0, the `image:` and `disk-image:` keys, the
> *Containers / Cloud* profile at line 224, and no `cloud-init`, `cloud
> image` or `growpart` anywhere in the tree. Not checked: which
> metadata sources `shinit` reads, `open-vm-tools`, `spice-vdagent` and
> the VirtualBox additions, `swtpm`, `virtiofsd`, `edk2-ovmf`,
> `virt-manager`, and the service counts of Xen, Incus, LXC and LXD.

>
> **Update 2026-12-26.** At v4.24.1 `tests/container/cases` has 38
> files (`38-writable-cgroup.sh` is new: slinit as PID 1 of a
> container whose cgroup it may write) and `tests/k8s/cases` 10. The
> search for conmon gives the same answer (`git grep -il conmon
> v4.24.1 -- tests doc README.md` prints nothing). v4.24.0 lets
> `slinit-journald` serve systemd-journald's client sockets, off by
> default, which podman's `journald` log driver can write to
> (slinit-journald(8) at v4.24.1); that is logging, not the conmon
> and readiness item this plan lists. The kernel values this plan
> quotes are the same in the published `nf19` configuration
> ([the workloads plan](distribution-workloads.md)).

Two slinit tools have names that suggest more than they do.

- `slinit-nspawn` launches a root filesystem as a slinit container in
  new namespaces and registers it; it must run as root, sets up no
  cgroup, has no D-Bus and no networkd/resolved bridge, and filters
  system calls only on x86-64
  ([slinit-nspawn(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-nspawn.8.md)).
- `slinit-machinectl` reads and edits a registry of plain files in
  `/run/slinit/machines/`: its commands are `register`, `unregister`,
  `list`, `status` and `show`, and none starts or stops a machine
  ([slinit-machinectl(8)](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-machinectl.8.md)).

Neither is a way to run OCI containers.

#### Kernel facts specific to the cloud roles

Read from the built config, the `/boot` file of the published
`linux-next-full-7.3.0_7` package (the method is in
[the workloads plan](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)),
by `grep -nE '^(# )?CONFIG_<name>[ =]'`:

| Symbol | Value (line) | Matters for |
|---|---|---|
| `ENA_ETHERNET` | `=m` (3348) | AWS network |
| `GVE` | `# CONFIG_GVE is not set` (3446) | Google gVNIC: a guest on a gVNIC-only instance type has no driver |
| `MICROSOFT_MANA`, `HYPERV` | `=m` (3554), `=y` (9370) | Azure |
| `VDPA` | `# CONFIG_VDPA is not set` (9356) | vDPA offload: absent |
| `VIRTIO_PCI`, `VIRTIO_BLK`, `VIRTIO_NET`, `VIRTIO_CONSOLE` | all `=m` (9344, 2771, 3276, 4728) | guest on KVM; `=m` means the initramfs must carry them |

> **Update 2026-12-24.** In the built config of the published
> `linux-next-full-7.3.0_21` package (tag `nf18`), read the same way,
> four of these values moved:
>
> | Symbol | Value (line) on 2026-12-24 | Was |
> |---|---|---|
> | `GVE` | `=m` (3674) | not set: Google's gVNIC has a driver now |
> | `VDPA` | `=m` (10102) | not set |
> | `VIRTIO_PCI` | `=y` (10087) | `=m` |
> | `VIRTIO_CONSOLE` | `=y` (5019) | `=m` |
>
> Unchanged, at new lines: `ENA_ETHERNET=m` (3573), `MICROSOFT_MANA=m`
> (3784), `HYPERV=y` (10131), `VIRTIO_BLK=m` (2967), `VIRTIO_NET=m`
> (3493). The disk and network drivers of a KVM guest are therefore
> still modules that the initramfs must carry.

AppArmor, lockdown and slinstaller's *Hardened (AppArmor)* profile are
in [the hardened profile](distribution-hardened-profile.md).

The installer's *Containers / Cloud* profile
([`fullscreen_kernel.go`, line 224](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/pkg/tui/fullscreen_kernel.go))
sets `cgroup_no_v1=all`, `cgroup_enable=memory` and `swapaccount=1`; no
run of a container runtime under it is recorded.

## Order of work, and why that order

1. **A guest image that boots under QEMU, by hand.** Smallest role, and
   testable without a cloud: build a disk with `slinstaller` (whether
   it can install into a raw disk file, rather than a block device, is
   the first thing to find out), boot it under QEMU with OVMF and
   virtio, and write down what is missing. First, because every later
   step needs an image to boot.
2. **Decide how metadata is read.** The options are a port of
   cloud-init, `shinit`, or an own small provisioner; the decision
   needs two measurements, both taken on step 1's image: what `shinit`
   reads (not verified today), and what a NoCloud seed made by
   `cloud-localds user-data meta-data` is read by. Until it is made,
   hostname, keys and network cannot be set from outside the image.
   Depends on step 1; blocks step 3's checks and every provider image.
3. **Grow the root, and the guest agent, in that image.** Enable
   `ENABLE_ROOT_GROWPART`, boot on a disk larger than the image, check
   `df /`. Decide the filesystem first: `resize-root` does not handle
   btrfs. Depends on step 1; the check of the seed is step 2's.
4. **Host roles.** On a machine with `KVM` available: start a guest
   under `virtqemud` and under `incus`, from services, then under Xen
   if it is wanted at all. Independent of steps 1 to 3 except that the
   step 1 image is a guest to run. Republishing `libvirt` on the
   mirror (the umbrella's first step) comes before this one, so the
   run uses what users get.

   > **Update 2026-12-24.** The mirror has `libvirt` 12.10.0_2, its
   > template's version (the note under the table above). No guest
   > has been run under it that this repository records.

5. **Container host checks, in order of cost.**

   - (a) podman as a service: run a container with `crun` and with
     `runc`, and see whether conmon needs `sd_notify` at all; this is
     the open question in the table.
   - (b) Delegation: run a container with a memory and a pids limit
     under `docker`, and under `kubelet`, and read the cgroup files,
     because dockerd's swap check shows the runtime decides from the
     cgroup it sits in.
   - (c) A kubelet with a container runtime: `cri-o` needs a service
     first (the umbrella's step 4).

   Depends on none of the guest work.
6. **Images per provider, last.** One per provider that is wanted (a
   KVM cloud first, then AWS and Azure, whose drivers are built; GCP
   needs `GVE` or an image restricted to instance types with another
   NIC). Last, because each repeats steps 1 to 3 with that provider's
   metadata service, and the decision in step 2 is what they share.

   > **Update 2026-12-24.** `GVE` is built now (`CONFIG_GVE=m`, the
   > note under the kernel table above), so GCP no longer needs a
   > kernel change first. The order is unchanged.

## What is deliberately not in scope

- **A cloud marketplace listing, an image signing scheme, or a published
  image.** This plan stops at an image that boots and provisions in the
  lab.
- **Proprietary cloud agents beyond what is packaged.** No agent is
  written here; `GCP-Guest-Environment` and the VMware and VirtualBox
  agents are only listed.
- **A hardening claim.** That is
  [the hardened profile](distribution-hardened-profile.md).
- **Orchestrators other than what is packaged.** No k3s, k0s, rke2,
  kubeadm, buildkit, Kata or Firecracker package exists at `0311c30`;
  this plan does not add them (`git ls-tree --name-only 0311c30
  srcpkgs/ | grep -iE '/(k3s|k0s|rke2|kubeadm|buildkit|kata(-.*)?|firecracker)$'` prints
  nothing).
- **Architectures other than x86_64**, as in the umbrella.
- **GPU passthrough and live migration**, beyond what the umbrella
  lists.

## Known risks

- **The metadata decision can double the work.** A cloud-init port
  brings Python and a large surface; `shinit` is small and its sources
  are unknown; an own tool is code to maintain. Step 2 exists so this
  is chosen by measurement and not by habit.
- **`=m` virtio drivers.** The built config has the virtio drivers as
  modules. An image whose initramfs lacks them does not find its root
  on a cloud. Whether the installer's initramfs carries them is not
  verified; step 1 finds out.

  > **Update 2026-12-24.** Two of the four are built in now
  > (`VIRTIO_PCI=y`, `VIRTIO_CONSOLE=y`); `VIRTIO_BLK` and `VIRTIO_NET`
  > are still modules, so the risk stands for the disk and the network
  > (the note under the kernel table above).

- **Void's runit files remain.** The packages above that have a
  `.slinit` file mostly still ship their runit directory under `/etc/sv`
  (`cloud-guest-utils` ships a runit core-service in
  `/etc/runit/core-services` instead).

  What starts at boot is a service linked into
  `/usr/lib/slinit.d/boot.d` (what `vslinit ... enable` does) or into
  `/etc/slinit.d/boot.d` (what `slinitctl enable` does; see
  [the workloads plan](distribution-workloads.md#services-voids-runit-files-and-sunlights-slinit-files));
  whether anything on an installed system still reads `/etc/sv` was not
  checked, and step 4 should look.
- **The mirror pins `libvirt`.** A host tested on Void's or the
  template's build is not the build a user installs; see the umbrella
  and [the mirror requirement](../requirements/slpkgs-mirror-not-behind-next.md).

  > **Update 2026-12-24.** Not today: the mirror's `libvirt` is
  > 12.10.0_2, its template's version at `362e7f2`.

- **Tests that look relevant are not.** The slinit container and
  Kubernetes tests are slinit's own; a pass there says nothing about
  Sunlight as a container host.
- **One maintainer.** Three roles, six workloads (see the umbrella);
  the container and virtualisation roles can wait on the guest image
  without loss, and that is why it is first.
