# SDDM's X server kept the display after login: it had started before the second graphics card appeared

**Found:** 2026-12-27, on a laptop with two graphics cards, from three
logins that froze and a capture script left running across reboots ·
**Fixed in:** slpkgs
[`b1fe8fc04440`](https://github.com/sunlightlinux/slpkgs/commit/b1fe8fc04440fdc7321dc74391117309032db7fa),
package `sddm` 0.21.0_8, published on the Sunlight mirror on 2026-12-27
at 15:26 UTC.

**Status of the fix:** it is a way around a defect in the X server, in
SDDM's start script. The X server is unchanged, and no report was sent
to its authors. What was and was not observed is listed under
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
caught.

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

No guard exists. The new wait was tried on device trees made by hand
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
- GDM and LightDM also start an X server for their greeter. Their
  start scripts were not read for the same wait.
