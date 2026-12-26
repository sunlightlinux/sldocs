# Sunlight Linux for machine learning: GPU compute for training and inference

**Status:** active · **Horizon:** none set. A snapshot on 2026-12-09.
Not met: no GPU computation has been run on a Sunlight system, and no
machine-learning framework that uses a GPU is packaged.

Machine learning is one of the workloads the maintainer named on
2026-12-09; what it shares with the others (the built kernel, which
repository a package comes from, slinit's resource controls) is in
[the workloads plan](distribution-workloads.md) and is not repeated
here. This plan is about the GPU: the driver, the compute runtime, and
the framework above them. Serving a model as a service of the running
system is in [the AI plan](distribution-ai-on-the-running-system.md).

## Goal

When this plan is done, an x86_64 machine installed from Sunlight with
an NVIDIA or an AMD GPU:

- loads the GPU's compute driver on Sunlight's kernel, from packages
  `xbps-install` can fetch, with the steps written down;
- runs one training step and one inference pass of a named model on the
  GPU, with the time of each recorded under `config/` beside the
  versions of the kernel, driver, runtime and framework;
- does it again after a kernel update, or the plan says which update
  broke it.

### What exists towards it today

Versions are from slpkgs `next` at
[`0311c30`](https://github.com/sunlightlinux/slpkgs/tree/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs);
which repository each one installs from is in
[the workloads plan's package table](distribution-workloads.md#packages-template-mirror-or-void).
Kernel symbols are from the configuration of the published
`linux-next-full-7.3.0_7` package, read as
[the workloads plan describes](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)
("built config, line N").

| Area | State on 2026-12-09 | Evidence |
|---|---|---|
| NVIDIA driver | `nvidia` 620.85.02 is a `repository="nonfree"` template: it repackages NVIDIA's `.run` installer. `nvidia-dkms` builds the open kernel modules shipped in it (`kernel-open/`) with DKMS; there is no separate `nvidia-open` package. The Sunlight mirror has no `nonfree` repository, so the driver comes from Void's build (`void-repo-nonfree` enables it), revision 1, whose `nvidia-powerd` has only the runit service; the slinit service Sunlight's template adds (revision 2, lines 209-210) reaches no user; slinstaller never enables it (no `nonfree` in its source at v2.11.0) | [nvidia/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/nvidia/template) |
| Building it for Sunlight's kernel | DKMS needs the kernel's headers: `linux-next-full-headers` 7.3.0_7 is on the Sunlight mirror, and its template installs `objtool` for exactly this ("needed to build external modules with dkms"). `dkms` itself comes from Void. **Whether `nvidia-dkms` 620.85.02 builds against 7.3.0 was not tested.** Built config: `CONFIG_MODULE_SIG=y` (1077), `# CONFIG_MODULE_SIG_FORCE is not set` (1078), so an unsigned module loads without lockdown; with `lockdown=integrity` it does not, and no key a user could sign with is trusted: see [the hardened profile, Lockdown](distribution-hardened-profile.md#what-exists-towards-it-today) | [linux-next-full/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/linux-next-full/template) |
| CUDA | The driver package carries the CUDA *driver* library (`libcuda.so`) and MPS; the CUDA toolkit, cuDNN and NCCL have no template | `git ls-tree` of `srcpkgs/` at `0311c30`: no `cuda*`, `cudnn`, `nccl` |
| NVIDIA in containers | `nvidia-container-toolkit` and `libnvidia-container` 1.17.5 are templates (main repository, x86_64), not on the Sunlight mirror, on Void's | [nvidia-container-toolkit/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/nvidia-container-toolkit/template) |
| NVIDIA around the driver | slinit-logind implements elogind's `HandleNvidiaSleep=` (tells the driver around suspend); slinstaller has a kernel profile *NVIDIA GPU (proprietary)* that blocks nouveau and sets `nvidia-drm.modeset=1` | [slinit-logind(8) at v4.16.0](https://github.com/sunlightlinux/slinit/blob/v4.16.0/doc/man/slinit-logind.8.md), [kernel profiles](https://github.com/sunlightlinux/slinstaller/blob/v2.11.0/pkg/tui/fullscreen_kernel.go) |
| AMD kernel side | In the built kernel: `CONFIG_DRM_AMDGPU=m` (7009), `CONFIG_HSA_AMD=y` (7030, the KFD that ROCm uses), `CONFIG_HSA_AMD_SVM=y` (7031), `CONFIG_HMM_MIRROR=y` (1350), `CONFIG_DEVICE_PRIVATE=y` (1352) | built config |
| AMD user space | Of ROCm only `ROCm-SMI` 7.0.1 has a template (on the Sunlight mirror). No HIP, no ROCm runtime, no ROCm OpenCL. slinstaller's *AMD Instinct (GPU compute)* profile exists | `git ls-tree` of `srcpkgs/` at `0311c30`: no `hip*`, `rocm-*` but `ROCm-SMI` |
| Intel | `CONFIG_DRM_XE=m` (7136), `CONFIG_DRM_I915=m` (7053), and the NPU driver `CONFIG_DRM_ACCEL_IVPU=m` (7298) are built; level-zero, the compute runtime and oneAPI have no template. `# CONFIG_DRM_ACCEL_AMDXDNA is not set` (7296): AMD's NPU has no driver | built config |
| Vendor-neutral compute | `ocl-icd` 2.3.5 (OpenCL loader), Mesa 26.2.8 with `mesa-opencl` (rusticl), `vulkan-loader` 1.4.363.0 are on the Sunlight mirror; `clinfo` on Void's. `ggml` 1.2.0 is built with `-DGGML_VULKAN=ON` and no CUDA or HIP backend | [ggml/template](https://github.com/sunlightlinux/slpkgs/blob/0311c30979852b5c15186c8953059bda91d64b68/srcpkgs/ggml/template) |
| Frameworks | `python3-numpy` 2.5.3 and `jupyterlab` 4.6.6 are on the Sunlight mirror; `python3-scipy`, `-scikit-learn`, `-pandas` on Void's. PyTorch, TensorFlow, JAX and ONNX Runtime have no template | `git ls-tree` of `srcpkgs/` at `0311c30`: no `python3-torch*`, `python3-tensorflow`, `python3-jax`, `onnxruntime` |
| Peer-to-peer between devices | `# CONFIG_PCI_P2PDMA is not set` (2353) | built config |
| Giving a service the GPU | slinit can confine a service's device access and grant it named devices (`device-policy`, `device-allow`; [the workloads plan's table](distribution-workloads.md#slinit-the-resource-controls-every-workload-uses)); no Sunlight service uses it for a GPU yet | slinit-service(5) at v4.16.0 |

> **Update 2026-12-24.** The table was read again against slpkgs `next`
> at
> [`362e7f2`](https://github.com/sunlightlinux/slpkgs/tree/362e7f2fbaea0a8687753f8f6df419d1bbf9a2d5/srcpkgs),
> the Sunlight mirror and the built config of the published
> `linux-next-full-7.3.0_21` package (tag `nf18`); how each was read is
> in the workloads plan's notes of this date under
> [the kernel](distribution-workloads.md#the-kernel-what-is-built-not-only-what-is-configured)
> and [packages](distribution-workloads.md#packages-template-mirror-or-void).
> No GPU computation has been run that this repository records; what
> moved is where packages come from and a few kernel symbols:
>
> - **NVIDIA driver.** The Sunlight mirror has a `nonfree`
>   subrepository now, with Sunlight's build of `nvidia` and
>   `nvidia-dkms` 620.85.02_3 (the template is revision 3;
>   `vslinit nvidia-powerd` is its line 210), and the published `nvidia`
>   package contains `usr/lib/slinit.d/nvidia-powerd`. It still reaches
>   a user only if they add that repository by hand:
>   `void-repo-nonfree` at `362e7f2` writes Void's `nonfree` URL, and
>   slinstaller v2.12.0 has no `nonfree` in its source. The evidence is
>   in [the workloads plan's risk note](distribution-workloads.md#known-risks).
> - **Building it for Sunlight's kernel.** `linux-next-full-headers`
>   7.3.0_21 and `dkms` 3.3.0_1 are both on the Sunlight mirror, so
>   `dkms` no longer comes from Void. The headers' template still
>   installs `objtool` (line 297). Whether `nvidia-dkms` 620.85.02
>   builds against this kernel was not tested for this update either.
>   Built config: `CONFIG_MODULE_SIG=y` (1142),
>   `# CONFIG_MODULE_SIG_FORCE is not set` (1143).
> - **NVIDIA in containers.** `nvidia-container-toolkit` and
>   `libnvidia-container` 1.17.5_2 are on the Sunlight mirror.
> - **AMD kernel side.** Same values, new lines:
>   `CONFIG_DRM_AMDGPU=m` (7506), `CONFIG_HSA_AMD=y` (7529),
>   `CONFIG_HSA_AMD_SVM=y` (7530), `CONFIG_HMM_MIRROR=y` (1423),
>   `CONFIG_DEVICE_PRIVATE=y` (1425).
> - **Intel, and AMD's NPU.** `CONFIG_DRM_XE=m` (7835),
>   `CONFIG_DRM_I915=m` (7599), `CONFIG_DRM_ACCEL_IVPU=m` (8007) as
>   before; `CONFIG_DRM_ACCEL_AMDXDNA=m` (8004), so AMD's NPU driver is
>   built now. No user space for either NPU was looked for.
> - **Vendor-neutral compute.** On the Sunlight mirror: `ocl-icd`
>   2.3.5_1, `mesa-opencl` 26.2.8_2, `vulkan-loader` 1.4.370.0_1, and
>   now `clinfo` too. `ggml` is 1.3.0 in the template and on the
>   mirror, still built with `-DGGML_VULKAN=ON` and no CUDA or HIP
>   option (template lines 6-7).
> - **Frameworks.** `python3-scipy`, `python3-scikit-learn` and
>   `python3-pandas` are on the Sunlight mirror now. Still no template
>   whose name contains `torch`, `tensorflow`, `jax` or `onnx` as a
>   framework (`NoiseTorch`, `mathjax` and `mathjax2` are the only
>   matches).
> - **Peer-to-peer between devices.** `CONFIG_PCI_P2PDMA=y` (2429).
>
> Checked and unchanged: no `cuda*`, `cudnn`, `nccl`, `hip*` or `rocm-*`
> template but `ROCm-SMI` (7.0.1_1, on the mirror), no `nvidia-open`
> package, the *NVIDIA GPU (proprietary)* and *AMD Instinct (GPU
> compute)* profiles in slinstaller v2.12.0, `HandleNvidiaSleep=` in
> slinit-logind(8) and `device-policy` and `device-allow` in
> slinit-service(5) at v4.23.1. Not checked: whether a Sunlight service
> now uses `device-allow` for a GPU, and level-zero, the compute
> runtime and oneAPI beyond the absence of templates named
> `level-zero*`, `oneapi*` and `intel-compute*`.

> **Update 2026-12-26.** Run again at slinit v4.24.1 and slpkgs `next`
> `dcb005b`: nothing this plan says about what exists today moved.
> No framework, CUDA or ROCm template was added, and
> `linux-next-full-headers` follows the kernel at 7.3.0_22.
> The kernel package is now `linux-next-full-7.3.0_22` (tag `nf19`);
> the values quoted here are at the same lines of its configuration
> ([the workloads plan](distribution-workloads.md)).

So the kernel side is in place for AMD and Intel, the NVIDIA kernel
module has a build path that has not been run, and above the driver
there is nothing GPU-specific except Vulkan and OpenCL.

## Order of work, and why that order

The principle: **package natively only what must match the kernel; take
the rest from containers first.** The driver is bound to the kernel
and has to be Sunlight's concern. A framework is bound to the driver's
user-space API, ships its own CUDA or ROCm libraries in the images its
vendors publish, and is a very large packaging effort; containers give
a measured result long before native packages could.

1. **Build `nvidia-dkms` against `linux-next-full-headers` on a real
   NVIDIA machine** and record the result, including a failure. This is
   the first step because nothing else on NVIDIA works without it, and
   because the outcome is not known: the driver and the kernel move on
   separate schedules.
2. **The container path on NVIDIA**: Podman (on the Sunlight mirror
   with a slinit service) with `nvidia-container-toolkit`, running a
   CUDA image's `nvidia-smi`, then one PyTorch training step and one
   inference pass in a vendor image, timed. Records the first number
   the goal asks for, without packaging CUDA or PyTorch.
3. **The container path on AMD**: a ROCm image given `/dev/kfd` and
   `/dev/dri`. The kernel side exists (table above), so this tests
   only user space; it comes after NVIDIA because ROCm's supported-GPU
   list is narrower and the test machine has to be on it.
4. **A slinit service that holds a GPU**: a Jupyter or inference service
   with `device-policy = closed` and `device-allow` for exactly the GPU's
   nodes, plus memory limits, written as an example and tested; this is
   where Sunlight differs from a distribution that leaves device access
   to the container runtime alone.
5. **Then decide native packages**, from what steps 2-4 show is missing:
   candidates are the ROCm runtime and a PyTorch built against it, or
   only the toolkit pieces that containers cannot carry. Deciding before
   step 2 would be guessing.
6. **Publish the driver path**: whether `nvidia-container-toolkit` and
   `dkms` should come from the Sunlight mirror rather than Void's, and
   whether slinstaller's NVIDIA profile should also offer to enable the
   `nonfree` repository.

## What is deliberately not in scope

- **Packaging the CUDA toolkit, cuDNN or NCCL.** Vendor container images
  carry them, matched to each other; their licences, which differ from
  one to the next, were not reviewed for this plan.
- **Training across machines.** A cluster of GPU nodes is the HPC
  plan's scheduler and fabric plus this plan's node; it is not planned
  here.
- **NPUs.** Intel's driver is built and has no user space; AMD's has
  no driver. Neither is planned until a GPU path works.

  > **Update 2026-12-24.** AMD's is built now:
  > `CONFIG_DRM_ACCEL_AMDXDNA=m` (line 8004 of the built config of
  > `linux-next-full-7.3.0_21`). The scope is unchanged.

- **Model serving as a system service**: [the AI plan](distribution-ai-on-the-running-system.md).

## Known risks

- **The NVIDIA driver can lag the kernel.** Sunlight's kernel follows a
  rolling upstream (see the
  [audio/video and server plan](distribution-pro-audio-video-and-enterprise-server.md));
  a new kernel can break the DKMS build until NVIDIA supports it. Step 1
  is repeated after every kernel update for that reason.
- **Two repositories for one stack.** The driver comes from Void's
  `nonfree`, its headers from Sunlight's mirror, DKMS from Void's main
  repository: a mismatch between them is a broken GPU after an update,
  and nothing checks it today.

  > **Update 2026-12-24.** All three can come from Sunlight's mirror
  > now: the headers and `dkms` from its main repository, the driver
  > from its `nonfree` subrepository, if the owner adds that one by
  > hand (the note under the table above). With `void-repo-nonfree`
  > the driver is still Void's. Nothing was found that checks the
  > three against each other; that was not searched for beyond the
  > templates named here.

- **Secure Boot and lockdown.** Under `lockdown=integrity` a DKMS-built
  module cannot load today ([the hardened profile](distribution-hardened-profile.md#order-of-work-and-why-that-order),
  step 6). Without lockdown it loads unsigned, tainting the kernel,
  since this build forces neither module signatures (1078) nor lockdown
  (`LOCK_DOWN_KERNEL_FORCE_NONE`, 11440); in mainline Linux, Secure Boot
  by itself does not turn lockdown on (distributions that do so carry
  their own patch), and whether this kernel carries one was not
  checked.

  > **Update 2026-12-24.** In the built config of
  > `linux-next-full-7.3.0_21` the two symbols have the same values at
  > lines 1143 and 12169. What changed around them is in
  > [the hardened profile's notes of this date](distribution-hardened-profile.md#what-exists-towards-it-today):
  > `CONFIG_SECONDARY_TRUSTED_KEYRING=y` and
  > `CONFIG_INTEGRITY_MACHINE_KEYRING=y` are set. Whether that lets a
  > DKMS-built module load under `lockdown=integrity` was not tested.
  > On the Secure Boot patch: slkernel's
  > [PATCHES.md](https://github.com/sunlightlinux/slkernel/blob/5d64fdd0ae4dfd9675d166b02aa617a045414c79/PATCHES.md)
  > has no line matching `lock.?down` or `secure.?boot` (`grep -ciE`
  > prints 0); the kernel source itself was not read.

- **Hardware.** Every step needs a real GPU of the right vendor; none is
  recorded as available for this work.
