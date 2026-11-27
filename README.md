# ctrlirl-armbian

## Building images on GitHub Actions

Run **Actions > Build Armbian images > Run workflow**, or push build-script,
workflow, or `userpatches/` changes to `main`. The two jobs run in parallel on
separate runners:

| Image | Build command | Artifact |
| --- | --- | --- |
| SD card | `./build.sh orangepi5-plus` | `armbian-orangepi5-plus` |
| eMMC auto-install | `./build.sh orangepi5-plus-emmc` | `armbian-orangepi5-plus-emmc` |

Download each artifact from the completed run to get the `.img.xz` image and
its SHA-256 checksum. The workflow adds `COMPRESS_OUTPUTIMAGE=sha,xz` to the
commands above.

The workflow defaults to GitHub's `ubuntu-24.04-arm` runner. If it runs out of
disk space, set the repository Actions variable `ARMBIAN_RUNNER` to the label
of a larger ARM64 Linux runner. Armbian recommends about 50 GB of free space.
