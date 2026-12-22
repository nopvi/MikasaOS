#!/usr/bin/env bash
set -euo pipefail

# Build MikasaKernel from nopvi/mikasaOS-kernel and install into archiso airootfs.
# Usage: scripts/build-kernel.sh [workdir]

WORKDIR="${1:-/tmp/mikasa-kernel-build}"
KERNEL_REPO="https://github.com/nopvi/mikasaOS-kernel.git"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
FRAGMENT="${REPO_ROOT}/kernel/mikasa.config"
AIROOTFS="${REPO_ROOT}/archiso/airootfs"
JOBS="$(nproc)"

log() { printf '[mikasa-kernel] %s\n' "$*"; }

if [[ ! -f "${FRAGMENT}" ]]; then
  echo "Missing config fragment: ${FRAGMENT}" >&2
  exit 1
fi

mkdir -p "${WORKDIR}"
if [[ ! -d "${WORKDIR}/src/.git" ]]; then
  log "Cloning kernel source"
  git clone --depth=1 "${KERNEL_REPO}" "${WORKDIR}/src"
else
  log "Using existing kernel source at ${WORKDIR}/src"
fi

cd "${WORKDIR}/src"

# Prefer an Arch-style base config if present, otherwise fall back to defconfig.
if [[ -f arch/x86/configs/archlinux_defconfig ]]; then
  make mrproper
  make archlinux_defconfig
elif [[ -f arch/x86/configs/x86_64_defconfig ]]; then
  make mrproper
  make x86_64_defconfig
else
  make mrproper
  make defconfig
fi

./scripts/kconfig/merge_config.sh -m .config "${FRAGMENT}"
make olddefconfig

# Performance-oriented compiler flags.
export KCFLAGS="${KCFLAGS:--O2 -pipe -march=x86-64-v2}"
export KCPPFLAGS="${KCPPFLAGS:--march=x86-64-v2}"

MAKE_ARGS=(-j"${JOBS}")
if command -v clang >/dev/null 2>&1 && command -v ld.lld >/dev/null 2>&1; then
  log "Building with Clang/LLVM (ThinLTO if enabled by config)"
  MAKE_ARGS+=(LLVM=1 LLVM_IAS=1)
  # Enable ThinLTO when the config supports it and clang is in use.
  scripts/config --enable LTO_CLANG_THIN 2>/dev/null || true
  scripts/config --disable LTO_NONE 2>/dev/null || true
  make olddefconfig
else
  log "Building with GCC"
fi

log "Compiling kernel (jobs=${JOBS})"
make "${MAKE_ARGS[@]}" bzImage modules

KREL="$(make -s kernelrelease)"
log "Kernel release: ${KREL}"

INSTALL_MOD_PATH="${WORKDIR}/pkgroot"
rm -rf "${INSTALL_MOD_PATH}"
mkdir -p "${INSTALL_MOD_PATH}/usr/lib/modules" "${AIROOTFS}/boot"

make "${MAKE_ARGS[@]}" modules_install INSTALL_MOD_PATH="${INSTALL_MOD_PATH}"

install -Dm644 arch/x86/boot/bzImage "${AIROOTFS}/boot/vmlinuz-linux"
install -Dm644 arch/x86/boot/bzImage "${AIROOTFS}/boot/vmlinuz-mikasa"

rm -rf "${AIROOTFS}/usr/lib/modules/${KREL}"
cp -a "${INSTALL_MOD_PATH}/usr/lib/modules/${KREL}" "${AIROOTFS}/usr/lib/modules/"

# Drop build/source symlinks from the target image to keep size down.
rm -f "${AIROOTFS}/usr/lib/modules/${KREL}/build" "${AIROOTFS}/usr/lib/modules/${KREL}/source" || true

printf '%s\n' "${KREL}" > "${WORKDIR}/kernelrelease"

# mkarchiso expects the linux preset and /boot/vmlinuz-linux.
mkdir -p "${AIROOTFS}/etc/mkinitcpio.d"
for preset in linux mikasa; do
  cat > "${AIROOTFS}/etc/mkinitcpio.d/${preset}.preset" <<PRESET
ALL_config="/etc/mkinitcpio.conf"
ALL_kver="/boot/vmlinuz-linux"
PRESETS=('default')
default_image="/boot/initramfs-${preset}.img"
PRESET
done

# Minimal mkinitcpio.conf tuned for live boot.
mkdir -p "${AIROOTFS}/etc"
cat > "${AIROOTFS}/etc/mkinitcpio.conf" <<CONF
MODULES=(zram btrfs ext4 vfat)
BINARIES=()
FILES=()
HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(-3 -T0)
CONF

log "Installed kernel to ${AIROOTFS}/boot/vmlinuz-linux and modules/${KREL}"
