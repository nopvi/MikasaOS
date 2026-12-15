# ParrotOS

Desktop Linux (Phosh) buat HP Android ARM64 yang udah root. Basisnya fork
dari [NativOS](https://github.com/orailnoor/NativOS), tapi rootfs-nya
diganti Parrot.

Android tetap jalan di bawahnya (kernel, driver, sinyal, kamera). Linux
jalan di chroot private, display-nya pakai X11 server yang udah nempel di
APK — nggak perlu install Termux:X11 terpisah.

> Alpha. Butuh root (Magisk/KernelSU/APatch), bisa jadi launcher Home.
> Backup dulu, tes sebagai aplikasi biasa sebelum di-set jadi Home.

## Rootfs

Pakai Parrot Security 7.5 (echo, base Debian 13) ARM64 versi **core**:

```
https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz
sha256: 376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f
```

File-nya ~102 MB, nggak ikut commit (nggak muat limit GitHub). Pas build
bisa download:

```bash
scripts/fetch-parrot-rootfs.sh
```

Kalau asset-nya nggak dibundel, first boot download dari URL di atas.
Core itu polos, belum ada desktop — jadi first boot abis ekstrak bakal
`apt install` Phosh/phoc/dll dari repo Parrot. Butuh internet sekali itu,
sisanya offline.

## Kontrol: full touch, tanpa tombol

Nggak ada tombol overlay sama sekali. Layar penuh buat desktop. Semua
lewat sentuhan:

| Gesture | Fungsi |
| --- | --- |
| 1 jari tap / scroll | klik kiri / scroll (simulated touch, posisi absolut) |
| 2 jari tap | klik kanan |
| 2 jari swipe | scroll |
| 3 jari tap | keyboard Android |
| 3 jari swipe atas | Home / overview Phosh |
| 3 jari swipe bawah | Back |
| 4 jari tap | maximize aplikasi X11 yang aktif |
| long-press | drag / klik kanan tahan |

Cara keluar darurat ke Android: Volume Atas 5x cepat. Setting ParrotOS
bisa dibuka dari drawer Phosh (aplikasi Android ke-mirror ke sana) atau
dari notifikasi yang jalan terus.

## Install

Syarat: ARM64, Android 9+, root, RAM 4 GB+ (6 GB lebih enak), storage
kosong 4 GB+.

1. Install APK-nya.
2. Buka, kasih izin notifikasi + root permanen di root manager.
3. Biarin first boot selesai (ekstrak + install Phosh, bisa 5–15 menit
   tergantung internet/storage). Jangan di-force-stop.
4. Tes sentuhan, keyboard, rotasi dulu. Baru kalau mau, set ParrotOS
   jadi Home launcher di Settings.

Uninstall APK = rootfs Linux ikut kehapus. Isi penting taruh di folder
shared dulu.

## File bareng Android ↔ Linux

Folder Android `Internal storage/ParrotOS` muncul di Linux sebagai
`/root/Shared`. Ada juga provider **ParrotOS Shared** di Files Android.
Sync-nya nggak instan, tunggu beberapa detik buat file gede.

## Install aplikasi Linux

ARM64 doang. Yang paling gampang `.deb` arm64 dari repo Parrot/Debian:

```bash
apt update
apt install NAMA_PAKET
```

Flatpak juga bisa (per-user, pakai Flathub ref):

```bash
flatpak install --user flathub APP_ID
flatpak run APP_ID
```

Snap nggak didukung (nggak ada systemd boot normal di chroot ini).
Paket amd64/x86-64 jelas nggak jalan.

Desktop-nya PIN lockscreen `1234`. SSH jalan di port `8022`, key-only,
public key taruh di `/root/.ssh/authorized_keys`.

## GPU

HP Adreno yang kompatibel nyoba Turnip/Zink dari driver KGSL yang
dibundel. Sisanya fallback LLVMpipe/software. Phoc sendiri tetap Pixman.

## Build

Butuh JDK 17 + Android SDK 35.

```bash
scripts/fetch-parrot-rootfs.sh   # opsional, buat APK offline-ready
cd android
./gradlew :app:assembleDebug
```

Workflow `build-parrotos-apk.yml` di repo ini juga bisa, manual trigger.

## Troubleshooting singkat

- Root ditolak: grant permanen di root manager, buka ParrotOS lagi.
- Layar item pas first boot: tunggu ekstrak/install selesai, pastiin root
  beneran di-grant (bukan sekali izin).
- Balik dari aplikasi Android layar item: buka overview pakai 3 jari
  swipe atas, atau pindah aplikasi lalu balik lagi.
- Log: `adb logcat | grep -iE 'parrotos|xlorie|phoc|phosh|flatpak|mesa|vulkan'`

## Om repo ini

Repo MikasaOS ini sekarang juga nyimpan sumber ParrotOS. Workflow GSI
`build-mikasaos-a13-gsi.yml` yang lama sengaja nggak dihapus.

## Kredit

Fork dari NativOS-nya orailnoor. Komponen X11/input/native dari
Termux:X11 (GPL-3.0), rootfs Parrot OS, desktop Phosh/Phoc. Lisensi
proyek GPL-3.0, lihat [LICENSE](LICENSE) sama [NOTICE.md](NOTICE.md).
