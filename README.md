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
    - [mpp (develop)](https://github.com/rockchip-linux/mpp) — hardware encode/decode
    - [librga-rockchip](https://github.com/tsukumijima/librga-rockchip)
    - [gstreamer-rockchip](https://github.com/JeffyCN/mirrors) (MPP + RGA plugins)
    - [libv4l-rkmpp](https://github.com/JeffyCN/libv4l-rkmpp) (patched: `.mmap` entry removed to match the stock `libv4l-dev` struct)
    - **Encoder gotcha (verified 2026-12-01):** `mpph265enc` only accepts DMABuf-allocated NV12. The MJPEG pipeline must therefore decode with `vipsjpegdec` (sysmem NV12, from `gstreamer1.0-plugins-bad`) — *not* `mppjpegdec` (DMABuf) — whenever a `textoverlay`/`compositor` sits between decoder and encoder. With `mppjpegdec` the overlay breaks the DMABuf chain and the pipeline fails in <1 s with `not-negotiated (-4)` and zero kernel noise. Verified on Orange Pi 5 Plus: 4K@25 MJPG + overlay + `mpph265enc` sustains with software load ≈ 0.2.
- **CtrlIRL software**: [ctrlirl](https://github.com/majklovec/ctrlirl) in `/opt/ctrlirl` (installed with Bun) + the `ctrlirl-coder` package from the project apt repo
- **USB/hardware**: Huawei 4G modem support (deterministic interface naming + MAC via `huawei-net`, storage ignored), capture-card symlinks (`hdmirx` for the HDMI RX, `usb_capture` for UVC devices), USB audio card naming for ctrlirl, USB storage automount
- **Tuning**: XHCI IRQs pinned to big cores (`rk3588-configure-irq-affinity`), SPI bootloader disabled for eMMC boards, LED setup, `ttyFIQ0` console, `cma=128M`, `net.ifnames=0`, and sysctls for low-latency multicast (TTL 65, 8 MB `rmem_max`, no fb tunnels)
- **MOTD**: live status of the CtrlIRL components (client, SRT senders, modems, LAN IP, CPU) plus system stats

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
    └── overlay/                        # files copied into the image
        ├── etc/                        # udev rules, sysctl.d, systemd, MOTD, u-boot params
        └── usr/local/sbin/             # ctrlirl-emmc-install.sh, huawei-net
```

`build.sh` clones the [Armbian build framework](https://github.com/armbian/build) into `armbian-build/` (if not present), symlinks this repo's `userpatches/` and `output/` into it, and hands off to `compile.sh`.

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

## Flashing

1. Use Armbian Imager (https://imager.armbian.com/) to flash and configure the images - choose Custom image (left bottom corner).
2. Use Balena Etcher (https://www.balena.io/etcher/) to flash the images to SD cards.
3. Or manually write the image to the SD card using `dd`:

```bash
VERSION=v1.0.2
NAME=$VERSION-Armbian_CtrlIRL_26.11.0-trunk_Orangepi5-plus_resolute_vendor_6.1.172_minimal.img.xz
URL=https://github.com/majklovec/ctrlirl-armbian/releases/download/$VERSION/$NAME

wget $URL
wget $URL.sha

sha256sum -c *.sha

xzcat $NAME | sudo dd of=/dev/mmcblk0 bs=1M status=progress
```

Replace `/dev/mmcblk0` with the correct device path for your SD card.

First login: `root` / `1234` (default Armbian credentials — change immediately). The image is reachable on the network as `ctrlirl.local` or via the MOTD status block on serial/TTL.
