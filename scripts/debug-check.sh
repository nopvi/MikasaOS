#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
FAILED=0

ok() { printf 'ok: %s\n' "$1"; }
warn() { printf 'warn: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; }

# Hyprland config syntax
HYPR="${ROOT}/archiso/airootfs/etc/skel/.config/hypr/hyprland.conf"
if [[ -f "${HYPR}" ]]; then
  if python3 - "${HYPR}" << 'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding='utf-8').read()
depth = 0
allowed_top = {
    'monitor', 'env', 'exec-once', 'exec', 'input', 'general', 'decoration',
    'animations', 'dwindle', 'master', 'misc', 'bind', 'bindm', 'binde',
    'windowrule', 'windowrulev2', 'layerrule', 'workspace_names', 'source',
    'device', 'cursor', 'rendering', 'debug', 'plugin', 'category'
}
allowed_block = {
    'kb_layout', 'follow_mouse', 'touchpad', 'natural_scroll', 'gaps_in',
    'gaps_out', 'border_size', 'col.active_border', 'col.inactive_border',
    'layout', 'rounding', 'blur', 'enabled', 'size', 'passes', 'drop_shadow',
    'shadow_range', 'shadow_render_power', 'col.shadow', 'animation',
    'pseudotile', 'preserve_split', 'new_is_master', 'vrr',
    'initial_title_bar', 'disable_hyprland_logo', 'enable_swallow',
    'swallow_regex', 'sensitivity'
}
for lineno, raw in enumerate(text.splitlines(), 1):
    line = raw.strip()
    if not line or line.startswith('#'):
        continue
    if line.startswith('}'):
        depth -= 1
        if depth < 0:
            sys.exit(f'line {lineno}: unmatched closing brace')
        continue
    opens_block = line.endswith('{')
    if opens_block:
        line = line[:-1].strip()
    key = line.split('=', 1)[0].strip() if '=' in line else line.split()[0]
    if depth == 0 and key not in allowed_top and not key.startswith('$'):
        sys.exit(f'line {lineno}: unknown top-level directive {key!r}')
    if depth > 0 and key not in allowed_block:
        sys.exit(f'line {lineno}: unknown block directive {key!r}')
    if opens_block:
        depth += 1
if depth != 0:
    sys.exit('unbalanced braces')
PY
  then
    ok "Hyprland config syntax"
  else
    fail "Hyprland config syntax"
  fi
else
  fail "Hyprland config missing"
fi

# Hyprland Lua config (required by Hyprland 0.57+)
LUA_CONF="${ROOT}/archiso/airootfs/etc/skel/.config/hypr/hyprland.lua"
if [[ -f "${LUA_CONF}" ]] && command -v luac >/dev/null 2>&1; then
  if luac -p "${LUA_CONF}"; then
    ok "Hyprland Lua config syntax"
  else
    fail "Hyprland Lua config syntax"
  fi
elif [[ -f "${LUA_CONF}" ]]; then
  warn "luac not installed, skipped Hyprland Lua syntax check"
else
  fail "Hyprland Lua config missing"
fi

# Waybar JSONC via jq
WAYBAR="${ROOT}/archiso/airootfs/etc/skel/.config/waybar/config.jsonc"
if [[ -f "${WAYBAR}" ]] && command -v jq >/dev/null 2>&1; then
  if python3 - "${WAYBAR}" << 'PY' | jq -e '."modules-left" and ."modules-center" and ."modules-right"' >/dev/null
import re, sys
out = []
for line in open(sys.argv[1], encoding='utf-8'):
    in_str = False
    escaped = False
    for i, c in enumerate(line):
        if escaped:
            escaped = False
        elif c == '\\' and in_str:
            escaped = True
        elif c == '"':
            in_str = not in_str
        elif c == '/' and not in_str and i + 1 < len(line) and line[i + 1] == '/':
            line = line[:i]
            break
    out.append(line.rstrip())
sys.stdout.write(re.sub(r',(\s*[}\]])', r'\1', '\n'.join(out)))
PY
  then
    ok "Waybar config JSON"
  else
    fail "Waybar config JSON"
  fi
elif ! command -v jq >/dev/null 2>&1; then
  warn "jq not installed, skipped Waybar JSON check"
else
  fail "Waybar config missing"
fi

# Waybar CSS brace balance
CSS="${ROOT}/archiso/airootfs/etc/skel/.config/waybar/style.css"
if [[ -f "${CSS}" ]]; then
  if python3 -c 'import sys; s=open(sys.argv[1]).read(); assert s.count("{")==s.count("}")' "${CSS}"; then
    ok "Waybar CSS braces"
  else
    fail "Waybar CSS braces"
  fi
fi

# Packages
PKG="${ROOT}/archiso/packages.x86_64"
if [[ -f "${PKG}" ]]; then
  MISSING=()
  for p in base mkinitcpio networkmanager mesa vulkan-intel vulkan-radeon pipewire pipewire-pulse wireplumber zram-generator gamemode hyprland waybar kitty wofi swaybg ttf-jetbrains-mono-nerd wl-clipboard polkit-gnome playerctl brightnessctl wine winetricks waydroid lxc dnsmasq nftables; do
    grep -qx "${p}" "${PKG}" || MISSING+=("${p}")
  done
  if (( ${#MISSING[@]} == 0 )); then
    ok "archiso/packages.x86_64 required packages"
  else
    fail "missing packages: ${MISSING[*]}"
  fi
else
  fail "archiso/packages.x86_64 missing"
fi

# pacman NoExtract and multilib disabled
PACMAN="${ROOT}/archiso/pacman.conf"
if grep -q '^NoExtract' "${PACMAN}" && grep -q 'usr/share/doc/\*' "${PACMAN}" && grep -q 'usr/share/man/\*' "${PACMAN}" && grep -q 'usr/share/locale/\*' "${PACMAN}" && ! grep -q '^\[multilib\]' "${PACMAN}"; then
  ok "pacman.conf NoExtract and WoW64-only repos"
else
  fail "pacman.conf NoExtract or multilib check"
fi

# Kernel config fragment
KCONF="${ROOT}/kernel/mikasa.config"
if [[ -f "${KCONF}" ]]; then
  MISSING=()
  for opt in \
    'CONFIG_LOCALVERSION="-MikasaKernel"' \
    CONFIG_ANDROID_BINDER_IPC=y \
    CONFIG_ANDROID_BINDERFS=y \
    CONFIG_ANDROID_BINDER_DEVICES \
    CONFIG_PSI=y \
    CONFIG_PREEMPT=y \
    CONFIG_HZ_1000=y \
    CONFIG_NO_HZ_FULL=y \
    CONFIG_SCHED_AUTOGROUP=y \
    CONFIG_FUTEX=y \
    CONFIG_FUTEX_PI=y \
    CONFIG_CFS_BANDWIDTH=y \
    CONFIG_ZRAM=m \
    CONFIG_ZSTD_COMPRESS=y \
    CONFIG_ZRAM_DEF_COMP_ZSTD=y \
    CONFIG_TRANSPARENT_HUGEPAGE=y \
    CONFIG_TRANSPARENT_HUGEPAGE_MADVISE=y \
    CONFIG_LRU_GEN=y \
    CONFIG_LRU_GEN_ENABLED=y \
    CONFIG_MQ_IOSCHED_KYBER=y \
    CONFIG_TCP_CONG_BBR=y \
    CONFIG_DEFAULT_BBR=y \
    CONFIG_NET_SCH_FQ=y \
    CONFIG_NET_SCH_CAKE=m \
    CONFIG_NF_TABLES=y \
    CONFIG_NFT_NAT=y \
    CONFIG_USER_NS=y \
    CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y; do
    grep -Eq "^${opt}(\$|=)" "${KCONF}" || MISSING+=("${opt}")
  done
  if (( ${#MISSING[@]} == 0 )); then
    ok "kernel/mikasa.config required options"
  else
    fail "kernel config missing: ${MISSING[*]}"
  fi
else
  fail "kernel/mikasa.config missing"
fi

# Shell scripts syntax
while IFS= read -r file; do
  if bash -n "${file}"; then
    ok "bash syntax ${file#${ROOT}/}"
  else
    fail "bash syntax ${file#${ROOT}/}"
  fi
done < <(find "${ROOT}/scripts" "${ROOT}/archiso" -maxdepth 3 -type f -name '*.sh' | sort)

# Wallpaper
for wp in "${ROOT}/assets/wallpaper.jpg" "${ROOT}/archiso/airootfs/etc/skel/.config/hypr/assets/wallpaper.jpg"; do
  if [[ -s "${wp}" ]] && python3 -c 'import sys; d=open(sys.argv[1],"rb").read(3); assert d == b"\xff\xd8\xff"' "${wp}"; then
    ok "wallpaper ${wp#${ROOT}/}"
  else
    fail "wallpaper ${wp#${ROOT}/}"
  fi
done

# ISO size
shopt -s nullglob
ISOS=("${ROOT}"/out/*.iso)
if (( ${#ISOS[@]} > 0 )); then
  for iso in "${ISOS[@]}"; do
    SIZE="$(stat -c %s "${iso}")"
    if (( SIZE > 2147483648 )); then
      warn "ISO exceeds 2.0 GB: ${iso} ($(( SIZE / 1048576 )) MiB)"
    else
      ok "ISO size $(( SIZE / 1048576 )) MiB (${iso##*/})"
    fi
  done
else
  printf 'info: no ISO in out/ yet\n'
fi

exit "${FAILED}"
