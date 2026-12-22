#!/usr/bin/env bash
set -euo pipefail

# Headless Hyprland + Waybar screenshot for CI preview.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
SKEL="${ROOT}/archiso/airootfs/etc/skel"
OUT="${1:-${ROOT}/out/mikasaos-ui-preview.png}"

export WLR_BACKENDS=headless
export WLR_NO_HARDWARE_CURSORS=1
export WLR_LIBINPUT_NO_DEVICES=1
export XDG_RUNTIME_DIR=/tmp/xdg-runtime
export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=Hyprland
export XDG_SESSION_DESKTOP=Hyprland
export WAYLAND_DISPLAY=wayland-0

mkdir -p "${XDG_RUNTIME_DIR}" "${OUT%/*}"
chmod 700 "${XDG_RUNTIME_DIR}"

PREVIEW_HOME="$(mktemp -d /tmp/mikasa-ui-XXXXXX)"
trap '[[ -n "${HYPRLAND_PID:-}" ]] && kill "${HYPRLAND_PID}" 2>/dev/null || true; wait "${HYPRLAND_PID:-}" 2>/dev/null || true; rm -rf "${PREVIEW_HOME}"' EXIT

export HOME="${PREVIEW_HOME}"
export XDG_CONFIG_HOME="${HOME}/.config"
mkdir -p "${XDG_CONFIG_HOME}"
cp -a "${SKEL}/.config/." "${XDG_CONFIG_HOME}/"

# Host-only boot hooks are not present in the build container.
sed -i '/^exec-once = \/usr\/local\/bin\//d' "${XDG_CONFIG_HOME}/hypr/hyprland.conf"

printf '[capture-ui] starting headless Hyprland\n'
dbus-run-session -- Hyprland --config "${XDG_CONFIG_HOME}/hypr/hyprland.conf" \
  > "${PREVIEW_HOME}/hyprland.log" 2>&1 &
HYPRLAND_PID=$!

for _ in $(seq 1 40); do
  SOCKET="$(find "${XDG_RUNTIME_DIR}" -maxdepth 1 -name 'wayland-*' -type s -print -quit 2>/dev/null || true)"
  if [[ -n "${SOCKET}" ]]; then
    WAYLAND_DISPLAY="${SOCKET##*/}"
    export WAYLAND_DISPLAY
    break
  fi
  if ! kill -0 "${HYPRLAND_PID}" 2>/dev/null; then
    tail -n 40 "${PREVIEW_HOME}/hyprland.log" >&2
    exit 1
  fi
  sleep 0.25
done

if [[ -z "${WAYLAND_DISPLAY:-}" ]] || [[ ! -S "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}" ]]; then
  echo "Wayland socket not ready" >&2
  tail -n 40 "${PREVIEW_HOME}/hyprland.log" >&2
  exit 1
fi

sleep 6
printf '[capture-ui] capturing %s\n' "${OUT}"
grim "${OUT}"
printf '[capture-ui] done\n'
