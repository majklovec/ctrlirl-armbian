# Kernel patches: rk35xx vendor 6.1

These patches are applied by the Armbian build framework to the
`linux-image-vendor-rk35xx` kernel (directory name matches
`KERNELPATCHDIR=rk35xx-vendor-6.1`, branch `rk-6.1-rkr7.2`).

## Why these exist

`0003` targets **HDMI-IN (rk_hdmirx)** on RK3588: it makes **unplug during
active capture** fail fast instead of hanging.

### 0003 — fail blocked DQBUF on unplug

Backport of the CeraLive
[rk3588-kernel-patches](https://github.com/CERALIVE/rk3588-kernel-patches)
member `0003` (Ross Cawston; upstream patches the *mainline* synopsys
hdmirx driver, this one applies the same mechanism to the vendor
`rockchip/hdmirx` driver). `hdmirx_plugout()` kills DMA but left the vb2
queue in streaming state with every buffer pending, so a userspace blocked
in `DQBUF` slept on vb2's `done_wq` until the userspace timeout. The patch
calls `vb2_queue_error()` on teardown so blocked `DQBUF`s return `-EIO` /
`POLLERR` immediately; vb2 clears the error on the next `streamoff`, so the
replug path restarts cleanly. This pairs with ctrlirl-coder's source
recovery: the v4l2 bus error lands within one retry interval instead of
after a capture stall.

Verified 2026-12-17 with `git apply --check` on the tip of `rk-6.1-rkr7.2`.

## Removed: 0001 + 0002 (audio capture restore) — fixed upstream 2026-12-10

`0001`–`0003` used to target **HDMI-IN (rk_hdmirx)**. `0001` (backport of
mainline `f77a066f4ed3` as armbian linux-rockchip PR #487) plus `0002`
(companion startup/shutdown guard) restored **audio capture**, which armbian
linux-rockchip PR #430 (`78c67d98f221`, merged 2025-11-20) had regressed by
unconditionally zeroing `daidrv[].capture.channels_min/max` in
`hdmi_codec_probe()`. That fixed RK3576 HDMI-TX boards but killed HDMI-RX,
because `rk_hdmirx` registers its audio device through the same
`hdmi-audio-codec` driver: the `rockchiphdmiin` card registered with zero
streams (bare colon in `/proc/asound/pcm`), no `/dev/snd/pcmC3D0c`, and
`alsasrc device=hw:CARD=rockchiphdmiin` failed with `StateChangeFailure`.

On **2026-12-10** armbian landed their own fix on `rk-6.1-rkr7.2`: commit
[`98b7aeca2911`](https://github.com/armbian/linux-rockchip/commit/98b7aeca2911)
("ASoC: hdmi-codec: keep capture for the HDMI receiver") adds a `receiver`
flag to `hdmi_codec_pdata`, and `rk_hdmirx` sets `.receiver = 1` — so capture
survives for the HDMI-RX codec while TX keeps the PR #430 workaround. This
supersedes both local patches: `0001` no longer applied (conflicting
context), and `0002` still "applied" but references the `no_i2s_*` pdata
fields only `0001` added, which would break the kernel compile. Both dropped.

## Contents

| File | Origin | What it does |
| ---- | ------ | ------------ |
| `0003-HDMI-RX-fail-blocked-DQBUF-on-unplug.patch` | backport of CeraLive rk3588-kernel-patches member `0003` (Ross Cawston) to the vendor driver | `vb2_queue_error()` in `hdmirx_plugout()` so blocked `DQBUF`s fail instantly on unplug |

When a patch stops applying after a kernel-branch bump, check the branch
history before reworking it — the regression it fixes may already be fixed
differently upstream (as `0001`/`0002` were by `98b7aeca`); if so, drop the
patch instead of rebasing.

## Verification after flashing a new image

With an HDMI source attached (this exercises the now-upstream capture fix):

```
arecord -l                                  # hw:CARD=rockchiphdmiin must appear
arecord -D hw:CARD=rockchiphdmiin -f S16_LE -r 48000 -c 2 -d 3 /tmp/t.wav
gst-launch-1.0 alsasrc device=hw:CARD=rockchiphdmiin num-buffers=100 ! fakesink
```