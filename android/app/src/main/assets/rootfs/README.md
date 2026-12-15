# Bundled ParrotOS rootfs

The rootfs is Parrot Security 7.5 (echo, Debian 13 base) ARM64, core
edition. Core means bare: no desktop at all, Phosh/phoc get installed by
the app on first boot from the Parrot repos (needs internet that one
time).

The `parrotos-rootfs-arm64.tgz` file (~102 MB) is not committed, it
exceeds the GitHub file limit. Grab it from the nopvi/rootfs release:

```sh
scripts/fetch-parrot-rootfs.sh
```

The checksum lands in `parrotos-rootfs-arm64.tgz.sha256` and is verified
by Gradle (`verifyBundledRootfs`). If the asset is absent, the build
still works — on first boot the app downloads the same rootfs from the
release URL (see `RootfsManager.DISTRO_URLS`).

Source: <https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz>
sha256: `376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f`
