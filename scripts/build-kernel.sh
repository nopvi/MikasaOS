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

FALLBACK_TARBALL="linux-6.12.123.tar.xz"
FALLBACK_URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/${FALLBACK_TARBALL}"

fetch_source() {
  if [[ -f "${WORKDIR}/src/Makefile" ]]; then
    log "Using existing kernel source at ${WORKDIR}/src"
    return
  fi

  rm -rf "${WORKDIR}/src"
  log "Cloning ${KERNEL_REPO}"
  if git clone --depth=1 "${KERNEL_REPO}" "${WORKDIR}/src" 2>/dev/null && [[ -f "${WORKDIR}/src/Makefile" ]]; then
    return
  fi

  # nopvi/mikasaOS-kernel may still be empty; fall back to a pinned LTS tarball.
  log "Kernel repo is empty or unavailable; using Linux 6.12 LTS tarball"
  rm -rf "${WORKDIR}/src"
  mkdir -p "${WORKDIR}/src"
  if [[ ! -s "${WORKDIR}/${FALLBACK_TARBALL}" ]]; then
    curl -fL --retry 3 -o "${WORKDIR}/${FALLBACK_TARBALL}" "${FALLBACK_URL}"
  fi
  tar -xJf "${WORKDIR}/${FALLBACK_TARBALL}" -C "${WORKDIR}/src" --strip-components=1
  [[ -f "${WORKDIR}/src/Makefile" ]] || { echo "Kernel source is missing Makefile" >&2; exit 1; }
}

mkdir -p "${WORKDIR}"
fetch_source
cd "${WORKDIR}/src"

# Performance-oriented compiler flags.
export KCFLAGS="${KCFLAGS:--O2 -pipe -march=x86-64-v2}"
export KCPPFLAGS="${KCPPFLAGS:--march=x86-64-v2}"

MAKE_ARGS=(-j"${JOBS}")
USE_LLVM=0
if command -v clang >/dev/null 2>&1 && command -v ld.lld >/dev/null 2>&1; then
  log "Building with Clang/LLVM"
  MAKE_ARGS+=(LLVM=1 LLVM_IAS=1)
  USE_LLVM=1
else
  log "Building with GCC"
fi

# Prefer an Arch-style base config if present, otherwise fall back to defconfig.
make mrproper
if [[ -f arch/x86/configs/archlinux_defconfig ]]; then
  make "${MAKE_ARGS[@]}" archlinux_defconfig
elif [[ -f arch/x86/configs/x86_64_defconfig ]]; then
  make "${MAKE_ARGS[@]}" x86_64_defconfig
else
  make "${MAKE_ARGS[@]}" defconfig
fi

./scripts/kconfig/merge_config.sh -m .config "${FRAGMENT}"
make "${MAKE_ARGS[@]}" olddefconfig

if (( USE_LLVM )); then
  # Detected compiler must be clang before ThinLTO becomes selectable.
  scripts/config --enable LTO_CLANG_THIN
  scripts/config --disable LTO_NONE
  make "${MAKE_ARGS[@]}" olddefconfig
  grep -q '^CONFIG_LTO_CLANG_THIN=y' .config || log "ThinLTO unavailable, continuing without LTO"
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

# Live ISO initramfs hooks; drop-in wins over the base mkinitcpio.conf.
mkdir -p "${AIROOTFS}/etc/mkinitcpio.conf.d"
cat > "${AIROOTFS}/etc/mkinitcpio.conf.d/archiso.conf" <<CONF
HOOKS=(base udev microcode modconf memdisk archiso archiso_loop_mnt block filesystems keyboard keymap)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(-3 -T0)
CONF

log "Installed kernel to ${AIROOTFS}/boot/vmlinuz-linux and modules/${KREL}"
