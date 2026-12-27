# SDDM's X server kept the display after login: it had started before the second graphics card appeared

**Found:** 2026-12-27, on a laptop with two graphics cards, from three
logins that froze and a capture script left running across reboots ·
**Fixed in:** slpkgs
[`b1fe8fc04440`](https://github.com/sunlightlinux/slpkgs/commit/b1fe8fc04440fdc7321dc74391117309032db7fa),
package `sddm` 0.21.0_8, published on the Sunlight mirror on 2026-12-27
at 15:26 UTC. The same wait went into gdm and lightdm later that day
([below](#the-other-display-managers)).

**Status of the fix:** two changes. The first, above, is a way around
a defect in the X server, in the display managers' start scripts. The
second is a patch to the server itself, in `xorg-server` 21.1.26_2,
published on 2026-12-27 at 16:40 UTC
([The X server](#the-x-server)); until then this paragraph said the
server was unchanged. No report was sent to the server's authors. The
patched server had not been started on a machine with a display when
this was written. What was and was not observed is listed under
[Cause](#cause) and at [the end](#what-is-not-established).

## Symptom

A laptop with an AMD and an NVIDIA graphics card, SDDM's greeter on X11
and a Plasma Wayland session, the compositor told to use the AMD card.
Three times in one afternoon (13:47, 14:57 and 15:10 UTC), after the
password and Enter, the greeter's picture stayed on the screen. No key
did anything, the switch to another VT included. The power button
turned the machine off cleanly, so it was running. Most logins that
day worked; once five reboots in a row did.

Nothing complained where one looks first:

- `sddm.log` of a frozen boot was the same as a good boot's.
- The journal had no line from `pam_slinit.so`, and the session was
  registered: `slinit-loginctl` showed the user's session active on VT
  3, the VT in front.
- The processes of the Plasma session were running.

What did complain was the compositor, in a file under the user's home
that the next login overwrites (`wayland-session.log`), read for the
second freeze:

    kwin_core: Failed to open /dev/dri/card1 device (/dev/dri/card1: drm set-master: device or resource busy)

18 times, then `kwin_wayland_drm: Failed to open drm device` and
`qt.qpa.wayland: There are no outputs`. For the third freeze,
slinit-logind run with `--debug` showed the other end of it:
`TakeDevice 226:1` answered `EBUSY` 18 times, where a good boot has
one `TakeDevice 226:1 … ok`.

## Cause

The greeter's X server had started before the NVIDIA card's DRM device
existed, and an X server that gains a card while running did not give
up the card it was drawing on when it left its VT.

Observed, for the third freeze, by comparing its X log with the log of
the boot before it, which was a good one:

- Good boot: the server lists both cards as it starts
  (`xfree86: Adding drm device (/dev/dri/card0)`, then card1).
- Frozen boot: it starts with `/dev/dri/card1` only; card0 comes
  later, from udev (`config/udev: Adding drm device (/dev/dri/card0)`).
- `/sys/kernel/debug/dri/*/clients`, sampled every two seconds: in the
  frozen boot `Xorg` is DRM master of the AMD card in every sample, 40
  seconds past the login; in the good boot `Xorg` loses it at login and
  `slinit-logind` has it.

Read in the source of xorg-server 21.1.26, the version on the mirror
(`xbps-query -R -p pkgver xorg-server`), and not observed running:

- a card added later makes the server grow its table of devices with
  `realloc`
  ([`xf86platformBus.c` line 64](https://gitlab.freedesktop.org/xorg/xserver/-/blob/xorg-server-21.1.26/hw/xfree86/common/xf86platformBus.c#L64));
- an entity made earlier keeps a pointer to its element of that table
  ([line 410](https://gitlab.freedesktop.org/xorg/xserver/-/blob/xorg-server-21.1.26/hw/xfree86/common/xf86platformBus.c#L410));
- the modesetting driver, leaving the VT, reads a flag through that
  pointer and returns before `drmDropMaster` when it is set
  ([`driver.c` lines 2068 to 2074](https://gitlab.freedesktop.org/xorg/xserver/-/blob/xorg-server-21.1.26/hw/xfree86/drivers/modesetting/driver.c#L2068-L2074)).

Once the table has moved, that read is of freed memory. That explains
a server which sometimes keeps the card; the read itself was not
caught. The stale pointer was, later, on the built function and not in
a running server ([The X server](#the-x-server)).

Why the order varied: SDDM's start script
([before the fix](https://github.com/sunlightlinux/slpkgs/blob/6d52bf4f6eb0cd07d0e75ea205292485853f3087/srcpkgs/sddm/files/sddm.slinit-run#L42-L59))
waited for one card, the one the firmware booted on, here the AMD
one. In the frozen boot's X log the NVIDIA card arrives within the
server's first second.

The fix makes the script wait for every PCI display controller that
has a driver bound or a module to load, except one held by `vfio-pci`
or `pci-stub`, for at most five seconds in all
([after](https://github.com/sunlightlinux/slpkgs/blob/b1fe8fc04440fdc7321dc74391117309032db7fa/srcpkgs/sddm/files/sddm.slinit-run#L41-L95)).
Its cost: a second card whose driver is bound and never makes a DRM
device delays every start of SDDM by those five seconds, with a line
naming the card.

After the update, on the same laptop: `sddm-0.21.0_8`, no local
override of the script's settings, six boots in a row between 15:29
and 15:31 UTC, none frozen, and in the X log of each no
`config/udev: Adding drm device` line (the frozen boot's has two).

## The other display managers

Read later the same day, in slpkgs at
[`b1fe8fc04440`](https://github.com/sunlightlinux/slpkgs/tree/b1fe8fc04440fdc7321dc74391117309032db7fa/srcpkgs):
the start scripts of gdm and lightdm and the service files of lxdm,
slim and xdm. None waited for a graphics card. gdm and lightdm had
`waits-for: udev-trigger`, as sddm had when it froze. lightdm's service
also started only if `/dev/dri/card0` existed, a path read once; on the
laptop above card0 is the card that arrives last. Whether that ever
kept lightdm from starting was not tried.

Changed, and published on the mirror on 2026-12-27 at 16:00 UTC:

| Package | Commit | What |
|---|---|---|
| `sddm` 0.21.0_9 | [`685de5aee8be`](https://github.com/sunlightlinux/slpkgs/commit/685de5aee8be8f775ee5b841bb21fa379733ef69) | the wait moves, unchanged, into one file, `srcpkgs/sddm/files/wait-for-gpus` |
| `gdm` 48.0_6 | [`cb632f9f7183`](https://github.com/sunlightlinux/slpkgs/commit/cb632f9f7183ee76758133d82404d70c838f0175) | its start script runs the same file first |
| `lightdm` 1.33.1_7 | [`5539538a820c`](https://github.com/sunlightlinux/slpkgs/commit/5539538a820c45a659877f40fda2de22ee4fa0e0) | the same; the service now starts if any `/dev/dri/card[0-9]*` exists |

Each package installs its own copy of that one source file, as
`/usr/libexec/slinit/<package>-wait-for-gpus`, so none depends on
another's version. lxdm, slim and xdm were left as they were.

What was checked: the functions in the file are those of sddm 0.21.0_8
(`diff`); the file on nine device trees made by hand, with the results
of the first trial; in each built package the file, the start script
and the service are the committed ones, and the file list differs from
the previous revision by that file alone; sddm 0.21.0_9 on the one-card
VM, greeter up 0.8 s after a restart of the service; lightdm's new
condition there with two throwaway services, one whose pattern matched
(started) and one whose did not (skipped).

What was not: gdm and lightdm were not started with it. Neither was
tried on a machine with two cards, so for them the wait is a
precaution taken from reading, and how far the X server's defect
reaches them was not observed. gdm is built with
`-Dwayland-support=true`
([template](https://github.com/sunlightlinux/slpkgs/blob/cb632f9f7183ee76758133d82404d70c838f0175/srcpkgs/gdm/template#L11));
which kind of greeter it then runs was not looked at on a running
system.

## The X server

Patched later the same day: slpkgs
[`ee50cbe4633a`](https://github.com/sunlightlinux/slpkgs/commit/ee50cbe4633a31bf11f78697216eea8912632092),
[`platform-devices-do-not-move.patch`](https://github.com/sunlightlinux/slpkgs/blob/ee50cbe4633a31bf11f78697216eea8912632092/srcpkgs/xorg-server/patches/platform-devices-do-not-move.patch),
`xorg-server` 21.1.26_2. The table takes room for 32 devices at the
first add and is not reallocated before the 33rd, so the pointers into
it stay good. Past 32 it moves as before.

The development branch has the same code, under another function name
([`xf86platformBus.c` at `0da4d2480066`, line 67](https://gitlab.freedesktop.org/xorg/xserver/-/blob/0da4d2480066fb2c783325e7594902aacc23413e/hw/xfree86/common/xf86platformBus.c#L67)).
Nothing was sent upstream.

How it was tried. The server was built twice from the same template,
with debug symbols (`xbps-src -g`), once without the patch. Each build
was installed in a throwaway container; there `gdb` started
`/usr/libexec/Xorg`, stopped at `main`, and called the server's own
`xf86_add_platform_device` forty times with a `malloc(24)` between the
calls, standing in for a server that allocates while it runs:

| | Without the patch | With it |
|---|---|---|
| Table after the second add | moved | where it was |
| A pointer to the first element, kept from the first add | stale | valid |
| First move of the table | 2nd add | 33rd add |

The six packages of the source have the same file lists as revision 1
(`xbps-query -f`, both revisions), and the patched binary prints its
version.

What that does not show:

- A patched server on a display shows only that it works as before.
  Until 17:00 UTC this item said that no patched server had been
  started on a machine with a display. After its reinstall the VM had
  `xorg-server` 21.1.26_2 from the public repository; the running
  `/usr/libexec/Xorg` had the SHA-256 of the published one, and SDDM's
  greeter ran on it. The server gave up DRM master when its VT was
  left and took it back on return, before and after a virtual second
  card was added (`modprobe vkms`; `/sys/kernel/debug/dri/0/clients`
  read around each switch). The unpatched server had done the same
  there (next item), so this is not a test of the patch. After a
  reboot the greeter came up again, with the server as DRM master.
- That run was made while a Plasma session was open on another VT, and
  the session's compositor aborted during it. Which of the two steps
  did that, the VT switch or the added card, was not examined.
- The patched server was not tried on a machine with two cards.
- The symptom was not reproduced at all outside the laptop. On that VM,
  before the patch, a virtual second card (`modprobe vkms`) was added
  under SDDM's running X server. The server logged the same
  `config/udev: Adding drm device` line, and still gave up DRM master
  when its VT was left (`/sys/kernel/debug/dri/0/clients`, read before
  and after the switch). What a read of freed memory returns depends on
  what was written there since; one run that reads a zero says nothing
  either way.
- The call under `gdb` reaches a clone of the function that the
  compiler made (`xf86_add_platform_device.isra.0`); its only call to
  `realloc` is the one in the source.

## Why it was not caught earlier

- **The test machine has one graphics card.** Every SDDM test of the
  project, the ones for this script included, ran on a VM with one
  virtual card. The wait was written for what that VM and single-card
  machines show: the boot framebuffer replaced by the real driver.
- **It needs a race to be lost.** Most boots worked. A run of clean
  reboots said nothing, before the fix or after it.
- **Every component that keeps a log by default answered correctly.**
  SDDM started the session, the PAM module registered it, logind made
  it active and refused the card with the right error, which it prints
  only with `--debug`. The one default log with the error is rewritten
  at the next login, which is the first thing one does after a freeze.
- **The frozen screen points at the login.** It shows the greeter with
  the password just typed, so the PAM module and the session manager
  were examined first; both had changed that week.

## Wrong hypotheses along the way

- **"An update of slinit did it."** The first freeze came at the first
  login after one. The later ones came with nothing updated in
  between.
- **"The DRM card numbers swap between boots, and the compositor's
  pinned device points at the wrong card."** The numbering was the
  same in a frozen and a good boot: NVIDIA card0, AMD card1.
- **"The X server did not leave its VT."** Its log ends with the same
  VT-leave line in both boots, and the active VT was the session's.
- **"An X server that acknowledged the VT switch has dropped DRM
  master."** Assumed while reading slinit-logind, whose explicit
  set-master then looked like the suspect. The `clients` file showed
  the server still master. This is the assumption the defect breaks.

## What would have found it faster

`/sys/kernel/debug/dri/*/clients` during the freeze: one read names
the process that holds the card. It was added to the capture only in
its second version, after two freezes had been spent on logs.

Then one `grep` over the X logs for `config/udev: Adding drm device`.

No guard exists, for the wait or for the server's patch. The new wait was tried on device trees made by hand
(a second card that arrives after 0.6 s is waited for; the old script
did not wait for it), with a throwaway harness that is in no
repository, and on the one-card VM, where SDDM's greeter came up 0.8 s
after a restart of the service. No test in slpkgs runs the script.

## What is not established

- The late card was seen in the X logs of two of the three frozen
  boots, the second and the third (two `config/udev: Adding drm device`
  lines in each). The second was searched only after this page was
  first published, which said "one"; the first freeze's X log was no
  longer where it had been saved. The commit message of the fix says
  "in each of those boots"; that is more than was checked.
- Six boots without a freeze are consistent with the fix and do not
  prove it by their number.
- The laptop's own xorg-server version was not printed; 21.1.26 is the
  mirror's.
- This page first said here that GDM and LightDM "also start an X
  server for their greeter" and that their start scripts had not been
  read. The scripts were read since, and changed; see
  [The other display managers](#the-other-display-managers). The first
  half was written without a check and stays unchecked for GDM.
