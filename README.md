# CtrlIRL Armbian

![ctrlirl](hero.svg)

<div style="float: left; margin-right: 20px;">
<img src="logo-ctrlirl.png" alt="Ctrl-IRL" width="240" />
</div>

Custom [Armbian](https://www.armbian.com) image builder for the **Orange Pi 5 Plus** (Rockchip RK3588, aarch64), producing a headless Debian "Resolute" system purpose-built for **CtrlIRL** — a live-streaming stack (SRT, GStreamer/Rockchip MPP hardware encode, USB capture, 4G modem uplink).

[![Build & Release](https://img.shields.io/github/actions/workflow/status/majklovec/ctrlirl-armbian/release.yml?style=flat-square&label=release)](https://github.com/majklovec/ctrlirl-armbian/actions)
[![Version](https://img.shields.io/github/v/tag/majklovec/ctrlirl-armbian?style=flat-square&label=version)](https://github.com/majklovec/ctrlirl-armbian/releases)
![Armbian Version](https://img.shields.io/badge/Armbian-26.11.0-orange?style=flat-square)
<br clear="all"/>

Two image variants are built from this repo:

| Variant     | Config                | What it does                                                                                                                                  |
| ----------- | --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| **SD card** | `orangepi5-plus`      | Ready-to-run image, flash straight to an SD card and boot                                                                                     |
| **eMMC**    | `orangepi5-plus-emmc` | Same image + a first-boot service that auto-installs the system to the board's eMMC, then disables itself — remove the SD card when it's done |

## What's in the image

- **Base**: Armbian (Debian Resolute, `vendor` kernel branch, `sbc` tuning profile), headless — no desktop
- **Hostname** `ctrlirl`, DNS via `systemd-resolved`, mDNS via Avahi (`ctrlirl.local`)
- **Rockchip media stack, built from source at image build time**:
    - [mpp 1.5.0](https://github.com/tsukumijima/mpp-rockchip/releases/tag/v1.5.0-1-20250110-194af18) + [CERALIVE librga 1.10.5+ceralive.1](https://github.com/CERALIVE/librga) — pinned debs (SHA-256 verified, `apt-mark hold`), the exact pair the GStreamer fork is validated against (`ci/mpp-pin.env`); newer MPP `develop` rejects fork encoder config keys
    - [CERALIVE/gstreamer-rockchip](https://github.com/CERALIVE/gstreamer-rockchip) @ `2a4d993` (MPP + RGA plugins; RGA element is `rgaconvert`)
    - [libv4l-rkmpp](https://github.com/JeffyCN/libv4l-rkmpp) (patched: `.mmap` entry removed to match the stock `libv4l-dev` struct)
    - **DMABuf / overlay (verified 2026-12-01):** with the JeffyCN plugins `mppjpegdec ! textoverlay ! mpph265enc` failed with `not-negotiated (-4)` (decoder forced DMABuf, textoverlay rejected it) and the encoder emitted two `gst_is_dmabuf_memory` CRITICALs per frame. The CERALIVE fork fixes both: the unchanged pipeline negotiates, overlay is burned in, encoder imports frames zero-copy, 0 CRITICALs (4K@25 MJPG on Orange Pi 5 Plus).
    - **Fork caveats:** `mpph265enc`/`mpph264enc` rate props are `bitrate`/`bitrate-max`/`bitrate-min` (bps) — `bps=`/`bps-max=` are gone. CPU copies and RGA → system-memory output are refused unless `GST_MPP_ALLOW_CPU_COPY=1` (e.g. `rgaconvert ! video/x-raw,width=…` feeding a CPU element).
- **CtrlIRL software**: [ctrlirl](https://github.com/majklovec/ctrlirl) in `/opt/ctrlirl` (installed with Bun) + the `ctrlirl-coder` package from the project apt repo
- **USB/hardware**: Huawei 4G modem support (deterministic interface naming + MAC via `huawei-net`, storage ignored), capture-card symlinks (`hdmirx` for the HDMI RX, `usb_capture` for UVC devices), USB audio card naming for ctrlirl, USB storage automount
- **HDMI-IN audio fix**: kernel patches (`userpatches/kernel/rk35xx-vendor-6.1/`, backports from armbian [PR #487](https://github.com/armbian/linux-rockchip/pull/487)) restore the `rockchiphdmiin` ALSA capture PCM that PR #430 regressed — without them the HDMI capture pipelines with `alsasrc device=hw:CARD=rockchiphdmiin` abort with `StateChangeFailure`
- **Tuning**: XHCI IRQs pinned to big cores (`rk3588-configure-irq-affinity`), SPI bootloader disabled for eMMC boards, LED setup, `ttyFIQ0` console, `cma=128M`, `net.ifnames=0`, and sysctls for low-latency multicast (TTL 65, 8 MB `rmem_max`, no fb tunnels)
- **MOTD**: live client status, modem count, LAN IPv4 address, and CPU temperature when available, plus system stats. The header reads `role` from `/root/ctrlirl/config.json` first, then falls back to the legacy role files or running services.

## Repository layout

```
├── build.sh                 # clones Armbian build framework + runs compile.sh
├── build-all.sh             # convenience: builds both image variants
├── package.json             # semantic-release tooling (release pipeline only)
├── .releaserc.json          # semantic-release configuration
├── .github/workflows/build-armbian.yml
│                            # CI: build both images, then semantic-release
└── userpatches/
    ├── config-orangepi5-plus.conf      # SD-card image config
    ├── config-orangepi5-plus-emmc.conf # eMMC auto-install image config
    ├── customize-image.sh              # shared image customization
    ├── kernel/                         # out-of-tree kernel patches (HDMI-IN audio restore)
    └── overlay/                        # files copied into the image
        ├── etc/                        # udev rules, sysctl.d, systemd, MOTD, u-boot params
        └── usr/local/sbin/             # ctrlirl-emmc-install.sh, huawei-net
```

`build.sh` clones the [Armbian build framework](https://github.com/armbian/build) into `armbian-build/` (if not present; an existing checkout is refreshed to the tip of `main`, or to `ARMBIAN_FRAMEWORK_REF` if set), symlinks this repo's `userpatches/` and `output/` into it, and hands off to `compile.sh`.

## Building

### Local build

Requires a Linux x86_64/aarch64 host; Armbian recommends ~50 GB of free disk.

```bash
./build.sh orangepi5-plus           # SD card image
./build.sh orangepi5-plus-emmc      # eMMC auto-install image
./build-all.sh                      # both, sequentially
```

Any extra arguments are passed straight through to `compile.sh` (e.g. `COMPRESS_OUTPUTIMAGE=sha,xz`). Images land in `output/images/`.

### GitHub Actions

Run **Actions → Build Armbian images → Run workflow**, or push changes to `build.sh`, the workflow, `userpatches/`, or the release config to `main`. Both variants build in parallel, and each run publishes an `.img.xz` + SHA-256 artifact:

| Artifact                      | Build command                                                |
| ----------------------------- | ------------------------------------------------------------ |
| `armbian-orangepi5-plus`      | `./build.sh orangepi5-plus COMPRESS_OUTPUTIMAGE=sha,xz`      |
| `armbian-orangepi5-plus-emmc` | `./build.sh orangepi5-plus-emmc COMPRESS_OUTPUTIMAGE=sha,xz` |

The workflow defaults to GitHub's `ubuntu-24.04-arm` runner. If disk space runs out, set the repository Actions variable `ARMBIAN_RUNNER` to the label of a larger ARM64 Linux runner.

To keep repeat runs fast, the workflow caches the whole `armbian-build/` directory (framework checkout plus the framework's own `cache/`: kernel/U-Boot worktrees with compiled objects, rootfs cache, debootstrap sources) under the `armbian-<arch>-<config>-…` key. A cold run builds everything from scratch; warm runs skip most stages. All caches inside the framework are content-hashed and self-validating, so restoring an older entry only costs extra build time, never a wrong image.

## Flashing

1. Use Armbian Imager (https://imager.armbian.com/) to flash and configure the images - choose Custom image (left bottom corner).
2. Use Balena Etcher (https://www.balena.io/etcher/) to flash the images to SD cards.
3. Or manually write the image to the SD card using `dd`:

Release tags (and asset names) combine both versions: `v<ctrlirlVersion>-<armbianVersion>`, e.g. the image built against ctrlirl 12.19.0 from armbian release 2.0.0 is tagged `v12.19.0-2.0.0`.

```bash
VERSION=v12.19.0-2.0.0
NAME=$VERSION-Armbian_CtrlIRL_26.11.0-trunk_Orangepi5-plus_resolute_vendor_6.1.172_minimal.img.xz
URL=https://github.com/majklovec/ctrlirl-armbian/releases/download/$VERSION/$NAME

wget $URL
wget $URL.sha

sha256sum -c *.sha

xzcat $NAME | sudo dd of=/dev/mmcblk0 bs=1M status=progress
```

Replace `/dev/mmcblk0` with the correct device path for your SD card.

First login: connect over SSH (`ctrlirl.local`) or use the serial/TTL console and sign in as `root` with password `1234` (default Armbian credentials — change immediately). On the serial console, press Enter when prompted to start setup. Both image variants disable Armbian's boot-time tty1 wizard so it cannot block setup over SSH or serial.
