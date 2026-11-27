# CtrlIRL Armbian

Custom [Armbian](https://www.armbian.com) image builder for the **Orange Pi 5 Plus** (Rockchip RK3588, aarch64), producing a headless Debian "Resolute" system purpose-built for **CtrlIRL** — a live-streaming stack (SRT, GStreamer/Rockchip MPP hardware encode, USB capture, 4G modem uplink).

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
- **CtrlIRL software**: [ctrlirl](https://github.com/majklovec/ctrlirl) in `/opt/ctrlirl` (installed with Bun) + the `ctrlirl-coder` package from the project apt repo
- **USB/hardware**: Huawei 4G modem support (deterministic interface naming + MAC via `huawei-net`, storage ignored), capture-card symlinks (`hdmirx` for the HDMI RX, `usb_capture` for UVC devices), belaUI-friendly audio rules, USB storage automount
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

## Releasing

On pushes to `main`, the **Release** job runs after both builds succeed. [semantic-release](https://semantic-release.gitbook.io/) reads conventional commits, bumps the version, tags the repo, creates a GitHub release with notes, and uploads both images as versioned assets:

```
v1.2.3-Armbian_26.11_orangepi5-plus_resolute_...img.xz
v1.2.3-Armbian_26.11_orangepi5-plus-emmc_resolute_...img.xz
```

| Commit prefix                 | Version bump |
| ----------------------------- | ------------ |
| `feat:`                       | minor        |
| `fix:`                        | patch        |
| `feat!:` / `BREAKING CHANGE:` | major        |
| `chore:` etc.                 | none         |

`workflow_dispatch` runs builds only — no release is created.

## Flashing

```bash
# SD card image
sudo dd if=armbian_..._orangepi5-plus_....img.xz of=/dev/sdX bs=4M status=progress && sync

# eMMC image: flash to the SD card, boot the board, wait for the
# auto-install to finish (see /var/log/ctrlirl-emmc-install.log),
# then remove the SD card and reboot.
```

Or use Etcher (https://www.balena.io/etcher/) to flash the images to SD cards.

First login: `root` / `1234` (default Armbian credentials — change immediately). The image is reachable on the network as `ctrlirl.local` or via the MOTD status block on serial/TTL.
