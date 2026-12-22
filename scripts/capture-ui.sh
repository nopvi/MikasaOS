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
PIDS=()
cleanup() {
  hyprctl dispatch exit >/dev/null 2>&1 || true
  for pid in "${PIDS[@]}"; do
    kill "${pid}" 2>/dev/null || true
  done
  for pid in "${PIDS[@]}"; do
    wait "${pid}" 2>/dev/null || true
  done
  rm -rf "${PREVIEW_HOME}"
}
trap cleanup EXIT

export HOME="${PREVIEW_HOME}"
export XDG_CONFIG_HOME="${HOME}/.config"
mkdir -p "${XDG_CONFIG_HOME}"
cp -a "${SKEL}/.config/." "${XDG_CONFIG_HOME}/"

# Boot hooks and bar/wallpaper autostart live in the image, not on the runner.
sed -i '/usr\/local\/bin\//d' "${XDG_CONFIG_HOME}/hypr/hyprland.conf"
if [[ -f "${XDG_CONFIG_HOME}/hypr/hyprland.lua" ]]; then
  sed -i -e '/usr\/local\/bin\//d' -e '/hl.exec_cmd("swaybg/d' -e '/hl.exec_cmd("waybar/d' \
    "${XDG_CONFIG_HOME}/hypr/hyprland.lua"
fi

HYPR_CONFIG="${XDG_CONFIG_HOME}/hypr/hyprland.lua"
[[ -f "${HYPR_CONFIG}" ]] || HYPR_CONFIG="${XDG_CONFIG_HOME}/hypr/hyprland.conf"

printf '[capture-ui] starting headless Hyprland with %s\n' "${HYPR_CONFIG##*/}"
dbus-run-session -- Hyprland --config "${HYPR_CONFIG}" \
  > "${PREVIEW_HOME}/hyprland.log" 2>&1 &
HYPRLAND_PID=$!
PIDS+=("${HYPRLAND_PID}")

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

# Wait for Hyprland's headless fallback output.
for _ in $(seq 1 40); do
  if hyprctl monitors -j 2>/dev/null | jq -e 'length > 0' >/dev/null 2>&1; then
    break
  fi
  sleep 0.25
done

swaybg -i "${XDG_CONFIG_HOME}/hypr/assets/wallpaper.jpg" -m fill \
  > "${PREVIEW_HOME}/swaybg.log" 2>&1 &
PIDS+=("$!")

waybar > "${PREVIEW_HOME}/waybar.log" 2>&1 &
PIDS+=("$!")

BAR_READY=0
for _ in $(seq 1 40); do
  if hyprctl layers -j 2>/dev/null | jq -e '.. | objects | select(.namespace? == "waybar")' >/dev/null 2>&1; then
    BAR_READY=1
    break
  fi
  sleep 0.25
done

if (( ! BAR_READY )); then
  echo "Waybar layer not detected; logs follow" >&2
  tail -n 30 "${PREVIEW_HOME}/waybar.log" >&2 || true
fi

sleep 5
printf '[capture-ui] capturing %s\n' "${OUT}"
grim "${OUT}"
printf '[capture-ui] done\n'
