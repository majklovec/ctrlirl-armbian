# Kernel patches: rk35xx vendor 6.1

These patches are applied by the Armbian build framework to the
`linux-image-vendor-rk35xx` kernel (directory name matches
`KERNELPATCHDIR=rk35xx-vendor-6.1`, branch `rk-6.1-rkr7.2`).

## Why these exist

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

Both apply cleanly on the tip of `rk-6.1-rkr7.2` (verified 2026-12-08 at
`d54ad2ea`). PR #487 itself was closed without merge (focus moved to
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