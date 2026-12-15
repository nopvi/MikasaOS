# Bundled ParrotOS rootfs

Rootfs-nya Parrot Security 7.5 (echo, base Debian 13) arm64 versi core.
Core itu polos: belum ada desktop sama sekali, Phosh/phoc diinstall
aplikasi-nya pas first boot dari repo Parrot (butuh internet sekali itu).

File `parrotos-rootfs-arm64.tgz` (~102 MB) nggak ikut commit, kegedean
buat GitHub. Ambil dari release nopvi/rootfs:

```sh
scripts/fetch-parrot-rootfs.sh
```

Nanti checksum-nya ditulis ke `parrotos-rootfs-arm64.tgz.sha256` dan
dicek sama Gradle (`verifyBundledRootfs`). Kalau asset-nya absen,
build tetap jalan — pas first boot aplikasi download rootfs yang sama
dari URL release (lihat `RootfsManager.DISTRO_URLS`).

Sumber: <https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz>
sha256: `376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f`
