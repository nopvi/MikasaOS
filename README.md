# ParrotOS

A Linux desktop (Phosh) for rooted ARM64 Android phones. Forked from
[NativOS](https://github.com/orailnoor/NativOS), with the rootfs swapped
to Parrot.

Android keeps running underneath (kernel, drivers, radio, camera). Linux
runs in a private chroot and displays through an X11 server bundled in
the APK — no separate Termux:X11 install needed.

> Alpha software. Needs root (Magisk/KernelSU/APatch) and can become the
> Home launcher. Back up first and test it as a normal app before setting
> it as Home.

## Rootfs

Parrot Security 7.5 (echo, Debian 13 base) ARM64, **core** edition:

```
https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz
sha256: 376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f
```

The file is ~102 MB, so it is not committed (over the GitHub file limit).
Download it at build time:

```bash
scripts/fetch-parrot-rootfs.sh
```

If the asset is not bundled, first boot downloads it from the URL above.
The core image is bare — no desktop at all — so after extraction first
boot runs `apt install` for Phosh/phoc/etc. from the Parrot repos. That
needs internet once; everything after that works offline.

## Controls: full touch, no buttons

There are no overlay buttons at all. The whole screen belongs to the
desktop. Everything is touch:

| Gesture | Action |
| --- | --- |
| 1-finger tap / scroll | left click / scroll (simulated touch, absolute positioning) |
| 2-finger tap | right click |
| 2-finger swipe | scroll |
| 3-finger tap | Android keyboard |
| 3-finger swipe up | Home / Phosh overview |
| 3-finger swipe down | Back |
| 4-finger tap | maximize the active X11 app |
| long-press | drag / hold right click |

Emergency exit back to Android: Vol Up 5 times fast. ParrotOS Settings
can be opened from the Phosh drawer (Android apps are mirrored there) or
from the ongoing notification.

## Install

Requirements: ARM64, Android 9+, root, 4 GB+ RAM (6 GB is nicer), 4 GB+
free storage.

1. Install the APK.
2. Open it, grant notifications and permanent root in your root manager.
3. Let first boot finish (extraction + Phosh install, 5–15 minutes
   depending on internet/storage). Don't force-stop it.
4. Test touch, keyboard, and rotation first. Only then, if you want,
   set ParrotOS as the Home launcher in Settings.

Uninstalling the APK deletes the Linux rootfs too. Keep anything
important in the shared folder first.

## Shared files Android ↔ Linux

The Android folder `Internal storage/ParrotOS` shows up in Linux as
`/root/Shared`. There is also a **ParrotOS Shared** provider in the
Android Files app. Sync is not instant; give large files a few seconds.

## Installing Linux apps

ARM64 only. The easiest path is arm64 `.deb` packages from the
Parrot/Debian repos:

```bash
apt update
apt install PACKAGE_NAME
```

Flatpak works too (per-user, via a Flathub ref):

```bash
flatpak install --user flathub APP_ID
flatpak run APP_ID
```

Snap is not supported (there is no normal systemd boot in this chroot).
amd64/x86-64 packages obviously don't run.

The desktop lockscreen PIN is `1234`. SSH runs on port `8022`, key-only —
put your public key in `/root/.ssh/authorized_keys`.

## GPU

Compatible Adreno phones try Turnip/Zink from the bundled KGSL driver.
Everything else falls back to LLVMpipe/software. Phoc itself stays on
Pixman.

## Building

Needs JDK 17 + Android SDK 35.

```bash
scripts/fetch-parrot-rootfs.sh   # optional, for an offline-ready APK
cd android
./gradlew :app:assembleDebug
```

The `build-parrotos-apk.yml` workflow in this repo does the same thing,
triggered manually.

## Troubleshooting

- Root denied: grant permanent access in your root manager and reopen
  ParrotOS.
- Black screen on first boot: wait for extraction/install to finish and
  make sure root was really granted (not a one-time allowance).
- Black screen returning from an Android app: open the overview with a
  3-finger swipe up, or switch apps and come back.
- Logs: `adb logcat | grep -iE 'parrotos|xlorie|phoc|phosh|flatpak|mesa|vulkan'`

## About this repo

The MikasaOS repo now also hosts the ParrotOS sources. The older GSI
workflow `build-mikasaos-a13-gsi.yml` was kept on purpose.

## Credits

Forked from orailnoor's NativOS. X11/input/native components from
Termux:X11 (GPL-3.0), rootfs from Parrot OS, desktop from Phosh/Phoc.
Licensed GPL-3.0, see [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
