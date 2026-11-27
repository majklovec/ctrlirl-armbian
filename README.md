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

## Releasing

On pushes to `main` the **Release** job runs after both builds succeed.
[semantic-release](https://semantic-release.gitbook.io/) reads conventional
commits, picks the next semver number, tags the repo, creates a GitHub release
with release notes, and uploads both images as versioned assets:

```
v1.2.3-Armbian_26.11_orangepi5-plus_resolute_...img.xz
v1.2.3-Armbian_26.11_orangepi5-plus-emmc_resolute_...img.xz
```

To trigger a release, commit with a Conventional Commits prefix:

| Prefix     | Bump    |
|------------|---------|
| `feat:`    | minor   |
| `fix:`     | patch   |
| `feat!:`   | major   |
| `chore:`   | none    |

`workflow_dispatch` runs builds only — no release is created.
