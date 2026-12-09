# Kernel patches: rk35xx vendor 6.1

These patches are applied by the Armbian build framework to the
`linux-image-vendor-rk35xx` kernel (directory name matches
`KERNELPATCHDIR=rk35xx-vendor-6.1`, branch `rk-6.1-rkr7.2`).

## Why these exist

`0001`–`0003` target **HDMI-IN (rk_hdmirx)** on RK3588. `0001` + `0002`
restore **audio capture**, which the vendor kernel regressed. `0003` makes
**unplug during active capture** fail fast instead of hanging.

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

### 0001 + 0002 — audio capture restore

`0001` + `0002` restore **HDMI-IN (rk_hdmirx) audio capture**, which the
vendor kernel regressed. Upstream commit `78c67d98f221` ("ASoC:
hdmi-codec: disable capture for HDMI-TX to fix mono audio", armbian
linux-rockchip PR #430, merged 2025-11-20) unconditionally zeroed
`daidrv[].capture.channels_min/max` in `hdmi_codec_probe()`. That fixed
RK3576 HDMI-**TX** boards but also killed HDMI-**RX**, because `rk_hdmirx`
registers its audio device through the same `hdmi-audio-codec` driver.

Symptom on the encoder (kernel 6.1.172-vendor-rk35xx, verified 2026-12-08
on the Orange Pi 5 Plus): the `rockchiphdmiin` sound card registers but has
zero playback/capture substreams —

```
03-00: rockchip-hdmiin i2s-hifi-0 :      <- bare colon, no streams
```

no `/dev/snd/pcmC3D0c`, `alsasrc device=hw:CARD=rockchiphdmiin` fails with
"No such device", and every GStreamer pipeline using it aborts with
`StateChangeFailure`.

## Contents

| File | Origin | What it does |
| ---- | ------ | ------------ |
| `0001-HDMI-RX-audio-restore-allow-per-direction-disable.patch` | backport of mainline `f77a066f4ed3` (as armbian linux-rockchip PR #487, commit `e61f83c`) | replaces the unconditional capture zeroing with per-instance `no_i2s_playback` / `no_i2s_capture` / `no_spdif_*` flags; `rk_hdmirx` sets none, so capture survives |
| `0002-HDMI-RX-audio-startup-shutdown-supported-streams.patch` | backport of mainline `e041a2a55058` (PR #487, commit `2f2652f`) | `hdmi_codec_startup`/`shutdown` no-op on unsupported stream directions instead of erroring |
| `0003-HDMI-RX-fail-blocked-DQBUF-on-unplug.patch` | backport of CeraLive rk3588-kernel-patches member `0003` (Ross Cawston) to the vendor driver | `vb2_queue_error()` in `hdmirx_plugout()` so blocked `DQBUF`s fail instantly on unplug |

All three apply cleanly on the tip of `rk-6.1-rkr7.2` (`0001`/`0002`
verified 2026-12-08 at `d54ad2ea`; `0003` verified 2026-12-09, compiles
clean with `CONFIG_VIDEO_ROCKCHIP_HDMIRX=y`, `git am` on the branch tip). PR #487 itself was closed without merge (focus moved to
`rk-6.1-rkr7.2`), and that branch still carries the regression, so the
patches must stay here until upstream fixes it.

If the patches stop applying after a kernel-branch bump, look for
`daidrv[i].capture.channels_min = 0;` in
`sound/soc/codecs/hdmi-codec.c` and rework them the same way.

## Verification after flashing a new image

With an HDMI source attached:

```
arecord -l                                  # hw:CARD=rockchiphdmiin must appear
arecord -D hw:CARD=rockchiphdmiin -f S16_LE -r 48000 -c 2 -d 3 /tmp/t.wav
gst-launch-1.0 alsasrc device=hw:CARD=rockchiphdmiin num-buffers=100 ! fakesink
```