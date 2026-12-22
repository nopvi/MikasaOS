#!/usr/bin/env bash
set -euo pipefail

# Initialize Waydroid (Vanilla, no GAPPS) and enable multi-window mode.
# Usage: sudo setup-waydroid.sh [--reset]

FORCE=0
if [[ "${1:-}" == "--reset" || "${1:-}" == "-f" ]]; then
  FORCE=1
fi

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

log() { printf '[mikasa-waydroid] %s\n' "$*"; }

log "Loading binder modules"
modprobe binder_linux devices="binder,hwbinder,vndbinder" || true
modprobe ashmem_linux || true

if ! command -v waydroid >/dev/null 2>&1; then
  echo "waydroid is not installed" >&2
  exit 1
fi

if (( FORCE )) || [[ ! -f /var/lib/waydroid/images/system.img ]]; then
  log "Initializing Waydroid (VANILLA)"
  waydroid init -f -s VANILLA
else
  log "Waydroid image already present"
fi

log "Enabling multi-window mode"
# persist.waydroid.multi_windows keeps Android apps in normal Hyprland windows.
mkdir -p /var/lib/waydroid
cat > /var/lib/waydroid/waydroid.prop <<PROP
persist.waydroid.multi_windows=true
persist.waydroid.width=1280
persist.waydroid.height=720
PROP
waydroid prop set persist.waydroid.multi_windows true
waydroid prop set persist.waydroid.width 1280
waydroid prop set persist.waydroid.height 720

systemctl enable --now waydroid-container.service

log "Done. Start the session with: waydroid session start"
log "Then launch the UI with: waydroid show-full-ui"
